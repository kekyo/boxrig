# Définir les caractères et les touches à envoyer et à recevoir

[English](../en/terminal-io.md) · [العربية](../ar/terminal-io.md) · [Español](../es/terminal-io.md) · Français · [हिन्दी](../hi/terminal-io.md) · [日本語](../ja/terminal-io.md) · [한국어](../ko/terminal-io.md) · [Português](../pt/terminal-io.md) · [Русский](../ru/terminal-io.md) · [简体中文](../zh-CN/terminal-io.md)

Il s'agit des paramètres permettant d'ajuster l'entrée par la touche Entrée, les sauts de ligne lors de la collage, les sauts de ligne reçus, ainsi que l'encodage des caractères en fonction de l'interlocuteur de communication. Par exemple, ils peuvent être utilisés pour se connecter à un appareil qui envoie LF avec la touche Entrée. Les valeurs par défaut pour les sauts de ligne et les touches sont spécifiées lors de la génération du terminal. Un convertisseur externe d'encodage des caractères est enregistré après la génération. Les paramètres des touches Entrée, Suppr et flèches peuvent également être modifiés en bloc après la génération. Plusieurs vues affichant le même terminal utilisent les mêmes règles d'envoi et de réception. Il s'agit de paramètres indépendants des couleurs et des polices de l'interface utilisateur.

## Différence entre réception et envoi

Lors de la réception, la chaîne de bytes reçue de la destination de communication est transmise à `feed()`. L'envoi est une opération qui ajoute des touches, des caractères de validation, du collage, etc. à la file d'envoi. La simple saisie d'une touche ne provoque pas de réécriture de l'écran.

La fonction suivante génère un terminal qui convertit Enter en LF, la colle en CRLF, et les CRLF reçus en une seule saut de ligne. Elle n'utilise pas l'UI et montre la partie de configuration avant de connecter le traitement de communication. L'application conserve le terminal retourné en cas de succès, puis le libère avec `boxrig_terminal_destroy()`.

```c
#include <boxrig/terminal.h>

boxrig_status create_line_terminal(boxrig_terminal **terminal_out)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.input.enter_newline = BOXRIG_NEWLINE_LF;
    config.paste_newline = BOXRIG_NEWLINE_CRLF;
    config.receive_newline = BOXRIG_RECEIVE_NEWLINE_CRLF;
    return boxrig_terminal_create(&config, terminal_out);
}
```

Les paramètres sont copiés lors de la génération et restent conservés même s’ils sont réinitialisés avec RIS ou DECSTR. Même si vous écrasez votre `config` après la génération, cela n’est pas reflété dans le terminal.

## Retour à la ligne pour Entrée et collage

| Paramètre | Valeur par défaut | Comportements disponibles |
| --- | --- | --- |
| `input.enter_newline` | `BOXRIG_NEWLINE_TERMINAL` | Suivre le mode 20 du terminal, ou fixer sur CR/LF/CRLF |
| `paste_newline` | `BOXRIG_NEWLINE_LF` | Convertir les LF du texte collé en CR/LF/CRLF |

Dans les paramètres TERMINAL d'Enter, si mode 20 est désactivé, c'est CR. S'il est activé, c'est CRLF. Les paramètres fixes ne changent pas avec mode 20. La signalisation de touche de Kitty ainsi qu'Enter de l'application keypad suivent respectivement leurs protocoles respectifs.

La collation ne prend pas en charge la spécification TERMINAL. L'UI standard normalise les CR et CRLF présents dans le presse-papiers en LF, et le core les convertit en la séquence de sauts de ligne de destination. Cette conversion n'est pas appliquée aux colonnes de début et de fin de la collation entre crochets. Les paramètres de collation ne s'appliquent pas non plus à `send_text()`.

## CR/LF reçu

Le préfixe de la valeur spécifiée est `BOXRIG_RECEIVE_NEWLINE_`.

| Valeur | Résultat du CR | Résultat du LF |
| --- | --- | --- |
| `TERMINAL`, par défaut | Début de la même ligne | Ligne suivante. Si le mode 20 est actif, retourner au début |
| `STANDARD` | Début de la même ligne | Même colonne de la ligne suivante |
| `LF` | Début de la même ligne | Début de la ligne suivante |
| `CR` | Début de la ligne suivante | Même colonne de la ligne suivante |
| `CRLF` | Début de la ligne suivante | Début de la ligne suivante. Cependant, la combinaison avec le CR immédiatement précédent ne se produit qu'une fois |

Dans le paramétrage CRLF, même si CR et LF sont séparés en deux appels distincts à `feed()`, ils ne comptent qu'une seule fois s'ils sont adjacents. S'il y a entre eux un autre octet contenant NUL ou ESC, ils comptent deux fois. Ce paramétrage ne s'applique pas au contenu de VT, FF, IND, NEL ni des chaînes de caractères de contrôle.

L'exemple d'exécution [de saut de ligne](../../examples/core/newline.c) peut être créé avec `make example-newline`. Dans `build/examples/newline`, vous pouvez vérifier la séquence d’octets à envoyer ainsi que la position du curseur après réception. Comme cela ne passe pas par un PTY, il est possible d'observer les résultats en les distinguant de la conversion de saut de ligne du système d'exploitation.

## Modifier la séquence d’octets à envoyer pour la touche

Dans `input.key_mappings`, vous pouvez spécifier des séquences d'octets de longueur définie pour les touches haut, bas, gauche et droite ainsi que pour les modificateurs. Les tableaux et les séquences d'octets sont copiés lors de la génération et lors de l'échange de configurations. Une longueur de 0 correspond à une configuration ne transmettant pas cette touche. Les séquences contenant NUL sont également valides.

À utiliser lorsqu'il y a une correspondance exacte avec un ensemble de modificateurs correspondant. Caps Lock et Num Lock sont exclus de la comparaison. Les paramètres redondants sont invalides. La limite est de 64 éléments, 4096 octets chacun, soit un total de 65536 octets.

Appliquez la séquence de contrôle spécifiée à la saisie de clés legacy, en lui donnant la priorité sur le mode curseur d’application. La séquence finale est envoyée sans ajouter Alt+ESC. Pour la conversion au niveau du champ, la séquence de bytes enregistrée est envoyée telle quelle. Au niveau du flux, elle est transmise via le hook d’envoi avec les autres séquences de contrôle. [Sélectionner la plage à convertir](./encoding-hooks.md#sélectionner-la-zone-à-convertir) Les événements ayant sélectionné le rapport de clés de Kitty conservent le format Kitty. Si vous créez [un exemple de configuration de clés](../../examples/core/key_mapping.c) avec `make example-key-mapping`, vous pouvez comparer la séquence par défaut de la touche Haut avec la séquence modifiée vers `55 00`.

## Retour arrière et Suppr

Spécifiez séparément le comportement des deux touches avec `input.backspace_binding` et `input.delete_binding`. Le préfixe des valeurs est `BOXRIG_ERASE_`.

| Valeur | Backspace | Delete |
| --- | --- | --- |
| `AUTO`, par défaut | DEL, `0x7f` | `ESC [ 3 ~` |
| `ASCII_BACKSPACE` | BS, `0x08` | BS, `0x08` |
| `ASCII_DELETE` | DEL, `0x7f` | DEL, `0x7f` |
| `DELETE_SEQUENCE` | `ESC [ 3 ~` | `ESC [ 3 ~` |
| `TTY` | caractère d'effacement du canal de communication. Auto si non obtenu | caractère d'effacement du canal de communication. Auto si non obtenu |

BS/DEL s'inversent mutuellement avec Ctrl, et avec Alt, ESC est placé en préfixe. La séquence de suppression représente la modification avec `CSI 3 ; modifier ~` et n'ajoute pas ESC avec Alt. La même configuration s'applique également à keypad Delete. press et repeat sont envoyés, tandis que release legacy n'est pas envoyé. Les événements traités par Kitty et les règles existantes de application keypad suivent ce protocole.

## Modifier les paramètres en cours d'exécution

`boxrig_terminal_config.input` est de type `boxrig_input_config`. En passant le même type à `boxrig_terminal_set_input_config()`, il est possible d'échanger en bloc les réglages de la touche Entrée, des touches de suppression bilatérale et des flèches. Récupérez la valeur par défaut avec `boxrig_input_config_default()`.

```c
boxrig_input_config input = boxrig_input_config_default();
input.enter_newline = BOXRIG_NEWLINE_LF;
input.backspace_binding = BOXRIG_ERASE_ASCII_BACKSPACE;
input.delete_binding = BOXRIG_ERASE_DELETE_SEQUENCE;
boxrig_status status = boxrig_terminal_set_input_config(terminal, &input);
```

Lors de l’échange des paramètres, l’écran, l’historique de défilement, la sélection et le mode terminal sont conservés. La séquence d’octets à envoyer déjà inscrite dans la file d’attente n’est pas modifiée non plus. En cas de valeur invalide, de dépassement de capacité ou de manque de mémoire lors de la copie, les anciens paramètres sont conservés. Avec `boxrig_terminal_get_input_config()`, il est possible d’obtenir les paramètres actuels ainsi que le tableau des paramètres de flèches emprunté. Ce tableau ne peut être utilisé qu’jusqu’à la prochaine réussite de l’échange ou jusqu’à la destruction du terminal. Il est également possible de transmettre directement les paramètres obtenus au setter.

Pour les modifications depuis l'UI, utilisez `set_input_config()` de l'interface frontale. Pour GTK3 et GTK4, il s'agit de `boxrig_gtkN_terminal_widget_set_input_config()`, et pour X11, Wayland et Win32, de `boxrig_PLATFORM_terminal_component_set_input_config()`. Les adaptateurs d'entrée de X11 et de Win32 disposent également de la même API de configuration.
Tant que la pression de touche, les événements en attente, l'IME, le collage, etc. du composant cible persistent, la valeur sera `BOXRIG_UI_BUSY`. Continuez le traitement des événements existants, puis réessayez une fois la séquence d'entrée terminée. Il est nécessaire d'appeler cette fonction depuis le thread d'événements propriétaire de chaque frontend. Lorsque plusieurs composants partagent le même terminal, veuillez vous assurer côté hôte que toutes les séquences d'entrée sont terminées.

Dans [exemple de configuration des touches](../../examples/core/key_mapping.c), vous pouvez également consulter la séquence d’octets à envoyer modifiée pour les flèches, Entrée et la touche de suppression bilatérale pendant l’exécution.

## Utiliser le caractère d'effacement du TTY

`BOXRIG_ERASE_TTY` est un paramètre qui utilise le caractère d'effacement actuel obtenu depuis le canal de communication. L'état d'obtention est représenté par `boxrig_tty_erase.available` et la valeur par `byte`. Comme le noyau ne consulte pas le système d'exploitation, l'hôte qui possèdu canal de communication doit le transmettre via `boxrig_terminal_set_tty_erase()`. L'état transmis en dernier peut être obtenu avec `boxrig_terminal_get_tty_erase()`.
L'état initial n'est pas déterminé. On revient à Auto pour la touche concernée.

En POSIX, veuillez utiliser `boxrig_posix_get_tty_erase(fd, &erase)`. Appelez-le juste avant d'envoyer la touche cible, et transmettez le résultat au core que ce soit en cas de succès ou d'échec. Cette API récupère la `VERASE` actuelle avec [tcgetattr()](https://pubs.opengroup.org/onlinepubs/9799919799/functions/tcgetattr.html). En cas d'échec, elle revient à une valeur non obtenue, et la raison peut être vérifiée via la valeur de retour et `errno`. Comme la valeur au démarrage n'est pas figée, `stty erase` effectué ultérieurement par le processus enfant se reflétera également sur la touche suivante.
Ce traitement est également intégré aux pilotes GTK3, GTK4, X11 et Wayland fournis.

NUL et `_POSIX_VDISABLE` sont également transmis en tant qu'octet déjà acquis. Seuls BS et DEL sont inversés avec Ctrl. Les autres valeurs ne sont pas modifiées même avec Ctrl, et avec Alt, ESC est placé en préfixe. Les informations TTY ne sont pas perdues lors de l'échange de paramètres ou du réinitialisation de l'écran, et peuvent être mises à jour tant que la touche est maintenue enfoncée. Lors de la rupture ou du changement de connexion, l'hôte doit transmettre `available = false` et abandonner la valeur du canal de communication précédent.

Pour SSH, Telnet, série, etc., la valeur n'est transmise que lorsque la couche de connexion peut l'obtenir. Comme Win32 PTY ne dispose pas d'API d'obtention, Auto est utilisé sans avoir obtenu la valeur. La commande permettant de modifier la valeur dans le pilote POSIX et de vérifier les octets reçus est `make test-tty-erase`.

## Encodage des caractères et octets bruts

L'encodage des caractères par défaut est UTF-8. Avec le décodeur standard, les caractères reçus incomplets deviennent U+FFFD à la fin de l'entrée.

Lorsque vous utilisez un autre encodage des caractères, veuillez enregistrer le convertisseur avec `boxrig_terminal_set_encoding_hooks()` après la génération du terminal. La conversion avec `BOXRIG_ENCODING_FIELDS` s'applique au corps du texte et aux titres. Les URI et les données d'image conservent leur encodage d'origine. Pour la conversion de l'ensemble de la connexion, comme lorsque la séquence de contrôle doit également être représentée dans l'encodage des caractères de l'interlocuteur, utilisez `BOXRIG_ENCODING_STREAM`.

Le convertisseur conserve l'état de réception, de titre et d'envoi du côté de l'application. Le callback réserve la destination avec `boxrig_encoding_reserve()`, puis fait avancer l'état, et renvoie le nombre réel de octets écrits. Avec `received`, il est possible d'observer les octets reçus après conversion, y compris la séquence de contrôle. Lors d'un échange pendant la connexion, il traite les entrées en attente de la session, appelle `boxrig_terminal_finish_input()` et `boxrig_terminal_finish_encoding_output()`, envoie le reste de la sortie, puis se réinscrit. Avant la sauvegarde du point de contrôle, il se désinscrit également selon la même procédure.

Dans une compilation dédiée à UTF-8, spécifiez `CPPFLAGS=-DBOXRIG_FEATURE_ENCODING_HOOKS=0`. Lors de l'intégration d'un convertisseur, consultez l'exemple d'enregistrement C99, ainsi que les procédures d'entrée séparée, d'attente d'envoi et d'échange en cours de connexion. [Connecter un convertisseur d'encodage des caractères au terminal](./encoding-hooks.md)

Transmettez un UTF-8 complet à `send_text()`. Si la chaîne de caractères est invalide ou incomplète, aucune chaîne n'est ajoutée et une erreur est retournée. Pour les séquences de contrôle converties ou les séquences de contrôle personnalisées, utilisez `send_bytes()`. Pour la conversion au niveau des champs, les données de réponse aux requêtes et les données d'images sont transmises telles quelles. Au niveau du flux, les séquences de contrôle générées par le terminal passent également par le crochet d'envoi.

[Exemple d'encodage des caractères](../../examples/core/encoding.c) peut être créé avec `make example-encoding`. Dans cet exemple, la chaîne de caractères UTF-8 `日本語` est transmise octet par octet, et le contenu de la cellule ainsi que de la file d'envoi est vérifié.

## Espace insuffisant et fin de réception

`WOULD_BLOCK` de l'envoi correspond à un état où une nouvelle tentative est possible si de l'espace est libéré dans la file d'envoi. `LIMIT_EXCEEDED` dépasse la limite pour une seule opération. Le calcul se fait sur la longueur après conversion des sauts de ligne et de l'encodage des caractères, et seule une partie d'une opération n'est jamais ajoutée.

En réception, vérifiez le nombre d'octets consommés par `feed()` et conservez le reste. Les caractères inachevés et les séquences de contrôle sont reportés à la prochaine invocation. Une fois la réception terminée, appelez `finish_input()` et traitez le dernier caractère inachevé. Le simple fait du supprimer n'ajoute pas le caractère final à l'écran.

Lorsque vous utilisez la [session](./sessions.md), après la fermeture du canal de communication, poursuivez la réception restante et le traitement de terminaison, puis notifiez `peer_closed`.

[sommaire de la documentation](./index.md)
