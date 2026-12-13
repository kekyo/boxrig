/* boxrig - Under MIT. */
#include "lcd.h"
#include <string.h>

#if !BOXRIG_FEATURE_COMPACT_CELLS
#error "The LCD sample requires compact ASCII cells and indexed colors."
#endif

static const uint8_t palette[16][3] = {
    {  0,   0,   0}, {205,  49,  49}, { 13, 188, 121}, {229, 229,  16},
    { 36, 114, 200}, {188,  63, 188}, { 17, 168, 205}, {229, 229, 229},
    {102, 102, 102}, {241,  76,  76}, { 35, 209, 139}, {245, 245,  67},
    { 59, 142, 234}, {214, 112, 214}, { 41, 184, 219}, {255, 255, 255}
};

size_t wrover_lcd_draw(ucg_t *lcd, boxrig_terminal *terminal)
{
    ucg_SetFontMode(lcd, UCG_FONT_MODE_SOLID);
    ucg_SetFont(lcd, ucg_font_8x13_mr);
    ucg_SetFontRefHeightAll(lcd);
    boxrig_cursor_view cursor;
    boxrig_terminal_get_cursor(terminal, &cursor);
    size_t count = 0;
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        for (size_t column = dirty.column; column < dirty.column + dirty.column_count; column++) {
            boxrig_cell_view cell;
            boxrig_terminal_get_cell(terminal, dirty.row, column, &cell);
            const uint8_t *fg = palette[cell.foreground.index];
            const uint8_t *bg = palette[cell.background.index];
            bool block = cursor.visible && cursor.row == dirty.row && cursor.column == column;
            ucg_SetColor(lcd, block ? 1 : 0, fg[0], fg[1], fg[2]);
            ucg_SetColor(lcd, block ? 0 : 1, bg[0], bg[1], bg[2]);
            ucg_DrawGlyph(lcd, column * 8, dirty.row * 13 + ucg_GetFontAscent(lcd), 0, cell.text[0]);
        }
        count += dirty.column_count;
    }
    return count;
}

/* The first member is the device pointer passed back by Ucglib. */
struct glyph_device {
    ucg_t lcd;
    uint8_t *mask;
};

static ucg_int_t draw_mask(ucg_t *lcd, ucg_int_t message, void *data)
{
    switch (message) {
    case UCG_MSG_GET_DIMENSION:
        *(ucg_wh_t *)data = (ucg_wh_t){8, 13};
        return 1;
    case UCG_MSG_DRAW_L90FX:
        return ucg_handle_l90fx(lcd, draw_mask);
    case UCG_MSG_DRAW_PIXEL: {
        const ucg_xy_t pos = lcd->arg.pixel.pos;
        ((struct glyph_device *)lcd)->mask[pos.y] |= 1u << pos.x;
        return 1;
    }
    default:
        return ucg_dev_default_cb(lcd, message, data);
    }
}

void wrover_lcd_init_rows(wrover_lcd_rows *rows)
{
    struct glyph_device device = {0};
    ucg_Init(&device.lcd, draw_mask, NULL, NULL);
    ucg_SetFontMode(&device.lcd, UCG_FONT_MODE_TRANSPARENT);
    ucg_SetFont(&device.lcd, ucg_font_8x13_mr);
    ucg_SetFontRefHeightAll(&device.lcd);
    memset(rows->glyphs, 0, sizeof(rows->glyphs));
    for (unsigned i = 0; i < 95; i++) {
        device.mask = rows->glyphs[i];
        ucg_DrawGlyph(&device.lcd, 0, ucg_GetFontAscent(&device.lcd), 0, ' ' + i);
    }
    for (unsigned i = 0; i < 16; i++) {
        const uint8_t *c = palette[i];
        rows->colors[i] = ((c[0] & 0xf8) << 8) | ((c[1] & 0xfc) << 3) | (c[2] >> 3);
    }
}

size_t wrover_lcd_draw_rows(wrover_lcd_rows *rows, boxrig_terminal *terminal, wrover_write_rect_fn write_rect)
{
    boxrig_cursor_view cursor;
    boxrig_terminal_get_cursor(terminal, &cursor);
    size_t count = 0;
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        unsigned width = dirty.column_count * 8;
        for (size_t i = 0; i < dirty.column_count; i++) {
            size_t column = dirty.column + i;
            boxrig_cell_view cell;
            boxrig_terminal_get_cell(terminal, dirty.row, column, &cell);
            bool block = cursor.visible && cursor.row == dirty.row && cursor.column == column;
            uint16_t fg = rows->colors[block ? cell.background.index : cell.foreground.index];
            uint16_t bg = rows->colors[block ? cell.foreground.index : cell.background.index];
            const uint8_t *glyph = rows->glyphs[cell.text[0] - ' '];
            for (unsigned y = 0; y < 13; y++) {
                uint16_t *dst = rows->pixels + y * width + i * 8;
                for (unsigned x = 0; x < 8; x++)
                    dst[x] = glyph[y] & (1u << x) ? fg : bg;
            }
        }
        write_rect(dirty.column * 8, dirty.row * 13, width, rows->pixels);
        count += dirty.column_count;
    }
    return count;
}
