# Obtener, seleccionar y buscar cadenas del terminal

[English](../en/text.md) · [العربية](../ar/text.md) · Español · [Français](../fr/text.md) · [हिन्दी](../hi/text.md) · [日本語](../ja/text.md) · [한국어](../ko/text.md) · [Português](../pt/text.md) · [Русский](../ru/text.md) · [简体中文](../zh-CN/text.md)

Puede guardar el contenido de la visualización del terminal en un archivo, buscar cadenas o detectar la aparición de una salida específica. Estos procesos pueden utilizarse incluso con solo boxrig core, sin necesidad de abrir una pantalla. Al usar boxrig UI, también se pueden combinar la selección con el ratón, el resaltado de los resultados de búsqueda y el formato de los resultados de reconocimiento.

Para guardar el contenido de la visualización se utilizan instantáneas. Para la búsqueda del usuario, búsqueda de coincidencia exacta. Y para la detección de la salida, se emplean monitoreo y reconocimiento. A continuación, se muestra un ejemplo de cómo extraer una cadena de un terminal ya creado.

## Obtener una cadena

A continuación se muestra la función que extrae la cadena de la pantalla primary y del historial de desplazamiento desde un terminal ya creado. Se llama después de pasar los datos recibidos a `boxrig_terminal_feed()` en la aplicación. Por ejemplo, en el terminal del [ejemplo de core de README](../../README_es.md#interpretar-la-salida-del-terminal-sin-pantalla), el texto principal incluye `Hello`, excluyendo la secuencia de control indicada en texto en rojo. La instantánea devuelta en caso de éxito es propiedad del lado que realiza la llamada.

```c
#include <boxrig/terminal.h>

boxrig_status snapshot_text(boxrig_terminal *terminal,
    boxrig_text_snapshot **snapshot_out)
{
    boxrig_text_snapshot_options options = {
        .screen = BOXRIG_TEXT_SCREEN_PRIMARY,
        .range = NULL,
        .byte_capacity = 1024u * 1024u,
        .line_capacity = 12000
    };
    return boxrig_terminal_create_text_snapshot(terminal, &options, snapshot_out);
}
```

Desde `boxrig_text_snapshot_data()` se pueden obtener la cadena de bytes UTF-8 y su longitud. No asuma terminación en NUL. Guarde utilizando la longitud. Una vez finalizada la lectura, libere con `boxrig_text_snapshot_destroy()`. Incluso si el terminal se actualiza después de su generación, el contenido del snapshot no cambiará.

Si se supera el límite, se producirá `LIMIT_EXCEEDED`, y no se devolverá como éxito el documento parcial. Los resultados de préstamo, como `get_cell()`, que leen temporalmente únicamente las celdas de la pantalla, solo son válidos hasta el siguiente actualizado del terminal.

## Línea de visualización y línea lógica

Las líneas que se han saltado debido a que el ancho del terminal es estrecho se tratan como una única línea lógica. El salto de línea normal constituye el límite entre líneas lógicas. En las capturas de pantalla y las búsquedas, no se añaden caracteres al salto de línea y el límite entre líneas lógicas se proyecta como LF.

La posición se representa no solo mediante el número de línea en la pantalla, sino también mediante el tipo de pantalla, el ID de línea lógica, la posición de columna y la revisión. La pantalla primary incluye el historial de desplazamiento, mientras que la pantalla alternate se trata como un documento distinto. No se puede tratar el interior de caracteres de ancho amplio ni de caracteres combinados como un límite de selección arbitrario.

## Selección y copia

En la vista de la UI existen, por lo general, las API de selección por elección y de selección rectangular. Se inicia con `begin_selection()` o `begin_selection_with_options()` y se actualiza el punto final con `update_selection()`. Al utilizar el resultado de la prueba de impacto conforme al posicionamiento de los caracteres, se puede hacer coincidir la apariencia con la interacción, incluso con caracteres bidireccionales.

Para cambiar la forma o las unidades durante la selección, se utiliza `boxrig_ui_view_update_selection_with_options()`. Al conservar las posiciones iniciales y finales del puntero, se puede pasar de una selección normal a una selección rectangular y volver de nuevo a la selección por palabra o por línea. Incluso si el punto de inicio o de final se desplaza fuera de la pantalla, no es necesario restablecer la posición de desplazamiento. Al pasar el resultado de la prueba de colisión del nuevo punto final, se actualizan conjuntamente la forma y el punto final. Si es `NULL`, se utiliza el punto final actual.
Se trata como una actualización de la misma selección, por lo que no se producen selecciones vacías intermedias ni copias al portapapeles del sistema operativo. Cuando cambian la cuadrícula, las dimensiones de los caracteres, los componentes de análisis o los caracteres del punto de inicio y del punto final conservados, esa posición se invalida. En ese caso, o si se produce un fallo por exceso de capacidad o por falta de memoria, se conservan la forma y el rango anteriores.

La copia se obtiene con `boxrig_ui_view_create_selection_snapshot()`. La selección rectangular se proyecta línea por línea de la visualización, sin solapar caracteres de ancho amplio, e insertando LF entre líneas. Aunque se modifique el aspecto de la selección, el texto principal obtenido no cambia.

La copia rectangular elimina, de forma predeterminada y únicamente dentro de la selección, celdas vacías y espacios de un solo byte (U+0020) que se extienden hasta el extremo derecho visible de cada línea física. Si hay caracteres a la derecha de la selección, se conservan los espacios anteriores a ellos. No se eliminan los espacios de ancho completo, NBSP ni los espacios que contienen caracteres combinados. La comprobación se realiza según las columnas de visualización, y los caracteres restantes se emiten en el orden lógico dentro de la línea. Por ello, a diferencia del proceso que simplemente corta el final de una cadena, también se aplica a caracteres bidireccionales.

Si se desea mantener los espacios en blanco, establezca `BOXRIG_UI_RECTANGULAR_COPY_PRESERVE_SPACES` en `boxrig_ui_view_config.rectangular_copy_policy`. El valor predeterminado es `BOXRIG_UI_RECTANGULAR_COPY_TRIM_TRAILING_SPACES`. Una vez creado, puede modificarlo con `boxrig_ui_view_set_rectangular_copy_policy()` y obtenerlo con `boxrig_ui_view_get_rectangular_copy_policy()`.
Incluso si se cambia la directiva, la selección mostrada y el rango no varían, y se puede copiar de nuevo a partir de la misma selección. No afecta a la selección normal. Esta directiva a nivel de vista también se aplica a las copias a PRIMARY y al CLIPBOARD.

También se conservan las líneas que quedan vacías tras la eliminación, y se inserta un LF entre cada línea. Por ejemplo, si la segunda línea está vacía, el resultado es `abc\n`. Si las tres líneas están vacías, el resultado es `\n\n`. No se añade ningún LF adicional al final. Si una selección de ancho positivo se convierte en una cadena vacía, la operación tiene éxito y el destino de copia puede actualizarse con un cuerpo de texto vacío. El tamaño de copia se comprueba con el cuerpo de texto tras la eliminación. En caso de exceso de tamaño, falta de memoria o invalidación de la selección, no se devuelve ningún cuerpo de texto parcial. El llamante debe conservar el portapapeles existente.

Al actualizar un rectángulo y hacer que los límites izquierdo y derecho coincidan, se obtiene una selección vacía que conserva el punto de inicio. La actualización tiene éxito y, al moverse hacia la izquierda o la derecha, se puede continuar seleccionando desde el mismo punto de inicio. En este estado, las consultas de filas y rangos son 0 y no existe ningún rango para renderizar. La copia devuelve `BOXRIG_UI_UNAVAILABLE`. Trate el portapapeles existente sin sobrescribirlo. Al llamar a `clear_selection()`, se cancela la selección, incluido el punto de inicio.

Los vértices del rectángulo se mantienen mediante el ID de línea lógica y la posición de inicio de la línea física. Tras el desplazamiento, sincroniza el modelo y actualiza los puntos finales con los resultados del nuevo test de colisión. A los números de línea dentro de la pantalla para la selección y el recorte de líneas les corresponden `anchor_visual_row_valid`, `focus_visual_row_valid`, `visual_start_row_valid` y `visual_row_valid`.
Si estos son `false`, la línea objetivo se encuentra fuera de la pantalla o en una pantalla oculta, y el valor del número de línea es 0. `row_sequence` representa el orden desde el inicio de todo el rectángulo, incluida la zona fuera de la pantalla.

El rectángulo se puede extender más allá de la altura de la pantalla, incluido el historial de desplazamiento que se mantiene. El componente de renderizado nativo conecta al vista el mismo análisis de caracteres que se utiliza al mostrar. Incluso en líneas que nunca se han mostrado, no se separan los caracteres de ancho completo ni los caracteres combinados, y la columna de caracteres bidireccionales se hace coincidir con el texto principal. La copia se realiza sobre todo el rectángulo, y se inserta LF entre cada línea física, incluidas las líneas con salto de línea. El renderizado se realiza únicamente sobre la parte visible actual.

En los componentes de renderizado propios, cree el handle del componente de análisis con `boxrig_ui_fragment_layout_provider_create()` y regístrelo en `boxrig_ui_view_set_fragment_layout_provider()`. La función de análisis devuelve una correspondencia completa de columnas para la pantalla y la fila física especificadas, con derechos de propiedad. No es necesario modificar la posición de visualización ni realizar el renderizado. Está prohibido actualizar el terminal durante el análisis, reentrar en operaciones de selección o desechar el handle.
También registre la función que devuelve la revisión de las condiciones de análisis y, si modifica la fuente o la dirección del texto, actualice el valor a no nulo. El rectángulo creado con las condiciones antiguas pasará a `STALE` y ya no podrá copiarse.

El propietario del componente de análisis llama a `boxrig_ui_fragment_layout_provider_destroy()` al finalizar. La vista mantiene la referencia, pero no llama a las funciones de análisis ni al contexto después de su destrucción. Puede que la vista finalice antes. La sustitución o cancelación del registro son condiciones para que el rectángulo existente quede invalidado. Si se desea heredar la selección existente en el primer registro, utilice un componente de análisis con la misma política de visualización. La información de posición de los caracteres mostrados antes del intercambio se mantiene hasta que se confirme el siguiente renderizado.
Sin embargo, para la nueva selección se utilizarán los resultados del análisis tras el intercambio.

Los resultados del análisis se tratan una línea por línea, y también se comprueba el límite de una línea con `maximum_retained_layout_bytes`. Al número de líneas que se mantienen en la selección, al rango de texto principal y al tamaño de la copia se les aplican respectivamente los límites de la configuración de la vista. En caso de superar el límite o de que el análisis o la reserva fallen, no se sustituyen los resultados parciales. Se mantiene la selección realizada hasta ese momento. Las líneas no ASCII fuera de la pantalla que no cuentan ni con componentes analizados ni con un layout de visualización rechazan la actualización como `UNAVAILABLE`.

Para examinar las celdas del historial de desplazamiento sin mover la posición de visualización, se utiliza `boxrig_terminal_get_text_fragment_cell()`. `boxrig_terminal_resolve_text_fragment_cell()` normaliza también las celdas continuas de caracteres de ancho amplio al inicio del carácter, y devuelve el rango de todo el carácter. Dado que el índice de la línea física puede cambiar con la actualización del terminal, si lo guardas, verifica el ID de línea lógica con la revisión.

El proceso de pasar el resultado de la selección al SO y la solicitud OSC 52 desde una aplicación dentro del terminal son independientes. Para el permiso y el procesamiento de finalización de este último, consulte [Colaboración con el host](./host-integration.md).

## Buscar con coincidencia exacta

En el núcleo, se crea la búsqueda con `boxrig_terminal_create_text_search()` y se continúa pasando un límite superior positivo de carga de procesamiento a `boxrig_text_search_resume()`. En la interfaz de usuario, `boxrig_ui_view_begin_search()` y `resume_search()` gestionan el estado de búsqueda y el resaltado de los resultados.

La cadena de búsqueda coincide exactamente en unidades de byte UTF-8. Se puede especificar si se realiza coincidencia desde el principio o desde el final, desde la posición de inicio, o si se salta una sola vez más allá de la posición de inicio. El ignorar mayúsculas y minúsculas, la normalización Unicode y la búsqueda con cualquier expresión regular no están incluidos en esta API de búsqueda.

Los resultados son "En curso", "Coincide" y "No encontrado". Si es "En curso", devuelve el control al bucle de eventos y reanuda. Si, tras una coincidencia, mueves la posición de visualización con `reveal_search_result()`, sincroniza el modelo y luego realiza el renderizado.

## Monitorear la aparición de una cadena

A `register_text_monitor()` se le especifica una cadena, la pantalla a monitorear y si se incluye el contenido existente al momento del registro. `FUTURE_ONLY` notifica únicamente las coincidencias generadas por cambios en el texto principal después del registro. El desplazamiento de la posición de visualización o el reajuste de salto de línea con el mismo texto principal no constituyen una nueva aparición.

`EXISTING_AND_FUTURE` busca primero a partir de una instantánea en la que el cuerpo del texto al registrarse está fijado. Al pasar el límite de carga de procesamiento a `dispatch_text_monitors()` y continuar el escaneo, publica las coincidencias existentes en el orden de documentos primary y alternate, y las coincidencias generadas entre ellas en el orden de modificación. Los eventos contienen información que distingue entre el contenido existente y las nuevas apariciones. La aplicación echa un vistazo a los eventos y los consume después de procesarlos.
No se llamarán los callbacks de la aplicación durante el análisis.

Incluso si se pierden notificaciones por falta de espacio, la entrada del terminal y la actualización de la pantalla continuarán. `text_monitor_needs_rescan()` se volverá verdadero y, cuando haya espacio disponible en la cola de notificaciones, se recibirá `RESCAN_REQUIRED`. La aplicación debe procesar los eventos restantes y llamar a `rescan_text_monitor()` para volver a escanear el texto actual. El estado que requiere un nuevo escaneo persistirá hasta que se complete con éxito. Lo que se puede obtener con el nuevo escaneo es la coincidencia actual. Las cadenas que aparecieron y desaparecieron mientras se perdían las notificaciones no se pueden restaurar.

El tamaño de la supervisión se especifica en `boxrig_terminal_config` al generar el terminal.

| Objeto | Límite máximo predeterminado | Tratamiento en caso de exceso |
| --- | --- | --- |
| Número de registros/cadena de registros totales | 32 entradas/256 KiB | Rechazar el registro y no dejar un estado de registro intermedio |
| Captura de estado del contenido existente | 8 MiB, 262,144 líneas lógicas | Rechazar el registro o el nuevo escaneo, y no devolver el cuerpo de texto intermedio como exitoso |
| Nuevas apariciones que se conservan durante el primer escaneo | 1,024 por vigilancia | Se requiere un nuevo escaneo |
| Cola de notificaciones que se pasa a la aplicación | 4,096 en todo el terminal | Se requiere un nuevo escaneo |
| Contenido que se registra a partir de un único cambio en el cuerpo de texto | 1 MiB, 4,096 líneas lógicas | Continuar actualizando la pantalla. Se requiere un nuevo escaneo |

## Conectar los resultados del reconocimiento con la decoración y las operaciones

`register_text_recognizer()` es una API de expresión regular con un rango limitado para detectar URLs, etc. La sintaxis aceptada es la siguiente.

| Sintaxis | Significado |
| --- | --- |
| Carácter UTF-8, `.` | El carácter literal o, en el caso del punto, cualquier valor escalar Unicode |
| Clases de caracteres, rangos y negación | Coincidencia con un conjunto de caracteres |
| Agrupación y alternancia | Agrupar expresiones o elegir entre varias |
| `?`, `*`, `+`, `{m}`, `{m,n}` | Repetición. También se limita el máximo que se puede especificar en un intervalo finito. |
| `^`, `$` | Inicio y fin de una línea lógica |
| `\n`, `\r`, `\t`, `\\`, `\u{scalar}` | Salto de línea, retorno, tabulador, barra inversa, valor escalar especificado |
| `\d`, `\s`, `\w` | Dígitos ASCII, espacio en blanco, caracteres de palabra |

No se pueden utilizar expresiones que coincidan también con la cadena vacía, referencias hacia atrás, anticipación y posposición, recursión ni clases de caracteres dependientes de la configuración regional. Tampoco se realiza la normalización Unicode ni la equiparación de mayúsculas y minúsculas. Si el registro falla, compruebe el diagnóstico y la posición de los bytes dentro del patrón.

El reconocimiento se realiza para cada línea lógica formada por saltos de línea consecutivos, y no trasciende los saltos de línea normales. Se selecciona la primera coincidencia desde la izquierda. Si hay varias con la misma posición de inicio, se utiliza la coincidencia más larga. Las coincidencias no se superponen entre sí, y los extremos se limitan a los límites de grafemas que no fragmentan el carácter de unión.

Durante el registro, se especifican la compilación, la longitud de línea, el número de resultados y el límite de cantidad almacenada. Con los valores predeterminados de `boxrig_text_recognizer_limits_default()`, se pueden manejar hasta 1 MiB y 1.048.576 columnas por línea, hasta 4.096 coincidencias por línea y hasta 65.536 coincidencias para todo el reconocedor. Con `resume_text_recognizers()` se divide el procesamiento y se obtienen los eventos y los resultados actuales.
El límite de tamaño del documento se verifica en el proceso de continuación tras el registro. Incluso si el registro tiene éxito, si el documento supera el límite, se notifica `SCOPE_INCOMPLETE`. Todos los resultados notificados ya están confirmados, pero puede que quede pendiente el proceso de liberación de los resultados antiguos. Continúa hasta que `more_work_out` sea false. El límite de volumen de trabajo no es un límite de tiempo de ejecución. La asignación de memoria, la generación de una única captura, etc., no se dividen a mitad de camino.

Si se establece la anotación de texto de la UI dentro del alcance reconocido, se pueden aplicar color y subrayado. Cuando se recibe `RESCAN_REQUIRED`, se eliminan los adornos aplicados por ese reconocedor y se vuelve a escanear. `SCOPE_INCOMPLETE`, en el que la longitud de la línea o el número de coincidencias alcanza el límite, no representa un resultado completo. Si en una consulta de resultados se devuelven `INCOMPLETE` o `STALE`, tampoco se deben aplicar los resultados anteriores al texto actual.
Al hacer clic, la aplicación consulta el resultado de reconocimiento actual y luego ejecuta la operación.

La búsqueda de coincidencia exacta, el monitoreo de cadenas y el reconocimiento mediante expresiones regulares son APIs separadas. No se puede utilizar el prototipo anterior de búsqueda de conversión como la función de búsqueda actual.

## Manejo de la posición y el volumen de procesamiento tras la actualización

Los snapshots conservan el texto principal en el momento de su obtención, pero el cursor de búsqueda y el rango se ven afectados por las actualizaciones del terminal. Si se devuelve `STALE`, no apliques directamente la posición anterior al texto actual. Elige entre volver a obtener, volver a buscar o volver a verificar mediante `rebase_text_range()` según el uso.

El límite de volumen de procesamiento se especifica con un número entero, como el número de celdas o bytes a escanear. Divida el trabajo con un límite pequeño y procese también la entrada y el renderizado. Al distinguir entre insuficiencia de capacidad, rango inválido y resultados antiguos, podrá manejar historiales largos sin detener la UI.

[API del núcleo](../../include/boxrig/terminal.h), [API de selección y búsqueda de la UI](../../include/boxrig/ui/view.h), [índice de la documentación](./index.md)
