/* boxrig - Under MIT. Use libpng's supplied portable configuration. */
#include "scripts/pnglibconf.h.prebuilt"
/* Match the integer-only color processing used by the host build. */
#undef PNG_FLOATING_ARITHMETIC_SUPPORTED
#undef PNG_FLOATING_POINT_SUPPORTED
