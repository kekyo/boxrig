/* boxrig - Under MIT. Compare the SPI rectangles with the original Ucglib demo. */
#include "lcd.h"
#include "demo.h"
#include <assert.h>
#include <inttypes.h>
#include <stdio.h>
#include <string.h>

static wrover_lcd_rows rows;
static uint16_t screen[240][320];
static unsigned rectangles;
static bool differences;
static const uint16_t *in_flight;

static uint16_t *write_rect(unsigned x, unsigned y, unsigned width, uint16_t *pixels)
{
    assert(x % 8 == 0 && width && width % 8 == 0 && x + width <= 320);
    assert(y % 13 == 0 && y + 13 <= 234);
    if (differences) {
        /* The last buffer is still owned by DMA when the next rectangle arrives. */
        assert(pixels != in_flight);
        in_flight = pixels;
    }
    for (unsigned i = 0; i < 13; i++)
        memcpy(&screen[y + i][x], pixels + i * width, width * sizeof(*pixels));
    rectangles++;
    static uint16_t alternate[320 * 13];
    return differences && pixels == rows.pixels ? alternate : rows.pixels;
}

static void show(void *context, const char *event, const char *text, unsigned hold_ms)
{
    (void)hold_ms;
    boxrig_terminal *terminal = context;
    size_t used;
    assert(boxrig_terminal_feed(terminal, (const uint8_t *)text, strlen(text), &used) == BOXRIG_STATUS_OK);
    assert(used == strlen(text));
    rectangles = 0;
    in_flight = NULL;
    size_t cells = wrover_lcd_draw_rows(&rows, terminal, write_rect);
    if (!strcmp(event, "palette") || (!differences && !strcmp(event, "scroll")))
        assert(rectangles == 18 && cells == 720);
    if (differences && !strcmp(event, "scroll")) {
        assert(cells < 720);
        if (strstr(text, "24 / 24")) assert(cells == 92 && rectangles == 36);
    }
    if (!strcmp(event, "right-edge")) assert(rectangles == 1 && cells == 1);
    if (!strcmp(event, "character")) assert(rectangles == 1 && cells == 2);
    assert(!wrover_lcd_draw_rows(&rows, terminal, write_rect));
    /* Use the original host image as the reference for the panel readback. */
    uint32_t hash = 2166136261u;
    for (unsigned y = 0; y < 240; y++) {
        uint8_t rgb[320][3];
        assert(fread(rgb, 1, sizeof(rgb), stdin) == sizeof(rgb));
        for (unsigned x = 0; x < 320; x++) {
            uint16_t expected = (rgb[x][0] / 8) * 2048 + (rgb[x][1] / 4) * 32 + rgb[x][2] / 8;
            assert(screen[y][x] == expected);
            hash = (hash ^ expected) * 16777619u;
        }
    }
    printf("readback=%08" PRIx32 "\n", hash);
}

int main(int argc, char **argv)
{
    differences = argc == 2 && !strcmp(argv[1], "diff");
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.columns = 40;
    config.rows = 18;
    config.scrollback_capacity = 0;
    boxrig_terminal *terminal;
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    wrover_lcd_cache cache;
    wrover_lcd_init_rows(&rows, differences ? &cache : NULL);
    wrover_demo(terminal, show);
    assert(getchar() == EOF && !ferror(stdin));
    boxrig_terminal_destroy(terminal);
    assert(fflush(stdout) == 0);
}
