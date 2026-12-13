/* boxrig - Under MIT. */
#ifndef BOXRIG_WROVER_DEMO_H
#define BOXRIG_WROVER_DEMO_H

#ifdef __cplusplus
extern "C" {
#endif

/**
 * Present one update from the LCD demonstration.
 * @param context Caller-owned display state.
 * @param event Measurement label for this update.
 * @param text Terminal input, valid until the callback returns.
 * @param hold_ms Time to leave the result visible after drawing, in milliseconds.
 */
typedef void (*wrover_show_fn)(void *context, const char *event, const char *text, unsigned hold_ms);

/**
 * Play one cycle of the display demonstration.
 * @param context State passed to each callback.
 * @param show Synchronous frame handler.
 */
void wrover_demo(void *context, wrover_show_fn show);

#ifdef __cplusplus
}
#endif
#endif
