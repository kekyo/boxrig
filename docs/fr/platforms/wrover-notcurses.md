# Afficher notcurses-demo sur ESP-WROVER-KIT

[English](../../en/platforms/wrover-notcurses.md) · [العربية](../../ar/platforms/wrover-notcurses.md) · [Español](../../es/platforms/wrover-notcurses.md) · Français · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · [日本語](../../ja/platforms/wrover-notcurses.md) · [한국어](../../ko/platforms/wrover-notcurses.md) · [Português](../../pt/platforms/wrover-notcurses.md) · [Русский](../../ru/platforms/wrover-notcurses.md) · [简体中文](../../zh-CN/platforms/wrover-notcurses.md)

Exécutez [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) sous Linux, et vous pouvez l'afficher sur l'écran LCD de l'ESP-WROVER-KIT via USB série ou Wi-Fi. Le programme relais sur le PC lance la démo via un terminal pseudo (PTY) et envoie directement à l'ESP32 la chaîne de bytes lue depuis le PTY. C'est boxrig sur l'ESP32 qui interprète les caractères et les commandes de contrôle, puis effectue le rendu sur l'écran LCD. Lorsque la démo interroge les fonctionnalités du terminal ou la position du curseur, la réponse de l'ESP32 est renvoyée telle quelle au PTY.

Pour la conservation des caractères et le contrôle du terminal, on utilise les cellules Unicode et le contrôle VT communs à la version PC. L'affichage est de 4 × 8 pixels par caractère, soit 80 caractères × 30 lignes. Il prend en charge le basculement entre l'écran normal et l'écran alternatif, la mise à jour synchronisée, 256 couleurs et la spécification RGB. Pour un LCD, les couleurs sont de 5 bits pour le rouge, 6 bits pour le vert et 5 bits pour le bleu.

Dans cet exemple, nous utilisons la version VT de [boxrig UI pour LovyanGFX](./lovyangfx.md). L'ESP-WROVER-KIT utilisé pour les tests sur matériel réel est un [produit arrêté](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). Lors de son utilisation sur un autre modèle, veuillez modifier le traitement d'initialisation de l'écran et le câblage, ainsi que vérifier la capacité de mémoire. Il existe également une version Compact de 8×13 pixels pour les petits terminaux de journalisation.

## Comparer les images de l'appareil réel sur YouTube

J'ai exécuté `notcurses-demo`, inclus dans le paquet standard d'Ubuntu, sans arguments, et j'ai photographié l'écran de l'ESP-WROVER-KIT connecté en Wi-Fi. Vous pouvez comparer comment s'affiche la même scène selon la présence ou l'absence de la fonction d'envoi d'images vers le terminal (Kitty graphics).

| Kitty graphics activés | Kitty graphics désactivés |
| --- | --- |
| [![Reproduire la démo dessinée avec des images et des caractères sur YouTube](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![Reproduire la démo dessinée uniquement avec des cellules de caractères sur YouTube](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## Préparation

Nous utilisons l'ESP-WROVER-KIT équipé d'une PSRAM et d'un ILI9341. Comme les broches de détection de l'écran LCD et de la microSD [partagent GPIO21](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html), veuillez retirer la carte.

Préparez PlatformIO, GNU Make, un compilateur C et notcurses-demo sur Linux. Sur Ubuntu, la démo est incluse dans `notcurses-bin`. Fermez le moniteur série, puis exécutez la commande suivante depuis le répertoire racine du dépôt. Le nom du port peut être vérifié avec `pio device list`. Pour un FTDI à double port, sélectionnez le côté UART.

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

Le programme relais n'ajoute ni en-têtes ni accusés de réception. Il transfère également tels quels les caractères de contrôle indiquant la reprise et l'arrêt de l'envoi (XON et XOFF).

## Lors de l'essai avec ESP-IDF

Les commandes d'écriture suivantes sont destinées à Arduino. Si vous n'utilisez pas Arduino, débranchez les deux JP14, puis remplacez uniquement les commandes d'écriture par l'une des options suivantes.

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

Veuillez configurer la connexion `wifi` à 115 200 bps. Afin d'obtenir la quantité de données en attente de réception, l'exemple active [`CONFIG_LWIP_SO_RCVBUF` d'ESP-IDF](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189). `uart` passe à 2 Mbps après le démarrage. Utilisez une procédure sans contrôle de flux. Les exemples de mesure RTS/CTS et microSD sont destinés à Arduino.

## Se connecter via Wi-Fi

Veuillez prévoir un réseau LAN sans fil 2,4 GHz utilisable avec l'ESP32. Si vous pouvez vous connecter à l'ESP32 depuis un PC, la connexion côté PC peut être filaire. Comme la démo accepte des connexions TCP sans authentification ni chiffrement, veuillez l'utiliser au sein d'un réseau LAN fiable. La version Wi-Fi standard ne nécessite ni modification de la carte de circuit imprimé ni carte SD.

Débranchez l'alimentation de la carte mère, retirez le câble USB, et déconnectez les deux cavaliers JP14. Reconnectez le USB, mettez sous tension, puis effectuez l'écriture avec la commande suivante.

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Appuyez sur EN puis relâchez-le. Lorsque l'affichage `Send SSID and password on two lines.` apparaît, envoyez le nom du réseau (SSID) et le mot de passe, un par ligne. Terminez par LF ou CRLF. L'ESP32 ne renvoie pas le contenu saisi et [conserve les paramètres de connexion en RAM](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html). Lors d'un redémarrage, veuillez saisir à nouveau.

Lors de la connexion, les arguments de démarrage de relais s'affichent sur USB. Dans un autre shell, remplacez l'adresse de l'exemple suivant par l'adresse IPv4 affichée. Vérifiez la réponse avec la première commande, puis exécutez la démo dans l'ordre par défaut avec la commande suivante.

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

Un seul appareil peut être connecté simultanément. La sortie de la démo et les réponses du terminal passent par TCP. L'USB est utilisé pour la configuration et le diagnostic. Par défaut, l'ordinateur ne limite pas l'intervalle d'envoi. Dans les exemples suivants destinés au série, en remplaçant `"$port"` par `--tcp "$board" 8023`, l'enregistrement et la lecture sont également possibles via Wi-Fi. `--rtscts` est réservé au série.

## Afficher l'image Kitty via Wi-Fi

Pour tester également les cas d'utilisation impliquant des images, sélectionnez la [version compatible avec Kitty graphics](./lovyangfx.md#afficher-des-images-en-version-vt). Avec le même câblage que la version Wi-Fi normale, exécutez la commande suivante. Si vous utilisez ESP-IDF, remplacez la commande d'écriture par `pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Connectez-vous en suivant les [instructions Wi-Fi](#se-connecter-via-wi-fi), puis configurez dans un autre shell l'adresse affichée dans `board`. L'exemple suivant concerne un `box` dans lequel l'image du navire bouge. La semence du générateur de nombres aléatoires est fixée et le temps d'attente est réduit à 0,1 fois sa valeur. Si vous omettez le dernier `b`, vous pourrez exécuter toutes les scènes par défaut.

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

Dans la liste des résultats d'exécution, les scènes affichant `SKIPPED` correspondent à des démos dont le rendu a été omis. Par exemple, la version DFSG de [notcurses 3.0.7](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100) désactive six scènes, dont `eagle`, pour des raisons de distribution.

C'est l'ESP32 qui décode les images et les dessine sur l'écran LCD. La limite maximale de stockage et de décodage des images est de 1 MiB chacun, le nombre maximal d'images enregistrées est de 8, et le nombre maximal de placements est de 16. La démo envoie répétitivement des images fixes pour représenter un mouvement. Un exemple d'utilisation de la fonction d'animation de Kitty est `BoxrigGraphics`.

L'affichage sur ESP-WROVER-KIT est une démonstration technique. Il s'agit d'une seule image RGBA de 320×240 pixels, qui occupe environ 400 KiB lors du transfert. Vous pouvez également l'essayer en série avec `esp-wrover-kit-graphics-uart`. Veuillez utiliser la [procédure sans contrôle de flux](#si-le-jp14-nest-pas-connecté) avec JP14 retiré. À 2 Mbps, même l'envoi d'une seule image prend environ 2 secondes, et la quantité de données envoyées est également limitée afin d'éviter la submersion du récepteur.

## Se connecter en série

La vitesse de communication est de 2 Mbps. Les données sont réglées sur 8 bits, sans parité, et le bit d'arrêt est fixé à 1 bit. En fonction de la connexion du connecteur de cavalier JP14 sur la carte de circuit imprimé, veuillez procéder à l'écriture selon l'une des deux méthodes suivantes.

### Installation d'un cavalier sur JP14

Dans ESP-WROVER-KIT v4.1, en plus de l'émission et de la réception, vous pouvez utiliser les lignes de signal RTS et CTS. Tant que la réception de l'ESP32 ne peut pas suivre, l'émission depuis le PC s'arrête, et elle reprend dès qu'une ressource devient disponible. Il s'agit du contrôle de flux matériel.

Débranchez l'alimentation de la carte et retirez le câble USB, puis installez les deux cavaliers dans la même orientation que sur [la photo de JP14](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg). Laissez le cavalier de transmission/réception de JP2 en place. Comme indiqué sur [le schéma électrique](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf), le CTS de l'ESP32 est sur GPIO13 et le RTS sur GPIO15. [En partageant les broches avec JTAG](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins), JTAG ne peut pas être utilisé simultanément.

Connectez le câble USB et allumez l'alimentation. Comme RTS est également utilisé pour le [réinitialisation automatique](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html), dans cette configuration, vous entrez en mode d'écriture à l'aide du bouton. Maintenez BOOT enfoncé, appuyez sur EN puis relâchez, puis relâchez BOOT après 1 seconde.

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

Une fois l'écriture terminée, maintenez EN enfoncé puis relâchez-le, tout en gardant le moniteur série fermé. Lorsque le curseur apparaît en haut à gauche de l'écran noir, lancez la démo avec la commande suivante.

```sh
"$relay" "$port" --rtscts
```

Lorsque vous spécifiez `--rtscts`, le transfert s'effectue sans fixer l'intervalle d'envoi du côté du PC. Dans les exemples de démonstration, d'enregistrement et de lecture suivants, veuillez également ajouter `--rtscts` immédiatement après `"$port"`.

### Si le JP14 n'est pas connecté

Lorsque vous utilisez le câblage standard, effectuez l'écriture avec la commande suivante.

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

Lorsque le curseur apparaît en haut à gauche de l'écran noir, exécutez la commande suivante.

```sh
"$relay" "$port"
```

Afin d'éviter une saturation de réception pendant le rendu, le débit d'envoi depuis l'ordinateur est par défaut d'environ 80 000 octets par seconde. Les réponses provenant de l'ESP32 parviennent à la démo même pendant qu'elles attendent d'être envoyées.

## Sélectionner une démo

Si vous omettez la commande, `notcurses-demo -c d` est exécuté, affichant `dragon` où une courbe rouge s'étend. Pour essayer d'autres démos, veuillez spécifier une commande après `--`. L'exemple suivant est `grid`, qui dessine une grille colorée.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

Même après avoir terminé la retransmission, l'ESP32 conserve l'écran et la position du curseur. Lorsque vous souhaitez recommencer depuis le début, veuillez appuyer sur EN après avoir terminé la retransmission.

Dans chaque configuration, l'utilisation de `--rate` permet de spécifier le débit d'envoi par seconde dans une plage allant de 1 à 200 000 octets. `--rate 0` désactive le réglage de l'intervalle d'envoi. Si `Terminal error` s'affiche sur l'écran LCD en raison d'un débordement de réception, etc., arrêtez la retransmission et réinitialisez la carte mère. Dans l'exemple suivant, le débit d'envoi est réduit à 40 000 octets par seconde.

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## Vérifier que l'ESP32 conserve l'état du terminal

Le test suivant initialise l'écran du terminal. Lorsqu'aucun autre programme n'utilise le port, exécutez la commande correspondant au câblage.

| Connexion | Commande |
|---|---|
| Connecter le JP14 | `make check-wrover-uart-rtscts PORT="$port"` |
| Câblage standard | `make check-wrover-uart PORT="$port"` |

Avant de lancer la relève, écrivez `ABCDE` sur le port série, à la ligne 7, caractère 14. La position du curseur renvoyée par l'ESP32 est à la ligne 7, caractère 19, la taille des caractères est de 4×8 pixels, et l'écran est de 320×240 pixels. Ensuite, lancez la relève et interrogez uniquement la position du curseur. Si le nouveau programme lancé renvoie également « ligne 7, caractère 19 », cette vérification est réussie.

Lors de la connexion du JP14 et lors des tests de la version Wi-Fi, la position du curseur est interrogée 8 192 fois en modifiant successivement la position d'écriture. Pour chaque configuration, trois types de chaînes de caractères contenant des caractères non pris en charge ainsi que des caractères combinés sont également envoyés. Si le contenu et l'ordre de toutes les réponses correspondent, l'opération est réussie.

## Comparer les réponses de la version PC et du terminal

Réinitialisez la carte mère, et une fois le curseur apparu, exécutez la commande suivante. `--record` enregistre la sortie de la PTY, et `--replies` enregistre les réponses provenant de l'ESP32. Indiquez un nouveau nom de fichier pour chacun des emplacements de sauvegarde.

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

Préparez l'[environnement de compilation pour Linux](../building.md), puis faites charger la même sortie PTY dans boxrig pour PC. Si tous les octets de la réponse correspondent, `PASS` s'affiche. Les enregistrements sans réponse ne peuvent pas être comparés. Veuillez vérifier l'affichage sur l'écran LCD sur le matériel réel.

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

Dans la version prenant en charge les images, la réponse à la requête change. Veuillez comparer les deux fichiers obtenus dans la version prenant en charge les images à l'aide de la commande suivante, dans laquelle la même capacité d'image a été définie.

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

Pour afficher à nouveau sur l'écran LCD la sortie enregistrée, réinitialisez la carte mère, puis exécutez la commande suivante. `--replay` envoie la séquence de bytes dans l'ordre, sans reproduire l'intervalle temporel d'origine.

```sh
"$relay" "$port" --replay dragon.bin
```

## Mesurer la pile et le tas de la version Wi-Fi

La marge de mémoire lors de l'intégration de l'application peut être vérifiée avec la version Wi-Fi destinée aux mesures. Avec le même câblage que la version normale, exécutez la commande suivante. Si vous utilisez des images, modifiez le nom de l'environnement en `esp-wrover-kit-graphics-wifi-memory`.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Connectez-vous au réseau selon la même procédure que pour la version Wi-Fi normale. Comme nous allons exécuter la démo lors de la première connexion après le démarrage, nous omettrons cette fois `make check-wrover-tcp`. Spécifiez l'adresse dans un autre shell et exécutez la démo.

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

Lorsque la connexion TCP est fermée correctement, quatre lignes commençant par `MEM` s'affichent sur USB. Chaque ligne se compose du moment de la mesure et de 10 valeurs exprimées en octets.

| Ordre des valeurs | Objet de mesure | Séquence des valeurs |
| --- | --- | --- |
| 1–2 | Stack des tâches exécutant `setup()` et `loop()` d'Arduino | Quantité allouée, espace libre minimal depuis le démarrage jusqu'à ce moment |
| 3–6 | Heap de la RAM interne | Alloué, libre, libre minimal, plus grande zone contiguë pouvant être réservée |
| 7–10 | Heap de la RAM externe (PSRAM) | Même ordre que la RAM interne |

L'ordre de grandeur de l'utilisation du tas est la valeur obtenue en soustrayant [l'espace libre minimal](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t) de la valeur définie. Le tas concerne les zones accessibles par unités d'un octet. [L'espace libre minimal du tas](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t) est la somme des valeurs minimales par zone. Le moment où chaque zone atteint sa valeur minimale peut varier.

Pour effectuer une comparaison avec la même entrée, redémarrez la carte mère, puis réexécutez la même capture avec `--replay`. Si vous avez enregistré la sortie USB dans un fichier, vous pouvez vérifier l'ordre des lignes ainsi que la cohérence de l'espace libre avec `awk -f tests/performance/wrover/check-memory.awk usb.log`.

### Exemple de mesure sur ESP-WROVER-KIT

J'ai diffusé par Wi-Fi 124 177 974 octets, correspondant à l'enregistrement des 25 parties au total de notcurses-demo 3.0.7, sur un terminal de 80 caractères par ligne et 30 lignes. Lors de l'initialisation du terminal et du premier rendu, la capacité allouée du tas a augmenté de 22 824 octets en RAM interne et de 283 008 octets en PSRAM.

La taille de la pile définie est de 8 192 octets. Dans ce test, environ 5 732 octets au maximum ont été utilisés, laissant 2 460 octets libres. Toutes les unités du tableau sont en octets.

| Moment | Espace libre minimal du tas | RAM interne allouée | Espace libre en RAM interne | Espace libre minimal en RAM interne | Plus grande zone continue en RAM interne |
| --- | ---: | ---: | ---: | ---: | ---: |
| Après initialisation de `lcd` LCD | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| Après premier rendu du `terminal` terminal | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` En attente de connexion TCP | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` Après première fermeture | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| Moment | PSRAM alloué | PSRAM libre | PSRAM libre minimum | Plus grande zone continue de PSRAM |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

Les valeurs de la zone heap incluent l'utilisation de l'ensemble du firmware, comme celle du Wi-Fi. La RAM statique rapportée par PlatformIO était de 49 644 octets pour la version standard et de 49 884 octets pour la version mesurée. Comme la quantité nécessaire varie en fonction des entrées et de la configuration de l'application, veuillez également vérifier avec les données que vous utilisez réellement.

### Exemple de mesure de la version prenant en charge les images

J'ai effectué des mesures via Wi-Fi avec Arduino ESP32 2.0.17 et LovyanGFX 1.3.1 sur l'ESP-WROVER-KIT. La version Wi-Fi normale utilisant des images consomme 1 298 545 octets sur la zone flash de 1 310 720 octets destinée à l'application. Cela représente une augmentation de 107 736 octets par rapport au cas sans images, laissant 12 175 octets restants. Lors de l'ajout de fonctionnalités, veuillez vérifier les paramètres de zone de l'appareil utilisé ainsi que l'espace libre après le compiler.

Le tableau suivant concerne la version Wi-Fi destinée aux mesures et présente les résultats obtenus en envoyant chaque entrée lors de la première connexion après le démarrage. L'espace libre indique la valeur minimale après le démarrage, en octets. La taille de configuration du tas est de 8 192 octets.

| Entrée | Volume envoyé (octets) | Temps nécessaire | Espace libre sur la pile | Espace libre en RAM interne | Espace libre en PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Seulement `box` | 4,992,790 | 16,69 secondes | 2,524 | 162,468 | 3,866,983 |
| Toutes les 25 scènes de la version upstream | 188,150,277 | 501,81 secondes | 2,492 | 160,796 | 3,043,703 |
| 16 images RGBA à l'écran complet | 6,568,476 | 12,91 secondes | 5,964 | 164,112 | 3,289,479 |

Pour notcurses-demo 3.0.7, `-c -d 0.1` a été spécifié. Sur les 25 scènes au total, les réponses du terminal de 7 217 octets coïncident avec celles de la version PC, et 78 212 867 octets ont été utilisés pour le transfert et le contrôle des images. Comme il existe également des [scènes où le nombre d'images transmises vidéo varie en fonction de la vitesse d'exécution](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10), il n'est pas possible de comparer les vitesses de rendu uniquement à partir de la durée de la démo.

Lors des tests en plein écran, une image non compressée de 320×240 pixels, avec une bande verticale en mouvement, a été transmise sans temps d'attente. Lors d'une enregistrement à 30 fps, 16 images ont été examinées successivement. La médiane de l'intervalle de rendu était de 0,80 seconde, et la moyenne était d'environ 1,25 image par seconde. Cela inclut le transfert via Wi-Fi, le décodage et le rendu sur l'écran LCD. Le volume de transfert varie lors du changement d'images enregistrées ou lors de la superposition d'images plus petites.

### Lorsque la limite maximale de la file d'attente est réduite

En utilisant le même enregistrement, nous avons également effectué des mesures avec `esp-wrover-kit-notcurses-wifi-memory-small`. Dans cette configuration, la chaîne de caractères de contrôle, les hyperliens et les données destinées à l'hôte de `BoxrigConfig::limits` sont tous fixés à 1 024 octets. La sortie est de 4 096 octets, et le nombre maximal d'événements et de requêtes vers l'hôte est de 4. L'historique de défilement n'est pas conservé dans aucune des deux configurations.

| Paramètre | Augmentation de la RAM interne jusqu'au premier rendu | Augmentation de la PSRAM | Espace libre minimal sur le tas | Espace libre minimal en RAM interne | Espace libre minimal en PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Par défaut | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| Petite capacité | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

La quantité d'augmentation jusqu'au premier rendu correspond à la différence entre les capacités allouées à `terminal` et à `lcd`. Pour une petite capacité, la RAM interne et la PSRAM ont diminué ensemble de 6 712 octets. Dans les deux configurations, la réponse de 7 186 octets correspondait à celle de la version PC. Si la limite supérieure est réduite, il se peut que la séquence de contrôle longue ne puisse pas être reçue, ou que le nombre d'attentes d'envoi augmente. Veuillez également vérifier la réponse avec une entrée réelle.

## Lors de la mesure de la lecture de la microSD intégrée via Wi-Fi

Ce test est optionnel. Il s'applique à une carte dont le câblage [ESP-WROVER-KIT v4.1](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins) a été modifié en retirant la résistance R167 et en déconnectant le signal de détection de carte du GPIO21. Sur une carte non modifiée, laissez l'emplacement vide et utilisez la version Wi-Fi standard.

Retirez les deux cavaliers JP14, n'utilisez pas JTAG, et vérifiez les [conditions de tirage vers le haut de GPIO12 et GPIO13](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html) en fonction du module installé. Dans cet exemple, les eFuse ne sont pas modifiés.

La commande suivante crée un fichier de mesure de 4 MiB. Veuillez copier `build/tests/BOXRIG.BIN` dans le répertoire racine d'une carte au format FAT. Insérez la carte avec le circuit imprimé éteint.

```sh
make wrover-sd-sample
```

Commencez d'abord par une configuration où la limite supérieure du [transfert 4 bits de SDMMC](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html) est fixée à 20 MHz. Allumez l'appareil, effectuez l'écriture, puis connectez-vous selon la même procédure que pour la version Wi-Fi standard. Tout en gardant le moniteur USB ouvert, exécutez `grid` dans un autre shell.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

Le nom d'identification de la carte, la largeur de transfert, la limite de configuration et la fréquence sélectionnée par le pilote (`selected_khz`) s'affichent sur USB. Il existe deux types de mesures effectuées en alternance avec la réception TCP. D'abord, 1 024 lectures consécutives de 4 KiB chacune, puis 4 096 lectures de 8 octets chacune depuis des positions différentes. Lorsque le contenu lu est entièrement identique, la vitesse effective de chaque mode, les temps d'attente moyen et maximal, ainsi que `SD PASS errors=0` s'affichent. Si la saisie est courte, veuillez exécuter la démo immédiatement. Un redémarrage est nécessaire pour effectuer une nouvelle mesure.

Après avoir réussi à 20 MHz, sur la carte compatible, vous pouvez effectuer la même mesure en remplaçant le nom de l'environnement par `esp-wrover-kit-notcurses-wifi-sd40`. Même en fixant la limite à 40 MHz, la fréquence d'horloge sélectionnée dépend de la carte. La démo ouvre le fichier de mesure en lecture seule et ne formate pas la carte.

## Plage d'affichage

Dans cette démo, le rendu s'effectue avec les 4×8 pixels standard, sans utiliser la [fonction d'ajout de glyphes de la version VT](./lovyangfx.md#ajouter-un-glyphe). Les glyphes préparés sont ASCII, des lignes, des caractères en bloc et des motifs en braille. Pour ASCII, l'utilisation simultanée de gras et d'italique est possible. Les caractères non inclus sont remplacés par `?`, et la largeur de colonne des caractères à largeur complète est conservée. Les versions compatible images et version de mesure SD utilisent également la même police intégrée. Elle ne prend pas en charge les glyphes japonais, les émojis ni la composition de caractères complexes. L'affichage dans une configuration ne utilisant pas les images Kitty dépend des représentations alternatives côté programme.

Cet exemple traite de l'affichage et des réponses du terminal. Les saisies au clavier de l'ordinateur ne sont pas transférées. Pour le texte normal, le retour à la ligne ramène le curseur au début de la ligne conformément aux [paramètres du PTY](https://man7.org/linux/man-pages/man3/termios.3.html). Lorsque vous envoyez des données binaires, veuillez faire passer le PTY en mode raw dans le programme lancé.

Pour saisir des caractères avec un moniteur série ordinaire, veuillez utiliser [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
