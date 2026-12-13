/* boxrig - Under MIT. Exercise fragmented binary PTY traffic without a board. */
#include <cassert>
#include <cstdio>
#include "../../examples/esp_wrover_notcurses/session.h"

int main()
{
    lgfx::LGFXBase screen(320, 240);
    Boxrig vt;
    assert(vt.begin(screen) == BOXRIG_STATUS_OK);
    assert(vt.draw() == BOXRIG_STATUS_OK);
    const auto blank = screen.pixels;
    const uint8_t data[] = "\033[?2026h\033[?25l\0\033[41m \033[6n\033[?2026";
    uint8_t header[BR_HEADER];
    br_header(header, 'D', 3, data, sizeof(data)-1);
    assert(br_length(header) == sizeof(data)-1 && br_valid(header, data));
    header[3] ^= 1;
    assert(!br_valid(header, data));
    header[3] ^= 1;
    assert(!br_valid(header, data+1));
    assert(feed_packet(vt, data, sizeof(data)-1) == BOXRIG_STATUS_OK);
    assert(screen.pixels == blank);
    const uint8_t *reply;
    assert(boxrig_terminal_output_peek(vt.terminal(), &reply) == 6);
    assert(memcmp(reply, "\033[1;2R", 6) == 0);
    // The first batch must be presented even if the next one starts in this packet.
    const uint8_t next[] = "l\033[?2026h\033[42m\033[H ";
    assert(feed_packet(vt, next, sizeof(next)-1) == BOXRIG_STATUS_OK);
    assert(screen.pixels[0] == 0xc986);
    const uint8_t done[] = "\033[?2026l";
    assert(feed_packet(vt, done, sizeof(done)-1) == BOXRIG_STATUS_OK);
    assert(screen.pixels[0] == 0x0def);
    const auto before = screen.writes;
    const uint8_t text[] = "\033[2;1Hhello world";
    assert(feed_packet(vt, text, sizeof(text)-1) == BOXRIG_STATUS_OK);
    assert(screen.writes == before + 1);
    // An idle timeout must count as a presentation, even if the next packet
    // only ends the batch or immediately starts another synchronized update.
    bool presented = false;
    assert(advance_time(vt, 100, &presented) == BOXRIG_STATUS_OK);
    const uint8_t partial[] = "\033[?2026h\033[44m\033[H ";
    assert(feed_packet(vt, partial, sizeof(partial)-1, &presented) == BOXRIG_STATUS_OK);
    assert(advance_time(vt, 1099, &presented) == BOXRIG_STATUS_OK);
    assert(!presented && screen.pixels[0] == 0x0def);
    assert(advance_time(vt, 1100, &presented) == BOXRIG_STATUS_OK);
    assert(presented && screen.pixels[0] != 0x0def);
    assert(feed_packet(vt, done, sizeof(done)-1, &presented) == BOXRIG_STATUS_OK);
    assert(presented);
    puts("PASS binary transport integrity and synchronized updates across packets");
}
