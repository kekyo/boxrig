# Implementar una aplicación de terminal sencilla (UI)

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · Español · [Français](../../fr/step-by-step/step-by-step-ui.md) · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · [Português](../../pt/step-by-step/step-by-step-ui.md) · [Русский](../../ru/step-by-step/step-by-step-ui.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

Al utilizar la biblioteca boxrig UI, puede implementar una aplicación de terminal añadiendo solo una pequeña cantidad de código. boxrig cuenta con boxrig core como biblioteca que realiza un procesamiento de datos de nivel más bajo. A continuación, se muestran brevemente las diferencias

- boxrig core analiza e interpreta secuencias de bytes. Es independiente del entorno y carece de dependencias externas, por lo que puedes usarlo incluso en dispositivos y plataformas sin soporte integrado en boxrig. Tu aplicación se encarga de controlar la pantalla, recibir la entrada y manipular el texto que pasa por esos dispositivos.
- boxrig UI utiliza boxrig core y se encarga del renderizado y de la entrada en dispositivos concretos. Su API permite controlar widgets de X11 y controles de Win32 con unas pocas líneas de código, lo que facilita integrar un terminal en tu aplicación.

Esta guía es material de aprendizaje para implementar de forma gradual una aplicación de terminal que funcione en un entorno X11 a partir de la API pública de boxrig UI. También se incluye un resumen para su uso en Wayland, OpenGL, Win32 (GDI), Direct 2D/3D, etc.

boxrig UI está diseñado para desarrolladores en general y no es adecuado para desarrolladores que deseen aplicar un control muy detallado, ni para quienes quieran implementar un terminal en un entorno completamente distinto que no sea compatible con boxrig UI. En tales casos, se recomienda consultar primero la [guía para boxrig core](./step-by-step-core.md).

El público objetivo son desarrolladores que comprenden el lenguaje C (C99).

---

## Fundamentos de boxrig UI y flujo de datos general

boxrig UI, en colaboración con boxrig core, realiza el renderizado de los caracteres interpretados por boxrig core y de sus decoraciones, y expone un modelo abstracto y componentes para introducir en boxrig core, entre otros, las entradas de teclado recibidas del sistema de ventanas.

En la guía para boxrig core, se mostró el procedimiento para obtener una por una las celdas, que son las unidades de visualización de los caracteres, y realizar su renderizado. Sin embargo, en boxrig UI no es necesario implementar ese proceso por uno mismo.

En primer lugar, comprenda el papel de las siguientes tres estructuras

| Estructura | Función |
| :--- | :--- |
| `boxrig_terminal` | Es el propio boxrig core y gestiona el estado lógico del terminal. Interpreta los datos recibidos y mantiene caracteres, decoraciones, cursor, etc. |
| `boxrig_ui_model` | Gestiona el estado lógico de la interfaz de usuario de boxrig. Conecta el terminal con la boxrig UI y transmite los cambios del terminal a la vista conectada. |
| `boxrig_x11_terminal_component` | Componente de boxrig UI para X11. Contiene una ventana hija y se ocupa del dibujo de los caracteres, de los eventos del teclado y del ratón y del IME. Hay otros componentes específicos para Wayland, OpenGL y Win32, entre otros. |

Estos son estructuras opacas que se gestionan mediante funciones de generación y funciones de operación. En esta guía, se genera únicamente un terminal, un modelo de UI y un componente.

Coloca los componentes de boxrig UI dentro de la ventana padre que hayas creado. La generación de la ventana padre, el bucle de eventos, el inicio de procesos hijos y la comunicación con ellos deben implementarse en el lado de la aplicación. A continuación, se muestra un esquema sencillo

```mermaid
flowchart LR
    child["Proceso hijo"] -->|"Datos recibidos"| session["Comunicación<br/>Lo conectas tú"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"Cambios de texto y estilo"| model["Modelo de boxrig UI"]
    model -->|"Sincronizar cambios"| component["Componente de boxrig UI"]
    component -->|"Renderizado"| window["Ventana hija X11"]
    events["Bucle de eventos X11<br/>Lo implementas tú"] -->|"Pasar eventos"| component
    component -->|"Teclas y otras entradas"| terminal
    terminal -->|"Datos de salida"| session
    session -->|"Datos enviados"| child
    terminal -->|"Eventos y solicitudes al anfitrión"| host["Control del terminal<br/>Lo implementas tú"]
```

### Conectar el terminal con boxrig UI

El terminal se genera con `boxrig_terminal_create()` de boxrig core. A continuación, se genera el modelo de UI correspondiente al terminal

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

El modelo de UI hace referencia al terminal, pero no se descarta el terminal. Es necesario mantener el terminal hasta que se haya terminado de usar el modelo de UI.

A continuación, se generan los componentes de boxrig UI para X11

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

Esta función genera una ventana hija dedicada al componente dentro de la ventana padre especificada. También se preparan simultáneamente el renderizador, las fuentes y el procesamiento de entrada. Dado que solo se hace referencia a la ventana padre y al modelo de UI, manténgalos hasta que se elimine el componente.

### Mostrar los datos recibidos

Se introduce los datos recibidos en `boxrig_terminal_feed()` de boxrig core. Cuando el contenido del terminal cambie, se actualizará la visualización en boxrig UI en el siguiente orden

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

`boxrig_ui_model_synchronize()` distribuye los cambios que se producen en el terminal a la vista conectada al modelo de UI. `boxrig_x11_terminal_component_frame()` realiza el renderizado a partir de dichos cambios. Ambas son funciones que se invocan desde el lado de la aplicación. El renderizado no se produce automáticamente solo con la inserción de datos.

> La razón por la que no se trata de componentes que funcionan con solo colocarlos, como los widgets y los controles, es dejar espacio para personalizarlos según las necesidades de renderizado del lado de la aplicación anfitriona. No obstante, el esfuerzo necesario para ello está diseñado para ser mínimo.

A continuación, centrándonos en esta llamada, iremos añadiendo secuencialmente los procesos necesarios.

## Implementación de la primera versión

Primero, se muestra la cadena fija `"Hello boxrig UI!"` en una ventana de 80 caracteres por 25 líneas.

En este ejemplo, se determina el tamaño inicial de la ventana padre a partir de las dimensiones de la celda del terminal, se pasa la asignación del padre al componente y se reflejan en el terminal el número de líneas y el número de caracteres resultantes. Gracias a este orden, la ventana padre, el componente y el terminal utilizan la misma cuadrícula.

Dado que boxrig UI prepara la fuente, no es necesario cargar la fuente de X11 por uno mismo. `boxrig_x11_terminal_component_get_effective_metrics()` devuelve la anchura y la altura de una celda que se utilizarán realmente, y en este ejemplo determina el tamaño de la ventana padre que corresponde a 80 caracteres y 25 líneas.

`boxrig_x11_terminal_component_allocate()` especifica la posición y el tamaño del componente dentro de la ventana padre. Dado que se coloca en toda el área del padre, el origen es `0, 0`. `BOXRIG_UI_WINDOW_EMBEDDED` indica que el tamaño del componente debe seguir la asignación del padre.

En este ejemplo, no se muestra la barra de desplazamiento para simplificar el cálculo del tamaño inicial. Si se omite la especificación de `scrollbar_presentation`, por defecto se añade una barra de desplazamiento dedicada al componente.

`apply_grid_resize()` es el proceso que aplica al terminal el número de filas y de caracteres determinados por el componente. Es necesario completar este proceso antes de iniciar el renderizado. Se explica en detalle en la sección sobre cambios de tamaño.

Guarde el siguiente código como `hello_ui_term.c`.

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

### Compilar y ejecutar

Este ejemplo utiliza la biblioteca de boxrig UI para X11, la biblioteca de boxrig UI común a todas las plataformas y la biblioteca boxrig core. Se requieren el paquete de desarrollo para X11, así como Pango, Cairo, Fontconfig, D-Bus y `pkg-config`. Para el entorno de compilación de todo el repositorio, consulte [README](../../../README_es.md).

Guarde el siguiente `Makefile` en el mismo directorio que el código. Si desea mantener el Makefile existente para la versión completa, guarde los dos archivos en un directorio diferente y especifique la ruta absoluta al repositorio de boxrig en `BOXRIG_ROOT`.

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

A continuación, se realizará la compilación y el inicio

```sh
make
./hello_ui_term
```

Si se ha guardado en otra carpeta, se compila, por ejemplo, de la siguiente manera

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

Se mostrará `Hello boxrig UI!` en la ventana y, si se finaliza mediante la acción de cerrarla, todo habrá sido un éxito. La aplicación se encargará de la acción de cerrar la ventana padre, mientras que boxrig UI se encargará del evento Expose necesario para el renderizado del texto.

### Orden de eliminación de recursos

En el primer código, se liberan el componente, el modelo de UI, el terminal, la ventana padre y la conexión X11 en ese orden. Esto se debe a que el componente hace referencia al modelo de UI, a la ventana padre y a la conexión X11, y el modelo de UI hace referencia al terminal.

Al eliminar un componente, también se eliminan sus ventanas hijas y sus renderizadores. No es necesario que la aplicación elimine por separado las ventanas hijas. Dado que la ventana padre y la conexión X11 son propiedad de la aplicación, esta las elimina por sí misma al final.

## Renderizado eficiente de celdas

Al dibujar, el primer ejemplo llama a `boxrig_ui_model_synchronize()` y a `boxrig_x11_terminal_component_frame()`. Con estas dos llamadas, boxrig UI actualiza principalmente las celdas que han cambiado. Puedes omitir los pasos de la guía de core que obtenían las regiones modificadas y dibujaban cada celda por separado.

Además, el boxrig UI también realiza el renderizado del color del texto, el color de fondo, el cursor, los caracteres multibyte, etc. Prueba a modificar `message` del primer código, por ejemplo, de la siguiente manera

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

Al compilar y ejecutar, se mostrarán las líneas separadas, con texto en rojo y en negrita. `\033` representa ESC, y boxrig core interpreta la secuencia de escape que le sigue. Dado que boxrig UI realiza el renderizado del resultado de la interpretación, no es necesario que el lado de la aplicación añada código para el decorado.

> Mientras utilice boxrig UI, no consuma áreas dirty de boxrig core desde el lado de la aplicación. `boxrig_ui_model_synchronize()` obtiene las áreas dirty y las transmite a los componentes.

`boxrig_x11_terminal_component_frame()` no realiza espera y ejecuta un único proceso de renderizado. Si el valor devuelto por `frame.additional_dispatch` es true, queda trabajo pendiente para el siguiente procesamiento, por lo que vuelve a ejecutar el frame sin esperar eventos.

`frame.frame_pending` también indica tareas pendientes, pero también incluye los casos en que se está esperando la finalización de un cambio de tamaño o eventos X11. Si solo se observa este valor y se repite el bucle, se seguirá ejecutando el procesamiento en situaciones en las que debería esperarse. En el primer código, se utiliza `additional_dispatch` para determinar si se debe volver a ejecutar.

## Inyección de datos de interacción

En la guía para core, se convertía la entrada de teclado de X11 en eventos de teclado de boxrig core y se enviaban mediante `boxrig_terminal_send_key()` y similares. En boxrig UI, dicha conversión se realiza simplemente pasando los eventos de X11 a los componentes.

El primer código ya incluye el siguiente procesamiento

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

Los componentes manejan eventos relacionados con la entrada de teclas, las operaciones del ratón, el cambio de foco, el IME, la selección y el renderizado. Mediante el valor de retorno, se puede determinar si el componente procesó dicho evento

| Valor de retorno | Significado |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | El componente lo ha procesado |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | Es un evento relacionado con algo distinto del componente, como la ventana padre. Debe ser procesado por la aplicación |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | No hay suficiente espacio libre para almacenar los datos de salida. Se conservará el mismo evento y se volverá a intentar una vez que haya espacio disponible |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | Se produjo un error en el procesamiento |

Por favor, pase todos los eventos a los componentes, sin restringir la ventana objetivo por parte de la aplicación. Esto se debe a que, en la comunicación del IME, también se utilizan eventos dirigidos a cualquier cosa que no sea la subventana de entrada. Las operaciones de cierre de la ventana padre, etc., se devuelven como `UNRELATED`, por lo que se pueden procesar posteriormente.

El primer código, cuando el foco se traslada al contenedor padre, pasa el foco al componente mediante `boxrig_x11_terminal_component_request_focus()`. De este modo, la ventana hija puede recibir entradas de teclado. El hecho de que la configuración de la zona horaria se realice antes de generar el componente también es una preparación para el IME.

Sin embargo, en esta etapa no hay ningún proceso hijo. La entrada de teclas se convierte en datos de salida, pero como esos datos no se introducen como contenido a mostrar, al introducir caracteres no se mostrarán en la ventana. En el siguiente capítulo, comprobaremos los datos de salida generados.

En el primer código, también se establece `BLOCKED` como condición de finalización. En la sección de conexión con el proceso hijo, se modificará para que se vuelva a intentar el mismo evento sin finalizar.

## Envío de datos de salida

boxrig UI envía las entradas de teclado a boxrig core, pero no determina el destino de los datos de salida generados. Los datos de salida deben ser obtenidos por la aplicación y enviados a un proceso hijo u otros destinos. La respuesta a las consultas desde el terminal también se incluye en esos mismos datos de salida.

Dado que aún no hay un proceso hijo, aquí se escribirá en la salida estándar de la aplicación para verificarlo. Añada la siguiente función antes de `main()`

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

Antes de `boxrig_ui_model_synchronize()` del bucle de eventos, se agrega lo siguiente

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

Compila y ejecuta, e introduce caracteres alfanuméricos en la ventana de boxrig UI. Si dichos caracteres alfanuméricos se escriben en el terminal desde el que se inició, todo ha sido un éxito. Para mostrar los caracteres introducidos en la ventana de boxrig UI, se deben introducir como datos recibidos los caracteres devueltos por el proceso hijo.

La secuencia de bytes obtenida mediante `boxrig_terminal_output_peek()` es gestionada por el terminal. Consuma con `boxrig_terminal_output_consume()` un número de bytes igual al número de bytes que se pudieron enviar. Este código de verificación puede esperar a que se escriba en la salida estándar. En los capítulos posteriores, se sustituirá por una comunicación PTY que no espere.

## Procesamiento de elementos del host

El renderizado de caracteres y el cursor lo gestiona boxrig UI, pero cambios en el título de la ventana y elementos del host como la campana deben ser gestionados por la aplicación. Aquí, al igual que en la guía para core, solo se gestionará la campana y se ignorarán los demás elementos del host.

En boxrig UI, se puede generar una única ventana para obtener elementos del host con respecto al modelo de UI. Primero, añada lo siguiente a la declaración de variables de `main()`

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

Tras haber generado con éxito el terminal y los componentes, antes de la configuración inicial, añada lo siguiente

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

A continuación, se añaden las siguientes funciones antes de `main()`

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

Antes de `send_output()` del bucle de eventos, añada lo siguiente

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

En el manejo de finalización, también se añade lo siguiente antes de desechar el modelo de la interfaz de usuario

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

Para verificarlo, añade `\a` al final de la cadena fija

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

Al compilar y ejecutar, además de la visualización, se solicita el timbre. Si suena el timbre o no depende de la configuración del entorno X11. Para conocer la configuración y el funcionamiento, consulte [Explicación de la función de timbre de Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html).

También consume los elementos del host que no son compatibles, y para las solicitudes que requieren una respuesta notifica el finalización con el mensaje "No disponible". Esto se debe a que, si se dejan en la cola los elementos que no se procesan, con el tiempo ya no será posible continuar introduciendo los datos recibidos.

## Control del tamaño del terminal y del cursor

boxrig core mantiene el número de líneas y de caracteres del terminal. Dado que boxrig core interpreta la posición y la forma del cursor y que boxrig UI realiza su renderizado, no es necesario que la aplicación obtenga las coordenadas del cursor ni lo dibuje.

Por ejemplo, si se cambia la cadena fija a la siguiente, el cursor se mostrará en la posición siguiente a la cadena

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

En el primer ejemplo, el parpadeo está desactivado. Aquí se conecta el adaptador poll estándar y se activan el parpadeo del cursor y la animación de imágenes. El runtime compartido gestiona el reloj y los plazos, y solo solicita fotogramas cuando es necesario cambiar la visualización. Lo que requiere el lado de la aplicación son el procesamiento normal de eventos y el procesamiento de fotogramas.

Primero, añada lo siguiente al principio del archivo, antes de todos los `#include`.

```c
#define _POSIX_C_SOURCE 200809L
```

Además, añada los siguientes encabezados.

```c
#include <errno.h>
#include <poll.h>
```

Primero, añada adapter a la declaración de variables de `main()`.

```c
boxrig_ui_animation_poll *animations = NULL;
```

Antes de crear el componente, sustituya las dos líneas en las que se desactivó el parpadeo en el primer ejemplo por el siguiente proceso.

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

En `cleanup`, libera el adapter inmediatamente después de desechar el component.

```c
boxrig_ui_animation_poll_destroy(animations);
```

Se reemplazará todo el bucle de eventos por lo siguiente. También incluye el procesamiento de los elementos del host y los datos de salida que se añadieron en el capítulo anterior.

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

El papel de `boxrig_ui_animation_poll_dispatch()` es actualizar las visualizaciones que han alcanzado su fecha límite y solicitar los fotogramas necesarios. El renderizado se realiza mediante el `frame()` habitual. El runtime también determina, durante la sincronización del modelo, el momento de inicio de las animaciones de imagen recién recibidas y del renderizado sincronizado.

`boxrig_ui_animation_poll_prepare_wait()` refleja el límite de tiempo del runtime en la espera normal. Si no hay objetivo, se trata de una espera indefinida. El usuario no necesita calcular el período ni la siguiente hora de parpadeo. Dado que actualizar manualmente el reloj del mismo terminal hace que se establezca en `BUSY`, en este ejemplo no se llama a la API de actualización de hora.

Como se indica en [Explicación de la cola de eventos de Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management), los eventos también se mantienen internamente en Xlib. Si solo se espera el descriptor de archivo de la conexión, se podrían perder eventos que ya se han recibido. Por ello, antes de esperar también se verifica con `XPending()`. Además, de acuerdo con [Explicación de poll](https://man7.org/linux/man-pages/man2/poll.2.html), al producirse un tiempo de espera, el adapter también se dispatcha en el siguiente bucle.

Al compilar y ejecutar, y al dar foco a la ventana, el parpadeo del cursor continúa sin necesidad de realizar otras operaciones.

## Ajustarse al cambio de tamaño de la ventana

A continuación, se modifican el tamaño del componente y del terminal en consonancia con el cambio de tamaño de la ventana padre. boxrig UI calcula el número de líneas y de caracteres a partir del número de píxeles y de la fuente real. No es necesario que el lado de la aplicación realice divisiones utilizando el tamaño de una celda.

El cambio de tamaño se procesa en el siguiente orden

1. Desde `ConfigureNotify` de la ventana padre, se obtienen la anchura y la altura realmente asignadas.
2. Se pasan su ancho y su alto a `boxrig_x11_terminal_component_allocate()`.
3. En `boxrig_x11_terminal_component_take_layout_action()`, se obtienen los cambios en el número de líneas y de caracteres.
4. Cambia el número de líneas y de caracteres del terminal, e informa al componente de que se han completado los cambios de la misma revisión.
5. Sincroniza el modelo de la interfaz de usuario y ejecuta el fotograma.

Con la notificación de asignación solamente, el número de líneas y de caracteres del terminal no se modifica. Cuando se está conectado a un proceso hijo, dado que también es necesario modificar simultáneamente el tamaño del destino de comunicación, la aplicación es la encargada de aplicar el cambio.

### Pasar el tamaño del padre al componente

En el primer código, la configuración inicial se especifica dentro de `main()`. Para reutilizar el mismo proceso también en el cambio de tamaño, añada la siguiente función antes de `main()`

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

El ancho incluye también la barra de desplazamiento del componente. Incluso cuando se active la barra de desplazamiento, no restes ese ancho en el lado de la aplicación. Transmite directamente el ancho del contenedor padre.

Se añade `StructureNotifyMask` al proceso de selección de eventos de la ventana padre

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### Aplicar los cambios en el número de líneas y de dígitos

Se reemplaza `apply_grid_resize()` del primer código por el siguiente `process_layout()`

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

`GRID_RESIZE` contiene el nuevo número de filas y de columnas, así como la revisión que identifica dicho cambio. Dado que `take_layout_action()` obtiene un único cambio, por favor completa el resultado de la aplicación utilizando la `action.revision` obtenida.

`CONTENT_SIZE` es una solicitud de que también se modifique el tamaño del contenedor padre, por ejemplo, al cambiar la fuente. En esta aplicación sencilla se adopta la política de mantener la asignación del contenedor padre, y se completa el rechazo con el ancho y alto actuales. Dado que las coordenadas de la función de finalización están en punto fijo 26.6, se multiplican por `BOXRIG_UI_FIXED_ONE` el número de píxeles y se pasan. En esta guía no se añadirá el cambio de fuente mediante operaciones.

### Modificar la configuración inicial y el bucle de eventos

Se reemplaza el bloque de configuración inicial en `main()` por el siguiente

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

A continuación, en la parte que procesa `UNRELATED` del bucle de eventos, se añade el cambio de tamaño antes de la condición de `FocusIn`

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

Después de procesar el evento, añade lo siguiente al final del bucle

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

Dado que en la ejecución de un frame también puede concretarse un nuevo requisito de tamaño, añade la misma llamada inmediatamente después de que `boxrig_x11_terminal_component_frame()` haya tenido éxito.

Al compilar y ejecutar, y al aumentar el tamaño de la ventana, también aumenta el área de visualización del terminal. En el siguiente capítulo, conectaremos un proceso hijo y haremos que el número de líneas y de caracteres también siga el mismo cambio.

## Conectar con un proceso hijo

El código hasta ahora introduce una cadena fija como datos recibidos y escribe los datos de salida generados a partir de la entrada de teclas hacia la salida estándar. Esto se sustituirá por la comunicación con un proceso hijo que utiliza un PTY. Un PTY es un destino de entrada/salida que puede tratarse como un terminal desde un proceso hijo.

Los componentes de boxrig UI no generan procesos hijos ni PTY. El lado de la aplicación conecta la biblioteca de boxrig para POSIX con la biblioteca de sesión. La sesión introduce los datos recibidos en boxrig core y envía los datos de salida al PTY. La sesión también se encarga de retener los datos que solo pudieron procesarse parcialmente.

### Generar PTY y sesión

Por favor, añada el siguiente encabezado

```c
#include "boxrig/posix.h"
#include <signal.h>
```

A la declaración de variables de `main()`, se añade lo siguiente

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

Antes de la configuración inicial, se añaden los siguientes procesos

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

`boxrig_posix_pty_spawn()` inicia un proceso hijo conectado a un PTY. El segundo argumento, `"xterm"`, es el tipo de terminal que se establece en la variable de entorno `TERM` del proceso hijo. `TERM` no es una variable que indique el número de líneas ni de caracteres, sino que especifica supuestos como las secuencias de escape que utiliza el proceso hijo.

Aquí, eliminamos las declaraciones de variables `message` y `consumed` como cadenas fijas, así como `boxrig_terminal_feed()` en la configuración inicial y la verificación del consumo. También eliminamos `send_output()` y sus llamadas. Dado que la recepción y el envío se dejan a la sesión, no debes consumir tú mismo los mismos datos de salida.

### Notificar el tamaño del terminal al proceso hijo

En `process_layout()` del capítulo anterior, solo se modifican el número de líneas y el número de caracteres de boxrig core. Para notificar al proceso hijo el mismo tamaño, se cambia el segundo argumento de `boxrig_terminal *terminal` a `boxrig_session *session`, y la aplicación de `GRID_RESIZE` se sustituye por lo siguiente

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

Se mantendrá tal cual el proceso de notificación de finalización. En todos los lugares donde se llame a `process_layout()`, cambie también el segundo argumento de `terminal` a `session`.

`boxrig_session_resize()` modifica tanto el PTY como el terminal. La implementación de PTY para POSIX utiliza `TIOCSWINSZ` y, en Linux, el cambio de tamaño se notifica al grupo de procesos en primer plano como `SIGWINCH`. Incluso herramientas como vim iniciadas desde un shell pueden obtener el nuevo tamaño gracias a esto. Para más detalles, consulte [Explicación del cambio de tamaño del TTY](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).

### Avanzar el procesamiento de comunicaciones y eventos en el mismo bucle

En el bucle de eventos, es necesario esperar tanto la conexión X11 como el PTY. El resultado de la espera se pasa a la sesión mediante la siguiente correspondencia

| Interés de la sesión | Condición para esperar con poll | Estado de preparación que se pasa a la sesión |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | Reintentar los datos recibidos que se están manteniendo | Enviar a dispatch incluso si no hay estado listo |

También se modificará el orden del bucle de la siguiente manera

1. Se actualiza la hora actual y se continúa con la recepción y el envío mediante `boxrig_session_dispatch()`.
2. Procesa el elemento host.
3. Transfiere los eventos X11 a los componentes y también procesa los eventos de la ventana padre.
4. Aplicar los cambios en el número de líneas y de dígitos a la sesión.
5. Sincroniza el modelo de la interfaz de usuario y ejecuta el fotograma. Inmediatamente después, también verifica la solicitud de tamaño.
6. Comprueba las siguientes condiciones de comunicación y los plazos de animación, y espera la conexión X11 y el PTY.

Cuando `boxrig_session_dispatch()` no puede avanzar con la inserción de los datos recibidos, crea espacio mediante el consumo de elementos del host o el envío de salida, y vuelve a intentar los datos retenidos. Si solo se consulta `INTEREST_DISPATCH` y se establece el tiempo de espera en 0, es posible que el bucle siga ejecutándose incluso cuando no se haya creado espacio. En la versión final, también se comprueba si el dispatch anterior está atascado, si se han consumido elementos del host o si el envío ha avanzado.

Tampoco se debe descartar el evento X11 que se ha puesto en `BLOCKED` después de haberlo extraído. En la versión final, se guarda en `blocked_event` y, antes de extraer un nuevo evento, se vuelve a intentar el mismo evento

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

Cuando hay una acumulación de eventos guardados, aunque existan eventos posteriores en Xlib, no se repite inmediatamente el bucle únicamente por ese motivo. Se envían datos al PTY y se avanza el frame, esperando condiciones que permitan un nuevo intento. Durante este tiempo, también se excluye de la lista de espera la notificación de que la conexión X11 está lista para leer, evitando un reinicio provocado por eventos que aún no pueden ser extraídos. Dado que también puede haber entrada retenida dentro del componente, mientras `frame.input_blocked` sea true y el envío no esté avanzando, también se evita la reejecución inmediata mediante `additional_dispatch`, esperando a que el PTY quede disponible para escritura.
Además, al procesar los eventos X11 uno por uno en cada iteración del bucle, se vuelve a dedicar el procesamiento a la comunicación y al renderizado mientras continúen los eventos.

Primero, en la declaración de variables de `main()`, agregue variables que almacenen el evento a reintentar y el estado de preparación de la comunicación

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

A continuación, sustituya todo el bucle de eventos por lo siguiente. También incluye el procesamiento de cambios de tamaño, desplazamientos del foco y operaciones de finalización.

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

Incluso cuando se notifica el cierre de un PTY, se lee primero los datos de recepción restantes y luego se hace que la sesión determine el final. Cuando `dispatched.peer_closed` se convierte en true, la aplicación también finaliza.

### Agregar procesamiento de finalización

En el proceso de finalización, se detiene la recepción de eventos del componente antes de desecharlo. Tras desechar la sesión, se finaliza el proceso hijo y se recupera. Por favor, modifique lo siguiente entre el proceso de descarte del componente y el proceso de descarte del modelo de UI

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

Dado que la sesión hace referencia al terminal y al PTY, se descarta antes que cualquiera de ellos. Como la mera eliminación del PTY no recupera el proceso hijo, también se llama a `boxrig_posix_pty_wait()`. En esta aplicación sencilla, se adopta la política de forzar el cierre del proceso hijo directo al finalizar.

### Compilar y verificar el funcionamiento

Se modificará la lista de bibliotecas de Makefile de la siguiente manera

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

Esta es una especificación para reemplazar las existentes `LIBBOXRIG` y `libraries`. Al añadir `-lutil` a las existentes `LDLIBS`, se puede compilar manteniendo los nombres del código fuente y del archivo ejecutable sin cambios.

Al compilar y ejecutar, se mostrará el prompt del shell en lugar de una cadena fija. Si introduces algo como `echo hello` y el resultado se muestra en la ventana de boxrig UI, entonces ha tenido éxito.

A continuación, al ejecutar `stty size`, se mostrarán el número de líneas y el número de caracteres. En el estado inicial, es `25 80`. Cambia el tamaño de la ventana y ejecuta la orden de nuevo para confirmar que los valores cambian. Incluso al iniciar herramientas como vim, se utilizará el mismo aviso de cambio de tamaño.

## Elegir la visualización de IME y de sugerencias para GTK y Wayland

`ime_policy` en la configuración de generación de widgets de GTK 3/4 se elige entre el valor predeterminado `BOXRIG_GTK_IME_AUTO`, el valor típico de GTK `BOXRIG_GTK_IME_GTK` y el valor directo de IBus `BOXRIG_GTK_IME_IBUS`. AUTO compara el backend real de GDK, la versión de GTK, las funciones de entrada de Wayland y el módulo especificado. En GTK 4 a partir de 4.23.4, da prioridad a la entrada estándar de Wayland que corresponde al atributo de morfema, y en entornos antiguos o X11 se conecta directamente al IBus configurado.

El modo de visualización de candidatos se especifica mediante `candidate_policy` en la configuración de generación. El valor predeterminado `BOXRIG_UI_CANDIDATE_AUTO` utiliza la visualización de candidatos dentro del terminal mediante IBus directamente, y la visualización de candidatos del SO mediante la ruta estándar. `BOXRIG_UI_CANDIDATE_SYSTEM` solicita la visualización del SO, y `BOXRIG_UI_CANDIDATE_CLIENT` solicita la visualización dentro del terminal. CLIENT elige el IBus disponible para la selección automática, pero no sobrescribe las rutas GTK o los módulos especificados explícitamente. AUTO para GTK 4/X11 con SYSTEM especificado suele utilizar la entrada GTK.

Con `boxrig_gtk3_terminal_widget_get_ime_state()` o `boxrig_gtk4_terminal_widget_get_ime_state()`, se pueden consultar la ruta de entrada, el motivo de la selección, el propietario de la visualización de las sugerencias y el motivo por el que no están disponibles. La interfaz pública se encuentra en el [encabezado de entrada común de GTK](../../../include/boxrig/gtk/input.h). Si falla la conexión a IBus, se vuelve a la entrada normal y no se informa de que la visualización de sugerencias está disponible.

En Wayland nativo, se especifican `input_method` y `candidate_policy` de `boxrig_wayland_context_config`. El método de entrada predeterminado de la biblioteca es `BOXRIG_WAYLAND_IME_WAYLAND`. Si se requiere la misma selección automática que en el ejemplo incluido, especifique `BOXRIG_WAYLAND_IME_AUTO`. Los valores de configuración de los candidatos son comunes con GTK. La ruta efectiva se puede comprobar mediante el diagnóstico del contexto, y el estado de los candidatos mediante `boxrig_wayland_terminal_component_get_diagnostic()`.

Las opciones dentro del terminal se generan tanto con Cairo como con OpenGL, y se colocan de acuerdo con el caret y el área de visualización del terminal. Se muestra el rango que incluye la opción seleccionada y, si hay líneas que no caben en la visualización, se indica la dirección. Las operaciones utilizan la entrada por teclado del IME, y los clics o movimientos del ratón sobre las opciones no se transmiten al terminal subyacente. Al perder el foco, las opciones se eliminan. La eliminación de la visualización de opciones y la política para confirmar o cancelar el texto de preedición son ajustes independientes.

Los candidatos y el texto de preedición no se incluyen en el cuerpo del screen o del PTY del terminal. En un terminal normal, solo se pasa al PTY el texto confirmado. Si la propia aplicación posee un documento editable, se conecta el propietario del documento mediante la API de la sección siguiente.

## Entregar el documento de edición de la aplicación al IME

En un terminal normal, un proceso hijo como un shell edita la entrada. Los caracteres confirmados desde el IME se envían a PTY, y no se infiere el documento editado a partir de la pantalla ya mostrada. Si la propia aplicación gestiona el texto y el cursor, se puede utilizar la API de documento editado de view.

Guarda el ejemplo siguiente como `editable_document.c`. Permite probar cómo se publica el texto, cómo se sustituye de forma síncrona y cómo puede rechazar el cambio el propietario del documento, sin abrir una ventana. Usa el mismo propietario del documento cuando lo integres en un widget que reciba entradas del IME.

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

Se ejecuta con el siguiente comando. El objetivo de este ejemplo ya se ha añadido al Makefile existente para la guía.

```sh
make editable_document
./editable_document
./editable_document --reject
```

En caso de éxito, se muestra `前か語後 revision=2 cursor=9 pty=0`. En caso de denegación, se muestra `前かな後 revision=1 cursor=9 pty=0`. Una solicitud aplicada dos veces en la misma generación de entrada se convierte en `BOXRIG_UI_STALE`, y el cuerpo del texto no se modifica dos veces. Aquí se publica todo el cuerpo del texto. En documentos grandes, se publica una ventana finita que incluye el cursor y el anchor, y en `context_offset` se especifica la posición absoluta en bytes del inicio de la ventana.

### Conexión y propiedad de los widgets

Al conectarse a la entrada real, se reemplaza la vista generada en el ejemplo anterior por la vista del componente. Este es un ejemplo de cómo obtener el destino de conexión del documento en un componente X11.

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

Tanto en GTK 3/4 como en Wayland nativo, se utiliza `view()` de cada widget o componente. Cuando se utilicen por separado los adaptadores de entrada de bajo nivel de X11 y Win32, se debe especificar el destino mediante `set_editable_document()`. En los componentes de Win32, también es necesario realizar la configuración con `boxrig_win32_terminal_component_set_editable_document_provider(component, true)`.
La visualización del documento y la gestión del cursor de la aplicación son responsabilidad del propietario del documento. Las cadenas publicadas no se dibujan automáticamente en la pantalla del terminal.

El estado del texto principal y de las devoluciones de llamada es propiedad de la aplicación, y la vista copia el contexto público. El origen del documento obtenido tiene la misma vida útil que la vista. Las cadenas dentro de la instantánea son prestadas y solo se pueden referenciar hasta que se actualice el estado del documento a continuación. Si se desea guardar, se debe copiar usando la longitud. La ventana devuelta por `get_context()` no necesariamente está terminada en NUL en la posición de la longitud especificada.

La devolución de llamada síncrona compara el ID de documento de la solicitud, la revisión del cuerpo y el rango de bytes absoluto, y realiza la sustitución una sola vez. Antes de devolver `BOXRIG_UI_OK`, actualiza el cuerpo y adopta la siguiente revisión pasada y la posición del cursor. Si devuelve un fallo, no modifica el cuerpo. El estado de espera de procesamiento se puede devolver con `BOXRIG_UI_BUSY`. Dentro de la devolución de llamada, no se realiza espera de E/S, reentrada en el bucle de eventos, actualización de la API de documentos ni eliminación de la vista.
Cuando la eliminación a nivel de caracteres se refiere a una parte de un carácter compuesto, boxrig la ajusta para que sea una sustitución de todo el grafema, incluidos los caracteres que se conservan, antes de pasarla.

Si se modifica el cuerpo del documento en el lado de la aplicación, se avanza la revisión y se vuelve a publicar. Cuando solo cambia el cursor, los valores que se actualizan son únicamente cursor y anchor. La revisión del cuerpo del documento permanece igual. La generación de entrada gestionada por boxrig es independiente de la revisión del cuerpo del documento, e invalida el cambio de documento y las solicitudes de IME anteriores al cambio de cursor. Para cancelar la entrada de forma explícita, se utiliza `boxrig_ui_editable_document_invalidate_input()`.
La operación para eliminar un documento es `clear()`. Antes de liberar el estado del propietario, anula el registro con `set_apply_handler(document, NULL, NULL)`. Verifica el valor de retorno de cada operación, y también lleva a cabo los intentos de repetición pendientes de procesamiento desde el frame/dispach normal.

### Diferencia entre la provisión de contexto y la edición

Si solo se utiliza `publish_context()`, se proporciona el contexto y, al registrar al propietario sincrónico, se pueden recibir solicitudes de edición de GTK, Wayland y el XIM correspondiente. También son válidos un documento vacío y una selección vacía. Con `capabilities()` se pueden verificar por separado el contexto, la edición sincrónica y la retransformación de una selección no vacía. Este valor es una capacidad del lado del documento y no garantiza la compatibilidad del IME al que se conecta. Si un documento con solo contexto rechaza la eliminación, GTK, Wayland y XIM no transferirán los caracteres confirmados posteriores a PTY.

Win32 proporciona el contexto mediante `IMR_DOCUMENTFEED` y gestiona la retransformación de una selección explícita mediante una solicitud asíncrona existente. Se extrae la solicitud con `take_replacement()` y el resultado de su aplicación al cuerpo del texto se devuelve una sola vez con `complete_replacement()`. Solo registrar un propietario síncrono no hace que la confirmación normal del IME de Win32 cambie a entrada de documento. Los caracteres de confirmación normales se envían a PTY como de costumbre.

El límite predeterminado del contexto es de 64 KiB, y el de selección y sustitución es de 4 KiB. Si al publicar se supera el límite, se produce un fallo y se mantiene el documento anterior. La ventana que se pasa a Wayland y a XIM tiene un tamaño máximo de 4000 bytes. Si no se puede reservar un rango que incluya tanto el cursor como el anchor, no se admite. GTK y Wayland no envían contextos que contengan NUL, y XIM devuelve "no se admite" para el rango solicitado que contenga NUL o caracteres que no puedan representarse con la configuración regional. Consulta la [tabla de compatibilidad](../compatibility.md#cadena-periférica-del-ime-y-edición-sincronizada) para las versiones de IME verificadas, las restricciones de la posición de selección y el comportamiento en caso de no ser compatible.

## Mejoras adicionales

Con esto, se ha completado un terminal sencillo que utiliza boxrig UI. Los caracteres, los adornos, la entrada de teclas, las operaciones del ratón, etc., se dejan a los componentes, mientras que en la aplicación se conectan la ventana padre, el bucle de eventos, la comunicación y el cambio de tamaño.

Si se desean añadir más funcionalidades, las siguientes son opciones

| Tema de mejora | Dirección de implementación |
| :--- | :--- |
| Barra de desplazamiento | Restaura la configuración del componente al valor predeterminado `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD`. El ancho inicial también incluye el área de la barra de desplazamiento. |
| Título de ventana o portapapeles | Se utiliza `boxrig_x11_host_adapter` para el procesamiento del elemento host. Se especifica a quién pertenecen la ventana padre y los datos seleccionados, y se configuran las operaciones permitidas. |
| Cambio de fuente | Se utiliza `boxrig_x11_terminal_component_set_font_specification()`. Si también se permite cambiar el tamaño del contenedor padre, se completa `CONTENT_SIZE` hasta la asignación real. |
| Manejo del proceso hijo al finalizar | Se añade una política de realizar de forma gradual la solicitud de finalización y la recuperación, en lugar de forzar el cierre. |
| Otros sistemas de ventanas | Se utiliza la boxrig UI para Win32, GTK y Wayland. La conexión entre el modelo de UI y el terminal es común. Difieren la forma de pasar eventos y el método de disposición. |

Para obtener detalles sobre la API pública, consulte el [encabezado común de boxrig UI](../../../include/boxrig/ui/view.h) y el [encabezado del componente X11](../../../include/boxrig/x11/component.h). Una implementación que conecta más funciones se encuentra en el [ejemplo de aplicación de terminal](../../../examples/boxrig_term/).

---

## Apéndice. terminal simple completado

La versión completa de esta guía es [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c), común con la versión en japonés. El tamaño inicial es de 80 caracteres x 25 líneas y, si no se especifica ningún argumento, se inicia `/bin/sh -i`. En la versión completa, para facilitar la prueba del funcionamiento, también se permite especificar otro comando mediante argumentos.

Desde la raíz del repositorio, se puede compilar y ejecutar con lo siguiente

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

Si deseas probar otro comando, lo inicias de la siguiente manera, por ejemplo

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

El [Makefile](../../ja/step-by-step/Makefile) en el mismo directorio que el código fuente compila tanto la versión final `simple_core_term` para core como la versión final `simple_ui_term` para boxrig UI.

---

## Apéndice. Soporte para otras plataformas

### Wayland

En Wayland nativo, la aplicación gestiona el `wl_display` de la conexión, la cola de eventos dedicada y la superficie padre. Una vez que el contexto de gestión de conexiones creado con `boxrig_wayland_context_create()` esté en READY, se crea una superficie hijo bajo el padre con `boxrig_wayland_terminal_component_create()`.

Después de enviar una cola dedicada, se llama a `boxrig_wayland_context_dispatch()` y se sincroniza el modelo para avanzar el `frame()` del componente. El tamaño se pasa a `allocate()` en coordenadas lógicas de la superficie, y el destino de renderizado correspondiente al factor de escala lo prepara el componente. Los cambios de posicionamiento que requieren un commit padre se reciben mediante `take_host_action()`, y tras el commit del padre se comunica la finalización con `complete_parent_commit()`. Mientras se libera el destino de renderizado o se espera el callback de frame, se vuelve a la espera de eventos.

Al finalizar, se detiene el registro en espera y el callback. A continuación, se destruyen los componentes y el context en ese orden, y luego se liberan la surface padre, la cola y el display. El procesamiento del terminal y del modelo es común al del cuerpo principal. Para ejemplos de generación y conexiones en espera, consulta [native Wayland](../platforms/wayland.md).

### OpenGL

Al sustituir la función de generación de X11 por `boxrig_x11_opengl_terminal_component_create_child()`, se puede crear una ventana hija que se muestre con OpenGL. La ventana padre, `allocate()`, la transferencia de eventos, la sincronización del modelo y `frame()` son comunes al ejemplo de X11. El componente gestiona el contexto de renderizado y los recursos de visualización, y mientras sea necesario esperar a que finalice el renderizado, vuelve a esperar eventos. Al finalizar, se elimina el componente antes que la ventana padre y el display.

En Wayland existe `boxrig_wayland_opengl_terminal_component_create()`, y en Win32, `boxrig_win32_opengl_terminal_component_create_child()`. Se utilizan el padre, el posicionamiento, el procesamiento de eventos y el orden de eliminación de cada entorno. Para el caso de dibujar en buffers de fotogramas (FBO) o texturas propiedad de la aplicación, consulta la siguiente explicación del renderizador por sí solo y el [método de renderizado](../renderers.md#preparar-el-destino-de-renderizado-de-opengl).

### Comprobar la conexión OpenGL de GTK 3/4

Se puede compilar el driver mínimo que muestra un terminal en GtkGLArea para cada versión de GTK. El driver actual muestra un contenido de terminal fijo, verifica los píxeles y el diagnóstico, y luego finaliza.

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

El primer argumento se elige entre `cairo`, `prefer` y `require`. Cada uno corresponde a Cairo fijo, OpenGL preferido y OpenGL obligatorio. El valor `none` del segundo argumento representa el funcionamiento normal. Con `context` se inyecta un fallo en la creación del contexto, y con `capability` se inyecta la falta de las funciones GL necesarias. `prefer` verifica que se muestre con Cairo, y `require` verifica que se devuelva un diagnóstico sin completar el renderizado.
Estos son los argumentos del driver de verificación.

En los widgets públicos de GTK 3/4, se establece `render_policy` antes de la generación. El valor predeterminado es Cairo fijo. El siguiente ejemplo da prioridad a GL y, si no está disponible, vuelve a Cairo.

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

La preparación de GL avanza mediante realize de GTK y durante el renderizado, por lo que `active_backend` inmediatamente después de la generación es `NONE`. Llama a `frame()` como de costumbre y devuelve el control al bucle de eventos de GTK. La ruta posterior a la visualización y el motivo del fallo se pueden obtener con `boxrig_gtk3_terminal_widget_get_render_state()`. Si no se puede utilizar GL por ser una política obligatoria y no existe ninguna ruta de renderizado anterior que permita continuar, `frame()` fallará.
Incluso si se vuelve a Cairo según la política de prioridad, el diagnóstico de GL permanecerá. En GTK 4, sustituye `gtk3` por `gtk4` y `Gtk3` por `Gtk4` en el mismo ejemplo.

En los ejemplos de ambas versiones, al iniciar se puede seleccionar de la siguiente manera

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` prioriza OpenGL, `opengl` requiere OpenGL. El camino de renderizado real y el diagnóstico se registran en la salida estándar. Al iniciar el ejemplo con `BOXRIG_RENDERER_DEMO=1`, también se puede cambiar durante la ejecución. `Ctrl+Shift+F6` fija Cairo, `Ctrl+Shift+F7` prioriza OpenGL y `Ctrl+Shift+F8` requiere OpenGL.
Durante el cambio, emite `render-pending=1` y, una vez completado, emite `render-pending=0`, manteniendo la sesión del terminal.

Durante la ejecución, se cambia mediante `set_render_policy()`. Llámalo desde el hilo de propiedad de GTK, fuera de `frame()` y del proceso de renderizado de GTK.

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

Al aceptarse una solicitud, `pending` se establece en true y, una vez completado el renderizado de toda la superficie del destino de cambio, se establece en false. Incluso mientras se espera, continúe con `frame()` y el procesamiento de eventos de GTK. `active_backend` se actualiza solo después de que el renderizado del destino de cambio haya tenido éxito. Si la preparación falla, mantenga la ruta anterior desde la que se puede continuar y registre el fallo en `status` y `reason`. El mismo tratamiento se aplica al cambio de GL a Cairo.
Al volver a seleccionar una política GL fallida, se intentará la inicialización. No se volverá a intentar automáticamente en el procesamiento de fotogramas normal. Si solo se cambia el método de renderizado, se mantendrán el modelo de terminal, la vista, la posición del historial de desplazamiento, la selección, la síntesis de IME y las dimensiones efectivas de la celda.

El renderizado GL requiere OpenGL ES 3.0 o superior, o OpenGL de escritorio 3.3 core o superior. En GTK 3, se solicita con prioridad ES y, si no está disponible, se prueba GL de escritorio. La API real también depende del [contexto compartido de GDK](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c). El destino de renderizado puede ser RGBA de 8 bits cada canal, sRGB8 alpha8 o RGB8 opaco. No se pueden usar múltiples muestras. La ruta opaca de GTK 3 es RGB8 sin alfa. Para la visualización con transparencia se requiere un destino de renderizado con alfa.
La política de requisitos y la ruta efectiva se distinguen mediante [la configuración de renderizado común de GTK](../../../include/boxrig/gtk/rendering.h). En GTK 4, [se permiten ambas API en GtkGLArea](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html), y GTK elige la API según el entorno de ejecución. La API del contexto GL verificada por última vez puede determinarse mediante `is_gles` del estado de renderizado, y `graphics-api` en el ejemplo muestra `OpenGL` o `OpenGL ES`. GTK gestiona el contexto GL y la composición final, y boxrig renderiza el terminal en el destino de renderizado prestado.
El usuario debe manipular los widgets en el hilo de propiedad de GTK y mantener el modelo de terminal activo hasta que se eliminen los widgets. Los recursos GL que poseen los widgets se liberan mediante switch o unrealize, y al volver a renderizarlos se vuelven a construir a partir del contenido del terminal. El usuario no necesita eliminar el contexto GL ni el destino de renderizado de GTK, ni intercambiar buffers por su cuenta. `GSK_RENDERER` de GTK 4 es la configuración del método de composición propio de GTK. El método de renderizado de boxrig se elige mediante `render_policy`.
Incluso si se intercambian las texturas del lado de GTK, las partes no modificadas del terminal se transfieren desde el búfer de retención de boxrig.

La integración de OpenGL en la biblioteca GTK tiene `GTK_OPENGL=1` como valor predeterminado. Los artefactos exclusivos para Cairo se pueden generar con `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...`. Incluso con esta configuración, se pueden utilizar las API de política de renderizado. En modo preferente a GL, se vuelve a Cairo, y la generación con GL obligatorio devuelve `UNAVAILABLE`. El motivo del diagnóstico es `NOT_BUILT`. Aparte de las dependencias propias de GTK, no se requieren los encabezados de GL de boxrig ni libepoxy.
En las configuraciones compatibles con OpenGL, se requiere libepoxy durante el enlace estático. La restauración de Cairo en tiempo de ejecución no garantiza el arranque en caso de que la biblioteca a la que se enlaza no exista.

### Win32 (GDI)

`boxrig_win32_terminal_component_create_child()` crea una ventana hija bajo el `HWND` de una ventana padre existente. La aplicación debe preparar el padre y el bucle de mensajes, y ejecutar `pretranslate_message()`, la sincronización del modelo y `frame()`. Debe pasar el área del cliente a `allocate()`, y reflejar la cuadrícula finalizada en el terminal y en el PTY.

Si no hay procesamiento adicional, se espera la notificación de mensajes o comunicaciones. Tras cancelar el registro de espera y la entrada, se descarta el componente en el hilo de UI creado y se liberan los recursos del modelo, el terminal y el padre. Para ejemplos de generación y el manejo de la finalización del renderizado, consulte [Win32](../platforms/win32.md).

### Direct3D 11

`boxrig_win32_d3d11_terminal_component_create_child()` devuelve un componente común con Win32 estándar y gestiona la representación en GPU de la ventana hija. La entrada, `allocate()`, la sincronización del modelo y `frame()` son los mismos que en Win32 estándar. Se espera `activity_handle()` junto con los mensajes y, tras la notificación, se procesa la finalización del renderizado mediante `dispatch_activity()`. La generación, el renderizado y la eliminación se realizan en el hilo de UI creado, mientras que el padre y el modelo se mantienen hasta la eliminación del componente.

Cuando se compone sobre una texture propiedad de la aplicación, se utiliza el renderizador Direct3D 11, y se gestiona el dispositivo, el destino de renderizado, así como la aceptación o cancelación del resultado del renderizado. Para las conexiones por uso, consulte el [componente Direct3D 11](../d3d11-component.md) y el [renderizador Direct3D 11](../d3d11-renderer.md).

---

## Apéndice. Uso del renderizador

El componente gestiona de forma conjunta el posicionamiento en la ventana, la entrada, la fuente, el destino de renderizado y la finalización de la visualización. Cuando se compone el terminal en un FBO o texture propiedad de la aplicación, se utiliza únicamente el renderizador.

En el renderizador por sí solo, la aplicación gestiona la creación de la vista, la sincronización con la disposición de la vista de la UI, la preparación de fotogramas, la aceptación o cancelación del resultado del renderizado, y la vida útil de los recursos. El renderizador no realiza la visualización en la ventana, el intercambio, la lectura de píxeles ni la espera a que finalice.

Para ejemplos de renderizado en un FBO de OpenGL y de renderizado en una textura de Direct3D 11, consulta el [modo de renderizado](../renderers.md) para el procesamiento de fotogramas común.
