# Carga de procesamiento y capacidad de retención del procesamiento de caracteres

[English](../en/text-workload-measurements.md) · [العربية](../ar/text-workload-measurements.md) · Español · [Français](../fr/text-workload-measurements.md) · [हिन्दी](../hi/text-workload-measurements.md) · [日本語](../ja/text-workload-measurements.md) · [한국어](../ko/text-workload-measurements.md) · [Português](../pt/text-workload-measurements.md) · [Русский](../ru/text-workload-measurements.md) · [简体中文](../zh-CN/text-workload-measurements.md)

Se explica cómo comprobar el consumo de procesamiento y la cantidad de memoria utilizados en búsquedas, vigilancia de apariciones, reconocimiento de expresiones regulares y copia y pegado. El controlador de medición genera una entrada que contiene un historial largo y numerosas coincidencias, y emite las celdas y bytes visitados, la cantidad de memoria reservada y el número máximo de elementos en la cola de notificaciones. Para conocer cómo usar la API y ver ejemplos de código breves, consulta la [Guía de cadenas](./text.md).

## Funcionalidad objetivo

Se aplica a la reanudación de la búsqueda de coincidencia exacta, al escaneo inicial de la vigilancia de apariciones y a las notificaciones de cambios, al reconocimiento mediante expresiones regulares, y a la copia y pegado de cadenas. Se cuentan las celdas y bytes procesados, la unidad de trabajo de la API pública y la cantidad reservada, y se verifican los límites máximos de volumen procesado y de volumen mantenido. El tiempo transcurrido no se utiliza para determinar si una prueba normal ha superado o no los criterios.

## Cómo ejecutar

Se ejecuta en la raíz del repositorio. Consulte la [guía de compilación](./building.md) para el entorno de compilación.

```sh
make measure-text-workloads
```

Inicia cada workload en un proceso separado y emite en la salida estándar las líneas que comienzan con `MEASURE text workload=...`. Solo la compilación de medición define `BOXRIG_MEASURE_TEXT_WORKLOADS` y la biblioteca normal no incluye contadores ni ramas de medición. La configuración de compilación predeterminada es `-O2 -g`, y no se incluyen ASan/UBSan. La creación de la entrada y el procesamiento de medición se pueden consultar en [measure_text_workloads.c](../../tests/measure_text_workloads.c), mientras que la compilación y los objetos de ejecución se pueden revisar en [Makefile](../../Makefile).

La condición para actualizar manteniendo numerosas coincidencias existentes puede ejecutarse por separado tras la compilación.

```sh
build/text-measurement/measure_text_workloads recognizer-retained-matches
```

En las pruebas globales, se utiliza el `self-test` de este controlador para verificar la coherencia entre el recuento y el resultado con entradas pequeñas. Si se guardan los resultados, también se deben registrar el commit objetivo, la entrada, la configuración de compilación y el entorno de ejecución.

## Entrada e indicadores

| workload | Entrada, Objetivo |
| --- | --- |
| `maximum-scrollback` | 1 columna, búsqueda de coincidencias con un historial de desplazamiento de 1.048.576 líneas |
| `long-soft-wrap` | búsqueda de coincidencias con 1 línea lógica compuesta por 262.145 `a` |
| `many-matches` | enumerar 65.536 líneas de `hit` en la vigilancia inicial |
| `continuous-output` | añadir 256 líneas de `hit` antes de escanear los datos iniciales de 1 MiB |
| `large-copy-paste` | enviar un snapshot de 1 MiB en 16 fragmentos de 64 KiB cada uno |
| `recognizer-long-line` | Reconocer 1,048,576 caracteres `a` como un único caso con `a+` |
| `recognizer-many-patterns` | Registrar 32 reconocedores para 4,096 caracteres `a` |
| `recognizer-continuous-output` | Cambiar alternadamente la misma línea lógica 4,096 veces entre `hit` y `miss` |
| `recognizer-off-viewport` | Reconocer el `target` situado al principio del historial de desplazamiento de 262,143 líneas |
| `recognizer-retained-matches` | Actualiza otra fila manteniendo las 1,024 coincidencias existentes, y verifica el identificador de las coincidencias |

La última condición es para la ejecución individual, y `make measure-text-workloads` ejecuta las 9 condiciones iniciales. En las 9 condiciones iniciales, se establece en 0 el volumen no sujeto a medición, como el de imágenes y notificaciones. Para el volumen de eventos, se asigna el número necesario y un margen al final, diferenciando la verificación de *overflow* de la medición del volumen conservado. De estas, las 4 condiciones correspondientes al reconocedor establecen el volumen de *dirty line* en 1, y también se verifica que no se conserve todo el historial de discrepancias.

| Campo de salida | Significado |
| --- | --- |
| `fragments`, `projected_bytes` | Número de fragmentos de línea física en el historial de desplazamiento y en la pantalla, cantidad de bytes UTF-8 del texto lógico objetivo |
| `visited_cells`, `visited_bytes` | Cantidad realmente visitada mediante hash, proyección, búsqueda y monitoreo |
| `work_units`, `dispatches` | Cantidad consumida desde el presupuesto público, número de llamadas con un presupuesto de 4,096 |
| `recognizers`, `events`, `matches` | Reconocedores registrados, eventos extraídos, número de coincidencias |
| `input_bytes`, `paste_chunks` | Número de bytes de entrada a procesar, número de fragmentos enviados mediante pegado |
| `allocations`, `allocation_peak_bytes` | Número de asignaciones en el intervalo de medición, valor máximo de la cantidad simultáneamente en vida de asignaciones iniciadas en dicho intervalo |
| `peak_rss_kib` | RSS máximo durante el período de vida del proceso, incluida la construcción de la entrada |
| `event_queue_high_water`, `staging_queue_high_water` | Número máximo de eventos mantenidos simultáneamente en las colas pública y en espera de monitoreo |
| `recognizer_event_queue_high_water` | Número máximo de elementos que se mantienen en la cola de eventos de reconocimiento |
| `recognizer_prepare_steps`, `recognizer_unbudgeted_prepare_steps` | Número de pasos de procesamiento de fin de línea, UTF-8, límite y preparación del reconocimiento, de los cuales no se incluyeron en el presupuesto |
| `recognizer_cursor_creations` | Número de veces que se reservó nuevamente el área de estados del NFA |
| `recognizer_match_identity_comparisons` | Número de veces que se compararon coincidencias y identificadores ya conservados |

Los elementos que se miden varían según la condición, y los elementos para los que no se establece un valor quedan en 0. Por ejemplo, `recognizer-retained-matches` es una condición que examina el mantenimiento de identificadores y el número de comparaciones, y no mide RSS.

## Cómo leer el volumen de procesamiento y el volumen de retención

La búsqueda de coincidencia exacta no cuenta con un índice adicional y continúa con un barrido lineal con presupuesto. También se pueden procesar líneas lógicas largas de una sola vez divididas en varias partes, y se pueden consultar el consumo total y el número de reanudaciones mediante `work_units` y `dispatches`. En el monitoreo, se escanea una instantánea inicial que no se modifica, y los eventos futuros ocurridos durante ese intervalo se mantienen con capacidad fija. El hash del contenido se recalcula para las líneas modificadas.

El reconocedor también incluye en el presupuesto la búsqueda al final de línea y los procesos preparatorios de UTF-8, y reutiliza el dominio de estados del NFA. `recognizer_unbudgeted_prepare_steps` es una métrica que comprueba si se han omitido pasos preparatorios en el presupuesto. En `recognizer-retained-matches` también se verifica que se conserven los identificadores de las coincidencias de las líneas que no se actualizaron.

Al copiar, se crea un snapshot que contiene los datos del rango necesario. Al pegar, se envían divididos en transacciones existentes. Que `work_units` sea 0 bajo esta condición no significa que no se haya realizado copia ni envío. Por favor, lea por separado las unidades consumidas por el proceso de reanudación de la búsqueda, y el número de bytes y el número de fragmentos de la copia y el pegado.

El tamaño reservado se cuenta mediante el wrapper del enlazador. En las condiciones de medición que se inician después de haber construido los datos iniciales, el tamaño reservado de dichos datos no se incluye en `allocation_peak_bytes`. Dado que RSS también incluye los datos iniciales, ambos tienen un rango de medición diferente.

## Límites y API relacionadas

Con esta medición se puede verificar el volumen de procesamiento, el volumen retenido y la coherencia de los resultados con la entrada especificada y la configuración de capacidad. RSS también depende del SO y del allocator. No lo interpretes como tiempo de operación general ni como comparación de velocidad con otros terminales.

Para especificar el presupuesto y la capacidad, así como para obtener los resultados, consulta la [Guía de cadenas](./text.md). Para el método de gestión actual, consulta el [Diseño interno](./development/internals.md). La diferencia entre el prototipo de conversión Unicode y las funciones públicas se explica en la [Evaluación del prototipo de conversión de búsqueda](./search-capability-prototype.md).

[Índice de documentación](./index.md)
