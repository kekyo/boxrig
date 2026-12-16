# Mostrar el terminal de boxrig en la pantalla de LovyanGFX

[English](../../en/platforms/lovyangfx.md) · [العربية](../../ar/platforms/lovyangfx.md) · Español · [Français](../../fr/platforms/lovyangfx.md) · [हिन्दी](../../hi/platforms/lovyangfx.md) · [日本語](../../ja/platforms/lovyangfx.md) · [한국어](../../ko/platforms/lovyangfx.md) · [Português](../../pt/platforms/lovyangfx.md) · [Русский](../../ru/platforms/lovyangfx.md) · [简体中文](../../zh-CN/platforms/lovyangfx.md)

boxrig UI muestra el terminal en la pantalla de [LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1) inicializada por la aplicación. Se puede utilizar la misma API de renderizado en Arduino y ESP-IDF. Para la visualización de registros, elija la versión Compact. Para un terminal que se comunique bidireccionalmente con la aplicación, elija la versión VT.

| Uso | Versión Compacta | Versión VT |
| --- | --- | --- |
| Visualización | ASCII imprimible, 16 colores | UTF-8, 256 colores y especificación RGB, decoración de caracteres, pantalla alternativa |
| Celda estándar | 8×13 píxeles | 4×8 píxeles. Puede modificarse al inicializar |
| En caso de 320×240 píxeles | 40 caracteres × 18 líneas. Los 6 píxeles de la parte inferior están fuera del área de visualización | 80 caracteres × 30 líneas |
| Entrada/salida | Escritura de registros, control del cursor, borrado | Respuesta del terminal, teclas, pegado, foco, ratón |
| Configuración para Arduino | Valor predeterminado | `BOXRIG_VT=1` |
| Ejemplo de sketch | `BoxrigWrover` | `BoxrigVT`, [`BoxrigScroll`](#probar-las-operaciones-desde-el-monitor-serial), `BoxrigGraphics` |

En cualquier configuración se utiliza `#include <boxrig.h>`. Como el código fuente se compila junto con el boceto, puedes elegir las funciones para cada proyecto utilizando la misma biblioteca. Si utilizas [Kitty graphics](#mostrar-imágenes-en-la-versión-vt), activa tanto VT como el procesamiento de imágenes.

La versión Compacta muestra cada posición de símbolo que no sea ASCII con `?`. La versión VT interpreta el ancho de los caracteres compuestos y de ancho completo. Los glifos incluidos en la fuente incorporada son ASCII, líneas, bloques y patrones en braille. Los glifos necesarios pueden añadirse desde la aplicación.

## Preparar la pantalla

Como destino de renderizado se pasa un dispositivo en el que se pueda utilizar `lgfx::LGFXBase`, o una pantalla de memoria ya creada (`LGFX_Sprite`). Configure el cableado, los paneles, la velocidad de comunicación, la rotación y la retroiluminación siguiendo el [ejemplo de configuración de LovyanGFX](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino). La inicialización y la vida útil de la pantalla son gestionadas por la aplicación.

El archivo `WroverKit.h` del ejemplo es exclusivo para el ESP-WROVER-KIT utilizado en las pruebas con el dispositivo real. Esta placa [ha dejado de producirse](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). boxrig no recomienda la compra de un modelo específico. En el modelo que tengas, reemplaza el proceso de inicialización de la pantalla.

En la máquina de prueba, el GPIO21, que se utiliza para alternar entre los datos y los comandos de la LCD, se [comparte con el terminal de detección de microSD](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html). Por favor, inicie después de extraer la tarjeta. Si el GPIO21 está en LOW al iniciar, el ejemplo detendrá la inicialización.

## Ejecutar el ejemplo en Arduino IDE

1. Prepare el entorno de desarrollo para la placa objetivo en el gestor de placas.
2. Tras registrarla en el gestor de bibliotecas, busca `boxrig` e instálala junto con LovyanGFX, de la que depende. Si la incorporas manualmente, asegúrate de tener LovyanGFX 1.3.1 o posterior, obtén `boxrig-<version>-arduino.zip` desde [las versiones de boxrig](https://github.com/kekyo/boxrig/releases) y selecciona "Sketch" → "Incluir biblioteca" → "Instalar biblioteca en formato.ZIP".
3. Desde «Archivo» → «Ejemplos de bocetos», abre cualquiera de `BoxrigWrover`, `BoxrigVT` o `BoxrigGraphics`, comprueba la configuración de la pantalla y escribe.
4. `BoxrigGraphics`, al iniciarse, muestra un paisaje y animaciones. En los otros 2 ejemplos, se configura el monitor serie a 115,200 bps, con CR y LF como terminadores de línea, y se envía `Hello boxrig`. Aparecen caracteres en la posición del cursor del LCD. En la pantalla de inicio de `BoxrigVT` también se muestran `é` y `字`, a los que se ha añadido un glifo.

En ESP32, se escriben los argumentos del compilador en `build_opt.h`, que se encuentra en la misma carpeta que el sketch. No es necesario configurar Compact. Si solo se usa VT, se utiliza la primera línea. Si también se muestran imágenes, se utilizan ambas líneas. Cada ejemplo de sketch incluye la configuración necesaria.

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[En Arduino, como se compilan por separado el sketch y la biblioteca](https://docs.arduino.cc/arduino-cli/sketch-build-process/), los `#define` escritos únicamente en `.ino` no se transmiten a la biblioteca. Aplicar `build_opt.h` tanto a C como a C++ es una funcionalidad del [entorno de placa de Espressif](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt). En otros entornos, transmite el mismo valor a todo el proyecto mediante la configuración de PlatformIO que se muestra a continuación, entre otras opciones.

## Usar en PlatformIO

En el entorno de Arduino, se eligen las bibliotecas mediante [`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html) y las funcionalidades mediante `build_flags`. A continuación se muestra un ejemplo de uso de un VT con soporte para imágenes tras su publicación en PlatformIO Registry. Cambie `board` según la placa objetivo. PlatformIO también obtendrá LovyanGFX.

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

Si se utiliza ZIP, guárdelo como `boxrig.zip` directamente en la raíz del proyecto y cambie `lib_deps = file://boxrig.zip`. En Compact, omita `build_flags`. En VT que no utilice imágenes, especifique únicamente `-DBOXRIG_VT=1`. Al usar un ejemplo de esquema, copie `.ino` y los encabezados a `src/` y ejecute `pio run -e console -t upload`.

## Uso desde ESP-IDF

No se necesita Arduino. En `main/idf_component.yml` de la aplicación, especifique la etiqueta de la versión que desee utilizar. [IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies) obtendrá boxrig y LovyanGFX 1.3.1, y registrará los commits resueltos en `dependencies.lock`.

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

Si se ha añadido un nuevo manifiesto, ejecute `idf.py reconfigure`. El valor predeterminado es Compact. En `idf.py menuconfig`, vaya a «Component config» → «boxrig», seleccione VT e imagen, y ejecute `idf.py build`. También se puede especificar mediante [`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults) antes de la primera compilación.

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

En el entorno ESP-IDF de PlatformIO, especifique `src_dir = main` con `[platformio]` y elija `framework = espidf` en el entorno correspondiente. Puede utilizar el mismo manifiesto y el mismo archivo de configuración. No es necesario añadir LovyanGFX a `lib_deps`.

Al ejecutar el siguiente comando en la raíz del repositorio, se puede compilar el [proyecto PlatformIO](https://docs.platformio.org/en/latest/frameworks/espidf.html) para la máquina de validación. Al realizar la escritura, elige un entorno en el que quieras ejecutarlo y añade `-t upload`.

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

`lcd` muestra secuencialmente 54 pantallas en la versión Compact y emite los resultados leídos a 115,200 bps. `uart` es un terminal VT de 2 Mbps sin control de flujo. `wifi` es un terminal VT que recibe la configuración de conexión desde USB y espera en el puerto TCP 8023. En la máquina de verificación, se desconecta JP14 en ambos casos. Consulte el [ejemplo de notcurses-demo](https://github.com/kekyo/boxrig/blob/main/docs/ja/platforms/wrover-notcurses.md) para el procedimiento de comunicación.

## Crear un terminal

El siguiente ejemplo, en la versión Compact, deja los 26 píxeles de la parte superior de la pantalla para otra visualización. En Arduino también se pueden usar `print()` y `println()` de `Print`.

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    const uint8_t text[] = "\033[92m[OK]\033[0m Ready\r\n";
    if (logView.write(text, sizeof(text) - 1) != sizeof(text) - 1) return false;
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

El valor de retorno de `write(data, length)` es el número de bytes procesados. Incluso si UTF-8 o una secuencia de control se dividen en varias escrituras, se interpreta la continuación. Con `columns()` y `rows()` se pueden obtener el número de caracteres y el número de filas definidos.

| Elemento de `BoxrigConfig` | Valor predeterminado | Comportamiento |
| --- | --- | --- |
| `x`, `y` | 0, 0 | Se especifica en píxeles la distancia desde la esquina superior izquierda de la pantalla tras la rotación. |
| `columns`, `rows` | 0, 0 | El elemento 0 utiliza el número de caracteres que cabe en el ancho o altura restante. No se reescriben los píxeles fraccionarios. |
| `dma` | `true` | Se realiza el renderizado en otro búfer de fila durante la transferencia DMA. Si es `false`, se realiza una transferencia síncrona con uno solo. |
| `mergeGap` | 0 en Compact y 1 en VT | Se especifica el límite máximo de celdas sin cambios que se pueden incluir entre las secciones modificadas de la misma fila al enviarlas agrupadas. |
| `cellWidth`, `cellHeight` | 4, 8 | En la versión VT, se especifican el ancho y la altura de una celda en píxeles. Ambos deben ser 1 o más. |

Por ejemplo, al actualizar la primera y la tercera celda, si `mergeGap = 0`, se realizan 2 transferencias. Si `mergeGap = 1`, se envía todo en una sola transferencia, incluida la segunda celda. En el caso de que se añada un glifo o con dimensiones de celda distintas a las estándar, no se utiliza `mergeGap` porque el rango de cambios se dibuja de nuevo para cada línea.

## Re-renderizado y memoria

`draw()` refleja los cambios en la pantalla y devuelve después de completar la transferencia. Acceda a la pantalla y al terminal de forma secuencial. Cuando otro proceso dibuje en la misma área, llame a `draw()` después de `invalidate()`. Si desea rotar la pantalla o cambiar el tamaño del terminal, libere el terminal con `end()` y, a continuación, cree uno nuevo. Al crear uno nuevo, el contenido mostrado volverá al estado inicial.

| Valor de retorno de `begin()` | Significado |
| --- | --- |
| `BOXRIG_STATUS_OK` | El terminal está disponible. |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | Verifica la especificación del rango de visualización, el tamaño de la celda y la capacidad. |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | No hay suficiente memoria. |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | El tamaño especificado supera el límite máximo que se puede manejar. |
| `BOXRIG_STATUS_BUSY` | Ya se ha creado un terminal. |

En la versión Compacta de 40 caracteres por 18 líneas, la celda y la caché de renderizado son de 1.440 bytes cada una. En el búfer de línea RGB565, se utilizan caracteres × ancho de celda × altura de celda × 2 bytes por cada uno. Para la versión Compacta de 40 caracteres, son 8.320 bytes. Para la versión VT estándar de 80 caracteres, son 5.120 bytes. Además, se requieren información de gestión del terminal y memoria de LovyanGFX. Si no hay suficiente memoria, especifique `config.dma = false` o reduzca el número de caracteres.

En la versión VT, se pueden ajustar los siguientes límites mediante `BoxrigConfig::limits`. La cantidad que se reserva realmente varía según la entrada.

| Término | Valor predeterminado | Uso |
| --- | ---: | --- |
| `scrollbackRows` | 0 filas | Historial de desplazamiento de la pantalla normal |
| `controlStringBytes` | 4096 bytes o 5122 bytes en la versión con imágenes | Una cadena de control |
| `outputBytes` | 16 384 bytes | Total de respuestas del terminal y eventos de entrada |
| `hyperlinkBytes` | 4096 bytes | Tamaño combinado del destino del enlace y su identificador |
| `hostItems`, `hostPayloadBytes` | 16 elementos y 4096 bytes | Eventos y solicitudes para la aplicación |
| `clipboardBytes` | 0 bytes | 1 operación con el portapapeles |
| `notificationBytes`, `pendingNotifications` | 0 bytes, 0 | Datos de 1 notificación y número de notificaciones pendientes |

El historial de desplazamiento, el portapapeles y las notificaciones están desactivados con 0. Configure los dos elementos de las notificaciones al mismo tiempo. Para los demás elementos de la tabla, especifique un valor positivo. Establezca el límite de salida en un tamaño suficiente para contener una única respuesta o entrada. Las funciones omitidas en la compilación para integración, como la compresión del historial y los puntos de control, no podrán utilizarse incluso si se aumenta el espacio.

## Mostrar imágenes en la versión VT

Al utilizar [Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/), se pueden enviar imágenes RGB, RGBA y PNG al terminal. Es compatible con el registro y la visualización de imágenes, su eliminación, el orden de superposición, la transparencia, el zoom, el recorte, la posición relativa, la colocación mediante caracteres sustitutos Unicode y las animaciones. Utilice el método de envío de datos directamente al terminal. También es compatible con la compresión zlib. Las transferencias que hacen referencia a archivos del host o a memoria compartida no están permitidas.

La versión integrada de `boxrig/examples/BoxrigGraphics` incluye una demostración independiente. No se requieren fuentes externas, tarjeta SD ni red. En la esquina superior derecha aparece un marcador de color azul claro, en el centro un paisaje ampliado dos veces, y en la esquina inferior derecha un rectángulo que cambia entre rojo, verde y azul. La visualización en ESP-WROVER-KIT es una demostración técnica. La velocidad de reproducción del vídeo depende del volumen de transferencia y del rendimiento del dispositivo.

Si deseas probar desde el repositorio, obtén las bibliotecas necesarias con el siguiente comando y compila el entorno en el que las utilizarás.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

En Arduino, se especifican `BOXRIG_VT=1` y `BOXRIG_KITTY_GRAPHICS=1`. En ESP-IDF, se utilizan `CONFIG_BOXRIG_VT=y` y `CONFIG_BOXRIG_KITTY_GRAPHICS=y`.

Incluso en la versión compatible con imágenes, todos los valores predeterminados de los 6 elementos relacionados con las imágenes son 0. En este estado, no responde a las consultas de imágenes. Para habilitar las imágenes fijas, especifique un valor positivo para los primeros 4 elementos. En el siguiente ejemplo, se crea un terminal en la pantalla `display` ya inicializada con el mismo límite superior que en la demostración de Wi-Fi.

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| Configuración | Cantidad a restringir |
| --- | --- |
| `graphicsStorageBytes` | Número total de bytes de los píxeles RGBA de todas las imágenes que se conservan |
| `graphicsDecodeBytes` | Número de bytes que se pueden utilizar para la decodificación de una sola transferencia |
| `graphicsImages` | Número de imágenes que se pueden registrar |
| `graphicsPlacements` | Número de ubicaciones para las imágenes. Las posiciones de visualización generadas por los caracteres sustitutos se cuentan por separado |
| `graphicsAnimationBytes` | Número de bytes que se conservan para los fotogramas adicionales |
| `graphicsFrames` | Número de fotogramas adicionales |

Si se utilizan animaciones, especifique valores positivos también para los dos últimos elementos y [actualice la visualización incluso cuando no haya entrada](#actualizar-la-pantalla-de-la-versión-vt). Para la transferencia de imágenes, se utiliza una cadena de caracteres de control de hasta 5,122 bytes en total, que incluye el encabezado y los datos. Si `controlStringBytes` es menor que este valor cuando la imagen es válida, `begin()` devuelve `BOXRIG_STATUS_INVALID_ARGUMENT`.

Para mantener una única imagen de 320×240 píxeles, se necesitan 300 KiB independientemente del tamaño del archivo PNG. No se reservan de una sola vez los límites máximos al iniciar. Además de las imágenes registradas, se requieren datos en proceso de descodificación, un área de gestión de disposiciones y un búfer de renderizado. Si se registra una disposición virtual que utiliza caracteres sustitutos Unicode, en el dispositivo de validación, con 80 caracteres y 30 líneas, se utilizarán aproximadamente otros 338 KiB para la gestión. Para la respuesta en caso de superar el espacio y para el reemplazo de imágenes, consulta [Visualización de imágenes dentro del terminal](https://github.com/kekyo/boxrig/blob/main/docs/ja/reference/graphics.md).

## Rastrear el historial de desplazamiento en la versión VT y seleccionar caracteres

La función que guarda las líneas que han desplazado hacia arriba desde la pantalla y las muestra posteriormente se denomina desplazamiento hacia atrás. La visualización del historial y la selección de caracteres son funciones independientes. Por ejemplo, es posible copiar caracteres únicamente desde la pantalla actual sin guardar el historial.

### Elegir funciones durante la compilación

| Macro | Valor predeterminado | Funcionalidad disponible al establecerlo en 1 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | Cambio de la posición de visualización del historial de desplazamiento y barra de desplazamiento |
| `BOXRIG_LGFX_SELECTION` | 0 | Selección normal, selección rectangular, resaltado de resultados de búsqueda, copia en UTF-8 |

En PlatformIO, añada el siguiente [flag de compilación](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html) al entorno objetivo. Por favor, conserve únicamente la línea de la función que utilice.

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

En el Arduino IDE para ESP32, se escribe la línea que comienza con `-D` anterior en `build_opt.h`. En ESP-IDF, se especifica `CONFIG_BOXRIG_VT=y` y, según sea necesario, se añaden `CONFIG_BOXRIG_LGFX_SCROLLBACK=y` y `CONFIG_BOXRIG_LGFX_SELECTION=y`.

### Determinar el tamaño para cada terminal

En la `BoxrigConfig` que se pasa a `begin()`, se establece el límite máximo en función de la memoria disponible. Los siguientes valores son un ejemplo de configuración de `BoxrigScroll`.

```cpp
BoxrigConfig config;
config.limits.scrollbackRows = 12;
#if BOXRIG_LGFX_SCROLLBACK
config.scrollbarWidth = 4;
#endif
#if BOXRIG_LGFX_SELECTION
config.limits.selectionRows = 8;
config.limits.copyBytes = 256;
#endif
```

| Término | Valor predeterminado | Límite y comportamiento |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | Número de líneas que se conservan en la pantalla normal. Si es 0, no se guardan. El historial de desplazamiento de core se puede configurar incluso sin integrar una función de visualización |
| `scrollbarWidth` | 0 | Ancho que se reserva a la derecha del área de texto. Si es 0, no se muestra y tiene un máximo de 1 celda. Al determinar automáticamente el número de dígitos, se resta primero este ancho |
| `limits.selectionRows` | 0 | Número de líneas que se pueden seleccionar simultáneamente. Si es 0, el número de líneas de la pantalla es el límite máximo. Las líneas que se despliegan en múltiples filas se cuentan por separado |
| `limits.copyBytes` | 4,096 | Número de bytes del resultado de la copia, incluidos los saltos de línea. Si es 0, la copia se desactiva |

El área de gestión necesaria al ampliar una selección es el número máximo de líneas seleccionadas × `sizeof(boxrig_text_snapshot_row_range)`. Al deshacer la selección, se libera este área. Para la copia se requiere adicionalmente memoria para almacenar la cadena y la información de posición. Si el número de líneas o el número de bytes supera el límite, se devuelve `BOXRIG_STATUS_LIMIT_EXCEEDED`. La selección original se mantiene y no se devuelve la copia parcial.

### Cambiar la posición de visualización y la selección

En la siguiente tabla, `vt` es un terminal inicializado.

| Operación | Llamada |
| --- | --- |
| Moverse una línea hacia arriba o hacia abajo | `vt.scrollBy(1)`, `vt.scrollBy(-1)` |
| Moverse hasta la línea más antigua que se mantiene | `vt.scrollTo(vt.historyRows())` |
| Volver a la salida más reciente | `vt.scrollTo(0)` |
| Obtener el número de líneas desde la visualización más reciente | `vt.scrollOffset()` |

En la pantalla alternativa no se puede desplazarse por el historial de desplazamiento. Mientras se consulta el historial, el terminal sigue procesando la entrada y responde con la posición más reciente del cursor.

Inicia la selección con `vt.beginSelection(row, column)` y mueve el punto final con `vt.extendSelection(row, column)`. El origen de las filas y columnas es la esquina superior izquierda de la pantalla actual (fila 0, columna 0). Los caracteres del punto de inicio y del punto final también se incluyen en la selección. Con caracteres de ancho completo, al tocar cualquiera de las columnas se selecciona el carácter completo. Para una selección rectangular, establece el tercer argumento de `beginSelection` en `true`. También puedes desplazarte al historial de desplazamiento y luego especificar el punto final.

Si se pasa `boxrig_text_search_result` obtenido en la búsqueda de cadenas del core a `vt.selectMatch(result)`, se seleccionará el rango de coincidencia. La posición de visualización no cambia. Se puede deshacer con `vt.clearSelection()`. Si se modifican la posición de visualización o la selección, llame a `vt.draw()`. La selección se deshará cuando cambie el contenido de la línea seleccionada, cuando esta desaparezca del historial de desplazamiento, o cuando se cambie entre la pantalla normal y la pantalla alternativa.

La cadena obtenida con `vt.copySelection(&copy)` sigue siendo válida incluso después de deshacer la selección. En la selección normal, se unen los saltos de línea automáticos. En la selección rectangular, se conservan los espacios y cada línea se separa con LF. La aplicación puede elegir el destino de la copia. El siguiente ejemplo es el código para la salida en serie.

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### Probar las operaciones desde el monitor serial

Abre `BoxrigScroll` con ambas funciones habilitadas. En la configuración para el dispositivo de verificación del repositorio, se puede escribir con `pio run -e esp-wrover-kit-scroll -t upload`. Configura el monitor serie a 115,200 bps y envía `h`, `r` y `c` en ese orden. En el dispositivo de verificación, volverá al principio, seleccionará en forma cuadrada los números de línea `02`, `03` y `04`, y los mostrará divididos en 3 líneas.

Con `u` y `d` se avanza una línea a la vez, y con `l` se vuelve a la salida más reciente. `s` es la selección normal, `r` es la selección rectangular, `e` extiende la selección hasta la cuarta línea de la visualización actual, `c` copia y `x` cancela.

## Actualizar la pantalla de la versión VT

A `advanceTime(ms)` se le pasan milisegundos que aumentan de forma monótona a partir de un punto de origen, como el inicio del programa. Incluso cuando no se recibe entrada, si `nextDeadline(deadline)` devuelve `true`, se llama a `advanceTime(ms, &redraw)` en ese momento. Si `redraw` es verdadero, actualiza la visualización con `draw()`. El proceso de pasar la hora puede integrarse en el bucle de eventos de la aplicación.

- El parpadeo normal de los caracteres y el cursor en parpadeo cambian de visualización cada 500 milisegundos, mientras que el parpadeo rápido lo hace cada 150 milisegundos. Durante la actualización sincronizada, se suspende el renderizado y se reanuda tras una instrucción de finalización o al vencer el plazo.
- Es compatible con color claro, negrita, cursiva, inversión, ocultación, tachado y subrayado coloreado. El subrayado puede ser simple, doble, ondulado, de puntos o discontinuo. El cursor se puede elegir entre bloque, subrayado y barra vertical.
- Con un ancho de 4 píxeles, se aproxima el grosor de la línea o un ancho fraccionario. Por ejemplo, para `▕`, que llena la octava parte del extremo derecho, se utiliza 1 píxel. Al transferir a la LCD, el color se convierte a 5 bits para rojo, 6 bits para verde y 5 bits para azul.

### Agregar glifos

`BoxrigVT/SampleGlyphs.h` contiene ejemplos de dibujo de `e` con acento agudo, `é` y el carácter `字` de ancho de dos dígitos. Especifique `config.glyph = sample_glyph` antes de `begin()`. Si es necesario, pase los datos de la aplicación a `glyphContext` y manténgalos válidos hasta `end()`.

A la función se le pasan, mediante `boxrig_render_cell`, una columna UTF-8 que contiene caracteres de combinación, el número de bytes, el número de caracteres que ocupa y los atributos de los caracteres. La disposición de los píxeles es en orden de filas desde la esquina superior izquierda, con 1 byte por píxel. El ancho es el ancho de la celda multiplicado por el número de caracteres. Entre las áreas inicializadas con cero por la UI, establece en 1 los píxeles de los caracteres y devuelve `true`. Si devuelve `false`, dibuja con la fuente incorporada la posición del signo al inicio de la cadena pasada. Si no está incluida, la reemplaza por `?`. Incluso si se amplía o reduce el glifo incorporado para adaptarlo al tamaño de la celda, el número de caracteres que ocupa no cambia.

La cadena y el área de píxeles solo se pueden consultar durante la ejecución de la función. La liberación la realiza la UI. No modifique el terminal desde dentro de la función.

### Enviar respuesta y entrada del terminal

`drainOutput(stream)` envía las respuestas y la entrada del terminal en el orden en que se generan. `stream.write(data, length)` debe devolver el número de bytes que se pudieron enviar. Si es 0, devuelve `BOXRIG_STATUS_WOULD_BLOCK` dejando los datos no enviados. Se llama de nuevo cuando se vuelva a poder enviar. Incluso si `write()` solo procesa una parte de los datos recibidos, envía la salida y luego pasa únicamente la parte no procesada.

El dispositivo de entrada se inicializa en el lado de la aplicación. Los siguientes pasos se pueden probar incluso sin dispositivo. `vt` es un `Boxrig` ya inicializado. Para la entrada de teclas se utiliza el formato normal elegido por el destino de conexión o el formato del teclado Kitty.

```cpp
boxrig_key_event key{};
key.key = BOXRIG_KEY_UP;
vt.sendKey(key);
vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0});
vt.sendPaste({BOXRIG_PASTE_CHUNK, "hello", 5});
vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0});
vt.sendFocus(true);

boxrig_mouse_event tap{};
tap.button = BOXRIG_MOUSE_BUTTON_LEFT;
vt.sendPointer(12, 24, tap);
tap.action = BOXRIG_MOUSE_RELEASE;
vt.sendPointer(12, 24, tap);
```

Durante la transmisión real, comprueba cada valor de retorno. Si es `BOXRIG_STATUS_WOULD_BLOCK`, envía la salida y luego vuelve a intentar la misma operación. Separa cada fragmento para pegar mediante los límites de caracteres UTF-8. Para los informes de foco y ratón se requiere una solicitud del destino de conexión.

`sendPointer()` resta la posición de inicio de la visualización de las coordenadas de píxel tras la rotación y la divide por el tamaño de la celda para obtener la columna y la fila. Si está fuera del rango, devuelve `BOXRIG_STATUS_INVALID_ARGUMENT`. Si ya se conocen las coordenadas de píxel y de celda dentro del terminal, páselas a `sendMouse()`.

### Recibir eventos en la aplicación

Si se especifica una función en `config.hostObserver`, `drainOutput()` notificará solicitudes de cambio de timbre, título, directorio de trabajo, tamaño de pantalla, etc. Al pasar la siguiente configuración a `begin()`, se podrán registrar el número de timbres, el número de bytes del título y del directorio de trabajo, y el tamaño de pantalla solicitado.

```cpp
struct Observed {
    unsigned bells = 0;
    size_t titleBytes = 0;
    size_t directoryBytes = 0;
    boxrig_grid_size_request requested{};
};
static Observed state;
BoxrigConfig config;
config.hostContext = &state;
config.hostObserver = [](void *context, const boxrig_host_item &item) {
    auto &seen = *static_cast<Observed *>(context);
    switch (item.type) {
    case BOXRIG_HOST_ITEM_BELL: ++seen.bells; break;
    case BOXRIG_HOST_ITEM_TITLE: seen.titleBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_WORKING_DIRECTORY: seen.directoryBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_GRID_RESIZE: seen.requested = item.grid_resize; break;
    default: break;
    }
};
```

En `hostContext`, proporciona datos que sigan disponibles hasta la llamada a `end()`. El título (OSC 0, 1, 2) y el directorio de trabajo (OSC 7) ocupan `item.payload_length` bytes a partir de `item.payload`. Durante la llamada, copia la parte de la notificación que necesites. No modifiques el terminal. Si `request_id` vale 0, no hace falta responder. Para las solicitudes con un identificador distinto de 0, la UI completa la solicitud con `BOXRIG_HOST_REQUEST_UNAVAILABLE` aunque no se haya registrado ninguna función. No cambia el tamaño de la pantalla ni accede al portapapeles automáticamente.

El destino del enlace se puede verificar mediante `hyperlink_uri` y `hyperlink_uri_length` de `boxrig_cell_view` obtenidos con `boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)`. La UI no abre el enlace. Deje la eliminación, el cambio de tamaño y la extracción del rango modificado del core al que se hizo referencia con `terminal()` a cargo de la UI.

## Entorno verificado

Lo que se verificó en un dispositivo real fue el ESP-WROVER-KIT equipado con ILI9341. Se utilizaron LovyanGFX 1.3.1 y Arduino ESP32 2.0.17 o ESP-IDF 6.0. De acuerdo con la [configuración de LovyanGFX](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039), la escritura en la LCD se realiza a 40 MHz y la lectura a 20 MHz. Esta configuración supera las condiciones de funcionamiento del SPI de 4 hilos que se indican en la [sección 18.3.4 de la hoja de especificaciones del ILI9341](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243). A 80 MHz, la pantalla leída presentaba errores.

En la máquina de prueba, se confirmó que incluso con un `LGFX_Sprite` de 55×91 píxeles, los píxeles fuera del rango especificado no cambian. En ESP32-S3 y ESP8266, se ha verificado únicamente la compilación de los sketches que utilizan la pantalla de memoria en la versión Compact. La visualización en otros modelos y la posibilidad de utilizar DMA deben confirmarse según la configuración de cada modelo.

boxrig está bajo la licencia MIT. El glifo de 8×13 píxeles proviene de [X11 Misc Fixed de dominio público](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243). La versión integrada incluye [utf8proc](https://github.com/JuliaStrings/utf8proc), [libpng](https://github.com/pnggroup/libpng) y [zlib](https://github.com/madler/zlib), junto con sus respectivas licencias.
