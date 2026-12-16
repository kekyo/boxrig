/* boxrig - Under MIT. Feed one complete grid or fission LCD crop at 30 fps.
 * Use tile averages to suppress camera noise, excluding the title, HUD and
 * scrolling performance graph. Report visible changes, not DMA transactions. */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

static uint8_t pixels[240][320][3];
static uint8_t reference[16][36][3];

static int changed(void)
{
    uint8_t tiles[16][36][3];
    int shift[3] = {0};
    unsigned moving = 0;
    for (int y = 0; y < 16; ++y) {
        for (int x = 0; x < 36; ++x) {
            int peak = 0;
            for (int c = 0; c < 3; ++c) {
                unsigned sum = 0;
                for (int j = 0; j < 8; ++j)
                    for (int i = 0; i < 8; ++i)
                        sum += pixels[16 + y*8 + j][16 + x*8 + i][c];
                tiles[y][x][c] = sum / 64;
                int delta = tiles[y][x][c] - reference[y][x][c];
                shift[c] += delta;
                if (abs(delta) > peak) peak = abs(delta);
            }
            if (peak >= 15) ++moving;
        }
    }
    // grid changes a whole color channel gradually. A moving fission
    // fragment can change only a small area without affecting the mean.
    if (moving < 6 && abs(shift[0]) < 1152 && abs(shift[1]) < 1152 &&
        abs(shift[2]) < 1152) return 0;
    memcpy(reference, tiles, sizeof(tiles));
    return 1;
}

int main(void)
{
    unsigned frames = 0, last = 0, longest = 0, updates = 0;
    size_t bytes;
    while ((bytes = fread(pixels, 1, sizeof(pixels), stdin)) == sizeof(pixels)) {
        if (changed()) {
            if (frames) ++updates;
            last = frames;
        }
        ++frames;
        if (frames - last > longest) longest = frames - last;
    }
    printf("frames=%u changes=%u mean_ms=%.1f longest_ms=%.1f\n",
           frames, updates, updates ? frames * 1000.0 / (30 * updates) : 0,
           longest * 1000.0 / 30);
    // Independent of transport speed, require progress throughout the
    // scene, not just a transition into and out of a frozen screen.
    return !bytes && !ferror(stdin) && updates >= 12 && longest * 5 < frames
        ? EXIT_SUCCESS : EXIT_FAILURE;
}
