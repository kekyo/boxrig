# boxrig

Biblioteca en C99 para integrar un terminal en tus aplicaciones.

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · Español · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

> Esta traducción automática del [original en japonés](./README_ja.md) puede contener errores. Agradecemos las correcciones mediante pull requests.

## ¿Qué es boxrig?

Con boxrig puedes crear aplicaciones de terminal que muestran la salida de un shell o de un comando y permiten interactuar con ellos mediante el teclado y el ratón.

boxrig gestiona los estilos de texto, el desplazamiento, las imágenes, los métodos de entrada (IME) y la selección de texto. También puedes usarlo para crear un terminal conectado a un servidor remoto o un emulador de terminal en modo texto.

Imagina el motor de terminal de `xterm` convertido en una biblioteca reutilizable, con secuencias de escape modernas y elementos de interfaz para el terminal. Su API permite adaptarlo a distintos entornos.

La API pública está escrita en C99 y se puede usar desde C++ o a través de una interfaz de funciones externas (FFI).

## Funciones

- Texto multilingüe en UTF-8, caracteres combinantes, emojis, texto bidireccional y fuentes de reserva
- 16 colores, 256 colores y RGB, estilos de texto, cursor, desplazamiento y cambio de pantalla
- Imágenes dentro del terminal mediante Kitty graphics
- Entrada de teclado y ratón y pegado de texto
- Selección, copia y búsqueda de texto, detección de apariciones y resaltado de coincidencias
- Entrada de texto y visualización del texto en composición con IBus, fcitx 5/4 y el IME de Win32
- Fuentes, colores, fondos, transparencia y barras de desplazamiento configurables
- Compatibilidad con X11, Wayland, GTK 3/4 y Windows (Win32)
- Compatibilidad con Arduino y ESP-IDF mediante [LovyanGFX](https://github.com/lovyan03/LovyanGFX)
- Aceleración con OpenGL (GL3, EGL) y Direct2D/Direct3D

Las siguientes capturas muestran el terminal de ejemplo `boxrig_term`. Consulta [Compatibilidad](./docs/es/compatibility.md) para saber qué funciones admite cada entorno.

Un shell en boxrig

![Ejemplo de visualización del shell](./images/shell.png)

Una imagen dentro del terminal con Kitty graphics

![Imagen mostrada con Kitty graphics](./images/kitty-image-static.png)

Fondo transparente

[elder-terms](https://github.com/kekyo/elder-terms/) superpone una imagen al fondo del terminal y le aplica transparencia.

![Ejemplo de visualización con fondo transparente](./images/transparent-background.png)

Portada mostrada por [scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/) con Kitty graphics

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

El equipo de boxrig también desarrolla [elder-terms](https://github.com/kekyo/elder-terms/). Prueba este terminal para ver cómo se combinan muchas de las funciones de boxrig en una aplicación real.

Para probar boxrig en un dispositivo integrado, puedes usar la demostración para [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## Ejemplos de implementación

boxrig ofrece dos bibliotecas, boxrig core y boxrig UI.

- boxrig core interpreta las secuencias de bytes y gestiona los caracteres, los atributos, la pantalla y el historial. Es independiente del sistema de ventanas y de los dispositivos de entrada y salida, por lo que puedes usar tu propio motor de renderizado. También permite extraer y buscar texto y convertir las entradas en secuencias de bytes para su envío. Tu aplicación se encarga del renderizado, la entrada de los dispositivos y la comunicación.
- boxrig UI utiliza boxrig core y se encarga del renderizado y de la entrada en dispositivos concretos. Su API permite controlar widgets de X11 y controles de Win32 con unas pocas líneas de código, lo que facilita integrar un terminal en tu aplicación.

Los siguientes ejemplos de boxrig UI y core son fragmentos de aplicaciones.

### Añadir un terminal a una aplicación

En X11, crea primero el terminal, después el modelo de la interfaz y por último el componente que contiene la ventana hija.

Este fragmento usa boxrig UI y presupone que ya has preparado la conexión X11 `display` y la ventana padre `window`.

```c
    // Obtener la información de configuración de boxrig UI.
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // Inicialización de boxrig UI
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

Coloca el componente en la ventana padre y conéctalo al bucle de eventos. Para mostrar texto, pasa los datos recibidos al terminal, sincroniza los cambios y dibuja el contenido.

El siguiente fragmento muestra «Hello boxrig UI!» en rojo.

```c
    // Cadena que contiene una secuencia de escape para el renderizado de texto en rojo
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // Introduce una cadena en boxrig y haz que el boxrig UI realice su renderizado.
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

Al salir, libera cada objeto antes de liberar aquellos a los que hace referencia. Después puedes cerrar la ventana padre y la conexión X11.

```c
cleanup:
    // Procesamiento de finalización
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

Encontrarás el ejemplo completo en la [guía paso a paso de boxrig UI](./docs/es/step-by-step/step-by-step-ui.md#implementación-de-la-primera-versión).

### Interpretar la salida del terminal sin pantalla

Con boxrig core puedes leer los caracteres y sus atributos una vez interpretadas las secuencias de control. Este ejemplo envía un texto con una secuencia que selecciona el rojo y lee el carácter `H` y el índice de color `1` de la primera celda.

```c
    // Obtener la información de configuración de boxrig
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // Cadena que contiene una secuencia de escape para el renderizado de texto en rojo
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // Inicializar boxrig core
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // Introduce una cadena en boxrig y obtén de boxrig la información que debe ser renderizada.
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // Mostrar la información obtenida (en este caso, verificar el color)
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // Procesamiento de finalización
    boxrig_terminal_destroy(terminal);
    return result;
```

El ejemplo imprime los datos que acaba de leer. Con boxrig core, tú decides cómo dibujar el terminal. Si los atributos indican que el texto es rojo, usa las funciones gráficas de tu entorno para dibujarlo en ese color.

Consulta el ejemplo completo en la [guía para crear un terminal con boxrig core](./docs/es/step-by-step/step-by-step-core.md).

## Estructura de la biblioteca

| Objetivo | Componentes |
| --- | --- |
| Incrustar un terminal en una pantalla existente | boxrig UI y componentes para X11, GTK 3/4, Wayland nativo y Win32 |
| Mostrar un terminal en la pantalla de un microcontrolador | [boxrig UI para LovyanGFX](./docs/es/platforms/lovyangfx.md). Se utiliza la misma biblioteca en Arduino IDE, PlatformIO y ESP-IDF, y se puede seleccionar la funcionalidad durante la compilación. |
| Implementar uno mismo el método de renderizado | boxrig core. Añadir UI común y API de renderizado según sea necesario |
| Comunicarse con el shell o con otros procesos | Sesión y PTY POSIX, o PTY Win32 |
| Usar OpenGL o Direct3D 11 | Cualquier biblioteca de renderizado compatible |

Tu aplicación proporciona la ventana, el bucle de eventos y la conexión al otro extremo. [Conceptos básicos](./docs/es/architecture.md) explica el papel de cada componente. Los requisitos del sistema dependen de las bibliotecas que uses. En Windows, el PTY requiere Windows 10 versión 1809 o posterior. Consulta [Compatibilidad](./docs/es/compatibility.md).

Los archivos que debes incluir en una aplicación para Windows dependen de si usas enlace estático o DLL y de qué versión de ConPTY eliges. Consulta las [condiciones de distribución](./docs/es/reference/distribution.md).

---

## Primeros pasos

La [guía de inicio](./docs/es/getting-started.md) te ayuda a elegir un entorno y una forma de usar la biblioteca. Para compilarla desde el código fuente, consulta [Compilación e instalación](./docs/es/building.md).

Si aprendes mientras creas una aplicación, elige una guía adecuada a tu objetivo.

- [Integrar un terminal con boxrig UI](./docs/es/step-by-step/step-by-step-ui.md)
- [Crear un terminal a partir de boxrig core](./docs/es/step-by-step/step-by-step-core.md)
- [Ejecutar el ejemplo de terminal incluido](./docs/es/boxrig_term.md)
- [Probar las secuencias de control](./docs/es/boxrig_emitter.md)

## Guías detalladas

En el [índice de la documentación](./docs/es/index.md) encontrarás guías de integración, instrucciones para cada función y especificaciones. Empieza por la guía de inicio y consulta después las páginas de las funciones que necesites.

Puedes ajustar el tamaño del código de core y la memoria que consume cada terminal eligiendo las funciones que usa tu aplicación. Para las conexiones que usan una codificación distinta de UTF-8, puedes registrar un conversor por terminal. Consulta [Funciones y tamaño de core](./docs/es/core-features.md) y [Uso de conversores de codificación](./docs/es/encoding-hooks.md).

---

## Licencia

boxrig se distribuye bajo la [licencia MIT](./LICENSE). Las bibliotecas y los archivos incluidos en cada distribución conservan sus respectivas licencias. Consulta la [guía de licencias de terceros](./packaging/licenses/README_es.md).
