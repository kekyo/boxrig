/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "root_backing_policy.h"

#include <limits.h>
#include <stdint.h>

static uint64_t physical_extent(unsigned int logical, unsigned int scale)
{
    return ((uint64_t)logical * scale + 119) / 120;
}

unsigned int boxrig_term_wayland_snap_dimension(unsigned int requested, unsigned int reserved,
    unsigned int cell, unsigned int scale)
{
    if (cell == 0 || scale == 0) return requested;
    uint64_t pixels = physical_extent(requested, scale);
    uint64_t bar = physical_extent(reserved, scale);
    /* Fractional scaling can skip a physical pixel. Try whole cells in
     * descending order until a logical extent maps back to the exact grid. */
    uint64_t count = pixels > bar ? (pixels - bar) / cell : 0;
    while (count > 0) {
        uint64_t target = bar + count * cell;
        uint64_t logical = target * 120 / scale;
        if (logical > requested) logical = requested;
        uint64_t actual = physical_extent((unsigned int)logical, scale);
        if (actual == target) return (unsigned int)logical;
        count = (actual - bar) / cell;
    }
    /* Below the first whole-cell boundary, stop the drag at that boundary.
     * Start at one cell and skip extents the output scale cannot represent. */
    uint64_t limit = physical_extent(INT_MAX, scale);
    uint64_t target = bar + cell;
    while (target <= limit) {
        uint64_t logical = (target - 1) * 120 / scale + 1;
        uint64_t actual = physical_extent((unsigned int)logical, scale);
        if (actual == target) return (unsigned int)logical;
        target = bar + (actual - bar + cell - 1) / cell * cell;
    }
    return requested;
}

boxrig_term_wayland_root_candidate_status
boxrig_term_wayland_root_choose_candidate(
    const boxrig_term_wayland_root_slot *slots,
    size_t slot_count,
    size_t current_index,
    size_t maximum_bytes,
    size_t candidate_bytes,
    boxrig_term_wayland_root_candidate *candidate_out)
{
    size_t candidate_index = slot_count;
    size_t retained_bytes = 0;
    size_t index;

    if (slots == NULL ||
        slot_count != BOXRIG_TERM_WAYLAND_ROOT_BUFFER_COUNT ||
        current_index > slot_count || maximum_bytes == 0 ||
        maximum_bytes > BOXRIG_TERM_WAYLAND_ROOT_BYTES_MAXIMUM ||
        candidate_bytes == 0 || candidate_out == NULL) {
        return BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_INVALID;
    }
    for (index = 0; index < slot_count; index++) {
        if (slots[index].allocated) {
            if (retained_bytes > SIZE_MAX - slots[index].bytes) {
                return BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_INVALID;
            }
            retained_bytes += slots[index].bytes;
        } else if (slots[index].bytes != 0 || slots[index].released) {
            return BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_INVALID;
        }
        if (index != current_index &&
            (!slots[index].allocated || slots[index].released) &&
            candidate_index == slot_count) {
            candidate_index = index;
        }
    }
    if (candidate_index == slot_count) {
        return BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_BUSY;
    }
    if (slots[candidate_index].allocated) {
        retained_bytes -= slots[candidate_index].bytes;
    }
    if (candidate_bytes > maximum_bytes ||
        retained_bytes > maximum_bytes - candidate_bytes) {
        return BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_LIMIT;
    }
    candidate_out->index = candidate_index;
    candidate_out->recycle_released = slots[candidate_index].allocated;
    return BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_OK;
}

boxrig_term_wayland_root_update_action
boxrig_term_wayland_root_candidate_action(
    boxrig_term_wayland_root_candidate_status status)
{
    switch (status) {
    case BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_OK:
        return BOXRIG_TERM_WAYLAND_ROOT_UPDATE_APPLY;
    case BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_BUSY:
        return BOXRIG_TERM_WAYLAND_ROOT_UPDATE_RETRY;
    case BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_LIMIT:
        return BOXRIG_TERM_WAYLAND_ROOT_UPDATE_REJECT;
    case BOXRIG_TERM_WAYLAND_ROOT_CANDIDATE_INVALID:
    default:
        return BOXRIG_TERM_WAYLAND_ROOT_UPDATE_FAIL;
    }
}

uint32_t boxrig_term_wayland_root_clear_pixel(bool argb)
{
    return argb ? UINT32_C(0) : UINT32_C(0xff202430);
}
