/* boxrig - Under MIT. VT terminal over a 115200 baud USB serial connection. */
#include <boxrig_vt.h>
#include <esp_timer.h>
#include "SampleGlyphs.h"
#include "WroverKit.h"

static lgfx::LGFX_Device display;
static Boxrig terminal;

/** Initialize the example panel and the Unicode terminal. */
void setup()
{
    Serial.begin(115200);
    BoxrigConfig config;
    config.glyph = sample_glyph;
    if (!begin_wrover_lcd(display) || terminal.begin(display, config) != BOXRIG_STATUS_OK) return;
    terminal.print("\033[38;2;30;208;160mboxrig VT\033[0m   e\xcc\x81 é 字\r\n");
    terminal.advanceTime(esp_timer_get_time() / 1000);
    terminal.draw();
}

/** Feed bytes and return terminal replies on the same stream. */
void loop()
{
    if (!terminal.terminal()) {
        delay(1000);
        return;
    }
    terminal.advanceTime(esp_timer_get_time() / 1000);
    // Retain a byte that could not be consumed until the queues are drained.
    static int pending = -1;
    for (unsigned i = 0; i < 256; ++i) {
        if (pending < 0) pending = Serial.read();
        if (pending < 0 || !terminal.write(uint8_t(pending))) break;
        pending = -1;
    }
    terminal.drainOutput(Serial);
    terminal.draw();
}
