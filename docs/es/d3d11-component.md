# Usar ventanas hijas de Direct3D 11

[English](../en/d3d11-component.md) · [العربية](../ar/d3d11-component.md) · Español · [Français](../fr/d3d11-component.md) · [हिन्दी](../hi/d3d11-component.md) · [日本語](../ja/d3d11-component.md) · [한국어](../ko/d3d11-component.md) · [Português](../pt/d3d11-component.md) · [Русский](../ru/d3d11-component.md) · [简体中文](../zh-CN/d3d11-component.md)

Al utilizar el componente Direct3D 11 de boxrig UI, se puede colocar un terminal dibujado por GPU dentro de una ventana Win32 existente. Las API de terminal, modelo, entrada y posicionamiento son comunes con los componentes Win32 estándar. La aplicación proporciona la ventana contenedora, y el componente gestiona la espera a que se completen el dispositivo, la swapchain y la presentación.

En el [ejemplo de ejecución](#ejemplo-de-ejecución), puede probar la visualización de cadenas fijas, la transparencia y el cambio de modo de renderizado. Si va a dibujar sobre una texture que ya posee la aplicación, utilice el [renderizador Direct3D 11](./d3d11-renderer.md).

## Entorno y SDK disponibles

Se requieren Direct3D 11 y Direct2D 1.1. Los requisitos para ofrecer la API incluyen Platform Update de Windows 7 SP1 o Windows 8 en adelante, pero también es un requisito poder generar las interfaces y el destino de renderizado que se necesitan en la práctica. Para la composición con transparencia se requiere una funcionalidad adicional. Consulte [la descripción de Platform Update de Microsoft](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7).
Para consultar los métodos de verificación de la visualización y la transparencia que dependen del SO y de la GPU, consulta los [pasos de prueba en dispositivo físico](./development/testing.md#preparar-un-equipo-físico-con-windows).


En la raíz del repositorio, se crea un SDK distinto para cada arquitectura.

```sh
make install-win32-d3d11-amd64 PREFIX="$PWD/build/sdk-d3d11-amd64"
export PKG_CONFIG_LIBDIR="$PWD/build/sdk-d3d11-amd64/lib/pkgconfig"
x86_64-w64-mingw32-gcc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  build/sdk-d3d11-amd64/share/boxrig/examples/win32/d3d11_component.c \
  $(pkg-config --cflags --libs --static boxrig-win32-d3d11) \
  -o build/d3d11_component.exe
```

En i686, cambie el objetivo, el prefijo y el compilador a los correspondientes para i686. Este módulo es una biblioteca estática. No es necesario colocar la DLL de boxrig.

## Colocar en la ventana padre

A continuación se muestra la función que crea una ventana hija de un terminal que se renderiza en GPU. Se trata de un extracto de la parte de generación que se llama después de haber preparado COM, la ventana padre, el terminal y el modelo de UI. Al conectar la disposición y el procesamiento de fotogramas, se pueden mostrar los caracteres pasados al core. El motivo detallado del fallo de generación se devuelve en `native_result`.

```c
#include <boxrig/win32/d3d11_component.h>

boxrig_ui_status create_d3d11_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, HRESULT *native_result,
    boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    boxrig_win32_d3d11_config graphics = boxrig_win32_d3d11_config_default();
    graphics.creation_result = native_result;
    return boxrig_win32_d3d11_terminal_component_create_child(
        instance, parent, model, &config, &graphics, component_out);
}
```

Por defecto, solicita un dispositivo de hardware. Incluso si falla, no elige automáticamente de nuevo WARP ni el renderizado estándar. El puntero de salida generado solo se utiliza durante la generación y no se mantiene en el componente. El éxito o el fracaso global se determina mediante `boxrig_ui_status`.

## Avanzar con el renderizado y la espera

Tras sincronizar el modelo, se llama a la función normal `boxrig_win32_terminal_component_frame()`. Cuando `additional_dispatch` sea falso, se espera combinando el mensaje nativo y `activity_handle()`. Una vez que se recibe efectivamente la notificación de dicho handle, se llama a `dispatch_activity()` para avanzar al siguiente frame.

No continúe ejecutando el bucle únicamente porque `frame_pending` sea verdadero. La generación, la entrada, el renderizado y la eliminación se realizan en el hilo de creación. Puede comprobar la conexión con el estado de espera en [run_component](../../examples/win32/d3d11_component.c) del ejemplo completo.

## Transparencia y cambio de tamaño

Se distingue entre el alfa del fondo y la transparencia de nivel superior. Solo con el alfa de la superficie de visualización que proporciona un componente no necesariamente se logrará que se vea a través del escritorio. La aplicación que gestiona al contenedor prepara las condiciones de composición.

El ejemplo adjunto de `--transparent` es una configuración que utiliza `WS_EX_NOREDIRECTIONBITMAP` en un contenedor no layered. Para conocer el significado de los estilos del contenedor, consulta [Estilos de ventana extendidos de Windows](https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles). Con `--fallback`, se descartan el componente y la ventana contenedora, y se crea de nuevo un contenedor para el renderizado estándar. Es una configuración en la que el estilo del contenedor para la transparencia no se hereda tal cual al renderizado opaco.

Para la configuración que alterna entre transparencia de fondo y semitransparencia total manteniendo el padre normal, consulte el [control de transparencia](../../examples/boxrig_term/win32/opacity.c) del terminal adjunto. El renderizado del fondo y la aplicación de atributos del padre son realizados por el propietario del padre.

El cambio de tamaño se pasa a la función común `allocate()`. Incluso mientras se prepara el nuevo destino de renderizado, se mantiene la representación acabada justo antes. Una vez determinadas las dimensiones nativas y el número de filas y columnas del terminal, devuelva los procesos de finalización correspondientes.

## Investigar el fallo y restaurar

`get_diagnostics()` conserva HRESULT, el fallo de composición, las generaciones del dispositivo y del destino de renderizado, el alfa real y el número de fotogramas aceptados. Si solo DirectComposition no está disponible, puede que sea posible utilizar el renderizado opaco. Si no se puede satisfacer el requisito obligatorio de transparencia, se produce un fallo.

La pérdida del dispositivo gestionado hace que el componente reconfigure los recursos. Si no es posible recuperarlo, la aplicación elimina el componente y los padres necesarios, y genera otro método con el mismo terminal y modelo. El proceso de selección del cambio se coloca explícitamente en el lado de la aplicación.

## Ejemplo de ejecución

Al ejecutar `d3d11_component.exe` en Windows, se muestra un terminal con cadena fija. `--check` completa el primer fotograma y finaliza. `--transparent --fallback` realiza una reconstrucción desde la visualización con transparencia hacia el renderizado estándar, y `--warp` verifica el funcionamiento con el WARP especificado.

[Código fuente completo](../../examples/win32/d3d11_component.c), [Integración en Win32](./platforms/win32.md), [índice de la documentación](./index.md)
