# Cambiar el aspecto del cursor y de la selección

[English](../en/decorations.md) · [العربية](../ar/decorations.md) · Español · [Français](../fr/decorations.md) · [हिन्दी](../hi/decorations.md) · [日本語](../ja/decorations.md) · [한국어](../ko/decorations.md) · [Português](../pt/decorations.md) · [Русский](../ru/decorations.md) · [简体中文](../zh-CN/decorations.md)

En boxrig UI, se puede cambiar el cursor por una barra vertical delgada o rellenar de color la selección. Dado que la forma y el color se pueden especificar para cada vista, también es posible mostrar el mismo terminal con un aspecto diferente. No se modifican los atributos de caracteres que mantiene boxrig core ni el propio rango que se copia.

## Establecer el cursor

A continuación se muestra la función que convierte el cursor en una barra vertical y detiene el parpadeo. Al pasar la vista de la UI ya creada y continuar con el procesamiento de fotogramas normal, el aspecto cambiará. Para la creación y el renderizado de la vista, consulta el [guía paso a paso para UI](./step-by-step/step-by-step-ui.md).

```c
#include <boxrig/ui.h>

boxrig_ui_status use_steady_bar(boxrig_ui_view *view)
{
    boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
    style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
    style.blink = BOXRIG_UI_CURSOR_BLINK_STEADY;
    style.line_width_dip = 2.0f;
    return boxrig_ui_view_set_cursor_style(view, &style);
}
```

Tras el renderizado normal, el cursor lógicamente visible se convierte en una barra vertical de 2 DIP. El ancho de la línea se redondea a píxeles según los DPI y el factor de escala de salida, y se ajusta para que quede dentro del rango de la celda. Las condiciones de ocultación del cursor desde el terminal, la supresión por parte del IME y las condiciones por foco siguen siendo válidas.

## Cambiar el modo de relleno según el foco

Para el cuadro completo, el cuadro vertical y el cuadro subrayado, se especifica BLOCK, BAR y UNDERLINE respectivamente. Al establecer `presentation` en FOCUSED, se rellena el cuadro mientras el foco de entrada está presente y, cuando este se pierde, se dibuja un contorno con la misma forma. Notifica el foco a `boxrig_ui_view_set_focused()`. En los widgets estándar de boxrig, la notificación se realiza automáticamente.

```c
boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
style.presentation = BOXRIG_UI_CURSOR_PRESENTATION_FOCUSED;
style.box_width_dip = 4.0f;
style.line_width_dip = 1.0f;
style.blink = BOXRIG_UI_CURSOR_BLINK_ENABLED;
boxrig_ui_view_set_cursor_style(view, &style);
```

`box_width_dip` es el ancho del cuadro vertical y la altura del cuadro con subrayado, y `line_width_dip` es el ancho del contorno. Los valores predeterminados son 4 DIP y 1 DIP. Se redondea a píxeles según los DPI y el factor de escala de la salida, y se ajusta para que quepa dentro de la celda. La posición del cuadro es en el extremo izquierdo o en el extremo inferior de la celda. En celdas pequeñas, ya no queda espacio para el hueco interior, y el contorno también se muestra igual que el relleno. Para rellenar siempre, elige FILL. Para dibujar siempre el contorno, elige OUTLINE.

El parpadeo solo se produce mientras existe el foco y, al volver el foco, comienza desde la fase de visualización. Incluso si el parpadeo se establece en STEADY, el relleno sigue estando activo. Las indicaciones de ocultar desde el terminal y la supresión durante la conversión del IME tienen prioridad sobre cualquier forma. El relleno de caja completa se superpone con un color que permita leer los caracteres, y no se muestran los caracteres eliminados mediante atributos de ocultación o parpadeo de caracteres.

El ancho de la forma de bloque se ajusta al número de columnas que ocupa el carácter en esa posición. Con los caracteres de ancho completo, cubre 2 celdas, y al mover el cursor a la celda posterior, también cubre todo el mismo carácter. Los caracteres compuestos y los emojis compuestos también se tratan como un único conjunto de caracteres que mantiene el terminal. Con los caracteres de ancho medio y las celdas vacías, el ancho es de 1 celda. El contorno y el relleno comparten la misma forma exterior.

## Especificación de forma desde el terminal

El estilo predeterminado hace que la forma, el color y el parpadeo sigan las especificaciones del terminal. Si se utilizan bloques, subrayados y barras mediante DECSCUSR del terminal, establezca shape en TERMINAL.

La representación predeterminada de un bloque es el contorno. Si se establece `block_presentation` en FILL, se rellena la celda y se superpone con un color en el que se puedan leer los caracteres. Este parámetro también se puede usar para BLOCK especificado explícitamente. No se utiliza para OUTLINE, UNDERLINE ni BAR. El valor predeterminado DEFAULT de `presentation` utiliza este método de especificación tradicional. Para los demás valores, `presentation` tiene prioridad sobre `block_presentation` por forma.
El color puede seguir el color del cursor del terminal o puede cambiarse a un RGB fijo.

Con `reset_cursor_style()` se puede restablecer la vista a la configuración predeterminada. No es una operación que restablezca el estado DECSCUSR o OSC 12 del terminal.

## Cambiar el aspecto de la selección

En `boxrig_ui_selection_style`, elija entre el contorno y el relleno, o ambos, y especifique el color de fondo, el color del texto, el color del borde y su opacidad. El valor predeterminado es un contorno azul. Se copia mediante `set_selection_style()` y se puede restablecer al valor predeterminado con `reset_selection_style()`.

El alfa del relleno y el alfa del borde son independientes. También se puede elegir si el color del carácter se mantiene original o se fija a un color. Dado que se trata de cambios en la visualización, se mantienen el rango lógico de las selecciones y el cuerpo del snapshot.

## Combinar con corrección de color y parpadeo

Después de determinar el color del decorado, se aplica la [corrección de color](./color-filters.md). En el FILL del cursor, se dibujan los caracteres utilizando el color corregido y el fondo. El relleno y el borde de la selección también se convierten, respectivamente, en objetos sujetos a corrección.

La activación/desactivación del parpadeo y su intervalo se gestionan en [Ajustes de parpadeo](./blinking.md). Incluso si style requiere parpadeo, si el parpadeo del cursor en la vista está desactivado, la visualización será fija. Los caracteres ocultos mediante concealed o parpadeo de caracteres no se expondrán mediante selección ni relleno del cursor.

## Modificar por vista

Incluso si se comparten el mismo terminal y el mismo modelo, cada vista mantiene su propio style. Por ejemplo, se puede establecer una barra vertical solo en la vista que se está manipulando, y en otra vista se puede utilizar la especificación del terminal. Tras el cambio, realice el renderizado siguiendo una solicitud de fotograma normal.

Las operaciones de cambio de demo se han agrupado en [boxrig_term](./boxrig_term.md). Para todos los elementos de style y las condiciones de los valores, consulte [public header](../../include/boxrig/ui/decoration.h).

[índice de la documentación](./index.md)
