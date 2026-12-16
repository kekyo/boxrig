# Seleccionar el modo de renderizado

[English](../en/renderers.md) · [العربية](../ar/renderers.md) · Español · [Français](../fr/renderers.md) · [हिन्दी](../hi/renderers.md) · [日本語](../ja/renderers.md) · [한국어](../ko/renderers.md) · [Português](../pt/renderers.md) · [Русский](../ru/renderers.md) · [简体中文](../zh-CN/renderers.md)

boxrig UI se puede utilizar tanto en la configuración que muestra el terminal dentro de una ventana existente como en la configuración que dibuja el terminal en el destino de renderizado GPU de la aplicación. Para el posicionamiento en la ventana se elige un componente específico del entorno. Para la salida a FBO o texture de la aplicación, se elige un renderizador. boxrig core, que conserva los caracteres y atributos del terminal, es común en ambas configuraciones.

Si vas a implementar todo el renderizado por tu cuenta, también existe una forma de obtener celdas desde core. Consulta el [README](../../README_es.md#interpretar-la-salida-del-terminal-sin-pantalla) para el ejemplo mínimo y el [step-by-step para core](./step-by-step/step-by-step-core.md) para los pasos de implementación.

## Componentes estándar y API de renderizado

Al utilizar componentes, puede gestionar de forma conjunta la entrada, el posicionamiento, las fuentes, el destino de renderizado y la finalización de la visualización. Primero, seleccione el entorno entre [X11](./platforms/x11.md), [GTK](./platforms/gtk.md), [Wayland](./platforms/wayland.md) y [Win32](./platforms/win32.md).

Si se utiliza únicamente el renderizador, la aplicación gestiona la generación y asignación de la vista, la recepción de fotogramas, la visualización nativa y el ciclo de vida de los recursos. La sincronización entre los datos recibidos y el modelo es común en ambos casos.

## Seleccionar el modo de renderizado

| Modo | Uso principal | Qué proporciona la aplicación |
| --- | --- | --- |
| Pango/Cairo | Componente estándar de Linux | Ventana padre, contenedor GTK, superficie padre, etc. |
| DirectWrite/GDI | Componente estándar de Win32 | Ventana padre |
| Componente OpenGL | Renderizado GPU en X11, Wayland, Win32 | Padre correspondiente y bucle de eventos |
| Configuración OpenGL de GTK | Renderizado GPU dentro de widgets GTK | Disposición de GTK y conexión de fotogramas |
| Renderizador OpenGL | Renderizado en el FBO de la aplicación, etc. | contexto, resolución de funciones, destino de renderizado y su generación |
| Componente Direct3D 11 | Visualización en GPU de Win32 y transparencia | ventana padre que cumpla las condiciones |
| Renderizador Direct3D 11 | Renderizado en la textura de la aplicación | dispositivo y destino de renderizado |

En cualquier método, los caracteres y atributos del terminal se mantienen en el core. La selección del método de renderizado no constituye una operación que modifique el protocolo del terminal. Incluso en una configuración en la que no se enlace ninguna biblioteca de renderizado, se pueden utilizar los componentes estándar.

## Método de renderizado de caracteres de bloque

En el renderizador estándar, los caracteres de bloque relleno como `█` o `▀` son rectángulos ajustados al tamaño de la celda. Se alinean los bordes de los bloques adyacentes para evitar espacios causados por los bordes de los caracteres de la fuente y franjas de color. Dado que este ajuste se mantiene para cada vista, es posible mostrar el mismo modelo con distintos métodos.

Si vas a utilizar el glifo de la fuente, modifica la configuración de creación de la vista.

```c
boxrig_ui_view_config config = boxrig_ui_view_config_default();
config.block_glyph_mode = BOXRIG_UI_BLOCK_GLYPH_FONT;
```

En la `view` ya creada, se puede cambiar al renderizado de rectángulos mediante la siguiente API. Cuando se modifica la configuración, se solicita un nuevo renderizado incluso si no hay entrada adicional desde el terminal.

```c
boxrig_ui_status status = boxrig_ui_view_set_block_glyph_mode(
    view, BOXRIG_UI_BLOCK_GLYPH_RECTANGLES);
```

Si `status` es `BOXRIG_UI_OK`, la configuración ha tenido éxito. La configuración actual se puede obtener con `boxrig_ui_view_get_block_glyph_mode(view)`. El valor predeterminado es `BOXRIG_UI_BLOCK_GLYPH_RECTANGLES`.

El objeto de renderizado rectangular está formado por 29 caracteres de [Unicode Block Elements](https://www.unicode.org/charts/PDF/U2580.pdf), de U+2580 a U+2590 y de U+2594 a U+259F. Para `░`, `▒`, `▓` sombreados, bloques que incluyen caracteres combinados, caracteres con líneas y caracteres durante la entrada por IME se utiliza una fuente. Incluso al cambiar el método de renderizado, los caracteres conservados en el terminal, el ancho de los caracteres y el contenido que se copia no cambian. Un bloque de ancho de 2 columnas se convierte en un rectángulo de 2 columnas, y el color, la selección, el cursor y el parpadeo siguen la misma configuración que para los caracteres normales.
Para obtener más detalles sobre la API, consulte [view.h](../../include/boxrig/ui/view.h).

## Preparar el destino de renderizado de OpenGL

[La API pública de OpenGL](../../include/boxrig/render/opengl.h) está dirigida a OpenGL 3.3 core o OpenGL ES 3.0. La aplicación proporciona el contexto current, el callback de resolución de funciones y la información de identificación del contexto y del hilo. La biblioteca no crea contextos ni cambia arbitrariamente a current.

Para el destino de renderizado se pueden utilizar RGBA8, sRGB8 alpha8 y RGB8 opaco. Se debe especificar la interpretación del alfa, el tamaño de los píxeles físicos y las generaciones que aumentan de forma monótona. Dado que RGB8 no tiene canal alfa, especifique `BOXRIG_GL_ALPHA_OPAQUE`. RGB8 se puede utilizar en búferes de fotogramas cuyo nombre no sea 0, ya que permite verificar la ausencia de alfa. El contrato actual del destino de renderizado no acepta múltiples muestras.
Las condiciones detalladas se encuentran en [runtime.h](../../include/boxrig/render/runtime.h).

Primero, al usar el [ejemplo de FBO ejecutable](../../examples/opengl_renderer/main.c), puedes seguir todo el proceso, desde la generación del contexto hasta la comprobación de los píxeles. El SDK es `make install-render-ogl PREFIX=...`, y el nombre de pkg-config es `boxrig-render-ogl`.

## Finalización del renderizado y volver a renderizar

A continuación se muestra la función que renderiza el terminal en el FBO de la aplicación y recibe el resultado de dicho renderizado. Se llama a esta función después de haber preparado el renderizador y su ciclo de vida correspondiente, así como la vista de la UI ya posicionada y sincronizada. Este es un extracto que no incluye la visualización en la ventana, y se considera completado en el momento en que se utilizan los píxeles del FBO.

```c
#include <boxrig/ui/renderer_lifecycle.h>

boxrig_renderer_status draw_frame(boxrig_renderer_lifecycle *lifecycle,
    boxrig_ui_view *view, uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_renderer_lifecycle_prepare_frame(
        lifecycle, view, NULL, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Accept the off-screen result without presenting a window. */
    return boxrig_renderer_lifecycle_accept_frame(lifecycle, &token);
}
```

En las aplicaciones que se muestran en una ventana, tras prepare se determina si el proceso de visualización ha tenido éxito o no. En caso de éxito, se llama a accept, y si se cancela, se llama a abort. Hasta que se llame a accept, se mantiene el área que requiere un nuevo renderizado. Desde prepare hasta accept o abort, mantén la vista y los recursos de renderizado.

El renderizador por sí solo no realiza el intercambio, la lectura de píxeles ni la espera bloqueante hasta la finalización. En una configuración en la que la visualización y la espera se delegan a un componente, se sigue la actividad de dicho componente y el contrato de eventos.

## Regeneración del destino de renderizado

Si el tamaño cambia, se debe preparar un nuevo destino de renderizado y pasarlo junto con la nueva generación. No se deben aceptar los fotogramas de la generación antigua en el nuevo destino de renderizado. El estado en caso de que el cambio falle se verifica mediante el valor de retorno y el diagnóstico.

Si el propio contexto se pierde, no se continúa con el renderizado utilizando la información de identificación antigua, sino que se reconfiguran los recursos y el ciclo de vida. Dado que el modelo y el terminal pueden mantenerse por separado del destino de renderizado, es posible reconstruir la parte de visualización sin perder el contenido de la comunicación.

## Guía sobre Direct3D 11 e implementaciones propias

El [componente Direct3D 11](./d3d11-component.md) se encarga de la visualización en ventana, mientras que el [renderizador Direct3D 11](./d3d11-renderer.md) se ocupa de la salida al destino de renderizado propiedad de la aplicación.

Si implementas tu propio método de renderizado, consulta los contratos públicos de [vista](../../include/boxrig/ui/view.h) y [lifecycle](../../include/boxrig/ui/renderer_lifecycle.h). No solo debes leer el estado del terminal, sino que también necesitas manejar el área de redibujado, la disposición de los caracteres, el superposición de selección e IME, y la aceptación de fotogramas.

[índice de la documentación](./index.md)
