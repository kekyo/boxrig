# Secuencia de control y protocolo de entrada

[English](../../en/reference/terminal-sequences.md) · [العربية](../../ar/reference/terminal-sequences.md) · Español · [Français](../../fr/reference/terminal-sequences.md) · [हिन्दी](../../hi/reference/terminal-sequences.md) · [日本語](../../ja/reference/terminal-sequences.md) · [한국어](../../ko/reference/terminal-sequences.md) · [Português](../../pt/reference/terminal-sequences.md) · [Русский](../../ru/reference/terminal-sequences.md) · [简体中文](../../zh-CN/reference/terminal-sequences.md)

Operaciones como hacer que el texto sea rojo, mover el cursor o cambiar de pantalla se pueden especificar mediante una secuencia de control que se envía al terminal. La siguiente tabla muestra la secuencia de control que interpreta el core predeterminado y la secuencia de bytes que devuelve en respuesta a entradas o consultas. Si se selecciona `BOXRIG_FEATURE_EXTENDED_VT=0`, se puede utilizar la secuencia de control para la visualización de registros. [Secuencias de control disponibles en los registros](../core-features.md#secuencia-de-control-utilizable-en-los-registros)

Por ejemplo, en [el ejemplo de mostrar texto en rojo en README](../../../README_es.md#añadir-un-terminal-a-una-aplicación), se utiliza la especificación de color mediante SGR. Si deseas probar la visualización con una salida breve, consulta [boxrig_emitter](../boxrig_emitter.md). Si deseas configurar saltos de línea o la codificación de caracteres desde la API, consulta [configuración de envío y recepción](../terminal-io.md).

## Perfiles compatibles y notación

boxrig se basa en ECMA-48, DEC VT y xterm, y maneja las extensiones de Kitty que se muestran en la tabla. Esto no significa que implemente todas las funciones de cada especificación. Si necesita especificaciones que no figuren en la tabla, compruebe su soporte en la API pública y en las pruebas.

| Notación | Secuencia de bytes y significado |
| --- | --- |
| ESC | `0x1b` |
| CSI | `ESC [` |
| OSC | `ESC ]` |
| DCS | `ESC P` |
| APC | `ESC _` |
| ST | `ESC \` |
| Ps, Pm | Parámetro numérico, columna de parámetros |

La secuencia de control es una secuencia de caracteres que se envía al terminal para controlar su comportamiento. Los espacios dentro de la secuencia de control son delimitadores. Sin embargo, el SP en `CSI Ps SP q` es un byte de espacio real. Las coordenadas de la secuencia de control suelen comenzar en 1, mientras que las filas y columnas de la API de C comienzan en 0. Las fuentes de la especificación son [secuencia de control de xterm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html), [teclado Kitty](https://sw.kovidgoyal.net/kitty/keyboard-protocol/) y [notificaciones de escritorio de Kitty](https://sw.kovidgoyal.net/kitty/desktop-notifications/).

## Caracteres y C0

Por defecto, se interpreta UTF-8 de forma secuencial. Los caracteres recibidos de forma fragmentada se conservan hasta la siguiente entrada, y las columnas inválidas se tratan como caracteres de sustitución. Los caracteres de combinación y los emojis se conservan por clústeres de caracteres, con un límite de 4.096 bytes por clúster. Se puede elegir entre un ancho ambiguo de 1 columna, 2 columnas o el número de columnas basado en el ancho de avance del fuente. Para la configuración y el tratamiento del centrado, consulta [Fuente y disposición de caracteres](../fonts-and-layout.md). La configuración de compatibilidad se explica en [Configuración de envío y recepción](../terminal-io.md), y el formateo mediante fuente en [Fuente y disposición](../fonts-and-layout.md).

| Entrada | Comportamiento y condiciones |
| --- | --- |
| BEL | Notificar la campana como evento del host |
| BS | Mover el cursor una columna hacia atrás. No eliminar caracteres |
| HT | Moverse a la siguiente posición de tabulación |
| LF, VT, FF | Salto de línea. Si va acompañado de CR depende de la configuración de salto de línea recibida y del modo |
| CR | Moverse al inicio de la línea |
| SO, SI | Cambiar al conjunto de caracteres G1, G0 |
| CAN, SUB | Interrumpir la secuencia de control en análisis y volver a la entrada normal |

## ESC y CSI

| Especificación | Comportamiento | Condición |
| --- | --- | --- |
| `ESC 7`, `ESC 8` | Guardar y restaurar cursor y atributos | Incluye también estados como origen y salto de línea |
| `ESC D`, `ESC E`, `ESC M` | Mover hacia abajo, a la siguiente línea, mover en dirección opuesta | Desplazarse si es necesario |
| `ESC H` | Establecer la posición de la tabulación | Columna actual |
| `ESC ( 0`, `ESC ) 0` | Establecer el conjunto de caracteres especiales DEC en G0 y G1 | Seleccionar con SO/SI |
| `ESC ( B`, `ESC ) B` | Establecer ASCII en G0 y G1 | Igual que arriba |
| `ESC =`, `ESC >` | Modo de aplicación/normal del teclado numérico | Se refleja en la tecla de envío |
| `ESC c` | Restablecer el terminal | RIS |
| `CSI Ps A/B/C/D` | Moverse arriba, abajo, a la derecha, a la izquierda | El valor omitido y 0 equivalen a 1 |
| `CSI Ps E/F/G/d` | Siguiente línea, línea anterior, columna absoluta, fila absoluta | El valor omitido y 0 equivalen a 1 |
| `CSI row ; col H/f` | Moverse a fila y columna | Se reflejan el modo de origen y el margen |
| `CSI Ps @/P/X` | Inserción, eliminación y borrado de caracteres | No fragmentar caracteres anchos |
| `CSI Ps L/M` | Inserción y eliminación de líneas | Dentro del área de desplazamiento |
| `CSI Ps S/T`, `CSI Ps ^` | Desplazarse hacia arriba y hacia abajo | `^` también hacia abajo |
| `CSI Ps b` | Repetir el carácter anterior | REP |
| `CSI 0 g`, `CSI 3 g` | Cancelar la posición actual y todas las tabulaciones | TBC |
| `CSI Ps J`, `CSI Ps K` | Eliminar pantalla y línea | 0 es hacia atrás, 1 es hacia adelante, 2 es todo. `CSI 3 J` elimina el historial de desplazamiento |
| `CSI ? Ps J/K` | Eliminar celdas no protegidas | Eliminación selectiva |
| `CSI top ; bottom r` | Establecer márgenes superior e inferior | No se aceptan rangos inválidos |
| `CSI left ; right s` | Establecer márgenes izquierdo y derecho | Cuando el modo 69 está activo |
| `CSI s`, `CSI u` | Guardar y restaurar el cursor | `s` cuando el modo de márgenes izquierdo y derecho está desactivado |
| `CSI ! p` | Reinicio suave | DECSTR |
| `CSI Ps " q` | Configuración de protección de celda | Activo con 1, desactivado con 0/2 |
| `CSI 22 ; Ps t`, `CSI 23 ; Ps t` | Solicitud de guardado y restauración de título | 0 para ambos, 1 para ícono, 2 para ventana. El destino de guardado es el host |
| `CSI 8 ; rows ; columns t` | [Solicitud al host para cambiar el número de filas y columnas](../host-integration.md#manejo-de-solicitudes-de-cambio-del-número-de-filas-y-columnas) | Se mantiene la omisión de cada eje, 0 corresponde al tamaño de la pantalla. El host determina el permiso y las dimensiones reales |

`CSI 0/4/5 i` de control de impresora y el bloqueo/desbloqueo de memoria se aceptan, pero no se realiza ninguna acción. Ante especificaciones desconocidas, tras leer el terminal, se vuelve a la visualización normal de caracteres.

## Modo, pantalla y desplazamiento

El modo normal se activa/desactiva con `CSI Ps h/l`, y el modo privado DEC con `CSI ? Ps h/l`.

| Modo | Comportamiento visible para el usuario |
| --- | --- |
| 4, 20 | Modo de inserción, salto de línea |
| ?1, ?66 | Modo de aplicación de teclas de cursor y teclado numérico |
| ?5, ?6, ?7 | Inversión de pantalla, desplazamiento con márgenes como origen, salto automático de línea |
| ?12, ?25 | Parpadeo del cursor, visualización |
| ?47, ?1047, ?1048, ?1049 | pantalla alternativa, cambio con eliminación, guardado del cursor, guardado y cambio de pantalla |
| ?69 | Margen izquierdo y derecho |
| ?9, ?1000, ?1002, ?1003 | Seguimiento del ratón para X10, botones, arrastre y desplazamiento total. Mutuamente excluyentes |
| ?1004 | Envío del foco |
| ?1006, ?1016 | Coordenadas de celda de SGR, coordenadas de píxeles físicos. Mutuamente excluyentes |
| ?1007 | Convertir la rueda en teclas de arriba y abajo del cursor en pantalla alternativa |
| ?1034 | Meta de 8 bits |
| ?2004 | pegado entre corchetes |
| ?2026 | actualización sincronizada |

1007 está desactivado por defecto. En una pantalla alternativa con seguimiento del ratón desactivado, convierte un paso vertical de la rueda del ratón en las teclas Arriba/Abajo y refleja DECCKM. Esta conversión no utiliza el teclado Kitty ni configuraciones de teclas personalizadas. Se mantiene durante el reinicio suave y el cambio de pantalla, y se anula con RIS.

Aunque se esté actualizando de forma sincrónica, el análisis de la entrada continúa y la interfaz muestra la pantalla que quedó confirmada por última vez. Si no se cancela, se recupera tras 1,000 ms desde el inicio. El reinicio de la configuración ni el redimensionamiento no amplían el plazo. El suministro del reloj y el procesamiento de fotogramas utilizan la misma base de animación que el [parpadeo](../blinking.md).

El historial de desplazamiento de la pantalla principal y el contenido de la pantalla alternativa son independientes. Solo cuando se desplaza hacia arriba desde la parte superior de la pantalla, sobre toda la anchura de la pantalla principal, se guarda esa línea en el historial de desplazamiento. Lo mismo ocurre cuando el extremo inferior del área de desplazamiento se encuentra por encima del pie de página fijo. El desplazamiento en áreas que no incluyen la parte superior de la pantalla, en áreas que abarcan solo una parte izquierda o derecha, y en la pantalla alternativa no aumentan el historial de desplazamiento. Al redimensionar, el texto se reorganiza utilizando la información de rebote.
Consulte [Obtención, selección y búsqueda de cadenas](../text.md) para las API que manejan el historial de desplazamiento, la selección y la posición de las líneas lógicas.

## SGR y cursor

`CSI Pm m` modifica los atributos de los caracteres siguientes. El cambio de color para cada modo de renderizado se ha separado en [Corrección del color de visualización](../color-filters.md).

| Especificación | Atributo/Desactivación |
| --- | --- |
| 0 | Inicializar todos los atributos |
| 1, 2, 3 | Negrita, color claro, cursiva. En 22, negrita y color claro. En 23, eliminar cursiva |
| 4, 21, 4:1–4:5 | Subrayado de línea simple, línea doble, línea simple/línea doble/línea ondulada/línea discontinua/línea de trazos |
| 24, 4:0 | Eliminar subrayado |
| 5, 6 | Parpadeo lento, parpadeo rápido. En 25, eliminar ambos |
| 7, 8, 9 | Inversión, ocultación, tachado. Se desactivan en 27, 28, 29 |
| 30–37, 40–47 | Fondo y primer plano básicos de 8 colores |
| 90–97, 100–107 | Fondo y primer plano claros de 8 colores |
| 38, 48, 58 | Colores extendidos para primer plano, fondo y subrayado. Color por índice `5;n`, color RGB `2;r;g;b`. También se admiten separados por dos puntos |
| 39, 49, 59 | Restaurar los colores de primer plano, fondo y subrayado a los valores predeterminados |

`CSI Ps SP q` de DECSCUSR significa que 0/1 es un rectángulo en parpadeo, 2 es un rectángulo fijo, 3/4 son subrayados en parpadeo/fijo, y 5/6 son barras verticales en parpadeo/fijo. La relación con la configuración del cursor sobrescrita en la UI se explica en [Cursor y selección](../decorations.md), y el período de parpadeo en [Parpadeo](../blinking.md).

## OSC・DCS・APC

OSC termina en BEL o ST. DCS, APC, PM y SOS terminan en ST, y el BEL interno no se considera terminador. CAN/SUB interrumpe las columnas a mitad de camino. No es compatible con DCS, APC y ST de C1 de 8 bits.

| Especificación | Contenido y condiciones correspondientes |
| --- | --- |
| OSC 0/1/2 | Solicitud de cambio de ambos títulos/nombres de icono/nombres de ventana |
| OSC 4/104 | Configuración, consulta y desactivación de la paleta |
| OSC 7 | Notificar al host el directorio de trabajo |
| OSC 8 | Hipervínculo. Mantiene `id` y URI, y también sigue el historial y el redimensionamiento |
| OSC 10/11/12 | Configuración y consulta de los colores predeterminados del primer plano, fondo y cursor |
| OSC 110/111/112 | Cancelar el cambio del color predeterminado |
| OSC 52 | Solicitud de lectura y escritura en el portapapeles |
| OSC 99 | Notificación del escritorio descrita más adelante |
| DCS `$q` | Consulta de la cadena de estado. Consulte la sección siguiente |
| APC `G` | Kitty graphics. Consulte las [especificaciones de imagen](./graphics.md) |

El color está en formato `#RGB` con 1 a 4 dígitos para cada componente, o en formato `rgb:R/G/B`. No se corresponden con nombres de color. Para la consulta `?`, se devuelve `rgb:rrrr/gggg/bbbb`.

El enlace de OSC 8 es independiente de SGR, y core no se abre automáticamente. El tamaño total reservado para URI e id es de 1 MiB por defecto, y para especificaciones que no puedan registrarse, el enlace no se activa. La operación de apertura y los permisos son responsabilidad de [Integración con host](../host-integration.md).

OSC 52 acepta los destinos `c,p,q,s,0〜7`. Si se omite, es `0`. La escritura se interpreta como Base64 estricto, y un contenido inválido genera una solicitud de escritura vacía. `?` es una solicitud de lectura. El límite predeterminado es de 32 KiB. Si se establece en 0, queda desactivado. El host extrae la solicitud y la completa una sola vez. Mientras espera la respuesta de lectura, mantiene el orden de envío para que las entradas posteriores no sobrepasen la respuesta.

### Notificaciones de OSC 99

| Término | Valores aceptados |
| --- | --- |
| `p` | `title`, `body`, `?`. Si se omite, title |
| `i` | Identificador de hasta 128 caracteres compuesto por letras, dígitos y `_+.-`. `0` significa sin identificador |
| `d` | 0 para continuar dividiendo, 1 para confirmar. Si se omite, 1 |
| `e` | 0 para UTF-8, 1 para Base64 |
| `f`, `t` | Nombre de la aplicación en Base64, tipo de notificación. El tipo puede tener hasta 16 valores |
| `o` | `always`, `unfocused`, `invisible` |
| `u` | Niveles de urgencia 0, 1, 2 |

Los CRLF y CR del cuerpo del texto se normalizan a LF, y se rechazan los caracteres de control distintos de LF y tabulador. En los títulos, nombres de aplicaciones y tipos no se permiten caracteres de control. Si el título está vacío, el cuerpo del texto se utiliza como título. Si ambos están vacíos, no se emite notificación. Los fragmentos UTF-8 tienen un límite de 2048 bytes, y los fragmentos Base64, de 4096 bytes. Las notificaciones durante el ensamblaje tienen un valor predeterminado de 16, con un límite de 32 KiB por notificación. Si ambos ajustes se ponen en 0, también se desactivan las consultas.

La respuesta de capacidad a las consultas es `p=title,body,?:o=always,unfocused,invisible:u=0,1,2`. Esta es la capacidad de análisis del terminal, no el permiso de visualización por parte del SO. No se manejan la operación de cierre, la confirmación de persistencia, los botones, los iconos, el informe de resultados de las operaciones, el sonido ni los plazos. Se ignoran las claves de metadatos desconocidas. Consulte [Compatibilidad por entorno](./platform-support.md) para conocer las condiciones reales de notificación.

## Consultas y respuestas

| Consulta | Respuesta |
| --- | --- |
| `CSI 5 n` | `CSI 0 n` |
| `CSI 6 n`, `CSI ? 6 n` | Devuelve la fila y columna actuales como `CSI row ; col R`, en formato privado |
| `CSI ? 15/25/26/75/85 n` | Respectivamente `?10n`, `?20n`, `?27;1;0;0n`, `?70n`, `?83n` |
| `CSI c`, `CSI > c` | `CSI ? 62 ; 6 ; 22 c`, `CSI > 1 ; 0 ; 0 c` |
| `CSI > 0 q` | Devuelve DCS, `>`, barra vertical, `boxrig` y ST en ese orden |
| `CSI Ps $ p`, formato privado | `CSI Ps ; Pm $ y`. Pm vale 1 si está activado, 2 si está desactivado y 0 si se desconoce |
| `CSI 14 t`, `CSI 16 t` | Dimensiones en píxeles físicos del área de renderizado y de la celda configurados |
| `DCS $q selector ST` | La especificación correspondiente es `DCS 1$r state ST`. La no correspondiente es `DCS 0$r ST` |

Los selectores de DECRQSS son `m`, `r`, `s`, `SP q` y `"q`. No responde a columnas inválidas, columnas interrumpidas a mitad de camino ni a excesos del límite superior. Si la cola de envío está llena, se puede volver a intentar sin generar una respuesta duplicada.

## Teclas, pegado y envío del ratón

`send_key()` recibe una tecla lógica, modificadores, pulsación/repetición/soltado y la cadena asociada. En el formato legacy, se utilizan las columnas de xterm para F1~F20, y los números de teclas de función de Kitty para F21~F35 y las teclas multimedia, etc. La repetición utiliza la misma columna que la pulsación, y el soltado normalmente no se envía. Para los caracteres con Alt, se antepone ESC. Los caracteres ASCII con Control se convierten a C0/DEL correspondientes, y en el caso de los caracteres con Shift se da prioridad al símbolo lógico real.
Esta conversión de teclas no se aplica al texto confirmado por el IME, al pegado ni a `send_text()`.

En el teclado Kitty, se consulta con `CSI ? u` y se sustituye/añade/desactiva con `CSI = flags ; 1/2/3 u`. Se guarda y configura con `CSI > flags u`, y se restaura con `CSI < count u`. Existen pilas independientes de 16 niveles para primary y alternate. Al superarse el límite, se descarta el elemento más antiguo. RIS inicializa ambas.

| Bandera | Comportamiento |
| --- | --- |
| 1 | Distinguir columnas de teclas ambiguas |
| 2 | Informar el tipo de repetición y liberación |
| 4 | Añadir las teclas tras aplicar Shift y las del arreglo base |
| 8 | Informar todas las cadenas, teclas de función y teclas modificadoras |
| 16 | Al usarlo junto con 8, añadir la cadena relacionada. No añadir al liberar |

El pegado entre corchetes se envuelve con `CSI 200 ~` y `CSI 201 ~`. Como el ajuste inicial se mantiene hasta el final, las parejas no se rompen incluso con cambios de modo intermedios. Se rechazan los fragmentos de pegado que contienen ESC para evitar la falsificación del terminal. El reporting de foco envía la obtención de foco con `CSI I` y su pérdida con `CSI O`.

En el protocolo de ratón clásico, a `CSI M` le siguen el botón y las coordenadas. Si la fila o la columna, contadas desde 0, son mayores o iguales que 223, se devuelve `LIMIT_EXCEEDED`. El modo 1006 usa coordenadas de celda en base 10 que empiezan en 1. El modo 1016 usa coordenadas físicas en píxeles que empiezan en 1 en el origen del área de contenido y admite valores negativos o superiores al tamaño del área. En formato SGR, las pulsaciones y los movimientos terminan en `M` y las liberaciones en `m`.

La adición de un evento es atómica. Si es `WOULD_BLOCK`, se envía a la cola y luego se vuelve a intentar el mismo evento. Para la prioridad de la configuración de teclas y la conversión de codificación de caracteres, consulta [Configuración de envío y recepción](../terminal-io.md).

## terminfo y limitaciones

El terminal incluido tiene `TERM=xterm-256color` como valor predeterminado, y también se puede seleccionar `BOXRIG_TERM=xterm`. No se distribuye un terminfo propio. No determine la compatibilidad con todas las extensiones de xterm únicamente por este nombre.

CSI admite hasta 32 parámetros y 4 bytes intermedios. Si se superan estos límites, se descarta la secuencia hasta el byte final. El límite predeterminado de las cadenas de control es 1 MiB. Si se supera, se descartan los datos hasta el terminador. No se dibujan las secuencias DCS, APC, PM o SOS desconocidas ni las imágenes sixel o de iTerm2. Consulta las definiciones de capacidad y estado en [terminal.h](../../../include/boxrig/terminal.h) y el comportamiento en las [pruebas de core](../../../tests/test_terminal.c).

[Índice de documentación](../index.md)
