# Configurar los caracteres y teclas de envío y recepción

[English](../en/terminal-io.md) · [العربية](../ar/terminal-io.md) · Español · [Français](../fr/terminal-io.md) · [हिन्दी](../hi/terminal-io.md) · [日本語](../ja/terminal-io.md) · [한국어](../ko/terminal-io.md) · [Português](../pt/terminal-io.md) · [Русский](../ru/terminal-io.md) · [简体中文](../zh-CN/terminal-io.md)

Son ajustes para los saltos de línea al pulsar Enter o al pegar, los saltos de línea recibidos y la codificación de caracteres para adaptarla al interlocutor de la comunicación. Por ejemplo, se pueden utilizar para conectarse a dispositivos que envían LF al pulsar Enter. Los valores iniciales de los saltos de línea y de las teclas se especifican al generar el terminal. Los conversores externos de codificación de caracteres se registran después de la generación. Los ajustes de las teclas Enter, de borrado y de flecha también se pueden modificar de forma masiva después de la generación. Varias vistas que muestran el mismo terminal utilizan las mismas reglas de envío y recepción. Se trata de ajustes independientes del color y de la fuente de la UI.

## Diferencia entre recepción y transmisión

Al recibir, se pasa la secuencia de bytes recibida del destino de comunicación a `feed()`. El envío es una operación que añade teclas, caracteres de confirmación, pegado, etc., a la cola de envío. No se vuelve a escribir la pantalla solo por haber enviado una tecla.

A continuación se muestra la función que genera un terminal en el que Enter se convierte en LF, el pegado en CRLF y los CRLF recibidos se convierten en un solo salto de línea. No se utiliza la UI. Se muestra la parte de configuración del procesamiento de comunicación antes de establecer la conexión. La aplicación debe conservar el terminal devuelto en caso de éxito y liberarlo con `boxrig_terminal_destroy()` después de usarlo.

```c
#include <boxrig/terminal.h>

boxrig_status create_line_terminal(boxrig_terminal **terminal_out)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.input.enter_newline = BOXRIG_NEWLINE_LF;
    config.paste_newline = BOXRIG_NEWLINE_CRLF;
    config.receive_newline = BOXRIG_RECEIVE_NEWLINE_CRLF;
    return boxrig_terminal_create(&config, terminal_out);
}
```

La configuración se copia al generarla y se mantiene incluso si se reinicia con RIS o DECSTR. Aunque se sobrescriba el `config` local después de la generación, no se reflejará en el terminal.

## Saltos de línea al pulsar Enter y al pegar

| Configuración | Valor predeterminado | Modos disponibles |
| --- | --- | --- |
| `input.enter_newline` | `BOXRIG_NEWLINE_TERMINAL` | Seguir el modo 20 del terminal, o fijar en CR/LF/CRLF |
| `paste_newline` | `BOXRIG_NEWLINE_LF` | Convertir los LF del texto pegado a CR/LF/CRLF |

En la configuración de TERMINAL de Enter, si mode 20 está desactivado, es CR. Si está activado, es CRLF. La configuración fija no cambia con mode 20. El reporte de teclas de Kitty y el Enter de application keypad siguen respectivamente sus protocolos correspondientes.

Al pegar, no se acepta la especificación de TERMINAL. La UI estándar normaliza CR y CRLF del portapapeles a LF, y core los convierte a la línea de salto del destino. Esta conversión no se realiza en las columnas de inicio y final del pegado entre corchetes. Tampoco se aplican los ajustes de pegado a `send_text()`.

## CR/LF recibido

El prefijo del valor especificado es `BOXRIG_RECEIVE_NEWLINE_`.

| Valor | Resultado de CR | Resultado de LF |
| --- | --- | --- |
| `TERMINAL`, predeterminado | inicio de la misma línea | siguiente línea. Si el modo 20 está activo, ir al inicio |
| `STANDARD` | inicio de la misma línea | misma columna de la siguiente línea |
| `LF` | inicio de la misma línea | inicio de la siguiente línea |
| `CR` | inicio de la siguiente línea | misma columna de la siguiente línea |
| `CRLF` | inicio de la siguiente línea | inicio de la siguiente línea. Sin embargo, la combinación con el CR inmediatamente anterior se produce una sola vez |

En la configuración CRLF, aunque CR y LF se dividan en llamadas separadas a `feed()`, si están adyacentes se cuenta como una sola. Si hay entre ellos otro byte que incluya NUL o ESC, se cuenta como dos. Esta configuración no se aplica al contenido de VT, FF, IND, NEL ni de las cadenas de caracteres de control.

El [ejemplo de ejecución de salto de línea](../../examples/core/newline.c) se puede crear con `make example-newline`. En `build/examples/newline` se pueden verificar la secuencia de bytes enviada y la posición del cursor tras la recepción. Dado que no se utiliza un PTY, se puede observar de forma diferenciada de la conversión de salto de línea del sistema operativo.

## Modificar la secuencia de bytes enviada de una tecla

En `input.key_mappings` se pueden especificar cadenas de bytes con longitud para las teclas arriba, abajo, izquierda y derecha, así como para los modificadores. Las tablas y las cadenas de bytes se copian al generarlas y al intercambiar configuraciones. Un valor de longitud 0 indica la configuración de no enviar esa tecla. También son válidas las cadenas que contienen NUL.

Se utiliza cuando hay una coincidencia exacta con el conjunto de modificadores correspondiente. Caps Lock y Num Lock se excluyen de la comparación. Las configuraciones duplicadas son inválidas. El límite máximo es de 64 entradas, 4096 bytes cada una, lo que suma un total de 65536 bytes.

Se aplica la secuencia de control especificada a la entrada de teclas legacy, con prioridad sobre el modo de cursor de aplicación. La secuencia resultante se envía sin añadir Alt+ESC. En la conversión por campo, se envía tal cual la secuencia de bytes registrada. En la conversión por flujo, se pasa a través del gancho de envío junto con otras secuencias de control. [Seleccionar el rango a convertir](./encoding-hooks.md#seleccionar-el-rango-a-convertir) Los eventos en los que se haya seleccionado el informe de teclas de Kitty mantendrán el formato de Kitty. Al crear [un ejemplo de configuración de teclas](../../examples/core/key_mapping.c) con `make example-key-mapping`, se puede comparar la secuencia predeterminada para la tecla Arriba con la secuencia modificada a `55 00`.

## Backspace y Delete

Specifique por separado el comportamiento de ambas teclas mediante `input.backspace_binding` y `input.delete_binding`. El prefijo del valor es `BOXRIG_ERASE_`.

| Valor | Backspace | Delete |
| --- | --- | --- |
| `AUTO`, valor predeterminado | DEL, `0x7f` | `ESC [ 3 ~` |
| `ASCII_BACKSPACE` | BS, `0x08` | BS, `0x08` |
| `ASCII_DELETE` | DEL, `0x7f` | DEL, `0x7f` |
| `DELETE_SEQUENCE` | `ESC [ 3 ~` | `ESC [ 3 ~` |
| `TTY` | Carácter de eliminación del canal de comunicación. Si no se ha obtenido, Auto | Carácter de eliminación del canal de comunicación. Si no se ha obtenido, Auto |

BS/DEL se invierten mutuamente con Ctrl, y con Alt se antepone ESC. La secuencia de eliminación representa el modificador con `CSI 3 ; modifier ~`, y no se superpone ESC con Alt. La misma configuración se aplica a keypad Delete. Se envían press y repeat, y no se envía release de legacy. Los eventos procesados por Kitty y las reglas existentes de application keypad siguen dicho protocolo.

## Cambiar la configuración durante la ejecución

`boxrig_terminal_config.input` es de tipo `boxrig_input_config`. Al pasar el mismo tipo a `boxrig_terminal_set_input_config()`, se pueden intercambiar de forma masiva los ajustes de Enter, las teclas de borrado de ambos sentidos y las flechas. Obtén el valor predeterminado con `boxrig_input_config_default()`.

```c
boxrig_input_config input = boxrig_input_config_default();
input.enter_newline = BOXRIG_NEWLINE_LF;
input.backspace_binding = BOXRIG_ERASE_ASCII_BACKSPACE;
input.delete_binding = BOXRIG_ERASE_DELETE_SEQUENCE;
boxrig_status status = boxrig_terminal_set_input_config(terminal, &input);
```

En el intercambio de configuraciones, se conservan la pantalla, el historial de desplazamiento, las selecciones y el modo de terminal. Tampoco se modifica la secuencia de bytes enviada que ya se haya insertado en la cola. En caso de valor inválido, exceso de capacidad o falta de memoria al copiar, se conserva la configuración anterior. Con `boxrig_terminal_get_input_config()`, se pueden obtener la configuración actual y la tabla de configuración de flechas tomada en préstamo. Esta tabla solo puede utilizarse hasta que se produzca el siguiente intercambio exitoso o se elimine el terminal. También se puede pasar directamente la configuración obtenida al setter.

Para los cambios desde la UI, utilice `set_input_config()` en el frontend. En GTK3 y GTK4 es `boxrig_gtkN_terminal_widget_set_input_config()`, y en X11, Wayland y Win32 es `boxrig_PLATFORM_terminal_component_set_input_config()`. Los adaptadores de entrada de X11 y Win32 también disponen de la misma API de configuración.
Mientras persistan pulsaciones de teclas, eventos en cola,IME, pegado, etc., del componente objetivo, se establecerá `BOXRIG_UI_BUSY`. Continúa con el procesamiento de eventos existente y vuelve a intentarlo una vez finalizada la secuencia de entrada. Debe llamarse desde el hilo de eventos que posea cada frontend. Si varios componentes comparten el mismo terminal, confirma en el lado del host que todas las secuencias de entrada han finalizado.

En el [ejemplo de configuración de teclas](../../examples/core/key_mapping.c), también se puede comprobar la secuencia de bytes enviada tras modificar las teclas de flecha, Enter y de borrar ambos durante la ejecución.

## Usar el carácter de borrado del TTY

`BOXRIG_ERASE_TTY` es una configuración que utiliza el carácter de borrado actual obtenido del canal de comunicación. El estado de obtención se representa mediante `boxrig_tty_erase.available` y el valor mediante `byte`. Como el núcleo no consulta al SO, el host que posee el canal de comunicación debe pasarlo mediante `boxrig_terminal_set_tty_erase()`. El estado pasado por última vez se puede obtener mediante `boxrig_terminal_get_tty_erase()`.
El estado inicial no se ha obtenido y se vuelve a Auto para la tecla correspondiente.

En POSIX, utilice `boxrig_posix_get_tty_erase(fd, &erase)`. Llámelo justo antes de enviar la tecla objetivo, y pase el resultado al core tanto en caso de éxito como de fallo. Esta API obtiene el `VERASE` actual mediante [tcgetattr()](https://pubs.opengroup.org/onlinepubs/9799919799/functions/tcgetattr.html). En caso de fallo, vuelve al valor no obtenido, y puede comprobar el motivo mediante el valor de retorno y `errno`. Como no fija el valor en el momento del inicio, el `stty erase` realizado posteriormente por el proceso hijo también se reflejará en la siguiente tecla.
También se ha incorporado este procesamiento en los controladores GTK3, GTK4, X11 y Wayland incluidos.

También se envían NUL y `_POSIX_VDISABLE` como un byte ya obtenido. Solo BS y DEL se invierten con Ctrl. Los demás valores no se modifican con Ctrl, y con Alt se antepone ESC. La información de TTY no se pierde al intercambiar configuraciones ni al restablecer la pantalla, y se puede actualizar mientras se mantiene pulsada una tecla. Al desconectar o cambiar de conexión, el host debe pasar `available = false` y descartar los valores del canal de comunicación anterior.

En SSH, Telnet, serie, etc., se pasa el valor únicamente cuando la capa de conexión puede obtenerlo. Como Win32 PTY no dispone de una API para obtenerlo, se utiliza Auto sin obtenerlo. El comando para modificar el valor en el controlador POSIX y comprobar los bytes recibidos es `make test-tty-erase`.

## Codificación de caracteres y bytes sin procesar

La codificación de caracteres predeterminada es UTF-8. En el decodificador estándar, los caracteres recibidos incompletos se convierten en U+FFFD al final de la entrada.

Cuando utilices una codificación de caracteres distinta, registra el conversor mediante `boxrig_terminal_set_encoding_hooks()` después de generar el terminal. Con `BOXRIG_ENCODING_FIELDS` se convierten el cuerpo del texto y los títulos. Las URI y los datos de imagen conservan la codificación original. Para la conversión de toda la conexión, como cuando también se representan las secuencias de control con la codificación de caracteres del interlocutor, se utiliza `BOXRIG_ENCODING_STREAM`.

El conversor mantiene el estado de recepción, título y transmisión en el lado de la aplicación. El callback reserva el destino con `boxrig_encoding_reserve()`, luego avanza el estado y devuelve el número real de bytes escritos. Con `received` se pueden observar los bytes recibidos tras la conversión, incluida la secuencia de control. Al intercambiar durante la conexión, se procesa la entrada en cola de la sesión, se llaman `boxrig_terminal_finish_input()` y `boxrig_terminal_finish_encoding_output()`, se envía el resto de la salida y, a continuación, se vuelve a registrar. Antes de guardar el punto de control, también se cancela el registro siguiendo el mismo procedimiento.

En una compilación exclusiva para UTF-8, especifique `CPPFLAGS=-DBOXRIG_FEATURE_ENCODING_HOOKS=0`. Al integrar un conversor, consulte los ejemplos de registro de C99, la entrada dividida, el estado de espera de envío y el procedimiento de conmutación durante la conexión. [Conectar un conversor de codificación de caracteres al terminal](./encoding-hooks.md)

Pase UTF-8 completo a `send_text()`. No añada cadenas inválidas o incompletas. Devuelva un error. Para secuencias de control convertidas o secuencias de control personalizadas, utilice `send_bytes()`. En la conversión por campo, envíe tal cual los datos de respuesta a consultas y las imágenes. En el modo por flujo, las secuencias de control generadas por el terminal también pasan por el gancho de envío.

El [ejemplo de codificación de caracteres](../../examples/core/encoding.c) se puede crear con `make example-encoding`. En este ejemplo, se pasa la cadena UTF-8 `日本語` byte a byte, y se comprueba el contenido de la celda y de la cola de envío.

## Falta de espacio y finalización de la recepción

`WOULD_BLOCK` de envío es un estado en el que, si se libera espacio en la cola de envío, se puede volver a intentar. `LIMIT_EXCEEDED` indica que una operación ha superado el límite. La comprobación se realiza con la longitud tras la conversión de saltos de línea y de la codificación de caracteres, y no se añade solo una parte de una operación.

En la recepción, se comprueba el número de bytes consumidos por `feed()` y se conserva el resto. Los caracteres incompletos y las secuencias de control se trasladan a la siguiente llamada. Una vez finalizada la recepción, se debe llamar a `finish_input()` para procesar el carácter incompleto final. Si solo se descartan, el carácter final no se añadirá a la pantalla.

Si se utiliza [la sesión](./sessions.md), se debe notificar `peer_closed` después de continuar con el resto de la recepción y el procesamiento de finalización una vez cerrado el canal de comunicación.

[índice de la documentación](./index.md)
