# boxrig

Une bibliothèque en C99 pour intégrer un terminal à vos applications.

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · Français · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

> Cette traduction automatique de l’[original japonais](./README_ja.md) peut contenir des erreurs. Les corrections par pull request sont les bienvenues.

## Qu’est-ce que boxrig ?

Avec boxrig, vous pouvez créer des applications de terminal qui affichent la sortie d’un shell ou d’une commande et se pilotent au clavier et à la souris.

boxrig gère les styles de texte, le défilement, les images, les méthodes de saisie (IME) et la sélection. Vous pouvez connecter le terminal à un shell ou à un serveur distant, ou encore créer un émulateur de terminal en mode texte.

Imaginez le moteur de terminal de `xterm` sous forme de bibliothèque réutilisable. boxrig y ajoute des séquences d’échappement modernes, les éléments d’interface d’un terminal et une API qui s’adapte à différents environnements.

L’API publique est écrite en C99. Vous pouvez l’appeler depuis C++ ou par l’intermédiaire d’une interface de fonctions étrangères (FFI).

## Fonctionnalités

- Affichage multilingue en UTF-8, caractères combinatoires, émojis, texte bidirectionnel et polices de substitution
- 16 couleurs, 256 couleurs et couleurs RVB, styles de texte, curseur, défilement et changement d’écran
- Affichage d’images dans le terminal avec Kitty graphics
- Gestion du clavier, de la souris et du collage
- Sélection, copie et recherche de texte, détection des occurrences et mise en forme des résultats de reconnaissance
- Saisie et affichage du texte en cours de composition avec IBus, fcitx 5/4 et l’IME de Win32
- Réglage des polices, des couleurs, de l’arrière-plan, de la transparence et des barres de défilement
- Prise en charge de X11, de Wayland, de GTK 3/4 et de Windows (Win32)
- Prise en charge d’Arduino et d’ESP-IDF avec [LovyanGFX](https://github.com/lovyan03/LovyanGFX)
- Accélération graphique avec OpenGL (GL3, EGL) et Direct2D/Direct3D

Les captures d’écran suivantes montrent le terminal fourni en exemple, `boxrig_term`. La page [Compatibilité](./docs/fr/compatibility.md) détaille les fonctionnalités disponibles dans chaque environnement.

Un shell dans boxrig

![Affichage d’un shell](./images/shell.png)

Une image dans le terminal avec Kitty graphics

![Image affichée avec Kitty graphics](./images/kitty-image-static.png)

Arrière-plan transparent

Dans cet exemple, [elder-terms](https://github.com/kekyo/elder-terms/) superpose une image au fond du terminal et applique un effet de transparence.

![Exemple d’arrière-plan transparent](./images/transparent-background.png)

Pochette affichée avec Kitty graphics par [scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/)

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

L’équipe de boxrig développe également [elder-terms](https://github.com/kekyo/elder-terms/). Ce terminal exploite de nombreuses fonctions de boxrig. Essayez-le pour voir comment elles se combinent dans une application réelle.

Pour essayer boxrig sur un système embarqué, vous pouvez aussi utiliser la démonstration pour [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## Exemples d’intégration

boxrig propose deux bibliothèques, boxrig core et boxrig UI.

- boxrig core analyse et interprète les séquences d’octets. Il gère les caractères, les attributs, l’écran et l’historique. Comme il ne dépend ni d’un système de fenêtrage ni des périphériques d’entrée et de sortie, vous pouvez l’utiliser avec votre propre moteur de rendu. Il permet aussi d’extraire et de rechercher du texte et de convertir les entrées en octets à envoyer. Votre application assure le rendu, la réception des entrées et les communications.
- boxrig UI s’appuie sur boxrig core pour assurer le rendu et gérer les entrées sur des périphériques précis. Son API permet de piloter des widgets X11 ou des contrôles Win32 avec peu de code, ce qui facilite leur intégration dans votre application.

Les exemples d’utilisation de boxrig UI et de boxrig core ci-dessous sont extraits d’applications.

### Ajouter un terminal à une application

Sous X11, créez dans l’ordre le terminal, le modèle d’interface et le composant qui contient la fenêtre enfant.

Cet extrait utilise boxrig UI. Il suppose que vous avez déjà préparé la connexion X11 `display` et la fenêtre parente `window`.

```c
    // Obtenir les paramètres de boxrig UI
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // Initialiser boxrig UI
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

Placez le composant dans la fenêtre parente et raccordez-le à la boucle d’événements. Pour afficher du texte, transmettez les données reçues au terminal, synchronisez les modifications et lancez le rendu.

Le code suivant affiche « Hello boxrig UI! » en rouge.

```c
    // Chaîne contenant la séquence d’échappement qui sélectionne le rouge
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // Transmettre la chaîne à boxrig et demander à boxrig UI de l’afficher
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

À la fermeture, libérez chaque objet avant ceux auxquels il fait référence. Fermez ensuite la fenêtre parente et la connexion X11.

```c
cleanup:
    // Libérer les ressources
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

L’exemple complet figure dans le [tutoriel pas à pas de boxrig UI](./docs/fr/step-by-step/step-by-step-ui.md#implémentation-de-la-première-version).

### Interpréter la sortie d’un terminal sans écran

Avec boxrig core seul, vous pouvez lire les caractères et leurs attributs après interprétation des séquences de contrôle. Le code suivant transmet une chaîne qui spécifie un affichage en rouge, puis lit dans la première cellule le caractère `H` et l’indice de couleur `1`.

```c
    // Obtenir les paramètres de boxrig
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // Chaîne contenant la séquence d’échappement qui sélectionne le rouge
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // Initialiser boxrig core
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // Transmettre la chaîne à boxrig et récupérer les données à afficher
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // Afficher les données reçues après avoir vérifié la couleur
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // Libérer les ressources
    boxrig_terminal_destroy(terminal);
    return result;
```

Cet exemple se contente d’imprimer les valeurs lues. Avec boxrig core, vous prenez en charge le rendu du terminal. Une fois que vous savez que le texte doit apparaître en rouge, utilisez les fonctions graphiques de votre environnement pour le dessiner dans cette couleur.

Retrouvez l’exemple complet dans le [tutoriel de création d’un terminal avec boxrig core](./docs/fr/step-by-step/step-by-step-core.md).

## Choix des bibliothèques

| Objectif | Composants à utiliser |
| --- | --- |
| Intégrer un terminal à une fenêtre existante | boxrig UI et les composants pour X11, GTK 3/4, Wayland natif ou Win32 |
| Afficher un terminal sur l’écran d’un microcontrôleur | [boxrig UI pour LovyanGFX](./docs/fr/platforms/lovyangfx.md). Utilisez la même bibliothèque dans Arduino IDE, PlatformIO et ESP-IDF et choisissez les fonctionnalités à la compilation. |
| Assurer vous-même le rendu | boxrig core, avec si nécessaire les fonctions d’interface communes et l’API de rendu |
| Communiquer avec un shell ou un autre processus | Une session et un PTY POSIX ou Win32 |
| Utiliser OpenGL ou Direct3D 11 | La bibliothèque de rendu facultative correspondante |

Votre application fournit la fenêtre, la boucle d’événements et la connexion à l’autre extrémité. La page [Concepts de base](./docs/fr/architecture.md) présente le rôle de chaque composant. Les exigences système varient selon les bibliothèques utilisées. Sous Windows, le PTY requiert Windows 10 version 1809 ou ultérieure. Consultez la page [Compatibilité](./docs/fr/compatibility.md).

Les fichiers à inclure dans une application Windows dépendent du choix entre liaison statique et DLL, ainsi que de la version de ConPTY retenue. Consultez les [conditions de distribution](./docs/fr/reference/distribution.md).

---

## Premiers pas

Le [guide de démarrage](./docs/fr/getting-started.md) vous aide à choisir votre environnement et votre configuration. Pour partir des sources, consultez [Compilation et installation](./docs/fr/building.md).

Pour apprendre en développant une application, choisissez le tutoriel qui correspond à votre objectif.

- [Intégrer un terminal avec boxrig UI](./docs/fr/step-by-step/step-by-step-ui.md)
- [Créer un terminal avec boxrig core](./docs/fr/step-by-step/step-by-step-core.md)
- [Lancer le terminal fourni en exemple](./docs/fr/boxrig_term.md)
- [Émettre des séquences de contrôle pour en tester les effets](./docs/fr/boxrig_emitter.md)

## Guides détaillés

Le [sommaire de la documentation](./docs/fr/index.md) regroupe les guides d’intégration, les instructions par fonctionnalité et les spécifications prises en charge. Commencez par le guide de démarrage, puis consultez les pages qui vous intéressent.

En choisissant les fonctions dont votre application a besoin, vous pouvez ajuster la taille du code de core et la mémoire utilisée par terminal. Pour les connexions qui utilisent un autre encodage que UTF-8, vous pouvez enregistrer un convertisseur par terminal. Consultez [Fonctionnalités et taille de core](./docs/fr/core-features.md) et [Utilisation des convertisseurs d’encodage](./docs/fr/encoding-hooks.md).

---

## Licence

boxrig est distribué sous [licence MIT](./LICENSE). Les bibliothèques et les fichiers inclus dans chaque distribution conservent leurs licences respectives. Consultez le [guide des licences tierces](./packaging/licenses/README_fr.md).
