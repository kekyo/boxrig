/* boxrig - Under MIT. Full VT terminal, driven by the host PTY relay. */
#include "session.h"
#include "../BoxrigWrover/WroverKit.h"
#include <esp_timer.h>

static lgfx::LGFX_Device display;
static Boxrig vt;
static bool ready;
static uint8_t packet[BR_HEADER + BR_PACKET];
static size_t received;
static uint8_t expected;
static uint64_t lastByte;
static uint64_t started;

// Optional verification reads the ILI9341 itself, after all DMA has finished.
static uint32_t readback()
{
    const bool swap = display.getSwapBytes();
    display.setSwapBytes(true);
    uint16_t pixels[320];
    uint32_t hash = 2166136261u;
    for (int y = 0; y < 240; ++y) {
        display.readRect(0, y, 320, 1, pixels);
        for (const auto color : pixels) hash = (hash ^ color) * 16777619u;
    }
    display.setSwapBytes(swap);
    return hash;
}

static boxrig_status start()
{
    vt.end();
    auto status = vt.begin(display);
    if (status != BOXRIG_STATUS_OK) return status;
    if (vt.columns() != 80 || vt.rows() != 30) return BOXRIG_STATUS_INVALID_ARGUMENT;
    return vt.draw();
}

static void respond(uint8_t kind, const uint8_t *data, size_t length)
{
    uint8_t header[BR_HEADER];
    br_header(header, kind, packet[3], data, length);
    Serial.write(header, sizeof(header));
    if (length) Serial.write(data, length);
}

static boxrig_status accept_packet(uint64_t now)
{
    const auto *data = packet + BR_HEADER;
    const auto size = br_length(packet);
    const auto kind = packet[2];
    bool presented = false;
    if (!br_valid(packet, data)) return BOXRIG_STATUS_INVALID_ARGUMENT;
    if (kind == 'S' && !size) {
        started = now;
        const auto status = start();
        if (status != BOXRIG_STATUS_OK) return status;
    } else {
        if (!vt.terminal() || packet[3] != expected) return BOXRIG_STATUS_STALE;
        boxrig_terminal_update_monotonic_time(vt.terminal(), now - started);
        if (kind == 'F' && !size) {
            const auto status = boxrig_terminal_finish_input(vt.terminal());
            if (status != BOXRIG_STATUS_OK) return status;
            vt.draw();
        } else if ((kind == 'D' || kind == 'V') && size) {
            const auto status = feed_packet(vt, data, size, &presented);
            if (status != BOXRIG_STATUS_OK) return status;
        } else {
            return BOXRIG_STATUS_INVALID_ARGUMENT;
        }
    }
    expected = packet[3] + 1;
    const uint8_t *reply;
    const auto count = boxrig_terminal_output_peek(vt.terminal(), &reply);
    if (kind == 'V') {
        // Reading the panel mid-batch would add ~100 ms per UART packet
        // and could itself trip the terminal's synchronized output deadline.
        uint8_t result[8];
        br_store(result, static_cast<uint32_t>(now - started));
        if (presented) br_store(result + 4, readback());
        respond('L', result, presented ? 8 : 4);
    }
    respond('A', reply, count);
    if (count) boxrig_terminal_output_consume(vt.terminal(), count);
    return BOXRIG_STATUS_OK;
}

/** Initialize the same ILI9341 wiring as the compact serial console. */
void setup()
{
    Serial.setRxBufferSize(BR_PACKET * 2);
    Serial.begin(BR_BAUD);
    if (!begin_wrover_lcd(display)) return;
    Serial.printf("PSRAM %u bytes\n", ESP.getPsramSize());
    const auto status = start();
    if (status != BOXRIG_STATUS_OK) {
        Serial.printf("Cannot create 80x30 terminal (%d). Check PSRAM.\n", status);
        return;
    }
    vt.print("\033[2;3H\033[96mboxrig   /   80 x 30   /   ESP-WROVER-KIT"
             "\033[4;3H\033[0mWaiting for the host PTY relay...\033[?25l");
    vt.draw();
    ready = true;
    Serial.printf("boxrig VT ready, free PSRAM %u\n", ESP.getFreePsram());
}

/** Accept one bounded packet at a time. Acknowledgment supplies backpressure. */
void loop()
{
    if (!ready) return;
    const uint64_t now = esp_timer_get_time() / 1000;
    if (received && now - lastByte > 1000) received = 0;
    const auto size = received < BR_HEADER ? BR_HEADER : BR_HEADER + br_length(packet);
    const auto count = Serial.read(packet + received, size - received);
    if (!count) {
        uint64_t deadline;
        if (boxrig_terminal_next_animation_deadline(vt.terminal(), &deadline) && now - started >= deadline) {
            boxrig_terminal_update_monotonic_time(vt.terminal(), now - started);
            vt.draw();
        }
        return;
    }
    received += count;
    lastByte = now;
    if (received < BR_HEADER) return;
    if (packet[0] != 'B' || packet[1] != 'R' || br_length(packet) > BR_PACKET) {
        memmove(packet, packet + 1, --received);
        return;
    }
    if (received != BR_HEADER + br_length(packet)) return;
    const auto status = accept_packet(now);
    if (status != BOXRIG_STATUS_OK) {
        const auto code = static_cast<uint8_t>(status);
        respond('E', &code, 1);
    }
    received = 0;
}
