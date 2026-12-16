# Hacer parpadear los caracteres y el cursor

[English](../en/blinking.md) · [العربية](../ar/blinking.md) · Español · [Français](../fr/blinking.md) · [हिन्दी](../hi/blinking.md) · [日本語](../ja/blinking.md) · [한국어](../ko/blinking.md) · [Português](../pt/blinking.md) · [Русский](../ru/blinking.md) · [简体中文](../zh-CN/blinking.md)

En boxrig UI, se puede activar el parpadeo de los caracteres y del cursor, o bien cambiar el intervalo de cada uno. Dado que la configuración se mantiene por vista, se puede mostrar el mismo terminal simultáneamente en una pantalla con parpadeo y en una pantalla con visualización fija.

En los componentes estándar, el runtime de animación compartido en el mismo bucle de UI gestiona el reloj y la siguiente notificación. El renderizador personalizado también dispone de una API para avanzar manualmente el reloj.

## Activar el parpadeo

A continuación se muestra la función que cambia el tiempo de visualización del cursor a 600 ms y el tiempo de ocultación a 400 ms. Se pasa la vista de la UI ya conectada al runtime de animación, y se continúa con el procesamiento normal de eventos y fotogramas. Para la preparación del runtime, consulta [Conexión a componentes estándar](#conectar-a-componentes-estándar). Si avanzas el reloj de forma propia, consulta [Conexión al procesamiento de espera](#conectar-a-un-proceso-de-espera-personalizado).

```c
#include <boxrig/ui.h>

boxrig_ui_status set_cursor_timing(boxrig_ui_view *view)
{
    boxrig_ui_blink_config blink = boxrig_ui_blink_config_default();
    blink.cursor.visible_milliseconds = 600;
    blink.cursor.hidden_milliseconds = 400;
    return boxrig_ui_view_set_blink_config(view, &blink);
}
```

Si el terminal y style especifican un cursor en parpadeo, la visualización y la ocultación se alternarán con este intervalo. Para los caracteres, SGR 5 significa lento, SGR 6 significa rápido y SGR 25 significa desactivado. Al desactivar el parpadeo, los caracteres y el cursor se mostrarán fijos, pero no se anulará la ocultación indicada explícitamente por el terminal.

## Comportamiento en intervalos y al tener el foco

De forma predeterminada, el parpadeo de los caracteres y del cursor está activado. Para slow y el cursor, son 500 ms cada uno. Para rapid, 150 ms cada uno. Cada tiempo debe ser un número positivo, y la suma de los valores de cada par debe caber en `uint64_t`.

El cursor regresa a la fase de visualización al moverse, al realizar entrada local y al recuperar el foco. Al perder el foco, fija la visualización. El parpadeo de los caracteres continúa de forma independiente del foco y se detiene al ocultar la vista. Al volver a mostrarla, se reanuda desde la fase de visualización.

En la fase de ocultación de caracteres, los caracteres, las líneas subrayadas y las líneas tachadas desaparecen. El fondo, las imágenes, los marcos de selección o búsqueda, y el texto principal que se copia no cambian.

## Conectar a componentes estándar

| Entorno | Método de conexión |
| --- | --- |
| X11 | Crea un adapter con `boxrig_x11_animation_poll_create()` y pásalo a `animation_runtime` de la config |
| Wayland | Se usa `boxrig_wayland_animation_poll_create()` de forma similar |
| GTK 3/4 | El widget se conecta automáticamente al contexto main del hilo de creación |
| Win32 | El componente se conecta automáticamente a las notificaciones del hilo de UI que creó |

En X11 y Wayland, una generación que no pasa el runtime manteniendo el parpadeo activado es `UNAVAILABLE`. Si no se utiliza el parpadeo, como en el primer ejemplo de cadena fija, se pueden desactivar tanto text como cursor en la configuración de generación.

Desde el adaptador poll, se obtiene el runtime mediante `boxrig_ui_animation_poll_runtime()`. Justo antes de esperar, se refleja el próximo límite en timeout mediante `prepare_wait()`, y tras esperar, se procesa mediante `dispatch()`. Se comparte entre varios componentes, y se libera el adaptador después de desechar todos los componentes.

## Conectar a un proceso de espera personalizado

En el scheduler propio se implementan la obtención de la hora, la reserva única con fecha límite absoluta y la cancelación. Durante la reserva no se llama a dispatch sincrónico, y las notificaciones se entregan al hilo UI propietario. Se devuelve tal cual la generación de la reserva, y las notificaciones de cancelación se procesan tras verificar que la inscripción sigue activa.

El [ejemplo de reloj manual](../../examples/ui/animation_manual.c) verifica el estado pasando la misma hora monótona al core y a la vista. Si no estás conectado a un runtime compartido, obtén los límites tanto para el parpadeo de la vista como para el renderizado sincronizado con animación de imagen del core, y refleja el límite más pequeño en el estado de espera.

```sh
make build/tests/animation-scheduler-example build/tests/animation-manual-example
build/tests/animation-scheduler-example
build/tests/animation-manual-example
```

En el [ejemplo de scheduler compartido](../../examples/ui/animation_scheduler.c), se pueden verificar el procesamiento de dos vistas, la pausa prolongada, la ocultación y las notificaciones antiguas.

## Vida útil del reloj y manejo en caso de fallo

Usa marcas de tiempo absolutas en milisegundos de un reloj monotónico. Si repites el mismo valor, no ocurre nada. Un valor anterior produce un error. Tras una pausa larga, el parpadeo pasa directamente a la fase actual sin reproducir los ciclos omitidos.

Si se intenta actualizar un terminal o una vista conectado a un runtime compartido desde otro runtime o mediante un reloj manual, se muestra `BUSY`. Un fallo en la reserva al modificar la configuración mantiene la configuración y la reserva anteriores. En caso de fallo en una reserva en ejecución, comprueba el estado del runtime y el diagnóstico del componente.

Al finalizar, desconecte el destino de notificación y, una vez eliminada la vista, libere el runtime. No envíe notificaciones retardadas a punteros ya descartados.

[API de animación](../../include/boxrig/ui/animation.h), [API de parpadeo](../../include/boxrig/ui/blink.h), [índice de la documentación](./index.md)
