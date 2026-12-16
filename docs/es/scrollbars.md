# Manejo de la posición de desplazamiento y de las barras

[English](../en/scrollbars.md) · [العربية](../ar/scrollbars.md) · Español · [Français](../fr/scrollbars.md) · [हिन्दी](../hi/scrollbars.md) · [日本語](../ja/scrollbars.md) · [한국어](../ko/scrollbars.md) · [Português](../pt/scrollbars.md) · [Русский](../ru/scrollbars.md) · [简体中文](../zh-CN/scrollbars.md)

En boxrig UI puedes desplazarte por la salida anterior y volver a la posición actual. Usa la barra de desplazamiento del componente o conecta la de tu aplicación. boxrig core gestiona los límites y la posición del historial. Puedes consultarlos y modificar la posición desde la interfaz.

## Manejo de la posición de desplazamiento

A continuación se muestra la función que devuelve a la posición de salida actual la vista de la UI que la aplicación gestiona de forma independiente. Se pasan la vista creada y sincronizada, así como un puntero a una variable `bool` que indica si se ha realizado un desplazamiento. Si se van a utilizar las barras de componentes estándar, por favor, proceda a [Configuración de barras estándar](#configurar-la-barra-estándar).

```c
#include <boxrig/ui.h>

boxrig_ui_status scroll_to_output(boxrig_ui_view *view, bool *changed_out)
{
    return boxrig_ui_view_apply_scrollbar_action(
        view, BOXRIG_SCROLLBAR_BOTTOM, 0, changed_out);
}
```

Si se estaba viendo una parte intermedia del historial de desplazamiento, se pasa a la posición más reciente. Si ya se está en la misma posición, no hay historial o se está en la pantalla alternate, no cambia nada. El resultado se verifica tanto en el valor de retorno como en `changed_out`.

`apply_scrollbar_action()` también sincroniza el modelo cuando se cambia la posición. La aplicación continúa con el procesamiento de fotogramas solicitado y realiza el renderizado de la nueva posición. Con `get_scrollbar_state()` se pueden obtener los siguientes estados.

| Estado | Significado |
| --- | --- |
| `history_rows` | Número de filas del historial de desplazamiento tras el despliegue |
| `viewport_rows` | Número de filas del área de visualización |
| `viewport_offset` | Número de filas hacia atrás en el historial desde la posición de salida actual |
| `position` | Posición donde el elemento más antiguo es 0 y la posición de salida actual es `history_rows` |
| `enabled` | Si se puede desplazar el historial en la pantalla actual |
| `revision` | Número que se actualiza cuando cambia el estado |

Los primeros 5 elementos se encuentran dentro de `state.model`. Las vistas del mismo modelo comparten la posición de desplazamiento y la revision. La comparación de revisiones solo es válida mientras el mismo modelo siga existiendo.

## Cambiar el tamaño del historial de desplazamiento

El límite máximo del historial de desplazamiento que se guarda en la pantalla principal se mide en líneas físicas. Puede modificarse durante la ejecución mediante `boxrig_terminal_set_scrollback_capacity()`, y el valor actual se obtiene con `boxrig_terminal_scrollback_capacity()`. Al aumentarlo, se conserva el historial existente. Al disminuirlo, se descarta inmediatamente desde la línea más antigua. Si se especifica 0, se elimina el historial. El valor máximo permitido es `BOXRIG_SCROLLBACK_CAPACITY_MAX`. Si se produce un fallo por superar el límite o por falta de memoria, la capacidad, el historial, la posición de visualización, etc., no se modifican.
Si modificas directamente el core, sincroniza el modelo de UI que estés utilizando antes de continuar con el procesamiento de fotogramas.

## Seleccionar el método de compresión del historial de desplazamiento

El terminal justo después de su generación mantiene el historial de desplazamiento sin comprimir. Para reducir la memoria utilizada por el historial fuera de la pantalla, se selecciona el método para cada terminal mediante `boxrig_terminal_set_scrollback_compression()`.

| Valor especificado | Modo de guardado |
| --- | --- |
| `BOXRIG_SCROLLBACK_COMPRESSION_NONE` | Sin compresión (predeterminado) |
| `BOXRIG_SCROLLBACK_COMPRESSION_PACKED` | Formato propio que agrupa los caracteres y atributos de las celdas por línea |
| `BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1` | Agrupa las líneas del formato propio y las comprime con nivel DEFLATE 1 |

El historial de desplazamiento que ya se mantiene también es objeto de cambio. Si no se puede reservar la memoria necesaria para el cambio, se devuelve `BOXRIG_STATUS_OUT_OF_MEMORY` y se puede consultar el historial con el método original. La configuración actual se obtiene mediante `boxrig_terminal_scrollback_compression()`.

La línea que se muestra y la pantalla de destino de escritura son no comprimidas en cualquier modo. Para el desplazamiento, la copia de la selección y la búsqueda se utilizan las API existentes.

## Configurar la barra estándar

Las políticas de visualización son ALWAYS, AUTO y NEVER. El prefijo de la constante es `BOXRIG_UI_SCROLLBAR_`. ALWAYS por defecto reserva siempre el área y, cuando no se pueda desplazar, la muestra desactivada. AUTO la muestra únicamente cuando se pueda desplazarse por el historial, y NEVER devuelve el ancho al cuerpo del texto.

Se configura mediante `set_scrollbar_visibility()` de cada componente, y se obtienen la solicitud y la disposición real mediante `get_scrollbar_visibility()`. Si `pending` es verdadero, los cambios de disposición o de número de filas y columnas aún no se han completado. Aunque se oculte la barra, el historial de desplazamiento no desaparece, pero es posible que cambie el número de columnas del cuerpo del texto.

En X11 y Win32, con la opción `scrollbar_presentation` de la configuración de generación, puede elegir entre la barra secundaria nativa o la barra dentro del área de renderizado. Al generar con NONE, la barra estándar no se añade solo con un cambio en la política de visualización. El valor predeterminado en Wayland es la barra dentro del área de renderizado.

En GTK, antes de añadir el widget de terminal a su contenedor padre, se genera el contenedor estándar con `create_scroll_container()`. La aplicación debe hacerse cargo de la referencia flotante devuelta y colocar el contenedor. No sobrescriba de forma propia la política de visualización del lado de GTK tras la creación. Utilice la configuración de boxrig.

## Conectar la barra del lado de la aplicación

En el procesamiento de fotogramas, se lee el estado y solo se actualizan el rango y la posición de la barra cuando cambia la revision. Si se modifica directamente el core, primero se sincroniza el modelo. La mera obtención del estado no implica cambios de posición ni el consumo de información de renderizado.

Las operaciones de barra se convierten en LINE_UP/DOWN, PAGE_UP/DOWN, TOP, BOTTOM y POSITION. El valor de POSITION es una posición absoluta en la que el elemento más antiguo se considera 0. En las demás operaciones no se utiliza el argumento de posición.

Asegúrese de que las notificaciones que reflejan el estado en la barra no vuelvan a convertirse en operaciones sobre el terminal. Los ejemplos de conexión para [X11](../../examples/x11/external_scrollbar.h), [Win32](../../examples/win32/external_scrollbar.h), [GTK 3](../../examples/gtk3/external_scrollbar.h), [GTK 4](../../examples/gtk4/external_scrollbar.h) y [Wayland](../../examples/wayland/external_scrollbar.h) incluyen este procesamiento.

## Cambiar la configuración y el multiplicador

El ancho reservado por la barra estándar es en píxeles en X11 y Win32, y en píxeles lógicos en GTK y Wayland. El valor predeterminado en Wayland nativo es de 14 píxeles lógicos. En las barras externas, la disposición y el factor de escala son gestionados por la aplicación.

Si las modificaciones entran en conflicto, devuelve `BUSY` y no acepta la nueva directiva. Una vez aceptada, completa los cambios normales del marco de eventos y del número de filas y columnas. Si se oculta la barra durante un arrastre, dicho arrastre finaliza y los eventos de liberación restantes no se transfieren a la entrada del terminal.

## Comprobar en la demo

Se puede iniciar el [terminal incluido](./boxrig_term.md) especificando `BOXRIG_SCROLLBAR=auto`, etc. Si se indica explícitamente, con Ctrl+Shift+F9 se alternará entre ALWAYS, AUTO y NEVER. Si no está configurado, se usa ALWAYS y no se captura este atajo.

Para los controles deslizantes dibujados de forma personalizada, puede utilizar `boxrig_scrollbar_calculate_thumb()` y `position_from_thumb()`. Para las definiciones y el significado de cada estado, consulte el [encabezado público](../../include/boxrig/ui/scrollbar.h).

[índice de la documentación](./index.md)
