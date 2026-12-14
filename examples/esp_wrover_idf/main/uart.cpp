/* boxrig - Under MIT. Direct 2 Mbps UART0, with JP14 open. */
#include "../../esp_wrover_notcurses/session.h"
#include "../../BoxrigWrover/WroverKit.h"
#include <driver/uart.h>
#include <esp_timer.h>

static lgfx::LGFX_Device display;
static Boxrig vt;

struct UartOutput {
    size_t write(const uint8_t *data, size_t length) {
        const auto n = uart_write_bytes(UART_NUM_0, data, length);
        return n > 0 ? size_t(n) : 0;
    }
};

/** Share the byte stream and update boundaries with the Arduino demo. */
extern "C" void app_main()
{
    static_assert(Boxrig::cellWidth == 4, "Select the VT core");
    DisplayTiming timing{[] { return uint64_t(esp_timer_get_time() / 1000); }, 0};
    if (!begin_wrover_lcd(display) || vt.begin(display) != BOXRIG_STATUS_OK ||
        timing.draw(vt) != BOXRIG_STATUS_OK) return;

    uart_config_t config{};
    config.baud_rate = 2000000;
    config.data_bits = UART_DATA_8_BITS;
    config.parity = UART_PARITY_DISABLE;
    config.stop_bits = UART_STOP_BITS_1;
    config.flow_ctrl = UART_HW_FLOWCTRL_DISABLE;
    config.source_clk = UART_SCLK_DEFAULT;
    ESP_ERROR_CHECK(uart_param_config(UART_NUM_0, &config));
    ESP_ERROR_CHECK(uart_driver_install(UART_NUM_0, 32768, 8192, 0, nullptr, 0));
    ESP_ERROR_CHECK(uart_set_rx_full_threshold(UART_NUM_0, 64));

    static uint8_t bytes[receive_size];
    UartOutput output;
    for (;;) {
        uint64_t deadline;
        TickType_t wait = portMAX_DELAY;
        if (boxrig_terminal_next_animation_deadline(vt.terminal(), &deadline)) {
            const auto now = timing.now();
            wait = deadline <= now ? 0 : pdMS_TO_TICKS(deadline - now) + 1;
        }
        // Only the first byte should wait. A short query needs an immediate reply.
        const auto n = uart_read_bytes(UART_NUM_0, bytes, 1, wait);
        if (n < 0 || advance_time(vt, timing) != BOXRIG_STATUS_OK) break;
        if (!n) continue;
        const auto extra = uart_read_bytes(UART_NUM_0, bytes + 1, sizeof(bytes) - 1, 0);
        size_t waiting;
        if (extra < 0 || uart_get_buffered_data_len(UART_NUM_0, &waiting) != ESP_OK ||
            feed_terminal(vt, output, timing, bytes, 1 + extra, waiting) != BOXRIG_STATUS_OK) break;
    }
    vt.end();
}
