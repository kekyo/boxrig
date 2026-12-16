# Faire clignoter les caractères et le curseur

[English](../en/blinking.md) · [العربية](../ar/blinking.md) · [Español](../es/blinking.md) · Français · [हिन्दी](../hi/blinking.md) · [日本語](../ja/blinking.md) · [한국어](../ko/blinking.md) · [Português](../pt/blinking.md) · [Русский](../ru/blinking.md) · [简体中文](../zh-CN/blinking.md)

Dans boxrig UI, il est possible d'activer le clignotement des caractères et du curseur, ou de modifier l'intervalle de chacun. Comme les paramètres sont propres à chaque vue, le même terminal peut être affiché simultanément sur une vue avec clignotement et sur une vue avec affichage fixe.

Dans les composants standard, le runtime d'animation partagé au sein du même cycle UI gère l'horloge et la prochaine notification. Le rendeur personnalisé dispose également d'une API permettant d'avancer manuellement l'horloge.

## Activer le clignotement

La fonction suivante modifie la durée d'affichage du curseur à 600 ms et la durée de non-affichage à 400 ms. Elle transmet la vue UI déjà connectée au runtime d'animation, puis poursuit le traitement normal des événements et des frames. Pour la préparation du runtime, consultez [Connexion aux composants standard](#se-connecter-aux-composants-standard). Pour faire avancer vous-même l'horloge, consultez [Connexion au traitement d'attente](#se-connecter-au-traitement-dattente-personnalisé).

```c
#include <boxrig/ui.h>

boxrig_ui_status set_cursor_timing(boxrig_ui_view *view)
{
    boxrig_ui_blink_config blink = boxrig_ui_blink_config_default();
    blink.cursor.visible_milliseconds = 600;
    blink.cursor.hidden_milliseconds = 400;
    return boxrig_ui_view_set_blink_config(view, &blink);
}
```

Lorsque le terminal et le style spécifient un curseur en clignotement, l'affichage et le masquage alternent à cet intervalle. Pour les caractères, SGR 5 correspond à lent, SGR 6 à rapide et SGR 25 à désactivé. Désactiver le clignotement fixe les caractères et le curseur, mais ne désactive pas le masquage explicitement indiqué par le terminal.

## Intervalle et comportement lors du focus

Par défaut, le clignotement des caractères et du curseur est activé. Pour slow et le curseur, cela correspond à 500 ms chacun. Pour rapid, à 150 ms chacun. Chaque durée doit être un nombre positif, et la somme des éléments du couple doit rester inférieure à `uint64_t`.

Le curseur retourne à la phase d'affichage lorsqu'il est déplacé, lors de l'entrée locale ou lors du retour du focus. Lorsqu'il perd le focus, il fixe l'affichage. Le clignotement des caractères se poursuit indépendamment du focus et s'arrête lorsque la vue est masquée. Lorsqu'il est réaffiché, il reprend à partir de la phase d'affichage.

Dans la phase de masquage des caractères, les caractères, les soulignements et les traits d'effacement disparaissent. L'arrière-plan, les images, les cadres de sélection ou de recherche, ainsi que le texte à copier restent inchangés.

## Se connecter aux composants standard

| Environnement | Méthode de connexion |
| --- | --- |
| X11 | Créer un adapter avec `boxrig_x11_animation_poll_create()` et le passer à `animation_runtime` de la config |
| Wayland | Utiliser `boxrig_wayland_animation_poll_create()` de la même manière |
| GTK 3/4 | Le widget se connecte automatiquement au contexte principal du thread de création |
| Win32 | Le composant se connecte automatiquement aux notifications du thread UI créé |

Sous X11 et Wayland, une génération qui ne passe pas le runtime tout en gardant le clignotement activé est `UNAVAILABLE`. Lorsque vous n'utilisez pas le clignotement, comme dans le premier exemple de chaîne de caractères fixe, vous pouvez désactiver à la fois text et cursor dans les paramètres de génération.

Le runtime est obtenu depuis l’adaptateur poll via `boxrig_ui_animation_poll_runtime()`. Juste avant l’attente, la prochaine échéance est répercutée dans timeout au moyen de `prepare_wait()`, puis le traitement est effectué via `dispatch()` après l’attente. Il est partagé entre plusieurs composants, et l’adaptateur est libéré après avoir détruit tous les composants.

## Se connecter au traitement d'attente personnalisé

Le scheduler propriétaire implémente l'obtention de l'heure, la réservation unique avec échéance absolue, ainsi que l'annulation. Aucun dispatch synchrone n'est appelé pendant la réservation, et les notifications sont acheminées vers le thread UI propriétaire. La génération de la réservation est retournée telle quelle, et les notifications d'annulation ne sont traitées qu'après vérification de l'existence d'une inscription en cours.

L'[exemple d'horloge manuelle](../../examples/ui/animation_manual.c) vérifie l'état en transmettant la même heure monotone au core et à la vue. Si vous n'êtes pas connecté à un runtime partagé, récupérez les délais tant pour le clignotement de la vue que pour l'animation d'images et le rendu synchronisé du core, puis appliquez le délai minimal au mode d'attente.

```sh
make build/tests/animation-scheduler-example build/tests/animation-manual-example
build/tests/animation-scheduler-example
build/tests/animation-manual-example
```

Dans [l'exemple de scheduler partagé](../../examples/ui/animation_scheduler.c), vous pouvez vérifier le traitement de deux vues, d'une longue pause, de la dissimulation et d'anciennes notifications.

## Durée de vie de l'horloge et gestion en cas d'échec

Utilisez des horodatages absolus en millisecondes fournis par une horloge monotone. Répéter la même valeur n’a aucun effet. Une valeur inférieure provoque une erreur. Après une longue pause, le clignotement passe directement à la phase courante sans rejouer les cycles écoulés.

Lorsqu'une tentative est faite de mettre à jour un terminal ou une vue connecté à un runtime partagé depuis un autre runtime ou depuis une horloge manuelle, l'état est `BUSY`. En cas d'échec de la réservation lors d'un changement de configuration, la configuration et la réservation précédentes sont conservées. En cas d'échec d'une réservation en cours d'exécution, veuillez vérifier l'état du runtime ainsi que le diagnostic du composant.

Lors de la terminaison, déconnectez le destinataire de notification, retirez la vue, puis libérez le runtime. N'envoyez pas de notification différée vers un pointeur déjà détruit.

[API d'animation](../../include/boxrig/ui/animation.h), [API de clignotement](../../include/boxrig/ui/blink.h), [sommaire de la documentation](./index.md)
