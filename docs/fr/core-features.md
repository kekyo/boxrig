# Ajuster les fonctionnalités et la taille de boxrig core

[English](../en/core-features.md) · [العربية](../ar/core-features.md) · [Español](../es/core-features.md) · Français · [हिन्दी](../hi/core-features.md) · [日本語](../ja/core-features.md) · [한국어](../ko/core-features.md) · [Português](../pt/core-features.md) · [Русский](../ru/core-features.md) · [简体中文](../zh-CN/core-features.md)

Avec boxrig core, vous pouvez choisir les fonctionnalités à utiliser dans une application au moment de la compilation. Par exemple, sur un terminal de bureau utilisant l'affichage Unicode et les écrans alternatifs, vous pouvez distribuer la version sans le traitement d'images uniquement. Lorsque vous choisissez les paramètres, comparez à la fois la taille du code et des constantes incluses dans le fichier exécutable et la mémoire à allouer pour chaque terminal.

## Choisir la configuration parmi les fonctionnalités nécessaires

Une cellule est une unité qui conserve les caractères et les attributs d'affichage à l'écran. La position du curseur, le basculement d'écran, etc., sont spécifiés par la séquence de contrôle VT envoyée par l'interlocuteur de communication.

| Utilisation | Spécification lors du compiler | Comportement obtenu et impact sur la taille |
| --- | --- | --- |
| terminal interactif | cellule Unicode par défaut et contrôle VT étendu | écrans alternatifs, images, recherche, etc. disponibles pour les applications plein écran |
| terminal de bureau gérant du texte | `BOXRIG_FEATURE_KITTY_GRAPHICS=0` | conserve l'affichage Unicode et les écrans alternatifs, tout en excluant le traitement des images Kitty et libpng des cibles de liaison |
| Outil de recherche sans afficher la sortie du terminal à l'écran | `BOXRIG_FEATURE_TEXT_MONITOR=0`, `BOXRIG_FEATURE_TEXT_RECOGNIZER=0` | Utilise une recherche de chaîne de caractères classique et omet les buffers destinés au monitoring et à la reconnaissance par expression régulière |
| Visualiseur de logs affichant la sortie des commandes en couleur | `BOXRIG_FEATURE_EXTENDED_VT=0` | Utilise des cellules Unicode et limite la séquence de contrôle aux éléments employés dans l'affichage des logs, tels que la spécification des couleurs et l'effacement des lignes |
| Affichage de journaux qui se contentent de l’ASCII et de 16 couleurs | `BOXRIG_FEATURE_COMPACT_CELLS=1` | Un seul écran sans historique et 2 octets par cellule |

La cellule Unicode conserve un groupe de caractères ainsi que sa largeur d'affichage. Dans les paramètres par défaut, par exemple, `e` et l'accent combiné (U+0301) occupent ensemble une seule colonne, tandis que `가` en hangul (U+AC00) occupe deux colonnes. Le glyphe à l'écran est récupéré par le côté du rendu dans la police. [Largeur des caractères et police](./fonts-and-layout.md)

Les 2 octets de la cellule de petite taille sont utilisés pour 1 octet de caractère ASCII ainsi que pour 4 bits chacun pour les couleurs d'arrière-plan et de premier plan. Les positions de code Unicode qui ne peuvent pas être affichées se traduisent par un `?` dans une colonne par position. L'encodage des caractères utilisé pour le canal de communication et le format de cellule sont des paramètres distincts. Il est possible de recevoir des chaînes de caractères multilingues avec l'UTF-8 standard, et un convertisseur peut être enregistré pour les connexions utilisant un autre encodage des caractères. [Connexion du convertisseur d'encodage des caractères](./encoding-hooks.md)

## Créer un SDK en spécifiant des fonctionnalités

Ceci est un exemple de création d'un SDK statique pour un terminal qui ne gère pas les images. Exécutez-le depuis le répertoire racine de l'arborescence source. [Préparation du compiler](./building.md)

```sh
make install-core BUILD_DIR=build/text-terminal \
  CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0' PREFIX="$PWD/build/text-sdk"
```

La bibliothèque statique et les en-têtes seront placés dans `build/text-sdk`. Si vous ne souhaitez créer que la bibliothèque, exécutez `make core` avec les mêmes `BUILD_DIR` et `CPPFLAGS`.

Dans le fichier source `<boxrig/config.h>`, les valeurs par défaut sont définies avec `#ifndef`. Les valeurs utilisables avec `CPPFLAGS` sont les littéraux entiers `0` et `1`. Le SDK distribué contient un en-tête qui fixe les valeurs lors du compiler. L'utilisateur doit donc utiliser les bibliothèques du même SDK que cet en-tête. La détermination des fonctionnalités s'effectue à l'aide de valeurs, comme dans `#if BOXRIG_FEATURE_ENCODING_HOOKS`. Une rédefinition contradictoire avec le SDK entraîne une erreur de compilation. [En-tête de configuration](../../include/boxrig/config.h)

## Définition des fonctionnalités et valeurs par défaut

Tous les noms de table doivent être précédés de `BOXRIG_FEATURE_`. La colonne de valeurs de droite correspond à la valeur par défaut lorsque `COMPACT_CELLS=1` est spécifié.

| Définition | Cellule Unicode | Cellule ASCII/16 couleurs | Fonctionnalités disponibles avec `1` |
| --- | ---: | ---: | --- |
| `COMPACT_CELLS` | 0 | 1 | Écran unique sans historique de défilement, conservant ASCII et 16 couleurs |
| `EXTENDED_VT` | 1 | 0 | Contrôle VT étendu et requêtes de l'hôte telles que le titre |
| `LOG_CURSOR` | 0 | 0 | Ajoute le déplacement du curseur, le basculement d'affichage et l'effacement de l'écran à l'affichage du journal. Inclus par défaut dans le contrôle VT étendu |
| `ENCODING_HOOKS` | 1 | 1 | Enregistre un convertisseur d'encodage des caractères externe pour chaque terminal |
| `KITTY_GRAPHICS` | 1 | 0 | Transfert et placement d'images Kitty. Utilise libpng et zlib |
| `TEXT_MONITOR` | 1 | 0 | Surveillance de l'apparition d'une chaîne de caractères spécifiée |
| `TEXT_RECOGNIZER` | 1 | 0 | Reconnaissance de chaînes de caractères sur le terminal à l'aide d'expressions régulières |
| `HISTORY_DEFLATE` | 1 | 0 | Compression de l'historique de défilement avec zlib |
| `CHECKPOINT` | 1 | 0 | Sauvegarde et restauration de l'état du terminal via un point de contrôle utilisant zlib |
| `ALT_SCREEN` | 1 | 0 | Réserver un écran alternatif pour les applications plein écran, distinct de l'écran principal |

Dans la configuration Unicode, chaque fonctionnalité peut être sélectionnée individuellement. Par exemple, même avec `HISTORY_DEFLATE=0`, si vous spécifiez le nombre de lignes dans `scrollback_capacity` au moment de la génération, vous pouvez conserver l'historique de défilement sans compression. Même dans une configuration où la surveillance et la reconnaissance sont désactivées, la recherche de chaînes de caractères normale reste disponible. Si vous désactivez à la fois les images, la compression de l'historique et les points de contrôle, la dépendance à zlib disparaît également.

Par exemple, avec la commande suivante, vous pouvez créer un core qui conserve les caractères Unicode, la largeur de colonne et le crochet de conversion externe, tout en limitant la séquence de contrôle au journal. Il s'agit de l'une des configurations dont les capacités ont été comparées dans le tableau de la section suivante.

```sh
flags='-DBOXRIG_FEATURE_EXTENDED_VT=0 -DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
flags="$flags -DBOXRIG_FEATURE_TEXT_MONITOR=0 -DBOXRIG_FEATURE_TEXT_RECOGNIZER=0"
flags="$flags -DBOXRIG_FEATURE_HISTORY_DEFLATE=0 -DBOXRIG_FEATURE_CHECKPOINT=0"
make core BUILD_DIR=build/unicode-log CPPFLAGS="$flags -DBOXRIG_FEATURE_ALT_SCREEN=0"
```

Dans une petite cellule, utf8proc, libpng et zlib peuvent être omis. Seuls `LOG_CURSOR` et `ENCODING_HOOKS` peuvent être combinés avec cette configuration. Si VT étendu ou les six fonctionnalités de terminal du tableau ci-dessus sont activés explicitement, une erreur se produit dans l'en-tête de configuration. Les API publiques de la configuration réduite comprennent la création et la redimensionnement du terminal, la réception, l'obtention des cellules et du curseur, ainsi que l'envoi de texte et d'octets bruts. Les applications utilisant l'UI standard ou les événements clavier/collage doivent choisir la configuration Unicode. [API publiques du terminal](../../include/boxrig/terminal.h)

## Taille du code et utilisation de la mémoire par configuration

Le tableau suivant présente les valeurs mesurées lors de la liaison statique d'un pilote C traitant le même journal sous Linux x86-64, GCC 13.3.0 et `-O2`. Chaque terminal a été réglé sur 80 colonnes × 24 lignes, avec un historique de défilement de 0 ligne. Le code et les données en lecture seule correspondent aux tailles de section de l'ELF après liaison, et la zone heap correspond au nombre de octets demandés lors de l'allocation immédiatement après la création du terminal.

| Configuration | Code (`.text`) | Constante (`.rodata`) | Heap initial |
| --- | ---: | ---: | ---: |
| terminal Unicode par défaut | 435,168 B | 385,492 B | 5,287,962 B |
| terminal Unicode, sans images, surveillance, reconnaissance, compression de l'historique de défilement, point de contrôle ni écran alternatif | 131,646 B | 348,724 B | 1,226,544 B |
| même terminal Unicode que ci-dessus, avec la séquence de contrôle limitée au journal | 123,278 B | 348,340 B | 160,920 B |
| journal ASCII, avec crochet de conversion | 15,167 B | 872 B | 4,848 B |
| Journal ASCII, sans crochet de conversion | 11,614 B | 872 B | 4,768 B |

L'utilisation de la mémoire heap varie également en fonction du nombre de lignes et de colonnes de l'écran. Avec 40 colonnes × 15 lignes, 600 cellules ASCII à 16 couleurs représentent 1 200 octets. L'heap initial de ce terminal était de 1 984 octets sans hook et de 2 064 octets avec hook. Dans une application ouvrant plusieurs terminaux simultanément, de la mémoire est nécessaire pour l'écran et l'historique de défilement pour chaque terminal. Lors de l'estimation de la mémoire totale de l'application, incluez également les données d'émission et de réception au pic, les convertisseurs, les polices, le tampon de rendu et la zone de gestion de l'allocateur.
La mesure dans les mêmes conditions peut être reproduite avec `make test-embedded-log`. [Pilote utilisé pour la mesure](../../tests/measure_embedded_core.c)

## Séquence de contrôle utilisable dans les journaux

Avec `EXTENDED_VT=0`, les caractères de retour à la ligne (CR), de saut de ligne (LF), de retour arrière (BS) et de tabulation horizontale (HT) sont gérés. Le texte est rétroéclairé à la fin de la ligne et défile au bas de l'écran. Le `CSI` des tableaux est une séquence d'octet ESC (`0x1b`) et de `[`.

| Utilisation | Spécification |
| --- | --- |
| Couleur du caractère / couleur d'arrière-plan | `CSI … m`. Avant-plan `30–37`, `90–97`, arrière-plan `40–47`, `100–107`. `39` et `49` rétablissent chaque couleur par défaut, `0` rétablit les deux |
| Effacement de ligne | `CSI 0 K` de la position du curseur à la fin de la ligne, `CSI 1 K` du début de la ligne à la position du curseur, `CSI 2 K` de toute la ligne |
| Spécification de position avec `LOG_CURSOR=1` | `CSI n A/B/C/D` pour un déplacement relatif, `CSI n G` pour la spécification de colonne, `CSI row ; column H/f` pour la spécification de ligne et de colonne. Les lignes et les colonnes sont numérotées à partir de 1 |
| Affichage et suppression avec `LOG_CURSOR=1` | Afficher/masquer le curseur avec `CSI ? 25 h/l`. Supprimer depuis le curseur jusqu'à la fin de l'écran, depuis le début de l'écran jusqu'au curseur, et l'ensemble de l'écran avec `CSI 0/1/2 J` |

Par exemple, `"\r\033[32mOK\033[K"` affiche `OK` en vert au début de la ligne et efface l'ancienne affichage restant à sa droite. Les spécifications de titre (OSC) et les séquences de contrôle d'appareil (DCS) sont ignorées jusqu'à la fin lors de l'affichage des journaux. L'image Kitty dans la configuration Unicode est une autre fonction à sélectionner via `KITTY_GRAPHICS`. [Séquences de contrôle gérées par un terminal normal](./reference/terminal-sequences.md)

## Affichage du journal en ASCII et en 16 couleurs

Ceci est un exemple d'affichage d'un journal série alphanumérique reçu en UTF-8. On sélectionne une cellule ASCII à 16 couleurs et on utilise un SDK sans crochet de conversion externe.

```sh
sdk="$PWD/build/serial-sdk"
flags='-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0'
make install-core BUILD_DIR=build/serial CPPFLAGS="$flags" PREFIX="$sdk"
cc -std=c99 -I"$sdk/include" tests/test_embedded_log.c \
  "$sdk/lib/libboxrig.a" -lm -o build/serial/log-demo
build/serial/log-demo
```

La dernière commande envoie les journaux au terminal, puis vérifie le retour à la ligne, le défilement, les couleurs, l'effacement du caractère de fin de ligne et la plage de modification, avant d'afficher `PASS`. [Pilote C d'envoi des journaux](../../tests/test_embedded_log.c)

### Dessiner les cellules ayant subi des modifications

Récupérez les valeurs par défaut avec `boxrig_terminal_config_default()`, définissez `columns` et `rows`, puis générez le terminal. Pour les petites cellules, fixez `scrollback_capacity` à la valeur par défaut `0`. Transmettez les octets reçus à `boxrig_terminal_feed()`, et une fois le nombre d'octets traités vérifié, vous pouvez dessiner la zone modifiée avec la fonction suivante. Pour `paint`, passez la fonction côté application qui dessine un caractère et une couleur d'arrière-plan à l'emplacement spécifié.

```c
#include <boxrig/terminal.h>

void draw_log(boxrig_terminal *terminal,
    void (*paint)(size_t row, size_t column, const boxrig_cell_view *cell))
{
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        for (size_t i = 0; i < dirty.column_count; ++i) {
            size_t column = dirty.column + i;
            boxrig_cell_view cell;
            if (boxrig_terminal_get_cell(terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK)
                paint(dirty.row, column, &cell);
        }
    }
}
```

Les indices de la première ligne et de la première colonne utilisés dans l'API sont 0. Dans une petite cellule, `cell.text[0]` est un caractère ASCII, et `foreground.index` ainsi que `background.index` sont des numéros de couleur allant de 0 à 15. Les espaces effacés doivent également être recolorés avec la couleur d'arrière-plan. On ne peut accéder au texte d'une cellule que jusqu'au prochain changement de terminal.

Lorsque vous redimensionnez un écran utilisant des cellules ASCII et 16 couleurs, les cellules qui se chevauchent en haut à gauche restent, et l'ensemble de l'écran devient la cible du prochain rendu. Pour demander à l'application de redessiner toute la surface, utilisez `boxrig_terminal_invalidate()`. Si vous devez superposer un curseur, récupérez sa position et son état d'affichage avec `boxrig_terminal_get_cursor()`. Lorsque vous utilisez LovyanGFX sur Arduino ou ESP-IDF, la [fonction `draw()` de boxrig UI](./platforms/lovyangfx.md) est chargée de ce traitement de rendu. Lorsque vous effectuez un rendu personnalisé en utilisant [LVGL](https://github.com/lvgl/lvgl/) ou un autre outil, prévoyez un traitement équivalent au `paint` ci-dessus.

[sommaire de la documentation](./index.md)
