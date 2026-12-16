# Utiliser le terminal fourni

[English](../en/boxrig_term.md) · [العربية](../ar/boxrig_term.md) · [Español](../es/boxrig_term.md) · Français · [हिन्दी](../hi/boxrig_term.md) · [日本語](../ja/boxrig_term.md) · [한국어](../ko/boxrig_term.md) · [Português](../pt/boxrig_term.md) · [Русский](../ru/boxrig_term.md) · [简体中文](../zh-CN/boxrig_term.md)

`boxrig_term` est un exemple de code d'implémentation de terminal qui manipule un shell en utilisant les API publiques de boxrig core et boxrig UI. Vous pouvez tester les caractères colorés, les images, la sélection et la copie, l'IME, la transparence d'arrière-plan, etc., et vérifier comment intégrer ce code dans une application à partir du code source. Voici un exemple d'affichage de la sortie d'un shell avec `boxrig_term`.

![Exemple d'affichage de l'interaction avec le shell via boxrig_term](../../images/shell.png)

Cette page explique comment lancer un exemple d'implémentation et tester l'affichage ainsi que les manipulations. Les variables d'environnement et les raccourcis présentés ici sont des paramétrages réservés à `boxrig_term`. Depuis les applications qui utilisent la bibliothèque, ces paramètres sont définis via l'API de chaque fonctionnalité.

## Objectif et préparation de la démonstration

Dans `boxrig_term`, le contenu du terminal est géré par le core, tandis que le rendu et la réception des entrées sont assurés par l'UI. Le démarrage du shell, la communication et la boucle d'événements sont connectés côté application. Si vous souhaitez vérifier les rôles à partir d'un code court, consultez [l'exemple d'implémentation du README](../../README_fr.md#exemples-dintégration). Si vous souhaitez créer un terminal étape par étape, consultez [la procédure pas à pas destinée à l'UI](./step-by-step/step-by-step-ui.md). L'ensemble de l'implémentation peut être suivi à partir des applications [X11](../../examples/boxrig_term/x11/application.c), [GTK 3](../../examples/boxrig_term/gtk3/application.c), [GTK 4](../../examples/boxrig_term/gtk4/application.c), [Wayland](../../examples/boxrig_term/wayland/application.c) et [Win32](../../examples/boxrig_term/win32/application.c).

Suivez les [instructions de compilation](./building.md) et exécutez `make native` sous Linux ou `make win32` sous Windows. Préparez les bibliothèques graphiques et l’environnement d’exécution nécessaires. Compiler uniquement le noyau ne suffit pas pour obtenir le terminal de démonstration.

Pour vérifier en maintenant le contenu d'affichage constant, vous pouvez lancer [boxrig_emitter](./boxrig_emitter.md) en tant que processus enfant. Pour apprendre pas à pas l'utilisation de la bibliothèque, veuillez consulter [UI step-by-step](./step-by-step/step-by-step-ui.md).

## Lancement dans chaque environnement

Depuis le répertoire racine du dépôt, exécutez la commande de l'environnement que vous utilisez.

```sh
./build/boxrig_term/x11/boxrig_term
./build/boxrig_term/gtk3/boxrig_term
./build/boxrig_term/gtk4/boxrig_term
./build/boxrig_term/wayland/boxrig_term
```

Sur Linux, `SHELL` est utilisé comme processus enfant. S'il n'est pas défini, `/bin/sh` est utilisé. Lorsque vous spécifiez le programme à exécuter, placez-le après `--`.

```sh
./build/boxrig_term/x11/boxrig_term -- /bin/sh -l
```


La version native de Wayland nécessite un compositeur Wayland en cours d’exécution. Avec `BOXRIG_WAYLAND_DECORATION=auto`, boxrig privilégie les décorations du serveur, puis libdecor. Si les deux sont indisponibles, la fenêtre reste sans décoration. Avec `server` ou `client`, l’opération échoue si la méthode demandée est indisponible. Le mode `none` désactive les décorations. La dépendance à libdecor est facultative à la compilation.

Sous Windows, exécutez `build\boxrig_term\win32\amd64\boxrig_term.exe` ou `i686\boxrig_term.exe` de l'ABI cible. `boxrig_term_launcher.exe` situé dans le même répertoire est également nécessaire. Le processus enfant par défaut est l'invite de commandes. Si vous essayez avec Wine depuis Linux, vous pouvez l'exécuter comme suit, mais veuillez séparer cela de la vérification du rendu et de ConPTY sous Windows réel.

```sh
wine ./build/boxrig_term/win32/amd64/boxrig_term.exe
```

## Opérations clavier, souris, copie et lien

| Action | Résultat |
| --- | --- |
| Glisser avec le bouton gauche enfoncé | Sélectionner le texte caractère par caractère |
| Double clic ou triple clic | Un double clic sélectionne un mot selon les règles Unicode. Un triple clic sélectionne toute la ligne logique, y compris ses retours automatiques. |
| Ctrl + glisser avec le bouton gauche enfoncé | Sélectionner un rectangle de lignes et de colonnes |
| Maj + glisser | Sélectionner dans le terminal même quand le processus enfant suit la souris |
| Ctrl + Maj + C | Copier la sélection dans CLIPBOARD |
| Ctrl + Maj + V ou Maj + Inser | Coller depuis CLIPBOARD |
| Clic du milieu | Coller depuis PRIMARY sous Linux, si disponible |
| Clic droit | Copier la sélection active dans CLIPBOARD si le suivi de la souris n’est pas prioritaire |
| Molette | Faire défiler l’historique de 3 lignes ou transmettre l’événement au processus enfant s’il suit la souris |
| Maj + molette | Faire défiler l’historique du terminal |
| Ctrl + molette | Agrandir / réduire les caractères |

Plusieurs clics avec la touche Ctrl constituent également une sélection de caractères rectangulaire. La destination définie au début de la sélection est conservée jusqu'à la fin, et même si la touche modifiatrice change en cours de route, aucune transmission redondante n'est envoyée au PTY. La copie rectangulaire sépare les lignes affichées par LF et, par défaut, supprime les cellules vides s'étendant jusqu'au bord droit de la ligne ainsi que les espaces à un octet. Lorsqu'il y a des caractères à droite de la sélection, les espaces situés juste avant eux sont conservés. Avec `BOXRIG_BLOCK_COPY_TRIM_TRAILING_SPACES=0`, les espaces sont conservés. Avec `1`, ils sont supprimés.
Si cette variable d'environnement est spécifiée, il est possible de basculer même pendant l'exécution avec Ctrl+Shift+F5. Il est possible de recopier depuis le même sélectionnement. Les lignes devenues vides sont conservées, et les LF entre les lignes sont préservés. Aucun LF superflu n'est ajouté à la fin. Pour le traitement des espaces wide, des caractères de liaison, etc., veuillez consulter [Sélection et copie](./text.md#sélection-et-copie). Sous Linux, PRIMARY est également mis à jour à la fin du sélectionnement. Sous Win32, le presse-papiers système n'est pas réécrit par le seul fait de terminer le sélectionnement.

Dans alternate screen, la barre d'historique de défilement est désactivée. En l'absence de suivi de la souris et lorsque le mode 1007 est activé, la molette verticale peut être utilisée comme les touches Haut et Bas vers le processus enfant. Pour les limites de copie et de collage ainsi que les différences d'environnement, veuillez consulter le [tableau de correspondance](./reference/platform-support.md).

Un clic gauche sans touche de modification ouvre les liens OSC 8 et les liens HTTP/HTTPS détectés automatiquement. L’application attend un instant pour distinguer ce clic d’un glisser-déposer ou de plusieurs clics successifs. Elle annule l’ouverture si le pointeur quitte le lien, si la fenêtre perd le focus ou si le texte change. Les liens OSC 8 sont prioritaires. Si l’URI est interdit, l’application n’ouvre pas non plus le lien détecté automatiquement à sa place. Les URI sans nom d’hôte, contenant des espaces ou des caractères de contrôle, ou dépassant 8 192 octets sont refusés. `BOXRIG_AUTO_URLS=0` désactive uniquement la détection automatique.

## Modifier la police et l'affichage

Avec Ctrl＋`+`/`-`, agrandissez ou réduisez les caractères, et avec Ctrl＋`0`, revenez aux valeurs par défaut. Par défaut, le curseur est un rectangle clignotant. Lorsque vous exécutez `printf '\033[5 q'` depuis le shell, une barre verticale clignotante s'affiche. Avec `printf '\033[1 q'`, il devient un rectangle. Un espace juste avant `q` est requis.

| Variable d'environnement | Ce à tester | Basculement lorsqu'elle est active |
| --- | --- | --- |
| `BOXRIG_SCROLLBAR=always/auto/never` | Afficher la barre en permanence / lorsqu'il existe un historique de défilement / la masquer | Ctrl+Shift+F9 |
| `BOXRIG_GRID_ALIGNMENT=auto/top` | Aligner automatiquement les lignes du terminal sous Linux ou les centrer en haut (par défaut, `auto`) | Spécifié au démarrage |
| `BOXRIG_SELECTION_STYLE_DEMO=1` | Décoration de la sélection | Ctrl+Shift+F10 |
| `BOXRIG_CURSOR_STYLE_DEMO=1` | Décoration du curseur | Ctrl+Shift+F11 |
| `BOXRIG_CURSOR_STYLE_DEMO=2` | Boîtes de 3 formes colorées selon le focus | Ctrl+Shift+F11 |
| `BOXRIG_FONT_ANTIALIAS=system/grayscale` | Dessiner les contours des caractères selon la norme système ou en niveaux de gris (par défaut, `system`) | — |
| `BOXRIG_BOX_DRAWING=legacy/conservative/bulk` | Rendu des bordures avec Cairo (par défaut, `conservative`) | — |
| `BOXRIG_COLOR_GLYPHS=0/1` | Affichage monochrome ou en couleur des émojis, etc. sous Linux | Ctrl+Shift+F11 |
| `BOXRIG_COLOR_FILTER_DEMO=1` | Correction des couleurs d'affichage | Ctrl+Shift+F12 |
| `BOXRIG_AMBIGUOUS_WIDTH=narrow/wide/font` | Afficher les caractères à largeur ambiguë en 1 colonne / 2 colonnes / selon la police | Spécifier au démarrage |

En l'absence de spécification, la barre est toujours affichée et la police colorée est activée. La valeur par défaut pour les caractères à largeur ambiguë est une seule colonne, `narrow`. Pour fixer à deux colonnes, spécifiez `wide`. Pour rendre la largeur dépendante de la police, spécifiez `font`. En mode dépendant de la police, la largeur d'espacement est arrondie à l'entier supérieur pour le nombre de colonnes, et le glyphe est centré avec sa largeur d'origine. Par exemple, pour 2,1 cellules, cela correspondra à 3 colonnes. La touche de commutation destinée à la démo n'est disponible que lorsque la variable d'environnement correspondante est définie.
Veuillez tester séparément les deux démos utilisant F11.

Dans les versions GTK3, X11 et Wayland native, lorsque vous faites glisser le bord d'une fenêtre normale, la largeur et la hauteur du terminal changent par incréments de cellule. En mode plein écran ou en mode carrelage, la largeur et la hauteur attribuées par le gestionnaire de fenêtres sont utilisées.

Dans certains environnements Wayland, lorsque vous relâchez le bouton de la souris, la fenêtre GTK3 reprend une taille intermédiaire du redimensionnement. Le problème se reproduit avec le paquet GTK3 `3.24.41-4ubuntu1.3` d’Ubuntu 24.04 et Weston 13.0.0. Voir le [code de restauration de la taille dans GTK3 sous Wayland](https://github.com/GNOME/gtk/blob/11ba24a1f643447d98c09cf71dfe5be305d94733/gdk/wayland/gdkwindow-wayland.c#L1693-L1731).

La valeur par défaut `auto` place le texte en haut tant que toutes les lignes de la sortie tiennent dans la zone d'affichage. Lorsque les lignes ne peuvent plus tenir en raison des sauts de ligne ou du rétrogradation, la dernière ligne est alignée en bas. Lorsque la fenêtre est agrandie et que toutes les lignes tiennent, ou immédiatement après effacement de l'écran, le texte retourne à l'alignement en haut.

Par exemple, si vous maximisez un terminal affichant 24 lignes de sortie et que la hauteur de la zone d'affichage devient inférieure de 1 pixel à 24 lignes, seul le pixel situé au-dessus de la première ligne sera masqué en haut. Pour toujours centrer vers le haut, spécifiez `top`. Dans ce cas, l'affichage s'étend jusqu'à ce que l'ensemble des lignes tienne, laissant un espace en bas. Dans les deux configurations, seules les cellules entières sont affichées par colonne à partir de la gauche, et les parties fractionnaires constituent l'espace en bas à droite.

```sh
BOXRIG_GRID_ALIGNMENT=top ./build/boxrig_term/wayland/boxrig_term
```


Le réglage de correction des couleurs passe successivement par les modes avec correction, sans correction, puis par le mode de correction qui ne modifie pas les couleurs. Les couleurs conservées par le terminal ainsi que la chaîne de caractères copiée ne changent pas.

```sh
BOXRIG_COLOR_FILTER_DEMO=1 ./build/boxrig_term/x11/boxrig_term --renderer=x11
```

Lors de la configuration via l'API, veuillez consulter [Police](./fonts-and-layout.md), [Correction des couleurs](./color-filters.md), [Décorations](./decorations.md) et [Barres](./scrollbars.md).

## Sélectionner l'entrée et l'IME

| Variable d'environnement | Sélection |
| --- | --- |
| `BOXRIG_GTK_IME=auto/gtk/ibus/fcitx5/fcitx4` | Sélection automatique GTK, GTK normal, IBus direct, fcitx 5/4 direct |
| `BOXRIG_WAYLAND_IME=auto/wayland/ibus/fcitx5/fcitx4` | Sélection automatique Wayland natif, text-input-v3, IBus direct, fcitx 5/4 direct |
| `BOXRIG_IME_CANDIDATES=auto/system/client` | Automatique, côté système, candidats au sein du terminal |

Un `GTK_IM_MODULE` non vide a la priorité sur la sélection automatique côté GTK. Pour sélectionner uniquement GTK, utilisez `BOXRIG_GTK_IME=gtk`. `wayland`, spécifié pour Wayland natif, a également la priorité sur la désignation des candidats au sein du terminal.

La fonction de suggestions dans le terminal est une fonctionnalité qui rend directement les informations de suggestions d'IBus/fcitx 5/4. Il n'est pas possible d'obtenir la même liste de suggestions via le chemin standard GTK/Wayland. Le chemin X11 de GTK 4 confie le traitement des coordonnées des suggestions au module GTK. Par conséquent, même si l'on spécifie `ibus`, `fcitx5` ou `fcitx4`, on ne passe pas en connexion directe. Les suggestions sont sélectionnées au clavier, et le clic dans la zone des suggestions n'est pas envoyé au PTY.
Lorsque le focus est perdu, les suggestions sont supprimées, et même en le récupérant, les anciennes suggestions ne sont pas réaffichées. AUTO par défaut sélectionne directement la destination de connexion à partir des paramètres et des services en cours d'exécution. GTK conserve le module fcitx déjà sélectionné. La route effective peut être vérifiée via les diagnostics `ime-route`, `direct-backend`, `direct-selection`, `candidate-owner` et `candidate-reason`.
Même lorsqu'on demande CLIENT avec fcitx 5/4, le propriétaire du candidat reste NONE jusqu'à ce qu'une notification de candidats valide soit reçue. Les candidats internes au terminal de la série 4 sont un panneau de chaîne de caractères regroupant les textes en cours de composition et les candidats. Le nombre de candidats individuels n'étant pas notifié, `candidate-count=0` reste affiché pendant l'affichage. Pour les contraintes relatives à l'affichage du panneau et aux services compatibles avec la série 4, veuillez consulter [Entrée et IME](./input-ime.md#sélectionner-le-chemin-dentrée).

La démo normale ne fournit pas de document d'édition propriétaire de l'application. Par conséquent, l'avertissement d'incompatibilité lorsque IBus demande une chaîne de caractères périphérique ne signifie pas que les caractères ne peuvent pas être affichés à l'écran. La méthode de fourniture du document d'édition ainsi que les contraintes relatives aux méthodes d'entrée sont décrites dans [Entrée et IME](./input-ime.md) et [Compatibilité par environnement](./reference/platform-support.md).

## Sélectionner le mode de rendu et l'arrière-plan

`--renderer=name` doit être placé avant le `--` spécifiant le processus enfant.

| Environnement | Valeurs spécifiables | Sélection de auto |
| --- | --- | --- |
| X11 | `auto`, `x11`, `opengl` | Essayer les ES/GL disponibles, puis revenir au rendu standard |
| GTK 3/4 | `auto`, `cairo`, `opengl` | Privilégier OpenGL, puis revenir à Cairo |
| Wayland natif | `auto`, `wayland`, `opengl` | Si OpenGL est UNAVAILABLE au moment de la génération, utiliser le rendu standard |
| Win32 | `auto`, `win32`, `opengl`, `d3d11` | Essayer les ES/GL, puis utiliser le rendu standard. Dépend également du compiler et des paramètres de diagnostic |

L'indication de `opengl` est une spécification obligatoire. Si elle n'est pas utilisable, le démarrage échouera. Wayland natif ne bascule pas automatiquement en raison d'une erreur de contexte en cours d'exécution. La valeur par défaut de la bibliothèque de widgets GTK elle-même est Cairo, ce qui diffère de auto dans cette démo. Sous GTK, avec `BOXRIG_RENDERER_DEMO=1`, vous pouvez également tester la priorité Cairo/OpenGL/OpenGL obligatoire via Ctrl+Shift+F6/F7/F8.

Voici un exemple X11 qui rend l'arrière-plan du terminal transparent et place un rouge translucide derrière celui-ci. OpenGL ainsi qu'un environnement de fenêtrage capable de combiner la transparence sont requis.

```sh
BOXRIG_BACKGROUND_OPACITY=0 BOXRIG_BACKGROUND_RGBA=255,0,0,128 \
    ./build/boxrig_term/x11/boxrig_term --renderer=opengl
```

L'opacité d'arrière-plan va de 0 à 100 %, et les valeurs RGBA vont chacune de 0 à 255. `BOXRIG_BACKGROUND_IMAGE=cover/contain/stretch` est une configuration permettant d'essayer le motif damier intégré. Elle ne reçoit pas le nom du fichier d'image.

Appuyez sur Ctrl＋`<` pour diminuer de 10 %, et sur Ctrl＋`>` pour augmenter de 10 %. Ctrl＋Shift＋O commute entre 100 % et la valeur semi-transparente précédente. La valeur initiale est de 80 %. Comme `<` et `>` sont des opérateurs logiques, sur un tableau ordinaire, vous appuyez également sur Shift.

L'effet d'arrière-plan est `BOXRIG_BACKGROUND_EFFECT=none/prefer/require`. La valeur par défaut est none. Prefer permet de continuer même si l'effet n'est pas disponible. Require entraîne un échec si l'effet n'est pas disponible. Pour tester un provider GTK arbitraire, utilisez `gtk3/boxrig_term_effects` ou `gtk4/boxrig_term_effects` créés avec `make gtk-background-effects`.
Veuillez consulter [Contexte](./background.md) pour les conditions relatives au binaire standard et au système d'exploitation.

`BOXRIG_TRANSPARENCY_MODE=background/window/opaque` de Win32 permet de choisir uniquement l'arrière-plan, l'ensemble de la fenêtre ou l'opacité. La valeur par défaut pour la transparence totale est `BOXRIG_WINDOW_OPACITY=1..100`, avec une valeur par défaut de 100. Lorsque la transparence d'arrière-plan n'est pas disponible, on revient par défaut à la transparence totale. `BOXRIG_TRANSPARENCY_FALLBACK=opaque` interdit cette alternative.
À partir du fond 0 %, il ne devient pas entièrement transparent, mais redevient opaque.

## Arguments de démarrage et variables d'environnement

| Configuration | Valeur/Objet |
| --- | --- |
| `-- command ...` | Lancer le processus enfant spécifié |
| `BOXRIG_TERM` | `xterm-256color` par défaut. `xterm` peut également être spécifié |
| `BOXRIG_ALLOW_NOTIFICATIONS` | Autoriser les notifications uniquement lorsqu'il correspond exactement à `1` |
| `BOXRIG_ALLOW_GRAPHICS_EXTERNAL` | Autoriser les données d'image externes uniquement lorsqu'il correspond exactement à `1` |
| `BOXRIG_AUTO_URLS` | Désactiver la reconnaissance automatique des URL avec `0` |
| `BOXRIG_CONPTY` | Sous Win32, les valeurs possibles sont `system`, `packaged-preferred`, `packaged-required` |
| `BOXRIG_CONPTY_DIRECTORY` | Chemin absolu du ConPTY inclus |

On transmet au processus enfant `COLORTERM=truecolor`, qui indique la prise en charge de la couleur 24 bits. Le même résultat est obtenu si `COLORTERM` du parent n’est pas défini, est vide ou prend une autre valeur. `NO_COLOR` et `FORCE_COLOR`, utilisés pour choisir l’affichage des couleurs, sont hérités tels quels.

Pour les notifications Linux, nous utilisons le service de notifications de la session D-Bus. Pour Windows, nous utilisons la fonctionnalité de notifications du shell. Pour les limitations de fréquence ainsi que les différences d'environnement liées à OSC 52, veuillez consulter [Intégration avec l'hôte](./host-integration.md) et [Prise en charge par environnement](./reference/platform-support.md).

## Diagnostic et arrêt

Le mode spécifié et le mode réel sont vérifiés lors du diagnostic au démarrage. Le seul nom de spécification `auto` ne permet pas de déterminer si le rendu GPU a été choisi. Les conditions GPU, IME et ConPTY sont résumées dans le [tableau de correspondance](./reference/platform-support.md).

Lors de la fermeture de la fenêtre, la communication est terminée et le processus enfant est récupéré. Sous POSIX, un traitement de terminaison incluant SIGHUP est effectué. Sous Win32, un traitement de terminaison incluant launcher est effectué. Même lorsque Ctrl+C est traité comme une terminaison du shell avec ConPTY de Wine, un autre shell qui perdrait son état n'est pas automatiquement regénéré. Le comportement lors de la terminaison peut être vérifié dans [l'exemple de test Win32](../../tests/win32/test_win32_sample.c).

Pour la réémission des colonnes VT par ConPTY, veuillez consulter [la discussion en amont](https://github.com/microsoft/terminal/issues/1985).

[Table des matières du document](./index.md)
