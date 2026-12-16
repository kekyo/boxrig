# Implémenter une application terminal simple (core)

[English](../../en/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md)

La bibliothèque boxrig core effectue l'analyse et l'interprétation de chaînes de bytes, nécessaires lors de la mise en œuvre d'une application terminal. boxrig dispose, en tant que bibliothèque de niveau supérieur, de boxrig UI. Les différences sont présentées brièvement ci-dessous

- boxrig core : c'est une bibliothèque qui effectue le parsing et l'interprétation de chaînes de bytes. Elle est extrêmement neutre et ne présente aucune dépendance externe. En raison de ce haut degré d'indépendance, elle peut être réutilisée même pour des périphériques ou des environnements que boxrig ne prend pas en charge par défaut. Cependant, elle n'effectue absolument aucune opération sur des périphériques d'affichage ou des entrées spécifiques, ni sur le texte qui y est transmis, et ces aspects doivent être implémentés par l'utilisateur.
- boxrig UI : c'est une bibliothèque réutilisable qui utilise boxrig core pour effectuer le rendu et la réception des entrées via des périphériques d'entrée/sortie spécifiques. Une API permettant de contrôler des widgets X11 et des contrôles Win32 avec une implémentation minimale est fournie, et elle est conçue pour être facilement intégrée à votre application.

Ce guide est un support pédagogique destiné à implémenter progressivement une application de terminal fonctionnant dans un environnement X11 à partir de l'API publique de boxrig core. Comme indiqué ci-dessus, l'utilisation directe de boxrig core nécessite des opérations de très bas niveau et n'est donc pas adaptée aux développeurs ordinaires. Si vous souhaitez intégrer des fonctionnalités de terminal dans une application, nous vous recommandons de consulter d'abord le [guide destiné à boxrig UI](./step-by-step-ui.md).

Le public cible est constitué de développeurs qui maîtrisent le langage C (C99).

Par la suite, sauf si une distinction particulière est nécessaire, nous désignerons simplement boxrig core par « boxrig ».

---

## Fondamentaux de boxrig et flux de données global

boxrig est géré par une structure opaque nommée `boxrig_terminal`. Elle est générée par `boxrig_terminal_create()` et associée à la gestion du traitement du terminal.

Lorsque les données reçues (par exemple, la sortie standard provenant d'un processus enfant) sont fournies à la fonction `boxrig_terminal_feed()`, celles-ci sont traitées et plusieurs résultats suivants sont renvoyés

| Type de résultat | Contenu |
| :--- | :--- |
| Cellule ou zone dirty | Il s'agit de données relatives au rendu des caractères. Une cellule représente une zone correspondant à un caractère de la zone d'affichage, et y sont indiqués le code et les attributs du caractère. La zone dirty désigne la plage dont l'affichage est invalidé et pour laquelle un redessin est jugé nécessaire. |
| Élément hôte | Il s'agit de données relatives aux fonctions à exécuter dans le terminal. Par exemple, cela concerne le contenu de codes spéciaux ou de séquences d'échappement, et constitue une instruction destinée à produire un effet particulier dans le terminal. |
| Données de sortie | Il s'agit d'autres données qui n'ont pas été interprétées. En général, elles sont envoyées à l'entrée standard d'un processus enfant et traitées comme des informations relatives à une saisie de touche valide. Cela concerne les chaînes de caractères textuelles telles que "ABC", qui n'ont aucun effet spécial. |

En outre, il est également nécessaire d'injecter les données à envoyer (données d'interaction). Celles-ci sont utilisées par des fonctions telles que `boxrig_terminal_send_*()` pour le rendu correspondant aux saisies de touches, etc., ainsi que pour la génération des données de sortie.

Vous pourriez penser qu'il suffit d'envoyer simplement les données à destination, mais certaines séquences d'échappement nécessitent d'interpréter les données envoyées et d'y réagir, ou encore de renvoyer une partie des données envoyées comme données de sortie ; c'est pourquoi les données envoyées doivent également obligatoirement passer par boxrig.

Voici un schéma simplifié

```mermaid
flowchart LR
    received["Processus enfant<br/>Sortie standard"] --> receiver[boxrig]
    receiver["Données reçues<br/>À implémenter"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["Entrée clavier X11<br/>À implémenter"] -->|"boxrig_terminal_send_key()"| core
    core -->|"Cellules ou zones à redessiner"| renderer["Code du moteur de rendu<br/>À implémenter"]
    renderer --> window["Fenêtre X11"]
    core -->|"Événements et requêtes pour l’hôte"| control["Contrôle du terminal<br/>À implémenter"]
    core -->|"Données de sortie"| sender["Envoi des données<br/>À implémenter"]
    sender --> target["Processus enfant<br/>Entrée standard"]
```

### Partie centrale du traitement d'insertion des données

Tout d'abord, nous allons expliquer comment injecter des données dans boxrig. Voici la déclaration de `boxrig_terminal_feed()`

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes` et `length` indiquent les données d'entrée à fournir. `boxrig_terminal_feed()` est synchrone. L'entrée peut être divisée à n'importe quel point de délimitation de octets. Si la valeur de retour est `BOXRIG_STATUS_WOULD_BLOCK`, il est nécessaire de réessayer les mêmes octets à partir de la position non consommée pointée par `consumed_out` lors de la prochaine invocation.

> boxrig doit traiter simultanément les données reçues (sortie standard provenant d'un processus enfant), les données d'interaction (saisie de clavier, etc.) et les données envoyées (entrée standard du processus enfant) ; veuillez donc faire attention à ne pas les confondre.

L'envoi des données d'interaction s'effectue à l'aide de fonctions telles que `boxrig_terminal_send_*()`. Voici `boxrig_terminal_send_key()`, utilisée pour envoyer des données d'entrée clavier

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

Nous n'aborderons pas les détails ici, mais lorsque une interaction utilisateur se produit, vous pouvez fournir à boxrig des données relatives à cette interaction en appelant une fonction de ce type.

### Interpréter la sortie de boxrig

boxrig ne notifie pas les résultats du traitement via un callback. Après avoir fourni les données, vous récupérez le type de résultat nécessaire auprès de chaque fonction.

En général, le terminal effectue son rendu dans un système de fenêtres, mais les informations relatives aux caractères à rendre peuvent être obtenues à partir des « cellules ».

On peut considérer qu'un terminal est entièrement rempli de cellules définies par le nombre de lignes et le nombre de caractères. Par exemple, pour un terminal de 80 caractères x 25 lignes, il y a 2000 cellules, chacune contenant des données pour un caractère et ses décorations.

Si vous effectuez le rendu à partir des informations des cellules, on peut envisager une méthode simple consistant à récupérer toutes les informations de ces groupes de cellules, puis à effectuer le rendu à partir de celles-ci. `boxrig_terminal_get_cell()` permet de réaliser facilement ce type de chose

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

Avec `row` et `column`, vous pouvez accéder aux informations de la cellule à l'emplacement spécifié. La `boxrig_cell_view` obtenue contient la chaîne de caractères UTF-8 à afficher, la largeur de la cellule, sa couleur, ses décorations, etc. Ces données constituent une vue en lecture seule appartenant à boxrig, et elles restent valides jusqu'à la modification suivante de l'état du `terminal`. La `boxrig_cell_view` est une structure telle que celle-ci (partiellement omise)

```c
typedef struct boxrig_cell_view {
    /** Length-delimited UTF-8 extended grapheme cluster. */
    const char *text;
    /** Number of bytes in text. */
    size_t text_length;
    /** Logical foreground color. */
    boxrig_color foreground;
    /** Logical background color. */
    boxrig_color background;
} boxrig_cell_view;
```

D'autres informations d'attribut variées y sont également contenues, mais il suffit de comprendre que ce type d'informations est stocké dans les cellules. En d'autres termes, en récupérant les informations de chaque cellule de 80 caractères sur 25 lignes tout en effectuant le rendu de caractères sur la surface de rendu X11, il est possible d'afficher l'écran du terminal.

> En utilisant les informations relatives à la zone dirty, il est possible d'obtenir un rendu plus efficace, mais nous n'abordons pas encore la zone dirty ici. De même, nous n'abordons pas encore les données de sortie (les données à envoyer au processus enfant).

## Implémentation de la première version

Vous êtes prêt à utiliser boxrig. La première version consiste à effectuer le rendu de la chaîne de caractères spécifiée "Hello boxrig!" dans un terminal afin de l'afficher.

Il s'agit d'une implémentation d'une application X11 très simple qui ne lance aucun processus enfant, n'effectue ni envoi ni réception, et n'accepte absolument aucune interaction ; toutefois, le flux global devrait être compréhensible à partir de cela.

Veuillez enregistrer le code suivant sous le nom `simple_core_term.c`.

```c
/* The guide uses the public boundary and no private boxrig headers. */
#include "boxrig/terminal.h"

#include <X11/Xlib.h>
#include <X11/Xutil.h>

#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

/* Draws every cell in the fixed-size terminal. */
static int draw_terminal(
    Display *display,
    Window window,
    GC graphics,
    XFontStruct *font,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height,
    size_t rows,
    size_t columns)
{
    size_t row;
    size_t column;

    XClearWindow(display, window);
    XSetForeground(display, graphics, BlackPixel(display, DefaultScreen(display)));

    /* Search all cells */
    for (row = 0; row < rows; row++) {
        for (column = 0; column < columns; column++) {
            boxrig_cell_view cell;
            char glyph;

            /* Finish using this view before any terminal mutation occurs. */
            if (boxrig_terminal_get_cell(
                    terminal,
                    row,
                    column,
                    &cell) != BOXRIG_STATUS_OK) {
                return -1;
            }

            /* The first example contains only one-byte ASCII cells. */
            if (cell.text_length != 1) {
                continue;
            }
            glyph = cell.text[0];
            XDrawString(
                display,
                window,
                graphics,
                (int)(column * cell_width),
                (int)(row * cell_height) + font->ascent,
                &glyph,
                1);
        }
    }
    XFlush(display);
    return 0;
}

int main(void)
{
    /* No control sequence is needed to create the first visible cells. */
    static const uint8_t message[] = "Hello boxrig!";

    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    Display *display = NULL;
    int screen = 0;
    Window window = None;
    XFontStruct *font = NULL;
    GC graphics = NULL;
    Atom delete_window = None;
    unsigned int cell_width;
    unsigned int cell_height;
    size_t consumed = 0;
    bool running = true;
    int result = 1;

    /* X11 resources remain owned by this frontend, never by boxrig. */
    display = XOpenDisplay(NULL);
    if (display == NULL) {
        fprintf(stderr, "hello-boxrig: could not open X display\n");
        goto cleanup;
    }
    screen = DefaultScreen(display);
    font = XLoadQueryFont(display, "fixed");
    if (font == NULL || font->max_bounds.width <= 0 ||
        font->ascent <= 0 || font->descent < 0) {
        fprintf(stderr, "hello-boxrig: fixed font is unavailable\n");
        goto cleanup;
    }
    cell_width = (unsigned int)font->max_bounds.width;
    cell_height = (unsigned int)(font->ascent + font->descent);

    /* Configure the model before creating the matching pixel-sized window. */
    config.rows = 25;
    config.columns = 80;

    /* feed() is synchronous and reports exactly how many bytes it consumed. */
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_terminal_feed(
            terminal,
            message,
            sizeof(message) - 1,
            &consumed) != BOXRIG_STATUS_OK ||
        consumed != sizeof(message) - 1) {
        fprintf(stderr, "hello-boxrig: could not build terminal cells\n");
        goto cleanup;
    }

    /* One fixed-font character cell maps to one terminal grid cell. */
    window = XCreateSimpleWindow(
        display,
        RootWindow(display, screen),
        0,
        0,
        (unsigned int)config.columns * cell_width,
        (unsigned int)config.rows * cell_height,
        0,
        BlackPixel(display, screen),
        WhitePixel(display, screen));
    if (window == None) {
        goto cleanup;
    }
    graphics = XCreateGC(display, window, 0, NULL);
    if (graphics == NULL) {
        goto cleanup;
    }
    XSetFont(display, graphics, font->fid);
    XSelectInput(display, window, ExposureMask);
    delete_window = XInternAtom(display, "WM_DELETE_WINDOW", False);
    if (delete_window == None ||
        XSetWMProtocols(display, window, &delete_window, 1) == 0) {
        goto cleanup;
    }
    XStoreName(display, window, "boxrig core guide: step 1");
    XMapWindow(display, window);

    /* This first event loop only redraws exposure and handles window close. */
    while (running) {
        XEvent event;

        XNextEvent(display, &event);
        if (event.type == Expose && event.xexpose.count == 0) {
            if (draw_terminal(
                    display,
                    window,
                    graphics,
                    font,
                    terminal,
                    cell_width,
                    cell_height,
                    config.rows,
                    config.columns) == -1) {
                goto cleanup;
            }
        } else if (event.type == ClientMessage &&
                   (Atom)event.xclient.data.l[0] == delete_window) {
            running = false;
        }
    }
    result = 0;

cleanup:
    /* No cell view survives here; release each owned resource exactly once. */
    if (display != NULL && graphics != NULL) {
        XFreeGC(display, graphics);
    }
    if (display != NULL && window != None) {
        XDestroyWindow(display, window);
    }
    if (display != NULL && font != NULL) {
        XFreeFont(display, font);
    }
    if (display != NULL) {
        XCloseDisplay(display);
    }
    boxrig_terminal_destroy(terminal);
    return result;
}
```

> Le fait que le code ci-dessus, en particulier `boxrig_terminal_feed()`, ne soit appelé qu'une seule fois constitue une implémentation très étrange. En supposant un terminal réel, il est nécessaire d'injecter de manière répétée les données de sortie des processus enfants successifs ainsi que les saisies de clavier de l'utilisateur au moyen de `boxrig_terminal_feed()`. Il s'agit du premier exemple d'implémentation de ce guide ; veuillez noter qu'il est extrêmement simplifié.

> Veuillez également noter que de très nombreuses fonctionnalités attendues d'un terminal sont presque entièrement ignorées. Par exemple, vous avez peut-être remarqué que, dans cet état, il n'est pas possible de prendre en charge l'affichage multilingue, ni de s'adapter à la taille de la fenêtre, entre autres.

Pour compiler, une référence à `boxrig/terminal.h` et un lien vers `libboxrig.a` sont nécessaires. Voici un exemple simple de Makefile

```makefile
CC ?= cc
# This default matches build/core-guide below the repository root.
BOXRIG_ROOT ?= ../..
# Only the public boxrig include directory and X11 headers are visible.
CPPFLAGS += -I$(BOXRIG_ROOT)/include $(shell pkg-config --cflags x11)
CFLAGS ?= -O2 -g
# Keep every checkpoint valid portable C99 with strict diagnostics.
CFLAGS += -std=c99 -Wall -Wextra -Wpedantic -Werror
LDLIBS += $(shell pkg-config --libs x11)
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig.a

.PHONY: all clean

all: hello-boxrig

# Reuse the repository's normal core archive target.
$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) build/libboxrig.a

hello-boxrig: main.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(LIBBOXRIG) $(LDLIBS) -o $@

clean:
	rm -f hello-boxrig
```

## Rendre les cellules de manière efficace

Dans la première version, l'affichage était réalisé selon une stratégie très simple consistant à énumérer toutes les cellules, puis à les rendre sur l'écran du terminal.

Cela satisfait pleinement la méthode d'affichage du terminal, mais même si une seule caractère sur le terminal est modifié, sur un format de 80 caractères par ligne et 25 lignes, 2000 cellules doivent être rendues à chaque fois, ce qui entraîne une charge de rendu élevée. Dans une utilisation typique du terminal, on s'attend à ce que chaque caractère tapé par l'utilisateur soit reflété dans l'affichage à chaque instant, ce qui rend l'expérience de frappe très mauvaise.

En principe, il suffirait de réaliser le rendu uniquement des cellules ayant subi des modifications. boxrig dispose d'une méthode permettant d'énumérer uniquement les cellules ayant subi des modifications ; en l'utilisant, il est possible de réduire considérablement les coûts.

Au lieu d'énumérer toutes les cellules avec `boxrig_terminal_get_cell()`, on calcule la zone invalide en utilisant `boxrig_terminal_take_dirty()`, qui énumère la zone dirty.

```c
boxrig_dirty dirty;

while (boxrig_terminal_take_dirty(terminal, &dirty)) {
    // Calculate the invalid region
    const size_t end = dirty.column + dirty.column_count;
    size_t column;

    for (column = dirty.column; column < end; column++) {
        boxrig_cell_view cell;

        if (boxrig_terminal_get_cell(
                terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK) {
            // Render the cell here.
        }
    }
}
```

`boxrig_terminal_take_dirty()` retire de la file d'attente la zone dirty obtenue. Par conséquent, le rendeur effectue le rendu de la plage retournée, puis obtient la prochaine zone dirty.

Voici une implémentation améliorée de la partie de rendu

```c
/* Draws only the cells in changed row intervals. */
static int draw_terminal(
    Display *display,
    Window window,
    GC graphics,
    XFontStruct *font,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height)
{
    boxrig_dirty dirty;

    XSetForeground(display, graphics, BlackPixel(display, DefaultScreen(display)));

    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        const size_t end = dirty.column + dirty.column_count;
        size_t column;

        for (column = dirty.column; column < end; column++) {
            boxrig_cell_view cell;
            char glyph;
            const int x = (int)(column * cell_width);
            const int y = (int)(dirty.row * cell_height);

            /* Finish using this view before the next dirty is consumed. */
            if (boxrig_terminal_get_cell(
                    terminal,
                    dirty.row,
                    column,
                    &cell) != BOXRIG_STATUS_OK) {
                /* Restore redraw work if drawing cannot be completed. */
                boxrig_terminal_invalidate(terminal);
                return -1;
            }

            /* Clear old glyphs even when the updated cell is empty. */
            XClearArea(display, window, x, y, cell_width, cell_height, False);

            /* This version still supports only one-byte ASCII cells. */
            if (cell.text_length != 1) {
                continue;
            }
            glyph = cell.text[0];
            XDrawString(
                display,
                window,
                graphics,
                x,
                y + font->ascent,
                &glyph,
                1);
        }
    }
    XFlush(display);
    return 0;
}
```

La fonction `XClearWindow()` qui effaçait tout l'écran a été remplacée par `XClearArea()`, qui n'efface que la cellule cible. En effaçant également l'arrière-plan des cellules dont les caractères ont été supprimés, on empêche les caractères précédents de rester à l'écran. Si le dernier argument est fixé à `False`, aucun événement Expose supplémentaire n'est généré par cet effacement. Pour plus de détails, veuillez consulter [« Clearing Areas » dans la référence Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Cette fonction récupère des lignes et des colonnes depuis la zone dirty ; les arguments `rows` et `columns` sont donc devenus inutiles. Veuillez également remplacer le traitement Expose du premier exemple d'implémentation par ce qui suit

```c
if (event.type == Expose && event.xexpose.count == 0) {
    /* Expose requires repainting even when terminal cells have not changed. */
    boxrig_terminal_invalidate(terminal);
    if (draw_terminal(
            display,
            window,
            graphics,
            font,
            terminal,
            cell_width,
            cell_height) == -1) {
        goto cleanup;
    }
}
```

Expose est une requête de redessin du contenu d'une fenêtre, et ne signifie pas que le contenu d'une cellule a été modifié. Dans ce cas, `boxrig_terminal_invalidate()` fait en sorte que toutes les cellules soient redessinées. Dans les autres cas, après l'insertion des données, en appelant `draw_terminal()`, il est possible de ne dessiner que les cellules modifiées.

## Saisie des données d'interaction

Ainsi, le traitement de rendu de base du terminal a pu être implémenté. Ensuite vient le traitement consistant à fournir à boxrig les informations correspondant aux interactions de l'utilisateur.

> Actuellement, nous traitons "Hello boxrig!" comme une sortie standard simulée provenant d'un processus enfant, mais il est également nécessaire de mettre en œuvre de manière simulée le comportement consistant à envoyer des données vers l'entrée standard du processus enfant. Cette implémentation sera réalisée au chapitre suivant ; pour l'instant, nous implémentons la partie qui transmet les saisies clavier de l'utilisateur à boxrig.

Voici un exemple de données d'interaction avec `boxrig_terminal_send_key()`. Cette fonction doit être appelée lorsqu'une donnée d'entrée de touche est générée

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` est une structure qui constitue les informations relatives aux données d'entrée de touche. Par exemple, elle est générée comme suit

```c
//  Préparation des données d'entrée clavier (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // Touches générales
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // Une touche a été enfoncée.
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Touche Ctrl
    .text = "\x03",                         // Clé en tant que chaîne de caractères
    .text_length = 1,
};

// Injection des données d'entrée clavier
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` ne contient pas de simples données de caractères ASCII, mais inclut des informations annexes telles que les touches modificateurs. Cela permet à boxrig de déterminer avec précision l'état du clavier manipulé par l'utilisateur.

De même, les autres fonctions `boxrig_terminal_send_*()` servent également à transmettre à boxrig des informations détaillées sur diverses interactions utilisateur, afin d'en faire un déclencheur permettant de réaliser le fonctionnement du terminal. En d'autres termes, certaines de ces fonctions peuvent être utilisées de manière sélective, et les fonctionnalités correspondant aux fonctions qui ne sont pas appelées ne sont pas reflétées dans le terminal.

Par exemple, `boxrig_terminal_send_mouse()` permet d'implémenter une interaction par manipulation de la souris, mais si cette fonction n'est pas appelée lors d'une manipulation de la souris, le terminal ne réagira pas à celle-ci.

Ci-dessous, les entrées de clavier de l'utilisateur sont détectées, `boxrig_terminal_send_key()` est appelée, et les données d'interaction par clavier sont notifiées à boxrig.

Tout d'abord, veuillez ajouter les en-têtes et les fonctions suivants avant `main()`. Ici, nous nous intéressons à un tableau de clavier de base permettant d'entrer des caractères ASCII

```c
#include <X11/keysym.h>

/* Converts an X11 key press to one portable terminal input event. */
static boxrig_status send_key_press(
    boxrig_terminal *terminal,
    XKeyEvent *xevent)
{
    char text[32];
    KeySym keysym = NoSymbol;
    const int length = XLookupString(
        xevent, text, (int)sizeof(text), &keysym, NULL);
    boxrig_key_event event = {0};

    event.action = BOXRIG_KEY_PRESS;
    if (xevent->state & ShiftMask) {
        event.modifiers |= BOXRIG_MODIFIER_SHIFT;
    }
    if (xevent->state & ControlMask) {
        event.modifiers |= BOXRIG_MODIFIER_CONTROL;
    }
    /* This example assumes that Mod1 is assigned to Alt. */
    if (xevent->state & Mod1Mask) {
        event.modifiers |= BOXRIG_MODIFIER_ALT;
    }
    if (xevent->state & LockMask) {
        event.modifiers |= BOXRIG_MODIFIER_CAPS_LOCK;
    }

    switch (keysym) {
    case XK_Return:    event.key = BOXRIG_KEY_ENTER; break;
    case XK_BackSpace: event.key = BOXRIG_KEY_BACKSPACE; break;
    case XK_Tab:
    case XK_ISO_Left_Tab: event.key = BOXRIG_KEY_TAB; break;
    case XK_Escape:    event.key = BOXRIG_KEY_ESCAPE; break;
    case XK_Left:     event.key = BOXRIG_KEY_LEFT; break;
    case XK_Right:    event.key = BOXRIG_KEY_RIGHT; break;
    case XK_Up:       event.key = BOXRIG_KEY_UP; break;
    case XK_Down:     event.key = BOXRIG_KEY_DOWN; break;
    default: {
        const KeySym unshifted = XLookupKeysym(xevent, 0);
        const KeySym shifted = XLookupKeysym(xevent, 1);
        int index;

        /* Latin-1 bytes outside ASCII are not valid standalone UTF-8. */
        for (index = 0; index < length; index++) {
            if ((unsigned char)text[index] > 0x7f) {
                return BOXRIG_STATUS_OK;
            }
        }
        if (unshifted < 0x20 || unshifted > 0x7e) {
            return BOXRIG_STATUS_OK;
        }
        event.key = BOXRIG_KEY_NONE;
        event.codepoint = (uint32_t)unshifted;
        if (shifted >= 0x20 && shifted <= 0x7e) {
            event.shifted_codepoint = (uint32_t)shifted;
        }
        /* Keep the native text, including Control-generated ASCII bytes. */
        event.text = text;
        event.text_length = (size_t)length;
        break;
    }
    }

    /* The stack-owned text remains valid for this synchronous call. */
    return boxrig_terminal_send_key(terminal, &event);
}
```

Les touches alphanumériques ordinaires sont représentées par `BOXRIG_KEY_NONE` ainsi que par les informations relatives au caractère, tandis que pour Entrée ou les touches fléchées, on spécifie la valeur correspondant à `key`. Dans le cas de Ctrl+C également, `codepoint` est `'c'` avant conversion en code de contrôle. `text` contient la chaîne de caractères renvoyée par X11, et boxrig génère les données à envoyer en combinant ces informations avec celles des modificateurs. Comme les informations du tableau de référence font défaut, `base_layout_codepoint` reste à sa valeur par défaut, soit 0.

`XLookupString()` renvoie une chaîne de caractères en Latin-1 ; par conséquent, dans cet exemple, il n'accepte pas de caractères autres qu'ASCII. De plus, l'affectation des modificateurs suppose Shift, Control, Caps Lock ainsi qu'Alt affecté à Mod1. Pour plus de détails, veuillez consulter [« Using Keyboard Utility Functions » et « Using Latin-1 Keyboard Event Functions » de la référence Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Ensuite, nous remplacerons `XSelectInput()` dans `main()` afin de recevoir également les événements de pression de touche

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

Dans la boucle d'événements, ajoutez le traitement suivant en tant qu'`else if` succédant au traitement Expose. Le traitement de terminaison basé sur le ClientMessage d'origine se poursuivra après cela

```c
else if (event.type == KeyPress) {
    const boxrig_status status =
        send_key_press(terminal, &event.xkey);

    if (status != BOXRIG_STATUS_OK) {
        fprintf(stderr, "hello-boxrig: could not send key (%d)\n", (int)status);
        goto cleanup;
    }
} else if (event.type == MappingNotify) {
    /* Keep Xlib's cached keymap up to date. */
    XRefreshKeyboardMapping(&event.xmapping);
}
```

Jusqu'à présent, les données générées à partir des saisies de touches sont accumulées dans la file d' sortie de boxrig. Comme boxrig n'effectue pas d' écho automatique, ce seul code ne fait pas afficher les caractères des touches saisies dans le terminal.

Lorsque la file d'attente de sortie est pleine, `BOXRIG_STATUS_WOULD_BLOCK` est retourné, et l'exemple à ce stade affiche une erreur puis se termine.

## Envoi des données de sortie

Étant donné que, dans le chapitre précédent, il est devenu possible d'envoyer des entrées clavier à boxrig, boxrig peut désormais préparer les données de sortie à transmettre.

Les données de sortie sont consultées sous forme de chaîne de bytes consécutifs via `boxrig_terminal_output_peek()`

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` est détenu par boxrig et n'est valide que jusqu'au prochain changement d'état de `terminal`. Lorsque le nombre d'octets reçus par la destination est passé à `boxrig_terminal_output_consume()`, ces octets sont retirés de la file d'attente dans la même proportion

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

Si vous ne pouvez pas envoyer tout le contenu d'un seul coup, seuls les octets effectivement envoyés sont supprimés, et le reste est envoyé lors de la prochaine transmission. Grâce à ce mécanisme, les données générées à partir des saisies de touches ainsi que les données de réponse aux séquences d'échappement peuvent être envoyées dans l'ordre où elles ont été générées.

Ici, comme nous n'avons pas encore lancé ni géré de processus enfant réel, nous allons simplement écrire les données à envoyer sur la sortie standard (de cette application) afin de pouvoir vérifier le fonctionnement

```c
#include <errno.h>
#include <unistd.h>

/* Writes queued bytes unchanged to the application's standard output. */
static int flush_terminal_output(boxrig_terminal *terminal)
{
    for (;;) {
        const uint8_t *bytes;
        const size_t length = boxrig_terminal_output_peek(terminal, &bytes);
        ssize_t written;

        if (length == 0) {
            return 0;
        }

        /* Retry interruptions that occurred before any bytes were written. */
        do {
            written = write(STDOUT_FILENO, bytes, length);
        } while (written == -1 && errno == EINTR);

        if (written <= 0) {
            return -1;
        }

        /* Consume only bytes that the destination actually accepted. */
        if (boxrig_terminal_output_consume(terminal, (size_t)written) !=
            BOXRIG_STATUS_OK) {
            return -1;
        }
        /* Obtain a fresh view after consume() changes the terminal state. */
    }
}
```

Veuillez ajouter ce en-tête et ces fonctions avant `main()`. La valeur de retour de `write()` correspond au nombre d'octets écrits, et la file d' sortie est consommée de ce montant. S'il reste des données, appelez à nouveau `boxrig_terminal_output_peek()` dans la boucle suivante pour les envoyer.

`EINTR`, qui correspond à une interruption par signal, est réessayé ; les autres échecs d'écriture sont renvoyés à l'appelant. Pour plus de détails, veuillez consulter la [description de `write()` dans les man-pages Linux](https://man7.org/linux/man-pages/man2/write.2.html).

Après l'achèvement des branches Expose, KeyPress, MappingNotify et ClientMessage du cycle d'événements, ajoutez le traitement suivant à la fin de `while (running)`

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

Ainsi, la chaîne de caractères générée à partir de la saisie de touches est écrite à chaque fois dans la sortie standard de l'application. Ici, on ne suppose pas de terminaison par NUL de la chaîne de caractères ; la chaîne de caractères obtenue, y compris les codes de contrôle, est transmise telle quelle.

La fenêtre de boxrig affiche toujours "Hello boxrig!", et les caractères saisis devraient être émis vers le terminal de la partie qui a lancé l'application.

## Traitement des éléments hôtes

Jusqu'à présent, nous avons mis en œuvre l'affichage d'un simple "Hello boxrig!" dans le terminal, ainsi que l'affichage des touches saisies dans la sortie standard de l'application.

Ainsi, nous avons pu construire la structure interne minimale utilisant boxrig. Dans les sections suivantes, nous améliorerons davantage l'apparence en tant que terminal.

Tout d'abord, nous ferons en sorte que le traitement des « éléments hôtes », qui n'ont pas été abordés jusqu'à présent, soit effectué.

Un élément hôte est une information destinée à influencer autre chose que les caractères texte à afficher dans le terminal. Voici quelques exemples

| Type | Contenu |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | Un code de sonnerie a été reçu. Cela provoque généralement un son bref (sonnerie, bip, etc.) sur la machine du terminal. |
| `BOXRIG_HOST_ITEM_TITLE` | Des informations permettant de modifier le titre d'une fenêtre ou d'une icône ont été reçues. |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | Un URI indiquant le répertoire courant du processus enfant a été reçu. |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | Requête de écriture de données dans le presse-papiers reçue |

En dehors de ce qui précède, il existe diverses informations sur les éléments hôtes. Ces informations sont obtenues avec `boxrig_terminal_host_item_peek()`, et les informations obtenues avec `boxrig_terminal_host_item_consume()` sont retirées de la file d'attente. Cette série de procédures est similaire à la méthode de transmission des données.

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

Les informations de l'élément hôte sont stockées dans `boxrig_host_item`. Le contenu est présenté ci-dessous (partiellement omis)

```c
typedef enum boxrig_host_item_type {
    /** Audible or visible bell request without a payload. */
    BOXRIG_HOST_ITEM_BELL = 0,
} boxrig_host_item_type;

typedef struct boxrig_host_item {
    /** Event or request kind. */
    boxrig_host_item_type type;
    /** Nonzero identifier for a request requiring completion, otherwise zero. */
    uint64_t request_id;
} boxrig_host_item;
```

Comme `BOXRIG_HOST_ITEM_BELL` ne comporte aucune information supplémentaire ni condition de détermination, il suffit de vérifier que le `type` correspond pour déterminer le moment où jouer le son de cloche. De plus, comme la cloche n'a pas besoin d'une notification de fin, la procédure est terminée si elle est consommée de la file d'attente après le traitement.

Ici, nous présentons du code qui s'exécute en générant un son d'alarme via X11

```c
/* Handles bell items without retaining any boxrig-owned view. */
static int process_host_items(
    Display *display,
    boxrig_terminal *terminal)
{
    boxrig_host_item item;

    while (boxrig_terminal_host_item_peek(terminal, &item)) {
        const uint64_t request_id = item.request_id;

        /* Handle bells and ignore unsupported host operations. */
        if (item.type == BOXRIG_HOST_ITEM_BELL) {
            (void)XBell(display, 0);
        }

        if (boxrig_terminal_host_item_consume(terminal) != BOXRIG_STATUS_OK) {
            return -1;
        }
        /* Resolve unsupported requests after consuming their items. */
        if (request_id != 0 &&
            boxrig_terminal_complete_host_request(
                terminal, request_id, BOXRIG_HOST_REQUEST_UNAVAILABLE,
                NULL, 0) != BOXRIG_STATUS_OK) {
            return -1;
        }
    }
    XFlush(display);
    return 0;
}
```

Veuillez ajouter cette fonction avant `main()`.

- `XBell(display, 0)` fait retentir une sonnerie au volume de référence défini sur le serveur X. Pour plus de détails, veuillez consulter la [description de `XBell()` dans la référence Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).
- Ici, seule la sonnerie est implémentée ; les autres types sont consommés et ignorés. Pour les requêtes nécessitant une notification de fin, la fin est notifiée comme non prise en charge.

Pour vérifier le fonctionnement, on remplace la chaîne de caractères reçue par `main()` comme suit

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

Le `\a` à la fin est le code BEL. En l'injectant dans `boxrig_terminal_feed()`, l'élément hôte de sonnerie est généré. Ensuite, veuillez ajouter le traitement juste avant `XNextEvent()` dans la boucle d'événements

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

Ainsi, lors du démarrage, « Hello boxrig! » s'affiche, et une requête pour faire sonner une fois la sonnerie est envoyée au serveur X. On peut confirmer que le code BEL ne devient pas le caractère affiché, mais est traité comme un élément d'hôte.

## Contrôle de la taille du terminal et du curseur

Dans les exemples des chapitres précédents, la taille du terminal était fixée à 80 caractères sur 25 lignes. Ici, améliorons la structure en partant du principe que la taille du terminal peut changer, puis affichons le curseur.

> L'implémentation permettant de suivre réellement la taille de la fenêtre n'a pas encore été réalisée.

boxrig traite les séquences d'échappement, les données de déplacement du curseur, ainsi que des codes spéciaux plus fondamentaux tels que le retour chariot et l'avance de ligne, et contrôle en permanence l'emplacement où le curseur doit se trouver. L'état actuel du curseur peut être obtenu via `boxrig_terminal_get_cursor()` plutôt que via les éléments hôtes. Sur la base de ces informations, le curseur est rendu sur l'affichage du terminal.

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

Les `row` et `column` de la `boxrig_cursor_view` obtenue représentent les positions des cellules, qui commencent à 0. `visible` indique si le curseur doit actuellement être affiché. Il existe également des informations sur la forme du curseur et son clignotement, mais ici, il est rendu sous forme d'un cadre rectangulaire qui ne clignote pas.

Jusqu'à présent, la taille du terminal était fixée de manière rigide à 80 caractères x 25 lignes. Nous améliorons ici le code en utilisant `boxrig_terminal_size()`, qui permet d'obtenir le nombre actuel de lignes et de caractères, afin d'utiliser la taille du terminal connue en interne par boxrig.

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

boxrig peut appliquer des règles de déplacement du curseur très précises en raison de codes spéciaux, de séquences d'échappement, etc. En effet, pour que le déplacement du curseur fonctionne correctement, il est nécessaire de connaître en permanence la taille du terminal ; il est donc préférable de faire fonctionner le système en se basant sur les informations fournies par boxrig.

Le rendu du curseur est de préférence effectué après la fin de la boucle de traitement de la zone dirty de `draw_terminal()`, juste avant le dernier `XFlush()`. Cela permet d'éviter le problème où le curseur serait effacé lors du rendu des cellules

```c
// ...

{
    size_t rows;
    size_t columns;
    boxrig_cursor_view cursor;

    boxrig_terminal_size(terminal, &rows, &columns);
    boxrig_terminal_get_cursor(terminal, &cursor);
    if (cursor.visible && cursor.row < rows && cursor.column < columns) {
        /* Draw the cursor after the cells so that their backgrounds do not erase it. */
        XDrawRectangle(
            display,
            window,
            graphics,
            (int)(cursor.column * cell_width),
            (int)(cursor.row * cell_height),
            cell_width - 1,
            cell_height - 1);
    }
}
```

En multipliant les dimensions en pixels d'une cellule par la ligne et la colonne, on détermine la position du curseur dans le même système de coordonnées que celui des caractères. Comme le cadre de `XDrawRectangle()` inclut les extrémités droite et inférieure, on soustrait 1 de la largeur et de la hauteur afin de le contenir dans une seule cellule. Pour plus de détails, veuillez consulter [« Drawing Single and Multiple Rectangles » dans la référence Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Le boxrig actuel inclut, lors du déplacement du curseur, les cellules avant et après le déplacement dans la zone dirty. Étant donné que le traitement de rendu des chapitres précédents efface le cadre précédent, puis dessine le cadre à la position actuelle, il n'est pas nécessaire que l'application conserve la position précédente du curseur.

Même lorsque vous devez refléter le déplacement du curseur, vous insérez les données reçues dans `boxrig_terminal_feed()` avant d'appeler `draw_terminal()`. Il n'est pas nécessaire d'interpréter les codes de contrôle côté application ni de calculer directement la position du curseur.

Ensuite, nous allons également créer la fenêtre en nous basant sur la taille actuelle du terminal. Veuillez remplacer la partie `window = XCreateSimpleWindow(...)` dans `main()` par ce qui suit

```c
{
    size_t rows;
    size_t columns;

    /* Use the created terminal's dimensions for the initial window size. */
    boxrig_terminal_size(terminal, &rows, &columns);
    window = XCreateSimpleWindow(
        display,
        RootWindow(display, screen),
        0,
        0,
        (unsigned int)columns * cell_width,
        (unsigned int)rows * cell_height,
        0,
        BlackPixel(display, screen),
        WhitePixel(display, screen));
}
```

Ainsi, même si vous modifiez `config.rows` et `config.columns` des paramètres initiaux, il n'est pas nécessaire de modifier le code de création de la fenêtre. Les positions de rendu des caractères et du curseur, ainsi que la zone d'affichage lors de la création, sont déterminées en fonction du nombre de cellules et des dimensions en pixels du même terminal.

Pour la vérification du fonctionnement, modifiez par exemple la chaîne de caractères reçue comme suit

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

boxrig traite le saut de ligne et le retour arrière. La deuxième ligne affiche « Next lin! ». Le cadre du curseur apparaît dans la cellule suivante, à la ligne 1 et à la colonne 9 en comptant à partir de 0. Le code de la section précédente doit toujours déclencher la sonnerie à la réception du BEL final.

## Adapter à la modification de la taille de la fenêtre

Lorsqu'on modifie la taille d'une fenêtre, dans les émulateurs de terminal courants, on n'ajuste pas la taille de police du terminal, mais on augmente ou diminue le nombre de caractères par ligne du terminal. L'application décrite dans ce guide envisagera également de reproduire ce comportement.

> Inversement, la mise en œuvre de la proposition consistant à modifier la taille de la police est également possible.

Lors de la modification de la taille d'une fenêtre, il est nécessaire de faire correspondre la zone d'affichage définie par le système de fenêtres, le nombre de cellules de boxrig et le contenu réellement rendu. Si l'on demande à nouveau la taille de la fenêtre à partir du résultat de la conversion de la zone d'affichage en unités de cellules, les actions de l'utilisateur et les demandes de l'application peuvent entrer en conflit, ce qui peut entraîner des allers-retours de taille.

Selon l'environnement d'exécution, le lieu où la taille est déterminée ainsi que le moment du rendu diffèrent également. Comme cela est probablement plus complexe que vous ne le pensez, nous indiquons ici aussi les différences observées dans d'autres environnements

| Environnement | Points d'attention |
| :--- | :--- |
| X11 | Le gestionnaire de fenêtres reçoit les dimensions internes définitives via `ConfigureNotify`. Comme il peut y avoir des pixels excédentaires insuffisants pour la largeur de la cellule, les dimensions réelles sont acceptées et le rendu est effectué. |
| GTK 3 | L'allocation d'espace aux widgets et la notification du rendu s'effectuent séparément. Si l'on commence à attendre le rendu après une modification d'allocation, on peut manquer un rendu déjà terminé, ce qui peut retarder la mise à jour du contenu. |
| GTK 4 | Les hints geometry présents dans GTK 3 ainsi que `gtk_window_resize()` ont été supprimés. Si l'on tente de corriger à chaque fois les dimensions allouées au niveau de chaque cellule, il est facile de créer une boucle infinie de demandes de modification de taille. |
| Win32 | Pour les déplacements et modifications de taille interactifs, on entre dans une boucle de messages modaux dédiée. Si l'on confie les mises à jour uniquement à la boucle d'événements normale, le rendu pendant l'opération sera retardé, et cela peut également entrer en conflit avec des demandes de modification de taille provenant d'une autre voie. |

> Veuillez noter que la taille occupée par une cellule est normalement influencée par la taille (en pixels) de la police utilisée. Ce guide part du principe que la police utilisée est limitée à un seul type, que la police est à empattement fixe (fixed-pitch) et que la taille de la police n'est pas modifiée lors de l'affichage.

Dans ce guide, la largeur et la hauteur internes reçues via `ConfigureNotify` sont divisées par les dimensions de la cellule utilisant une police fixe afin de déterminer le nombre de lignes et le nombre de caractères. Les décimales sont tronquées, et la partie excédentaire est traitée comme l'arrière-plan de la fenêtre. Ce nombre de cellules est transmis à `boxrig_terminal_resize()`, puis le rendu des cellules et du curseur après modification est effectué. En ne créant pas de traitement qui appelle `XResizeWindow()` en réponse à cette notification, on évite une boucle de demandes de modification de taille.

`boxrig_terminal_resize()` est une API publique permettant de modifier le nombre de lignes et le nombre de caractères

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

Le nombre de lignes et le nombre de caractères doivent tous deux être spécifiés comme étant supérieurs ou égaux à 1. Comme les chaînes de caractères de l'écran habituel sont réorganisées à partir des informations de saut de ligne et de retour à la ligne, la vue de la cellule avant modification n'est pas conservée jusqu'après la redimensionnement. En cas d'échec, une erreur est retournée et, dans cet exemple, le rendu est interrompu sans se poursuivre.

Veuillez ajouter les fonctions suivantes avant `main()`

```c
/* Fits the terminal grid to the actual X11 window dimensions. */
static int resize_terminal(
    Display *display,
    Window window,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height,
    unsigned int width,
    unsigned int height)
{
    size_t rows;
    size_t columns;
    size_t current_rows;
    size_t current_columns;
    unsigned int grid_width;
    unsigned int grid_height;

    if (width == 0 || height == 0 || cell_width == 0 || cell_height == 0) {
        return -1;
    }

    /* Floor partial cells, keeping a minimum grid of one cell. */
    rows = height / cell_height;
    columns = width / cell_width;
    if (rows == 0) {
        rows = 1;
    }
    if (columns == 0) {
        columns = 1;
    }

    boxrig_terminal_size(terminal, &current_rows, &current_columns);
    if (rows != current_rows || columns != current_columns) {
        if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK) {
            return -1;
        }
    }

    /* Erase old glyphs in the strips outside the new complete-cell grid. */
    grid_width = (unsigned int)columns * cell_width;
    grid_height = (unsigned int)rows * cell_height;
    if (grid_width < width) {
        XClearArea(
            display, window, (int)grid_width, 0,
            width - grid_width, height, False);
    }
    if (grid_height < height) {
        XClearArea(
            display, window, 0, (int)grid_height,
            width, height - grid_height, False);
    }

    /* Pixel dimensions may change even when the cell count stays the same. */
    boxrig_terminal_invalidate(terminal);
    return 0;
}
```

Le core n'est redimensionné que lorsque le nombre de cellules change, mais le rendu est effectué même lorsque le nombre de cellules reste identique. En supprimant les parties excédentaires aux extrémités droite et inférieure, on empêche également les caractères d'avant la réduction de rester en dehors de la cellule. Lorsque la fenêtre est plus petite qu'une seule cellule, le nombre de cellules du core est maintenu à 1 ou plus, et les parties qui ne tiennent pas sur l'écran sont confiées au découpage X11.

Ensuite, veuillez remplacer `XSelectInput()` dans `main()` par ce qui suit

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

L'ajout de `StructureNotifyMask` permet de recevoir `ConfigureNotify` pour la fenêtre cible. Dans la boucle d'événements, ajoutez la branche suivante avant le traitement de fin de ClientMessage

```c
else if (event.type == ConfigureNotify &&
         event.xconfigure.window == window &&
         event.xconfigure.width > 0 && event.xconfigure.height > 0) {
    if (resize_terminal(
            display,
            window,
            terminal,
            cell_width,
            cell_height,
            (unsigned int)event.xconfigure.width,
            (unsigned int)event.xconfigure.height) == -1 ||
        draw_terminal(
            display,
            window,
            graphics,
            font,
            terminal,
            cell_width,
            cell_height) == -1) {
        fprintf(stderr, "hello-boxrig: could not resize terminal\n");
        goto cleanup;
    }
}
```

Les notifications dans une fenêtre distincte ainsi que les notifications ne possédant pas de dimensions positives ne sont pas prises en compte ; le rendu est effectué après la réussite de la modification du core. Comme `ConfigureNotify` se produit également lors du déplacement d'une fenêtre, le fait de pouvoir omettre le repositionnement lorsque le nombre de cellules est identique est également utile. Pour plus de détails sur les dimensions internes et le contenu des notifications, veuillez consulter [« ConfigureNotify Events » de la référence Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Lorsque vous élargissez ou rétrécissez la fenêtre exécutée, le saut de ligne et la position du curseur devraient s'adapter au nouveau nombre de lignes et de caractères.

> Par ailleurs, pour une synchronisation complète du rendu, une modification du DPI ou une modification de la taille de police destinées à GTK ou à Win32, il est conseillé de se référer à l'implémentation de boxrig UI.

## Se connecter à un processus enfant

boxrig core est une bibliothèque entièrement autonome. Non seulement l'affichage du terminal et les entrées de l'utilisateur, mais aussi le fait que les cibles d'entrée/sortie vers le terminal ne soient pas limitées aux processus enfants devrait être compréhensible à partir de l'implémentation présentée jusqu'à présent.

Par exemple, il est possible d'effectuer l'envoi et la réception de données pour une connexion directe au socket TCP, ou encore de l'associer à un périphérique tel qu'un port série.

Ici, nous nous connectons enfin à un processus enfant et vérifions qu'il peut être utilisé comme terminal émulateur.

> La connexion à un processus enfant n'entre pas dans le cadre de cet guide, mais elle est présentée ici car elle est nécessaire pour l'explication du chapitre suivant.

Dans un environnement POSIX, unPTY (pseudo-terminal) est utilisé pour la connexion avec un processus enfant. UnPTY est un ensemble composé du côté maître, sur lequel l'application lit et écrit, et du côté esclave, qui apparaît comme un terminal au processus enfant. Lorsque l'entrée standard, la sortie standard et l'erreur standard du processus enfant sont connectées au côté esclave, il est possible d'échanger des données bidirectionnellement via le côté maître. Contrairement à un pipe ordinaire, le processus enfant peut également utiliser le traitement des entrées en tant que terminal ainsi que l'obtention de la taille.
Pour plus de détails, veuillez consulter [la description de PTY dans les man-pages Linux](https://man7.org/linux/man-pages/man7/pty.7.html).

```mermaid
flowchart LR
    key["Entrée clavier X11"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"Données de sortie"| session["Entrées et sorties de session"]
    session -->|"Écriture côté maître"| pty[PTY]
    pty -->|"Lecture côté esclave<br/>Entrée standard"| child["Processus enfant"]
    child -->|"Écriture côté esclave<br/>Sortie standard et sortie d’erreur"| pty
    pty -->|"Lecture côté maître"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"Cellules et zones à redessiner"| draw["Rendu X11"]
    core -->|"Événements et requêtes pour l’hôte"| host["Gestion de la sonnerie et autres événements"]
```

Dans cet exemple, on lance `/bin/sh -i`. Afin de réduire la partie de connexion, on utilise `libboxrig-posix` et `libboxrig-session`, qui sont les bibliothèques publiques de boxrig. Il s'agit de bibliothèques distinctes du core, chargées du démarrage du PTY et des E/S non bloquantes. `boxrig_session_dispatch()` insère la chaîne de bytes reçue du PTY dans le core, et envoie les données de sortie du core vers le PTY.
Cette fonction effectue également le traitement consistant à conserver les entrées qui n'ont pas pu être entièrement insérées, puis à les consommer de la file d' sortie uniquement pour la partie qui a pu être transmise via une écriture partielle.

Tout d'abord, avant toutes les `#include` du fichier source, veuillez ajouter la définition suivante. Il s'agit d'une définition permettant d'activer les déclarations de l'API POSIX

```c
#define _POSIX_C_SOURCE 200809L
```

Nous ajouterons également l'en-tête

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

La chaîne de caractères fixe `message` de `main()` ainsi que `consumed`, qui reçoit sa quantité injectée, deviennent inutiles et seront donc supprimés. Veuillez remplacer le traitement d'initialisation qui regroupait jusqu'à présent `boxrig_terminal_create()` et `boxrig_terminal_feed()` par le suivant

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

Ajoutez une variable initialisée à NULL à l'emplacement des autres variables de ressources de `main()`. De cette manière, même en cas d'échec de l'initialisation en cours de route, il sera possible de libérer les ressources avec la `cleanup` existante

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

Après avoir créé une fenêtre X11, ajoutez ce qui suit juste avant la boucle d'événements

```c
{
    char *arguments[] = { "/bin/sh", "-i", NULL };
    boxrig_session_config session_config = boxrig_session_config_default();
    size_t rows;
    size_t columns;

    boxrig_terminal_size(terminal, &rows, &columns);
    if (boxrig_posix_pty_spawn(arguments, "dumb", rows, columns, &pty) == -1 ||
        boxrig_posix_pty_session_create(
            terminal, pty, &session_config, &session) != BOXRIG_SESSION_OK) {
        fprintf(stderr, "hello-boxrig: could not connect child process\n");
        goto cleanup;
    }
}
```

`boxrig_posix_pty_spawn()` crée un PTY et un processus enfant, et configure le côté master en mode non bloquant. La taille initiale reçoit le nombre de lignes et le nombre de caractères du core. Le `TERM` du processus enfant est défini sur `dumb` en fonction de la fonction d'affichage traitée dans cet exemple. La session emprunte `terminal` et `pty` ; il ne faut donc pas les libérer avant la session.

Ensuite, veuillez supprimer `flush_terminal_output()` qui écrivait dans la sortie standard, ainsi que l'appel situé à la fin de la boucle d'événements. L'envoi sera alors géré par la session.

La fonction `XNextEvent()` précédente attendait l'arrivée d'un événement X11. Afin de traiter également le cas où seul le flux de sortie du processus enfant arrive, nous modifions le comportement pour attendre conjointement la connexion X11 et lePTY à l'aide de `poll()`. Remplacez la portion allant du début de `while (running)` jusqu'à `XNextEvent()` par ce qui suit. Les branches suivantes pour Expose, KeyPress, MappingNotify, ConfigureNotify et ClientMessage, ainsi que les parenthèses fermant la boucle, restent inchangées

```c
uint32_t ready = BOXRIG_SESSION_READY_NONE;

while (running) {
    XEvent event;
    boxrig_session_dispatch_result dispatched;
    boxrig_host_item item;
    uint32_t interests;
    bool had_host_items;
    bool retry_input;
    int timeout;
    struct pollfd descriptors[2] = {
        { XConnectionNumber(display), POLLIN, 0 },
        { boxrig_posix_pty_descriptor(pty), 0, 0 }
    };

    /* Retained input is retried even when ready is NONE. */
    if (boxrig_session_dispatch(session, ready, &dispatched) != BOXRIG_SESSION_OK) {
        fprintf(stderr, "hello-boxrig: could not exchange terminal data\n");
        goto cleanup;
    }
    had_host_items = boxrig_terminal_host_item_peek(terminal, &item);
    if (process_host_items(display, terminal) == -1 ||
        draw_terminal(
            display, window, graphics, font,
            terminal, cell_width, cell_height) == -1) {
        fprintf(stderr, "hello-boxrig: could not process terminal results\n");
        goto cleanup;
    }
    if (dispatched.peer_closed) {
        break;
    }

    interests = boxrig_session_interests(session);
    if ((interests & BOXRIG_SESSION_INTEREST_READ) != 0) {
        descriptors[1].events |= POLLIN;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) != 0) {
        descriptors[1].events |= POLLOUT;
    }

    /* Retry after capacity was freed; otherwise wait for PTY writability. */
    retry_input = (interests & BOXRIG_SESSION_INTEREST_DISPATCH) != 0 &&
        (!dispatched.core_blocked || had_host_items ||
         dispatched.transport_bytes_written != 0);
    timeout = XPending(display) > 0 || retry_input ? 0 : -1;
    ready = BOXRIG_SESSION_READY_NONE;
    if (poll(descriptors, 2, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        perror("hello-boxrig: poll");
        goto cleanup;
    }
    if ((descriptors[0].revents & (POLLERR | POLLHUP | POLLNVAL)) != 0 ||
        (descriptors[1].revents & POLLNVAL) != 0) {
        fprintf(stderr, "hello-boxrig: connection is unavailable\n");
        goto cleanup;
    }
    /* Read remaining bytes before treating a PTY hangup as EOF. */
    if ((descriptors[1].revents & (POLLIN | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_READ;
    }
    if ((descriptors[1].revents & (POLLOUT | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_WRITE;
    }

    /* Xlib may already have queued events even when its descriptor is quiet. */
    if (XPending(display) == 0) {
        continue;
    }
    XNextEvent(display, &event);
```

`ready` indique à la session, dans la boucle suivante, que l'écriture et la lecture sont devenues possibles après l'attente immédiatement précédente. L'attente d'une écriture n'a lieu que lorsque des données sont présentes dans la file d'écriture. Si les données reçues sont bloquées au niveau du core, une nouvelle tentative est effectuée après qu'un espace libre s'est créé, par la consommation ou l'envoi d'éléments hôtes. Si aucun espace libre n'est disponible, l'opération attend la notification d'écriture possible du PTY afin d'éviter de monopoliser le CPU en répétant la même entrée. Comme la session impose également une limite au volume de données reçues traitées à la fois, elle peut traiter les événements X11 même en présence d'une sortie continue de processus enfants.

De plus, si des événements subsistent dans Xlib, il n'attend pas ; si `XPending()` est égal à 0, il n'appelle pas `XNextEvent()`. Pour plus de détails sur l'attente et la file d'événements, veuillez consulter la [description de `poll()` dans les man-pages Linux](https://man7.org/linux/man-pages/man2/poll.2.html) ainsi que la section « Event Queue Management » de la [documentation Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Immédiatement après `cleanup:`, ajoutez le traitement de libération suivant

```c
/* Release the borrower before its terminal and PTY. */
boxrig_session_destroy(session);
if (pty != NULL) {
    int child_status;

    /* Stop the direct child before waiting for its termination. */
    (void)kill(boxrig_posix_pty_child(pty), SIGKILL);
    if (boxrig_posix_pty_wait(pty, &child_status) == -1) {
        perror("hello-boxrig: could not reap child process");
        result = 1;
    }
    boxrig_posix_pty_destroy(pty);
}
```

Cet exemple arrête le processus enfant direct à l'arrêt, récupère son état de terminaison, puis libère lePTY. Pour plus de détails sur la cible de `kill()` et les signaux, veuillez consulter [la description des man-pages Linux](https://man7.org/linux/man-pages/man2/kill.2.html). Ensuite, le traitement de libération des ressources X11 existantes et du core se poursuit.

Dans le Makefile, veuillez remplacer la définition de `LIBBOXRIG` ainsi que la règle créant son archive par ce qui suit. Ajoutez également `-lutil` pour utiliser PTY sous Linux

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

Les règles de lien existantes de `hello-boxrig` peuvent utiliser cette variable telle quelle. Lorsque vous la compilez et la lancez, le prompt du shell s'affiche dans la fenêtre. Si vous saisissez `printf 'Hello boxrig!\n'` et appuyez sur Entrée, la sortie du processus enfant s'affiche, et la fenêtre se ferme également avec `exit`. La fenêtre peut aussi être fermée par une action de fermeture.

## Notifier la taille du terminal au processus enfant

Nous avons expliqué dans un chapitre précédent que boxrig gère la taille du terminal en interne. Ici, nous utilisons ces informations pour pouvoir notifier la taille du terminal au PTY du processus enfant, afin que celui-ci puisse suivre les modifications de fenêtre.

Pour le PTY, le nombre de lignes et le nombre de caractères sont enregistrés séparément du core. Comme la taille du PTY ne change pas même si le core est redimensionné, il est nécessaire de définir les mêmes valeurs pour le nombre de lignes et le nombre de caractères dans le PTY également. Le processus enfant peut récupérer cette taille et l'utiliser pour l'agencement du prompt et le redessin de l'écran.

La fonction `boxrig_posix_pty_resize()` de la bibliothèque de connexion POSIX est une API publique permettant de définir la taille d'un PTY

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

Sur Linux, cette fonction utilise `ioctl(TIOCSWINSZ)`. Lorsque la taille du PTY change, le noyau envoie `SIGWINCH` au groupe de processus en premier plan de ce terminal. Par conséquent, il n'est pas nécessaire d'envoyer séparément un signal de l'application vers un processus enfant. Pour plus de détails, veuillez consulter la description de `TIOCSWINSZ` dans les [man-pages Linux](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).
Le fait de procéder réellement à un nouveau rendu dépend du processus enfant, et tous les programmes ne réagissent pas à la modification de taille.

Veuillez ajouter un PTY aux arguments de `resize_terminal()` que vous avez créés au chapitre précédent

```c
static int resize_terminal(
    Display *display,
    Window window,
    boxrig_terminal *terminal,
    boxrig_posix_pty *pty,
    unsigned int cell_width,
    unsigned int cell_height,
    unsigned int width,
    unsigned int height)
```

On remplace par ce qui suit la partie de cette fonction qui récupère la taille actuelle de core et la redimensionne

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

`boxrig_terminal_size()` compare avec la taille actuelle et ne met à jour que le core et le PTY en cas de modification. La valeur transmise au PTY n'est pas une dimension en pixels, mais le nombre de lignes et de caractères adoptés pour le core. Si l'une des deux opérations échoue, l'exécution se termine avec le traitement des erreurs de l'appelant existant. Comme les modifications du core et du PTY ne peuvent pas être annulées en bloc, le traitement ne se poursuit pas tant que les tailles ne concordent pas.

Dans la branche ConfigureNotify, on ajoute également `pty` à l'appel à `resize_terminal()`. Veuillez utiliser tel quel l'appel à `draw_terminal()` et le traitement des erreurs du chapitre précédent

```c
resize_terminal(
    display,
    window,
    terminal,
    pty,
    cell_width,
    cell_height,
    (unsigned int)event.xconfigure.width,
    (unsigned int)event.xconfigure.height)
```

Lorsque vous exécutez `stty size` dans le shell lancé, le nombre de lignes et le nombre de caractères enregistrés dans le PTY sont affichés. Redimensionnez la fenêtre, puis exécutez à nouveau la commande, et vérifiez que cette valeur suit le nombre de cellules de la zone d'affichage.

Avec la vérification via `stty size`, il est possible de consulter le résultat de la notification de la taille, sans dépendre de la fonction de rendu à nouveau du processus enfant. Le fait que le shell mette à jour l'affichage en réponse à un changement de taille dépend de l'implémentation de ce shell ou de ses fonctionnalités d'édition de ligne.

Lorsque vous exécutez un programme qui utilise l'intégralité de l'écran, tel que `vim`, veuillez définir la variable d'environnement `TERM` sur un identifiant indiquant la fonction de contrôle d'écran prise en charge par le terminal. Dans cet exemple, nous modifions le deuxième argument de `boxrig_posix_pty_spawn()`, qui lance le processus enfant, de `"dumb"` à `"xterm"`. Cet argument est défini dans `TERM` du processus enfant et est également transmis à Vim lancé depuis le shell.
`xterm` fait l'objet du [profil de compatibilité du core](../compatibility.md), mais le traitement de rendu de cet exemple reste limité aux caractères ASCII et à l'affichage simple du curseur.

`TERM` est une information permettant à Vim d'obtenir, depuis terminfo ou d'autres sources, les séquences de contrôle utilisées pour le déplacement du curseur, l'effacement de l'écran, etc. L'annonce du changement de taille est effectuée par la mise à jour duPTY mentionnée précédemment et par `SIGWINCH`. Après avoir reçu cette annonce, Vim obtient le nouveau nombre de lignes et de caractères, puis met à jour l'écran en fonction de la zone d'affichage. Pour plus de détails, veuillez consulter [Description des informations de terminal de Vim](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) et [Traitement du changement de taille pour Unix](https://github.com/vim/vim/blob/master/src/os_unix.c).

> Veuillez noter qu'une application CLI complète comme `vim` comporte d'autres codes de contrôle et séquences d'échappement qu'il faut également prendre en charge. Pour les implémenter, il est conseillé de commencer par compléter le traitement des éléments hôtes manquants.

## Améliorations supplémentaires

Avec l'implémentation jusqu'à présent, un terminal a été créé qui redirige la sortie du processus enfant vers boxrig et envoie vers le processus enfant les données générées à partir des saisies de clavier. La modification de la taille de la fenêtre se reflète également dans la zone d'affichage du core et dans le PTY du processus enfant.

Avec cela, l'explication de ce guide est terminée. Merci pour votre travail.

Si vous souhaitez vous attaquer à des améliorations supplémentaires, il existe les défis suivants. Il serait préférable d'implémenter de manière incrémentale les fonctionnalités dont vous avez besoin.

| Fonctionnalité | Aperçu de la mise en œuvre |
| :--- | :--- |
| Affichage des caractères Unicode | Remplacer le traitement qui ne rend qu'un seul caractère ASCII par un rendeur capable de gérer des chaînes de caractères UTF-8 de longueur connue. Gérer également les caractères composés, les caractères à largeur complète et les substitutions de police, en tenant compte de `column_width` et de `continuation` afin d'éviter de redessiner le même caractère. |
| Couleurs et décorations de caractères | Répercuter dans le rendu les valeurs `foreground`, `background`, `attributes`, etc. de la cellule. Résoudre les couleurs d'index via la palette et les couleurs par défaut via les API d'obtention de dynamic color, en traitant d'abord progressivement la couleur d'arrière-plan puis la couleur du texte. |
| Saisie de clavier et IME | Récupère les informations sur les caractères et les modificateurs à partir de la carte des touches, et gère également les touches, la répétition et le relâchement omis dans l'exemple actuel. Insère la chaîne de caractères UTF-8 validée par l'IME, et gère également l'emplacement d'affichage de la chaîne en cours de modification ainsi que des suggestions |
| Souris et focus | Convertit les événements de la fenêtre en coordonnées de cellule ou en état de focus, et les transmet à `boxrig_terminal_send_mouse()` et `boxrig_terminal_send_focus()`. Les données de rapport de focus et de souris sont générées en fonction du mode activé par le processus enfant |
| Retour arrière de défilement | Récupère le nombre de lignes conservé par `boxrig_terminal_scrollback_rows()` et applique les opérations de la molette ou de la barre de défilement à `boxrig_terminal_set_viewport_offset()`. Redessine les cellules après que la zone d'affichage a été modifiée |
| Sélection, copie, collage | Ajoute la sélection de chaînes de caractères au moyen de la souris ainsi que l'interaction avec le presse-papiers. Le collage s'effectue via les procédures de début, de données et de fin de `boxrig_terminal_send_paste()`. Pour obtenir une sélection ou une chaîne de caractères, les API publiées du [guide de boxrig UI](./step-by-step-ui.md) peuvent également être utilisées |
| Élément hôte autre que la sonnerie | Implémenter d'abord la modification du titre, puis étendre la prise en charge au presse-papiers, aux notifications, etc. Utiliser la charge utile en respectant sa longueur et sa durée de validité ; pour les requêtes dont `request_id` est différent de 0, notifier l'achèvement une seule fois via `boxrig_terminal_complete_host_request()` après consommation |
| Forme du curseur et clignotement | En fonction de `boxrig_cursor_view.shape`, on dessine différemment un bloc, un soulignement ou une barre verticale. Lorsque `blinking` est activé, on commute l'affichage dans la boucle d'événements ; lors de la suppression du curseur, on restaure l'affichage de la cellule située en dessous. |
| Image conservée et moment du rendu | On conserve le résultat du rendu séparément de la fenêtre, et dans Expose, on réaffiche l'image conservée. Tant que `boxrig_terminal_synchronized_output()` est activé, on maintient l'affichage précédent sans consommer la zone dirty, et le traitement des données reçues ainsi que des éléments hôtes se poursuit. |

De plus, le code d'exemple `boxrig_term` est un exemple implémenté de manière exhaustive en utilisant boxrig core, et il met en œuvre des fonctionnalités plus complexes que celles implémentées dans ce guide. Si vous le consultez après avoir compris le guide, vous pourrez approfondir votre compréhension.

---

## Annexe : terminal simplifié terminé

Le code source ayant implémenté toutes les modifications jusqu'à présent est [simple_core_term.c](../../ja/step-by-step/simple_core_term.c). Il peut être compilé à l'aide du [Makefile](../../ja/step-by-step/Makefile) situé dans le même répertoire que le code source.

Exécutez ce qui suit au niveau de la racine du répertoire

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
