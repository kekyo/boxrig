# Premiers pas

[English](../en/getting-started.md) · [العربية](../ar/getting-started.md) · [Español](../es/getting-started.md) · Français · [हिन्दी](../hi/getting-started.md) · [日本語](../ja/getting-started.md) · [한국어](../ko/getting-started.md) · [Português](../pt/getting-started.md) · [Русский](../ru/getting-started.md) · [简体中文](../zh-CN/getting-started.md)

Lorsque vous affichez un terminal sur l'écran d'un microcontrôleur avec Arduino ou ESP-IDF, veuillez commencer par les [instructions d'installation pour LovyanGFX](./platforms/lovyangfx.md).

Nous allons essayer un exemple d'affichage d'un shell dans boxrig UI, ainsi qu'un exemple de lecture de caractères et de couleurs dans boxrig core. Consultez d'abord [Les fonctionnalités et exemples d'affichage du README](../../README_fr.md#fonctionnalités), puis choisissez une configuration proche de celle de l'application que vous souhaitez créer. Il est entendu que vous êtes capable de compiler un programme C99.

## Choisir ce que l'on va créer

Si vous souhaitez intégrer un terminal dans une fenêtre, commencez par boxrig UI. Vous pouvez placer des composants dotés de polices et de gestion de l'entrée dans des applications X11, GTK 3/4, Wayland natif et Win32.

Pour un environnement de rendu propriétaire ou pour des traitements d'analyse ne disposant pas d'écran, utilisez boxrig core. Il permet d'interpréter la séquence de bytes envoyée au terminal et d'obtenir des informations sur l'état des caractères, des couleurs, du curseur, etc.

| Configuration à tester | Résultat à vérifier sur cette page | Guide pour apprendre l'implémentation |
| --- | --- | --- |
| boxrig UI | Utiliser le shell dans une fenêtre X11 | [Guide pas à pas pour l'UI](./step-by-step/step-by-step-ui.md) |
| boxrig core | Émettre `H color=1` sans ouvrir de fenêtre | [Guide pas à pas pour le core](./step-by-step/step-by-step-core.md) |

Pour manipuler un shell, en plus de l'affichage, un canal de communication tel que PTY est nécessaire. La génération du core et le lancement du processus enfant sont des opérations distinctes. Veuillez également consulter [Rôle des composants](./architecture.md).

## Préparer l'environnement et le SDK requis

Si vous souhaitez tester depuis l'arbre de sources, préparez Git, GCC, GNU Make et pkg-config, puis obtenez les sources dépendantes en suivant les [instructions de compilation](./building.md). Exécutez les commandes suivantes depuis le répertoire racine du dépôt.

```sh
git submodule update --init
make build/libboxrig.a
```

Vous pouvez ainsi préparer la bibliothèque statique du core. Il n'est pas nécessaire de lier X11 ou GTK à l'analyse du terminal. Toutefois, le Makefile commun actuel vérifie chaque dépendance UI via pkg-config lors de la lecture des paramètres. Si un message d'insuffisance de dépendances s'affiche, veuillez vérifier dans [le tableau de l'environnement de compilation](./building.md#préparer-le-code-source-et-les-dépendances).

Si le SDK est déjà installé, vous pouvez utiliser les en-têtes publics et les bibliothèques de ce SDK. Pour les emplacements d'installation et les noms pkg-config actuellement fournis, veuillez consulter [la liste des installations](./building.md#installer-les-modules-nécessaires). Si vous souhaitez essayer à partir du SDK sans utiliser l'arbre de sources, veuillez passer à [exemple d'utilisation du README destiné au SDK](../../README_pack.md#your-first-example). Ci-dessous, nous utiliserons les bibliothèques et les exemples d'exécution préparés dans l'arbre de sources.

## Exécuter l'exemple d'utilisation minimal

### Afficher le shell dans l'interface utilisateur

Lorsque vous exécutez ce qui suit dans un environnement où X11 est disponible, une fenêtre de terminal permettant de manipuler le shell s'ouvre. Il s'agit d'un exemple d'exécution récapitulant toutes les étapes pas à pas destinées à l'UI.

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

`simple_ui_term` combine l'affichage et la saisie via boxrig UI avec le lancement d'un shell et la communication PTY. Si vous souhaitez commencer par un programme affichant une chaîne de caractères fixe, veuillez passer à [l'implémentation de la première version](./step-by-step/step-by-step-ui.md#implémentation-de-la-première-version). Si vous souhaitez tester l'affichage dans un environnement autre que X11, vous pouvez choisir à partir de [comment lancer boxrig_term](./boxrig_term.md#lancement-dans-chaque-environnement).

### Récupérer les caractères et les couleurs dans le core

Ceci est un exemple d'interprétation de la sortie d'un terminal incluant des spécifications de couleur sans ouvrir d'écran. [L'exemple core du README](../../README_fr.md#interpréter-la-sortie-dun-terminal-sans-écran) est un extrait du corps de la fonction. Dans `hello_core.c`, écrivez `#include <boxrig/terminal.h>` et `#include <stdio.h>`, puis placez le code de l'exemple dans le corps `int main(void) { ... }`. En utilisant `include/` et `build/libboxrig.a`, compilez comme suit.

```sh
cc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  -Iinclude hello_core.c build/libboxrig.a -o hello_core
./hello_core
```

Le résultat de l'exécution est le suivant.

```text
H color=1
```

Cet exemple affiche `Hello` contenant une spécification de texte en rouge sur le terminal, puis lit la cellule en haut à gauche. La séquence de contrôle elle-même n'apparaît pas dans la cellule. Elle peut être obtenue sous la forme du caractère `H` et du numéro de couleur de la palette `1`.

## Vérifier le résultat de l'exécution

L'exemple de core renvoie un succès avec un code de sortie 0. Comme les numéros de couleur et les caractères sont effectivement lus et évalués, la condition de succès ne se limite pas au simple fait que le code ait pu être compilé.

Si l'exemple d'interface utilisateur ne permet pas d'ouvrir l'écran, vérifiez que la connexion X11 est disponible et que les polices nécessaires sont présentes. Sur Wayland, il est possible d'utiliser XWayland, mais cela diffère de la méthode d'intégration native Wayland. Si l'environnement cible n'est pas X11, sélectionnez l'interface frontale utilisée dans [comment lancer la démo fournie](./boxrig_term.md).

## Sélectionner le guide suivant

| Étapes suivantes | Documentation à lire |
| --- | --- |
| Construire progressivement un petit terminal | [Guide pas à pas pour l'UI](./step-by-step/step-by-step-ui.md) |
| Rendre soi-même les cellules | [Guide pas à pas pour le core](./step-by-step/step-by-step-core.md) |
| Savoir quelles opérations implémenter dans l'application | [Concepts de base](./architecture.md) |
| Modifier la configuration de compilation et le répertoire d'installation | [Compilation et installation](./building.md) |
| Utiliser une fonctionnalité spécifique | [Sommaire de la documentation](./index.md) |

[Retour au sommaire de la documentation](./index.md)
