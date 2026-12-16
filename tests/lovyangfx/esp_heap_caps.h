/* Simulate a shortage of the DMA-capable heap independently of ordinary RAM. */
#pragma once
#include <cassert>
#include <cstdlib>

static constexpr unsigned MALLOC_CAP_DMA = 1, MALLOC_CAP_INTERNAL = 2;
inline bool dmaAvailable = true;
inline void *heap_caps_malloc(size_t size, unsigned caps)
{
    assert(caps == (MALLOC_CAP_DMA | MALLOC_CAP_INTERNAL));
    return dmaAvailable ? malloc(size) : nullptr;
}
