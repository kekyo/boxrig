/* boxrig - Under MIT. ESP-WROVER-KIT with the onboard ILI9341. */
#include <Arduino.h>
#include <SPI.h>
#include <Ucglib.h>
#include "demo.h"
#include "lcd.h"

static constexpr int lcd_reset = 18, lcd_clock = 19, lcd_dc = 21, lcd_select = 22;
static constexpr int lcd_mosi = 23, lcd_miso = 25, lcd_backlight = 5;
static Ucglib_ILI9341_18x240x320_HWSPI display(lcd_dc, lcd_select, lcd_reset);
static boxrig_terminal *terminal;

static void show(void *context, const char *event, const char *text, unsigned hold_ms)
{
    auto *lcd = static_cast<ucg_t *>(context);
    const auto length = strlen(text);
    size_t used;
    if (boxrig_terminal_feed(terminal, reinterpret_cast<const uint8_t *>(text), length, &used)
            != BOXRIG_STATUS_OK || used != length) {
        Serial.printf("Input failed for %s\n", event);
        return;
    }
    const auto start = micros();
    const auto cells = wrover_lcd_draw(lcd, terminal);
    const auto elapsed = micros() - start;
    Serial.printf("%s cells=%u draw_us=%lu\n", event, static_cast<unsigned>(cells), elapsed);
    // Let the idle task run between consecutive full-screen transfers.
    delay(hold_ms ? hold_ms : 1);
}

/** Initialize the compact terminal, hardware SPI and active-low backlight. */
void setup()
{
    Serial.begin(115200);
    // GPIO21 also carries the microSD card detect signal on the WROVER-KIT.
    // Check it before Ucglib configures D/C as a push-pull output.
    pinMode(lcd_dc, INPUT_PULLUP);
    delay(1);
    if (digitalRead(lcd_dc) == LOW) {
        Serial.println("LCD D/C (GPIO21) held low. Check the microSD slot and reset.");
        return;
    }
    auto config = boxrig_terminal_config_default();
    config.columns = 40;
    config.rows = 18;
    config.scrollback_capacity = 0;
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
        Serial.println("Cannot create LCD terminal");
        return;
    }
    pinMode(lcd_backlight, OUTPUT);
    digitalWrite(lcd_backlight, HIGH);
    SPI.begin(lcd_clock, lcd_miso, lcd_mosi, lcd_select);
    display.begin(UCG_FONT_MODE_SOLID);
    display.clearScreen();
    display.setRotate90();
    digitalWrite(lcd_backlight, LOW);
}

/** Repeat the presentation without an external input device. */
void loop()
{
    if (terminal) wrover_demo(display.getUcg(), show);
    else delay(1000);
}
