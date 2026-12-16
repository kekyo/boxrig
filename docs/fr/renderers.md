# Sélectionner le mode de rendu

[English](../en/renderers.md) · [العربية](../ar/renderers.md) · [Español](../es/renderers.md) · Français · [हिन्दी](../hi/renderers.md) · [日本語](../ja/renderers.md) · [한국어](../ko/renderers.md) · [Português](../pt/renderers.md) · [Русский](../ru/renderers.md) · [简体中文](../zh-CN/renderers.md)

Avec boxrig UI, vous pouvez afficher un terminal dans une fenêtre existante ou le dessiner sur une cible de rendu GPU de l’application. Choisissez un composant adapté à votre plateforme pour une fenêtre, ou un moteur de rendu pour écrire dans un FBO ou une texture de l’application. Dans les deux cas, boxrig core conserve les caractères et leurs attributs.

Si vous devez implémenter vous-même l'intégralité du rendu, il est également possible d'obtenir des cellules depuis le core. Pour cet exemple minimal, consultez le [README](../../README_fr.md#interpréter-la-sortie-dun-terminal-sans-écran). Pour les étapes d'implémentation, consultez le [guide pas à pas pour le core](./step-by-step/step-by-step-core.md).

## Composants standard et API de rendu

En utilisant les composants, vous pouvez gérer de manière centralisée l'entrée, l'agencement, les polices, la cible de rendu et l'achèvement de l'affichage. Commencez par sélectionner l'environnement parmi [X11](./platforms/x11.md), [GTK](./platforms/gtk.md), [Wayland](./platforms/wayland.md) et [Win32](./platforms/win32.md).

Lorsque l'on n'utilise que le rendeur, l'application gère la création, l'allocation de la vue, la réception des frames, l'affichage natif et la durée de vie des ressources. La synchronisation des données reçues et du modèle est commune aux deux cas.

## Sélectionner le mode de rendu

| Mode | Utilisation principale | Ce que l'application doit fournir |
| --- | --- | --- |
| Pango/Cairo | Composants standard de Linux | Fenêtre parente, conteneur GTK, surface parente, etc. |
| DirectWrite/GDI | Composants standard de Win32 | Fenêtre parente |
| Composant OpenGL | Affichage GPU sur X11, Wayland, Win32 | Parent correspondant et boucle d'événements |
| Configuration OpenGL de GTK | Affichage GPU au sein des widgets GTK | Disposition GTK et connexion des frames |
| Renduur OpenGL | Rendu vers un FBO de l'application, etc. | contexte, résolution de fonctions, cible de rendu et sa génération |
| Composant Direct3D 11 | Affichage GPU sous Win32 et transparence | fenêtre parente correspondant aux conditions |
| Renduur Direct3D 11 | Rendu vers une texture de l'application | device et cible de rendu |

Quelle que soit la méthode, les caractères et les attributs du terminal sont conservés dans le core. Le choix du mode de rendu n'est pas une opération modifiant le protocole du terminal. Même dans une configuration où aucune bibliothèque de rendu n'est liée, les composants standard peuvent être utilisés.

## Mode de rendu des caractères en bloc

Dans le rendeur standard, les caractères de bloc remplis tels que `█` ou `▀` sont des rectangles ajustés à la taille de la cellule. Les bords des blocs adjacents sont alignés, ce qui évite les espaces dus aux extrémités des caractères de la police ainsi que les bandes colorées. Ce paramètre est conservé pour chaque vue, ce qui permet d'afficher le même modèle selon des modes différents.

Lorsque vous utilisez les glyphes d'une police, modifiez les paramètres de création de la vue.

```c
boxrig_ui_view_config config = boxrig_ui_view_config_default();
config.block_glyph_mode = BOXRIG_UI_BLOCK_GLYPH_FONT;
```

Dans la `view` créée, il est possible de passer au rendu de rectangles à l'aide de l'API suivante. Lorsque la configuration change, une nouvelle demande de rendu est effectuée, même en l'absence de saisie supplémentaire depuis le terminal.

```c
boxrig_ui_status status = boxrig_ui_view_set_block_glyph_mode(
    view, BOXRIG_UI_BLOCK_GLYPH_RECTANGLES);
```

Si `status` vaut `BOXRIG_UI_OK`, la configuration est réussie. La configuration actuelle peut être obtenue avec `boxrig_ui_view_get_block_glyph_mode(view)`. La valeur par défaut est `BOXRIG_UI_BLOCK_GLYPH_RECTANGLES`.

Les éléments cibles du rendu rectangulaire sont les 29 caractères allant de U+2580 à U+2590 et de U+2594 à U+259F au sein des [Unicode Block Elements](https://www.unicode.org/charts/PDF/U2580.pdf). Pour les `░`, `▒`, `▓` en pointillés, les blocs comprenant des caractères composés, etc., les caractères à bordures et les caractères en cours de saisie par IME, une police est utilisée. Même si le mode de rendu est modifié, les caractères conservés dans le terminal, la largeur des caractères et le contenu copié ne changent pas. Un bloc de largeur 2 colonnes correspond à un rectangle couvrant 2 colonnes, et la couleur, la sélection, le curseur et le clignotement suivent les mêmes paramètres que pour les caractères normaux.
Pour plus de détails sur l'API, consultez [view.h](../../include/boxrig/ui/view.h).

## Préparer la cible de rendu OpenGL

[API publique d'OpenGL](../../include/boxrig/render/opengl.h) s'applique à OpenGL 3.3 core ou à OpenGL ES 3.0. L'application fournit le contexte current, le callback de résolution de fonctions, ainsi que les identifiants du contexte et du thread. La bibliothèque ne crée pas de contexte et ne bascule pas arbitrairement sur current.

Vous pouvez utiliser RGBA8, sRGB8 alpha8 et RGB8 opaque comme cible de rendu. Indiquez l'interprétation de l'alpha, la taille des pixels physiques et les générations croissantes de manière explicite. Comme RGB8 ne dispose pas de canal alpha, veuillez spécifier `BOXRIG_GL_ALPHA_OPAQUE`. RGB8 peut être utilisé avec des tampons d'image dont le nom n'est pas 0, car il est possible de vérifier l'absence d'alpha. Le contrat actuel de la cible de rendu n'accepte pas les échantillons multiples.
Les conditions détaillées se trouvent dans [runtime.h](../../include/boxrig/render/runtime.h).

Pour commencer, en utilisant [l'exemple d'un FBO exécutable](../../examples/opengl_renderer/main.c), vous pouvez suivre le processus, de la création du contexte à la vérification des pixels. Le SDK est `make install-render-ogl PREFIX=...`, et le nom de pkg-config est `boxrig-render-ogl`.

## Rendu terminé et nouveau rendu

La fonction suivante rend le terminal sur le FBO de l'application et reçoit le résultat de ce rendu. Elle doit être appelée après avoir préparé un rendeur ainsi que la vue UI correspondante, dont le cycle de vie, le placement et la synchronisation ont été effectués. Il s'agit d'un extrait qui ne comprend pas l'affichage dans une fenêtre et considère l'opération comme terminée dès que les pixels du FBO sont utilisés.

```c
#include <boxrig/ui/renderer_lifecycle.h>

boxrig_renderer_status draw_frame(boxrig_renderer_lifecycle *lifecycle,
    boxrig_ui_view *view, uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_renderer_lifecycle_prepare_frame(
        lifecycle, view, NULL, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Accept the off-screen result without presenting a window. */
    return boxrig_renderer_lifecycle_accept_frame(lifecycle, &token);
}
```

Dans les applications affichées dans une fenêtre, il convient de déterminer le succès ou l'échec du traitement d'affichage après prepare, et d'appeler accept en cas de succès, ainsi que abort en cas d'annulation. Jusqu'à accept, la zone nécessitant un nouveau rendu est conservée. De prepare à accept ou abort, veuillez maintenir la vue et les ressources de rendu.

Le rendeur seul n'effectue ni swap, ni lecture des pixels, ni attente bloquante jusqu'à l'achèvement. Dans une configuration où l'affichage et l'attente sont confiés à un composant, il respecte l'activity de ce composant ainsi que les contrats d'événements.

## Régénération de la cible de rendu

En cas de modification de la taille, préparez une nouvelle cible de rendu et transmettez-la avec la nouvelle génération. Ne traitez pas les frames de l'ancienne génération vers la nouvelle cible de rendu. L'état en cas d'échec de la modification est vérifié via la valeur de retour et le diagnostic.

Si le contexte lui-même est perdu, le rendu n'est pas poursuivi à l'aide des anciennes informations d'identification. Les ressources et le lifecycle sont plutôt reconfigurés. Étant donné que le modèle et le terminal peuvent être conservés indépendamment de la cible de rendu, il est possible de recréer la partie d'affichage sans perdre le contenu de la communication.

## Guide sur Direct3D 11 et les implémentations propriétaires

Le [composant Direct3D 11](./d3d11-component.md) gère l'affichage dans une fenêtre, tandis que le [rendeur Direct3D 11](./d3d11-renderer.md) gère l'écriture vers la cible de rendu appartenant à l'application.

Lorsque vous implémentez votre propre méthode de rendu, veuillez consulter les contrats publics de [vue](../../include/boxrig/ui/view.h) et de [lifecycle](../../include/boxrig/ui/renderer_lifecycle.h). Il vous faut gérer non seulement la lecture de l'état du terminal, mais aussi la zone de redessin, l'agencement des caractères, le redessin superposé des sélections et de l'IME, ainsi que la réception des frames.

[sommaire de la documentation](./index.md)
