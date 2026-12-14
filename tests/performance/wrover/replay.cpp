/* boxrig - Under MIT. Replay the same raw PTY bytes with a deterministic clock. */
#include "../../../examples/esp_wrover_notcurses/session.h"
#include "wrover_profile.h"
#include <cstdio>
#include <cstdlib>
#include <cstring>
#ifdef ESP32
#include "../../../examples/BoxrigWrover/WroverKit.h"
#include <esp_timer.h>
#include <esp_heap_caps.h>
static lgfx::LGFX_Device lcd;
#else
#include <ctime>
#include <vector>
static lgfx::LGFXBase lcd(320, 240);
static FILE *replies;
#endif

static Boxrig vt;
static uint64_t tick;
wrover_sample sample;
bool sample_enabled = true;

uint32_t sample_time()
{
#ifdef ESP32
    return uint32_t(esp_timer_get_time());
#else
    timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return uint32_t(t.tv_sec * 1000000ull + t.tv_nsec / 1000);
#endif
}

void sample_present()
{
#ifndef ESP32
    // Check the differential result before accepting it into the pixel stream.
    static bool checking;
    if (checking || !tick) return;
    checking = true;
    const auto saved = lcd.pixels;
    const auto metrics = sample;
    vt.invalidate();
    if (vt.draw() != BOXRIG_STATUS_OK || saved != lcd.pixels ||
        fwrite(saved.data(), sizeof(uint16_t), saved.size(), stdout) != saved.size()) {
        fprintf(stderr, "Frame %u failed\n", metrics.draws);
        exit(1);
    }
    sample = metrics;
    checking = false;
#endif
}

static uint32_t digest(uint32_t h, const uint8_t *p, size_t n)
{
    while (n--) h = (h ^ *p++) * 16777619u;
    return h;
}

struct Reply final : Print {
    uint32_t hash = 2166136261u;
    size_t write(uint8_t b) override { return write(&b, 1); }
    size_t write(const uint8_t *p, size_t n) override {
        hash = digest(hash, p, n);
#ifndef ESP32
        return fwrite(p, 1, n, replies);
#else
        return n;
#endif
    }
};

static bool replay(const uint8_t *bytes, size_t length, const char *mode)
{
    Reply wire;
    DisplayTiming timing{[] { return tick; }, 0};
    tick = 0;
    vt.end();
    if (vt.begin(lcd) != BOXRIG_STATUS_OK || timing.draw(vt) != BOXRIG_STATUS_OK) return false;
    sample = {};
    const auto start = sample_time();
    for (size_t offset = 0; offset < length; offset += receive_size) {
        const auto n = length - offset < receive_size ? length - offset : receive_size;
        ++tick;
        if (advance_time(vt, timing) != BOXRIG_STATUS_OK ||
            feed_terminal(vt, wire, timing, bytes + offset, n, 0) != BOXRIG_STATUS_OK) return false;
    }
    const auto elapsed = sample_time() - start;
    if (boxrig_terminal_synchronized_output(vt.terminal())) return false;
#ifdef ESP32
    const auto internal = heap_caps_get_free_size(MALLOC_CAP_8BIT | MALLOC_CAP_INTERNAL);
    const auto external = heap_caps_get_free_size(MALLOC_CAP_SPIRAM);
#else
    if (!mode) {
        fprintf(stderr, "%zu %08x %08x %u frames %u us\n", length, digest(2166136261u, bytes, length),
                wire.hash, sample.draws, elapsed);
        return true;
    }
    const unsigned internal = 0, external = 0;
#endif
    char result[320];
    snprintf(result, sizeof(result), "RUN %s %u %08x %08x %u %u %u %u %u %u %u %u %u %u %u %u %u %u %u %u %u %u",
        mode, unsigned(length), unsigned(digest(2166136261u, bytes, length)), unsigned(wire.hash),
        unsigned(elapsed), unsigned(sample.feeds), unsigned(sample.parse), unsigned(sample.sync),
        unsigned(sample.draws), unsigned(sample.rows), unsigned(sample.cells), unsigned(sample.changed),
        unsigned(sample.sent), unsigned(sample.spans), unsigned(sample.solid), unsigned(sample.half),
        unsigned(sample.raster), unsigned(sample.wait), unsigned(sample.push), unsigned(sample.draw),
        unsigned(internal), unsigned(external));
#ifdef ESP32
    Serial.println(result);
#else
    fprintf(stderr, "%s\n", result);
#endif
    return true;
}

static bool series(const uint8_t *data, size_t size)
{
#ifdef BOXRIG_WROVER_PROFILE
    // Warm up both modes. Reverse the order of each successive pair.
    for (int i = 0; i < 12; ++i) {
        sample_enabled = i % 4 == 1 || i % 4 == 2;
        if (!replay(data, size, sample_enabled ? "on" : "off")) return false;
    }
#else
    for (int i = 0; i < 6; ++i) {
        if (!replay(data, size, "plain")) return false;
    }
#endif
    return true;
}

#ifdef ESP32
/** Prepare the test display and the input buffer before accepting a sample. */
void setup()
{
    Serial.setRxBufferSize(32768);
    Serial.begin(2000000);
    Serial.setTimeout(5000);
    if (!begin_wrover_lcd(lcd)) abort();
    Serial.println("READY");
}

/** Read a bounded sample, then run once to warm up and five times for comparison. */
void loop()
{
    char header[9] = {};
    const auto received = Serial.readBytes(header, 8);
    if (!received) return;
    char *end;
    const auto size = strtoul(header, &end, 10);
    static uint8_t *data = static_cast<uint8_t *>(malloc(512 * 1024));
    if (received != 8 || end != header + 8 || !data || !size || size > 512 * 1024 ||
        Serial.readBytes(data, size) != size) {
        Serial.println("INPUT ERROR");
        return;
    }
    Serial.println(series(data, size) ? "DONE" : "REPLAY ERROR");
}
#else
int main(int argc, char **argv)
{
    const bool paired = argc == 4 && !strcmp(argv[3], "--paired");
    if (argc != 3 && !paired) return 2;
    auto *file = fopen(argv[1], "rb");
    if (!file || fseek(file, 0, SEEK_END)) return 1;
    const auto n = ftell(file);
    if (n <= 0) return 1;
    rewind(file);
    std::vector<uint8_t> data(n);
    if (fread(data.data(), 1, n, file) != size_t(n) || fclose(file)) return 1;
    replies = fopen(argv[2], "wb");
    if (!replies || !(paired ? series(data.data(), data.size()) : replay(data.data(), data.size(), nullptr)))
        return 1;
    return fclose(replies) || fflush(stdout);
}
#endif
