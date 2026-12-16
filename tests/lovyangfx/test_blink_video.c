/* boxrig - Under MIT. Five seconds of 320x240 30 fps RGB24 after blink.sh. */
#include <stdio.h>
#include <stdint.h>

static uint8_t frame[240][320][3];

static int lit(int x, int y)
{
    unsigned total = 0;
    for (int dy = -1; dy <= 1; ++dy)
        for (int dx = -1; dx <= 1; ++dx)
            total += frame[y + dy][x + dx][1];
    return total > 9 * 60;
}

int main(void)
{
    int previous[3] = {0}, last[3] = {0}, changes[3] = {0};
    unsigned frames = 0, mismatched = 0;
    while (fread(frame, 1, sizeof(frame), stdin) == sizeof(frame)) {
        const int state[] = {lit(80, 116), lit(240, 116), lit(161, 116)};
        if (state[0] != state[2]) ++mismatched;
        if (lit(20, 116) || lit(140, 116) || lit(180, 116) || lit(300, 116) ||
            lit(80, 36) || lit(240, 194)) return 1;
        for (int i = 0; i < 3; ++i) {
            if (frames && previous[i] != state[i]) {
                const int gap = (int)frames - last[i];
                // At 30 fps the half-periods span 15 and 4.5 frames.
                if (changes[i] && (i == 1 ? gap < 2 || gap > 8 : gap < 12 || gap > 18)) {
                    fprintf(stderr, "Channel %d held for %d frames at %u\n", i, gap, frames);
                    return 1;
                }
                ++changes[i];
                last[i] = (int)frames;
            }
            previous[i] = state[i];
        }
        ++frames;
    }
    printf("frames=%u slow=%d rapid=%d cursor=%d phase_skew_frames=%u\n",
        frames, changes[0], changes[1], changes[2], mismatched);
    return ferror(stdin) || frames != 150 || changes[0] < 9 || changes[1] < 31 ||
        changes[2] < 9 || mismatched > 12;
}
