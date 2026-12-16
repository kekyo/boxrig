/* boxrig - Under MIT. Local viewport operations on the same VT as remote I/O. */
#include <boxrig.h>
#include <cassert>
#include <climits>
#include <cstdio>
#include <cstring>

static void test_scroll(bool dma)
{
    lgfx::LGFXBase lcd(20, 18);
    BoxrigConfig config;
    config.x = config.y = 1;
    config.dma = dma;
    config.scrollbarWidth = 2;
    config.limits.scrollbackRows = 2;
    Boxrig vt;
    assert(vt.scrollBy(1) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.begin(lcd, config) == BOXRIG_STATUS_OK);
    assert(vt.columns() == 4 && vt.rows() == 2);
    vt.print("\033[?25l\033[38;2;255;255;255;48;2;0;0;0m█\r\n1\r\n2\r\n3");
    assert(vt.historyRows() == 2 && vt.scrollOffset() == 0);
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto live = lcd.pixels;
    assert(live[20+17] != live[320+17]);
    assert(vt.scrollTo(3) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.scrollBy(INT32_MAX) == BOXRIG_STATUS_OK && vt.scrollOffset() == 2);
    assert(vt.draw() == BOXRIG_STATUS_OK);
    for (int y = 1; y <= 16; ++y) {
        assert(lcd.pixels[20*y] == 0x1234 && lcd.pixels[20*y+19] == 0x1234);
        assert(lcd.pixels[20*y+17] == lcd.pixels[20*y+18]);
        assert(lcd.pixels[20*y+17] == live[20*(17-y)+17]);
        if (y <= 8) assert(lcd.pixels[20*y+1] == 0xffff);
    }
    assert(lcd.pixels[17] == 0x1234 && lcd.pixels[357] == 0x1234);
    const auto writes = lcd.writes;
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.writes == writes);
    assert(vt.scrollBy(-1) == BOXRIG_STATUS_OK && vt.scrollOffset() == 1);
    assert(vt.scrollBy(INT32_MIN) == BOXRIG_STATUS_OK && vt.scrollOffset() == 0);
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == live);
    assert(vt.scrollTo(1) == BOXRIG_STATUS_OK);
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto anchored = lcd.pixels;
    vt.print("\r\n4\033[6n");
    assert(vt.scrollOffset() == 2 && vt.draw() == BOXRIG_STATUS_OK);
    for (int y = 1; y <= 16; ++y)
        for (int x = 1; x <= 16; ++x) assert(lcd.pixels[20*y+x] == anchored[20*y+x]);
    const uint8_t *reply = nullptr;
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == 6 && !memcmp(reply, "\033[2;2R", 6));
    vt.print("\033[?1049h");
    assert(vt.scrollTo(0) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.scrollBy(1) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.scrollOffset() == 0 && vt.draw() == BOXRIG_STATUS_OK);
    assert(lcd.pixels[37] == lcd.pixels[337]);
    vt.print("\033[?1049l");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels[37] != lcd.pixels[337]);
    vt.end();
    config.scrollbarWidth = 5;
    assert(vt.begin(lcd, config) == BOXRIG_STATUS_INVALID_ARGUMENT);
    config.scrollbarWidth = 0;
    config.x = config.y = 0;
    config.limits.scrollbackRows = 0;
    assert(vt.begin(lcd, config) == BOXRIG_STATUS_OK && vt.columns() == 5);
    vt.print("A\r\nB\r\nC");
    assert(vt.historyRows() == 0 && vt.scrollBy(1) == BOXRIG_STATUS_OK && !vt.scrollOffset());
    assert(vt.draw() == BOXRIG_STATUS_OK);
}

int main()
{
    test_scroll(false);
    test_scroll(true);
    puts("PASS bounded VT scrollback, live replies, viewport anchoring and scrollbar");
}
