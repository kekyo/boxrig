# Validation lors du développement

[English](../../en/development/testing.md) · [العربية](../../ar/development/testing.md) · [Español](../../es/development/testing.md) · Français · [हिन्दी](../../hi/development/testing.md) · [日本語](../../ja/development/testing.md) · [한국어](../../ko/development/testing.md) · [Português](../../pt/development/testing.md) · [Русский](../../ru/development/testing.md) · [简体中文](../../zh-CN/development/testing.md)

Pour les personnes ayant modifié le code de boxrig ou les exemples publics, nous expliquons les étapes permettant de vérifier les résultats d'analyse, l'affichage à l'écran, les entrées et l'utilisation depuis le SDK. Les fonctionnalités du core, l'affichage et la manipulation de l'UI, ainsi que la connexion à un exemple d'implémentation de terminal, sont vérifiés dans chaque test. Pour l'intégration d'une application utilisant la bibliothèque, veuillez consulter le [guide de compilation](../building.md).

## Préparer l'environnement de test

Préparez GCC pour C99, Make, le paquet de développement graphique Linux, MinGW pour amd64/i686, Wine, Node.js et npm. Pour les tests automatisés de l'interface graphique, un environnement d'exécution adapté à l'objet cible est également nécessaire, comme Xvfb, Weston, IBus, etc. Pour compiler les tests AT-SPI de GTK, préparez un paquet de développement permettant d'obtenir `atspi-2` et `gobject-2.0` via `pkg-config`. Pour exécuter les tests AT-SPI et Orca, les services d'accessibilité D-Bus, Xvfb, Orca et `xdotool` sont également requis.
Sur Ubuntu 24.04, veuillez prévoir `libatspi2.0-dev`, `libglib2.0-dev`, `at-spi2-core`, `dbus-daemon`, `orca`, `xvfb`, `xauth`, `xdotool`, `util-linux` et `bsdutils`. `dbus-run-session` est inclus dans `dbus-daemon`, `setsid` est inclus dans `util-linux`, et le `script` qui lance Orca dans le terminal est inclus dans `bsdutils`.
Les dépendances de compilation spécifiques peuvent être consultées dans [Compilation et installation](../building.md), et les dépendances npm dans [package.json de l'outil de génération](../../../tools/codegen/package.json) ainsi que dans [package.json de Win32 P2](../../../tests/p2/win32/package.json).

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

Si les paquets nécessaires manquent, enregistrez leur nom ainsi que les domaines dans lesquels ils ne peuvent pas être exécutés, puis installez-les. L'absence d'environnement ne doit pas empêcher la réussite du test.

## Tester la procédure de distribution sans la rendre publique

`make test-release`, inclus dans les tests globaux, nécessite Bash, Git, jq, zip, unzip et sha256sum. La détermination des tags, la vérification de 12 points, ainsi que l'échec de la distribution et sa réexécution sont testés dans un dépôt temporaire. Les droits d'écriture sur GitHub ou les clés secrètes ne sont pas utilisés.

Pour tester des sketches destinés à l'embedded avec l'Arduino CLI et PlatformIO, exécutez `make test-arduino-consumers`.

Pour les tests d'ESP-IDF, on utilise le ZIP généré conformément à la [procédure de compilation](../building.md#générer-le-paquet-de-distribution). On décompresse le ZIP dans un répertoire temporaire et, en intégrant boxrig via Git, on vérifie que LovyanGFX peut également être obtenu. Activez l'environnement de développement d'ESP-IDF, puis exécutez la commande suivante.

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

Lorsque vous testez avec PlatformIO, remplacez `idf` à la fin par `pio`. Si vous le remplacez par `examples`, vous pourrez compiler les quatre exemples de l'ESP-WROVER-KIT dans le même ZIP.

## Analyse statique en C/C++

Les tests globaux incluent une analyse statique effectuée par Cppcheck. Pour utiliser la même version que celle du CI, exécutez `sudo apt install cppcheck` sur Ubuntu 24.04.

Dans les configurations 64 bits pour Linux et Win32, la bibliothèque (`src/`) et les exemples (`examples/`, `docs/ja/step-by-step/`) sont analysés. En cas d'erreurs, d'avertissements ou de remarques relatives aux performances et à la portabilité, le test échoue.

Avec Make et Cppcheck, vous pouvez exécuter les mêmes vérifications que celles du CI au niveau de la racine du répertoire.

```sh
make test-cppcheck
```

## Exécuter les tests globaux

Exécutez cela depuis le répertoire racine du dépôt.

```sh
make -j1 test
```

Comme cela inclut le core, l'UI, le rendu, les composants de chaque environnement, le SDK, les exemples publics, les outils de génération, etc., cela prend du temps. Pour les cibles native, ASan/UBSan sont également utilisés, et pour Win32, il y a des éléments à vérifier avec les deux ABI sous Wine. Afin d'éviter les états partagés de la GUI et de Wine, veuillez d'abord utiliser l'exécution séquentielle.

Le test P2 sur un appareil Windows réel est exécuté séparément avec `make test-p2-win32` après avoir terminé la [préparation de l'appareil réel](#préparer-un-ordinateur-windows-physique).

Dans un environnement isolé ne disposant pas de bus d'accessibilité, seuls les tests GTK qui n'ont pas besoin de se connecter à des technologies d'assistance peuvent spécifier `NO_AT_BRIDGE=1 GTK_A11Y=none`. `test-gtk3-atspi`, `test-gtk4-atspi`, `test-gtk3-orca` et `test-gtk4-orca` désactivent ces variables au démarrage et se connectent au service d'accessibilité D-Bus.

Pour ne vérifier que l'AT-SPI, exécutez ce qui suit. Le test Orca vérifie que, en plus de l'AT-SPI, un lecteur d'écran lit à haute voix le texte du terminal.

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## Exécution par fonction

Pendant la correction, reproduisez le problème dans les tests concernés, puis vérifiez-le dans les mêmes conditions après la correction. Enfin, exécutez les tests globaux.

| Cible | Principale cible |
| --- | --- |
| Retour à la ligne, affectation des touches, encodage des caractères | `test-terminal-newline`, `test-terminal-key-mapping`, `test-terminal-codec` |
| Hooks de conversion d'encodage des caractères et SDK de distribution | `test-encoding-hooks`, `test-encoding-sdk`. Pour les tests utilisant un convertisseur externe réel, spécifiez le code source d'elder-terms. [Exemple de connexion](../encoding-hooks.md#migration-des-connexions-existantes) |
| Sélection des fonctionnalités du noyau, rendu des cellules, taille du code et de la heap, format de sauvegarde | `test-core-features`, `test-embedded-log`, `test-checkpoint-builds`. [Conditions de mesure](../core-features.md#taille-du-code-et-utilisation-de-la-mémoire-par-configuration) |
| Clignotement et décorations | `test-text-blink`, `test-cursor-style`, `test-selection-style` |
| Arrière-plan et notifications | `test-background-layers`, `test-notification-dispatch`, `test-notification-samples` |
| GTK et IME | `test-ime-clause`, `test-gtk-ime-routing`, `test-gtk-ibus-direct` |
| fcitx 5 | `test-fcitx5`, `test-fcitx5-panels`, `test-fcitx5-auto` |
| fcitx 4 | `test-fcitx4`, `test-fcitx4-panels-core`, `test-fcitx4-panels-gtk`, `test-fcitx4-discovery` |
| Entrée Wayland | `test-wayland-input`, `test-wayland-candidates-startup` |
| Traitement de génération lors du compiler | `test-codegen` |
| Synchronisation du premier rendu Win32 | `test-win32-first-frame-fence`, `test-win32-sample-first-frame-fence` |

Les dépendances et les conditions d'exécution des cibles sont définies dans le [Makefile](../../../Makefile). Veillez à distinguer les cibles qui se limitent à la compilation du fichier exécutable de celles qui vont jusqu'au lancement.

Lors des tests du démon réel, on utilise Mozc ainsi qu'un serveur D-Bus, un serveur d'affichage et un répertoire de configuration dédiés aux tests. Dans un environnement Podman séparant les versions 4 et 5, il est possible de vérifier les paquets inclus pour Debian 13, Ubuntu 24.04 et Ubuntu 26.04. Les paramètres d'IME de l'hôte et les dictionnaires utilisateur ne sont pas partagés.

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

Les arguments `ubuntu2404` et `ubuntu2604` peuvent également être spécifiés comme premier argument. Les résultats se trouvent dans `build/test-results/ime-distributions/` et enregistrent la version packagée, les journaux des tests d'entrée, ainsi que les images et vidéos du terminal associé. La branche 4 a été validée avec la version réelle 4.2.9.9, et lors des tests de la branche 5, la sélection du service compatible avec la branche 4 ainsi que d'AUTO est également vérifiée.

## Vérifier le SDK et les exemples d'utilisation dans la documentation

Ce qui suit est un test consistant à compiler un exemple d'utilisation à partir d'un SDK installé, ainsi qu'un test consistant à extraire et exécuter du code étape par étape. Nous vérifions que l'exemple complet correspondant à un bref extrait du README peut être utilisé uniquement avec les en-têtes publics et la bibliothèque.

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

Le test SDK génère des exemples d'utilisation à partir des en-têtes publics, des bibliothèques et de pkg-config installés dans un préfixe temporaire. Il ne suffit pas que le test réussisse uniquement dans des conditions où les en-têtes privés de l'arbre de sources sont accidentellement visibles.

Le guide UI consiste en un extracteur existant qui extrait le code à partir du Markdown, et qui effectue même le compiler ainsi que la vérification de l'écran et des entrées. [Extracteur](../../../tests/test_ui_guide.c) et [Makefile du guide](../../ja/step-by-step/Makefile) constituent le point de connexion. Même en cas de modification uniquement du document, si le code extrait ou les entrées du compiler sont modifiés, cette connexion doit être vérifiée.

## Vérifier la GUI, la vidéo et le matériel réel

Le test de l'écran consiste à vérifier en effectuant réellement le rendu des caractères, couleurs, images, sélections et coordonnées attendus. Lors de la création ou de la modification d'une image maîtresse, veillez à ce qu'une personne examine l'image afin de confirmer qu'elle correspond bien au contenu prévu.

Le clignotement, la confirmation et l'annulation de l'IME, le déplacement des suggestions, etc., englobent également le comportement dans la direction temporelle. Dans les tests vidéo existants, on vérifie l'ordre et les variations des frames. Une seule image fixe ne constitue pas une preuve de l'absence de scintillement ou de confirmation superposée.

## Vérifier le rendu et les entrées/sorties de LovyanGFX

Sur PC, exécutez `make test-wrover-lcd test-lovyangfx test-lovyangfx-vt`. Les éléments à vérifier sont, pour la version Compact, les valeurs de correspondance et l'ordre de défilement de 54 écrans en RGB565, et pour la version VT, les pixels de l'écran LCD simulé ainsi que les séquences de bytes bidirectionnelles. Veuillez également vérifier sur le matériel réel la couleur réelle affichée, le déroulement du transfert et l'intervalle de clignotement.

Exécutez `esp-wrover-kit-boxrig-check` ou [l'`lcd` d'ESP-IDF](../platforms/lovyangfx.md) sur la machine de validation, et enregistrez les résultats de lecture à 115 200 bps. Comparez les 54 premiers éléments avec `tests/lovyangfx/demo.rgb565`. La vidéo de l'LCD est corrigée pour obtenir 320×240 pixels avec les quatre coins de l'écran alignés, à 30 images par seconde. Le point final de la vidéo correspond à l'état d'attente immédiatement après l'affichage de la 24e ligne. La version Arduino se répète automatiquement. Coupez donc avant de revenir à l'écran initial lors du prochain cycle.

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

Dans la vidéo, `lines` correspond au nombre de fois où le numéro de la dernière ligne a changé, et `complete` au nombre d'étapes où les couleurs d'arrière-plan de toutes les lignes nécessaires sont alignées dans l'ordre. Vérifiez que les deux valent 24. `split_frames` est le nombre d'images où des numéros adjacents semblaient avoir la même couleur d'arrière-plan. S'il est différent de 0, comparez les parties situées avant et après la zone concernée afin de vérifier si l'enregistrement a été effectué pendant le transfert, ou si l'affichage est resté défectueux jusqu'à l'étape suivante.

Ensuite, lancez le [terminal VT en version Wi-Fi](../platforms/wrover-notcurses.md#se-connecter-via-wi-fi), puis spécifiez l'adresse IP affichée dans `HOST`. Pour le test de clignotement, enregistrez une vidéo pendant 5 secondes après l'exécution de `blink.sh`. Vérifiez que le clignotement normal et le curseur passent à l'état suivant au même instant, et que seul le clignotement rapide passe à l'état suivant à intervalles courts.

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

Pour le test de mise à jour synchrone, commencez par afficher le carré de gauche avec `prepare`. Environ 1 seconde après le début de l'enregistrement, exécutez `exercise` et enregistrez une durée totale de 5 secondes. Le carré central envoyé pendant la mise à jour ne sera pas visible. Le carré de droite apparaîtra à la fin de la mise à jour. La mise à jour suivante est un test de déconnexion sans envoyer d'instruction de fin. Lorsque le délai d'attente du terminal est écoulé, vous retournerez au carré de gauche.

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### Vérifier le déplacement et la sélection de l'historique de défilement

`pio run -e esp-wrover-kit-scroll -t upload` écrit [BoxrigScroll](../platforms/lovyangfx.md#essayer-des-opérations-depuis-le-moniteur-série). Après le démarrage, commencez l'enregistrement avec les lignes 11 à 25 visibles. Le script suivant teste le déplacement dans l'historique de défilement, la sélection normale, la sélection rectangulaire, la copie et la limite maximale de lignes sélectionnées. Une fois la réponse du matériel réel vérifiée avec la première commande, arrêtez l'enregistrement, puis exécutez la deuxième commande à l'aide d'une vidéo où les quatre coins de l'écran LCD sont alignés.

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

Lors de l'inspection vidéo, on utilise une image à 30 images par seconde et, à chaque étape d'affichage sur 14 niveaux, on compare les numéros de ligne des 15 lignes au total, la sélection et la barre de défilement. À chaque étape, une correspondance sur au moins 10 images consécutives est requise. Ce n'est qu'en passant à l'étape suivante que l'on autorise un affichage en transition sur un maximum de 3 images.

## Mesurer le temps d'entrée et le rendu avec l'ESP-WROVER-KIT

[Préparez la carte comme pour la version Wi-Fi](../platforms/wrover-notcurses.md), puis utilisez-la sans le cavalier JP14 ni la carte microSD. La relecture de données prédéfinies ne nécessite pas de connexion Wi-Fi. L’exemple suivant transmet 7 types de données à la carte par USB et mesure le temps écoulé entre la fin de la réception et celle du dernier transfert vers l’écran LCD.

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# Une fois que READY est confirmé à 2000000 bps, fermez le moniteur série avant la mesure.
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

Pour ajouter une démo, enregistrez séparément `grid.raw`, `view.raw`, `qrcode.raw`, `box.raw` et `dragon.raw` depuis le début de chaque partie, et spécifiez le répertoire de destination comme deuxième argument de `cases.sh`. La limite par élément est de 512 KiB.

Dans `profile`, pour chaque même firmware, on considère comme un ensemble les cas où la mesure détaillée est désactivée (`off`) et ceux où elle est activée (`on`), puis on inverse l'ordre de ces ensembles de manière alternée. Les cinq ensembles, à l'exception du premier, font l'objet du calcul statistique. Tous les temps indiqués dans le tableau sont exprimés en microsecondes.

| Colonne | Contenu |
| --- | --- |
| `median`, `min`, `max` | Médiane, valeur minimale et valeur maximale lorsque la mesure détaillée est désactivée |
| `on` | Médiane lorsque la mesure détaillée est activée |
| `paired_delta` | Médiane de la différence entre `on` et `off` pour chaque paire |

Si vous ne souhaitez pas intégrer de mesures détaillées, remplacez le nom de l’environnement par `esp-wrover-kit-replay`. Les lignes dont la colonne `mode` vaut `plain` correspondent aux résultats agrégés pour 5 exécutions, à l’exception de la première. Changer de compiler peut entraîner une modification du temps nécessaire, même si les mesures sont désactivées. Utilisez les temps par traitement pour l’analyse des causes, et vérifiez l’effet de l’accélération en comparant des enregistrements `plain` entre eux ainsi qu’en reproduisant le même enregistrement avec la version Wi-Fi normale.

### Comparer les résultats de mesure avec une entrée fixe

Pour l'ESP-WROVER-KIT, avec 80 caractères × 30 lignes et une écriture sur LCD à 40 MHz, nous avons comparé l'état avant modification (`35da31a`) et l'état après modification (`3ff8c63`). En entrée, nous avons fourni la même séquence de bytes par blocs de 4 096 bytes. Le tableau indique la médiane de `plain` lors de la lecture du début de chaque démo. Le temps de transfert USB n'est pas inclus.

| Entrée | Nombre d'octets | Avant modification (ms) | Après modification (ms) | Facteur de réduction |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| Somme des médianes | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

Lors de la mesure détaillée des mêmes 5 éléments, le total du nombre de cellules examiné lors du rendu est passé de 159 146 à 90 507. Le nombre de cellules envoyées à l'écran LCD est de 39 052 et le nombre de rectangles est de 1 724, sans changement. Le temps de traitement après l'analyse des entrées, y compris la mise à jour des lignes logiques (`sync`), est passé, en somme des médianes, de 505,255 ms à 211,534 ms.

Soustraire les mesures de compilations différentes peut conduire à surestimer la charge du traitement de mesure. Par exemple, en testant `rules` qui dessine les lignes de séparation et le braille avant l'optimisation, cela a pris 242,767 ms en `plain`. Sur le même firmware intégrant des mesures détaillées, cela a été de 313,285 ms en `off` et de 313,438 ms en `on`. La médiane de la différence entre les ensembles est de 0,159 ms.

### Reproduire la même séquence avec Wi-Fi

Avec la [version Wi-Fi normale](../platforms/wrover-notcurses.md), j'ai reproduit les 124 177 974 octets correspondant aux 25 parties au total de notcurses-demo 3.0.7. Le début du chronométrage correspond au moment où j'ai lancé le relais sur l'ordinateur. Après la reproduction, j'ai interrogé l'état du terminal et la position du curseur, puis j'ai mesuré le temps écoulé jusqu'à réception de la dernière réponse. À chaque essai, j'ai redémarré la carte mère et j'ai inversé l'ordre d'essai pour chaque groupe. Le premier groupe correspond à la version avant modification.

| Configuration | 1ère fois (s) | 2e fois (s) | 3e fois (s) | Médiane (s) | Vitesse effective à la médiane |
| --- | ---: | ---: | ---: | ---: | ---: |
| Avant modification | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| Après modification | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

Réduction de 47,701 secondes (11,9 %) par rapport à la médiane, et augmentation de 13,6 % de la vitesse effective. La vitesse effective est égale au nombre d'octets entrés divisé par le temps nécessaire. Elle inclut la communication TCP, le traitement du terminal et le rendu sur l'écran LCD. L'écart entre la valeur minimale et maximale après modification est de 20,175 secondes. La mesure incluant la communication présente encore une certaine dispersion.

Lors des six exécutions, la réponse de 7 186 octets en cours de lecture était identique à celle de la version PC, et le curseur se trouvait à la 30e ligne, au 1er caractère après la lecture. Lors de l'exécution du corps du démon après la modification, les 25 parties au total ont également été entièrement parcourues. Étant donné que le volume de données généré par le démon varie à chaque exécution, veuillez utiliser le même enregistrement pour comparer les vitesses.

## Préparer un ordinateur Windows physique

Préparez un ordinateur amd64 sous Windows 11, ainsi que la carte graphique et le moniteur à utiliser pour le test. Pour les tests d'affichage et d'entrée, veillez à ce que l'utilisateur se connecte à la console locale et déverrouille le bureau. Lancez l'agent sur ce bureau interactif. Pour vérifier l'écran physique, n'utilisez pas de service Windows ni de session dédiée à RDP.

Utilisez agent-rover 0.11.0 tant sur le contrôleur que sur l'appareil physique. La section de connexion par défaut est `win11`. [Configuration des dépendances de Win32 P2](../../../tests/p2/win32/package.json) Définissez la destination de connexion vers `.agent-rover` hors gestion de version.

```ini
[win11]
windows-test.example.invalid=<access-token>
```

Le SDK cherche d’abord dans le répertoire de travail. Si le fichier ou la section recherchée est introuvable, il consulte le répertoire personnel. Lorsque P2 est lancé avec npm, son répertoire de travail est `tests/p2/win32/`. Consultez la [documentation officielle du fichier de connexion d’agent-rover](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#接続設定ファイル). Le port par défaut est 39397 et les messages sont transmis en clair. Utilisez un réseau local ou un VPN qui limite les sources de connexion autorisées. Veillez à ce que le jeton ne figure ni dans les journaux ni dans les enregistrements d’écran. Voir le [protocole de communication d’agent-rover](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#特徴).

Enregistrez la configuration du système d'exploitation, le GPU et le pilote, le facteur d'agrandissement de l'écran, ainsi que la police et l'IME utilisés, puis vérifiez que la fenêtre cible est en premier plan et quel est le véritable destinataire des saisies. Une fois les préparatifs terminés, exécutez depuis le répertoire racine du dépôt.

```sh
make test-p2-win32
```

Si le matériel réel est en cours d'utilisation, l'application attend la connexion. Après la fin du test principal, elle récupère les processus et l'espace temporaire qu'elle possède, restaure l'écran, le focus, le pointeur et les paramètres modifiés, puis libère la connexion. Enregistrez les éléments qui n'ont pas pu être vérifiés en raison d'une déconnexion ou du verrouillage de l'écran, en indiquant la raison. Enregistrez séparément les résultats de Wine, de Windows réel et du matériel réel avec GPU.

## Enregistrer les échecs et les tâches non exécutées

Le résultat conserve le commit cible, la commande, l’environnement, le code de sortie, les journaux, ainsi que PASS/FAIL/SKIP et la raison. La première échec ainsi que la réussite de la réexécution sont tous deux conservés. On ne considérera pas qu’un comportement instable a été éliminé par la réexécution seule.

Nous examinons séparément les diagnostics attendus pour les avertissements du compilateur, les avertissements d’environnement en temps d’exécution et l’injection de défaillances. Nous vérifions si l’échec provient d’une modification du plan ou d’un problème de l’implémentation existante ou de l’environnement d’exécution, et nous revenons au plan si nécessaire. Le succès d’un test simulant l’environnement ne nous permet pas d’inférer un succès avec des services externes non connectés ou sur un système d’exploitation non utilisé.

[Table des matières du document](../index.md)
