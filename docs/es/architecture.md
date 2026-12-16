# Conceptos básicos de boxrig

[English](../en/architecture.md) · [العربية](../ar/architecture.md) · Español · [Français](../fr/architecture.md) · [हिन्दी](../hi/architecture.md) · [日本語](../ja/architecture.md) · [한국어](../ko/architecture.md) · [Português](../pt/architecture.md) · [Русский](../ru/architecture.md) · [简体中文](../zh-CN/architecture.md)

Al usar boxrig, puedes crear aplicaciones que integren un terminal en una pantalla existente, o programas que analicen la salida del terminal sin abrir una pantalla. Elige boxrig core y boxrig UI según el uso, y si vas a comunicarte con un shell u otro elemento, conecta el canal de comunicación. En esta página se explican los procesos que pueden delegarse a la biblioteca y las partes que debe proporcionar la aplicación.

## Roles del núcleo, la interfaz de usuario y la comunicación

boxrig core interpreta la cadena de bytes recibida y gestiona los caracteres, los colores, el cursor, así como el estado de la pantalla y el historial de desplazamiento. Dado que no depende del sistema de ventanas ni de los dispositivos de entrada/salida, incluso en entornos de visualización no compatibles con boxrig UI, se puede realizar un renderizado propio utilizando los resultados del core. También es posible guardar y buscar cadenas sin utilizar la pantalla, o monitorear una salida específica.

boxrig UI es una biblioteca para mostrar el estado del core y recibir entradas desde teclas, ratón e IME. Mediante ventanas hijas de X11 o Win32, widgets GTK y superficies hijas de Wayland, se puede colocar un terminal en aplicaciones existentes. Para la comunicación, se añade una sesión o se conecta el procesamiento de comunicación que posee la aplicación.

En la API pública, estos roles se manejan con los siguientes objetos.

| Componente | Función | Qué proporciona la aplicación |
| --- | --- | --- |
| `boxrig_terminal` del core | Interpreta los datos recibidos y mantiene la pantalla, los atributos de los caracteres, el cursor y el historial de desplazamiento | Datos recibidos y eventos de entrada. Obtención y procesamiento del resultado |
| `boxrig_ui_model` | Transmite los cambios del terminal a cada vista | Llamada de sincronización tras actualizar el terminal |
| Vistas y componentes de la UI | Maneja el posicionamiento de caracteres, el renderizado, la selección, el IME, etc. | Ventana padre, posicionamiento, procesamiento de eventos, momento de continuar el renderizado |
| `boxrig_session` | Proceder con la transmisión y recepción entre un canal de comunicación no bloqueante y un terminal | Canal de comunicación, procesamiento en espera, política de finalización |

No se requieren X11, GTK ni PTY para la reutilización del core. Para el procesamiento de Unicode y la decodificación de imágenes, se incluyen utf8proc, libpng y zlib, que se han integrado en la biblioteca del core. Consulte las condiciones de cada biblioteca en [Condiciones de distribución](./reference/distribution.md#licencias-de-terceros-y-origen).

## Datos desde el terminal hasta la pantalla

Por ejemplo, si desea mostrar "Hello rojo", pase la secuencia de control de especificación de color y la cadena a `boxrig_terminal_feed()`. El core interpreta la secuencia de control y guarda el carácter y el atributo rojo en la celda. Esta secuencia de bytes se interpreta de la misma manera tanto si se pasa directamente desde la aplicación, como en el ejemplo de implementación de [README](../../README_es.md#ejemplos-de-implementación), como si se recibe desde el destino de comunicación.

Si se utiliza la UI, a continuación se debe llamar a `boxrig_ui_model_synchronize()` y realizar el renderizado en el procesamiento de fotogramas de los componentes. El renderizado no se produce automáticamente solo con la inserción de datos.

```mermaid
flowchart LR
    child["Proceso hijo"] -->|"Bytes recibidos"| session["Comunicación"]
    session -->|feed| terminal["Estado del terminal"]
    terminal -->|synchronize| model["Modelo de la interfaz"]
    model --> view["Vista"]
    view -->|frame| window["Pantalla"]
```

Si se utiliza únicamente el core, se obtienen el carácter, el ancho y los atributos de la celda mediante `boxrig_terminal_get_cell()` y se realiza el renderizado por uno mismo. La celda es la unidad de almacenamiento en la pantalla. Debido a la existencia de caracteres combinados y caracteres de ancho amplio, no siempre una única posición de código Unicode corresponde a una celda.

## Datos desde la entrada de teclas hasta el envío

La entrada proveniente de teclas, ratón, pegado, etc., se pasa a `boxrig_terminal_send_*()`. El núcleo genera los datos de envío según el modo de terminal actual. Por ejemplo, la secuencia de bytes enviada por la tecla de cursor varía según el modo elegido por el programa dentro del terminal.

La cadena de bytes generada se extrae de la cola de salida y se envía al interlocutor de comunicación. La respuesta a la consulta recibida también se introduce en esta cola de salida. Al utilizar la sesión, se pueden conectar procesos que incluyen escrituras parciales y espera de envío.

Los títulos de ventana, el portapapeles, las notificaciones, etc., no pueden implementarse únicamente con las celdas de la pantalla. Se obtienen las solicitudes desde core y se procesan de acuerdo con la política de la aplicación. Distinga entre las operaciones que manejan los componentes de la UI y las solicitudes que se pasan al lado del host.

## Modelo y múltiples vistas

Se pueden conectar varias vistas a un mismo terminal. El contenido del terminal se comparte, mientras que los ajustes propios de cada vista, como la selección y el color de visualización, se gestionan de forma individual. `boxrig_ui_model_synchronize()` distribuye los cambios del terminal a todas las vistas actuales.

El número de filas y columnas del terminal es uno. Cuando se conectan varias ventanas al mismo terminal, se especifica qué vista determina el número de filas y columnas. Cuando se genera una solicitud de redimensionamiento durante un cambio de disposición, se modifican el tamaño del terminal y del interlocutor de comunicación, y se devuelve al componente el resultado del procesamiento.

La posición de desplazamiento forma parte del estado del terminal. Cuando varias vistas hacen referencia al mismo terminal, no se tendrán historiales de desplazamiento separados.

## Derechos de propiedad y finalización

Quién elimina el objeto generado está determinado por cada API. La relación común es la siguiente

| Objeto | A lo que hace referencia | Condiciones al liberar |
| --- | --- | --- |
| Modelo de UI | terminal | Liberar primero la vista conectada |
| Componente de UI | modelo, ventana padre, conexión específica del entorno | No eliminar el modelo ni la ventana padre mientras se utilicen |
| Sesión | terminal y canal de comunicación | La propiedad del canal de comunicación sigue el método de creación y la configuración |
| Referencia de celda | datos de caracteres dentro del terminal | No conservar más allá del siguiente cambio de terminal |

Normalmente, se liberan los componentes, el modelo y el terminal en ese orden, y posteriormente se cierran la ventana padre o la conexión de pantalla. Si la sesión se ha conectado a un terminal, esta se finaliza antes de desechar el terminal.

Las operaciones se realizarán básicamente desde el mismo hilo propietario. No diseñe la aplicación para modificar simultáneamente el mismo terminal desde hilos distintos o desde callbacks. Las solicitudes asíncronas, como las transferencias al portapapeles, se completarán o cancelarán de acuerdo con el procedimiento de finalización de cada componente.

## Parte implementada por la aplicación

Conecta el procesamiento de la representación y la comunicación al bucle de eventos de la aplicación. Mientras queden procesos pendientes, avanza con ellos y luego espera. Ten en cuenta que, incluso si la entrada y la salida están vacías, existen plazos para el renderizado y el parpadeo.

| Acción | Información a verificar |
| --- | --- |
| Proseguir la comunicación | ¿Es necesario procesar la lectura, escritura y entrada retenida? |
| Actualizar la pantalla | ¿Quedan cambios en el modelo, solicitudes de renderizado o procesamiento adicional? |
| Cambiar el tamaño | El número de filas y columnas calculado a partir de la configuración, y la notificación de finalización del procesamiento |
| Respondir a la solicitud del host | Operaciones permitidas, resultados de éxito, denegación o no soportado |
| Finalizar | Solicitudes pendientes y el ciclo de vida de los objetos tomados en préstamo |

Incluso en GTK 3/4, colocar widgets y conectar la comunicación y las solicitudes de frame son cosas distintas. Los widgets de GTK toman prestados el modelo y el terminal. En el proceso de finalización del lado de la aplicación, se gestiona la vida útil de cada uno.

En Win32, la aplicación debe proporcionar la ventana padre y el bucle de mensajes. Incluso cuando se utilicen componentes hijos, estos deben liberarse antes de que se destruya la ventana padre.

Aunque se manejen estados de terminal comunes, el alcance de compatibilidad de IME, el portapapeles, la transparencia, etc., varía según el entorno. En [Estado de compatibilidad](./compatibility.md), compruebe la combinación de componentes que utiliza y de las funciones necesarias.

Si deseas aprender las implementaciones de forma secuencial, dirígete al [paso a paso para la UI](./step-by-step/step-by-step-ui.md). Si vas a realizar un renderizado personalizado, continúa con el [paso a paso para el core](./step-by-step/step-by-step-core.md).

[Volver al índice de la documentación](./index.md)
