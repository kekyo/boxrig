/* boxrig - Under MIT. Exercise the wire protocol through the public UI. */
#include <boxrig.h>
#include <cassert>
#include <string>

static std::string replies(Boxrig &vt)
{
    const uint8_t *bytes;
    std::string result;
    while (const auto length = boxrig_terminal_output_peek(vt.terminal(), &bytes)) {
        result.append(reinterpret_cast<const char *>(bytes), length);
        assert(!boxrig_terminal_output_consume(vt.terminal(), length));
    }
    return result;
}

static BoxrigConfig config()
{
    BoxrigConfig c;
    c.limits.graphicsStorageBytes = 65536;
    c.limits.graphicsDecodeBytes = 131072;
    c.limits.graphicsImages = 8;
    c.limits.graphicsPlacements = 16;
    return c;
}

static void budgets()
{
    lgfx::LGFXBase lcd(32, 24);
    Boxrig vt;
    assert(!vt.begin(lcd));
    vt.print("\033_Gi=1,a=q;\033\\");
    assert(replies(vt).empty());
    vt.end();
    auto c = config();
    c.limits.graphicsImages = 0;
    assert(vt.begin(lcd, c) == BOXRIG_STATUS_INVALID_ARGUMENT);
    c = config();
    c.limits.graphicsFrames = 1;
    assert(vt.begin(lcd, c) == BOXRIG_STATUS_INVALID_ARGUMENT);
    c = config();
    c.limits.controlStringBytes = 4096;
    assert(vt.begin(lcd, c) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(!vt.begin(lcd, config()));
    vt.print("\033_Ga=q,i=1,f=24,s=1,v=1;AAAA\033\\");
    assert(replies(vt) == "\033_Gi=1;OK\033\\");
    assert(!boxrig_terminal_image_count(vt.terminal()));
    vt.print("\033_Ga=t,f=32,s=769,v=1,i=2,m=1;");
    vt.print(std::string(4096, 'A').c_str());
    vt.print("\033\\\033_Gm=0;AQIDBA==\033\\");
    assert(replies(vt) == "\033_Gi=2;OK\033\\");
    assert(boxrig_terminal_image_count(vt.terminal()) == 1);
    vt.print("\033_Ga=d,d=I,i=2\033\\");
    assert(!boxrig_terminal_image_count(vt.terminal()));
    vt.end();
    c = config();
    c.limits.graphicsStorageBytes = 4;
    assert(!vt.begin(lcd, c));
    vt.print("\033_Ga=t,i=3,f=24,s=1,v=1;/wAA\033\\");
    assert(replies(vt) == "\033_Gi=3;OK\033\\");
    vt.print("\033_Ga=t,i=3,f=24,s=2,v=1;AAAAAAAA\033\\");
    assert(replies(vt).find("ENOSPC") != std::string::npos);
    boxrig_image_handle handle;
    boxrig_image_view image;
    assert(!boxrig_terminal_image_handle_at(vt.terminal(), 0, &handle));
    assert(!boxrig_terminal_get_image(vt.terminal(), handle, &image));
    assert(image.width == 1 && image.rgba[0] == 255);
    vt.print("\033_Ga=t,i=3,f=24,s=1,v=1;AAAA\033\\");
    assert(replies(vt) == "\033_Gi=3;OK\033\\");
}

static void repaint(bool custom)
{
    lgfx::LGFXBase lcd(20, 20);
    Boxrig vt;
    auto c = config();
    c.x = 2;
    c.y = 1;
    c.dma = !custom;
    if (custom) c.cellWidth = 6;
    assert(!vt.begin(lcd, c));
    vt.print("\033[?25l\033[44m \033[H");
    assert(!vt.draw());
    const auto text = lcd.pixels;
    vt.print("\033_Ga=T,f=24,i=1,C=1,s=2,v=1;/wAAAP8A\033\\");
    size_t changed;
    assert(!vt.draw(&changed) && changed == 1);
    assert(lcd.pixels[22] == 0xf800 && lcd.pixels[23] == 0x07e0);
    assert(lcd.pixels[21] == text[21] && lcd.pixels[24] == text[24]);
    assert(!vt.draw(&changed) && !changed);
    vt.print("\033_Ga=T,f=32,i=1,C=1,s=1,v=1;AAD//w==\033\\");
    assert(!vt.draw(&changed) && changed == 1);
    assert(lcd.pixels[22] == 31 && lcd.pixels[23] == text[23]);
    vt.print("\033_Ga=d,d=I,i=1\033\\");
    assert(!vt.draw(&changed) && changed == 1 && lcd.pixels == text);
    assert(lcd.getSwapBytes() && !lcd.active);
    assert(custom || lcd.dmaWrites);
}

int main()
{
    budgets();
    repaint(false);
    repaint(true);
}
