/* boxrig - Under MIT. */
#ifndef BOXRIG_COREGRAPHICS_LINE_H
#define BOXRIG_COREGRAPHICS_LINE_H
#include <boxrig/coregraphics.h>
#include <CoreText/CoreText.h>
#include "ui/view_private.h"

typedef struct mac_fonts {
    CTFontRef faces[4];
    boxrig_font_effective_metrics metrics;
} mac_fonts;

typedef struct mac_cell {
    boxrig_cell_view cell;
    CFIndex start;
    size_t visual;
    boxrig_ui_cell_paint paint;
    uint32_t state;
} mac_cell;

typedef struct mac_line {
    CTLineRef line;
    mac_cell *cells;
    size_t count;
    boxrig_text_layout *layout;
} mac_line;

void mac_line_release(mac_line *line);
bool mac_shape_line(const mac_fonts *fonts, const boxrig_terminal *terminal,
    boxrig_text_screen screen, size_t fragment, size_t columns, mac_line *line);
void mac_draw_text(const mac_line *line, CGContextRef context, CGRect row,
    const boxrig_font_effective_metrics *metrics, boxrig_ui_view *view);

#endif
