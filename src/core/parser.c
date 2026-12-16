/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "parser.h"
#include "../simd.h"

#include <limits.h>
#include <string.h>

#ifdef BOXRIG_SIMD_SSE2
#include <emmintrin.h>
#endif

static void clear_sequence(boxrig_parser *parser)
{
    parser->parameter_count = 0;
    parser->intermediate_count = 0;
    parser->private_marker = 0;
}

static bool is_c0(uint8_t byte)
{
    return byte <= 0x1f;
}

/* All bytes in [0x20, 0x7e] have a clear high bit, acquire one when
 * increased by 0x60, and keep it clear when increased by one. For 7-bit
 * input neither addition carries into the next byte. Any high input bit
 * already rejects the word. memcpy permits unaligned input on all hosts. */
static size_t printable_word_prefix(const uint8_t *bytes, size_t limit)
{
    size_t length = 0;
    while (limit - length >= sizeof(uint64_t)) {
        uint64_t word;
        memcpy(&word, bytes + length, sizeof(word));
        uint64_t invalid = word | (word + UINT64_C(0x0101010101010101)) |
                           ~(word + UINT64_C(0x6060606060606060));
        if ((invalid & UINT64_C(0x8080808080808080)) != 0) break;
        length += sizeof(word);
    }
    while (length < limit && bytes[length] >= 0x20 && bytes[length] <= 0x7e) length++;
    return length;
}

#ifdef BOXRIG_SIMD_SSE2
BOXRIG_TARGET_SSE2
static size_t printable_sse2_prefix(const uint8_t *bytes, size_t limit)
{
    size_t offset = 0;
    while (limit - offset >= 16) {
        __m128i chars;
        memcpy(&chars, bytes + offset, sizeof(chars));
        /* Adding 0x60 maps the printable interval to signed [-128, -34]. */
        __m128i biased = _mm_add_epi8(chars, _mm_set1_epi8(0x60));
        unsigned int invalid = (unsigned int)_mm_movemask_epi8(
            _mm_cmpgt_epi8(biased, _mm_set1_epi8(-34)));
        if (invalid != 0) return offset + (size_t)__builtin_ctz(invalid);
        offset += 16;
    }
    return offset + printable_word_prefix(bytes + offset, limit - offset);
}
#endif

size_t boxrig_parser_printable_prefix(const uint8_t *bytes, size_t limit)
{
#ifdef BOXRIG_SIMD_SSE2
    if (limit >= 16 && boxrig_has_sse2()) return printable_sse2_prefix(bytes, limit);
#elif BOXRIG_ENABLE_SIMD && (defined(BOXRIG_SIMD_NEON) || defined(BOXRIG_SIMD_RVV) || defined(BOXRIG_SIMD_MULTIVERSION))
    if (limit >= 16 && boxrig_has_vector()) return boxrig_parser_vector_prefix(bytes, limit);
#endif
    return printable_word_prefix(bytes, limit);
}

static bool is_final(uint8_t byte)
{
    return byte >= 0x40 && byte <= 0x7e;
}

static bool append_intermediate(boxrig_parser *parser, uint8_t byte)
{
    if (parser->intermediate_count >= BOXRIG_PARSER_MAX_INTERMEDIATES) {
        return false;
    }
    parser->intermediates[parser->intermediate_count] = byte;
    parser->intermediate_count++;
    return true;
}

static bool append_parameter(boxrig_parser *parser, bool subparameter)
{
    boxrig_parser_parameter *parameter;

    if (parser->parameter_count >= BOXRIG_PARSER_MAX_PARAMETERS) {
        return false;
    }
    parameter = &parser->parameters[parser->parameter_count];
    parameter->value = 0;
    parameter->has_value = false;
    parameter->subparameter = subparameter;
    parser->parameter_count++;
    return true;
}

static bool is_parameter_byte(uint8_t byte)
{
    /* The ASCII digits, colon, and semicolon are consecutive. */
    return byte >= (uint8_t)'0' && byte <= (uint8_t)';';
}

/* The first byte belongs to the parameter list. Leave its terminator to the
 * state machine so a blocked dispatch can retry that byte alone. */
static size_t feed_parameters(boxrig_parser *parser, const uint8_t *bytes, size_t length,
                              boxrig_parser_state active, boxrig_parser_state ignore)
{
    if (parser->parameter_count == 0) {
        (void)append_parameter(parser, false);
    }
    boxrig_parser_parameter *parameter = &parser->parameters[parser->parameter_count - 1];
    parser->state = active;
    size_t used = 0;
    do {
        uint8_t byte = bytes[used++];
        if (byte <= (uint8_t)'9') {
            uint32_t digit = (uint32_t)(byte - (uint8_t)'0');
            uint32_t value = parameter->value;
            if (value > UINT32_MAX / 10u ||
                (value == UINT32_MAX / 10u && digit > UINT32_MAX % 10u)) {
                parser->state = ignore;
                break;
            }
            parameter->value = value * 10u + digit;
            parameter->has_value = true;
        } else {
            if (!append_parameter(parser, byte == (uint8_t)':')) {
                parser->state = ignore;
                break;
            }
            parameter++;
        }
    } while (used < length && is_parameter_byte(bytes[used]));
    return used;
}

static boxrig_status begin_string(
    boxrig_parser *parser,
    boxrig_parser_string_kind kind)
{
    bool discard = (!BOXRIG_FEATURE_EXTENDED_VT && kind != BOXRIG_PARSER_STRING_APC) ||
                   (!BOXRIG_FEATURE_KITTY_GRAPHICS && kind == BOXRIG_PARSER_STRING_APC);
    boxrig_status status = discard ? BOXRIG_STATUS_OK : parser->actions.string_start(
        parser->actions.context,
        kind);

    if (status == BOXRIG_STATUS_OK) {
        parser->string_kind = kind;
        parser->state = BOXRIG_PARSER_STRING;
        parser->string_length = 0;
        parser->string_escape_delivered = false;
        parser->string_discarding = discard;
    }
    return status;
}

static void begin_dcs(boxrig_parser *parser)
{
    clear_sequence(parser);
    parser->state = BOXRIG_FEATURE_EXTENDED_VT ? BOXRIG_PARSER_DCS_ENTRY : BOXRIG_PARSER_DCS_IGNORE;
    parser->dcs_length = 0;
    parser->dcs_escape_delivered = false;
}

static boxrig_status finish_string(
    boxrig_parser *parser,
    bool cancelled,
    boxrig_parser_string_terminator terminator)
{
    boxrig_status status = parser->string_discarding
                               ? BOXRIG_STATUS_OK
                               : parser->actions.string_end(
                                     parser->actions.context,
                                     cancelled,
                                     terminator);

    if (status == BOXRIG_STATUS_OK) {
        parser->state = BOXRIG_PARSER_GROUND;
        parser->string_length = 0;
        parser->string_escape_delivered = false;
        parser->string_discarding = false;
    }
    return status;
}

static boxrig_status put_string_byte(boxrig_parser *parser, uint8_t byte)
{
    boxrig_status status;

    if (parser->string_discarding) {
        return BOXRIG_STATUS_OK;
    }
    if (parser->string_length >= parser->string_capacity) {
        /*
         * Cancellation belongs to the byte that first crosses the limit.
         * The discarded terminator must not deliver a second end action.
         */
        status = parser->actions.string_end(
            parser->actions.context,
            true,
            BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
        if (status == BOXRIG_STATUS_OK) {
            parser->string_discarding = true;
        }
        return status;
    }
    status = parser->actions.string_put(parser->actions.context, byte);
    if (status == BOXRIG_STATUS_OK) {
        parser->string_length++;
    }
    return status;
}

static boxrig_status feed_string_byte(boxrig_parser *parser, uint8_t byte)
{
    boxrig_status status;

    if (parser->state == BOXRIG_PARSER_STRING) {
        if (parser->string_kind == BOXRIG_PARSER_STRING_OSC && byte == 0x07) {
            return finish_string(
                parser,
                false,
                BOXRIG_PARSER_STRING_TERMINATOR_BEL);
        }
        if (byte == 0x18 || byte == 0x1a) {
            return finish_string(
                parser,
                true,
                BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
        }
        if (byte == 0x1b) {
            parser->state = BOXRIG_PARSER_STRING_ESCAPE;
            parser->string_escape_delivered = false;
            return BOXRIG_STATUS_OK;
        }
        return put_string_byte(parser, byte);
    }

    if (byte == (uint8_t)'\\') {
        return finish_string(
            parser,
            false,
            BOXRIG_PARSER_STRING_TERMINATOR_ST);
    }
    if (byte == 0x18 || byte == 0x1a) {
        return finish_string(
            parser,
            true,
            BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
    }
    if (!parser->string_escape_delivered) {
        status = put_string_byte(parser, 0x1b);
        if (status != BOXRIG_STATUS_OK) {
            return status;
        }
        parser->string_escape_delivered = true;
    }
    if (byte == 0x1b) {
        parser->string_escape_delivered = false;
        return BOXRIG_STATUS_OK;
    }
    status = put_string_byte(parser, byte);
    if (status == BOXRIG_STATUS_OK) {
        parser->state = BOXRIG_PARSER_STRING;
        parser->string_escape_delivered = false;
    }
    return status;
}

static bool is_dcs_state(boxrig_parser_state state)
{
    return state >= BOXRIG_PARSER_DCS_ENTRY &&
           state <= BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE;
}

static void finish_ignored_dcs(boxrig_parser *parser)
{
    parser->state = BOXRIG_PARSER_GROUND;
    parser->dcs_length = 0;
    parser->dcs_escape_delivered = false;
    clear_sequence(parser);
}

static void discard_dcs(boxrig_parser *parser)
{
    parser->state = BOXRIG_PARSER_DCS_IGNORE;
    parser->dcs_escape_delivered = false;
    clear_sequence(parser);
}

static boxrig_status finish_active_dcs(
    boxrig_parser *parser,
    bool cancelled,
    boxrig_parser_string_terminator terminator)
{
    boxrig_status status = parser->actions.dcs_unhook(
        parser->actions.context,
        cancelled,
        terminator);

    if (status == BOXRIG_STATUS_OK) {
        finish_ignored_dcs(parser);
    }
    return status;
}

static boxrig_status dispatch_dcs(boxrig_parser *parser, uint8_t byte)
{
    bool passthrough = false;
    boxrig_status status = parser->actions.dcs_hook(
        parser->actions.context,
        parser->private_marker,
        parser->parameters,
        parser->parameter_count,
        parser->intermediates,
        parser->intermediate_count,
        byte,
        &passthrough);

    if (status == BOXRIG_STATUS_OK) {
        parser->dcs_length++;
        parser->state = passthrough ? BOXRIG_PARSER_DCS_PASSTHROUGH
                                    : BOXRIG_PARSER_DCS_IGNORE;
        clear_sequence(parser);
    }
    return status;
}

static boxrig_status feed_dcs_selector_byte(
    boxrig_parser *parser,
    uint8_t byte)
{
    if (byte == 0x18 || byte == 0x1a) {
        finish_ignored_dcs(parser);
        return BOXRIG_STATUS_OK;
    }
    if (byte == 0x1b) {
        parser->state = BOXRIG_PARSER_DCS_IGNORE_ESCAPE;
        return BOXRIG_STATUS_OK;
    }
    if (parser->dcs_length >= parser->string_capacity) {
        discard_dcs(parser);
        return BOXRIG_STATUS_OK;
    }
    if (is_final(byte)) {
        return dispatch_dcs(parser, byte);
    }
    parser->dcs_length++;
    if (is_c0(byte) || byte == 0x7f) {
        return BOXRIG_STATUS_OK;
    }
    if (is_parameter_byte(byte) &&
        (parser->state == BOXRIG_PARSER_DCS_ENTRY ||
         parser->state == BOXRIG_PARSER_DCS_PARAMETER)) {
        feed_parameters(parser, &byte, 1, BOXRIG_PARSER_DCS_PARAMETER, BOXRIG_PARSER_DCS_IGNORE);
        return BOXRIG_STATUS_OK;
    }
    if (byte >= 0x3c && byte <= 0x3f &&
        parser->state == BOXRIG_PARSER_DCS_ENTRY &&
        parser->private_marker == 0) {
        parser->private_marker = byte;
        return BOXRIG_STATUS_OK;
    }
    if (byte >= 0x20 && byte <= 0x2f &&
        (parser->state == BOXRIG_PARSER_DCS_ENTRY ||
         parser->state == BOXRIG_PARSER_DCS_PARAMETER ||
         parser->state == BOXRIG_PARSER_DCS_INTERMEDIATE)) {
        parser->state = BOXRIG_PARSER_DCS_INTERMEDIATE;
        if (!append_intermediate(parser, byte)) {
            parser->state = BOXRIG_PARSER_DCS_IGNORE;
        }
        return BOXRIG_STATUS_OK;
    }
    parser->state = BOXRIG_PARSER_DCS_IGNORE;
    return BOXRIG_STATUS_OK;
}

static boxrig_status abort_dcs_for_limit(boxrig_parser *parser)
{
    /* Preserve the active state until abort succeeds so the overflow byte can
     * be retried without delivering data or aborting twice. */
    boxrig_status status = parser->actions.dcs_unhook(
        parser->actions.context,
        true,
        BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);

    if (status == BOXRIG_STATUS_OK) {
        discard_dcs(parser);
    }
    return status;
}

static boxrig_status put_dcs_content(boxrig_parser *parser, uint8_t byte)
{
    boxrig_status status;

    if (parser->dcs_length >= parser->string_capacity) {
        return abort_dcs_for_limit(parser);
    }
    status = parser->actions.dcs_put(parser->actions.context, byte);
    if (status == BOXRIG_STATUS_OK) {
        parser->dcs_length++;
    }
    return status;
}

static boxrig_status feed_dcs_passthrough_byte(
    boxrig_parser *parser,
    uint8_t byte)
{
    boxrig_status status;

    if (parser->state == BOXRIG_PARSER_DCS_PASSTHROUGH) {
        if (byte == 0x18 || byte == 0x1a) {
            return finish_active_dcs(
                parser,
                true,
                BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
        }
        if (byte == 0x1b) {
            parser->state = BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE;
            parser->dcs_escape_delivered = false;
            return BOXRIG_STATUS_OK;
        }
        return put_dcs_content(parser, byte);
    }

    if (byte == (uint8_t)'\\') {
        return finish_active_dcs(
            parser,
            false,
            BOXRIG_PARSER_STRING_TERMINATOR_ST);
    }
    if (byte == 0x18 || byte == 0x1a) {
        return finish_active_dcs(
            parser,
            true,
            BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
    }
    if (!parser->dcs_escape_delivered) {
        status = put_dcs_content(parser, 0x1b);
        if (status != BOXRIG_STATUS_OK) {
            return status;
        }
        if (parser->state != BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE) {
            return BOXRIG_STATUS_OK;
        }
        parser->dcs_escape_delivered = true;
    }
    if (byte == 0x1b) {
        parser->dcs_escape_delivered = false;
        return BOXRIG_STATUS_OK;
    }
    status = put_dcs_content(parser, byte);
    if (status == BOXRIG_STATUS_OK &&
        parser->state == BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE) {
        parser->state = BOXRIG_PARSER_DCS_PASSTHROUGH;
        parser->dcs_escape_delivered = false;
    }
    return status;
}

static boxrig_status feed_dcs_byte(boxrig_parser *parser, uint8_t byte)
{
    if (parser->state == BOXRIG_PARSER_DCS_PASSTHROUGH ||
        parser->state == BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE) {
        return feed_dcs_passthrough_byte(parser, byte);
    }
    if (parser->state == BOXRIG_PARSER_DCS_IGNORE_ESCAPE) {
        if (byte == (uint8_t)'\\' || byte == 0x18 || byte == 0x1a) {
            finish_ignored_dcs(parser);
        } else {
            if (parser->dcs_length < parser->string_capacity) {
                parser->dcs_length++;
            }
            if (byte != 0x1b &&
                parser->dcs_length < parser->string_capacity) {
                parser->dcs_length++;
            }
        }
        if (parser->state == BOXRIG_PARSER_DCS_IGNORE_ESCAPE &&
            byte != 0x1b) {
            parser->state = BOXRIG_PARSER_DCS_IGNORE;
        }
        return BOXRIG_STATUS_OK;
    }
    if (parser->state == BOXRIG_PARSER_DCS_IGNORE) {
        if (byte == 0x18 || byte == 0x1a) {
            finish_ignored_dcs(parser);
        } else if (byte == 0x1b) {
            parser->state = BOXRIG_PARSER_DCS_IGNORE_ESCAPE;
        } else if (parser->dcs_length < parser->string_capacity) {
            parser->dcs_length++;
        }
        return BOXRIG_STATUS_OK;
    }
    return feed_dcs_selector_byte(parser, byte);
}

static boxrig_status feed_escape_byte(boxrig_parser *parser, uint8_t byte)
{
    boxrig_status status;

    if (byte == (uint8_t)'[' && parser->intermediate_count == 0) {
        clear_sequence(parser);
        parser->state = BOXRIG_PARSER_CSI_ENTRY;
        return BOXRIG_STATUS_OK;
    }
    if (parser->intermediate_count == 0) {
        if (byte == (uint8_t)']') {
            return begin_string(parser, BOXRIG_PARSER_STRING_OSC);
        }
        if (byte == (uint8_t)'P') {
            begin_dcs(parser);
            return BOXRIG_STATUS_OK;
        }
        if (byte == (uint8_t)'_') {
            return begin_string(parser, BOXRIG_PARSER_STRING_APC);
        }
        if (byte == (uint8_t)'^') {
            return begin_string(parser, BOXRIG_PARSER_STRING_PM);
        }
        if (byte == (uint8_t)'X') {
            return begin_string(parser, BOXRIG_PARSER_STRING_SOS);
        }
    }
    if (byte >= 0x20 && byte <= 0x2f) {
        if (!append_intermediate(parser, byte)) {
            parser->state = BOXRIG_PARSER_GROUND;
        } else {
            parser->state = BOXRIG_PARSER_ESCAPE_INTERMEDIATE;
        }
        return BOXRIG_STATUS_OK;
    }
    if (byte >= 0x30 && byte <= 0x7e) {
        status = !BOXRIG_FEATURE_EXTENDED_VT ? BOXRIG_STATUS_OK : parser->actions.dispatch_escape(
            parser->actions.context,
            parser->intermediates,
            parser->intermediate_count,
            byte);
        if (status == BOXRIG_STATUS_OK) {
            parser->state = BOXRIG_PARSER_GROUND;
            clear_sequence(parser);
        }
        return status;
    }
    parser->state = BOXRIG_PARSER_GROUND;
    clear_sequence(parser);
    return BOXRIG_STATUS_OK;
}

static boxrig_status dispatch_csi(boxrig_parser *parser, uint8_t byte)
{
    boxrig_status status = parser->actions.dispatch_csi(
        parser->actions.context,
        parser->private_marker,
        parser->parameters,
        parser->parameter_count,
        parser->intermediates,
        parser->intermediate_count,
        byte);

    if (status == BOXRIG_STATUS_OK) {
        parser->state = BOXRIG_PARSER_GROUND;
        clear_sequence(parser);
    }
    return status;
}

static boxrig_status feed_csi(boxrig_parser *parser, const uint8_t *bytes, size_t length,
                              size_t *used)
{
    uint8_t byte = bytes[0];
    if (parser->state == BOXRIG_PARSER_CSI_IGNORE) {
        if (is_final(byte)) {
            parser->state = BOXRIG_PARSER_GROUND;
            clear_sequence(parser);
        }
        return BOXRIG_STATUS_OK;
    }

    if (is_final(byte)) {
        return dispatch_csi(parser, byte);
    }
    if (is_parameter_byte(byte) &&
        (parser->state == BOXRIG_PARSER_CSI_ENTRY ||
         parser->state == BOXRIG_PARSER_CSI_PARAMETER)) {
        *used = feed_parameters(parser, bytes, length, BOXRIG_PARSER_CSI_PARAMETER,
                                BOXRIG_PARSER_CSI_IGNORE);
        return BOXRIG_STATUS_OK;
    }
    if (byte >= 0x3c && byte <= 0x3f &&
        parser->state == BOXRIG_PARSER_CSI_ENTRY &&
        parser->private_marker == 0) {
        parser->private_marker = byte;
        return BOXRIG_STATUS_OK;
    }
    if (byte >= 0x20 && byte <= 0x2f &&
        parser->state != BOXRIG_PARSER_CSI_INTERMEDIATE) {
        parser->state = BOXRIG_PARSER_CSI_INTERMEDIATE;
        if (!append_intermediate(parser, byte)) {
            parser->state = BOXRIG_PARSER_CSI_IGNORE;
        }
        return BOXRIG_STATUS_OK;
    }
    if (byte >= 0x20 && byte <= 0x2f &&
        parser->state == BOXRIG_PARSER_CSI_INTERMEDIATE) {
        if (!append_intermediate(parser, byte)) {
            parser->state = BOXRIG_PARSER_CSI_IGNORE;
        }
        return BOXRIG_STATUS_OK;
    }
    parser->state = BOXRIG_PARSER_CSI_IGNORE;
    return BOXRIG_STATUS_OK;
}

void boxrig_parser_initialize(
    boxrig_parser *parser,
    const boxrig_parser_actions *actions,
    size_t string_capacity)
{
    memset(parser, 0, sizeof(*parser));
    parser->state = BOXRIG_PARSER_GROUND;
    parser->actions = *actions;
    parser->string_capacity = string_capacity;
}

boxrig_status boxrig_parser_finish(boxrig_parser *parser)
{
    boxrig_status status = parser->actions.flush_print(parser->actions.context);
    if (status != BOXRIG_STATUS_OK) return status;
    if (parser->state == BOXRIG_PARSER_STRING || parser->state == BOXRIG_PARSER_STRING_ESCAPE)
        status = finish_string(parser, true, BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
    else if (parser->state == BOXRIG_PARSER_DCS_PASSTHROUGH ||
             parser->state == BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE)
        status = finish_active_dcs(parser, true, BOXRIG_PARSER_STRING_TERMINATOR_CANCEL);
    if (status == BOXRIG_STATUS_OK) {
        boxrig_parser_actions actions = parser->actions;
        boxrig_parser_initialize(parser, &actions, parser->string_capacity);
    }
    return status;
}

boxrig_status boxrig_parser_feed_until(
    boxrig_parser *parser,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out,
    boxrig_parser_boundary *boundary)
{
    size_t consumed = 0;

    while (consumed < length) {
        uint8_t byte = bytes[consumed];
        size_t used = 1;
        boxrig_status status;

        if (!parser->ground_print_flushed &&
            parser->state == BOXRIG_PARSER_GROUND &&
            (is_c0(byte) || byte == 0x7f)) {
            status = parser->actions.flush_print(parser->actions.context);
            if (status != BOXRIG_STATUS_OK) {
                *consumed_out = consumed;
                return status;
            }
            parser->ground_print_flushed = true;
        }

        if (parser->state == BOXRIG_PARSER_STRING ||
            parser->state == BOXRIG_PARSER_STRING_ESCAPE) {
            if (parser->state == BOXRIG_PARSER_STRING &&
                !parser->string_discarding &&
                parser->string_length < parser->string_capacity &&
                parser->actions.string_put_run != NULL &&
                byte >= 0x20 && byte <= 0x7e) {
                size_t limit = parser->string_capacity - parser->string_length;
                if (limit > length - consumed) limit = length - consumed;
                if (limit > 1024) limit = 1024;
                size_t accepted = 0;

                /* Exclude every control and bound lookahead on retries.
                 * Leave limit cancellation to the first excess byte. */
                size_t run_length = boxrig_parser_printable_prefix(bytes + consumed, limit);
                status = parser->actions.string_put_run(
                    parser->actions.context, bytes + consumed,
                    run_length, &accepted);
                consumed += accepted;
                parser->string_length += accepted;
                if (accepted != 0) {
                    parser->ground_print_flushed = false;
                    parser->last_input_was_cr = false;
                }
                if (status != BOXRIG_STATUS_OK) {
                    *consumed_out = consumed;
                    return status;
                }
                continue;
            }
            status = feed_string_byte(parser, byte);
        } else if (is_dcs_state(parser->state)) {
            status = feed_dcs_byte(parser, byte);
        } else if (byte == 0x18 || byte == 0x1a) {
            parser->state = BOXRIG_PARSER_GROUND;
            clear_sequence(parser);
            status = BOXRIG_STATUS_OK;
        } else if (byte == 0x1b) {
            clear_sequence(parser);
            /* Enter a contiguous CSI directly. Keep the final byte separate
             * so a blocked dispatch retries without replaying parameters. */
            if (length - consumed >= 2 && bytes[consumed + 1] == '[') {
                parser->state = BOXRIG_PARSER_CSI_ENTRY;
                used = 2;
                if (length - consumed > 2 && is_parameter_byte(bytes[consumed + 2])) {
                    used += feed_parameters(parser, bytes + consumed + 2, length - consumed - 2,
                        BOXRIG_PARSER_CSI_PARAMETER, BOXRIG_PARSER_CSI_IGNORE);
                }
            } else {
                parser->state = BOXRIG_PARSER_ESCAPE;
            }
            status = BOXRIG_STATUS_OK;
        } else if (is_c0(byte)) {
            status = parser->actions.execute(parser->actions.context, byte);
        } else {
            switch (parser->state) {
            case BOXRIG_PARSER_GROUND:
                if (byte == 0x7f) {
                    status = BOXRIG_STATUS_OK;
                } else if (byte < 0x7f && parser->actions.print_run != NULL &&
                           length - consumed > 1 &&
                           bytes[consumed + 1] >= 0x20 &&
                           bytes[consumed + 1] <= 0x7e) {
                    size_t limit = length - consumed;
                    size_t accepted = 0;

                    /* Bound repeated lookahead when a consumer must retry
                     * near the beginning of a long printable run. */
                    if (limit > 1024) limit = 1024;
                    size_t run_length = 2 + boxrig_parser_printable_prefix(
                        bytes + consumed + 2, limit - 2);
                    status = parser->actions.print_run(
                        parser->actions.context,
                        bytes + consumed,
                        run_length,
                        &accepted);
                    consumed += accepted;
                    if (accepted != 0) {
                        parser->ground_print_flushed = false;
                        parser->last_input_was_cr = false;
                    }
                    if (status != BOXRIG_STATUS_OK) {
                        *consumed_out = consumed;
                        return status;
                    }
                    continue;
                } else {
                    status = parser->actions.print(
                        parser->actions.context,
                        byte);
                }
                break;
            case BOXRIG_PARSER_ESCAPE:
            case BOXRIG_PARSER_ESCAPE_INTERMEDIATE: {
                const bool reset = byte == 'c' && boundary && *boundary->held;
                status = feed_escape_byte(parser, byte);
                if (reset && status == BOXRIG_STATUS_OK && !*boundary->held) {
                    boundary->ended = true;
                    length = consumed + used;
                }
                break;
            }
            case BOXRIG_PARSER_CSI_ENTRY:
            case BOXRIG_PARSER_CSI_PARAMETER:
            case BOXRIG_PARSER_CSI_INTERMEDIATE:
            case BOXRIG_PARSER_CSI_IGNORE: {
                /* Only DECRST and RIS can release a held screen here. Avoid
                 * reading the screen on every parameter and SGR. */
                const bool reset = byte == 'l' && boundary && *boundary->held;
                status = feed_csi(parser, bytes + consumed, length - consumed, &used);
                if (reset && status == BOXRIG_STATUS_OK && !*boundary->held) {
                    boundary->ended = true;
                    length = consumed + used;
                }
                break;
            }
            case BOXRIG_PARSER_DCS_ENTRY:
            case BOXRIG_PARSER_DCS_PARAMETER:
            case BOXRIG_PARSER_DCS_INTERMEDIATE:
            case BOXRIG_PARSER_DCS_IGNORE:
            case BOXRIG_PARSER_DCS_IGNORE_ESCAPE:
            case BOXRIG_PARSER_DCS_PASSTHROUGH:
            case BOXRIG_PARSER_DCS_PASSTHROUGH_ESCAPE:
            case BOXRIG_PARSER_STRING:
            case BOXRIG_PARSER_STRING_ESCAPE:
                status = BOXRIG_STATUS_OK;
                break;
            default:
                status = BOXRIG_STATUS_INVALID_ARGUMENT;
                break;
            }
        }
        if (status != BOXRIG_STATUS_OK) {
            *consumed_out = consumed;
            return status;
        }
        parser->ground_print_flushed = false;
        parser->last_input_was_cr = byte == 0x0d;
        consumed += used;
    }
    *consumed_out = consumed;
    return BOXRIG_STATUS_OK;
}
