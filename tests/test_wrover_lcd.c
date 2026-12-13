/* boxrig - Under MIT. Render into a memory-backed Ucglib device on Linux. */
#include "lcd.h"
#include <assert.h>
#include <stdio.h>
#include <string.h>

static ucg_color_t screen[240][320];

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

    FILE *file = fopen(argv[1], "wb");
    assert(file);
    fprintf(file, "P6\n320 240\n255\n");
    assert(fwrite(screen, 1, sizeof(screen), file) == sizeof(screen));
    assert(fclose(file) == 0);
    boxrig_terminal_destroy(terminal);
    puts("PASS ESP-WROVER-KIT colored glyphs, ASCII fallback and solid erase");
}
