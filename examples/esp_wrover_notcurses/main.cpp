/* boxrig - Under MIT. VT terminal on a plain, full-duplex UART. */
#include "session.h"
#include "../BoxrigWrover/WroverKit.h"
#include <atomic>
#include <esp_timer.h>

static lgfx::LGFX_Device display;
static Boxrig vt;
static std::atomic<bool> failed{false};
#ifdef WROVER_RTSCTS
static constexpr bool hardwareFlow = true;
#else
static constexpr bool hardwareFlow = false;
#endif

/** Initialize the same ILI9341 wiring as the compact serial console. */
void setup()
{
    // Leave headroom for bytes arriving while the display is using SPI DMA.
    Serial.setRxBufferSize(hardwareFlow ? 16 * 1024 : 256 * 1024);
    Serial.setTxBufferSize(8192);
    Serial.begin(2000000);
    Serial.setRxFIFOFull(64);
    // JP14 connects ESP32 CTS (GPIO13) and RTS (GPIO15) to the FT2232HL.
    // Interrupt at 64 bytes, then stop the sender at 96 of 128 FIFO bytes.
    if (hardwareFlow && (!Serial.setPins(-1, -1, 13, 15) ||
                         !Serial.setHwFlowCtrlMode(UART_HW_FLOWCTRL_CTS_RTS, 96)))
        failed = true;
    Serial.onReceiveError([](hardwareSerial_error_t error) {
        // ESP-IDF holds the last burst while a full ring buffer drains.
        // With RTS enabled this is normal. A FIFO overflow still loses data.
        if (hardwareFlow && error == UART_BUFFER_FULL_ERROR) return;
        failed = true;
    });
    if (!begin_wrover_lcd(display)) return;
    if (vt.begin(display) != BOXRIG_STATUS_OK) return;
    if (vt.draw() != BOXRIG_STATUS_OK) failed = true;
}

/** Sleep on the UART until input arrives or synchronized output expires. */
void loop()
{
    if (!vt.terminal()) {
        delay(1000);
        return;
    }
    if (failed) {
        // Never mix diagnostic text into terminal replies.
        vt.print("\033c\033[41;97mTerminal error. Reset the board.\033[0m");
        vt.draw();
        vt.end();
        return;
    }
    const uint64_t now = esp_timer_get_time() / 1000;
    uint64_t deadline;
    if (boxrig_terminal_next_animation_deadline(vt.terminal(), &deadline)) {
        if (deadline <= now) {
            if (advance_time(vt, now) != BOXRIG_STATUS_OK) failed = true;
            return;
        }
        Serial.setTimeout(deadline - now);
    } else {
        Serial.setTimeout(1000);
    }
    static uint8_t bytes[receive_size];
    static uint64_t lastPaint;
    if (!Serial.readBytes(bytes, 1)) return;
    const auto count = 1 + Serial.read(bytes + 1, sizeof(bytes) - 1);
    const uint64_t received = esp_timer_get_time() / 1000;
    const bool paint = paint_due(Serial.available(), received, lastPaint);
    if (advance_time(vt, received) != BOXRIG_STATUS_OK ||
        feed_terminal(vt, Serial, bytes, count, paint) != BOXRIG_STATUS_OK)
        failed = true;
}
