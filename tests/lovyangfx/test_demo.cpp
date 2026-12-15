/* boxrig - Under MIT. Compare every demo frame with the original RGB565 readbacks. */
#include <boxrig.h>
#include "demo.h"
#include <algorithm>
#include <cassert>
#include <cstdio>
#include <cstring>
#if defined(ESP_PLATFORM)
#include <esp_heap_caps.h>
#endif

static lgfx::LGFXBase display(320, 240);
static unsigned frames;
static FILE *reference;

static void show(void *context, const char *event, const char *text, unsigned)
{
    auto &terminal = *static_cast<Boxrig *>(context);
    assert(terminal.write(reinterpret_cast<const uint8_t *>(text), strlen(text)) == strlen(text));
    size_t cells;
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK);
    if (!strcmp(event, "character")) assert(cells == 2);
    if (!strcmp(event, "right-edge")) assert(cells == 1);
    if (!strcmp(event, "reference")) {
        boxrig_cursor_view cursor;
        boxrig_terminal_get_cursor(terminal.terminal(), &cursor);
        assert(cursor.visible && cursor.row == 17 && cursor.column == 16);
        for (int i = 0; i < 16; i++) {
            boxrig_cell_view cell;
            assert(boxrig_terminal_get_cell(terminal.terminal(), 5 + i / 8, 2 + 4 * (i % 8), &cell) == BOXRIG_STATUS_OK);
            assert(cell.background.index == i);
        }
    }

    // Force a fresh raster, including blanks. Never touch the six unused lines.
    const auto partial = display.pixels;
    std::fill_n(display.pixels.begin(), 320 * 234, 0xdead);
    terminal.invalidate();
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 720);
    assert(display.pixels == partial);

    uint32_t hash = 2166136261u;
    for (const auto color : partial) {
        hash = (hash ^ color) * 16777619u;
        if (display.dmaWrites) {
            const uint8_t rgb[] = {uint8_t(color >> 8 & 248), uint8_t(color >> 3 & 252), uint8_t(color << 3)};
            assert(fwrite(rgb, 1, 3, stdout) == 3);
        }
    }
    unsigned expected;
    assert(fscanf(reference, "readback=%x\n", &expected) == 1);
    ++frames;
    if (hash != expected)
        fprintf(stderr, "Frame %u (%s): %08x instead of %08x\n", frames, event, hash, expected);
    assert(hash == expected);
}

int main(int argc, char **argv)
{
    assert(argc == 2);
    reference = fopen(argv[1], "r");
    assert(reference);
    for (bool dma : {false, true}) {
        Boxrig terminal;
        BoxrigConfig config;
        config.dma = dma;
#if defined(ESP_PLATFORM)
        if (dma) {
            dmaAvailable = false;
            assert(terminal.begin(display, config) == BOXRIG_STATUS_OUT_OF_MEMORY);
            assert(!terminal.terminal());
            dmaAvailable = true;
        }
#endif
        std::fill(display.pixels.begin(), display.pixels.end(), 0);
        assert(terminal.begin(display, config) == BOXRIG_STATUS_OK);
        frames = 0;
        rewind(reference);
        wrover_demo(&terminal, show);
        assert(frames == 54 && fgetc(reference) == EOF);
        assert((display.dmaWrites != 0) == dma);
    }
    assert(fclose(reference) == 0 && fflush(stdout) == 0);
}
