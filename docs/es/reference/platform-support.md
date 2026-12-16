# Compatibilidad por entorno y alcance de verificación

[English](../../en/reference/platform-support.md) · [العربية](../../ar/reference/platform-support.md) · Español · [Français](../../fr/reference/platform-support.md) · [हिन्दी](../../hi/reference/platform-support.md) · [日本語](../../ja/reference/platform-support.md) · [한국어](../../ko/reference/platform-support.md) · [Português](../../pt/reference/platform-support.md) · [Русский](../../ru/reference/platform-support.md) · [简体中文](../../zh-CN/reference/platform-support.md)

La configuración que interpreta la salida del terminal únicamente con boxrig core, la configuración que muestra en boxrig UI y la configuración que ejecuta un shell mediante PTY presentan, cada una, condiciones de entorno distintas. En esta tabla puede consultar el SO necesario y las funciones de renderizado e entrada según la configuración que utilice. Para obtener una visión general de las funciones, consulte [Estado de compatibilidad](../compatibility.md). Para los pasos de integración, consulte [Guía por entorno](../index.md#integrar-boxrig-en-una-aplicación).

Se muestran por separado las condiciones de uso en el código y la forma de comprobar dicha funcionalidad. La posibilidad de utilizar realmente la visualización y la entrada también depende de las funciones del destino de conexión, del sistema operativo y del controlador.

## Requisitos de core, UI y PTY

| Capa | Requisitos | Método principal de verificación |
| --- | --- | --- |
| core | C99, biblioteca estándar de C. Las dependencias de Unicode, PNG y compresión se incluyen en la biblioteca estática | prueba del core portable |
| UI común | core. No se requiere un sistema de ventanas específico | pruebas unitarias de modelo, entrada, disposición y reloj |
| UI por entorno | biblioteca de renderizado e entrada de la sección siguiente | pruebas de componentes, SDK y pantalla |
| PTY POSIX | PTY POSIX y E/S no bloqueante | pruebas de sesión y proceso hijo |
| PTY de Win32 | Entorno de ejecución que proporciona ConPTY | Pruebas separando las versiones incluidas con el SO de las versiones empaquetadas |

Consulte el método de [compilar y configurar](../building.md) para la compilación, y [sesión](../sessions.md) para la conexión del canal de comunicación.

## Linux y cada frontend

| Configuración | Condiciones de compilar y conectar | Método principal de verificación |
| --- | --- | --- |
| X11 | Xlib, Pango 1.50 o superior, Cairo 1.18 o superior, IBus 1.5.29 o superior | Pruebas de renderizado, entrada y portapapeles con Xvfb |
| GTK 3 | GTK 3.24 o superior, Pango, Cairo e IBus comunes | Pruebas de SDK de widgets GDK X11/Wayland, Cairo/OpenGL |
| GTK 4 | GTK 4.14 o superior, Pango, Cairo e IBus comunes | Pruebas de SDK de widgets GDK X11/Wayland, Cairo/OpenGL |
| Wayland nativo | wayland-client 1.22 o superior, xkbcommon 1.6 o superior, Pango, Cairo, IBus | Pruebas de renderizado e entrada en Weston, y pruebas de protocolo en un servidor simulado |
| OpenGL | OpenGL 3.3 core o OpenGL ES 3.0. GTK usa libepoxy. X11/Wayland usa EGL, etc. | Pruebas de renderizado con GL de software. La GPU y los controladores deben verificarse según el entorno de uso |

La compilación de Wayland utiliza XML fijo de wayland-protocols 1.50. wayland-server es para pruebas. xdg-shell y los adornos de ventana, así como cualquier libdecor 0.2 o superior, se utilizan en el lado del terminal adjunto que tiene una ventana de nivel superior.

Los componentes nativos de Wayland requieren `wl_compositor`, `wl_shm` y `wl_subcompositor`. Si no están presentes en el momento de la generación, no se pueden utilizar. Si se pierden durante el funcionamiento, se tratará como un estado de conexión fatal. Para el teclado y el puntero se necesita seat, para el IME text-input-v3, y para el copiado se requieren por separado los protocolos data-device/primary-selection correspondientes.
viewporter y fractional-scale se combinan para admitir escalas fraccionarias. En configuraciones que no cuentan con los protocolos necesarios, no se puede utilizar esa funcionalidad.

En la versión 2 de la interfaz de text-input-v3 se manejan los atributos de sílaba, mientras que en la versión 1 se maneja el texto de preedición convencional. Incluso si solo se actualiza la definición del protocolo, no aumentarán las funciones que no estén disponibles en el destino de conexión. Consulte [el protocolo original](https://github.com/wayland-mirror/wayland-protocols/blob/1.50/unstable/text-input/text-input-unstable-v3.xml) y [los procedimientos de integración](../platforms/wayland.md). No es compatible con touch, DnD, ni con el portapapeles de HTML e imágenes.

## Condición por capas de Windows

| Funcionalidad | Condición en el código | Método principal de verificación |
| --- | --- | --- |
| core de i686, UI común y fundamentos de comunicación | Basado en Windows 2000. `_WIN32_WINNT=0x0500`, PE 5.0 | Auditoría de importación de los resultados y pruebas funcionales de core, UI común y sesión |
| mismas partes fundamentales de amd64 | Basado en Windows XP x64. `_WIN32_WINNT=0x0502`, PE 5.2 | Auditoría de importación de los resultados y pruebas funcionales de core, UI común y sesión |
| UI estándar de Win32 | Vista SP2+ Platform Update, o DirectWrite a partir de Windows 7 | Prueba de funcionalidad y renderizado de Wine. El Windows real se verificará por separado en la prueba P2 |
| Subventana de OpenGL | Además de los requisitos para el renderizado básico de caracteres, OpenGL 3.3 core o la extensión WGL ES correspondiente con ES 3.0 | Verificar las capacidades de GPU, ICD y formato de píxeles en el momento de la generación |
| Renderizador D3D11 | Direct2D 1.1 a partir de Windows 7 SP1+Platform Update, dispositivo compatible con BGRA | Prueba independiente del renderizador |
| Componente D3D11 | HWND swapchain requiere DXGI 1.2. Para composición alfa se requiere DirectComposition a partir de Windows 8 | Prueba del componente y SDK. La composición final debe verificarse en un dispositivo físico |
| ConPTY incluido en el SO | Windows 10 1809 en adelante | Se resuelve dinámicamente. Si no está disponible, no se puede utilizar |
| fondo del sistema | Windows 11 build 22621 en adelante | Consultar la capacidad de los efectos de fondo en tiempo de ejecución |

La parte básica para Windows 2000 no incluye la UI nativa ni ConPTY. Si no existe la nueva API de fallback de fuentes de DirectWrite, se utiliza la factory básica y la lista de fuentes. La nueva API de DPI también cuenta con una ruta alternativa en tiempo de ejecución. Dado que DirectComposition tampoco se proporciona en [Windows 7 Platform Update](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7), se separan las condiciones de renderizado de D3D11 y del alfa de fondo.

La ABI básica es `make test-win32-core-artifacts test-win32-ui-artifacts`, y audita el formato de los artefactos y las importaciones. La auditoría de importaciones y la ejecución con Wine por sí solas no equivalen a haber verificado el funcionamiento en cada sistema operativo antiguo. Para la elección entre ConPTY incluido con el SO y la versión empaquetada, consulta las [condiciones de distribución](./distribution.md).

## Modo de renderizado y transparencia y efectos de fondo

| Configuración | Alfa solo de fondo | Desenfoque del SO, etc. |
| --- | --- | --- |
| X11 | Se requiere un visual ARGB y un compositor | Requisitos para el gestor de ventanas correspondiente |
| GTK | Depende del destino de renderizado de GDK y del compositor | Cualquier proveedor. Las conexiones para GTK 4 Wayland tienen condiciones adicionales |
| Wayland nativo | El compositor sintetiza el alfa de la superficie | Se requiere el protocolo de efectos de fondo correspondiente |
| Renderizado estándar de Win32 | Se requieren condiciones como renderizado con DirectWrite compatible con alfa y hijos anidados | Se requiere compatibilidad con DWM y el SO objetivo |
| OpenGL de Win32 | Depende del formato de píxeles de WGL y de la composición final de ventanas | Lo mismo |
| D3D11 de Win32 | Depende de la composición swapchain y de DirectComposition | Lo mismo |

Solo establecer el alpha en un color no garantiza que se vea el escritorio situado detrás. Es una función distinta a la transparencia de toda la ventana que contiene texto. Los requisitos y el estado real se explican en [Fondo](../background.md) y [Modo de renderizado](../renderers.md). El resultado de que la API tenga éxito en Wine no se considera igual a la composición final en Windows.

## IME, notificaciones, portapapeles y accesibilidad

### Ruta del IME

| Ruta | Cadena periférica y edición | Condiciones y restricciones |
| --- | --- | --- |
| GTK 3/4 | Referencia al documento y sustitución por el propietario de sincronización | La API de GTK 3 no pasa el anchor seleccionado |
| GTK 4＋módulo IBus normal | Igual que arriba | En la ruta de widget propia de IBus 1.5.29-rc2, el anchor no llega al motor |
| IBus directo | Pasa cursor y anchor, y muestra las opciones dentro del terminal | Se requiere conexión a IBus |
| fcitx 5 directo | cursor y anchor, sustitución sincronizada, texto de preedición con decoración, opciones de página | Conexión a una instancia en ejecución de la serie 5. Hasta recibir notificaciones de opciones, no se ha verificado la visualización CLIENT |
| fcitx 4 directo | panel de cadenas que incluye cursor y ancla, sustitución sincronizada y texto de preedición | Opera las opciones con el teclado. En la visualización SYSTEM se utiliza texto de preedición con decoración |
| native Wayland text-input-v3 | Trata la eliminación y la confirmación como una sola sustitución | Se requiere el protocolo de destino |
| XIM | Proporciona edición por contexto y por carácter al servidor correspondiente | No se puede utilizar si el servidor no expone la capacidad de conversión de cadenas |
| Win32 | DOCUMENTFEED, retransformación de la cadena seleccionada | La confirmación normal del IME se envía a PTY. No se produce el cambio con solo un propietario de sincronización común |

Si la aplicación no registra un documento, envía el carácter de confirmación normal al PTY. En GTK/Wayland/XIM compatibles que solo exponen el contexto, rechaza la eliminación del documento y no envía la confirmación siguiente al PTY. Para la edición es necesario registrar un propietario sincronizado. Consulte [Entrada e IME](../input-ime.md).

El contexto que se pasa a GTK/Wayland no incluye NUL. La ventana que se pasa a Wayland/XIM tiene un tamaño máximo de 4000 bytes. Si no cabe toda la selección, no está soportado. También se rechazan las solicitudes que no pueden representarse con la configuración regional de XIM. El relleno de GTK utiliza los límites de escalar de UTF-8 y excluye únicamente los rangos inválidos. Se omite el relleno que supere 256 intervalos. Wayland version 2 tiene como límite máximo 128 rangos distintos dentro de una sola llamada a done. Incluso si se supera este límite, se conservan los caracteres válidos y la confirmación.

La selección automática de GTK da prioridad a un `GTK_IM_MODULE` que no esté vacío. Para la visualización de sílabas en GTK 4 Wayland se requieren tanto GTK 4.23.4 o posterior en runtime como text-input-v3 versión 2. Si no se cumplen estos requisitos, también se dispone de una ruta de detección directa de IBus/fcitx 5/4. Las condiciones de selección de las rutas se pueden consultar en [Implementación de la selección de IME](../../../src/gtk/ime_probe.c), y las condiciones de uso del contexto y de la edición en [Entrada e IME](../input-ime.md).

En la ruta normal de GTK 4 de IBus 1.5.29-rc2, existen restricciones en la notificación de cancelación del modo de sincronización predeterminado. El terminal adjunto solo selecciona `IBUS_ENABLE_SYNC_MODE=2` cuando no está configurado. La biblioteca no modifica el entorno del proceso. Las fuentes son [Procesamiento de sincronización de IBus](https://github.com/ibus/ibus/blob/1.5.29-rc2/src/ibusinputcontext.c#L1557) y [Módulo GTK](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L945).

### Notificaciones y portapapeles

En los 5 entornos, el terminal de ejemplo pasa las notificaciones OSC 99 al proveedor de notificaciones. En Linux se envían de forma asíncrona a freedesktop Notifications con GLib/GIO. En Win32 aparecen en el área de notificación del shell. Por defecto se rechazan. Una vez autorizadas, se admiten 5 inicialmente y se recupera 1 cada 2 segundos hasta un máximo de 5. Si se repite en 1 segundo una notificación enviada correctamente con el mismo ID no vacío y el mismo contenido, no se vuelve a enviar al sistema operativo. Si se desconoce la visibilidad, se considera que la ventana está visible.

El título de una notificación Win32 tiene un máximo de 63 unidades de código UTF-16, y el cuerpo tiene un máximo de 255. Si se superan estos límites, las parejas sustitutas se omiten sin dividirlas. Puede que no se muestren según la configuración del sistema operativo. Consulte [NOTIFYICONDATA](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/ns-shellapi-notifyicondataw) y [freedesktop Notifications](https://specifications.freedesktop.org/notification-spec/latest/).

| Configuración | Copiar y pegar del usuario | OSC 52 del terminal adjunto |
| --- | --- | --- |
| X11/GTK 3/4 | PRIMARY y CLIPBOARD | Escritura en el destino de selección correspondiente. La lectura se deniega por defecto |
| Wayland nativo | Manejo de la selección bajo las condiciones del protocolo y de la secuencia de entrada | Proveedor no conectado. La escritura es UNAVAILABLE, la lectura es DENIED |
| Win32 | `CF_UNICODETEXT`. Conversión de saltos de línea según sea necesario | Asignar `c/s/0` a la pegatina del sistema. La lectura se deniega por defecto |

La interfaz admite por defecto hasta 8 MiB por pegado y reintenta el envío en fragmentos de 4 KiB. El terminal de ejemplo adopta explícitamente los límites de 32 KiB/64 KiB del núcleo. Convierte los saltos de línea a LF y elimina todos los caracteres de control salvo LF y las tabulaciones. Si el envío queda pendiente, continúa la misma operación de pegado. En Win32, si `EmptyClipboard()` tiene éxito y después falla `SetClipboardData()`, no se garantiza la recuperación del contenido anterior. Esta limitación se debe al [funcionamiento del portapapeles de Windows](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-operations).

GTK 3 establece `ATK_ROLE_TERMINAL` y GTK 4 establece `GTK_ACCESSIBLE_ROLE_TERMINAL`. Al activar la exposición del texto, se pueden obtener del `AtkText` de GTK 3 y del `GtkAccessibleText` de GTK 4 el texto visible, el cursor, la selección, los atributos de los caracteres y las notificaciones de cambios. La exposición del texto está desactivada por defecto. GTK 4 no proporciona la obtención de coordenadas del texto ni los cambios de cursor y selección procedentes de tecnologías de asistencia. Solo con el rol no se expone el texto. Para conocer el método de configuración y el alcance, consulta [GTK](../platforms/gtk.md#obtener-el-texto-del-contenido-técnico-de-soporte).

## Método de verificación y confirmación en entorno real

Para la prueba normal y la prueba P2 en un equipo Windows real, consulte [Procedimiento de prueba](../development/testing.md). En las pruebas con Xvfb, Weston, Wine o callbacks simulados, se verifican el renderizado, la entrada y las transiciones de estado de las API. También verifique en el entorno real utilizado la posición de los candidatos del IME del SO, la composición con transparencia con el escritorio y el comportamiento del controlador de GPU.

Por lo general, la posición de las candidatas en el sistema operativo de GTK 4 Wayland depende del [procesamiento de escalado entero de IBus](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L1585) y del [procesamiento de coordenadas lógicas de GNOME Shell 46](https://github.com/GNOME/gnome-shell/blob/46.0/js/ui/ibusCandidatePopup.js#L211). Para las posiciones de candidatas con escalado fraccionario, comprueba también el desplazamiento del terminal y los cambios de foco.

La conversión de cadenas de XIM no considera que el éxito únicamente de la devolución de llamada simulada sea un éxito en la comunicación con el servidor externo. El procesamiento de respuestas de libX11 1.8.7 presenta un problema de referencia nula y de origen de copia. El objetivo es `modules/im/ximcp/imCallbk.c` en [fuente oficial](https://www.x.org/releases/individual/lib/libX11-1.8.7.tar.xz). En una conexión IBus XIM que no posee la capacidad de conversión de cadenas, se continúa con la entrada sin utilizar dicha capacidad.

## Fuente de las especificaciones externas

Además de las restricciones anteriores, se pueden consultar [DirectWrite](https://learn.microsoft.com/en-us/windows/win32/api/dwrite/nn-dwrite-idwritefactory), [ConPTY](https://learn.microsoft.com/en-us/windows/console/createpseudoconsole), [efectos de fondo de DWM](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type), [cadenas periféricas de GTK](https://docs.gtk.org/gtk4/method.IMContext.set_surrounding_with_selection.html) y [conversión de cadenas de Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html#String_Conversion_Callback). Consulte la existencia de las API externas y las condiciones de uso en boxrig junto con esta tabla.

[Índice de documentación](../index.md)
