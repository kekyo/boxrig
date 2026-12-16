# Índice de la API pública

[English](../../en/reference/api.md) · [العربية](../../ar/reference/api.md) · Español · [Français](../../fr/reference/api.md) · [हिन्दी](../../hi/reference/api.md) · [日本語](../../ja/reference/api.md) · [한국어](../../ko/reference/api.md) · [Português](../../pt/reference/api.md) · [Русский](../../ru/reference/api.md) · [简体中文](../../zh-CN/reference/api.md)

Puede buscar el encabezado público a partir de la operación que desea realizar, como la interpretación de la salida del terminal, la búsqueda de cadenas o el incrustado en ventanas. Para procesos que no utilizan la pantalla o para un renderizado personalizado, utilice boxrig core. Para el renderizado y la recepción de entrada específicos de cada entorno, utilice boxrig UI. La API pública está en C99 y también se puede invocar desde C++.

Para el código y los resultados mínimos, consulte [ejemplo de implementación en README](../../../README_es.md#ejemplos-de-implementación). Para las relaciones entre objetos, consulte [conceptos básicos](../architecture.md). A continuación se muestra un índice por uso. Las condiciones de cada API pueden consultarse en los comentarios de cabecera del enlace correspondiente.

## Comunicación con el core

| Uso | Encabezado público | Guía |
| --- | --- | --- |
| Selección de funciones del core, valores de configuración del SDK de distribución | [config.h](../../../include/boxrig/config.h) | [Definiciones de funciones y valores predeterminados](../core-features.md#definición-de-funciones-y-valores-predeterminados) |
| Generación de terminal, análisis, celda, historial de desplazamiento, envío, solicitud al host | [terminal.h](../../../include/boxrig/terminal.h) | [core paso a paso](../step-by-step/step-by-step-core.md) |
| Conversión de codificación de caracteres, reserva de salida, notificación de recepción tras la conversión | [terminal.h](../../../include/boxrig/terminal.h) | [Registro e intercambio de convertidores](../encoding-hooks.md) |
| Cadena, selección, búsqueda, monitoreo, reconocimiento, imagen, reloj | [terminal.h](../../../include/boxrig/terminal.h) | [cadena](../text.md), [especificaciones de imagen](./graphics.md) |
| Expresión regular de cualquier cadena, captura, validación de nombre antes de la coincidencia | [regex.h](../../../include/boxrig/regex.h) | [expresión regular](../regex.md) |
| Sesión de comunicación no bloqueante | [session.h](../../../include/boxrig/session.h) | [sesión](../sessions.md) |
| fd POSIX y PTY | [posix.h](../../../include/boxrig/posix.h) | [sesión](../sessions.md) |
| Comunicación Win32 y PTY | [session.h](../../../include/boxrig/win32/session.h), [pty.h](../../../include/boxrig/win32/pty.h) | [Win32](../platforms/win32.md) |

Al mostrar el texto principal del terminal, se puede obtener el final del texto de la línea lógica mediante `boxrig_text_fragment_view.projected_end_column`, devuelto por `boxrig_terminal_get_text_fragment()`. El valor es el número de columna de la línea lógica, incluye el espacio en blanco final que se ha emitido como carácter, y no incluye celdas eliminadas. Para cada línea física dividida por salto automático, se devuelve el mismo final del texto de la línea lógica.

En una línea lógica con espacio vacío tras el texto, si con la selección normal se elige la celda inmediatamente siguiente al texto, se puede seleccionar el salto de línea entre esta y la siguiente línea lógica. Al seleccionar hasta el salto de línea, se incluye LF (`\n`) en la copia. Al seleccionar solo el salto de línea, solo se incluye LF. El relleno y el contorno de la selección no se extienden a las celdas no utilizadas situadas tras el texto. El área de una selección rectangular se trata de forma independiente de esta regla de selección normal.

## UI e entrada

| Uso | Encabezado público | Guía |
| --- | --- | --- |
| Sincronización de modelos y cambios | [ui.h](../../../include/boxrig/ui.h) | [Conceptos básicos](../architecture.md) |
| Vista, disposición, marco, componente común | [view.h](../../../include/boxrig/ui/view.h), [component.h](../../../include/boxrig/ui/component.h) | [UI paso a paso](../step-by-step/step-by-step-ui.md) |
| Teclas, atajos, pegado | [input.h](../../../include/boxrig/ui/input.h), [shortcut.h](../../../include/boxrig/ui/shortcut.h), [input_text.h](../../../include/boxrig/ui/input_text.h) | [Configuración de envío y recepción](../terminal-io.md) |
| Texto de preedición, candidatos y documentos editables del IME | [composition.h](../../../include/boxrig/ui/composition.h), [candidates.h](../../../include/boxrig/ui/candidates.h), [editable.h](../../../include/boxrig/ui/editable.h) | [Entrada e IME](../input-ime.md) |
| Diagnóstico del modo directo del IME, del estado de conexión y de la razón de la selección | [ime.h](../../../include/boxrig/ime.h) | [Selección de la ruta de entrada](../input-ime.md#seleccionar-ruta-de-entrada) |
| Fuente y disposición de caracteres | [text_layout.h](../../../include/boxrig/ui/text_layout.h) | [Fuente y disposición](../fonts-and-layout.md) |
| Reloj, parpadeo, espera | [animation.h](../../../include/boxrig/ui/animation.h), [blink.h](../../../include/boxrig/ui/blink.h), [animation_poll.h](../../../include/boxrig/ui/animation_poll.h) | [parpadeo](../blinking.md) |
| Color, imagen de fondo, cursor, selección, barra | [color.h](../../../include/boxrig/ui/color.h), [image.h](../../../include/boxrig/ui/image.h), [decoration.h](../../../include/boxrig/ui/decoration.h), [scrollbar.h](../../../include/boxrig/ui/scrollbar.h) | [fondo](../background.md), [decoración](../decorations.md), [barra](../scrollbars.md) |

## Componentes por entorno

| Entorno | Encabezado público y descripción |
| --- | --- |
| X11 | [x11.h](../../../include/boxrig/x11.h), [component.h](../../../include/boxrig/x11/component.h), [Guía de integración](../platforms/x11.md) |
| GTK 3 | [gtk3.h](../../../include/boxrig/gtk3.h), [terminal_widget.h](../../../include/boxrig/gtk3/terminal_widget.h), [Guía de integración](../platforms/gtk.md) |
| GTK 4 | [gtk4.h](../../../include/boxrig/gtk4.h), [terminal_widget.h](../../../include/boxrig/gtk4/terminal_widget.h), [Guía de integración](../platforms/gtk.md) |
| Wayland nativo | [wayland.h](../../../include/boxrig/wayland.h), [Guía de integración](../platforms/wayland.md) |
| Win32 | [win32.h](../../../include/boxrig/win32.h), [component.h](../../../include/boxrig/win32/component.h), [Guía de integración](../platforms/win32.md) |

Los adaptadores de entrada, las solicitudes del host y los detalles de la transparencia de cada entorno también se encuentran en el mismo directorio. Incluso si la interfaz común cuenta con funciones de configuración, no necesariamente todos los entornos implementarán la misma funcionalidad. Consulte [Compatibilidad por entorno](./platform-support.md).

## Módulo de adición de renderizado, notificaciones y fondo

OpenGL utiliza [opengl.h](../../../include/boxrig/render/opengl.h) y [runtime.h](../../../include/boxrig/render/runtime.h). Direct3D 11 utiliza [d3d11.h](../../../include/boxrig/render/d3d11.h). Para las diferencias entre las ventanas secundarias por entorno y los renderers que escriben en el destino de renderizado prestado, consulta [modo de renderizado](../renderers.md).

Las notificaciones se conectan mediante [notification.h](../../../include/boxrig/ui/notification.h), [notification_dispatch.h](../../../include/boxrig/ui/notification_dispatch.h) y [freedesktop.h](../../../include/boxrig/notification/freedesktop.h). Los efectos de fondo utilizan [background_effect.h](../../../include/boxrig/ui/background_effect.h) y el provider de cada entorno. La forma de utilizarlos se describe en [Integración con el host](../host-integration.md) y [Fondo](../background.md).

## Cómo leer la API y los códigos de resultado

Las definiciones públicas se encuentran en `include/boxrig/`. En los comentarios de cada encabezado se indican los argumentos, el valor de retorno, el período de préstamo y el estado tras un fallo. No es necesario que las aplicaciones consulten los encabezados internos.

`boxrig_status` de core se maneja de la siguiente manera. Dado que las API por entorno también cuentan con tipos de resultado y diagnósticos dedicados, no realice la conversión asumiendo que los valores numéricos son iguales.

| Estado | Manejo por parte del llamante |
| --- | --- |
| OK | El procesamiento se ha completado |
| INVALID_ARGUMENT | Verifica la combinación de argumentos y configuraciones |
| OUT_OF_MEMORY, LIMIT_EXCEEDED | Verifica la falta de memoria y el límite de configuración |
| WOULD_BLOCK | Avanza la cola, etc., y luego vuelve a intentar los elementos pendientes de acuerdo con el contrato |
| INCOMPLETE | El resultado actual del reconocimiento está incompleto. Obténlo después de avanzar el escaneo o el rescaneo |
| STALE | La posición o el rango conservados son antiguos. Obtener de nuevo |
| BUSY | Hay otro propietario o procesos pendientes |

En `feed()` se comprueban tanto el estado como el número de bytes consumidos. Cuando el evento de envío es `WOULD_BLOCK`, se vuelve a intentar todo el evento. Ejemplos de esta diferencia se encuentran en [Configuración de envío y recepción](../terminal-io.md) y [Sesión](../sessions.md).

## Derechos de propiedad y guías relacionadas

El terminal, el modelo y la vista generados se destruyen primero por parte del lado que los toma en préstamo. Normalmente, el orden es vista, modelo y terminal. Los display externos, la ventana padre, el contexto GL y el dispositivo D3D se conservan hasta que finalice el contrato de préstamo correspondiente.

Los punteros devueltos desde celdas o solicitudes del host no siempre serán válidos tras los siguientes cambios. Para cadenas que se conserven durante un período prolongado, se deben utilizar instantáneas, y en las solicitudes asíncronas se debe respetar el orden de finalización, cancelación y eliminación. En [Conceptos básicos](../architecture.md), [Cadenas](../text.md) y [Integración con el host](../host-integration.md) se explica la vida útil concreta.

[Índice de documentación](../index.md)
