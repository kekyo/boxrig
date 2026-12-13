/* boxrig - Under MIT. Send UTF-8 text and ANSI log controls at 115200 baud. */
#include <Boxrig.h>
#include "WroverKit.h"

static lgfx::LGFX_Device display;
static Boxrig terminal;

/** Start a serial terminal on the built-in ESP-WROVER-KIT display. */
void setup()
{
    Serial.begin(115200);
    if (!begin_wrover_lcd(display)) return;
    if (terminal.begin(display) != BOXRIG_STATUS_OK) {
        Serial.println("Cannot create the boxrig terminal.");
        return;
    }
    terminal.println("\033[97;44m  boxrig / LovyanGFX\033[K\033[0m");
    terminal.print("\033[96m");
    terminal.print(terminal.columns());
    terminal.print(" columns x ");
    terminal.print(terminal.rows());
    terminal.println(" rows\033[0m");
    terminal.println();
    terminal.println("\033[92m[OK]\033[0m Serial ready at 115200 baud");
    terminal.println("Send text or ANSI controls over USB.");
    terminal.println();
    terminal.draw();
    Serial.println("boxrig ready");
}

/** Batch available bytes into one display update without waiting for a line. */
void loop()
{
    if (!terminal.terminal()) return;
    uint8_t bytes[128];
    size_t count = 0;
    while (count < sizeof(bytes) && Serial.available()) {
        const auto byte = Serial.read();
        if (byte < 0) break;
        bytes[count++] = static_cast<uint8_t>(byte);
    }
    if (count) {
        terminal.write(bytes, count);
        terminal.draw();
    }
}
