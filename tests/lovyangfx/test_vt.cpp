/* boxrig - Under MIT. Exercise the full VT renderer against a memory LCD. */
#include <boxrig.h>
#include <cassert>
#include <cstdio>
#include <cstring>

int main()
{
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
    puts("PASS 80x30 VT colors, graphics, synchronized output, replies and alternate screen");
}
