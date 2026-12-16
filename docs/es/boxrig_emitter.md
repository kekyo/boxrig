# Emitir la secuencia de control y verificarla

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · Español · [Français](../fr/boxrig_emitter.md) · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · [Português](../pt/boxrig_emitter.md) · [Русский](../ru/boxrig_emitter.md) · [简体中文](../zh-CN/boxrig_emitter.md)

Al usar `boxrig_emitter`, puedes probar uno por uno el color, el cursor, las imágenes, las entradas de teclado, etc., y verificar la visualización y la respuesta del terminal. Es una herramienta CLI que emite caracteres de comprobación, secuencias de control y consultas, y puede ejecutarse también en terminales distintos de boxrig. Si deseas conocer los resultados de la visualización, comienza con los breves ejemplos de ejecución de esta página. Si deseas investigar la interpretación de la secuencia de bytes enviada y el rango de compatibilidad, pasa a la guía de especificaciones al final.

## Compilar y ejecutar

La versión para Linux se crea con `make native` y la versión para Windows con `make win32`. Si solo se requieren las herramientas, se pueden especificar directamente los siguientes productos.

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

La versión para Windows es `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` e `i686\boxrig_emitter.exe`. No es necesario que sea del mismo ABI que el terminal en el que se ejecutará, pero elija la versión que pueda ejecutarse en el sistema operativo.

## Primera verificación

A continuación se muestra un ejemplo de cómo comprobar el retroceso en el terminal X11 de boxrig. Se puede observar que la C al final de `ABC` desaparece y queda `AB`. Primero, crea también `boxrig_term` en la [guía de compilación](./building.md#compilar-para-linux).

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

El caso, tras emitir `ABC`, elimina el C final usando BS y un espacio en blanco. Compare la descripción de `EXPECT` con la visualización desde `BEGIN` hasta `END` y compruebe que quede `AB`. Para omitir la espera por Enter al finalizar, añada `--no-hold`.

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## Seleccionar caso

A continuación se muestra el comando para revisar en una lista los casos disponibles, leer la descripción de Kitty graphics y, a continuación, ejecutar dicho caso. Al ejecutarlo en el terminal correspondiente, se podrá comprobar la visualización mediante la transferencia y colocación de imágenes.

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list` enumera el nombre, la categoría y el tipo de entrada/salida, y `--describe` muestra el resultado esperado y la operación. Para `-t` se especifica un único nombre. A continuación se muestra un ejemplo de cómo mostrar `kitty-image-static` con `boxrig_term`.

![Ejemplo de visualización de Kitty graphics](../../images/kitty-image-static.png)

## Comprobar la salida y la respuesta

Por favor, compruebe por separado el hecho de que se haya producido la salida y el resultado de que la vista haya interpretado correctamente.

`output` es el caso en el que se observa la visualización, `round-trip` es el caso en el que se lee la respuesta del terminal, y `interactive` es el caso en el que el usuario introduce teclas, etc. `frontend` intenta operaciones que no pueden realizarse únicamente con la secuencia de control, como el redimensionamiento o el texto de preedición del IME.

`--no-hold` omite la espera al final. No es una especificación para automatizar las consultas ni las operaciones interactivas en sí. Incluso si solo se guarda la salida en un archivo, no se pueden verificar las respuestas ni el renderizado del terminal. Las verificaciones automáticas existentes comprueban la salida real y los resultados del core en [tests/test_emitter.c](../../tests/test_emitter.c).

Los casos con `host-effect` también afectan a estados fuera de la pantalla, como el título, el portapapeles y las notificaciones. `clipboard-write` modifica el contenido en el `boxrig clipboard fixture`, y `clipboard-read` devuelve el contenido al proceso hijo si se permite. Por defecto, se rechaza la lectura del terminal adjunto. Para notificaciones e imágenes externas se requieren `BOXRIG_ALLOW_NOTIFICATIONS=1` y `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`, respectivamente.

Incluso si se configura el permiso, no se tendrá éxito si el destino de conexión no dispone de la función. Por ejemplo, el terminal incluido en Wayland nativo no conecta el proveedor OSC 52. En Windows, también influye la reemisión de la secuencia de control mediante ConPTY. Consulte también [Compatibilidad por entorno](./reference/platform-support.md).

## Lista de casos

`--list` del archivo ejecutable es la lista actual. A continuación se muestran todos los casos agrupados por uso.

| Uso | Nombre del caso |
| --- | --- |
| Comunicación | `transport-bytes` |
| Carácter | `text-ascii`, `text-cjk`, `text-combining`, `text-long-grapheme`, `text-ligatures`, `text-complex-scripts`, `text-bidi`, `text-emoji`, `text-ambiguous-width`, `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| Cursor y edición | `cursor-movement`, `character-editing`, `line-scrolling`, `tab-stops`, `erase-display`, `erase-line`, `selective-erase`, `margins`, `save-restore-soft-reset`, `cursor-style-protection` |
| Modo | `standard-modes`, `private-modes`, `alternate-screen-modes`, `title-stack` |
| Decoración y color | `sgr-attributes`, `sgr-ansi-colors`, `sgr-extended-colors`, `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| Imagen | `kitty-image-static`, `kitty-image-external`, `kitty-animation-direct`, `kitty-animation-client`, `kitty-animation-loop`, `kitty-animation-compose` |
| Consulta | `query-cursor-position`, `query-device-status`, `query-device-attributes`, `query-modes`, `query-decrqss`, `query-colors`, `clipboard-read`, `notification-query`, `query-kitty-graphics`, `query-kitty-keyboard` |
| Entrada interactiva | `input-key`, `input-application-cursor`, `input-application-keypad`, `input-kitty-keyboard`, `input-paste`, `input-focus`, `input-mouse`, `input-ime-commit` |
| Operaciones de ventana | `frontend-resize`, `frontend-scrollback`, `frontend-font-zoom`, `frontend-ime-preedit` |
| Recuperación desde no compatible | `safe-no-op`, `unsupported-recovery` |

## Guía sobre las especificaciones compatibles

Consulte la [secuencia de terminal](./reference/terminal-sequences.md) para los valores de la secuencia de control y de la respuesta, la [especificación de imagen](./reference/graphics.md) para el formato de imagen y el límite máximo, y la [compatibilidad por entorno](./reference/platform-support.md) para las condiciones del SO, el IME y el renderizado. La configuración de boxrig_term se encuentra en el [terminal adjunto](./boxrig_term.md).

[Índice de documentación](./index.md)
