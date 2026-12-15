/* boxrig - Under MIT. The UART and TCP displays have no clipboard or desktop host. */
#pragma once
#include <boxrig.h>

static constexpr size_t receive_size = 4096;

static inline BoxrigConfig terminal_config()
{
    BoxrigConfig config;
#if BOXRIG_LGFX_KITTY_GRAPHICS
    // WROVER demo budgets. Leave animation and remote files disabled.
    config.limits.graphicsStorageBytes = 1024 * 1024;
    config.limits.graphicsDecodeBytes = 1024 * 1024;
    config.limits.graphicsImages = 8;
    config.limits.graphicsPlacements = 16;
#endif
    return config;
}

// Coalesce updates when another full read is ready, but keep the display
// moving during long transfers. Replies never wait for this interval.
struct DisplayTiming {
    uint64_t (*now)();
    uint64_t last;

    bool due(size_t waiting) const {
        return waiting < receive_size || now() - last >= 65;
    }

    boxrig_status draw(Boxrig &vt) {
        if (!last) {
            const auto status = vt.advanceTime(now());
            if (status != BOXRIG_STATUS_OK) return status;
        }
        size_t updated;
        const auto status = vt.draw(&updated);
        if (status == BOXRIG_STATUS_OK && updated) last = now();
        return status;
    }
};

static inline boxrig_status advance_time(Boxrig &vt, DisplayTiming &timing)
{
    bool redraw;
    const auto status = vt.advanceTime(timing.now(), &redraw);
    if (status != BOXRIG_STATUS_OK || !redraw) return status;
    return timing.draw(vt);
}

template<typename Output>
static boxrig_status feed_terminal(Boxrig &vt, Output &wire, DisplayTiming &timing,
                                   const uint8_t *bytes, size_t length, size_t waiting)
{
    auto *terminal = vt.terminal();
    // The core can release several adjacent updates within a single read.
    while (length) {
        size_t used;
        bool ended;
        auto status = boxrig_terminal_feed_until_update(terminal, bytes, length, &used, &ended);
        bytes += used;
        length -= used;
        if (status != BOXRIG_STATUS_OK && status != BOXRIG_STATUS_WOULD_BLOCK) return status;
        // Retry a blocked feed only if we freed space in a core queue.
        bool progress;
        const auto drained = vt.drainOutput(wire, &progress);
        if (drained != BOXRIG_STATUS_OK) return drained;
        if (progress) status = BOXRIG_STATUS_OK;
        if (status != BOXRIG_STATUS_OK) return status;
        if (ended) {
            // A completed batch is the only opportunity to present this
            // frame before the next synchronized update hides it.
            status = timing.draw(vt);
            if (status != BOXRIG_STATUS_OK || !length) return status;
        }
    }
    return !boxrig_terminal_synchronized_output(terminal) && timing.due(waiting)
        ? timing.draw(vt) : BOXRIG_STATUS_OK;
}
