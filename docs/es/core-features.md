# Ajustar las funciones y el tamaño de boxrig core

[English](../en/core-features.md) · [العربية](../ar/core-features.md) · Español · [Français](../fr/core-features.md) · [हिन्दी](../hi/core-features.md) · [日本語](../ja/core-features.md) · [한국어](../ko/core-features.md) · [Português](../pt/core-features.md) · [Русский](../ru/core-features.md) · [简体中文](../zh-CN/core-features.md)

En boxrig core, se pueden seleccionar las funciones que se utilizarán en la aplicación en el momento de la compilación. Por ejemplo, en un terminal de escritorio se pueden usar la representación Unicode y la pantalla alternativa, mientras que solo se excluye el procesamiento de imágenes para distribuir el binario. Al elegir la configuración, compare tanto el tamaño del código y de las constantes incluidos en el archivo ejecutable como la memoria que debe reservarse para cada terminal.

## Elegir la estructura a partir de las funcionalidades necesarias

Una celda es la unidad que almacena los caracteres y los atributos de visualización en la pantalla. La posición del cursor y el cambio de pantalla se especifican mediante la secuencia de control VT enviada por el interlocutor de comunicación.

| Uso | Especificación durante la compilación | Comportamiento resultante e impacto en el tamaño |
| --- | --- | --- |
| terminal interactivo | celda Unicode predeterminada y control VT extendido | Se pueden utilizar pantallas alternativas, imágenes, búsquedas, etc., para aplicaciones de pantalla completa |
| terminal de escritorio para texto | `BOXRIG_FEATURE_KITTY_GRAPHICS=0` | Se mantiene la representación Unicode y las pantallas alternativas, y se excluye el procesamiento de imágenes Kitty y libpng de los objetos de enlace |
| Herramienta para buscar en la salida del terminal sin mostrarla en la pantalla | `BOXRIG_FEATURE_TEXT_MONITOR=0`, `BOXRIG_FEATURE_TEXT_RECOGNIZER=0` | Utiliza la búsqueda normal de cadenas y omite el búfer empleado para el monitoreo y el reconocimiento mediante expresiones regulares |
| Visualizador de registros que muestra la salida de comandos con colores | `BOXRIG_FEATURE_EXTENDED_VT=0` | Utiliza celdas Unicode y limita la secuencia de control a los usos en la visualización de registros, como la especificación de colores y la eliminación de líneas |
| Visualización de registros con ASCII y 16 colores | `BOXRIG_FEATURE_COMPACT_CELLS=1` | Utiliza una única pantalla sin historial de desplazamiento y almacena 1 celda con 2 bytes |

La celda Unicode conserva el conjunto de caracteres y el ancho de visualización. En la configuración predeterminada, por ejemplo, `e` y el acento combinado (U+0301) ocupan juntos 1 columna, y `가` del hangul (U+AC00) ocupa 2 columnas. El glifo en la pantalla es obtenido por el lado del renderizado desde la fuente tipográfica. [Ancho de los caracteres y fuente tipográfica](./fonts-and-layout.md)

Los 2 bytes de la celda pequeña se utilizan para 1 byte de carácter ASCII y 4 bits cada uno para el color de primer plano y el color de fondo. Las posiciones de código de caracteres Unicode que no se pueden mostrar se representan con un `?` en una columna por cada una. La codificación de caracteres y el formato de celda que se usan en el canal de comunicación son configuraciones separadas. Se pueden recibir cadenas multilingües con UTF-8 estándar, y para conexiones que usan otra codificación de caracteres se puede registrar un conversor. [Conexión del conversor de codificación de caracteres](./encoding-hooks.md)

## Crear un SDK especificando funcionalidades

Este es un ejemplo de cómo crear un SDK estático para un terminal que no maneja imágenes. Ejecútelo en la raíz del árbol de fuentes. [Preparación para la compilación](./building.md)

```sh
make install-core BUILD_DIR=build/text-terminal \
  CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0' PREFIX="$PWD/build/text-sdk"
```

En `build/text-sdk` se incluirán la biblioteca estática y los encabezados. Si solo deseas compilar la biblioteca, ejecuta `make core` con los mismos `BUILD_DIR` y `CPPFLAGS`.

En el archivo fuente `<boxrig/config.h>` se definen los valores predeterminados mediante `#ifndef`. Los valores que se pueden usar en `CPPFLAGS` son los literales enteros `0` y `1`. Como el SDK distribuido incluye el encabezado que fija los valores durante la compilación, el lado que lo utiliza emplea las bibliotecas del mismo SDK que este encabezado. La comprobación de funcionalidades se realiza con valores, como en `#if BOXRIG_FEATURE_ENCODING_HOOKS`. Una redefinición que entre en conflicto con el SDK es un error de compilación. [Encabezado de configuración](../../include/boxrig/config.h)

## Definición de funciones y valores predeterminados

A todos los nombres de tabla se les añadirá `BOXRIG_FEATURE_`. La columna de valores de la derecha es el valor predeterminado cuando se especifica `COMPACT_CELLS=1`.

| Definición | Celda Unicode | Celda ASCII/16 colores | Funciones disponibles con `1` |
| --- | ---: | ---: | --- |
| `COMPACT_CELLS` | 0 | 1 | Una sola pantalla sin historial de desplazamiento que mantiene ASCII y 16 colores |
| `EXTENDED_VT` | 1 | 0 | Control VT extendido y solicitudes del host como el título |
| `LOG_CURSOR` | 0 | 0 | Añade el movimiento del cursor, el cambio de modo de visualización y la eliminación de la pantalla a la visualización de registro. Está incluido de forma estándar en el control VT extendido |
| `ENCODING_HOOKS` | 1 | 1 | Registra un conversor externo de codificación de caracteres para cada terminal |
| `KITTY_GRAPHICS` | 1 | 0 | Transferencia y posicionamiento de imágenes Kitty. Utiliza libpng y zlib |
| `TEXT_MONITOR` | 1 | 0 | Monitoreo de la aparición de una cadena especificada |
| `TEXT_RECOGNIZER` | 1 | 0 | Reconocimiento de cadenas en el terminal mediante expresiones regulares |
| `HISTORY_DEFLATE` | 1 | 0 | Compresión del historial de desplazamiento con zlib |
| `CHECKPOINT` | 1 | 0 | Guardado y restauración del estado del terminal mediante puntos de control que utilizan zlib |
| `ALT_SCREEN` | 1 | 0 | Reservar una pantalla alternativa para aplicaciones de pantalla completa, independientemente de la pantalla principal |

En la configuración de Unicode, se pueden seleccionar cada función por separado. Por ejemplo, incluso con `HISTORY_DEFLATE=0`, si se especifica el número de líneas en `scrollback_capacity` al generarla, se puede conservar el historial de desplazamiento sin comprimirlo. Incluso en una configuración sin supervisión ni reconocimiento, la búsqueda normal de cadenas sigue estando disponible. Si se desactivan tanto las imágenes como la compresión del historial y los puntos de control, también desaparece la dependencia de zlib.

Por ejemplo, con el siguiente comando se puede crear un core que conserve los caracteres Unicode, el ancho de columna y el gancho de conversión externo, y que reduzca la secuencia de control para el registro. Es una de las configuraciones cuyos tamaños se comparan en la tabla de la sección siguiente.

```sh
flags='-DBOXRIG_FEATURE_EXTENDED_VT=0 -DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
flags="$flags -DBOXRIG_FEATURE_TEXT_MONITOR=0 -DBOXRIG_FEATURE_TEXT_RECOGNIZER=0"
flags="$flags -DBOXRIG_FEATURE_HISTORY_DEFLATE=0 -DBOXRIG_FEATURE_CHECKPOINT=0"
make core BUILD_DIR=build/unicode-log CPPFLAGS="$flags -DBOXRIG_FEATURE_ALT_SCREEN=0"
```

Con las celdas compactas puedes prescindir de utf8proc, libpng y zlib. Solo puedes combinar esta configuración con `LOG_CURSOR` y `ENCODING_HOOKS`. Si activas explícitamente el modo VT ampliado o cualquiera de las 6 funciones de terminal de la tabla anterior, la cabecera de configuración genera un error. La API pública de la versión compacta permite crear y redimensionar el terminal, recibir datos, leer las celdas y el cursor y enviar texto y bytes sin procesar. Elige la configuración Unicode si tu aplicación utiliza la interfaz estándar o eventos de teclado o pegado. Consulta la [API pública del terminal](../../include/boxrig/terminal.h).

## Tamaño del código y uso de memoria por configuración

La siguiente tabla muestra valores medidos al enlazar en tiempo de compilación un controlador en C que maneja el mismo registro en Linux x86-64, GCC 13.3.0 y `-O2`. Cada terminal se configuró con 80 columnas × 24 filas y 0 filas de historial de desplazamiento. El código y los datos de solo lectura corresponden al tamaño de las secciones del ELF tras el enlace. El montón representa el número de bytes solicitados que se reservan justo después de generar el terminal.

| Configuración | Código (`.text`) | Constantes (`.rodata`) | Memoria dinámica inicial |
| --- | ---: | ---: | ---: |
| Terminal Unicode predeterminado | 435,168 B | 385,492 B | 5,287,962 B |
| Terminal Unicode, sin imágenes, monitoreo, reconocimiento, compresión de historial de desplazamiento, puntos de control ni pantalla alternativa | 131,646 B | 348,724 B | 1,226,544 B |
| Mismo terminal Unicode que arriba, con la secuencia de control limitada a registros | 123,278 B | 348,340 B | 160,920 B |
| Registro ASCII, con gancho de conversión | 15,167 B | 872 B | 4,848 B |
| Registro ASCII, sin hook de conversión | 11,614 B | 872 B | 4,768 B |

El uso de la heap también varía según el número de filas y columnas de la pantalla. Con 40 columnas × 15 filas, 600 celdas en ASCII y de 16 colores ocupan 1.200 bytes. La heap inicial de este terminal era de 1.984 bytes sin hooks y de 2.064 bytes con ellos. En las aplicaciones que abren varios terminales simultáneamente, se requiere memoria para la pantalla y el historial de desplazamiento por cada terminal. Al estimar la memoria total de la aplicación, incluya también los datos de envío y recepción en el punto máximo, los conversores, las fuentes, el búfer de renderizado y el área de gestión del asignador.
Con `make test-embedded-log` se puede reproducir la medición con las mismas condiciones. [Controlador utilizado para la medición](../../tests/measure_embedded_core.c)

## Secuencia de control utilizable en los registros

En `EXTENDED_VT=0`, se manejan el retorno de carro (CR), el salto de línea (LF), el retroceso (BS) y la tabulación horizontal (HT). Se produce el salto de línea al final de la línea y el desplazamiento en la parte inferior de la pantalla. El `CSI` de una tabla es una secuencia de byte ESC (`0x1b`) y `[`.

| Uso | Especificación |
| --- | --- |
| Color del carácter y color de fondo | `CSI … m`. Primer plano `30–37`, `90–97`, fondo `40–47`, `100–107`. Con `39` y `49` se restablece cada color a su valor predeterminado. Con `0` se restablecen ambos. |
| Eliminación de líneas | `CSI 0 K` desde el cursor hasta el final de la línea, `CSI 1 K` desde el inicio de la línea hasta el cursor, `CSI 2 K` toda la línea. |
| Especificación de posición con `LOG_CURSOR=1` | `CSI n A/B/C/D` para movimiento relativo, `CSI n G` para especificación de columna, `CSI row ; column H/f` para especificación de fila y columna. Las filas y columnas se cuentan a partir de 1. |
| Mostrar y eliminar con `LOG_CURSOR=1` | Mostrar o ocultar el cursor con `CSI ? 25 h/l`. Eliminar desde el cursor hasta el final de la pantalla, desde el inicio de la pantalla hasta el cursor y toda la pantalla con `CSI 0/1/2 J` |

Por ejemplo, `"\r\033[32mOK\033[K"` escribe `OK` en verde al inicio de la línea y borra la antigua visualización que queda a su derecha. La especificación de título (OSC) y la cadena de control de dispositivo (DCS) se saltan hasta el final en la visualización del registro. La imagen de Kitty en configuración Unicode es otra función que se elige mediante `KITTY_GRAPHICS`. [Secuencia de control manejada por un terminal normal](./reference/terminal-sequences.md)

## Visualización de registro en ASCII y con 16 colores

Este es un ejemplo de cómo mostrar registros en serie de caracteres alfanuméricos recibidos en UTF-8. Se selecciona una celda ASCII de 16 colores y se utiliza una SDK sin el gancho de conversión externo.

```sh
sdk="$PWD/build/serial-sdk"
flags='-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0'
make install-core BUILD_DIR=build/serial CPPFLAGS="$flags" PREFIX="$sdk"
cc -std=c99 -I"$sdk/include" tests/test_embedded_log.c \
  "$sdk/lib/libboxrig.a" -lm -o build/serial/log-demo
build/serial/log-demo
```

El último comando envía el registro al terminal y, a continuación, comprueba el desplazamiento, los colores, la eliminación del final de línea y el rango de cambios, y emite `PASS`. [Controlador C que envía el registro](../../tests/test_embedded_log.c)

### Dibujar las celdas que han sido modificadas

Obtén los valores iniciales con `boxrig_terminal_config_default()`, configura `columns` y `rows` y genera el terminal. En celdas pequeñas, establece `scrollback_capacity` en el valor predeterminado `0`. Pasa los bytes recibidos a `boxrig_terminal_feed()`, y una vez comprobado el número de bytes procesados, puedes dibujar el área de modificación con la siguiente función. A `paint` se le pasa la función del lado de la aplicación que dibuja caracteres y color de fondo en la posición especificada.

```c
#include <boxrig/terminal.h>

void draw_log(boxrig_terminal *terminal,
    void (*paint)(size_t row, size_t column, const boxrig_cell_view *cell))
{
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        for (size_t i = 0; i < dirty.column_count; ++i) {
            size_t column = dirty.column + i;
            boxrig_cell_view cell;
            if (boxrig_terminal_get_cell(terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK)
                paint(dirty.row, column, &cell);
        }
    }
}
```

Los extremos de las filas y columnas que se utilizan en la API son 0. En las celdas pequeñas, `cell.text[0]` es un carácter ASCII, y `foreground.index` y `background.index` son números de color del 0 al 15. También debe volver a rellenar los espacios eliminados con el color de fondo. Solo se puede consultar el texto de una celda hasta que se cambie el terminal a continuación.

Al cambiar el tamaño de una pantalla con celdas ASCII de 16 colores, se conservan las celdas que coinciden en la esquina superior izquierda y se vuelve a dibujar toda la pantalla en el siguiente fotograma. Usa `boxrig_terminal_invalidate()` para solicitar un redibujado completo. Si superpones el cursor, consulta su posición y visibilidad con `boxrig_terminal_get_cursor()`. Si usas LovyanGFX con Arduino o ESP-IDF, [`draw()` de boxrig UI](./platforms/lovyangfx.md) se encarga del dibujo. Si dibujas por tu cuenta con una biblioteca como [LVGL](https://github.com/lvgl/lvgl/), implementa una función equivalente a `paint`.

[índice de la documentación](./index.md)
