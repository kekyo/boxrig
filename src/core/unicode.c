/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "unicode.h"

#include "utf8proc.h"

#include <string.h>

size_t boxrig_unicode_encode(int32_t codepoint, uint8_t output[4])
{
    if ((uint32_t)codepoint < 0x80) {
        output[0] = (uint8_t)codepoint;
        return 1;
    }
    utf8proc_ssize_t length = utf8proc_encode_char(
        (utf8proc_int32_t)codepoint,
        output);

    return length > 0 ? (size_t)length : 0;
}

bool boxrig_unicode_grapheme_break(
    int32_t previous,
    int32_t current,
    int32_t *state)
{
    utf8proc_int32_t utf8proc_state = (utf8proc_int32_t)*state;
    bool result = utf8proc_grapheme_break_stateful(
                      (utf8proc_int32_t)previous,
                      (utf8proc_int32_t)current,
                      &utf8proc_state) != 0;

    *state = (int32_t)utf8proc_state;
    return result;
}

int boxrig_unicode_column_width(int32_t codepoint, bool ambiguous_is_wide)
{
    /* Kitty image placeholders encode exactly one grid cell, not a glyph. */
    if (codepoint == 0x10eeee) return 1;
    int width = utf8proc_charwidth((utf8proc_int32_t)codepoint);

    if (ambiguous_is_wide && width == 1 &&
        utf8proc_charwidth_ambiguous((utf8proc_int32_t)codepoint)) {
        return 2;
    }
    return width;
}

bool boxrig_unicode_is_regional_indicator(int32_t codepoint)
{
    const utf8proc_property_t *property = utf8proc_get_property(
        (utf8proc_int32_t)codepoint);

    return property->boundclass == UTF8PROC_BOUNDCLASS_REGIONAL_INDICATOR;
}

bool boxrig_unicode_text_is_ambiguous(const uint8_t *text, size_t text_length)
{
    bool ambiguous = false;
    for (size_t offset = 0; offset < text_length;) {
        utf8proc_int32_t codepoint;
        size_t available = text_length - offset;
        utf8proc_ssize_t decoded = utf8proc_iterate(text + offset,
            (utf8proc_ssize_t)(available > 4 ? 4 : available), &codepoint);
        if (decoded <= 0) return false;
        /* A font's missing-glyph advance must not resize an image cell. */
        if (codepoint == 0x10eeee) return false;
        /* Explicit emoji presentation and intrinsically wide bases retain
         * their Unicode width even if a combining mark is ambiguous. */
        int width = utf8proc_charwidth(codepoint);
        if (width == 2 || codepoint == 0xfe0f || codepoint == 0x20e3) return false;
        if (width == 1 && utf8proc_charwidth_ambiguous(codepoint)) ambiguous = true;
        offset += (size_t)decoded;
    }
    return ambiguous;
}

void boxrig_unicode_cluster_analyzer_initialize(
    boxrig_unicode_cluster_analyzer *analyzer)
{
    memset(analyzer, 0, sizeof(*analyzer));
}

static bool common_graphic(int32_t codepoint)
{
    return (codepoint >= 0x20 && codepoint <= 0x7e) ||
           (codepoint >= 0x2500 && codepoint <= 0x259f) ||
           (codepoint >= 0x2800 && codepoint <= 0x28ff);
}

bool boxrig_unicode_cluster_analyzer_accept(
    boxrig_unicode_cluster_analyzer *analyzer,
    int32_t codepoint,
    bool ambiguous_is_wide,
    bool emoji_variation_is_wide)
{
    int32_t next_grapheme_state = analyzer->grapheme_state;
    int width;

    /* Adjacent printable ASCII, box, block and Braille scalars always
     * separate. For all other pairs, including a following variation
     * selector or combining mark, keep the stateful Unicode rules. */
    const bool common = common_graphic(codepoint);
    if (analyzer->active &&
        ((common && common_graphic(analyzer->previous)) ||
         boxrig_unicode_grapheme_break(analyzer->previous, codepoint, &next_grapheme_state))) {
        return false;
    }
    /* Printable ASCII and narrow box, block and Braille characters have
     * a fixed width. Keep the normal break state for marks that follow. */
    if (common && (codepoint <= 0x7e || !ambiguous_is_wide)) {
        width = 1;
    } else {
        width = boxrig_unicode_column_width(codepoint, ambiguous_is_wide);
        /* Pictographic grapheme properties do not imply emoji presentation.
         * Keep the scalar width for text-default symbols; VS16 promotes their
         * cluster when emoji presentation is explicitly requested and the width
         * policy permits it. Keycaps retain their intrinsic two-column width. */
        if (boxrig_unicode_is_regional_indicator(codepoint) ||
            (analyzer->active && (codepoint == 0x20e3 ||
                (codepoint == 0xfe0f && emoji_variation_is_wide)))) {
            width = 2;
        }
        if (width <= 0) {
            width = 1;
        }
    }
    if (!analyzer->active || width > analyzer->column_width) {
        analyzer->column_width = (uint8_t)width;
    }
    analyzer->previous = codepoint;
    analyzer->grapheme_state = next_grapheme_state;
    analyzer->active = true;
    return true;
}

boxrig_status boxrig_unicode_measure_text_cluster(
    const uint8_t *text,
    size_t text_length,
    bool ambiguous_is_wide,
    bool emoji_variation_is_wide,
    boxrig_text_cluster_measurement *measurement_out)
{
    boxrig_unicode_cluster_analyzer analyzer;
    boxrig_text_cluster_measurement measurement = {0};
    size_t offset = 0;

    if (text == NULL || text_length == 0 || measurement_out == NULL) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    boxrig_unicode_cluster_analyzer_initialize(&analyzer);
    while (offset < text_length) {
        boxrig_unicode_cluster_analyzer candidate = analyzer;
        utf8proc_int32_t codepoint = -1;
        size_t available = text_length - offset;
        utf8proc_ssize_t decoded;

        if (available > 4) {
            available = 4;
        }
        decoded = utf8proc_iterate(
            text + offset,
            (utf8proc_ssize_t)available,
            &codepoint);
        if (decoded <= 0 || codepoint < 0) {
            return BOXRIG_STATUS_INVALID_ARGUMENT;
        }
        if (!boxrig_unicode_cluster_analyzer_accept(
                &candidate,
                (int32_t)codepoint,
                ambiguous_is_wide,
                emoji_variation_is_wide)) {
            measurement.text_length = offset;
            measurement.column_width = analyzer.column_width;
            measurement.split_by_limit = false;
            *measurement_out = measurement;
            return BOXRIG_STATUS_OK;
        }
        if ((size_t)decoded > BOXRIG_TEXT_CLUSTER_CAPACITY_MAX - offset) {
            measurement.text_length = offset;
            measurement.column_width = analyzer.column_width;
            measurement.split_by_limit = true;
            *measurement_out = measurement;
            return BOXRIG_STATUS_OK;
        }
        analyzer = candidate;
        offset += (size_t)decoded;
    }
    measurement.text_length = offset;
    measurement.column_width = analyzer.column_width;
    measurement.split_by_limit = false;
    *measurement_out = measurement;
    return BOXRIG_STATUS_OK;
}
