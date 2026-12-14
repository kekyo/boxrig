/* boxrig - Under MIT. Compare the public Arduino UI with the original 54 screens. */
#include <boxrig.h>
#include "demo.h"
#include <cassert>
#include <cstdio>

static lgfx::LGFXBase display(320, 240);
static unsigned frames;

static void show(void *context, const char *, const char *text, unsigned)
{
    auto &terminal = *static_cast<Boxrig *>(context);
    assert(terminal.print(text) == strlen(text));
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    ++frames;
    for (auto color : display.pixels) {
        uint8_t rgb[3];
        assert(fread(rgb, 1, 3, stdin) == 3);
        const auto expected = (rgb[0] / 8) * 2048 + (rgb[1] / 4) * 32 + rgb[2] / 8;
        if (color != expected)
            fprintf(stderr, "Frame %u: %04x instead of %04x\n", frames, color, expected);
        assert(color == expected);
    }
}

int main()
{
    Boxrig terminal;
    for (auto &color : display.pixels) color = 0;
    assert(terminal.begin(display) == BOXRIG_STATUS_OK);
    wrover_demo(&terminal, show);
    assert(frames == 54 && getchar() == EOF);
    puts("PASS all LovyanGFX terminal pixels match the reference demo");
}
