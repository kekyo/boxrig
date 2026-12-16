# Implementar una aplicación de terminal sencilla (core)

[English](../../en/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md)

La biblioteca boxrig core realiza el análisis y la interpretación de secuencias de bytes, necesarios al implementar aplicaciones de terminal. boxrig cuenta con boxrig UI como biblioteca de nivel superior. A continuación, se muestran brevemente las diferencias

- boxrig core: Es una biblioteca que realiza el análisis y la interpretación de cadenas de bytes. Es extremadamente neutral y no tiene dependencias externas. Gracias a este alto grado de independencia, también puede reutilizarse con dispositivos y entornos que boxrig no admite de forma estándar. Sin embargo, no realiza en absoluto operaciones sobre dispositivos de visualización o entradas específicos, ni sobre el texto que se transmite a través de ellos; dichas operaciones deben implementarse por el usuario.
- boxrig UI: es una biblioteca reutilizable que utiliza boxrig core para realizar el renderizado y la recepción de entrada mediante dispositivos de entrada/salida específicos. Se ha publicado una API que permite controlar widgets X11 y controles Win32 con una implementación mínima, y está diseñada para integrarse fácilmente en tu aplicación.

Esta guía es material de aprendizaje para implementar de forma gradual una aplicación de terminal que funcione en un entorno X11 a partir de la API pública de boxrig core. Como se muestra anteriormente, al utilizar directamente boxrig core se requieren operaciones de nivel muy bajo, por lo que no es adecuado para desarrolladores comunes. Si deseas incorporar funcionalidades de terminal a una aplicación, te recomendamos consultar primero la [guía para boxrig UI](./step-by-step-ui.md).

El público objetivo son desarrolladores que comprenden el lenguaje C (C99).

A partir de ahora, salvo que sea necesario hacer una distinción especial, nos referiremos a boxrig core simplemente como "boxrig".

---

## Fundamentos de boxrig y flujo de datos general

boxrig se gestiona mediante una estructura opaca denominada `boxrig_terminal`. Esta se genera con `boxrig_terminal_create()` y se asocia al control del procesamiento del terminal.

En la función `boxrig_terminal_feed()`, al introducir los datos recibidos (por ejemplo, la salida estándar de un proceso hijo), estos se procesan y se devuelven los siguientes resultados múltiples

| Tipo de resultado | Contenido |
| :--- | :--- |
| Celda o área dirty | Son datos relacionados con el renderizado de caracteres. Una celda representa un área que corresponde a un carácter del área de visualización, y en ella se indican el código y los atributos del carácter. El área dirty indica el rango cuya visualización está desactivada y para el cual se ha determinado que es necesario volver a renderizar. |
| Elemento host | Son datos relacionados con las funciones que deben ejecutarse en el terminal. Por ejemplo, corresponden al contenido de códigos especiales o secuencias de escape, y constituyen instrucciones que generan efectos especiales en el terminal. |
| Datos de salida | Son otros datos que no se han interpretado. Típicamente, se envían a la entrada estándar del proceso hijo y se tratan como información de una entrada de tecla válida. Se aplica a cadenas de texto sin efectos especiales, como "ABC". |

Además, también es necesario introducir los datos que deben enviarse (datos de interacción). Esto se utiliza en funciones como `boxrig_terminal_send_*()` para el procesamiento de renderizado correspondiente a la entrada de teclas, entre otros, así como para la generación de datos de salida.

Puede que pienses que los datos de envío bastaría con enviarlos directamente al destino, pero dado que algunas secuencias de escape requieren interpretar los datos de envío y responder a ellos, o bien necesitan devolver parte de los datos de envío como datos de salida, también es necesario pasar siempre los datos de envío por boxrig.

A continuación, se muestra un esquema sencillo

```mermaid
flowchart LR
    received["Proceso hijo<br/>Salida estándar"] --> receiver[boxrig]
    receiver["Datos recibidos<br/>Lo implementas tú"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["Teclado de X11<br/>Lo implementas tú"] -->|"boxrig_terminal_send_key()"| core
    core -->|"Celdas o regiones por redibujar"| renderer["Código del renderizador<br/>Lo implementas tú"]
    renderer --> window["Ventana X11"]
    core -->|"Eventos y solicitudes al anfitrión"| control["Control del terminal<br/>Lo implementas tú"]
    core -->|"Datos de salida"| sender["Envío de datos<br/>Lo implementas tú"]
    sender --> target["Proceso hijo<br/>Entrada estándar"]
```

### Parte central del procesamiento de inserción de datos

Primero, explicaremos cómo introducir datos en boxrig. A continuación se muestra la declaración de `boxrig_terminal_feed()`

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes` y `length` indican los datos de entrada que deben proporcionarse. `boxrig_terminal_feed()` es síncrono. La entrada se puede dividir en cualquier límite de bytes. Si el valor de retorno es `BOXRIG_STATUS_WOULD_BLOCK`, será necesario volver a intentar los mismos bytes desde la posición no consumida a la que apunta `consumed_out` en la siguiente llamada.

> boxrig necesita manejar simultáneamente los datos recibidos (salida estándar desde un proceso hijo), los datos de interacción (entrada de teclas, etc.) y los datos enviados (entrada estándar del proceso hijo); por lo tanto, tenga cuidado de no confundirlos.

La inserción de datos de interacción se realiza mediante funciones como `boxrig_terminal_send_*()`. A continuación se muestra `boxrig_terminal_send_key()`, que se utiliza para insertar datos de entrada de teclado

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

Aquí aún no se detallan los aspectos, pero si se produce una interacción con el usuario, al llamar a una función como esta se puede introducir en boxrig los datos relacionados con dicha interacción.

### Interpretar la salida de boxrig

boxrig no notifica los resultados del procesamiento mediante callbacks. Después de introducir los datos, se obtienen los tipos de resultados necesarios de cada función.

Normalmente, el terminal realiza el renderizado en el sistema de ventanas, pero la información sobre los caracteres que deben renderizarse se puede obtener de las "celdas".

Se puede considerar que un terminal está repleto de celdas definidas por el número de líneas y el número de caracteres. Por ejemplo, en el caso de un terminal de 80 caracteres x 25 líneas, existen 2000 celdas, y cada una de ellas contiene datos de caracteres y sus decoraciones.

Si se va a realizar el renderizado a partir de la información de las celdas, se puede considerar un método sencillo que consiste en obtener toda la información de estos grupos de celdas y realizar el renderizado a partir de ella. `boxrig_terminal_get_cell()` permite implementar fácilmente algo así

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

Con `row` y `column` se puede consultar la información de la celda en la posición especificada. La `boxrig_cell_view` obtenida contiene la cadena UTF-8 que se mostrará, el ancho de la celda, el color, los adornos, etc. Estos datos son una vista de solo lectura propiedad de boxrig y permanecen válidos hasta que se modifique el estado de `terminal` a continuación. `boxrig_cell_view` es una estructura como la siguiente (parte omitida)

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

También contiene diversos tipos de información de atributos, pero basta con comprender que en la celda se almacena este tipo de información. En otras palabras, si se obtiene la información de cada celda de 80 caracteres por 25 líneas y, al mismo tiempo, se realiza el renderizado de caracteres en la superficie de renderizado de X11, se podrá mostrar la pantalla del terminal.

> Si se utilizan los datos del área dirty, se puede lograr un renderizado más eficiente, pero aquí aún no se tratará el área dirty. Tampoco se tratarán aún los datos de salida (los datos que deben enviarse al proceso hijo).

## Implementación de la primera versión

Ya está listo para usar boxrig. La primera versión consiste en renderizar y mostrar en el terminal la cadena especificada "Hello boxrig!".

Esta es una implementación de una aplicación X11 muy simple que ni siquiera inicia un proceso hijo, ni realiza transmisiones ni recepciones, y que no acepta ninguna interacción; sin embargo, con esto se podrá comprender el flujo general.

Guarde el siguiente código como `simple_core_term.c`.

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

> El hecho de que el código anterior, en particular `boxrig_terminal_feed()`, solo se haya llamado una vez, es una implementación muy extraña. Si se considera un terminal real, es necesario introducir repetidamente con `boxrig_terminal_feed()` los datos de salida de procesos hijos consecutivos, así como las pulsaciones de teclas del usuario. Ten en cuenta que, al tratarse del primer ejemplo de implementación de esta guía, se ha simplificado de forma extrema.

> Tenga en cuenta también que se ignoran casi por completo las innumerables funciones que se esperan de un terminal. Por ejemplo, es posible que se haya dado cuenta de que, tal como está, no se puede admitir la visualización multilingüe, ni adaptarse al tamaño de la ventana, entre otras cosas.

Para compilar, se requiere una referencia a `boxrig/terminal.h` y el enlace con `libboxrig.a`. A continuación, se muestra un ejemplo de Makefile sencillo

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

## Renderizado eficiente de celdas

En la primera versión, la visualización se realizaba mediante una estrategia muy simple: enumerar todas las celdas y renderizarlas en la pantalla del terminal.

Esto es suficiente como método de visualización del terminal, pero incluso si solo se modifica un único carácter en el terminal, en un formato de 80 columnas y 25 líneas se renderizarán 2000 celdas cada vez, lo que genera una alta carga de renderizado. En los usos típicos del terminal, se supone que cada carácter que escribe el usuario se refleja en la visualización en cada ocasión, por lo que la experiencia de escritura se vuelve muy deficiente.

En principio, debería bastar con realizar el renderizado únicamente de las celdas que han sufrido cambios. boxrig dispone de un método para enumerar únicamente las celdas que han sufrido cambios, y al utilizarlo se pueden reducir considerablemente los costes.

En lugar de enumerar todas las celdas con `boxrig_terminal_get_cell()`, se calcula el área no válida utilizando `boxrig_terminal_take_dirty()`, que enumera el área sucia.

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

`boxrig_terminal_take_dirty()` elimina del cola el área dirty obtenida. Por lo tanto, el renderizador realiza el renderizado del rango devuelto y, a continuación, obtiene el siguiente área dirty.

Se muestra una implementación mejorada de la sección de renderizado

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

Se ha reemplazado `XClearWindow()`, que borraba toda la pantalla, por `XClearArea()`, que borra únicamente la celda objetivo. Al borrar también el fondo de las celdas cuyo texto se ha eliminado, se evita que el texto anterior permanezca en la pantalla. Si el último argumento se establece en `False`, no se generará ningún evento Expose adicional como consecuencia de este borrado. Para más detalles, consulte [«Clearing Areas» de la referencia de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Dado que esta función obtiene filas y columnas desde el área dirty, los argumentos `rows` y `columns` ya no son necesarios. Por favor, sustituya también el procesamiento de Expose del primer ejemplo de implementación de la siguiente manera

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

Expose es una solicitud para volver a renderizar el contenido de una ventana, y no indica que el contenido de las celdas haya cambiado. En este caso, se utiliza `boxrig_terminal_invalidate()` para someter todas las celdas al renderizado. En cualquier otro caso, tras introducir los datos, se puede llamar a `draw_terminal()` para renderizar únicamente las celdas modificadas.

## Inyección de datos de interacción

Con esto se ha implementado el proceso básico de renderizado del terminal. A continuación, se trata el proceso de enviar a boxrig la información correspondiente a la interacción del usuario.

> Actualmente se está procesando "Hello boxrig!" como una salida estándar simulada procedente de un proceso hijo, pero de forma similar, es necesario implementar de forma simulada la operación de enviar datos a la entrada estándar del proceso hijo. Dejando dicha implementación para el siguiente capítulo, primero implementaremos la parte que introduce las pulsaciones de teclado del usuario en boxrig.

Como ejemplo de datos de interacción, se muestra `boxrig_terminal_send_key()`. Esta función debe llamarse cuando se produzcan datos de entrada de teclado

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` es una estructura que compone la información de los datos de entrada de teclas. Por ejemplo, se genera de la siguiente manera

```c
//  Preparación de los datos de entrada de teclado (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // Tecla general
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // Se presionó una tecla.
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Tecla Ctrl
    .text = "\x03",                         // Tecla como cadena.
    .text_length = 1,
};

// Inyectar datos de entrada de teclado
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` no contiene datos de caracteres ASCII simples, sino que incluye información adicional como las teclas modificadoras. Gracias a esto, boxrig puede determinar con precisión el estado del teclado que utiliza el usuario.

De manera similar, las demás funciones `boxrig_terminal_send_*()` también se utilizan como disparadores para transmitir a boxrig información detallada sobre diversas interacciones del usuario y así lograr el funcionamiento del terminal. En otras palabras, algunas de estas funciones pueden utilizarse de forma selectiva, y las funcionalidades correspondientes a las funciones que no se llaman no se reflejan en el terminal.

Por ejemplo, `boxrig_terminal_send_mouse()` permite la interacción mediante operaciones del ratón, pero si no se llama a esta función mediante operaciones del ratón, el terminal no responderá a dichas operaciones.

A continuación, se reconoce la entrada de teclas del usuario, se llama a `boxrig_terminal_send_key()` y se notifica a boxrig los datos de interacción por teclado.

Primero, añada los siguientes encabezados y funciones antes de `main()`. Aquí nos centraremos en el arreglo de teclado básico para la entrada de caracteres ASCII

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

Las teclas de caracteres normales se representan con `BOXRIG_KEY_NONE` y la información del carácter, mientras que para Enter y las teclas de flecha se especifica el valor correspondiente a `key`. En el caso de Ctrl+C, `codepoint` es `'c'` antes de convertirlo a código de control. En `text` se almacena la cadena devuelta por X11, y boxrig genera los datos de envío junto con la información de los modificadores. Dado que no se dispone de información sobre el arreglo de referencia, `base_layout_codepoint` se mantiene en su valor inicial, 0.

`XLookupString()` devuelve una cadena Latin-1, por lo que en este ejemplo no acepta caracteres que no sean ASCII. Además, la asignación de modificadores asume Shift, Control, Caps Lock y Alt asignado a Mod1. Para más detalles, consulte [«Using Keyboard Utility Functions» y «Using Latin-1 Keyboard Event Functions» de la referencia de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

A continuación, se sustituirá `XSelectInput()` en `main()` para que también se reciban los eventos de pulsación de teclas

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

En el bucle de eventos, añada el siguiente procesamiento como `else if` que sigue al procesamiento de Expose. El procesamiento de finalización basado en el ClientMessage original continuará después de esto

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

Hasta ahora, los datos generados a partir de la entrada de teclas se acumulan en la cola de salida de boxrig. Dado que boxrig no realiza el eco automáticamente, con este código solamente no se muestran en el terminal los caracteres de las teclas introducidas.

Cuando la cola de salida se llena, se devuelve `BOXRIG_STATUS_WOULD_BLOCK`, y el ejemplo de esta etapa muestra un error y finaliza.

## Envío de datos de salida

Dado que en el capítulo anterior ya se pudo enviar entrada de teclado a boxrig, boxrig puede preparar los datos de salida que deben transmitirse.

Los datos de salida se consultan como una secuencia continua de bytes mediante `boxrig_terminal_output_peek()`

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` es propiedad de boxrig y solo es válido hasta que boxrig modifique el estado de `terminal` a continuación. Cuando se pasa a `boxrig_terminal_output_consume()` el número de bytes recibidos por el destino, se eliminan de la cola en esa cantidad

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

Si no se puede enviar todo de una sola vez, se eliminarán únicamente los bytes que realmente se pudieron enviar, y el resto se enviará en la próxima ocasión. Gracias a este mecanismo, los datos generados a partir de la entrada de teclas y los datos de respuesta a las secuencias de escape se pueden enviar manteniendo el orden en que se generaron.

Aquí, como aún no se ha iniciado ni gestionado un proceso hijo real, haremos que los datos que deben enviarse se escriban simplemente en la salida estándar (de esta aplicación), de modo que se pueda verificar el funcionamiento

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

Agregue este encabezado y estas funciones antes de `main()`. El valor de retorno de `write()` es el número de bytes escritos, y se consume de la cola de salida esa cantidad. Si queda algo, en el siguiente bucle vuelva a llamar a `boxrig_terminal_output_peek()` y envíelo.

`EINTR`, que indica una interrupción por señal, se reintenta; los demás fallos de escritura se devuelven al llamante. Para más detalles, consulte la [descripción de `write()` en las man-pages de Linux](https://man7.org/linux/man-pages/man2/write.2.html).

Después de que finalicen las ramas de Expose, KeyPress, MappingNotify y ClientMessage del bucle de eventos, añada el siguiente procesamiento al final de `while (running)`

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

Con esto, la cadena de bytes generada a partir de la entrada de teclas se escribe en cada ocasión en la salida estándar de la aplicación. Aquí no se asume el terminador NUL de la cadena, y se envía tal cual la cadena de bytes obtenida, incluidos los códigos de control.

En la ventana de boxrig seguirá mostrándose "Hello boxrig!", y los caracteres introducidos deberían salir al terminal del lado desde el que se inició la aplicación.

## Procesamiento de elementos del host

Hasta ahora, hemos implementado la visualización de un simple "Hello boxrig!" en el terminal, así como la aparición de las teclas introducidas en la salida estándar de la aplicación.

Con esto, se ha podido construir la estructura interna mínima utilizando boxrig. A continuación, se irá perfeccionando aún más su aspecto como terminal.

Primero, haremos que se procesen los "elementos del host", que no se han abordado hasta ahora.

Un elemento de host es información utilizada para influir en aspectos distintos de los caracteres de texto que deben mostrarse en el terminal. A continuación se muestran algunos ejemplos

| Tipo | Contenido |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | Se ha recibido un código de timbre. Esto suele generar un sonido breve (timbre, pitido, etc.) en la máquina del terminal. |
| `BOXRIG_HOST_ITEM_TITLE` | Se ha recibido información para cambiar el título de una ventana o un icono. |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | Se ha recibido un URI que indica el directorio actual del proceso hijo. |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | Se ha recibido una solicitud para escribir datos en el portapapeles |

Además de lo anterior, existen diversos tipos de información de elementos del host. Esta información se obtiene mediante `boxrig_terminal_host_item_peek()`, y la información obtenida con `boxrig_terminal_host_item_consume()` se elimina de la cola. Este conjunto de procedimientos es similar al método de transmisión de datos.

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

En `boxrig_host_item` se almacenan los datos del elemento del host. A continuación se muestra su contenido (parcialmente omitido)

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

Dado que `BOXRIG_HOST_ITEM_BELL` no tiene información adicional ni condiciones de evaluación, basta con verificar que el `type` coincida para determinar el momento en que se debe reproducir el sonido de timbre. Además, como el timbre no requiere una notificación de finalización, el procedimiento se completa si se consume desde la cola tras el procesamiento.

Aquí se muestra el código que se implementa mediante la activación de sonidos de timbre en X11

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

Agregue esta función antes de `main()`.

- `XBell(display, 0)` hace sonar una campana con el volumen estándar configurado en el servidor X. Para más detalles, consulte la [descripción de `XBell()` en la referencia de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).
- Aquí solo se implementa la campana; los demás tipos se consumen e ignoran. Para las solicitudes que requieren una notificación de finalización, se notifica la finalización indicando que no se ha soportado.

Para verificar el funcionamiento, se reemplaza la cadena recibida por `main()` de la siguiente manera

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

El `\a` al final es el código BEL. Al introducirlo en `boxrig_terminal_feed()`, se genera el elemento host de timbre. A continuación, añada el procesamiento justo antes de `XNextEvent()` en el bucle de eventos

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

Con esto, al iniciar se mostrará "Hello boxrig!", y al mismo tiempo se enviará una solicitud al servidor X para que suene la campana una vez. Se puede confirmar que el código BEL no se convierte en el carácter que se muestra, sino que se procesa como un elemento de host.

## Control del tamaño del terminal y del cursor

En los ejemplos de los capítulos anteriores, se había fijado el tamaño del terminal en 80 caracteres por 25 líneas. Aquí, mejoraremos la estructura partiendo de la premisa de que el tamaño del terminal puede cambiar, y haremos que se muestre el cursor.

> Todavía no se ha implementado el seguimiento real del tamaño de la ventana.

boxrig procesa secuencias de escape, datos de desplazamiento del cursor, códigos especiales más básicos como el retorno de carro y el avance de línea, etc., y controla en todo momento la ubicación donde debe encontrarse el cursor. El estado actual del cursor se puede obtener mediante `boxrig_terminal_get_cursor()`, y no mediante los objetos del host. A partir de esta información, se realiza el renderizado del cursor en la representación del terminal.

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

Las `row` y `column` de la `boxrig_cursor_view` que se obtiene representan las posiciones de las celdas, que comienzan en 0. `visible` indica si el cursor debe mostrarse actualmente. También existen información sobre la forma del cursor y su parpadeo, pero aquí se renderiza como un marco rectangular que no parpadea.

Hasta ahora, el tamaño del terminal se fijaba de forma rígida en 80 caracteres por 25 líneas. A continuación, se realizará una mejora para que se utilice el tamaño del terminal conocido internamente por boxrig, empleando `boxrig_terminal_size()`, que obtiene el número actual de líneas y de caracteres.

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

boxrig puede aplicar reglas de desplazamiento del cursor muy detalladas debido a códigos especiales, secuencias de escape, etc. Para que el desplazamiento del cursor funcione correctamente, es necesario conocer siempre el tamaño del terminal; por ello, es preferible hacer que funcione basándose en la información de boxrig.

Es recomendable realizar el renderizado del cursor justo antes del último `XFlush()`, una vez finalizada la iteración de procesamiento de la zona dirty de `draw_terminal()`. De este modo, se puede evitar el problema de que el cursor se borre durante el renderizado de las celdas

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

Al multiplicar las dimensiones en píxeles de la celda por la fila y la columna, se determina la posición del cursor en el mismo sistema de coordenadas que el de los caracteres. Dado que el marco de `XDrawRectangle()` incluye los extremos derecho e inferior, se resta 1 a la anchura y a la altura para que quepa dentro de una sola celda. Para más detalles, consulte [«Drawing Single and Multiple Rectangles» de la referencia de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

La versión actual de boxrig incluye en el área dirty las celdas antes y después de mover el cursor. Dado que el proceso de renderizado de los capítulos anteriores elimina el marco anterior y, a continuación, dibuja el marco en la posición actual, no es necesario que la aplicación mantenga la posición anterior del cursor.

Incluso cuando se refleje el movimiento del cursor, se debe introducir los datos recibidos en `boxrig_terminal_feed()` y luego llamar a `draw_terminal()`. No es necesario interpretar los códigos de control en el lado de la aplicación ni calcular directamente la posición del cursor.

A continuación, haremos que la creación de la ventana también se realice basándose en el tamaño actual del terminal. Por favor, sustituya la siguiente parte de `main()`: `window = XCreateSimpleWindow(...)` por la siguiente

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

Con esto, aunque se modifiquen `config.rows` y `config.columns` de la configuración inicial, no es necesario modificar el código que crea la ventana. Las posiciones de renderizado de los caracteres y del cursor, así como el área de visualización al crearla, se determinan a partir del número de celdas y las dimensiones en píxeles del mismo terminal.

Para verificar el funcionamiento, por ejemplo, se modifica la cadena recibida de la siguiente manera

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

boxrig procesa el salto de línea y el retroceso. En la segunda línea aparece «Next lin!». El marco del cursor ocupa la celda siguiente, en la fila 1 y la columna 9 si cuentas desde 0. El código de la sección anterior debería seguir activando el timbre al recibir el BEL final.

## Ajustarse al cambio de tamaño de la ventana

Cuando se modifica el tamaño de una ventana, en los emuladores de terminal habituales no se cambia el tamaño de fuente del terminal, sino que se aumenta o disminuye el número de columnas por línea del terminal. En la aplicación de esta guía también se considerará reproducir este comportamiento.

> Por el contrario, también es posible implementar la idea de modificar el tamaño de la fuente.

Al cambiar el tamaño de una ventana, es necesario hacer coincidir el área de visualización definida por el sistema de ventanas, el número de celdas de boxrig y el contenido que se renderiza realmente. Si se vuelve a solicitar el tamaño de la ventana a partir del resultado de convertir el área de visualización a unidades de celda, las acciones del usuario y las solicitudes de la aplicación pueden entrar en conflicto, lo que podría provocar que el tamaño oscile.

Dependiendo del entorno de ejecución, tanto el lugar donde se determina el tamaño como el momento del renderizado también varían. Probablemente esto sea más complejo de lo que imaginas, por lo que también se indican aquí las diferencias en otros entornos

| Entorno | Consideraciones |
| :--- | :--- |
| X11 | El gestor de ventanas recibe las dimensiones internas definitivas mediante `ConfigureNotify`. Dado que también pueden existir píxeles sobrantes que no alcanzan el ancho de la celda, se aceptan las dimensiones reales y se realiza el renderizado. |
| GTK 3 | La asignación de área a los widgets y la notificación de renderizado se producen por separado. Si se inicia la espera de renderizado después de un cambio de asignación, es posible perder el renderizado que ya se ha completado y retrasar la actualización del contenido. |
| GTK 4 | Se han eliminado las sugerencias de geometría y `gtk_window_resize()` que existían en GTK 3. Si se intenta corregir las dimensiones asignadas cada vez a nivel de celda, es fácil crear un bucle infinito de solicitudes de cambio de tamaño. |
| Win32 | En el movimiento y cambio de tamaño interactivos, se entra en un bucle de mensajes modal dedicado. Si se dejan las actualizaciones únicamente al bucle de eventos normal, el renderizado durante la operación se retrasa y puede entrar en conflicto con solicitudes de cambio de tamaño provenientes de otra ruta. |

> Tenga en cuenta que, en principio, el tamaño que ocupa una celda se ve afectado por el tamaño (en píxeles) de la fuente que se utilice. Esta guía parte de la premisa de que solo se utiliza un tipo de fuente, de que dicha fuente es de anchura fija (fixed-pitch) y de que no se modifica el tamaño de la fuente al mostrar el contenido.

En esta guía, se dividen el ancho y la altura internos recibidos en `ConfigureNotify` entre las dimensiones de celda con fuente fija para obtener el número de líneas y el número de caracteres. Los decimales se redondean hacia abajo y la parte sobrante se trata como el fondo de la ventana. Ese número de celdas se pasa a `boxrig_terminal_resize()` y se realiza el renderizado de las celdas y el cursor tras el cambio. Al no crear un proceso que, tras recibir esta notificación, llame a `XResizeWindow()`, se evita un bucle de solicitudes de cambio de tamaño.

`boxrig_terminal_resize()` es una API pública que modifica el número de líneas y el número de caracteres

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

Tanto el número de líneas como el número de caracteres deben especificarse como valores mayores o iguales a 1. Dado que las cadenas de la pantalla normal se reorganizan a partir de la información de salto de línea y salto de página, no se conserva la vista de la celda antes de la modificación hasta después del redimensionamiento. En caso de fallo, se devuelve un error y, en este ejemplo, se finaliza sin continuar con el renderizado.

Agregue las siguientes funciones antes de `main()`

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

Solo se redimensiona el core cuando cambia el número de celdas, pero el renderizado se realiza incluso cuando el número de celdas es el mismo. Al eliminar las partes sobrantes en los extremos derecho e inferior, también se evita que los caracteres anteriores a la reducción queden fuera de la celda. Si la ventana es más pequeña que una celda, se mantiene el número de celdas del core en 1 o más, y las partes que no caben en la pantalla se dejan al recorte de X11.

A continuación, sustituya `XSelectInput()` en `main()` por lo siguiente

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

Al añadir `StructureNotifyMask`, se puede recibir `ConfigureNotify` de la ventana objetivo. En el bucle de eventos, se agrega la siguiente rama antes del procesamiento de finalización de ClientMessage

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

No se adoptan las notificaciones en ventanas separadas ni las notificaciones que no tengan dimensiones positivas; el renderizado se realiza después de que el cambio en el core haya tenido éxito. Dado que `ConfigureNotify` también se genera al mover la ventana, también resulta útil que, si el número de celdas es el mismo, se pueda omitir el reajuste. Para obtener detalles sobre las dimensiones internas y el contenido de las notificaciones, consulte [«ConfigureNotify Events» de la referencia de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Al ampliar o reducir la ventana ejecutada, el salto de línea y la posición del cursor deberían adaptarse al nuevo número de líneas y de caracteres.

> Además, para el sincronizado de renderizado completo, el cambio de DPI, el cambio del tamaño de fuente, etc., para GTK y Win32, sería recomendable consultar la implementación de boxrig UI.

## Conectar con un proceso hijo

boxrig core es una biblioteca completamente independiente. No solo la visualización del terminal y la entrada del usuario, sino también el hecho de que el destino de las operaciones de entrada y salida hacia el terminal no se limite a un proceso hijo, creo que puede comprenderse a partir de las implementaciones hasta ahora.

Por ejemplo, es posible realizar el envío y la recepción de datos mediante una conexión directa a un socket TCP, o también vincularlo a dispositivos como los seriales.

Aquí, por fin, nos conectaremos con un proceso hijo y confirmaremos que se puede utilizar como emulador de terminal.

> La conexión con un proceso hijo no es el objetivo de esta guía, pero se muestra aquí porque es necesaria para la explicación del siguiente capítulo.

En entornos POSIX, se utiliza un PTY (pseudo terminal, terminal pseudo) para la conexión con un proceso hijo. Un PTY es un conjunto formado por el lado maestro, con el que la aplicación lee y escribe, y el lado esclavo, que el proceso hijo percibe como un terminal. Al conectar la entrada estándar, la salida estándar y el error estándar del proceso hijo al lado esclavo, se puede intercambiar datos bidireccionalmente a través del lado maestro. A diferencia de un tubo normal, el proceso hijo también puede utilizar el procesamiento de entrada como terminal y la obtención del tamaño.
Para más detalles, consulte la [explicación de PTY en las man-pages de Linux](https://man7.org/linux/man-pages/man7/pty.7.html).

```mermaid
flowchart LR
    key["Teclado de X11"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"Datos de salida"| session["Entrada y salida de la sesión"]
    session -->|"Escritura en el extremo maestro"| pty[PTY]
    pty -->|"Lectura del extremo secundario<br/>Entrada estándar"| child["Proceso hijo"]
    child -->|"Escritura en el extremo secundario<br/>Salida y error estándar"| pty
    pty -->|"Lectura del extremo maestro"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"Celdas y regiones por redibujar"| draw["Renderizado en X11"]
    core -->|"Eventos y solicitudes al anfitrión"| host["Gestión del timbre y otros eventos"]
```

En este ejemplo se inicia `/bin/sh -i`. Para reducir la parte de conexión, se utilizan las bibliotecas públicas de boxrig, `libboxrig-posix` y `libboxrig-session`. Estas son bibliotecas distintas de core y se encargan de iniciar el PTY y de la E/S no bloqueante. `boxrig_session_dispatch()` introduce la cadena de bytes recibida del PTY en core y envía los datos de salida de core al PTY.
Esta función también realiza el procesamiento de mantener la entrada que no pudo ser procesada por completo y de consumir de la cola de salida únicamente la cantidad que pudo ser enviada mediante escritura parcial.

Primero, antes de todos los `#include` del archivo de origen, añada la siguiente definición. Es una definición para habilitar las declaraciones de la API POSIX

```c
#define _POSIX_C_SOURCE 200809L
```

También se añadirán los encabezados

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

Se eliminarán la cadena literal `message` de `main()` y `consumed`, que recibe su cantidad introducida, ya que ya no son necesarios. Por favor, sustituya el proceso de inicialización que agrupaba las funciones anteriores `boxrig_terminal_create()` y `boxrig_terminal_feed()` por el siguiente

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

Añade una variable inicializada con NULL en la misma posición que las demás variables de recursos de `main()`. De este modo, incluso si la inicialización falla en algún momento, se podrá liberar mediante la `cleanup` existente

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

Después de crear la ventana X11, añade lo siguiente justo antes del bucle de eventos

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

`boxrig_posix_pty_spawn()` crea un PTY y un proceso hijo, y configura el lado master de forma no bloqueante. Como tamaño inicial se pasan el número de líneas y el número de caracteres del core. El `TERM` del proceso hijo se establece en `dumb` para adaptarse a la función de visualización que trata este ejemplo. Dado que la sesión toma prestados `terminal` y `pty`, no se deben liberar antes que la sesión.

A continuación, elimine `flush_terminal_output()`, que estaba escribiendo en la salida estándar, así como la llamada al final del bucle de eventos. La sesión será la encargada de los envíos.

La anterior `XNextEvent()` esperaba hasta que llegara un evento X11. Para procesar también el caso en que solo llegue la salida del proceso hijo, se modificará para esperar conjuntamente la conexión X11 y el PTY con `poll()`. Por favor, reemplace desde el inicio de `while (running)` hasta `XNextEvent()` por lo siguiente. Los siguientes bucles condicionales para Expose, KeyPress, MappingNotify, ConfigureNotify y ClientMessage, así como los paréntesis que cierran el bucle, se mantendrán sin cambios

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

`ready` comunica a la sesión, en el siguiente bucle, que la lectura y escritura se han vuelto posibles tras la espera inmediatamente anterior. Solo se espera la escritura cuando hay datos en la cola de salida. Si los datos recibidos se bloquean en el core, se vuelve a intentar después de que se libere espacio mediante el consumo o envío de elementos del host. Si no hay espacio disponible, se espera la notificación de que el PTY está listo para escritura, y se repite la misma entrada para evitar ocupar la CPU. Dado que la sesión también establece un límite al volumen de datos recibidos que procesa a la vez, puede manejar eventos X11 incluso cuando hay salida continua de procesos hijos.

Además, si quedan eventos dentro de Xlib, no se espera; si `XPending()` es 0, no se llama a `XNextEvent()`. Para obtener más detalles sobre la espera y la cola de eventos, consulte la [descripción de `poll()` en las man-pages de Linux](https://man7.org/linux/man-pages/man2/poll.2.html) y [«Event Queue Management» en la referencia de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Inmediatamente después de `cleanup:`, se añade el siguiente proceso de liberación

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

Este ejemplo detiene el proceso hijo directo al finalizar, recupera el estado de finalización y, a continuación, libera el PTY. Para obtener detalles sobre el destino de `kill()` y los señales, consulte la [descripción de las man-pages de Linux](https://man7.org/linux/man-pages/man2/kill.2.html). Después de eso, continúan el proceso de liberación de los recursos X11 existentes y el core.

En Makefile, por favor sustituya la definición de `LIBBOXRIG` y la regla para crear su archivo de arquibo por las siguientes. También se añadirá `-lutil` para usar PTY en Linux

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

Las reglas de enlace existentes de `hello-boxrig` pueden utilizar esta variable tal cual. Al compilar y ejecutar, se mostrará el prompt del shell en la ventana. Si escribes `printf 'Hello boxrig!\n'` y pulsas Enter, se mostrará la salida del proceso hijo, y la ventana también finalizará con `exit`. También se puede finalizar mediante la acción de cerrar la ventana.

## Notificar el tamaño del terminal al proceso hijo

En un capítulo anterior se explicó que boxrig gestiona el tamaño del terminal internamente. Aquí se utiliza esa información para poder notificar el tamaño del terminal al PTY del proceso hijo, de modo que el proceso hijo pueda seguir los cambios de ventana.

En PTY se registran el número de líneas y el número de caracteres por línea por separado del core. Dado que el tamaño de PTY no cambia al redimensionar el core, también es necesario establecer el mismo número de líneas y el mismo número de caracteres por línea en PTY. El proceso hijo puede obtener este tamaño y utilizarlo para la disposición del prompt y para volver a dibujar la pantalla.

La función `boxrig_posix_pty_resize()` de la biblioteca de conexión POSIX es una API pública para establecer el tamaño de un PTY

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

En Linux, esta función utiliza `ioctl(TIOCSWINSZ)`. Cuando cambia el tamaño de un PTY, el núcleo envía `SIGWINCH` al grupo de procesos en primer plano de ese terminal. Por lo tanto, no es necesario que la aplicación envíe un señal por separado al proceso hijo. Para obtener más información, consulte la [descripción de `TIOCSWINSZ` en las man-pages de Linux](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).
Si realmente se realiza el renderizado depende del proceso hijo, y no todos los programas reaccionan al cambio de tamaño.

Por favor, añada un PTY al argumento de `resize_terminal()` que creó en el capítulo anterior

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

Se reemplazará la sección de dicha función que obtiene el tamaño actual de core y lo redimensiona por la siguiente

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

Se compara con el tamaño actual mediante `boxrig_terminal_size()` y solo se actualizan core y PTY si hay cambios. El valor que se pasa a PTY no es la dimensión en píxeles, sino el número de líneas y de caracteres adoptados por core. Si alguno de los dos falla, se finaliza con el manejo de errores del llamador existente. Dado que los cambios en core y PTY no pueden anularse de forma conjunta, el procesamiento no continúa con tamaños discordantes.

En la rama de ConfigureNotify, también se añade `pty` a la llamada a `resize_terminal()`. Utilice tal cual la llamada a `draw_terminal()` y el manejo de errores del capítulo anterior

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

Al ejecutar `stty size` en el shell iniciado, se mostrarán el número de líneas y el número de caracteres registrados en el PTY. Redimensione la ventana y ejecute nuevamente la orden para confirmar que ese valor se ajuste al número de celdas del área de visualización.

Con la comprobación mediante `stty size`, es posible verificar el resultado de la notificación del tamaño sin depender de la función de re-renderizado del proceso hijo. Si el shell actualiza la visualización en respuesta al cambio de tamaño, depende de la implementación de dicho shell o de la funcionalidad de edición de líneas.

Si ejecuta programas que utilizan toda la pantalla, como `vim`, establezca en la variable de entorno `TERM` un identificador que indique la función de control de pantalla compatible con el terminal. En este ejemplo, modifique el segundo argumento de `boxrig_posix_pty_spawn()`, que inicia el proceso hijo, de `"dumb"` a `"xterm"`. Este argumento se establece en `TERM` del proceso hijo y también se transmite a Vim iniciado desde el shell.
`xterm` es objeto del [perfil de compatibilidad del core](../compatibility.md), pero el proceso de renderizado de este ejemplo sigue limitándose a caracteres ASCII y a una representación simple del cursor.

`TERM` es información para obtener, desde fuentes como terminfo, las secuencias de control que Vim utiliza para mover el cursor, borrar la pantalla, etc. La notificación del cambio de tamaño se realiza mediante la actualización dePTY mencionada anteriormente y mediante `SIGWINCH`. Al recibir esta notificación, Vim obtiene el nuevo número de líneas y de caracteres, y actualiza la pantalla para adaptarla al área de visualización. Para más detalles, consulte [Descripción de la información del terminal de Vim](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) y [Procesamiento de cambios de tamaño para Unix](https://github.com/vim/vim/blob/master/src/os_unix.c).

> Tenga en cuenta que las aplicaciones CLI completas como `vim` tienen además otros códigos de control y secuencias de escape que deben ser soportados. Para cubrirlos, sería conveniente comenzar por completar el procesamiento de los elementos del host que faltan.

## Mejoras adicionales

Con la implementación hasta ahora, se ha creado un terminal que envía la salida del proceso hijo a boxrig y transmite a dicho proceso hijo los datos generados a partir de la entrada de teclas. El cambio de tamaño de la ventana también se refleja en el área de visualización del core y en el PTY del proceso hijo.

Con esto, la explicación de esta guía ha finalizado. Muchas gracias por su atención.

Si te propones abordar mejoras adicionales, existen desafíos como los que se indican a continuación. Sería recomendable implementar de forma incremental las funcionalidades que necesites.

| Funcionalidad | Resumen de la implementación |
| :--- | :--- |
| Visualización de caracteres Unicode | Sustituye el proceso de renderizar únicamente un carácter ASCII por un renderizador que maneje cadenas UTF-8 con longitud. También maneja caracteres combinados, caracteres de ancho completo y sustituciones de fuente, y teniendo en cuenta `column_width` y `continuation`, evita el renderizado duplicado del mismo carácter. |
| Color y decoración de caracteres | Refleja en el renderizado `foreground`, `background`, `attributes`, etc., de la celda. Los colores por índice se resuelven mediante la API de obtención de paleta, y los colores predeterminados mediante la API de obtención de color dinámico; primero se aborda de forma gradual desde el color de fondo y el color del carácter. |
| Entrada de teclado e IME | Obtiene la información de los caracteres y los modificadores desde el mapa de teclas, y también maneja las teclas, la repetición y el suelo que se omitieron en el ejemplo actual. Introduce la cadena UTF-8 confirmada por el IME, y gestiona además la posición de visualización de la cadena en edición y de las opciones. |
| Ratón y foco | Convierte los eventos de la ventana en coordenadas de celda y estado de foco, y los envía a `boxrig_terminal_send_mouse()` y `boxrig_terminal_send_focus()`. Los datos de informe de foco y ratón se generan según el modo habilitado por el proceso hijo. |
| Desplazamiento hacia atrás | Obtiene el número de líneas conservadas mediante `boxrig_terminal_scrollback_rows()` y refleja las operaciones con la rueda o la barra de desplazamiento en `boxrig_terminal_set_viewport_offset()`. Vuelve a renderizar las celdas después de que el área de visualización haya cambiado |
| Selección, copia y pegado | Añade la selección de cadenas mediante el ratón y la integración con el portapapeles. El pegado se realiza mediante los procedimientos de inicio, datos y finalización de `boxrig_terminal_send_paste()`. Para obtener selecciones o cadenas, también se pueden utilizar las API públicas de la [guía de boxrig UI](./step-by-step-ui.md) |
| Elementos del host que no sean timbres | Primero se implementa el cambio de título y, posteriormente, se extiende el soporte a el portapapeles, las notificaciones, etc. La carga útil debe usarse respetando su longitud y su período de validez; las solicitudes con `request_id` distinto de 0 deben notificar su finalización una sola vez mediante `boxrig_terminal_complete_host_request()` después de ser consumidas |
| Forma del cursor y parpadeo | Según `boxrig_cursor_view.shape`, se dibujan de forma diferenciada un bloque, una línea subrayada y una barra vertical. Cuando `blinking` esté activo, se cambia la visualización en el bucle de eventos; al eliminar el cursor, se restaura la visualización de la celda situada debajo. |
| Imagen almacenada y momento del renderizado | Se almacena el resultado del renderizado por separado de la ventana, y en Expose se vuelve a mostrar la imagen almacenada. Mientras `boxrig_terminal_synchronized_output()` esté activo, se mantiene la visualización anterior sin consumir el área dirty, y se continúa procesando los datos recibidos y los elementos del host. |

Además, el código de ejemplo `boxrig_term` es un ejemplo implementado de forma integral utilizando boxrig core, y implementa funcionalidades más complejas que las implementadas en esta guía. Si se consulta tras haber comprendido la guía, es probable que se profundice aún más en el entendimiento.

---

## Apéndice: terminal simple completado

El código fuente que implementa todos los cambios realizados hasta ahora es [simple_core_term.c](../../ja/step-by-step/simple_core_term.c). Se puede compilar con [Makefile](../../ja/step-by-step/Makefile), que se encuentra en el mismo directorio que el código fuente.

Ejecuta lo siguiente en la raíz del repositorio

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
