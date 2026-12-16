/* boxrig - Under MIT. Read a single demo cycle cropped to the LCD, RGB24. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static uint8_t frame[240][320][3];

/* Sample the padding on both sides of the two-digit line number. The
   background alternates between blue and magenta on successive lines. */
static int tag(int row)
{
    int r = 0, g = 0, b = 0, outside = 0, samples = 0;
    for (int y = row * 13 + 3; y < row * 13 + 10; y++) {
        for (int x = 18; x < 47; x++) {
            if (x >= 23 && x < 42) continue;
            r += frame[y][x][0];
            g += frame[y][x][1];
            b += frame[y][x][2];
            outside += frame[y][x < 23 ? x - 10 : x + 10][2];
            samples++;
        }
    }
    /* Both tags stand out in blue against the adjacent blank cells. Use
       channel differences to separate them even under a blue camera cast. */
    /* The blue tag can look cyan with RGB565. Its red channel still separates
       it from neutral text even when blue and green are nearly equal. */
    if (b - outside < 50 * samples || (b - g < 5 * samples && b - r < 50 * samples))
        return 0;
    int contrast = 2 * (g - r) - (b - g);
    if (contrast > 40 * samples) return 1;
    if (contrast < 25 * samples) return 2;
    return 0;
}

int main(void)
{
    unsigned frames = 0, scrolling = 0, transitions = 0, split = 0, complete = 0;
    int previous = 0;
    size_t bytes;
    while ((bytes = fread(frame, 1, sizeof(frame), stdin)) == sizeof(frame)) {
        frames++;
        int tags[18], visible = 0, repeated = 0;
        for (int row = 0; row < 18; row++) {
            tags[row] = tag(row);
            if (tags[row]) {
                visible++;
                if (row && tags[row] == tags[row - 1]) repeated++;
            }
        }
        if (tags[17] && tags[17] != previous) {
            if (!previous && tags[17] != 1) continue;
            if (complete != transitions) {
                fprintf(stderr, "Missing complete scroll state %u before frame %u\n", transitions, frames);
                return EXIT_FAILURE;
            }
            previous = tags[17];
            transitions++;
        }
        if (!transitions || transitions > 24) continue;
        scrolling++;
        if (!visible) {
            fprintf(stderr, "All line numbers disappeared at frame %u\n", frames);
            return EXIT_FAILURE;
        }
        /* A repeated color exposes the boundary between the old and new rows. */
        if (visible == 18 && repeated) split++;
        /* A camera exposure may straddle a transfer. Require every numbered
         * state to appear in full before the bottom number advances again. */
        if (complete < transitions) {
            int row = transitions < 18 ? 18 - (int)transitions : 0;
            while (row < 18 && tags[row] == 1 + ((int)transitions + row) % 2) ++row;
            if (row == 18) complete = transitions;
        }
    }
    printf("frames=%u scroll_frames=%u lines=%u split_frames=%u complete=%u\n",
        frames, scrolling, transitions, split, complete);
    if (ferror(stdin) || bytes || transitions != 24 || complete != 24) return EXIT_FAILURE;
    for (int row = 0; row < 18; row++) {
        if (tag(row) != 1 + row % 2) {
            fprintf(stderr, "Incorrect final scroll pattern at row %d\n", row + 1);
            return EXIT_FAILURE;
        }
    }
    return EXIT_SUCCESS;
}
