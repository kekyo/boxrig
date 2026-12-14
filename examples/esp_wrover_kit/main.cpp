/* boxrig - Under MIT. ESP-WROVER-KIT with the onboard ILI9341. */
#include <Arduino.h>
#include "../BoxrigWrover/WroverKit.h"
#include "demo.h"
#include <boxrig.h>
static Boxrig console;
static lgfx::LGFX_Device display;

static size_t draw()
{
    size_t cells;
    if (console.draw(&cells) != BOXRIG_STATUS_OK) Serial.println("LCD draw failed");
    return cells;
}

// Read the complete panel, including the six unused lines, outside the timed section.
static bool check_first_cycle = true;
static uint32_t readback()
{
    display.setSwapBytes(true);
    uint16_t pixels[320];
    uint32_t hash = 2166136261u;
    for (unsigned y = 0; y < 240; y++) {
        display.readRect(0, y, 320, 1, pixels);
        for (unsigned x = 0; x < 320; x++)
            hash = (hash ^ pixels[x]) * 16777619u;
    }
    return hash;
}

static void show(void *context, const char *event, const char *text, unsigned hold_ms)
{
    (void)context;
    const auto length = strlen(text);
    const bool accepted = console.write(text) == length;
    if (!accepted) {
        Serial.printf("Input failed for %s\n", event);
        return;
    }
    const auto start = micros();
    const auto cells = draw();
    const auto elapsed = micros() - start;
    Serial.printf("%s cells=%u draw_us=%lu\n", event, static_cast<unsigned>(cells), elapsed);
    if (check_first_cycle) Serial.printf("readback=%08x\n", readback());
    // Let the idle task run between consecutive full-screen transfers.
    delay(hold_ms ? hold_ms : 1);
}

/** Initialize the compact terminal, hardware SPI and active-low backlight. */
void setup()
{
    Serial.begin(115200);
    if (!begin_wrover_lcd(display)) return;
    if (console.begin(display) != BOXRIG_STATUS_OK) {
        Serial.println("Cannot create LCD terminal");
        return;
    }
}

/** Repeat the presentation without an external input device. */
void loop()
{
    if (!console.terminal()) {
        delay(1000);
        return;
    }
    wrover_demo(nullptr, show);
    check_first_cycle = false;
}
