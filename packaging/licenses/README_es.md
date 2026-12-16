# Licencias de boxrig y componentes de terceros

[English](./README.md) · [العربية](./README_ar.md) · Español · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

El código de boxrig en sí está bajo la licencia MIT. El texto completo se encuentra en `LICENSE`. A las bibliotecas incorporadas y a los datos generados les son aplicables sus respectivas declaraciones de derechos de autor y condiciones de distribución. Por favor, mantén el texto completo y las indicaciones correspondientes en los resultados que redistribuyas. Este directorio recopila de forma conjunta las indicaciones que se utilizan en cada configuración del SDK para el mismo SO. Si solo se utilizan bibliotecas individuales, no es necesario emplear todos los componentes que aparecen en la tabla.

## Código y datos integrados comunes

| Componente | Lugar de uso | Texto de la licencia |
| --- | --- | --- |
| [utf8proc](https://github.com/JuliaStrings/utf8proc) | Procesamiento de Unicode del núcleo | `utf8proc-LICENSE.md`. Texto completo que incluye MIT y la visualización de datos Unicode |
| [libpng](https://github.com/pnggroup/libpng) | Procesamiento de PNG del núcleo | `libpng-LICENSE`. Licencia de la Biblioteca de Referencia PNG |
| [zlib](https://github.com/madler/zlib) | Procesamiento de compresión del núcleo | `zlib-LICENSE` |
| [Unicode 18.0.0](https://www.unicode.org/Public/18.0.0/ucd/) | Tabla de límites de palabras de la UI | `Unicode-LICENSE.txt`. Licencia Unicode V3 |

Los agradecimientos al distribuir binarios de libpng y zlib no son obligatorios, pero el SDK incluye el texto correspondiente. Mantendremos tanto la visualización de los datos Unicode contenidos en utf8proc como la Licencia Unicode V3 de la UI. Esto no sustituye la licencia MIT de boxrig por la de estos archivos.

## Linux

Para Linux, se incluyen `cardio-LICENSE` de [cardio](https://github.com/kekyo/cardio), que se utiliza en el proceso de inicio de la URL de la demostración, así como `Wayland-protocols-COPYING` y `Wayland-protocols-NOTICES.md` del [protocolo Wayland](https://gitlab.freedesktop.org/wayland/wayland-protocols). En este último se conservan las indicaciones de derechos de autor y las condiciones de cada XML que sirvieron de base al código generado.

Utiliza bibliotecas compartidas del sistema como GTK 3, GTK 4, Pango, GLib/GObject/GIO, IBus, ATK y glibc. A estas bibliotecas y a su uso se aplica la LGPL. El texto completo se encuentra en `LGPL-2.1.txt`. Cairo se puede elegir entre LGPL 2.1 o MPL 1.1. En esta distribución se elige LGPL 2.1. Los enlaces de referencia son [GTK](https://docs.gtk.org/gtk4/), [Cairo](https://www.cairographics.org/) y [LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html).

El archivo ejecutable distribuido presupone una configuración que realiza enlaces dinámicos contra las bibliotecas compartidas presentes en el sistema del usuario. No impide el reemplazo por una versión modificada compatible con la interfaz, ni las modificaciones o el reverse engineering necesarios para verificar su funcionamiento. En caso de incluir las propias bibliotecas del sistema o de incorporarlas de forma estática, será necesario cumplir por separado con las condiciones de distribución, como la provisión del código fuente correspondiente o los medios de volver a enlazar.

## Windows y tiempo de ejecución de GCC

Para Windows, se incluye la representación del entorno de ejecución MinGW-w64 como `MinGW-w64-LICENSE.txt`. En cuanto al entorno de ejecución de GCC, se incluyen `GPL-3.0.txt` y `GCC-Runtime-Library-Exception.txt`. La demo en C++ para Linux también utiliza el entorno de ejecución de GCC. En una compilación que cumpla con la [cláusula de excepción de GCC](https://www.gnu.org/licenses/gcc-exception-3.1.html), se puede distribuir el propio código de boxrig tal cual, bajo MIT. Si se redistribuye la biblioteca del entorno de ejecución en sí, se deben cumplir condiciones como la provisión de los fuentes para dicha biblioteca. Consulte la [explicación de GCC](https://www.gnu.org/licenses/gcc-exception-3.1-faq.html).

La configuración habitual de Windows utiliza ConPTY incluido con el SO y no incluye el ejecutable de Microsoft. Si eliges la versión con ConPTY incluido, conserva `LICENSE.conpty.txt` y `NOTICE.conpty.md` junto con el ejecutable. El NOTICE principal también incluye información para otras configuraciones de Windows Terminal. Se aplica a [ConPTY 1.24.260710001](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) y a la correspondiente [Windows Terminal v1.24.11911.0](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0).

## Origen y uso a partir del código fuente

El texto fuente upstream copiado en `packaging/licenses/` del repositorio registra la URL de origen y el SHA-256 en `sources.json`. El texto fuente de MinGW-w64 corresponde al paquete de distribución upstream 11.0.1, y el de GCC al paquete de distribución upstream 13.2.0. Si se crea un paquete de distribución con una cadena de herramientas diferente, compruebe las condiciones de esa versión. La versión del código dependiente se puede consultar en las referencias de submodule del repositorio, y la versión de los datos generados se puede verificar en la información de origen de cada conjunto de datos.

Tanto si utiliza boxrig a través de un submodule como desde un ZIP de fuentes de GitHub, conserve las licencias que acompañan al código y a los datos dependientes. Al redistribuir el resultado, incluya la información de licencia correspondiente a la configuración utilizada. Al desinstalar parcialmente el SDK, mantenga la información de licencia que también utilizan otros módulos.
