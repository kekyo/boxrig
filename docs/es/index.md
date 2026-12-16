# Documentación de boxrig

[English](../en/index.md) · [العربية](../ar/index.md) · Español · [Français](../fr/index.md) · [हिन्दी](../hi/index.md) · [日本語](../ja/index.md) · [한국어](../ko/index.md) · [Português](../pt/index.md) · [Русский](../ru/index.md) · [简体中文](../zh-CN/index.md)

boxrig es una biblioteca en C99 para integrar un terminal en tus aplicaciones. El [README](../../README_es.md) presenta sus funciones, capturas de pantalla y ejemplos breves de UI y core. En este índice encontrarás guías por función y por plataforma y detalles de las especificaciones compatibles.

## Primeros pasos

Usa boxrig UI para integrar un terminal en una ventana existente. Si prefieres dibujar el contenido por tu cuenta o trabajar sin pantalla, usa boxrig core. Prueba los ejemplos de la [guía de inicio](./getting-started.md) y sigue uno de los tutoriales para crear una pequeña aplicación.

| Documento | Contenido |
| --- | --- |
| [README](../../README_es.md) | Qué se puede hacer con boxrig y ejemplos breves de código |
| [Primeros pasos](./getting-started.md) | Pasos para seleccionar una configuración y ejecutar los ejemplos |
| [compilar e instalar](./building.md) | Preparación de fuentes, dependencias, SDK y enlaces |
| [Ajustar las funciones y el tamaño de core](./core-features.md) | Funciones disponibles al compilar, y tamaño del código y uso de memoria por configuración |
| [Conceptos básicos](./architecture.md) | Roles de core, UI, comunicación y aplicación |

## Añadir funciones

Con boxrig core puedes obtener y buscar texto y configurar el envío y la recepción de datos sin necesidad de una pantalla. boxrig UI se ocupa de las fuentes, el fondo, los métodos de entrada y la visualización de la selección. Las guías presentan primero las funciones y los ejemplos de código y después la configuración y los requisitos.

| Documento | Contenido |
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

## Integrar boxrig en una aplicación

En el [tutorial de la interfaz](./step-by-step/step-by-step-ui.md) empezarás por mostrar una cadena fija y acabarás con un terminal. Para implementar también el renderizado, sigue el [tutorial de core](./step-by-step/step-by-step-core.md).

[boxrig_term](./boxrig_term.md) es un terminal de ejemplo que combina la visualización, la entrada y la comunicación con un shell en cada plataforma. Prueba sus funciones y consulta el código fuente para ver cómo integrarlas en tu aplicación.

| Documento | Contenido |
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

La página de [compatibilidad](./compatibility.md) indica qué secuencias de control y plataformas admite boxrig. La herramienta [boxrig_emitter](./boxrig_emitter.md) genera secuencias de control para hacer pruebas.

| Documento | Contenido |
| --- | --- |
| [Secuencia de control](./reference/terminal-sequences.md) | Secuencia de control, consulta y protocolo de entrada que se aceptan |
| [Especificaciones de imagen](./reference/graphics.md) | Transferencia, posicionamiento, tamaño y respuesta de los Kitty graphics |
| [Compatibilidad por entorno](./reference/platform-support.md) | Condiciones como SO, renderizado, IME, notificaciones, etc., y alcance de verificación |
| [Índice de API](./reference/api.md) | Encabezados públicos para seleccionar según el uso |
| [Condiciones de distribución](./reference/distribution.md) | Composición del SDK, dependencias en tiempo de ejecución, archivos incluidos y licencia |
| [README para el paquete de distribución](../../README_pack.md) | Cómo ejecutar el primer ejemplo desde el SDK |

## Desarrollo y pruebas de boxrig

| Documento | Contenido |
| --- | --- |
| [Pasos de prueba](./development/testing.md) | Verificación global, por funcionalidad, del SDK, de la GUI y del dispositivo físico |
| [Diseño interno](./development/internals.md) | Gestión de módulos, estados, orden de envío y recursos de renderizado |
| [Medición del procesamiento de caracteres](./text-workload-measurements.md) | Volumen de procesamiento y volumen de retención para búsqueda, monitoreo, reconocimiento y copia |
| [Evaluación de prototipo de conversión de búsqueda](./search-capability-prototype.md) | Adopción o no de la conversión Unicode y diferencias con las funciones públicas |
