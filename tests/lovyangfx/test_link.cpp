/* boxrig - Under MIT. Fragment the raw byte stream without a board. */
#include <cassert>
#include <cstdio>
#include <string>
#include "../../examples/esp_wrover_notcurses/session.h"

class Wire final : public Print {
public:
    std::string bytes;
    size_t write(uint8_t byte) override { bytes.push_back(byte); return 1; }
    size_t write(const uint8_t *data, size_t n) override {
        if (n > 3) n = 3;
        bytes.append(reinterpret_cast<const char *>(data), n);
        return n;
    }
};

int main()
{
    lgfx::LGFXBase screen(320, 240);
    Boxrig vt;
    Wire wire;
    assert(vt.begin(screen) == BOXRIG_STATUS_OK);
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto blank = screen.pixels;
    const auto input = [&](const std::string &s) {
        assert(feed_terminal(vt, wire, reinterpret_cast<const uint8_t *>(s.data()), s.size())
               == BOXRIG_STATUS_OK);
    };
    assert(advance_time(vt, 100) == BOXRIG_STATUS_OK);
    input("\033[?2026h\033[?25l");
    input(std::string(1, '\0') + "\033[41m \033[6");
    assert(wire.bytes.empty());
    input("n\033[?2026");
    assert(screen.pixels == blank);
    assert(wire.bytes == "\033[1;2R");
    // The first batch must be presented even if the next one starts in this read.
    input("l\033[?2026h\033[42m\033[H ");
    assert(screen.pixels[0] == 0xc986);
    input("\033[?2026l");
    assert(screen.pixels[0] == 0x0def);
    const auto before = screen.writes;
    input("\033[2;1Hhello world");
    assert(screen.writes == before + 1);
    input("\033[?2026h\033[44m\033[H ");
    assert(advance_time(vt, 1099) == BOXRIG_STATUS_OK && screen.pixels[0] == 0x0def);
    assert(advance_time(vt, 1100) == BOXRIG_STATUS_OK && screen.pixels[0] != 0x0def);
    // UART reads can end inside UTF-8, escape sequences or an old header-like string.
    input("\033cBR\xe7");
    input("\x95\x8c\033[6n\033[16t\033[14t");
    assert(wire.bytes == "\033[1;2R\033[1;5R\033[6;8;4t\033[4;240;320t");
    // A continuous burst must not starve the display or delay replies.
    uint64_t last = 0;
    assert(!paint_due(8192, 1, last));
    const auto held = screen.pixels;
    const uint8_t burst[] = "\033[42m\033[H \033[6n";
    wire.bytes.clear();
    assert(feed_terminal(vt, wire, burst, sizeof(burst) - 1, false) == BOXRIG_STATUS_OK);
    assert(screen.pixels == held && wire.bytes == "\033[1;2R");
    assert(paint_due(8192, 100, last));
    assert(!paint_due(8192, 101, last));
    assert(paint_due(0, 102, last));
    input("\033[6n");
    assert(screen.pixels != held);
    // Cross the configured 16 KiB output capacity in a single feed.
    std::string queries, expected;
    for (int i = 0; i < 1600; ++i) {
        queries += "\033[14t";
        expected += "\033[4;240;320t";
    }
    wire.bytes.clear();
    input(queries);
    assert(wire.bytes == expected);
    puts("PASS raw VT input, partial reply writes, synchronized updates and idle recovery");
}
