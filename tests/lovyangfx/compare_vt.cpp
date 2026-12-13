/* boxrig - Under MIT. Compare a relay --verify trace with a PC memory LCD. */
#include "../../examples/esp_wrover_notcurses/session.h"
#include <cstdio>

int main(int argc, char **argv)
{
    if (argc != 2) {
        fprintf(stderr, "Usage: %s PTY-RECORDING < VERIFY-TRACE\n", argv[0]);
        return 2;
    }
    auto *raw = fopen(argv[1], "rb");
    if (!raw) { perror(argv[1]); return 1; }
    lgfx::LGFXBase lcd(320, 240);
    Boxrig vt;
    if (vt.begin(lcd) != BOXRIG_STATUS_OK || vt.draw() != BOXRIG_STATUS_OK) return 1;
    unsigned samples = 0, mismatches = 0;
    size_t total = 0, replies = 0;
    uint8_t data[BR_PACKET];
    for (;;) {
        size_t n, replyLength;
        unsigned replyHash, time, sampled, lcdHash;
        const int fields = scanf("%zu %zu %x %u %u %x", &n, &replyLength, &replyHash, &time, &sampled, &lcdHash);
        if (fields == EOF) break;
        if (fields != 6 || sampled > 1 || !n || n > sizeof(data) || fread(data, 1, n, raw) != n) return 1;
        total += n;
        bool presented = false;
        if (advance_time(vt, time, &presented) != BOXRIG_STATUS_OK ||
            feed_packet(vt, data, n, &presented) != BOXRIG_STATUS_OK) return 1;
        const uint8_t *reply;
        const auto count = boxrig_terminal_output_peek(vt.terminal(), &reply);
        const auto hash = br_hash(2166136261u, reply, count);
        replies += count;
        if (count) boxrig_terminal_output_consume(vt.terminal(), count);
        uint32_t screen = 0;
        if (sampled) {
            screen = 2166136261u;
            for (auto pixel : lcd.pixels) screen = (screen ^ pixel) * 16777619u;
            ++samples;
        }
        if (count != replyLength || hash != replyHash || screen != lcdHash || sampled != presented) {
            fprintf(stderr, "Offset %zu: PC %zu/%08x/%d/%08x LCD %zu/%08x/%u/%08x\n",
                total, count, hash, presented, screen, replyLength, replyHash, sampled, lcdHash);
            ++mismatches;
        }
    }
    if (!samples || ferror(stdin) || fgetc(raw) != EOF || ferror(raw) || fclose(raw)) return 1;
    if (mismatches) return 1;
    printf("PASS %u LCD checks, %zu PTY bytes, %zu reply bytes\n", samples, total, replies);
}
