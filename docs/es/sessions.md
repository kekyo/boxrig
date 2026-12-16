# Conectar el terminal con el canal de comunicación

[English](../en/sessions.md) · [العربية](../ar/sessions.md) · Español · [Français](../fr/sessions.md) · [हिन्दी](../hi/sessions.md) · [日本語](../ja/sessions.md) · [한국어](../ko/sessions.md) · [Português](../pt/sessions.md) · [Русский](../ru/sessions.md) · [简体中文](../zh-CN/sessions.md)

Para mostrar la salida del shell y operar pulsando teclas, se conecta el shell con el terminal mediante un canal de comunicación. Al usar la API de sesión, se puede pasar a boxrig core los datos recibidos desde PTY o desde un canal de comunicación propio, y enviar de vuelta al otro extremo las entradas de teclas y las respuestas del terminal. Para la visualización en pantalla se combina con boxrig UI. Si solo se utiliza la comunicación, se obtienen los resultados del core desde la aplicación.

## Procesamiento a cargo de la sesión

La sesión se encarga de recibir, analizar y escribir los datos en espera de envío. Esperar eventos de la ventana, sincronizar el modelo y el renderizado son tareas de la aplicación. Existe un límite en la cantidad de datos procesados por iteración, y aunque continúe una gran cantidad de salida, el control se devuelve al bucle de eventos.

El valor predeterminado es un búfer de retención de recepción de 4 KiB y un límite máximo de 64 KiB para leer en una sola llamada a dispatch. Si el core detiene la recepción por insuficiencia de capacidad, conservará los datos no procesados. Para más detalles, consulte el [header público](../../include/boxrig/session.h).

## Conectar a un PTY POSIX

A continuación, se encuentra la función que conecta `sh` a un terminal ya creado. También establezca el tamaño inicial del terminal en 24 líneas y 80 columnas. El PTY y la sesión devueltos en caso de éxito deben ser mantenidos por el llamante y liberados al finalizar.

```c
#include <boxrig/posix.h>

int connect_shell(boxrig_terminal *terminal,
    boxrig_posix_pty **pty_out, boxrig_session **session_out)
{
    char *arguments[] = { "sh", NULL };
    boxrig_session_config config = boxrig_session_config_default();
    *pty_out = NULL;
    *session_out = NULL;

    /* Start the shell and attach its PTY to the existing terminal. */
    if (boxrig_posix_pty_spawn(arguments, "xterm-256color", 24, 80,
            pty_out) != 0) return -1;
    if (boxrig_posix_pty_session_create(terminal, *pty_out, &config,
            session_out) != BOXRIG_SESSION_OK) {
        boxrig_posix_pty_destroy(*pty_out);
        *pty_out = NULL;
        return -1;
    }
    return 0;
}
```

Esta función es un extracto de la parte que conecta la comunicación al core generado. Para un ejemplo de ejecución que incluye la ventana y el bucle de eventos, consulta [Paso a paso para la UI](./step-by-step/step-by-step-ui.md).

En este punto, no se muestra la salida del shell. Se monitorea el estado de lectura/escritura de `boxrig_posix_pty_descriptor()` y se llama a dispatch, descrito más adelante. El `TERM` que se pasa al crearlo se establece en el entorno del proceso hijo. La biblioteca no lee `BOXRIG_TERM`.

Para compilar, se requiere la dependencia de enlace de las bibliotecas core, UI, session y POSIX, así como de PTY. Puede comprobar la conexión real en la [Guía de compilación](./building.md) y en el [Ejemplo de uso de POSIX](../../examples/boxrig_term/common/posix_application.c).

## Separar los resultados de inicio y los resultados de finalización de POSIX

En el momento en que `boxrig_posix_pty_spawn()` devuelva `0`, lo que queda confirmado es que se pudo generar el proceso hijo. Utilice `boxrig_posix_pty_get_spawn_result()` para obtener el estado de preparación del terminal y el resultado de `exec`. Esta obtención no realiza espera ni recupera el proceso hijo.

| Estado de inicio | Procesamiento de la aplicación |
| --- | --- |
| `PENDING` | Espera a que `boxrig_posix_pty_spawn_descriptor()` esté listo para lectura o haya sido cerrado, y lo obtiene de nuevo |
| `SUCCEEDED` | Finaliza la supervisión del diagnóstico de inicio. La supervisión posterior del funcionamiento y del cierre se realiza por separado |
| `FAILED` | Maneja el fallo mediante `stage` y `error_number`, y completa la recuperación del hijo |

El FD de diagnóstico es propiedad de PTY y mantiene el mismo FD hasta su eliminación. No realice lecturas directas, ni llame a close, ni modifique los flags. Una vez que el estado esté determinado, cancele el registro de espera. Para determinar el éxito, utilice el cierre de [un pipe con close-on-exec especificado](https://www.man7.org/linux/man-pages/man2/pipe.2.html). El éxito del inicio no garantiza que la aplicación esté lista ni que siga funcionando posteriormente.

Si también deseas recibir en una estructura el fallo en la preparación del lado del proceso padre, utiliza `boxrig_posix_pty_spawn_with_diagnostic()`. Si el valor de retorno es `-1`, se deja el motivo en `errno` y en el diagnóstico del llamante, y no se devuelven el PTY ni el proceso hijo. Si es `0`, el diagnóstico inicial es `PENDING`, y se pueden obtener los resultados posteriores a partir del PTY devuelto. La preparación del lado del proceso padre es un proceso sincrónico. También se preparan, antes de fork, el área necesaria para las variables de entorno y la búsqueda de PATH.
El TERM del hijo se establece sin modificar el TERM del padre, y el procesamiento de la búsqueda de PATH y de los scripts ejecutables sin shebang equivale a `execvp()`. Si se modifican las variables de entorno del proceso en otro hilo, serialice esta llamada de inicio y el proceso de modificación.

Si el comando no existe, el diagnóstico contiene `FAILED`, `EXEC` y `ENOENT`. Si se inicia correctamente y luego termina con el código 127, el diagnóstico es `SUCCEEDED`. El proceso hijo devuelve 127 en ambos casos, por lo que el código de salida por sí solo no permite distinguirlos. Usa un único mecanismo para recoger el estado del hijo, ya sea `boxrig_posix_pty_wait()` o `waitpid()` en la aplicación. El diagnóstico final sigue disponible después. Al destruir el PTY se cierran el extremo maestro y el descriptor del diagnóstico.

## Conectar a PTY de Win32

En Windows, se crea una consola pseudo mediante la [PTY API](../../include/boxrig/win32/pty.h) y se pasa a `boxrig_win32_pty_session_create()`. El [ejemplo ejecutable](../../examples/win32/pty.c) incluye el diagnóstico de fallos en la generación, el proceso hijo, el envío y la recepción, así como el cierre.

La sesión Win32 dispone de una función dedicada, `boxrig_win32_pty_session_dispatch()`. Para el estado de espera, se utiliza `boxrig_win32_pty_session_activity_handle()`, esperando junto con los mensajes de la ventana. La biblioteca gestiona los trabajadores de lectura y escritura, pero la actualización del estado del terminal se realiza en el hilo que llama a dispatch.

La selección de ConPTY entre la versión incluida con el SO y la versión empaquetada es la configuración de PTY. Para el diagnóstico, se conservan el método seleccionado, la etapa de intento y el motivo del fallo. No intente inferir si la generación se realizó con éxito únicamente a partir de la versión de Windows.

El diagnóstico de inicio y el resultado de finalización se conservan por separado. El diagnóstico devuelto por `boxrig_win32_pty_spawn_with_config()` incluye la etapa de fallo, el error de Win32, el HRESULT devuelto por ConPTY y el progreso de fallback. El éxito solo indica que `CreateProcessW()` tuvo éxito. No garantiza que la aplicación esté disponible ni que siga ejecutándose posteriormente.
Consulte también [el contrato de los resultados generados por Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw).

Para monitorear el final, se utiliza el HANDLE tomado en préstamo obtenido con `boxrig_win32_pty_process_handle()`. Después de verificar signaled mediante `from_win32_handle()` de Cardio, etc., obtenga el código de salida con `GetExitCodeProcess()`. Un final normal 127 no indica un fallo en el inicio. Un código de salida 259 también es el resultado real de finalización si signaled es verdadero.
Comparar 259 únicamente con `STILL_ACTIVE` puede hacer que se siga esperando incluso después de que finalice. Este es un punto de atención mencionado en [la explicación de los valores de finalización de Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getexitcodeprocess). Una vez completada o cancelada la espera, libera el PTY y no cierres directamente el HANDLE tomado en préstamo.

Los controladores que verifican por separado el inicio y el cierre se encuentran en [POSIX](../../tests/test_posix_spawn.c) y [Win32](../../tests/win32/test_pty_spawn.cpp). En estas APIs de C, la limpieza al iniciar y al fallar es un proceso sincrónico.

## Iniciar y detener desde la GUI

[Controlador de inicio de C++20](../../examples/pty_spawn/main.cpp) es un ejemplo de ejecución que opera procesos hijos mediante Start y Cancel. Se pueden verificar por separado el fallo al iniciar, el cierre del proceso hijo y la recuperación de recursos tras la cancelación. Se lee la salida del proceso hijo y se muestra el número de bytes. No se proporciona la pantalla del terminal ni la entrada interactiva.

```sh
make example-pty-spawn
build/examples/pty_spawn /bin/sh -c 'read value'
# Ejecutar una vez, mostrar el resultado de finalización y cerrar.
build/examples/pty_spawn --once /bin/sh -c 'exit 127'
```

La versión para Linux utiliza GTK3 y espera la terminación del hijo mediante [pidfd](https://man7.org/linux/man-pages/man2/pidfd_open.2.html). Se requiere Linux 5.3 o posterior, así como una libc que proporcione `sys/pidfd.h`. Las versiones amd64/i686 de MinGW se generan con `make example-pty-spawn-win32`. En Windows, se pasa toda la línea de comandos como un único argumento. Por ejemplo, `pty_spawn.exe --once "cmd.exe /d /c exit 259"`. Esta GUI utiliza ConPTY de la versión para sistema.

[Propietario de la operación](../../examples/pty_spawn/operation.h) solo acepta una iniciación a la vez y rechaza la siguiente solicitud mientras se recuperan recursos. Cancel es una solicitud de cancelación, no la finalización del cese. Espera a que regrese la función de SO sincrónica ya iniciada, finaliza los hijos generados si es necesario, recupera los recursos de E/S y de PTY, y luego notifica `finished`. Las notificaciones `ready` tardías anteriores a la cancelación se descartan mediante la verificación de generaciones. Incluso al cerrar la ventana, el dispatcher solo puede finalizarse después de completar la recuperación.

Para el procesamiento sincrónico se utiliza [Cardio's `promises::start_new()`](../../deps/cardio/README.md). Al recuperar la salida en Win32, se cierra el ConPTY mientras otra operación de lectura sigue leyendo el pipe sincrónico. Si se descarta la salida, el orden es que destroy del PTY cierre primero el pipe de salida. Esta distinción también es necesaria en versiones antiguas de Windows cuando `ClosePseudoConsole()` espera a que se descargue la salida.
Consulte la [explicación del proceso de finalización de Microsoft](https://learn.microsoft.com/en-us/windows/console/closepseudoconsole).

## Conectar a un canal de comunicación propio

Cuando se utilicen sockets u otros medios similares, se registran las operaciones de lectura y escritura no bloqueantes en `read` y `write` de `boxrig_session_transport`. El significado de los valores de retorno y del volumen transferido es el siguiente

| Resultado | Cantidad transferida | Significado en el lado de la aplicación |
| --- | --- | --- |
| `BOXRIG_TRANSPORT_OK` | 1 byte o más | Devuelve únicamente el rango que realmente se pudo transferir |
| `BOXRIG_TRANSPORT_WOULD_BLOCK` | 0 | Espera hasta la siguiente notificación de lectura/escritura |
| `BOXRIG_TRANSPORT_CLOSED` | 0 | El otro extremo cerró esa dirección |
| `BOXRIG_TRANSPORT_ERROR` | 0 | Error de comunicación que impide continuar |

No espere dentro del callback. `resize` es opcional. Al registrar `destroy`, la sesión posee el contexto del canal de comunicación y lo llama una vez al destruirse. Si no se registra, se produce un préstamo, por lo que el contexto sobrevive más tiempo que la sesión.

## Continuar con el estado de espera y la transmisión y recepción

1. Obtiene solicitudes de lectura, escritura y dispatch inmediato desde `boxrig_session_interests()`.
2. Mientras exista `INTEREST_DISPATCH`, se realiza el dispatch antes de entrar en modo de espera. Los datos retenidos se vuelven a procesar incluso si es `READY_NONE`.
3. Por lo demás, se espera sincronizando los plazos con el canal de comunicación y los eventos de la ventana, el parpadeo, etc.
4. Se pasa el estado de preparación real a `boxrig_session_dispatch()`. Si es `core_blocked`, se procesan la cola de envío y las solicitudes del host para liberar recursos.
5. Tras actualizar el terminal, se llama a `boxrig_ui_model_synchronize()` y se realiza el renderizado de los componentes.

No siempre se recupera el espacio solo con volver a procesar `INTEREST_DISPATCH`. Si se repite el mismo proceso sin avanzar en las solicitudes ni en los envíos del host, se genera un bucle que no progresa. En Win32 el orden también es el mismo, pero en lugar de pasar argumentos en estado de preparación, se utiliza un dispatch dedicado.

## Redimensionamiento y cierre

El número de filas y columnas determinado se refleja tanto en el destino de comunicación como en el terminal mediante `boxrig_session_resize()` y, en Win32, mediante `boxrig_win32_pty_session_resize()`. Incluso si la asignación del lado del core falla tras cambiar el tamaño de un PTY externo, el cambio externo no puede anularse. Los errores de redimensionamiento se tratan como errores que impiden continuar la sesión.

`peer_closed` indica no solo el cierre del canal de comunicación, sino también que se han completado la recepción en curso y el procesamiento del final de la entrada. En POSIX, según sea necesario, se espera al proceso hijo antes de liberar el PTY. El simple abandono de la sesión no libera el PTY que se tiene prestado.

La eliminación de la sesión de Win32 detiene al trabajador y cierra la consola simulada, pero el propio objeto PTY que está en préstamo se elimina por separado. En ambos entornos, elimina la sesión antes que el terminal y el PTY. La vida útil del lado de la UI se resume en [Conceptos básicos](./architecture.md#derechos-de-propiedad-y-finalización).

## Mover el terminal en ejecución a otro proceso

Un punto de control es un conjunto de datos que incluye la pantalla y el historial de desplazamiento del terminal, el modo de entrada, los caracteres y las secuencias de control en tránsito, las secuencias de bytes no enviadas y la imagen Kitty confirmada. La aplicación envía estos datos a un destino confiable y puede reanudar las operaciones con el mismo interlocutor de comunicación. El modelo para la visualización, los widgets y la caché de renderizado se crean en el destino. No es necesario llamar a la API de puntos de control en operaciones normales de lectura y escritura. [API de terminal](../../include/boxrig/terminal.h)

En el origen y en el destino, utilice `BOXRIG_FEATURE_CHECKPOINT=1` y asegúrese de que las configuraciones de pantalla, analizador, compresión del historial de desplazamiento, imágenes y monitoreo y reconocimiento de caracteres sean idénticas. El valor de retorno al cargar un formato antiguo o datos con estas configuraciones diferentes es `BOXRIG_STATUS_INVALID_ARGUMENT`. El conversor externo de codificación de caracteres debe confirmar la recepción y el envío antes del guardado, enviar por completo la salida y luego liberarla, y volver a registrarla en el destino. [Cambio de conversor de codificación de caracteres](./encoding-hooks.md#cambiar-la-codificación-de-caracteres-durante-la-conexión)

1. En el bucle de eventos del propietario anterior, se detiene la entrada de teclas, el redimensionamiento, el temporizador y las nuevas lecturas. Si la sesión tiene datos recibidos pendientes de procesar, se completan la respuesta a las solicitudes del host y las escrituras en espera de envío, y luego se dispara con `BOXRIG_SESSION_READY_NONE`. Se procesan los eventos de monitoreo y reconocimiento, y se eliminan las reglas que estaban registradas.
2. Se llama a `boxrig_session_export_checkpoint()` y se reciben los datos, la longitud y el flag de finalización de recepción. Si es `BOXRIG_STATUS_BUSY`, se puede reanudar el antiguo propietario. Las solicitudes al portapapeles pendientes, las imágenes o notificaciones en proceso de división, etc., se volverán a intentar después de que el antiguo propietario haya completado su procesamiento. Si gestionas tú mismo el canal de comunicación, también debes procesar los datos en espera de envío y recepción del lado de la aplicación, y puedes utilizar `boxrig_terminal_export_checkpoint()`.
3. En el destino, se especifica el mismo límite de capacidad y se llama a `boxrig_terminal_import_checkpoint()`. Al pasar el canal de comunicación y el flag de finalización de recepción a `boxrig_session_create_resumed()`, se puede continuar la escritura a partir de los datos no enviados. Si la entrada ya ha finalizado, tampoco será necesario leer de nuevo. El remitente libera el búfer de reenvío con `boxrig_checkpoint_free()`.
4. Se crea una vista con el número de filas y columnas original en el destino de desplazamiento. La aplicación configura el callback para medir el ancho de la fuente, el reloj monotónico, la selección y las reglas de monitoreo. Para la selección se puede utilizar el `boxrig_text_range` guardado. Si se desea reanudar el monitoreo del texto a partir de los nuevos elementos, se especifica `BOXRIG_TEXT_MONITOR_FUTURE_ONLY`. Dado que en el primer barrido del reconocedor también se incluye el texto existente, si las notificaciones tienen efectos secundarios, compárelas con el rango ya procesado por la aplicación.
5. Una vez que se hayan completado los preparativos en el destino, cambia el propietario, y solo el nuevo propietario reanudará la comunicación y la entrada. Si se produce un fallo antes de la confirmación, vuelve a registrar la regla de monitoreo con el propietario anterior y podrás reanudar el temporizador y la comunicación. Si pierdes la respuesta después de la confirmación, verifica el ID de sesión y la generación de propiedad en la aplicación antes de reanudar la operación. Si el número de filas y columnas del destino cambia, notificarás a la contraparte de comunicación aquí.

En el local PTY de Linux, se puede transferir el FD maestro a través de un socket de dominio Unix. Tras la transferencia, el nuevo propietario lee y escribe directamente en el FD, y el proceso que inició el shell lo recupera una sola vez al finalizar. Para la conexión de la biblioteca SSH y la transferencia de ConPTY en Windows, se requieren procedimientos específicos para cada aplicación. En una configuración en la que la comunicación SSH continúa en el proceso original, la comunicación entre procesos también se añade a la entrada/salida tras la transferencia. [Transferencia de FD en Linux](https://man7.org/linux/man-pages/man7/unix.7.html), [Recuperación del proceso hijo](https://man7.org/linux/man-pages/man2/waitpid.2.html)

Con `make test-pty-handoff` se pueden probar la manipulación y el redimensionamiento del shell trasladado a otro proceso, el retraslado al proceso original y la recuperación en caso de que el destino finalice antes del cambio. El retraso en la entrada y la salida masiva con un PTY local se pueden medir con `make measure-checkpoint-pty`, y el tiempo desde la transferencia hasta el primer renderizado con `make measure-checkpoint-draw`. [Ejemplo de ejecución del traslado de PTY](../../examples/pty_handoff/main.c)

Medimos cada configuración 5 veces en un equipo Linux con un Core i9-12900KS. Probamos, por este orden, la conexión directa, la conexión directa tras transferir el descriptor de archivo (FD) y la retransmisión permanente. Al enviar 400 entradas de 1 byte, el percentil 95 del tiempo de ida y vuelta fue de 9,9, 8,2 y 18,8 µs respectivamente. El terminal procesó 8 MiB de salida a 1,193, 1,186 y 1,191 MiB/s. Cada cifra corresponde a la mediana de las 5 mediciones. En un terminal de 24 filas y 80 columnas, la mediana del tiempo necesario para transferir 10 000 líneas de historial y una imagen de 768 KiB, completar el primer renderizado con PangoCairo en el destino y recibir una respuesta fue de 44,7 ms. Las aplicaciones Linux que gestionan un shell activo pueden transferir el FD directamente. Para SSH o para medir el tiempo hasta que el resultado aparece en el escritorio, haz tus propias mediciones en la aplicación.

[índice de la documentación](./index.md)
