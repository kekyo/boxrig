/* boxrig - Under MIT. */
#include "terminal_internal.h"

#include <stdlib.h>
#include <string.h>
#ifdef BOXRIG_WROVER_PROFILE
#include "wrover_profile.h"
#endif

static boxrig_status feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out,
    boxrig_parser_boundary *boundary)
{
    boxrig_status status;

    if (terminal == NULL || consumed_out == NULL ||
        (bytes == NULL && length != 0)) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    *consumed_out = 0;
    if (length == 0) {
        return BOXRIG_STATUS_OK;
    }
#ifdef BOXRIG_WROVER_PROFILE
    const bool profile = sample_enabled;
    uint32_t start = profile ? sample_time() : 0;
#endif
#if BOXRIG_FEATURE_ENCODING_HOOKS
    if (terminal->encoding_hooks.convert)
        status = boxrig_encoding_feed(terminal, bytes, length, consumed_out, boundary);
    else
#endif
        status = boxrig_parser_feed_until(&terminal->parser, bytes, length, consumed_out, boundary);
#ifdef BOXRIG_WROVER_PROFILE
    uint32_t parsed = profile ? sample_time() : 0;
#endif
#if !BOXRIG_FEATURE_COMPACT_CELLS
    boxrig_screen_pack_pending_history(&terminal->screen);
#if BOXRIG_FEATURE_KITTY_GRAPHICS
    boxrig_kitty_graphics_refresh_placeholders(terminal);
#endif
    if (terminal->screen.text_sync_pending) boxrig_screen_text_sync_pending(&terminal->screen);
#endif
#ifdef BOXRIG_WROVER_PROFILE
    if (profile) {
        sample.feeds++;
        sample.parse += parsed - start;
        sample.sync += sample_time() - parsed;
    }
#endif
    return status;
}

boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal, const uint8_t *bytes, size_t length, size_t *consumed_out)
{
    return feed(terminal, bytes, length, consumed_out, NULL);
}

#if !BOXRIG_FEATURE_COMPACT_CELLS
boxrig_status boxrig_terminal_feed_until_update(
    boxrig_terminal *terminal, const uint8_t *bytes, size_t length,
    size_t *consumed_out, bool *ended_out)
{
    if (!terminal || !ended_out) return BOXRIG_STATUS_INVALID_ARGUMENT;
    boxrig_parser_boundary boundary = {&terminal->screen.synchronized_output, false};
    boxrig_status status = feed(terminal, bytes, length, consumed_out, &boundary);
    *ended_out = boundary.ended;
    return status;
}
#endif

boxrig_status boxrig_terminal_append_output(boxrig_terminal *terminal, const uint8_t *bytes, size_t length)
{
#if BOXRIG_FEATURE_ENCODING_HOOKS
    if (length && terminal->encoding_hooks.convert && terminal->encoding_hooks.mode == BOXRIG_ENCODING_STREAM)
        return boxrig_encoding_send(terminal, bytes, length, false, false, false);
#endif
    return boxrig_terminal_append_wire(terminal, bytes, length);
}

boxrig_status boxrig_terminal_append_wire(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length)
{
    boxrig_output_segment *segment;
    uint8_t *copy;

    if (length == 0) {
        return BOXRIG_STATUS_OK;
    }
    if (length > terminal->output_capacity) {
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    }
    if (length > terminal->output_capacity - terminal->output_usage) {
        return BOXRIG_STATUS_WOULD_BLOCK;
    }
    boxrig_output_segment *tail = terminal->output_tail;
    if (tail && tail->kind == BOXRIG_OUTPUT_SEGMENT_DATA) {
        if (length <= tail->spare) {
            memcpy(tail->bytes + tail->length, bytes, length);
            tail->length += length;
            tail->spare -= length;
        } else {
            /* Grow geometrically within the remaining queue budget. Keep
             * the old segment alive until both input ranges are copied. */
            const size_t retained = tail->length - tail->offset;
            const size_t room = terminal->output_capacity - terminal->output_usage - length;
            size_t spare = retained < room ? retained : room;
            copy = malloc(retained + length + spare);
            if (!copy && spare) {
                spare = 0;
                copy = malloc(retained + length);
            }
            if (!copy) return BOXRIG_STATUS_OUT_OF_MEMORY;
            memcpy(copy, tail->bytes + tail->offset, retained);
            memcpy(copy + retained, bytes, length);
            free(tail->bytes);
            tail->bytes = copy;
            tail->offset = 0;
            tail->length = retained + length;
            tail->spare = spare;
        }
        terminal->output_usage += length;
        return BOXRIG_STATUS_OK;
    }
    segment = calloc(1, sizeof(*segment));
    copy = malloc(length);
    if (segment == NULL || copy == NULL) {
        free(copy);
        free(segment);
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    memcpy(copy, bytes, length);
    segment->kind = BOXRIG_OUTPUT_SEGMENT_DATA;
    segment->bytes = copy;
    segment->length = length;
    if (terminal->output_tail == NULL) {
        terminal->output_head = segment;
    } else {
        terminal->output_tail->next = segment;
    }
    terminal->output_tail = segment;
    terminal->output_usage += length;
    return BOXRIG_STATUS_OK;
}

boxrig_status boxrig_terminal_finish_input(boxrig_terminal *terminal)
{
    if (terminal == NULL) return BOXRIG_STATUS_INVALID_ARGUMENT;
    boxrig_status status = BOXRIG_STATUS_OK;
#if BOXRIG_FEATURE_ENCODING_HOOKS
    if (terminal->encoding_hooks.convert) status = boxrig_encoding_finish_input(terminal);
#endif
    if (status == BOXRIG_STATUS_OK) status = boxrig_parser_finish(&terminal->parser);
#if !BOXRIG_FEATURE_COMPACT_CELLS
    boxrig_screen_pack_pending_history(&terminal->screen);
    boxrig_history_seal_tail(&terminal->screen);
#if BOXRIG_FEATURE_KITTY_GRAPHICS
    boxrig_kitty_graphics_refresh_placeholders(terminal);
#endif
    if (terminal->screen.text_sync_pending) boxrig_screen_text_sync_pending(&terminal->screen);
#endif
    return status;
}

boxrig_status boxrig_terminal_send_bytes(
    boxrig_terminal *terminal, const uint8_t *bytes, size_t length)
{
    if (terminal == NULL || (bytes == NULL && length != 0))
        return BOXRIG_STATUS_INVALID_ARGUMENT;
#if BOXRIG_FEATURE_ENCODING_HOOKS
    if (length && boxrig_encoding_barrier_pending(terminal)) return BOXRIG_STATUS_WOULD_BLOCK;
#endif
    return boxrig_terminal_append_wire(terminal, bytes, length);
}

boxrig_status boxrig_terminal_send_text(
    boxrig_terminal *terminal,
    const char *text,
    size_t length)
{
    if (terminal == NULL || (text == NULL && length != 0)) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    return boxrig_terminal_append_encoded_text(
        terminal,
        (const uint8_t *)text,
        length, BOXRIG_NEWLINE_LF, false, false, false);
}

size_t boxrig_terminal_output_peek(
    const boxrig_terminal *terminal,
    const uint8_t **bytes_out)
{
    if (terminal == NULL || bytes_out == NULL) {
        return 0;
    }
    *bytes_out = NULL;
    if (terminal->output_head == NULL ||
        terminal->output_head->kind == BOXRIG_OUTPUT_SEGMENT_BARRIER) {
        return 0;
    }
    *bytes_out = terminal->output_head->bytes + terminal->output_head->offset;
    return terminal->output_head->length - terminal->output_head->offset;
}

boxrig_status boxrig_terminal_output_consume(
    boxrig_terminal *terminal,
    size_t length)
{
    boxrig_output_segment *segment;
    size_t available;

    if (terminal == NULL) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    if (length == 0) {
        return BOXRIG_STATUS_OK;
    }
    segment = terminal->output_head;
    if (segment == NULL || segment->kind != BOXRIG_OUTPUT_SEGMENT_DATA) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    available = segment->length - segment->offset;
    if (length > available) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    segment->offset += length;
    terminal->output_usage -= length;
    if (segment->offset == segment->length) {
        terminal->output_head = segment->next;
        if (terminal->output_head == NULL) {
            terminal->output_tail = NULL;
        }
        free(segment->bytes);
        free(segment);
    }
    return BOXRIG_STATUS_OK;
}
