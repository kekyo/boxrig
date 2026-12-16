# Examinar el diseño interno

[English](../../en/development/internals.md) · [العربية](../../ar/development/internals.md) · Español · [Français](../../fr/development/internals.md) · [हिन्दी](../../hi/development/internals.md) · [日本語](../../ja/development/internals.md) · [한국어](../../ko/development/internals.md) · [Português](../../pt/development/internals.md) · [Русский](../../ru/development/internals.md) · [简体中文](../../zh-CN/development/internals.md)

Este documento es material para que los desarrolladores que modifiquen boxrig investiguen el módulo objeto de modificación y sus dependencias. Explica los límites que preservan la independencia del core, la gestión del estado del terminal y los recursos de renderizado, así como los puntos de conexión de las implementaciones por entorno. Para los roles y la propiedad que debe comprender la aplicación que lo utilice, consulte [Conceptos básicos](../architecture.md). Para la API pública, consulte [Índice de API](../reference/api.md).

## Módulo y dirección de dependencia

El core se encarga del estado del terminal y de la secuencia de control, y no posee ventanas,PTY ni fuentes del SO. La UI común utiliza la API pública del core, y las entradas y los renderizadores específicos de cada entorno se conectan a la UI común. La sesión conecta el core con un transport no bloqueante.

```text
application
  ├─ X11 / GTK / Wayland / Win32 ─ UI ─ core
  └─ POSIX / Win32 transport ─ session ─ core
```

Los tipos y funciones de utf8proc quedan confinados dentro de core. La UI común y las implementaciones específicas del entorno se compilan sin `src/core` ni la ruta de inclución de utf8proc. Esta frontera se verifica mediante una prueba para crear una UI propia únicamente con los artefactos públicos instalados, y mediante la comprobación de símbolos no definidos en el archive.

utf8proc para el procesamiento de Unicode, libpng para imágenes PNG y zlib se integrarán en la biblioteca estática de core. La independencia de core se refiere a la capacidad de gestionar el estado del terminal sin conectarse a ventanas del sistema operativo ni a dispositivos de entrada/salida. La forma de incluir los fuentes dependientes se puede consultar en [Makefile](../../../Makefile), y el tratamiento al distribuir en [Condiciones de distribución](../reference/distribution.md).

## Análisis y estado del terminal

[parser.c](../../../src/core/parser.c) es una máquina de estados para secuencias de bytes. [screen.c](../../../src/core/screen.c) se encarga de la pantalla, el cursor, los atributos, el margen y la edición. Dado que mantiene UTF-8 y los estados intermedios de la secuencia de control, se obtiene el mismo resultado incluso si se divide la entrada en cualquier posición.

Al generar el terminal, se especifican los ajustes de capacidad y ancho de caracteres, y se devuelven como resultado el exceso del límite, el consumo parcial y la espera de envío. El tamaño del historial de desplazamiento puede modificarse incluso después de la generación, y se distingue de los ajustes definidos en el momento de la generación, como el ancho de caracteres. OSC/DCS/APC se tratan como procesos con límite y terminación. Tras leer las especificaciones desconocidas o inválidas, se vuelve al análisis normal.

La división de clústeres de caracteres y el ancho de columna original son responsabilidad de core. El tipo de fuente, el glifo, el ajuste, la visualización bidireccional y el ancho de píxel son responsabilidad de UI y renderer. Los textos de preedición del IME también utilizan la API pública de medición de caracteres y intercambian el estado solo después de que la conversión a UTF-8 y la reserva hayan tenido éxito por completo.

## Gestión de cadenas, imágenes e información de renderizado nuevamente

Se distingue entre la línea física de la pantalla y la línea lógica resultante de combinar saltos de línea. Para determinar si, tras la eliminación del historial de desplazamiento, la división o combinación de líneas, o el redimensionamiento, se sigue haciendo referencia al mismo carácter, se utiliza el identificador de línea y la revision. Si la posición conservada ha caducado, se considera STALE.

La proyección, selección, búsqueda, supervisión y reconocimiento del texto principal utilizan la misma posición de carácter. La búsqueda se reanuda limitando el volumen de procesamiento, y el barrido inicial de la supervisión utiliza una instantánea inalterada. Los eventos futuros durante el barrido se mantienen con capacidad fija. El recálculo del hash del contenido se limita a las líneas lógicas modificadas, y no se vuelven a leer todas las celdas del historial de desplazamiento en cada ocasión.

El reconocimiento de expresiones regulares también incluye en el volumen de procesamiento la búsqueda hasta el final de la línea, la decodificación de UTF-8, la resolución de límites y la preparación del NFA. No se mantiene todo el historial de desplazamiento sin coincidencias como coincidencia actual. Para consultar cómo verificar el volumen de procesamiento y el volumen de almacenamiento, consulta [Medición del procesamiento de caracteres](../text-workload-measurements.md).

El descifrado y el registro de imágenes se tratan como una transacción, y no se reemplaza una imagen válida antes del éxito. Se separan los recursos de imagen de su disposición, y se invalidan las áreas necesarias mediante la revisión de los recursos compartidos y el orden de renderizado. Para las animaciones, se determina el frame actual a partir de un reloj que aumenta monótonamente, y no se renderizan todos los frames correspondientes al retraso.

## Orden de entrada, solicitud al host y envío

Los adaptadores por entorno generan teclas lógicas comunes, punteros y entrada de IME a partir de los eventos del SO. Determinan a dónde enviar atajos, selecciones, enlaces y entrada a procesos hijos, y no reenvían dos veces la misma operación. Los eventos de envío se añaden de forma atómica. Si es WOULD_BLOCK, se puede volver a intentar la misma operación.

Las solicitudes del host no invocan la API del SO durante el feed, sino que se extraen de la cola tipada. La espera de respuesta de OSC 52 cuenta con un límite para mantener el orden de envío, y las entradas de teclado posteriores no se anteponen. Se comprueba el orden de ID de solicitud, consume y finalización, y se completa una sola vez.

Las notificaciones ensamblan los fragmentos en el core, el policy determina las condiciones de visualización y la frecuencia, y el provider las envía al sistema operativo. El dispatcher asíncrono mantiene las solicitudes y, tanto en caso de cancelación como de descarte, realiza la finalización de forma única. Las imágenes externas también delegan el procesamiento en el host de manera similar.

## Gestión de la interfaz de usuario y los recursos de renderizado

El modelo sincroniza los cambios de core y cada vista mantiene su propio estado de decoración y renderizado. Una sola vista determina el número de filas y columnas del terminal y el tamaño de celda utilizado por el protocolo. Las vistas adicionales respetan esos valores y rechazan las condiciones que impiden recalcular la disposición.

El procesamiento de fotogramas distingue entre cambios de modelo, posicionamiento, recursos de renderizado y presentación. Si se puede conservar la pantalla finalizada, solo se vuelve a ejecutar present y no se vuelve a rasterizar el texto. Se separan las candidaturas de generación de las generaciones confirmadas, para que un estado incompleto no se confirme debido a fallos o a un retry.

El contexto GL, el dispositivo D3D y la vida útil y generación del destino de salida son condiciones de caducidad de los recursos de renderizado. No se emite una orden de liberación hacia un contexto perdido. En su lugar, se recrean los recursos necesarios al restablecerlo. No se confunde la pérdida del dispositivo con la espera temporal de envío o con la falta de asignación.

## Punto de conexión de implementaciones por entorno

| Implementación | Lo que posee y puntos de conexión |
| --- | --- |
| Componente X11/Win32 | Subventana o destino de préstamo, adaptador de entrada, renderer. La aplicación posee el padre, el bucle de eventos y el proceso |
| Widget GTK | Disposición de GTK y conexión al frame. Al destruirse, se detiene el callback. La aplicación libera posteriormente el modelo y el terminal que se presta |
| Wayland nativo | Subsurface asíncrono y buffer de renderizado. La lectura/flush del display, el rol de padre y el commit son responsabilidad de la aplicación |
| Sesión POSIX | Devolver a la aplicación las condiciones de espera para fd no bloqueantes |
| Sesión Win32 | Conectar el tubo ConPTY síncrono a un procesamiento de lectura/escritura dedicado. El hilo de la aplicación que realiza el dispatch es el que modifica el estado del terminal |

En el objetivo borrowed, se separan las dimensiones de todo el destino de salida de la viewport del componente. Como el puntero resta el origen de la viewport y las candidatas de IME suman el origen, el renderizado y la entrada coinciden incluso en disposiciones en las que el origen no es 0. El proceso de restar el ancho de la barra también se limita a una sola vez dentro del componente.

Al destruirse, se detiene la referencia al callback nativo, al portapapeles, al IME y al renderizado pendientes, y luego se liberan los recursos en posesión. No se destruyen desde el componente el display, el padre, el modelo y el terminal en posesión del llamante. Con la [fijación del frontend](../../../tests/frontend_component_fixture.c) y la [matriz de correspondencia](../../../tests/frontend_conformance_matrix.def) comunes, se verifican las condiciones comunes de cada implementación.

## Documentación a verificar durante los cambios

Si se modifica la API pública, consulte el encabezado correspondiente en el [Índice de API](../reference/api.md) y comparelo con la implementación actual y las pruebas de funcionalidad. Para las restricciones de la conversión de búsqueda y las diferencias con las funciones públicas, consulte la [Evaluación de prototipo](../search-capability-prototype.md). Para los métodos de verificación tras el cambio, consulte el [Procedimiento de prueba](./testing.md).

Ajuste la descripción del encabezado público, los ejemplos de uso de la documentación y el comportamiento esperado de las pruebas a la API modificada.

[Índice de documentación](../index.md)
