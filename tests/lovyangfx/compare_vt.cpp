/* boxrig - Under MIT. Compare a PTY recording and the board's unmodified replies. */
#include "../../examples/esp_wrover_notcurses/session.h"
#include <cstdio>

int main(int argc, char **argv)
{
    if (argc != 3) {
        fprintf(stderr, "Usage: %s PTY-RECORDING BOARD-REPLIES\n", argv[0]);
        return 2;
    }
    auto *raw = fopen(argv[1], "rb");
    if (!raw) { perror(argv[1]); return 1; }
    auto *actual = fopen(argv[2], "rb");
    if (!actual) { perror(argv[2]); fclose(raw); return 1; }
    lgfx::LGFXBase screen(320, 240);
    Boxrig vt;
    if (vt.begin(screen, terminal_config()) != BOXRIG_STATUS_OK) return 1;
    auto *terminal = vt.terminal();
    size_t total = 0, replies = 0;
    uint8_t data[256];
    while (const auto n = fread(data, 1, sizeof(data), raw)) {
        size_t used;
        if (boxrig_terminal_feed(terminal, data, n, &used) != BOXRIG_STATUS_OK || used != n) return 1;
        total += used;
        boxrig_host_item item;
        while (boxrig_terminal_host_item_peek(terminal, &item)) {
            const auto id = item.request_id;
            boxrig_terminal_host_item_consume(terminal);
            if (id && boxrig_terminal_complete_host_request(terminal, id,
                    BOXRIG_HOST_REQUEST_UNAVAILABLE, nullptr, 0) != BOXRIG_STATUS_OK) return 1;
        }
        const uint8_t *expected;
        while (const auto length = boxrig_terminal_output_peek(terminal, &expected)) {
            for (size_t i = 0; i < length; ++i) {
                if (fgetc(actual) != expected[i]) {
                    fprintf(stderr, "Terminal reply mismatch at byte %zu\n", replies + i);
                    return 1;
                }
            }
            replies += length;
            boxrig_terminal_output_consume(terminal, length);
        }
    }
    if (!replies || fgetc(actual) != EOF || ferror(actual) || ferror(raw)) {
        fprintf(stderr, "Expected a complete stream of terminal replies\n");
        return 1;
    }
    fclose(actual);
    fclose(raw);
    printf("PASS %zu PTY bytes, %zu identical terminal reply bytes\n", total, replies);
}
