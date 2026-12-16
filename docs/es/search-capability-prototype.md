# Evaluación preliminar de la conversión por búsqueda

[English](../en/search-capability-prototype.md) · [العربية](../ar/search-capability-prototype.md) · Español · [Français](../fr/search-capability-prototype.md) · [हिन्दी](../hi/search-capability-prototype.md) · [日本語](../ja/search-capability-prototype.md) · [한국어](../ko/search-capability-prototype.md) · [Português](../pt/search-capability-prototype.md) · [Русский](../ru/search-capability-prototype.md) · [简体中文](../zh-CN/search-capability-prototype.md)

Esta página presenta los resultados de la evaluación de un prototipo de búsqueda con conversión entre mayúsculas y minúsculas y normalización Unicode. Primero explica qué funciones se adoptaron. A continuación detalla las conversiones, la correspondencia con las posiciones originales, el volumen de procesamiento y las expresiones regulares. Para usar las API actuales de búsqueda y reconocimiento, consulta la [guía de texto](./text.md).

## Objetivo de la evaluación y aprobación/rechazo

Este es un registro que evalúa si la conversión entre mayúsculas y minúsculas de Unicode, la normalización y las expresiones regulares pueden añadirse a búsquedas con límites de volumen de procesamiento y uso de memoria. La búsqueda de coincidencia exacta actual utiliza la coincidencia de bytes de UTF-8 y no cuenta con banderas de case folding ni de normalización.

En el prototipo se verificó la coincidencia tras la conversión y la restauración al rango de caracteres original. Sin embargo, como no se cumplieron las condiciones de interrumpir y reanudar una sola conversión con un volumen de procesamiento entero, y de mantener dentro del límite máximo la asignación de memoria dentro de la biblioteca externa, no se ha adoptado su incorporación a la búsqueda de coincidencia exacta.

## Diferencia entre funciones de prototipo y funciones públicas

El prototipo se encuentra en [search_transform_prototype.c](../../tests/search_transform_prototype.c) y no se enlaza a la biblioteca del producto. Se utilizan utf8proc 2.12.0 y Unicode 18.0.0 fijos, y también se prueban las conversiones de un total de 1.112.064 escalares Unicode.

El reconocimiento de expresiones regulares añadido posteriormente es otra funcionalidad pública. No se trata de un método que aumente el flag de búsqueda de coincidencia exacta mediante el uso de un NFA con un lenguaje y una cantidad de procesamiento limitados. Para conocer el modo de uso actual, consulte [Obtención, selección y búsqueda de cadenas](./text.md).

## Conversión a mayúsculas y minúsculas y normalización

| Conversión evaluada | Significado | Qué no incluir |
| --- | --- | --- |
| plegamiento de caso por defecto | Igualación de mayúsculas y minúsculas por defecto de Unicode | Conversión y normalización propias de la zona horaria |
| NFC | descomposición y composición canónicas | mapeo de compatibilidad |
| canónico sin distinción de mayúsculas y minúsculas | plegamiento de caso por defecto y composición canónica | conversión propia de la zona horaria |

NFKC, eliminación de acentos y `UTF8PROC_IGNORE` no están incluidos. Por ejemplo, NFC no considera equivalentes `①` y `1`. Con el fold de caso por defecto, `İ` se combina con `i` mediante un punto y no coincide únicamente con el `i` ASCII. El significado y la propiedad se verifican consultando el [encabezado de la versión fija](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h) y la [API C oficial](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html).

## Correspondencia con la posición original del carácter

Se almacenan en dos arreglos el límite original de caracteres y el límite de bytes tras la conversión hasta la misma posición. Solo se devuelve el rango original cuando tanto el inicio como el final de la coincidencia estén presentes en la tabla de correspondencia.

| Cadena original | Cadena de búsqueda y conversión | Resultado |
| --- | --- | --- |
| `Straße` | `STRASSE`, case fold | Coincide. 0-7 bytes originales |
| `ß` | `ss`, case fold | Coincide. 0-2 bytes originales |
| `ß` | `s`, case fold | No coincide, ya que termina durante la conversión |
| `Cafe`＋U+0301 | `Café`, NFC | Coincide. 0-6 bytes originales |
| `E`＋U+0301 | `é`, canonical caseless | Coincide. 0-3 bytes originales |

Estos rangos no incluyen el terminal. Para adoptarlos en el producto, es necesario verificar, mediante NormalizationTest en la versión Unicode fija y en todo el límite, que el resultado de concatenar las conversiones de cada grafema coincida con la conversión de todo el documento. El éxito de un solo ejemplo representativo no determina la formalización del contrato público.

## Condiciones de carga de procesamiento y memoria

El UTF-8 original y el convertido tienen 65,536 bytes cada uno, el elemento de escritura que se pasa en una sola conversión es de 4,096 bytes, y los límites son de un máximo de 65,537 elementos. El límite superior de la cantidad mantenida es `65,537 + 2 × 65,537 × sizeof(size_t)`, es decir, 1,114,129 bytes en 64 bits y 589,833 bytes en 32 bits. En caso de fallo, no se devuelve el objeto intermedio.

La salida máxima al transformar todos los escalares por separado fue de 2→6 bytes para case fold en U+0390, y de 4→12 bytes para NFC y canonical caseless en U+1D160. Esto es una medición real de la versión con datos fijos, y no se fijará como límite superior para futuras versiones.

`utf8proc_map()` reserva internamente la cantidad necesaria y no recibe el allocator del llamante ni el hard limit previo a la reserva. Tampoco existe una API de reanudación que devuelva el estado intermedio de un único procesamiento. Debido a esta [condición de la API pública](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h), no es posible implementar el mismo contrato de volumen de procesamiento y reserva que la búsqueda actual.

En caso de reconsiderar, se diseña primero la conversión de escalar, el orden canónico, el cursor que permite reanudar la composición en unidades enteras, el almacenamiento de capacidad fija propiedad del llamante, y la gestión de los límites originales. No se trata de un cambio que baste con añadir únicamente el resultado de la conversión de la cadena.

## expresión regular

No se adoptó [regexec](https://pubs.opengroup.org/onlinepubs/9799919799/functions/regexec.html) de POSIX, ya que la API estándar carece de *subject* con longitud, de interrupción y reanudación, de límites para *stack/*heap* y para la cantidad de procesamiento, y además no permite una implementación común con Win32.

[PCRE2](https://www.pcre.org/current/doc/html/pcre2api.html) cuenta con subject con longitud, límites de match, depth y heap, y interrupción mediante callout. Sin embargo, en lugar de un cursor que continúe desde el estado interrumpido, al volver a llamar se vuelve a realizar la búsqueda. En JIT, el significado de los límites también cambia. El método de pasar una copia con límite del texto completo no coincide con las condiciones de búsqueda que evitan copiar todo el historial de desplazamiento.

La función de reconocimiento actual utiliza el NFA de Thompson propio de boxrig. Se exponen los límites de state, volumen de procesamiento, líneas lógicas, resultados y snapshot, así como el evento pull. No se han añadido búsqueda regex interactiva con retroceso y rebote, captura, backreference, lookaround, normalización ni case folding.

## Método de revalidación y fuentes

`make test` incluye la funcionalidad de prototipo, la verificación y todas las comprobaciones de escalares. Las conexiones individuales se pueden verificar en [Makefile](../../Makefile) y [pruebas de prototipo](../../tests/test_search_transform_prototype.c). No es necesario vincular el prototipo a producción para probarlo.

Para las condiciones externas de las expresiones regulares, consulte [Límites de PCRE2](https://www.pcre.org/current/doc/html/pcre2limits.html) y [límites de compilación y recursos](https://www.pcre.org/current/doc/html/pcre2build.html). Para la carga de procesamiento del reconocedor adoptado, consulte [Medición del procesamiento de caracteres](./text-workload-measurements.md).

[Índice de documentación](./index.md)
