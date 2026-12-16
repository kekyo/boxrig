# Émettre la séquence de contrôle pour la vérifier

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · [Español](../es/boxrig_emitter.md) · Français · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · [Português](../pt/boxrig_emitter.md) · [Русский](../ru/boxrig_emitter.md) · [简体中文](../zh-CN/boxrig_emitter.md)

En utilisant `boxrig_emitter`, vous pouvez tester une par une la couleur, le curseur, les images, les saisies de touches, etc., et vérifier l'affichage ainsi que la réponse du terminal. Il s'agit d'un outil CLI qui affiche des caractères de vérification, une séquence de contrôle et des requêtes, et qui peut être exécuté sur des terminaux autres que boxrig. Si vous souhaitez connaître les résultats d'affichage, commencez par les courts exemples d'exécution de cette page. Si vous souhaitez examiner l'interprétation de la séquence de bytes envoyée ou la plage de prise en charge, passez au guide de spécifications à la fin.

## Compiler et exécution

La version Linux est générée avec `make native`, et la version Windows avec `make win32`. Si vous ne souhaitez que les outils, vous pouvez spécifier directement les produits suivants.

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

Les versions pour Windows sont `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` et `i686\boxrig_emitter.exe`. Il n'est pas nécessaire qu'elles aient le même ABI que le terminal sur lequel vous exécutez l'application, mais veuillez choisir la version pouvant être exécutée sur le système d'exploitation.

## Première vérification

Voici un exemple montrant la vérification du caractère Backspace dans le terminal X11 de boxrig. Vous pouvez constater que le C situé à la fin de `ABC` disparaît et que seul `AB` reste. Veuillez d'abord créer `boxrig_term` dans le [guide de compilation](./building.md#compiler-pour-linux).

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

Le cas affiche `ABC`, puis supprime le C final à l'aide du BS et d'un espace. Comparez la description de `EXPECT` avec l'affichage de `BEGIN` à `END`, et vérifiez que `AB` reste. Pour omettre l'attente de la touche Entrée à la fin, ajoutez `--no-hold`.

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## Choisir un cas

Voici la commande permettant de consulter la liste des cas utilisables, de lire la description des Kitty graphics, puis d'exécuter ce cas. Lorsque vous l'exécutez sur un terminal compatible, vous pourrez vérifier l'affichage utilisant le transfert et le placement d'images.

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list` énumère le nom, la catégorie et le type d'entrée/sortie, et `--describe` affiche le résultat attendu et l'opération. `-t` reçoit un seul nom. Voici un exemple d'affichage de `kitty-image-static` avec `boxrig_term`.

![Exemple d'affichage des Kitty graphics](../../images/kitty-image-static.png)

## Vérifier la sortie et la réponse

Veuillez vérifier séparément le fait de l'écriture et le résultat selon lequel la vue a correctement interprété.

`output` correspond au cas où l'on observe l'affichage, `round-trip` au cas où l'on lit la réponse provenant du terminal, et `interactive` au cas où l'utilisateur saisit des touches, etc. `frontend` tente des opérations qui ne peuvent pas être effectuées uniquement avec une séquence de contrôle, telles que la redimensionnement ou le texte en cours de composition d'un IME.

`--no-hold` supprime l'attente en fin de traitement. Ce n'est pas une spécification visant à automatiser les requêtes ou les opérations interactives elles-mêmes. Même si l'on enregistre uniquement la sortie dans un fichier, il n'est pas possible de vérifier les réponses et le rendu du terminal. Les vérifications automatiques existantes vérifient la sortie réelle et les résultats du core dans [tests/test_emitter.c](../../tests/test_emitter.c).

Les cas avec `host-effect` concernent également des états hors écran tels que le titre, le presse-papiers et les notifications. `clipboard-write` modifie le contenu dans le `boxrig clipboard fixture`, et `clipboard-read` renvoie le contenu au processus enfant si cela est autorisé. La lecture depuis le terminal associé est refusée par défaut. Pour les notifications et les images externes, il faut respectivement `BOXRIG_ALLOW_NOTIFICATIONS=1` et `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`.

Même si vous définissez une autorisation, l'opération échouera si la destination ne dispose pas de la fonctionnalité. Par exemple, le terminal fourni avec Wayland natif n'est pas connecté au fournisseur OSC 52. Sous Windows, la réémission de la séquence de contrôle par ConPTY a également un impact. Veuillez également consulter [Compatibilité par environnement](./reference/platform-support.md).

## Liste des cas

`--list` de l'exécutable correspond à la liste actuelle. Ci-dessous figurent tous les cas regroupés par usage.

| Utilisation | Nom du cas |
| --- | --- |
| Communication | `transport-bytes` |
| Caractères | `text-ascii`, `text-cjk`, `text-combining`, `text-long-grapheme`, `text-ligatures`, `text-complex-scripts`, `text-bidi`, `text-emoji`, `text-ambiguous-width`, `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| Curseur et édition | `cursor-movement`, `character-editing`, `line-scrolling`, `tab-stops`, `erase-display`, `erase-line`, `selective-erase`, `margins`, `save-restore-soft-reset`, `cursor-style-protection` |
| Mode | `standard-modes`, `private-modes`, `alternate-screen-modes`, `title-stack` |
| Décorations & couleurs | `sgr-attributes`, `sgr-ansi-colors`, `sgr-extended-colors`, `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| Image | `kitty-image-static`, `kitty-image-external`, `kitty-animation-direct`, `kitty-animation-client`, `kitty-animation-loop`, `kitty-animation-compose` |
| Demande | `query-cursor-position`, `query-device-status`, `query-device-attributes`, `query-modes`, `query-decrqss`, `query-colors`, `clipboard-read`, `notification-query`, `query-kitty-graphics`, `query-kitty-keyboard` |
| Entrée interactive | `input-key`, `input-application-cursor`, `input-application-keypad`, `input-kitty-keyboard`, `input-paste`, `input-focus`, `input-mouse`, `input-ime-commit` |
| Manipulation de la fenêtre | `frontend-resize`, `frontend-scrollback`, `frontend-font-zoom`, `frontend-ime-preedit` |
| Récupération à partir de l'état non pris en charge | `safe-no-op`, `unsupported-recovery` |

## Guide des spécifications prises en charge

Veuillez vous référer à la [séquence de terminal](./reference/terminal-sequences.md) pour les valeurs de la séquence de contrôle et de la réponse, aux [spécifications d'image](./reference/graphics.md) pour le format d'image et la limite maximale, ainsi qu'à la [compatibilité par environnement](./reference/platform-support.md) pour les conditions relatives au système d'exploitation, à l'IME et au rendu. Les paramètres de boxrig_term se trouvent dans le [terminal fourni](./boxrig_term.md).

[Table des matières du document](./index.md)
