# Index de l'API publique

[English](../../en/reference/api.md) · [العربية](../../ar/reference/api.md) · [Español](../../es/reference/api.md) · Français · [हिन्दी](../../hi/reference/api.md) · [日本語](../../ja/reference/api.md) · [한국어](../../ko/reference/api.md) · [Português](../../pt/reference/api.md) · [Русский](../../ru/reference/api.md) · [简体中文](../../zh-CN/reference/api.md)

Vous pouvez rechercher les en-têtes publics en fonction des opérations que vous souhaitez effectuer, telles que l'interprétation de la sortie du terminal, la recherche de chaînes de caractères ou l'intégration dans une fenêtre. Pour les traitements ne faisant pas appel à l'écran ou pour un rendu personnalisé, utilisez boxrig core. Pour le rendu et la réception des entrées spécifiques à chaque environnement, utilisez boxrig UI. L'API publique est en C99 et peut également être appelée depuis C++.

Pour le code et les résultats minimaux, veuillez consulter [l'exemple d'implémentation du README](../../../README_fr.md#exemples-dintégration). Pour les relations entre objets, veuillez consulter [les concepts de base](../architecture.md). Ci-dessous se trouve un index par usage. Les conditions de chaque API peuvent être consultées dans les commentaires en en-tête des pages liées.

## Communication avec le core

| Utilisation | En-tête public | Guide |
| --- | --- | --- |
| Sélection des fonctionnalités du core, valeurs de configuration du SDK distribué | [config.h](../../../include/boxrig/config.h) | [Définitions des fonctionnalités et valeurs par défaut](../core-features.md#définition-des-fonctionnalités-et-valeurs-par-défaut) |
| Génération du terminal, analyse, cellule, historique de défilement, envoi, requête hôte | [terminal.h](../../../include/boxrig/terminal.h) | [core étape par étape](../step-by-step/step-by-step-core.md) |
| Conversion de l'encodage des caractères, réservation de sortie, notification de réception après conversion | [terminal.h](../../../include/boxrig/terminal.h) | [Enregistrement et basculement des convertisseurs](../encoding-hooks.md) |
| Chaîne de caractères, sélection, recherche, surveillance, reconnaissance, image, horloge | [terminal.h](../../../include/boxrig/terminal.h) | [Chaîne de caractères](../text.md), [Spécifications d'image](./graphics.md) |
| Expression régulière pour une chaîne de caractères arbitraire, capture, validation du nom avant la correspondance | [regex.h](../../../include/boxrig/regex.h) | [expression régulière](../regex.md) |
| Session de communication non bloquante | [session.h](../../../include/boxrig/session.h) | [session](../sessions.md) |
| fd POSIX et PTY | [posix.h](../../../include/boxrig/posix.h) | [session](../sessions.md) |
| Communication Win32 et PTY | [session.h](../../../include/boxrig/win32/session.h), [pty.h](../../../include/boxrig/win32/pty.h) | [Win32](../platforms/win32.md) |

Lors de l'affichage du texte principal d'un terminal, il est possible d'obtenir la position de fin du texte principal d'une ligne logique à l'aide de `boxrig_text_fragment_view.projected_end_column`, retournée par `boxrig_terminal_get_text_fragment()`. Cette valeur correspond au numéro de colonne de la ligne logique, inclut l'espace final affiché sous forme de caractère, et n'inclut pas les cellules effacées. Pour chaque ligne physique séparée par la saut de ligne automatique, la même position de fin du texte principal de la ligne logique est retournée.

Sur une ligne logique disposant d’un espace libre après le texte, lorsque vous sélectionnez par défaut la cellule immédiatement suivant le texte, vous pouvez sélectionner le saut de ligne entre cette cellule et la ligne logique suivante. Si vous sélectionnez jusqu’au saut de ligne, LF (`\n`) est inséré dans la copie. Si vous ne sélectionnez que le saut de ligne, seul LF est inséré. Le remplissage et le contour de la sélection ne s’étendent pas aux cellules inutilisées situées après le texte. La zone d’une sélection rectangulaire est traitée indépendamment de cette règle de sélection par défaut.

## Interface utilisateur et saisie

| Utilisation | En-tête public | Guide |
| --- | --- | --- |
| Synchronisation des modèles et des modifications | [ui.h](../../../include/boxrig/ui.h) | [Concepts de base](../architecture.md) |
| Vue, disposition, cadre, composant commun | [view.h](../../../include/boxrig/ui/view.h), [component.h](../../../include/boxrig/ui/component.h) | [Étapes UI](../step-by-step/step-by-step-ui.md) |
| Clés, raccourcis, collage | [input.h](../../../include/boxrig/ui/input.h), [shortcut.h](../../../include/boxrig/ui/shortcut.h), [input_text.h](../../../include/boxrig/ui/input_text.h) | [Paramètres d'envoi et de réception](../terminal-io.md) |
| Texte en cours de composition, candidats et documents éditables de l'IME | [composition.h](../../../include/boxrig/ui/composition.h), [candidates.h](../../../include/boxrig/ui/candidates.h), [editable.h](../../../include/boxrig/ui/editable.h) | [Entrée et IME](../input-ime.md) |
| Diagnostic du mode d'IME direct, de l'état de connexion et des raisons de sélection | [ime.h](../../../include/boxrig/ime.h) | [Sélection du chemin d'entrée](../input-ime.md#sélectionner-le-chemin-dentrée) |
| Polices et disposition des caractères | [text_layout.h](../../../include/boxrig/ui/text_layout.h) | [Polices et disposition](../fonts-and-layout.md) |
| Horloge, clignotement, veille | [animation.h](../../../include/boxrig/ui/animation.h), [blink.h](../../../include/boxrig/ui/blink.h), [animation_poll.h](../../../include/boxrig/ui/animation_poll.h) | [clignotement](../blinking.md) |
| Couleur, image d'arrière-plan, curseur, sélection, barre | [color.h](../../../include/boxrig/ui/color.h), [image.h](../../../include/boxrig/ui/image.h), [decoration.h](../../../include/boxrig/ui/decoration.h), [scrollbar.h](../../../include/boxrig/ui/scrollbar.h) | [arrière-plan](../background.md), [décoration](../decorations.md), [barre](../scrollbars.md) |

## Composants par environnement

| Environnement | En-têtes publics et description |
| --- | --- |
| X11 | [x11.h](../../../include/boxrig/x11.h), [component.h](../../../include/boxrig/x11/component.h), [Guide d'intégration](../platforms/x11.md) |
| GTK 3 | [gtk3.h](../../../include/boxrig/gtk3.h), [terminal_widget.h](../../../include/boxrig/gtk3/terminal_widget.h), [Guide d'intégration](../platforms/gtk.md) |
| GTK 4 | [gtk4.h](../../../include/boxrig/gtk4.h), [terminal_widget.h](../../../include/boxrig/gtk4/terminal_widget.h), [Guide d'intégration](../platforms/gtk.md) |
| Wayland natif | [wayland.h](../../../include/boxrig/wayland.h), [Guide d'intégration](../platforms/wayland.md) |
| Win32 | [win32.h](../../../include/boxrig/win32.h), [component.h](../../../include/boxrig/win32/component.h), [Guide d'intégration](../platforms/win32.md) |

Les adaptateurs d'entrée, les requêtes de l'hôte et les détails de la transparence de chaque environnement se trouvent également dans le même répertoire. Même si une interface commune dispose de fonctions de configuration, il n'est pas garanti que tous les environnements implémentent la même fonctionnalité. Veuillez vérifier dans [Compatibilité par environnement](./platform-support.md).

## Module d'ajout de rendu, de notifications et d'arrière-plan

OpenGL utilise [opengl.h](../../../include/boxrig/render/opengl.h) et [runtime.h](../../../include/boxrig/render/runtime.h), et Direct3D 11 utilise [d3d11.h](../../../include/boxrig/render/d3d11.h). Pour les différences entre les sous-fenêtres par environnement et les renderer qui écrivent vers une cible de rendu empruntée, veuillez consulter [mode de rendu](../renderers.md).

Les notifications sont connectées via [notification.h](../../../include/boxrig/ui/notification.h), [notification_dispatch.h](../../../include/boxrig/ui/notification_dispatch.h) et [freedesktop.h](../../../include/boxrig/notification/freedesktop.h). Les effets d'arrière-plan utilisent [background_effect.h](../../../include/boxrig/ui/background_effect.h) ainsi que les providers de chaque environnement. La manière d'utiliser ces fonctionnalités est décrite dans [Intégration avec l'hôte](../host-integration.md) et [Arrière-plan](../background.md).

## Comment lire l'API et codes de résultat

Les définitions publiques se trouvent dans `include/boxrig/`. Les commentaires de chaque en-tête décrivent les arguments, la valeur de retour, la durée de prêt et l'état en cas d'échec. Il n'est pas nécessaire de référencer les en-têtes internes depuis une application.

`boxrig_status` du core est traité comme suit. Les API par environnement disposent de types de résultat et de diagnostics dédiés. Ne procédez donc pas à une conversion en supposant que les valeurs numériques sont identiques.

| État | Gestion par l'appelant |
| --- | --- |
| OK | Le traitement est terminé. |
| INVALID_ARGUMENT | Vérifiez la combinaison d'arguments et de paramètres. |
| OUT_OF_MEMORY, LIMIT_EXCEEDED | Vérifiez le manque de mémoire et le dépassement de la limite de configuration. |
| WOULD_BLOCK | Avancez la file d'attente, etc., puis réessayez les éléments non traités conformément au contrat. |
| INCOMPLETE | Le résultat de reconnaissance actuel est incomplet. Obtenez-le après avoir effectué le balayage ou un nouveau balayage. |
| STALE | La position ou la plage conservée est obsolète. Récupérer à nouveau |
| BUSY | Un autre propriétaire ou un traitement en cours est présent |

Dans `feed()`, on vérifie à la fois l'état et le nombre d'octets consommés. Lorsque l'événement d'envoi est `WOULD_BLOCK`, l'ensemble de cet événement est réessayé. Des exemples de cette différence se trouvent dans [Paramètres d'envoi et de réception](../terminal-io.md) et [Session](../sessions.md).

## Droits de propriété et guides associés

Le terminal, le modèle et la vue générés sont d'abord détruits par la partie qui les a empruntés. En général, l'ordre est vue, modèle, terminal. Les display externes, la fenêtre parente, le contexte GL et le dispositif D3D sont conservés jusqu'à la fin de leur contrat d'emprunt respectif.

Les pointeurs retournés depuis les cellules ou les requêtes de l'hôte ne sont pas nécessairement valides après les modifications suivantes. Pour les chaînes de caractères conservées sur une longue période, utilisez des snapshots, et pour les requêtes asynchrones, respectez l'ordre d'achèvement, d'annulation et de suppression. La durée de vie concrète est expliquée dans [Concepts de base](../architecture.md), [Chaînes de caractères](../text.md) et [Intégration avec l'hôte](../host-integration.md).

[Table des matières du document](../index.md)
