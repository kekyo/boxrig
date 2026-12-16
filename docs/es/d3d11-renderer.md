# Exportar al destino de renderizado Direct3D 11 propiedad de la aplicación

[English](../en/d3d11-renderer.md) · [العربية](../ar/d3d11-renderer.md) · Español · [Français](../fr/d3d11-renderer.md) · [हिन्दी](../hi/d3d11-renderer.md) · [日本語](../ja/d3d11-renderer.md) · [한국어](../ko/d3d11-renderer.md) · [Português](../pt/d3d11-renderer.md) · [Русский](../ru/d3d11-renderer.md) · [简体中文](../zh-CN/d3d11-renderer.md)

Puede renderizar en una textura de Direct3D 11 propiedad de la aplicación los caracteres e imágenes colocados en boxrig UI. Se utiliza cuando se combinan otro renderizado y un terminal, o cuando se genera la imagen del terminal fuera de la pantalla. En [Ejemplo completo](../../examples/win32/d3d11_renderer.c), es posible leer de nuevo los píxeles renderizados y guardarlos en `boxrig-d3d11.ppm`.

El dispositivo y el texture, así como el swapchain y Present para mostrar en la pantalla, son gestionados por la aplicación. El contenido del terminal corre a cargo de boxrig core. La disposición y el renderizado de los caracteres son responsabilidad de boxrig UI y de este renderizador.

## Elección entre componentes

Si deseas colocarlo en la ventana padre y también recibir entrada, utiliza el [componente Direct3D 11](./d3d11-component.md). Con el renderizador por sí solo, la generación de la vista, el diseño, la entrada y la sincronización del modelo se conectan desde el lado de la aplicación.

El SDK se compila con `make install-render-d3d11-amd64 PREFIX=...` o con un objetivo para i686. El nombre de pkg-config es `boxrig-render-d3d11`. El archivo `share/boxrig/examples/win32/d3d11_renderer.c` en la ubicación de instalación es el ejemplo completo.

## Pasar el dispositivo y el destino de renderizado

Rellene `device` y `target` de la configuración y páselos a `boxrig_d3d11_renderer_create()`. Es necesario que device sea compatible con BGRA y que el destino de renderizado sea un recurso del mismo device. Consulte también [las condiciones de surface de Direct2D](https://learn.microsoft.com/en-us/windows/win32/api/d2d1_1/nf-d2d1_1-id2d1devicecontext-createbitmapfromdxgisurface%28idxgisurface_constd2d1_bitmap_properties1_id2d1bitmap1%29).

| Término | Especificación aceptada |
| --- | --- |
| recurso | `texture` o `surface`, uno de los dos |
| configuración | mip único, array único, recuento de muestras 1, recurso normal que puede usarse como destino de renderizado |
| formato de color | `B8G8R8A8_UNORM` o `B8G8R8A8_UNORM_SRGB` |
| alpha | `PREMULTIPLIED` o `IGNORE` |
| dimensiones y DPI | dimensiones de píxeles físicos que coinciden con el recurso, DPI positivo |
| Generación | Generación distinta de cero para device y target respectivamente |

No se puede utilizar directamente como destino de renderizado una resource para la lectura desde la CPU ni una superficie de otro dispositivo. La aplicación realiza la lectura utilizando otra resource.

## Renderizar el fotograma y confirmar

A continuación se muestra la función que dibuja el terminal en una texture configurada y que la aplicación adopta dichos píxeles. Se pasan un renderizador ya creado y una vista de la UI ya posicionada y sincronizada. Se trata de un extracto que no incluye la creación de device y texture, ni la visualización en una ventana.

```c
#include <boxrig/render/d3d11.h>

boxrig_renderer_status render_terminal(boxrig_d3d11_renderer *renderer,
    boxrig_ui_view *view, uint64_t device_generation,
    uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_d3d11_renderer_prepare_frame(
        renderer, view, NULL, device_generation, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Keep this target's pixels as the completed frame. */
    return boxrig_d3d11_renderer_accept_frame(renderer, &token);
}
```

En el momento en que prepare tenga éxito, el área que requiere un nuevo renderizado aún se mantiene. Si no se adoptan los resultados, se llama a abort en lugar de accept. No se aceptan accept dobles ni tokens de generación anterior. Desde el renderizado hasta la finalización, la aplicación debe evitar otros accesos al mismo destino de renderizado.

De forma predeterminada, solo se llama desde el hilo de creación. Incluso con una configuración para múltiples hilos, no se pueden realizar llamadas simultáneas. El renderizador mantiene las referencias a COM, pero se elimina el renderizador antes de liberar la última referencia al dispositivo de la aplicación y al destino de renderizado.

## Manipulación de fuentes e imágenes

Para la selección de fuentes y el posicionamiento de caracteres se utiliza una implementación común de DirectWrite. Tras registrar las fuentes de archivo o de memoria, se puede pasar el ID de recurso a la especificación de fuente. Los archivos permanecen disponibles durante toda la vida útil del renderizador, mientras que en el registro en memoria se copian los datos de entrada.

DPI hace coincidir el destino de renderizado con la configuración de renderizado de caracteres. En superficies con transparencia, en lugar de ClearType, se elige un método realmente disponible, como grayscale. Los caracteres en color que utilizan las capas COLR/CPAL dependen de la disponibilidad y de la política de DirectWrite 2, y pueden comprobarse mediante `color_layers`. Los caracteres en color en formatos SVG o bitmap tampoco se tratan como que poseen la misma capacidad.

Existen límites para el número de imágenes y el número de bytes, así como para el número de celdas. Si una única imagen supera el límite, el fotograma fallará y se dejará una solicitud de re-renderizado. Con `get_statistics()` y `get_diagnostic()` se pueden consultar el consumo, la cantidad de re-renderizados y la capacidad disponible.

## Cambio del destino de renderizado y pérdida del dispositivo

En el cambio de tamaño, se pasan al `set_target()` un nuevo resource y una generación de destino aumentada. Si el cambio normal falla, se mantiene el destino de renderizado anterior. No se puede realizar el cambio mientras haya un frame en procesamiento. Al cambiar el destino de renderizado del mismo renderizador, se mantiene el DPI. Si el DPI cambia, se vuelve a configurar y se genera.

Si la pérdida del diagnóstico es TARGET, se prepara un nuevo destino de renderizado. Si es DEVICE, la aplicación crea de nuevo el device y el renderizador. El renderizador en sí no reinicia el device de la aplicación. Se pueden conservar el HRESULT original y `device_reason` como diagnóstico.

## Ejemplo de ejecución y condiciones

[Ejemplo completo](../../examples/win32/d3d11_renderer.c) lee los píxeles del destino de renderizado y los guarda en `boxrig-d3d11.ppm`. Con `--check` se omite el guardado de archivos y se verifica la recepción de píxeles y fotogramas. Como en este ejemplo se crea el dispositivo uno mismo, se añade `-ld3d11` a la especificación de enlaces del SDK.

La distinción entre el SO y el entorno de validación es la misma que en [Condiciones ambientales de los componentes](./d3d11-component.md#entorno-y-sdk-disponibles). Si no se puede crear la interfaz Direct2D necesaria, la generación devolverá HRESULT y fallará, y la salida será NULL.

[Encabezado público](../../include/boxrig/render/d3d11.h), [Modo de renderizado](./renderers.md), [Índice de la documentación](./index.md)
