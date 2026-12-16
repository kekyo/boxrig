/* boxrig - Under MIT. Read aligned 320x240 RGB24 frames of BoxrigGraphics.
 * Ignore mixed exposures while the final swatch changes color. */
#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>

static uint8_t frame[240][320][3];

int main(void)
{
    size_t bytes;
    unsigned frames = 0, transitions = 0, run = 0;
    int candidate = -1, previous = -1;
    while ((bytes = fread(frame, 1, sizeof(frame), stdin)) == sizeof(frame)) {
        ++frames;
        unsigned sum[3] = {0};
        for (int y = 212; y < 220; ++y)
            for (int x = 264; x < 288; ++x)
                for (int c = 0; c < 3; ++c) sum[c] += frame[y][x][c];
        int color = -1;
        for (int c = 0; c < 3; ++c) {
            if (sum[c] > sum[(c+1)%3] + 24*8*35 && sum[c] > sum[(c+2)%3] + 24*8*35)
                color = c;
        }
        if (color != candidate) run = 0;
        candidate = color;
        if (color < 0 || ++run < 3 || previous == color) continue;
        if (previous >= 0) {
            if (color != (previous + 1) % 3) return EXIT_FAILURE;
            ++transitions;
        }
        previous = color;
    }
    printf("Kitty LCD frames=%u ordered transitions=%u\n", frames, transitions);
    return !bytes && !ferror(stdin) && transitions >= 6 ? EXIT_SUCCESS : EXIT_FAILURE;
}
