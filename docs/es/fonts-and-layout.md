# Configurar la fuente y la disposición de la pantalla

[English](../en/fonts-and-layout.md) · [العربية](../ar/fonts-and-layout.md) · Español · [Français](../fr/fonts-and-layout.md) · [हिन्दी](../hi/fonts-and-layout.md) · [日本語](../ja/fonts-and-layout.md) · [한국어](../ko/fonts-and-layout.md) · [Português](../pt/fonts-and-layout.md) · [Русский](../ru/fonts-and-layout.md) · [简体中文](../zh-CN/fonts-and-layout.md)

En boxrig UI, se pueden cambiar la fuente y el tamaño de caracteres que se usan en el terminal, y también se pueden especificar fuentes alternativas y fuentes en color. Al aumentar el tamaño de los caracteres, también cambia el número de filas y columnas que caben en la misma ventana. Por ello, se obtiene la dimensión real de las celdas y se refleja en el diseño. boxrig core conserva el contenido de los caracteres y el ancho de las columnas, mientras que la selección de la fuente y su disposición en la pantalla son responsabilidad de la UI.

## Especificar fuente y tamaño de letra

A continuación se muestra la función que cambia la fuente del componente X11 ya creado a monoespaciado de 16 DIP. Si se continúa con el posicionamiento del componente y el procesamiento del marco, se podrán mostrar caracteres con el nuevo tamaño. En la `boxrig_font_specification` común se especifican la familia, el tamaño de la fuente, el grosor, el glifo, el interlineado, la fuente alternativa, etc.

```c
#include <boxrig/x11.h>

boxrig_ui_status set_terminal_font(boxrig_x11_terminal_component *component)
{
    const boxrig_font_family family = {
        .name = "monospace", .name_length = 9,
        .resource_id = BOXRIG_FONT_RESOURCE_NONE
    };
    boxrig_font_specification font = boxrig_font_specification_default();
    font.families = &family;
    font.family_count = 1;
    font.size_dip = 16.0f;
    return boxrig_x11_terminal_component_set_font_specification(component, &font);
}
```

DIP es una unidad basada en 1/96 de pulgada. La configuración se copia en caso de éxito y, en caso de fallo, se mantienen la configuración anterior y las dimensiones válidas. También existen setters compatibles con GTK, Wayland y Win32. Los caracteres en la pantalla cambian después de que se hayan completado el posicionamiento normal y el procesamiento de fotogramas.

## Unicode y fuentes alternativas

En la celda Unicode predeterminada, el core mantiene los grupos de caracteres y el ancho de columna basándose en Unicode 18.0.0, y la UI selecciona glifos de las fuentes disponibles. En conexiones que utilizan UTF-8, el texto multilingüe puede procesarse con el decodificador estándar. Cuando el interlocutor utilice otra codificación de caracteres, registra un conversor adecuado a la conexión. [Cómo usar el conversor de codificación de caracteres](./encoding-hooks.md)

Como en «①», a un carácter que puede tratarse tanto en una columna como en dos columnas en Unicode se le denomina carácter de ancho ambiguo. Elige el ancho mediante `boxrig_terminal_config.ambiguous_width` al generar el terminal. El valor predeterminado es `BOXRIG_AMBIGUOUS_WIDTH_NARROW`, es decir, una columna. Para fijarlo en dos columnas, especifica `BOXRIG_AMBIGUOUS_WIDTH_WIDE`. Si depende de la fuente, especifica `BOXRIG_AMBIGUOUS_WIDTH_FONT`.
En el modo dependiente de fuente, el número de columnas se determina a partir del ancho de avance de la fuente que se utilice realmente. El ancho de avance es la distancia para pasar al siguiente carácter, y también se tienen en cuenta las fuentes alternativas, así como el negrita y el cursiva, en la medición. Este ancho se utiliza de forma común para el renderizado, el cursor, el salto de línea y la selección. Se especifica de acuerdo con el ancho que espera la aplicación de destino. Para conocer la base de la clasificación, consulta [Unicode's East Asian Width](https://www.unicode.org/reports/tr11/tr11-46.html) y [datos de carácter](https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt).

Al especificar 1 columna/2 columnas, los glifos se muestran ajustados al ancho de columna al que se les asignó. Incluso si se cambia la fuente, el número de columnas en las que se guarda el texto principal no varía.

En el modo dependiente de la fuente, se utiliza el número de columnas obtenido dividiendo el ancho de interlineado entre el ancho de la celda y redondeando al alza. Por ejemplo, para 2,1 celdas se reservan 3 columnas y el glifo de ancho original se coloca en el centro. Los márgenes izquierdo y derecho son de 0,45 celdas cada uno, y no se añaden espacios al texto principal que se copia. El número de columnas para los dígitos y letras alfanuméricos normales, los caracteres de ancho completo y los emojis no cambia con esta configuración.

Los componentes de terminal de GTK, X11, Wayland y Win32 conectan la medición de fuentes antes de recibir entrada. En un terminal dependiente de fuentes, al cambiar la fuente o el factor de escala, se vuelve a medir y se vuelve a colocar el texto principal, incluido el historial de desplazamiento. Se mantiene la conexión del terminal. Si se utilizan por separado los renderizadores de terminal de X11, Win32 y OpenGL, se llama a `boxrig_*_renderer_bind_view()` antes de la entrada y después del cambio de fuente. También se conecta la medición cuando se preparan fotogramas en el ciclo de vida común de los renderizadores. Si se utiliza únicamente el núcleo, regístrese una devolución de llamada síncrona en `boxrig_terminal_set_font_width_resolver()`. La devolución de llamada devuelve la relación entre el ancho de envío y el ancho de celda.

Si no hay un medidor o no se puede obtener un valor medido válido, se utilizará una sola columna. Incluso si se retira el medidor, se conservarán el texto existente y el número de columnas. Un carácter ocupa un máximo de 255 columnas. Los valores medidos que superen este límite se establecerán en `LIMIT_EXCEEDED`. Los caracteres más anchos que el ancho de la pantalla se mantendrán temporalmente en una sola columna y se volverán a medir cuando se amplíen nuevamente a un ancho suficiente. Dado que no se puede conocer el número de columnas previsto por la aplicación de destino a partir de la fuente de caracteres, utilice la especificación de 1 columna/2 columnas según sea necesario.

Las opciones alternativas se pueden restringir al sistema completo, únicamente a los recursos registrados o únicamente a la familia especificada. Al utilizar las API de registro de archivos de fuentes y de memoria, se pueden especificar las fuentes incluidas con la aplicación. Consulte las condiciones de vida útil de los archivos y las condiciones de copia en memoria en cada API de registro. Las condiciones de redistribución de la propia fuente también se rigen por la licencia de dicha fuente.

## Ajustar al ancho de caracteres de la TUI y al orden de las celdas

TUI es una aplicación que coloca bordes y caracteres especificando las filas y columnas del terminal. Para que las posiciones de renderizado coincidan, se deben alinear el ancho de los caracteres y el orden de disposición entre TUI y el terminal. La biblioteca y el terminal adjunto `boxrig_term` utilizan de forma predeterminada las siguientes dos configuraciones.

Incluso al recibir VS16 (U+FE0F), que especifica la visualización de emojis, no se aumenta el ancho de carácter original. El valor predeterminado de `boxrig_terminal_config.emoji_variation_width` al generar el terminal es `BOXRIG_EMOJI_VARIATION_WIDTH_PRESERVE`. Por ejemplo, el conjunto de corazón y VS16 permanece en una sola columna, lo que evita sobrescribir el lado derecho del área asignada para la visualización. El ancho de las columnas de emojis, banderas nacionales y tapas de teclas que ya son anchas no cambia. La misma política se aplica a la medición del ancho, la recepción por partes, el salto de línea y el redimensionamiento.

Los caracteres en la pantalla se muestran en el orden en que se disponen las celdas que mantiene el terminal. El valor predeterminado para componentes y widgets GTK es `BOXRIG_TEXT_DIRECTION_LOGICAL`. Se sigue utilizando el procesamiento para alinear glifos como los caracteres árabes, y la posición del clic y la selección también se corresponden con el orden de las celdas.

También se puede seleccionar el comportamiento tradicional mediante la API. La configuración para expandir a dos columnas en VS16 es `BOXRIG_EMOJI_VARIATION_WIDTH_WIDE`, y la configuración para realizar el reordenamiento bidireccional de caracteres es `BOXRIG_TEXT_DIRECTION_AUTO`. `FORCE_LTR` y `FORCE_RTL` especifican la dirección de referencia del párrafo y realizan el reordenamiento dentro del párrafo.

## Caracteres complejos y fuentes de color

En Linux, los caracteres se colocan mediante el sistema Pango. En Windows, mediante el sistema DirectWrite. Para los caracteres combinados, los caracteres bidireccionales y los caracteres compuestos, la posición lógica que se guarda no necesariamente coincide con la posición en la pantalla. Para la copia y la selección se utiliza la correspondencia de colocación de caracteres.

Se pueden especificar características OpenType y ejes de fuentes variables, pero las funciones disponibles dependen del sistema de renderizado y de la fuente. El permiso para caracteres en color se especifica mediante `boxrig_font_rendering_policy.color_glyphs`. El mero hecho de permitirlo no implica que se puedan mostrar todos los formatos de fuente con color. Verifique la capacidad real y el diagnóstico de caracteres faltantes.

El renderizado de líneas de borde de Cairo se puede seleccionar mediante `boxrig_font_rendering_policy.box_drawing`. El valor predeterminado `BOXRIG_BOX_DRAWING_CONSERVATIVE` reutiliza la imagen de trabajo y dibuja los mismos píxeles que el método tradicional. Para usar una imagen temporal individual, especifique `BOXRIG_BOX_DRAWING_LEGACY`. `BOXRIG_BOX_DRAWING_BULK` dibuja de forma agrupada líneas de borde opacas cuyos contornos no se superponen, por lo que los píxeles del contorno pueden cambiar.
En GTK3, GTK4 y Wayland, se obtienen los ajustes mediante `get_font_rendering_policy()` de la salida objetivo, se modifica `box_drawing` y se pasa a `set_font_rendering_policy()`. Esto también se refleja en las líneas de trazado que se están mostrando.

## Número de filas y columnas y dimensiones de visualización

Se determinan por separado el número de filas y columnas del terminal y las dimensiones en píxeles de la ventana. Se obtienen las dimensiones de la celda mediante `get_effective_metrics()` del componente, y el área realmente asignada se pasa a `allocate()`. Según el layout devuelto y las solicitudes de cambio, se redimensionan el core y el PTY.

Si se produce un fallo al cambiar la fuente, se continuará mostrando con las dimensiones válidas anteriores. No apliques al terminal como valor exitoso las dimensiones que hayas inferido de forma independiente a partir del tamaño de fuente solicitado.

## DPI, escala y zoom

La DPI es la resolución de salida, y el factor de escala es un factor de ampliación adicional aplicado por la UI o el compositor. Los ajustes de renderizado comunes se mantienen por separado para ambos. En Wayland, la disposición corresponde a las coordenadas lógicas de la superficie, y el destino de renderizado corresponde a los píxeles físicos.

El zoom visual del componente se aplica junto con la posición de entrada, el IME y el diseño. Incluso después de que se acepte el cambio deseado, es posible que las solicitudes de tamaño del contenedor padre o un nuevo frame aún no estén completados. Continúa con el procesamiento normal de frames y devuelve completado a la solicitud de tamaño.

## Múltiples vistas y cambio de tamaño

Se pueden conectar varias vistas al mismo modelo. Sin embargo, es necesario que el número de filas y columnas del terminal coincida con el tamaño de caracteres común, y solo una de ellas determina el diseño. No se pueden fijar tamaños en conflicto a partir de conexiones exclusivamente de visualización.

Si se producen conflictos en la configuración, compruebe resultados como `UNAVAILABLE` y elija entre separar los modelos o adoptar una configuración que utilice las mismas dimensiones válidas. Para conocer las responsabilidades de los padres, los modelos y la vista, consulte [Conceptos básicos](./architecture.md) y [Guía por entorno](./index.md#integrar-boxrig-en-una-aplicación).

[API de fuentes y disposición de caracteres](../../include/boxrig/ui/text_layout.h), [índice de la documentación](./index.md)

En GTK3, el relleno de los cuatro bordes se puede especificar con `boxrig_gtk3_terminal_widget_set_grid_padding`. La unidad es píxel lógico y el valor predeterminado es 0. En el terminal GTK3 incluido, se puede especificar mediante la variable de entorno `BOXRIG_GRID_PADDING`. En el espacio en blanco se muestra el fondo del terminal. La posición del clic en la celda se basa en la primera celda, excluyendo el espacio en blanco.

En el valor predeterminado `BOXRIG_UI_GRID_AUTO`, las filas se alinean en la parte superior mientras quepan todas las filas, incluidas las que se saltan de línea. Cuando el contenido ya no cabe, la última fila se alinea en el borde inferior y, en función de la altura restante en el borde superior, se muestra la parte inferior de la fila de historial inmediatamente anterior. Para el número de líneas que se notifica a la aplicación dentro del terminal, solo se cuentan aquellas en las que cabe toda la línea. El relleno en los cuatro bordes se mantiene en ambos ajustes.

Para mantener siempre el contenido en la parte superior en GTK3, pase `BOXRIG_UI_GRID_TOP` a `boxrig_gtk3_terminal_widget_set_grid_alignment`. La altura que no llene una línea se convertirá en espacio en blanco en el margen inferior. En el eje horizontal, siempre se alineará con el extremo izquierdo, y se realizará el renderizado hasta el extremo derecho, donde quepa toda la columna.

Para permitir arrastrar el borde de una ventana normal en pasos de celda, pase la ventana y el terminal activo a `boxrig_gtk3_terminal_widget_set_geometry_hints`. En el modo de maximización o de disposición en mosaico, se utilizan las dimensiones asignadas por el gestor de ventanas.
