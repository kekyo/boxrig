/* boxrig - Under MIT. A serial display has no clipboard or desktop host. */
#pragma once
#include <boxrig.h>
#include "link.h"

static boxrig_status feed_packet(Boxrig &vt, const uint8_t *bytes, size_t length, bool *presented = nullptr)
{
    auto *terminal = vt.terminal();
    while (length) {
        // Only the core decides whether a candidate DECSET/DECRST actually
        // changes synchronization. Keep adjacent batches separate, even when
        // a control sequence starts in a previous packet.
        const bool held = boxrig_terminal_synchronized_output(terminal);
        const auto *end = static_cast<const uint8_t *>(memchr(bytes, held ? 'l' : 'h', length));
        const size_t count = end ? static_cast<size_t>(end - bytes) + 1 : length;
        size_t used;
        auto status = boxrig_terminal_feed(terminal, bytes, count, &used);
        if (status != BOXRIG_STATUS_OK) return status;
        bytes += used;
        length -= used;
        boxrig_host_item item;
        while (boxrig_terminal_host_item_peek(terminal, &item)) {
            const auto id = item.request_id;
            boxrig_terminal_host_item_consume(terminal);
            if (id) {
                status = boxrig_terminal_complete_host_request(terminal, id,
                    BOXRIG_HOST_REQUEST_UNAVAILABLE, nullptr, 0);
                if (status != BOXRIG_STATUS_OK) return status;
            }
        }
        if ((!length || held) && !boxrig_terminal_synchronized_output(terminal)) {
            size_t changed;
            status = vt.draw(&changed);
            if (presented && changed) *presented = true;
            if (status != BOXRIG_STATUS_OK) return status;
        }
    }
    return BOXRIG_STATUS_OK;
}
