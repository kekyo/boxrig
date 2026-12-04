/* boxrig - Under MIT. */
#include "view_private.h"

#include <stdlib.h>

int boxrig_ui_snapshot_image_placements(const boxrig_terminal *terminal,
    boxrig_image_placement_view **placements_out, size_t *count_out,
    int (*compare)(const void *, const void *))
{
    boxrig_image_placement_view *placements = NULL;
    const boxrig_image_placement_view *placement;
    size_t cursor = 0, count = 0, capacity = 0;
    const size_t maximum = SIZE_MAX / sizeof(*placements);

    *placements_out = NULL;
    *count_out = 0;
    while ((placement = boxrig_terminal_next_image_placement(terminal, &cursor)) != NULL) {
        if (count == capacity) {
            if (count == maximum) goto failed;
            capacity = capacity == 0 ? 8 : capacity > maximum / 2 ? maximum : capacity * 2;
            boxrig_image_placement_view *grown = realloc(placements, capacity * sizeof(*placements));
            if (grown == NULL) goto failed;
            placements = grown;
        }
        placements[count++] = *placement;
    }
    if (count > 1) qsort(placements, count, sizeof(*placements), compare);
    *placements_out = placements;
    *count_out = count;
    return 0;

failed:
    free(placements);
    return -1;
}
