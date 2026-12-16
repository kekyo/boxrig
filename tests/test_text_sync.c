/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "boxrig/terminal.h"
#include "terminal_internal.h"

#include <stdio.h>
#include <string.h>

#define CHECK(condition)                                                        \
    do {                                                                        \
        if (!(condition)) {                                                      \
            fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #condition); \
            return false;                                                       \
        }                                                                       \
    } while (0)

static bool fragments_equal(
    const boxrig_text_fragment_view *left,
    const boxrig_text_fragment_view *right)
{
    return left->screen == right->screen &&
           left->line_id.epoch == right->line_id.epoch &&
           left->line_id.serial == right->line_id.serial &&
           left->logical_column_offset == right->logical_column_offset &&
           left->projected_end_column == right->projected_end_column &&
           left->line_revision == right->line_revision &&
           left->soft_wrapped == right->soft_wrapped;
}

static bool check_against_full_sync(boxrig_terminal *terminal)
{
    boxrig_text_fragment_view before[2][128];
    boxrig_text_snapshot *snapshots[2] = {NULL, NULL};
    size_t counts[2];
    uint64_t revision = boxrig_terminal_text_revision(terminal);
    uint64_t layout_revision = terminal->screen.text_layout_revision;
    size_t screen_index;

    for (screen_index = 0; screen_index < 2; screen_index++) {
        boxrig_text_screen screen = (boxrig_text_screen)screen_index;
        boxrig_text_snapshot_options options = {0};
        size_t index;

        counts[screen_index] = boxrig_terminal_text_fragment_count(
            terminal, screen);
        CHECK(counts[screen_index] <= 128);
        for (index = 0; index < counts[screen_index]; index++) {
            CHECK(boxrig_terminal_get_text_fragment(
                      terminal, screen, index,
                      &before[screen_index][index]) == BOXRIG_STATUS_OK);
        }
        options.screen = screen;
        options.byte_capacity = 4096;
        options.line_capacity = 128;
        CHECK(boxrig_terminal_create_text_snapshot(
                  terminal, &options,
                  &snapshots[screen_index]) == BOXRIG_STATUS_OK);
    }

    /* Force a fresh measurement of every cell, including clean prefixes. */
    terminal->screen.text_history_sync_start = 0;
    for (size_t i = 0; i < terminal->screen.history_count; i++) {
        size_t slot = (terminal->screen.history_start + i) % terminal->screen.history_capacity;
        terminal->screen.history[slot].text.needs_sync = true;
    }
    for (size_t i = 0; i < terminal->screen.rows; i++) {
        terminal->screen.primary.text_fragments[i].needs_sync = true;
        terminal->screen.alternate.text_fragments[i].needs_sync = true;
    }
    boxrig_screen_text_sync(&terminal->screen);
    CHECK(boxrig_terminal_text_revision(terminal) == revision);
    CHECK(terminal->screen.text_layout_revision == layout_revision);

    for (screen_index = 0; screen_index < 2; screen_index++) {
        boxrig_text_screen screen = (boxrig_text_screen)screen_index;
        boxrig_text_snapshot_options options = {0};
        boxrig_text_snapshot *after = NULL;
        const uint8_t *before_bytes;
        const uint8_t *after_bytes;
        size_t before_length = 0;
        size_t after_length = 0;
        size_t index;

        CHECK(boxrig_terminal_text_fragment_count(terminal, screen) ==
              counts[screen_index]);
        for (index = 0; index < counts[screen_index]; index++) {
            boxrig_text_fragment_view view;

            CHECK(boxrig_terminal_get_text_fragment(
                      terminal, screen, index, &view) == BOXRIG_STATUS_OK);
            CHECK(fragments_equal(&view, &before[screen_index][index]));
        }
        options.screen = screen;
        options.byte_capacity = 4096;
        options.line_capacity = 128;
        CHECK(boxrig_terminal_create_text_snapshot(
                  terminal, &options, &after) == BOXRIG_STATUS_OK);
        before_bytes = boxrig_text_snapshot_data(
            snapshots[screen_index], &before_length);
        after_bytes = boxrig_text_snapshot_data(after, &after_length);
        CHECK(before_length == after_length);
        CHECK(before_length == 0 ||
              memcmp(before_bytes, after_bytes, before_length) == 0);
        CHECK(boxrig_text_snapshot_line_count(snapshots[screen_index]) ==
              boxrig_text_snapshot_line_count(after));
        CHECK(boxrig_text_snapshot_revision(snapshots[screen_index]) ==
              boxrig_text_snapshot_revision(after));
        boxrig_text_snapshot_destroy(after);
        boxrig_text_snapshot_destroy(snapshots[screen_index]);
    }
    return true;
}

static bool feed_and_check(boxrig_terminal *terminal, const char *input)
{
    size_t length = strlen(input);
    size_t consumed = 0;

    CHECK(boxrig_terminal_feed(
              terminal, (const uint8_t *)input, length,
              &consumed) == BOXRIG_STATUS_OK);
    CHECK(consumed == length);
    CHECK(check_against_full_sync(terminal));
    return true;
}

static bool test_history_sync_boundaries(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_text_fragment_view tail;
    boxrig_text_fragment_view visible;
    size_t history_count;
    size_t index;

    config.rows = 3;
    config.columns = 4;
    config.scrollback_capacity = 5;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(check_against_full_sync(terminal));

    /* Split one long wrapped input across several feed boundaries. */
    CHECK(feed_and_check(terminal, "ABCD"));
    CHECK(feed_and_check(terminal, "EF"));
    CHECK(feed_and_check(terminal, "GHI"));
    CHECK(feed_and_check(terminal, "JKLMNO"));
    history_count = terminal->screen.history_count;
    CHECK(history_count > 0);
    CHECK(boxrig_terminal_get_text_fragment(
              terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
              history_count - 1, &tail) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_fragment(
              terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
              history_count, &visible) == BOXRIG_STATUS_OK);
    CHECK(tail.soft_wrapped);
    CHECK(tail.line_id.epoch == visible.line_id.epoch);
    CHECK(tail.line_id.serial == visible.line_id.serial);
    CHECK(visible.logical_column_offset > 0);
    /* One wrapped logical line can cover both ends of the retained history. */
    CHECK(feed_and_check(terminal,
        "PQRSTUVWXYZ0123456789abcdefghijklmnopqrstuvwxyz0123456789"));
    CHECK(terminal->screen.history_count == config.scrollback_capacity);
    CHECK(feed_and_check(terminal, "\033[3J"));
    CHECK(terminal->screen.history_count == 0);
    CHECK(boxrig_terminal_get_text_fragment(
              terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
              0, &visible) == BOXRIG_STATUS_OK);
    CHECK(visible.logical_column_offset == 0);

    CHECK(feed_and_check(terminal, "\r\n"));
    for (index = 0; index < 12; index++) {
        CHECK(feed_and_check(terminal, "xy\r\n"));
    }
    CHECK(terminal->screen.history_count == config.scrollback_capacity);
    CHECK(feed_and_check(terminal, "\033[1;1H!"));
    CHECK(feed_and_check(terminal, "\033[3J"));
    CHECK(terminal->screen.history_count == 0);

    CHECK(feed_and_check(terminal, "\033[?1049h"));
    CHECK(feed_and_check(terminal, "123456789ABCDE"));
    CHECK(feed_and_check(terminal, "\033[?1049l"));
    CHECK(feed_and_check(terminal, "QRSTUVWX\r\nYZ"));

    CHECK(boxrig_terminal_resize(terminal, 3, 3) == BOXRIG_STATUS_OK);
    CHECK(check_against_full_sync(terminal));
    CHECK(boxrig_terminal_set_scrollback_capacity(terminal, 2) ==
          BOXRIG_STATUS_OK);
    CHECK(check_against_full_sync(terminal));
    CHECK(feed_and_check(terminal, "a\r\nb\r\nc\r\nd\r\n"));
    CHECK(boxrig_terminal_set_scrollback_capacity(terminal, 8) ==
          BOXRIG_STATUS_OK);
    CHECK(check_against_full_sync(terminal));
    CHECK(feed_and_check(terminal, "efghijklmnop"));
    CHECK(boxrig_terminal_resize(terminal, 4, 5) == BOXRIG_STATUS_OK);
    CHECK(check_against_full_sync(terminal));

    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_projected_text_end(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_text_fragment_view fragment;
    size_t consumed = 0;
    const char *input = "ab  ";

    config.rows = 3;
    config.columns = 8;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        0, &fragment) == BOXRIG_STATUS_OK);
    CHECK(fragment.projected_end_column == 0);
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)input, strlen(input),
        &consumed) == BOXRIG_STATUS_OK);
    CHECK(consumed == strlen(input));
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        0, &fragment) == BOXRIG_STATUS_OK);
    CHECK(fragment.projected_end_column == 4);
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)"\r\033[K", 4,
        &consumed) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        0, &fragment) == BOXRIG_STATUS_OK);
    CHECK(fragment.projected_end_column == 0);
    boxrig_terminal_destroy(terminal);
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    input = "abcdefghij";
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)input, strlen(input),
        &consumed) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        0, &fragment) == BOXRIG_STATUS_OK);
    CHECK(fragment.projected_end_column == 10);
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        1, &fragment) == BOXRIG_STATUS_OK);
    CHECK(fragment.projected_end_column == 10);
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_reflow_preserves_moved_line_identity(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_text_fragment_view first;
    boxrig_text_fragment_view next;
    boxrig_text_fragment_view unused;
    boxrig_text_fragment_view trailing;
    boxrig_text_range newline;
    boxrig_text_range current;
    const char *input = "abcdefgh\r\nnext";
    size_t consumed = 0;

    config.rows = 4;
    config.columns = 8;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)input,
        strlen(input), &consumed) == BOXRIG_STATUS_OK);
    CHECK(consumed == strlen(input));
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        0, &first) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        1, &next) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        3, &trailing) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_position(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        0, 8, &newline.start) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_get_text_position(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        1, 0, &newline.end) == BOXRIG_STATUS_OK);

    const size_t columns[] = {4, 16};
    for (size_t pass = 0; pass < 2; pass++) {
        size_t next_index = pass == 0 ? 2 : 1;
        boxrig_text_fragment_view now_first;
        boxrig_text_fragment_view now_next;

        CHECK(boxrig_terminal_resize(terminal, 4, columns[pass]) ==
            BOXRIG_STATUS_OK);
        CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
            0, &now_first) == BOXRIG_STATUS_OK);
        CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
            next_index, &now_next) == BOXRIG_STATUS_OK);
        CHECK(now_first.line_id.epoch == first.line_id.epoch &&
            now_first.line_id.serial == first.line_id.serial &&
            now_first.line_revision == first.line_revision &&
            now_first.projected_end_column == 8);
        CHECK(now_next.line_id.epoch == next.line_id.epoch &&
            now_next.line_id.serial == next.line_id.serial &&
            now_next.line_revision == next.line_revision &&
            now_next.projected_end_column == 4);
        CHECK(boxrig_terminal_rebase_text_range(terminal, &newline,
            &current) == BOXRIG_STATUS_OK);
        newline = current;
    }
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        2, &unused) == BOXRIG_STATUS_OK);
    CHECK(unused.line_id.epoch != next.line_id.epoch ||
        unused.line_id.serial != next.line_id.serial);
    boxrig_text_fragment_view now_trailing;
    CHECK(boxrig_terminal_get_text_fragment(terminal, BOXRIG_TEXT_SCREEN_PRIMARY,
        3, &now_trailing) == BOXRIG_STATUS_OK);
    CHECK(now_trailing.line_id.epoch == trailing.line_id.epoch &&
        now_trailing.line_id.serial == trailing.line_id.serial &&
        now_trailing.line_revision == trailing.line_revision);

    boxrig_text_snapshot_options options = {0};
    options.screen = BOXRIG_TEXT_SCREEN_PRIMARY;
    options.range = &newline;
    options.byte_capacity = 1;
    options.line_capacity = 2;
    boxrig_text_snapshot *snapshot = NULL;
    CHECK(boxrig_terminal_create_text_snapshot(terminal, &options,
        &snapshot) == BOXRIG_STATUS_OK);
    size_t length = 0;
    const uint8_t *bytes = boxrig_text_snapshot_data(snapshot, &length);
    CHECK(length == 1 && bytes[0] == '\n');
    boxrig_text_snapshot_destroy(snapshot);
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_image_payload_does_not_rescan_text(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    size_t consumed;
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)"A", 1, &consumed) ==
          BOXRIG_STATUS_OK && consumed == 1);
    uint64_t revision = boxrig_terminal_text_revision(terminal);
    boxrig_text_workload_counters_reset();

    const char *chunks[] = {"\033_Ga=t,f=32,s=1,v=1,i=42,q=2;", "AQID", "BA==", "\033\\"};
    for (size_t i = 0; i < sizeof(chunks) / sizeof(chunks[0]); i++) {
        size_t length = strlen(chunks[i]);
        CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)chunks[i], length,
            &consumed) == BOXRIG_STATUS_OK && consumed == length);
    }
    CHECK(boxrig_terminal_image_count(terminal) == 1);
    CHECK(boxrig_terminal_text_revision(terminal) == revision);
    boxrig_text_workload_counters work;
    boxrig_text_workload_counters_read(&work);
    fprintf(stderr, "text fragments scanned during image transfer: %zu\n",
        work.synced_fragments);
    CHECK(work.synced_fragments == 0);

    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)"B", 1, &consumed) ==
          BOXRIG_STATUS_OK && consumed == 1);
    CHECK(boxrig_terminal_text_revision(terminal) != revision);
    CHECK(check_against_full_sync(terminal));
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_wrapped_tail_edit(size_t fragments)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal;
    char seed[8 * 96];
    size_t consumed;
    config.rows = 3;
    config.columns = 8;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    memset(seed, 'a', sizeof(seed));
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)seed, fragments * 8,
        &consumed) == BOXRIG_STATUS_OK && consumed == fragments * 8);
    CHECK(boxrig_terminal_scrollback_rows(terminal) == fragments - 3);
    const char edit[] = "\033[3;8HB";
    boxrig_text_workload_counters_reset();
    CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)edit, sizeof(edit)-1,
        &consumed) == BOXRIG_STATUS_OK);
    boxrig_text_workload_counters work;
    boxrig_text_workload_counters_read(&work);
    printf("%zu wrapped fragments: %zu cells read for tail edit\n", fragments, work.visited_cells);
    CHECK(work.visited_cells <= config.columns);
    CHECK(check_against_full_sync(terminal));
    /* Leave a gap before the wide glyph, then edit the next fragment. */
    CHECK(feed_and_check(terminal, "\033[2;1H\033[5X\033[2;6H\xe7\x95\x8c"));
    CHECK(feed_and_check(terminal, "\033[3;8HC"));
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_single_width_overwrite(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal;
    config.rows = 2;
    config.columns = 8;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(feed_and_check(terminal, "abc"));
    boxrig_text_workload_counters_reset();
    CHECK(feed_and_check(terminal, "\033[1;2H\xc3\xa9"));
    boxrig_text_workload_counters work;
    boxrig_text_workload_counters_read(&work);
    CHECK(work.wide_range_checks == 0);
    boxrig_cell_view cell;
    CHECK(boxrig_terminal_get_cell(terminal, 0, 2, &cell) == BOXRIG_STATUS_OK);
    CHECK(cell.text_length == 1 && cell.text[0] == 'c');
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_independent_documents(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.rows = 8;
    config.columns = 10;
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    for (size_t i = 0; i < 2; ++i) {
        boxrig_text_workload_counters_reset();
        size_t used;
        CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)"X", 1, &used) ==
            BOXRIG_STATUS_OK && used == 1);
        boxrig_text_workload_counters work;
        boxrig_text_workload_counters_read(&work);
        CHECK(work.synced_fragments <= config.rows && work.visited_cells == config.columns);
        CHECK(check_against_full_sync(terminal));
        if (!i) CHECK(feed_and_check(terminal, "\033[?47h"));
    }
    /* One feed may edit both documents, even without resetting either one. */
    CHECK(feed_and_check(terminal, "alt\033[?47lmain\033[?47h!"));
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_visual_updates_preserve_text(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.columns = 5;
    config.rows = 4;
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(feed_and_check(terminal, "abcdef"));
    const uint64_t revision = boxrig_terminal_text_revision(terminal);
    const char *commands[] = {"\033[3;2H", "\033[?25l", "\033]4;1;#123456\007",
        "\033]10;#abcdef\007", "\033[?5h", "\033[?25h",
        "\033[H\033[31mabcdef", "\033[H\033[38;2;4;5;6ma"};
    for (size_t i = 0; i < sizeof(commands) / sizeof(*commands); ++i) {
        boxrig_dirty dirty;
        while (boxrig_terminal_take_dirty(terminal, &dirty)) {}
        boxrig_text_workload_counters_reset();
        if (i == 5) boxrig_terminal_invalidate(terminal);
        size_t used;
        CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)commands[i],
            strlen(commands[i]), &used) == BOXRIG_STATUS_OK && used == strlen(commands[i]));
        CHECK(boxrig_terminal_take_dirty(terminal, &dirty));
        CHECK(boxrig_terminal_text_revision(terminal) == revision);
        boxrig_text_workload_counters work;
        boxrig_text_workload_counters_read(&work);
        CHECK(work.synced_fragments == 0 && work.visited_cells == 0);
    }
    boxrig_cell_view cell;
    CHECK(boxrig_terminal_get_cell(terminal, 0, 0, &cell) == BOXRIG_STATUS_OK);
    CHECK(cell.foreground.kind == BOXRIG_COLOR_RGB && cell.foreground.red == 4);
    CHECK(check_against_full_sync(terminal));
    /* A hard break must still split an earlier soft wrap. */
    CHECK(feed_and_check(terminal, "\033[H\n"));
    CHECK(boxrig_terminal_text_revision(terminal) != revision);
    CHECK(feed_and_check(terminal, "Z\033[H\033]104\007"));
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_rendition_without_text_mutation(void)
{
    const uint8_t pattern[] = "X";
    const boxrig_text_monitor_options options = {
        BOXRIG_TEXT_MONITOR_SCOPE_PRIMARY, BOXRIG_TEXT_MONITOR_FUTURE_ONLY,
        pattern, 1
    };
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    uint64_t id;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(boxrig_terminal_register_text_monitor(terminal, &options, &id) == BOXRIG_STATUS_OK);
    const uint8_t colors[] = "\033[38;2;0;19;255m\033[48;2;201;2;30m";
    for (size_t split = 0; split < sizeof(colors); ++split) {
        size_t used;
        boxrig_text_workload_counters_reset();
        CHECK(boxrig_terminal_feed(terminal, colors, split, &used) == BOXRIG_STATUS_OK && used == split);
        size_t rest = sizeof(colors) - 1 - split;
        CHECK(boxrig_terminal_feed(terminal, colors + split, rest, &used) == BOXRIG_STATUS_OK && used == rest);
        boxrig_text_workload_counters work;
        boxrig_text_workload_counters_read(&work);
        CHECK(work.synced_fragments == 0 && work.visited_cells == 0);
        CHECK(feed_and_check(terminal, "\rX\033[m"));
        boxrig_cell_view cell;
        CHECK(boxrig_terminal_get_cell(terminal, 0, 0, &cell) == BOXRIG_STATUS_OK);
        CHECK(cell.foreground.red == 0 && cell.foreground.green == 19 && cell.foreground.blue == 255);
        CHECK(cell.background.red == 201 && cell.background.green == 2 && cell.background.blue == 30);
    }
    boxrig_text_monitor_event event;
    CHECK(boxrig_terminal_text_monitor_event_peek(terminal, &event));
    CHECK(event.monitor_id == id);
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_graphic_boundaries(void)
{
    const int32_t ranges[][2] = {{0x20, 0x7e}, {0x2500, 0x259f}, {0x2800, 0x28ff}};
    /* Compare every pair against the general stateful break rules. */
    for (size_t i = 0; i < 3; ++i) {
        for (int32_t a = ranges[i][0]; a <= ranges[i][1]; ++a) {
            boxrig_unicode_cluster_analyzer first = {0};
            CHECK(boxrig_unicode_cluster_analyzer_accept(&first, a, false, false));
            for (size_t j = 0; j < 3; ++j) {
                for (int32_t b = ranges[j][0]; b <= ranges[j][1]; ++b) {
                    int32_t state = 0;
                    boxrig_unicode_cluster_analyzer next = first;
                    CHECK(boxrig_unicode_grapheme_break(a, b, &state));
                    CHECK(!boxrig_unicode_cluster_analyzer_accept(&next, b, false, false));
                }
            }
            CHECK(boxrig_unicode_cluster_analyzer_accept(&first, 0x301, false, false));
        }
    }
    return true;
}

static bool test_styled_scalars(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.columns = 12;
    config.rows = 3;
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    const char *input = "\033[31mA\xcc\x81\033[32m▀\033[34m⣿\033[2b";
    for (size_t i = 0; input[i]; ++i) {
        size_t used;
        CHECK(boxrig_terminal_feed(terminal, (const uint8_t *)input + i, 1, &used) ==
              BOXRIG_STATUS_OK && used == 1);
    }
    const char *expected[] = {"A\xcc\x81", "▀", "⣿", "⣿", "⣿"};
    for (size_t i = 0; i < 5; ++i) {
        boxrig_cell_view cell;
        CHECK(boxrig_terminal_get_cell(terminal, 0, i, &cell) == BOXRIG_STATUS_OK);
        CHECK(cell.text_length == strlen(expected[i]) && cell.column_width == 1);
        CHECK(memcmp(cell.text, expected[i], cell.text_length) == 0);
    }
    CHECK(check_against_full_sync(terminal));
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_hidden_cursor_damage(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {}
    CHECK(feed_and_check(terminal, "\033[?25l\033[4;79H\033[8;2H"));
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(dirty.row == 0 && dirty.column == 0 && dirty.column_count == 1);
    CHECK(!boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(feed_and_check(terminal, "\033[8;70HA\033[8;2H"));
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(dirty.row == 7 && dirty.column == 69 && dirty.column_count == 1);
    CHECK(!boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(feed_and_check(terminal, "\033[?25h"));
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(dirty.row == 7 && dirty.column == 1 && dirty.column_count == 1);
    CHECK(!boxrig_terminal_take_dirty(terminal, &dirty));
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_unchanged_run_damage(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    CHECK(feed_and_check(terminal, "\033[?25l▀  A  B  "));
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {}
    CHECK(feed_and_check(terminal, "\r▀  A  C  "));
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(dirty.column == 6 && dirty.column_count == 1);
    CHECK(!boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(feed_and_check(terminal, "\r▀  A  C  "));
    CHECK(!boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(feed_and_check(terminal, "\033[4b\033[1;3H\033[41m A"));
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty));
    CHECK(dirty.column == 2 && dirty.column_count == 11);
    boxrig_terminal_destroy(terminal);
    return true;
}

static bool test_render_spans(void)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.columns = 8;
    config.rows = 3;
    boxrig_terminal *terminal = NULL;
    CHECK(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    const char *changes[] = {"\033[31;44;1;4:3;58;5;42mA界a\xcc\x81\033[?5h", "\033[?1049h\033[7mB", "\033[?1049l"};
    for (size_t step = 0; step < sizeof(changes) / sizeof(*changes); ++step) {
        CHECK(feed_and_check(terminal, changes[step]));
        boxrig_render_cell cells[6];
        CHECK(boxrig_terminal_get_render_cells(terminal, 0, 1, 6, cells) == BOXRIG_STATUS_OK);
        for (size_t i = 0; i < 6; ++i) {
            boxrig_cell_view ref;
            CHECK(boxrig_terminal_get_cell(terminal, 0, 1 + i, &ref) == BOXRIG_STATUS_OK);
            CHECK(cells[i].text_length == ref.text_length);
            CHECK(!memcmp(cells[i].text, ref.text, ref.text_length));
            CHECK(cells[i].attributes == ref.attributes);
            CHECK(cells[i].underline_style == ref.underline_style);
            CHECK(cells[i].underline_color.kind == ref.underline_color.kind);
            CHECK(cells[i].underline_color.index == ref.underline_color.index);
            CHECK(cells[i].continuation == ref.continuation && cells[i].column_width == ref.column_width);
            CHECK(cells[i].foreground.kind == ref.foreground.kind && cells[i].foreground.index == ref.foreground.index);
            CHECK(cells[i].background.kind == ref.background.kind && cells[i].background.index == ref.background.index);
        }
        CHECK(boxrig_terminal_get_render_cells(terminal, 0, 3, SIZE_MAX, cells) == BOXRIG_STATUS_INVALID_ARGUMENT);
        CHECK(boxrig_terminal_get_render_cells(terminal, 3, 0, 1, cells) == BOXRIG_STATUS_INVALID_ARGUMENT);
        CHECK(boxrig_terminal_get_render_cells(terminal, 0, 0, 1, NULL) == BOXRIG_STATUS_INVALID_ARGUMENT);
    }
    boxrig_dirty dirty;
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty) && dirty.row == 0);
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty) && dirty.row == 1);
    CHECK(feed_and_check(terminal, "\033[HA"));
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty) && dirty.row == 0);
    CHECK(boxrig_terminal_take_dirty(terminal, &dirty) && dirty.row == 2);
    CHECK(!boxrig_terminal_take_dirty(terminal, &dirty));
    boxrig_terminal_destroy(terminal);
    return true;
}

int main(void)
{
    if (!test_unchanged_run_damage()) return 1;
    if (!test_hidden_cursor_damage()) return 1;
    if (!test_graphic_boundaries()) return 1;
    if (!test_rendition_without_text_mutation()) return 1;
    if (!test_independent_documents()) return 1;
    if (!test_render_spans()) return 1;
    if (!test_styled_scalars()) return 1;
    if (!test_visual_updates_preserve_text()) return 1;
    if (!test_single_width_overwrite()) return 1;
    if (!test_wrapped_tail_edit(16) || !test_wrapped_tail_edit(96)) return 1;
    if (!test_image_payload_does_not_rescan_text()) {
        return 1;
    }
    if (!test_reflow_preserves_moved_line_identity()) {
        return 1;
    }
    if (!test_projected_text_end()) {
        return 1;
    }
    if (!test_history_sync_boundaries()) {
        return 1;
    }
    puts("text sync tests passed");
    return 0;
}
