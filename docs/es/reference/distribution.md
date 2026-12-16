# Distribución de aplicaciones que utilizan el SDK

[English](../../en/reference/distribution.md) · [العربية](../../ar/reference/distribution.md) · Español · [Français](../../fr/reference/distribution.md) · [हिन्दी](../../hi/reference/distribution.md) · [日本語](../../ja/reference/distribution.md) · [한국어](../../ko/reference/distribution.md) · [Português](../../pt/reference/distribution.md) · [Русский](../../ru/reference/distribution.md) · [简体中文](../../zh-CN/reference/distribution.md)

El paquete de distribución de una aplicación que incorpora boxrig varía según se utilice únicamente el core o se añadan la UI y PTY. En esta página, tras mostrar los SDK disponibles actualmente, se explican las dependencias en el momento del enlace y en el momento de la ejecución, los archivos incluidos por sistema operativo y la licencia. Para los pasos para crear un SDK, consulta [Compilación e instalación](../building.md). Para el primer ejemplo de uso, consulta [README para SDK](../../../README_pack.md).

## SDK y módulos actualmente disponibles

El SDK es un formato que permite instalar encabezados, bibliotecas, definiciones de pkg-config, ejemplos de uso y materiales de licencia en cualquier prefijo. No se trata de una descripción que indique que se puede descargar un archivo comprimido común que incluya todas las funciones.

| Configuración | Destino de instalación·nombre de pkg-config |
| --- | --- |
| Solo core estático | `install-core`. Vincular directamente usando el encabezado de configuración incluido y `libboxrig.a`. [Crear un SDK especificando funciones](../core-features.md#crear-un-sdk-especificando-funcionalidades) |
| Bibliotecas base 4 de la versión compartida para Linux | `install-shared-base`. `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| GTK de la versión compartida para Linux | `install-shared-gtk3`/`install-shared-gtk4`. Para ambas versiones, `install-shared`. `boxrig-gtk3`/`boxrig-gtk4` y las 4 bibliotecas básicas |
| GTK 3/4 | `install-gtk3`/`install-gtk4`, `boxrig-gtk3`/`boxrig-gtk4` |
| Wayland nativo | `install-wayland`, `boxrig-wayland` |
| Renderizador OpenGL común | `install-render-ogl`, `boxrig-render-ogl` |
| Componente OpenGL para X11/Wayland | `install-x11-opengl`/`install-wayland-opengl`, `boxrig-x11-ogl`/`boxrig-wayland-ogl` |
| core de Windows, componente estándar | `install-core-win32-{amd64,i686}`, `install-win32-{amd64,i686}`. `boxrig`, `boxrig-win32` |
| OpenGL de Windows | `install-win32-opengl-{amd64,i686}`. `boxrig-render-ogl`, `boxrig-win32-ogl` |
| D3D11 para Windows | `install-render-d3d11-{amd64,i686}`, `install-win32-d3d11-{amd64,i686}`. `boxrig-render-d3d11`, `boxrig-win32-d3d11` |

El objetivo install tradicional proporciona una biblioteca estática. Los objetivos de versión compartida para Linux y los paquetes de distribución también incluyen los `.so.0` de core, UI, session, POSIX, GTK3 y GTK4. Para OpenGL en Windows también existe una configuración con DLL y biblioteca de importación. La instalación actual de D3D11 es una biblioteca estática. Por favor, separa los prefijos para cada ABI objetivo.

## Dependencias en el enlace y en la ejecución

El encabezado se encuentra en `include/boxrig/`, la biblioteca y los archivos `.pc` en `lib/` y `lib/pkgconfig/`, los ejemplos de uso en `share/boxrig/examples/`, y los materiales de la licencia en `share/licenses/boxrig/`. Los ejemplos de uso incluidos varían según el módulo.

`.pc` calcula el prefijo a partir de su propia posición, por lo que se puede cambiar de directorio. Los seis `.pc` de la versión compartida de Linux permiten especificar la versión mediante `BOXRIG_VERSION`, y en los paquetes de distribución coinciden con la versión de distribución. Los demás `.pc` son `0.0.0`. En los enlaces para Windows, configura `PKG_CONFIG_LIBDIR` únicamente para el SDK objetivo, y no mezcles los `.pc` del Linux host.
Las dependencias adicionales para el enlace estático se obtienen con `pkg-config --static --libs`.

Incluso si se enlaza una biblioteca estática, las bibliotecas compartidas del sistema como GTK, Pango y Cairo no terminan incluidas en el archivo ejecutable. Las dependencias en tiempo de ejecución necesarias varían según la configuración elegida.

El core predeterminado incluye utf8proc, libpng y zlib. En las celdas pequeñas se omite utf8proc. Como libpng se utiliza para imágenes y zlib para la compresión de imágenes y del historial de desplazamiento, así como para los puntos de control, el destino del enlace varía según las funciones seleccionadas. [Licencia de terceros](#licencias-de-terceros-y-origen)

## Distribuir en Linux

Las dependencias de Unicode, PNG y compresión de core están incluidas en `libboxrig.a` y `libboxrig.so.0`, y los símbolos de codec no se publican desde la versión compartida. Si utiliza la versión compartida, coloque el `.so.0` de boxrig necesario en el mismo directorio. Configure ese directorio como ubicación de búsqueda de bibliotecas mediante RUNPATH de la aplicación, `LD_LIBRARY_PATH`, etc.
Las funciones `BOXRIG_PRIVATE_0` que no se encuentran en los encabezados públicos no deben usarse desde la aplicación, y las bibliotecas dentro del SDK deben estar alineadas en la misma versión. Las aplicaciones que usan la UI necesitan las bibliotecas compartidas seleccionadas, como X11, GTK, Wayland, Pango, Cairo, IBus, etc. Para OpenGL también se requieren EGL/GL del entorno objetivo y los controladores.

Para iniciar el terminal adjunto mediante URL se utiliza cardio, pero las aplicaciones integradas pueden elegir su propio procesamiento de host. No es necesario imponer todas las dependencias del terminal adjunto a una aplicación que solo utilice core.

Para el tratamiento de la licencia al distribuir, confirme la configuración que realmente utilizará de acuerdo con los [documentos de licencia de terceros auditados](../../../packaging/licenses/README_es.md). La utilización de una biblioteca compartida del sistema y el empaquetamiento o enlace estático de dicha biblioteca en sí implican condiciones de verificación diferentes. También puede consultar el [texto original de la LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html).

## Distribuir en Windows

Con el enlace estático estándar, no se requiere la DLL de boxrig en sí. Si se selecciona la configuración de DLL de OpenGL, se incluirán las DLL enlazadas y los tiempos de ejecución necesarios con el ABI correspondiente. Verifique las importaciones, incluidas las dependencias añadidas por el archivo ejecutable.

El terminal adjunto utiliza `boxrig_term_launcher.exe`, que se encuentra en la misma ubicación que `boxrig_term.exe`. Este lanzador sirve para iniciar procesos hijos en la demostración y no es un archivo obligatorio para todas las aplicaciones que utilizan el SDK.

DirectWrite, DWM, Direct3D y OpenGL son proporcionados por el SO y los controladores. No basta con colocar únicamente los archivos de boxrig para añadir estas funciones a un SO antiguo. Los requisitos necesarios para la transparencia del fondo y el renderizado por GPU se han dividido en [Compatibilidad por entorno](./platform-support.md).

## Elegir la versión incluida con ConPTY incluido en el SO

El valor predeterminado es `BOXRIG_WIN32_PTY_RUNTIME_SYSTEM`, que carga dinámicamente ConPTY incluido con el SO. En esta configuración, no se incluyen las DLL ni los archivos ejecutables de Microsoft.

| Selección | Acción |
| --- | --- |
| SYSTEM | Usar la versión incluida con el SO |
| PACKAGED_PREFERRED | Priorizar la versión incluida en el directorio especificado. En condiciones en las que los archivos o funciones objetivo no estén disponibles, volver a la versión incluida con el SO |
| PACKAGED_REQUIRED | Usar únicamente la versión incluida. En caso de fallo, no volver a la versión incluida con el SO |

PREFERRED no es una configuración que oculte todos los fallos. No realiza cambios para fallos como problemas de permisos o falta de recursos, ni para reiniciar un proceso hijo ya iniciado. La información sobre los candidatos a host que se muestra en el diagnóstico también se distingue de la prueba de que el proceso se ha iniciado realmente. Consulte [pty.h](../../../include/boxrig/win32/pty.h) para la definición de la configuración.

Cualquier `make conpty-runtime-assets` obtiene ConPTY 1.24.260710001 fijado en el Makefile y comprueba la coincidencia de SHA-256. `conpty.dll` se adapta al ABI de la aplicación, y `OpenConsole.exe` se adapta a la arquitectura del sistema operativo. Al distribuir, mantén las configuraciones de host necesarias para x86/x64/arm64 e incluye también `LICENSE.conpty.txt` y `NOTICE.conpty.md`.
[Paquete objetivo](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) y [versión upstream correspondiente](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0) son la fuente.

## Licencias de terceros y origen

boxrig está bajo la [Licencia MIT](../../../LICENSE). Las condiciones del código y los datos de terceros se mantienen en sus respectivos textos originales. En `share/licenses/boxrig/` del SDK se incluyen documentación sobre utf8proc, libpng, zlib, Unicode, Wayland por configuración, cardio, MinGW-w64, GCC, etc.

La URL de origen y el hash se encuentran en [sources.json](../../../packaging/licenses/sources.json). La descripción para cada configuración está en [documentación de licencias de terceros](../../../packaging/licenses/README_es.md). La [GCC Runtime Library Exception](https://www.gnu.org/licenses/gcc-exception-3.1.html) también está relacionada con la biblioteca de tiempo de ejecución de GCC. Si se distribuye con una cadena de herramientas de otra versión, compruébela contra el texto original de dicha versión.

## Función de distribución no proporcionada

El SDK se puede generar con el objetivo install de Makefile, y también se puede archivar con `build_package.sh`. La versión compartida para Linux tiene un SONAME y una versión de símbolos, pero no ofrece garantía de compatibilidad ABI entre versiones ni automatización de la comprobación de compatibilidad.

[Índice de documentación](../index.md)
