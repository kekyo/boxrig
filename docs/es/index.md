# Documentación de boxrig

[English](../en/index.md) · [日本語](../ja/index.md)

boxrig es una biblioteca C99 para integrar funciones de terminal en aplicaciones. En [README](../../README_es.md), tras las funciones y ejemplos de visualización, se presentan breves ejemplos de implementación de la UI y del core. A partir de este índice, puedes pasar a la guía de las funciones que deseas utilizar, a los pasos de integración según el entorno y a las especificaciones detalladas de compatibilidad.

## Primera utilización

Si se va a integrar en una ventana existente, se utiliza boxrig UI; si se implementa el renderizado uno mismo o en procesos que no utilizan pantalla, se utiliza boxrig core. Después de comprobar el resultado de ejecución en [Primeros pasos](./getting-started.md), se puede crear una pequeña aplicación paso a paso.

| Documento | Contenido |
| --- | --- |
| [README](../../README_es.md) | Qué se puede hacer con boxrig y ejemplos breves de código |
| [Primeros pasos](./getting-started.md) | Pasos para seleccionar una configuración y ejecutar los ejemplos |
| [compilar e instalar](./building.md) | Preparación de fuentes, dependencias, SDK y enlaces |
| [Ajustar las funciones y el tamaño de core](./core-features.md) | Funciones disponibles al compilar, y tamaño del código y uso de memoria por configuración |
| [Conceptos básicos](./architecture.md) | Roles de core, UI, comunicación y aplicación |

## Agregar funcionalidades

La obtención y búsqueda de cadenas, así como la configuración de envío y recepción, también se pueden utilizar en boxrig core, que no emplea pantalla. La visualización de fuentes, fondo, IME y selección se gestiona mediante boxrig UI. En cada guía, primero se muestran las funciones disponibles y ejemplos de código, y posteriormente se explican la configuración y las condiciones.

| Documentación | Lo que se entiende |
| --- | --- |
| [Configuración de envío y recepción](./terminal-io.md) | Salto de línea, secuencia de bytes enviada por tecla, codificación de caracteres |
| [Usar un conversor externo de codificación de caracteres](./encoding-hooks.md) | Selección del rango de conversión, ejemplo de registro en C99, registro, bytes sin procesar, cambio durante la conexión |
| [Obtención, selección y búsqueda de cadenas](./text.md) | Obtención del texto principal, búsqueda exacta, monitoreo, reconocimiento |
| [Comparación con expresiones regulares de cadenas arbitrarias](./regex.md) | Comparación UTF-8 sin usar terminal, diagnóstico, ejecución por segmentos |
| [Entrada e IME](./input-ime.md) | texto de preedición, candidatos, edición de documentos propiedad de la aplicación |
| [Fuente y disposición](./fonts-and-layout.md) | Fuente, tamaño de fuente, DPI, número de filas y columnas |
| [Integración con el host](./host-integration.md) | Título, portapapeles, notificaciones, imágenes externas |
| [Fondo](./background.md) | Color de fondo, imagen, transparencia, efectos de fondo del SO |
| [Corrección de colores de visualización](./color-filters.md) | Cambio de colores por vista |
| [Cursor y selección](./decorations.md) | Configuración de forma y apariencia |
| [Parpadeo](./blinking.md) | Parpadeo de caracteres y cursor |
| [Barra de desplazamiento](./scrollbars.md) | Barra estándar y barra del lado de la aplicación |

## Integrar en la aplicación

En el [guía paso a paso para la UI](./step-by-step/step-by-step-ui.md), se crea un terminal comenzando por mostrar una cadena de texto fija. Si vas a implementar tú mismo el renderizado, utiliza la [guía paso a paso para el core](./step-by-step/step-by-step-core.md).

[boxrig_term](./boxrig_term.md) es un ejemplo de código de una implementación de terminal que combina la visualización, la entrada y la comunicación con el shell de cada entorno. Puedes probar la visualización y las operaciones, y consultar desde el código fuente el proceso de conexión a la aplicación.

| Documentación | Lo que se entiende |
| --- | --- |
| [Sesión de comunicación](./sessions.md) | Envío y recepción de PTY y de canales de comunicación personalizados, espera y finalización |
| [X11](./platforms/x11.md) | Conexión a la ventana padre y al bucle de eventos |
| [GTK 3/4](./platforms/gtk.md) | Disposición de widgets y procesamiento de fotogramas |
| [native Wayland](./platforms/wayland.md) | Superficie hija, espera de eventos, commit del padre |
| [Win32](./platforms/win32.md) | Ventana hija, mensajes, DPI |
| [Terminal de LovyanGFX](./platforms/lovyangfx.md) | Implementación en Arduino y ESP-IDF, selección entre la versión Compact y la versión VT, configuración de glifos y de entrada/salida |
| [ESP-WROVER-KIT y notcurses-demo](./platforms/wrover-notcurses.md) | Reenvío bidireccional de datos entre Linux y ESP32, y comparación de la respuesta del terminal con la versión para PC |
| [Modo de renderizado](./renderers.md) | Renderizado estándar, OpenGL, destino de renderizado propio |
| [Componente de Direct3D 11](./d3d11-component.md) | Subventana de Win32 que se renderiza en la GPU |
| [Renderizador de Direct3D 11](./d3d11-renderer.md) | Salida a texture propiedad de la aplicación |

## Consultar las especificaciones

Desde [estado de compatibilidad](./compatibility.md), se puede consultar la compatibilidad por secuencia de control y por entorno. [boxrig_emitter](./boxrig_emitter.md) es una herramienta que emite una secuencia de control para comprobación.

| Documentación | Lo que se entiende |
| --- | --- |
| [Secuencia de control](./reference/terminal-sequences.md) | Secuencia de control, consulta y protocolo de entrada que se aceptan |
| [Especificaciones de imagen](./reference/graphics.md) | Transferencia, posicionamiento, tamaño y respuesta de los Kitty graphics |
| [Compatibilidad por entorno](./reference/platform-support.md) | Condiciones como SO, renderizado, IME, notificaciones, etc., y alcance de verificación |
| [Índice de API](./reference/api.md) | Encabezados públicos para seleccionar según el uso |
| [Condiciones de distribución](./reference/distribution.md) | Composición del SDK, dependencias en tiempo de ejecución, archivos incluidos y licencia |
| [README para el paquete de distribución](../../README_pack.md) | Cómo ejecutar el primer ejemplo desde el SDK |

## Desarrollo y verificación de boxrig

| Documentación | Lo que se entiende |
| --- | --- |
| [Pasos de prueba](./development/testing.md) | Verificación global, por funcionalidad, del SDK, de la GUI y del dispositivo físico |
| [Diseño interno](./development/internals.md) | Gestión de módulos, estados, orden de envío y recursos de renderizado |
| [Medición del procesamiento de caracteres](./text-workload-measurements.md) | Volumen de procesamiento y volumen de retención para búsqueda, monitoreo, reconocimiento y copia |
| [Evaluación de prototipo de conversión de búsqueda](./search-capability-prototype.md) | Adopción o no de la conversión Unicode y diferencias con las funciones públicas |
