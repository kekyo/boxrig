# Mostrar notcurses-demo en ESP-WROVER-KIT

[English](../../en/platforms/wrover-notcurses.md) · [العربية](../../ar/platforms/wrover-notcurses.md) · Español · [Français](../../fr/platforms/wrover-notcurses.md) · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · [日本語](../../ja/platforms/wrover-notcurses.md) · [한국어](../../ko/platforms/wrover-notcurses.md) · [Português](../../pt/platforms/wrover-notcurses.md) · [Русский](../../ru/platforms/wrover-notcurses.md) · [简体中文](../../zh-CN/platforms/wrover-notcurses.md)

Puede ejecutar [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) en Linux y mostrarlo en la LCD del ESP-WROVER-KIT mediante USB serial o Wi-Fi. El programa retransmisor del PC inicia la demo en un terminal pseudo (PTY) y envía tal cual al ESP32 la secuencia de bytes leída desde el PTY. Es boxrig en el ESP32 el que interpreta los caracteres y las órdenes de control, y realiza el renderizado en la LCD. Cuando la demo consulta las funciones del terminal o la posición del cursor, la respuesta del ESP32 vuelve tal cual al PTY.

Para el retención de caracteres y el control del terminal, se utilizan celdas Unicode y controles VT comunes con la versión para PC. La visualización es de 4×8 píxeles por carácter, con 80 columnas y 30 filas. Es compatible con el cambio entre pantalla normal y pantalla alternativa, actualización sincronizada, 256 colores y especificación RGB. Los colores del LCD son rojo con 5 bits, verde con 6 bits y azul con 5 bits.

En este ejemplo se utiliza la versión VT de la [boxrig UI para LovyanGFX](./lovyangfx.md). El ESP-WROVER-KIT que se utilizó en las pruebas con el dispositivo real es un [producto fuera de producción](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). Al usarlo con otros modelos, modifique el proceso de inicialización de la pantalla y el cableado, y compruebe la capacidad de memoria. Para terminales de registro pequeños también existe una versión Compact de 8×13 píxeles.

## Comparar la imagen del dispositivo real en YouTube

Se ejecutó `notcurses-demo`, incluido en el paquete estándar de Ubuntu, sin argumentos, y se capturó la pantalla del ESP-WROVER-KIT conectado por Wi-Fi. Se puede comparar cómo varía la visualización de la misma escena según la presencia o ausencia de la función de enviar imágenes al terminal (Kitty graphics).

| Con Kitty graphics | Sin Kitty graphics |
| --- | --- |
| [![Reproducir la demostración dibujada con imágenes y texto en YouTube](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![Reproducir la demostración dibujada únicamente con celdas de texto en YouTube](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## Preparar

Se utiliza el ESP-WROVER-KIT equipado con PSRAM e ILI9341. Dado que los terminales de detección de la LCD y la microSD [comparten GPIO21](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html), retire la tarjeta.

Prepare PlatformIO, GNU Make, un compilador C y notcurses-demo en Linux. En Ubuntu, la demo se incluye en `notcurses-bin`. Cierre el monitor serie y ejecute el siguiente comando en la raíz del repositorio. El nombre del puerto se puede comprobar con `pio device list`. En un FTDI de doble puerto, seleccione el lado UART.

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

El programa de retransmisión no añade encabezados ni confirmaciones de recepción. También retransmite tal cual los caracteres de control que indican la reanudación y la interrupción de la transmisión (XON y XOFF).

## Si se prueba en ESP-IDF

El siguiente comando de programación es para Arduino. Si no se utiliza Arduino, desconecte ambos JP14 y sustituya únicamente el comando de programación por cualquiera de los siguientes.

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

Por favor, envíe la configuración de conexión de `wifi` a 115,200 bps. Para obtener la cantidad de datos en espera de recepción, en el ejemplo se habilita [`CONFIG_LWIP_SO_RCVBUF` de ESP-IDF](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189). `uart` cambiará a 2 Mbps después del arranque. Utilice un procedimiento sin control de flujo. Los ejemplos de medición de RTS/CTS y microSD son para Arduino.

## Conectar mediante Wi-Fi

Prepare una red LAN inalámbrica de 2,4 GHz compatible con ESP32. Si puede conectarse al ESP32 desde el PC, la conexión del PC puede ser por cable. Como la demostración acepta conexiones TCP sin realizar autenticación ni cifrado, úsela dentro de una red LAN confiable. La versión estándar para Wi-Fi no requiere ni modificación de la placa ni tarjeta SD.

Apaga la alimentación de la placa, desconecta el cable USB y retira ambos puenteadores de JP14. Vuelve a conectar el USB, enciende la placa y escribe con el siguiente comando.

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Pulsa y suelta EN. Cuando aparezca `Send SSID and password on two lines.`, envía el nombre de la red (SSID) y la contraseña en líneas separadas, terminadas en LF o CRLF. El ESP32 no devuelve lo que escribes y [guarda los datos de conexión en la RAM](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html). Vuelve a introducirlos después de reiniciar el dispositivo.

Al conectarse, en USB se mostrarán los argumentos de inicio del reenvío. En otra shell, sustituya la dirección del siguiente ejemplo por la dirección IPv4 que se haya mostrado. Confirme la respuesta con el primer comando y ejecute la demostración en el orden predeterminado con el siguiente comando.

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

Solo se puede conectar un dispositivo a la vez. La salida de la demostración y las respuestas del terminal se transmiten a través de TCP. USB se utiliza para la configuración y el diagnóstico. Por defecto, el PC no limita el intervalo de transmisión. En los ejemplos posteriores para serie, si reemplazas `"$port"` por `--tcp "$board" 8023`, podrás realizar grabación y reproducción incluso mediante Wi-Fi. `--rtscts` es exclusivo para serie.

## Mostrar la imagen de Kitty por Wi-Fi

Para probar también escenarios que utilizan imágenes, seleccione la [versión compatible con Kitty graphics](./lovyangfx.md#mostrar-imágenes-en-la-versión-vt). Con el mismo cableado que la versión Wi-Fi normal, ejecute el siguiente comando. Si utiliza ESP-IDF, sustituya el comando de escritura por `pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Conéctese siguiendo los [pasos de Wi-Fi](#conectar-mediante-wi-fi) y, en otra shell, configure la dirección que se muestra en `board`. El siguiente ejemplo es un `box` en el que se mueve la imagen del barco. Se fija la semilla del generador de números aleatorios y el tiempo de espera se reduce a 1/10. Si omite el último `b`, podrá ejecutar todas las escenas predeterminadas.

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

En la lista de resultados de ejecución, en los casos en que se muestre `SKIPPED`, la demostración omite el renderizado. Por ejemplo, la [versión DFSG de notcurses 3.0.7](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100) desactiva 6 escenas, como `eagle`, por motivos de distribución.

El ESP32 es el encargado de decodificar las imágenes y dibujarlas en la LCD. El límite máximo para el almacenamiento y la decodificación de imágenes es de 1 MiB cada uno. Se pueden registrar 8 imágenes y se pueden asignar 16 posiciones. La demostración representa el movimiento enviando repetidamente imágenes fijas. Un ejemplo de uso de la función de animación de Kitty es `BoxrigGraphics`.

La visualización en ESP-WROVER-KIT es una demostración técnica. Se trata de una única imagen RGBA de 320×240 píxeles, que ocupa aproximadamente 400 KiB durante la transferencia. También se puede probar mediante UART con `esp-wrover-kit-graphics-uart`. Utilice el [procedimiento sin control de flujo](#si-no-se-conecta-jp14) con JP14 desconectado. A 2 Mbps, enviar una sola imagen tarda aproximadamente 2 segundos, y también se limita la cantidad de datos enviados para evitar el desbordamiento de recepción.

## Conexión por serie

La velocidad de comunicación es de 2 Mbps. Configure los datos en 8 bits, sin paridad, y el bit de parada en 1 bit. Según la conexión del terminal de conmutación JP14 de la placa, escriba siguiendo uno de los siguientes procedimientos.

### Cuando se instala un conector de puente en JP14

En ESP-WROVER-KIT v4.1, además de la transmisión y recepción, se pueden utilizar las líneas de señal RTS y CTS. Mientras la recepción del ESP32 no pueda seguir el ritmo, la transmisión desde el PC se detiene y, cuando haya capacidad disponible, se reanuda. Esta es la control de flujo por hardware.

Apague la alimentación de la placa y desconecte el cable USB. Luego, instale los dos puenteadores en la misma orientación que en la [foto de JP14](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg). Deje sin modificar el puenteador de transmisión y recepción de JP2. Tal como se muestra en el [diagrama de circuito](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf), el CTS del ESP32 es GPIO13 y el RTS es GPIO15. Dado que [comparte terminales con JTAG](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins), JTAG no puede utilizarse al mismo tiempo.

Conecta el cable USB y enciende el dispositivo. Dado que RTS también se utiliza para [reinicio automático](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html), en esta configuración se entra en el modo de escritura mediante un botón. Mantén pulsado BOOT, pulsa EN y suéltalo. Después de 1 segundo, suelta BOOT.

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

Una vez completada la escritura, mantén cerrado el monitor serie y solo pulsa y suelta EN. Cuando aparezca el cursor en la esquina superior izquierda de la pantalla negra, inicia la demostración con el siguiente comando.

```sh
"$relay" "$port" --rtscts
```

Al especificar `--rtscts`, se realiza la transferencia sin fijar el intervalo de transmisión en el lado del PC. En los ejemplos de demostración, grabación y reproducción posteriores, también añada `--rtscts` inmediatamente después de `"$port"`.

### Si no se conecta JP14

Si se utiliza con el cableado estándar, se escribe con el siguiente comando.

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

Cuando aparezca el cursor en la esquina superior izquierda de la pantalla negra, ejecute el siguiente comando.

```sh
"$relay" "$port"
```

Para evitar el desbordamiento de recepción durante el renderizado, el volumen de transmisión desde el PC es, por defecto, de aproximadamente 80.000 bytes por segundo. Las respuestas desde el ESP32 llegan a la demostración incluso mientras esperan ser transmitidas.

## Seleccionar demo

Si se omite el comando, se ejecuta `notcurses-demo -c d` y se muestra `dragon`, en el que se extiende una curva roja. Al probar otras demostraciones, especifique el comando después de `--`. El siguiente ejemplo es `grid`, que dibuja una cuadrícula con colores.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

Incluso si se termina la retransmisión, en el ESP32 permanecen la pantalla y la posición del cursor. Cuando quieras empezar de nuevo desde el principio, termina la retransmisión y luego pulsa EN.

Al usar `--rate` en cada configuración, se puede especificar el volumen de datos transmitidos por segundo en un rango de 1 a 200,000 bytes. `--rate 0` es una especificación que desactiva el ajuste del intervalo de transmisión. Si en la LCD aparece `Terminal error` debido a un desbordamiento de recepción, etc., detén la retransmisión y reinicia la placa. En el siguiente ejemplo, el volumen de datos transmitidos se reduce a 40,000 bytes por segundo.

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## Comprobar que el ESP32 mantiene el estado del terminal

La siguiente prueba inicializa la pantalla del terminal. Ejecute el comando adecuado para el cableado cuando ningún otro programa esté utilizando el puerto.

| Conexión | Comando |
|---|---|
| Conectar JP14 | `make check-wrover-uart-rtscts PORT="$port"` |
| Conexión estándar | `make check-wrover-uart PORT="$port"` |

Antes de iniciar el retransmisor, escribe `ABCDE` en la posición 14 de la línea 7 desde el puerto serie. La posición del cursor que devuelve el ESP32 es la posición 19 de la línea 7, el tamaño del carácter es de 4×8 píxeles y la pantalla es de 320×240 píxeles. A continuación, inicia el retransmisor y consulta únicamente la posición del cursor. Si el programa recién iniciado también devuelve la posición 19 de la línea 7, esta verificación ha tenido éxito.

En el caso de conectar el JP14 y en las pruebas de la versión Wi-Fi, se consultan 8.192 veces la posición del cursor mientras se cambia sucesivamente la posición de escritura. En cada configuración, también se envían tres tipos de cadenas que contienen caracteres no incluidos y caracteres combinados. Si el contenido y el orden de las respuestas coinciden por completo, se considera un éxito.

## Comparar la respuesta de la versión para PC con la del terminal

Restablece la placa y, una vez que aparezca el cursor, ejecuta el siguiente comando. Con `--record` se registra la salida de PTY y con `--replies` las respuestas desde ESP32. Para cada destino de guardado, especifica un nombre de archivo nuevo.

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

Prepare el [entorno de compilación para Linux](../building.md) y haga que la versión para PC de boxrig lea la misma salida de PTY. Si todos los bytes de la respuesta coinciden, se mostrará `PASS`. No se pueden comparar registros sin respuesta. Verifique la visualización en el LCD en el dispositivo real.

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

En la versión compatible con imágenes, la respuesta a la consulta cambia. Por favor, compara los dos archivos obtenidos en la versión compatible con imágenes mediante el siguiente comando, en el que se haya establecido el mismo tamaño de imagen.

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

Para volver a mostrar en la LCD la salida registrada, reinicia la placa y luego ejecuta el siguiente comando. `--replay` envía la secuencia de bytes en orden y no reproduce el intervalo de tiempo original.

```sh
"$relay" "$port" --replay dragon.bin
```

## Medir el stack y el heap de la versión Wi-Fi

El margen de memoria al integrar la aplicación se puede comprobar en la versión Wi-Fi para medición. Con el mismo cableado que la versión normal, ejecute el siguiente comando. Si utiliza imágenes, cambie el nombre del entorno a `esp-wrover-kit-graphics-wifi-memory`.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Conéctese a la red siguiendo los mismos pasos que en la versión Wi-Fi normal. Como la primera conexión tras el inicio se utilizará para probar la demostración, esta vez omitiremos `make check-wrover-tcp`. Especifique la dirección en otro shell y ejecute la demostración.

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

Al cerrar correctamente la conexión TCP, se mostrarán en USB cuatro líneas que comienzan con `MEM`. Cada línea consta del momento en que se realizó la medición y de 10 valores en unidades de bytes.

| Orden numérico | Objeto de medición | Secuencia de valores |
| --- | --- | --- |
| 1–2 | Pila de tareas que ejecutan `setup()` y `loop()` de Arduino | Cantidad asignada, espacio libre mínimo desde el inicio hasta ese momento |
| 3–6 | Montón de RAM interna | Asignado, libre, libre mínimo, mayor área continua que se puede reservar |
| 7–10 | Montón de RAM externa (PSRAM) | El mismo orden que la RAM interna |

Una estimación del uso del stack es el valor obtenido restando [espacio libre mínimo](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t) del valor establecido. El heap se refiere a un área a la que se puede acceder en unidades de 1 byte. [Espacio libre mínimo del heap](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t) es la suma de los valores mínimos de cada área. El momento en que cada área alcanza su mínimo puede ser diferente.

Para comparar con la misma entrada, reinicia la placa base y luego reproduce el mismo registro con `--replay`. Si has guardado la salida USB en un archivo, puedes comprobar el orden de las líneas y la coherencia del espacio libre con `awk -f tests/performance/wrover/check-memory.awk usb.log`.

### Ejemplo de medición en ESP-WROVER-KIT

Se reprodujeron por Wi-Fi 124,177,974 bytes, que corresponden a las 25 partes completas de notcurses-demo 3.0.7, en un terminal de 80 caracteres por 30 líneas. Durante la inicialización del terminal y el primer renderizado, el espacio asignado del montón aumentó en 22,824 bytes en la RAM interna y en 283,008 bytes en la PSRAM.

El tamaño de pila configurado es de 8.192 bytes. En esta prueba se utilizaron como máximo aproximadamente 5.732 bytes, quedando 2.460 bytes libres. Todas las unidades de la tabla son bytes.

| Momento | Espacio libre mínimo en el stack | RAM interna asignada | RAM interna libre | RAM interna libre mínima | Área continua máxima de RAM interna |
| --- | ---: | ---: | ---: | ---: | ---: |
| `lcd` tras la inicialización del LCD | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| `terminal` tras el primer renderizado del terminal | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` esperando conexión TCP | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` tras el primer cierre | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| Momento | PSRAM asignado | PSRAM libre | PSRAM libre mínimo | Área continua máxima de PSRAM |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

Los valores del heap incluyen el consumo total del firmware, como el de Wi-Fi. La RAM estática reportada por PlatformIO fue de 49,644 bytes en la versión estándar y de 49,884 bytes en la versión de medición. Dado que la cantidad necesaria varía según la entrada y la configuración de la aplicación, también comprueba los datos que realmente uses.

### Ejemplo de medición de la versión compatible con imágenes

Se realizaron mediciones mediante Wi-Fi con Arduino ESP32 2.0.17 y LovyanGFX 1.3.1 en el ESP-WROVER-KIT. La versión habitual de Wi-Fi que utiliza imágenes consume 1.298.545 bytes de los 1.310.720 bytes de área de flash destinada a la aplicación. Esto supone un aumento de 107.736 bytes en comparación con el caso en que no se utilizan imágenes, quedando 12.175 bytes restantes. Al añadir funcionalidades, comprueba la configuración de área del dispositivo que utilices y el espacio libre tras la compilación.

La siguiente tabla corresponde a la versión Wi-Fi para medición y muestra los resultados de enviar cada entrada en la primera conexión tras el inicio. El espacio libre indica el valor mínimo tras el inicio en unidades de bytes. El tamaño de configuración del stack es de 8,192 bytes.

| Entrada | Cantidad enviada (bytes) | Tiempo necesario | Espacio libre en el stack | Espacio libre en RAM interna | Espacio libre en PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Solo `box` | 4,992,790 | 16.69 segundos | 2,524 | 162,468 | 3,866,983 |
| Total de 25 escenas de la versión upstream | 188,150,277 | 501.81 segundos | 2,492 | 160,796 | 3,043,703 |
| 16 imágenes RGBA de pantalla completa | 6,568,476 | 12.91 segundos | 5,964 | 164,112 | 3,289,479 |

En notcurses-demo 3.0.7 se especificó `-c -d 0.1`. En los 25 escenarios en total, las respuestas del terminal de 7,217 bytes coincidieron con las de la versión para PC, y se utilizaron 78,212,867 bytes para la transferencia y el control de imágenes. Como también hay [escenarios en los que el número de imágenes enviadas en video varía según la velocidad de ejecución](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10), no es posible comparar la velocidad de renderizado únicamente con el tiempo de duración de la demo.

En la prueba a pantalla completa, se envió una imagen sin comprimir de 320×240 píxeles con una franja vertical en movimiento sin tiempo de espera. Con una grabación a 30 fps, se revisaron 16 imágenes en orden. La mediana del intervalo entre visualizaciones fue de 0,80 segundos, y el promedio fue de aproximadamente 1,25 imágenes por segundo. Esto incluye la transferencia por Wi-Fi, la decodificación y el renderizado en la LCD. El volumen de transferencia varía cuando se cambia entre imágenes registradas o cuando se superponen imágenes pequeñas.

### Cuando se reduce el límite máximo de la cola

Con el mismo registro, también se realizaron mediciones en `esp-wrover-kit-notcurses-wifi-memory-small`. En esta configuración, se establecen en 1.024 bytes cada uno la cadena de caracteres de control, los hipervínculos y los datos destinados al host de `BoxrigConfig::limits`. La salida es de 4.096 bytes, y el límite máximo de eventos y solicitudes al host es de 4. En ambas configuraciones, no se guarda el historial de desplazamiento.

| Configuración | Aumento de RAM interna hasta el primer renderizado | Aumento de PSRAM | Espacio libre mínimo en el stack | Espacio libre mínimo en RAM interna | Espacio libre mínimo en PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Predeterminado | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| Pequeña capacidad | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

La cantidad de aumento hasta el primer renderizado es la diferencia entre los volúmenes asignados a `terminal` y `lcd`. En el caso de un volumen pequeño, la RAM interna y la PSRAM disminuyeron en total 6,712 bytes. En ambas configuraciones, la respuesta de 7,186 bytes coincidió con la de la versión para PC. Si se reduce el límite máximo, puede ocurrir que no se puedan recibir secuencias de control largas, o que aumenten los tiempos de espera de envío. Por favor, también verifica las respuestas con entradas reales.

## Cuando se mide la lectura de la microSD integrada mediante Wi-Fi

Esta prueba es opcional. Se aplica a un placa en la que, según el [conexión del ESP-WROVER-KIT v4.1](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins), se ha retirado la resistencia R167 y se ha desconectado el cable de detección de tarjeta de GPIO21. En una placa sin modificar, deje el slot vacío y utilice la versión estándar de Wi-Fi.

Retire ambos puenteadores de JP14, no utilice JTAG y, según el módulo instalado, verifique las [condiciones de pull-up de GPIO12 y GPIO13](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html). En este ejemplo, no se modifican los eFuse.

Con el siguiente comando se crea un archivo de medición de 4 MiB. Copie `build/tests/BOXRIG.BIN` a la raíz de una tarjeta en formato FAT. Inserte la tarjeta con el circuito impreso apagado.

```sh
make wrover-sd-sample
```

Comience primero con una configuración en la que el límite superior de [la transferencia de 4 bits de SDMMC](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html) esté establecido en 20 MHz. Encienda el dispositivo, realice la escritura y conéctese siguiendo los mismos pasos que en la versión estándar con Wi-Fi. Mientras mantiene abierto el monitor USB, ejecute `grid` en otro shell.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

En USB se muestran el nombre de identificación de la tarjeta, el ancho de transferencia, el límite de configuración y la frecuencia elegida por el controlador (`selected_khz`). Hay dos tipos de mediciones que se realizan de forma alternada con la recepción TCP. Primero, 1.024 lecturas consecutivas de 4 KiB cada una. Después, 4.096 lecturas de 8 bytes cada una desde posiciones diferentes. Cuando todo el contenido leído coincida, se muestran la velocidad efectiva de cada método, los tiempos de espera promedio y máximo, y `SD PASS errors=0`. Si la entrada es breve, ejecuta la demostración a continuación. Para volver a medir, es necesario reiniciar.

Tras el éxito a 20 MHz, en la tarjeta compatible se puede realizar la misma medición sustituyendo el nombre del entorno por `esp-wrover-kit-notcurses-wifi-sd40`. Incluso si se establece el límite en 40 MHz, la frecuencia de reloj seleccionada dependerá de la tarjeta. La demostración abre el archivo de medición en modo solo lectura y no formatea la tarjeta.

## Rango de visualización

En esta demostración no se utiliza la [función de añadir glifos de la versión VT](./lovyangfx.md#agregar-glifos), y se realiza el renderizado con los estándar de 4×8 píxeles. Los glifos preparados son ASCII, líneas, caracteres de bloque y patrones en braille. En ASCII se pueden usar simultáneamente negrita y cursiva. Los caracteres no incluidos se sustituyen por `?`, y se mantiene el ancho de columna de los caracteres de ancho completo. Tanto la versión compatible con imágenes como la versión de medición SD tienen el mismo tipo de letra integrado. No es compatible con glifos en japonés, emojis ni composición de caracteres complejos. La visualización en una configuración que no utiliza imágenes de Kitty depende de las representaciones alternativas del lado del programa.

Este ejemplo trata la visualización y la respuesta del terminal. No se transfieren las entradas del teclado del PC. En texto normal, se vuelve al inicio de la línea al saltar de línea, de acuerdo con la [configuración de PTY](https://man7.org/linux/man-pages/man3/termios.3.html). Si se envían datos binarios, cambia el PTY al modo raw en el programa iniciado.

Para introducir caracteres en un monitor serie normal, utilice [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
