/* boxrig - Under MIT. The graphics archive builds the sketch and library
 * with the same compositor. Set scrollback and selection in vt_options.h. */
#pragma once
#if defined(BOXRIG_LGFX_KITTY_GRAPHICS) && !BOXRIG_LGFX_KITTY_GRAPHICS
#error "Use the boxrig-vt archive to omit the Kitty graphics dependencies."
#endif
#define BOXRIG_LGFX_KITTY_GRAPHICS 1
#include "vt_options.h"
