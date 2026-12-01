/* boxrig - Under MIT. */
#ifndef BOXRIG_UI_GRID_PREVIEW_H
#define BOXRIG_UI_GRID_PREVIEW_H

#include <stdbool.h>

typedef struct boxrig_ui_grid_copy {
    int source_y, target_y, width, height;
} boxrig_ui_grid_copy;

/* Last complete cell boundary inside the two padded edges. */
static inline int boxrig_ui_complete_edge(int extent, int padding, int cell)
{
    if (padding >= extent || extent - padding <= padding || cell <= 0) return 0;
    return padding + (extent - padding - padding) / cell * cell;
}

/* Copy retained pixels at native scale. The area outside this rectangle
 * shows the terminal background until the resized PTY frame is ready. */
static inline boxrig_ui_grid_copy boxrig_ui_grid_preview(int old_width, int old_height,
    int width, int height, int cell_width, int cell_height, int padding, bool bottom)
{
    boxrig_ui_grid_copy copy = {0, 0, old_width, old_height};
    if (width < old_width) copy.width = boxrig_ui_complete_edge(width, padding, cell_width);
    if (bottom && height != old_height) {
        int overlap = height < old_height ? height : old_height;
        if (padding >= overlap || overlap - padding <= padding) {
            copy.height = 0;
        } else {
            copy.height = overlap - padding - padding;
            copy.source_y = old_height - overlap + padding;
            copy.target_y = height - overlap + padding;
        }
    } else if (height < old_height) {
        copy.height = boxrig_ui_complete_edge(height, padding, cell_height);
    }
    return copy;
}

#endif
