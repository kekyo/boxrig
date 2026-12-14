/* boxrig - Under MIT. Only this example knows the ESP-WROVER-KIT wiring. */
#pragma once
#include <Arduino.h>
#include <LovyanGFX.hpp>

static constexpr int lcd_reset = 18, lcd_clock = 19, lcd_dc = 21, lcd_select = 22;
static constexpr int lcd_mosi = 23, lcd_miso = 25, lcd_backlight = 5;

static bool begin_wrover_lcd(lgfx::LGFX_Device &display, uint32_t write_hz = 40000000)
{
    // GPIO21 also carries the microSD card detect signal on the WROVER-KIT.
    // Check it before the driver configures D/C as a push-pull output.
    pinMode(lcd_dc, INPUT_PULLUP);
    delay(1);
    if (digitalRead(lcd_dc) == LOW) {
        Serial.println("LCD D/C (GPIO21) held low. Check the microSD slot and reset.");
        return false;
    }
    pinMode(lcd_backlight, OUTPUT);
    digitalWrite(lcd_backlight, HIGH);

    // Match LovyanGFX's ESP-WROVER-KIT ILI9341 preset, including the separate MISO line.
    static lgfx::Bus_SPI bus;
    static lgfx::Panel_ILI9341 panel;
    auto spi = bus.config();
    spi.spi_host = SPI3_HOST;
    spi.pin_sclk = lcd_clock;
    spi.pin_mosi = lcd_mosi;
    spi.pin_miso = lcd_miso;
    spi.pin_dc = lcd_dc;
    spi.spi_3wire = false;
    spi.dma_channel = SPI_DMA_CH_AUTO;
    spi.freq_write = write_hz;
    spi.freq_read = 20000000;
    bus.config(spi);
    panel.setBus(&bus);
    auto cfg = panel.config();
    cfg.pin_cs = lcd_select;
    cfg.pin_rst = lcd_reset;
    panel.config(cfg);
    display.setPanel(&panel);
    if (!display.init()) return false;
    display.setRotation(3);
    display.setColorDepth(16);
    Serial.printf("LovyanGFX write_hz=%u read_hz=%u\n", bus.getClock(), bus.getReadClock());
    digitalWrite(lcd_backlight, LOW);
    return true;
}
