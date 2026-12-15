/* boxrig - Under MIT. Two hand-drawn glyphs for the default 4x8 grid. */
#pragma once
#include <boxrig_vt.h>
#include <string.h>

static bool sample_glyph(void *, const boxrig_render_cell &cell,
                         uint8_t *bits, size_t width, size_t height)
{
    // Honor the complete cluster. Both UTF-8 spellings of é use the same ink.
    static const uint8_t acute[] = {0x20, 0x40, 0x00, 0x60, 0xa0, 0xc0, 0x60, 0x00};
    static const uint8_t character[] = {0x10, 0xff, 0x81, 0x3c, 0x08, 0xfe, 0x10, 0x30};
    if (height != 8) return false;
    const uint8_t *rows;
    if (width == 4 && ((cell.text_length == 3 && !memcmp(cell.text, "e\xcc\x81", 3)) ||
                       (cell.text_length == 2 && !memcmp(cell.text, "é", 2))))
        rows = acute;
    else if (width == 8 && cell.text_length == 3 && !memcmp(cell.text, "字", 3))
        rows = character;
    else
        return false;
    for (size_t y = 0; y < height; ++y)
        for (size_t x = 0; x < width; ++x)
            bits[y * width + x] = (rows[y] >> (7 - x)) & 1;
    return true;
}
