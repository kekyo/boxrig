/* boxrig - Under MIT. ESP-WROVER-KIT with the onboard ILI9341. */
#include <Arduino.h>
#ifdef WROVER_LOVYANGFX
#include "../BoxrigWrover/WroverKit.h"
#ifndef WROVER_LCD_SPI_HZ
#define WROVER_LCD_SPI_HZ 40000000
#endif
#else
#include <SPI.h>
#include <Ucglib.h>
#endif
#include "demo.h"
#ifdef WROVER_BOXRIG
#include <boxrig.h>
static Boxrig console;
#else
#include "lcd.h"
#endif

#ifndef WROVER_LOVYANGFX
static constexpr int lcd_reset = 18, lcd_clock = 19, lcd_dc = 21, lcd_select = 22;
static constexpr int lcd_mosi = 23, lcd_miso = 25, lcd_backlight = 5;
#endif
static boxrig_terminal *terminal;

#ifdef WROVER_LOVYANGFX
static lgfx::LGFX_Device display;
#ifdef WROVER_BOXRIG
static size_t draw()
{
    size_t cells;
    if (console.draw(&cells) != BOXRIG_STATUS_OK) Serial.println("LCD draw failed");
    return cells;
}
#else
alignas(4) static wrover_lcd_rows rows;

static void init_rows()
{
    display.setSwapBytes(true);
#ifdef WROVER_LCD_DIFF
    static wrover_lcd_cache cache;
    wrover_lcd_init_rows(&rows, &cache);
#else
    wrover_lcd_init_rows(&rows, nullptr);
#endif
#ifdef WROVER_LCD_DMA
    // Prepare the 16 palette entries in SPI byte order just once.
    for (auto &color : rows.colors) color = (color >> 8) | (color << 8);
#endif
}

static uint16_t *write_rect(unsigned x, unsigned y, unsigned width, uint16_t *pixels)
{
#ifdef WROVER_LCD_DMA
    // Keep the SPI source alive while the renderer prepares the next rectangle.
    alignas(4) static uint16_t alternate[320 * 13];
    display.waitDMA();
    display.pushImageDMA(x, y, width, 13, pixels);
    return pixels == rows.pixels ? alternate : rows.pixels;
#else
    display.pushImage(x, y, width, 13, pixels);
    return pixels;
#endif
}

static size_t draw()
{
#ifdef WROVER_LCD_DMA
    display.setSwapBytes(false);
#endif
    display.startWrite();
    const auto count = wrover_lcd_draw_rows(&rows, terminal, write_rect);
    display.waitDMA();
    display.endWrite();
    return count;
}
#endif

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
#else
static Ucglib_ILI9341_18x240x320_HWSPI display(lcd_dc, lcd_select, lcd_reset);

static bool begin_display()
{
    SPI.begin(lcd_clock, lcd_miso, lcd_mosi, lcd_select);
    display.begin(UCG_FONT_MODE_SOLID);
    display.clearScreen();
    display.setRotate90();
    return true;
}

static size_t draw()
{
    return wrover_lcd_draw(display.getUcg(), terminal);
}
#endif

static void show(void *context, const char *event, const char *text, unsigned hold_ms)
{
    (void)context;
    const auto length = strlen(text);
#ifdef WROVER_BOXRIG
    const bool accepted = console.write(text) == length;
#else
    size_t used;
    const bool accepted = boxrig_terminal_feed(terminal, reinterpret_cast<const uint8_t *>(text),
        length, &used) == BOXRIG_STATUS_OK && used == length;
#endif
    if (!accepted) {
        Serial.printf("Input failed for %s\n", event);
        return;
    }
    const auto start = micros();
    const auto cells = draw();
    const auto elapsed = micros() - start;
    Serial.printf("%s cells=%u draw_us=%lu\n", event, static_cast<unsigned>(cells), elapsed);
#ifdef WROVER_LOVYANGFX
    if (check_first_cycle) Serial.printf("readback=%08x\n", readback());
#endif
    // Let the idle task run between consecutive full-screen transfers.
    delay(hold_ms ? hold_ms : 1);
}

/** Initialize the compact terminal, hardware SPI and active-low backlight. */
void setup()
{
    Serial.begin(115200);
#ifdef WROVER_LOVYANGFX
    if (!begin_wrover_lcd(display, WROVER_LCD_SPI_HZ)) return;
#else
    // GPIO21 also carries the microSD card detect signal on the WROVER-KIT.
    // Check it before the driver configures D/C as a push-pull output.
    pinMode(lcd_dc, INPUT_PULLUP);
    delay(1);
    if (digitalRead(lcd_dc) == LOW) {
        Serial.println("LCD D/C (GPIO21) held low. Check the microSD slot and reset.");
        return;
    }
#endif
#ifdef WROVER_BOXRIG
    if (console.begin(display) != BOXRIG_STATUS_OK) {
        Serial.println("Cannot create LCD terminal");
        return;
    }
    terminal = console.terminal();
#else
    auto config = boxrig_terminal_config_default();
    config.columns = 40;
    config.rows = 18;
    config.scrollback_capacity = 0;
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
        Serial.println("Cannot create LCD terminal");
        return;
    }
#ifdef WROVER_LOVYANGFX
    init_rows();
#else
    pinMode(lcd_backlight, OUTPUT);
    digitalWrite(lcd_backlight, HIGH);
    if (!begin_display()) {
        Serial.println("Cannot initialize LCD");
        boxrig_terminal_destroy(terminal);
        terminal = nullptr;
        return;
    }
    digitalWrite(lcd_backlight, LOW);
#endif
#endif
}

/** Repeat the presentation without an external input device. */
void loop()
{
    if (!terminal) {
        delay(1000);
        return;
    }
    wrover_demo(nullptr, show);
#ifdef WROVER_LOVYANGFX
    check_first_cycle = false;
#endif
}
