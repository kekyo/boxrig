/* boxrig - Under MIT. Exercise the Arduino API against a deferred memory display. */
#include <boxrig.h>
#include <cassert>
#include <cstdio>
#include <cstring>

static void test_region(bool dma)
{
    lgfx::LGFXBase display(43, 32);
    display.setSwapBytes(!dma);
    Boxrig terminal;
    assert(terminal.write('A') == 0);
    assert(terminal.draw() == BOXRIG_STATUS_INVALID_ARGUMENT);
    BoxrigConfig config;
    config.x = 5;
    config.y = 2;
    config.dma = dma;
    config.columns = 5;
    assert(terminal.begin(display, config) == BOXRIG_STATUS_INVALID_ARGUMENT);
    config.columns = 0;
    config.rows = 3;
    assert(terminal.begin(display, config) == BOXRIG_STATUS_INVALID_ARGUMENT);
    config.rows = 0;
    assert(terminal.begin(display, config) == BOXRIG_STATUS_OK);
    assert(terminal.columns() == 4 && terminal.rows() == 2);
    assert(terminal.begin(display) == BOXRIG_STATUS_BUSY);
    Print &stream = terminal;
    const char *message = "\033[?25l\033[41m    \r\n\033[42m    ";
    assert(stream.print(message) == strlen(message));
    assert(display.writes == 0);
    size_t cells = 0;
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 8);
    assert(!display.active && display.getSwapBytes() == !dma);
    assert(display.writes == 2 && display.dmaWrites == (dma ? 2u : 0u));
    for (int y = 0; y < 32; ++y) {
        for (int x = 0; x < 43; ++x) {
            const auto expected = x < 5 || x >= 37 || y < 2 || y >= 28 ? 0x1234 :
                y < 15 ? 0xc986 : 0x0def;
            assert(display.pixels[y * 43 + x] == expected);
        }
    }
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 0);
    assert(terminal.print("\033[2;1H ") > 0);
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 0 && display.writes == 2);
    assert(terminal.write('A') == 1);
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 1);
    const auto saved = display.pixels;
    display.pixels[2 * 43 + 5] = 0;
    terminal.invalidate();
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 8);
    assert(display.pixels == saved);
    assert(boxrig_terminal_resize(terminal.terminal(), 5, 9) == BOXRIG_STATUS_OK);
    assert(terminal.draw() == BOXRIG_STATUS_INVALID_ARGUMENT);
    terminal.end();
    terminal.end();
    assert(!terminal.terminal() && !terminal.columns() && !terminal.rows());
    config.columns = 2;
    config.rows = 1;
    assert(terminal.begin(display, config) == BOXRIG_STATUS_OK);
    assert(terminal.print("AB") == 2);
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 2);
}

static void test_console()
{
    lgfx::LGFXBase display(320, 240);
    Boxrig terminal;
    assert(terminal.begin(display) == BOXRIG_STATUS_OK);
    assert(terminal.columns() == 40 && terminal.rows() == 18);
    terminal.print("\033[?25l\033[91;44mW\033[0m\r\nA日B\r\nA?B");
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    size_t ink = 0;
    const auto *pixels = display.pixels.data();
    for (int y = 0; y < 13; ++y) {
        for (int x = 0; x < 8; ++x) {
            if (pixels[y * 320 + x] == 0xf269) ++ink;
            else assert(pixels[y * 320 + x] == 0x2399);
        }
    }
    assert(ink && ink < 104);
    assert(!memcmp(pixels + 13 * 320, pixels + 26 * 320, 13 * 320 * sizeof(*pixels)));
    terminal.print("\033[H\033[44m\033[2K");
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    for (unsigned i = 0; i < 13 * 320; ++i) assert(pixels[i] == 0x2399);
    terminal.print("\033[0m\033[2J\033[3;5H\033[?25h");
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    terminal.print("X");
    size_t cells;
    assert(terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 2);
    assert(pixels[26 * 320 + 40] == 0xe73c);
    terminal.print("\033[D");
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    assert(!pixels[26 * 320 + 40] && pixels[26 * 320 + 32] == 0xe73c);
    terminal.print("\033[?25l");
    assert(terminal.draw() == BOXRIG_STATUS_OK && !pixels[26 * 320 + 32]);
}

int main()
{
    test_console();
    test_region(false);
    test_region(true);
    lgfx::LGFXBase small(7, 12);
    Boxrig terminal;
    assert(terminal.begin(small) == BOXRIG_STATUS_INVALID_ARGUMENT);
    lgfx::LGFXBase portrait(240, 320);
    assert(terminal.begin(portrait) == BOXRIG_STATUS_OK);
    assert(terminal.columns() == 30 && terminal.rows() == 24);
    assert(terminal.print("A\xe6") == 2);
    const uint8_t rest[] = {0x97, 0xa5, 'B'};
    assert(terminal.write(rest, sizeof(rest)) == sizeof(rest));
    boxrig_cell_view cell;
    assert(boxrig_terminal_get_cell(terminal.terminal(), 0, 1, &cell) == BOXRIG_STATUS_OK);
    assert(cell.text[0] == '?');
    assert(terminal.draw() == BOXRIG_STATUS_OK);
    puts("PASS LovyanGFX viewport, damage, cursor, UTF-8, lifecycle and DMA");
}
