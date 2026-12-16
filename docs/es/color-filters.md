# Corregir el color para cada vista

[English](../en/color-filters.md) · [العربية](../ar/color-filters.md) · Español · [Français](../fr/color-filters.md) · [हिन्दी](../hi/color-filters.md) · [日本語](../ja/color-filters.md) · [한국어](../ko/color-filters.md) · [Português](../pt/color-filters.md) · [Русский](../ru/color-filters.md) · [简体中文](../zh-CN/color-filters.md)

Al utilizar la corrección de color de boxrig UI, se puede mostrar el mismo terminal simultáneamente en colores normales y con alto contraste. Es una función que permite cambiar el color de renderizado para cada vista sin modificar los caracteres ni los colores que mantiene boxrig core.

## Qué se puede hacer con la corrección de color

Puede cambiar el color según el objeto a renderizar, como celdas, fondo, cursor, marcos de selección o búsqueda, hover de enlaces, IME, etc. Los caracteres, los atributos y el texto principal que se copia no cambian. El alfa del fondo, las imágenes de Kitty y los píxeles de los propios caracteres de color no son objeto de esta corrección.

## Registrar la función de corrección

A continuación se muestra un ejemplo de cómo cambiar el color del texto de la celda y del IME a blanco. `white_text()` es el callback que selecciona el color, y `use_white_text()` es la función que lo registra en una vista de UI ya creada. Tras el registro, continúe con el procesamiento de fotogramas normal en la aplicación.

```c
#include <boxrig/ui.h>

static boxrig_ui_color_filter_result white_text(
    const boxrig_ui_color_filter_input *input, void *context)
{
    (void)context;
    /* Keep the original colors for targets that are not changed below. */
    boxrig_ui_color_filter_result colors =
        boxrig_ui_color_filter_result_default(input);

    if (input->target == BOXRIG_UI_COLOR_CELL ||
        input->target == BOXRIG_UI_COLOR_IME)
        colors.foreground = (boxrig_rgb){255, 255, 255};
    return colors;
}

boxrig_ui_status use_white_text(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_color_filter(view, white_text, NULL);
}
```

Al continuar con el procesamiento de fotogramas normal, el color de primer plano del elemento objetivo se vuelve blanco. Primero, en la función default se recibe el color original y se sobrescribe únicamente el elemento que se desea modificar. Los caracteres con atributo de ocultación no se mostrarán mediante corrección.

## Color del texto, del fondo y del cursor

La entrada incluye el color original resuelto, el origen del color, los atributos, y los estados de selección y foco. RGB es sRGB sin multiplicar por alfa. A la `background_opacity` de la celda se le pasa un valor al que se ha aplicado el [modo de fondo de celda](./background.md#ocultar-solo-el-fondo-de-la-celda-especificado) de la vista. Con la función de corrección no se pueden modificar el alfa ni el origen del color. Dado que ya se han aplicado inversiones, etc., no vuelvas a aplicar la misma inversión en el lado de corrección.

Cuando se desea atenuar únicamente un rango específico de caracteres, se pueden especificar `COLOR_TAG` y `color_tag` de la anotación de texto. Dado que el mismo valor se pasa a `annotation_color_tag` de la entrada de corrección de la celda, es posible realizar el ajuste manteniendo el color de primer plano original y la inversión. La etiqueta también se incluye en la entrada de la caché de colores, y para objetos de renderizado distintos de la celda vale 0. Para añadir únicamente subrayado y conservar líneas dobles especificadas por el terminal, se utilizan conjuntamente `UNDERLINE_STYLE` y `UNDERLINE_FALLBACK`. El subrayado de la anotación se aplica únicamente a los caracteres que no tienen subrayado original. En un renderizador personalizado, se puede obtener el mismo resultado con `boxrig_ui_annotation_underline_style()`.

Si la configuración es que el subrayado siga el color de primer plano, se resolverá de acuerdo con el color de primer plano devuelto. En la corrección del cursor o del marco, también se puede consultar el color de la celda subyacente ya corregido. La fase del parpadeo no se pasa a la función de corrección. Si solo varía la fase, se reutiliza el color ya corregido.

## Actualización y liberación de la configuración

Si la entrada y la configuración son las mismas, asegúrate de que la función devuelva el mismo resultado. No se garantiza el número ni el orden de las llamadas. No es adecuada para usos que modifiquen el resultado en función de estados externos no notificados o de la hora actual.

El contexto es propiedad de la aplicación. Si se modifica su contenido, solicite un nuevo cálculo mediante `boxrig_ui_view_invalidate_colors()`. Para anularlo, utilice `set_color_filter(view, NULL, NULL)`. Mantenga el contexto hasta que se complete la anulación o la eliminación de la vista. No actualice, realice el renderizado ni elimine la misma vista o modelo durante el callback.

## Uso y limitaciones con renderizado propio

En el renderizador propio, se resuelve el color de visualización original mediante `boxrig_ui_color_resolve_cell()`, se sincronizan los estados como la selección, y luego se pasa a `boxrig_ui_view_resolve_colors()`. El resultado se mantiene junto con el proceso de renderizado correspondiente, y no se vuelve a introducir en la siguiente entrada de corrección.

En el [ejemplo ejecutable](../../examples/ui/color_filter.c), se selecciona blanco o negro según la luminosidad del fondo, y se puede comprobar la actualización y la cancelación de la configuración. También se verifica que el color guardado en la celda de core no cambie. En caso de que la cantidad mantenida supere el límite de configuración, o de una nueva entrada durante la corrección, considéralo como un fallo.

[API de corrección de color](../../include/boxrig/ui/color.h), [API de vista](../../include/boxrig/ui/view.h), [índice de la documentación](./index.md)
