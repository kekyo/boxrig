/* boxrig - Under MIT. Compact character/color pairs in display order. */
#ifndef BOXRIG_COMPACT_VECTOR_H
#define BOXRIG_COMPACT_VECTOR_H
#include <stdint.h>
#include <stddef.h>

size_t boxrig_compact_store_vector(uint8_t *pairs, const uint8_t *text, size_t count, uint8_t color);
#endif
