# Gestion de la position de défilement et des barres

[English](../en/scrollbars.md) · [العربية](../ar/scrollbars.md) · [Español](../es/scrollbars.md) · Français · [हिन्दी](../hi/scrollbars.md) · [日本語](../ja/scrollbars.md) · [한국어](../ko/scrollbars.md) · [Português](../pt/scrollbars.md) · [Русский](../ru/scrollbars.md) · [简体中文](../zh-CN/scrollbars.md)

Dans boxrig UI, vous pouvez faire défiler les sorties précédentes et revenir à la position actuelle. Utilisez la barre de défilement du composant ou raccordez celle de votre application. boxrig core gère les limites de l’historique et la position courante. Vous pouvez les consulter et modifier la position depuis l’interface.

## Gestion de la position de défilement

La fonction suivante ramène la vue de l'UI gérée de manière autonome par l'application à la position d'affichage actuelle. Elle reçoit la vue créée et synchronisée ainsi qu'un pointeur vers une variable `bool` indiquant s'il y a eu un déplacement. Si vous utilisez la barre de composants standard, veuillez passer aux [paramètres de la barre standard](#configurer-la-barre-standard).

```c
#include <boxrig/ui.h>

boxrig_ui_status scroll_to_output(boxrig_ui_view *view, bool *changed_out)
{
    return boxrig_ui_view_apply_scrollbar_action(
        view, BOXRIG_SCROLLBAR_BOTTOM, 0, changed_out);
}
```

Si vous consultiez une partie de l'historique de défilement, vous retournerez à la position la plus récente. Si vous êtes déjà à la même position, s'il n'y a pas d'historique, ou sur l'écran alternate, rien ne changera. Vérifiez le résultat à la fois dans la valeur de retour et dans `changed_out`.

`apply_scrollbar_action()` effectue également la synchronisation du modèle lorsque la position est modifiée. L'application poursuit le traitement du cadre demandé et effectue le rendu de la nouvelle position. Avec `get_scrollbar_state()`, il est possible d'obtenir les états suivants.

| État | Signification |
| --- | --- |
| `history_rows` | Nombre de lignes de l'historique de défilement après le repliement |
| `viewport_rows` | Nombre de lignes de la zone d'affichage |
| `viewport_offset` | Nombre de lignes remontées vers l'historique depuis la position d'affichage actuelle |
| `position` | Position où 0 correspond à l'élément le plus ancien et `history_rows` à la position d'affichage actuelle |
| `enabled` | Possibilité de faire défiler l'historique sur l'écran actuel |
| `revision` | Numéro mis à jour lorsqu'un état change |

Les 5 premiers éléments se trouvent dans `state.model`. Les vues du même modèle partagent la position de défilement et la revision. La comparaison des revisions n'est valide que tant que le même modèle est présent.

## Modifier la capacité de l'historique de défilement

La limite maximale de l'historique de défilement à conserver sur l'écran principal est exprimée en lignes physiques. Elle peut être modifiée en cours d'exécution à l'aide de `boxrig_terminal_set_scrollback_capacity()`, et sa valeur actuelle est obtenue avec `boxrig_terminal_scrollback_capacity()`. Lorsqu'on l'augmente, l'historique existant est conservé. Lorsqu'on la diminue, les lignes les plus anciennes sont immédiatement supprimées. Spécifier 0 efface l'historique. La valeur maximale autorisée est `BOXRIG_SCROLLBACK_CAPACITY_MAX`. En cas d'échec dû à un dépassement de la limite ou à un manque de mémoire, la capacité, l'historique, la position d'affichage, etc., ne sont pas modifiés.
Si vous modifiez directement le core, veuillez synchroniser le modèle UI en cours d'utilisation avant de poursuivre le traitement des frames.

## Sélectionner le mode de compression de l'historique de défilement

Le terminal immédiatement après sa génération conserve l'historique de défilement sans compression. Pour réduire la mémoire utilisée pour l'historique hors écran, choisissez le mode pour chaque terminal à l'aide de `boxrig_terminal_set_scrollback_compression()`.

| Valeur spécifiée | Mode de sauvegarde |
| --- | --- |
| `BOXRIG_SCROLLBACK_COMPRESSION_NONE` | Sans compression (par défaut) |
| `BOXRIG_SCROLLBACK_COMPRESSION_PACKED` | Format propriétaire regroupant les caractères et attributs des cellules ligne par ligne |
| `BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1` | Regroupement des lignes au format propriétaire et compression au niveau 1 DEFLATE |

L'historique de défilement déjà conservé fait également l'objet du basculement. Si la mémoire nécessaire au basculement ne peut pas être allouée, `BOXRIG_STATUS_OUT_OF_MEMORY` est retourné et l'historique peut être consulté selon le mode d'origine. La configuration actuelle est obtenue avec `boxrig_terminal_scrollback_compression()`.

La ligne affichée et l'écran de destination des écritures sont non compressés, quel que soit le mode. Le défilement, la copie de la sélection et la recherche utilisent les API existantes.

## Configurer la barre standard

Les politiques d'affichage sont ALWAYS, AUTO et NEVER. Le préfixe de la constante est `BOXRIG_UI_SCROLLBAR_`. ALWAYS par défaut réserve toujours de l'espace et rend la barre invisible lorsqu'elle ne peut pas être déplacée. AUTO l'affiche uniquement lorsque le défilement de l'historique est possible, et NEVER restitue la largeur au texte principal.

Vous le configurez avec `set_scrollbar_visibility()` pour chaque composant, et vous récupérez la demande ainsi que l’emplacement réel avec `get_scrollbar_visibility()`. Si `pending` est vrai, la modification de l’emplacement ou du nombre de lignes et de colonnes n’est pas terminée. Même si la barre est masquée, l’historique de défilement ne disparaît pas, mais le nombre de colonnes du texte principal peut changer.

Sous X11 et Win32, vous pouvez choisir la barre enfant native ou la barre à l'intérieur de l'aire de rendu via `scrollbar_presentation` dans les paramètres de génération. Lors de la génération avec NONE, la barre standard n'est pas ajoutée simplement en modifiant la politique d'affichage. La valeur par défaut sous Wayland est la barre à l'intérieur de l'aire de rendu.

Dans GTK, avant d'ajouter le widget terminal à son parent, on génère le conteneur standard avec `create_scroll_container()`. L'application reprend la référence flottante retournée et place le conteneur. N'écrasez pas de manière personnalisée la politique d'affichage côté GTK après création. Utilisez les paramètres de boxrig.

## Connecter la barre côté application

Lors du traitement d'un frame, on lit l'état et on met à jour la plage et la position de la barre uniquement si la revision a changé. Si le core est modifié directement, on synchronise d'abord le modèle. La simple récupération de l'état ne provoque ni modification de position ni consommation d'informations de rendu.

Les opérations sur les barres sont converties en LINE_UP/DOWN, PAGE_UP/DOWN, TOP, BOTTOM, POSITION. La valeur de POSITION est une position absolue où la plus ancienne vaut 0. Pour les autres opérations, l'argument de position n'est pas utilisé.

Veillez à ce que les notifications reflétant l'état dans la barre ne deviennent pas à nouveau des opérations sur le terminal. Les exemples de connexion [X11](../../examples/x11/external_scrollbar.h), [Win32](../../examples/win32/external_scrollbar.h), [GTK 3](../../examples/gtk3/external_scrollbar.h), [GTK 4](../../examples/gtk4/external_scrollbar.h) et [Wayland](../../examples/wayland/external_scrollbar.h) incluent ce traitement.

## Modifier la configuration et le facteur de mise à l'échelle

La largeur réservée par la barre standard est exprimée en pixels sous X11 et Win32, et en pixels logiques sous GTK et Wayland. La valeur par défaut pour Wayland natif est de 14 pixels logiques. Pour les barres externes, l'agencement et le facteur d'agrandissement sont gérés côté application.

En cas de conflit de modifications, `BUSY` est retourné et la nouvelle politique n'est pas acceptée. Une fois acceptée, les modifications normales du cadre d'événements et du nombre de lignes et de colonnes sont finalisées. Si la barre est masquée pendant un glisser-déposer, ce glisser-déposer se termine et les événements de libération restants ne sont pas transférés à l'entrée du terminal.

## Vérifier avec la démo

Vous pouvez lancer le [terminal fourni](./boxrig_term.md) en spécifiant `BOXRIG_SCROLLBAR=auto`, etc. Lorsque cette valeur est explicitement définie, Ctrl+Shift+F9 permet de basculer entre ALWAYS, AUTO et NEVER. Si elle n'est pas définie, le mode est ALWAYS et ce raccourci n'est pas pris en compte.

Pour les curseurs dessinés de manière personnalisée, vous pouvez utiliser `boxrig_scrollbar_calculate_thumb()` et `position_from_thumb()`. Pour les définitions et la signification de chaque état, veuillez consulter [l'en-tête public](../../include/boxrig/ui/scrollbar.h).

[sommaire de la documentation](./index.md)
