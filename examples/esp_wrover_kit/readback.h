/* boxrig - Under MIT. */
#pragma once
#include <LovyanGFX.hpp>

// Read the complete panel, including the six unused lines, outside the timed section.
static uint32_t readback(lgfx::LGFXBase &display)
{
    display.setSwapBytes(true);
    uint16_t pixels[320];
    uint32_t hash = 2166136261u;
    for (unsigned y = 0; y < 240; y++) {
        display.readRect(0, y, 320, 1, pixels);
        for (unsigned x = 0; x < 320; x++)
            hash = (hash ^ pixels[x]) * 16777619u;
    }
    return hash;
}
