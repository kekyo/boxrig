# Compilar e instalar

[English](../en/building.md) · [العربية](../ar/building.md) · Español · [Français](../fr/building.md) · [हिन्दी](../hi/building.md) · [日本語](../ja/building.md) · [한국어](../ko/building.md) · [Português](../pt/building.md) · [Русский](../ru/building.md) · [简体中文](../zh-CN/building.md)

Este es el procedimiento para compilar boxrig a partir del código fuente y preparar los encabezados y las bibliotecas que se utilizarán en la aplicación. Se basa en GCC y GNU Make en Linux, y para Windows se realiza una compilación cruzada con MinGW-w64.

Se utiliza boxrig core cuando se interpreta la salida del terminal sin usar la pantalla, o cuando se implementa el renderizado por uno mismo. Cuando se integra en una ventana existente, se añaden boxrig UI y las bibliotecas del entorno objetivo. En una configuración que se comunica con un shell, se necesitan además las bibliotecas de sesión y de PTY. Para saber cómo elegir, consulta [Configuración de las bibliotecas](../../README_es.md#estructura-de-la-biblioteca). Para el programa que se prueba tras la creación, consulta [Primeros pasos](./getting-started.md).

## Preparar el código fuente y las dependencias

```sh
git clone --recursive https://github.com/kekyo/boxrig.git
cd boxrig
```

Si vas a utilizar el código fuente ya obtenido, ejecuta `git submodule update --init` en la raíz del repositorio. El código fuente de las dependencias de versión fija se colocará en `deps/`. No es necesario modificar directamente el código externo.

Los principales entornos de desarrollo a los que hace referencia Makefile son los siguientes. Las condiciones de versión se basan en las definiciones de compilar de este árbol de fuentes. Instale en el sistema operativo los paquetes de desarrollo necesarios para la configuración que vaya a utilizar.

| Uso | Requisitos |
| --- | --- |
| Común | GCC, GNU Make, Git, pkg-config |
| X11 | Xlib, XComposite, XRender, XFixes, GLib/GIO |
| Renderizado de caracteres en Linux | Pango 1.50 o posterior, Cairo 1.18 o posterior, PangoCairo, PangoFT2, Fontconfig |
| GTK 3/4 | GTK 3.24 o posterior/GTK 4.14 o posterior, IBus 1.5.29 o posterior, cliente Wayland. En la configuración predeterminada compatible con GL, libepoxy |
| Wayland nativo | Cliente/servidor de Wayland 1.22 o posterior, xkbcommon 1.6 o posterior, IBus 1.5.29 o posterior, wayland-scanner, wayland-cursor |
| OpenGL | Paquetes de desarrollo para OpenGL y EGL. En la versión para Wayland también se utiliza wayland-egl |
| Windows | MinGW-w64 para amd64 e i686. En las partes de ejemplo escritas en C++ también se utiliza el g++ correspondiente |
| Generación de encabezados de configuración del SDK e información de licencia | Dependencias de desarrollo de Node.js, npm y [herramienta de generación](../../tools/codegen/package.json) |
| Generación de paquetes para distribución | Bash, tar, gzip, zip. Para múltiples targets de Linux, Podman y QEMU/binfmt |

El Makefile común también consulta las dependencias distintas del objetivo especificado al cargar la configuración. Incluso si no se enlazan interfaces de usuario innecesarias, puede aparecer un mensaje de falta de pkg-config. Primero, comprueba la configuración que se está introduciendo y el objetivo que se ha ejecutado.

El core predeterminado incluye utf8proc para el procesamiento de Unicode, libpng y zlib para imágenes PNG, e integra estos en `libboxrig.a`. Las aplicaciones que utilicen únicamente el core no necesitan enlazar con X11 ni con GTK. Consulte la tabla anterior para cada entorno las bibliotecas del sistema necesarias para compilar y ejecutar la UI.

Dado que la ruta directa de fcitx 5/4 utiliza la comunicación D-Bus de GLib/GIO, no se requiere el paquete de desarrollo para fcitx. En tiempo de ejecución, se necesitan el demonio y el motor de entrada de la generación que se utilice. Se ha verificado el funcionamiento en 5.1.7, 5.1.12, 5.1.19 y 4.2.9.9. Si se utiliza Mozc en Debian/Ubuntu, para la serie 5 se necesitan `fcitx5` y `fcitx5-mozc`, y para la serie 4, `fcitx` y `fcitx-mozc`.
Si se van a mostrar candidatos de sistema en X11 de la serie 4, también se debe instalar una interfaz de usuario como `fcitx-ui-classic`. Si se delega la entrada a GTK, también se debe instalar el módulo IME correspondiente para GTK. Para conocer el alcance de compatibilidad entre conexión directa y delegación, consulta [Entrada e IME](./input-ime.md).

Antes de instalar el SDK de Linux o Windows, prepare la herramienta que genera el encabezado de configuración, etc. Incluso si genera únicamente la versión para Windows con `./build_package.sh --target win32`, ejecute primero el siguiente comando.

```sh
npm ci --prefix tools/codegen
```

La definición de las extensiones de Wayland se genera a partir de la [wayland-protocols 1.50](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tags/1.50) fija. Los encabezados y archivos C generados se colocan en `build/` y no se incluyen en el SDK público.

## Compilar para Linux

Si se van a crear conjuntamente una biblioteca y una demostración para Linux, se ejecuta lo siguiente.

```sh
make native
```

Si se ejecuta únicamente `make`, se compilará tanto para Linux como para Windows en arquitecturas amd64/i686. Si no se utiliza Windows, especifique `native`.

| Resultado requerido | Comando | Destino principal de salida |
| --- | --- | --- |
| solo core | `make core` | `build/libboxrig.a` |
| Demo de GTK 3 | `make boxrig-term-gtk3` | `build/boxrig_term/gtk3/boxrig_term` |
| Demo de GTK 4 | `make boxrig-term-gtk4` | `build/boxrig_term/gtk4/boxrig_term` |
| Demo nativo de Wayland | `make boxrig-term-wayland` | `build/boxrig_term/wayland/boxrig_term` |
| Demo de X11 | `make build/boxrig_term/x11/boxrig_term` | Ruta idéntica |

La UI común, la comunicación y la conexión POSIX se encuentran en `build/libboxrig-ui.a`, `build/libboxrig-session.a` y `build/libboxrig-posix.a`, respectivamente. Las bibliotecas estáticas por entorno también se colocan en `build/`.

### Usar la biblioteca compartida de Linux

Las versiones compartidas de core, UI, session y POSIX se pueden crear e instalar con el siguiente comando.

```sh
make shared-base BUILD_DIR=/tmp/boxrig-build
make install-shared-base BUILD_DIR=/tmp/boxrig-build PREFIX="$HOME/.local"
pkg-config --cflags --libs boxrig-ui boxrig-posix
```

La ubicación de destino es `BUILD_DIR/shared/`. Si se omite el especificador, será `build/shared/`. Dado que se utilizan objetos PIC para la versión compartida, la ubicación de salida difiere de la de un compilado estático normal. En la ubicación de instalación se incluirán tanto la versión compartida como la estática. El SONAME de la versión compartida es `libboxrig.so.0`, entre otros. En la ubicación de distribución, incluya el `.so.0` de la biblioteca que utilice, así como la biblioteca boxrig que sea dependencia de este.
Se pueden cargar las dependencias de la misma carpeta, pero se requiere una configuración que haga que la aplicación busque dicha carpeta. Se utiliza la ruta de búsqueda de la biblioteca estándar, el RUNPATH de la aplicación o `LD_LIBRARY_PATH`.

Para `PREFIX`, `LIBDIR`, `INCLUDEDIR` y `PKGCONFIGDIR`, especifique rutas absolutas que no contengan espacios en blanco. Para el entorno de staging, puede utilizar `DESTDIR`. La información de pkg-config generada es una ruta relativa desde el directorio de instalación, por lo que seguirá estando disponible incluso si mueve todo el SDK. Si la coloca en una ubicación personalizada, añada ese `lib/pkgconfig` a `PKG_CONFIG_PATH`.
Si también se van a obtener las dependencias de la versión estática, se utiliza `pkg-config --static --libs`. Si la versión compartida se encuentra en el mismo lugar de búsqueda, para seleccionar el enlace estático también se requieren configuraciones en el compilador y el enlazador. La API pública son las funciones declaradas en los encabezados instalados. El símbolo `BOXRIG_PRIVATE_0` no se utiliza desde la aplicación. Las libpng, zlib y utf8proc incluidas no son públicas y son independientes de los codec utilizados por la aplicación o por GTK.

Si se van a utilizar los 15 tipos disponibles para Linux en la versión compartida, ejecute lo siguiente.

```sh
make shared
make install-shared PREFIX="$HOME/.local"
PKG_CONFIG_PATH="$HOME/.local/lib/pkgconfig" pkg-config --cflags --libs boxrig-x11-ogl
```

`make native` por sí solo genera la versión estática. Para la versión compartida, especifique `shared` anteriormente. El SDK de Linux del paquete de distribución incluye los siguientes 15 tipos de bibliotecas compartidas y estáticas en total. Los nombres de las tablas incluyen `lib` y `.so.0`. También se incluye el `.so` que se utiliza al enlazar.

| Uso | Nombre de la biblioteca |
| --- | --- |
| Básico | `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| Widgets GTK | `boxrig-gtk3`, `boxrig-gtk4` |
| X11, Wayland | `boxrig-x11`, `boxrig-wayland` |
| Renderizado OpenGL | `boxrig-render-ogl`, `boxrig-x11-ogl`, `boxrig-wayland-ogl` |
| Notificaciones y efectos de fondo | `boxrig-notification`, `boxrig-background-wayland`, `boxrig-background-gtk3`, `boxrig-background-gtk4` |

Si solo se utilizan algunas configuraciones, se especifica el siguiente objetivo. También se incluyen las bibliotecas dependientes de boxrig necesarias.

| Requisitos de configuración | compilar | instalar |
| --- | --- | --- |
| 4 tipos básicos | `shared-base` | `install-shared-base` |
| GTK3 o GTK4 | `shared-gtk3` o `shared-gtk4` | `install-shared-gtk3` o `install-shared-gtk4` |
| X11, Wayland | `shared-native` | `install-shared-native` |
| OpenGL y X11, Wayland | `shared-opengl` | `install-shared-opengl` |
| Notificaciones, efectos de fondo y X11, Wayland | `shared-effects` | `install-shared-effects` |

Con `GTK_OPENGL=0` también se puede seleccionar una configuración con solo Cairo para los widgets GTK. La versión del `.pc` que se genera se puede especificar con `BOXRIG_VERSION`. En los paquetes de distribución, será la versión obtenida por `screw-up`. El nombre de pkg-config es el mismo que el nombre de la biblioteca anterior. Para el enlace compartido se utiliza `pkg-config --cflags --libs`. Si también se desean obtener las dependencias necesarias para el enlace estático, se añade `--static`.

## Compilar de forma cruzada para Windows

```sh
make win32
```

Si solo se necesita uno, utilice `make win32-amd64` o `make win32-i686`. La biblioteca se genera en `build/win32/amd64/` o `build/win32/i686/`, y la demo del terminal se genera en `build/boxrig_term/win32/<arch>/`.

La conexión PTY normal utiliza ConPTY incluido con Windows. No es necesario obtener ConPTY desde NuGet para compilar ni para instalar el SDK estándar. Consulta [Estado de compatibilidad](./compatibility.md) para conocer los requisitos de ejecución en Windows.

## Generar el paquete para distribución

Para generar únicamente la [boxrig UI para Arduino y ESP-IDF](./platforms/lovyangfx.md), prepare Git, GNU Make, un compilador C, Node.js 22.12 o posterior, npm, npx y zip, y ejecute `./build_package.sh --target arduino`. En un único ZIP se incluirán core, la UI para LovyanGFX, ejemplos de sketch, las guías de uso en japonés e inglés, utf8proc, libpng, zlib y cada licencia. La selección de Compact, VT y Kitty graphics se realizará durante la compilación por parte del usuario.

Para probar la biblioteca desempaquetada en el host, ejecute `make test-arduino-package`. Si introduce el entorno de placa ESP32 de Espressif y LovyanGFX en la CLI de Arduino, y también prepara PlatformIO, podrá compilar las 3 configuraciones en cada entorno a partir del ZIP de distribución con `make test-arduino-consumers`. No se realizará la escritura en el dispositivo físico.

La versión para Linux se genera con contenedores de Podman por destino de distribución y por CPU. Los destinos son los siguientes 9 tipos. La versión para Windows se genera, como de costumbre, para amd64 e i686 con MinGW-w64 del host.

| Lugar de distribución | Versión | CPU |
| --- | --- | --- |
| Debian | 13（trixie） | x86_64、i686、arm64、armv7l、riscv64 |
| Ubuntu | 24.04 | x86_64、arm64 |
| Ubuntu | 26.04 | x86_64、arm64 |

El host requiere Podman, GNU Make, Git, tar, Node.js 22.12 o posterior, y npm y npx. Utilice una versión de Node.js que cumpla con [los requisitos de dependencias de la herramienta de generación](../../tools/codegen/package-lock.json). Para una CPU distinta de la del host, también es necesario registrar los controladores de QEMU y binfmt. Para más detalles, consulte [compilación para múltiples arquitecturas en Podman](https://docs.podman.io/en/v4.9.3/markdown/podman-build.1.html). Si también va a generar la versión para Windows, prepare el entorno de compilación cruzada mencionado anteriormente.

Primero se crea una imagen en la que se instalan las bibliotecas dependientes y, a continuación, se genera el paquete.

```sh
./prereq.sh
./build_package.sh
```

`prereq.sh` reutiliza la imagen ya creada. Si deseas actualizar las dependencias, vuelve a generarla con `./prereq.sh --force`. Para delimitar el alcance, especifica los mismos `--distro`, `--release` y `--arch` para ambos.

```sh
./prereq.sh --distro debian --arch i386,armhf,riscv64
./build_package.sh --target linux --distro debian --arch i386,armhf,riscv64 --jobs 8
```

Se pueden especificar varios filtros por separado, separados por comas. `amd64` se trata como `x86_64`, `i386` como `i686`, `aarch64` como `arm64` y `armhf` como `armv7l`. También se pueden especificar `13`, `noble` y `resolute` para las versiones, que corresponden respectivamente a `trixie`, `24.04` y `26.04`. Al añadir `--list-targets`, se puede consultar la lista de objetivos sin crear imágenes ni paquetes.

`build_package.sh` inicializa los submódulos necesarios. Salvo cuando se genere únicamente la versión para Windows, también ejecuta `npm ci`. La carpeta de salida es `artifacts/` directamente bajo el repositorio. Por defecto, genera 9 versiones para Linux, 2 versiones para Windows y 1 ZIP común para Arduino y ESP-IDF. El número de versión se obtiene ejecutando el [comando format de screw-up](https://github.com/kekyo/screw-up#format-command) con `npx --yes screw-up format -f -e '{version}'`.

| Nombre del archivo | Objetivo |
| --- | --- |
| `boxrig-<version>-linux-<distro>-<release>-<arch>.tar.gz` | SDK de Linux para la distribución y el CPU especificados |
| `boxrig-<version>-win32-amd64.zip` | Windows de 64 bits |
| `boxrig-<version>-win32-i686.zip` | Windows de 32 bits |
| `boxrig-<version>-arduino.zip` | Biblioteca de fuentes común para Arduino IDE, PlatformIO y ESP-IDF |

Por ejemplo, la versión x86_64 de Ubuntu 24.04 es `boxrig-0.1.0-linux-ubuntu-24.04-x86_64.tar.gz`. El nombre del directorio de descompresión tanto para la versión de Linux como para la de Windows también incluye el mismo número de versión. El ZIP para Arduino y ESP-IDF se descomprime en `boxrig/`. Esta carpeta también se puede utilizar como componente de ESP-IDF.
Para la versión de Linux, elija según la ubicación de distribución y el procesador indicados en el nombre del archivo.

Cada archivo de compresión de las versiones para Linux y Windows incluye el SDK del SO objetivo, la demo del terminal, el emisor, el README en inglés y el documento de licencia. El código fuente de los ejemplos de uso no se incluye. Consulta [examples/](../../examples/) del repositorio. Los documentos en japonés no se incluyen. Desde el README se puede acceder a la versión en japonés en la web. Las demo del terminal para Linux son `bin/boxrig_term_x11`, `boxrig_term_gtk3`, `boxrig_term_gtk4` y `boxrig_term_wayland`.
La versión para Windows incluye `bin/boxrig_term.exe` y el launcher.

Se procesan los objetivos en orden. `--jobs` es el número de procesos en paralelo de Make dentro de un único objetivo. El valor predeterminado es la variable de entorno `JOBS` y, si no se especifica, el número de núcleos de CPU del host. Solo después de que todos los objetivos seleccionados hayan tenido éxito se reemplaza el archivo comprimido con el mismo nombre. Si la imagen para el contenedor aún no se ha creado, se muestran los comandos necesarios de `prereq.sh` y se finaliza.

Si solo se va a generar la versión para Windows, se utiliza `./build_package.sh --target win32`. Si se va a generar la versión para Linux en el entorno de desarrollo del host, se utiliza `./build_package.sh --target native`. En este caso, el nombre es `boxrig-<version>-linux-<arch>.tar.gz`, donde `<arch>` es el resultado de `uname -m`.

La verificación de scripts sin compilar se ejecuta con `bash tests/check_package_scripts.sh`, y las pruebas completas con `make -j1 test`. La verificación de paquetes de las pruebas completas abarca las versiones para Linux y Windows del host.

## Instalar los módulos necesarios

Se especifica la ubicación de instalación con `PREFIX`. Si se desea probar sin escribir en el sistema, se puede especificar la carpeta `build/` del repositorio.

```sh
make install-gtk4 PREFIX="$PWD/build/sdk-gtk4"
```

| Configuración a utilizar | Objetivo de instalación | Nombre de pkg-config |
| --- | --- | --- |
| Solo la biblioteca estática del core | `install-core` | Especificar directamente `lib/libboxrig.a` |
| GTK 3 | `install-gtk3` | `boxrig-gtk3` |
| GTK 4 | `install-gtk4` | `boxrig-gtk4` |
| Wayland nativo | `install-wayland` | `boxrig-wayland` |
| API de renderizado OpenGL | `install-render-ogl` | `boxrig-render-ogl` |
| Componente X11 OpenGL | `install-x11-opengl` | `boxrig-x11-ogl` |
| Componente Wayland OpenGL | `install-wayland-opengl` | `boxrig-wayland-ogl` |
| Núcleo Win32 | `install-core-win32-amd64` | `boxrig` |
| UI estándar Win32 | `install-win32-amd64` | `boxrig-win32` |
| OpenGL para Win32 | `install-win32-opengl-amd64` | `boxrig-render-ogl`, `boxrig-win32-ogl` |
| API de renderizado Direct3D 11 | `install-render-d3d11-amd64` | `boxrig-render-d3d11` |
| Componente Direct3D 11 | `install-win32-d3d11-amd64` | `boxrig-win32-d3d11` |

La versión i686 para Windows reemplaza el final del destino por `i686`. Para arquitecturas diferentes, especifique otro directorio de instalación.

Las notificaciones y los efectos de fondo de GTK y Wayland también tienen otro objetivo de instalación. Al utilizarlos, consulta la [guía de fondos](./background.md) y los encabezados públicos. Las configuraciones independientes que no tienen un objetivo de instalación utilizan la biblioteca generada en el árbol de fuentes. Si deseas preparar de forma conjunta los SDK de los SO objetivo, utiliza el `build_package.sh` mencionado anteriormente.

## Enlazar desde la ubicación de instalación

Los encabezados públicos se colocan en `include/boxrig/`, la biblioteca en `lib/` y la información de pkg-config en `lib/pkgconfig/`.

```sh
export PKG_CONFIG_PATH="$PWD/build/sdk-gtk4/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
pkg-config --cflags --libs --static boxrig-gtk4
```

Los objetivos de instalación individuales anteriores colocan el archivo estático. Si añades `--static`, también podrás obtener las bibliotecas dependientes necesarias para el archivo. Si en Linux también vas a usar la versión compartida, elige `install-shared`. También se requiere el paquete de desarrollo de las bibliotecas del sistema que se muestra en el comando. Si en Ubuntu 24.04 enlazas dependencias estáticas como GTK, para resolver `libsystemd` especificado por D-Bus, también instala [`libsystemd-dev`](https://packages.ubuntu.com/noble/libsystemd-dev).

Para Windows, con el fin de no mezclar las bibliotecas del lado del host, se especifica únicamente la ubicación de instalación objetivo.

```sh
make install-win32-amd64 PREFIX="$PWD/build/sdk-win64"
PKG_CONFIG_LIBDIR="$PWD/build/sdk-win64/lib/pkgconfig" \
  pkg-config --cflags --libs --static boxrig-win32
```

Los ejemplos de uso para la instalación mediante `make install-*` varían según el módulo. En `share/boxrig/examples/` se colocan ejemplos ejecutables para Win32, encabezados para la barra de desplazamiento externa en cada entorno, etc. No se instalan todas las demostraciones.

Al enlazar estáticamente la interfaz de usuario de Win32, no se requieren DLL adicionales provenientes de boxrig. Tampoco se necesitan DLL ni EXE adicionales para ConPTY incluido con el SO. Sin embargo, si se selecciona una DLL de boxrig arbitraria, se incluirá dicha DLL. Cuando se utilice explícitamente la versión de ConPTY incluida, se requieren la DLL para la arquitectura objetivo, el host compatible con el SO y la indicación de la licencia. Consulte el [archivo de distribución de ConPTY](../../deps/conpty/README.md).

## Seleccionar función arbitraria

### Seleccionar funciones del núcleo

Con `make core` se puede generar la biblioteca estática del propio terminal. Las definiciones disponibles y los valores predeterminados se encuentran en el encabezado de configuración. El terminal predeterminado maneja Unicode y permite utilizar todas las funciones del terminal. [Encabezado de configuración](../../include/boxrig/config.h)

Por ejemplo, se puede compilar un terminal que utilice la representación Unicode y el control VT ampliado, omitiendo el procesamiento de imágenes y libpng.

```sh
make core BUILD_DIR=build/text-terminal CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
```

| Definición (el prefijo es `BOXRIG_FEATURE_`) | Contenido disponible |
| --- | --- |
| `ENCODING_HOOKS` | Con `1` se puede registrar un conversor externo de codificación de caracteres. El valor predeterminado es `1` para ambos formatos de celda. [Codificación de caracteres y bytes sin procesar](./terminal-io.md#codificación-de-caracteres-y-bytes-sin-procesar) |
| `KITTY_GRAPHICS` | Con `0` se pueden omitir el procesamiento de imágenes y libpng. |
| `TEXT_MONITOR`, `TEXT_RECOGNIZER` | Se puede seleccionar por separado la vigilancia de apariciones de cadenas y el reconocimiento de patrones. En la configuración Unicode, incluso si ambos se establecen en `0`, se puede utilizar la búsqueda normal. |
| `HISTORY_DEFLATE`, `CHECKPOINT` | Puede seleccionar por separado la compresión del historial de desplazamiento y el guardado y la restauración del estado del terminal. Si establece `0` para estos dos y para las imágenes, puede omitir zlib. El número de líneas del historial que se conservará se especifica mediante `scrollback_capacity` al generarlo. |
| `ALT_SCREEN` | Con `0`, solo se reserva la pantalla principal. |
| `EXTENDED_VT`, `LOG_CURSOR` | Con `EXTENDED_VT=0`, se obtiene una visualización de registro que utiliza retorno, salto de línea, retroceso, tabulador, desbordamiento, desplazamiento, 16 colores y eliminación de línea. Al añadir `LOG_CURSOR=1`, también se pueden utilizar el movimiento del cursor, el cambio de modo de visualización y la eliminación de la pantalla. |
| `COMPACT_CELLS` | Con `1`, se mantiene una celda con 1 byte de carácter ASCII y 4 bits cada uno para el color de primer plano y el de fondo. Si el carácter que se escribe en la celda está fuera del rango ASCII, se convierte en una columna de `?` por cada posición de signo. Para mostrar texto en varios idiomas o emojis, se utilizan las celdas Unicode predeterminadas. |

La celda pequeña está destinada al core de una sola pantalla sin historial de desplazamiento. Los valores predeterminados para imágenes, monitoreo y reconocimiento de caracteres, compresión del historial, puntos de control, pantalla alternativa y VT extendido serán `0`. En el lado del renderizado, se puede obtener el rango modificado con `boxrig_terminal_take_dirty()` y volver a leer cualquier celda con `boxrig_terminal_get_cell()`. Al cambiar el tamaño de la pantalla con la celda pequeña, quedará un área superpuesta con referencia al extremo superior izquierdo.

Al distribuir, especifique los mismos `BUILD_DIR` y `CPPFLAGS` que arriba e ejecute `make install-core`. En `boxrig/config.h` del destino de instalación se incluirán las configuraciones definitivas. Las aplicaciones que usen el SDK podrán determinar las API disponibles mediante este encabezado. El tamaño del código y de las constantes, así como el heap inicial, para cada configuración pueden compararse con el mismo controlador. [Valores medidos de la selección de funciones y del tamaño de core](./core-features.md#tamaño-del-código-y-uso-de-memoria-por-configuración)

Si se crea el SDK a partir del código fuente en el destino de distribución, se puede ejecutar `make package-codegen` en el host de compilación utilizando los mismos `CPPFLAGS`. Al incluir el archivo generado `$(BUILD_DIR)/generated/include/boxrig/config.h` y pasar esa ruta a Make en el destino de distribución mediante `BOXRIG_PREGENERATED_CONFIG`, la biblioteca y el SDK tendrán la misma configuración.

### Seleccionar el método de renderizado de la GUI

La compilación predeterminada de GTK incluye tanto Cairo como OpenGL. La configuración con solo Cairo se crea de la siguiente manera.

```sh
make GTK_OPENGL=0 boxrig-term-gtk3 boxrig-term-gtk4
```

Al especificar nuevamente `GTK_OPENGL=1`, se vuelve a la configuración compatible con GL. El valor predeterminado de la configuración de la biblioteca es Cairo, pero la demostración incluida da prioridad a GL. Distinga entre el método de integración en el compilar y el método de selección en tiempo de ejecución.

La demostración nativa de Wayland detecta libdecor 0.2 o posterior con el valor predeterminado `WAYLAND_LIBDECOR=auto`. `1` exige su instalación, y `0` no la utiliza. libdecor es una dependencia que se usa para decorar la demostración y no se incluye en el SDK normal de componentes de Wayland.

## Cuando se produce un fallo al compilar

El error de pkg-config comprueba la presencia y la versión del paquete de desarrollo especificado. Si no tienes un compilador para Windows, instala MinGW-w64 o especifica únicamente el objetivo Linux.

La compilación trata las advertencias como errores. Antes de continuar desactivando las advertencias, verifica el compilador que estás utilizando, las versiones de las dependencias y los comandos que ejecutaste. También asegúrate de no mezclar los archivos del árbol de fuentes con los encabezados de otro SDK.

[Volver al índice de la documentación](./index.md)
