/* boxrig - Under MIT. Optional UI features for the Unicode VT renderer. */
#pragma once

// Define these for the entire build, including the library. In Arduino IDE,
// edit this installed header, not just the sketch, so Boxrig has one layout.
#ifndef BOXRIG_LGFX_SCROLLBACK
/** Include local history navigation and the optional scrollbar. */
#define BOXRIG_LGFX_SCROLLBACK 0
#endif
#ifndef BOXRIG_LGFX_SELECTION
/** Include local linear and rectangular selection, highlighting and UTF-8 copy. */
#define BOXRIG_LGFX_SELECTION 0
#endif
#ifndef BOXRIG_LGFX_KITTY_GRAPHICS
/** Include the image compositor. The core must also support Kitty graphics. */
#define BOXRIG_LGFX_KITTY_GRAPHICS 0
#endif
