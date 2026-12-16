# Integrar en Wayland nativo

[English](../../en/platforms/wayland.md) · [العربية](../../ar/platforms/wayland.md) · Español · [Français](../../fr/platforms/wayland.md) · [हिन्दी](../../hi/platforms/wayland.md) · [日本語](../../ja/platforms/wayland.md) · [한국어](../../ko/platforms/wayland.md) · [Português](../../pt/platforms/wayland.md) · [Русский](../../ru/platforms/wayland.md) · [简体中文](../../zh-CN/platforms/wayland.md)

Al utilizar la versión nativa de Wayland de boxrig UI, se puede mostrar el terminal como hijo de una superficie propiedad de la aplicación. Se trata de una configuración en la que boxrig core, que gestiona el contenido del terminal, combina el renderizado y la recepción de entrada en Wayland. Se utiliza cuando se desea construir un bucle de eventos de Wayland sin pasar por GTK. La aplicación gestiona display, la cola de eventos dedicada, la superficie padre y la configuración de nivel superior.

## Protocolos y bibliotecas necesarios

Para compilar, se utilizan Wayland, xkbcommon, Pango/Cairo, así como wayland-protocols, que está fijado en el repositorio. Se prepara el SDK con `make install-wayland PREFIX=...`, y se puede enlazar mediante la información de pkg-config de `boxrig-wayland`. Para más detalles, consulte la [Guía de compilación](../building.md).

El protocolo obtenido en tiempo de ejecución varía según el compositor. Hasta que se disponga de todas las funciones obligatorias, el contexto permanecerá en proceso de inicialización, y las funciones de entrada y de escala no compatibles se identificarán mediante el diagnóstico. La definición del protocolo también puede consultarse en [wayland-protocols fijos](../../../deps/wayland-protocols).

## Preparar la superficie y los componentes

A continuación se muestra un ejemplo de función que crea una surface hija para colocar un terminal dentro de una surface padre ya preparada. Además de la surface padre, el terminal y el modelo de UI, se prepara un contexto que contiene la información de conexión de Wayland.

Al pasar una conexión y una cola dedicada a `boxrig_wayland_context_create()`, se comienza a consultar el registry de forma asíncrona. La propia función de generación no realiza ni roundtrips ni lectura de eventos. Solo después de procesar los eventos y de que el contexto esté en READY se llama a la siguiente parte de generación. A `animations` se le pasa el [runtime de animaciones](../blinking.md) que se utiliza en el mismo bucle.

```c
#include <boxrig/wayland.h>

boxrig_ui_status create_terminal_surface(boxrig_wayland_context *context,
    struct wl_surface *parent, boxrig_ui_model *model,
    boxrig_ui_animation_runtime *animations,
    boxrig_wayland_terminal_component **component_out)
{
    boxrig_wayland_terminal_component_config config =
        boxrig_wayland_terminal_component_config_default();
    config.animation_runtime = animations;
    return boxrig_wayland_terminal_component_create(
        context, parent, model, &config, component_out);
}
```

El componente posee superficies hija y subsuperficies. Presta superficies padre, contexto y modelo. La API actual es del modo de superficies hija, y el renderizado en cualquier superficie existente no se maneja mediante la misma API de generación.

## Espera de eventos y renderizado

Tras el dispatch de la cola dedicada, se llama a `boxrig_wayland_context_dispatch()` y se procesan las notificaciones recibidas. Después de sincronizar los cambios provenientes de la comunicación con el modelo, se llama a `frame()` del componente.

La aplicación realiza el *flush* hacia *display* y comunica el éxito a `boxrig_wayland_context_note_flushed()`. Para el procedimiento de espera de Wayland, que incluye la preparación para la lectura y la cancelación, consulta el [bucle de eventos real](../../../examples/boxrig_term/wayland/event_loop.c). Los plazos de *display*, *PTY*, el portapapeles, el IME, la repetición de teclas y el *parpadeo* se agrupan en una sola espera.

Incluso si `frame_pending` es verdadero, si `additional_dispatch` es falso, es posible que se esté esperando el release del búfer o la devolución de llamada de frame. Repetir el renderizado durante este intervalo no hará avanzar el proceso.

## Tamaño, escala y decoración

La posición y las dimensiones que se pasan a `allocate()` son coordenadas lógicas de la superficie. El componente prepara un destino de renderizado en píxeles físicos acorde al factor de salida. Maneja el factor entero y, cuando esté disponible, el *fractional scale*.

Al cambiar la disposición de un hijo, puede ser necesario un commit del padre. Siguiendo la solicitud extraída con `take_host_action()`, la aplicación realiza el commit del padre y luego devuelve la misma revisión a `complete_parent_commit()`. boxrig no realizará por su cuenta el commit de un padre que esté siendo utilizado.

La decoración de nivel superior es responsabilidad del lado de la aplicación. La demostración incluida utiliza libdecor en el entorno disponible, pero no es un requisito indispensable para usar los componentes de boxrig.

## Mover a otra superficie padre

Con `boxrig_wayland_terminal_component_request_reparent(component, parent, &revision)` se puede solicitar el traslado al surface padre de la misma conexión. Se aplica a componentes que han completado su primera colocación. Tanto en el renderizado de memoria compartida como en OpenGL, mantiene el surface hijo, la vista, la selección, la configuración de visualización, el terminal y la sesión de comunicación.
Pasa una superficie válida como superficie padre. No uses la propia superficie ni ninguna de sus descendientes.

`OK` indica la aceptación de la solicitud. Para romper la relación con el antiguo padre al aceptarla, este puede desecharse en este momento. Mantenga al nuevo padre activo incluso después de completar el traslado, hasta que acepte la siguiente solicitud de traslado o deseche el componente. La superficie hijo se ocultará temporalmente durante el traslado. Las condiciones de la relación padre-hijo y de commit se ajustan a la [especificación de subsurface de Wayland](https://wayland.freedesktop.org/docs/html/apa.html#protocol-spec-wl_subsurface).

Avanza el `frame()` normal y comite `action.parent` devuelto por `take_host_action()`. Devuelve la revisión de esa solicitud a `complete_parent_commit()` y continúa con el envío de la cola y del contexto. Cuando `effective_reparent_revision` del diagnóstico coincida con la revisión en el momento de la solicitud, el servidor habrá procesado el cambio de padre.
Por favor, no lo confundas con la finalización de la presentación en la pantalla. En las notificaciones de finalización de revisiones antiguas, el nuevo traslado no se completa.

Durante el procesamiento de entrada, renderizado y posicionamiento, o durante otro traslado, devuelve `BUSY` y mantiene el estado anterior. Vuelve a intentarlo una vez finalizadas la pulsación de teclas o del ratón, la entrada pendiente y el pegado. En caso de fallo antes de la aceptación, se mantiene el padre anterior. Si la preparación de una nueva relación tras la aceptación falla por falta de recursos, se mantiene la solicitud y se vuelve a intentar con `frame()`. Al desconectarse, procede con el proceso de finalización normal.

Se descartan las entradas durante el traslado, y tampoco se reenvían las entradas de generación anterior que la aplicación haya retenido. Si, mientras se espera la finalización, el foco del teclado pasa al padre especificado, se reanudarán las entradas tras la finalización. En caso contrario, la aplicación debe establecer el foco en el destino. Tras el traslado, la transferencia de entradas al padre también se aplicará únicamente al padre especificado explícitamente. Una vez determinada la disposición del destino, pásala a `allocate()` y refleja el cambio del número de filas y columnas en el destino de comunicación.

El [ejemplo de traslado bidireccional](../../../examples/wayland/transfer.c) se mueve con F6. Con `make build/examples/wayland_transfer` se puede generar la versión de memoria compartida, y con `make build/examples/wayland_transfer_opengl` la versión de OpenGL.

## Entrada y portapapeles

AUTO predeterminado da prioridad a la entrada a través del compositor cuando la política de candidatos sea distinta de CLIENT y esté disponible text-input-v3 version 2. En los demás casos, detecta automáticamente IBus y fcitx 5/4. También es posible especificar explícitamente la ruta de entrada desde la aplicación. Los resultados de la cadena periférica, la visualización de candidatos y la ruta de entrada se verifican a partir del contexto y del diagnóstico del componente.

El FD para la transferencia al portapapeles se obtiene con `prepare_wait_sources()` y el estado de preparación se pasa a `dispatch_wait_sources()`. Dado que el FD es prestado, no lo cierre. Después de Wayland o de la dispatch de la transferencia, se vuelven a obtener los objetos a esperar. Para la conexión directa con el IME, también se utilizan `prepare_ime_poll()` y `dispatch_ime_poll()`.

La API que prohíbe la entrada enviada desde un componente al terminal es `boxrig_wayland_terminal_component_set_input_enabled(component, false)`. Cada vez que se prohíbe o se reanuda, cambia la generación de entrada, y se desactivan la tecla en espera, la confirmación del IME, el portapapeles en recepción y el pegado no iniciado. Las teclas que se mantienen presionadas a pesar de la prohibición no se enviarán hasta que se suelten.
La selección, la copia, el desplazamiento por el historial de desplazamiento, las operaciones locales de teclado y ratón, el renderizado y las respuestas a las consultas al terminal continuarán.

Si no se puede enviar el terminador al final de un paste ya iniciado, la solicitud de prohibición devuelve `BUSY` y el estado se establece en `STOPPING`. Siga ejecutando el dispatch del context mientras procesa la salida del core como de costumbre. Cuando el estado devuelto por `get_input_state()` sea `DISABLED`, podrá solicitar la reanudación. La finalización de la detención se produce en el momento en que se envía el terminador necesario al core. La finalización de la emisión al canal de comunicación es gestionada por el host.
También se devuelve `BUSY` si se llama desde un callback durante el procesamiento de entrada, pero en este caso no se modifica el estado. Dado que la prohibición puede invalidar el FD de reenvío, vuelve a seleccionar el objeto de espera.

## Selección y finalización de OpenGL

La versión OpenGL utiliza `boxrig-wayland-ogl` y una [API de generación dedicada](../../../include/boxrig/wayland/opengl_component.h). La entrada común, la disposición y la responsabilidad del commit padre no cambian.

Al finalizar, se deja de registrar en el estado de espera y de ejecutar los callbacks, se descarta el componente y se libera el context. A continuación, libere la surface, la cola y el display propiedad de la aplicación. La biblioteca no desconecta el display que ha tomado prestado.

[API pública de Wayland](../../../include/boxrig/wayland.h), [ejecutar la demostración](../boxrig_term.md), [índice de la documentación](../index.md)
