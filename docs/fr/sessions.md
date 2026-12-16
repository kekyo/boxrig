# Relier le terminal au canal de communication

[English](../en/sessions.md) · [العربية](../ar/sessions.md) · [Español](../es/sessions.md) · Français · [हिन्दी](../hi/sessions.md) · [日本語](../ja/sessions.md) · [한국어](../ko/sessions.md) · [Português](../pt/sessions.md) · [Русский](../ru/sessions.md) · [简体中文](../zh-CN/sessions.md)

Pour afficher la sortie du shell et interagir en appuyant sur des touches, reliez le shell au terminal par un canal de communication. En utilisant l'API de session, vous pouvez transmettre aux données reçues depuis un PTY ou un canal de communication personnalisé vers boxrig core, et renvoyer les saisies de touches ainsi que les réponses du terminal à l'interlocuteur. Pour l'affichage à l'écran, combinez avec boxrig UI. Si vous n'utilisez que la communication, récupérez les résultats de core depuis l'application.

## Traitement géré par la session

La session est chargée de la réception, de l'analyse et de l'écriture des données en attente d'envoi. L'attente des événements de la fenêtre, la synchronisation du modèle et le rendu relèvent de la responsabilité de l'application. Le volume de traitement par cycle est plafonné. Même en cas de sortie massive continue, le contrôle est restitué à la boucle d'événements.

La valeur par défaut est un buffer de rétention des données reçues de 4 KiB, avec une limite maximale de 64 KiB lus lors d’une seule dispatch. Si le core cesse de recevoir des données en raison d’un manque d’espace, il conserve les données non traitées. Pour plus de détails, consultez [l’en-tête public](../../include/boxrig/session.h).

## Se connecter à un PTY POSIX

Voici la fonction permettant de connecter `sh` à un terminal déjà créé. Définissez également la taille initiale du terminal sur 24 lignes et 80 colonnes. Le PTY et la session retournés en cas de succès doivent être conservés par l'appelant, puis libérés à la fin.

```c
#include <boxrig/posix.h>

int connect_shell(boxrig_terminal *terminal,
    boxrig_posix_pty **pty_out, boxrig_session **session_out)
{
    char *arguments[] = { "sh", NULL };
    boxrig_session_config config = boxrig_session_config_default();
    *pty_out = NULL;
    *session_out = NULL;

    /* Start the shell and attach its PTY to the existing terminal. */
    if (boxrig_posix_pty_spawn(arguments, "xterm-256color", 24, 80,
            pty_out) != 0) return -1;
    if (boxrig_posix_pty_session_create(terminal, *pty_out, &config,
            session_out) != BOXRIG_SESSION_OK) {
        boxrig_posix_pty_destroy(*pty_out);
        *pty_out = NULL;
        return -1;
    }
    return 0;
}
```

Cette fonction est un extrait de la partie qui établit la connexion de communication vers le core généré. Pour un exemple d'exécution incluant la fenêtre et la boucle d'événements, consultez [Étapes détaillées pour l'UI](./step-by-step/step-by-step-ui.md).

À ce stade, la sortie du shell n'est pas affichée. On surveille l'état d'écriture et de lecture de `boxrig_posix_pty_descriptor()` et on appelle la dispatch décrite plus loin. Le `TERM` transmis lors de la création est défini dans l'environnement du processus enfant. La bibliothèque ne lit pas `BOXRIG_TERM`.

Le compiler nécessite les dépendances de liaison des bibliothèques core, UI, session et POSIX, ainsi que de PTY. Vous pouvez vérifier la connexion réelle dans le [guide de compilation](./building.md) et les [exemples d'utilisation de POSIX](../../examples/boxrig_term/common/posix_application.c).

## Séparer les résultats de démarrage et les résultats de terminaison de POSIX

Dès que `boxrig_posix_pty_spawn()` retourne `0`, ce qui est confirmé, c'est que le processus enfant a pu être généré. Utilisez `boxrig_posix_pty_get_spawn_result()` pour obtenir la préparation du terminal ainsi que le résultat de `exec`. Cette récupération ne bloque pas et ne récupère pas non plus le processus enfant.

| État de démarrage | Traitement de l'application |
| --- | --- |
| `PENDING` | Attend la lecture et la déconnexion de `boxrig_posix_pty_spawn_descriptor()` puis la récupère à nouveau |
| `SUCCEEDED` | Termine la surveillance du diagnostic de démarrage. La surveillance ultérieure du fonctionnement et de l'arrêt se fait séparément |
| `FAILED` | Traite l'échec avec `stage` et `error_number`, puis achève la récupération de l'enfant |

Le FD de diagnostic est détenu par PTY et conserve le même FD jusqu’à sa destruction. N’effectuez pas de lecture directe, de close ni de modification des flags. Une fois l’état déterminé, annulez l’enregistrement en attente. Pour déterminer le succès, utilisez la terminaison d’un [pipe avec close-on-exec spécifié](https://www.man7.org/linux/man-pages/man2/pipe.2.html). Un démarrage réussi ne garantit ni que l’application est prête, ni qu’elle continue de fonctionner par la suite.

Si vous souhaitez également recevoir l'échec de la préparation côté parent dans une structure, utilisez `boxrig_posix_pty_spawn_with_diagnostic()`. Si la valeur de retour est `-1`, la cause est conservée dans `errno` ainsi que dans le diagnostic de l'appelant, et le PTY ainsi que le processus enfant ne sont pas retournés. Si elle est `0`, le diagnostic initial est `PENDING`, et les résultats ultérieurs peuvent être obtenus à partir du PTY retourné. La préparation côté parent est une opération synchrone. L'espace nécessaire aux variables d'environnement et à la recherche de PATH est également préparé avant fork.
Le TERM de l'enfant est défini sans modifier le TERM du parent, et le traitement de la recherche de PATH ainsi que des scripts exécutables sans shebang correspond à `execvp()`. Lorsque vous modifiez les variables d'environnement d'un processus dans un autre thread, veuillez sérialiser cette invocation de démarrage et le traitement de modification.

Les commandes inexistantes renvoient `FAILED`, `EXEC`, `ENOENT`. Les commandes qui se terminent par 127 après leur exécution renvoient `SUCCEEDED`. Dans les deux cas, la valeur de retour du processus enfant est 127, de sorte qu’il n’est pas possible de les distinguer uniquement à partir de cette valeur. La récupération du processus enfant est centralisée soit dans `boxrig_posix_pty_wait()`, soit dans `waitpid()` de l’application. Le diagnostic final peut être obtenu même après la récupération du processus enfant. Lors de la destruction du PTY, le master et le FD de diagnostic sont fermés.

## Se connecter à un PTY Win32

Sous Windows, une console pseudo-terminale est créée à l'aide de [PTY API](../../include/boxrig/win32/pty.h) et transmise à `boxrig_win32_pty_session_create()`. [Exemple exécutable](../../examples/win32/pty.c) comprend le diagnostic d'un échec de création, le processus enfant, l'envoi et la réception, ainsi que l'arrêt.

La session Win32 dispose de sa propre fonction `boxrig_win32_pty_session_dispatch()`. Pour l'attente, on utilise `boxrig_win32_pty_session_activity_handle()`, en attendant en parallèle les messages de la fenêtre. La bibliothèque gère les workers d'écriture et de lecture, mais la mise à jour de l'état du terminal s'effectue dans le thread qui appelle dispatch.

Le choix de ConPTY dans la version fournie avec le système d'exploitation correspond à la configuration du PTY. Pour le diagnostic, le mode sélectionné, l'étape d'essai et la raison de l'échec sont conservés. Ne tentez pas de déduire si la génération a réussi uniquement à partir de la version de Windows.

Le diagnostic de démarrage et le résultat de terminaison sont conservés séparément. Le diagnostic retourné par `boxrig_win32_pty_spawn_with_config()` comprend l'étape d'échec, l'erreur Win32, l'HRESULT retourné par ConPTY, ainsi que l'évolution du fallback. Le succès ne signifie que la réussite de `CreateProcessW()`. Il n'est pas garanti que l'application soit disponible ni qu'elle continue d'exécuter par la suite.
Veuillez également consulter [le contrat relatif aux résultats générés par Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw).

Pour surveiller la terminaison, utilisez le HANDLE emprunté obtenu avec `boxrig_win32_pty_process_handle()`. Après avoir vérifié signaled avec `from_win32_handle()` de Cardio, etc., récupérez la valeur de sortie de `GetExitCodeProcess()`. Une sortie normale 127 ne signifie pas une échec de démarrage. Une valeur de sortie 259 est également le résultat réel de la terminaison si signaled est vrai.
Se contenter de comparer 259 à `STILL_ACTIVE` peut entraîner une attente continue même après la terminaison. Il s'agit d'un point d'attention mentionné dans [la description des valeurs de terminaison de Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getexitcodeprocess). Terminez ou annulez l'attente avant de libérer le PTY, et ne fermez pas directement le HANDLE emprunté.

Les pilotes qui vérifient séparément le démarrage et l'arrêt se trouvent dans [POSIX](../../tests/test_posix_spawn.c) et [Win32](../../tests/win32/test_pty_spawn.cpp). Dans ces API C, le démarrage ainsi que le nettoyage en cas d'échec sont des opérations synchrones.

## Lancement et arrêt depuis la GUI

[Le pilote d'exécution C++20](../../examples/pty_spawn/main.cpp) est un exemple d'exécution qui manipule un processus enfant via Start et Cancel. Vous pouvez vérifier séparément l'échec du démarrage, la terminaison du processus enfant, ainsi que la récupération des ressources après l'annulation. La sortie du processus enfant est lue et le nombre d'octets est affiché. L'écran du terminal ni les entrées interactives ne sont fournis.

```sh
make example-pty-spawn
build/examples/pty_spawn /bin/sh -c 'read value'
# Exécuter une fois, afficher le résultat de la fin, puis fermer.
build/examples/pty_spawn --once /bin/sh -c 'exit 127'
```

La version Linux utilise GTK3 et attend la terminaison de l'enfant avec [pidfd](https://man7.org/linux/man-pages/man2/pidfd_open.2.html). Elle nécessite Linux 5.3 ou ultérieur ainsi qu'une libc fournissant `sys/pidfd.h`. Les versions amd64/i686 de MinGW sont générées avec `make example-pty-spawn-win32`. Sous Windows, l'ensemble de la ligne de commande est passé comme un seul argument. Par exemple, `pty_spawn.exe --once "cmd.exe /d /c exit 259"`. Cette interface graphique utilise ConPTY en version système.

[Propriétaire de l'opération](../../examples/pty_spawn/operation.h) n'accepte qu'une seule exécution simultanément et rejette la requête suivante pendant la récupération des ressources. Cancel est une requête d'annulation, et non l'achèvement de l'arrêt. Il attend le retour de la fonction OS synchrone déjà lancée, termine éventuellement l'enfant généré si nécessaire, récupère les ressources d'E/S et de PTY, puis notifie `finished`. Les notifications `ready` tardives avant l'annulation sont exclues lors de la vérification de génération. Même en fermant la fenêtre, le dispatcher ne peut être terminé qu'après l'achèvement de la récupération.

Pour le traitement synchronisé, on utilise [Cardio's `promises::start_new()`](../../deps/cardio/README.md). Lorsqu'on récupère la sortie sous Win32, ConPTY est fermé pendant qu'une autre opération de lecture continue de lire le pipe synchronisé. Si l'on veut abandonner la sortie, l'ordre est que destroy du PTY ferme d'abord le pipe de sortie. Cette distinction est également nécessaire sur les anciennes versions de Windows, lorsque `ClosePseudoConsole()` attend l'évacuation de la sortie.
Veuillez consulter [la description du traitement de fermeture de Microsoft](https://learn.microsoft.com/en-us/windows/console/closepseudoconsole).

## Se connecter à un canal de communication personnalisé

Lorsque vous utilisez des sockets, etc., enregistrez les opérations de lecture et d'écriture non bloquantes dans `read` et `write` de `boxrig_session_transport`. La signification des valeurs de retour et du volume transféré est la suivante.

| Résultat | Volume transféré | Signification du côté de l'application |
| --- | --- | --- |
| `BOXRIG_TRANSPORT_OK` | 1 octet ou plus | Ne renvoie que la plage effectivement transférée |
| `BOXRIG_TRANSPORT_WOULD_BLOCK` | 0 | Attend la prochaine notification de lecture/écriture |
| `BOXRIG_TRANSPORT_CLOSED` | 0 | L'interlocuteur a fermé cette direction |
| `BOXRIG_TRANSPORT_ERROR` | 0 | Erreur de communication empêchant la poursuite |

Ne restez pas en attente à l'intérieur du callback. `resize` est facultatif. Lorsque vous enregistrez `destroy`, la session possèdu context du canal de communication, et ce dernier est appelé une seule fois lors de sa destruction. Si vous ne l'enregistrez pas, il s'agit d'un emprunt. Le contexte survivra donc plus longtemps que la session.

## Poursuivre l'attente ainsi que l'émission et la réception

1. Récupère les requêtes de lecture, d'écriture et de dispatch immédiat depuis `boxrig_session_interests()`.
2. Tant que `INTEREST_DISPATCH` est présent, une distribution est effectuée avant d'entrer en attente. Les données conservées sont retraitées même si `READY_NONE` est indiqué.
3. Pour le reste, on attend en synchronisant les délais avec ceux des événements du canal de communication et de la fenêtre, du clignotement, etc.
4. On passe l'état de préparation réel à `boxrig_session_dispatch()`. Si `core_blocked` est vrai, on traite la file d'envoi et les requêtes de l'hôte afin de libérer des ressources.
5. Après la mise à jour du terminal, appelez `boxrig_ui_model_synchronize()` pour effectuer le rendu des composants.

Le simple retraitement de `INTEREST_DISPATCH` ne garantit pas que la capacité soit restaurée. Si l’on répète le même traitement sans faire avancer les requêtes ou les envois de l’hôte, on obtient une boucle sans progression. Sur Win32, cet ordre est identique, mais au lieu de passer des arguments en état de préparation, on utilise un dispatch dédié.

## Redimensionnement et arrêt

Le nombre de lignes et de colonnes déterminé est appliqué à la fois à la destination de communication et au terminal via `boxrig_session_resize()` et, sous Win32, via `boxrig_win32_pty_session_resize()`. Même si l'allocation côté core échoue après modification de la taille d'un PTY externe, la modification externe ne peut pas être annulée. Une erreur de redimensionnement est traitée comme empêchant la poursuite de la session.

`peer_closed` indique non seulement la fermeture du canal de communication, mais aussi la fin de la réception en cours et du traitement de la fin de l'entrée. Sous POSIX, on attend le processus enfant si nécessaire avant de libérer le PTY. La destruction de la session seule ne libère pas le PTY qui est en cours d'emprunt.

La destruction de la session Win32 arrête le worker et ferme la console virtuelle, mais l'objet PTY lui-même, qui est en cours d'emprunt, est détruit séparément. Dans les deux environnements, veuillez détruire la session avant le terminal et le PTY. La durée de vie du côté de l'UI est résumée dans [Concepts de base](./architecture.md#droits-de-propriété-et-terminaison).

## Déplacer un terminal en cours d'exécution vers un autre processus

Un point de contrôle est un ensemble de données comprenant l'écran et l'historique de défilement du terminal, le mode d'entrée, les caractères et séquences de contrôle en cours de réception, les séquences d'octets non envoyées, ainsi que l'image Kitty finalisée. L'application envoie ces données vers une destination fiable et peut reprendre les opérations avec le même interlocuteur de communication. Le modèle d'affichage, les widgets et le cache de rendu sont créés sur la destination. Il n'est pas nécessaire d'appeler l'API de point de contrôle lors des opérations d'écriture et de lecture normales. [API du terminal](../../include/boxrig/terminal.h)

Utilisez `BOXRIG_FEATURE_CHECKPOINT=1` à la source et à la destination, et assurez-vous que les paramètres de l'écran, du parseur, de la compression de l'historique de défilement, des images, ainsi que de la surveillance et de la reconnaissance des caractères soient identiques. La valeur de retour lors de la lecture d'un format ancien ou de données présentant des différences dans ces paramètres est `BOXRIG_STATUS_INVALID_ARGUMENT`. Un convertisseur d'encodage des caractères externe doit finaliser la réception et l'envoi avant l'enregistrement, transmettre intégralement la sortie, puis la désactiver, avant de la réenregistrer à la destination. [Basculement du convertisseur d'encodage des caractères](./encoding-hooks.md#changer-lencodage-des-caractères-pendant-la-connexion)

1. Dans la boucle d'événements de l'ancien propriétaire, on arrête les entrées clavier, le redimensionnement, le minuteur et les nouvelles lectures. S'il reste des données reçues non traitées dans la session, on termine la réponse à une requête de l'hôte ainsi que les écritures en attente d'envoi, puis on dispatche avec `BOXRIG_SESSION_READY_NONE`. On traite les événements de surveillance et de reconnaissance, puis on retire les règles qui avaient été enregistrées.
2. Appelez `boxrig_session_export_checkpoint()` et recevez les données, la longueur et le flag de fin de réception. Si le statut est `BOXRIG_STATUS_BUSY`, vous pouvez reprendre l’ancien propriétaire. Les requêtes de presse-papiers inachevées, les images ou notifications en cours de segmentation, etc., seront réessayées après avoir terminé leur traitement avec l’ancien propriétaire. Si vous gérez vous-même le canal de communication, traitez également les données en attente d’envoi et de réception côté application, et vous pouvez utiliser `boxrig_terminal_export_checkpoint()`.
3. À la destination, spécifiez la même limite de capacité et appelez `boxrig_terminal_import_checkpoint()`. Lorsque vous transmettez le canal de communication et le drapeau de fin de réception à `boxrig_session_create_resumed()`, vous pouvez poursuivre l'écriture à partir des données non encore envoyées. Si l'entrée est déjà terminée, il n'est pas nécessaire de la lire à nouveau. L'expéditeur libère le tampon de transfert avec `boxrig_checkpoint_free()`.
4. Une vue du nombre de lignes et de colonnes d'origine est créée à la destination de déplacement. Le callback de mesure de la largeur de la police, le sens horaire monotone, la sélection et les règles de surveillance sont définis par l'application. Pour la sélection, vous pouvez utiliser le `boxrig_text_range` sauvegardé. Si vous souhaitez reprendre la surveillance du texte à partir des éléments récents, spécifiez `BOXRIG_TEXT_MONITOR_FUTURE_ONLY`. Lors du premier balayage du détecteur, le texte existant est également pris en compte. Si les notifications ont des effets secondaires, vérifiez la correspondance avec la sélection déjà traitée par l'application.
5. Une fois la destination prête, changez de propriétaire. Seul le nouveau propriétaire reprendra la communication et les entrées. En cas d'échec avant confirmation, réinscrivez la règle de surveillance auprès de l'ancien propriétaire afin de pouvoir reprendre le timer et la communication. Si vous perdez la réponse après confirmation, vérifiez l'ID de session et la génération de propriété dans l'application avant de reprendre l'opération. Lorsque le nombre de lignes et de colonnes de la destination change, notifiez-en l'interlocuteur ici.

Avec le local PTY Linux, le FD maître peut être transféré via un socket de domaine Unix. Après le transfert, le nouveau propriétaire lit et écrit directement sur le FD, et le processus ayant lancé le shell le récupère une seule fois à sa terminaison. Pour les connexions de la bibliothèque SSH et le transfert de ConPTY sous Windows, des procédures propres à chaque application sont nécessaires. Dans une configuration où la communication SSH se poursuit avec le processus d'origine, la communication inter-processus s'ajoute également aux entrées/sorties après le transfert. [Transfert de FD sous Linux](https://man7.org/linux/man-pages/man7/unix.7.html), [Récupération du processus enfant](https://man7.org/linux/man-pages/man2/waitpid.2.html)

Avec `make test-pty-handoff`, vous pouvez tester l'interaction avec le shell transféré vers un autre processus ainsi que sa redimensionnement, son rétransfert vers le processus d'origine, et le retour en arrière en cas d'arrêt de la destination avant le basculement. Le délai d'entrée et la sortie massive sur un PTY local peuvent être mesurés avec `make measure-checkpoint-pty`, et le temps écoulé entre le transfert et le premier rendu avec `make measure-checkpoint-draw`. [Exemple d'exécution du transfert PTY](../../examples/pty_handoff/main.c)

Sur une machine Linux équipée d’un Core i9-12900KS, nous avons effectué 5 mesures par configuration. Nous avons testé successivement la connexion directe, la connexion directe après transfert du descripteur de fichier (FD) et le relais permanent. Pour 400 envois de 1 octet, le 95ᵉ centile du temps aller-retour était respectivement de 9,9, 8,2 et 18,8 µs. Le terminal a traité 8 MiB de sortie à des débits de 1,193, 1,186 et 1,191 MiB/s. Chaque valeur correspond à la médiane des 5 mesures. Sur un terminal de 24 lignes et 80 colonnes, le temps médian nécessaire pour transférer 10 000 lignes d’historique et une image de 768 KiB, terminer le premier rendu PangoCairo à destination et recevoir la réponse était de 44,7 ms. Les applications Linux qui gèrent un shell en cours d’exécution peuvent transférer directement le FD. Mesurez dans votre application le temps de réponse en SSH ou le délai jusqu’à l’affichage sur le bureau.

[sommaire de la documentation](./index.md)
