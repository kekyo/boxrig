# Integrar en aplicaciones Win32

[English](../../en/platforms/win32.md) · [العربية](../../ar/platforms/win32.md) · Español · [Français](../../fr/platforms/win32.md) · [हिन्दी](../../hi/platforms/win32.md) · [日本語](../../ja/platforms/win32.md) · [한국어](../../ko/platforms/win32.md) · [Português](../../pt/platforms/win32.md) · [Русский](../../ru/platforms/win32.md) · [简体中文](../../zh-CN/platforms/win32.md)

Al utilizar el componente Win32 de boxrig UI, se puede colocar una ventana hija del terminal dentro de un `HWND` existente. Se pueden mostrar caracteres e imágenes interpretados por boxrig core, y se puede interactuar mediante teclado, ratón e IME. Se pueden emplear operaciones comunes de entrada, posicionamiento y manejo de fotogramas en renderizado estándar, OpenGL y Direct3D 11.

La aplicación debe proporcionar la ventana padre y el bucle de mensajes. Al ejecutar un shell, se conecta un PTY, pero también se puede utilizar con una cadena fija o con un canal de comunicación propio.

## SDK y arquitectura objetivo

El SDK genera amd64 e i686 por separado. La versión estándar utiliza `make install-win32-amd64 PREFIX=...`, mientras que la versión de 32 bits utiliza un objetivo con `i686` al final. Asegúrate de que las arquitecturas de la aplicación a la que enlazas y del SDK coincidan.

Los requisitos del sistema operativo difieren para core, UI y PTY. Que la UI funcione no implica que se pueda utilizar el ConPTY incluido con el sistema operativo. Para la generación y el enlace del SDK, consulte la [Guía de compilación](../building.md). Para la conexión de la consola simulada, consulte [Sesión](../sessions.md).

## Colocar en la ventana padre

A continuación se muestra un ejemplo de función que crea una ventana hija de terminal dentro de una ventana padre existente. Se pasan la ventana padre creada en el mismo hilo de interfaz de usuario y el modelo de interfaz de usuario que hace referencia al terminal. Dado que se trata de un extracto de la parte de generación, conecte la disposición y el procesamiento de los marcos de mensaje siguiendo las explicaciones posteriores.

```c
#include <boxrig/win32.h>

boxrig_ui_status create_terminal_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    return boxrig_win32_terminal_component_create_child(
        instance, parent, model, &config, component_out);
}
```

Tras la generación, se asigna un área y se activa la vista. El componente posee la ventana hija y la vista, mientras que el padre y el modelo las obtienen en préstamo. En `create_on_target()`, que conecta con un destino de renderizado propiedad de la aplicación, la transferencia de mensajes y la vida útil del destino de renderizado también son responsabilidad de la aplicación.

## Procesamiento de mensajes y renderizado

Se llama a `pretranslate_message()` desde el bucle de mensajes y se comprueba si ya ha sido procesado. Si el resultado de la entrada reenviada directamente por la aplicación es `BLOCKED`, se mantiene dicha entrada y se vuelve a intentar tras recuperar el espacio. También se registra la generación de la entrada en el momento del mantenimiento. Si la generación devuelta por `get_input_state()` cambia, se descarta la entrada antigua. Los mensajes de las ventanas padre o hermanas deben ser procesados por la aplicación como de costumbre.

Se procesan la sesión, la sincronización del modelo y el `frame()` de los componentes en orden. Si no hay `additional_dispatch`, se espera de forma agrupada el mensaje nativo, la actividad de PTY y la finalización del renderizado necesaria.

Dependiendo del modo de renderizado, `activity_handle()` devuelve un handle. Solo se llama a `dispatch_activity()` cuando, en modo de espera, se recibe una notificación de dicho handle. No está destinado a usarse para continuar el renderizado llamando a esta función sin esperar la notificación. Para la conexión completa, consulta [Ejemplo de componente](../../../examples/win32/component.c).

## Prohibir temporalmente la entrada

Se puede deshabilitar la entrada con `boxrig_win32_terminal_component_set_input_enabled(component, false)`. Esto detiene las teclas no enviadas al terminal, la confirmación del IME y el pegado desde el portapapeles. Los routers de entrada de selección, copia, desplazamiento por el historial de desplazamiento, renderizado y de la aplicación seguirán estando disponibles.

`get_input_state()` devuelve el estado de la entrada (`ENABLED`, `STOPPING` o `DISABLED`) y su número de generación. Si el marcador final de un pegado en curso no cabe en el búfer de envío, la solicitud de desactivación devuelve `BUSY` y la entrada pasa a `STOPPING`. Vuelve a intentarlo con `frame()` y reactiva la entrada con `true` cuando el estado sea `DISABLED`. Si realizas la solicitud desde la función de retorno de entrada, también recibirás `BUSY`, pero el estado se mantendrá.
Los bytes introducidos en el core antes de la prohibición se conservan y también responden a las consultas del terminal. La finalización de la descarga al destino debe ser verificada por la aplicación.

Las teclas que atraviesan un estado de bloqueo y una reanudación no se envían al terminal hasta que se suelta. El antiguo `WM_CHAR` se descarta hasta el nuevo pulsado tras la reanudación, y la confirmación del IME no se acepta hasta el inicio de una nueva conversión o reconvención. A los mensajes nativos retenidos por la aplicación y a las devoluciones de llamada de composición invocadas directamente también se les debe aplicar la generación de entrada en el momento de la retención. Durante el bloqueo, el contexto IMM se retira temporalmente de la ventana, y se vuelve a aplicar al reanudar y liberar.
Durante este intervalo, la aplicación debe mantener vivo el contexto de origen del préstamo y no modificar el asociado. Esta condición de préstamo cumple con el [contrato de vida útil de ImmAssociateContext](https://learn.microsoft.com/en-us/windows/win32/api/imm/nf-imm-immassociatecontext).

## Mover a otra ventana padre

Con `boxrig_win32_terminal_component_reparent(component, parent)`, se pueden trasladar las ventanas hijas que posee a otro contenedor padre. Se utiliza la misma API para el renderizado estándar, OpenGL y Direct3D 11. Se conservan el HWND hijo, la vista, la selección, la configuración de visualización y la sesión de comunicación con el terminal.

Cree el padre en el mismo hilo de proceso y de interfaz de usuario, y establezca el mismo nivel de conciencia de DPI que el hijo. `create_on_target()`, que se utiliza en uno mismo, en descendientes o en objetos tomados en préstamo, no está incluido. Para las restricciones del sistema operativo sobre el cambio de padre y la conciencia de DPI, consulte la [especificación de SetParent](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setparent).

Durante la pulsación de teclas o del ratón, mientras se captura entrada, durante la entrada pendiente del IME, al pegar, durante los callbacks de renderizado y entrada, etc., se devuelve `BUSY`. Una vez finalizada dicha operación, vuelve a intentarlo en el bucle de eventos. La entrada retenida por la aplicación se descarta cuando cambia la generación de `get_input_state()`.

Si es `OK`, el intercambio del padre se ha completado y se puede desechar el padre antiguo. En caso de fallo, se conserva el padre antiguo. Mantenga el nuevo padre hasta el siguiente traslado o hasta que se deseche el componente. Dado que la disposición y el número de filas y columnas no cambian, pase el área de destino a `allocate()`. El foco se especifica por separado con `request_focus()`. Si el DPI del destino cambia, también será necesario actualizar el tamaño de la fuente en la sección siguiente.

El [ejemplo de traslado bidireccional](../../../examples/win32/transfer.c) mueve la misma sesión ConPTY entre dos ventanas con F6. Se puede generar con `make build/win32/amd64/examples/win32_transfer.exe`. Para la versión de 32 bits, sustituya `amd64` por `i686` en la ruta.

## DPI y redimensionamiento

Pasa el área de cliente real a `allocate()` y refleja el número de filas y columnas determinado en el terminal y en el PTY. Dado que las dimensiones de la celda también cambian con los cambios de DPI o de fuente, no sigas calculando el número de columnas a partir de las dimensiones antiguas. Cuando cambie el DPI de salida, actualiza `dpi_x` y `dpi_y` de la configuración obtenida con `get_font_rendering_policy()` y pásalos a `set_font_rendering_policy()`.
A continuación, pase el nuevo área a `allocate()` y complete la solicitud de layout como de costumbre. La propia API de reubicación no obtiene el DPI y mantiene la configuración de fuente. Solo hay un factor que determina el número de filas y columnas para el modelo.

Si el padre se mueve por la pantalla, esto también se refleja en la posición de la ventana candidata. `resynchronize_ime_placement()` es una API que notifica nuevamente la posición del IME tras el movimiento. Esta en sí no realiza renderizado ni sincronización del modelo.

## Seleccionar el modo de renderizado

| Uso | API y guía |
| --- | --- |
| Visualización estándar de Win32 | `create_child()` de esta página |
| Ventana hija de OpenGL | [Componente de OpenGL](../../../include/boxrig/win32/opengl_component.h) y [modo de renderizado](../renderers.md) |
| Ventana hija de Direct3D 11 | [Componente de Direct3D 11](../d3d11-component.md) |
| Destino de renderizado de Direct3D propiedad de la aplicación | [Renderizador de Direct3D 11](../d3d11-renderer.md) |

Incluso al cambiar de modo, se pueden conservar el terminal y el modelo. Después de liberar la autoridad para determinar el layout y los recursos de renderizado que posee el componente antiguo, se conecta el nuevo componente.

## Transparencia y condiciones de la ventana padre

La configuración para aplicar alpha al fondo del terminal y la configuración para hacer que el nivel superior sea transparente hacia el escritorio son distintas. Se requiere una configuración de la ventana padre adecuada al modo de renderizado, y los componentes no modifican el estilo del padre.

Un ejemplo de renderizado estándar se encuentra en [host_opacity.c](../../../examples/win32/host_opacity.c) y un ejemplo de Direct3D 11 en [guía dedicada](../d3d11-component.md#transparencia-y-cambio-de-tamaño). No considere que haya tenido éxito únicamente con los valores configurados. Obtenga el estado real de transparencia.

## Verificación de la liberación y del destino de distribución

En el hilo de la UI creado, se detiene el registro en espera y la entrada, y a continuación se descarta el componente. Después de eso, se liberan los recursos del modelo, el terminal y el padre. Si existe una sesión de comunicación, también se debe detener antes que el terminal y el PTY.

En el destino de distribución, se verifica por separado la disponibilidad de la API de renderizado, la GPU y ConPTY. Los ejemplos de instalación y los detalles de la API pública se pueden consultar a partir de [Encabezados Win32](../../../include/boxrig/win32.h) y [Compilación del SDK](../building.md).

[índice de la documentación](../index.md)
