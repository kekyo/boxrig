/* boxrig - Under MIT. Exercise the full VT renderer against a memory LCD. */
#include <boxrig.h>
#include <esp_heap_caps.h>
#include <cassert>
#include <cstdio>
#include <cstring>
extern "C" {
#include "../../src/ui/glyph_fit.h"
}

// Check every block against the UI's shared rounding rules and every dot
// against the documented left/right Braille ordering, including offset grids.
static void test_tiles(bool dma)
{
    lgfx::LGFXBase lcd(75, 149);
    Boxrig vt;
    BoxrigConfig config;
    config.x = 3;
    config.y = 2;
    config.columns = 16;
    config.rows = 18;
    config.dma = dma;
    assert(vt.begin(lcd, config) == BOXRIG_STATUS_OK);
    vt.print("\033[?25l\033[38;2;255;255;255;48;2;0;0;0m");
    for (unsigned i = 0; i < 288; ++i) {
        const unsigned c = i < 32 ? 0x2580 + i : 0x2800 + i - 32;
        const uint8_t text[] = {0xe2, uint8_t(0x80 | ((c >> 6) & 63)), uint8_t(0x80 | (c & 63))};
        assert(vt.write(text, 3) == 3);
    }
    assert(vt.draw() == BOXRIG_STATUS_OK);
    for (unsigned i = 0; i < 288; ++i) {
        boxrig_ui_block_rectangle rects[3];
        const auto n = boxrig_ui_block_glyph_rectangles(0x2580 + i, 4, 8, rects);
        for (unsigned y = 0; y < 8; ++y) {
            for (unsigned x = 0; x < 4; ++x) {
                bool ink = false;
                if (i >= 32) {
                    const unsigned dots[] = {1, 8, 2, 16, 4, 32, 64, 128};
                    ink = ((i - 32) & dots[y / 2 * 2 + x / 2]) != 0;
                } else if (i == 21) {
                    // A right eighth needs at least one visible pixel.
                    ink = x == 3;
                } else if (i >= 17 && i <= 19) {
                    const unsigned shades[] = {0x82, 0xa5, 0x7d};
                    ink = (shades[i - 17] & (0x80u >> (4 * (y % 2) + x))) != 0;
                } else {
                    for (size_t j = 0; j < n; ++j) {
                        const auto &r = rects[j];
                        if (x - r.x < r.width && y - r.y < r.height) ink = true;
                    }
                }
                const auto offset = (2 + 8 * (i / 16) + y) * 75 + 3 + 4 * (i % 16) + x;
                assert(lcd.pixels[offset] == (ink ? 0xffff : 0));
            }
        }
    }
    assert(lcd.pixels.front() == 0x1234 && lcd.pixels.back() == 0x1234);
}

static void test_visible_damage(bool dma)
{
    lgfx::LGFXBase lcd(40, 16);
    Boxrig vt;
    BoxrigConfig config;
    config.dma = dma;
    assert(vt.begin(lcd, config) == BOXRIG_STATUS_OK);
    vt.print("\033[?25l\033[31;44m █▀\033[32;42mA");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto old = lcd.pixels;
    const auto writes = lcd.writes;
    // Unused foreground/background, swapped half blocks, uniform ink.
    vt.print("\033[H\033[32;44m \033[31;45m█\033[34;41m▄\033[32;42mB");
    size_t sent;
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent == 0);
    assert(lcd.writes == writes && lcd.pixels == old);
    // Keep the actual cell style for a later palette change.
    vt.print("\033]4;4;#ffff00\007");
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent >= 2 && lcd.pixels != old);
    assert(lcd.pixels[0] == 0xffe0 && lcd.pixels[8+7*40] == 0xffe0);
    vt.print("\033]104;4\007");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == old);
    vt.print("\033[H\033[4;32;44m ");
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent == 1 && lcd.pixels != old);
    vt.invalidate();
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent == 20);
}

static void test_gaps(bool dma, int gap, size_t cells, unsigned writes)
{
    lgfx::LGFXBase lcd(61, 11);
    Boxrig vt;
    BoxrigConfig config;
    config.x = 2;
    config.y = 1;
    config.dma = dma;
    if (gap >= 0) config.mergeGap = uint8_t(gap);
    assert(vt.begin(lcd, config) == BOXRIG_STATUS_OK);
    vt.print("\033[?25l");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const unsigned before = lcd.writes;
    vt.print("\033[HA B C     D  ");
    size_t sent;
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent == cells && lcd.writes == before + writes);
    const auto pixels = lcd.pixels;
    vt.invalidate();
    assert(vt.draw(&sent) == BOXRIG_STATUS_OK && sent == 14 && lcd.pixels == pixels);
    assert(pixels[0] == 0x1234 && pixels.back() == 0x1234);
}

static void test_rendition()
{
    lgfx::LGFXBase lcd(48, 8);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    vt.print("\033[?25l\033[38;2;255;255;255;48;2;0;0;0m█\033[2m█\033[22m█");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    assert(lcd.pixels[0] == 0xffff && lcd.pixels[8] == 0xffff);
    assert(lcd.pixels[4] != 0 && lcd.pixels[4] != 0xffff);
    vt.print("\033[H\033[58;2;255;0;0;4m \033[21m \033[4:3m \033[4:4m \033[4:5m "
             "\033[4:0m \033[4;59m \033[8;9mA");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    // Compare the three rows reserved for underline styles, top to bottom.
    const unsigned marks[] = {0x00f, 0xf0f, 0x069, 0x00a, 0x00e, 0, 0x00f, 0};
    for (int i = 0; i < 8; ++i) {
        for (int k = 0; k < 12; ++k) {
            const auto color = (marks[i] & (0x800 >> k)) ? (i == 6 ? 0xffff : 0xf800) : 0;
            assert(lcd.pixels[(5 + k / 4) * 48 + 4 * i + k % 4] == color);
        }
    }
    const auto saved = lcd.pixels;
    vt.invalidate();
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == saved);
    vt.print("\033[H\033[0;4;58;5;2m ");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels[7 * 48] == 0x0def);
}

static void test_cursor_shapes()
{
    lgfx::LGFXBase lcd(20, 8);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    vt.print("\033[?25l\033[48;2;0;0;0mA字  \033[H");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto hidden = lcd.pixels;
    vt.print("\033[?25h\033[6 q\033]12;#ff0000\007");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    for (size_t i = 0; i < hidden.size(); ++i)
        assert(lcd.pixels[i] == (i % 20 == 0 ? 0xf800 : hidden[i]));
    vt.print("\033]12;#00ff00\007");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels[0] == 0x07e0);
    vt.print("\033[3G\033[4 q");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    for (size_t i = 0; i < hidden.size(); ++i)
        assert(lcd.pixels[i] == (i >= 148 && i < 152 ? 0x07e0 : hidden[i]));
    vt.print("\033[2 q");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    for (int y = 0; y < 8; ++y) assert(lcd.pixels[y * 20 + 8] == 0x07e0);
    vt.print("\033]112\007");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels[8] == 0xd69a);
    vt.print("\033[?25l");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == hidden);
}

static void test_blink()
{
    lgfx::LGFXBase lcd(20, 8);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    uint64_t deadline;
    bool due;
    const auto step = [&](uint64_t ms, bool expected) {
        assert(vt.advanceTime(ms, &due) == BOXRIG_STATUS_OK && due == expected);
        if (due) assert(vt.draw() == BOXRIG_STATUS_OK);
    };
    step(100, false);
    vt.print("\033[38;2;255;255;255;48;2;0;0;0m\033[2J\033[5m█\033[6m█\033[25m█\033[5 q");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto visible = lcd.pixels;
    assert(vt.nextDeadline(deadline) && deadline == 250);
    step(249, false);
    step(250, true);
    assert(lcd.pixels[0] == 0xffff && !lcd.pixels[4] && lcd.pixels[8] == 0xffff);
    step(400, true);
    assert(lcd.pixels == visible);
    step(600, true);
    assert(!lcd.pixels[0] && !lcd.pixels[4] && !lcd.pixels[12]);
    step(1100, true);
    assert(lcd.pixels[0] == 0xffff && lcd.pixels[12] == visible[12]);
    vt.print("\033[H\033[5;25m██\033[2 q");
    assert(vt.draw() == BOXRIG_STATUS_OK && !vt.nextDeadline(deadline));
    vt.print("\033[?2026h\033[H\033[5mA");
    assert(vt.draw() == BOXRIG_STATUS_OK && vt.nextDeadline(deadline));
    assert(deadline == 2100);
    step(2100, true);
    assert(vt.nextDeadline(deadline));
}

static void test_rules()
{
    lgfx::LGFXBase lcd(44, 8);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    vt.print("\033[?25l\033[38;2;255;255;255;48;2;0;0;0m─┄┈┌┎┏┃╋┼╾▕");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto on = [&](int col, int x, int y) { return lcd.pixels[y * 44 + col * 4 + x] == 0xffff; };
    for (int x = 0; x < 4; ++x) assert(on(0, x, 3));
    assert(!on(1, 1, 3) && on(1, 3, 3) && !on(2, 3, 3));
    assert(!on(3, 2, 7) && on(4, 2, 7) && !on(4, 3, 4));
    assert(on(5, 3, 4) && on(5, 2, 7) && on(6, 2, 0));
    assert(on(7, 2, 7) && on(7, 3, 4) && on(8, 0, 3) && !on(8, 0, 4));
    assert(on(9, 0, 4) && !on(9, 3, 4));
    for (int y = 0; y < 8; ++y) assert(on(10, 3, y) && !on(10, 2, y));
}

static bool glyph(void *context, const boxrig_render_cell &cell, uint8_t *bits,
                  size_t width, size_t height)
{
    auto &seen = *static_cast<unsigned *>(context);
    assert(!cell.continuation && height == 9);
    if (cell.text_length == 3 && !memcmp(cell.text, "e\xcc\x81", 3)) {
        assert(width == 5 && (cell.attributes & BOXRIG_CELL_BOLD));
        seen |= 1;
        bits[0] = bits[width * height - 1] = 1;
        return true;
    }
    if (cell.text_length == 3 && !memcmp(cell.text, "字", 3)) {
        assert(width == 10 && cell.column_width == 2);
        seen |= 2;
        for (size_t x = 0; x < width; ++x) bits[width * (height - 1) + x] = 1;
        return true;
    }
    return false;
}

static void test_font(bool dma)
{
    lgfx::LGFXBase lcd(25, 25);
    Boxrig vt;
    BoxrigConfig cfg;
    cfg.x = cfg.y = 2;
    cfg.dma = dma;
    cfg.cellWidth = 0;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_INVALID_ARGUMENT);
    cfg.cellWidth = 5;
    cfg.cellHeight = 24;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_INVALID_ARGUMENT);
    unsigned seen = 0;
    cfg.cellHeight = 9;
    cfg.glyph = glyph;
    cfg.glyphContext = &seen;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_OK && vt.columns() == 4 && vt.rows() == 2);
    vt.print("\033[?25l\033[1;38;2;255;255;255;48;2;0;0;0me\xcc\x81字?\033[16t\033[14t");
    const uint8_t *reply;
    const char sizes[] = "\033[6;9;5t\033[4;18;20t";
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == sizeof(sizes) - 1);
    assert(!memcmp(reply, sizes, sizeof(sizes) - 1));
    assert(vt.draw() == BOXRIG_STATUS_OK && seen == 3);
    assert(lcd.pixels[2 * 25 + 2] == 0xffff && lcd.pixels[2 * 25 + 3] == 0);
    for (int x = 6; x < 17; ++x) assert(lcd.pixels[10 * 25 + x] == 0xffff);
    for (int i = 0; i < 625; ++i)
        if (i % 25 < 2 || i % 25 >= 22 || i / 25 < 2 || i / 25 >= 20)
            assert(lcd.pixels[i] == 0x1234);
    const auto original = lcd.pixels;
    vt.print("\033[1;3H\033[?25h\033[6 q");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels != original);
    vt.print("\033[?25l");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == original);
    vt.print("\033[1;3H ");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    for (int x = 7; x < 17; ++x) assert(lcd.pixels[10 * 25 + x] != 0xffff);
    const auto erased = lcd.pixels;
    vt.invalidate();
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == erased);
    vt.end();
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK && vt.columns() == 6 && vt.rows() == 3);
    assert(vt.draw() == BOXRIG_STATUS_OK);
}

static void test_fallback()
{
    // Registering a provider that declines the cluster must preserve every pixel,
    // including decorations beneath a cursor and on the other half of a wide cell.
    lgfx::LGFXBase builtin(40, 16), fallback(40, 16);
    Boxrig fast, custom;
    BoxrigConfig cfg;
    cfg.dma = false;
    cfg.glyph = [](void *, const boxrig_render_cell &, uint8_t *, size_t, size_t) { return false; };
    assert(fast.begin(builtin) == BOXRIG_STATUS_OK);
    assert(custom.begin(fallback, cfg) == BOXRIG_STATUS_OK);
    for (const auto *input : {
        "\033[2;1;3;4mA字\033[H\033[2 q",
        "\033[58;2;50;80;10;4:4mA\033[H",
        "\033[2;7;21;9;59m字\033[H",
        "\033[2G\033[4 q", "\033[6 q", "\033[?25l"
    }) {
        fast.print(input);
        custom.print(input);
        assert(fast.draw() == BOXRIG_STATUS_OK && custom.draw() == BOXRIG_STATUS_OK);
        assert(builtin.pixels == fallback.pixels);
    }
}

static void test_storage()
{
    lgfx::LGFXBase lcd(64, 24);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    assert(!boxrig_terminal_scrollback_capacity(vt.terminal()));
    vt.end();
    BoxrigConfig cfg;
    cfg.limits.scrollbackRows = 2;
    cfg.limits.outputBytes = 6;
    cfg.limits.hostItems = 1;
    cfg.limits.hostPayloadBytes = 64;
    cfg.limits.hyperlinkBytes = 64;
    cfg.limits.controlStringBytes = 128;
    cfg.cellWidth = 5;
    dmaAvailable = false;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_OUT_OF_MEMORY);
    assert(!vt.terminal() && !vt.columns() && !vt.rows());
    dmaAvailable = true;
    assert(vt.begin(lcd, cfg) == BOXRIG_STATUS_OK);
    vt.print("a\r\nb\r\nc\r\nd\r\ne\r\nf");
    assert(boxrig_terminal_scrollback_rows(vt.terminal()) == 2);
    const uint8_t queries[] = "\033[6n\033[6n";
    const auto used = vt.write(queries, sizeof(queries) - 1);
    assert(used > 0 && used < sizeof(queries) - 1);
    const uint8_t *reply;
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == 6);
    assert(!memcmp(reply, "\033[3;2R", 6));
    boxrig_terminal_output_consume(vt.terminal(), 6);
    assert(vt.write(queries + used, sizeof(queries) - 1 - used) == sizeof(queries) - 1 - used);
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == 6);
    assert(!memcmp(reply, "\033[3;2R", 6));
    assert(vt.draw() == BOXRIG_STATUS_OK);
}

int main()
{
    test_fallback();
    test_storage();
    test_font(true);
    test_font(false);
    test_rules();
    test_blink();
    test_cursor_shapes();
    test_rendition();
    for (bool dma : {true, false}) {
        test_gaps(dma, -1, 6, 2);
        test_gaps(dma, 0, 4, 4);
        test_gaps(dma, 4, 6, 2);
        test_gaps(dma, 5, 11, 1);
        test_gaps(dma, 255, 11, 1);
    }
    test_visible_damage(true);
    test_visible_damage(false);
    test_tiles(true);
    test_tiles(false);
    lgfx::LGFXBase lcd(320, 240);
    Boxrig vt;
    assert(vt.begin(lcd) == BOXRIG_STATUS_OK);
    assert(vt.columns() == 80 && vt.rows() == 30);
    size_t changed;
    vt.print("\033[?25l\033[2J");
    assert(vt.draw(&changed) == BOXRIG_STATUS_OK && changed == 2400);
    const auto blank = lcd.pixels;
    // No intermediate frame when a UTF-8 sequence or synchronized batch crosses packets.
    const char *update = "\033[?2026h\033[38;2;255;0;0;48;5;21m▀▄█⠁╬\033[30;80H█";
    for (auto p = update; *p; ++p) {
        assert(vt.write(static_cast<uint8_t>(*p)) == 1);
        assert(vt.draw(&changed) == BOXRIG_STATUS_OK && !changed);
    }
    assert(lcd.pixels == blank);
    vt.print("\033[?2026l");
    assert(vt.draw(&changed) == BOXRIG_STATUS_OK && changed == 6);
    const auto pixel = [&](int x, int y) { return lcd.pixels[320*y + x]; };
    for (int y = 0; y < 8; ++y)
        for (int x = 0; x < 4; ++x) {
            assert(pixel(x,y) == (y < 4 ? 0xf800 : 31));
            assert(pixel(4+x,y) == (y < 4 ? 31 : 0xf800));
            assert(pixel(8+x,y) == 0xf800 && pixel(316+x,232+y) == 0xf800);
            assert(pixel(12+x,y) == (x < 2 && y < 2 ? 0xf800 : 31));
        }
    assert(pixel(16,3) == 0xf800 && pixel(19,3) == 0xf800);
    assert(lcd.getSwapBytes() && !lcd.active);
    // Only the attributes of the same ASCII letter change. The top of
    // italic A leans right, the base stays put, and bold thickens strokes.
    vt.print("\033[H\033[0;38;2;255;255;255;48;2;0;0;0mA ─▀");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto normal = lcd.pixels;
    const auto stroke = [&](int y) {
        unsigned bits = 0;
        for (int x = 0; x < 4; ++x) bits = 2 * bits + (pixel(x, y) == 0xffff);
        return bits;
    };
    assert(stroke(2) == 10 && stroke(5) == 10);
    vt.print("\033[H\033[1mA");
    assert(vt.draw(&changed) == BOXRIG_STATUS_OK && changed == 1);
    assert(stroke(2) == 15 && stroke(5) == 15);
    vt.print("\033[H\033[22;3mA");
    assert(vt.draw(&changed) == BOXRIG_STATUS_OK && changed == 1);
    assert(stroke(2) == 5 && stroke(5) == 10);
    vt.print("\033[H\033[1mA ─▀");
    assert(vt.draw(&changed) == BOXRIG_STATUS_OK && changed == 1);
    assert(stroke(2) == 7 && stroke(5) == 15);
    vt.print("\033[H\033[4;7mA");
    assert(vt.draw() == BOXRIG_STATUS_OK && stroke(2) == 8 && stroke(7) == 0);
    vt.print("\033[H\033[22;23;24;27mA");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == normal);
    vt.print("\033[?1049h\033[H\033[0mHello\033[6n\033[16t\033[14t");
    const uint8_t *reply;
    const char expected[] = "\033[1;6R\033[6;8;4t\033[4;240;320t";
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == sizeof(expected)-1);
    assert(memcmp(reply, expected, sizeof(expected)-1) == 0);
    assert(boxrig_terminal_update_monotonic_time(vt.terminal(), 0) == BOXRIG_STATUS_OK);
    boxrig_terminal_output_consume(vt.terminal(), sizeof(expected)-1);
    vt.print("\033_Gi=1,a=q;\033\\");
    assert(!boxrig_terminal_output_peek(vt.terminal(), &reply));
    const auto primary = lcd.pixels;
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels != primary);
    vt.print("\033[?1049l");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == primary);
    vt.print("\033[?2026h\033[2J");
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels == primary);
    assert(boxrig_terminal_update_monotonic_time(vt.terminal(), 1001) == BOXRIG_STATUS_OK);
    assert(vt.draw() == BOXRIG_STATUS_OK && lcd.pixels != primary);
    vt.invalidate();
    assert(vt.draw(&changed) == BOXRIG_STATUS_OK && changed == 2400);
    // Samples from uniblock, mojibake and whiteout. Missing bitmaps must
    // never shift the next printable cell, even for multi-codepoint text.
    vt.print("\033c\033[?25lB\r\nA䷀B\033[6n\r\nA🫱‍🫲B\033[6n"
             "\r\nAನನಗೆಹಾನಿಆಗದೆ,ನಾನುಗಜನ್ನುB\033[6n");
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const char positions[] = "\033[2;5R\033[3;5R\033[4;18R";
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == sizeof(positions)-1);
    assert(memcmp(reply, positions, sizeof(positions)-1) == 0);
    const auto check_cell = [&](int row, int column, const char *text, int width) {
        boxrig_cell_view cell;
        assert(boxrig_terminal_get_cell(vt.terminal(), row-1, column-1, &cell) == BOXRIG_STATUS_OK);
        assert(cell.column_width == width && !cell.continuation);
        assert(cell.text_length == strlen(text) && !memcmp(cell.text, text, cell.text_length));
    };
    check_cell(2, 2, "䷀", 2);
    check_cell(3, 2, "🫱‍🫲", 2);
    check_cell(4, 15, "ನ್", 1);
    check_cell(4, 16, "ನು", 1);
    const int columns[] = {4, 4, 17};
    for (int row = 2; row <= 4; ++row) {
        const int col = columns[row-2];
        check_cell(row, col, "B", 1);
        for (int y = 0; y < 8; ++y)
            for (int x = 0; x < 4; ++x)
                assert(pixel((col-1)*4+x, (row-1)*8+y) == pixel(x,y));
    }
    puts("PASS 80x30 VT colors, graphics, synchronized output, replies and alternate screen");
}
