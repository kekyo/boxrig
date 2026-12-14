/* boxrig - Under MIT. The UART and TCP displays have no clipboard or desktop host. */
#pragma once
#include <boxrig.h>
#include <cstring>

static constexpr size_t receive_size = 4096;

// Coalesce updates when another full read is ready, but keep the display
// moving during long transfers. Replies never wait for this interval.
struct DisplayTiming {
    uint64_t (*now)();
    uint64_t last;

    bool due(size_t waiting) const {
        return waiting < receive_size || now() - last >= 65;
    }

    boxrig_status draw(Boxrig &vt) {
        size_t updated;
        const auto status = vt.draw(&updated);
        if (status == BOXRIG_STATUS_OK && updated) last = now();
        return status;
    }
};

static boxrig_status advance_time(Boxrig &vt, DisplayTiming &timing)
{
    auto *terminal = vt.terminal();
    const bool held = boxrig_terminal_synchronized_output(terminal);
    const auto status = boxrig_terminal_update_monotonic_time(terminal, timing.now());
    if (status != BOXRIG_STATUS_OK || !held || boxrig_terminal_synchronized_output(terminal))
        return status;
    return timing.draw(vt);
}

static boxrig_status drain_output(boxrig_terminal *terminal, Print &wire, boxrig_status status)
{
    // Retry a blocked feed only if we freed space in a core queue.
    boxrig_host_item item;
    while (boxrig_terminal_host_item_peek(terminal, &item)) {
        const auto id = item.request_id;
        boxrig_terminal_host_item_consume(terminal);
        status = BOXRIG_STATUS_OK;
        if (id) {
            status = boxrig_terminal_complete_host_request(terminal, id,
                BOXRIG_HOST_REQUEST_UNAVAILABLE, nullptr, 0);
            if (status != BOXRIG_STATUS_OK) return status;
        }
    }
    const uint8_t *reply;
    while (const auto n = boxrig_terminal_output_peek(terminal, &reply)) {
        const auto written = wire.write(reply, n);
        if (!written) return BOXRIG_STATUS_WOULD_BLOCK;
        boxrig_terminal_output_consume(terminal, written);
        status = BOXRIG_STATUS_OK;
    }
    return status;
}

static boxrig_status feed_terminal(Boxrig &vt, Print &wire, DisplayTiming &timing,
                                   const uint8_t *bytes, size_t length, size_t waiting)
{
    auto *terminal = vt.terminal();
    // A read may span adjacent synchronized updates. Split at possible mode
    // changes without removing any bytes. Only the core can confirm a change.
    bool held = boxrig_terminal_synchronized_output(terminal);
    while (length) {
        size_t used;
        const auto *cut = static_cast<const uint8_t *>(
            std::memchr(bytes, held ? 'l' : 'h', length));
        const size_t part = cut ? size_t(cut - bytes) + 1 : length;
        auto status = boxrig_terminal_feed(terminal, bytes, part, &used);
        bytes += used;
        length -= used;
        if (status != BOXRIG_STATUS_OK && status != BOXRIG_STATUS_WOULD_BLOCK) return status;
        status = drain_output(terminal, wire, status);
        if (status != BOXRIG_STATUS_OK) return status;
        const bool next = boxrig_terminal_synchronized_output(terminal);
        if (held && !next) {
            // A completed batch is the only opportunity to present this
            // frame before the next synchronized update hides it.
            status = timing.draw(vt);
            if (status != BOXRIG_STATUS_OK || !length) return status;
        }
        held = next;
    }
    return !held && timing.due(waiting) ? timing.draw(vt) : BOXRIG_STATUS_OK;
}
