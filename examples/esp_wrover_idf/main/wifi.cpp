/* boxrig - Under MIT. ESP-IDF raw TCP server for a trusted LAN. */
#include "../../esp_wrover_notcurses/tcp.h"
#include "../../BoxrigWrover/WroverKit.h"
#include <driver/uart.h>
#include <esp_event.h>
#include <esp_netif.h>
#include <esp_timer.h>
#include <esp_wifi.h>
#include <freertos/event_groups.h>
#include <cstdio>

#ifndef CONFIG_LWIP_SO_RCVBUF
#error "Enable CONFIG_LWIP_SO_RCVBUF for FIONREAD in the TCP example"
#endif

static lgfx::LGFX_Device display;
static Boxrig vt;
static EventGroupHandle_t network;
static constexpr EventBits_t connected = BIT0, failed = BIT1;
static constexpr uint16_t port = 8023;

static void network_event(void *, esp_event_base_t base, int32_t id, void *)
{
    if (base == IP_EVENT && id == IP_EVENT_STA_GOT_IP) xEventGroupSetBits(network, connected);
    if (base == WIFI_EVENT && id == WIFI_EVENT_STA_DISCONNECTED) xEventGroupSetBits(network, failed);
}

// Read a complete line without echoing it. The SDK accepts a full-length
// field without a terminator. Reject overflow rather than truncating it.
static bool read_field(uint8_t *field, size_t capacity)
{
    size_t length = 0;
    uint8_t byte;
    while (uart_read_bytes(UART_NUM_0, &byte, 1, portMAX_DELAY) == 1) {
        if (byte == '\n') return length <= capacity;
        if (byte == '\r') continue;
        if (length < capacity) field[length++] = byte;
        else length = capacity + 1;
    }
    return false;
}

static bool join_network()
{
    wifi_config_t config{};
    puts("Send SSID and password on two lines.");
    const bool ssid = read_field(config.sta.ssid, sizeof(config.sta.ssid));
    const bool password = read_field(config.sta.password, sizeof(config.sta.password));
    if (!ssid || !password || !config.sta.ssid[0]) return false;
    xEventGroupClearBits(network, connected | failed);
    if (esp_wifi_set_config(WIFI_IF_STA, &config) != ESP_OK || esp_wifi_connect() != ESP_OK)
        return false;
    return (xEventGroupWaitBits(network, connected | failed, pdTRUE, pdFALSE, portMAX_DELAY) &
            connected) != 0;
}

/** Read credentials from USB into RAM. Keep the same terminal across TCP clients. */
extern "C" void app_main()
{
    static_assert(Boxrig::cellWidth == 4, "Select the VT core");
    DisplayTiming timing{[] { return uint64_t(esp_timer_get_time() / 1000); }, 0};
    ESP_ERROR_CHECK(uart_driver_install(UART_NUM_0, 1024, 0, 0, nullptr, 0));
    if (!begin_wrover_lcd(display) || vt.begin(display, terminal_config()) != BOXRIG_STATUS_OK ||
        timing.draw(vt) != BOXRIG_STATUS_OK) {
        puts("Terminal initialization failed.");
        return;
    }
    network = xEventGroupCreate();
    if (!network) return;
    ESP_ERROR_CHECK(esp_netif_init());
    ESP_ERROR_CHECK(esp_event_loop_create_default());
    auto *station = esp_netif_create_default_wifi_sta();
    wifi_init_config_t config = WIFI_INIT_CONFIG_DEFAULT();
    config.nvs_enable = 0;
    ESP_ERROR_CHECK(esp_wifi_init(&config));
    ESP_ERROR_CHECK(esp_wifi_set_storage(WIFI_STORAGE_RAM));
    ESP_ERROR_CHECK(esp_wifi_set_mode(WIFI_MODE_STA));
    esp_event_handler_instance_t gotIP, disconnected;
    ESP_ERROR_CHECK(esp_event_handler_instance_register(IP_EVENT, IP_EVENT_STA_GOT_IP,
        network_event, nullptr, &gotIP));
    ESP_ERROR_CHECK(esp_event_handler_instance_register(WIFI_EVENT, WIFI_EVENT_STA_DISCONNECTED,
        network_event, nullptr, &disconnected));
    ESP_ERROR_CHECK(esp_wifi_start());
    ESP_ERROR_CHECK(esp_wifi_set_ps(WIFI_PS_NONE));
    while (!join_network()) puts("Wi-Fi connection failed.");

    esp_netif_ip_info_t address;
    ESP_ERROR_CHECK(esp_netif_get_ip_info(station, &address));
    const int listener = listen_tcp(htonl(INADDR_ANY), port);
    if (listener < 0) {
        puts("TCP listen failed.");
        return;
    }
    printf("wrover-relay --tcp " IPSTR " %u\n", IP2STR(&address.ip), unsigned(port));
    int peer = -1;
    for (;;) {
        const auto result = service_tcp(peer < 0 ? listener : peer, vt, timing, peer < 0);
        if (result == TcpResult::incoming) {
            peer = accept(listener, nullptr, nullptr);
            const int enabled = 1;
            if (peer >= 0 && setsockopt(peer, IPPROTO_TCP, TCP_NODELAY, &enabled, sizeof(enabled))) {
                close(peer);
                peer = -1;
            }
        } else if (result == TcpResult::closed || result == TcpResult::error) {
            if (peer >= 0) close(peer);
            peer = -1;
        }
    }
}
