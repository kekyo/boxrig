/* boxrig - Under MIT. A 4 x 8 cell, most significant bit at the top left. */
#pragma once
#include <utf8proc.h>
extern "C" {
#include "../ui/glyph_fit.h"
}

// Original three-pixel-wide ASCII strokes, one hex digit per scan line.
static constexpr uint32_t tinyAscii[] = {
    0x00000000, 0x04444040, 0x0aa00000, 0x0aeaea00, // space ! " #
    0x04e8e2e4, 0x0a248a00, 0x04a4ca60, 0x04400000,
    0x02444420, 0x08444480, 0x00a4ea00, 0x0004e400,
    0x00000448, 0x0000e000, 0x00000040, 0x02244880,
    0x04aaaa40, 0x04c444e0, 0x0c2248e0, 0x0c2422c0, // 0
    0x02aae220, 0x0e8c22c0, 0x068caa40, 0x0e224440,
    0x04a4aa40, 0x04aa622c, 0x00040400, 0x00040448,
    0x00248420, 0x000e0e00, 0x00842480, 0x0c224040,
    0x04aae860, 0x04aaeaa0, 0x0cacaac0, 0x06888860, // @ A B C
    0x0caaaac0, 0x0e8c88e0, 0x0e8c8880, 0x0688ea60,
    0x0aaaeaa0, 0x0e4444e0, 0x02222a40, 0x0aacaaa0,
    0x088888e0, 0x0aeeaaa0, 0x0aceeaa0, 0x04aaaa40,
    0x0caac880, 0x04aaaa42, 0x0caacaa0, 0x068422c0,
    0x0e444440, 0x0aaaaa60, 0x0aaaaa40, 0x0aaaeea0,
    0x0aa44aa0, 0x0aa44440, 0x0e2448e0, 0x06444460,
    0x08844220, 0x0c4444c0, 0x04a00000, 0x000000e0,
    0x08400000, 0x0006aa60, 0x088caac0, 0x00068860, // grave a b c
    0x0226aa60, 0x0004ae60, 0x024e4440, 0x0006a62c,
    0x088caaa0, 0x04044440, 0x020222a4, 0x088acaa0,
    0x0c444460, 0x000eeaa0, 0x000caaa0, 0x0004aa40,
    0x000caac8, 0x0006aa62, 0x00068880, 0x000642c0,
    0x004e4460, 0x000aaa60, 0x000aaa40, 0x000aaee0,
    0x000a44a0, 0x000aa62c, 0x000e48e0, 0x06484460,
    0x04444440, 0x0c4244c0, 0x0005a000
};

// Use edge-to-edge strokes for the box families used by terminal applications.
// The two horizontal strokes of a double rule cross rows 3 and 5.
static uint32_t tinyRule(unsigned c)
{
    static constexpr uint32_t left = 0x000c0000, right = 0x00070000;
    static constexpr uint32_t up = 0x44440000, down = 0x00044444;
    static constexpr uint32_t corners[] = {right|down, left|down, right|up, left|up};
    if (c < 12 || (c >= 76 && c < 80)) {
        const auto line = (c & 2) ? up|down : left|right;
        return (c & 1) ? line | (line >> ((c & 2) ? 1 : 4)) : line;
    }
    if (c >= 80 && c < 109) {
        static constexpr uint32_t h = 0x000f0f00, v = 0x55555555;
        if (c == 80) return h;
        if (c == 81) return v;
        // Single/double, double/single, double/double.
        const unsigned k = (c - 82) / 3, style = (c - 82) % 3;
        const auto horizontal = style == 1 ? left|right : h;
        const auto vertical = style == 0 ? up|down : v;
        const bool hasLeft = k == 1 || k == 3 || k >= 5;
        const bool hasRight = k == 0 || k == 2 || k == 4 || k >= 6;
        const bool hasUp = k == 2 || k == 3 || k == 4 || k == 5 || k >= 7;
        const bool hasDown = k < 2 || (k >= 4 && k != 7);
        return (horizontal & (hasLeft ? (hasRight ? 0xffffffffu : 0xccccccccu) : 0x77777777u)) |
               (vertical & (hasUp ? (hasDown ? 0xffffffffu : 0xffffff00u) : 0x000fffffu));
    }
    if (c < 28) return corners[(c - 12) / 4] | ((c & 1) ? (corners[(c - 12) / 4] & (left|right)) >> 4 : 0);
    if (c < 44) return up|down|((c < 36) ? right : left) | ((c & 7) == 5 ? (c < 36 ? right : left) >> 4 : 0);
    if (c < 60) return left|right|((c < 52) ? down : up) | ((c & 7) == 7 ? (left|right) >> 4 : 0);
    if (c < 76) return left|right|up|down | (c == 63 ? (left|right) >> 4 : 0);
    if (c < 113) return corners[(c == 111 || c == 112) ? 114 - c : c - 109];
    if (c < 116) return (c == 114 ? 0u : 0x11224488u) | (c == 113 ? 0u : 0x88442211u);
    static constexpr uint32_t half[] = {left, up, right, down};
    return c < 124 ? half[c & 3] : ((c & 1) ? up|down : left|right);
}

static uint32_t tinyGlyph(const boxrig_cell_view &cell)
{
    if (cell.continuation || !cell.text_length) return 0;
    const auto *bytes = reinterpret_cast<const uint8_t *>(cell.text);
    int32_t c = bytes[0];
    if (c >= 128 && utf8proc_iterate(bytes, cell.text_length, &c) < 0) c = '?';
    if (c >= ' ' && c <= '~') {
        auto mask = tinyAscii[c - ' '];
        // The fourth column is spare in the 3-pixel ASCII strokes. Shift
        // the top half for italic, then widen within each 4-bit scan line.
        if (cell.attributes & BOXRIG_CELL_ITALIC)
            mask = ((mask >> 1) & 0x77770000u) | (mask & 0xffffu);
        if (cell.attributes & BOXRIG_CELL_BOLD)
            mask |= (mask >> 1) & 0x77777777u;
        return mask;
    }
    if (c == 0xa0) return 0;
    if (c >= 0x2500 && c <= 0x257f) return tinyRule(c - 0x2500);
    if (c >= 0x2800 && c <= 0x28ff) {
        // Braille dot order is 1,2,3,7 on the left and 4,5,6,8 on the right.
        static constexpr unsigned shift[] = {24, 16, 8, 22, 14, 6, 0};
        uint32_t dots = 0;
        for (unsigned i = 0; i < 7; ++i)
            if (c & (1u << i)) dots |= 0xccu << shift[i];
        return dots | ((c & 128) ? 0x33u : 0u);
    }
    if (c >= 0x2580 && c <= 0x259f) {
        if (c == 0x2591) return 0x82828282;
        if (c == 0x2592) return 0xa5a5a5a5;
        if (c == 0x2593) return 0x7d7d7d7d;
        boxrig_ui_block_rectangle rects[3];
        const auto n = boxrig_ui_block_glyph_rectangles(c, 4, 8, rects);
        uint32_t mask = 0;
        for (size_t i = 0; i < n; ++i) {
            const auto &r = rects[i];
            const auto line = (15u >> r.x) & (15u << (4 - r.x - r.width));
            for (unsigned y = r.y; y < r.y + r.height; ++y)
                mask |= line << (28 - 4*y);
        }
        return mask;
    }
    return tinyAscii['?' - ' '];
}
