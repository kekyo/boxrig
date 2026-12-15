/* boxrig - Under MIT. Verify left, right, left on a 320x240 LCD at 30 fps.
 * A center flash would expose the intermediate synchronized update. */
#include <stdio.h>
#include <stdint.h>

static uint8_t pixels[240][320][3];

static int lit(size_t x)
{
    unsigned sum = 0;
    for (size_t row = 112; row < 120; ++row)
        for (size_t col = x - 4; col < x + 4; ++col)
            sum += pixels[row][col][1];
    return sum > 64 * 60;
}

int main(void)
{
    unsigned phase = 0, frames = 0, held[3] = {0}, edges = 0;
    while (fread(pixels, 1, sizeof(pixels), stdin) == sizeof(pixels)) {
        ++frames;
        int left = lit(80), right = lit(240);
        if (lit(160) || lit(20) || lit(300)) {
            fprintf(stderr, "Unexpected update in frame %u\n", frames);
            return 1;
        }
        // A rolling shutter can straddle a display transfer.
        if (left == right) {
            if (++edges > 2) return 1;
            continue;
        }
        if ((unsigned)right != (phase & 1u) && ++phase > 2) return 1;
        ++held[phase];
    }
    printf("frames=%u left=%u right=%u recovered=%u edges=%u\n",
        frames, held[0], held[1], held[2], edges);
    // Right remains visible through a 0.5 s pause plus the 1 s expiry.
    return ferror(stdin) || held[0] < 10 || held[1] < 40 || held[1] > 55 || held[2] < 10;
}
