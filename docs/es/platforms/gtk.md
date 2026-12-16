# Integrar en GTK 3/4

[English](../../en/platforms/gtk.md) · [العربية](../../ar/platforms/gtk.md) · Español · [Français](../../fr/platforms/gtk.md) · [हिन्दी](../../hi/platforms/gtk.md) · [日本語](../../ja/platforms/gtk.md) · [한국어](../../ko/platforms/gtk.md) · [Português](../../pt/platforms/gtk.md) · [Русский](../../ru/platforms/gtk.md) · [简体中文](../../zh-CN/platforms/gtk.md)

Al utilizar la versión GTK de boxrig UI, se puede colocar un widget de terminal en una aplicación GTK. Se puede renderizar el texto y las imágenes del terminal, e integrar la selección, la copia y la entrada de IME en la pantalla de GTK. El contenido del terminal es gestionado por boxrig core, mientras que GTK se encarga del posicionamiento de los widgets y de la entrada nativa. La aplicación conecta la comunicación, la sincronización del modelo y el procesamiento de fotogramas.

## Versión de GTK y bibliotecas necesarias

La compilación requiere GTK 3.24 o posterior para GTK 3 y GTK 4.14 o posterior para GTK 4. Son bibliotecas distintas con tipos diferentes. Enlaza únicamente la versión de GTK que use tu aplicación.

| GTK | Instalación del SDK | pkg-config | Encabezados públicos |
| --- | --- | --- | --- |
| 3 | `make install-gtk3 PREFIX=...` | `boxrig-gtk3` | [gtk3.h](../../../include/boxrig/gtk3.h) |
| 4 | `make install-gtk4 PREFIX=...` | `boxrig-gtk4` | [gtk4.h](../../../include/boxrig/gtk4.h) |

Para la preparación de las dependencias y el uso de `PREFIX`, consulta la [Guía de compilación](../building.md).

## Colocar widgets

A continuación se muestra la función para crear un widget de terminal que se añadirá a un contenedor existente en GTK 4. Se trata de un extracto de la sección de generación que se llama después de inicializar GTK, el terminal y el modelo de UI. Al colocar el widget y conectar el procesamiento de fotogramas posterior, se pueden mostrar los caracteres e imágenes pasados al terminal.

```c
#include <boxrig/gtk4.h>

boxrig_ui_status create_terminal_widget(boxrig_ui_model *model,
    BoxrigGtk4TerminalWidget **widget_out)
{
    boxrig_gtk4_terminal_widget_config config =
        boxrig_gtk4_terminal_widget_config_default();
    return boxrig_gtk4_terminal_widget_create(model, &config, widget_out);
}
```

Lo que se devuelve es una referencia flotante. Colócala en el contenedor GTK que estés utilizando y gestiona la referencia. En GTK 3, sustituye `gtk4`/`Gtk4` en encabezados, nombres de tipos y nombres de funciones por sus equivalentes de GTK 3. Mantén el terminal y el modelo durante más tiempo que el widget. Las reglas de posicionamiento y vida útil propias de GTK siguen la [Descripción de GtkWidget](https://docs.gtk.org/gtk4/class.Widget.html).

La disposición real se puede comprobar en las [aplicaciones GTK 3](../../../examples/boxrig_term/gtk3/application.c) y las [aplicaciones GTK 4](../../../examples/boxrig_term/gtk4/application.c).

Para especificar una fuente desde el momento de la creación, pase `boxrig_font_specification` a `initial_font` de la configuración. Si es `NULL`, se utilizará la fuente predeterminada. Los datos, como el nombre de la fuente, se copian en el momento de la creación. Si comparte una vista y un modelo existentes, especifique una fuente con las mismas dimensiones de celda. Por ejemplo, al reemplazar un widget detenido, puede pasar la especificación obtenida con `get_font_specification()` del widget antiguo.
Se puede generar manteniendo los widgets antiguos, lo que permite evitar situaciones en las que la generación falla debido a que las dimensiones de la fuente inicial no coinciden. Los identificadores de recursos de las fuentes registradas desde archivos o memoria son propios de cada widget y no pueden reutilizarse en widgets nuevos.

## Conectar la solicitud de fotogramas y la comunicación

El `frame_request_callback` de la configuración es una notificación para reservar el procesamiento en el bucle principal de la aplicación. No se realiza renderizado de forma recursiva desde dentro del callback. En su lugar, se agrupan las mismas solicitudes y se procesan más tarde.

En dicho procesamiento, se avanza la sesión y se llaman `boxrig_ui_model_synchronize()` y `boxrig_gtk4_terminal_widget_frame()` en ese orden. Si solo GTK llama a draw o snapshot, los cambios del core no se sincronizan con el modelo. `frame()` no espera, sino que devuelve el trabajo pendiente y el plan de animación.

Para un ejemplo concreto de cómo conectar el estado de preparación de PTY al bucle principal de GTK, consulta la [fuente de eventos de GTK 4](../../../examples/boxrig_term/gtk4/event_source.c).

## Manejo de tamaño y desplazamiento

El diseño se determina según el área asignada por GTK. El número de filas y columnas deseado se especifica con `set_preferred_grid()`, y el resultado real de la disposición se obtiene con `get_layout()`. Tras reflejar el cambio en el número de filas y columnas en el destino de comunicación, devuelve `complete_grid_resize()` para indicar que se ha completado.

La posición de desplazamiento se puede manejar a partir de un modelo de barra de desplazamiento común con el adjustment que proporciona el widget. Si se utiliza una barra propia de la aplicación, consulte el [ejemplo de GTK 3](../../../examples/gtk3/external_scrollbar.h) o el [ejemplo de GTK 4](../../../examples/gtk4/external_scrollbar.h). Estos son ejemplos de encabezados que se incorporan a la aplicación, y no son programas ejecutables de forma independiente.

## Elegir Cairo y OpenGL

La `render_policy` predeterminada es Cairo. Existen configuraciones que prefieren OpenGL y configuraciones que lo hacen obligatorio. Esta última fallará si no se obtiene el entorno de renderizado necesario. Cualquier compatibilidad con OpenGL puede excluirse de la compilación con `GTK_OPENGL=0`.

El simple hecho de que la generación se haya completado con éxito no significa que el inicializado del modo de renderizado haya finalizado. Una vez que el widget se haya realizado y se haya completado el primer fotograma, comprueba el modo real con `get_render_state()`. Procesa los fotogramas y los eventos de GTK hasta que se resuelva el estado `pending` durante el cambio. En un cambio fallido, es posible que se mantenga el modo de renderizado anterior disponible.

## Mover a otra ventana

Al mover el mismo widget de terminal a otro contenedor, se pueden conservar la vista, la selección, la configuración de visualización y la sesión de comunicación con el terminal. Tanto con Cairo como con OpenGL, se utilizan las operaciones estándar de extracción y adición de GTK. Ejecute el traslado desde el bucle principal de GTK después de que se hayan devuelto los callbacks de entrada y de renderizado.

Antes de eliminarlo, mantén una referencia al widget mediante `g_object_ref_sink()` u otras funciones similares. Si el padre directo en GTK3 es un GtkWindow, muévelo con `gtk_container_remove()` y `gtk_container_add()`. Si es un GtkWindow en GTK4, retíralo con `gtk_window_set_child(window, NULL)` del padre anterior y añádelo con la misma función en el nuevo padre.
Cuando utilices GtkBox, GtkScrolledWindow, etc., utiliza las API de eliminación y adición de cada contenedor. Tras fijarlos, libera las referencias que mantiene la aplicación y, si es necesario, establece el foco en el widget. Para el manejo de referencias, consulta [la referencia flotante de GObject](https://docs.gtk.org/gobject/floating-refs.html). Para los cambios en las relaciones padre-hijo, consulta [remove de GTK3](https://docs.gtk.org/gtk3/method.Container.remove.html) y [set_child de GTK4](https://docs.gtk.org/gtk4/method.Window.set_child.html).

Al extraer, finaliza las conexiones de entrada y las entradas pendientes, y tras el reubicado, conéctate a la nueva ventana. Comprueba las entradas pendientes de la aplicación con la generación de `get_input_state()` y no vuelvas a enviar las entradas de generaciones anteriores. Descarta los pegados no iniciados y las respuestas antiguas del portapapeles. Los pegados que hayan comenzado a enviarse al terminal seguirán enviando el texto restante y la notificación de finalización incluso después del traslado. Si se llama a `quiesce()` para el traslado, el estado pasará a ser de finalización y no se podrá reanudar.
Se recibe la nueva disposición desde GTK y se refleja el cambio en el número de filas y columnas en el destino de la comunicación.

Los recursos de renderizado de OpenGL pueden liberarse al desmontarlos. Continúa el procesamiento de fotogramas incluso después de que se realice con un nuevo padre, y verifica el modo de renderizado y el estado de preparación mediante `get_render_state()`. Mantener el mismo widget y mantener el mismo contexto GL son condiciones distintas.

El [ejemplo de traslado bidireccional](../../../examples/gtk/transfer.c) se mueve con F6. Se genera con `make build/examples/gtk3_transfer` o `make build/examples/gtk4_transfer`. Para la versión OpenGL, se especifica `--gl` al iniciar. En este ejemplo se puede comprobar la entrada y la respuesta hacia el mismo PTY, el mantenimiento de selecciones y configuraciones, y la liberación de la ventana anterior.

## Obtener el texto del contenido técnico de soporte

Los widgets de GTK 3 implementan `AtkText` y los widgets de GTK 4 implementan `GtkAccessibleText`. La publicación del texto principal está desactivada de forma predeterminada. En las pruebas automatizadas que utilicen software de lectura en voz alta o la obtención del texto principal, especifique `accessibility_enabled = true` en la configuración de generación. Durante la ejecución, puede alternar con `set_accessibility_enabled()` y obtener la configuración con `get_accessibility_enabled()`.
Si se desactiva, se retira el texto visible y se detiene la generación de datos de texto así como las notificaciones de cambios. Al volver a activarlo, el rango de visualización actual se hace visible en el siguiente `frame()`. Durante la salida sincrónica, se espera a que dicha salida finalice antes de hacerlo visible. No afecta a las funciones de asistencia estándar de GTK, como menús y botones. Incluso cuando está activado, si no hay cambios en el texto, los atributos de caracteres, el posicionamiento, la selección ni la posición del cursor, se reutilizan los datos de texto ya visibles. El texto no se regenera únicamente por el parpadeo o por la visualización de texto de preedición del IME.

A través de AT-SPI, se pueden obtener el texto principal en pantalla, el caret correspondiente al cursor del terminal, así como la selección y los atributos de caracteres para cada visualización. La posición del texto principal se expresa en unidades escalares Unicode. Las celdas continuas de caracteres de ancho completo no se suman al recuento de caracteres, y los caracteres combinados se cuentan como escalares individuales. El área de visualización de caracteres que se puede obtener en GTK 3 corresponde a las celdas ocupadas por los grafemas.

El cuerpo del texto no incluye el historial completo, sino únicamente las líneas dentro del área de visualización. Se adapta al desplazamiento por el historial, al cambio a pantallas alternativas y a la reorganización del salto de línea debido a cambios de ancho. En el salto de línea automático no se añaden saltos de línea. Para los saltos de línea reales y las líneas en blanco se devuelve LF. Las celdas finales de línea no utilizadas se omiten, pero se conservan los espacios emitidos explícitamente y los espacios al inicio de línea. El texto de preedición del IME no se incluye en el cuerpo del texto.

Cuando la aplicación procesa `frame()`, notifica los cambios en el texto, el cursor y la selección. Durante la salida síncrona, mantiene el texto anterior y no vuelve a notificar el texto únicamente por un parpadeo. Durante la notificación de eliminación, se puede consultar el texto anterior. Durante la notificación de inserción, se puede consultar el texto nuevo. Si el cursor está fuera del rango de visualización, devuelve la posición al final del texto. No acepta movimientos del cursor ni cambios de selección provenientes de tecnologías de asistencia, y no genera entrada para el proceso hijo.

El límite máximo para la cantidad de texto principal y datos de posición que se publican en una sola ocasión es de 16 MiB. Si se supera este límite, `frame()` devuelve `BOXRIG_UI_LIMIT_EXCEEDED` y conserva el texto principal inmediatamente anterior. Para conocer el contrato de la API de obtención, consulta [AtkText](https://docs.gtk.org/atk/iface.Text.html) y [GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html).

GTK 4 es compatible con texto, caret, selección, atributos de caracteres y notificaciones de cambios a partir de la versión mínima 4.14. No proporciona la obtención de coordenadas a partir de 4.16 ni los cambios de caret y selección a partir de 4.22. También se ha verificado la obtención de texto a través de AT-SPI y la generación de cadenas de lectura por Orca en GTK 4.14. Si solo cambian los atributos de caracteres, es posible obtener los nuevos atributos, pero GTK 4.14 no dispone de una API de notificación pública dedicada a los atributos.
Las operaciones y notificaciones disponibles siguen la [API por versión de GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html).

## Consideraciones sobre la entrada y el descarte

La selección del IME es independiente del método de renderizado. Especifique sus preferencias con `ime_policy` y `candidate_policy`, y compruebe la ruta de entrada real y la visualización de candidatos con `get_ime_state()`. La entrada en un terminal normal y la entrada en un documento editable propiedad de la aplicación son conexiones distintas.

Si se desea prohibir temporalmente la entrada del usuario, se utiliza `set_input_enabled(widget, false)`. Esto detiene las teclas, la confirmación de IME, el pegado y los informes de ratón dirigidos al terminal del widget objetivo, pero el selección, la copia, el desplazamiento por el historial de desplazamiento, el renderizado y la respuesta del terminal continúan. Para reanudar, se especifica `true` en la misma función. Las respuestas de IME y del portapapeles anteriores a la prohibición se descartan tras la reanudación, y las teclas que se mantienen presionadas a través de la prohibición no se envían hasta que se sueltan.

Si no se puede añadir el final de un *paste* ya iniciado al búfer de envío, se acepta la solicitud de prohibición y se devuelve `BUSY`. Mientras `get_input_state()` devuelva `STOPPING`, continúa con el procesamiento normal de frames y reanúzalo una vez que pase a `DISABLED`. Si la solicitud proviene de un callback durante el procesamiento de entrada, también se devuelve `BUSY`, pero en este caso no se modifica el estado. `DISABLED` es el estado en el que el terminal se ha enviado al *core*, pero no implica que el envío al destino de comunicación haya finalizado.
Los datos que ya se hayan pasado al core, así como la entrada de otros widgets que utilicen el mismo terminal, no están dentro del alcance de esta API.

Al desechar, se liberan las reservas de marcos y las referencias del lado de la comunicación. Se detiene el nuevo procesamiento con `quiesce()` y, a continuación, se descarta el widget. No libere primero el modelo ni el terminal. `quiesce()` no se puede cancelar.

[API de GTK 3](../../../include/boxrig/gtk3/terminal_widget.h), [API de GTK 4](../../../include/boxrig/gtk4/terminal_widget.h), [índice de la documentación](../index.md)
