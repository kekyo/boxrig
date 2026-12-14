/* boxrig - Under MIT. VT terminal over a 115200 baud USB serial connection. */
#include <boxrig_vt.h>
#include "WroverKit.h"

static lgfx::LGFX_Device display;
static Boxrig terminal;

/** Initialize the example panel and the Unicode terminal. */
void setup()
{
    Serial.begin(115200);
    if (!begin_wrover_lcd(display) || terminal.begin(display) != BOXRIG_STATUS_OK) return;
    terminal.print("\033[38;2;30;208;160mboxrig VT\033[0m\r\n");
    terminal.advanceTime(millis());
    terminal.draw();
}

/** Feed bytes and return terminal replies on the same stream. */
void loop()
{
    if (!terminal.terminal()) {
        delay(1000);
        return;
    }
    while (Serial.available()) terminal.write(uint8_t(Serial.read()));
    auto *core = terminal.terminal();
    const uint8_t *reply;
    const size_t count = boxrig_terminal_output_peek(core, &reply);
    if (count) boxrig_terminal_output_consume(core, Serial.write(reply, count));
    terminal.advanceTime(millis());
    terminal.draw();
}
