# Modifier l'apparence du curseur et de la sélection

[English](../en/decorations.md) · [العربية](../ar/decorations.md) · [Español](../es/decorations.md) · Français · [हिन्दी](../hi/decorations.md) · [日本語](../ja/decorations.md) · [한국어](../ko/decorations.md) · [Português](../pt/decorations.md) · [Русский](../ru/decorations.md) · [简体中文](../zh-CN/decorations.md)

Dans boxrig UI, il est possible de modifier le curseur en une fine barre verticale ou de colorer la sélection. Comme la forme et la couleur peuvent être spécifiées pour chaque vue, il est également possible d'afficher le même terminal avec un aspect différent. Les attributs de caractère conservés par boxrig core, ainsi que la plage elle-même à copier, ne sont pas modifiés.

## Définir le curseur

La fonction suivante transforme le curseur en barre verticale et arrête son clignotement. En passant la vue UI déjà créée et en poursuivant le traitement normal des frames, l'apparence change. Pour la création et le rendu de la vue, veuillez consulter [guide pas à pas pour l'UI](./step-by-step/step-by-step-ui.md).

```c
#include <boxrig/ui.h>

boxrig_ui_status use_steady_bar(boxrig_ui_view *view)
{
    boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
    style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
    style.blink = BOXRIG_UI_CURSOR_BLINK_STEADY;
    style.line_width_dip = 2.0f;
    return boxrig_ui_view_set_cursor_style(view, &style);
}
```

Après le rendu normal, le curseur logiquement affichable devient une barre verticale de 2 DIP. L'épaisseur de la ligne est arrondie en pixels en fonction des DPI et du facteur de mise à l'échelle de sortie, puis contenue dans la plage de la cellule. Les conditions d'occultation du curseur depuis le terminal, de suppression par l'IME et liées au focus restent actives.

## Modifier le mode de remplissage en fonction du focus

Pour les boîtes pleines, les boîtes verticales et les boîtes soulignées, spécifiez respectivement BLOCK, BAR et UNDERLINE. Lorsque `presentation` est réglé sur FOCUSED, la boîte est remplie tant que le focus d’entrée est présent, et un contour de même forme est dessiné lorsque le focus est perdu. Veuillez notifier le focus à `boxrig_ui_view_set_focused()`. Dans les widgets standard de boxrig, la notification est effectuée automatiquement.

```c
boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
style.presentation = BOXRIG_UI_CURSOR_PRESENTATION_FOCUSED;
style.box_width_dip = 4.0f;
style.line_width_dip = 1.0f;
style.blink = BOXRIG_UI_CURSOR_BLINK_ENABLED;
boxrig_ui_view_set_cursor_style(view, &style);
```

`box_width_dip` correspond à la largeur du boîtier vertical et à la hauteur du boîtier souligné, tandis que `line_width_dip` correspond à la largeur du contour. Les valeurs par défaut sont 4 DIP et 1 DIP. On arrondit aux pixels en fonction des DPI et du facteur d'agrandissement de la sortie, puis on place le tout à l'intérieur de la cellule. La position du boîtier est l'extrémité gauche ou l'extrémité inférieure de la cellule. Sur une cellule petite, il n'y a plus de place pour l'effet creux, et le contour s'affiche de la même manière que le remplissage. Pour remplir toujours, choisissez FILL. Pour dessiner toujours un contour, choisissez OUTLINE.

Le clignotement n'a lieu que tant que le focus est présent. Lorsqu'il revient, il commence depuis la phase d'affichage. Même si le clignotement est réglé sur STEADY, le remplissage reste actif. Les instructions de masquage provenant du terminal ainsi que la suppression pendant la conversion IME ont la priorité, quel que soit le motif. Le remplissage du full box est superposé avec une couleur permettant de lire les caractères, et les caractères effacés par l'attribut de masquage ou par le clignotement des caractères ne sont pas affichés.

La largeur de la forme en bloc est ajustée au nombre de colonnes occupées par le caractère à cette position. Pour les caractères à largeur complète, elle couvre 2 cellules. Même lorsque le curseur est déplacé vers la seconde moitié des cellules, l'ensemble du même caractère est couvert. Les caractères combinés et les émojis composés sont également traités comme un seul caractère cohérent conservé par le terminal. Pour les caractères à largeur réduite et les cellules vides, la largeur est de 1 cellule. La forme extérieure est identique pour le contour et le remplissage.

## Spécification de la forme depuis le terminal

Le style par défaut fait en sorte que la forme, la couleur et le clignotement suivent les spécifications du terminal. Lorsque vous utilisez les blocs, les soulignements et les barres via DECSCUSR du terminal, définissez shape sur TERMINAL.

L'affichage par défaut d'un block est le contour. Si l'on met `block_presentation` à FILL, la cellule est remplie et un texte est superposé dans une couleur lisible. Ce paramètre peut également être utilisé pour les BLOCK explicitement définis. Il n'est pas utilisé pour OUTLINE, UNDERLINE et BAR. La valeur par défaut DEFAULT de `presentation` utilise cette méthode de spécification traditionnelle. Pour les autres valeurs, `presentation` prend le pas sur `block_presentation` spécifique à chaque forme.
La couleur peut suivre celle du curseur du terminal ou être modifiée en RGB fixe.

`reset_cursor_style()` permet de revenir aux paramètres par défaut de la vue. Ce n'est pas une opération qui réinitialise l'état DECSCUSR ou OSC 12 du terminal.

## Modifier l'apparence de la sélection

Avec `boxrig_ui_selection_style`, choisissez entre le contour et le remplissage, ou les deux, et spécifiez la couleur d'arrière-plan, la couleur du texte, ainsi que la couleur et l'opacité du cadre. La valeur par défaut est un contour bleu. Cette valeur est copiée par `set_selection_style()` et peut être réinitialisée à la valeur par défaut avec `reset_selection_style()`.

L’alpha du remplissage et l’alpha du cadre sont indépendants. Vous pouvez également choisir de conserver la couleur des caractères telle quelle ou de la fixer à une couleur définie. Comme il s’agit de modifications d’affichage, la plage logique des sélections et le corps du snapshot sont conservés.

## Combinaison avec la correction des couleurs et le clignotement

Après avoir défini la couleur de la décoration, appliquez la [correction de couleur](./color-filters.md). Pour le FILL du curseur, les caractères sont dessinés à l'aide de la couleur corrigée et du fond. Le remplissage et le cadre de la sélection deviennent eux aussi respectivement des cibles de correction correspondantes.

L'activation/désactivation du clignotement ainsi que son intervalle sont gérés dans [Paramètres de clignotement](./blinking.md). Même si style exige un clignotement, si le clignotement du curseur dans la vue est désactivé, l'affichage est fixe. Les caractères masqués par concealed ou par le clignotement des caractères ne sont pas révélés par la sélection ou le remplissage du curseur.

## Modifier pour chaque vue

Même si le terminal et le modèle sont partagés, chaque vue conserve son propre style. Par exemple, vous pouvez rendre une seule vue avec des barres verticales, tandis que pour une autre vue, vous pouvez utiliser la spécification du terminal. Après modification, effectuez le rendu conformément à une requête de frame normale.

Les opérations de basculement des démos sont regroupées dans [boxrig_term](./boxrig_term.md). Pour tous les éléments de style ainsi que pour les conditions des valeurs, veuillez consulter [l'en-tête public](../../include/boxrig/ui/decoration.h).

[sommaire de la documentation](./index.md)
