# Visualización de imágenes en el terminal

[English](../../en/reference/graphics.md) · [العربية](../../ar/reference/graphics.md) · Español · [Français](../../fr/reference/graphics.md) · [हिन्दी](../../hi/reference/graphics.md) · [日本語](../../ja/reference/graphics.md) · [한국어](../../ko/reference/graphics.md) · [Português](../../pt/reference/graphics.md) · [Русский](../../ru/reference/graphics.md) · [简体中文](../../zh-CN/reference/graphics.md)

Al utilizar Kitty graphics, se pueden mostrar imágenes fijas o animaciones en la misma pantalla del terminal que los caracteres. boxrig core interpreta los datos de imagen y la disposición, y boxrig UI realiza el renderizado superpuesto a los caracteres. A continuación se muestra un ejemplo de cómo se muestra `kitty-image-static` de `boxrig_emitter` en `boxrig_term`.

![Visualización de imágenes dentro del terminal mediante Kitty graphics](../../../images/kitty-image-static.png)

Para consultar los pasos para probar la misma visualización, consulta [boxrig_emitter](../boxrig_emitter.md#seleccionar-caso). En este documento se explican las especificaciones del lado que envía la imagen y el rango de compatibilidad correspondiente. Para los permisos de archivos externos y el procesamiento asíncrono, consulta [Integración con el host](../host-integration.md). Para la imagen de fondo que se fija en la pantalla, consulta [Configuración del fondo](../background.md).

## Protocolo de imagen correspondiente

Interpreta `APC G header ; payload ST` del [protocolo Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/). Es compatible con imágenes estáticas, transferencia dividida, datos externos, disposición normal, disposición relativa, marcador de posición Unicode y animaciones. No es compatible con imágenes sixel ni iTerm2.

El fondo de los caracteres, las imágenes, los caracteres y el cursor se renderizan superpuestos. Si el `z` de la imagen es negativo, está por debajo de los caracteres. Si es 0 o mayor, está por encima de los caracteres. Un `z` negativo lo suficientemente pequeño quedará por debajo del fondo de la celda. El cursor y el texto de preedición del IME se renderizan por encima de estos.

## Registro y posicionamiento de imágenes

| Operación | Especificación | Resultado/Condición |
| --- | --- | --- |
| Registro | `a=t` | Mantiene la imagen. Lo mismo si se omite |
| Registro y colocación | `a=T` | Coloca en la posición del cursor al finalizar la recepción |
| Consulta | `a=q` | Verifica la validez de la transferencia y no mantiene la imagen |
| Colocación | `a=p` | Consulta la imagen registrada |
| Eliminación | `a=d` | Elimina la colocación y la imagen según las condiciones de la sección siguiente |

Al volver a registrar un ID de imagen distinto de 0, se sustituirá la imagen y su disposición anteriores en el momento en que se complete con éxito la decodificación. Si el ID es 0 o se omite, se pueden conservar varias imágenes anónimas, pero no se podrán referenciar a partir de un posterior `a=p`. Al registrar mediante un número de imagen, se asignará un nuevo ID, y las consultas y eliminaciones con el mismo número se aplicarán a la imagen activa registrada por última vez. El ID de 32 bits en wire y el identificador de recurso de 64 bits obtenido mediante la API son diferentes.

La configuración maneja el recorte de la imagen original `x/y/w/h`, el desplazamiento de píxeles dentro de la celda `X/Y`, el número de columnas y filas a mostrar `c/r`, el orden de superposición `z`, el ID de configuración y la especificación de movimiento del cursor. Si el host no ha establecido dimensiones positivas de celda mediante `boxrig_terminal_set_cell_pixel_geometry()`, la configuración es `ENOTSUP`. Tras el cambio de fuente, se resuelven nuevamente las posiciones de píxeles manteniendo las condiciones lógicas de configuración.

En la disposición virtual `U=1`, se leen el ID de imagen a partir del color de primer plano del placeholder U+10EEEE, el ID de disposición a partir del color de subrayado, y la matriz y el ID superior a partir del carácter de unión definido en las especificaciones. Este carácter para disposición de imágenes ocupa 1 celda independientemente de la configuración de caracteres de ancho ambiguo o de la fuente. `P/Q/H/V` son disposiciones relativas respecto a la disposición padre. Si no hay padre, se obtiene `ENOPARENT`. Para ciclo, `ECYCLE`. Y para una relación padre-hijo que supera los 16 niveles, `ETOODEEP`.

## Actualización y eliminación

La especificación de minúsculas para la eliminación borra la disposición, mientras que la especificación de mayúsculas también libera los datos de imagen que ya no se referencian.

| Valor de `d` | Objeto |
| --- | --- |
| `a/A` | Disposición que interseca el área de visualización |
| `i/I`, `n/N` | ID de imagen, número de imagen. Al añadir `p`, también se especifica el ID de disposición |
| `r/R` | ID de imagen desde `x` hasta `y` |
| `c/C` | Disposición que interseca la celda del cursor actual |
| `p/P`, `q/Q` | Disposición que interseca la celda `x/y` con un punto de referencia. `q/Q` requiere que también coincida `z` |
| `x/X`, `y/Y`, `z/Z` | Columna, fila y orden de superposición especificados |

### Animación

| Operación | Especificaciones y condiciones principales |
| --- | --- |
| Añadir y editar fotogramas `a=f` | Añadir con `r=0` o omitido, editar con 1 o más. La primera imagen es el fotograma 1 |
| Composición `a=c` | Componer un rectángulo desde el fotograma `r` hasta el fotograma `c`. `C=0` para source-over, 1 para sustitución |
| Control de reproducción `a=a` | `c` para el fotograma de visualización, `r/z` para el tiempo de visualización, `s` para el estado, `v` para la repetición |
| Eliminar fotogramas `a=d,d=f/F` | `r` para especificar el objetivo. 0 es el inicio. Los valores que superan el final son el final |

El tamaño del canvas de cada fotograma es el mismo que el de la primera imagen. El valor predeterminado de `z` al añadir es de 40 ms. Un valor negativo implica no haber tiempo de espera. Un valor de 0 al editar mantiene el tiempo existente. `X=0` significa superposición y 1 significa sustitución. Se rechaza si el rectángulo resultante de la composición sale fuera de la imagen, o si las regiones de un mismo recurso se solapan.

El `s=1` de reproducción significa detener, 2 significa en carga y 3 significa bucle. `v=1` significa infinito. Si es mayor que 1, significa `v-1` vueltas. 0 mantiene el valor existente. No se ejecuta el bucle que no tenga fotogramas con tiempo de espera positivo. Tras la eliminación, se rellenan los números. Si se elimina el fotograma que se está mostrando, se selecciona el siguiente. Si no, el anterior. La eliminación en minúsculas sobre el último fotograma deja la imagen, mientras que la eliminación en mayúsculas borra la imagen en sí.

Para la reproducción se requiere un reloj de aumento monotónico. Tras una pausa prolongada, no se realiza el renderizado de todos los fotogramas intermedios, sino que se avanza al estado correspondiente al tiempo transcurrido. La conexión entre el reloj y el nuevo renderizado es la misma que la del [parpadeo](../blinking.md).

## Método de transferencia y permisos del host

| `t` | Método de transferencia | Condición |
| --- | --- | --- |
| `d` | Transferencia directa en Base64 | Predeterminado. Continúa con `m=1` y finaliza con `m=0` |
| `f` | Archivo normal | Se requiere permiso de lectura del host |
| `t` | Archivo temporal | El host se encarga de la lectura y eliminación |
| `s` | Memoria compartida | El host resuelve la memoria compartida POSIX, el mapeo por nombre de Windows, etc. |

Base64 no admite espacios, caracteres URL-safe ni padding inválido. Los fragmentos continuos de retransmisión directa se dividen en unidades de 4 caracteres, y en el encabezado siguiente solo se especifica `m/q`. En la retransmisión por marco también se puede usar `a=f`. Si se intercalan comandos diferentes, se interrumpe la retransmisión. La posición de `a=T` se determina en el momento en que se recibe el último ST.

Los nombres externos también se envían en Base64 y no se incluye NUL. `O/S` especifica el rango de lectura, y `S=0` realiza la lectura de terminación hasta el límite de capacidad. La especificación de partición `m=1` no se puede usar para la transferencia externa. core no abre directamente archivos ni memoria compartida, sino que pasa las solicitudes al host.

En el terminal incluido, la transferencia externa se rechaza de forma predeterminada y se permite con `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`. Los archivos temporales solo son objeto de esta regla si se encuentran dentro del directorio temporal permitido y su nombre contiene `tty-graphics-protocol`. Se intentará eliminarlos independientemente de si la lectura tiene éxito o no. Las aplicaciones integradas deben implementar los permisos y los procesos de finalización adecuados a sus propios usos.

## Límites de forma, dimensiones y capacidad

Los formatos son RGB con `f=24`, RGBA con `f=32` y PNG con `f=100`. `o=z` es compresión en formato zlib y no detecta automáticamente raw deflate ni gzip. Internamente, se mantiene como RGBA8 con alfa directo y en espacio sRGB. Se interpretan la paleta, el escala de grises, el formato de 16 bits, el entrelazado y tRNS de PNG, pero los fotogramas adicionales de APNG no se reproducen como animación.

| Límites y configuraciones | Valor predeterminado o límite máximo fijo |
| --- | --- |
| Encabezado, payload de 1 columna | 1,024 bytes, 4,096 bytes |
| Ancho y altura de la imagen | Hasta 1,000,000 píxeles en cada caso. También se aplica un límite de capacidad |
| `graphics_storage_capacity` | 128 MiB |
| `graphics_decode_capacity` | 192 MiB |
| `graphics_image_capacity` | 4,096 imágenes |
| `graphics_placement_capacity` | Configuración 8,192 |
| `graphics_transport_name_capacity` | 4 KiB |
| `graphics_animation_storage_capacity` | 640 MiB |
| `graphics_frame_capacity` | 16,384 fotogramas |

No se reserva la cantidad máxima de memoria en el momento de la generación. Se reserva según sea necesario, y se liberan imágenes no utilizadas, etc., en función de la cantidad mantenida. Si un nuevo traslado falla, se mantiene la imagen válida hasta ese momento.

Si se ponen a 0 los 7 elementos, se desactivará la función de imagen. Para los 4 elementos básicos, no se puede poner a 0 solo una parte de ellos. Si se pone a 0 únicamente el tamaño del nombre externo, se podrá realizar la transferencia externa. Si se ponen a 0 ambos elementos de animación, se podrá desactivar la animación. Consulta [terminal.h](../../../include/boxrig/terminal.h) para conocer las condiciones exactas de configuración.

## Specificaciones y respuestas no compatibles

La respuesta añade al `APC G` el ID de la imagen, etc., seguido de `OK` o el nombre del error. Los errores principales son `EINVAL`, `EBADZLIB`, `EBADPNG`, `ENOENT`, `ENOSPC`, `ENOTSUP`, `EACCES` y `EIO`. `q=0` significa todas las respuestas, 1 solo los errores y 2 ninguna respuesta. No se responde si no hay ni ID de imagen ni número.

Las respuestas se añaden en bloques de hasta 160 bytes a la vez. Si la cola de envío está llena, en el último ST se establece `WOULD_BLOCK`, y aunque se vuelva a intentar, no se realizarán dos veces el registro y la respuesta.

En ConPTY incluido con el SO, la cadena de imágenes puede perderse durante la interpretación VT y la reemisión antes de llegar a boxrig. Consulte [discusión previa](https://github.com/microsoft/terminal/issues/1985) y [adaptación por entorno](./platform-support.md). El hecho de que pueda analizarse en core y que la cadena de imágenes llegue tal cual desde el proceso hijo son condiciones distintas.

[Índice de documentación](../index.md)
