# Conectar un conversor de codificación de caracteres al terminal

[English](../en/encoding-hooks.md) · [العربية](../ar/encoding-hooks.md) · Español · [Français](../fr/encoding-hooks.md) · [हिन्दी](../hi/encoding-hooks.md) · [日本語](../ja/encoding-hooks.md) · [한국어](../ko/encoding-hooks.md) · [Português](../pt/encoding-hooks.md) · [Русский](../ru/encoding-hooks.md) · [简体中文](../zh-CN/encoding-hooks.md)

boxrig utiliza UTF-8 para el texto principal que se maneja en la pantalla y en la búsqueda, así como para la cadena que se pasa a `boxrig_terminal_send_text()`. Con interlocutores de comunicación que utilizan UTF-8, es posible enviar y recibir texto multilingüe con la configuración predeterminada. Cuando el interlocutor utilice otra codificación de caracteres, regístre un conversor correspondiente a dicha codificación para cada terminal.

## Seleccionar el rango a convertir

Los datos que recibe el terminal incluyen los caracteres que se muestran en la pantalla y una secuencia de control que indica el movimiento del cursor, entre otras cosas. El byte de escape que se utiliza para iniciar la secuencia de control se representa como `ESC` (`0x1b`).

| Formato del interlocutor de comunicación | Configuración | Datos que se pasan al conversor |
| --- | --- | --- |
| UTF-8, o ya convertido a UTF-8 en la capa de conexión | No registrar el gancho | Pasa UTF-8 a `boxrig_terminal_feed()`. Si la recepción termina con un carácter incompleto, se muestra `�` (U+FFFD) al final de la entrada |
| Usar una codificación de caracteres distinta para el cuerpo del texto y los títulos, y enviar la secuencia de control del terminal en ASCII | `BOXRIG_ENCODING_FIELDS` | Convierte por separado el cuerpo del texto recibido y los títulos a UTF-8. Convierte el texto que se envía y el cuerpo del texto pegado a la codificación de caracteres del destinatario |
| Codificar también la secuencia de control, o usar ESC para cambiar el conjunto de caracteres | `BOXRIG_ENCODING_STREAM` | Primero se convierte a UTF-8 todo el flujo recibido, incluida la secuencia de control. En el envío, también se convierten la secuencia de teclas generada por el terminal, los delimitadores de pegado y las respuestas a consultas |

Para cada campo, devuelva el UTF-8 que pueda imprimirse en el cuerpo de la pantalla y en el título (`OSC 0/1/2`). Por ejemplo, el `E9` del cuerpo en ISO-8859-1 se convierte en la representación UTF-8 de `é`, `C3 A9`, mientras que el URI UTF-8 de la notificación del directorio de trabajo (`OSC 7`) y los datos de la imagen de Kitty pueden tratarse con la secuencia de bytes original. El procesamiento del título requiere VT extendido.

A nivel de flujo, se descodifica antes de que el terminal interprete la secuencia de control. Por ejemplo, el resultado de descodificar `1B 00 5B 00` recibido en UTF-16LE es `ESC [`, que representa el inicio de la secuencia de control.

El manejo de los caracteres descodificados está determinado por el formato de celda elegido por la aplicación. Por ejemplo, si se escribe `é` en una celda Unicode, se conserva tal cual. Su visualización en celdas ASCII o de 16 colores es un `?` en una columna. [Cómo elegir el formato de celda y el control del terminal](./core-features.md#elegir-la-estructura-a-partir-de-las-funcionalidades-necesarias)

## Registrar un conversor en C99

A continuación, se muestra un ejemplo en el que el destino utiliza ASCII de 7 bits. Al enviar `café` en UTF-8, al interlocutor le llegará `caf?`. En el cuerpo y el título recibidos, todo lo que no sea ASCII imprimible se reemplazará por `?`.

```c
#include <boxrig/terminal.h>

#if BOXRIG_FEATURE_ENCODING_HOOKS
static size_t ascii_field(boxrig_encoding_channel channel, const uint8_t *input,
    size_t length, uint8_t *output)
{
    size_t count = 0;
    for (size_t i = 0; i < length; ++i) {
        uint8_t byte = input[i];
        if (channel == BOXRIG_ENCODING_SEND && (byte & 0xc0u) == 0x80u)
            continue; /* One output byte per UTF-8 scalar. */
        if (output) {
            bool ascii = byte < 0x80 &&
                (channel == BOXRIG_ENCODING_SEND || (byte >= 0x20 && byte != 0x7f));
            output[count] = ascii ? byte : (uint8_t)'?';
        }
        ++count;
    }
    return count;
}

static boxrig_status convert_ascii(void *context, boxrig_encoding_channel channel,
    const uint8_t *input, size_t length, bool finish,
    boxrig_encoding_buffer *buffer, size_t *written)
{
    (void)context;
    if (finish) return BOXRIG_STATUS_OK; /* ASCII has no pending shift or input. */
    size_t needed = ascii_field(channel, input, length, NULL);
    uint8_t *output;
    boxrig_status status = boxrig_encoding_reserve(buffer, needed, &output);
    if (status != BOXRIG_STATUS_OK) return status;
    *written = ascii_field(channel, input, length, output);
    return BOXRIG_STATUS_OK;
}

boxrig_status attach_ascii(boxrig_terminal *terminal)
{
    const boxrig_encoding_hooks hooks = {
        .mode = BOXRIG_ENCODING_FIELDS, .convert = convert_ascii
    };
    return boxrig_terminal_set_encoding_hooks(terminal, &hooks);
}
#endif
```

Una vez generado el terminal, llama a `attach_ascii(terminal)` antes de la primera entrada/salida. boxrig copiará el contenido registrado. En los conversores que tienen estado, pasa el estado propiedad de la aplicación a `hooks.context`, y manténlo hasta que el intercambio o la cancelación del registro tenga éxito, o hasta que se elimine el terminal. En el SDK con `BOXRIG_FEATURE_ENCODING_HOOKS=0`, se omiten los tipos y las funciones de los hooks, por lo que el lado que los utiliza también los encierra entre `#if`, como en el ejemplo. [Tipos de la API pública y de los callbacks](../../include/boxrig/terminal.h)

## Manejo de entrada dividida y espera de envío

El texto recibido (`BOXRIG_ENCODING_RECEIVE`), el título (`BOXRIG_ENCODING_TITLE`) y el envío (`BOXRIG_ENCODING_SEND`) utilizan estados de conversión independientes. La recepción a nivel de flujo también trata el título con `RECEIVE`. El delimitador de recepción depende del canal de comunicación. Si solo llega una parte de un carácter representado por varios bytes, se mantiene en el conversor y se puede devolver éxito con 0 bytes de salida.

Cuando `convert` finaliza correctamente, se considera que ha aceptado toda la entrada de la llamada. Reserva el espacio de salida una sola vez con `boxrig_encoding_reserve()` y devuelve el número de bytes escritos en `*written`. El valor inicial es 0. Si el conversor mantiene un estado, reserva el espacio necesario antes de actualizarlo. En caso de error, conserva el estado anterior a la llamada. Los punteros de entrada y salida solo son válidos durante la ejecución de la función de retorno. Gestiona las excepciones de C++ dentro de esa función y espera a que termine antes de volver a operar sobre el mismo terminal.

| Resultado de la llamada | Procesamiento en el lado de la aplicación |
| --- | --- |
| `feed()` consume solo una parte de la entrada | Avanza solo los `consumed_out` bytes, procesa las solicitudes pendientes de envío y las solicitudes del host, y vuelve a pasar los bytes de recepción restantes |
| El envío o el procesamiento de finalización devuelve `BOXRIG_STATUS_WOULD_BLOCK` | Se extraen con `boxrig_terminal_output_peek()` y se escriben en el canal de comunicación. Se consumen con `boxrig_terminal_output_consume()` la cantidad de bytes aceptados. Si hay solicitudes del host pendientes, se responde a ellas y se vuelve a intentar la misma operación |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` al enviar | Una reserva individual supera el límite establecido. Divide la cadena a enviar en partes por límites de caracteres, o ajusta `output_capacity` durante la generación |

El registro de recepción bruto se registra una sola vez en el momento en que se lee a través del canal de comunicación. Para los registros transformados y los macros de recepción, se puede utilizar cualquier `hooks.received`. El analizador notifica secuencialmente los bytes recibidos, incluida la secuencia de control, por lo que no se producen duplicados en los intentos de retransmisión. La recepción binaria, como la de X/Y/ZMODEM, se identifica en el canal de comunicación y se pasa al proceso de transferencia. Al enviar, con cualquiera de los dos métodos de conversión, `boxrig_terminal_send_bytes()` añade directamente los bytes especificados a la cola de envío.

## Cambiar la codificación de caracteres durante la conexión

1. Se detienen temporalmente las nuevas operaciones de lectura y envío. Se procesan los datos ya recibidos con la antigua codificación de caracteres y se completa la pegada ya iniciada. Si hay entrada pendiente en la sesión de comunicación, se verifica si la cola está vacía o si se dispone de una respuesta del host, y se continúa con el procesamiento con `BOXRIG_SESSION_READY_NONE`.
2. Se llama a `boxrig_terminal_finish_input()`. Al conversor se le pasan `finish=true`, `input=NULL` y `length=0`. Los caracteres incompletos se procesan según la política del conversor. Por ejemplo, si la entrada finaliza a mitad de un carácter, se puede devolver `�` (U+FFFD) para los bytes restantes. El canal finalizado aceptará la siguiente entrada en su estado inicial.
3. Con `boxrig_terminal_finish_encoding_output()` se finaliza el lado emisor y también se escribe al canal de comunicación la secuencia de desplazamiento de terminación necesaria. Si es `WOULD_BLOCK`, vuelve a intentarlo siguiendo los pasos de la tabla anterior y envía toda la salida del convertidor antiguo.
4. Se pasa la siguiente registración a `boxrig_terminal_set_encoding_hooks()`. Si es `NULL`, se vuelve a la UTF-8 estándar. Si es `BOXRIG_STATUS_BUSY`, finaliza el procesamiento en cola manteniendo la registración anterior y vuelve a intentarlo. Si el intercambio tiene éxito, se podrá mostrar la misma pantalla y la continuación del historial de desplazamiento con la nueva codificación de caracteres.

Antes de guardar el punto de control, también desregistra mediante este procedimiento. El estado de conversión propiedad de la aplicación no se guarda, y la exportación en proceso de registro es `BOXRIG_STATUS_BUSY`. Tras la restauración, registra un nuevo conversor y luego reanuda la comunicación. [Continuidad del terminal y la sesión](./sessions.md#mover-el-terminal-en-ejecución-a-otro-proceso)

## Migrar conexiones existentes

Las aplicaciones que anteriormente utilizaban `boxrig_terminal_config.encoding` y `BOXRIG_ENCODING_SHIFT_JIS` deben preparar y registrar un conversor adecuado para la conexión. Si se traslada a un hook una aplicación que ya realiza la conversión en la capa de conexión, al recibir datos, pase directamente a `feed()` los bytes recibidos desde el canal de comunicación. Al enviar datos, escriba tal cual los bytes obtenidos de la cola. El límite de velocidad de pegado se calcula en función del número de bytes escritos en el canal de comunicación tras la conversión.

Hay un ejemplo de combinación en C++ que registra realmente `TerminalTextStream` de elder-terms. Al recibir `日` y el byte inicial incompleto en CP932, y al cambiar a UTF-8 para recibir `語`, lo que queda en la pantalla y en el registro tras la conversión es `日�語`. En el registro bruto permanecen los bytes recibidos originales. En este ejemplo también se pueden comprobar la recepción fragmentada en ISO-2022-JP, la respuesta a consultas en UTF-16LE, el pegado enviado en bloques de 2 bytes, y el envío de todos los valores de byte de 0 a 255. [Ejemplo de conexión del lado de boxrig](../../tests/test_elder_terms_encoding.cpp), [Conversor de elder-terms](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/elder-terms-terminal/src/terminal-sessions/terminal-text-stream.cpp)

```sh
make test-elder-terms-encoding ELDER_TERMS_DIR=../elder-terms
```

Si en el procedimiento de creación del SDK antiguo se especificaba `data/encoding/whatwg/LICENSE`, elimina esa referencia de la lista de entradas del SDK, de los objetivos de instalación y de la verificación del paquete de distribución. Este archivo venía adjunto a la tabla de conversión Shift_JIS obsoleta. [Ejemplo del procedimiento de preparación del SDK antiguo](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/scripts/prepare-boxrig.mts#L189)

[Configuración de envío y recepción](./terminal-io.md), [índice de la documentación](./index.md)
