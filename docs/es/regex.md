# Coincidencia de expresiones regulares con una cadena arbitraria

[English](../en/regex.md) · [العربية](../ar/regex.md) · Español · [Français](../fr/regex.md) · [हिन्दी](../hi/regex.md) · [日本語](../ja/regex.md) · [한국어](../ko/regex.md) · [Português](../pt/regex.md) · [Русский](../ru/regex.md) · [简体中文](../zh-CN/regex.md)

`boxrig/regex.h` es una API para realizar coincidencias en cadenas UTF-8 sin generar un terminal ni una GUI. Se utiliza vinculando `libboxrig.a` o la biblioteca compartida `libboxrig.so`. Permite realizar coincidencias con la misma gramática y reglas de coincidencia que el reconocedor de cadenas de la pantalla.

## Probar en la CLI

El siguiente ejemplo es un comando que busca la coincidencia más larga desde la izquierda en la entrada estándar.

```sh
make boxrig-regex
printf 'zaaa' | build/boxrig-regex 'a|aa' 0 1
```

El resultado `match 1 3` indica una coincidencia hasta justo antes de las posiciones de byte 1 a 3 de la entrada. `work` es la cantidad de procesamiento utilizada para la comparación. Si el último argumento se establece en 1, el procesamiento se reanuda en unidades de 1. El valor predeterminado de la posición de byte de inicio es 0, y el valor predeterminado de la cantidad de procesamiento por iteración es 4096. El valor de finalización es 0 en caso de coincidencia, 1 en caso de falta de coincidencia, y 2 en caso de error en la entrada o en el patrón.

Para patrones que contienen NUL, se utiliza `--pattern-file FILE`. El NUL presente en la entrada también forma parte de la comparación. El tamaño de la CLI es de 64 KiB para el patrón y 1 MiB para la entrada. Si se superan estos límites, se produce un error.

## Usar en la API

Se crea un ajuste de capacidad con `boxrig_regex_limits_default()` y se pasan el patrón y la longitud en bytes a `boxrig_regex_compile()`. El resultado de la compilación obtenido es el `boxrig_regex_program` inmutable. En caso de fallo, se comprueban la causa y la posición mediante el código y `pattern_offset` de `boxrig_text_regex_diagnostic`.
El tipo de diagnóstico es común con el reconocedor de pantalla.

Para la coincidencia se utiliza `boxrig_regex_matcher_create()`. Al especificar la entrada, la longitud en bytes y la posición del byte de inicio, se puede obtener un coincidor que comprueba y copia la entrada. La verificación y la copia durante la creación son procesos síncronos que requieren un tiempo proporcional a la longitud de la entrada. Para UTF-8 inválido o posiciones de inicio incorrectas, consulte la posición de error devuelta.

Al pasar una cantidad de procesamiento positiva a `boxrig_regex_matcher_resume()`, la coincidencia avanza. Mientras esté en `IN_PROGRESS`, se reanuda el mismo coincidor. En `MATCH`, el rango de coincidencia abarca desde `start` hasta justo antes de `end`, y la posición se expresa en bytes de la entrada original. En `NOT_FOUND`, la coincidencia ha finalizado. Un coincidor que ha finalizado no puede reanudarse.

Dado que el comparador mantiene la entrada y el resultado de la compilación, tras su creación se pueden modificar o liberar las entradas del lado que lo llama. Las referencias al programa del lado que llama también se pueden liberar con `boxrig_regex_program_destroy()`. Cuando se mantenga un programa con varios propietarios, utilice `boxrig_regex_program_retain()`. Es necesario liberar cada referencia obtenida. Las operaciones compartidas y los cambios en el recuento de referencias del mismo programa deben serializarse en el lado que llama.
El propio comparador se libera con `boxrig_regex_matcher_destroy()`.

## Gramática y reglas de coincidencia

Se pueden utilizar literales, `.`, clases de caracteres, grupos, `|`, `?`, `*`, `+`, `{m}`, `{m,n}`, `^` y `$`. También se pueden usar la escapada de metacaracteres, `\n`, `\r`, `\t` y `\u{hex}`. `\d`, `\s` y `\w` son clases de caracteres ASCII. También se admite `\p{L}`, entre otros, que especifica tipos de caracteres Unicode. Se explicará en la sección "Tipos de caracteres Unicode" que se describe a continuación.
No es compatible con expresiones que coincidan con el texto vacío, referencias hacia atrás, anticipación y lectura posterior, ni con especificadores de cantidad consecutivos.

Compara los caracteres en unidades escalares Unicode y limita ambos extremos de toda coincidencia a fronteras de grafemas extendidos. Por ejemplo, un carácter que combina `a` con un acento ligado no coincide únicamente con `.`. Si la posición de inicio está dentro de un grafema, se busca a partir de la siguiente frontera de grafemas. Si se especifica un byte continuo de UTF-8 como posición de inicio, se produce un error.

`^` y `$` se refieren al inicio y al final de toda la entrada. Incluso si se cambia la posición de inicio, el significado de "inicio" no varía. `.` también coincide con saltos de línea y no realiza normalización ni conversión entre mayúsculas y minúsculas. Si hay varias coincidencias en la misma posición de inicio, se devuelve la más larga.

Se pueden establecer capacidades individuales para la longitud del patrón, el número de estados, el número de iteraciones y la longitud de la entrada. El valor 0 no se utiliza para indicar un límite ilimitado. En un patrón fijo, incluso en caso de desajuste, el volumen total de procesamiento de coincidencia es proporcional a la longitud de la entrada. Una unidad de volumen de procesamiento corresponde a la visita a un estado, la transición entre estados o la verificación de una posición de entrada. Al visitar una clase de caracteres, se compara el rango incluido en dicha clase. En las clases que incluyen tipos de caracteres Unicode, el tipo de carácter se comprueba una vez como máximo por visita, dentro de un intervalo de tiempo determinado.

## Tipo de carácter Unicode

La categoría general es una clasificación de caracteres, números, símbolos, etc. `\p{category}` coincide con un único escalar Unicode que pertenece a dicha categoría. `\P{category}` coincide con un escalar Unicode que no pertenece a dicha categoría. El criterio de clasificación son los datos Unicode de utf8proc incluidos con boxrig. Consulte la [tabla de categorías generales de Unicode](https://www.unicode.org/reports/tr44/#General_Category_Values) para las definiciones de las categorías, y la [documentación oficial de utf8proc](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html) para la API de clasificación.

Los nombres que se pueden utilizar son los siguientes acrónimos. Se distingue entre mayúsculas y minúsculas, y no se pueden omitir las llaves angulares.

| Nombre | Significado | Subcategoría |
|---|---|---|
| `L` | Carácter | `Lu`, `Ll`, `Lt`, `Lm`, `Lo` |
| `M` | Signo de unión | `Mn`, `Mc`, `Me` |
| `N` | Número | `Nd`, `Nl`, `No` |
| `P` | Signo de puntuación u otro signo de separación | `Pc`, `Pd`, `Ps`, `Pe`, `Pi`, `Pf`, `Po` |
| `S` | Símbolo | `Sm`, `Sc`, `Sk`, `So` |
| `Z` | Separadores de espacios en blanco, líneas y párrafos | `Zs`, `Zl`, `Zp` |
| `C` | Caracteres de control, de formato, privados, no asignados, etc. | `Cc`, `Cf`, `Cs`, `Co`, `Cn` |
| `LC` | Mayúsculas, minúsculas, caracteres de título | Conjunto de `Lu`, `Ll`, `Lt` |

También se pueden especificar subclases tal cual. Por ejemplo, `\p{Lu}` coincide con mayúsculas y `\p{Nd}` coincide con dígitos decimales. `Cs` es una clase de carácter suplente, pero no coincide con entradas UTF-8 válidas, ya que estas no contienen caracteres suplentes. No se incluyen sistemas de escritura como `\p{Greek}`, atributos distintos de las categorías generales como `\p{White_Space}`, ni nombres largos como `Letter`. Los nombres no admitidos o los errores en los corchetes de onda provocan `BOXRIG_TEXT_REGEX_INVALID_ESCAPE`, y la posición se refiere a la barra inversa al inicio del escape.

`\p` y `\P` se pueden usar tanto por sí solos como dentro de `[]`. Cada elemento de una clase de caracteres es una unión. Por ejemplo, `[\P{L}A]` coincide con "cualquier carácter que no sea un carácter de letra, o A". `[^\P{L}]` niega ese conjunto, por lo que el tipo de carácter objetivo es el mismo que `\p{L}`. Si se usa un tipo de carácter en los extremos de un rango, como en `[a-\p{L}]`, se produce `BOXRIG_TEXT_REGEX_INVALID_RANGE`.
Si deseas incluir un guion como carácter, colócalo al principio o al final de la clase, o escápalo.

En la siguiente expresión, se pueden obtener el nombre de host que contiene japonés y el esquema anterior a él.

```sh
printf '前 https://example.みんな/' | build/boxrig-regex --captures '(?<scheme>https?)://(?<host>[\p{L}0-9.-]+)' 0 1
```

Toda la coincidencia abarca desde la posición de byte 4 de la entrada hasta justo antes de la 29. La posición de captura se basa en el inicio de la parte coincidente. `scheme` será de 0 a 5 y `host` de 8 a 25. Esta expresión extrae candidatos para el nombre del host, y no verifica la validez del nombre de dominio completo.

`\d`, `\s` y `\w` siguen limitándose a ASCII. Por ejemplo, los dígitos de ancho completo coinciden con `\p{Nd}`, pero no con `\d`. Además, `\p{Zs}` incluye espacios de ancho completo, pero no incluye tabulaciones ni saltos de línea.

También se aplican las reglas de los límites de grafemas. En los caracteres que combinan `e` y un acento ligado, `e` pertenece a `L` y el acento a `M`. Dado que `\p{L}+` no puede completar el patrón de coincidencia en medio de un grafema, no coincide con este carácter. Si también deseas incluir los signos de ligadura, utiliza `[\p{L}\p{M}]+`.

## Obtener los grupos de captura

`(expression)` es una captura numerada, `(?<name>expression)` es una captura nombrada. Los números se asignan desde 1 en el orden de los paréntesis abiertos, y 0 representa toda la coincidencia. En `(?:expression)` solo se agrupa, sin asignar número. El nombre es una cadena ASCII que sigue `[A-Za-z_][A-Za-z_0-9]*`, y no se pueden usar nombres iguales.

Si el rango de coincidencia total es el mismo, se da prioridad a la opción de la izquierda y a la iteración glotona. Por ejemplo, al hacer coincidir `(a|aa)(a?)` con `aa`, el grupo 1 es `a`. Al hacer coincidir `(a*)(a*)b` con `aaab`, el grupo 1 es `aaa`. En la iteración vacía, se interrumpe la ruta que vuelve a visitar la misma posición de entrada y el mismo estado. Por lo tanto, al hacer coincidir `(a?)*b` con `aaab`, el grupo 1 es el último `a`. Si solo fuera `b`, sería la cadena vacía.
En un grupo repetido, permanece el valor que se añadió por último. Si en iteraciones posteriores no se pasa por el grupo, lo que queda es el valor añadido anteriormente.

Al llamar a `boxrig_regex_matcher_result()` después de `MATCH`, se puede obtener un resultado inmutable. Para obtenerlo por número, se utiliza `boxrig_regex_result_get_capture()`, y para obtenerlo por nombre, se utiliza `boxrig_regex_result_get_named_capture()`. Si `participated` es false, no se ha participado. Si se ha participado con cadena vacía, el valor será true, y `start` y `end` serán iguales.

La posición de la captura se expresa en unidades de bytes UTF-8, tomando como 0 el inicio de la parte coincidente devuelta por `boxrig_regex_result_data()`. El criterio difiere de la posición dentro de toda la entrada devuelta por el comparador. Los extremos de la captura son límites escalares Unicode, y también se puede especificar el interior de un grafema. Por ejemplo, si `(a)\u{0301}` coincide con un carácter formado por `a` y un acento ligado, el grupo 1 es el rango de bytes `[0, 1)`.

Los resultados se pueden leer incluso después de liberar el comparador o el programa. Llama a `boxrig_regex_result_destroy()` para cada referencia que hayas terminado de usar. En la CLI, si especificas `--captures` al principio, podrás mostrar los intervalos por número y los no capturados.

```sh
printf 'zb' | build/boxrig-regex --captures '(?<missing>a)?(a*)b' 0 1
```

## Validar el nombre antes de guardar la configuración

Al llamar a `boxrig_regex_program_find_named_group()` en un programa compilado, se pueden obtener la existencia y el número de un nombre. No es necesario preparar entrada, un comparador ni un terminal. Por ejemplo, para validar `${path}` de una plantilla al guardarla, pase el nombre `path`.

```c
bool found;
size_t group;
boxrig_status status = boxrig_regex_program_find_named_group(
    program, "path", &found, &group);
```

Si el nombre está definido, `status` es `BOXRIG_STATUS_OK`, `found` es true y `group` es un número igual o superior a 1. Si no está definido, status permanece en `OK`, `found` es false y `group` es 0. En el lado de la aplicación, utilice este resultado para rechazar referencias no definidas. Se distingue entre mayúsculas y minúsculas, y las cadenas vacías o aquellas que no cumplen la gramática del nombre también se tratan como no definidas. Si el argumento es NULL, se devuelve `INVALID_ARGUMENT`. Para cualquier destino distinto de NULL, found y group se establecen en false y 0.

`path` de `(?<path>a)?b` está definido aunque no participe en la coincidencia. También se puede buscar un grupo cuyo número de iteraciones se ha establecido en 0 mediante `{0}`. Las referencias por número son válidas desde 0 hasta `boxrig_regex_program_group_count()`. El número 0 corresponde a toda la coincidencia y no tiene nombre. La búsqueda no reserva memoria ni vuelve a compilar, y tampoco modifica el contenido del programa ni el número de referencias. La serialización en caso de compartir el mismo programa es necesaria, al igual que con otras API.

## Compartir con el reconocedor de pantalla

Para compartir un programa, regístrelo con `boxrig_terminal_register_compiled_text_recognizer()`. Dado que el reconocedor mantiene una referencia al programa, podrá liberar la referencia del lado que llama después del registro. El tamaño de compilación ya está determinado por el programa. Al registrar, se utiliza el tamaño del escaneo, la instantánea y el resultado. La misma captura también está disponible en las API de registro existentes que reciben un patrón.

El resultado de la pantalla se obtiene pasando el ID del reconocedor, `match_id` y `result_set_revision` a `boxrig_terminal_text_recognizer_result()`. Dado que devuelve la captura realizada durante el reconocimiento, no se vuelve a realizar la comparación al obtenerlo. Tras cambios en el texto o el diseño, la actualización de la revisión del resultado o la desactivación del reconocedor, el resultado será `STALE`. Los resultados obtenidos con anterioridad siguen siendo válidos incluso después de la actualización o de la eliminación del terminal.

## Tamaño de la captura

Con `capture_capacity` se puede limitar el número de grupos y, con `capture_byte_capacity`, la cantidad de capturas mantenidas durante la comparación. Los valores predeterminados son 32 grupos y 16 MiB, y los valores máximos son 256 grupos y 256 MiB. Incluso si la entrada se alarga, la cantidad de capturas mantenidas durante la comparación no aumenta. Una expresión que no quepa en el espacio disponible genera un error de compilación. Una unidad de carga de procesamiento también incluye la copia de la información de los grupos dentro del límite máximo.

`result_byte_capacity` del reconocedor de pantalla limita, para cada conjunto de resultados, la suma de la secuencia de bytes de la coincidencia y la información de captura. El valor predeterminado es 16 MiB. Dado que el conjunto actual y el siguiente conjunto en escaneo existen simultáneamente, se mantiene un máximo de dos conjuntos. Si se supera el tamaño, se devuelve una notificación que indica incompletitud y no se publican los resultados parciales. La referencia a los resultados que la aplicación obtiene y mantiene no está incluida en este límite. La aplicación debe gestionar el momento de liberación y el número de resultados que mantiene.
