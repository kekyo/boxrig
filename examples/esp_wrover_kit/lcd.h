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

/** Optional copy of the last screen sent to the LCD. */
typedef struct wrover_lcd_cache {
    uint16_t cells[18][40]; /**< ASCII and two color indices, after cursor inversion. */
} wrover_lcd_cache;

/** Working storage for the 40-column RGB565 renderer. */
typedef struct wrover_lcd_rows {
    uint8_t glyphs[95][13]; /**< One bit per pixel, indexed from ASCII space. */
    uint16_t colors[16]; /**< Foreground and background palette in native RGB565. */
    uint16_t pixels[320 * 13]; /**< One packed rectangle, reused after each write. */
    wrover_lcd_cache *cache; /**< Borrowed previous screen, or NULL for whole dirty ranges. */
} wrover_lcd_rows;

/**
 * Write a rectangle 13 pixels high.
 * @param x Left edge, in pixels.
 * @param y Top edge, in pixels.
 * @param width Number of pixels per scanline.
 * @param pixels Borrowed row-major RGB565 pixels, valid until the callback returns.
 */
typedef void (*wrover_write_rect_fn)(unsigned x, unsigned y, unsigned width, const uint16_t *pixels);

/**
 * Decode the Ucglib font and convert the palette before the first update.
 * @param rows Caller-owned storage, retained across frames.
 * @param cache Caller-owned storage to skip unchanged cells, or NULL to send all damage.
 * @remarks Reinitialize the cache and invalidate the terminal if the panel loses its contents.
 */
void wrover_lcd_init_rows(wrover_lcd_rows *rows, wrover_lcd_cache *cache);

/**
 * Rasterize pending damage on a 40 by 18 compact terminal.
 * @param rows Initialized rendering storage.
 * @param terminal Terminal whose dirty ranges are consumed.
 * @param write_rect Synchronous destination for each rectangle.
 * @return Number of cells sent to the destination.
 */
size_t wrover_lcd_draw_rows(wrover_lcd_rows *rows, boxrig_terminal *terminal, wrover_write_rect_fn write_rect);

#ifdef __cplusplus
}
#endif
#endif
