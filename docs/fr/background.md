# Définir la couleur d'arrière-plan, l'image et la transparence

[English](../en/background.md) · [العربية](../ar/background.md) · [Español](../es/background.md) · Français · [हिन्दी](../hi/background.md) · [日本語](../ja/background.md) · [한국어](../ko/background.md) · [Português](../pt/background.md) · [Русский](../ru/background.md) · [简体中文](../zh-CN/background.md)

Dans boxrig UI, il est possible de placer des couleurs ou des images derrière le terminal et, dans les environnements pris en charge, d'appliquer de la transparence au bureau. Par exemple, vous pouvez créer une affichage où les caractères restent opaques tandis que seul l'arrière-plan devient semi-transparent. Il existe également une option permettant de demander au système d'exploitation d'appliquer un effet de verre dépoli.

| Ce que vous souhaitez afficher | Paramètre à utiliser |
| --- | --- |
| Couleur unie placée derrière le terminal | Couleur d'arrière-plan de la vue |
| Image d'arrière-plan qui ne se déplace pas lors du défilement | Image d'arrière-plan de la vue |
| Rendre opaque uniquement l'arrière-plan des cellules de caractères affichées | Mode d'arrière-plan des cellules de la vue |
| Fenêtres ou bureau situés en arrière-plan | Paramètres de transparence du composant et préparation de la fenêtre parente |
| Bureau flou | Effet d'arrière-plan pour les systèmes d'exploitation pris en charge |

## Définir la couleur d'arrière-plan

La fonction suivante définit une couleur rouge semi-transparente pour la vue UI créée. Lorsqu'elle est appelée dans une configuration où l'arrière-plan côté terminal bénéficie de transparence, et que le traitement normal des frames se poursuit, le rouge se superpose derrière les caractères. Pour la création de la vue, consultez [Guide pas à pas pour l'UI](./step-by-step/step-by-step-ui.md). Pour les conditions de transparence, consultez [Transparence de l'arrière-plan du terminal](#appliquer-la-transparence-à-larrière-plan-du-terminal).

```c
#include <boxrig/ui.h>

boxrig_ui_status set_red_background(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_background_color(
        view, (boxrig_ui_rgba){255, 0, 0, 128});
}
```

Cette couleur est placée en dessous du terminal. La configuration permet également à l'arrière-plan du terminal d'être transparent. Veuillez vérifier la différence après le rendu. En mettant alpha à 0, il est possible de rendre invisible la couleur unie ajoutée. Comme il ne s'agit pas d'une modification de la couleur des caractères ou de la palette du terminal, ce paramètre est défini séparément de la [correction de couleur](./color-filters.md).

## Mode de superposition de l'arrière-plan

On superpose, en partant du premier plan, les caractères et les images du terminal, la couleur unie ajoutée, l'image d'arrière-plan, puis la fenêtre ou le bureau situés en arrière-plan. Chaque couche est composée en mode source-over. Lorsque l'arrière-plan du terminal est opaque, la couleur ou l'image située derrière n'est pas visible.

Les couleurs sont spécifiées en sRGB 8 bits sans multiplication par l’alpha. La palette du terminal, les couleurs uniques ajoutées, l’image d’arrière-plan et les effets du système d’exploitation ne se remplacent pas mutuellement.

## Passer l'image d'arrière-plan

Définissez les pixels RGBA8, la largeur, la hauteur, le stride, le nombre d'octets disponibles, l'opacité globale et le mode d'empilement pour `boxrig_ui_background_image`, puis transmettez-les à `set_background_image()`. En cas de succès, les pixels sont copiés, de sorte que le buffer d'origine peut ensuite être libéré. En cas d'échec, l'image précédente est conservée.

| fit | Résultat |
| --- | --- |
| `COVER` | Remplit toute la zone en conservant le rapport d'aspect, puis découpe les parties excédentaires depuis le centre |
| `CONTAIN` | Centre l'ensemble en conservant le rapport d'aspect, et rend les marges transparentes |
| `STRETCH` | Ajuste respectivement la largeur et la hauteur à la zone d'affichage |

Le préfixe de la constante est `BOXRIG_UI_BACKGROUND_`. L'opacité globale et l'alpha des pixels sont multipliés une seule fois. La désactivation est possible en passant `NULL`. L'image est fixée à la vue et ne se déplace ni n'est effacée lors du défilement du terminal ou de l'effacement de l'image Kitty.

La limite supérieure par défaut de la quantité conservée est de 64 MiB, la valeur maximale configurable est de 256 MiB, et chaque côté peut atteindre 16384 pixels au maximum. Il est également nécessaire de respecter les conditions de capacité du rendeur. Le décodage des fichiers est effectué côté application, et l'agencement des tuiles ainsi que la composition par addition et multiplication ne sont pas disponibles dans l'API actuelle.

## Appliquer la transparence à l'arrière-plan du terminal

Avec la configuration de transparence de chaque composant, vous spécifiez l'opacité de l'arrière-plan et la plage requise. L'alpha de la surface d'affichage et la transparence du niveau supérieur vers le bureau sont des capacités distinctes. Vous pouvez également choisir de les rendre obligatoires ou de ne les utiliser que lorsqu'elles sont disponibles.

Ne considérez pas qu'une opération est réussie uniquement si la valeur demandée est correcte. Vérifiez la plage valide et l'opacité à l'aide de `get_transparency()` ou d'autres fonctions similaires. La préparation de la fenêtre parente est effectuée par le propriétaire du parent. En particulier, pour la configuration du parent sous Win32, consultez le [Guide Win32](./platforms/win32.md#transparence-et-conditions-de-la-fenêtre-parente).

## Rendre opaque uniquement l'arrière-plan de la cellule spécifié

Par défaut, l'opacité de l'arrière-plan du terminal est utilisée pour l'arrière-plan de toutes les cellules de caractères. Pour n'opacifier que la couleur d'arrière-plan spécifiée par une séquence d'échappement, configurez le mode suivant sur la vue. `view` est une vue UI déjà créée.

```c
boxrig_ui_status status = boxrig_ui_view_set_cell_background_mode(
    view, BOXRIG_UI_CELL_BACKGROUND_OPAQUE_EXPLICIT);
```

Dans ce mode, l'arrière-plan de la cellule spécifié en 16 couleurs, 256 couleurs ou RGB est rendu avec une transparence alpha 255. Afin de distinguer ce cas même lorsque l'arrière-plan par défaut et le RGB sont identiques, les cellules après suppression d'espace ou de caractères sont également prises en compte. L'arrière-plan par défaut normal, l'arrière-plan rétabli par SGR 49 ou par réinitialisation, ainsi que l'arrière-plan par défaut dont la couleur a été modifiée par OSC 11, suivent les paramètres de transparence traditionnels.

En affichage inversé, le jugement se fait en fonction de l'origine de la couleur qui est passée en arrière-plan après inversion. La couleur d'avant-plan par défaut est également rendue opaque si elle devient l'arrière-plan lors de l'inversion. Si l'arrière-plan a été écrasé par une annotation, l'origine de cette couleur spécifiée est utilisée. La correction RGB seule ne modifie pas l'origine. La sélection, le curseur, l'IME et les images conservent chacun leur opacité respective.

La portée des paramètres est celle de chaque vue. Si vous effectuez un changement en cours d'exécution, les cellules existantes et l'historique de défilement sont redessinés, et la même règle s'applique également à alternate screen. Pour revenir au comportement de transparence d'origine, configurez `BOXRIG_UI_CELL_BACKGROUND_TRANSPARENT`. Le mode actuel peut être obtenu avec `boxrig_ui_view_get_cell_background_mode()`. Comme les couleurs et les caractères logiques du terminal ne sont pas modifiés, il n'est pas nécessaire de réémettre vers le terminal lors du changement de mode.


## Exiger l'effet de verre dépoli du système d'exploitation

Le propriétaire de niveau supérieur crée un fournisseur d'effets d'arrière-plan par environnement. Lorsque plusieurs terminaux utilisent le même niveau supérieur, l'hôte agrège les zones. Il ne s'agit pas d'une configuration qui applique un flou aux caractères du terminal ou aux images Kitty elles-mêmes.

| Exigence | Résultat |
| --- | --- |
| `NONE` | Annuler la requête de l'hôte |
| `PREFER` | Demander si pris en charge, et continuer la transparence normale même si non pris en charge |
| `REQUIRE` | `UNAVAILABLE` si non pris en charge. `BUSY` pendant la recherche Wayland. En cas d'échec, conserver la requête précédente |

`accepted` de `get_state()` indique que le système d'exploitation ou le protocole a accepté la requête. Ce n'est pas une preuve que les pixels réels sont flous. Sous Wayland, un surface commit par l'propriétaire est également nécessaire après la configuration.

## Comportement en cas de non prise en charge et conditions de distribution

| Environnement | Conditions de connexion |
| --- | --- |
| Win32 | [system backdrop](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type) à partir de la build 22621 de Windows 11 |
| X11 | Le compositeur doit fonctionner et exposer la capacité de flou au style KDE dans la fenêtre racine. Utilise la même propriété `_KDE_NET_WM_BLUR_BEHIND_REGION` que [l'implémentation KDE](https://github.com/KDE/kwindowsystem/blob/master/src/platforms/xcb/kwindoweffects.cpp) |
| Wayland | Capacité de flou de [ext-background-effect-v1](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/1.50/staging/ext-background-effect/ext-background-effect-v1.xml) |
| GTK 3 | Connexion depuis un adapter arbitraire vers un provider X11 ou Wayland |
| GTK 4/Wayland | Les chemins valides nécessitent l'[API de demande de commit](https://docs.gtk.org/gdk4-wayland/method.WaylandSurface.force_next_commit.html) 4.18 ou ultérieure |
| GTK 4/X11 | Actuellement non fourni. La connexion standard n'est pas adoptée en raison de la [dépréciation de l'API d'obtention de XID](https://docs.gtk.org/gdk4-x11/method.X11Surface.get_xid.html) |

Les cibles de tout SDK sont `install-background-wayland`, `install-background-gtk3` et `install-background-gtk4`. Cette dépendance n'est pas rendue obligatoire pour les widgets GTK habituels. La configuration fait en sorte que les adapter compilés sous GTK 4.14 à 4.16 signalent qu'ils ne sont pas utilisables.

X11 natif exprime les régions en pixels physiques. Wayland et l’adaptateur GTK utilisent des coordonnées logiques. Un nombre de régions égal à 0 désigne toute la surface avec X11 natif et une région vide avec GTK et Wayland. Utilisez le fournisseur dans le fil d’exécution de l’interface et libérez-le avant les ressources natives qu’il emprunte.

[API d'arrière-plan](../../include/boxrig/ui/view.h), [état des effets d'arrière-plan](../../include/boxrig/ui/background_effect.h), [configuration de la démo](./boxrig_term.md), [sommaire de la documentation](./index.md)
