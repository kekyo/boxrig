/* boxrig - Under MIT. Check a 320x240 RGB24 recording of BoxrigScroll at 30 fps. */
#include <boxrig/terminal.h>
#include "font4x8.h"
#include <cstdio>

static unsigned char pixels[240][320][3];

// The 8x16 demo doubles each 4x8 font pixel. Read the two digits of each
// line number by matching contrast, including inverted foregrounds.
static unsigned digit(unsigned row, unsigned column, bool inverted)
{
    unsigned best = 10;
    int least = 32;
    for (char ch = '0'; ch <= '9'; ++ch) {
        boxrig_render_cell cell{};
        cell.text = &ch;
        cell.text_length = 1;
        const auto mask = tinyGlyph(cell);
        int errors = 0;
        for (unsigned i = 0; i < 32; ++i) {
            const auto y = row * 16 + i / 4 * 2;
            const auto x = column * 8 + i % 4 * 2;
            const int sum = pixels[y][x][1] + pixels[y+1][x][1] +
                pixels[y][x+1][1] + pixels[y+1][x+1][1];
            const bool lit = sum > 4 * 92;
            if ((lit != inverted) != bool(mask & (0x80000000u >> i))) ++errors;
        }
        if (errors < least) {
            least = errors;
            best = ch - '0';
        }
    }
    return least <= 3 ? best : 10;
}

struct Phase {
    unsigned top;
    unsigned first, last; // Inclusive row numbers, both zero for no highlight.
    bool linear;
};

static bool matches(Phase phase)
{
    for (unsigned row = 0; row < 15; ++row) {
        const auto number = phase.top + row;
        const bool active = number >= phase.first && number <= phase.last;
        if (digit(row, 4, active) != number / 10 || digit(row, 5, active) != number % 10)
            return false;
        // The last pixel column is spare in every ASCII letter.
        for (unsigned col = 0; col < 39; ++col) {
            const bool marked = active && (col >= 4 || (phase.linear && number != phase.first)) &&
                (col <= 5 || (phase.linear && number != phase.last));
            unsigned sum = 0;
            for (unsigned i = 0; i < 16; ++i) sum += pixels[row*16+i][col*8+7][1];
            if ((sum > 16*96) != marked) return false;
        }
    }
    // The viewport covers 15 of 25 rows. Sample inside and outside the thumb.
    const auto origin = (phase.top - 1) * 96 / 10;
    return pixels[origin+8][314][1] > 65 && pixels[origin+135][314][1] > 65 &&
        pixels[origin > 50 ? 8 : 230][314][1] < 65;
}

int main()
{
    const Phase expected[] = {
        {11,0,0,false}, {1,0,0,false}, {1,2,4,false}, {2,2,4,false},
        {2,2,5,false}, {1,2,5,false}, {1,0,0,false}, {1,2,4,true},
        {11,0,0,false}, {1,2,4,true}, {1,0,0,false}, {11,0,0,false},
        {11,12,14,false}, {11,0,0,false}
    };
    constexpr unsigned count = sizeof(expected) / sizeof(*expected);
    unsigned phase = 0, held = 0, frames = 0, transitions = 0, partial = 0;
    while (const auto bytes = fread(pixels, 1, sizeof(pixels), stdin)) {
        if (bytes != sizeof(pixels)) return 1;
        ++frames;
        if (matches(expected[phase])) {
            if (partial) {
                fprintf(stderr, "Unstable display at frame %u in state %u\n", frames, phase+1);
                return 1;
            }
        } else {
            if (held >= 10 && phase + 1 < count && matches(expected[phase+1])) {
                ++phase;
                held = 0;
            } else if (held >= 10 && phase + 1 < count && ++partial <= 3) {
                // A camera exposure may overlap an LCD transfer.
                ++transitions;
                continue;
            } else {
                fprintf(stderr, "Unexpected display at frame %u in state %u\n", frames, phase+1);
                return 1;
            }
        }
        partial = 0;
        ++held;
    }
    printf("frames=%u states=%u transitions=%u\n", frames, phase+1, transitions);
    return ferror(stdin) || phase + 1 != count || held < 10;
}
