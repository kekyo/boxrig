/* boxrig - Under MIT. A serial display has no clipboard or desktop host. */
#pragma once
#include <boxrig.h>
#include <cstring>

static constexpr size_t receive_size = 4096;

// Coalesce updates when another full read is ready, but keep the display
// moving during long transfers. Replies never wait for this interval.
static bool paint_due(size_t waiting, uint64_t now, uint64_t &last)
{
    if (waiting >= receive_size && now - last < 65) return false;
    last = now;
    return true;
}

static boxrig_status advance_time(Boxrig &vt, uint64_t now)
{
    auto *terminal = vt.terminal();
    const bool held = boxrig_terminal_synchronized_output(terminal);
    const auto status = boxrig_terminal_update_monotonic_time(terminal, now);
    if (status != BOXRIG_STATUS_OK || !held || boxrig_terminal_synchronized_output(terminal))
        return status;
    return vt.draw();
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

static boxrig_status feed_terminal(Boxrig &vt, Print &wire, const uint8_t *bytes, size_t length,
                                   bool paint = true)
{
    auto *terminal = vt.terminal();
    // A read may span adjacent synchronized updates. Split at possible mode
    // changes without removing any bytes. Only the core can confirm a change.
    bool held = boxrig_terminal_synchronized_output(terminal);
    while (length) {
        size_t used;
        const auto *cut = paint ? static_cast<const uint8_t *>(
            std::memchr(bytes, held ? 'l' : 'h', length)) : nullptr;
        const size_t part = cut ? size_t(cut - bytes) + 1 : length;
        auto status = boxrig_terminal_feed(terminal, bytes, part, &used);
        bytes += used;
        length -= used;
        if (status != BOXRIG_STATUS_OK && status != BOXRIG_STATUS_WOULD_BLOCK) return status;
        status = drain_output(terminal, wire, status);
        if (status != BOXRIG_STATUS_OK) return status;
        const bool next = boxrig_terminal_synchronized_output(terminal);
        if (paint && held && !next && length) {
            status = vt.draw();
            if (status != BOXRIG_STATUS_OK) return status;
        }
        held = next;
    }
    return paint ? vt.draw() : BOXRIG_STATUS_OK;
}
