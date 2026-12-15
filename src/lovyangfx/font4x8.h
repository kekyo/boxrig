/* boxrig - Under MIT. A 4 x 8 cell, most significant bit at the top left. */
#pragma once

// The fourth column is spare in the 3-pixel ASCII strokes. Shift
// the top half for italic, then widen within each 4-bit scan line.
struct TinyLetter {
    uint32_t mask[4];
    static constexpr uint32_t italic(uint32_t m) { return ((m >> 1) & 0x77770000u) | (m & 0xffffu); }
    static constexpr uint32_t bold(uint32_t m) { return m | ((m >> 1) & 0x77777777u); }
    constexpr TinyLetter(uint32_t m) : mask{m, bold(m), italic(m), bold(italic(m))} {}
};

// Original three-pixel-wide ASCII strokes, one hex digit per scan line.
static constexpr TinyLetter tinyAscii[] = {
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
static constexpr uint32_t tinyShapes[] = {
    // U+2500 through U+257F.
    0x000f0000, 0x000ff000, 0x44444444, 0x66666666,
    0x000b0000, 0x000bb000, 0x44044044, 0x66066066,
    0x000a0000, 0x000aa000, 0x40404040, 0x60606060,
    0x00074444, 0x00077444, 0x00076666, 0x00077666,
    0x000c4444, 0x000cc444, 0x000e6666, 0x000ee666,
    0x44470000, 0x44477000, 0x66670000, 0x66677000,
    0x444c0000, 0x444cc000, 0x666e0000, 0x666ec000,
    0x44474444, 0x44477444, 0x66674444, 0x44476666,
    0x66676666, 0x66677444, 0x44477666, 0x66677666,
    0x444c4444, 0x444cc444, 0x666e4444, 0x444e6666,
    0x666e6666, 0x666ec444, 0x444ee666, 0x666ee666,
    0x000f4444, 0x000fc444, 0x000f7444, 0x000ff444,
    0x000f6666, 0x000fe666, 0x000f7666, 0x000ff666,
    0x444f0000, 0x444fc000, 0x444f7000, 0x444ff000,
    0x666f0000, 0x666fc000, 0x666f7000, 0x666ff000,
    0x444f4444, 0x444fc444, 0x444f7444, 0x444ff444,
    0x666f4444, 0x444f6666, 0x666f6666, 0x666fc444,
    0x666f7444, 0x444fe666, 0x444f7666, 0x666ff444,
    0x444ff666, 0x666fe666, 0x666f7666, 0x666ff666,
    0x000d0000, 0x000dd000, 0x44400444, 0x66600666,
    // Double rules followed by single/double, double/single, double/double.
    0x000f0f00, 0x55555555, 0x00074744, 0x00075555,
    0x00075755, 0x000c4c44, 0x000d5555, 0x000d5d55,
    0x44474700, 0x55575500, 0x55575700, 0x444c4c00,
    0x555d5500, 0x555d5d00, 0x44474744, 0x55575555,
    0x55575755, 0x444c4c44, 0x555d5555, 0x555d5d55,
    0x000f4f44, 0x000f5555, 0x000f5f55, 0x444f4f00,
    0x555f5500, 0x555f5f00, 0x444f4f44, 0x555f5555,
    0x555f5f55, 0x00074444, 0x000c4444, 0x444c0000,
    0x44470000, 0x11224488, 0x88442211, 0x99666699,
    0x000c0000, 0x44440000, 0x00070000, 0x00044444,
    0x000cc000, 0x66660000, 0x00077000, 0x00066666,
    0x000f7000, 0x44466666, 0x000fc000, 0x66664444,
    // U+2580 through U+259F. Round shared eighth boundaries as in block_glyph.c,
    // retaining a one-pixel right stroke when an eighth rounds down to zero.
    0xffff0000, 0x0000000f, 0x000000ff, 0x00000fff,
    0x0000ffff, 0x000fffff, 0x00ffffff, 0x0fffffff,
    0xffffffff, 0xffffffff, 0xeeeeeeee, 0xeeeeeeee,
    0xcccccccc, 0xcccccccc, 0x88888888, 0x88888888,
    0x33333333, 0x82828282, 0xa5a5a5a5, 0x7d7d7d7d,
    0xf0000000, 0x11111111, 0x0000cccc, 0x00003333,
    0xcccc0000, 0xccccffff, 0xcccc3333, 0xffffcccc,
    0xffff3333, 0x33330000, 0x3333cccc, 0x3333ffff,
};

static uint32_t tinyGlyph(const boxrig_render_cell &cell)
{
    if (cell.continuation || !cell.text_length) return 0;
    const auto *bytes = reinterpret_cast<const uint8_t *>(cell.text);
    const auto first = bytes[0];
    if (first >= ' ' && first <= '~') {
        const auto style = (cell.attributes & BOXRIG_CELL_BOLD ? 1u : 0u) |
                           (cell.attributes & BOXRIG_CELL_ITALIC ? 2u : 0u);
        return tinyAscii[first - ' '].mask[style];
    }
    // The core supplies complete UTF-8 clusters. Only their first scalar is drawn.
    if (first == 0xc2 && cell.text_length >= 2 && bytes[1] == 0xa0) return 0;
    if (first == 0xe2 && cell.text_length >= 3) {
        const unsigned c = ((bytes[1] & 63u) << 6) | (bytes[2] & 63u);
        if (c >= 0x500 && c < 0x5a0) return tinyShapes[c - 0x500];
        if (c >= 0x800 && c < 0x900) {
            // Braille dot order is 1,2,3,7 on the left and 4,5,6,8 on the right.
            static constexpr uint32_t dots[] = {
                0, 0xcc000000, 0x00cc0000, 0xcccc0000,
                0x0000cc00, 0xcc00cc00, 0x00cccc00, 0xcccccc00
            };
            static constexpr uint32_t bottom[] = {0, 0xcc, 0x33, 0xff};
            return dots[c & 7] | (dots[(c >> 3) & 7] >> 2) | bottom[(c >> 6) & 3];
        }
    }
    return tinyAscii['?' - ' '].mask[0];
}
