/* boxrig - Under MIT. */
#include <boxrig/terminal.h>

#include <assert.h>
#include <stdio.h>
#include <string.h>

static void feed(boxrig_terminal *terminal, const char *input)
{
    size_t length = strlen(input);
    size_t consumed = 0;
    assert(boxrig_terminal_feed(terminal, (const uint8_t *)input, length,
        &consumed) == BOXRIG_STATUS_OK && consumed == length);
}

static void check_position(boxrig_text_position actual, boxrig_text_position expected)
{
    assert(actual.screen == expected.screen);
    assert(actual.line_id.epoch == expected.line_id.epoch);
    assert(actual.line_id.serial == expected.line_id.serial);
    assert(actual.line_revision == expected.line_revision);
    assert(actual.text_revision == expected.text_revision);
    assert(actual.column == expected.column);
}

/* Each linked grapheme must belong to exactly one maximal interval. */
static size_t check_viewport(const boxrig_terminal *terminal)
{
    size_t rows, columns, total = 0;
    boxrig_terminal_size(terminal, &rows, &columns);
    assert(columns <= 8);
    for (size_t row = 0; row < rows; row++) {
        boxrig_hyperlink_range ranges[8];
        size_t count = SIZE_MAX;
        assert(boxrig_terminal_query_hyperlink_ranges(terminal, row, ranges,
            columns, &count) == BOXRIG_STATUS_OK);
        size_t next = 0;
        uint32_t previous = 0;
        for (size_t column = 0; column < columns; column++) {
            boxrig_viewport_cell_resolution position;
            assert(boxrig_terminal_resolve_viewport_cell(terminal, row,
                column, &position) == BOXRIG_STATUS_OK);
            const boxrig_cell_view *cell = &position.cell;
            if (cell->hyperlink_handle != previous) {
                if (previous != 0) {
                    check_position(ranges[next - 1].range.end, position.range.start);
                }
                if (cell->hyperlink_handle != 0) {
                    assert(next < count);
                    const boxrig_hyperlink_range *link = &ranges[next++];
                    check_position(link->range.start, position.range.start);
                    assert(link->hyperlink_handle == cell->hyperlink_handle);
                    assert(link->hyperlink_uri_length == cell->hyperlink_uri_length);
                    assert(memcmp(link->hyperlink_uri, cell->hyperlink_uri,
                        cell->hyperlink_uri_length) == 0);
                    assert(link->hyperlink_id_length == cell->hyperlink_id_length);
                    if (cell->hyperlink_id_length != 0) {
                        assert(memcmp(link->hyperlink_id, cell->hyperlink_id,
                            cell->hyperlink_id_length) == 0);
                    } else {
                        assert(link->hyperlink_id == NULL);
                    }
                }
                previous = cell->hyperlink_handle;
            }
            if (column + 1 == columns && previous != 0) {
                check_position(ranges[next - 1].range.end, position.range.end);
            }
        }
        assert(next == count);
        total += count;
    }
    return total;
}

static void test_viewport_ranges(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.rows = 3;
    config.columns = 8;
    config.scrollback_capacity = 10;
    boxrig_terminal *terminal = NULL;
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    size_t count = SIZE_MAX;
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, NULL, 0,
        &count) == BOXRIG_STATUS_OK && count == 0);
    assert(check_viewport(terminal) == 0);
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {}
    feed(terminal, "\033]8;;https://a\007X\033]8;;https://b\007X\033]8;;\007X"
        "\033]8;id=g;https://b\007界e\314\201 ZXX"
        "\033]8;id=h;https://b\007X\033]8;;\007X\033]8;id=h;https://b\007X\033]8;;\007");
    boxrig_hyperlink_range ranges[3] = {0};
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, NULL, 0,
        &count) == BOXRIG_STATUS_LIMIT_EXCEEDED && count == 3);
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, ranges, 2,
        &count) == BOXRIG_STATUS_LIMIT_EXCEEDED && count == 3);
    assert(ranges[0].hyperlink_handle == 0 && ranges[1].hyperlink_handle == 0);
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, ranges, 3,
        &count) == BOXRIG_STATUS_OK && count == 3);
    assert(ranges[2].range.start.column == 3 && ranges[2].range.end.column == 8);
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 1, ranges, 3,
        &count) == BOXRIG_STATUS_OK && count == 3);
    assert(ranges[0].range.start.column == 8 && ranges[0].range.end.column == 10);
    assert(ranges[1].hyperlink_handle == ranges[2].hyperlink_handle);
    assert(check_viewport(terminal) == 6);
    assert(boxrig_terminal_take_dirty(terminal, &dirty) && dirty.row == 0);
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {}
    assert(check_viewport(terminal) == 6);
    assert(!boxrig_terminal_take_dirty(terminal, &dirty));

    assert(boxrig_terminal_query_hyperlink_ranges(NULL, 0, ranges, 3,
        &count) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, config.rows,
        ranges, 3, &count) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, NULL, 1,
        &count) == BOXRIG_STATUS_INVALID_ARGUMENT);
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, ranges, 3,
        NULL) == BOXRIG_STATUS_INVALID_ARGUMENT);

    feed(terminal, "\033[?1049h\033]8;;https://alt\007界\033]8;;\007");
    assert(check_viewport(terminal) == 1);
    feed(terminal, "\033[?1049l");
    assert(check_viewport(terminal) == 6);
    feed(terminal, "\r\nline\r\nline\r\nline");
    assert(check_viewport(terminal) == 0);
    size_t history = boxrig_terminal_scrollback_rows(terminal);
    assert(boxrig_terminal_set_viewport_offset(terminal, history) == BOXRIG_STATUS_OK);
    assert(boxrig_terminal_set_scrollback_compression(terminal,
        BOXRIG_SCROLLBACK_COMPRESSION_PACKED) == BOXRIG_STATUS_OK);
    assert(check_viewport(terminal) == 6);
#if BOXRIG_FEATURE_HISTORY_DEFLATE
    assert(boxrig_terminal_set_scrollback_compression(terminal,
        BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1) == BOXRIG_STATUS_OK);
    assert(check_viewport(terminal) == 6);
#endif
    assert(boxrig_terminal_resize(terminal, 3, 6) == BOXRIG_STATUS_OK);
    assert(check_viewport(terminal) != 0);
    boxrig_terminal_destroy(terminal);
}

static void test_same_text_new_uri(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.hyperlink_capacity = 9;
    boxrig_terminal *terminal = NULL;
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    feed(terminal, "\033]8;;https://a\007X\033]8;;\007");
    boxrig_hyperlink_range link;
    size_t count;
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, &link, 1,
        &count) == BOXRIG_STATUS_OK && count == 1);
    assert(link.hyperlink_uri_length == 9 && !memcmp(link.hyperlink_uri, "https://a", 9));
    boxrig_text_position start = link.range.start;
    /* Releasing the last reference allows the slot to be reused. */
    feed(terminal, "\rX\r\033]8;;https://b\007X\033]8;;\007");
    assert(boxrig_terminal_query_hyperlink_ranges(terminal, 0, &link, 1,
        &count) == BOXRIG_STATUS_OK && count == 1);
    check_position(link.range.start, start);
    assert(link.hyperlink_uri_length == 9 && !memcmp(link.hyperlink_uri, "https://b", 9));
    boxrig_terminal_destroy(terminal);
}

int main(void)
{
    test_viewport_ranges();
    test_same_text_new_uri();
    puts("PASS OSC 8 viewport ranges");
    return 0;
}
