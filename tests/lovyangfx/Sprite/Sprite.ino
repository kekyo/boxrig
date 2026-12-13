/* boxrig - Under MIT. Check a non-panel LovyanGFX target without configuring any pins. */
#include <Boxrig.h>

static bool check_viewport(bool dma)
{
    lgfx::LGFX_Sprite surface;
    surface.setColorDepth(16);
    if (!surface.createSprite(55, 91)) return false;
    surface.fillScreen(static_cast<uint16_t>(0xffff));
    surface.setSwapBytes(true);

    Boxrig terminal;
    BoxrigConfig options;
    options.x = 6;
    options.y = 8;
    options.dma = dma;
    if (terminal.begin(surface, options) != BOXRIG_STATUS_OK ||
        terminal.columns() != 6 || terminal.rows() != 6) return false;
    Print &output = terminal;
    output.print("\033[?25l\033[41m\033[2J\033[2;3H\033[42m ");
    size_t cells;
    if (terminal.draw(&cells) != BOXRIG_STATUS_OK || cells != 36 ||
        !surface.getSwapBytes()) return false;
    for (int y = 0; y < 91; ++y) {
        for (int x = 0; x < 55; ++x) {
            const auto outside = x < 6 || y < 8 || x >= 54 || y >= 86;
            const auto green = x >= 22 && x < 30 && y >= 21 && y < 34;
            const uint16_t expected = outside ? 0xffff : green ? 0x0def : 0xc986;
            if (surface.readPixel(x, y) != expected) {
                Serial.print("Unexpected pixel at ");
                Serial.print(x);
                Serial.print(',');
                Serial.println(y);
                return false;
            }
        }
    }
    return terminal.draw(&cells) == BOXRIG_STATUS_OK && cells == 0;
}

/** Report the results over USB serial at 115200 baud. */
void setup()
{
    Serial.begin(115200);
    Serial.println(check_viewport(false) ? "PASS sprite" : "FAIL sprite");
    Serial.println(check_viewport(true) ? "PASS sprite DMA" : "FAIL sprite DMA");
}

/** Run once per reset. */
void loop() { delay(1000); }
