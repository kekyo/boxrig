/* boxrig - Under MIT. */
#include "pixel_rows.h"
#include <string.h>

void boxrig_ui_premultiply_row(const uint8_t *source, void *destination,
    size_t width, uint8_t opacity, boxrig_row_format format)
{
    uint8_t *out = destination;
    for (size_t i = 0; i < width; i++, source += 4, out += 4) {
        uint8_t alpha = boxrig_scale_channel(source[3], opacity);
        uint8_t red = boxrig_scale_channel(source[0], alpha);
        uint8_t green = boxrig_scale_channel(source[1], alpha);
        uint8_t blue = boxrig_scale_channel(source[2], alpha);
        if (format == BOXRIG_ROW_RGBA8) {
            out[0] = red;
            out[1] = green;
            out[2] = blue;
            out[3] = alpha;
        } else {
            uint32_t pixel = (uint32_t)alpha << 24 | (uint32_t)red << 16 |
                (uint32_t)green << 8 | blue;
            memcpy(out, &pixel, sizeof(pixel));
        }
    }
}
