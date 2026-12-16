/* boxrig - Under MIT. Exercise the wire protocol through the public UI. */
#include <boxrig.h>
#include <boxrig/ui/image.h>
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

static void scaling()
{
    lgfx::LGFXBase lcd(16, 16);
    Boxrig vt;
    assert(!vt.begin(lcd, config()));
    vt.print("\033[?25l\033[48;2;0;0;0m\033[2J"
             "\033_Ga=T,f=32,i=1,C=1,s=3,v=2,x=1,w=2,c=2,r=1,X=1,Y=2;"
             "AAAAAP8AAIAA/wD/AAAAAAD//0D///8A\033\\");
    assert(!vt.draw());
    boxrig_image_placement_view p;
    boxrig_image_view view;
    assert(!boxrig_terminal_get_image_placement(vt.terminal(), 0, &p));
    assert(!boxrig_terminal_get_image(vt.terminal(), p.image_handle, &view));
    boxrig_premultiplied_image image;
    assert(boxrig_premultiplied_image_create(&view, &image));
    boxrig_image_composite_operation op{p.source_x, p.source_y, p.source_width, p.source_height,
        p.destination_pixel_width, p.destination_pixel_height, p.clip_x, p.clip_y, p.clip_width,
        p.clip_height, 1, 2, {0, 0, 16, 16}};
    uint32_t reference[256];
    for (auto &pixel : reference) pixel = 0xff000000;
    size_t count;
    assert(boxrig_composite_premultiplied_image(reference, 16, 16, 16, &image, &op, &count));
    assert(count > 4);
    boxrig_premultiplied_image_destroy(&image);
    for (size_t i = 0; i < 256; ++i) {
        const auto rgb = reference[i];
        const auto expected = ((rgb >> 8) & 0xf800) | ((rgb >> 5) & 0x7e0) | ((rgb >> 3) & 31);
        assert(lcd.pixels[i] == expected);
    }
}

static void stacking()
{
    lgfx::LGFXBase lcd(12, 16);
    Boxrig vt;
    assert(!vt.begin(lcd, config()));
    vt.print("\033[?25l\033[48;2;0;0;0m \033[H"
             "\033_Ga=T,i=4,p=1,f=24,s=1,v=1,C=1,c=2,r=1,z=-1073741825;/wAA\033\\");
    assert(!vt.draw());
    assert(lcd.pixels[0] == 0 && lcd.pixels[4] == 0xf800);
    vt.print("\033_Ga=T,i=3,f=24,s=1,v=1,C=1,c=1,r=1,z=-1;AP8A\033\\");
    assert(!vt.draw() && lcd.pixels[0] == 0x07e0);
    vt.print("\033[38;2;255;255;255m█\033[H");
    assert(!vt.draw() && lcd.pixels[0] == 0xffff);
    vt.print("\033_Ga=T,i=8,f=24,s=1,v=1,C=1;AAD/\033\\"
             "\033_Ga=T,i=2,f=24,s=1,v=1,C=1;/wAA\033\\");
    assert(!vt.draw() && lcd.pixels[0] == 31);
    const auto before = lcd.pixels;
    vt.print("\033[?2026h\033_Ga=T,i=5,p=2,P=4,Q=1,H=1,V=1,f=24,s=1,v=1;AP8A\033\\");
    assert(!vt.draw() && lcd.pixels == before);
    vt.print("\033[?2026l");
    assert(!vt.draw() && lcd.pixels[8*12+4] == 0x07e0);
    const auto primary = lcd.pixels;
    vt.print("\033[?1049h\033[2J");
    assert(!vt.draw() && lcd.pixels != primary);
    vt.print("\033[?1049l");
    assert(!vt.draw() && lcd.pixels == primary);
}

static void compressed()
{
    lgfx::LGFXBase lcd(8, 8);
    Boxrig vt;
    assert(!vt.begin(lcd, config()));
    vt.print("\033[?25l\033_Ga=T,i=1,C=1,f=24,s=2,v=2,o=z;eJz7z8DA8B+E////DwAd7gX7\033\\");
    assert(!vt.draw() && replies(vt) == "\033_Gi=1;OK\033\\");
    assert(lcd.pixels[0] == 0xf800 && lcd.pixels[1] == 0x07e0);
    assert(lcd.pixels[8] == 31 && lcd.pixels[9] == 0xffff);
    const auto old = lcd.pixels;
    vt.print("\033_Ga=T,i=1,C=1,f=100;AAAA\033\\");
    assert(!vt.draw() && replies(vt).find("EBADPNG") != std::string::npos && lcd.pixels == old);
    vt.print("\033_Ga=T,i=1,C=1,f=24,s=1,v=1,o=z;AAAA\033\\");
    assert(!vt.draw() && replies(vt).find("EBADZLIB") != std::string::npos && lcd.pixels == old);
    vt.print("\033_Ga=T,i=1,C=1,f=100;"
             "iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAYAAABytg0kAAAAF0lEQVR4nGP4z8Dw"
             "n+E/QwMDmP7/vx4AP1cH+TNnSIYAAAAASUVORK5CYII=\033\\");
    assert(!vt.draw() && replies(vt) == "\033_Gi=1;OK\033\\");
    assert(lcd.pixels[0] == 0xf800 && lcd.pixels[1] != old[1] && lcd.pixels[8] == lcd.pixels[10]);
}

static void viewport()
{
    lgfx::LGFXBase lcd(14, 16);
    auto c = config();
#if BOXRIG_LGFX_SCROLLBACK
    c.limits.scrollbackRows = 4;
    c.scrollbarWidth = 2;
#endif
    Boxrig vt;
    assert(!vt.begin(lcd, c));
    vt.print("\033[?25lAB\033[H\033_Ga=T,i=7,f=24,C=1,c=2,r=1,s=1,v=1;/wAA\033\\");
    assert(!vt.draw() && lcd.pixels[0] == 0xf800);
    const auto live = lcd.pixels;
#if BOXRIG_LGFX_SCROLLBACK
    vt.print("\r\nCD\r\nEF");
    assert(!vt.draw() && lcd.pixels[0] != 0xf800 && vt.historyRows() == 1);
    const auto bottom = lcd.pixels;
    assert(!vt.scrollTo(1) && !vt.draw());
    assert(lcd.pixels[12] != bottom[12]);
    for (size_t y = 0; y < 8; ++y)
        for (size_t x = 0; x < 12; ++x) assert(lcd.pixels[y*14+x] == live[y*14+x]);
#endif
    const auto base = lcd.pixels;
#if BOXRIG_LGFX_SELECTION
    assert(!vt.beginSelection(0, 0) && !vt.draw());
    for (size_t i = 0; i < base.size(); ++i)
        assert(lcd.pixels[i] == (i/14 < 8 && i%14 < 4 ? (base[i] ^ 65535) : base[i]));
    boxrig_text_snapshot *copy = nullptr;
    assert(!vt.copySelection(&copy));
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    assert(length == 1 && bytes[0] == 'A');
    boxrig_text_snapshot_destroy(copy);
    vt.clearSelection();
    assert(!vt.draw() && lcd.pixels == base);
#endif
#if BOXRIG_LGFX_SCROLLBACK
    assert(!vt.scrollTo(0) && !vt.draw() && lcd.pixels == bottom);
#else
    vt.print("\033[?25h\033[6 q");
    assert(!vt.draw() && lcd.pixels[0] != base[0] && lcd.pixels[1] == base[1]);
    vt.print("\033[?25l");
    assert(!vt.draw() && lcd.pixels == live);
#endif
}

static void animation()
{
    lgfx::LGFXBase lcd(12, 16);
    auto c = config();
    c.limits.graphicsAnimationBytes = 4096;
    c.limits.graphicsFrames = 2;
    Boxrig vt;
    assert(!vt.begin(lcd, c));
    assert(!vt.advanceTime(100));
    vt.print("\033[?25l\033_Ga=T,i=1,f=32,s=1,v=1,c=1,r=1,C=1,q=2;/wAA/w==\033\\"
             "\033_Ga=f,i=1,f=32,s=1,v=1,X=1,z=20,q=2;AP8A/w==\033\\"
             "\033_Ga=f,i=1,f=32,s=1,v=1,X=1,z=30,q=2;AAD//w==\033\\"
             "\033_Ga=a,i=1,r=1,z=10,c=2,s=3,v=1,q=2\033\\");
    assert(!vt.draw() && lcd.pixels[0] == 0x07e0);
    uint64_t next;
    assert(vt.nextDeadline(next) && next == 120);
    bool redraw = false;
    assert(!vt.advanceTime(119, &redraw) && !redraw);
    assert(!vt.advanceTime(next, &redraw) && redraw);
    size_t cells;
    assert(!vt.draw(&cells) && cells == 1 && lcd.pixels[0] == 31);
    assert(vt.nextDeadline(next) && next == 150);
    vt.print("\033[?2026h");
    assert(!vt.advanceTime(next, &redraw) && !redraw);
    assert(!vt.draw(&cells) && !cells && lcd.pixels[0] == 31);
    vt.print("\033[?2026l");
    assert(!vt.draw() && lcd.pixels[0] == 0xf800);
}

static void placeholder(bool custom)
{
    lgfx::LGFXBase lcd(16, 16);
    Boxrig vt;
    auto c = config();
    if (custom) c.cellWidth = 6;
    assert(!vt.begin(lcd, c));
    vt.print("\033[?25l\033[48;2;0;0;0m\033[2J"
             "\033_Ga=t,i=42,f=24,s=1,v=1;/wAA\033\\"
             "\033_Ga=p,i=42,p=0,c=1,r=1,U=1,C=1\033\\"
             "\033[38;5;42m\U0010eeee\u0305\u0305");
    assert(!vt.draw() && boxrig_terminal_image_placement_count(vt.terminal()) == 1);
    assert(lcd.pixels[4*16+2] == 0xf800);
    vt.print("\033_Ga=d,d=I,i=42\033\\");
    assert(!vt.draw());
    for (size_t y = 0; y < 8; ++y)
        for (size_t x = 0; x < c.cellWidth; ++x) assert(!lcd.pixels[y*16+x]);
    vt.invalidate();
    assert(!vt.draw());
    for (size_t y = 0; y < 8; ++y)
        for (size_t x = 0; x < c.cellWidth; ++x) assert(!lcd.pixels[y*16+x]);
}

int main()
{
    budgets();
    repaint(false);
    repaint(true);
    scaling();
    stacking();
    compressed();
    viewport();
    animation();
    placeholder(false);
    placeholder(true);
}
