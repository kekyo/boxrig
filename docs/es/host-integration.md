# Manejo de solicitudes desde el terminal hacia el host

[English](../en/host-integration.md) · [العربية](../ar/host-integration.md) · Español · [Français](../fr/host-integration.md) · [हिन्दी](../hi/host-integration.md) · [日本語](../ja/host-integration.md) · [한국어](../ko/host-integration.md) · [Português](../pt/host-integration.md) · [Русский](../ru/host-integration.md) · [简体中文](../zh-CN/host-integration.md)

Según la secuencia de control enviada por un programa que se ejecuta en el terminal, se pueden cambiar los títulos de las ventanas o utilizar el portapapeles y las notificaciones del escritorio. boxrig core es el encargado de analizar las solicitudes, mientras que la aplicación que incorpora el terminal es la que opera realmente el SO. Al igual que en el renderizado y la recepción de entrada, la aplicación puede elegir qué operaciones permitir y cómo conectarse al SO.

## Recibir solicitudes de títulos, etc

Con `boxrig_terminal_host_item_peek()` se lee la solicitud inicial. Se pueden obtener el tipo, los flags, la carga útil con longitud y, si es necesario, el ID de solicitud. Los datos tomados en préstamo siguen siendo válidos hasta el siguiente cambio en el terminal, por lo que, si se conservan de forma asíncrona, copie el contenido necesario.

A continuación se muestra la función que procesa el primer elemento en una aplicación que no ofrece integración con el SO. Al pasarle el terminal tras introducir los datos recibidos, extrae la solicitud de la cola y, si se requiere una respuesta de finalización, devuelve "no disponible". También se puede utilizar en una configuración con solo el core, sin ventana.

```c
#include <boxrig/terminal.h>

boxrig_status discard_host_item(boxrig_terminal *terminal)
{
    boxrig_host_item item;
    if (!boxrig_terminal_host_item_peek(terminal, &item))
        return BOXRIG_STATUS_OK;

    /* Copy the ID before consuming the borrowed queue item. */
    uint64_t request_id = item.request_id;
    boxrig_status status = boxrig_terminal_host_item_consume(terminal);
    if (status != BOXRIG_STATUS_OK || request_id == 0) return status;
    return boxrig_terminal_complete_host_request(terminal, request_id,
        BOXRIG_HOST_REQUEST_UNAVAILABLE, NULL, 0);
}
```

El ID de solicitud de los elementos que no requieren una respuesta de finalización, como los títulos y las campanas, es 0. El título incluye el destino de la ventana/icono, así como los flags de guardado y restauración.

## Manejo de solicitudes de cambio del número de filas y columnas

`CSI 8 ; rows ; columns t` se notifica como `BOXRIG_HOST_ITEM_GRID_RESIZE`. El tipo de `item.grid_resize` es `boxrig_grid_size_request`, que almacena la especificación de filas y columnas por separado. Este valor se puede copiar directamente y conservar.

| Especificación | modo | Interpretación en el host |
| --- | --- | --- |
| Omitido | `BOXRIG_GRID_SIZE_KEEP` | Mantener las dimensiones actuales durante el procesamiento |
| Entero positivo | `BOXRIG_GRID_SIZE_EXPLICIT` | Número de filas y columnas especificado en `cells` |
| `0` | `BOXRIG_GRID_SIZE_DISPLAY` | Determinar el número de filas y columnas a partir de las dimensiones de la pantalla |

Por ejemplo, `CSI 8 ; ; 132 t` solicita 132 columnas manteniendo el número de filas. La distinción entre omisión y `0` sigue las [especificaciones de XTerm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html). El valor explícito va de `1` a `UINT32_MAX`, y core no redimensiona la pantalla ni el historial al recibirlo. La aplicación debe verificar los permisos y los límites de recursos, y determinar el número real de filas y columnas.

En la UI común, se puede pasar el número de filas y columnas permitido a `boxrig_ui_view_set_preferred_grid()` de la vista que posee la autoridad de layout. Se ajustan las dimensiones de la ventana con la acción de layout y la revisión existentes, y la cuadrícula confirmada se refleja en el core y en el canal de comunicación. En caso de rechazar, basta con consumir el host item. El ID de solicitud es `0`, y no es necesario realizar llamadas a la API de finalización ni enviar respuestas al terminal.
Los adaptadores de host X11 y Win32 estándar, junto con el terminal incluido, consumen sin aplicar los cambios de tamaño provenientes del destino de comunicación. Las aplicaciones que utilicen una política propia deben manejar este elemento al procesar la cola del host.

Si la cola del host está llena, `feed()` devuelve `WOULD_BLOCK` de la misma manera que en una solicitud normal. Tras procesar la cola, vuelva a introducir los datos no consumidos a partir de `consumed_out`.

## Devolver respuesta y finalización

Las solicitudes que requieren finalización devuelven el resultado una sola vez con el mismo ID después de ser consumidas. Se pueden distinguir entre éxito, rechazo conforme a la política de la aplicación y no disponibilidad como entorno.

Para mantener el orden de respuesta, las solicitudes de lectura pueden hacer esperar las transmisiones posteriores. Devuelve el estado de finalización también para las solicitudes que no se ejecuten. No se puede devolver el estado de finalización para los ID que permanezcan en la cola, los ID desconocidos ni los ID que ya hayan finalizado. Los datos de lectura en caso de éxito tienen un límite de tamaño indicado por la solicitud.

## Manipulación del portapapeles

En OSC 52 se reciben solicitudes de lectura y escritura. Se consideran por separado el establecimiento de la capacidad de recepción y el acceso al portapapeles del sistema operativo. La aplicación concede permisos según el propósito de uso y devuelve el resultado de la lectura o un rechazo.

La pegada normal desde la UI también puede volverse asíncrona. Al finalizar, detén el procesamiento de modo que la notificación de finalización no haga referencia a terminales o ventanas ya descartados. Si se utilizan la detención y el descarte de componentes estándar, se seguirán los acuerdos de cada entorno.

## Manejo de enlaces y directorios de trabajo

La URI de OSC 7 es el directorio de trabajo reportado por el destino de la comunicación. El enlace de OSC 8 es información asociada a la celda. Ninguno de los dos provoca, por sí solo al recibirlo, un cambio de directorio en el host ni la apertura de un navegador.

Para la operación de abrir un enlace, se vincula la acción elegida por la aplicación, como el clic del usuario. La aplicación también determina los tipos de URI permitidos y el método de inicio. Para las operaciones concretas del terminal adjunto, consulta [boxrig_term](./boxrig_term.md).

## Conectar notificaciones de escritorio

Las notificaciones de OSC 99 tienen condiciones de visualización como título, cuerpo, identificador, nivel de urgencia y foco. Las solicitudes normalizadas de core se pueden conectar a una [API común de envío de notificaciones](../../include/boxrig/ui/notification_dispatch.h) y a proveedores específicos del entorno.

El proveedor de notificaciones de Linux es un módulo opcional que utiliza GLib/GIO. Colócalo con `make install-notification PREFIX=...` y enlaza `boxrig-notification`. Solo por usar widgets GTK, el proveedor de notificaciones no se vuelve obligatorio. También debes manejar el resultado cuando no existe un servicio de notificaciones.

## Permitir datos de imagen externos

La transferencia de archivos de imágenes Kitty o de memoria compartida no es una función del core para abrir directamente cualquier archivo. La solicitud `GRAPHICS_DATA` incluye el nombre, el offset, el tamaño, la capacidad, la solicitud de eliminación tras la lectura, etc. El host determina si permite la lectura y la eliminación, y luego devuelve el resultado.

Incluso cuando se utilicen las [API auxiliares de POSIX](../../include/boxrig/posix.h), la política de autorización es responsabilidad del lado que realiza la llamada. No confunda si se logró leer los datos, si se autorizó la eliminación o si se devolvió un estado de finalización al terminal.

## Determinar la política de permisos de la aplicación

Las funciones que afectan al entorno del usuario se autorizan de forma individual según el uso de la aplicación. Por ejemplo, si se destina únicamente a la visualización de registros, se puede configurar que solo se muestre el título y que no estén disponibles la lectura del portapapeles ni el uso de datos de imágenes externas.

El límite de tamaño del core no sustituye a la autorización del host. Asimismo, la configuración inicial elegida por el terminal adjunto no constituye la política de toda la biblioteca. La secuencia de solicitudes en espera, respuestas no enviadas y finalizaciones debe implementarse en conjunto con la [sesión de comunicación](./sessions.md).

[API de solicitudes del host](../../include/boxrig/terminal.h), [índice de la documentación](./index.md)
