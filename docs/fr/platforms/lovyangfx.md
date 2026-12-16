# Afficher le terminal de boxrig sur l'écran de LovyanGFX

[English](../../en/platforms/lovyangfx.md) · [العربية](../../ar/platforms/lovyangfx.md) · [Español](../../es/platforms/lovyangfx.md) · Français · [हिन्दी](../../hi/platforms/lovyangfx.md) · [日本語](../../ja/platforms/lovyangfx.md) · [한국어](../../ko/platforms/lovyangfx.md) · [Português](../../pt/platforms/lovyangfx.md) · [Русский](../../ru/platforms/lovyangfx.md) · [简体中文](../../zh-CN/platforms/lovyangfx.md)

boxrig UI affiche le terminal sur l'écran de [LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1) initialisé par l'application. La même API de rendu peut être utilisée avec Arduino et ESP-IDF. Pour l'affichage des journaux, choisissez la version Compacte. Pour un terminal communiquant en double sens avec l'application, choisissez la version VT.

| Utilisation | Version compacte | Version VT |
| --- | --- | --- |
| Affichage | ASCII imprimable, 16 couleurs | UTF-8, 256 couleurs et spécification RGB, décorations de caractères, écran alternatif |
| Cellule standard | 8×13 pixels | 4×8 pixels. Peut être modifié lors de l'initialisation |
| Pour 320×240 pixels | 40 caractères × 18 lignes. Les 6 pixels du bas sont en dehors de la zone d'affichage | 80 caractères × 30 lignes |
| Entrée/sortie | Écriture de logs, contrôle du curseur, effacement | Réponse du terminal, touches, collage, focus, souris |
| Configuration pour Arduino | Valeur par défaut | `BOXRIG_VT=1` |
| Exemple de sketch | `BoxrigWrover` | `BoxrigVT`, [`BoxrigScroll`](#essayer-des-opérations-depuis-le-moniteur-série), `BoxrigGraphics` |

Quelle que soit la configuration, utilisez `#include <boxrig.h>`. Comme le code source est compilé avec le sketch, vous pouvez choisir les fonctionnalités pour chaque projet tout en utilisant la même bibliothèque. Si vous utilisez les [Kitty graphics](#afficher-des-images-en-version-vt), activez à la fois VT et le traitement d'images.

La version Compact affiche chaque position de caractère autre qu'ASCII par un `?`. La version VT interprète la largeur des caractères composés et des caractères à largeur complète. Les glyphes présents dans la police intégrée sont ASCII, les lignes de séparation, les blocs et les motifs en braille. Les glyphes nécessaires peuvent être ajoutés depuis l'application.

## Préparer l'écran

On passe en tant que cible de rendu soit un périphérique pouvant utiliser `lgfx::LGFXBase`, soit un écran mémoire déjà créé (`LGFX_Sprite`). Veuillez configurer le câblage, les panneaux, la vitesse de communication, la rotation et l'arrière-plan conformément à [l'exemple de configuration de LovyanGFX](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino). L'initialisation et la durée de vie de l'écran sont gérées par l'application.

Le fichier `WroverKit.h` de l'exemple est exclusivement destiné à l'ESP-WROVER-KIT utilisé pour les tests sur matériel réel. Cette carte mère a [cessé sa production](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). boxrig ne recommande pas l'achat d'un modèle spécifique. Pour le modèle que vous possédez, remplacez le traitement d'initialisation de l'écran.

Sur la machine de validation, le GPIO21, utilisé pour commuter entre les données et les commandes de l’LCD, est [partagé avec la broche de détection de la microSD](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html). Veuillez démarrer après avoir retiré la carte. Si le GPIO21 est à LOW au démarrage, l’exemple arrête l’initialisation.

## Exécuter l'exemple dans l'Arduino IDE

1. Préparez l'environnement de développement de la carte cible dans le gestionnaire de cartes.
2. Après l'avoir enregistré dans le gestionnaire de bibliothèques, recherchez `boxrig` et installez-le avec LovyanGFX, dont il dépend. Si vous l'intégrez manuellement, préparez LovyanGFX 1.3.1 ou une version ultérieure, récupérez `boxrig-<version>-arduino.zip` depuis [la version de boxrig](https://github.com/kekyo/boxrig/releases), puis sélectionnez-le dans « Sketch » → « Inclure une bibliothèque » → « Installer une bibliothèque au format.ZIP ».
3. Ouvrez l'un des éléments `BoxrigWrover`, `BoxrigVT` ou `BoxrigGraphics` depuis « Fichier » → « Exemples de sketches », vérifiez les paramètres de l'écran, puis effectuez l'écriture.
4. Lorsqu'il est lancé, `BoxrigGraphics` affiche un paysage et des animations. Dans les deux autres exemples, le moniteur série est configuré à 115 200 bps, avec CR et LF comme terminaison de ligne, puis `Hello boxrig` est envoyé. Un caractère apparaît à l'emplacement du curseur sur l'écran LCD. L'écran de démarrage de `BoxrigVT` affiche également `é` et `字`, auxquels un glyphe a été ajouté.

Sur ESP32, vous écrivez les arguments du compilateur dans `build_opt.h`, dans le même répertoire que le sketch. Aucun réglage n'est nécessaire pour Compact. Si vous n'utilisez que VT, utilisez la première ligne. Si vous affichez également des images, utilisez les deux lignes. Chaque exemple de sketch inclut les réglages nécessaires.

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[Sur Arduino, comme les sketches et les bibliothèques sont compilés séparément](https://docs.arduino.cc/arduino-cli/sketch-build-process/), les `#define` écrits uniquement dans le fichier `.ino` ne sont pas transmis à la bibliothèque. L'application de `build_opt.h` tant au C qu'au C++ est une fonctionnalité de [l'environnement de carte d'Espressif](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt). Dans d'autres environnements, veuillez transmettre la même valeur à l'ensemble du projet, par exemple via la configuration PlatformIO suivante.

## Utilisation avec PlatformIO

Dans un environnement Arduino, vous sélectionnez les bibliothèques avec [`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html) et les fonctionnalités avec `build_flags`. L'exemple suivant montre l'utilisation d'un VT prenant en charge les images après sa publication sur le PlatformIO Registry. Veuillez modifier `board` en fonction de la carte cible. PlatformIO récupérera également LovyanGFX.

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

Si vous utilisez l’archive ZIP, enregistrez-la à la racine du projet sous le nom `boxrig.zip` et indiquez `lib_deps = file://boxrig.zip`. Pour Compact, omettez `build_flags`. Pour VT sans images, indiquez seulement `-DBOXRIG_VT=1`. Pour compiler un exemple de sketch, copiez son fichier `.ino` et ses en-têtes dans `src/`, puis exécutez `pio run -e console -t upload`.

## Utilisation depuis ESP-IDF

Arduino n'est pas nécessaire. Dans `main/idf_component.yml` de l'application, spécifiez l'étiquette de la version que vous souhaitez utiliser. [IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies) récupère boxrig et LovyanGFX 1.3.1, puis enregistre les commits résolus dans `dependencies.lock`.

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

Si vous ajoutez un nouveau manifeste, exécutez `idf.py reconfigure`. La valeur par défaut est Compact. Dans `idf.py menuconfig`, sous « Component config » → « boxrig », sélectionnez VT et image, puis exécutez `idf.py build`. Vous pouvez également le spécifier dans [`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults) avant la première compilation.

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

Dans l'environnement ESP-IDF de PlatformIO, spécifiez `src_dir = main` avec `[platformio]`, et sélectionnez `framework = espidf` pour l'environnement concerné. Vous pouvez utiliser le même manifeste et le même fichier de configuration. Il n'est pas nécessaire d'ajouter LovyanGFX à `lib_deps`.

En exécutant la commande suivante dans le répertoire racine du dépôt, vous pouvez compiler le [projet PlatformIO](https://docs.platformio.org/en/latest/frameworks/espidf.html) destiné à la machine de validation. Lors de l'envoi, sélectionnez un environnement que vous souhaitez exécuter et ajoutez `-t upload`.

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

`lcd` affiche successivement 54 écrans dans la version Compacte, et sort les résultats récupérés à 115 200 bps. `uart` est un terminal VT à 2 Mbps sans contrôle de flux. `wifi` est un terminal VT qui reçoit les paramètres de connexion depuis USB et écoute sur le port TCP 8023. Sur la machine de validation, on débranche les deux de JP14. Pour la séquence de communication, veuillez consulter [l'exemple de notcurses-demo](https://github.com/kekyo/boxrig/blob/main/docs/ja/platforms/wrover-notcurses.md).

## Créer un terminal

L'exemple suivant, dans la version Compact, conserve les 26 pixels en haut de l'écran pour une autre affichage. Sur Arduino, les fonctions `print()` et `println()` de `Print` peuvent également être utilisées.

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    const uint8_t text[] = "\033[92m[OK]\033[0m Ready\r\n";
    if (logView.write(text, sizeof(text) - 1) != sizeof(text) - 1) return false;
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

La valeur de retour de `write(data, length)` est le nombre d'octets traités. Même si UTF-8 ou une séquence de contrôle sont répartis sur plusieurs écritures, la suite est interprétée. Les nombres de caractères et de lignes définis par `columns()` et `rows()` peuvent être obtenus.

| Élément de `BoxrigConfig` | Valeur par défaut | Comportement |
| --- | --- | --- |
| `x`, `y` | 0, 0 | Spécifie en pixels la distance depuis le coin supérieur gauche de l'écran après rotation. |
| `columns`, `rows` | 0, 0 | L'élément 0 utilise le nombre de caractères qui tient dans la largeur ou la hauteur restante. Les pixels fractionnaires ne sont pas réécrits. |
| `dma` | `true` | Effectue le rendu dans un autre buffer de ligne même pendant le transfert DMA. Si `false`, un seul buffer est utilisé pour un transfert synchrone. |
| `mergeGap` | 0 pour Compact, 1 pour VT | Spécifie le nombre maximal de cellules non modifiées qui peuvent être insérées entre les zones modifiées d'une même ligne lorsqu'elles sont envoyées groupées. |
| `cellWidth`, `cellHeight` | 4, 8 | Dans la version VT, la largeur et la hauteur d'une cellule sont spécifiées en pixels. Chacune doit être supérieure ou égale à 1. |

Par exemple, lors de la mise à jour de la première et de la troisième cellule, si `mergeGap = 0`, le transfert s'effectue deux fois. Si `mergeGap = 1`, tout est envoyé en une seule fois, y compris la deuxième cellule. Lorsqu'un glyphe est ajouté ou pour des dimensions de cellule autres que celles par défaut, `mergeGap` n'est pas utilisé, car la zone modifiée est redessinée ligne par ligne.

## Rendu et mémoire

`draw()` applique les modifications à l'écran et retourne après l'achèvement du transfert. Accédez à l'écran puis au terminal dans cet ordre. Lorsqu'un autre traitement a dessiné dans la même zone, appelez `draw()` après `invalidate()`. Pour faire pivoter l'écran ou modifier la taille du terminal, libérez le terminal avec `end()` puis recréez-le. Lors de la recréation, le contenu affiché revient à son état initial.

| Valeur de retour de `begin()` | Signification |
| --- | --- |
| `BOXRIG_STATUS_OK` | Le terminal est disponible. |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | Veuillez vérifier les spécifications de la zone d'affichage, des dimensions de la cellule et de la capacité. |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | Il n'y a pas assez de mémoire. |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | La taille spécifiée dépasse la limite maximale gérable. |
| `BOXRIG_STATUS_BUSY` | Un terminal est déjà créé. |

Dans la version Compact de 40 caractères × 18 lignes, la cellule et le cache de rendu occupent chacun 1 440 octets. Le buffer de ligne RGB565 utilise, pour chaque ligne, le nombre de caractères × la largeur de la cellule × la hauteur de la cellule × 2 octets. Pour la version Compact de 40 caractères, cela fait 8 320 octets. Pour la version VT standard de 80 caractères, cela fait 5 120 octets. Des informations de gestion du terminal ainsi que de la mémoire LovyanGFX sont nécessaires en plus. Si vous manquez d'espace mémoire, spécifiez `config.dma = false` ou réduisez le nombre de caractères.

Dans la version VT, vous pouvez ajuster les limites suivantes via `BoxrigConfig::limits`. La quantité réellement allouée varie en fonction des entrées.

| Élément | Valeur par défaut | Utilisation |
| --- | ---: | --- |
| `scrollbackRows` | 0 ligne | Historique de défilement de l'écran normal |
| `controlStringBytes` | 4 096 octets, 5 122 octets pour la version prenant en charge les images | 1 chaîne de caractères de commande |
| `outputBytes` | 16 384 octets | Total des réponses du terminal et des événements d'entrée |
| `hyperlinkBytes` | 4 096 octets | Total de la destination du lien et de l'identifiant |
| `hostItems`, `hostPayloadBytes` | 16 éléments, 4 096 octets | Événements et requêtes transmis à l'application |
| `clipboardBytes` | 0 octet | 1 opération sur le presse-papiers |
| `notificationBytes`, `pendingNotifications` | 0 octet, 0 éléments | Données d'une notification et nombre de notifications en attente |

L'historique de défilement, le presse-papiers et les notifications sont désactivés par défaut (valeur 0). Veuillez configurer les deux éléments relatifs aux notifications simultanément. Pour les autres éléments du tableau, spécifiez une valeur positive. La limite de sortie doit être suffisante pour contenir une seule réponse ou une seule entrée. Les fonctionnalités omises lors du compiler destiné à l'intégration, telles que la compression de l'historique et les points de contrôle, ne peuvent pas être utilisées même si l'espace est augmenté.

## Afficher des images en version VT

En utilisant [Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/), vous pouvez envoyer des images RGB, RGBA et PNG vers un terminal. La fonctionnalité prend en charge l'enregistrement et l'affichage des images, leur suppression, l'ordre de superposition, l'opacité, le redimensionnement, le découpage, le positionnement relatif, le positionnement à l'aide de caractères de substitution Unicode, ainsi que les animations. Veuillez utiliser le mode d'envoi des données directement vers le terminal. La compression zlib est également prise en charge. Les transferts qui font référence à des fichiers ou à de la mémoire partagée sur l'hôte sont désactivés.

L'édition intégrée de `boxrig/examples/BoxrigGraphics` contient une démo autonome. Aucun police externe, carte SD ou connexion réseau n'est nécessaire. Un marqueur turquoise apparaît en haut à droite, un paysage agrandi au double apparaît au centre, et un rectangle qui passe du rouge au vert au bleu apparaît en bas à droite. L'affichage sur ESP-WROVER-KIT constitue une démonstration technique. La vitesse de lecture de la vidéo dépend du volume de transfert et des performances du périphérique.

Si vous souhaitez essayer depuis le dépôt, récupérez les bibliothèques nécessaires avec la commande suivante, puis compilez l'environnement que vous utilisez.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

Sur Arduino, spécifiez `BOXRIG_VT=1` et `BOXRIG_KITTY_GRAPHICS=1`. Sur ESP-IDF, utilisez `CONFIG_BOXRIG_VT=y` et `CONFIG_BOXRIG_KITTY_GRAPHICS=y`.

Même dans la version prenant en charge les images, les valeurs par défaut des 6 entrées relatives aux images sont toutes égales à 0. Dans cet état, aucune réponse n'est fournie aux requêtes d'images. Pour activer les images fixes, spécifiez une valeur positive pour les 4 premières entrées. Dans l'exemple suivant, un terminal est créé sur l'écran `display` déjà initialisé, avec la même limite que la démo Wi-Fi.

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| Paramètre | Quantité à limiter |
| --- | --- |
| `graphicsStorageBytes` | Nombre total d'octets des pixels RGBA de toutes les images conservées |
| `graphicsDecodeBytes` | Nombre d'octets pouvant être utilisés pour le décodage d'une seule transmission |
| `graphicsImages` | Nombre d'images pouvant être enregistrées |
| `graphicsPlacements` | Nombre d'emplacements d'images. Les emplacements d'affichage générés par les caractères de substitution sont comptés séparément |
| `graphicsAnimationBytes` | Nombre d'octets nécessaires pour conserver les images de frame supplémentaires |
| `graphicsFrames` | Nombre de frames supplémentaires |

Lorsque vous utilisez une animation, spécifiez également des valeurs positives pour les deux derniers éléments, et [mettez à jour l'affichage même en l'absence d'entrée](#mettre-à-jour-lécran-de-la-version-vt). Pour le transfert d'images, une chaîne de contrôle d'au plus 5 122 octets au total, incluant l'en-tête et les données, est utilisée. Si `controlStringBytes` est inférieur à cette valeur lorsque l'image est valide, `begin()` renvoie `BOXRIG_STATUS_INVALID_ARGUMENT`.

Pour conserver une seule image de 320×240 pixels, 300 KiB sont nécessaires, quel que soit la taille du fichier PNG. L'espace maximal n'est pas réservé en bloc au démarrage. Outre les images enregistrées, des données en cours de décodage, une zone de gestion des emplacements et un tampon de rendu sont nécessaires. Lorsqu'un emplacement virtuel utilisant des caractères de substitution Unicode est enregistré, environ 338 KiB supplémentaires sont utilisés pour la gestion sur l'appareil de validation, avec 80 caractères et 30 lignes. Pour la réponse en cas de dépassement de capacité ainsi que pour le remplacement des images, veuillez consulter [Affichage des images dans le terminal](https://github.com/kekyo/boxrig/blob/main/docs/ja/reference/graphics.md).

## Parcourir l'historique de défilement dans la version VT et sélectionner des caractères

La fonction qui enregistre les lignes ayant défilé vers le haut depuis l'écran afin de les afficher ultérieurement est appelée défilement vers le haut. L'affichage de l'historique de défilement et la sélection de caractères sont des fonctions indépendantes. Par exemple, il est possible de copier des caractères uniquement depuis l'écran actuel sans enregistrer l'historique de défilement.

### Sélectionner des fonctionnalités lors du compiler

| Macro | Valeur par défaut | Fonctionnalité disponible si on le met à 1 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | Modification de la position d'affichage de l'historique de défilement et barre de défilement |
| `BOXRIG_LGFX_SELECTION` | 0 | Sélection normale, sélection rectangulaire, mise en surbrillance des résultats de recherche, copie en UTF-8 |

Dans PlatformIO, ajoutez le [flag de compilation](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html) suivant à l'environnement cible. Veillez à ne conserver que la ligne correspondant à la fonctionnalité utilisée.

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

Dans l'Arduino IDE pour ESP32, écrivez la ligne commençant par `-D` ci-dessus dans `build_opt.h`. Dans ESP-IDF, spécifiez `CONFIG_BOXRIG_VT=y` et, si nécessaire, ajoutez `CONFIG_BOXRIG_LGFX_SCROLLBACK=y` et `CONFIG_BOXRIG_LGFX_SELECTION=y`.

### Déterminer la capacité pour chaque terminal

Dans la `BoxrigConfig` transmise à `begin()`, définissez la limite en fonction de la mémoire disponible. Les valeurs suivantes sont des exemples de configuration de `BoxrigScroll`.

```cpp
BoxrigConfig config;
config.limits.scrollbackRows = 12;
#if BOXRIG_LGFX_SCROLLBACK
config.scrollbarWidth = 4;
#endif
#if BOXRIG_LGFX_SELECTION
config.limits.selectionRows = 8;
config.limits.copyBytes = 256;
#endif
```

| Élément | Valeur par défaut | Limite et comportement |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | Nombre de lignes conservées sur l'écran normal. Si la valeur est 0, aucune ligne n'est sauvegardée. L'historique de défilement du core peut être configuré même sans intégrer de fonction d'affichage |
| `scrollbarWidth` | 0 | Largeur réservée à droite de la zone de texte. Si la valeur est 0, la barre n'est pas affichée. Elle peut atteindre une cellule au maximum. Lorsque le nombre de caractères est déterminé automatiquement, cette largeur est déduite au préalable |
| `limits.selectionRows` | 0 | Nombre de lignes pouvant être sélectionnées simultanément. Si la valeur est 0, le nombre de lignes de l'écran constitue la limite supérieure. Les lignes répétées sont comptées séparément |
| `limits.copyBytes` | 4,096 | Nombre d'octets du résultat de la copie, sauts de ligne inclus. Si cette valeur est 0, la copie est désactivée |

L'espace de gestion nécessaire lors de l'élargissement d'une sélection est égal au nombre maximal de lignes sélectionnées multiplié par `sizeof(boxrig_text_snapshot_row_range)`. Lorsque la sélection est annulée, cet espace est libéré. La copie nécessite en outre de la mémoire pour conserver la chaîne de caractères et les informations de position. Si le nombre de lignes ou le nombre d'octets dépasse la limite, `BOXRIG_STATUS_LIMIT_EXCEEDED` est retourné. La sélection originale est conservée, et la copie partielle n'est pas retournée.

### Modifier la position d'affichage et la sélection

Dans le tableau suivant, `vt` représente un terminal initialisé.

| Action | Appel |
| --- | --- |
| Se déplacer d'une ligne vers le haut, d'une ligne vers le bas | `vt.scrollBy(1)`, `vt.scrollBy(-1)` |
| Se déplacer jusqu'à la ligne la plus ancienne conservée | `vt.scrollTo(vt.historyRows())` |
| Retourner à la sortie la plus récente | `vt.scrollTo(0)` |
| Récupérer le nombre de lignes en arrière depuis l'affichage le plus récent | `vt.scrollOffset()` |

Sur l'écran alternatif, il n'est pas possible de se déplacer dans l'historique de défilement. Même pendant la consultation de l'historique, le terminal traite les entrées et répond avec la position la plus récente du curseur.

Commencez la sélection avec `vt.beginSelection(row, column)` et déplacez le point final avec `vt.extendSelection(row, column)`. L'origine des lignes et des caractères est le coin supérieur gauche de l'écran actuel (ligne 0, caractère 0). Les caractères du point de départ et du point final sont également inclus dans la sélection. Lorsqu'un caractère à largeur complète touche l'un ou l'autre des caractères, l'ensemble du caractère est sélectionné. Pour une sélection rectangulaire, définissez le 3e argument de `beginSelection` sur `true`. Il est également possible de se déplacer dans l'historique de défilement avant de spécifier le point final.

Lorsque l'on passe `boxrig_text_search_result` obtenu par la recherche de chaîne de caractères dans le core à `vt.selectMatch(result)`, la plage de correspondance est sélectionnée. La position d'affichage ne change pas. La sélection peut être annulée avec `vt.clearSelection()`. Si vous modifiez la position d'affichage ou la sélection, appelez `vt.draw()`. La sélection est annulée lorsque le contenu de la ligne sélectionnée change, lorsqu'elle disparaît de l'historique de défilement, ou lorsqu'un passage de l'écran normal à l'écran alternatif a lieu.

La chaîne de caractères obtenue avec `vt.copySelection(&copy)` reste valide même après désélection. Pour la sélection normale, les sauts de ligne automatiques sont reliés. Pour la sélection rectangulaire, les espaces sont conservés et chaque ligne est séparée par LF. L'application peut choisir la destination de copie. L'exemple suivant est du code pour l'envoi en série.

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### Essayer des opérations depuis le moniteur série

Ouvrez un `BoxrigScroll` avec les deux fonctionnalités activées. Dans les paramètres du dispositif de validation du dépôt, vous pouvez écrire avec `pio run -e esp-wrover-kit-scroll -t upload`. Réglez le moniteur série sur 115 200 bps, puis envoyez `h`, `r` et `c` dans cet ordre. Sur le dispositif de validation, il revient au début, sélectionne en surbrillance les numéros de ligne `02`, `03` et `04`, puis les affiche répartis sur 3 lignes.

Se déplacer d'une ligne à la fois avec `u` et `d`, et revenir à la sortie la plus récente avec `l`. `s` pour la sélection normale, `r` pour la sélection rectangulaire, `e` pour étendre la sélection jusqu'à la 4e ligne de l'affichage actuel, `c` pour copier, `x` pour annuler.

## Mettre à jour l'écran de la version VT

À `advanceTime(ms)`, on passe des millisecondes qui augmentent de façon monotone à partir d'un point de départ tel que le démarrage. Même en l'absence d'entrée, si `nextDeadline(deadline)` renvoie `true`, on appelle `advanceTime(ms, &redraw)` à ce moment-là. Si `redraw` est vrai, mettez à jour l'affichage avec `draw()`. Le traitement de transmission de l'heure peut être intégré au cycle d'événements de l'application.

- Le clignotement normal des caractères et le curseur clignotant changent d'affichage toutes les 500 millisecondes, tandis que le clignotement rapide change d'affichage toutes les 150 millisecondes. Pendant la mise à jour synchrone, le rendu est mis en attente, puis reprend en cas d'instruction d'arrêt ou d'expiration du délai.
- Prend en charge les couleurs claires, le gras, l'italique, l'inversion, la dissimulation, le soulignement barré et le soulignement coloré. Les soulignements peuvent être simples, doubles, ondulés, pointillés ou discontinus. Le curseur peut être choisi parmi le bloc, le soulignement et la barre verticale.
- Pour une largeur de 4 pixels, l'épaisseur de la ligne ou une largeur fractionnaire est approximée. Par exemple, pour `▕` qui remplit le huitième de la partie droite, un pixel est utilisé. Lors du transfert vers l'écran LCD, les couleurs sont converties en 5 bits pour le rouge, 6 bits pour le vert et 5 bits pour le bleu.

### Ajouter un glyphe

`BoxrigVT/SampleGlyphs.h` contient des exemples de dessin de `e` avec accent ligature, de `é`, et de `字` de largeur à deux chiffres. Veuillez spécifier `config.glyph = sample_glyph` avant `begin()`. Si nécessaire, transmettez les données de l'application à `glyphContext` et maintenez-les valides jusqu'à `end()`.

La fonction reçoit, via `boxrig_render_cell`, une chaîne UTF-8 contenant des caractères de liaison, le nombre d'octets, le nombre de caractères occupés et les attributs des caractères. L'alignement des pixels est par lignes, en partant du coin supérieur gauche, avec un octet par pixel. La largeur est égale à la largeur de la cellule multipliée par le nombre de caractères. Parmi les zones initialisées à zéro par l'UI, elle met à 1 les pixels correspondant aux caractères et renvoie `true`. Si elle renvoie `false`, elle dessine la position du signe au début de la chaîne de caractères transmise avec la police intégrée. Si ce signe n'est pas pris en charge, elle le remplace par `?`. Même si le glyphe intégré est agrandi ou réduit pour s'adapter aux dimensions de la cellule, le nombre de caractères occupés ne change pas.

La chaîne de caractères et la zone de pixels ne peuvent être consultées qu'au cours de l'exécution de la fonction. La libération est effectuée par l'UI. Ne modifiez pas le terminal depuis l'intérieur de la fonction.

### Envoyer la réponse et les entrées du terminal

`drainOutput(stream)` envoie les réponses et les entrées du terminal dans l'ordre de leur génération. `stream.write(data, length)` doit retourner le nombre d'octets ayant pu être transmis. S'il est égal à 0, il retourne `BOXRIG_STATUS_WOULD_BLOCK` en laissant les données non transmises. La fonction est appelée à nouveau lorsque la transmission devient possible. Même si `write()` n'a traité qu'une partie des données reçues, envoyez d'abord la sortie, puis transmettez uniquement les données non traitées.

Le périphérique d'entrée est initialisé côté application. Les opérations suivantes peuvent être testées même en l'absence de périphérique. `vt` représente un `Boxrig` initialisé. Pour la saisie de clés, on utilise soit le format normal choisi par le point de connexion, soit le format du clavier Kitty.

```cpp
boxrig_key_event key{};
key.key = BOXRIG_KEY_UP;
vt.sendKey(key);
vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0});
vt.sendPaste({BOXRIG_PASTE_CHUNK, "hello", 5});
vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0});
vt.sendFocus(true);

boxrig_mouse_event tap{};
tap.button = BOXRIG_MOUSE_BUTTON_LEFT;
vt.sendPointer(12, 24, tap);
tap.action = BOXRIG_MOUSE_RELEASE;
vt.sendPointer(12, 24, tap);
```

Lors de l'envoi réel, vérifiez chaque valeur de retour. Si elle est `BOXRIG_STATUS_WOULD_BLOCK`, envoyez la sortie puis réessayez la même opération. Séparez chaque fragment à coller par des limites de caractères UTF-8. Les rapports de focus et de souris nécessitent une requête de la destination de connexion.

`sendPointer()` soustrait la position de début d'affichage des coordonnées de pixel après rotation, puis divise par la taille de la cellule pour obtenir la colonne et la ligne. Si la valeur est en dehors de la plage, il renvoie `BOXRIG_STATUS_INVALID_ARGUMENT`. Si les coordonnées des pixels et des cellules dans le terminal sont déjà connues, transmettez-les à `sendMouse()`.

### Réception d'événements dans une application

Lorsqu'une fonction est spécifiée dans `config.hostObserver`, `drainOutput()` notifie les demandes de modification du son, du titre, du répertoire de travail, de la taille de l'écran, etc. En passant la configuration suivante à `begin()`, il est possible d'enregistrer le nombre de sonneries, le nombre d'octets du titre et du répertoire de travail, ainsi que la taille d'écran demandée.

```cpp
struct Observed {
    unsigned bells = 0;
    size_t titleBytes = 0;
    size_t directoryBytes = 0;
    boxrig_grid_size_request requested{};
};
static Observed state;
BoxrigConfig config;
config.hostContext = &state;
config.hostObserver = [](void *context, const boxrig_host_item &item) {
    auto &seen = *static_cast<Observed *>(context);
    switch (item.type) {
    case BOXRIG_HOST_ITEM_BELL: ++seen.bells; break;
    case BOXRIG_HOST_ITEM_TITLE: seen.titleBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_WORKING_DIRECTORY: seen.directoryBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_GRID_RESIZE: seen.requested = item.grid_resize; break;
    default: break;
    }
};
```

Fournissez dans `hostContext` des données qui restent accessibles jusqu’à l’appel à `end()`. Le titre (OSC 0, 1, 2) et le répertoire de travail (OSC 7) occupent `item.payload_length` octets à partir de `item.payload`. Pendant l’appel, copiez les éléments de la notification dont vous avez besoin. Ne modifiez pas le terminal. Si `request_id` vaut 0, aucune réponse n’est nécessaire. Pour toute requête dont l’identifiant est différent de 0, l’interface termine la requête avec `BOXRIG_HOST_REQUEST_UNAVAILABLE`, qu’une fonction soit enregistrée ou non. Elle ne redimensionne pas l’écran et ne manipule pas le presse-papiers automatiquement.

L'URL du lien et sa longueur peuvent être vérifiées à l'aide de `hyperlink_uri` et `hyperlink_uri_length` de la `boxrig_cell_view` obtenue avec `boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)`. L'interface utilisateur n'ouvre pas le lien. L'élimination, la modification de taille et l'extraction de la plage modifiée du core référencé par `terminal()` doivent être confiées à l'interface utilisateur.

## Environnements testés

L'appareil réel sur lequel nous avons effectué la vérification est l'ESP-WROVER-KIT équipé d'un ILI9341. Nous avons utilisé LovyanGFX 1.3.1 ainsi qu'Arduino ESP32 2.0.17 ou ESP-IDF 6.0. Conformément aux [paramètres de LovyanGFX](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039), l'écriture sur l'écran LCD s'effectue à 40 MHz et la lecture à 20 MHz. Ce réglage dépasse les conditions de fonctionnement de l'SPI à 4 fils indiquées à la [section 18.3.4 de la spécification de l'ILI9341](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243). À 80 MHz, l'image lue présentait des erreurs.

Sur la machine de validation, nous avons confirmé que même pour un `LGFX_Sprite` de 55×91 pixels, les pixels situés en dehors de la plage spécifiée ne changent pas. Sur ESP32-S3 et ESP8266, nous avons vérifié jusqu'au compiler du sketch utilisant l'écran mémoire en version Compacte. Pour l'affichage sur les autres modèles ainsi que la possibilité d'utiliser le DMA, veuillez vérifier selon la configuration de chaque modèle.

boxrig est sous licence MIT. Les glyphes de 8×13 pixels proviennent de [X11 Misc Fixed en domaine public](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243). L'édition intégrée inclut [utf8proc](https://github.com/JuliaStrings/utf8proc), [libpng](https://github.com/pnggroup/libpng) et [zlib](https://github.com/madler/zlib), chacun accompagné de sa propre licence.
