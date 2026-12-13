/* boxrig - Under MIT. Render into a memory-backed Ucglib device on Linux. */
#include "lcd.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static ucg_color_t screen[240][320];
static bool written[240][320];

static ucg_int_t display(ucg_t *ucg, ucg_int_t message, void *data)
{
    switch (message) {
    case UCG_MSG_GET_DIMENSION:
        *(ucg_wh_t *)data = (ucg_wh_t){240, 320};
        return 1;
    case UCG_MSG_DRAW_L90FX:
        return ucg_handle_l90fx(ucg, display);
    case UCG_MSG_DRAW_PIXEL: {
        /* View the portrait panel in landscape, as mounted on the board. */
        int x = ucg->arg.pixel.pos.y;
        int y = 239 - ucg->arg.pixel.pos.x;
        assert(x >= 0 && x < 320 && y >= 0 && y < 240);
        screen[y][x] = ucg->arg.pixel.rgb;
        written[y][x] = true;
        return 1;
    }
    default:
        return ucg_dev_default_cb(ucg, message, data);
    }
}

static void feed(boxrig_terminal *terminal, const char *text)
{
    size_t used;
    assert(boxrig_terminal_feed(terminal, (const uint8_t *)text, strlen(text), &used) == BOXRIG_STATUS_OK);
    assert(used == strlen(text));
}

static size_t update(ucg_t *lcd, boxrig_terminal *terminal, const char *text)
{
    feed(terminal, text);
    size_t count = wrover_lcd_draw(lcd, terminal);
    static ucg_color_t partial[240][320];
    memcpy(partial, screen, sizeof(screen));

    /* Force a fresh raster from the same terminal, including every blank cell. */
    memset(screen, 0xfe, 18 * 13 * sizeof(screen[0]));
    boxrig_terminal_invalidate(terminal);
    assert(wrover_lcd_draw(lcd, terminal) == 720);
    assert(!memcmp(screen, partial, sizeof(screen)));
    return count;
}

int main(int argc, char **argv)
{
    assert(argc == 2);
    ucg_t lcd = {0};
    assert(ucg_Init(&lcd, display, NULL, NULL));
    ucg_SetRotate90(&lcd);
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.columns = 40;
    config.rows = 18;
    config.scrollback_capacity = 0;
    boxrig_terminal *terminal;
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);

    feed(terminal, "\033[?25l\033[91;44mW\033[0m\r\nA日B");
    wrover_lcd_draw(&lcd, terminal);
    const uint8_t red[] = {241, 76, 76}, blue[] = {36, 114, 200};
    size_t ink = 0;
    for (int y = 0; y < 13; y++) {
        for (int x = 0; x < 8; x++) {
            if (!memcmp(screen[y][x].color, red, 3)) ink++;
            else assert(!memcmp(screen[y][x].color, blue, 3));
        }
    }
    assert(ink > 0 && ink < 104);
    ucg_SetColor(&lcd, 0, 229, 229, 229);
    ucg_SetColor(&lcd, 1, 0, 0, 0);
    assert(ucg_DrawString(&lcd, 0, 26 + 11, 0, "A?B") == 24);
    assert(!memcmp(screen[13], screen[26], 13 * sizeof(screen[0])));

    feed(terminal, "\033[H\033[44m\033[2K");
    wrover_lcd_draw(&lcd, terminal);
    for (int y = 0; y < 13; y++)
        for (int x = 0; x < 320; x++)
            assert(!memcmp(screen[y][x].color, blue, 3));

    feed(terminal, "\033[0m\033[2J\033[3;5H\033[?25h");
    assert(wrover_lcd_draw(&lcd, terminal) == 720);
    assert(wrover_lcd_draw(&lcd, terminal) == 0);
    memset(written, 0, sizeof(written));
    feed(terminal, "X");
    assert(wrover_lcd_draw(&lcd, terminal) == 2);
    for (int y = 0; y < 240; y++)
        for (int x = 0; x < 320; x++)
            assert(written[y][x] == (y / 13 == 2 && (x / 8 == 4 || x / 8 == 5)));

    const uint8_t white[] = {229, 229, 229}, black[] = {0, 0, 0};
    assert(!memcmp(screen[26][40].color, white, 3));
    update(&lcd, terminal, "\033[D");
    assert(!memcmp(screen[26][40].color, black, 3));
    assert(!memcmp(screen[26][32].color, white, 3));
    update(&lcd, terminal, "\033[?25l");
    assert(!memcmp(screen[26][32].color, black, 3));
    update(&lcd, terminal, "\033[?25h");
    assert(!memcmp(screen[26][32].color, white, 3));
    update(&lcd, terminal, "\033[1;1H\033[36m[log] Wrapping a colored message at column forty.");
    update(&lcd, terminal, "\033[0m\033[3;1HProgress   0%");
    update(&lcd, terminal, "\033[3;10H100%");
    assert(update(&lcd, terminal, "\r\033[K") == 40);
    update(&lcd, terminal, "\033[18;1H\033[92m[OK] last row");
    assert(update(&lcd, terminal, "\r\n\033[0m> ") == 720);

    FILE *file = fopen(argv[1], "wb");
    assert(file);
    fprintf(file, "P6\n320 240\n255\n");
    assert(fwrite(screen, 1, sizeof(screen), file) == sizeof(screen));
    assert(fclose(file) == 0);
    update(&lcd, terminal, "\033[2J");
    boxrig_terminal_destroy(terminal);
    puts("PASS ESP-WROVER-KIT colors, ASCII fallback, damage, block cursor, erase, wrap and scroll");
}
