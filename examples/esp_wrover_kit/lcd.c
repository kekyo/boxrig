/* boxrig - Under MIT. */
#include "lcd.h"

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
    size_t rows, columns;
    boxrig_terminal_size(terminal, &rows, &columns);
    for (size_t row = 0; row < rows; row++) {
        for (size_t column = 0; column < columns; column++) {
            boxrig_cell_view cell;
            boxrig_terminal_get_cell(terminal, row, column, &cell);
            const uint8_t *fg = palette[cell.foreground.index];
            const uint8_t *bg = palette[cell.background.index];
            ucg_SetColor(lcd, 0, fg[0], fg[1], fg[2]);
            ucg_SetColor(lcd, 1, bg[0], bg[1], bg[2]);
            ucg_DrawGlyph(lcd, column * 8, row * 13 + ucg_GetFontAscent(lcd), 0, cell.text[0]);
        }
    }
    return rows * columns;
}
