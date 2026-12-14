/* boxrig - Under MIT. Fragment the raw byte stream without a board. */
#include <cassert>
#include <cstdio>
#include <string>
#include "../../examples/esp_wrover_notcurses/session.h"

class Wire final {
public:
    std::string bytes;
    bool pause = false;
    size_t write(const uint8_t *data, size_t n) {
        if (pause && !bytes.empty()) return 0;
        if (n > 3) n = 3;
        bytes.append(reinterpret_cast<const char *>(data), n);
        return n;
    }
};

static void test_inputs()
{
    lgfx::LGFXBase screen(43, 30);
    Boxrig vt;
    Wire wire;
    BoxrigConfig cfg;
    cfg.x = 3;
    cfg.y = 2;
    cfg.cellWidth = 5;
    cfg.cellHeight = 9;
    assert(vt.sendFocus(true) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.begin(screen, cfg) == BOXRIG_STATUS_OK);
    boxrig_key_event key{};
    key.key = BOXRIG_KEY_UP;
    assert(vt.sendKey(key) == BOXRIG_STATUS_OK);
    assert(vt.sendFocus(false) == BOXRIG_STATUS_OK);
    boxrig_mouse_event left{};
    left.button = BOXRIG_MOUSE_BUTTON_LEFT;
    assert(vt.sendMouse(left) == BOXRIG_STATUS_OK);
    const uint8_t modes[] = "\033[6n\033[>1u\033[?1004h\033[?2004h\033[?1000h\033[?1006h";
    assert(vt.write(modes, sizeof(modes) - 1) == sizeof(modes) - 1);
    key.key = BOXRIG_KEY_ESCAPE;
    assert(vt.sendKey(key) == BOXRIG_STATUS_OK);
    assert(vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0}) == BOXRIG_STATUS_OK);
    assert(vt.sendPaste({BOXRIG_PASTE_CHUNK, "ab", 2}) == BOXRIG_STATUS_OK);
    assert(vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0}) == BOXRIG_STATUS_OK);
    assert(vt.sendFocus(true) == BOXRIG_STATUS_OK);
    assert(vt.sendPointer(2, 2, left) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.sendPointer(3, 29, left) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.sendPointer(43, 28, left) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(vt.sendPointer(42, 28, left) == BOXRIG_STATUS_OK);
    const uint8_t pixels[] = "\033[?1016h";
    assert(vt.write(pixels, sizeof(pixels) - 1) == sizeof(pixels) - 1);
    assert(vt.sendPointer(9, 14, left) == BOXRIG_STATUS_OK);
    wire.pause = true;
    assert(vt.drainOutput(wire) == BOXRIG_STATUS_WOULD_BLOCK);
    assert(wire.bytes == "\033[A");
    wire.pause = false;
    assert(vt.drainOutput(wire) == BOXRIG_STATUS_OK);
    assert(wire.bytes == "\033[A\033[1;1R\033[27u\033[200~ab\033[201~\033[I\033[<0;8;3M\033[<0;7;13M");
}

int main()
{
    test_inputs();
    lgfx::LGFXBase screen(320, 240);
    Boxrig vt;
    Wire wire;
    assert(vt.begin(screen) == BOXRIG_STATUS_OK);
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto blank = screen.pixels;
    static uint64_t now = 100;
    DisplayTiming timing{[] { return now; }, 0};
    const auto input = [&](const std::string &s, size_t waiting = 0) {
        assert(feed_terminal(vt, wire, timing, reinterpret_cast<const uint8_t *>(s.data()), s.size(), waiting)
               == BOXRIG_STATUS_OK);
    };
    assert(advance_time(vt, timing) == BOXRIG_STATUS_OK);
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
    now = 1099;
    assert(advance_time(vt, timing) == BOXRIG_STATUS_OK && screen.pixels[0] == 0x0def);
    now = 1100;
    assert(advance_time(vt, timing) == BOXRIG_STATUS_OK && screen.pixels[0] != 0x0def);
    // UART reads can end inside UTF-8, escape sequences or an old header-like string.
    input("\033cBR\xe7");
    input("\x95\x8c\033[6n\033[16t\033[14t");
    assert(wire.bytes == "\033[1;2R\033[1;5R\033[6;8;4t\033[4;240;320t");
    // A continuous burst must not starve the display or delay replies.
    now = 1101;
    assert(!timing.due(8192));
    const auto held = screen.pixels;
    const uint8_t burst[] = "\033[42m\033[H \033[6n";
    wire.bytes.clear();
    assert(feed_terminal(vt, wire, timing, burst, sizeof(burst) - 1, 8192) == BOXRIG_STATUS_OK);
    assert(screen.pixels == held && wire.bytes == "\033[1;2R");
    now = 1165;
    input("\033[6n", 8192);
    assert(screen.pixels != held);
    assert(!timing.due(8192) && timing.due(0));
    // An eligible read in the middle of a batch has no frame to present.
    // The end marker and the next start can share a backlogged read.
    wire.bytes.clear();
    const auto green = screen.pixels;
    now = 1230;
    input("\033[?25l\033[?2026h\033[41m\033[H \033[?2026", 8192);
    assert(screen.pixels == green && timing.due(8192));
    now++;
    input("l\033[?2026h\033[42m\033[H \033[6n", 8192);
    assert(screen.pixels[0] == 0xc986 && wire.bytes == "\033[1;2R");
    now++;
    input("\033[?2026l", 8192);
    assert(screen.pixels[0] == 0x0def);
    // Cross the configured 16 KiB output capacity in a single feed.
    std::string queries, expected;
    for (int i = 0; i < 1600; ++i) {
        queries += "\033[14t";
        expected += "\033[4;240;320t";
    }
    wire.bytes.clear();
    input(queries);
    assert(wire.bytes == expected);
    // Only a transition out of synchronized output ends a feed. Literal
    // text, other mode changes and a redundant reset are not boundaries.
    const auto feed = [&](const std::string &s, size_t n, bool ended) {
        size_t used;
        bool stopped = !ended;
        assert(boxrig_terminal_feed_until_update(vt.terminal(),
            reinterpret_cast<const uint8_t *>(s.data()), s.size(), &used, &stopped)
            == BOXRIG_STATUS_OK);
        assert(used == n && stopped == ended);
    };
    const std::string text = "hello hello\033[?2026l\033[?2026h\033[?25l\033]2;hello\a";
    feed(text, text.size(), false);
    const std::string batch = "\033[?2026hhello\033[?2026l";
    feed("l\033[?2026l" + batch, 9, true);
    feed(batch + batch, batch.size(), true);
    feed("\033[?2026h\033cX", 10, true);
    feed("", 0, false);
    size_t used;
    assert(boxrig_terminal_feed_until_update(vt.terminal(), nullptr, 0, &used, nullptr)
        == BOXRIG_STATUS_INVALID_ARGUMENT);
    const auto both = batch + batch;
    assert(boxrig_terminal_feed(vt.terminal(), reinterpret_cast<const uint8_t *>(both.data()),
        both.size(), &used) == BOXRIG_STATUS_OK && used == both.size());
    puts("PASS raw VT input, partial reply writes, synchronized updates and idle recovery");
}
