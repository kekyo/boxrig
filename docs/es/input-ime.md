# Conectar la entrada con el IME

[English](../en/input-ime.md) · [العربية](../ar/input-ime.md) · Español · [Français](../fr/input-ime.md) · [हिन्दी](../hi/input-ime.md) · [日本語](../ja/input-ime.md) · [한국어](../ko/input-ime.md) · [Português](../pt/input-ime.md) · [Русский](../ru/input-ime.md) · [简体中文](../zh-CN/input-ime.md)

Al utilizar los componentes estándar de boxrig UI, se puede operar el terminal con teclas y el ratón, y mostrar el texto de preedición y las sugerencias del IME. Los componentes se encargan de recibir la entrada desde el SO, y boxrig core convierte la entrada en una secuencia de bytes adecuada al modo del terminal. La aplicación transmite dicha secuencia de bytes al interlocutor de comunicación, por ejemplo, en una sesión.

Si se crea un camino de entrada personalizado, se conecta distinguiendo la entrada de teclado normal, la cadena confirmada y el pegado. Tras explicar la entrada de terminal normal, se explica la conexión a un documento editable en el que la aplicación posee el cuerpo del texto.

## Recibir teclas, ratón y pegado

Si gestionas la entrada directamente, pasa los eventos de teclado a core como `boxrig_key_event` y los del ratón como `boxrig_mouse_event`. La función siguiente añade el texto confirmado `日本語` a la cola de envío de un terminal ya creado. Úsala para tu propia gestión de la entrada. No la llames de nuevo para entradas ya procesadas por el componente estándar.

```c
#include <boxrig/terminal.h>

boxrig_status commit_text(boxrig_terminal *terminal)
{
    const char text[] = "日本語";
    return boxrig_terminal_send_text(terminal, text, sizeof(text) - 1);
}
```

Si tiene éxito, se añadirá a la cola de envío. No se escribe `日本語` directamente en la pantalla. Lo que recibe el destino de la comunicación y responde se refleja en la pantalla. En el caso de `WOULD_BLOCK`, después de continuar con el envío, vuelve a intentar la misma entrada de confirmación una sola vez.

El pegado utiliza las etapas BEGIN, CHUNK y END. Cada chunk debe contener caracteres UTF-8 completos. La copia y el pegado nativos, así como la configuración de saltos de línea para el envío y la recepción, se han recopilado en [Configuración de envío y recepción](./terminal-io.md).

## Mostrar texto de preedición y candidatos

El texto de preedición se superpone a la visualización como composición. Esto se debe a que, al escribir en la celda del terminal, ya no se puede distinguir de la salida procedente del destino de comunicación. Los componentes estándar ajustan también la visualización del cursor y la posición de las sugerencias en función del IME. En las sugerencias dentro del terminal de fcitx 4, el texto de preedición se muestra en el mismo panel que las sugerencias.

Las políticas de visualización de candidatos son AUTO, SYSTEM y CLIENT. Incluso si se solicita CLIENT, si la ruta de entrada no puede proporcionar candidatos, no se podrá utilizar la visualización dentro de la aplicación. Desde el diagnóstico se verificarán la configuración solicitada, el propietario real del candidato y el motivo.

## Seleccionar ruta de entrada

| Entorno | Principales vías de entrada | Información a verificar |
| --- | --- | --- |
| X11 nativo | XIM | Estado de conexión, propietario de entrada, propietario de candidatos |
| GTK 3/X11, GTK 3/4/Wayland | GtkIMContext, IBus directo, fcitx 5/4 directo | route, reason, direct de `get_ime_state()` |
| GTK 4/X11 | GtkIMContext | Módulo GTK seleccionado |
| Wayland nativo | text-input del compositor, IBus directo, fcitx 5/4 directo | ruta de entrada de context y direct, diagnóstico de candidatos de componentes |
| Win32 | IMM, conexión TSF para documentos editables | capacidad de entrada, posibilidad de reconvertir o editar |

La política predeterminada para GTK y Wayland nativo es AUTO. En GTK, se da prioridad al `GTK_IM_MODULE` especificado y al módulo fcitx ya seleccionado por GTK, y se delega la entrada a GTK. También se delega a GTK en entornos Wayland que este pueda procesar. Cuando se requiere una conexión directa, se detectan IBus y fcitx 5/4. X11 nativo sigue utilizando XIM.

AUTO de Wayland nativo da prioridad a la entrada a través del compositor cuando la política de candidatos sea distinta de CLIENT y esté disponible text-input-v3 versión 2. Si se especifica CLIENT, se busca una conexión directa. Si el camino de entrada se fija en WAYLAND, se mantiene dicha especificación.

En modo AUTO con conexión directa, se consulta primero el módulo GTK aplicable al host, después `XMODIFIERS` y por último la dirección explícita. Esta dirección procede de `IBUS_ADDRESS` para IBus y de `FCITX_DBUS_ADDRESS` para la versión 4 de fcitx. Wayland nativo no consulta `GTK_IM_MODULE`. Tanto el módulo `fcitx` como `@im=fcitx` pueden indicar las versiones 4 y 5. Para elegir una de ellas se comprueba qué servicio está en ejecución.

Cuando no hay pistas y están ejecutándose varios servicios independientes, la prioridad inicial es fcitx 5, IBus y fcitx 4. Los servicios compatibles del mismo proveedor no se contabilizan como duplicados, y se da prioridad a la conexión directa de la serie 5. Incluso si aparece otro servicio después de la selección, se mantiene el método de conexión actual. No se inicia ningún demonio para la detección.

Las aplicaciones pueden especificar la generación mediante `BOXRIG_GTK_IME_FCITX5`/`BOXRIG_GTK_IME_FCITX4` de GTK, y `BOXRIG_WAYLAND_IME_FCITX5`/`BOXRIG_WAYLAND_IME_FCITX4` de Wayland nativo. IBus también es un objetivo de especificación explícita. Si el destino de conexión directa especificado no está disponible, no se cambia a otro destino de conexión directa, sino que se utiliza la ruta de entrada del framework. La especificación explícita para GTK 4/X11 también se delega al módulo correspondiente de GTK. El modo de renderizado y la política de IME se eligen por separado.

fcitx 4 utiliza el destino de conexión que corresponde al número de visualización de `DISPLAY`. Si no hay `DISPLAY`, se utiliza 0. Al configurar `FCITX_DBUS_ADDRESS`, se da prioridad a esa dirección y, aunque sea inválida o no sea posible conectarse, no se cambia a otra dirección. Si no se especifica nada, se examinan la información de conexión y el bus de sesión guardados por fcitx 4. No traiga variables de entorno de otra sesión de inicio de sesión. [Información de conexión de fcitx 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxconnection.c)

En `direct` del diagnóstico se incluyen el método seleccionado, el estado de conexión, el motivo de la selección, los conflictos de configuración, las múltiples opciones, la presencia o ausencia de servicios compatibles, así como el número de solicitudes, errores y contextos. `CONNECTING` indica que se está detectando o conectando. `UNAVAILABLE` indica que el servicio objetivo no está disponible. Si es `DISABLED`, se ha delegado en el framework. Incluso en `READY`, la entrada puede permanecer en espera hasta que se complete la generación del contexto para cada destino de entrada. No determine la ruta en uso únicamente por el nombre de la configuración. Compruebe route y `direct.backend`.

El candidato de cliente de fcitx 5 muestra las cadenas de candidatos de la página recibida y las cadenas auxiliares superiores e inferiores. Maneja el número de candidatos dentro de la página, la posición de selección y la presencia o ausencia de páginas anteriores y posteriores, pero no infiere el número total de candidatos ni el número absoluto de página.

En fcitx 4, el texto de preedición, el cursor, las sugerencias y la información auxiliar superior e inferior se muestran en un único panel de cadenas. Se pueden seleccionar las sugerencias con el teclado y realizar operaciones de desplazamiento de página, confirmación y cancelación. No se reproduce el resaltado de selección ni el decorado de sílabas para sugerencias individuales que no forman parte de la notificación. Las cadenas de las sugerencias se muestran sin dividirlas, y el número de sugerencias para el diagnóstico es 0. Su destino de renderizado propio utiliza el formato `STRING_PANEL` de `boxrig_ui_candidate_snapshot` y `panel_text`, `panel_preedit` y `panel_cursor`. La posición del cursor se expresa en unidades de byte de UTF-8. [Notificación de sugerencias de la serie 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxclient.c#L1097), [API de sugerencias](../../include/boxrig/ui/candidates.h)

En la conexión directa a Wayland de la versión 4, la opción AUTO candidata selecciona un panel de cliente que pueda renderizarse. La posición cuando se especifica SYSTEM depende de la UI del sistema y no se garantiza su disposición en todos los entornos. En la visualización de SYSTEM de GTK 3/X11, se pueden utilizar texto de preedición con decoración y candidatos del sistema. [Manejo de coordenadas relativas en la versión 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/ui/kimpanel/kimpanel.c#L488)

En ambas generaciones, hasta que se reciba una notificación de candidato válida, se informará que el propietario es NONE y el motivo es UNCONFIRMED. SYSTEM representa la delegación a la visualización del sistema y no es un valor que garantice que se muestre realmente un pop-up. Dado que en la ruta de compatibilidad con 4 de fcitx 5 existen implementaciones que no proporcionan un panel de cadenas, normalmente se debe utilizar AUTO o una especificación explícita de la serie 5. [Implementación de compatibilidad con 4 de la serie 5](https://github.com/fcitx/fcitx5/blob/5.1.12/src/frontend/fcitx4frontend/fcitx4frontend.cpp#L235)

Cuando el destino de conexión se detiene, se eliminan el texto de preedición y las sugerencias, y aunque se vuelva a conectar, no se reutilizan las visualizaciones antiguas ni las teclas ya enviadas. La confirmación al perder el foco en la versión 4 sigue la configuración del servidor. No se envía como texto confirmado la guía de operaciones incluida en el panel.

Para usar el candidato de cliente de fcitx 5 en X11, puede ser necesario el ajuste `FCITX_X11_USE_CLIENT_SIDE_UI=True` en el lado del demonio. En Wayland, las capacidades también se ajustan según el compositor y el entorno de panel. Si no se muestra el candidato, comprueba la configuración y el diagnóstico del propietario del candidato. [Ajuste de las capacidades de visualización de candidatos de fcitx 5](https://github.com/fcitx/fcitx5/blob/5.1.7/src/frontend/dbusfrontend/dbusfrontend.cpp), [Guía oficial de configuración para Wayland](https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland)

## Entregar el documento de edición de la aplicación

Dado que el contenido de la visualización del terminal es gestionado por el destino de la comunicación, la eliminación o sustitución solicitada por el IME no se sustituye directamente por una modificación de la celda del terminal. En usos de editor donde la aplicación es propietaria del texto, se publican en el documento editable de la vista una parte del texto, el cursor, la selección, así como el ID del documento y la revisión.

`boxrig_ui_editable_document_publish_context()` copia la cadena periférica. La posición es una posición de byte absoluta en UTF-8, y el cursor y el ancla se colocan en los límites de caracteres. El texto de preedición no se incluye en el cuerpo del documento. Incluso cuando solo se modifica la selección sin cambiar el cuerpo del documento, la generación del estado de entrada se actualiza por separado.

Un pequeño ejemplo de ejecución se encuentra en el [documento de edición paso a paso](./step-by-step/step-by-step-ui.md). En el [encabezado público](../../include/boxrig/ui/editable.h) se especifican el tamaño, los límites y las condiciones para conservar el estado anterior en caso de fallo.

## Manejo de confirmación y reconversión

En la edición sincrónica, el callback del propietario de la aplicación aplica una sola vez la sustitución solicitada y acepta la nueva revisión. En caso de fallo, no modifica el cuerpo del texto. No realices esperas de E/S, bucles de eventos anidados, ni cambios o eliminación de la vista dentro del callback.

En la retransformación, se fijan el ID del documento objetivo, la revisión y la selección antes de continuar con la solicitud. La aplicación extrae la solicitud de sustitución devuelta y la completa aplicándola, rechazándola o usando la solicitud anterior. No apliques a los documentos actuales las solicitudes cuyo cuerpo o estado de entrada haya cambiado durante el proceso.

El envío al terminal habitual y la sustitución de documentos editados difieren en a cuál de ambos se pasa la confirmación. Es necesario no enviar la misma confirmación a ambos.

En Win32, incluso si se conectan la publicación de documentos periféricos y la retransformación de la selección, la confirmación normal del IME se envía a PTY. Solo registrar un callback común de edición sincrónica no cambia este destino de confirmación. Consulta las diferencias entre cada ruta de entrada en la [tabla de correspondencia del IME](./reference/platform-support.md#ime-notificaciones-portapapeles-y-accesibilidad).

## Consultar las restricciones por entorno

La capacidad de obtener cadenas periféricas, de editar de forma síncrona y de reconvertir son capacidades distintas. Verifica que estén presentes la API nativa, el IME, la ruta de entrada y el propietario de la edición del lado de la aplicación.

El punto de entrada para las condiciones de compatibilidad es [Compatibilidad](./compatibility.md#cadena-periférica-del-ime-y-edición-sincronizada). La forma de elegir en tiempo de ejecución es [Terminal adjunto](./boxrig_term.md). Si se finaliza manteniendo entradas pendientes de procesamiento o el portapapeles, se desconecta el destino de notificación de acuerdo con [Vida útil y finalización](./architecture.md#derechos-de-propiedad-y-finalización).

[índice de la documentación](./index.md)
