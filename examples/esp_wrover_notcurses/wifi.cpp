/* boxrig - Under MIT. Plain TCP terminal for a trusted local network. */
#include <WiFi.h>
#include <esp_timer.h>
#include "tcp.h"
#include "../BoxrigWrover/WroverKit.h"
#ifdef WROVER_MEASURE_MEMORY
#include "wrover_memory.h"
#endif
#ifdef WROVER_SD_KHZ
#include "sd_card.h"
#endif

static constexpr uint16_t port = 8023;
static lgfx::LGFX_Device display;
static Boxrig vt;
static DisplayTiming timing{[] { return uint64_t(esp_timer_get_time() / 1000); }, 0};
static int listener = -1;
static int peer = -1;

// Read both complete lines without echo, even when one is too long.
// Allow spaces in either field and both LF and CRLF line endings.
static bool read_line(char *text, size_t capacity)
{
    size_t length = 0;
    uint8_t byte;
    while (Serial.readBytes(&byte, 1)) {
        if (byte == '\n') {
            if (length >= capacity) return false;
            text[length] = 0;
            return true;
        }
        if (byte != '\r' && length < capacity) text[length++] = char(byte);
    }
    return false;
}

static bool join_network()
{
    char ssid[33], password[65];
    Serial.println("Send SSID and password on two lines.");
    const bool name = read_line(ssid, sizeof(ssid));
    const bool key = read_line(password, sizeof(password));
    if (!name || !key || !ssid[0]) return false;
    WiFi.begin(ssid, password);
    return WiFi.waitForConnectResult() == WL_CONNECTED;
}

/** USB carries only startup configuration and diagnostics. */
void setup()
{
    Serial.begin(115200);
    Serial.setTimeout(0x7fffffff);
    if (!begin_wrover_lcd(display)) return;
#ifdef WROVER_MEASURE_MEMORY
    lcdMemory.capture();
#endif
    auto config = terminal_config();
#ifdef WROVER_SMALL_QUEUES
    config.limits.controlStringBytes = 1024;
    config.limits.outputBytes = 4096;
    config.limits.hyperlinkBytes = 1024;
    config.limits.hostItems = 4;
    config.limits.hostPayloadBytes = 1024;
#endif
    if (vt.begin(display, config) != BOXRIG_STATUS_OK || timing.draw(vt) != BOXRIG_STATUS_OK) {
        Serial.println("Terminal initialization failed.");
        return;
    }
#ifdef WROVER_MEASURE_MEMORY
    terminalMemory.capture();
#endif
    WiFi.persistent(false);
    if (!WiFi.mode(WIFI_STA) || !WiFi.setSleep(false)) {
        Serial.println("Wi-Fi initialization failed.");
        return;
    }
    while (!join_network()) Serial.println("Wi-Fi connection failed.");
#ifdef WROVER_SD_KHZ
    if (mount_sd()) {
        sample = fopen("/sdcard/BOXRIG.BIN", "rb");
        if (!sample) Serial.println("SD probe skipped: cannot open BOXRIG.BIN.");
    }
#endif
    listener = listen_tcp(htonl(INADDR_ANY), port);
    if (listener < 0) {
        Serial.println("TCP listen failed.");
        return;
    }
    Serial.print("wrover-relay --tcp ");
    Serial.print(WiFi.localIP());
    Serial.printf(" %u\n", unsigned(port));
#ifdef WROVER_MEASURE_MEMORY
    readyMemory.capture();
#endif
}

/** Preserve the display and core across clean client disconnects. */
void loop()
{
    if (listener < 0) {
        delay(1000);
        return;
    }
    const auto result = service_tcp(peer < 0 ? listener : peer, vt, timing, peer < 0);
#ifdef WROVER_SD_KHZ
    if (peer >= 0 && result == TcpResult::ready) probe_sd();
#endif
    if (result == TcpResult::incoming) {
        peer = accept(listener, nullptr, nullptr);
        const int enabled = 1;
        if (peer < 0 || setsockopt(peer, IPPROTO_TCP, TCP_NODELAY, &enabled, sizeof(enabled))) {
            Serial.println("TCP accept failed.");
            if (peer >= 0) close(peer);
            peer = -1;
        }
    } else if (result == TcpResult::closed || result == TcpResult::error) {
        if (result == TcpResult::error) Serial.println("TCP terminal error.");
        if (peer >= 0) close(peer);
        peer = -1;
#ifdef WROVER_MEASURE_MEMORY
        if (result == TcpResult::closed) report_memory();
#endif
    }
}
