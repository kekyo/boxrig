# Estado de compatibilidad

[English](../en/compatibility.md) · [العربية](../ar/compatibility.md) · Español · [Français](../fr/compatibility.md) · [हिन्दी](../hi/compatibility.md) · [日本語](../ja/compatibility.md) · [한국어](../ko/compatibility.md) · [Português](../pt/compatibility.md) · [Русский](../ru/compatibility.md) · [简体中文](../zh-CN/compatibility.md)

Este es un resumen sobre las [funcionalidades de README](../../README_es.md#funciones), con el fin de verificar el alcance de uso y la configuración necesaria. La secuencia de control de caracteres e imágenes se interpreta con boxrig core, y se pueden integrar la visualización y la entrada mediante boxrig UI. Primero, revise el resumen de las funcionalidades y, a continuación, pase a las condiciones del entorno que utilizará. Los detalles de la secuencia de control, los requisitos mínimos del sistema operativo y el entorno de verificación se han recopilado en los enlaces de referencia al final.

## Cómo leer la tabla de correspondencia

"Compatibilidad" se refiere a las funciones que se manejan mediante la API pública o la implementación adjunta. Las condiciones de uso varían según el SO, el método de renderizado, el método de entrada y la conexión desde el lado de la aplicación. Las condiciones mínimas en el código y el entorno verificado mediante ejecución no son los mismos.

## Resumen de las funciones del terminal

La obtención y búsqueda de cadenas, así como la conversión a una columna de entrada, se pueden utilizar incluso con solo core. Para la visualización mediante fuentes y para el diseño de texto de preedición, candidatos y selecciones, se utiliza la UI. La comunicación con el shell, así como las operaciones del sistema operativo como títulos y notificaciones, se conectan desde el lado de la aplicación.

| Uso | Contenido correspondiente | Detalles |
| --- | --- | --- |
| Caracteres y control | UTF-8, caracteres combinados, emojis, colores ANSI, colores RGB, decoración, parpadeo, pantalla e historial de desplazamiento | [secuencia de control](./reference/terminal-sequences.md) |
| Entrada | Configuración de salto de línea, configuración de teclas, teclado Kitty, pegado, ratón, foco | [configuración de envío y recepción](./terminal-io.md) |
| Uso del texto principal | Captura de pantalla, selección, búsqueda de coincidencia exacta, monitoreo de apariciones, reconocimiento de expresiones regulares con rango limitado | [cadena](./text.md) |
| Imágenes | Imágenes fijas de Kitty graphics, posicionamiento, transferencia externa, animación | [especificaciones de imágenes](./reference/graphics.md) |
| Integración con el host | Título, enlace, portapapeles, notificaciones, solicitud de imágenes externas | [Integración con el host](./host-integration.md) |
| Apariencia | Fuente, ampliación, fondo, transparencia, corrección de color, cursor y selección | [índice de la documentación](./index.md) |

## Diferencias por entorno

[boxrig UI para LovyanGFX](./platforms/lovyangfx.md) se puede utilizar con Arduino y ESP-IDF. La versión Compact admite visualización de registros en ASCII y con 16 colores. La versión VT admite UTF-8, especificación de RGB, así como respuestas del terminal e entrada. El ancho de los caracteres y el rango de glifos que se pueden mostrar con la fuente incorporada son independientes. El dispositivo físico en el que se realizó la verificación fue un ESP-WROVER-KIT equipado con ILI9341. La tabla de compatibilidad de las siguientes funciones para escritorio no se aplica a la versión embebida.

La UI se puede integrar en X11, GTK 3, GTK 4, Wayland nativo y Win32. Además del renderizado estándar, se puede elegir OpenGL arbitrario y Direct3D 11 para Windows. Si solo se utiliza el core, no se necesitan ventanas ni bibliotecas de renderizado.

Los efectos de fondo, la ventana de candidatos, el portapapeles y la accesibilidad también dependen de las funciones del sistema operativo. Consulta las condiciones de uso en la [tabla de compatibilidad por entorno](./reference/platform-support.md).

## Cadena periférica del IME y edición sincronizada

Admite la visualización de texto de preedición y el envío de caracteres confirmados por el IME habitual. Si la aplicación registra un documento editado, también se pueden utilizar la referencia a cadenas adyacentes y la edición sincronizada.

Una conexión que solo pasa una cadena periférica es diferente de una conexión cuyo propietario puede confirmar una solicitud de edición. En GTK 3/4, Wayland nativo y XIM, cuando se conecta el propietario de edición, la eliminación y confirmación del documento se ejecutan una sola vez. En Win32 se manejan documentos periféricos y retransformación, pero la confirmación normal del IME continúa enviándose al PTY. El hecho de que existan funciones de configuración comunes no implica que la ruta de edición sea la misma en todos los entornos.

En [Entrada e IME](./input-ime.md) se describen los pasos de conexión, y en [Compatibilidad por entorno](./reference/platform-support.md#ime-notificaciones-portapapeles-y-accesibilidad) se indican las condiciones para cada método de entrada.

## Requisitos mínimos por capas para Windows

La parte básica de la comunicación con core, el renderizado de caracteres, el renderizado en GPU y la versión de Windows necesaria varían según ConPTY. Dado que es posible enlazar core para sistemas operativos antiguos, no asuma que todo el demo del terminal también funcionará.

La parte básica i686 del SDK se basa en Windows 2000, y la de amd64 en Windows XP x64. La UI estándar requiere DirectWrite, y D3D11 requiere Direct2D 1.1, entre otros. El ConPTY incluido con el SO está disponible a partir de Windows 10 1809. Para conocer las versiones detalladas y el alcance de la verificación, consulta [Condiciones por capas de Windows](./reference/platform-support.md#condición-por-capas-de-windows).

<a id="osc-99-desktop-notification"></a>

## Manejo de notificaciones

Analiza el título, el cuerpo, los identificadores, las condiciones de visualización y el nivel de urgencia de OSC 99. El terminal adjunto se conecta al proveedor de notificaciones en los 5 entornos en total, pero por defecto rechaza la visualización. Solo se permite cuando se inicia con `BOXRIG_ALLOW_NOTIFICATIONS=1`, y también se limita la frecuencia.

La consulta sobre la capacidad de análisis de notificaciones no representa el permiso de visualización del sistema operativo. Para más detalles, consulte [secuencia de control](./reference/terminal-sequences.md#notificaciones-de-osc-99) y [compatibilidad por entorno](./reference/platform-support.md).

## No compatible

No se admite la salida de imágenes de sixel e iTerm2 ni la salida a impresora. GTK 3/4, además del role del terminal, ofrece por defecto la publicación de texto no activada. Al activarla, se pueden obtener del tecnología de asistencia el texto visible, el caret, la selección, los atributos de caracteres y las notificaciones de cambios. No se proporciona la obtención de coordenadas de texto de GTK 4 ni los cambios de caret y selección desde la tecnología de asistencia. Consulta [GTK](./platforms/gtk.md#obtener-el-texto-del-contenido-técnico-de-soporte) para conocer cómo configurarlo y cuál es el alcance.

El reconocimiento de expresiones regulares tiene limitaciones de sintaxis y de carga computacional, y para la búsqueda de coincidencia exacta no existen opciones de búsqueda como la normalización de mayúsculas y minúsculas ni la normalización Unicode. Los [prototipos de conversión de búsqueda](./search-capability-prototype.md) anteriores no se consideran funcionalidades públicas.

## Guía a las especificaciones detalladas

| Tema a investigar | Documentación |
| --- | --- |
| Secuencia de control, respuesta y tecla de envío aceptadas | [Secuencia de control](./reference/terminal-sequences.md) |
| Formato de imagen, disposición, transferencia y tamaño | [Especificaciones de imagen](./reference/graphics.md) |
| Condiciones de OS,IME y renderizado, y alcance de verificación | [Compatibilidad por entorno](./reference/platform-support.md) |
| Encabezado público adecuado para el uso | [Índice de API](./reference/api.md) |
| Contenido incluido, dependencias en tiempo de ejecución y licencia | [Condiciones de distribución](./reference/distribution.md) |

[Índice de documentación](./index.md)
