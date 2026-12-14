/* boxrig - Under MIT. Read an LCD crop of notcurses-demo -c d as RGB24.
 * Ignore the title and graph. The red curve grows, then the summary clears it.
 * Count successive states rather than requiring a particular animation speed.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static uint8_t pixels[240][320][3];

int main(void)
{
    unsigned frames = 0, stage = 0, consecutive = 0, peak = 0;
    size_t bytes;
    while ((bytes = fread(pixels, 1, sizeof(pixels), stdin)) == sizeof(pixels)) {
        unsigned red = 0;
        for (int y = 20; y < 175; ++y) {
            for (int x = 32; x < 295; ++x) {
                const uint8_t *p = pixels[y][x];
                if (p[0] > 112 && p[0] * 5 > p[1] * 11 && p[0] * 3 > p[2] * 5) ++red;
            }
        }
        if (red > peak) peak = red;
        ++frames;
        int matches = stage == 1 ? red >= 150 && red < 2500 :
                      stage == 2 ? red >= 3000 : red < 100;
        consecutive = matches ? consecutive + 1 : 0;
        if (stage < 4 && consecutive >= 3) {
            consecutive = 0;
            ++stage;
        }
    }
    printf("frames=%u peak_red=%u states=%u/4\n", frames, peak, stage);
    return !ferror(stdin) && !bytes && stage == 4 && consecutive >= 3 ? EXIT_SUCCESS : EXIT_FAILURE;
}
