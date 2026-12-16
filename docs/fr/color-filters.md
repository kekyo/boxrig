# Corriger la couleur pour chaque vue

[English](../en/color-filters.md) · [العربية](../ar/color-filters.md) · [Español](../es/color-filters.md) · Français · [हिन्दी](../hi/color-filters.md) · [日本語](../ja/color-filters.md) · [한국어](../ko/color-filters.md) · [Português](../pt/color-filters.md) · [Русский](../ru/color-filters.md) · [简体中文](../zh-CN/color-filters.md)

L'utilisation de la correction des couleurs de boxrig UI permet d'afficher simultanément le même terminal en couleurs normales et en contraste élevé. Il s'agit d'une fonctionnalité qui modifie les couleurs de rendu propres à chaque vue, sans modifier les caractères ni les couleurs conservés par boxrig core.

## Ce que permet la correction des couleurs

Vous pouvez modifier la couleur en fonction de l'objet à rendre, comme la cellule, l'arrière-plan, le curseur, les cadres de sélection ou de recherche, l'effet hover des liens, l'IME, etc. Les caractères, les attributs et le texte principal à copier ne changent pas. L'alpha de l'arrière-plan, les images Kitty et les pixels des caractères colorés eux-mêmes ne font pas l'objet de ce réglage.

## Enregistrer une fonction de correction

Voici un exemple de modification de la couleur des caractères d'une cellule et d'un IME en blanc. `white_text()` est le callback qui choisit la couleur, et `use_white_text()` est la fonction qui l'enregistre dans une vue UI déjà créée. Même après l'enregistrement, veuillez poursuivre le traitement normal des frames dans l'application.

```c
#include <boxrig/ui.h>

static boxrig_ui_color_filter_result white_text(
    const boxrig_ui_color_filter_input *input, void *context)
{
    (void)context;
    /* Keep the original colors for targets that are not changed below. */
    boxrig_ui_color_filter_result colors =
        boxrig_ui_color_filter_result_default(input);

    if (input->target == BOXRIG_UI_COLOR_CELL ||
        input->target == BOXRIG_UI_COLOR_IME)
        colors.foreground = (boxrig_rgb){255, 255, 255};
    return colors;
}

boxrig_ui_status use_white_text(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_color_filter(view, white_text, NULL);
}
```

Lorsque le traitement normal du cadre se poursuit, la couleur d'avant-plan concernée devient blanche. Tout d'abord, la fonction default reçoit la couleur d'origine, puis seule l'entrée que l'on souhaite modifier est écrasée. Les caractères dotés de l'attribut de masquage ne sont jamais affichés par correction.

## Couleurs du texte, de l'arrière-plan et du curseur

Les entrées comprennent la couleur d'origine résolue, l'origine de la couleur, les attributs, ainsi que l'état de sélection et de focus. RGB est du sRGB non multiplié par l'alpha. La `background_opacity` de la cellule reçoit une valeur à laquelle a été appliqué le [mode d'arrière-plan de cellule](./background.md#rendre-opaque-uniquement-larrière-plan-de-la-cellule-spécifié) de la vue. L'alpha et l'origine de la couleur ne peuvent pas être modifiés par la fonction de correction. Étant donné que l'inversion, etc., ont déjà été appliquées, veuillez ne pas réappliquer la même inversion du côté de la correction.

Lorsque vous souhaitez atténuer uniquement une plage de caractères spécifique, vous pouvez spécifier `COLOR_TAG` et `color_tag` de l'annotation de texte. La même valeur est transmise à `annotation_color_tag` de l'entrée de correction de la cellule, ce qui permet d'effectuer l'ajustement tout en conservant la couleur d'arrière-plan d'origine et l'inversion. Le tag est également inclus dans l'entrée du cache des couleurs et vaut 0 pour les objets de rendu autres que les cellules. Pour n'ajouter qu'un soulignement tout en conservant une double ligne spécifiée par le terminal, utilisez conjointement `UNDERLINE_STYLE` et `UNDERLINE_FALLBACK`. Le soulignement de l'annotation n'est appliqué qu'aux caractères qui n'avaient pas de soulignement d'origine. Avec un rendeur personnalisé, vous pouvez obtenir le même résultat avec `boxrig_ui_annotation_underline_style()`.

Si la configuration fait en sorte que le soulignement suive la couleur d'arrière-plan, le problème est résolu en conséquence avec la couleur d'arrière-plan retournée. Pour le réglage du curseur et du cadre, il est également possible de se référer à la couleur de la cellule de fond déjà corrigée. La phase du clignotement n'est pas transmise à la fonction de correction. En cas de variation uniquement de la phase, la couleur déjà corrigée est réutilisée.

## Mise à jour et libération des paramètres

Si les entrées et les paramètres sont identiques, veuillez concevoir la fonction pour qu'elle renvoie le même résultat. Le nombre d'appels ni leur ordre ne sont garantis. Elle n'est pas adaptée à un usage où le résultat serait modifié par un état externe non notifié ou par l'heure actuelle.

Le contexte appartient à l'application. Si son contenu est modifié, demandez un recalcul avec `boxrig_ui_view_invalidate_colors()`. La désactivation s'effectue avec `set_color_filter(view, NULL, NULL)`. Conservez le contexte jusqu'à la fin de la désactivation ou de la destruction de la vue. Pendant le callback, n'actualisez, ne réalisez pas de rendu et ne détruisez pas la même vue ou le même modèle.

## Utilisation et limitations avec le rendu propriétaire

Dans le rendeur propriétaire, la couleur d'affichage d'origine est résolue via `boxrig_ui_color_resolve_cell()`, les états tels que la sélection sont synchronisés, puis les valeurs sont transmises à `boxrig_ui_view_resolve_colors()`. Le résultat est conservé avec le traitement de rendu correspondant et n'est pas réinjecté dans la prochaine entrée de correction.

Dans [exemple exécutable](../../examples/ui/color_filter.c), vous pouvez choisir le noir et blanc en fonction de la luminosité d'arrière-plan, et vérifier la mise à jour et le retrait des paramètres. Vous vérifierez également que la couleur enregistrée dans la cellule de core ne change pas. Lorsque la quantité conservée dépasse la limite de configuration, ou en cas de réentrée pendant la correction, considérez cela comme une erreur.

[API de correction des couleurs](../../include/boxrig/ui/color.h), [API de vue](../../include/boxrig/ui/view.h), [sommaire de la documentation](./index.md)
