/* boxrig - Under MIT. */
#ifndef BOXRIG_WROVER_LCD_H
#define BOXRIG_WROVER_LCD_H

#include <boxrig/terminal.h>
#include <clib/ucg.h>

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Consume pending damage and draw compact cells with a steady block cursor.
 * @param lcd Initialized Ucglib device in landscape orientation.
 * @param terminal Borrowed 40-column, 18-row terminal.
 * @return Number of cells rendered.
 * @remarks Call boxrig_terminal_invalidate() to request a full repaint.
 */
size_t wrover_lcd_draw(ucg_t *lcd, boxrig_terminal *terminal);

#ifdef __cplusplus
}
#endif
#endif
