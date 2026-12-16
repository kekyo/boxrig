# Usar el terminal incluido

[English](../en/boxrig_term.md) · [العربية](../ar/boxrig_term.md) · Español · [Français](../fr/boxrig_term.md) · [हिन्दी](../hi/boxrig_term.md) · [日本語](../ja/boxrig_term.md) · [한국어](../ko/boxrig_term.md) · [Português](../pt/boxrig_term.md) · [Русский](../ru/boxrig_term.md) · [简体中文](../zh-CN/boxrig_term.md)

`boxrig_term` es un ejemplo de código de implementación de terminal que opera un shell utilizando las API públicas de boxrig core y boxrig UI. Puedes probar caracteres con color, imágenes, selección y copia, IME, transparencia de fondo, etc., y verificar desde el código fuente cómo integrarlo en una aplicación. A continuación, se muestra un ejemplo de cómo mostrar la salida del shell con `boxrig_term`.

![Ejemplo de visualización de la operación de un shell con boxrig_term](../../images/shell.png)

En esta página se explica cómo iniciar un ejemplo de implementación y probar su visualización y operación. Las variables de entorno y los atajos que se muestran aquí son configuraciones exclusivas para `boxrig_term`. Desde las aplicaciones que utilizan la biblioteca, se configuran mediante las API de cada función.

## Objetivo y preparación de la demostración

En `boxrig_term`, el contenido del terminal está a cargo del core, mientras que el UI se encarga del renderizado y de la recepción de entrada. El inicio del shell, la comunicación y el bucle de eventos se conectan desde el lado de la aplicación. Si deseas comprobar los roles con un código breve, consulta [ejemplo de implementación en README](../../README_es.md#ejemplos-de-implementación). Si vas a crear un terminal de forma gradual, consulta [guía paso a paso para UI](./step-by-step/step-by-step-ui.md). Puedes seguir toda la implementación desde aplicaciones de [X11](../../examples/boxrig_term/x11/application.c), [GTK 3](../../examples/boxrig_term/gtk3/application.c), [GTK 4](../../examples/boxrig_term/gtk4/application.c), [Wayland](../../examples/boxrig_term/wayland/application.c) y [Win32](../../examples/boxrig_term/win32/application.c).

Siga los [pasos de compilación](./building.md). En Linux, ejecute `make native` y en Windows, `make win32`. Asegúrese de tener las bibliotecas de GUI y el entorno de ejecución necesarios. No se podrá realizar la demostración del terminal si solo se compila el core.

Si desea mantener el contenido de la visualización constante para su revisión, puede iniciar [boxrig_emitter](./boxrig_emitter.md) como un proceso hijo. Si desea aprender paso a paso cómo utilizar la biblioteca, consulte [UI step-by-step](./step-by-step/step-by-step-ui.md).

## Ejecutar en cada entorno

Desde la raíz del repositorio, se ejecuta el comando del entorno que se utilice.

```sh
./build/boxrig_term/x11/boxrig_term
./build/boxrig_term/gtk3/boxrig_term
./build/boxrig_term/gtk4/boxrig_term
./build/boxrig_term/wayland/boxrig_term
```

En Linux, se utiliza `SHELL` como proceso hijo. Si no está definido, se utiliza `/bin/sh`. Si se especifica un programa a ejecutar, se coloca después de `--`.

```sh
./build/boxrig_term/x11/boxrig_term -- /bin/sh -l
```


La versión nativa de Wayland requiere un compositor Wayland en ejecución. Con `BOXRIG_WAYLAND_DECORATION=auto`, se intenta usar primero la decoración del servidor y después libdecor. Si ninguna está disponible, se crea la ventana sin decoración. Con `server` o `client`, la operación falla si el método solicitado no está disponible. Con `none` no se crea decoración. libdecor es una dependencia de compilación opcional.

En Windows, se ejecuta `build\boxrig_term\win32\amd64\boxrig_term.exe` o `i686\boxrig_term.exe` de la ABI objetivo. También se requiere `boxrig_term_launcher.exe` en el mismo directorio. El proceso hijo predeterminado es el Símbolo del sistema. Si se prueba desde Linux con Wine, se puede ejecutar de la siguiente manera, pero hay que separarlo de la verificación de renderizado y ConPTY en Windows real.

```sh
wine ./build/boxrig_term/win32/amd64/boxrig_term.exe
```

## Operaciones de teclado, ratón, copia y enlace

| Operación | Resultado |
| --- | --- |
| Arrastrar con el botón izquierdo pulsado | Seleccionar el texto carácter a carácter |
| Doble o triple clic | El doble clic selecciona una palabra según las reglas de Unicode. El triple clic selecciona toda la línea lógica, incluidos los renglones creados por el ajuste de línea. |
| Ctrl + arrastrar con el botón izquierdo | Seleccionar un rectángulo de filas y columnas |
| Mayús + arrastrar | Seleccionar en el terminal incluso si el proceso hijo realiza el seguimiento del ratón |
| Ctrl + Mayús + C | Copiar la selección en CLIPBOARD |
| Ctrl + Mayús + V o Mayús + Insert | Pegar desde CLIPBOARD |
| Clic central | Pegar desde PRIMARY en Linux si está disponible |
| Clic derecho | Copiar la selección activa en CLIPBOARD si el seguimiento del ratón no tiene prioridad |
| Rueda | Desplazar el historial 3 líneas o enviar el evento al proceso hijo si tiene activado el seguimiento del ratón |
| Mayús + rueda | Desplazar el historial del terminal |
| Ctrl + rueda | Ampliar / reducir caracteres |

Varios clics con Ctrl también constituyen una selección de caracteres rectangular. Se mantiene el destino establecido al inicio de la selección hasta su finalización, y aunque la tecla modificadora cambie a mitad de proceso, no se envían duplicados al PTY. La copia rectangular separa las líneas mostradas con LF y, de forma predeterminada, elimina las celdas vacías que se extienden hasta el extremo derecho de la línea, así como los espacios de un solo byte. Si hay caracteres a la derecha de la selección, se conservan los espacios en blanco anteriores a dichos caracteres. Con `BOXRIG_BLOCK_COPY_TRIM_TRAILING_SPACES=0` se conservan los espacios en blanco, y con `1` se eliminan.
Al especificar esta variable de entorno, también se puede cambiar mientras se ejecuta con Ctrl+Shift+F5. Se puede volver a copiar desde la misma selección. Se conservan las líneas vacías y se mantiene el LF entre líneas. No se añade un LF adicional al final. Para el tratamiento de espacios de ancho completo, caracteres de unión, etc., consulta [Selección y copia](./text.md#selección-y-copia). En Linux, PRIMARY también se actualiza al finalizar la selección. En Win32, la selección por sí sola no sobrescribe el portapapeles del sistema.

En pantalla alternativa, se desactiva la barra de historial de desplazamiento. Cuando no hay seguimiento con el ratón y el modo 1007 está activo, se puede configurar la rueda vertical como las teclas Arriba y Abajo para el proceso hijo. Para los límites de copia y pegado y las diferencias entre entornos, consulta la [tabla de correspondencia](./reference/platform-support.md).

Abre los enlaces OSC 8 y los enlaces HTTP/HTTPS detectados automáticamente con un clic izquierdo sin teclas modificadoras. La aplicación espera un instante para distinguir el clic de un arrastre o de varios clics seguidos. Si el puntero sale del enlace, la ventana pierde el foco o cambia el texto, se cancela la apertura. Los enlaces OSC 8 tienen prioridad. Si el URI no está permitido, la aplicación tampoco abre el enlace que haya detectado automáticamente en su lugar. No se abren los URI sin nombre de host, con espacios o caracteres de control o de más de 8192 bytes. Con `BOXRIG_AUTO_URLS=0` se desactiva únicamente la detección automática.

## Cambiar la fuente y la visualización

Con Ctrl＋`+`/`-` se amplía o reduce el tamaño del texto, y con Ctrl＋`0` se vuelve al valor predeterminado. Por defecto, el cursor es un rectángulo en parpadeo. Al ejecutar `printf '\033[5 q'` desde el shell, se obtiene una barra vertical en parpadeo. Con `printf '\033[1 q'` se convierte en un rectángulo. Es necesario un espacio justo antes de `q`.

| Variable de entorno | Qué probar | Cambio al estar activa |
| --- | --- | --- |
| `BOXRIG_SCROLLBAR=always/auto/never` | Mostrar la barra siempre / cuando haya historial de desplazamiento / ocultarla | Ctrl+Shift+F9 |
| `BOXRIG_GRID_ALIGNMENT=auto/top` | Alinear automáticamente las líneas del terminal en Linux o alinearlas hacia la parte superior (por defecto, `auto`) | Se especifica al iniciar |
| `BOXRIG_SELECTION_STYLE_DEMO=1` | Decoración de la selección | Ctrl+Shift+F10 |
| `BOXRIG_CURSOR_STYLE_DEMO=1` | Decoración del cursor | Ctrl+Shift+F11 |
| `BOXRIG_CURSOR_STYLE_DEMO=2` | 3 formas de caja con relleno según el foco | Ctrl+Shift+F11 |
| `BOXRIG_FONT_ANTIALIAS=system/grayscale` | Dibujar los contornos de los caracteres en el estándar del sistema o en escala de grises (por defecto, `system`) | — |
| `BOXRIG_BOX_DRAWING=legacy/conservative/bulk` | Renderizado de líneas de cuadro con Cairo (por defecto, `conservative`) | — |
| `BOXRIG_COLOR_GLYPHS=0/1` | Visualización monocromática/color de emojis, etc., en Linux | Ctrl+Shift+F11 |
| `BOXRIG_COLOR_FILTER_DEMO=1` | Corrección del color de visualización | Ctrl+Shift+F12 |
| `BOXRIG_AMBIGUOUS_WIDTH=narrow/wide/font` | Mostrar caracteres de ancho ambiguo en 1 columna / 2 columnas / dependiendo de la fuente | Especificar al iniciar |

Si no se especifica nada, la barra se muestra siempre y la fuente de color está activada. El valor predeterminado para un carácter de ancho ambiguo es una columna `narrow`. Para fijarlo en dos columnas, especifique `wide`. Para que dependa de la fuente, especifique `font`. En el modo dependiente de la fuente, el ancho de trazo se redondea hacia arriba a un número entero de columnas y el glifo se coloca en el centro con su ancho original. Por ejemplo, para 2,1 celdas, serán 3 columnas. La tecla de cambio para la demostración solo está disponible cuando se ha configurado la variable de entorno correspondiente.
Prueba por separado las dos demostraciones que utilizan F11.

En las versiones GTK3, X11 y nativa de Wayland, al arrastrar el borde de una ventana normal, el ancho y la altura del terminal cambian en pasos de celda. En el modo maximizado o de disposición en mosaico, se utilizan el ancho y la altura asignados por el gestor de ventanas.

En algunos entornos Wayland, se ha confirmado el fenómeno en el que, al soltar el botón del ratón, la ventana de la versión GTK3 vuelve al tamaño que tenía durante el arrastre. Se reproduce con la combinación del paquete GTK3 `3.24.41-4ubuntu1.3` de Ubuntu 24.04 y Weston 13.0.0. [Proceso de restauración del tamaño de GTK3 en Wayland](https://github.com/GNOME/gtk/blob/11ba24a1f643447d98c09cf71dfe5be305d94733/gdk/wayland/gdkwindow-wayland.c#L1693-L1731)

El valor predeterminado `auto` sitúa todas las líneas de salida en la parte superior mientras todas ellas quepan en el área de visualización. Cuando ya no quepan debido a saltos de línea o salto de página, la última línea se alinea en el borde inferior. Cuando se amplía la ventana y todas las líneas caben, o justo después de borrar la pantalla, vuelve al posicionamiento en la parte superior.

Por ejemplo, si maximizas un terminal con una salida de 24 líneas y la altura del área de visualización resulta 1 píxel más baja que la de 24 líneas, en el extremo superior solo se ocultará 1 píxel por encima de la primera línea. Para centrar siempre hacia arriba, especifica `top`. En este caso, se mostrará hasta donde quepa toda la línea, dejando espacio en blanco en el extremo inferior. En ambos ajustes, en las columnas solo se mostrarán columnas enteras desde la izquierda, y los decimales quedarán como espacio en blanco en el extremo derecho.

```sh
BOXRIG_GRID_ALIGNMENT=top ./build/boxrig_term/wayland/boxrig_term
```


La corrección de color pasa de activada a desactivada y después a una corrección que deja los colores intactos. Ni los colores almacenados en el terminal ni el texto copiado cambian.

```sh
BOXRIG_COLOR_FILTER_DEMO=1 ./build/boxrig_term/x11/boxrig_term --renderer=x11
```

Si configuras desde la API, consulta [Fuente](./fonts-and-layout.md), [Corrección de color](./color-filters.md), [Decoración](./decorations.md) y [Barra](./scrollbars.md).

## Seleccionar entrada e IME

| Variable de entorno | Selección |
| --- | --- |
| `BOXRIG_GTK_IME=auto/gtk/ibus/fcitx5/fcitx4` | Selección automática de GTK, GTK normal, IBus directo, fcitx 5/4 directo |
| `BOXRIG_WAYLAND_IME=auto/wayland/ibus/fcitx5/fcitx4` | Selección automática nativa de Wayland, text-input-v3, IBus directo, fcitx 5/4 directo |
| `BOXRIG_IME_CANDIDATES=auto/system/client` | Automático, del sistema operativo, candidatos dentro del terminal |

Un `GTK_IM_MODULE` no vacío tiene prioridad sobre la selección automática por parte de GTK. Normalmente, para seleccionar solo GTK, utilice `BOXRIG_GTK_IME=gtk`. `wayland`, especificado en Wayland nativo, también tiene prioridad sobre la especificación de candidatos dentro del terminal.

La función de candidatos dentro del terminal es una funcionalidad que renderiza directamente la información de los candidatos de IBus/fcitx 5/4. No es posible obtener la misma lista de candidatos a través de la ruta estándar de GTK/Wayland. Dado que la ruta X11 de GTK 4 deja el procesamiento de coordenadas de los candidatos en manos del módulo GTK, incluso si se especifican `ibus`, `fcitx5` o `fcitx4`, no se cambia a la conexión directa. Los candidatos se seleccionan con el teclado, y el clic en el área de candidatos no se envía a PTY.
Al perder el foco, se eliminan las candidaturas y, al recuperarlo, no se vuelven a mostrar las candidaturas antiguas. AUTO, por defecto, selecciona el destino de conexión directamente desde la configuración y los servicios en ejecución. GTK mantiene el módulo fcitx ya seleccionado. Mediante los diagnósticos `ime-route`, `direct-backend`, `direct-selection`, `candidate-owner` y `candidate-reason` se puede comprobar la ruta efectiva.
Incluso cuando se solicita CLIENT en fcitx 5/4, el propietario del candidato será NONE hasta que se reciba una notificación de candidatos válida. Los candidatos internos del terminal de la serie 4 son un panel de cadena que agrupa el texto de preedición y los candidatos. Dado que no se notifica el número de candidatos individuales, `candidate-count=0` se mantendrá mientras se muestren. Para las restricciones de la visualización del panel y de los servicios compatibles con la serie 4, consulte [Entrada e IME](./input-ime.md#seleccionar-ruta-de-entrada).

La demostración normal no proporciona un documento de edición propiedad de la aplicación. Por lo tanto, la advertencia de no compatibilidad cuando IBus solicita cadenas periféricas no significa que no se puedan mostrar caracteres en la pantalla. Los métodos para proporcionar un documento de edición y las restricciones de los métodos de entrada se describen en [Entrada e IME](./input-ime.md) y [Compatibilidad por entorno](./reference/platform-support.md).

## Seleccionar el modo de renderizado y el fondo

`--renderer=name` se coloca antes del `--` que especifica el proceso hijo.

| Entorno | Valores que se pueden especificar | Selección de auto |
| --- | --- | --- |
| X11 | `auto`, `x11`, `opengl` | Prueba ES/GL disponibles y vuelve al renderizado estándar |
| GTK 3/4 | `auto`, `cairo`, `opengl` | Da prioridad a OpenGL y vuelve a Cairo |
| Wayland nativo | `auto`, `wayland`, `opengl` | Si OpenGL es UNAVAILABLE en el momento de la generación, se usa el renderizado estándar |
| Win32 | `auto`, `win32`, `opengl`, `d3d11` | Prueba ES/GL y usa el renderizado estándar. También depende de la compilación y de la configuración de diagnóstico |

La especificación explícita de `opengl` es obligatoria, por lo que si no se puede utilizar, el inicio fallará. Wayland nativo no realiza el cambio automático debido a un fallo del contexto en ejecución. El valor predeterminado de la propia biblioteca de widgets GTK es Cairo, lo cual difiere de auto en esta demostración. En GTK, con `BOXRIG_RENDERER_DEMO=1` también se pueden probar la prioridad de Cairo/OpenGL/OpenGL obligatorio mediante Ctrl+Shift+F6/F7/F8.

A continuación se muestra un ejemplo para X11 en el que el fondo del terminal se hace transparente y detrás de él se coloca un rojo semitransparente. Se requiere OpenGL y un entorno de ventanas que pueda componer la transparencia.

```sh
BOXRIG_BACKGROUND_OPACITY=0 BOXRIG_BACKGROUND_RGBA=255,0,0,128 \
    ./build/boxrig_term/x11/boxrig_term --renderer=opengl
```

La opacidad de fondo es del 0 al 100 %, y RGBA es de 0 a 255 para cada canal. `BOXRIG_BACKGROUND_IMAGE=cover/contain/stretch` es una configuración para probar la disposición de tablero de ajedrez integrada, y no recibe el nombre del archivo de imagen.

Con Ctrl＋`<` se reduce un 10 % y con Ctrl＋`>` se aumenta un 10 %. Ctrl＋Shift＋O alterna entre el 100 % y el valor semitransparente anterior. Inicialmente es el 80 %. Dado que `<` y `>` son símbolos lógicos, en un arreglo común también se pulsa Shift.

El efecto de fondo es `BOXRIG_BACKGROUND_EFFECT=none/prefer/require`. El valor predeterminado es none. Prefer permite continuar aunque no esté disponible. Require provoca un fallo si no está disponible. Para probar cualquier proveedor de GTK, se utiliza `gtk3/boxrig_term_effects` o `gtk4/boxrig_term_effects`, creados con `make gtk-background-effects`.
Consulte [Antecedentes](./background.md) para los requisitos del binario estándar y del sistema operativo.

`BOXRIG_TRANSPARENCY_MODE=background/window/opaque` de Win32 selecciona solo el fondo, toda la ventana o opaco. El valor inicial de transparencia total es `BOXRIG_WINDOW_OPACITY=1..100`, con un valor predeterminado de 100. Si la transparencia de fondo no es disponible, se vuelve a la transparencia total por defecto. `BOXRIG_TRANSPARENCY_FALLBACK=opaque` prohíbe esa alternativa.
A partir del 0% de fondo, no se vuelve completamente transparente, sino que vuelve a ser opaco.

## Argumentos de inicio y variables de entorno

| Configuración | Valor/Propósito |
| --- | --- |
| `-- command ...` | Iniciar el proceso hijo especificado |
| `BOXRIG_TERM` | `xterm-256color` por defecto. También se puede especificar `xterm` |
| `BOXRIG_ALLOW_NOTIFICATIONS` | Permitir notificaciones solo cuando coincida exactamente con `1` |
| `BOXRIG_ALLOW_GRAPHICS_EXTERNAL` | Permitir datos de imagen externos solo cuando coincida exactamente con `1` |
| `BOXRIG_AUTO_URLS` | `0` desactiva el reconocimiento automático de URL |
| `BOXRIG_CONPTY` | En Win32 se admite `system`, `packaged-preferred`, `packaged-required` |
| `BOXRIG_CONPTY_DIRECTORY` | Ruta absoluta del ConPTY incluido |

Se pasa al proceso hijo `COLORTERM=truecolor`, que indica compatibilidad con color de 24 bits. Lo mismo ocurre si `COLORTERM` del proceso padre no está definido, está vacío o tiene otro valor. `NO_COLOR` y `FORCE_COLOR`, que se utilizan para seleccionar la representación de colores, se heredan tal cual.

Para las notificaciones en Linux se utiliza el servicio de notificaciones de la sesión D-Bus. Para Windows, la función de notificaciones del shell. Para las restricciones de frecuencia y las diferencias ambientales de OSC 52, consulte [Integración con el host](./host-integration.md) y [Compatibilidad por entorno](./reference/platform-support.md).

## Diagnóstico y finalización

El modo especificado y el modo real se verifican mediante el diagnóstico al iniciar. Con solo el nombre de especificación `auto`, no se puede determinar si se ha seleccionado el renderizado en GPU. Las condiciones de GPU, IME y ConPTY se han recopilado en la [tabla de correspondencia](./reference/platform-support.md).

Al cerrar la ventana, se finaliza la comunicación y se recupera el proceso hijo. En POSIX se realiza un proceso de finalización que incluye SIGHUP. En Win32, se realiza un proceso de finalización que incluye launcher. Incluso cuando en ConPTY de Wine Ctrl+C se trata como finalización del shell, no se regenera automáticamente otro shell que pierda su estado. El comportamiento al finalizar se puede comprobar en [ejemplo de prueba de Win32](../../tests/win32/test_win32_sample.c).

Para la reemisión de las columnas VT mediante ConPTY, consulta la [discusión previa](https://github.com/microsoft/terminal/issues/1985).

[Índice de documentación](./index.md)
