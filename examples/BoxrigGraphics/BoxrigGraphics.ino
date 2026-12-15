/* boxrig - Under MIT. A local terminal application, no host or SD card needed. */
#include <boxrig_graphics.h>
#include "WroverKit.h"

static lgfx::LGFX_Device display;
static Boxrig vt;

// One 24-bit RGB pixel maps to four Base64 characters. Stream one scan
// line at a time so the application never needs a second copy of the image.
static uint32_t landscape(int x, int y)
{
    const int dx = x - 100, dy = y - 31;
    const int distance = dx * dx + dy * dy;
    const int rock = (x * 13 + y * 5) % 7;
    if (y > 57 - abs(x - 81) / 3 + rock / 3) return 0x0b1a31;
    if (y > 49 - abs(x - 93) / 4 + rock / 2) return 0x1f4764;
    if (y > 38 + abs(x % 47 - 22) / 2 + rock / 3) return 0x47527e;
    if (distance < 324 && (y < 31 || y % 4)) return 0xffe699;
    if (y < 21 && (x * 43 + y * 79 + x * y) % 149 == 0) return 0xe4ffff;
    return 0x2b205a + uint32_t(y) * 0x040201;
}

static void upload()
{
    static const char alphabet[] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    vt.print("\033[4;1H\033_Ga=T,i=1,f=24,s=160,v=72,c=40,r=9,z=-1,C=1,m=1;");
    for (int y = 0; y < 72; ++y) {
        if (y) vt.print(y == 71 ? "\033_Gm=0;" : "\033_Gm=1;");
        uint8_t row[160 * 4];
        for (int x = 0; x < 160; ++x) {
            const auto rgb = landscape(x, y);
            for (int i = 0; i < 4; ++i) row[4*x+i] = alphabet[(rgb >> (18-6*i)) & 63];
        }
        vt.write(row, sizeof(row));
        vt.print("\033\\");
    }
}

/** Prepare a 40 by 15 grid and send ordinary text and Kitty controls. */
void setup()
{
    Serial.begin(115200);
    BoxrigConfig config;
    config.cellWidth = 8;
    config.cellHeight = 16;
    config.limits.graphicsStorageBytes = 128 * 1024;
    config.limits.graphicsDecodeBytes = 128 * 1024;
    config.limits.graphicsImages = 4;
    config.limits.graphicsPlacements = 8;
    if (!begin_wrover_lcd(display) || vt.begin(display, config) != BOXRIG_STATUS_OK) return;
    vt.print("\033[?25l\033[48;2;11;26;49m\033[2J\033[2;3H\033[38;2;128;237;214mBOXRIG"
             "\033[97m   /   KITTY GRAPHICS\033[14;3H\033[38;2;128;237;214mRGB   160 x 72    /    2x");
    upload();
    if (vt.draw() != BOXRIG_STATUS_OK) return;
    Serial.printf("Images %u, placements %u\n", unsigned(boxrig_terminal_image_count(vt.terminal())),
                  unsigned(boxrig_terminal_image_placement_count(vt.terminal())));
}

/** The static picture stays visible without further transfers. */
void loop() { delay(1000); }
