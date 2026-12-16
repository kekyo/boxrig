# Verificación durante el desarrollo

[English](../../en/development/testing.md) · [العربية](../../ar/development/testing.md) · Español · [Français](../../fr/development/testing.md) · [हिन्दी](../../hi/development/testing.md) · [日本語](../../ja/development/testing.md) · [한국어](../../ko/development/testing.md) · [Português](../../pt/development/testing.md) · [Русский](../../ru/development/testing.md) · [简体中文](../../zh-CN/development/testing.md)

Para quienes hayan modificado el código de boxrig o los ejemplos públicos, se explican los pasos para verificar los resultados del análisis, la visualización en pantalla, la entrada y el uso desde el SDK. En cada prueba se comprueban, respectivamente, las funciones del core, la visualización y el manejo de la UI, y la conexión a ejemplos de implementación de terminal. Para la integración de aplicaciones que utilicen la biblioteca, consulte la [Guía de compilación](../building.md).

## Preparar el entorno de pruebas

Prepare GCC para C99, Make, el paquete de desarrollo de GUI para Linux, MinGW para amd64/i686, Wine, Node.js y npm. Para las pruebas automáticas de la GUI también se requiere un entorno de ejecución adecuado al objetivo, como Xvfb, Weston, IBus, etc. Para compilar las pruebas AT-SPI de GTK, prepare un paquete de desarrollo con el que pueda obtener `atspi-2` y `gobject-2.0` mediante `pkg-config`. Para ejecutar las pruebas AT-SPI y Orca, también se necesitan el servicio de accesibilidad de D-Bus, Xvfb, Orca y `xdotool`.
En Ubuntu 24.04, asegúrese de tener disponibles `libatspi2.0-dev`, `libglib2.0-dev`, `at-spi2-core`, `dbus-daemon`, `orca`, `xvfb`, `xauth`, `xdotool`, `util-linux` y `bsdutils`. `dbus-run-session` está incluido en `dbus-daemon`, `setsid` está incluido en `util-linux`, y el `script` que inicia Orca dentro del terminal está incluido en `bsdutils`.
Las dependencias específicas de compilación se pueden consultar en [Compilación e instalación](../building.md), y las dependencias de npm se pueden verificar en [package.json de la herramienta de generación](../../../tools/codegen/package.json) y [package.json de Win32 P2](../../../tests/p2/win32/package.json).

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

Si no se dispone de los paquetes necesarios, se registran el nombre y el alcance en el que no se pueden ejecutar, y se instalan. La ausencia de entorno no impide que la prueba sea exitosa.

## Probar el procedimiento de distribución sin hacerlo público

`make test-release`, que forma parte de las pruebas globales, requiere Bash, Git, jq, zip, unzip y sha256sum. En el repositorio temporal se prueban la determinación de etiquetas, la coincidencia de 12 puntos, así como el fallo de distribución y la reejecución. No se utilizan permisos de escritura en GitHub ni claves privadas.

Para probar los sketches orientados a sistemas embebidos con Arduino CLI y PlatformIO, ejecuta `make test-arduino-consumers`.

Para las pruebas de ESP-IDF, se utiliza el ZIP generado siguiendo el [procedimiento de compilación](../building.md#generar-el-paquete-para-distribución). Se descomprime el ZIP en un repositorio temporal y se comprueba que, al incorporar boxrig a través de Git, también se obtiene LovyanGFX. Active el entorno de desarrollo de ESP-IDF y ejecute el siguiente comando.

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

Al probar con PlatformIO, cambie `idf` por `pio` al final. Si lo cambia por `examples`, podrá compilar los cuatro ejemplos de ESP-WROVER-KIT en el mismo ZIP.

## Análisis estático de C/C++

Las pruebas globales incluyen análisis estático con Cppcheck. Para usar la misma versión que en CI, ejecute `sudo apt install cppcheck` en Ubuntu 24.04.

En los ajustes de 64 bits para Linux y Win32, se analizan la biblioteca (`src/`) y los ejemplos (`examples/`, `docs/ja/step-by-step/`). Si hay errores, advertencias o observaciones sobre rendimiento y portabilidad, la prueba fallará.

Si dispone de Make y Cppcheck, puede ejecutar las mismas comprobaciones que en CI en la raíz del repositorio.

```sh
make test-cppcheck
```

## Ejecutar la prueba completa

Se ejecuta en la raíz del repositorio.

```sh
make -j1 test
```

Dado que incluye core, UI, renderizado, componentes de cada entorno, SDK, ejemplos públicos, herramientas de generación, etc., tarda tiempo. Para los objetivos nativos también se utilizan ASan/UBSan, y en Win32 hay elementos que deben verificarse con ambas ABI mediante Wine. Para evitar estados compartidos de la GUI y de Wine, utilice primero la ejecución secuencial.

La prueba P2 en un equipo Windows real se ejecuta por separado con `make test-p2-win32` después de haber completado [la preparación del equipo real](#preparar-un-equipo-físico-con-windows).

En entornos aislados que no cuentan con un bus de accesibilidad, solo para pruebas de GTK que no requieren conexión a tecnologías de asistencia se puede especificar `NO_AT_BRIDGE=1 GTK_A11Y=none`. `test-gtk3-atspi`, `test-gtk4-atspi`, `test-gtk3-orca` y `test-gtk4-orca` desactivan estas variables al iniciarse y se conectan al servicio de accesibilidad de D-Bus.

Para comprobar únicamente AT-SPI, ejecute lo siguiente. La prueba Orca verifica que, además de AT-SPI, el lector de pantalla lea en voz alta el texto del terminal.

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## Ejecutar por función

Durante la corrección, reproduce el problema en las pruebas correspondientes y, tras la corrección, confírmalo con las mismas condiciones. Por último, ejecuta las pruebas completas.

| Objetivo | target principal |
| --- | --- |
| Salto de línea, asignación de teclas y codificación de caracteres | `test-terminal-newline`, `test-terminal-key-mapping`, `test-terminal-codec` |
| Gancho de conversión de codificación de caracteres y SDK de distribución | `test-encoding-hooks`, `test-encoding-sdk`. Para las pruebas que utilizan convertidores externos reales, se especifica el código fuente de elder-terms. [Ejemplo de conexión](../encoding-hooks.md#migrar-conexiones-existentes) |
| Selección de funciones del núcleo, renderizado de celdas, tamaño del código y del montón, formato de guardado | `test-core-features`, `test-embedded-log`, `test-checkpoint-builds`. [Condiciones de medición](../core-features.md#tamaño-del-código-y-uso-de-memoria-por-configuración) |
| Parpadeo y decoración | `test-text-blink`, `test-cursor-style`, `test-selection-style` |
| Antecedentes y notificaciones | `test-background-layers`, `test-notification-dispatch`, `test-notification-samples` |
| GTK e IME | `test-ime-clause`, `test-gtk-ime-routing`, `test-gtk-ibus-direct` |
| fcitx 5 | `test-fcitx5`, `test-fcitx5-panels`, `test-fcitx5-auto` |
| fcitx 4 | `test-fcitx4`, `test-fcitx4-panels-core`, `test-fcitx4-panels-gtk`, `test-fcitx4-discovery` |
| Entrada Wayland | `test-wayland-input`, `test-wayland-candidates-startup` |
| Proceso de generación durante la compilación | `test-codegen` |
| Sincronización del primer renderizado de Win32 | `test-win32-first-frame-fence`, `test-win32-sample-first-frame-fence` |

Las dependencias y condiciones de ejecución de los *target* se definen en el [Makefile](../../../Makefile). Por favor, distinga entre los *target* que se limitan a compilar el archivo ejecutable y los *target* que llegan hasta el inicio del programa.

En las pruebas del demonio real, se utilizan Mozc, un servidor D-Bus y un servidor de visualización dedicados a las pruebas, así como el directorio de configuración. En un entorno Podman con las ramas 4 y 5 separadas, se pueden verificar los paquetes incluidos para Debian 13, Ubuntu 24.04 y Ubuntu 26.04. La configuración del IME del host y los diccionarios de usuario no se comparten.

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

También se pueden especificar `ubuntu2404` y `ubuntu2604` como primer argumento. El resultado se encuentra en `build/test-results/ime-distributions/`, donde se guardan la versión de paquete, los registros de las pruebas de entrada, así como las imágenes y videos del terminal adjunto. La serie 4 se verifica con la versión real 4.2.9.9, y en las pruebas de la serie 5 también se comprueba la selección de servicio compatible con la serie 4 y AUTO.

## Revisar el SDK y los ejemplos de uso en la documentación

A continuación se presentan una prueba para compilar ejemplos de uso a partir del SDK instalado, y una prueba para extraer y ejecutar código paso a paso. Se verifica que el ejemplo completo que corresponde al breve extracto del README pueda utilizarse únicamente con los encabezados públicos y la biblioteca.

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

La prueba del SDK genera ejemplos de uso a partir de encabezados públicos, bibliotecas e pkg-config instalados en un prefixo temporal. No basta con que haya tenido éxito únicamente bajo condiciones en las que, por casualidad, se vean los encabezados privados del árbol de fuentes.

La guía de la UI extrae el código del Markdown con el extractor existente y realiza hasta la compilación y la verificación de la pantalla e entrada. El [extractor](../../../tests/test_ui_guide.c) y el [Makefile de la guía](../../ja/step-by-step/Makefile) son el punto de conexión. Incluso si solo se modifican los documentos, se debe verificar esta conexión cuando se cambie el código extraído o las entradas de compilación.

## Ver GUI, vídeo y dispositivo físico

La prueba de pantalla se realiza verificando que se realice efectivamente el renderizado de los caracteres, colores, imágenes, selecciones y coordenadas esperados. Al crear o modificar una imagen maestra, asegúrese de que una persona revise la imagen y confirme que corresponde al contenido pretendido.

El parpadeo, la confirmación y cancelación del IME, el desplazamiento de las opciones, etc., también abarcan el comportamiento en el sentido temporal. En las pruebas de video existentes, se verifica el orden y los cambios de los fotogramas. No se utiliza una única imagen fija como prueba de que no hay parpadeo ni confirmaciones duplicadas.

## Comprobar el renderizado y las entradas/salidas de LovyanGFX

En PC, ejecute `make test-wrover-lcd test-lovyangfx test-lovyangfx-vt`. Los objetos de verificación son, en la versión Compact, los valores de coincidencia y el orden de desplazamiento de 54 pantallas RGB565. En la versión VT, los píxeles de la LCD simulada y las secuencias de bytes bidireccionales. Por favor, verifique también en el dispositivo real la reproducción real del color, el proceso de transferencia y el intervalo de parpadeo.

Ejecuta `esp-wrover-kit-boxrig-check` o [el `lcd` de ESP-IDF](../platforms/lovyangfx.md) en la máquina de verificación, y guarda los resultados de lectura a 115,200 bps. Compara los primeros 54 registros con `tests/lovyangfx/demo.rgb565`. El vídeo del LCD se corrige para que tenga 320×240 píxeles alineando las cuatro esquinas de la pantalla, a 30 fotogramas por segundo. El punto final del vídeo es el estado de espera justo después de mostrar la línea 24. La versión para Arduino se repite automáticamente, así que córtala antes de que vuelva a la pantalla inicial en la siguiente iteración.

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

`lines` del vídeo es el número de veces que ha cambiado el número de la última línea, y `complete` es el número de etapas en las que todos los colores de fondo de las líneas necesarias están alineados en orden. Asegúrate de que ambos valgan 24. `split_frames` es el número de fotogramas en los que números adyacentes parecían tener el mismo color de fondo. Si no es 0, compara lo que hay antes y después de esa zona para confirmar si se grabó durante la transferencia o si la visualización se mantiene corrupta hasta la siguiente etapa.

A continuación, inicie el [terminal VT de la versión Wi-Fi](../platforms/wrover-notcurses.md#conectar-mediante-wi-fi) y especifique la dirección IP que se muestre en `HOST`. En la prueba de parpadeo, grabe los 5 segundos posteriores a la ejecución de `blink.sh`. Se comprueba que el parpadeo normal y el cursor cambien al mismo tiempo, y que solo el parpadeo rápido cambie a intervalos cortos.

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

Comience la prueba de actualización sincrónica mostrando el cuadrado de la izquierda con `prepare`. Ejecute `exercise` aproximadamente 1 segundo después de comenzar la grabación, y grabe un total de 5 segundos. El cuadrado central enviado durante la actualización no será visible. Al finalizar la actualización, aparecerá el cuadrado de la derecha. La siguiente actualización es una prueba en la que se interrumpe sin enviar la instrucción de finalización. Cuando se supere el tiempo de espera del terminal, volverá al cuadrado de la izquierda.

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### Comprobar el desplazamiento y la selección en el historial de desplazamiento

Con `pio run -e esp-wrover-kit-scroll -t upload` se escribe [BoxrigScroll](../platforms/lovyangfx.md#probar-las-operaciones-desde-el-monitor-serial). Tras iniciar, comienza la grabación con las líneas 11 a 25 visibles. El siguiente script prueba el desplazamiento por historial, la selección normal, la selección rectangular, la copia y el límite máximo de líneas seleccionadas. Una vez que hayas comprobado la respuesta del dispositivo real con el primer comando, detén la grabación y ejecuta el segundo comando utilizando un vídeo en el que se hayan alineado las cuatro esquinas de la LCD.

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

En la inspección de vídeo se utiliza una imagen de 30 fotogramas por segundo y, en cada una de las 14 etapas de visualización, se comprueban los números de línea de las 15 líneas en total, la selección y la barra de desplazamiento. En cada etapa se requiere una coincidencia de al menos 10 fotogramas consecutivos. Solo al pasar a la siguiente etapa se permiten hasta 3 fotogramas de visualización en transición.

## Medir el tiempo de entrada y de renderizado con ESP-WROVER-KIT

Se ha completado la [preparación de la misma placa que la versión Wi-Fi](../platforms/wrover-notcurses.md), y se utiliza con JP14 y la tarjeta microSD desconectados. Para la reproducción con entradas fijas no es necesario conectarse a una red LAN inalámbrica. En el siguiente ejemplo, se envían 7 tipos de entradas a la placa mediante USB, y se mide el tiempo de procesamiento desde que finaliza la recepción hasta que se completa la última transferencia al LCD.

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# Una vez confirmado READY a 2000000 bps, cierra el monitor serial antes de la medición.
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

Para añadir una demostración, graba por separado `grid.raw`, `view.raw`, `qrcode.raw`, `box.raw` y `dragon.raw` desde el inicio de cada parte, y especifica el directorio de destino como segundo argumento de `cases.sh`. El límite por elemento es de 512 KiB.

En `profile`, cada par de mediciones usa el mismo firmware, una vez con las mediciones detalladas desactivadas (`off`) y otra con ellas activadas (`on`). El orden se alterna en cada par. Se descarta el primero y se analizan los 5 siguientes. Todos los tiempos de la tabla se expresan en microsegundos.

| Columna | Contenido |
| --- | --- |
| `median`, `min`, `max` | Mediana, valor mínimo y valor máximo cuando la medición detallada está desactivada |
| `on` | Mediana cuando la medición detallada está activada |
| `paired_delta` | Mediana de la diferencia entre `on` y `off` para cada par |

Si no se incluye la medición detallada, sustituya el nombre del entorno por `esp-wrover-kit-replay`. Las filas con la columna `mode` igual a `plain` corresponden a los resultados de la agregación de 5 ejecuciones, excluyendo la primera. Al cambiar la compilación, es posible que el tiempo necesario varíe incluso si se desactiva la medición. Utilice los tiempos por proceso para investigar la causa, y compruebe el efecto de la optimización comparando entre valores `plain` y reproduciendo el mismo registro en la versión normal de Wi-Fi.

### Comparar resultados de medición con entrada fija

Para el ESP-WROVER-KIT, con 80 dígitos × 30 líneas y escritura en LCD a 40 MHz, se compararon el estado anterior a la modificación (`35da31a`) y el posterior a la modificación (`3ff8c63`). Como entrada se proporcionó la misma secuencia de bytes en bloques de 4.096 bytes. La tabla muestra el valor mediano de `plain` al reproducir el inicio de cada demo. No se incluye el tiempo de transferencia por USB.

| Entrada | Número de bytes | Antes (ms) | Después (ms) | Factor de reducción |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| Suma de medianas | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

Al medir en detalle los mismos 5 casos, la suma del número de celdas examinadas durante el renderizado disminuyó de 159,146 a 90,507. El número de celdas enviadas al LCD es de 39,052 y el número de rectángulos es de 1,724, sin cambios. El tiempo de procesamiento tras el análisis de entrada, incluida la actualización de las líneas lógicas (`sync`), se redujo, en la suma de las medianas, de 505.255 ms a 211.534 ms.

Si se restan las mediciones de distintas compilaciones, puede ocurrir que la carga del proceso de medición se estime de forma excesiva. Por ejemplo, al probar `rules`, que dibuja líneas de guía y puntos de Braille, antes de la optimización, se tardaron 242.767 ms en `plain`. En el mismo firmware con mediciones detalladas, se obtuvieron 313.285 ms en `off` y 313.438 ms en `on`. La mediana de la diferencia entre conjuntos es de 0.159 ms.

### Reproducir el mismo registro mediante Wi-Fi

En la [versión Wi-Fi normal](../platforms/wrover-notcurses.md), se reprodujeron 124,177,974 bytes que contenían los 25 episodios completos de notcurses-demo 3.0.7. El inicio de la medición se produjo en el momento en que se inició la retransmisión desde el PC. Tras la reproducción, se consultó el estado del terminal y la posición del cursor, y se midió el tiempo transcurrido hasta recibir la última respuesta. En cada prueba se reinició la placa, y el orden de las pruebas se intercambió por grupos. El primer grupo corresponde a la versión anterior a los cambios.

| Configuración | 1.ª vez (s) | 2.ª vez (s) | 3.ª vez (s) | Mediana (s) | Velocidad efectiva en la mediana |
| --- | ---: | ---: | ---: | ---: | ---: |
| Antes del cambio | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| Después del cambio | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

Se redujo en 47.701 segundos (11.9 %) respecto al valor mediano, y la velocidad efectiva aumentó un 13.6 %. La velocidad efectiva es el valor obtenido al dividir el número de bytes de entrada entre el tiempo necesario. Incluye la comunicación TCP, el procesamiento del terminal y el renderizado en la LCD. La diferencia entre el valor mínimo y el máximo tras el cambio es de 20.175 segundos, por lo que en las mediciones que incluyen la comunicación persiste cierta variabilidad.

En los 6 casos, la respuesta de 7.186 bytes durante la reproducción coincidió con la versión para PC, y el cursor tras la reproducción se encontraba en la primera columna de la línea 30. Al ejecutar el cuerpo del demo tras el cambio, también se completaron los 25 segmentos en su totalidad. Dado que la cantidad de datos generados por el demo varía en cada ejecución, utilice el mismo registro para comparar las velocidades.

## Preparar un equipo físico con Windows

Prepare un PC amd64 con Windows 11, así como la GPU y el monitor que se utilizarán en las pruebas. En las pruebas de pantalla e entrada, el usuario debe iniciar sesión en la consola local y desbloquear el escritorio. Inicie el agente en ese escritorio de interacción. Para verificar la pantalla física, no utilice servicios de Windows ni sesiones dedicadas a RDP.

Se utiliza agent-rover 0.11.0 tanto en el controlador como en el dispositivo real. La sección de conexión predeterminada es `win11`. [Configuración de dependencias de Win32 P2](../../../tests/p2/win32/package.json) Se configura el destino de conexión a `.agent-rover` fuera del control de versiones.

```ini
[win11]
windows-test.example.invalid=<access-token>
```

El SDK busca primero en el directorio de trabajo. Si no encuentra el archivo o la sección que necesita, busca en el directorio personal. Al ejecutar P2 con npm, el directorio de trabajo es `tests/p2/win32/`. Consulta la [documentación de agent-rover sobre el archivo de conexión](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#接続設定ファイル). El puerto predeterminado es 39397 y los mensajes se transmiten sin cifrar. Usa una LAN o VPN que restrinja el origen de las conexiones. Evita que el token aparezca en los registros o en las grabaciones de pantalla. Consulta el [protocolo de comunicación de agent-rover](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#特徴).

Registra la compilación del SO, la GPU y el controlador, el factor de escala de la pantalla, la fuente y el IME que se utilizarán, y verifica que la ventana objetivo esté en primer plano y cuál es el destino real de la entrada. Una vez finalizada la preparación, ejecuta desde la raíz del repositorio.

```sh
make test-p2-win32
```

Si el dispositivo físico está en uso, se espera la conexión. Tras finalizar el cuerpo de prueba, se recuperan los process y el área temporal en posesión, se restablecen la pantalla, el focus, el pointer y la configuración modificados, y se libera la conexión. Registre los elementos que no pudieron verificarse debido a una desconexión o al bloqueo de la pantalla, junto con el motivo. Registre por separado los resultados de Wine, Windows real y dispositivo físico con GPU.

## Registrar fallos y tareas no realizadas

En el resultado se conservan el commit objetivo, el comando, el entorno, el código de salida, el registro, PASS/FAIL/SKIP y la razón. Se conservan tanto el primer fallo como el éxito de la reejecución, y no se considerará que el comportamiento inestable se haya eliminado únicamente con la reejecución.

Examinamos por separado las advertencias del compilador, las advertencias del entorno en tiempo de ejecución y los diagnósticos esperados mediante inyección de fallos. Verificamos si el fallo se debe a un cambio en el plan o a un problema en la implementación existente o en el entorno de ejecución, y, si es necesario, volvemos al plan. A partir del éxito de pruebas que simulan el entorno, no se infiere el éxito en servicios externos no conectados ni en sistemas operativos no utilizados.

[Índice de documentación](../index.md)
