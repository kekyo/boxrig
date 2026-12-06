/* boxrig - Under MIT. Internal CPU image conversion. */
#ifndef BOXRIG_UI_PIXEL_ROWS_H
#define BOXRIG_UI_PIXEL_ROWS_H

#include <stddef.h>
#include <stdbool.h>
#include <stdint.h>

typedef enum boxrig_row_format {
    BOXRIG_ROW_ARGB32, /* Native-endian 0xAARRGGBB. */
    BOXRIG_ROW_RGBA8   /* RGBA bytes in texture order. */
} boxrig_row_format;

static inline uint8_t boxrig_scale_channel(uint8_t channel, uint8_t alpha)
{
    return (uint8_t)(((unsigned)channel * alpha + 127u) / 255u);
}

static inline uint32_t boxrig_premultiply_argb(uint8_t red, uint8_t green, uint8_t blue, uint8_t alpha)
{
    return (uint32_t)alpha << 24 | (uint32_t)boxrig_scale_channel(red, alpha) << 16 |
        (uint32_t)boxrig_scale_channel(green, alpha) << 8 | boxrig_scale_channel(blue, alpha);
}

/* Input and output rows are disjoint. Round opacity before multiplying RGB. */
void boxrig_ui_premultiply_row(const uint8_t *source, void *destination,
    size_t width, uint8_t opacity, boxrig_row_format format);

size_t boxrig_ui_premultiply_vector(const uint8_t *source, uint8_t *out,
    size_t width, uint8_t opacity, boxrig_row_format format);

/* Preserve left-to-right compositing when source and destination overlap. */
void boxrig_ui_composite_row(uint32_t *out, const uint32_t *source, size_t width, bool behind);
size_t boxrig_ui_composite_vector(uint32_t *out, const uint32_t *source, size_t width, bool behind);

#endif
