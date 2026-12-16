# Configurar el color de fondo, la imagen y la transparencia

[English](../en/background.md) · [العربية](../ar/background.md) · Español · [Français](../fr/background.md) · [हिन्दी](../hi/background.md) · [日本語](../ja/background.md) · [한국어](../ko/background.md) · [Português](../pt/background.md) · [Русский](../ru/background.md) · [简体中文](../zh-CN/background.md)

En boxrig UI, se pueden colocar colores e imágenes detrás del terminal y, en los entornos compatibles, se puede aplicar transparencia al escritorio. Por ejemplo, se puede crear una visualización en la que los caracteres permanezcan opacos y solo el fondo sea semitransparente. También existe una opción para solicitar al sistema operativo el efecto de vidrio esmerilado.

| Lo que se desea mostrar | Configuración a utilizar |
| --- | --- |
| Color sólido detrás del terminal | Color de fondo de la vista |
| Imagen de fondo que no se mueve al desplazarse | Imagen de fondo de la vista |
| Hacer opaca únicamente la parte trasera de las celdas de texto visibles | Modo de fondo de celda de la vista |
| Ventanas o escritorio detrás | Configuración de transparencia del componente y preparación de la ventana padre |
| Escritorio desenfocado | Efecto de fondo del SO compatible |

## Establecer el color de fondo

A continuación se muestra la función que establece un rojo semitransparente en la vista de UI ya creada. Al llamarla con una configuración que transmite el fondo del terminal y continuar con el procesamiento de fotogramas normal, el rojo se superpondrá detrás de los caracteres. Para la creación de la vista, consulta [Guía paso a paso para UI](./step-by-step/step-by-step-ui.md). Para las condiciones de transparencia, consulta [Transparencia del fondo del terminal](#transparencia-del-fondo-del-terminal).

```c
#include <boxrig/ui.h>

boxrig_ui_status set_red_background(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_background_color(
        view, (boxrig_ui_rgba){255, 0, 0, 128});
}
```

Este color se coloca debajo del terminal. Está configurado para que también tenga transparencia sobre el fondo del terminal. Comprueba la diferencia tras el renderizado. Al establecer alpha en 0, puedes hacer que el color sólido añadido no sea visible. Dado que no se trata de un cambio del color del texto ni de la paleta del terminal, se configura por separado de la [corrección de color](./color-filters.md).

## Cómo se superponen los fondos

Se superponen, desde el frente, los caracteres y las imágenes del terminal, el color monocromático añadido, la imagen de fondo, y, por último, la ventana o el escritorio situados detrás. Cada capa se compone con source-over. En las zonas donde el fondo del terminal es opaco, el color o la imagen situados detrás no son visibles.

Los colores se especifican en sRGB de 8 bits sin multiplicar por alfa. La paleta del terminal, los colores sólidos añadidos, la imagen de fondo y los efectos del sistema operativo no sustituyen entre sí sus respectivas configuraciones.

## Pasar la imagen de fondo

Se configuran en `boxrig_ui_background_image` los píxeles RGBA8, el ancho, la altura, el stride, el número de bytes disponibles, la opacidad total y el método de posicionamiento, y se pasan a `set_background_image()`. Al tener éxito, se copian los píxeles, por lo que posteriormente se puede liberar el búfer original. En caso de fallo, se mantiene la imagen anterior.

| fit | resultado |
| --- | --- |
| `COVER` | Llena todo el área manteniendo la relación de aspecto y recorta las partes sobrantes desde el centro |
| `CONTAIN` | Enmarca todo en el centro manteniendo la relación de aspecto y vuelve transparentes los márgenes |
| `STRETCH` | Ajusta el ancho y la altura respectivamente al área de visualización |

El prefijo de la constante es `BOXRIG_UI_BACKGROUND_`. La opacidad total y el alfa de los píxeles se multiplican una sola vez. Al pasar `NULL`, se puede desactivar. La imagen queda fija en la vista y no se mueve ni se elimina al desplazarse el terminal ni al borrar la imagen de Kitty.

El límite superior predeterminado de la cantidad de memoria reservada es de 64 MiB, el valor máximo configurable es de 256 MiB, y cada lado tiene un máximo de 16384 píxeles. También es necesario cumplir con los requisitos de capacidad del renderizador. El decodificado de archivos se realiza en el lado de la aplicación, y la disposición de los tiles, así como la composición por suma y multiplicación, no están disponibles en la API actual.

## Transparencia del fondo del terminal

En la configuración de transparencia de cada componente, se especifica la opacidad del fondo y el rango requerido. El alfa de la superficie de visualización y la transparencia desde el nivel superior hasta el escritorio son capacidades distintas. También se puede elegir si se hace obligatoria o si solo se utiliza cuando está disponible.

No considere que haya habido éxito únicamente con el valor solicitado. Verifique el rango válido y la opacidad mediante `get_transparency()` u otras funciones similares. La preparación de la ventana padre la realiza el propietario del padre. En particular, para la configuración del padre en Win32, consulte la [Guía de Win32](./platforms/win32.md#transparencia-y-condiciones-de-la-ventana-padre).

## Ocultar solo el fondo de la celda especificado

De forma predeterminada, se utiliza la opacidad del fondo del terminal como fondo de todas las celdas de caracteres. Para hacer opaca únicamente el color de fondo especificado mediante una secuencia de escape, configura el siguiente modo en la vista. `view` es una vista de la interfaz de usuario ya creada.

```c
boxrig_ui_status status = boxrig_ui_view_set_cell_background_mode(
    view, BOXRIG_UI_CELL_BACKGROUND_OPAQUE_EXPLICIT);
```

En este modo, el fondo de celda especificado en 16 colores, 256 colores o RGB se renderiza con alpha 255. Para distinguirlo incluso cuando el fondo predeterminado es el mismo que el RGB, también se incluyen las celdas tras eliminar espacios o caracteres. El fondo predeterminado normal, el fondo restablecido mediante SGR 49 o reset, y el fondo predeterminado cuyo color se modificó mediante OSC 11 siguen la configuración de transparencia tradicional.

En la representación invertida, se determina el origen del color tras la inversión según su destino en el fondo. El color de primer plano predeterminado también se vuelve opaco si, tras la inversión, pasa a ser fondo. Si el fondo se sobrescribe mediante una anotación, se utiliza el origen del color especificado. La corrección RGB por sí sola no modifica el origen. La selección, el cursor, el IME y las imágenes mantienen su respectiva opacidad.

El alcance de la configuración es cada vista individual. Al cambiarla durante la ejecución, se vuelve a renderizar las celdas existentes y el historial de desplazamiento, y se aplica la misma regla en alternate screen. Para volver al comportamiento de transparencia original, se configura `BOXRIG_UI_CELL_BACKGROUND_TRANSPARENT`. El modo actual se puede obtener con `boxrig_ui_view_get_cell_background_mode()`. Dado que no se modifican los colores ni los caracteres lógicos del terminal, no es necesario volver a enviar datos al terminal al realizar el cambio.


## Requerir el efecto de vidrio esmerilado del sistema operativo

El propietario de nivel superior crea un proveedor de efectos de fondo por entorno. Si varios terminales utilizan el mismo nivel superior, el host agrupa las áreas. No se trata de una configuración que aplique desenfoque a los caracteres del terminal ni a las propias imágenes de Kitty.

| Requisito | Resultado |
| --- | --- |
| `NONE` | Cancelar la solicitud del host |
| `PREFER` | Solicitar si es compatible. Si no lo es, continuar con la transparencia normal |
| `REQUIRE` | `UNAVAILABLE` si no es compatible. `BUSY` durante la exploración de Wayland. En caso de fallo, mantener la solicitud anterior |

`accepted` de `get_state()` indica que el SO o el protocolo ha aceptado la solicitud. No es una prueba de que los píxeles reales estén desenfocados. En Wayland, tras el ajuste también se requiere el surface commit del propietario.

## Comportamiento en caso de no ser compatible y condiciones de distribución

| Entorno | Condiciones de conexión |
| --- | --- |
| Win32 | [system backdrop](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type) a partir de la compilación 22621 de Windows 11 |
| X11 | Que el compositor esté en funcionamiento y exponga la capacidad de desenfoque al estilo KDE en la ventana raíz. Se utiliza la misma propiedad `_KDE_NET_WM_BLUR_BEHIND_REGION` que en la [implementación de KDE](https://github.com/KDE/kwindowsystem/blob/master/src/platforms/xcb/kwindoweffects.cpp) |
| Wayland | Capacidad de desenfoque de [ext-background-effect-v1](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/1.50/staging/ext-background-effect/ext-background-effect-v1.xml) |
| GTK 3 | Conexión desde cualquier adapter a un provider de X11 o Wayland |
| GTK 4/Wayland | Las rutas válidas requieren la [API de solicitud de commit](https://docs.gtk.org/gdk4-wayland/method.WaylandSurface.force_next_commit.html) a partir de 4.18 |
| GTK 4/X11 | Actualmente no está disponible. No se adopta la conexión estándar debido a la [desrecomendación de la API de obtención de XID](https://docs.gtk.org/gdk4-x11/method.X11Surface.get_xid.html) |

Los objetivos de cualquier SDK son `install-background-wayland`, `install-background-gtk3` y `install-background-gtk4`. No se exige esta dependencia para los widgets habituales de GTK. La configuración hace que el adapter compilado con GTK 4.14 a 4.16 informe que no es utilizable.

En X11 nativo, las regiones se expresan en píxeles del dispositivo. Wayland y el adaptador de GTK usan coordenadas lógicas. Si se indican 0 regiones, X11 nativo aplica el efecto a toda la superficie, mientras que GTK y Wayland interpretan la región como vacía. Usa el proveedor en el hilo de la interfaz y libéralo antes de liberar los recursos nativos que toma prestados.

[API de fondo](../../include/boxrig/ui/view.h), [estado de los efectos de fondo](../../include/boxrig/ui/background_effect.h), [configuración de la demostración](./boxrig_term.md), [índice de la documentación](./index.md)
