# Émettre vers une cible de rendu Direct3D 11 appartenant à l'application

[English](../en/d3d11-renderer.md) · [العربية](../ar/d3d11-renderer.md) · [Español](../es/d3d11-renderer.md) · Français · [हिन्दी](../hi/d3d11-renderer.md) · [日本語](../ja/d3d11-renderer.md) · [한국어](../ko/d3d11-renderer.md) · [Português](../pt/d3d11-renderer.md) · [Русский](../ru/d3d11-renderer.md) · [简体中文](../zh-CN/d3d11-renderer.md)

Il est possible de réaliser le rendu des caractères et des images placés dans boxrig UI sur une texture Direct3D 11 appartenant à l'application. Cette fonction est utilisée lors de la composition de rendus et de terminaux différents, ou pour générer des images de terminal en dehors de l'écran. Dans [exemple complet](../../examples/win32/d3d11_renderer.c), il est possible de lire à nouveau les pixels rendus et de les enregistrer dans `boxrig-d3d11.ppm`.

Le device et la texture, ainsi que le swapchain et Present lors de l'affichage à l'écran, sont gérés par l'application. Le contenu du terminal est assuré par boxrig core, tandis que l'agencement et le rendu des caractères relèvent de boxrig UI et de ce rendeur.

## Choix entre les composants

Si vous souhaitez placer dans la fenêtre parente et également recevoir des entrées, veuillez utiliser le [composant Direct3D 11](./d3d11-component.md). Avec le rendeur seul, la génération de la vue, le layout, les entrées et la synchronisation du modèle sont connectés côté application.

Le SDK est généré avec `make install-render-d3d11-amd64 PREFIX=...` ou avec une cible pour i686. Le nom pkg-config est `boxrig-render-d3d11`. Le fichier `share/boxrig/examples/win32/d3d11_renderer.c` dans le répertoire d'installation constitue l'exemple complet.

## Passer le périphérique et la cible de rendu

Remplissez `device` et `target` des paramètres, puis transmettez-les à `boxrig_d3d11_renderer_create()`. Le device doit permettre l'interopérabilité BGRA, et la cible de rendu doit être une ressource du même device. Veuillez également consulter les [conditions de surface de Direct2D](https://learn.microsoft.com/en-us/windows/win32/api/d2d1_1/nf-d2d1_1-id2d1devicecontext-createbitmapfromdxgisurface%28idxgisurface_constd2d1_bitmap_properties1_id2d1bitmap1%29).

| Élément | Spécifications acceptées |
| --- | --- |
| ressource | soit `texture`, soit `surface` |
| configuration | un seul mip, un seul tableau, comptage d'échantillons 1, ressource ordinaire pouvant être utilisée comme cible de rendu |
| format de couleur | `B8G8R8A8_UNORM` ou `B8G8R8A8_UNORM_SRGB` |
| alpha | `PREMULTIPLIED` ou `IGNORE` |
| dimensions et DPI | dimensions en pixels physiques correspondant à la ressource, DPI positif |
| Génération | Génération non nulle pour chaque device et chaque target |

Il n'est pas possible d'utiliser directement comme cible de rendu une ressource destinée au rafraîchissement par la CPU ou une surface d'un autre périphérique. Le rafraîchissement est effectué par l'application à l'aide d'une autre ressource.

## Rendre l'image de frame et la confirmer

Voici la fonction qui dessine le terminal sur la texture configurée, et que l'application utilise pour ces pixels. Elle reçoit un rendeur créé ainsi qu'une vue UI disposée et synchronisée. Il s'agit d'un extrait qui ne comprend pas la création du device et de la texture, ni l'affichage dans la fenêtre.

```c
#include <boxrig/render/d3d11.h>

boxrig_renderer_status render_terminal(boxrig_d3d11_renderer *renderer,
    boxrig_ui_view *view, uint64_t device_generation,
    uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_d3d11_renderer_prepare_frame(
        renderer, view, NULL, device_generation, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Keep this target's pixels as the completed frame. */
    return boxrig_d3d11_renderer_accept_frame(renderer, &token);
}
```

Au moment où prepare réussit, la zone nécessitant un nouveau rendu est encore conservée. Si les résultats ne sont pas retenus, on appelle abort au lieu d'accept. Les accept doubles et les tokens de génération ancienne ne sont pas acceptés. De la fin du rendu à l'achèvement, l'application doit exclure tout autre accès à la même cible de rendu.

Par défaut, la fonction n'est appelée que depuis le thread de création. Même avec une configuration pour plusieurs threads, les appels simultanés ne sont pas autorisés. Le rendeur conserve la référence COM, mais le rendeur est détruit avant que la dernière référence au device de l'application et à la cible de rendu ne soit libérée.

## Gestion des polices et des images

La sélection des polices et le placement des caractères utilisent une implémentation DirectWrite commune. Après avoir enregistré les polices depuis un fichier ou en mémoire, vous pouvez transmettre l'ID de ressource à la spécification de police. Les polices issues de fichiers restent utilisables pendant toute la durée de vie du rendeur, tandis que pour l'enregistrement en mémoire, les données d'entrée sont copiées.

DPI aligne la cible de rendu avec les paramètres de rendu des caractères. Sur les surfaces transparentes, on choisit un mode réellement disponible, tel que grayscale, plutôt que ClearType. Les caractères en couleur utilisant les couches COLR/CPAL dépendent de la possibilité et de la politique de DirectWrite 2, et peuvent être vérifiés avec `color_layers`. Les caractères en couleur au format SVG ou bitmap ne sont pas considérés comme disposant des mêmes capacités.

Le nombre d'images et le nombre d'octets, ainsi que le nombre de cellules, sont plafonnés. Si une seule image dépasse ce plafond, l'encodage d'image échoue et une requête de rendu répété est conservée. Vous pouvez vérifier la consommation, le volume de rendu répété et la capacité disponible à l'aide de `get_statistics()` et `get_diagnostic()`.

## Changement de cible de rendu et perte de périphérique

Lors d'un changement de taille, on passe la nouvelle resource et la génération de cible augmentée à `set_target()`. Si une modification normale échoue, la cible de rendu précédente est conservée. Aucun changement n'est possible tant qu'un frame est en cours de traitement. Lors du changement de cible de rendu avec le même rendeur, le DPI est conservé. Si le DPI change, il est réinitialisé puis généré.

Si la perte du diagnostic est TARGET, une nouvelle cible de rendu est préparée. Si elle est DEVICE, l'application recrée le device et le rendu. Le rendu lui-même ne réinitialise jamais le device de l'application. L'HRESULT d'origine et `device_reason` peuvent être conservés en tant que diagnostic.

## Exemples d'exécution et conditions

[L'exemple global](../../examples/win32/d3d11_renderer.c) lit à nouveau les pixels de la cible de rendu et les enregistre dans `boxrig-d3d11.ppm`. Avec `--check`, l'enregistrement du fichier est omis et la réception des pixels et des frames est vérifiée. Comme cet exemple crée soi-même le device, on ajoute `-ld3d11` à la spécification des liens du SDK.

La distinction entre le système d'exploitation et l'environnement de validation est identique à celle des [conditions d'environnement des composants](./d3d11-component.md#environnements-et-sdk-pris-en-charge). Si l'interface Direct2D nécessaire ne peut pas être créée, la génération échoue en retournant un HRESULT, et la sortie devient NULL.

[En-tête public](../../include/boxrig/render/d3d11.h), [mode de rendu](./renderers.md), [sommaire de la documentation](./index.md)
