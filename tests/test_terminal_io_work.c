/* boxrig - Under MIT. */
#include "boxrig/terminal.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static size_t encoding_calls;

size_t __real_boxrig_unicode_encode(int32_t codepoint, uint8_t bytes[4]);

/** Counts UTF-8 reconstruction while sending already encoded valid text.
 * @param codepoint Unicode scalar to encode.
 * @param bytes Destination for up to four UTF-8 bytes.
 * @return Number of written bytes.
 */
size_t __wrap_boxrig_unicode_encode(int32_t codepoint, uint8_t bytes[4])
{
    encoding_calls++;
    return __real_boxrig_unicode_encode(codepoint, bytes);
}

int main(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    const char text[] = "ASCII 日本語 🙂\0literal\n";
    encoding_calls = 0;
    assert(boxrig_terminal_send_text(terminal, text, sizeof(text) - 1) == BOXRIG_STATUS_OK);
    const uint8_t *output;
    size_t length = boxrig_terminal_output_peek(terminal, &output);
    assert(length == sizeof(text) - 1 && memcmp(output, text, length) == 0);
    assert(encoding_calls == 0);
    assert(boxrig_terminal_output_consume(terminal, length) == BOXRIG_STATUS_OK);
    assert(boxrig_terminal_send_text(terminal, "valid-prefix\xf0\x80\x80\x80", 16) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(boxrig_terminal_output_peek(terminal, &output) == 0);

    /* Retain valid input bytes across packet boundaries and re-encode
     * only when translation or error recovery changes the scalar. */
    const uint8_t input[] = "Aé▀⣿界🙂e\xcc\x81";
    encoding_calls = 0;
    size_t used;
    for (size_t i = 0; i < sizeof(input) - 1; ++i) {
        assert(boxrig_terminal_feed(terminal, input + i, 1, &used) == BOXRIG_STATUS_OK && used == 1);
    }
    assert(encoding_calls == 0);
    const uint8_t fallback[] = "\r\033(0q\033(B\xed\xa0\x80";
    assert(boxrig_terminal_feed(terminal, fallback, sizeof(fallback) - 1, &used) == BOXRIG_STATUS_OK);
    assert(used == sizeof(fallback) - 1);
    boxrig_cell_view cell;
    assert(boxrig_terminal_get_cell(terminal, 0, 0, &cell) == BOXRIG_STATUS_OK);
    assert(cell.text_length == 3 && !memcmp(cell.text, "─", 3));
    assert(boxrig_terminal_get_cell(terminal, 0, 1, &cell) == BOXRIG_STATUS_OK);
    assert(cell.text_length == 3 && !memcmp(cell.text, "\xef\xbf\xbd", 3));
    boxrig_terminal_destroy(terminal);
    puts("PASS default UTF-8 validates atomically without reconstructing its scalars");
    return 0;
}
