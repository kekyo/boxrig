/* boxrig - Under MIT. */
#ifndef BOXRIG_WROVER_LCD_H
#define BOXRIG_WROVER_LCD_H

#include <boxrig/terminal.h>
#include <clib/ucg.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Draw a compact terminal in 8 by 13 pixel cells.
 * @param lcd Initialized Ucglib device in landscape orientation.
 * @param terminal Borrowed 40-column, 18-row terminal.
 * @return Number of cells rendered.
 */
size_t wrover_lcd_draw(ucg_t *lcd, boxrig_terminal *terminal);

#ifdef __cplusplus
}
#endif
#endif
