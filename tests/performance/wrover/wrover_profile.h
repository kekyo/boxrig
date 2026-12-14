/* boxrig - Under MIT. Counters only linked by the fixed-input benchmark. */
#pragma once
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
/* All elapsed times are in microseconds. */
typedef struct wrover_sample {
    uint32_t feeds, parse, sync, draws, rows, cells, changed, sent, spans;
    uint32_t solid, half, raster, wait, push, draw;
} wrover_sample;
extern wrover_sample sample;
uint32_t sample_time(void);
void sample_present(void);
#ifdef __cplusplus
}
#endif
