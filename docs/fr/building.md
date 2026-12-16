# Compiler et installation

[English](../en/building.md) · [العربية](../ar/building.md) · [Español](../es/building.md) · Français · [हिन्दी](../hi/building.md) · [日本語](../ja/building.md) · [한국어](../ko/building.md) · [Português](../pt/building.md) · [Русский](../ru/building.md) · [简体中文](../zh-CN/building.md)

Il s'agit de la procédure consistant à compiler boxrig à partir du code source et à préparer les en-têtes ainsi que les bibliothèques à utiliser dans l'application. Elle repose fondamentalement sur GCC et GNU Make sous Linux, tandis que pour Windows, la compilation croisée est effectuée avec MinGW-w64.

Lorsque vous interprétez la sortie du terminal sans utiliser l'écran, ou lorsque vous implémentez vous-même le rendu, vous utilisez boxrig core. Pour l'intégrer dans une fenêtre existante, ajoutez boxrig UI ainsi que les bibliothèques de l'environnement cible. Une configuration permettant de communiquer avec un shell nécessite en outre les bibliothèques de session et de PTY. Pour choisir, consultez [Configuration des bibliothèques](../../README_fr.md#choix-des-bibliothèques). Pour le programme à tester après création, consultez [Premiers pas](./getting-started.md).

## Préparer le code source et les dépendances

```sh
git clone --recursive https://github.com/kekyo/boxrig.git
cd boxrig
```

Si vous utilisez des sources déjà récupérées, exécutez `git submodule update --init` dans le répertoire racine du dépôt. Les sources de dépendances en version fixe seront placées dans `deps/`. Il n'est pas nécessaire de modifier directement le code externe.

Les principaux environnements de développement référencés par le Makefile sont les suivants. Les conditions de version sont basées sur les définitions de compilation de cet arbre de sources. Veuillez installer sur le système d'exploitation les paquets de développement nécessaires à la configuration que vous utilisez.

| Utilisation | Ce dont il faut |
| --- | --- |
| Commun | GCC, GNU Make, Git, pkg-config |
| X11 | Xlib, XComposite, XRender, XFixes, GLib/GIO |
| Rendu des caractères sous Linux | Pango 1.50 ou ultérieur, Cairo 1.18 ou ultérieur, PangoCairo, PangoFT2, Fontconfig |
| GTK 3/4 | GTK 3.24 ou ultérieur/GTK 4.14 ou ultérieur, IBus 1.5.29 ou ultérieur, client Wayland. Dans la configuration par défaut prenant en charge GL, libepoxy |
| Wayland natif | Client/serveur Wayland 1.22 ou ultérieur, xkbcommon 1.6 ou ultérieur, IBus 1.5.29 ou ultérieur, wayland-scanner, wayland-cursor |
| OpenGL | Paquets de développement pour OpenGL et EGL. Dans la version Wayland, wayland-egl est également utilisé |
| Windows | MinGW-w64 pour amd64 et i686. Le g++ correspondant est également utilisé pour les parties d'exemple écrites en C++ |
| Génération des en-têtes de configuration du SDK et des informations de licence | Dépendances de développement de Node.js, npm, [outil de génération](../../tools/codegen/package.json) |
| Génération des paquets destinés à la distribution | Bash, tar, gzip, zip. Pour plusieurs cibles Linux, Podman et QEMU/binfmt |

Le Makefile commun interroge également, lors de la lecture des paramètres, les dépendances autres que la cible spécifiée. Même si vous ne liez pas d'UI inutile, un message d'erreur d'absence de pkg-config peut apparaître. Veuillez d'abord vérifier la configuration que vous installez et la cible que vous avez exécutée.

Le core par défaut inclut utf8proc pour le traitement Unicode, ainsi que libpng et zlib pour les images PNG, et les intègre dans `libboxrig.a`. Les applications qui n'utilisent que le core n'ont pas besoin de lier X11 ou GTK. Pour les bibliothèques système nécessaires au compiler et à l'exécution de l'UI, veuillez consulter le tableau ci-dessus pour chaque environnement.

Le chemin direct vers fcitx 5/4 utilise la communication D-Bus de GLib/GIO, il n'est donc pas nécessaire de disposer d'un paquet de développement pour fcitx. Au moment de l'exécution, le démon et le moteur d'entrée de la génération utilisée sont requis. Le fonctionnement a été vérifié pour 5.1.7, 5.1.12, 5.1.19 ainsi que pour 4.2.9.9. Lorsque vous utilisez Mozc sous Debian/Ubuntu, les versions de la branche 5 nécessitent `fcitx5` et `fcitx5-mozc`, tandis que les versions de la branche 4 nécessitent `fcitx` et `fcitx-mozc`.
Lorsque vous affichez les candidats de système sous X11 de la version 4, installez également une interface utilisateur telle que `fcitx-ui-classic`. Si vous déléguez la saisie à GTK, veuillez également installer le module IME correspondant pour GTK. Pour connaître la couverture de la connexion directe et de la délégation, consultez [Saisie et IME](./input-ime.md).

Avant d'installer le SDK pour Linux ou Windows, préparez l'outil qui génère les en-têtes de configuration, etc. Même si vous ne générez que la version Windows avec `./build_package.sh --target win32`, exécutez d'abord la commande suivante.

```sh
npm ci --prefix tools/codegen
```

La définition des extensions Wayland est générée à partir de la version fixe [wayland-protocols 1.50](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tags/1.50). Les en-têtes et les fichiers C générés sont placés dans `build/` et ne sont pas inclus dans le SDK public.

## Compiler pour Linux

Lorsque vous créez ensemble une bibliothèque et une démo pour Linux, exécutez ce qui suit.

```sh
make native
```

Si vous ne lancez que `make`, le compilera pour Windows amd64/i686 en plus de Linux. Si vous n'utilisez pas Windows, veuillez spécifier `native`.

| Livrables requis | Commande | Principale destination de sortie |
| --- | --- | --- |
| core uniquement | `make core` | `build/libboxrig.a` |
| Démo GTK 3 | `make boxrig-term-gtk3` | `build/boxrig_term/gtk3/boxrig_term` |
| Démo GTK 4 | `make boxrig-term-gtk4` | `build/boxrig_term/gtk4/boxrig_term` |
| démo Wayland natif | `make boxrig-term-wayland` | `build/boxrig_term/wayland/boxrig_term` |
| démo X11 | `make build/boxrig_term/x11/boxrig_term` | même chemin |

L'UI commune, la communication et la connexion POSIX correspondent respectivement à `build/libboxrig-ui.a`, `build/libboxrig-session.a` et `build/libboxrig-posix.a`. Les bibliothèques statiques par environnement sont également placées dans `build/`.

### Utiliser la bibliothèque partagée Linux

Les versions partagées core, UI, session et POSIX peuvent être créées et installées avec la commande suivante.

```sh
make shared-base BUILD_DIR=/tmp/boxrig-build
make install-shared-base BUILD_DIR=/tmp/boxrig-build PREFIX="$HOME/.local"
pkg-config --cflags --libs boxrig-ui boxrig-posix
```

Le répertoire de destination est `BUILD_DIR/shared/`. Si cette spécification est omise, le répertoire sera `build/shared/`. Comme des objets PIC destinés à la version partagée sont utilisés, le répertoire de sortie diffère d'un compilage statique normal. Le répertoire d'installation contiendra à la fois la version partagée et la version statique. Le SONAME de la version partagée est par exemple `libboxrig.so.0`. Dans le répertoire de distribution, veuillez inclure le `.so.0` de la bibliothèque utilisée ainsi que la bibliothèque boxrig qui en est une dépendance.
Il est possible de charger les dépendances du même répertoire, mais il faut configurer l'application pour rechercher ce répertoire. Utilisez le chemin de recherche de la bibliothèque standard, le RUNPATH de l'application, ou `LD_LIBRARY_PATH`.

Spécifiez des chemins absolus ne contenant aucun espace pour `PREFIX`, `LIBDIR`, `INCLUDEDIR` et `PKGCONFIGDIR`. Vous pouvez utiliser `DESTDIR` pour le staging. Les informations pkg-config générées étant des chemins relatifs par rapport au répertoire d'installation, elles restent utilisables même si l'ensemble du SDK est déplacé. Si vous les placez dans un emplacement personnalisé, ajoutez ce `lib/pkgconfig` à `PKG_CONFIG_PATH`.
Si vous souhaitez également obtenir les dépendances de la version statique, utilisez `pkg-config --static --libs`. Lorsque la version partagée se trouve au même emplacement de recherche, la sélection du lien statique nécessite également des paramètres côté compilateur et liant. L'API publique est constituée des fonctions déclarées dans les en-têtes installés. Le symbole `BOXRIG_PRIVATE_0` n'est pas utilisé depuis l'application. Les bibliothèques libpng, zlib et utf8proc fournies avec le package ne sont pas publiques et sont indépendantes des codecs utilisés par l'application ou par GTK.

Lorsque vous utilisez les 15 types au total destinés à Linux dans la version partagée, exécutez ce qui suit.

```sh
make shared
make install-shared PREFIX="$HOME/.local"
PKG_CONFIG_PATH="$HOME/.local/lib/pkgconfig" pkg-config --cflags --libs boxrig-x11-ogl
```

`make native` seul génère la version statique. Pour la version partagée, veuillez spécifier `shared` ci-dessus. Le SDK Linux du package de distribution contient les 15 types de bibliothèques partagées et statiques suivants. Les noms des tableaux sont précédés de `lib` et de `.so.0`. La bibliothèque `.so` utilisée lors du lien est également incluse.

| Utilisation | Nom de la bibliothèque |
| --- | --- |
| Fondamentaux | `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| Widgets GTK | `boxrig-gtk3`, `boxrig-gtk4` |
| X11, Wayland | `boxrig-x11`, `boxrig-wayland` |
| Rendu OpenGL | `boxrig-render-ogl`, `boxrig-x11-ogl`, `boxrig-wayland-ogl` |
| Notifications et effets d'arrière-plan | `boxrig-notification`, `boxrig-background-wayland`, `boxrig-background-gtk3`, `boxrig-background-gtk4` |

Lorsque vous n'utilisez qu'une partie des configurations, spécifiez la cible suivante. Les bibliothèques dépendantes nécessaires de boxrig y sont également incluses.

| Configuration requise | Compiler | Installation |
| --- | --- | --- |
| 4 types de base | `shared-base` | `install-shared-base` |
| GTK3 ou GTK4 | `shared-gtk3` ou `shared-gtk4` | `install-shared-gtk3` ou `install-shared-gtk4` |
| X11, Wayland | `shared-native` | `install-shared-native` |
| OpenGL et X11, Wayland | `shared-opengl` | `install-shared-opengl` |
| Notifications et effets d'arrière-plan et X11, Wayland | `shared-effects` | `install-shared-effects` |

Les widgets GTK permettent également de choisir une configuration utilisant uniquement Cairo avec `GTK_OPENGL=0`. La version du `.pc` généré peut être spécifiée avec `BOXRIG_VERSION`. Dans les paquets distribués, elle correspondra à la version obtenue par `screw-up`. Le nom de pkg-config est identique au nom de la bibliothèque ci-dessus. Pour le lien partagé, utilisez `pkg-config --cflags --libs`. Pour obtenir également les dépendances nécessaires au lien statique, ajoutez `--static`.

## Compiler en mode croisé pour Windows

```sh
make win32
```

Si une seule des deux est nécessaire, utilisez `make win32-amd64` ou `make win32-i686`. La bibliothèque sera générée dans `build/win32/amd64/` ou `build/win32/i686/`, et la démo de terminal dans `build/boxrig_term/win32/<arch>/`.

Une connexion PTY normale utilise ConPTY fourni avec Windows. Il n'est pas nécessaire d'obtenir ConPTY via NuGet pour le compiler ou l'installation du SDK standard. Veuillez vérifier [la prise en charge](./compatibility.md) pour les conditions d'exécution sous Windows.

## Générer le paquet de distribution

Pour générer uniquement [boxrig UI pour Arduino et ESP-IDF](./platforms/lovyangfx.md), préparez Git, GNU Make, un compilateur C, Node.js 22.12 ou ultérieur, npm, npx et zip, puis exécutez `./build_package.sh --target arduino`. Un seul ZIP contiendra le core, l'UI pour LovyanGFX, des exemples de sketch, des guides d'utilisation en japonais et en anglais, utf8proc, libpng, zlib ainsi que les licences correspondantes. Le choix de Compact, VT et Kitty graphics s'effectue lors du compiler côté utilisateur.

Pour tester la bibliothèque déployée sur l'hôte, exécutez `make test-arduino-package`. Une fois l'environnement de carte ESP32 d'Espressif et LovyanGFX installés dans la CLI Arduino, et PlatformIO également préparé, vous pouvez compiler les trois configurations dans chaque environnement à l'aide de `make test-arduino-consumers` à partir du ZIP de distribution. Aucune écriture sur le matériel réel n'est effectuée.

La version Linux est générée avec des conteneurs Podman distincts pour chaque destination de distribution et chaque CPU. Les cibles sont les 9 types suivants. La version Windows est générée, comme précédemment, pour amd64 et i686 avec MinGW-w64 sur l'hôte.

| Lieu de distribution | Version | CPU |
| --- | --- | --- |
| Debian | 13（trixie） | x86_64、i686、arm64、armv7l、riscv64 |
| Ubuntu | 24.04 | x86_64、arm64 |
| Ubuntu | 26.04 | x86_64、arm64 |

L'hôte nécessite Podman, GNU Make, Git, tar, Node.js 22.12 ou ultérieur, ainsi que npm et npx. Pour Node.js, veuillez utiliser une version satisfaisant [les exigences de dépendances de l'outil de génération](../../tools/codegen/package-lock.json). Pour une architecture différente de celle de l'hôte, il est également nécessaire d'enregistrer les gestionnaires QEMU et binfmt. Pour plus de détails, consultez [la compilation pour plusieurs architectures avec Podman](https://docs.podman.io/en/v4.9.3/markdown/podman-build.1.html). Si vous générez également la version Windows, préparez l'environnement de compilation croisée mentionné ci-dessus.

Créez d'abord une image contenant les bibliothèques dépendantes, puis générez le paquet.

```sh
./prereq.sh
./build_package.sh
```

`prereq.sh` réutilise l'image déjà créée. Si vous mettez à jour les dépendances, recréez-la avec `./prereq.sh --force`. Pour cibler spécifiquement, spécifiez les mêmes `--distro`, `--release` et `--arch` pour les deux.

```sh
./prereq.sh --distro debian --arch i386,armhf,riscv64
./build_package.sh --target linux --distro debian --arch i386,armhf,riscv64 --jobs 8
```

Plusieurs filtres peuvent être spécifiés pour chaque filtre, séparés par des virgules. `amd64` est traité comme `x86_64`, `i386` comme `i686`, `aarch64` comme `arm64`, et `armhf` comme `armv7l`. Pour les versions, `13`, `noble` et `resolute` peuvent également être spécifiés, correspondant respectivement à `trixie`, `24.04` et `26.04`. L'ajout de `--list-targets` permet de consulter la liste des cibles sans créer d'image ni de paquet.

`build_package.sh` initialise les sous-modules nécessaires. Sauf si vous ne générez que la version Windows, il exécute également `npm ci`. Le répertoire de sortie est `artifacts/` situé directement sous le répertoire du dépôt. Par défaut, il génère 9 versions Linux, 2 versions Windows et 1 ZIP commun à Arduino et ESP-IDF. Le numéro de version est obtenu en exécutant la commande format de [screw-up](https://github.com/kekyo/screw-up#format-command) avec `npx --yes screw-up format -f -e '{version}'`.

| Nom du fichier | Cible |
| --- | --- |
| `boxrig-<version>-linux-<distro>-<release>-<arch>.tar.gz` | SDK Linux destiné à la destination spécifiée et à l'architecture CPU |
| `boxrig-<version>-win32-amd64.zip` | Windows 64 bits |
| `boxrig-<version>-win32-i686.zip` | Windows 32 bits |
| `boxrig-<version>-arduino.zip` | Bibliothèque de code source commune à Arduino IDE, PlatformIO et ESP-IDF |

Par exemple, la version x86_64 d'Ubuntu 24.04 est `boxrig-0.1.0-linux-ubuntu-24.04-x86_64.tar.gz`. Le même numéro de version figure également dans les noms des répertoires de décompression pour les versions Linux et Windows. Le ZIP destiné à Arduino et ESP-IDF est décompressé dans `boxrig/`. Ce dossier peut également être utilisé comme composant d'ESP-IDF.
Pour la version Linux, veuillez choisir en fonction du répertoire de distribution et du processeur indiqués dans le nom du fichier.

Chaque archive de la version Linux et de la version Windows contient le SDK de l'OS cible, le démon terminal, l'emitter, le README en anglais et les documents de licence. Le code source des exemples d'utilisation n'est pas inclus. Veuillez consulter [examples/](../../examples/) du dépôt. Les documents en japonais ne sont pas inclus. Vous pouvez consulter la version japonaise en ligne depuis le README. Les démons terminaux Linux sont `bin/boxrig_term_x11`, `boxrig_term_gtk3`, `boxrig_term_gtk4` et `boxrig_term_wayland`.
La version Windows inclut `bin/boxrig_term.exe` ainsi que le lanceur.

Chaque cible est traitée successivement. `--jobs` indique le nombre de processus parallèles de Make au sein d'une cible. La valeur par défaut est la variable d'environnement `JOBS`, et si elle n'est pas spécifiée, c'est le nombre de cœurs CPU de l'hôte. Ce n'est qu'après le succès de toutes les cibles sélectionnées que l'archive du même nom est remplacée. Si l'image destinée au conteneur n'a pas encore été créée, les commandes nécessaires de `prereq.sh` sont affichées, puis l'exécution se termine.

Lorsque vous ne générez que la version Windows, utilisez `./build_package.sh --target win32`. Lorsque vous générez la version Linux dans l'environnement de développement hôte, utilisez `./build_package.sh --target native`. Dans ce cas, le nom est `boxrig-<version>-linux-<arch>.tar.gz`, où `<arch>` est le résultat de `uname -m`.

La vérification des scripts sans compilation s'exécute avec `bash tests/check_package_scripts.sh`, et les tests globaux avec `make -j1 test`. La vérification des packages des tests globaux concerne les versions Linux et Windows de l'hôte.

## Installer les modules nécessaires

Spécifiez le répertoire d'installation avec `PREFIX`. Si vous souhaitez tester sans écrire dans le système, vous pouvez spécifier le sous-répertoire `build/` du dépôt.

```sh
make install-gtk4 PREFIX="$PWD/build/sdk-gtk4"
```

| Configuration utilisée | Cible d'installation | Nom de pkg-config |
| --- | --- | --- |
| Seule la bibliothèque statique du noyau | `install-core` | Spécifier directement `lib/libboxrig.a` |
| GTK 3 | `install-gtk3` | `boxrig-gtk3` |
| GTK 4 | `install-gtk4` | `boxrig-gtk4` |
| Wayland natif | `install-wayland` | `boxrig-wayland` |
| API de rendu OpenGL | `install-render-ogl` | `boxrig-render-ogl` |
| Composant X11 OpenGL | `install-x11-opengl` | `boxrig-x11-ogl` |
| Composant Wayland OpenGL | `install-wayland-opengl` | `boxrig-wayland-ogl` |
| Core Win32 | `install-core-win32-amd64` | `boxrig` |
| UI standard Win32 | `install-win32-amd64` | `boxrig-win32` |
| OpenGL Win32 | `install-win32-opengl-amd64` | `boxrig-render-ogl`, `boxrig-win32-ogl` |
| API de rendu Direct3D 11 | `install-render-d3d11-amd64` | `boxrig-render-d3d11` |
| Composant Direct3D 11 | `install-win32-d3d11-amd64` | `boxrig-win32-d3d11` |

La version i686 pour Windows remplace la fin de la cible par `i686`. Pour des architectures différentes, veuillez spécifier un autre emplacement d'installation.

Les notifications ainsi que les effets d'arrière-plan pour GTK et Wayland disposent également d'une cible d'installation distincte. Lors de leur utilisation, veuillez consulter [le guide sur l'arrière-plan](./background.md) ainsi que les en-têtes publics. Pour une configuration autonome ne disposant pas de cible d'installation, la bibliothèque générée dans l'arbre de sources est utilisée. Si vous préparez collectivement les SDK des systèmes d'exploitation cibles, utilisez le `build_package.sh` ci-dessus.

## Lier depuis le répertoire d'installation

Les en-têtes publics sont placés dans `include/boxrig/`, la bibliothèque dans `lib/`, et les informations pkg-config dans `lib/pkgconfig/`.

```sh
export PKG_CONFIG_PATH="$PWD/build/sdk-gtk4/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
pkg-config --cflags --libs --static boxrig-gtk4
```

Les cibles d'installation individuelles ci-dessus déposent un archive statique. En ajoutant `--static`, vous pouvez également obtenir les bibliothèques dépendantes nécessaires à l'archive. Si vous utilisez également la version partagée sous Linux, veuillez choisir `install-shared`. Les paquets de développement des bibliothèques système affichés dans la commande sont également requis. Lorsque vous liez les dépendances statiques telles que GTK sous Ubuntu 24.04, veuillez également installer [`libsystemd-dev`](https://packages.ubuntu.com/noble/libsystemd-dev) afin de résoudre `libsystemd` spécifié par D-Bus.

Pour Windows, afin de ne pas mélanger les bibliothèques du côté hôte, on ne spécifie que le répertoire d'installation cible.

```sh
make install-win32-amd64 PREFIX="$PWD/build/sdk-win64"
PKG_CONFIG_LIBDIR="$PWD/build/sdk-win64/lib/pkgconfig" \
  pkg-config --cflags --libs --static boxrig-win32
```

Les exemples d'utilisation pour l'installation avec `make install-*` diffèrent selon le module. Le répertoire `share/boxrig/examples/` contient des exemples exécutables pour Win32, ainsi que des en-têtes destinés aux barres de défilement externes pour chaque environnement, entre autres. Toutes les démos ne sont pas installées.

Lorsque l'interface utilisateur Win32 est liée statiquement, aucune DLL supplémentaire provenant de boxrig n'est nécessaire. Aucune DLL ni EXE supplémentaire n'est non plus requise pour ConPTY fourni avec le système d'exploitation, mais si vous choisissez une DLL boxrig arbitraire, vous devez la joindre au package. Lorsque vous utilisez explicitement ConPTY dans sa version jointe, la DLL correspondant à l'architecture cible, un hôte compatible avec le système d'exploitation et l'affichage de la licence sont requis. Veuillez consulter le [fichier de distribution de ConPTY](../../deps/conpty/README.md).

## Sélectionner une fonction optionnelle

### Sélectionner les fonctionnalités du noyau

`make core` permet de générer la bibliothèque statique du corps du terminal. Les définitions disponibles ainsi que les valeurs par défaut se trouvent dans l'en-tête de configuration. Le terminal par défaut gère l'Unicode et permet d'utiliser toutes les fonctionnalités du terminal. [En-tête de configuration](../../include/boxrig/config.h)

Par exemple, il est possible de compiler un terminal qui utilise l'affichage Unicode et les contrôles VT étendus, tout en omettant le traitement d'images et libpng.

```sh
make core BUILD_DIR=build/text-terminal CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
```

| Définition (le préfixe est `BOXRIG_FEATURE_`) | Options disponibles |
| --- | --- |
| `ENCODING_HOOKS` | Avec `1`, vous pouvez enregistrer un convertisseur externe d'encodage des caractères. La valeur par défaut est `1` pour les deux formats de cellule. [Encodage des caractères et octets bruts](./terminal-io.md#encodage-des-caractères-et-octets-bruts) |
| `KITTY_GRAPHICS` | Avec `0`, vous pouvez omettre le traitement d'images et libpng. |
| `TEXT_MONITOR`, `TEXT_RECOGNIZER` | Vous pouvez sélectionner séparément la surveillance de l'apparition de chaînes de caractères et la reconnaissance de motifs. Dans le mode Unicode, même si vous définissez les deux sur `0`, la recherche normale reste disponible. |
| `HISTORY_DEFLATE`, `CHECKPOINT` | Vous pouvez choisir séparément la compression de l'historique de défilement ainsi que la sauvegarde et la restauration de l'état du terminal. En mettant ces deux options et l'image à `0`, vous pouvez omettre zlib. Le nombre de lignes de l'historique à conserver est spécifié par `scrollback_capacity` au moment de la génération. |
| `ALT_SCREEN` | Avec `0`, seul l'écran principal est réservé. |
| `EXTENDED_VT`, `LOG_CURSOR` | Avec `EXTENDED_VT=0`, on obtient un affichage en mode journal utilisant le retour à la ligne, la saut de ligne, le recul, le tab, le saut de page, le défilement, les 16 couleurs et l'effacement de ligne. L'ajout de `LOG_CURSOR=1` permet également de déplacer le curseur, de basculer l'affichage et d'effacer l'écran. |
| `COMPACT_CELLS` | À la valeur `1`, une cellule est conservée avec 1 octet de caractère ASCII ainsi que 4 bits chacun pour les couleurs d'arrière-plan et de premier plan. Si le caractère à écrire dans la cellule est en dehors de la plage ASCII, chaque position de signe devient un caractère `?` sur une colonne. Pour afficher du texte multilingue ou des émojis, les cellules Unicode par défaut sont utilisées. |

La cellule compacte est destinée au core à écran unique sans historique de défilement. Les valeurs par défaut pour les images, la surveillance et la reconnaissance de caractères, la compression de l'historique, les points de contrôle, les écrans alternatifs et le VT étendu sont fixées à `0`. Du côté du rendu, on peut obtenir la zone modifiée avec `boxrig_terminal_take_dirty()` et relire n'importe quelle cellule avec `boxrig_terminal_get_cell()`. Lorsque la taille de l'écran est modifiée avec la cellule compacte, une zone chevauchante reste, avec le coin supérieur gauche comme référence.

Lors de la distribution, veuillez spécifier les mêmes `BUILD_DIR` et `CPPFLAGS` que ci-dessus, puis exécuter `make install-core`. Le fichier `boxrig/config.h` de l'emplacement d'installation contiendra les paramètres définitifs. Les applications utilisant le SDK pourront déterminer les API disponibles via ce fichier d'en-tête. La taille du code et des constantes ainsi que la mémoire heap initiale pour chaque configuration peuvent être comparées avec le même pilote. [Sélection des fonctionnalités du core et valeurs mesurées de la taille](./core-features.md#taille-du-code-et-utilisation-de-la-mémoire-par-configuration)

Lorsque vous compilez le SDK à partir du code source sur la destination de distribution, vous pouvez exécuter `make package-codegen` sur l'hôte de compilation en utilisant les mêmes `CPPFLAGS`. Si vous joignez le fichier généré `$(BUILD_DIR)/generated/include/boxrig/config.h` et que vous transmettez ce chemin à Make sur la destination de distribution via `BOXRIG_PREGENERATED_CONFIG`, la bibliothèque et le SDK disposeront des mêmes configurations.

### Choisir le mode de rendu de l'interface graphique

Le compiler par défaut de GTK inclut à la fois Cairo et OpenGL. La configuration ne contenant que Cairo se crée comme suit.

```sh
make GTK_OPENGL=0 boxrig-term-gtk3 boxrig-term-gtk4
```

En spécifiant à nouveau `GTK_OPENGL=1`, on revient à une configuration compatible GL. La valeur par défaut des paramètres de la bibliothèque est Cairo, mais la démo fournie privilégie GL. Veillez à distinguer la méthode d'intégration dans le compiler de la méthode de sélection au moment de l'exécution.

La démo native Wayland détecte libdecor 0.2 ou ultérieur avec la valeur par défaut `WAYLAND_LIBDECOR=auto`. `1` rend son installation obligatoire, et `0` l'utilise pas. libdecor est une dépendance utilisée pour la décoration de la démo et n'est pas incluse dans le SDK de composants Wayland standard.

## Lorsqu'un échec du compiler se produit

L'erreur de pkg-config vérifie la présence et la version du paquet de développement spécifié. Si vous ne disposez pas d'un compilateur pour Windows, installez MinGW-w64, ou spécifiez uniquement une cible Linux.

Le compiler traite les avertissements comme des erreurs. Avant de continuer en désactivant les avertissements, vérifiez le compiler que vous utilisez, les versions des dépendances et les commandes que vous avez exécutées. Vérifiez également que vous ne mélangez pas les fichiers de l'arbre source avec les en-têtes d'un autre SDK.

[Retour au sommaire de la documentation](./index.md)
