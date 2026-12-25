/* boxrig - Under MIT. */
#ifndef BOXRIG_COREGRAPHICS_H
#define BOXRIG_COREGRAPHICS_H

#include <boxrig/ui.h>
#include <boxrig/ui/renderer_lifecycle.h>
#include <CoreGraphics/CoreGraphics.h>

#ifdef __cplusplus
extern "C" {
#endif

/** Retained bitmap renderer for a single UI view. Use on the view's owner thread. */
typedef struct boxrig_coregraphics_renderer boxrig_coregraphics_renderer;

/**
 * Creates a Core Text renderer with system font fallback.
 * @param points Monospaced font size in points, in (0, 256].
 * @param scale Backing pixels per point, in (0, 8].
 * @param renderer_out Receives the owned renderer, or NULL on failure.
 * @param metrics_out Receives integral cell geometry in backing pixels.
 * @return OK, INVALID_ARGUMENT, OUT_OF_MEMORY or UNAVAILABLE.
 */
boxrig_renderer_status boxrig_coregraphics_create(double points, double scale,
    boxrig_coregraphics_renderer **renderer_out, boxrig_font_effective_metrics *metrics_out);

/**
 * Renders the terminal grid into a retained, opaque sRGB bitmap.
 * @param renderer Renderer belonging to this view.
 * @param view Borrowed UI view. Its layout authority must commit matching metrics.
 * @param composition Optional borrowed transient input state.
 * @param force Redraw all rows, including unchanged rows.
 * @return OK on acceptance or a renderer failure. Synchronized output holds the previous frame.
 * @remarks Synchronizes the model. Use the same view until the renderer is destroyed.
 */
boxrig_renderer_status boxrig_coregraphics_render(boxrig_coregraphics_renderer *renderer,
    boxrig_ui_view *view, boxrig_composition *composition, bool force);

/**
 * Takes an immutable image of the last accepted frame.
 * @param renderer Live renderer.
 * @return A retained snapshot to release with CGImageRelease, or NULL if unavailable.
 */
CGImageRef boxrig_coregraphics_copy_image(const boxrig_coregraphics_renderer *renderer);

/**
 * Reports the last frame's raster work.
 * @param renderer Live renderer.
 * @return Number of rows repainted, or zero for NULL.
 */
size_t boxrig_coregraphics_redrawn_rows(const boxrig_coregraphics_renderer *renderer);

/**
 * Copies cumulative frame statistics. One draw is a rasterized row.
 * Upload bytes count the premultiplied Kitty image pixels built by the renderer.
 * @param renderer Live renderer.
 * @param counters_out Receives transaction, drawing and cache counters.
 * @return OK, or INVALID_ARGUMENT for a NULL argument.
 */
boxrig_renderer_status boxrig_coregraphics_get_counters(const boxrig_coregraphics_renderer *renderer,
    boxrig_renderer_counters *counters_out);

/**
 * Closes the layout provider and releases the backing store and fonts.
 * @param renderer Owned renderer, consumed by the call. NULL is allowed.
 */
void boxrig_coregraphics_destroy(boxrig_coregraphics_renderer *renderer);

#ifdef __cplusplus
}
#endif
#endif
