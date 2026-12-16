# Connecter l'entrée et l'IME

[English](../en/input-ime.md) · [العربية](../ar/input-ime.md) · [Español](../es/input-ime.md) · Français · [हिन्दी](../hi/input-ime.md) · [日本語](../ja/input-ime.md) · [한국어](../ko/input-ime.md) · [Português](../pt/input-ime.md) · [Русский](../ru/input-ime.md) · [简体中文](../zh-CN/input-ime.md)

En utilisant les composants standard de boxrig UI, il est possible de contrôler un terminal au moyen de touches et de la souris, ainsi que d'afficher le texte en cours de composition et les suggestions d'un IME. La réception des entrées provenant du système d'exploitation est assurée par les composants, et boxrig core convertit ces entrées en une séquence d’octets à envoyer adaptée au mode du terminal. L'application transmet ensuite cette séquence d’octets à l'interlocuteur de communication, par exemple au sein d'une session.

Lorsque vous créez un chemin d'entrée personnalisé, connectez les entrées de touches normales, les chaînes de caractères confirmées et le collage en les distinguant. Après avoir décrit l'entrée de terminal normale, nous décrivons la connexion à un document éditable dont l'application possèdu corps.

## Réception des touches, de la souris et du collage

Les événements clavier reçus de manière propre sont transmis au core via `boxrig_key_event`, et les événements souris via `boxrig_mouse_event`. La fonction suivante ajoute du `日本語` déjà validé à la file d'envoi du terminal créé. Il s'agit d'un exemple d'appel depuis la réception d'entrées propres. Il n'est pas nécessaire de l'appeler en surcharge sur des entrées déjà traitées par les composants standard.

```c
#include <boxrig/terminal.h>

boxrig_status commit_text(boxrig_terminal *terminal)
{
    const char text[] = "日本語";
    return boxrig_terminal_send_text(terminal, text, sizeof(text) - 1);
}
```

En cas de réussite, il est ajouté à la file d'envoi. Le texte `日本語` n'est pas affiché directement sur l'écran. Ce qui est reçu et renvoyé par la destination de communication s'affiche à l'écran. Si c'est `WOULD_BLOCK`, après avoir poursuivi l'envoi, veuillez réessayer la même entrée de confirmation une seule fois.

La collage utilise les étapes BEGIN, CHUNK et END. Chaque chunk doit contenir des caractères UTF-8 complets. Les paramètres de saut de ligne pour la copie-collage natifs ainsi que pour l'envoi et la réception sont regroupés dans [Paramètres d'envoi et de réception](./terminal-io.md).

## Afficher le texte en cours de composition et les propositions

Le texte en cours de composition est superposé à l'affichage sous forme de composition. En effet, s'il est écrit dans une cellule du terminal, il devient impossible du distinguer de la sortie provenant du destinataire de la communication. Les composants standard ajustent également l'affichage du curseur ainsi que la position des suggestions en fonction de l'IME. Dans les suggestions intégrées au terminal de fcitx 4, le texte en cours de composition est affiché dans le même panneau que les suggestions.

Les politiques d'affichage des candidats sont AUTO, SYSTEM et CLIENT. Même si vous souhaitez CLIENT, l'affichage dans l'application n'est pas disponible si le canal d'entrée ne peut pas fournir de candidats. La configuration souhaitée, le véritable propriétaire du candidat et la raison seront vérifiés à partir du diagnostic.

## Sélectionner le chemin d'entrée

| Environnement | Principaux canaux d'entrée | Informations à vérifier |
| --- | --- | --- |
| X11 natif | XIM | État de connexion, propriétaire de l'entrée, propriétaire candidat |
| GTK 3/X11, GTK 3/4/Wayland | GtkIMContext, IBus direct, fcitx 5/4 direct | route, reason, direct de `get_ime_state()` |
| GTK 4/X11 | GtkIMContext | Module GTK sélectionné |
| Wayland natif | text-input du composant, IBus direct, fcitx 5/4 direct | chemin d'entrée du contexte et direct, diagnostic des composants candidats |
| Win32 | IMM, connexion TSF pour les documents éditables | capacité d'entrée, possibilité de retransformation ou d'édition |

La politique par défaut pour GTK et Wayland natif est AUTO. Pour GTK, le `GTK_IM_MODULE` explicitement spécifié et le module fcitx déjà sélectionné par GTK ont la priorité, et l'entrée est déléguée à GTK. Les environnements Wayland que GTK peut gérer font également l'objet de cette délégation. Lorsqu'une connexion directe est nécessaire, IBus et fcitx 5/4 sont détectés. X11 natif continue d'utiliser XIM.

L'option AUTO pour Wayland natif privilégie l'entrée via le composant lorsque la politique de candidat n'est pas CLIENT et que text-input-v3 version 2 est disponible. Lorsque CLIENT est explicitement spécifié, une connexion directe est recherchée. Si le chemin d'entrée est fixé à WAYLAND, cette spécification est conservée.

En mode AUTO avec connexion directe, boxrig consulte d’abord le module GTK applicable à l’hôte, puis `XMODIFIERS` et enfin l’adresse explicite. Cette adresse provient de `IBUS_ADDRESS` pour IBus et de `FCITX_DBUS_ADDRESS` pour fcitx 4. Wayland natif ne consulte pas `GTK_IM_MODULE`. Comme le nom de module `fcitx` et le paramètre `@im=fcitx` peuvent désigner les versions 4 et 5, boxrig choisit la version en vérifiant les services actifs.

Lorsqu'aucun indice n'est disponible et que plusieurs services indépendants sont en cours d'exécution, les priorités initiales sont fcitx 5, IBus et fcitx 4. Les services compatibles provenant du même fournisseur ne sont pas comptabilisés comme des doublons, et la connexion directe du système 5 est privilégiée. Même si un autre service apparaît après le choix, le mode de connexion en cours est maintenu. Aucun démon n'est lancé à des fins de détection.

L'application peut spécifier la génération avec `BOXRIG_GTK_IME_FCITX5`/`BOXRIG_GTK_IME_FCITX4` pour GTK, et `BOXRIG_WAYLAND_IME_FCITX5`/`BOXRIG_WAYLAND_IME_FCITX4` pour Wayland natif. IBus fait également l'objet d'une spécification explicite. Si le point de connexion direct spécifié n'est pas disponible, l'application n'effectue pas de basculement vers un autre point de connexion direct, mais utilise le chemin d'entrée du framework. La spécification explicite pour GTK 4/X11 est également déléguée au module correspondant de GTK. Le mode de rendu et la politique d'IME sont choisis séparément.

fcitx 4 utilise la destination correspondant au numéro d'affichage de `DISPLAY`. En l'absence de `DISPLAY`, la valeur est 0. Si `FCITX_DBUS_ADDRESS` est défini, cette adresse est privilégiée et, même en cas de valeur invalide ou d'impossibilité de connexion, aucune bascule vers une autre adresse n'est effectuée. En l'absence de spécification, fcitx 4 examine les informations de connexion et le bus de session qu'il a enregistrées. Ne transférez pas les variables d'environnement d'une autre session de connexion. [Informations de connexion de fcitx 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxconnection.c)

`direct` du diagnostic contient le mode sélectionné, l'état de connexion, le motif de la sélection, les conflits de configuration, les multiples candidats, la présence ou l'absence de services compatibles, ainsi que le nombre d'éléments de contexte de requête, d'erreur et de contexte. `CONNECTING` indique une détection ou une connexion en cours, `UNAVAILABLE` indique que le service cible n'est pas disponible. Si la valeur est `DISABLED`, la gestion est déléguée au framework. Même en `READY`, les entrées peuvent être mises en attente jusqu'à l'achèvement de la génération du contexte pour chaque destination d'entrée. Ne déterminez pas le chemin en cours d'utilisation uniquement à partir du nom de la configuration. Vérifiez route et `direct.backend`.

Le candidat client de fcitx 5 affiche les candidats de page reçus ainsi que les chaînes de caractères d'aide supérieure et inférieure. Il gère le nombre de candidats au sein d'une page, la position de sélection, ainsi que la présence ou l'absence des pages précédente et suivante, sans estimer le nombre total de candidats ni le numéro absolu de page.

Dans fcitx 4, le texte en cours de composition, le curseur, les suggestions ainsi que les informations d'aide supérieure et inférieure sont affichés dans un seul panneau de chaîne de caractères. Il est possible de sélectionner les suggestions au clavier et d'effectuer des opérations de navigation de page, de confirmation et d'annulation. L'accentuation de sélection et la mise en forme des mots des suggestions individuelles non incluses dans les notifications ne sont pas reproduites. Les chaînes de caractères des suggestions sont affichées sans être segmentées, et le nombre de suggestions pour le diagnostic est de 0. Sa propre cible de rendu utilise le format `STRING_PANEL` de `boxrig_ui_candidate_snapshot` ainsi que `panel_text`, `panel_preedit` et `panel_cursor`. La position du curseur est exprimée en octets UTF-8. [Notification de suggestions de la série 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxclient.c#L1097), [API des suggestions](../../include/boxrig/ui/candidates.h)

Dans la connexion directe Wayland de la version 4, la valeur AUTO proposée sélectionne un panneau client pouvant être rendu. La position lorsque SYSTEM est explicitement spécifiée dépend de l'UI côté système et ne garantit pas un emplacement identique dans tous les environnements. Pour l'affichage SYSTEM sous GTK 3/X11, il est possible d'utiliser un texte en cours de composition orné ainsi que les propositions système. [Gestion des coordonnées relatives dans la version 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/ui/kimpanel/kimpanel.c#L488)

Pour les deux générations, tant qu'aucun avis de candidat valide n'est reçu, le propriétaire est signalé comme NONE et le motif comme UNCONFIRMED. SYSTEM indique une délégation à l'affichage système et n'est pas une valeur garantissant que la boîte de dialogue s'affiche réellement. Comme certaines implémentations de la voie de compatibilité avec 4 de fcitx 5 ne fournissent pas de panneau de chaînes de caractères, utilisez normalement AUTO ou une spécification explicite de la série 5. [Implémentation de compatibilité avec 4 de la série 5](https://github.com/fcitx/fcitx5/blob/5.1.12/src/frontend/fcitx4frontend/fcitx4frontend.cpp#L235)

Lorsque la destination de connexion s'arrête, les textes en cours de composition et les suggestions sont effacés, et même en se reconnectant, l'affichage ancien ou les touches déjà envoyées ne sont pas réutilisés. La confirmation en cas de perte de focus dans la version 4 suit les paramètres du serveur. Les instructions d'utilisation incluses dans le panneau ne sont jamais envoyées comme texte confirmé.

Pour utiliser les candidats clients fcitx 5 sous X11, la configuration `FCITX_X11_USE_CLIENT_SIDE_UI=True` du côté du démon peut être nécessaire. Sous Wayland également, les capacités sont ajustées en fonction du compositeur et de l’environnement de panneau. Si les candidats ne s’affichent pas, veuillez vérifier les paramètres et le diagnostic du propriétaire des candidats. [Ajustement des capacités d’affichage des candidats de fcitx 5](https://github.com/fcitx/fcitx5/blob/5.1.7/src/frontend/dbusfrontend/dbusfrontend.cpp), [Guide officiel des paramètres Wayland](https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland)

## Passer le document de modification de l'application

Étant donné que le contenu affiché par le terminal est géré par le destinataire de la communication, la suppression ou le remplacement demandés par l'IME n'est pas simplement remplacé par une modification de la cellule du terminal. Dans les cas d'utilisation en tant qu'éditeur où l'application possèdu texte principal, une partie du texte principal, le curseur, la sélection, ainsi que l'ID du document et la revision sont rendus accessibles au document éditable de la vue.

`boxrig_ui_editable_document_publish_context()` copie la chaîne de caractères périphérique. La position est une position absolue en octets UTF-8, et le curseur ainsi que l'ancrage sont placés aux limites de caractères. Le texte en cours de composition n'est pas inclus dans le corps du document. Même lorsque seul le sélectionnement est modifié sans modifier le corps du document, la génération de l'état d'entrée est mise à jour séparément.

Un petit exemple d'exécution se trouve dans la [documentation d'édition pas à pas](./step-by-step/step-by-step-ui.md). Le [en-tête public](../../include/boxrig/ui/editable.h) indique la capacité, les limites, ainsi que les conditions de conservation de l'état précédent en cas d'échec.

## Traitement de la confirmation et de la retransformation

Dans l'édition synchronisée, le callback propriétaire de l'application applique une seule fois le remplacement demandé et accepte la nouvelle revision. En cas d'échec, le corps du texte n'est pas modifié. Ne pas attendre des opérations d'E/S, ne pas créer de boucles d'événements imbriquées, et ne pas modifier ni annuler la vue à l'intérieur du callback.

Lors de la retransformation, l'ID de document cible, la revision et la sélection sont fixés avant de poursuivre la requête. L'application extrait la requête de substitution retournée, puis la traite en l'appliquant, en la rejetant ou en la remplaçant par une requête antérieure. Ne traitez pas par application sur le document actuel une requête dont le corps ou l'état d'entrée a changé en cours de route.

L'envoi vers un terminal normal et le remplacement du document édité diffèrent quant à la destination à laquelle la confirmation est transmise. Il est nécessaire de ne pas acheminer une même confirmation vers les deux.

Sous Win32, même si la publication de documents périphériques et la retransformation de la sélection sont connectées, la confirmation normale de l'IME est envoyée vers PTY. La simple inscription d'un callback commun d'édition synchronisée ne modifie pas cette destination de confirmation. Veuillez vérifier les différences entre les chemins d'entrée dans le [tableau de correspondance de l'IME](./reference/platform-support.md#ime--notifications--presse-papiers--accessibilité).

## Vérifier les contraintes propres à chaque environnement

La capacité à obtenir une chaîne de caractères périphérique, à effectuer une édition synchrone et à effectuer une retransformation sont chacune une capacité distincte. Veuillez vérifier que l'API native, l'IME, le chemin d'entrée et le propriétaire de l'édition côté application sont tous présents.

Le point d'entrée des conditions de prise en charge est [Compatibilité](./compatibility.md#chaîne-de-caractères-périphérique-de-lime-et-édition-synchronisée). Le choix au moment de l'exécution est [Terminal associé](./boxrig_term.md). Lorsque l'on termine tout en conservant des entrées en attente de traitement ou le presse-papiers, on désactive les destinations de notification conformément à [Durée de vie et terminaison](./architecture.md#droits-de-propriété-et-terminaison).

[sommaire de la documentation](./index.md)
