# Implémenter une application terminal simple (UI)

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · [Español](../../es/step-by-step/step-by-step-ui.md) · Français · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · [Português](../../pt/step-by-step/step-by-step-ui.md) · [Русский](../../ru/step-by-step/step-by-step-ui.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

En utilisant la bibliothèque boxrig UI, il est possible de mettre en œuvre une application terminal en n'ajoutant qu'une petite quantité de code. boxrig dispose de boxrig core, une bibliothèque qui effectue un traitement de données de niveau plus bas. Les différences sont présentées brièvement ci-dessous

- boxrig core analyse et interprète les séquences d’octets. Indépendante de l’environnement et sans dépendance externe, cette bibliothèque s’utilise aussi sur des appareils et des plateformes que boxrig ne prend pas en charge par défaut. L’application pilote l’affichage, gère les entrées et traite le texte qui transite par ces périphériques.
- boxrig UI s’appuie sur boxrig core pour assurer le rendu et gérer les entrées sur des périphériques précis. Son API permet de piloter des widgets X11 ou des contrôles Win32 avec peu de code, ce qui facilite leur intégration dans votre application.

Ce guide est un support pédagogique permettant d'implémenter progressivement une application de terminal fonctionnant dans un environnement X11 à partir de l'API publique de boxrig UI. Il décrit également un aperçu de son utilisation avec Wayland, OpenGL, Win32 (GDI), Direct 2D/3D, etc.

boxrig UI est conçu pour les développeurs en général et n'est pas destiné aux développeurs qui souhaitent apporter un contrôle très fin, ni à ceux qui souhaitent implémenter un terminal dans un environnement complètement différent non pris en charge par boxrig UI. Dans de tels cas, il est recommandé de consulter d'abord le [guide destiné à boxrig core](./step-by-step-core.md).

Le public cible est constitué de développeurs qui maîtrisent le langage C (C99).

---

## Fondamentaux de boxrig UI et flux de données global

boxrig UI, en collaboration avec boxrig core, rend les caractères interprétés par boxrig core ainsi que leurs décorations, et expose un modèle abstrait et des composants permettant d'injecter dans boxrig core les entrées de touches reçues du système de fenêtrage, entre autres.

Dans le guide destiné à boxrig core, nous avons présenté la procédure consistant à récupérer une par une les cellules, qui sont les unités d'affichage des caractères, et à les rendre. Toutefois, dans boxrig UI, il n'est pas nécessaire d'implémenter vous-même ce traitement.

Tout d'abord, veuillez comprendre le rôle des trois structures suivantes

| Structure | Rôle |
| :--- | :--- |
| `boxrig_terminal` | C'est boxrig core lui-même, qui gère l'état logique du terminal. Il interprète les données reçues et conserve les caractères, les décorations, le curseur, etc. |
| `boxrig_ui_model` | Il gère l'état logique de l'interface utilisateur de boxrig. Il relie le terminal à boxrig UI et transmet les modifications du terminal à la vue connectée. |
| `boxrig_x11_terminal_component` | Composant boxrig UI pour X11. Il possède une fenêtre enfant et gère le rendu des caractères, la saisie de clavier, les manipulations de la souris, l'IME, etc. D'autres composants spécialisés par plateforme, tels que Wayland/OpenGL/Win32, sont également disponibles. |

Il s'agit de structures opaques, gérées au moyen de fonctions de génération et de fonctions de manipulation. Dans ce guide, un seul terminal, un seul modèle UI et un seul composant sont générés.

Placez les composants boxrig UI à l'intérieur de la fenêtre parente que vous avez créée. La génération de la fenêtre parente, la boucle d'événements, ainsi que le lancement et la communication avec les processus enfants doivent être implémentés du côté de l'application. Voici un schéma simplifié

```mermaid
flowchart LR
    child["Processus enfant"] -->|"Données reçues"| session["Communication<br/>À raccorder"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"Modifications du texte et des styles"| model["Modèle boxrig UI"]
    model -->|"Synchroniser les modifications"| component["Composant boxrig UI"]
    component -->|"Rendu"| window["Fenêtre enfant X11"]
    events["Boucle d’événements X11<br/>À implémenter"] -->|"Transmettre les événements"| component
    component -->|"Touches et autres entrées"| terminal
    terminal -->|"Données de sortie"| session
    session -->|"Données envoyées"| child
    terminal -->|"Événements et requêtes pour l’hôte"| host["Contrôle du terminal<br/>À implémenter"]
```

### Connecter le terminal et boxrig UI

Le terminal est généré par `boxrig_terminal_create()` de boxrig core. Ensuite, le modèle UI correspondant au terminal est généré

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

Le modèle UI fait référence au terminal, mais il ne le détruit pas. Il est nécessaire de maintenir le terminal jusqu'à ce que l'utilisation du modèle UI soit terminée.

Ensuite, nous générons les composants boxrig UI pour X11

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

Cette fonction génère une fenêtre enfant dédiée au composant à l'intérieur de la fenêtre parente spécifiée. Le rendu, les polices et le traitement de l'entrée sont également préparés simultanément. Comme la fenêtre parente et le modèle UI ne sont que consultés, veuillez les conserver jusqu'à la destruction du composant.

### Afficher les données reçues

Les données reçues sont injectées dans `boxrig_terminal_feed()` de boxrig core. Lorsque le contenu du terminal change, mettez à jour l'affichage dans boxrig UI dans l'ordre suivant

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

`boxrig_ui_model_synchronize()` diffuse les modifications survenues dans le terminal vers la vue connectée au modèle UI. `boxrig_x11_terminal_component_frame()` effectue le rendu à partir de ces modifications. Il s'agit dans les deux cas de fonctions appelées depuis le côté application. Le rendu n'est pas automatique simplement parce que les données ont été fournies.

> La raison pour laquelle il ne s'agit pas de composants qui fonctionnent simplement par leur placement, comme les widgets ou les contrôles, est de laisser une marge de personnalisation en fonction des contraintes de rendu du côté de l'application hôte. Toutefois, cette démarche est conçue pour être réduite au minimum.

Par la suite, en nous concentrant sur cette invocation, nous ajouterons successivement les traitements nécessaires.

## Implémentation de la première version

Tout d'abord, la chaîne de caractères fixe `"Hello boxrig UI!"` est affichée dans une fenêtre de 80 caractères sur 25 lignes.

Dans cet exemple, la taille initiale de la fenêtre parente est déterminée à partir des dimensions des cellules du terminal, l’allocation parente est transmise au composant, et le nombre de lignes ainsi que le nombre de caractères résultants sont reflétés dans le terminal. Grâce à cet ordre, la fenêtre parente, le composant et le terminal utilisent le même gril.

Comme le boxrig UI prépare la police, il n'est pas nécessaire de charger soi-même les polices X11. `boxrig_x11_terminal_component_get_effective_metrics()` renvoie la largeur et la hauteur d'une cellule effectivement utilisées, et dans cet exemple, cela détermine la taille de la fenêtre parente correspondant à 80 caractères sur 25 lignes.

`boxrig_x11_terminal_component_allocate()` spécifie la position et la taille du composant à l'intérieur de la fenêtre parente. Ici, comme le composant est placé sur toute la surface du parent, l'origine est `0, 0`. `BOXRIG_UI_WINDOW_EMBEDDED` indique que la taille du composant doit suivre l'allocation du parent.

Dans cet exemple, la barre de défilement n'est pas affichée afin de simplifier le calcul de la taille initiale. Si la spécification de `scrollbar_presentation` est omise, une barre de défilement dédiée au composant est ajoutée par défaut.

`apply_grid_resize()` est le processus qui applique au terminal le nombre de lignes et le nombre de caractères déterminés par le composant. Il est nécessaire d'effectuer ce processus avant de commencer le rendu. Nous l'expliquerons en détail dans la section sur la modification de taille.

Veuillez enregistrer le code suivant sous le nom `hello_ui_term.c`.

<!-- ui-guide-source: hello_ui_term.c -->
```c
/* The guide uses the public boundary and no private boxrig headers. */
#include "boxrig/terminal.h"
#include "boxrig/x11.h"

#include <X11/Xlib.h>

#include <limits.h>
#include <locale.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

/* Display the number of rows and columns determined by the component in the terminal */
static int apply_grid_resize(
    boxrig_x11_terminal_component *component,
    boxrig_terminal *terminal)
{
    boxrig_ui_layout_action action;

    while (boxrig_x11_terminal_component_take_layout_action(component, &action)) {
        if (action.kind != BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
            return -1;
        }
        const bool succeeded = boxrig_terminal_resize(
            terminal, action.value.grid_resize.rows,
            action.value.grid_resize.columns) == BOXRIG_STATUS_OK;

        if (boxrig_x11_terminal_component_complete_grid_resize(
                component, action.revision, succeeded) != BOXRIG_UI_OK ||
            !succeeded) {
            return -1;
        }
    }
    return 0;
}

int main(void)
{
    static const uint8_t message[] = "Hello boxrig UI!";

    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config component_config =
        boxrig_x11_terminal_component_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    Display *display = NULL;
    Window window = None;
    Atom delete_window = None;
    Atom protocols = None;
    boxrig_font_effective_metrics metrics;
    unsigned int width;
    unsigned int height;
    size_t consumed = 0;
    bool running = true;
    int result = 1;

    /* Select the application locale before creating the XIM input adapter. */
    if (setlocale(LC_ALL, "") == NULL || XSetLocaleModifiers("") == NULL) {
        goto cleanup;
    }
    display = XOpenDisplay(NULL);
    if (display == NULL) {
        fprintf(stderr, "hello-ui-term: could not open X display\n");
        goto cleanup;
    }
    window = XCreateSimpleWindow(
        display, DefaultRootWindow(display), 0, 0, 1, 1, 0, 0, 0);
    if (window == None) {
        goto cleanup;
    }
    XSelectInput(display, window, FocusChangeMask);
    delete_window = XInternAtom(display, "WM_DELETE_WINDOW", False);
    protocols = XInternAtom(display, "WM_PROTOCOLS", False);
    if (delete_window == None || protocols == None ||
        XSetWMProtocols(display, window, &delete_window, 1) == 0) {
        goto cleanup;
    }
    XStoreName(display, window, "boxrig UI guide: step 1");

    /* The component owns its child, renderer, fonts, and input adapter. */
    config.rows = 25;
    config.columns = 80;
    component_config.scrollbar_presentation = BOXRIG_UI_COMPONENT_SCROLLBAR_NONE;
    /* This first example has no animation adapter yet. */
    component_config.view.blink.text_enabled = false;
    component_config.view.blink.cursor_enabled = false;
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &component_config, &component) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_get_effective_metrics(
            component, &metrics) != BOXRIG_FONT_CATALOG_OK ||
        metrics.cell_width == 0 || metrics.cell_height == 0 ||
        metrics.cell_width > UINT_MAX / config.columns ||
        metrics.cell_height > UINT_MAX / config.rows) {
        goto cleanup;
    }
    width = (unsigned int)config.columns * metrics.cell_width;
    height = (unsigned int)config.rows * metrics.cell_height;
    XResizeWindow(display, window, width, height);

    {
        const boxrig_ui_component_allocation allocation = {
            0, 0, width, height, BOXRIG_UI_WINDOW_EMBEDDED
        };
        boxrig_ui_layout_result layout;

        if (boxrig_x11_terminal_component_allocate(
                component, &allocation, &layout) != BOXRIG_UI_OK ||
            apply_grid_resize(component, terminal) == -1 ||
            boxrig_x11_terminal_component_set_visible(component, true) != BOXRIG_UI_OK ||
            boxrig_terminal_feed(
                terminal, message, sizeof(message) - 1, &consumed) != BOXRIG_STATUS_OK ||
            consumed != sizeof(message) - 1) {
            goto cleanup;
        }
    }
    XMapWindow(display, window);

    while (running) {
        boxrig_ui_component_frame_result frame;
        XEvent event;
        boxrig_ui_component_event_result handled;

        if (boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
            boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
            goto cleanup;
        }
        if (frame.additional_dispatch && XPending(display) == 0) {
            continue;
        }
        XNextEvent(display, &event);
        handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
        if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE ||
            handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED) {
            goto cleanup;
        }
        if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
            if (event.type == FocusIn && event.xfocus.window == window) {
                if (boxrig_x11_terminal_component_request_focus(component) != BOXRIG_UI_OK) {
                    goto cleanup;
                }
            } else if (event.type == ClientMessage &&
                       event.xclient.window == window &&
                       event.xclient.message_type == protocols &&
                       event.xclient.format == 32 &&
                       (Atom)event.xclient.data.l[0] == delete_window) {
                running = false;
            }
        }
    }
    result = 0;

cleanup:
    if (result != 0) {
        fprintf(stderr, "hello-ui-term: terminal operation failed\n");
    }
    /* Destroy borrowers before their model, terminal, parent, and Display. */
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    if (display != NULL) {
        if (window != None) {
            XDestroyWindow(display, window);
        }
        XCloseDisplay(display);
    }
    return result;
}
```

### Compiler et exécuter

Cet exemple utilise la bibliothèque de boxrig UI pour X11, la bibliothèque de boxrig UI commune aux plateformes, ainsi que la bibliothèque boxrig core. Les paquets de développement pour X11, ainsi que Pango, Cairo, Fontconfig, D-Bus et `pkg-config`, sont requis. Pour l'environnement de compilation de l'ensemble du dépôt, veuillez consulter [README](../../../README_fr.md).

Enregistrez le `Makefile` suivant dans le même répertoire que le code. Si vous souhaitez conserver le Makefile existant destiné à la version finale, enregistrez les deux fichiers dans un autre répertoire et spécifiez le chemin absolu du dépôt boxrig dans `BOXRIG_ROOT`.

<!-- ui-guide-source: Makefile -->
```make
CC ?= cc
BOXRIG_ROOT ?= ../../..
ROOT := $(abspath $(BOXRIG_ROOT))
PACKAGES := x11 xcomposite xrender xfixes 'pango >= 1.50' pangocairo pangoft2 fontconfig dbus-1

CPPFLAGS += -I$(ROOT)/include $(shell pkg-config --cflags $(PACKAGES))
CFLAGS ?= -O2 -g
CFLAGS += -std=c99 -Wall -Wextra -Wpedantic -Werror
LDLIBS += $(shell pkg-config --libs $(PACKAGES))
LIBBOXRIG := $(ROOT)/build/libboxrig-x11.a \
             $(ROOT)/build/libboxrig-ui.a \
             $(ROOT)/build/libboxrig.a

.PHONY: all clean libraries

all: hello_ui_term

libraries:
	$(MAKE) -C $(ROOT) build/libboxrig-x11.a build/libboxrig-ui.a build/libboxrig.a

$(LIBBOXRIG): libraries

hello_ui_term: hello_ui_term.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< $(LIBBOXRIG) $(LDLIBS) -o $@

editable_document: editable_document.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< $(ROOT)/build/libboxrig-ui.a $(ROOT)/build/libboxrig.a -o $@

clean:
	$(RM) hello_ui_term editable_document
```

Le compiler et le lancement sont effectués ci-dessous

```sh
make
./hello_ui_term
```

Si vous l'avez enregistré dans un autre répertoire, vous le compilez comme suit, par exemple

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

`Hello boxrig UI!` doit s'afficher dans la fenêtre. Si l'application se termine lors de l'opération de fermeture, c'est une réussite. L'application gère l'opération de fermeture de la fenêtre parente, tandis que boxrig UI gère l'événement Expose nécessaire au rendu des caractères.

### Ordre d'élimination des ressources

Dans le premier code, les composants, le modèle UI, le terminal, la fenêtre parente et la connexion X11 sont libérés dans cet ordre. En effet, les composants font référence au modèle UI, à la fenêtre parente et à la connexion X11, et le modèle UI fait référence au terminal.

Lors de la destruction d'un composant, ses fenêtres enfants et ses rendeurs sont également détruits. Il n'est pas nécessaire de détruire les fenêtres enfants de manière superposée depuis l'application. Étant donné que la fenêtre parente et la connexion X11 sont détenues par l'application, c'est l'application elle-même qui les détruit en dernier.

## Rendre les cellules de manière efficace

Le premier exemple appelle `boxrig_ui_model_synchronize()` et `boxrig_x11_terminal_component_frame()` au moment du rendu. Ces deux appels suffisent pour que boxrig UI mette à jour en priorité les cellules modifiées. Vous pouvez laisser à boxrig UI le soin de repérer les zones à redessiner et de dessiner les cellules une à une, deux opérations que vous deviez assurer dans le tutoriel de core.

De plus, le boxrig UI effectue également le rendu de la couleur des caractères, de la couleur d'arrière-plan, du curseur, des caractères multibyte, etc. Veuillez modifier `message` dans le premier code, par exemple comme suit

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

Lorsque vous le compilez et le lancez, les lignes sont séparées et un texte rouge en gras est affiché. `\033` représente ESC, et boxrig core interprète la séquence d'échappement qui suit. Comme boxrig UI effectue le rendu du résultat de l'interprétation, il n'est pas nécessaire d'ajouter du code pour les décorations du côté de l'application.

> Tant que vous utilisez boxrig UI, veuillez ne pas consommer les zones dirty de boxrig core côté application. `boxrig_ui_model_synchronize()` récupère les zones dirty et les transmet aux composants.

`boxrig_x11_terminal_component_frame()` n'effectue pas d'attente et exécute une seule opération de rendu. Si `frame.additional_dispatch` retourné est vrai, il reste des tâches à exécuter lors du traitement suivant. Par conséquent, le cadre est exécuté à nouveau sans attendre d'événements.

`frame.frame_pending` indique également des tâches en attente, mais cela inclut aussi les cas où l'on attend la fin d'un changement de taille ou des événements X11. Si l'on se base uniquement sur cette valeur et que l'on répète la boucle, on continuera d'exécuter le traitement dans des situations où l'on devrait attendre. Dans le premier code, `additional_dispatch` est utilisé pour déterminer si une réexécution est nécessaire.

## Saisie des données d'interaction

Dans le guide destiné au core, l'entrée clavier X11 était convertie en événements clavier de boxrig core, puis envoyée à l'aide de `boxrig_terminal_send_key()` et autres. Avec boxrig UI, cette conversion est effectuée simplement en transmettant les événements X11 aux composants.

Le premier code inclut déjà le traitement suivant

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

Les composants gèrent les événements liés à la saisie de clés, aux manipulations de la souris, au déplacement du focus, à l'IME, ainsi qu'à la sélection et au rendu. La valeur de retour permet de déterminer si le composant a traité cet événement

| Valeur de retour | Signification |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | Le composant a traité |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | Il s'agit d'un événement lié à autre chose qu'un composant, comme la fenêtre parente. Il est traité côté application. |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | L'espace libre pour conserver les données de sortie est insuffisant. L'événement est conservé et une nouvelle tentative est effectuée une fois de l'espace libre disponible. |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | Échec du traitement |

Veuillez transmettre tous les événements à tous les composants, sans restreindre la fenêtre cible du côté de l’application. En effet, la communication de l’IME utilise également des événements ciblant d’autres fenêtres que la sous-fenêtre d’entrée. Les opérations de fermeture de la fenêtre parente, etc., sont retournées comme `UNRELATED`, de sorte qu’elles peuvent être traitées ultérieurement.

Le premier code transfère le focus au composant via `boxrig_x11_terminal_component_request_focus()` lorsque le focus passe au parent. Ainsi, la fenêtre enfant peut recevoir les saisies de clavier. Le fait de configurer la locale avant la création du composant constitue également une préparation pour l'IME.

Toutefois, à ce stade, il n'y a pas de processus enfant. Les saisies de clavier deviennent des données de sortie, mais comme ces données ne sont pas injectées comme contenu d'affichage, les caractères saisis ne s'affichent pas dans la fenêtre. Au chapitre suivant, nous vérifierons les données de sortie générées.

Dans le premier code, `BLOCKED` est également utilisé comme condition de terminaison. Dans la section de connexion au processus enfant, je modifierai cela pour réessayer le même événement sans terminer.

## Envoi des données de sortie

boxrig UI transmet les saisies de clavier à boxrig core, mais ne détermine pas la destination des données de sortie générées. Les données de sortie doivent être récupérées côté application et transmises à un processus enfant, etc. La réponse aux requêtes provenant du terminal est également incluse dans ces mêmes données de sortie.

Comme il n'y a pas encore de processus enfant, nous écrivons ici vers la sortie standard de l'application pour vérifier. Veuillez ajouter la fonction suivante avant `main()`

```c
static int send_output(boxrig_terminal *terminal)
{
    const uint8_t *bytes;
    size_t length;

    while ((length = boxrig_terminal_output_peek(terminal, &bytes)) != 0) {
        const size_t written = fwrite(bytes, 1, length, stdout);

        if (written != 0 &&
            boxrig_terminal_output_consume(terminal, written) != BOXRIG_STATUS_OK) {
            return -1;
        }
        if (written != length) {
            return -1;
        }
    }
    return fflush(stdout) == 0 ? 0 : -1;
}
```

Avant `boxrig_ui_model_synchronize()` du cycle d'événements, ajoutez ce qui suit

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

Compilez et lancez, puis saisissez des caractères alphanumériques dans la fenêtre de boxrig UI. Si ces caractères alphanumériques sont affichés dans le terminal depuis lequel vous avez lancé l'exécution, c'est une réussite. Pour afficher les caractères saisis dans la fenêtre de boxrig UI, insérez les caractères renvoyés par le processus enfant en tant que données reçues.

La chaîne de bytes obtenue avec `boxrig_terminal_output_peek()` est gérée par le terminal. Consommez-la avec `boxrig_terminal_output_consume()` pour un nombre de bytes égal au nombre de bytes ayant pu être transmis. Ce code de vérification peut attendre l'écriture dans la sortie standard. Dans les chapitres suivants, il sera remplacé par une communication PTY sans attente.

## Traitement des éléments hôtes

Le rendu des caractères et du curseur est géré par boxrig UI, mais la modification du titre de la fenêtre et les éléments hôtes tels que la sonnerie doivent être traités côté application. Ici, comme dans le guide destiné au core, seule la sonnerie est traitée, et les autres éléments hôtes sont ignorés.

Dans boxrig UI, il est possible de générer une seule fenêtre permettant d'obtenir des éléments hôtes pour un modèle UI. Tout d'abord, ajoutez ce qui suit à la déclaration des variables dans `main()`

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

Après avoir réussi à générer le terminal et les composants, avant la configuration initiale, veuillez ajouter ce qui suit

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

Ensuite, ajoutez les fonctions suivantes avant `main()`

```c
static int process_host_items(
    Display *display,
    boxrig_ui_host_item_consumer *consumer)
{
    boxrig_host_item item;

    while (boxrig_ui_host_item_consumer_peek(consumer, &item)) {
        const uint64_t request_id = item.request_id;

        /* Handle bells and ignore unsupported host operations. */
        if (item.type == BOXRIG_HOST_ITEM_BELL) {
            (void)XBell(display, 0);
        }
        if (boxrig_ui_host_item_consumer_consume(consumer) != BOXRIG_UI_OK ||
            (request_id != 0 &&
             boxrig_ui_host_item_consumer_complete(
                 consumer, request_id, BOXRIG_HOST_REQUEST_UNAVAILABLE,
                 NULL, 0) != BOXRIG_UI_OK)) {
            return -1;
        }
    }
    return 0;
}
```

Avant `send_output()` de la boucle d'événements, veuillez ajouter ce qui suit

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

Dans le traitement de sortie, ajoutez également ce qui suit avant de détruire le modèle UI

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

Pour vérifier, ajoutez `\a` à la fin de la chaîne de caractères fixe

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

Lorsque vous le compilez et le lancez, en plus de l'affichage, une sonnerie est requise. Le fait que la sonnerie retentisse ou non dépend des paramètres de l'environnement X11. Pour les paramètres et le fonctionnement, veuillez consulter [Explication de la fonction de sonnerie de Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html).

Il consomme également les éléments hôtes non pris en charge, et pour les requêtes nécessitant une réponse, il notifie l'achèvement par « indisponible ». En effet, si l'on laisse dans la file d'attente des éléments qui ne sont pas traités, on finira par ne plus pouvoir insérer les données reçues.

## Contrôle de la taille du terminal et du curseur

boxrig core conserve le nombre de lignes et le nombre de caractères du terminal. La position et la forme du curseur sont également interprétées par boxrig core et rendues par boxrig UI. Il n'est donc pas nécessaire que l'application récupère les coordonnées du curseur pour le dessiner.

Par exemple, si vous modifiez la chaîne de caractères fixe comme indiqué ci-dessous, le curseur s'affichera à l'position suivante de la chaîne de caractères

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

Dans le premier exemple, le clignotement est désactivé. Ici, l'adaptateur poll standard est connecté, et le clignotement du curseur ainsi que l'animation d'image sont activés. Le runtime partagé gère l'horloge et les échéances, et ne demande des frames que lorsqu'il est temps de modifier l'affichage. Ce dont l'application a besoin, ce sont du traitement normal des événements et du traitement des frames.

Tout d'abord, ajoutez ce qui suit au début du fichier, avant tous les `#include`.

```c
#define _POSIX_C_SOURCE 200809L
```

De plus, veuillez ajouter les en-têtes suivants.

```c
#include <errno.h>
#include <poll.h>
```

Tout d'abord, ajoutez adapter à la déclaration des variables de `main()`.

```c
boxrig_ui_animation_poll *animations = NULL;
```

Avant de créer le composant, remplacez les deux lignes qui ont désactivé le clignotement dans le premier exemple par le traitement suivant.

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

Dans `cleanup`, veuillez libérer l'adapter immédiatement après la destruction du component.

```c
boxrig_ui_animation_poll_destroy(animations);
```

Toute la boucle d'événements est remplacée par ce qui suit. Cela inclut également le traitement des éléments hôtes et des données de sortie, ajoutés au chapitre précédent.

```c
while (running) {
    boxrig_ui_component_frame_result frame;
    XEvent event;
    boxrig_ui_component_event_result handled;
    struct pollfd descriptor = { ConnectionNumber(display), POLLIN, 0 };
    int timeout;

    if (boxrig_ui_animation_poll_dispatch(animations) != BOXRIG_UI_OK ||
        process_host_items(display, consumer) == -1 ||
        send_output(terminal) == -1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    timeout = frame.additional_dispatch || XPending(display) > 0 ? 0 : -1;
    if (boxrig_ui_animation_poll_prepare_wait(animations, timeout, &timeout) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    XFlush(display);
    if (poll(&descriptor, 1, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        goto cleanup;
    }
    if ((descriptor.revents & (POLLERR | POLLHUP | POLLNVAL)) != 0) {
        goto cleanup;
    }
    if (XPending(display) == 0) {
        continue;
    }
    XNextEvent(display, &event);
    handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
    if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE ||
        handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED) {
        goto cleanup;
    }
    if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
        if (event.type == FocusIn && event.xfocus.window == window) {
            if (boxrig_x11_terminal_component_request_focus(component) != BOXRIG_UI_OK) {
                goto cleanup;
            }
        } else if (event.type == ClientMessage &&
                   event.xclient.window == window &&
                   event.xclient.message_type == protocols &&
                   event.xclient.format == 32 &&
                   (Atom)event.xclient.data.l[0] == delete_window) {
            running = false;
        }
    }
}
```

Le rôle de `boxrig_ui_animation_poll_dispatch()` est de mettre à jour les affichages arrivés à échéance et de demander les frames nécessaires. Le rendu s'effectue avec le `frame()` habituel. L'heure de début des animations d'images nouvellement reçues ainsi que du rendu synchrone est également déterminée par le runtime lors de la synchronisation du modèle.

`boxrig_ui_animation_poll_prepare_wait()` reflète l'échéance du runtime dans l'attente normale. En l'absence de cible, l'attente est illimitée. L'utilisateur n'a pas besoin de calculer la période ni l'heure du prochain clignotement. Comme mettre à jour manuellement l'horloge du même terminal entraîne un état `BUSY`, cette exemple n'appelle pas l'API de mise à jour de l'heure.

Comme indiqué dans [Explication de la file d'événements Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management), les événements sont également conservés en interne par Xlib. Si l'on n'attend que le descripteur de fichier de la connexion, on risque de ne pas traiter des événements déjà reçus. C'est pourquoi `XPending()` est également vérifié avant l'attente. De plus, conformément à [Explication de poll](https://man7.org/linux/man-pages/man2/poll.2.html), l'adapter est également dispatché dans la boucle suivante en cas de délai d'attente expiré.

Après avoir compilé et lancé, et une fois que la fenêtre a reçu le focus, le clignotement du curseur se poursuit sans qu'aucune autre opération ne soit effectuée.

## Adapter à la modification de la taille de la fenêtre

Ensuite, la taille des composants et du terminal est modifiée en fonction du redimensionnement de la fenêtre parente. boxrig UI calcule le nombre de lignes et le nombre de caractères à partir du nombre de pixels et de la police réelle. Il n'est pas nécessaire de procéder à une division côté application en utilisant la taille d'une cellule.

Le changement de taille est traité dans l'ordre suivant

1. Récupérer la largeur et la hauteur réellement allouées depuis `ConfigureNotify` de la fenêtre parente.
2. Transmettre sa largeur et sa hauteur à `boxrig_x11_terminal_component_allocate()`.
3. Dans `boxrig_x11_terminal_component_take_layout_action()`, on récupère les modifications du nombre de lignes et du nombre de caractères.
4. Modifier le nombre de lignes et de caractères du terminal, puis informer le composant que les modifications de la même révision sont terminées.
5. Synchronise le modèle UI et exécute les frames.

La simple notification d'attribution ne modifie pas le nombre de lignes ni le nombre de caractères du terminal. Lorsqu'un processus enfant est connecté, il est nécessaire de modifier simultanément la taille de la destination de communication. Par conséquent, l'application est chargée d'appliquer la modification.

### Transmettre la taille du parent au composant

Dans le premier code, la configuration initiale est spécifiée à l'intérieur de `main()`. Comme ce même traitement est également utilisé pour le changement de taille, veuillez ajouter la fonction suivante avant `main()`

```c
static int allocate_component(
    boxrig_x11_terminal_component *component,
    unsigned int width,
    unsigned int height)
{
    const boxrig_ui_component_allocation allocation = {
        0, 0, width, height, BOXRIG_UI_WINDOW_EMBEDDED
    };
    boxrig_ui_layout_result layout;

    return boxrig_x11_terminal_component_allocate(
        component, &allocation, &layout) == BOXRIG_UI_OK ? 0 : -1;
}
```

La largeur inclut également la barre de défilement du composant. Même lorsque vous activez la barre de défilement, veuillez ne pas soustraire cette largeur côté application, et transmettre directement la largeur du conteneur parent.

Ajoutez `StructureNotifyMask` au traitement de sélection des événements de la fenêtre parente

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### Appliquer les modifications du nombre de lignes et du nombre de caractères

Remplacez `apply_grid_resize()` du premier code par la fonction `process_layout()` suivante

```c
static int process_layout(
    boxrig_x11_terminal_component *component,
    boxrig_terminal *terminal,
    unsigned int width,
    unsigned int height)
{
    boxrig_ui_layout_action action;

    while (boxrig_x11_terminal_component_take_layout_action(component, &action)) {
        if (action.kind == BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
            const bool succeeded = boxrig_terminal_resize(
                terminal, action.value.grid_resize.rows,
                action.value.grid_resize.columns) == BOXRIG_STATUS_OK;

            if (boxrig_x11_terminal_component_complete_grid_resize(
                    component, action.revision, succeeded) != BOXRIG_UI_OK ||
                !succeeded) {
                return -1;
            }
        } else {
            bool applied;
            boxrig_ui_layout_result layout;

            /* This host keeps its parent allocation for content-size requests. */
            if (boxrig_x11_terminal_component_complete_size_command(
                    component, action.revision, BOXRIG_UI_SIZE_REJECTED,
                    (boxrig_ui_fixed)width * BOXRIG_UI_FIXED_ONE,
                    (boxrig_ui_fixed)height * BOXRIG_UI_FIXED_ONE,
                    &applied, &layout) != BOXRIG_UI_OK) {
                return -1;
            }
        }
    }
    return 0;
}
```

`GRID_RESIZE` contient le nombre de lignes et de colonnes nouveaux, ainsi que la révision permettant d'identifier ce changement. Comme `take_layout_action()` ne récupère qu'une seule modification à la fois, veuillez finaliser le résultat de l'application en utilisant `action.revision` récupéré.

`CONTENT_SIZE` est une demande visant à modifier également la taille du conteneur parent, par exemple lors d'un changement de police. Dans cette application simplifiée, la politique retenue est de conserver l'allocation du conteneur parent, et le rejet est effectué avec la largeur et la hauteur actuelles. Les coordonnées de la fonction de finition étant en virgule fixe 26,6, on multiplie le nombre de pixels par `BOXRIG_UI_FIXED_ONE` avant du transmettre. Ce guide n'ajoute pas de modification de police par manipulation.

### Modifier la configuration initiale et la boucle d'événements

On remplace le bloc de configuration initiale présent dans `main()` par ce qui suit

```c
if (allocate_component(component, width, height) == -1 ||
    process_layout(component, terminal, width, height) == -1 ||
    boxrig_x11_terminal_component_set_visible(component, true) != BOXRIG_UI_OK ||
    boxrig_terminal_feed(
        terminal, message, sizeof(message) - 1, &consumed) != BOXRIG_STATUS_OK ||
    consumed != sizeof(message) - 1) {
    goto cleanup;
}
```

Ensuite, dans la partie traitant `UNRELATED` du cycle des événements, nous ajoutons une modification de taille avant la condition `FocusIn`

```c
if (event.type == ConfigureNotify &&
    event.xconfigure.window == window &&
    event.xconfigure.width > 0 && event.xconfigure.height > 0) {
    width = (unsigned int)event.xconfigure.width;
    height = (unsigned int)event.xconfigure.height;
    if (allocate_component(component, width, height) == -1) {
        goto cleanup;
    }
} else if (event.type == FocusIn && event.xfocus.window == window) {
    /* Keep the existing focus handling here. */
}
```

Après avoir traité l'événement, ajoutez ce qui suit à la fin de la boucle

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

Comme une nouvelle demande de taille peut être finalisée lors de l'exécution d'un cadre, veuillez également ajouter la même invocation immédiatement après le succès de `boxrig_x11_terminal_component_frame()`.

Après compilation et lancement, lorsque vous agrandissez la fenêtre, la zone d'affichage du terminal s'agrandit également. Au chapitre suivant, vous connecterez un processus enfant et ferez en sorte que le nombre de lignes et le nombre de caractères de celui-ci suivent également ce même changement.

## Se connecter à un processus enfant

Le code présent jusqu'à présent insère une chaîne de caractères fixe en tant que données reçues, et écrit les données de sortie générées à partir des saisies de clavier vers la sortie standard. Nous remplaçons cela par une communication avec un processus enfant utilisant un PTY. Un PTY est une destination d'entrée/sortie pouvant être traitée comme un terminal par un processus enfant.

Les composants boxrig UI ne génèrent pas de processus enfant ni de PTY. C'est du côté de l'application que la bibliothèque POSIX de boxrig et la bibliothèque de session sont connectées. La session insère les données reçues dans boxrig core et envoie les données de sortie vers le PTY. C'est également la session qui gère le maintien des données qui n'ont pu être traitées qu'en partie.

### Générer un PTY et une session

Veuillez ajouter l'en-tête suivant

```c
#include "boxrig/posix.h"
#include <signal.h>
```

Ajoutez ce qui suit à la déclaration des variables de `main()`

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

Avant la configuration initiale, ajoutez les traitements suivants

```c
{
    char *child_arguments[] = { "/bin/sh", "-i", NULL };

    if (boxrig_posix_pty_spawn(
            child_arguments, "xterm", config.rows, config.columns, &pty) == -1 ||
        boxrig_posix_pty_session_create(
            terminal, pty, &session_config, &session) != BOXRIG_SESSION_OK) {
        goto cleanup;
    }
}
```

`boxrig_posix_pty_spawn()` lance un processus enfant connecté à un PTY. Le deuxième argument, `"xterm"`, est le type de terminal qui est défini dans la variable d'environnement `TERM` du processus enfant. `TERM` n'est pas une variable indiquant le nombre de lignes ou de caractères, mais spécifie des prérequis tels que les séquences d'échappement utilisées par le processus enfant.

Ici, nous supprimons les déclarations de variables `message` et `consumed` de chaînes de caractères fixes, ainsi que `boxrig_terminal_feed()` dans la configuration initiale et la vérification de la consommation. Nous supprimons également `send_output()` et ses appels. Comme la réception et l'envoi sont confiés à la session, vous ne devez pas consommer vous-même les mêmes données de sortie.

### Notifier la taille du terminal au processus enfant

Dans `process_layout()` du chapitre précédent, seules le nombre de lignes et le nombre de caractères de boxrig core sont modifiés. Afin d'informer le processus enfant de la même taille, le deuxième argument est changé de `boxrig_terminal *terminal` à `boxrig_session *session`, et l'application de `GRID_RESIZE` est remplacée par ce qui suit

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

Le traitement de notification de fin sera conservé tel quel. Modifiez également, dans tous les endroits où `process_layout()` est appelé, le deuxième argument de `terminal` en `session`.

`boxrig_session_resize()` modifie à la fois le PTY et le terminal. L'implémentation du PTY pour POSIX utilise `TIOCSWINSZ`. Sous Linux, le changement de taille est notifié au groupe de processus en premier plan sous la forme d'un `SIGWINCH`. vim lancé depuis un shell, entre autres, peut ainsi obtenir la nouvelle taille. Pour plus de détails, veuillez consulter [l'explication sur la modification de la taille du TTY](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).

### Avancer le traitement des communications et des événements dans la même boucle

Dans la boucle d'événements, il est nécessaire d'attendre à la fois la connexion X11 et le PTY. Le résultat de l'attente est transmis à la session dans la correspondance suivante

| Intérêt de la session | Condition d'attente avec poll | État de préparation transmis à la session |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | Réessayer les données reçues conservées | Effectuer un dispatch même en l'absence d'état prêt |

L'ordre des boucles est également modifié comme suit

1. Mettre à jour l'heure actuelle, puis poursuivre la réception et l'envoi via `boxrig_session_dispatch()`.
2. Traite l'élément hôte.
3. Transmet les événements X11 aux composants et traite également les événements de la fenêtre parente.
4. Appliquer les modifications du nombre de lignes et du nombre de caractères à la session.
5. Synchronise le modèle UI et exécute l'frame. Une demande de taille est également vérifiée immédiatement après.
6. Vérifie les conditions de communication et les délais d'animation suivants, puis attend la connexion X11 et le PTY.

Lorsque `boxrig_session_dispatch()` ne peut pas faire avancer l'insertion des données reçues, il crée de l'espace en consommant des éléments hôtes ou en envoyant des sorties, puis réessaie les données conservées. Si l'on se contente de vérifier `INTEREST_DISPATCH` et de mettre le temps d'attente à 0, le cycle peut se poursuivre même lorsque l'espace n'est pas disponible. Dans la version finale, il vérifie également si le dispatch précédent est bloqué, s'il a consommé des éléments hôtes, ou si l'envoi a progressé.

Les événements X11 devenus `BLOCKED` ne doivent pas non plus être jetés après les avoir extraits. Dans la version finale, ils sont stockés dans `blocked_event`, et avant d'extraire un nouvel événement, le même événement est réessayé

```c
if (blocked) {
    event = blocked_event;
} else {
    XNextEvent(display, &event);
}
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE) {
    goto cleanup;
}
blocked = handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED;
if (blocked) {
    blocked_event = event;
} else if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
    /* Handle parent allocation, focus, and window close here. */
}
```

Lorsque les événements enregistrés s’accumulent, même s’il existe des événements ultérieurs dans Xlib, la boucle n’est pas immédiatement réitérée pour cette seule raison. L’envoi vers le PTY et l’avancement du cadre sont effectués, et l’on attend que soient réunies les conditions permettant une nouvelle tentative. Pendant cette période, les notifications de disponibilité de lecture de la connexion X11 sont également exclues de l’ensemble des éléments en attente, afin d’éviter un redémarrage dû à des événements qui ne peuvent pas encore être extraits. Comme les entrées peuvent aussi être conservées au sein du composant, tant que `frame.input_blocked` est true et que l’envoi n’est pas avancé, une réexécution immédiate via `additional_dispatch` est également empêchée, et l’on attend que le PTY devienne écrivable.
De plus, en traitant les événements X11 un par un au sein d'une seule boucle, le traitement retourne à la communication et au rendu tant que les événements se succèdent.

Tout d'abord, ajoutez à la déclaration des variables de `main()` des variables qui conservent l'événement à réessayer et l'état de préparation de la communication

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

Ensuite, veuillez remplacer l'ensemble de la boucle d'événements par ce qui suit. Cela inclut également le traitement des modifications de taille, du déplacement du focus et des opérations de fermeture.

```c
while (running) {
    boxrig_session_dispatch_result dispatched;
    boxrig_ui_component_frame_result frame;
    boxrig_host_item item;
    bool had_host_items;
    uint32_t interests;
    bool retry_session;
    bool waiting_for_output;
    int timeout;
    struct pollfd descriptors[2] = {
        { ConnectionNumber(display), POLLIN, 0 },
        { boxrig_posix_pty_descriptor(pty), 0, 0 }
    };

    if (boxrig_ui_animation_poll_dispatch(animations) != BOXRIG_UI_OK ||
        boxrig_session_dispatch(session, ready, &dispatched) != BOXRIG_SESSION_OK) {
        goto cleanup;
    }
    ready = BOXRIG_SESSION_READY_NONE;
    had_host_items = boxrig_ui_host_item_consumer_peek(consumer, &item);
    if (process_host_items(display, consumer) == -1) {
        goto cleanup;
    }

    /* Handle at most one native event before servicing the PTY and frame. */
    if (blocked || XPending(display) > 0) {
        XEvent event;
        boxrig_ui_component_event_result handled;

        if (blocked) {
            event = blocked_event;
        } else {
            XNextEvent(display, &event);
        }
        handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
        if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE) {
            goto cleanup;
        }
        blocked = handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED;
        if (blocked) {
            blocked_event = event;
        } else if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
            if (event.type == ConfigureNotify &&
                event.xconfigure.window == window &&
                event.xconfigure.width > 0 && event.xconfigure.height > 0) {
                width = (unsigned int)event.xconfigure.width;
                height = (unsigned int)event.xconfigure.height;
                if (allocate_component(component, width, height) == -1) {
                    goto cleanup;
                }
            } else if (event.type == FocusIn && event.xfocus.window == window) {
                if (boxrig_x11_terminal_component_request_focus(component) !=
                    BOXRIG_UI_OK) {
                    goto cleanup;
                }
            } else if (event.type == ClientMessage &&
                       event.xclient.window == window &&
                       event.xclient.message_type == protocols &&
                       event.xclient.format == 32 &&
                       (Atom)event.xclient.data.l[0] == delete_window) {
                running = false;
            }
        }
    }
    if (!running) {
        break;
    }
    if (process_layout(component, session, width, height) == -1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK ||
        process_layout(component, session, width, height) == -1) {
        goto cleanup;
    }
    if (dispatched.peer_closed) {
        break;
    }

    interests = boxrig_session_interests(session);
    /* Later native events cannot advance a retained blocked event. */
    descriptors[0].events = blocked ? 0 : POLLIN;
    if ((interests & BOXRIG_SESSION_INTEREST_READ) != 0) {
        descriptors[1].events |= POLLIN;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) != 0) {
        descriptors[1].events |= POLLOUT;
    }
    retry_session = (interests & BOXRIG_SESSION_INTEREST_DISPATCH) != 0 &&
        (!dispatched.core_blocked || had_host_items ||
         dispatched.transport_bytes_written != 0);
    waiting_for_output = frame.input_blocked &&
        (interests & BOXRIG_SESSION_INTEREST_WRITE) != 0 &&
        dispatched.transport_bytes_written == 0;
    timeout = (frame.additional_dispatch && !waiting_for_output) || retry_session ||
        (blocked && dispatched.transport_bytes_written != 0) ||
        (!blocked && XPending(display) > 0) ? 0 : -1;
    if (boxrig_ui_animation_poll_prepare_wait(animations, timeout, &timeout) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    XFlush(display);
    /* poll with timeout zero still collects PTY readiness during UI work. */
    if (poll(descriptors, 2, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        perror("simple-ui-term: poll");
        goto cleanup;
    }
    if ((descriptors[0].revents & (POLLERR | POLLHUP | POLLNVAL)) != 0 ||
        (descriptors[1].revents & POLLNVAL) != 0) {
        goto cleanup;
    }
    /* Drain unread bytes on hangup before accepting transport EOF. */
    if ((descriptors[1].revents & (POLLIN | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_READ;
    }
    if ((descriptors[1].revents & (POLLOUT | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_WRITE;
    }
}

```

Même lorsque la rupture du PTY est signalée, les données reçues restantes sont lues avant que la session ne soit déclarée terminée. Lorsque `dispatched.peer_closed` devient vrai, l'application se termine également.

### Ajouter le traitement de sortie

Dans le traitement de terminaison, l'acceptation des événements du composant est arrêtée avant que celui-ci ne soit supprimé. Après suppression de la session, le processus enfant est terminé puis récupéré. Veuillez modifier ce qui suit entre le traitement de suppression du composant et le traitement de suppression du modèle UI

```c
if (component != NULL) {
    (void)boxrig_x11_terminal_component_quiesce(component);
}
boxrig_x11_terminal_component_destroy(component);
boxrig_ui_animation_poll_destroy(animations);
boxrig_session_destroy(session);
boxrig_ui_host_item_consumer_destroy(consumer);
if (pty != NULL) {
    int child_status;

    /* This minimal host forcibly stops its direct child on window close. */
    (void)kill(boxrig_posix_pty_child(pty), SIGKILL);
    if (boxrig_posix_pty_wait(pty, &child_status) == -1) {
        result = 1;
    }
    boxrig_posix_pty_destroy(pty);
}
```

La session fait référence au terminal et au PTY, c'est pourquoi elle est supprimée avant l'un ou l'autre. Comme la simple suppression du PTY ne permet pas de récupérer le processus enfant, `boxrig_posix_pty_wait()` est également appelée. Dans cette application simplifiée, la politique adoptée est d'arrêter de force le processus enfant direct à la fin.

### Compiler et vérifier le fonctionnement

Nous modifierons la liste des bibliothèques du Makefile comme suit

```make
LIBBOXRIG := $(ROOT)/build/libboxrig-x11.a \
             $(ROOT)/build/libboxrig-posix.a \
             $(ROOT)/build/libboxrig-session.a \
             $(ROOT)/build/libboxrig-ui.a \
             $(ROOT)/build/libboxrig.a
LDLIBS += -lutil

libraries:
	$(MAKE) -C $(ROOT) build/libboxrig-x11.a build/libboxrig-posix.a build/libboxrig-session.a build/libboxrig-ui.a build/libboxrig.a
```

Il s'agit d'une spécification visant à remplacer les `LIBBOXRIG` et `libraries` existants. En ajoutant `-lutil` aux `LDLIBS` existants, il est possible de compiler même si les noms des sources et des exécutables restent inchangés.

Lorsque vous le compilez et le lancez, le prompt de la shell s'affiche à la place de la chaîne de caractères fixe. Si vous saisissez `echo hello` ou similaire et que le résultat s'affiche dans la fenêtre de boxrig UI, c'est une réussite.

Ensuite, lorsque vous exécutez `stty size`, le nombre de lignes et le nombre de caractères par ligne sont affichés. Dans l'état initial, ils sont `25 80`. Modifiez la taille de la fenêtre, puis exécutez à nouveau la commande pour vous assurer que les valeurs changent. Lorsque vous lancez vim ou un autre éditeur, la même notification de modification de taille est utilisée.

## Choisir l'affichage de l'IME et des suggestions pour GTK et Wayland

`ime_policy` dans les paramètres de génération des widgets GTK 3/4 se sélectionne parmi la valeur par défaut `BOXRIG_GTK_IME_AUTO`, `BOXRIG_GTK_IME_GTK` pour GTK habituel, et `BOXRIG_GTK_IME_IBUS` pour IBus direct. AUTO vérifie le backend GDK réel, la version GTK, les fonctionnalités d'entrée Wayland et le module explicité. Sur GTK 4 à partir de 4.23.4, il privilégie l'entrée Wayland standard correspondant aux attributs de morphème, et dans les environnements anciens ou sur X11, il se connecte directement à l'IBus configuré.

Le mode d'affichage des candidats est spécifié par `candidate_policy` dans les paramètres de génération. La valeur par défaut `BOXRIG_UI_CANDIDATE_AUTO` utilise l'affichage des candidats dans le terminal via IBus directement, et l'affichage des candidats du système d'exploitation via le chemin standard. `BOXRIG_UI_CANDIDATE_SYSTEM` exige l'affichage du système d'exploitation, et `BOXRIG_UI_CANDIDATE_CLIENT` exige l'affichage dans le terminal. CLIENT sélectionne les IBus disponibles pour la sélection automatique, mais n'écrase pas les chemins GTK ou les modules explicitement indiqués. L'AUTO pour GTK 4/X11 avec SYSTEM spécifié utilise généralement l'entrée GTK.

Avec `boxrig_gtk3_terminal_widget_get_ime_state()` ou `boxrig_gtk4_terminal_widget_get_ime_state()`, il est possible de vérifier le chemin d'entrée, le motif de sélection, le propriétaire de l'affichage des suggestions ainsi que la raison pour laquelle elles ne sont pas disponibles. La version publique se trouve dans [l'en-tête d'entrée commun à GTK](../../../include/boxrig/gtk/input.h). En cas d'échec de la connexion à IBus, on revient à l'entrée normale et l'indication que l'affichage des suggestions est disponible n'est pas signalée.

Dans Wayland natif, on spécifie `input_method` et `candidate_policy` de `boxrig_wayland_context_config`. La méthode d'entrée par défaut de la bibliothèque est `BOXRIG_WAYLAND_IME_WAYLAND`. Si vous avez besoin du même choix automatique que dans l'exemple fourni, spécifiez `BOXRIG_WAYLAND_IME_AUTO`. Les valeurs de configuration des candidats sont communes à GTK. Le chemin effectif peut être vérifié via le diagnostic du contexte, et l'état des candidats via `boxrig_wayland_terminal_component_get_diagnostic()`.

Les suggestions dans le terminal sont fournies à la fois par Cairo et OpenGL, et elles sont disposées en fonction du curseur et de la zone d'affichage du terminal. La plage contenant la suggestion sélectionnée est affichée. S'il existe des lignes qui ne peuvent pas être entièrement affichées, la direction est indiquée. Les opérations utilisent la saisie au clavier de l'IME, et les clics ou les mouvements de la molette sur les suggestions ne sont pas transmis au terminal sous-jacent. Lors de la perte du focus, les suggestions sont supprimées. La suppression de l'affichage des suggestions, ainsi que la politique de confirmation ou d'annulation du texte en cours de composition, relèvent d'une autre configuration.

Les candidats et les textes en cours de composition ne sont pas inclus dans le corps du screen ou du PTY du terminal. Dans un terminal normal, seuls les caractères confirmés sont transmis au PTY. Si l'application possède elle-même un document éditable, le propriétaire du document est connecté via l'API de la section suivante.

## Transmettre le document d'édition de l'application à l'IME

Sur un terminal normal, un processus enfant tel qu'un shell modifie l'entrée. Les caractères confirmés par l'IME sont envoyés au PTY, et le document modifié n'est pas déduit à partir de l'écran déjà affiché. Lorsque l'application elle-même gère le texte et le curseur, vous pouvez utiliser l'API de document modifié de view.

Enregistrez l'exemple suivant sous le nom `editable_document.c`. Il s'agit d'un exemple visant à tester la publication du texte principal, le remplacement synchronisé et le rejet par le propriétaire, sans ouvrir l'écran. Lorsque vous l'intégrez dans un widget recevant des saisies d'IME, vous utilisez également le même propriétaire du document.

<!-- ui-guide-source: editable_document.c -->
```c
/* The application owns the body; boxrig owns a copied context. */
#include "boxrig/ui.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct document_state {
    char text[64];
    uint64_t revision;
    uint64_t cursor;
    bool accept;
} document_state;

static boxrig_ui_status apply_document_edit(
    const boxrig_ui_editable_replacement_request *request,
    const boxrig_ui_editable_document_snapshot *proposed, void *context)
{
    document_state *owner = context;
    if (request->document_identity != 1 ||
        request->base_document_revision != owner->revision)
        return BOXRIG_UI_STALE;
    if (!owner->accept) return BOXRIG_UI_UNAVAILABLE;

    size_t length = strlen(owner->text);
    if (request->range.offset > length ||
        request->range.length > length - (size_t)request->range.offset)
        return BOXRIG_UI_STALE;
    size_t retained = length - request->range.length;
    if (request->replacement_length >= sizeof(owner->text) - retained)
        return BOXRIG_UI_LIMIT_EXCEEDED;

    /* All checks precede mutation. No I/O, endpoint mutation or event loop
     * is permitted inside the synchronous owner callback. */
    size_t first = (size_t)request->range.offset;
    memmove(owner->text + first + request->replacement_length,
        owner->text + first + request->range.length,
        length - first - request->range.length + 1);
    if (request->replacement_length != 0)
        memcpy(owner->text + first, request->replacement,
            request->replacement_length);
    owner->revision = proposed->document_revision;
    owner->cursor = proposed->cursor;
    return BOXRIG_UI_OK;
}

int main(int argc, char **argv)
{
    if (argc > 2 || (argc == 2 && strcmp(argv[1], "--reject") != 0))
        return EXIT_FAILURE;
    document_state owner = {"前かな後", 1, 9, argc == 1};
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_ui_view *view = NULL;
    boxrig_terminal_config terminal_config = boxrig_terminal_config_default();
    boxrig_ui_view_config view_config = boxrig_ui_view_config_default();
    int result = EXIT_FAILURE;
    if (boxrig_terminal_create(&terminal_config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_ui_view_create(model, &view_config, &view) != BOXRIG_UI_OK)
        goto cleanup;

    boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(view);
    boxrig_ui_editable_context_input input = {
        .document_identity = 1,
        .document_revision = owner.revision,
        .context = owner.text,
        .context_length = strlen(owner.text),
        .context_offset = 0,
        .cursor = owner.cursor,
        .anchor = owner.cursor,
    };
    if (boxrig_ui_editable_document_set_apply_handler(
            document, apply_document_edit, &owner) != BOXRIG_UI_OK ||
        boxrig_ui_editable_document_publish_context(document, &input) != BOXRIG_UI_OK)
        goto cleanup;

    boxrig_ui_editable_document_snapshot snapshot;
    if (boxrig_ui_editable_document_get_context(document, 4000, &snapshot) != BOXRIG_UI_OK)
        goto cleanup;
    /* Replace the committed character before the cursor. Native frontends
     * normally translate an IME request into this public edit operation. */
    boxrig_ui_editable_edit edit = {
        .input_generation = snapshot.input_generation,
        .range = {6, 3},
        .replacement = "語",
        .replacement_length = 3,
        .cursor_after = 9,
        .anchor_after = 9,
    };
    boxrig_ui_status expected = owner.accept ? BOXRIG_UI_OK : BOXRIG_UI_UNAVAILABLE;
    if (boxrig_ui_editable_document_apply_edit(document, &edit) != expected)
        goto cleanup;
    if (owner.accept && boxrig_ui_editable_document_apply_edit(document, &edit) != BOXRIG_UI_STALE)
        goto cleanup;
    const uint8_t *output;
    size_t output_length = boxrig_terminal_output_peek(terminal, &output);
    printf("%s revision=%" PRIu64 " cursor=%" PRIu64 " pty=%zu\n",
        owner.text, owner.revision, owner.cursor, output_length);
    result = EXIT_SUCCESS;

cleanup:
    boxrig_ui_view_destroy(view);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    return result;
}
```

L'exécution se fait avec la commande suivante. La cible de cet exemple a déjà été ajoutée au Makefile existant destiné au guide.

```sh
make editable_document
./editable_document
./editable_document --reject
```

En cas de succès, affiche `前か語後 revision=2 cursor=9 pty=0`. En cas de refus, affiche `前かな後 revision=1 cursor=9 pty=0`. Une requête appliquée deux fois au sein de la même génération d’entrée devient `BOXRIG_UI_STALE`, et le texte principal n’est pas modifié deux fois. Ici, l’ensemble du texte principal est rendu public. Dans les documents volumineux, une fenêtre finie incluant le curseur et l’anchor est rendue publique, et la position absolue en octets du début de la fenêtre est spécifiée dans `context_offset`.

### Connexion aux widgets et propriété

Lors de la connexion à une entrée réelle, remplacez la vue générée dans l'exemple ci-dessus par la vue du composant. Voici un exemple d'obtention de la destination de connexion du document avec un composant X11.

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

Avec GTK 3/4 ainsi qu'avec Wayland natif, on utilise `view()` de chaque widget ou composant respectif. Lorsqu'on utilise séparément les adaptateurs d'entrée de bas niveau pour X11 et Win32, on spécifie explicitement la destination avec `set_editable_document()`. Pour les composants Win32, il est également nécessaire d'appliquer la configuration `boxrig_win32_terminal_component_set_editable_document_provider(component, true)`.
L'affichage du document et la gestion du curseur de l'application incombent au propriétaire du document. La chaîne de caractères publiée n'est pas automatiquement dessinée sur l'écran du terminal.

L'état du texte principal et des callbacks est détenu par l'application, et la vue copie le contexte publié. Le point de connexion du document obtenu a la même durée de vie que la vue. Les chaînes de caractères au sein de l'aperçu sont empruntées et ne peuvent être consultées que jusqu'à la prochaine mise à jour de l'état du document. Pour les sauvegarder, utilisez la longueur pour effectuer la copie. La fenêtre retournée par `get_context()` n'est pas nécessairement terminée par NUL à l'index de la longueur spécifiée.

Le callback de synchronisation vérifie l’ID de document de la requête, la revision du corps et l’intervalle de bytes absolu, puis effectue un remplacement unique. Il met à jour le corps avant de retourner `BOXRIG_UI_OK`, et adopte la prochaine revision transmise ainsi que la position du curseur. En cas d’échec, il ne modifie pas le corps. L’état en attente de traitement peut être retourné avec `BOXRIG_UI_BUSY`. À l’intérieur du callback, aucune attente d’E/S, aucune réentrée dans la boucle d’événements, aucune mise à jour de l’API de document et aucune destruction de la vue n’est effectuée.
Lorsque la suppression au niveau des caractères concerne une partie d'un caractère composé, boxrig l'ajuste en un remplacement de l'ensemble du graphème, y compris les caractères conservés, avant du transmettre.

Lorsque le texte principal est modifié côté application, on avance la revision et on le publie à nouveau. Si seul le curseur change, les seules valeurs à mettre à jour sont cursor et anchor. La revision du texte principal reste inchangée. La génération d'entrée gérée par boxrig est distincte de la revision du texte principal, et elle désactive le changement de document ainsi que les requêtes IME effectuées avant la modification du curseur. Pour annuler explicitement l'entrée, on utilise `boxrig_ui_editable_document_invalidate_input()`.
L'opération qui retire un document est `clear()`. Avant de libérer l'état du propriétaire, annulez l'enregistrement avec `set_apply_handler(document, NULL, NULL)`. Vérifiez la valeur de retour de chaque opération, et effectuez également les réessais en attente de traitement depuis le frame/dispach normal.

### Différence entre la fourniture de contexte et l'édition

Avec uniquement `publish_context()`, vous fournissez un contexte et, en enregistrant le propriétaire de synchronisation, vous pouvez recevoir des requêtes d'édition pour GTK, Wayland et l'XIM correspondant. Un document vide et une sélection vide sont également valides. Avec `capabilities()`, vous pouvez vérifier séparément le contexte, l'édition synchronisée et la retransformation d'une sélection non vide. Cette valeur correspond aux capacités du document et ne garantit pas la prise en charge par l'IME connecté. Si un document ne disposant que d'un contexte refuse la suppression, GTK, Wayland et XIM ne transfèrent pas les caractères confirmés ultérieurs vers le PTY.

Win32 fournit un contexte via `IMR_DOCUMENTFEED` et traite la retransformation d'une sélection explicite au sein d'une requête asynchrone existante. La requête est extraite avec `take_replacement()`, et le résultat de son application au corps du texte est renvoyé une seule fois avec `complete_replacement()`. Rien qu'en enregistrant un propriétaire synchrone, la confirmation normale de l'IME de Win32 ne bascule pas vers l'entrée de document. Le caractère de confirmation normal est envoyé à PTY comme auparavant.

La limite par défaut du contexte est de 64 KiB, celle de la sélection et du remplacement est de 4 KiB. Si la limite est dépassée au moment de la publication, l'opération échoue et le document précédent est conservé. La fenêtre transmise à Wayland et à XIM ne peut faire plus de 4000 octets. Si l'on ne peut pas garantir une plage incluant à la fois le curseur et l'ancrage, cette fonctionnalité n'est pas prise en charge. GTK et Wayland n'envoient pas de contexte contenant NUL, et XIM renvoie une indication de non-prise en charge pour une plage de requête contenant NUL ou des caractères non représentables par la locale. Pour les versions d'IME testées, les contraintes sur la position de sélection et le comportement en cas de non-prise en charge, veuillez consulter le [tableau de compatibilité](../compatibility.md#chaîne-de-caractères-périphérique-de-lime-et-édition-synchronisée).

## Améliorations supplémentaires

Ainsi, un terminal simplifié utilisant boxrig UI est maintenant terminé. Les caractères, les décorations, la saisie de clavier, les manipulations de la souris, etc., sont confiés aux composants, tandis que l'application relie la fenêtre parente, la boucle d'événements, la communication et le redimensionnement.

Si vous souhaitez ajouter davantage de fonctionnalités, les options suivantes sont envisageables

| Point d'amélioration | Orientation de l'implémentation |
| :--- | :--- |
| Barre de défilement | Rétablit les paramètres du composant sur la valeur par défaut `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD`. La largeur initiale inclut également la zone de la barre de défilement. |
| Titre de la fenêtre ou presse-papiers | Utilise `boxrig_x11_host_adapter` pour le traitement de l'élément hôte. Spécifie à qui appartiennent la fenêtre parente et les données sélectionnées, puis configure les opérations autorisées. |
| Changement de police | Appelez `boxrig_x11_terminal_component_set_font_specification()`. Si le parent peut changer de taille, traitez la demande `CONTENT_SIZE` jusqu’à l’attribution effective de la nouvelle taille. |
| Arrêt du processus enfant | Prévoyez un arrêt progressif avec une demande de fermeture suivie de la récupération de son état de sortie. |
| Autres systèmes de fenêtrage | Utilisez les composants de boxrig UI pour Win32, GTK ou Wayland. La connexion entre le modèle et le terminal reste la même. La transmission des événements et la disposition changent. |

Pour plus de détails sur l'API publique, veuillez consulter [l'en-tête commun de boxrig UI](../../../include/boxrig/ui/view.h) et [l'en-tête des composants X11](../../../include/boxrig/x11/component.h). Une implémentation connectant davantage de fonctionnalités se trouve dans [l'exemple d'application terminal](../../../examples/boxrig_term/).

---

## Annexe. terminal simplifié terminé

La version finale de ce guide est [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c), commune à la version japonaise. La taille initiale est de 80 caractères x 25 lignes. Si aucun argument n'est spécifié, `/bin/sh -i` est lancé. Dans la version finale, afin de faciliter les tests du fonctionnement, il est possible de spécifier une autre commande en tant qu'argument.

Depuis le répertoire racine du dépôt, vous pouvez le compiler et l'exécuter avec ce qui suit

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

Si vous souhaitez essayer une autre commande, lancez-la par exemple comme suit

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

Le [Makefile](../../ja/step-by-step/Makefile) situé dans le même répertoire que le code source compile à la fois la version finale `simple_core_term` destinée au core et la version finale `simple_ui_term` destinée à boxrig UI.

---

## Annexe. Prise en charge d'autres plateformes

### Wayland

Dans Wayland natif, l'application gère le `wl_display` de la connexion, la file d'événements dédiée et la surface parente. Lorsque le contexte de gestion de la connexion créé avec `boxrig_wayland_context_create()` passe en état READY, on crée une surface enfant sous la surface parente avec `boxrig_wayland_terminal_component_create()`.

Après avoir dispatché la file d'attente dédiée, appelez `boxrig_wayland_context_dispatch()`. Synchronisez le modèle et faites avancer le `frame()` du composant. Transmettez la taille, exprimée en coordonnées logiques de la surface, à `allocate()`, et le composant prépare la cible de rendu correspondant au facteur d'agrandissement d'affichage. Les modifications d'agencement nécessitant un commit parent sont reçues via `take_host_action()`, et l'achèvement est signalé par `complete_parent_commit()` après le commit parent. Pendant la libération de la cible de rendu ou l'attente du callback de frame, on retourne à l'attente d'événements.

Lors de la terminaison, arrêtez l'enregistrement en attente et le callback, puis détruisez les composants et le contexte dans cet ordre, avant de libérer la surface parente, la file d'attente et le display. Le traitement du terminal et du modèle est identique à celui du corps du texte. Pour les exemples de génération et la connexion en attente, consultez [native Wayland](../platforms/wayland.md).

### OpenGL

En remplaçant la fonction de génération X11 par `boxrig_x11_opengl_terminal_component_create_child()`, il est possible de créer une fenêtre enfant affichée avec OpenGL. La fenêtre parente, `allocate()`, le transfert des événements, la synchronisation du modèle et `frame()` sont communs à l'exemple X11. Le composant gère le contexte de rendu et les ressources d'affichage, et retourne à l'attente des événements tant qu'une attente de fin du rendu est nécessaire. Lors de la terminaison, le composant est détruit avant la fenêtre parente et le display.

Wayland dispose de `boxrig_wayland_opengl_terminal_component_create()`, et Win32 de `boxrig_win32_opengl_terminal_component_create_child()`. Utilisez le parent, le placement, le traitement des événements et l'ordre de destruction propres à chaque environnement. Pour le rendu sur un buffer de trame (FBO) ou une texture possédés par l'application, veuillez consulter la description ci-dessous du renduur seul ainsi que la [méthode de rendu](../renderers.md#préparer-la-cible-de-rendu-opengl).

### Vérifier la connexion OpenGL de GTK 3/4

Le driver minimal permettant d'afficher un terminal dans GtkGLArea peut être compilé pour chaque version de GTK. Le driver actuel affiche un contenu de terminal fixe, vérifie les pixels et le diagnostic, puis se termine.

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

Le premier argument est choisi parmi `cairo`, `prefer` et `require`. Chacun correspond à Cairo fixe, OpenGL préféré et OpenGL obligatoire. `none` pour le deuxième argument correspond au fonctionnement normal. `context` simule un échec de création du contexte, et `capability` simule un manque des fonctions GL nécessaires. `prefer` vérifie que l'affichage se fait avec Cairo, et `require` vérifie que le rendu n'est pas terminé et qu'un diagnostic est retourné.
Ce sont les arguments du driver de validation.

Pour les widgets publics de GTK 3/4, la `render_policy` est définie avant la génération. La valeur par défaut est Cairo fixe. L'exemple suivant privilégie GL et, si celui-ci n'est pas disponible, revient à Cairo.

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

La préparation du GL s'effectue lors de la réalisation par GTK et du rendu. Par conséquent, `active_backend` immédiatement après sa génération vaut `NONE`. Appelez `frame()` comme précédemment et remettez le contrôle au cycle d'événements de GTK. Le chemin suivi après l'affichage ainsi que la raison de l'échec peuvent être obtenus avec `boxrig_gtk3_terminal_widget_get_render_state()`. Si, en raison d'une politique obligatoire, le GL ne peut pas être utilisé et qu'il n'existe aucun chemin de rendu antérieur permettant de poursuivre, `frame()` échouera.
Même si l'on revient à Cairo en raison de la politique de priorité, le diagnostic GL reste. Dans GTK 4, veuillez remplacer `gtk3` par `gtk4` et `Gtk3` par `Gtk4` dans le même exemple.

Dans les exemples des deux versions, vous pouvez effectuer le choix suivant au démarrage

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` privilégie OpenGL, `opengl` exige OpenGL. Le chemin d'affichage réel et les diagnostics sont enregistrés dans la sortie standard. Lorsque vous lancez l'exemple avec `BOXRIG_RENDERER_DEMO=1`, le changement peut également être effectué pendant l'exécution. `Ctrl+Shift+F6` fixe Cairo, `Ctrl+Shift+F7` privilégie OpenGL, `Ctrl+Shift+F8` exige OpenGL.
Pendant le basculement, il émet `render-pending=1`. Une fois terminé, il émet `render-pending=0`, et maintient la session du terminal.

Pendant l'exécution, effectuez le changement avec `set_render_policy()`. Appelez cette fonction depuis le thread propriétaire de GTK, en dehors de `frame()` et du traitement de rendu de GTK.

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

Lorsqu'une requête est acceptée, `pending` devient true. Une fois le rendu complet de l'écran cible terminé, il devient false. Même en attente, veuillez continuer à appeler `frame()` et à traiter les événements GTK. `active_backend` n'est mis à jour qu'après le succès du rendu de la cible. En cas d'échec de la préparation, conservez le chemin précédent permettant de poursuivre, et enregistrez l'échec dans `status` et `reason`. Le même traitement s'applique au passage de GL à Cairo.
Si une stratégie GL ayant échoué est ré sélectionnée, une tentative d'initialisation est effectuée. Elle n'est pas automatiquement réessayée lors du traitement normal d'un cadre. Lorsque seul le mode de rendu est modifié, le modèle de terminal, la vue, la position de l'historique de défilement, la sélection, la synthèse IME et la taille effective de la cellule sont conservés.

Le rendu GL nécessite OpenGL ES 3.0 ou supérieur, ou OpenGL desktop 3.3 core ou supérieur. Dans GTK 3, ES est requis en priorité. Si celui-ci n'est pas disponible, GTK 3 tente d'utiliser le GL desktop. L'API réelle dépend également [du contexte partagé de GDK](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c). La cible de rendu peut utiliser RGBA à 8 bits chacun, sRGB8 alpha8, ou RGB8 opaque. Les échantillonnages multiples ne sont pas pris en charge. Le chemin opaque de GTK 3 utilise RGB8 sans alpha. Pour l'affichage transparent, une cible de rendu avec alpha est requise.
La politique de requête et le chemin effectif sont distingués par les [paramètres de rendu communs à GTK](../../../include/boxrig/gtk/rendering.h). Sous GTK 4, [les deux API sont autorisées via GtkGLArea](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html), et GTK sélectionne l'API en fonction de l'environnement d'exécution. L'API du contexte GL vérifiée en dernier peut être déterminée par `is_gles` de l'état de rendu, et la variable `graphics-api` de l'exemple affiche `OpenGL` ou `OpenGL ES`. GTK gère le contexte GL et la composition finale, et boxrig dessine le terminal sur la cible de rendu empruntée.
L'utilisateur doit manipuler les widgets dans le thread propriétaire de GTK et maintenir le modèle de terminal en vie jusqu'à sa destruction. Les ressources GL détenues par les widgets sont libérées lors d'un changement ou d'un unrealize, et lors de la réaffichage, elles sont reconstruites à partir du contenu du terminal. L'utilisateur n'a pas besoin de détruire le contexte GL ou la cible de rendu de GTK, ni d'échanger manuellement les buffers. `GSK_RENDERER` de GTK 4 est la configuration du mode de composition propre à GTK. Le mode de rendu de boxrig est choisi via `render_policy`.
Même si la texture du côté GTK est remplacée, les parties non modifiées du terminal sont transférées depuis le buffer de conservation de boxrig.

L'intégration d'OpenGL dans la bibliothèque GTK est par défaut `GTK_OPENGL=1`. Les artefacts dédiés à Cairo peuvent être créés avec `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...`. Même dans cette configuration, l'API de politique de rendu est disponible. En mode priorité GL, on revient à Cairo, et la génération avec GL obligatoire est `UNAVAILABLE`. La raison du diagnostic est `NOT_BUILT`. Indépendamment des dépendances de GTK lui-même, aucune en-tête GL pour boxrig ni libepoxy n'est requise.
Dans les configurations compatibles OpenGL, libepoxy est nécessaire lors du lien statique. Le retour à Cairo au moment de l'exécution ne garantit pas le démarrage en cas d'absence de la bibliothèque ciblée par le lien.

### Win32 (GDI)

`boxrig_win32_terminal_component_create_child()` crée une fenêtre enfant sous l'`HWND` d'une fenêtre parente existante. L'application doit préparer le parent et la boucle de messages, puis exécuter `pretranslate_message()`, la synchronisation du modèle et `frame()`. Elle transmet la zone client à `allocate()`, et applique la grille finalisée au terminal et au PTY.

En l'absence de traitement supplémentaire, l'application attend les notifications de messages et de communication. Après avoir annulé l'inscription en attente et arrêté les entrées, elle détruit les composants dans le thread UI créé, puis libère les ressources du modèle, du terminal et du parent. Pour les exemples de génération et le traitement de l'achèvement du rendu, consultez [Win32](../platforms/win32.md).

### Direct3D 11

`boxrig_win32_d3d11_terminal_component_create_child()` retourne un composant commun à Win32 standard et gère le rendu GPU de la fenêtre enfant. Les entrées, `allocate()`, la synchronisation du modèle et `frame()` sont identiques à ceux de Win32 standard. On attend `activity_handle()` avec des messages, et après notification, on traite l'achèvement du rendu avec `dispatch_activity()`. La génération, le rendu et la destruction s'effectuent sur le thread UI créé, tandis que le parent et le modèle sont maintenus jusqu'à la destruction du composant.

Lorsque vous effectuez une composition sur une texture appartenant à l'application, utilisez le rendeur Direct3D 11, et gérez le device, la cible de rendu ainsi que la réception ou l'annulation du résultat du rendu. Pour les connexions propres à chaque usage, consultez le [composant Direct3D 11](../d3d11-component.md) et le [rendeur Direct3D 11](../d3d11-renderer.md).

---

## Annexe. Utilisation du rendeur

Le composant gère de manière globale le placement dans la fenêtre, les entrées, les polices, la cible de rendu et l'achèvement de l'affichage. Lorsque le terminal doit être composé sur un FBO ou une texture appartenant à l'application, on utilise uniquement le rendeur.

Pour le rendeur seul, l'application gère la création de la vue, la synchronisation avec le positionnement de la vue UI, la préparation des frames, la réception ou l'annulation du résultat du rendu, ainsi que la durée de vie des ressources. Le rendeur n'effectue pas l'affichage dans la fenêtre, l'échange, la lecture des pixels, ni l'attente de fin.

Pour les exemples de rendu vers un FBO OpenGL et vers une texture Direct3D 11, veuillez consulter [mode de rendu](../renderers.md) pour le traitement des frames commun.
