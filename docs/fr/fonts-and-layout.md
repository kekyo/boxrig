# Configurer la police et la disposition de l'écran

[English](../en/fonts-and-layout.md) · [العربية](../ar/fonts-and-layout.md) · [Español](../es/fonts-and-layout.md) · Français · [हिन्दी](../hi/fonts-and-layout.md) · [日本語](../ja/fonts-and-layout.md) · [한국어](../ko/fonts-and-layout.md) · [Português](../pt/fonts-and-layout.md) · [Русский](../ru/fonts-and-layout.md) · [简体中文](../zh-CN/fonts-and-layout.md)

Dans boxrig UI, il est possible de modifier la police et la taille des caractères utilisées par le terminal, ainsi que de spécifier des polices alternatives ou des polices colorées. Lorsque les caractères sont agrandis, le nombre de lignes et de colonnes pouvant tenir dans la même fenêtre change. C'est pourquoi les dimensions réelles des cellules sont obtenues et intégrées au rendu du layout. Le contenu des caractères et la largeur des colonnes sont gérés par boxrig core, tandis que la sélection de la police et son agencement à l'écran incombent à l'UI.

## Spécifier la police et la taille du texte

La fonction suivante applique une police à chasse fixe de 16 DIP à un composant X11 existant. Poursuivez la mise en page du composant et le traitement des trames pour afficher le texte à la nouvelle taille. La structure commune `boxrig_font_specification` permet de définir la famille, le corps, la graisse, le style, l’interligne et les polices de substitution.

```c
#include <boxrig/x11.h>

boxrig_ui_status set_terminal_font(boxrig_x11_terminal_component *component)
{
    const boxrig_font_family family = {
        .name = "monospace", .name_length = 9,
        .resource_id = BOXRIG_FONT_RESOURCE_NONE
    };
    boxrig_font_specification font = boxrig_font_specification_default();
    font.families = &family;
    font.family_count = 1;
    font.size_dip = 16.0f;
    return boxrig_x11_terminal_component_set_font_specification(component, &font);
}
```

DIP est une unité basée sur 1/96 pouce. La configuration est copiée en cas de succès. En cas d'échec, la configuration précédente et les dimensions valides sont conservées. Il existe également des setters compatibles avec GTK, Wayland et Win32. Les caractères à l'écran ne changent qu'après l'achèvement de l'agencement normal et du traitement des cadres.

## Unicode et polices alternatives

Dans la cellule Unicode par défaut, le core conserve les groupes de caractères et la largeur de colonne en se basant sur Unicode 18.0.0, et l'UI sélectionne les glyphes parmi les polices disponibles. Sur une connexion utilisant UTF-8, le texte multilingue peut être traité avec le décodeur standard. Lorsque le partenaire de communication utilise un autre encodage des caractères, veuillez enregistrer un convertisseur adapté à la connexion. [Utilisation du convertisseur d'encodage des caractères](./encoding-hooks.md)

Comme pour « ① », un caractère qui peut être traité aussi bien dans une colonne que dans deux colonnes en Unicode est appelé caractère à largeur ambiguë. Choisissez la largeur avec `boxrig_terminal_config.ambiguous_width` lors de la génération du terminal. La valeur par défaut est `BOXRIG_AMBIGUOUS_WIDTH_NARROW`, soit une seule colonne. Pour fixer à deux colonnes, spécifiez `BOXRIG_AMBIGUOUS_WIDTH_WIDE`. Si la largeur dépend de la police, spécifiez `BOXRIG_AMBIGUOUS_WIDTH_FONT`.
En mode dépendant de la police, le nombre de colonnes est déterminé à partir de la largeur d'espacement de la police réellement utilisée. La largeur d'espacement correspond à la distance parcourue pour passer au caractère suivant. Les polices alternatives ainsi que le gras et l'italique sont également pris en compte dans la mesure. Cette largeur est utilisée de manière commune pour le rendu, le curseur, le saut de ligne et la sélection. Elle doit être spécifiée en cohérence avec la largeur attendue par l'application de destination. Pour les critères de classification, veuillez vous référer à [Unicode East Asian Width](https://www.unicode.org/reports/tr11/tr11-46.html) et [données de caractère](https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt).

Lors de la spécification de 1 colonne ou de 2 colonnes, les glyphes sont affichés en fonction de la largeur de colonne à laquelle ils ont été assignés. Même si la police est modifiée, le nombre de colonnes dans lesquelles le texte principal est sauvegardé ne change pas.

En mode dépendant de la police, on utilise le nombre de colonnes obtenu en divisant la largeur d'espacement par la largeur de la cellule, puis en arrondissant à l'entier supérieur. Par exemple, pour 2,1 cellules, on réserve 3 colonnes et on place le glyphe de la largeur d'origine au centre. Les marges gauche et droite sont respectivement de 0,45 cellule, et aucun espace n'est ajouté au texte principal à copier. Le nombre de colonnes pour les lettres et chiffres ordinaires, les caractères à largeur complète et les émojis ne change pas avec ce réglage.

Les composants de terminal GTK, X11, Wayland et Win32 connectent la mesure de police avant de recevoir des entrées. Lorsque vous modifiez la police ou le facteur de mise à l'échelle sur un terminal dépendant de la police, le texte principal, y compris l'historique de défilement, est mesuré à nouveau et réaligné. La connexion au terminal est maintenue. Lorsque vous utilisez séparément les rendeurs X11, Win32 et OpenGL, appelez `boxrig_*_renderer_bind_view()` avant les entrées et après modification de la police. Même lorsque vous préparez des frames dans le cycle de vie commun des rendeurs, la mesure est connectée. Lorsque vous n'utilisez que le noyau, enregistrez un callback synchrone dans `boxrig_terminal_set_font_width_resolver()`. Le callback renvoie le rapport entre la largeur d'envoi et la largeur de cellule.

En l'absence d'instrument de mesure ou si aucune valeur mesurée valide ne peut être obtenue, une seule colonne est utilisée. Même si l'instrument de mesure est retiré, le texte existant et le nombre de colonnes sont conservés. Un caractère occupe au maximum 255 colonnes. Les valeurs mesurées dépassant ce nombre deviennent `LIMIT_EXCEEDED`. Les caractères plus larges que la largeur de l'écran sont temporairement conservés dans une seule colonne, puis mesurés à nouveau lorsqu'ils sont à nouveau étendus à une largeur suffisante. Comme le nombre de colonnes attendu par l'application de destination ne peut pas être déduit à partir de la police, veuillez utiliser la spécification 1 colonne / 2 colonnes selon les besoins.

Les options alternatives peuvent être limitées à l'ensemble du système, uniquement aux ressources enregistrées, ou uniquement à la famille spécifiée. En utilisant les API d'enregistrement des fichiers de police et de la mémoire, il est possible de spécifier les polices incluses dans l'application. Veuillez vérifier les conditions de durée de vie des fichiers et les conditions de copie en mémoire pour chaque API d'enregistrement. Les conditions de redistribution de la police elle-même sont également soumises à la licence de cette police.

## Adapter à la largeur des caractères de la TUI et à l'ordre des cellules

TUI est une application qui place des cadres et des caractères en spécifiant les lignes et les colonnes du terminal. Pour aligner les positions de rendu, il faut synchroniser la largeur des caractères et l'ordre d'alignement entre TUI et le terminal. La bibliothèque et le terminal associé `boxrig_term` utilisent par défaut les deux paramètres suivants.

Même si VS16 (U+FE0F), qui spécifie l'affichage des émoticônes, est reçu, la largeur des caractères d'origine n'est pas augmentée. La valeur par défaut de `boxrig_terminal_config.emoji_variation_width` lors de la génération du terminal est `BOXRIG_EMOJI_VARIATION_WIDTH_PRESERVE`. Par exemple, l'association « cœur » et VS16 reste sur une seule colonne, ce qui empêche l'écrasement du côté droit de la zone allouée à l'affichage. La largeur des colonnes des émoticônes, drapeaux et capuchons de touches qui sont déjà larges ne change pas. La même politique est appliquée à la mesure de la largeur, à la réception par tronçons, au saut de ligne et au redimensionnement.

Les caractères à l'écran sont affichés dans l'ordre des cellules conservé par le terminal. La valeur par défaut des composants et des widgets GTK est `BOXRIG_TEXT_DIRECTION_LOGICAL`. Le traitement d'alignement des glyphes, comme pour les caractères arabes, continue d'être utilisé, et la position du clic ainsi que la sélection correspondent également à l'ordre des cellules.

Le mode de fonctionnement traditionnel peut également être sélectionné via l'API. La configuration pour étendre à deux colonnes dans VS16 est `BOXRIG_EMOJI_VARIATION_WIDTH_WIDE`, et la configuration pour effectuer le tri bidirectionnel des caractères est `BOXRIG_TEXT_DIRECTION_AUTO`. `FORCE_LTR` et `FORCE_RTL` spécifient la direction de référence du paragraphe et effectuent le tri au sein du paragraphe.

## Caractères complexes et polices colorées

Sur Linux, les caractères sont positionnés via le système Pango. Sur Windows, via le système DirectWrite. Pour les caractères combinés, les caractères bidirectionnels et les caractères composés, la position logique enregistrée et la position à l'écran ne coïncident pas nécessairement. La correspondance de positionnement des caractères est utilisée pour la copie et la sélection.

Il est possible de spécifier les fonctionnalités OpenType ainsi que les axes des polices variables, mais les fonctionnalités disponibles dépendent du rendu et de la police. L'autorisation des caractères colorés est spécifiée via `boxrig_font_rendering_policy.color_glyphs`. Le simple fait de les autoriser ne signifie pas que tous les formats de polices colorées pourront être affichés. Vérifiez les capacités réelles ainsi que le diagnostic des caractères manquants.

Le rendu des contours de Cairo peut être sélectionné via `boxrig_font_rendering_policy.box_drawing`. La valeur par défaut `BOXRIG_BOX_DRAWING_CONSERVATIVE` réutilise l'image de travail et dessine les mêmes pixels que la méthode traditionnelle. Pour utiliser une image temporaire distincte, spécifiez `BOXRIG_BOX_DRAWING_LEGACY`. `BOXRIG_BOX_DRAWING_BULK` dessine en bloc des contours opaques dont les contours ne se chevauchent pas. Les pixels des contours peuvent donc changer.
Sous GTK3, GTK4 et Wayland, on récupère les paramètres via `get_font_rendering_policy()` de la sortie concernée, on modifie `box_drawing` et on le transmet à `set_font_rendering_policy()`. Cela se reflète également sur les lignes de séparation affichées.

## nombre de lignes et de colonnes et dimensions d'affichage

Le nombre de lignes et de colonnes du terminal ainsi que les dimensions en pixels de la fenêtre sont déterminés séparément. La taille de la cellule est obtenue via `get_effective_metrics()` du composant, et la zone réellement allouée est transmise à `allocate()`. Conformément au layout retourné et aux demandes de modification, le core et le PTY sont redimensionnés.

En cas d'échec du changement de police, l'affichage se poursuivra avec les anciennes dimensions valides. Ne reflétez pas dans le terminal, comme valeur réussie, les dimensions que vous avez déduites de manière autonome à partir de la taille de police demandée.

## DPI · facteur d'agrandissement · zoom

Le DPI est la résolution de sortie, et le facteur d'agrandissement est un facteur d'agrandissement supplémentaire apporté par l'UI ou le compositeur. Les paramètres de rendu communs sont conservés séparément pour chacun des deux. Sous Wayland, l'emplacement correspond aux coordonnées logiques de la surface, et la cible de rendu correspond aux pixels physiques.

Le zoom visuel du composant est mis à jour en fonction de la position d'entrée, de l'IME et du layout. Même après que la modification souhaitée a été acceptée, les demandes de taille du parent ou de nouveaux frames peuvent encore être en cours. Continuez le traitement normal des frames et retournez completed pour la demande de taille.

## Plusieurs vues et modification de la taille

Plusieurs vues peuvent être connectées au même modèle. Toutefois, le nombre de lignes et de colonnes du terminal et la taille de caractère commune doivent être compatibles, et une seule vue détermine le layout. Il n'est pas possible de fixer des tailles en conflit à partir d'une connexion réservée à l'affichage.

En cas de conflit de configurations, vérifiez les résultats tels que `UNAVAILABLE`, puis choisissez soit de séparer les modèles, soit une configuration utilisant les mêmes dimensions valides. Pour les responsabilités du parent, du modèle et de la vue, consultez [Concepts de base](./architecture.md) et [Guide par environnement](./index.md#intégrer-boxrig-à-une-application).

[API des polices et de l'agencement des caractères](../../include/boxrig/ui/text_layout.h), [sommaire de la documentation](./index.md)

Dans GTK3, l'espacement des quatre côtés peut être spécifié avec `boxrig_gtk3_terminal_widget_set_grid_padding`. L'unité est le pixel logique, et la valeur par défaut est 0. Dans le terminal GTK3 fourni, il peut être spécifié avec la variable d'environnement `BOXRIG_GRID_PADDING`. L'arrière-plan du terminal s'affiche dans l'espacement. La position de clic dans la cellule est calculée par rapport à la première cellule, en excluant l'espacement.

Avec la valeur par défaut `BOXRIG_UI_GRID_AUTO`, les lignes sont alignées en haut tant que toutes les lignes, y compris celles avec des sauts de ligne, tiennent dans l'espace. Lorsque la sortie ne tient plus, la dernière ligne est alignée en bas, et la partie inférieure de la ligne d'historique précédente est affichée en fonction de la hauteur restante en haut. Pour le nombre de lignes notifié à l'application dans le terminal, seules les lignes entières qui tiennent sont comptées. L'espacement sur les quatre côtés est conservé dans les deux dispositions.

Pour toujours centrer vers le haut dans GTK3, passez `BOXRIG_UI_GRID_TOP` à `boxrig_gtk3_terminal_widget_set_grid_alignment`. Une hauteur inférieure à une ligne devient un espace blanc en bas. Horizontalement, l'alignement est toujours à gauche, et le rendu s'étend jusqu'à la fin de la colonne, là où toute la colonne tient.

Pour permettre de faire glisser le cadre d'une fenêtre normale par incréments de cellule, passez la fenêtre et le terminal actif à `boxrig_gtk3_terminal_widget_set_geometry_hints`. Pour l'agrandissement maximal ou l'agencement en tuiles, le gestionnaire de fenêtres utilise les dimensions qu'il a attribuées.
