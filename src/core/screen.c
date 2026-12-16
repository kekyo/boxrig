/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "terminal_internal.h"

#include <float.h>
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

#define BOXRIG_MAX_SCREEN_CELLS ((size_t)16 * 1024u * 1024u)

boxrig_status boxrig_screen_measure_text_cluster(const boxrig_screen *screen,
    const uint8_t *text, size_t text_length, uint32_t attributes,
    boxrig_text_cluster_measurement *measurement_out)
{
    boxrig_text_cluster_measurement measurement;
    if (measurement_out == NULL) return BOXRIG_STATUS_INVALID_ARGUMENT;
    boxrig_status status = boxrig_unicode_measure_text_cluster(text, text_length,
        screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_WIDE,
        screen->emoji_variation_width == BOXRIG_EMOJI_VARIATION_WIDTH_WIDE,
        &measurement);
    if (status != BOXRIG_STATUS_OK) return status;
    measurement.font_dependent = screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_FONT &&
        boxrig_unicode_text_is_ambiguous(text, measurement.text_length);
    if (measurement.font_dependent && screen->font_width_resolver != NULL) {
        double ratio = screen->font_width_resolver(screen->font_width_context,
            text, measurement.text_length, attributes);
        if (isfinite(ratio) && ratio > 0) {
            double tolerance = DBL_EPSILON * 8 * (ratio > 1 ? ratio : 1);
            if (ratio > UINT8_MAX + tolerance) return BOXRIG_STATUS_LIMIT_EXCEEDED;
            unsigned int width = (unsigned int)ratio;
            if (ratio - width > tolerance) width++;
            measurement.column_width = (uint8_t)(width == 0 ? 1 : width);
        }
    }
    *measurement_out = measurement;
    return BOXRIG_STATUS_OK;
}

/* Active-buffer aliases keep screen operations independent of buffer choice. */
#define cells active->cell_storage
#define cursor_row active->cursor.row
#define cursor_column active->cursor.column
#define saved_cursor_row active->saved_cursor.row
#define saved_cursor_column active->saved_cursor.column
#define saved_cursor_visible active->saved_cursor.visible
#define saved_style active->saved_cursor.style
#define scroll_top active->scroll_region_top
#define scroll_bottom active->scroll_region_bottom
#define wrap_pending active->pending_wrap

static void clear_history(boxrig_screen *screen);
static size_t move_cursor_utf16(
    boxrig_screen *screen,
    size_t amount,
    bool forward);

static boxrig_color default_color(void)
{
    boxrig_color color;

    memset(&color, 0, sizeof(color));
    color.kind = BOXRIG_COLOR_DEFAULT;
    return color;
}

static boxrig_cell_style default_style(void)
{
    boxrig_cell_style style;

    style.attributes = 0;
    style.underline_style = BOXRIG_UNDERLINE_NONE;
    style.underline_color = default_color();
    style.foreground = default_color();
    style.background = default_color();
    style.protected_cell = false;
    return style;
}

static bool checked_cell_count(
    size_t rows,
    size_t columns,
    size_t *count_out)
{
    if (rows == 0 || columns == 0 || rows > SIZE_MAX / columns) {
        return false;
    }
    *count_out = rows * columns;
    return *count_out <= BOXRIG_MAX_SCREEN_CELLS;
}

static boxrig_cell *cell_at(
    boxrig_screen *screen,
    size_t row,
    size_t column)
{
    return &screen->active->row_cells[row][column];
}

static void release_cell_text(boxrig_cell *cell)
{
    if (cell->text_length > BOXRIG_CELL_INLINE_BYTES) {
        free(cell->text_storage.heap);
    }
}

/* A move transfers this reference with the cell; a new handle assignment
 * retains it, and overwriting or destroying the owning cell releases it.
 * Resize temporaries use NULL and are counted together after commit.
 * Invalid ownership is a core invariant failure. Use portable C termination
 * without introducing platform-specific assertion runtime dependencies. */
static inline void retain_cell_hyperlink(boxrig_terminal *owner, uint32_t handle)
{
    if (handle == 0u || owner == NULL) return;
    if (handle > owner->hyperlink_slot_count) abort();
    boxrig_hyperlink_entry *entry = &owner->hyperlinks[handle - 1u];
    if (entry->uri == NULL) abort();
    entry->cell_references++;
}

static inline void release_cell_hyperlink(boxrig_terminal *owner, uint32_t handle)
{
    if (handle == 0u || owner == NULL) return;
    if (handle > owner->hyperlink_slot_count) abort();
    boxrig_hyperlink_entry *entry = &owner->hyperlinks[handle - 1u];
    if (entry->uri == NULL || entry->cell_references == 0u) abort();
    entry->cell_references--;
}

static void count_cell_hyperlinks(
    boxrig_terminal *terminal, const boxrig_cell *cell_storage, size_t count)
{
    if (cell_storage == NULL) return;
    for (size_t index = 0u; index < count; index++) {
        boxrig_text_workload_observe_hyperlink_scan_cells(1u);
        uint32_t handle = cell_storage[index].hyperlink_handle;
        if (handle != 0u && handle <= terminal->hyperlink_slot_count) {
            terminal->hyperlinks[handle - 1u].cell_references++;
        }
    }
}

static void recount_hyperlinks(boxrig_terminal *terminal)
{
    if (terminal == NULL || terminal->hyperlink_slot_count == 0u) return;
    /* A resize can transfer history storage and clone visible cells. Recount
     * only after commit; failed replacements never affect live references. */
    for (size_t index = 0u; index < terminal->hyperlink_slot_count; index++) {
        terminal->hyperlinks[index].cell_references = 0u;
    }
    size_t count = terminal->screen.rows * terminal->screen.columns;
    count_cell_hyperlinks(terminal, terminal->screen.primary.cell_storage, count);
#if BOXRIG_FEATURE_ALT_SCREEN
    count_cell_hyperlinks(terminal, terminal->screen.alternate.cell_storage, count);
#endif
    for (size_t index = 0u; index < terminal->screen.history_count; index++) {
        boxrig_screen *screen = &terminal->screen;
        const boxrig_history_line *line = &screen->history[
            (screen->history_start + index) % screen->history_capacity];
        if (line->encoded && !line->has_links) continue;
        count_cell_hyperlinks(terminal,
            boxrig_history_read(screen, index), screen->columns);
    }
}

static void cell_destroy(boxrig_terminal *owner, boxrig_cell *cell)
{
    release_cell_hyperlink(owner, cell->hyperlink_handle);
    release_cell_text(cell);
    memset(cell, 0, sizeof(*cell));
}

static inline void set_blank(boxrig_terminal *owner, boxrig_cell *cell, boxrig_cell_style style)
{
    release_cell_hyperlink(owner, cell->hyperlink_handle);
    release_cell_text(cell);
    memset(&cell->text_storage, 0, sizeof(cell->text_storage));
    cell->text_length = 0;
    cell->column_width = 1;
    cell->continuation = false;
    cell->hyperlink_handle = 0;
    style.protected_cell = false;
    cell->style = style;
}

static boxrig_status append_cell_text(
    boxrig_cell *cell,
    const uint8_t *text,
    size_t text_length)
{
    char *replacement;

    if (text_length == 0) {
        return BOXRIG_STATUS_OK;
    }
    if (cell->text_length > SIZE_MAX - text_length) {
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    }
    size_t length = cell->text_length + text_length;
    if (length <= BOXRIG_CELL_INLINE_BYTES) {
        memcpy(cell->text_storage.bytes + cell->text_length, text, text_length);
        cell->text_length = length;
        return BOXRIG_STATUS_OK;
    }
    if (cell->text_length <= BOXRIG_CELL_INLINE_BYTES) {
        replacement = malloc(length);
        if (replacement != NULL && cell->text_length != 0) {
            memcpy(replacement, cell->text_storage.bytes, cell->text_length);
        }
    } else {
        replacement = realloc(cell->text_storage.heap, length);
    }
    if (replacement == NULL) {
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    memcpy(replacement + cell->text_length, text, text_length);
    cell->text_storage.heap = replacement;
    cell->text_length = length;
    return BOXRIG_STATUS_OK;
}

#if BOXRIG_FEATURE_ALT_SCREEN
static boxrig_status clone_cell(boxrig_cell *destination, const boxrig_cell *source)
{
    char *text = NULL;

    if (source->text_length > BOXRIG_CELL_INLINE_BYTES) {
        text = malloc(source->text_length);
        if (text == NULL) {
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
        memcpy(text, boxrig_cell_text(source), source->text_length);
    }
    release_cell_text(destination);
    *destination = *source;
    if (source->text_length > BOXRIG_CELL_INLINE_BYTES) {
        destination->text_storage.heap = text;
    } else if (source->borrowed_text && source->text_length) {
        memcpy(destination->text_storage.bytes, boxrig_cell_text(source), source->text_length);
    }
    destination->borrowed_text = false;
    return BOXRIG_STATUS_OK;
}
#endif

static boxrig_status clone_cell_into_uninitialized(
    boxrig_cell *destination, const boxrig_cell *source)
{
    char *text = NULL;

    /* Publish the cell only after its text is owned; failure leaves the
     * destination outside the reflow row's initialized prefix. */
    if (source->text_length > BOXRIG_CELL_INLINE_BYTES) {
        text = malloc(source->text_length);
        if (text == NULL) {
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
        memcpy(text, boxrig_cell_text(source), source->text_length);
    }
    *destination = *source;
    if (text != NULL) {
        destination->text_storage.heap = text;
    } else if (source->borrowed_text && source->text_length) {
        memcpy(destination->text_storage.bytes, boxrig_cell_text(source), source->text_length);
    }
    destination->borrowed_text = false;
    return BOXRIG_STATUS_OK;
}

static inline void move_cell(boxrig_terminal *owner, boxrig_cell *destination, boxrig_cell *source)
{
    if (destination == source) {
        return;
    }
    release_cell_hyperlink(owner, destination->hyperlink_handle);
    release_cell_text(destination);
    *destination = *source;
    memset(source, 0, sizeof(*source));
    source->column_width = 1;
}

static bool color_is_default(boxrig_color color)
{
    return color.kind == BOXRIG_COLOR_DEFAULT;
}

static bool cell_is_reflow_empty(const boxrig_cell *cell)
{
    return !cell->continuation && cell->text_length == 0 &&
           cell->column_width == 1 && cell->hyperlink_handle == 0 &&
           cell->style.attributes == 0 &&
           cell->style.underline_style == BOXRIG_UNDERLINE_NONE &&
           color_is_default(cell->style.underline_color) &&
           color_is_default(cell->style.foreground) &&
           color_is_default(cell->style.background) &&
           !cell->style.protected_cell;
}

static void destroy_cells(boxrig_terminal *owner, boxrig_cell *cells_to_destroy, size_t count)
{
    size_t index;

    if (cells_to_destroy == NULL) {
        return;
    }
    for (index = 0; index < count; index++) {
        cell_destroy(owner, &cells_to_destroy[index]);
    }
    free(cells_to_destroy);
}

static void destroy_history_line(boxrig_screen *screen, boxrig_terminal *owner,
    boxrig_history_line *line, size_t initialized_columns)
{
    if (line->encoded) {
        if (owner != NULL && line->has_links) {
            const boxrig_cell *row = boxrig_history_decode(screen->history_cache, line);
            for (size_t col = 0; col < initialized_columns; col++)
                release_cell_hyperlink(owner, row[col].hyperlink_handle);
        }
        boxrig_history_block_release(line->storage.block);
    } else {
        destroy_cells(owner, line->storage.raw, initialized_columns);
    }
    line->storage.raw = NULL;
    line->encoded = false;
}

/* Packing transfers the existing hyperlink ownership; it never retains or
 * releases handles. Allocation failure during ordinary output keeps the row. */
static void pack_owned_row(boxrig_history_line *line, size_t columns)
{
    if (line->encoded || line->storage.raw == NULL) return;
    boxrig_cell *raw = line->storage.raw;
    (void)boxrig_history_pack_row(line, raw, columns);
    if (line->encoded) destroy_cells(NULL, raw, columns);
}

static bool visible_history(const boxrig_screen *screen, size_t logical_row)
{
    size_t first = screen->history_count - screen->viewport_offset;
    return !screen->alternate_active && logical_row >= first &&
        logical_row - first < screen->rows;
}

void boxrig_screen_change_history_view(boxrig_screen *screen, size_t offset)
{
    size_t old = screen->viewport_offset;
    screen->viewport_offset = offset;
    if (screen->history_cache == NULL) return;
    for (size_t i = 0; i < old && i < screen->rows; i++) {
        size_t logical = screen->history_count - old + i;
        if (!visible_history(screen, logical) &&
            !screen->history[(screen->history_start + logical) % screen->history_capacity].encoded) {
            screen->history_pack_pending = true;
            break;
        }
    }
    boxrig_history_refresh_view(screen);
}

/* A row can already be visible when compression is enabled. Move its first
 * allocation to the next input mutation so navigation always uses reserved memory. */
void boxrig_screen_pack_pending_history(boxrig_screen *screen)
{
    if (!screen->history_pack_pending) return;
    screen->history_pack_pending = false;
    for (size_t i = 0; i < screen->history_count; i++) {
        if (!visible_history(screen, i))
            pack_owned_row(&screen->history[(screen->history_start + i) % screen->history_capacity],
                screen->columns);
    }
    (void)boxrig_history_seal(screen, 0, screen->history_count);
}

static void damage_interval(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end)
{
    if (end > screen->columns) {
        end = screen->columns;
    }
    if (screen->dirty_start[row] > start) {
        screen->dirty_start[row] = start;
    }
    if (screen->dirty_end[row] < end) {
        screen->dirty_end[row] = end;
    }
    if (screen->graphics_sink.text_row_changed != NULL) {
        screen->graphics_sink.text_row_changed(screen->owner, row);
    }
}

static void mark_text(boxrig_screen *screen, size_t row)
{
    screen->text_sync_pending |= screen->active == &screen->primary
        ? BOXRIG_SYNC_PRIMARY : BOXRIG_SYNC_ALTERNATE;
    screen->active->text_fragments[row].needs_sync = true;
}

static void mark_interval(boxrig_screen *screen, size_t row, size_t start, size_t end)
{
    if (row >= screen->rows || start >= end || start >= screen->columns) return;
    mark_text(screen, row);
    damage_interval(screen, row, start, end);
}

static void mark_cursor(boxrig_screen *screen)
{
    /* Hide/show marks the visible endpoint. Motion while hidden must not
     * extend a real edit to every column the cursor happens to cross. */
    if (!screen->cursor_visible) return;
    damage_interval(
        screen,
        screen->cursor_row,
        screen->cursor_column,
        screen->cursor_column + 1);
}

void boxrig_screen_damage_all(boxrig_screen *screen)
{
    for (size_t row = 0; row < screen->rows; row++) {
        screen->dirty_start[row] = 0;
        screen->dirty_end[row] = screen->columns;
        if (screen->graphics_sink.text_row_changed != NULL) {
            screen->graphics_sink.text_row_changed(screen->owner, row);
        }
    }
}

void boxrig_screen_mark_all(boxrig_screen *screen)
{
    for (size_t row = 0; row < screen->rows; ++row) mark_text(screen, row);
    boxrig_screen_damage_all(screen);
}

static void initialize_tabs(boxrig_screen *screen)
{
    size_t column;

    memset(screen->tab_stops, 0, screen->columns * sizeof(*screen->tab_stops));
    for (column = 8; column < screen->columns; column += 8) {
        screen->tab_stops[column] = true;
    }
}

boxrig_status boxrig_screen_initialize_configured(
    boxrig_screen *screen,
    size_t rows,
    size_t columns,
    size_t scrollback_capacity,
    boxrig_ambiguous_width ambiguous_width,
    boxrig_emoji_variation_width emoji_variation_width,
    boxrig_cursor_column_mode cursor_column_mode)
{
    size_t cell_count;
    size_t index;

    memset(screen, 0, sizeof(*screen));
    screen->active = &screen->primary;
    if (!checked_cell_count(rows, columns, &cell_count) ||
        scrollback_capacity > BOXRIG_SCROLLBACK_CAPACITY_MAX) {
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    }
    screen->rows = rows;
    screen->columns = columns;
    screen->cells = calloc(cell_count, sizeof(*screen->cells));
    screen->primary.row_cells = calloc(rows, sizeof(*screen->primary.row_cells));
    screen->primary.line_soft_wrapped = calloc(
        rows, sizeof(*screen->primary.line_soft_wrapped));
    screen->primary.text_fragments = calloc(
        rows, sizeof(*screen->primary.text_fragments));
#if BOXRIG_FEATURE_ALT_SCREEN
    screen->alternate.cell_storage = calloc(
        cell_count, sizeof(*screen->alternate.cell_storage));
    screen->alternate.row_cells = calloc(rows, sizeof(*screen->alternate.row_cells));
    screen->alternate.line_soft_wrapped = calloc(
        rows, sizeof(*screen->alternate.line_soft_wrapped));
    screen->alternate.text_fragments = calloc(
        rows, sizeof(*screen->alternate.text_fragments));
#endif
    screen->tab_stops = calloc(columns, sizeof(*screen->tab_stops));
    screen->dirty_start = malloc(rows * sizeof(*screen->dirty_start));
    screen->dirty_end = calloc(rows, sizeof(*screen->dirty_end));
    if (scrollback_capacity != 0) {
        screen->history = calloc(
            scrollback_capacity,
            sizeof(*screen->history));
    }
    if (screen->cells == NULL || screen->primary.row_cells == NULL ||
        screen->primary.line_soft_wrapped == NULL ||
        screen->primary.text_fragments == NULL ||
#if BOXRIG_FEATURE_ALT_SCREEN
        screen->alternate.cell_storage == NULL ||
        screen->alternate.row_cells == NULL ||
        screen->alternate.line_soft_wrapped == NULL ||
        screen->alternate.text_fragments == NULL ||
#endif
        screen->tab_stops == NULL || screen->dirty_start == NULL ||
        screen->dirty_end == NULL ||
        (scrollback_capacity != 0 && screen->history == NULL)) {
        boxrig_screen_destroy(screen);
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    screen->history_capacity = scrollback_capacity;
    screen->ambiguous_width = ambiguous_width;
    screen->emoji_variation_width = emoji_variation_width;
    screen->cursor_column_mode = cursor_column_mode;
    screen->active_buffer_revision = 1;
    screen->style = default_style();
    screen->saved_style = screen->style;
    screen->cursor_visible = true;
    screen->saved_cursor_visible = true;
    screen->auto_wrap = true;
    screen->cursor_shape = BOXRIG_CURSOR_BLOCK;
    screen->cursor_blinking = true;
    screen->scroll_top = 0;
    screen->scroll_bottom = rows - 1;
    screen->primary.horizontal_margin_left = 0;
    screen->primary.horizontal_margin_right = columns - 1;
    screen->primary.saved_cursor.auto_wrap = true;
#if BOXRIG_FEATURE_ALT_SCREEN
    screen->alternate.scroll_region_top = 0;
    screen->alternate.scroll_region_bottom = rows - 1;
    screen->alternate.horizontal_margin_left = 0;
    screen->alternate.horizontal_margin_right = columns - 1;
    screen->alternate.saved_cursor.visible = true;
    screen->alternate.saved_cursor.auto_wrap = true;
    screen->alternate.saved_cursor.style = screen->style;
#endif
    initialize_tabs(screen);
    for (index = 0; index < cell_count; index++) {
        set_blank(screen->owner, &screen->cells[index], screen->style);
#if BOXRIG_FEATURE_ALT_SCREEN
        set_blank(screen->owner, &screen->alternate.cell_storage[index], screen->style);
#endif
    }
    for (index = 0; index < rows; index++) {
        screen->primary.row_cells[index] =
            &screen->primary.cell_storage[index * columns];
#if BOXRIG_FEATURE_ALT_SCREEN
        screen->alternate.row_cells[index] =
            &screen->alternate.cell_storage[index * columns];
#endif
    }
    boxrig_screen_text_initialize(screen);
    boxrig_screen_damage_all(screen);
    return BOXRIG_STATUS_OK;
}

boxrig_status boxrig_screen_initialize(
    boxrig_screen *screen,
    size_t rows,
    size_t columns)
{
    return boxrig_screen_initialize_configured(
        screen,
        rows,
        columns,
        0,
        BOXRIG_AMBIGUOUS_WIDTH_NARROW,
        BOXRIG_EMOJI_VARIATION_WIDTH_PRESERVE,
        BOXRIG_CURSOR_COLUMN_MODE_TERMINAL);
}

void boxrig_screen_destroy(boxrig_screen *screen)
{
    size_t index;
    size_t cell_count = screen->rows * screen->columns;

    for (index = 0; index < screen->history_capacity; index++) {
        destroy_history_line(screen, screen->owner, &screen->history[index], screen->columns);
    }
    boxrig_history_cache_destroy(screen->history_cache);
    free(screen->last_printed_text);
    free(screen->history);
    free(screen->dirty_end);
    free(screen->dirty_start);
    free(screen->tab_stops);
    free(screen->alternate.text_fragments);
    free(screen->alternate.line_soft_wrapped);
    free(screen->alternate.row_cells);
    destroy_cells(screen->owner, screen->alternate.cell_storage, cell_count);
    free(screen->primary.text_fragments);
    free(screen->primary.line_soft_wrapped);
    free(screen->primary.row_cells);
    destroy_cells(screen->owner, screen->primary.cell_storage, cell_count);
    memset(screen, 0, sizeof(*screen));
}

boxrig_status boxrig_screen_set_history_compression(
    boxrig_screen *screen, boxrig_scrollback_compression mode)
{
    if (mode != BOXRIG_SCROLLBACK_COMPRESSION_NONE && mode != BOXRIG_SCROLLBACK_COMPRESSION_PACKED &&
        (!BOXRIG_FEATURE_HISTORY_DEFLATE || mode != BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1))
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    if (mode == screen->history_mode) return BOXRIG_STATUS_OK;
    boxrig_screen next = *screen;
    next.history_mode = mode;
    next.history_cache = NULL;
    if (mode != BOXRIG_SCROLLBACK_COMPRESSION_NONE) {
        next.history_cache = boxrig_history_cache_create(screen->rows, screen->columns, mode);
        if (next.history_cache == NULL) return BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    boxrig_status status = BOXRIG_STATUS_OK;
    next.history = NULL;
    if (screen->history_capacity) {
        next.history = calloc(screen->history_capacity, sizeof(*next.history));
        if (next.history == NULL) status = BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    next.history_start = 0;
    for (size_t i = 0; status == BOXRIG_STATUS_OK && i < screen->history_count; i++) {
        const boxrig_cell *source = boxrig_history_read(screen, i);
        const boxrig_history_line *old = &screen->history[(screen->history_start + i) % screen->history_capacity];
        boxrig_history_line *line = &next.history[i];
        line->text = old->text;
        line->soft_wrapped = old->soft_wrapped;
        if (next.history_cache && !visible_history(screen, i))
            status = boxrig_history_pack_row(line, source, screen->columns);
        if (status != BOXRIG_STATUS_OK || line->encoded) continue;
        line->storage.raw = calloc(screen->columns, sizeof(boxrig_cell));
        if (line->storage.raw == NULL) {
            status = BOXRIG_STATUS_OUT_OF_MEMORY;
            break;
        }
        for (size_t col = 0; col < screen->columns && status == BOXRIG_STATUS_OK; col++)
            status = clone_cell_into_uninitialized(&line->storage.raw[col], &source[col]);
    }
    if (status == BOXRIG_STATUS_OK)
        status = boxrig_history_seal(&next, 0, next.history_count);
    if (status != BOXRIG_STATUS_OK) {
        if (next.history != NULL) {
            for (size_t i = 0; i < next.history_count; i++)
                destroy_history_line(&next, NULL, &next.history[i], next.columns);
        }
        free(next.history);
        boxrig_history_cache_destroy(next.history_cache);
        return status;
    }
    for (size_t i = 0; i < screen->history_capacity; i++)
        destroy_history_line(screen, NULL, &screen->history[i], screen->columns);
    free(screen->history);
    boxrig_history_cache_destroy(screen->history_cache);
    screen->history = next.history;
    screen->history_start = 0;
    screen->history_cache = next.history_cache;
    screen->history_mode = mode;
    screen->history_pack_pending = false;
    boxrig_history_refresh_view(screen);
    return BOXRIG_STATUS_OK;
}

boxrig_status boxrig_screen_set_scrollback_capacity(
    boxrig_screen *screen,
    size_t row_capacity)
{
    boxrig_history_line *replacement = NULL;
    size_t retained_count;
    size_t discarded_count;
    size_t old_viewport_offset;
    size_t old_viewport_row;
    bool anchor_retained;
    bool viewport_changed;
    size_t index;

    if (row_capacity > BOXRIG_SCROLLBACK_CAPACITY_MAX) {
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    }
    if (row_capacity == screen->history_capacity) {
        return BOXRIG_STATUS_OK;
    }
    if (row_capacity != 0) {
        if (screen->test_scrollback_allocation_countdown != 0) {
            screen->test_scrollback_allocation_countdown--;
            if (screen->test_scrollback_allocation_countdown == 0) {
                return BOXRIG_STATUS_OUT_OF_MEMORY;
            }
        }
        replacement = calloc(row_capacity, sizeof(*replacement));
        if (replacement == NULL) {
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
    }

    retained_count = screen->history_count < row_capacity
                         ? screen->history_count
                         : row_capacity;
    discarded_count = screen->history_count - retained_count;
    old_viewport_offset = screen->viewport_offset;
    old_viewport_row = screen->history_count - old_viewport_offset;
    anchor_retained = old_viewport_offset == 0 ||
                      old_viewport_row >= discarded_count;
    viewport_changed = old_viewport_offset != 0 && !anchor_retained;

    if (discarded_count != 0 &&
        screen->graphics_sink.viewport_will_change != NULL) {
        screen->graphics_sink.viewport_will_change(screen->owner);
    }
    for (index = 0; index < retained_count; index++) {
        size_t logical_row = discarded_count + index;
        size_t slot = (screen->history_start + logical_row) %
                      screen->history_capacity;

        replacement[index] = screen->history[slot];
        screen->history[slot].storage.raw = NULL;
        screen->history[slot].encoded = false;
        screen->history[slot].soft_wrapped = false;
    }
    for (index = 0; index < screen->history_capacity; index++) {
        destroy_history_line(screen, screen->owner,
            &screen->history[index],
            screen->columns);
    }
    free(screen->history);
    screen->history = replacement;
    screen->history_capacity = row_capacity;
    screen->history_start = 0;
    screen->history_count = retained_count;
    if (screen->primary.output_origin_row < -(int32_t)retained_count) {
        screen->primary.output_origin_row = -(int32_t)retained_count - 1;
        screen->primary.output_origin_column = 0;
    }
    screen->text_history_sync_start = 0;
    if (discarded_count != 0) {
        if (retained_count != 0) {
            screen->history[0].text.needs_sync = true;
        } else if (screen->rows != 0) {
            screen->primary.text_fragments[0].needs_sync = true;
        }
    }
    if (old_viewport_offset == 0) {
        screen->viewport_offset = 0;
        screen->viewport_anchor_column = 0;
    } else if (anchor_retained) {
        screen->viewport_offset = old_viewport_offset;
    } else {
        screen->viewport_offset = retained_count;
        screen->viewport_anchor_column = 0;
    }
    boxrig_history_advance_head(screen, discarded_count);
    if (discarded_count) boxrig_history_forget_reads(screen->history_cache);
    boxrig_history_refresh_view(screen);
    if (viewport_changed && !screen->alternate_active) {
        boxrig_screen_mark_all(screen);
    }
    if (discarded_count != 0 &&
        screen->graphics_sink.viewport_did_change != NULL) {
        screen->graphics_sink.viewport_did_change(screen->owner);
    }
    if (discarded_count != 0) {
        screen->text_revision++;
        if (screen->text_revision == 0) {
            screen->text_revision = 1;
        }
    }
    boxrig_screen_text_sync(screen);
    return BOXRIG_STATUS_OK;
}

static size_t clamp_index(size_t value, size_t count)
{
    return value < count ? value : count - 1;
}

static boxrig_cell *buffer_cell_at(
    boxrig_screen_buffer *buffer,
    size_t row,
    size_t column)
{
    return &buffer->row_cells[row][column];
}

const boxrig_cell *boxrig_screen_view_cell(
    const boxrig_screen *screen,
    size_t row,
    size_t column)
{
    size_t combined_row;

    if (screen->alternate_active) {
        return &screen->alternate.row_cells[row][column];
    }
    combined_row = screen->history_count + row - screen->viewport_offset;
    if (combined_row < screen->history_count) {
        return &boxrig_history_read(screen, combined_row)[column];
    }
    return &screen->primary.row_cells[
        combined_row - screen->history_count][column];
}

static void repair_buffer_wide_cells(
    boxrig_terminal *owner,
    boxrig_screen_buffer *buffer,
    size_t columns,
    size_t row,
    boxrig_cell_style style)
{
    size_t column;

    for (column = 0; column < columns; column++) {
        boxrig_cell *cell = buffer_cell_at(buffer, row, column);
        size_t continuation;
        bool valid = true;

        if (cell->continuation || cell->column_width <= 1) {
            continue;
        }
        if ((size_t)cell->column_width > columns - column) {
            valid = false;
        } else {
            for (continuation = 1;
                 continuation < (size_t)cell->column_width;
                 continuation++) {
                if (!buffer_cell_at(
                         buffer,
                         row,
                         column + continuation)->continuation) {
                    valid = false;
                    break;
                }
            }
        }
        if (!valid) {
            set_blank(owner, cell, style);
        }
    }
    for (column = 0; column < columns; column++) {
        boxrig_cell *cell = buffer_cell_at(buffer, row, column);
        size_t origin = column;

        if (!cell->continuation) {
            continue;
        }
        while (origin > 0 &&
               buffer_cell_at(buffer, row, origin)->continuation) {
            origin--;
        }
        if (origin == column ||
            buffer_cell_at(buffer, row, origin)->continuation ||
            (size_t)buffer_cell_at(
                buffer, row, origin)->column_width <=
                column - origin) {
            set_blank(owner, cell, style);
        }
    }
}

static void copy_buffer_state_for_resize(
    boxrig_screen_buffer *destination,
    const boxrig_screen_buffer *source,
    size_t old_rows,
    size_t old_columns,
    size_t rows,
    size_t columns)
{
    destination->cursor.row = clamp_index(source->cursor.row, rows);
    destination->cursor.column = clamp_index(source->cursor.column, columns);
    destination->saved_cursor = source->saved_cursor;
    destination->saved_cursor.row = clamp_index(
        destination->saved_cursor.row, rows);
    destination->saved_cursor.column = clamp_index(
        destination->saved_cursor.column, columns);
    destination->saved_cursor.pending_wrap = source->saved_cursor.pending_wrap &&
        source->saved_cursor.column == columns - 1;
    destination->scroll_region_top = clamp_index(
        source->scroll_region_top, rows);
    destination->scroll_region_bottom =
        source->scroll_region_bottom == old_rows - 1
            ? rows - 1
            : clamp_index(source->scroll_region_bottom, rows);
    if (destination->scroll_region_top >=
        destination->scroll_region_bottom) {
        destination->scroll_region_top = 0;
        destination->scroll_region_bottom = rows - 1;
    }
    destination->horizontal_margin_left = clamp_index(
        source->horizontal_margin_left, columns);
    destination->horizontal_margin_right =
        source->horizontal_margin_right == old_columns - 1
            ? columns - 1
            : clamp_index(source->horizontal_margin_right, columns);
    if (destination->horizontal_margin_left >=
        destination->horizontal_margin_right) {
        destination->horizontal_margin_left = 0;
        destination->horizontal_margin_right = columns - 1;
    }
    destination->pending_wrap = false;
}

#if BOXRIG_FEATURE_ALT_SCREEN
static boxrig_status copy_buffer_for_resize(
    boxrig_screen_buffer *destination,
    const boxrig_screen_buffer *source,
    size_t old_rows,
    size_t old_columns,
    size_t rows,
    size_t columns,
    boxrig_cell_style style)
{
    size_t copy_rows = rows < old_rows ? rows : old_rows;
    size_t copy_columns = columns < old_columns ? columns : old_columns;

    for (size_t row = 0; row < copy_rows; row++) {
        for (size_t column = 0; column < copy_columns; column++) {
            boxrig_status status = clone_cell(
                &destination->row_cells[row][column],
                &source->row_cells[row][column]);

            if (status != BOXRIG_STATUS_OK) {
                return status;
            }
        }
        destination->line_soft_wrapped[row] =
            source->line_soft_wrapped[row];
        destination->text_fragments[row] = source->text_fragments[row];
        /* Cropping and wide-cell repair can change the projected line. */
        destination->text_fragments[row].needs_sync = true;
        repair_buffer_wide_cells(NULL, destination, columns, row, style);
    }
    copy_buffer_state_for_resize(destination, source, old_rows, old_columns,
        rows, columns);
    /* The alternate grid clips rows at the bottom and has no scrollback. */
    if (rows == old_rows) {
        destination->output_origin_row = source->output_origin_row;
    } else if (rows < old_rows) {
        if (source->output_origin_row < 0 || source->cursor.row >= rows)
            destination->output_origin_row = -1;
        for (size_t row = rows; row < old_rows && destination->output_origin_row == 0; row++) {
            for (size_t column = 0; column < old_columns; column++) {
                if (!cell_is_reflow_empty(&source->row_cells[row][column])) {
                    destination->output_origin_row = -1;
                    break;
                }
            }
        }
    }
    return BOXRIG_STATUS_OK;
}
#endif

typedef struct boxrig_reflow_row {
    boxrig_history_line line;
    /* Only this contiguous prefix may be destroyed after a failed copy. */
    size_t initialized_columns;
} boxrig_reflow_row;

typedef struct boxrig_reflow_rows {
    boxrig_reflow_row *rows;
    size_t count;
    size_t capacity;
    size_t columns;
    size_t keep_raw_rows;
    boxrig_cell_style blank_style;
} boxrig_reflow_rows;

static void destroy_reflow_rows(boxrig_reflow_rows *reflow)
{
    size_t row;

    for (row = 0; row < reflow->count; row++) {
        destroy_history_line(NULL, NULL, &reflow->rows[row].line,
            reflow->rows[row].initialized_columns);
    }
    free(reflow->rows);
    memset(reflow, 0, sizeof(*reflow));
}

static void initialize_reflow_blank(
    boxrig_cell *cell, boxrig_cell_style style)
{
    memset(cell, 0, sizeof(*cell));
    cell->column_width = 1;
    style.protected_cell = false;
    cell->style = style;
}

static void finish_reflow_row(boxrig_reflow_rows *reflow)
{
    boxrig_reflow_row *row = &reflow->rows[reflow->count - 1];

    while (row->initialized_columns < reflow->columns) {
        initialize_reflow_blank(
            &row->line.storage.raw[row->initialized_columns],
            reflow->blank_style);
        row->initialized_columns++;
    }
}

static boxrig_status append_reflow_row(boxrig_reflow_rows *reflow)
{
    boxrig_reflow_row *replacement;
    boxrig_cell *cell_storage;

    if (reflow->count != 0) {
        finish_reflow_row(reflow);
        if (reflow->keep_raw_rows && reflow->count >= reflow->keep_raw_rows)
            pack_owned_row(&reflow->rows[reflow->count - reflow->keep_raw_rows].line,
                reflow->columns);
    }

    if (reflow->count == reflow->capacity) {
        size_t capacity = reflow->capacity == 0 ? 16 : reflow->capacity * 2;

        if (capacity < reflow->capacity ||
            capacity > SIZE_MAX / sizeof(*replacement)) {
            return BOXRIG_STATUS_LIMIT_EXCEEDED;
        }
        replacement = realloc(
            reflow->rows,
            capacity * sizeof(*replacement));
        if (replacement == NULL) {
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
        reflow->rows = replacement;
        reflow->capacity = capacity;
    }
    if (reflow->columns > SIZE_MAX / sizeof(*cell_storage)) {
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    }
    cell_storage = malloc(reflow->columns * sizeof(*cell_storage));
    if (cell_storage == NULL) {
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    reflow->rows[reflow->count].line = (boxrig_history_line){ .storage.raw = cell_storage };
    reflow->rows[reflow->count].initialized_columns = 0;
    reflow->count++;
    return BOXRIG_STATUS_OK;
}

static const boxrig_cell *source_primary_cell(
    const boxrig_screen *screen,
    size_t physical_row,
    size_t column)
{
    if (physical_row < screen->history_count) {
        return &boxrig_history_read(screen, physical_row)[column];
    }
    return &screen->primary.row_cells[
        physical_row - screen->history_count][column];
}

static bool source_primary_soft_wrapped(
    const boxrig_screen *screen,
    size_t physical_row)
{
    if (physical_row < screen->history_count) {
        size_t slot = (screen->history_start + physical_row) %
                      screen->history_capacity;

        return screen->history[slot].soft_wrapped;
    }
    return screen->primary.line_soft_wrapped[
        physical_row - screen->history_count];
}

static const boxrig_text_fragment_metadata *source_primary_text_fragment(
    const boxrig_screen *screen,
    size_t physical_row)
{
    if (physical_row < screen->history_count) {
        size_t slot = (screen->history_start + physical_row) %
                      screen->history_capacity;

        return &screen->history[slot].text;
    }
    return &screen->primary.text_fragments[
        physical_row - screen->history_count];
}

static bool source_primary_row_is_reflow_empty(
    const boxrig_screen *screen,
    size_t physical_row)
{
    size_t column;

    if (source_primary_soft_wrapped(screen, physical_row) ||
        (physical_row != 0 &&
         source_primary_soft_wrapped(screen, physical_row - 1))) {
        return false;
    }
    for (column = 0; column < screen->columns; column++) {
        if (!cell_is_reflow_empty(
                source_primary_cell(screen, physical_row, column))) {
            return false;
        }
    }
    return true;
}

static size_t primary_reflow_source_count(
    const boxrig_screen *screen,
    const boxrig_screen_reflow_marker *markers,
    size_t marker_count)
{
    size_t source_count = screen->history_count + screen->rows;
    size_t minimum_count = screen->history_count +
                           screen->primary.cursor.row + 1;
    size_t marker_index;

    if (minimum_count <= screen->history_count + screen->primary.saved_cursor.row) {
        minimum_count = screen->history_count + screen->primary.saved_cursor.row + 1;
    }
    for (marker_index = 0; marker_index < marker_count; marker_index++) {
        if (markers[marker_index].source_row >= source_count) {
            continue;
        }
        if (minimum_count <= markers[marker_index].source_row) {
            minimum_count = markers[marker_index].source_row + 1;
        }
    }

    while (source_count > minimum_count &&
           source_primary_row_is_reflow_empty(screen, source_count - 1)) {
        source_count--;
    }
    return source_count;
}

static void locate_primary_position_logically(
    const boxrig_screen *screen,
    size_t source_count,
    size_t row,
    size_t column,
    bool pending_wrap,
    boxrig_cell_position *logical_position)
{
    size_t cursor_physical_row = screen->history_count + row;
    size_t logical_line = 0;
    size_t logical_offset = 0;
    size_t physical_row;

    logical_position->row = 0;
    logical_position->column = 0;
    for (physical_row = 0; physical_row < source_count; physical_row++) {
        bool soft_wrapped = source_primary_soft_wrapped(
            screen,
            physical_row);

        if (physical_row == cursor_physical_row) {
            logical_position->row = logical_line;
            logical_position->column = logical_offset + column +
                                       (pending_wrap ? 1u : 0u);
        }
        if (soft_wrapped) {
            logical_offset += screen->columns;
        } else {
            logical_line++;
            logical_offset = 0;
        }
    }
}

static boxrig_status copy_cell_to_reflow(
    boxrig_reflow_rows *reflow,
    size_t *destination_column,
    const boxrig_cell *source,
    const boxrig_screen *screen,
    size_t *width_out)
{
    size_t width = source->column_width == 0 ? 1 : source->column_width;
    boxrig_reflow_row *row;
    boxrig_status status;
    size_t continuation;

    if (screen->remeasure_widths && source->text_length != 0) {
        boxrig_text_cluster_measurement measurement;
        status = boxrig_screen_measure_text_cluster(screen,
            (const uint8_t *)boxrig_cell_text(source), source->text_length,
            source->style.attributes, &measurement);
        if (status != BOXRIG_STATUS_OK) return status;
        width = measurement.column_width;
    }
    if (width > reflow->columns) {
        width = 1;
    }
    if (*destination_column + width > reflow->columns) {
        reflow->rows[reflow->count - 1].line.soft_wrapped = true;
        status = append_reflow_row(reflow);
        if (status != BOXRIG_STATUS_OK) {
            return status;
        }
        *destination_column = 0;
    }
    row = &reflow->rows[reflow->count - 1];
    status = clone_cell_into_uninitialized(
        &row->line.storage.raw[*destination_column],
        source);
    if (status != BOXRIG_STATUS_OK) {
        return status;
    }
    row->line.storage.raw[*destination_column].column_width = (uint8_t)width;
    row->line.storage.raw[*destination_column].continuation = false;
    row->initialized_columns++;
    for (continuation = 1; continuation < width; continuation++) {
        boxrig_cell *cell = &row->line.storage.raw[
            *destination_column + continuation];

        initialize_reflow_blank(cell, source->style);
        cell->column_width = 0;
        cell->continuation = true;
        cell->hyperlink_handle = source->hyperlink_handle;
        cell->style = source->style;
        row->initialized_columns++;
    }
    *destination_column += width;
    *width_out = width;
    return BOXRIG_STATUS_OK;
}

static boxrig_status build_reflowed_primary(
    const boxrig_screen *source,
    size_t columns,
    size_t visible_rows,
    boxrig_reflow_rows *reflow,
    boxrig_cell_position cursors[2],
    bool cursor_pending_wrap[2],
    boxrig_screen_reflow_marker *markers,
    size_t marker_count)
{
    size_t source_count = primary_reflow_source_count(
        source,
        markers,
        marker_count);
    /* Both the live cursor and DECSC/1049 cursor follow the primary text. */
    boxrig_cell_position logical_cursors[2];
    size_t logical_line = 0;
    size_t logical_offset = 0;
    size_t logical_start = 0;
    size_t source_logical_start = 0;
    size_t destination_column = 0;
    size_t line_marker_start = 0;
    size_t marker_index = 0;
    size_t physical_row;
    boxrig_status status;
    size_t mapped_cursor_offsets[2] = {SIZE_MAX, SIZE_MAX};
    size_t last_source_end = 0, last_destination_end = 0;

    memset(reflow, 0, sizeof(*reflow));
    reflow->columns = columns;
    reflow->keep_raw_rows = source->history_cache != NULL ? visible_rows : 0;
    /* Resize padding is not terminal output. In particular, an active
     * alternate screen must not paint its rendition into primary history;
     * styled padding would become visible blank rows on the next reflow. */
    reflow->blank_style = default_style();
    locate_primary_position_logically(
        source,
        source_count,
        source->primary.cursor.row,
        source->primary.cursor.column,
        source->primary.pending_wrap,
        &logical_cursors[0]);
    locate_primary_position_logically(
        source,
        source_count,
        source->primary.saved_cursor.row,
        source->primary.saved_cursor.column,
        source->primary.saved_cursor.pending_wrap,
        &logical_cursors[1]);
    status = append_reflow_row(reflow);
    if (status != BOXRIG_STATUS_OK) {
        destroy_reflow_rows(reflow);
        return status;
    }
    for (physical_row = 0; physical_row < source_count; physical_row++) {
        bool soft_wrapped = source_primary_soft_wrapped(
            source,
            physical_row);
        size_t limit = source->columns;
        size_t minimum_limit = 0;
        size_t column;

        while (marker_index < marker_count &&
               markers[marker_index].source_row == physical_row) {
            size_t marker_limit = markers[marker_index].source_column + 1;

            markers[marker_index].logical_offset = logical_offset +
                                                   markers[marker_index]
                                                       .source_column;
            markers[marker_index].width_mapped = false;
            if (minimum_limit < marker_limit) {
                minimum_limit = marker_limit;
            }
            marker_index++;
        }

        if (!soft_wrapped) {
            while (limit > 0 &&
                   limit > minimum_limit &&
                   cell_is_reflow_empty(source_primary_cell(
                       source,
                       physical_row,
                       limit - 1))) {
                limit--;
            }
        }
        for (column = 0; column < limit; column++) {
            const boxrig_cell *cell = source_primary_cell(
                source,
                physical_row,
                column);

            if (cell->continuation) {
                continue;
            }
            /* A font resolver may read another history row and reuse the
             * scratch cells. Its UTF-8 storage stays borrowed until mutation. */
            boxrig_cell measured_cell;
            if (source->remeasure_widths) {
                measured_cell = *cell;
                cell = &measured_cell;
            }
            size_t width;
            status = copy_cell_to_reflow(
                reflow,
                &destination_column,
                cell, source, &width);
            if (status != BOXRIG_STATUS_OK) {
                destroy_reflow_rows(reflow);
                return status;
            }
            if (source->remeasure_widths) {
                size_t old_begin = logical_offset + column;
                size_t old_width = cell->column_width == 0 ? 1 : cell->column_width;
                size_t new_end = (reflow->count - 1 - logical_start) * columns + destination_column;
                size_t new_begin = new_end - width;
                for (size_t index = 0; index < 2; index++) {
                    size_t offset = logical_cursors[index].column;
                    if (logical_cursors[index].row == logical_line &&
                        offset >= old_begin && offset < old_begin + old_width)
                        mapped_cursor_offsets[index] = new_begin +
                            (offset - old_begin < width ? offset - old_begin : width - 1);
                }
                for (size_t index = line_marker_start; index < marker_index; index++) {
                    size_t offset = markers[index].logical_offset;
                    if (!markers[index].width_mapped && offset >= old_begin && offset < old_begin + old_width) {
                        markers[index].logical_offset = new_begin +
                            (offset - old_begin < width ? offset - old_begin : width - 1);
                        markers[index].width_mapped = true;
                    }
                }
                last_source_end = old_begin + old_width;
                last_destination_end = new_end;
            }
        }
        if (soft_wrapped) {
            logical_offset += source->columns;
        }
        if (!soft_wrapped || physical_row + 1 == source_count) {
            size_t required_rows = 1;
            size_t line_marker_index;
            size_t destination_row;
            size_t cursor_index;

            if (source->remeasure_widths) {
                for (size_t index = 0; index < 2; index++) {
                    if (logical_cursors[index].row != logical_line) continue;
                    size_t old = logical_cursors[index].column;
                    logical_cursors[index].column = mapped_cursor_offsets[index] != SIZE_MAX
                        ? mapped_cursor_offsets[index]
                        : last_destination_end + (old > last_source_end ? old - last_source_end : 0);
                }
                for (size_t index = line_marker_start; index < marker_index; index++) {
                    if (!markers[index].width_mapped) {
                        size_t old = markers[index].logical_offset;
                        markers[index].logical_offset = last_destination_end +
                            (old > last_source_end ? old - last_source_end : 0);
                    }
                }
            }
            for (cursor_index = 0; cursor_index < 2; cursor_index++) {
                if (logical_line == logical_cursors[cursor_index].row) {
                    size_t offset = logical_cursors[cursor_index].column;
                    size_t cursor_rows = offset == 0 ? 1 : (offset - 1) / columns + 1;
                    if (required_rows < cursor_rows) required_rows = cursor_rows;
                }
            }
            for (line_marker_index = line_marker_start;
                 line_marker_index < marker_index;
                 line_marker_index++) {
                size_t marker_rows =
                    markers[line_marker_index].logical_offset / columns + 1;

                if (required_rows < marker_rows) {
                    required_rows = marker_rows;
                }
            }

            while (reflow->count - logical_start < required_rows) {
                reflow->rows[reflow->count - 1].line.soft_wrapped = true;
                status = append_reflow_row(reflow);
                if (status != BOXRIG_STATUS_OK) {
                    destroy_reflow_rows(reflow);
                    return status;
                }
            }
            for (destination_row = logical_start;
                 destination_row < reflow->count;
                 destination_row++) {
                reflow->rows[destination_row].line.text =
                    *source_primary_text_fragment(
                        source,
                        source_logical_start);
                reflow->rows[destination_row].line.text.logical_column_offset =
                    (destination_row - logical_start) * columns;
                /* Reflow can move a wide grapheme past a padding column. */
                reflow->rows[destination_row].line.text.needs_sync = true;
            }
            for (line_marker_index = line_marker_start;
                 line_marker_index < marker_index;
                 line_marker_index++) {
                markers[line_marker_index].destination_row =
                    (int64_t)(logical_start +
                              markers[line_marker_index].logical_offset /
                                  columns);
                markers[line_marker_index].destination_column =
                    markers[line_marker_index].logical_offset % columns;
            }
            for (cursor_index = 0; cursor_index < 2; cursor_index++) {
                if (logical_line == logical_cursors[cursor_index].row) {
                    size_t offset = logical_cursors[cursor_index].column;
                    bool pending = offset != 0 && offset % columns == 0;
                    cursors[cursor_index].row = logical_start + offset / columns -
                                                (pending ? 1u : 0u);
                    cursors[cursor_index].column = pending ? columns - 1 : offset % columns;
                    cursor_pending_wrap[cursor_index] = pending;
                }
            }
            reflow->rows[reflow->count - 1].line.soft_wrapped = false;
            logical_line++;
            logical_offset = 0;
            mapped_cursor_offsets[0] = mapped_cursor_offsets[1] = SIZE_MAX;
            last_source_end = last_destination_end = 0;
            source_logical_start = physical_row + 1;
            line_marker_start = marker_index;
            if (physical_row + 1 < source_count) {
                status = append_reflow_row(reflow);
                if (status != BOXRIG_STATUS_OK) {
                    destroy_reflow_rows(reflow);
                    return status;
                }
                logical_start = reflow->count - 1;
                destination_column = 0;
            }
        }
    }
    finish_reflow_row(reflow);
    return BOXRIG_STATUS_OK;
}

static void transfer_reflowed_primary(
    boxrig_screen *destination,
    boxrig_reflow_rows *reflow,
    boxrig_cell_position cursors[2],
    const bool cursor_pending_wrap[2],
    size_t source_visible_rows)
{
    size_t visible_start = reflow->count > destination->rows
                               ? reflow->count - destination->rows
                               : 0;
    size_t history_available = visible_start;
    size_t history_count = history_available < destination->history_capacity
                               ? history_available
                               : destination->history_capacity;
    size_t history_source_start = history_available - history_count;
    size_t row;
    size_t column;

    clear_history(destination);
    for (row = 0; row < destination->rows; row++) {
        for (column = 0; column < destination->columns; column++) {
            set_blank(destination->owner,
                &destination->primary.row_cells[row][column],
                destination->style);
        }
        destination->primary.line_soft_wrapped[row] = false;
    }
    for (row = 0; row < history_count; row++) {
        size_t source_row = history_source_start + row;

        destination->history[row] = reflow->rows[source_row].line;
        reflow->rows[source_row].line.storage.raw = NULL;
        reflow->rows[source_row].line.encoded = false;
    }
    destination->history_count = history_count;
    /* One row beyond retained history suffices to distinguish discarded output
     * from a screenful that fits exactly. */
    destination->primary.output_origin_row = -(int32_t)history_count - (history_available > history_count);
    for (row = 0;
         row < destination->rows && visible_start + row < reflow->count;
         row++) {
        size_t source_row = visible_start + row;

        for (column = 0; column < destination->columns; column++) {
            move_cell(destination->owner,
                &destination->primary.row_cells[row][column],
                &reflow->rows[source_row].line.storage.raw[column]);
        }
        destination->primary.line_soft_wrapped[row] =
            reflow->rows[source_row].line.soft_wrapped;
        destination->primary.text_fragments[row] =
            reflow->rows[source_row].line.text;
    }
    /* A source row moved by reflow may leave its copied identity on an empty
     * destination row. Keep identities of untouched trailing source rows. */
    for (; row < destination->rows && row < source_visible_rows; row++) {
        boxrig_screen_text_reset_fragment(destination,
            &destination->primary.text_fragments[row]);
    }
    for (size_t index = 0; index < 2; index++) {
        cursors[index].row = cursors[index].row < visible_start ? 0 :
            clamp_index(cursors[index].row - visible_start, destination->rows);
        cursors[index].column = clamp_index(cursors[index].column, destination->columns);
    }
    destination->primary.cursor = cursors[0];
    destination->primary.pending_wrap = cursor_pending_wrap[0];
    destination->primary.saved_cursor.row = cursors[1].row;
    destination->primary.saved_cursor.column = cursors[1].column;
    destination->primary.saved_cursor.pending_wrap = cursor_pending_wrap[1];
}

static bool reflow_row_has_content(
    const boxrig_screen *screen,
    size_t physical_row)
{
    for (size_t column = 0; column < screen->columns; column++) {
        if (!cell_is_reflow_empty(source_primary_cell(screen, physical_row,
                column))) {
            return true;
        }
    }
    return false;
}

static size_t reusable_history_prefix(
    const boxrig_screen *source,
    size_t limit)
{
    size_t prefix = 0;
    size_t line_start = 0;
    boxrig_text_line_id line_id = {0};

    for (size_t row = 0; row < limit; row++) {
        const boxrig_text_fragment_metadata *fragment =
            source_primary_text_fragment(source, row);

        if (row == line_start) {
            line_id = fragment->line_id;
        }
        if (fragment->needs_sync || fragment->newly_created ||
            line_id.epoch == 0 || line_id.serial == 0 ||
            fragment->line_id.epoch != line_id.epoch ||
            fragment->line_id.serial != line_id.serial ||
            fragment->logical_column_offset !=
                (row - line_start) * source->columns) {
            break;
        }
        if (!source_primary_soft_wrapped(source, row)) {
            /* A vacant final fragment of a wrapped line disappears even when
             * the width is unchanged. Let the original reflow handle it. */
            if (row != line_start && !reflow_row_has_content(source, row)) {
                break;
            }
            prefix = row + 1;
            line_start = prefix;
        }
    }
    return prefix;
}

static boxrig_status reuse_history_prefix_for_resize(
    boxrig_screen *destination,
    boxrig_screen *source,
    boxrig_screen_reflow_marker *markers,
    size_t marker_count,
    bool *used_out)
{
    size_t source_count = primary_reflow_source_count(source, markers,
        marker_count);
    size_t visible_start = source_count > destination->rows
                               ? source_count - destination->rows : 0;
    size_t prefix_limit = visible_start < source->history_count
                              ? visible_start : source->history_count;
    size_t prefix = reusable_history_prefix(source, prefix_limit);
    size_t prefix_markers = 0;
    boxrig_screen tail_source;
    boxrig_reflow_rows tail_reflow;
    boxrig_reflow_rows combined;
    boxrig_cell_position cursors[2] = {{0, 0}, {0, 0}};
    bool cursor_pending_wrap[2] = {false, false};
    boxrig_status status;

    *used_out = false;
    if (prefix == 0) {
        return BOXRIG_STATUS_OK;
    }
    *used_out = true;
    while (prefix_markers < marker_count &&
           markers[prefix_markers].source_row < prefix) {
        prefix_markers++;
    }
    tail_source = *source;
    tail_source.history_start =
        (source->history_start + prefix) % source->history_capacity;
    tail_source.history_count = source->history_count - prefix;
    for (size_t index = prefix_markers; index < marker_count; index++) {
        markers[index].source_row -= prefix;
    }
    status = build_reflowed_primary(&tail_source, destination->columns, destination->rows,
        &tail_reflow, cursors, cursor_pending_wrap,
        prefix_markers == marker_count ? NULL : markers + prefix_markers,
        marker_count - prefix_markers);
    for (size_t index = prefix_markers; index < marker_count; index++) {
        markers[index].source_row += prefix;
    }
    if (status != BOXRIG_STATUS_OK) {
        return status;
    }
    if (source->history_cache && tail_reflow.count < destination->rows) {
        /* The prefix can now intersect the writable grid. Reflow those cells
         * with owned strings before committing any transfer. */
        destroy_reflow_rows(&tail_reflow);
        *used_out = false;
        return BOXRIG_STATUS_OK;
    }
    if (prefix > SIZE_MAX - tail_reflow.count ||
        prefix + tail_reflow.count > SIZE_MAX / sizeof(*combined.rows)) {
        destroy_reflow_rows(&tail_reflow);
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    }
    memset(&combined, 0, sizeof(combined));
    combined.count = prefix + tail_reflow.count;
    combined.columns = destination->columns;
    combined.rows = malloc(combined.count * sizeof(*combined.rows));
    if (combined.rows == NULL) {
        destroy_reflow_rows(&tail_reflow);
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }
    for (size_t row = 0; row < prefix; row++) {
        size_t slot = (source->history_start + row) % source->history_capacity;
        combined.rows[row].line = source->history[slot];
        combined.rows[row].initialized_columns = destination->columns;
    }
    memcpy(combined.rows + prefix, tail_reflow.rows,
        tail_reflow.count * sizeof(*combined.rows));
    free(tail_reflow.rows);
    for (size_t index = 0; index < 2; index++) {
        cursors[index].row += prefix;
    }
    for (size_t index = 0; index < marker_count; index++) {
        if (index < prefix_markers) {
            const boxrig_text_fragment_metadata *fragment =
                source_primary_text_fragment(source, markers[index].source_row);
            markers[index].logical_offset = fragment->logical_column_offset +
                                            markers[index].source_column;
            markers[index].destination_row = (int64_t)markers[index].source_row;
            markers[index].destination_column = markers[index].source_column;
        } else {
            markers[index].destination_row += (int64_t)prefix;
        }
    }
    /* Every fallible allocation has succeeded. Transfer the borrowed history
     * cells only now, so an earlier failure leaves the source intact. */
    for (size_t row = 0; row < prefix; row++) {
        size_t slot = (source->history_start + row) % source->history_capacity;
        source->history[slot].storage.raw = NULL;
        source->history[slot].encoded = false;
    }
    transfer_reflowed_primary(destination, &combined, cursors,
        cursor_pending_wrap, source_count - source->history_count);
    visible_start = combined.count > destination->rows
                        ? combined.count - destination->rows : 0;
    for (size_t index = 0; index < marker_count; index++) {
        markers[index].destination_row -= (int64_t)visible_start;
    }
    size_t dropped = visible_start > destination->history_capacity
                         ? visible_start - destination->history_capacity : 0;
    if (dropped != 0) {
        /* Dropping the head can split a logical line and change its identity. */
        if (destination->history_count != 0) {
            destination->history[0].text.needs_sync = true;
        } else {
            destination->primary.text_fragments[0].needs_sync = true;
        }
    }
    destination->text_history_sync_start = prefix > dropped
                                               ? prefix - dropped : 0;
    destroy_reflow_rows(&combined);
    return BOXRIG_STATUS_OK;
}

static boxrig_status reflow_primary_for_resize(
    boxrig_screen *destination,
    boxrig_screen *source,
    boxrig_screen_reflow_marker *markers,
    size_t marker_count)
{
    boxrig_reflow_rows reflow;
    boxrig_cell_position cursors[2] = {{0, 0}, {0, 0}};
    bool cursor_pending_wrap[2] = {false, false};
    bool used = false;
    boxrig_status status;

    if (!source->remeasure_widths && destination->columns == source->columns &&
        source->history_count != 0) {
        status = reuse_history_prefix_for_resize(destination, source,
            markers, marker_count, &used);
        if (used) {
            return status;
        }
    }
    status = build_reflowed_primary(
        source,
        destination->columns,
        destination->rows,
        &reflow,
        cursors,
        cursor_pending_wrap,
        markers,
        marker_count);

    if (status != BOXRIG_STATUS_OK) {
        return status;
    }
    transfer_reflowed_primary(
        destination,
        &reflow,
        cursors,
        cursor_pending_wrap,
        primary_reflow_source_count(source, markers, marker_count) -
            source->history_count);
    if (marker_count != 0) {
        size_t visible_start = reflow.count > destination->rows
                                   ? reflow.count - destination->rows
                                   : 0;
        size_t marker_index;

        for (marker_index = 0; marker_index < marker_count; marker_index++) {
            int64_t destination_row = markers[marker_index].destination_row;

            if ((size_t)destination_row >= visible_start) {
                markers[marker_index].destination_row =
                    destination_row - (int64_t)visible_start;
            } else {
                markers[marker_index].destination_row =
                    -(int64_t)(visible_start - (size_t)destination_row);
            }
        }
    }
    destroy_reflow_rows(&reflow);
    return BOXRIG_STATUS_OK;
}

/* Reuse grapheme reflow for the alternate grid without borrowing primary
 * history ownership. Overflow follows alternate-screen resize clipping. */
#if BOXRIG_FEATURE_ALT_SCREEN
static boxrig_status remeasure_alternate(boxrig_screen *destination,
    const boxrig_screen *source)
{
    boxrig_screen alternate_source = *source;
    alternate_source.primary = source->alternate;
    alternate_source.history = NULL;
    alternate_source.history_count = alternate_source.history_capacity = 0;
    alternate_source.history_start = 0;
    alternate_source.history_cache = NULL;
    boxrig_reflow_rows reflow;
    boxrig_cell_position cursors[2];
    bool pending[2];
    boxrig_status status = build_reflowed_primary(&alternate_source,
        destination->columns, destination->rows, &reflow, cursors, pending, NULL, 0);
    if (status != BOXRIG_STATUS_OK) return status;
    boxrig_screen alternate_destination = *destination;
    alternate_destination.primary = destination->alternate;
    alternate_destination.history = NULL;
    alternate_destination.history_count = alternate_destination.history_capacity = 0;
    alternate_destination.history_start = 0;
    alternate_destination.history_cache = NULL;
    copy_buffer_state_for_resize(&alternate_destination.primary, &source->alternate,
        source->rows, source->columns, destination->rows, destination->columns);
    transfer_reflowed_primary(&alternate_destination, &reflow, cursors, pending,
        0);
    destination->alternate = alternate_destination.primary;
    destroy_reflow_rows(&reflow);
    return BOXRIG_STATUS_OK;
}
#endif

static int compare_reflow_markers(
    const void *left_pointer,
    const void *right_pointer)
{
    const boxrig_screen_reflow_marker *left = left_pointer;
    const boxrig_screen_reflow_marker *right = right_pointer;

    if (left->source_row != right->source_row) {
        return left->source_row < right->source_row ? -1 : 1;
    }
    if (left->source_column != right->source_column) {
        return left->source_column < right->source_column ? -1 : 1;
    }
    return 0;
}

boxrig_status boxrig_screen_resize_with_markers(
    boxrig_screen *screen,
    size_t rows,
    size_t columns,
    boxrig_screen_reflow_marker *markers,
    size_t marker_count)
{
    boxrig_screen replacement;
    boxrig_terminal *owner = screen->owner;
    boxrig_screen_graphics_sink graphics_sink = screen->graphics_sink;
    boxrig_status status;
    size_t copy_columns;
    size_t column;

    if (!screen->remeasure_widths && rows == screen->rows && columns == screen->columns) {
        boxrig_screen_mark_all(screen);
        return BOXRIG_STATUS_OK;
    }
    int64_t origin = (int64_t)screen->history_count + screen->primary.output_origin_row;
    boxrig_screen_reflow_marker local_origin;
    bool map_origin = origin > 0 || (origin == 0 && screen->primary.output_origin_column != 0);
    if (map_origin) {
        /* Earlier scrollback can survive a screen erase. Follow the new output
         * through the same wrapping and font measurements as other positions. */
        if (markers == NULL) markers = &local_origin;
        markers[marker_count++] = (boxrig_screen_reflow_marker){
            .context = &replacement, .source_row = (size_t)origin,
            .source_column = screen->primary.output_origin_column,
        };
    }
    if (marker_count > 1) {
        qsort(
            markers,
            marker_count,
            sizeof(*markers),
            compare_reflow_markers);
    }
    boxrig_screen_end_text(screen);
    status = boxrig_screen_initialize_configured(
        &replacement,
        rows,
        columns,
        screen->history_capacity,
        screen->ambiguous_width,
        screen->emoji_variation_width,
        screen->cursor_column_mode);
    if (status != BOXRIG_STATUS_OK) {
        return status;
    }
    if (screen->history_cache) {
        replacement.history_mode = screen->history_mode;
        replacement.history_cache = boxrig_history_cache_create(rows, columns, screen->history_mode);
        if (replacement.history_cache == NULL) {
            boxrig_screen_destroy(&replacement);
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
    }
    replacement.text_epoch = screen->text_epoch;
    replacement.font_width_resolver = screen->font_width_resolver;
    replacement.font_width_context = screen->font_width_context;
    replacement.next_text_line_serial = screen->next_text_line_serial;
    replacement.text_revision = screen->text_revision;
    replacement.text_layout_revision = screen->text_layout_revision + 1;
    if (replacement.text_layout_revision == 0) {
        replacement.text_layout_revision = 1;
    }
    replacement.text_identity_limit = screen->text_identity_limit;
    for (column = 0; column < rows; column++) {
        boxrig_screen_text_reset_fragment(
            &replacement,
            &replacement.primary.text_fragments[column]);
#if BOXRIG_FEATURE_ALT_SCREEN
        boxrig_screen_text_reset_fragment(
            &replacement,
            &replacement.alternate.text_fragments[column]);
#endif
    }
    copy_columns = columns < screen->columns ? columns : screen->columns;
    /* Reflow supplies primary cells; only the alternate buffer needs a copy. */
    copy_buffer_state_for_resize(
        &replacement.primary,
        &screen->primary,
        screen->rows,
        screen->columns,
        rows,
        columns);
    /* Reflow may leave trailing primary rows untouched. Keep their existing
     * text identities without cloning cells that reflow will replace. */
    size_t primary_copy_rows = rows < screen->rows ? rows : screen->rows;
    for (size_t row = 0; row < primary_copy_rows; row++) {
        replacement.primary.text_fragments[row] =
            screen->primary.text_fragments[row];
        replacement.primary.text_fragments[row].needs_sync = true;
    }
#if BOXRIG_FEATURE_ALT_SCREEN
    status = screen->remeasure_widths ? remeasure_alternate(&replacement, screen) : copy_buffer_for_resize(
        &replacement.alternate,
        &screen->alternate,
        screen->rows,
        screen->columns,
        rows,
        columns,
        screen->style);
    if (status != BOXRIG_STATUS_OK) {
        boxrig_screen_destroy(&replacement);
        return status;
    }
#endif
    status = reflow_primary_for_resize(
        &replacement,
        screen,
        markers,
        marker_count);
    if (status != BOXRIG_STATUS_OK) {
        boxrig_screen_destroy(&replacement);
        return status;
    }
    if (map_origin) {
        for (size_t i = 0; i < marker_count; i++) {
            if (markers[i].context != &replacement) continue;
            int64_t row = markers[i].destination_row;
            bool retained = row >= -(int64_t)replacement.history_count;
            replacement.primary.output_origin_row = retained ? (int32_t)row : -(int32_t)replacement.history_count - 1;
            replacement.primary.output_origin_column = retained ? markers[i].destination_column : 0;
            memmove(markers + i, markers + i + 1, (marker_count - i - 1) * sizeof(*markers));
            break;
        }
    }
    for (column = 0; column < copy_columns; column++) {
        replacement.tab_stops[column] = screen->tab_stops[column];
    }
    replacement.cursor_visible = screen->cursor_visible;
    replacement.auto_wrap = screen->auto_wrap;
    replacement.origin_mode = screen->origin_mode;
    replacement.insert_mode = screen->insert_mode;
    replacement.newline_mode = screen->newline_mode;
    replacement.left_right_margin_mode = screen->left_right_margin_mode;
    replacement.synchronized_output = screen->synchronized_output;
    replacement.synchronized_output_deadline_set =
        screen->synchronized_output_deadline_set;
    replacement.synchronized_output_deadline_milliseconds =
        screen->synchronized_output_deadline_milliseconds;
    replacement.alternate_active = screen->alternate_active;
    replacement.active_buffer_revision = screen->active_buffer_revision;
    replacement.cursor_shape = screen->cursor_shape;
    replacement.cursor_blinking = screen->cursor_blinking;
    replacement.last_printed_text = screen->last_printed_text;
    replacement.last_printed_length = screen->last_printed_length;
    replacement.last_printed_capacity = screen->last_printed_capacity;
    replacement.last_printed_width = screen->last_printed_width;
    screen->last_printed_text = NULL;
    screen->last_printed_length = 0;
    screen->last_printed_capacity = 0;
    screen->last_printed_width = 0;
    replacement.style = screen->style;
    replacement.active_hyperlink = screen->active_hyperlink;
    replacement.test_scrollback_allocation_countdown =
        screen->test_scrollback_allocation_countdown;
    replacement.test_text_snapshot_allocation_countdown =
        screen->test_text_snapshot_allocation_countdown;
    replacement.owner = owner;
    replacement.graphics_sink = graphics_sink;
    (void)boxrig_history_seal(&replacement, 0, replacement.history_count);
    boxrig_screen_text_sync(&replacement);
    boxrig_screen_destroy(screen);
    *screen = replacement;
    recount_hyperlinks(owner);
    screen->active = screen->alternate_active
                         ? &screen->alternate
                         : &screen->primary;
    return BOXRIG_STATUS_OK;
}

bool boxrig_screen_prepare_viewport_reflow_marker(
    const boxrig_screen *screen,
    boxrig_screen_reflow_marker *marker_out)
{
    if (screen->viewport_offset == 0) {
        return false;
    }
    memset(marker_out, 0, sizeof(*marker_out));
    marker_out->source_row = screen->history_count -
                             screen->viewport_offset;
    marker_out->source_column = screen->viewport_anchor_column;
    return true;
}

void boxrig_screen_apply_viewport_reflow_marker(
    boxrig_screen *screen,
    const boxrig_screen_reflow_marker *marker)
{
    size_t offset;

    if (marker->destination_row >= 0) {
        boxrig_screen_change_history_view(screen, 0);
        screen->viewport_anchor_column = 0;
        return;
    }
    offset = (size_t)(-(marker->destination_row + 1)) + 1;
    if (offset > screen->history_count) {
        boxrig_screen_change_history_view(screen, screen->history_count);
        screen->viewport_anchor_column = 0;
        return;
    }
    boxrig_screen_change_history_view(screen, offset);
    screen->viewport_anchor_column = marker->destination_column;
}

boxrig_status boxrig_screen_resize(
    boxrig_screen *screen,
    size_t rows,
    size_t columns)
{
    boxrig_screen_reflow_marker markers[2] = {0};
    bool preserve_viewport;
    boxrig_status status;

    if (!screen->remeasure_widths && rows == screen->rows && columns == screen->columns) {
        return boxrig_screen_resize_with_markers(
            screen,
            rows,
            columns,
            NULL,
            0);
    }
    preserve_viewport = boxrig_screen_prepare_viewport_reflow_marker(
        screen,
        markers);
    status = boxrig_screen_resize_with_markers(
        screen,
        rows,
        columns,
        markers,
        preserve_viewport ? 1 : 0);
    if (status == BOXRIG_STATUS_OK && preserve_viewport) {
        boxrig_screen_apply_viewport_reflow_marker(screen, markers);
    }
    return status;
}

static void reset_buffer(
    boxrig_screen *screen,
    boxrig_screen_buffer *buffer,
    boxrig_cell_style style)
{
    size_t cell_count = screen->rows * screen->columns;
    size_t index;

    for (index = 0; index < cell_count; index++) {
        set_blank(screen->owner, &buffer->cell_storage[index], style);
    }
    memset(
        buffer->line_soft_wrapped,
        0,
        screen->rows * sizeof(*buffer->line_soft_wrapped));
    for (index = 0; index < screen->rows; index++) {
        boxrig_screen_text_reset_fragment(
            screen,
            &buffer->text_fragments[index]);
    }
    buffer->cursor.row = 0;
    buffer->cursor.column = 0;
    buffer->output_origin_row = 0;
    buffer->output_origin_column = 0;
    buffer->saved_cursor.row = 0;
    buffer->saved_cursor.column = 0;
    buffer->saved_cursor.pending_wrap = false;
    buffer->saved_cursor.visible = true;
    buffer->saved_cursor.auto_wrap = true;
    buffer->saved_cursor.origin_mode = false;
    memset(
        buffer->saved_cursor.line_drawing_character_sets,
        0,
        sizeof(buffer->saved_cursor.line_drawing_character_sets));
    buffer->saved_cursor.active_character_set = 0;
    buffer->saved_cursor.style = style;
    buffer->scroll_region_top = 0;
    buffer->scroll_region_bottom = screen->rows - 1;
    buffer->horizontal_margin_left = 0;
    buffer->horizontal_margin_right = screen->columns - 1;
    buffer->pending_wrap = false;
}

static void clear_history(boxrig_screen *screen)
{
    size_t index;

    for (index = 0; index < screen->history_capacity; index++) {
        destroy_history_line(screen, screen->owner,
            &screen->history[index],
            screen->columns);
        screen->history[index].soft_wrapped = false;
        memset(
            &screen->history[index].text,
            0,
            sizeof(screen->history[index].text));
    }
    screen->history_start = 0;
    screen->history_count = 0;
    if (screen->primary.output_origin_row < 0) {
        screen->primary.output_origin_row = -1;
        screen->primary.output_origin_column = 0;
    }
    screen->history_pack_pending = false;
    screen->text_history_sync_start = 0;
    screen->viewport_offset = 0;
    screen->viewport_anchor_column = 0;
    boxrig_history_forget_reads(screen->history_cache);
    boxrig_history_refresh_view(screen);
    if (screen->rows != 0) {
        screen->text_sync_pending |= BOXRIG_SYNC_PRIMARY;
        screen->primary.text_fragments[0].needs_sync = true;
    }
}

void boxrig_screen_end_text(boxrig_screen *screen)
{
    if (screen->grapheme_active && screen->owner != NULL) {
        boxrig_text_monitor_end_mutation(screen->owner);
    }
    screen->grapheme_active = false;
    screen->grapheme_buffer = NULL;
    boxrig_unicode_cluster_analyzer_initialize(&screen->grapheme_analyzer);
}

void boxrig_screen_reset(boxrig_screen *screen)
{
    bool active_buffer_changed = screen->alternate_active;

    boxrig_screen_end_text(screen);
    free(screen->last_printed_text);
    screen->last_printed_text = NULL;
    screen->last_printed_length = 0;
    screen->last_printed_capacity = 0;
    screen->last_printed_width = 0;
    clear_history(screen);
    screen->style = default_style();
    screen->cursor_visible = true;
    screen->auto_wrap = true;
    screen->origin_mode = false;
    screen->insert_mode = false;
    screen->newline_mode = false;
    screen->left_right_margin_mode = false;
    screen->reverse_video = false;
    screen->synchronized_output = false;
    screen->synchronized_output_deadline_set = false;
    screen->alternate_active = false;
    screen->cursor_shape = BOXRIG_CURSOR_BLOCK;
    screen->cursor_blinking = true;
    screen->active_hyperlink = 0;
    memset(
        screen->line_drawing_character_sets,
        0,
        sizeof(screen->line_drawing_character_sets));
    screen->active_character_set = 0;
    reset_buffer(screen, &screen->primary, screen->style);
#if BOXRIG_FEATURE_ALT_SCREEN
    reset_buffer(screen, &screen->alternate, screen->style);
#endif
    screen->active = &screen->primary;
    if (active_buffer_changed) {
        screen->active_buffer_revision++;
        if (screen->active_buffer_revision == 0) {
            screen->active_buffer_revision = 1;
        }
    }
    initialize_tabs(screen);
    boxrig_screen_mark_all(screen);
}

static void erase_rows(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count)
{
    size_t row;
    size_t column;

    for (row = top; row < top + count; row++) {
        for (column = 0; column < screen->columns; column++) {
            set_blank(screen->owner, cell_at(screen, row, column), screen->style);
        }
        screen->active->line_soft_wrapped[row] = false;
        boxrig_screen_text_reset_fragment(
            screen,
            &screen->active->text_fragments[row]);
        mark_interval(screen, row, 0, screen->columns);
    }
    (void)bottom;
}

static void reverse_row_pointers(
    boxrig_cell **row_cells,
    size_t start,
    size_t end)
{
    while (start < end && start < --end) {
        boxrig_cell *temporary = row_cells[start];

        row_cells[start++] = row_cells[end];
        row_cells[end] = temporary;
    }
}

static void rotate_row_pointers(
    boxrig_cell **row_cells,
    size_t rows,
    size_t shift,
    bool downward)
{
    if (shift == 1) {
        boxrig_cell *recycled = downward ? row_cells[rows - 1] : row_cells[0];

        if (downward) {
            memmove(row_cells + 1, row_cells,
                    (rows - 1) * sizeof(*row_cells));
            row_cells[0] = recycled;
        } else {
            memmove(row_cells, row_cells + 1,
                    (rows - 1) * sizeof(*row_cells));
            row_cells[rows - 1] = recycled;
        }
        return;
    }
    /* Three reversals rotate the row references without allocating storage. */
    size_t left_shift = downward ? rows - shift : shift;

    reverse_row_pointers(row_cells, 0, left_shift);
    reverse_row_pointers(row_cells, left_shift, rows);
    reverse_row_pointers(row_cells, 0, rows);
}

static void move_rows(
    boxrig_screen *screen,
    size_t destination,
    size_t source,
    size_t count)
{
    size_t row;
    boxrig_cell **row_cells = screen->active->row_cells;

    if (count == 0 || destination == source) {
        return;
    }
    /* The caller erases the recycled rows, releasing their owned cells. */
    if (destination < source) {
        size_t shift = source - destination;
        rotate_row_pointers(row_cells + destination, count + shift, shift, false);
    } else {
        size_t shift = destination - source;
        rotate_row_pointers(row_cells + source, count + shift, shift, true);
    }
    memmove(
        &screen->active->line_soft_wrapped[destination],
        &screen->active->line_soft_wrapped[source],
        count * sizeof(*screen->active->line_soft_wrapped));
    memmove(
        &screen->active->text_fragments[destination],
        &screen->active->text_fragments[source],
        count * sizeof(*screen->active->text_fragments));
    for (row = destination; row < destination + count; row++) {
        mark_interval(screen, row, 0, screen->columns);
    }
}

void boxrig_screen_insert_rows(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count)
{
    size_t height;
    size_t row;

    if (top > bottom || bottom >= screen->rows || count == 0) {
        return;
    }
    height = bottom - top + 1;
    if (count > height) {
        count = height;
    }
    move_rows(screen, top + count, top, height - count);
    erase_rows(screen, top, bottom, count);
    for (row = top; row <= bottom; row++) {
        mark_interval(screen, row, 0, screen->columns);
    }
}

void boxrig_screen_delete_rows(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count)
{
    size_t height;
    size_t row;

    if (top > bottom || bottom >= screen->rows || count == 0) {
        return;
    }
    height = bottom - top + 1;
    if (count > height) {
        count = height;
    }
    move_rows(screen, top, top + count, height - count);
    erase_rows(screen, bottom - count + 1, bottom, count);
    for (row = top; row <= bottom; row++) {
        mark_interval(screen, row, 0, screen->columns);
    }
}

static void push_history_row(boxrig_screen *screen, size_t row)
{
    boxrig_cell *history_cells;
    size_t column;
    size_t slot;
    bool discarded = false;

    if (screen->history_capacity == 0) {
        return;
    }
    history_cells = calloc(screen->columns, sizeof(*history_cells));
    if (history_cells == NULL) {
        return;
    }
    /* The source row will be erased by the following scroll. Allocate the
     * complete destination before moving ownership so failure leaves both
     * the existing history and the source row intact. */
    for (column = 0; column < screen->columns; column++) {
        move_cell(screen->owner,
            &history_cells[column],
            buffer_cell_at(
                &screen->primary,
                row,
                column));
    }
    if (screen->history_count < screen->history_capacity) {
        slot = (screen->history_start + screen->history_count) %
               screen->history_capacity;
        screen->history_count++;
    } else {
        slot = screen->history_start;
        screen->history_start = (screen->history_start + 1) %
                                screen->history_capacity;
        if (screen->text_history_sync_start != 0) {
            screen->text_history_sync_start--;
        }
        discarded = true;
    }
    destroy_history_line(screen, screen->owner, &screen->history[slot], screen->columns);
    screen->history[slot].storage.raw = history_cells;
    screen->history[slot].soft_wrapped =
        screen->primary.line_soft_wrapped[row];
    screen->history[slot].text = screen->primary.text_fragments[row];
    if (discarded) {
        screen->history[screen->history_start].text.needs_sync = true;
    }
    if (screen->viewport_offset != 0 &&
        screen->viewport_offset < screen->history_count) {
        screen->viewport_offset++;
    }
    if (screen->history_cache) {
        if (discarded) boxrig_history_advance_head(screen, 1);
        if (!visible_history(screen, screen->history_count - 1))
            pack_owned_row(&screen->history[slot], screen->columns);
        boxrig_history_finish_slot(screen, slot);
        boxrig_history_refresh_view(screen);
    }
}

static void scroll_up(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count)
{
    size_t left = screen->left_right_margin_mode
                      ? screen->active->horizontal_margin_left
                      : 0;
    size_t right = screen->left_right_margin_mode
                       ? screen->active->horizontal_margin_right
                       : screen->columns - 1;
    size_t height = bottom - top + 1;
    size_t row;
    size_t column;

    if (count > height) {
        count = height;
    }
    if (screen->graphics_sink.scroll_will_change != NULL) {
        screen->graphics_sink.scroll_will_change(
            screen->owner,
            top,
            bottom,
            count,
            false);
    }
    if (left == 0 && right == screen->columns - 1) {
        /* A fixed footer does not prevent top-edge output entering history. */
        if (screen->active == &screen->primary && top == 0) {
            for (row = 0; row < count; row++) {
                push_history_row(screen, top + row);
            }
        }
        if (top == 0 && bottom + 1 == screen->rows) {
            int64_t origin = (int64_t)screen->active->output_origin_row - (int64_t)count;
            int32_t oldest = screen->alternate_active ? 0 : -(int32_t)screen->history_count;
            screen->active->output_origin_row = origin < oldest ? oldest - 1 : (int32_t)origin;
            if (origin < oldest) screen->active->output_origin_column = 0;
        }
        boxrig_screen_delete_rows(screen, top, bottom, count);
        if (screen->graphics_sink.scroll_did_change != NULL) {
            screen->graphics_sink.scroll_did_change(screen->owner);
        }
        return;
    }
    for (row = top; row + count <= bottom; row++) {
        for (column = left; column <= right; column++) {
            move_cell(screen->owner,
                cell_at(screen, row, column),
                cell_at(screen, row + count, column));
        }
        repair_buffer_wide_cells(screen->owner,
            screen->active, screen->columns, row, screen->style);
    }
    for (row = bottom - count + 1; row <= bottom; row++) {
        for (column = left; column <= right; column++) {
            set_blank(screen->owner, cell_at(screen, row, column), screen->style);
        }
        repair_buffer_wide_cells(screen->owner,
            screen->active, screen->columns, row, screen->style);
    }
    for (row = top; row <= bottom; row++) {
        screen->active->line_soft_wrapped[row] = false;
        mark_interval(screen, row, left, right + 1);
    }
    if (screen->graphics_sink.scroll_did_change != NULL) {
        screen->graphics_sink.scroll_did_change(screen->owner);
    }
}

static void scroll_down(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count)
{
    size_t left = screen->left_right_margin_mode
                      ? screen->active->horizontal_margin_left
                      : 0;
    size_t right = screen->left_right_margin_mode
                       ? screen->active->horizontal_margin_right
                       : screen->columns - 1;
    size_t height = bottom - top + 1;
    size_t row;
    size_t column;

    if (count > height) {
        count = height;
    }
    if (screen->graphics_sink.scroll_will_change != NULL) {
        screen->graphics_sink.scroll_will_change(
            screen->owner,
            top,
            bottom,
            count,
            true);
    }
    if (left == 0 && right == screen->columns - 1) {
        boxrig_screen_insert_rows(screen, top, bottom, count);
        if (screen->graphics_sink.scroll_did_change != NULL) {
            screen->graphics_sink.scroll_did_change(screen->owner);
        }
        return;
    }
    row = bottom - count + 1;
    while (row > top) {
        row--;
        for (column = left; column <= right; column++) {
            move_cell(screen->owner,
                cell_at(screen, row + count, column),
                cell_at(screen, row, column));
        }
        repair_buffer_wide_cells(screen->owner,
            screen->active, screen->columns, row + count, screen->style);
    }
    for (row = top; row < top + count; row++) {
        for (column = left; column <= right; column++) {
            set_blank(screen->owner, cell_at(screen, row, column), screen->style);
        }
        repair_buffer_wide_cells(screen->owner,
            screen->active, screen->columns, row, screen->style);
    }
    for (row = top; row <= bottom; row++) {
        screen->active->line_soft_wrapped[row] = false;
        mark_interval(screen, row, left, right + 1);
    }
    if (screen->graphics_sink.scroll_did_change != NULL) {
        screen->graphics_sink.scroll_did_change(screen->owner);
    }
}

static size_t effective_left_margin(const boxrig_screen *screen)
{
    return screen->left_right_margin_mode
               ? screen->active->horizontal_margin_left
               : 0;
}

static size_t effective_right_margin(const boxrig_screen *screen)
{
    return screen->left_right_margin_mode
               ? screen->active->horizontal_margin_right
               : screen->columns - 1;
}

static void linefeed(boxrig_screen *screen, bool soft_wrapped)
{
    mark_cursor(screen);
    screen->wrap_pending = false;
    if (screen->active->line_soft_wrapped[screen->cursor_row] != soft_wrapped) {
        screen->active->line_soft_wrapped[screen->cursor_row] = soft_wrapped;
        mark_text(screen, screen->cursor_row);
    }
    if (screen->cursor_row >= screen->scroll_top &&
        screen->cursor_row <= screen->scroll_bottom &&
        screen->cursor_row == screen->scroll_bottom) {
        scroll_up(screen, screen->scroll_top, screen->scroll_bottom, 1);
    } else if (screen->cursor_row + 1 < screen->rows) {
        screen->cursor_row++;
    }
    mark_cursor(screen);
}

static void reverse_index(boxrig_screen *screen)
{
    mark_cursor(screen);
    screen->wrap_pending = false;
    if (screen->cursor_row >= screen->scroll_top &&
        screen->cursor_row <= screen->scroll_bottom &&
        screen->cursor_row == screen->scroll_top) {
        scroll_down(screen, screen->scroll_top, screen->scroll_bottom, 1);
    } else if (screen->cursor_row > 0) {
        screen->cursor_row--;
    }
    mark_cursor(screen);
}

static void set_cursor(
    boxrig_screen *screen,
    size_t row,
    size_t column)
{
    mark_cursor(screen);
    screen->cursor_row = row < screen->rows ? row : screen->rows - 1;
    screen->cursor_column = column < screen->columns
                                ? column
                                : screen->columns - 1;
    screen->wrap_pending = false;
    mark_cursor(screen);
}

void boxrig_screen_move_cursor_for_image(
    boxrig_screen *screen,
    size_t rows,
    size_t columns)
{
    /* Kitty leaves out-of-screen placement movement implementation-defined.
     * Use the same active origin margins as cursor positioning and clamp both
     * axes without applying text width or line-feed semantics. */
    size_t bottom = screen->origin_mode
                        ? screen->active->scroll_region_bottom
                        : screen->rows - 1;
    size_t right = screen->origin_mode && screen->left_right_margin_mode
                       ? screen->active->horizontal_margin_right
                       : screen->columns - 1;
    size_t row = screen->cursor_row;
    size_t column = screen->cursor_column;

    row = row >= bottom || rows > bottom - row ? bottom : row + rows;
    column = column >= right || columns > right - column
                 ? right
                 : column + columns;
    set_cursor(screen, row, column);
}

static void home_cursor(boxrig_screen *screen)
{
    size_t row = screen->origin_mode ? screen->scroll_top : 0;
    size_t column = screen->origin_mode && screen->left_right_margin_mode
                        ? screen->active->horizontal_margin_left
                        : 0;

    set_cursor(screen, row, column);
}

void boxrig_screen_soft_reset(boxrig_screen *screen)
{
    boxrig_saved_cursor *saved;

    if (screen == NULL) {
        return;
    }
    boxrig_screen_end_text(screen);
    free(screen->last_printed_text);
    screen->last_printed_text = NULL;
    screen->last_printed_length = 0;
    screen->last_printed_capacity = 0;
    screen->last_printed_width = 0;
    screen->style = default_style();
    screen->cursor_visible = true;
    screen->auto_wrap = true;
    screen->origin_mode = false;
    screen->insert_mode = false;
    screen->newline_mode = false;
    screen->left_right_margin_mode = false;
    screen->reverse_video = false;
    screen->cursor_shape = BOXRIG_CURSOR_BLOCK;
    screen->cursor_blinking = true;
    screen->active_hyperlink = 0;
    memset(
        screen->line_drawing_character_sets,
        0,
        sizeof(screen->line_drawing_character_sets));
    screen->active_character_set = 0;
    screen->scroll_top = 0;
    screen->scroll_bottom = screen->rows - 1;
    screen->active->horizontal_margin_left = 0;
    screen->active->horizontal_margin_right = screen->columns - 1;
    screen->wrap_pending = false;
    saved = &screen->active->saved_cursor;
    saved->row = 0;
    saved->column = 0;
    saved->pending_wrap = false;
    saved->visible = true;
    saved->auto_wrap = true;
    saved->origin_mode = false;
    memset(
        saved->line_drawing_character_sets,
        0,
        sizeof(saved->line_drawing_character_sets));
    saved->active_character_set = 0;
    saved->style = screen->style;
    home_cursor(screen);
    boxrig_screen_mark_all(screen);
}

static void update_last_printed(
    boxrig_screen *screen,
    const char *text,
    size_t text_length,
    uint8_t column_width)
{
    if (text_length == 0) {
        free(screen->last_printed_text);
        screen->last_printed_text = NULL;
        screen->last_printed_length = 0;
        screen->last_printed_capacity = 0;
        screen->last_printed_width = column_width;
        return;
    }
    if (text_length > screen->last_printed_capacity) {
        char *replacement = realloc(screen->last_printed_text, text_length);

        if (replacement == NULL) {
            return;
        }
        screen->last_printed_text = replacement;
        screen->last_printed_capacity = text_length;
    }
    memcpy(screen->last_printed_text, text, text_length);
    screen->last_printed_length = text_length;
    screen->last_printed_width = column_width;
}

/* Takes ownership of prepared text before wrapping can move cell storage. */
static void place_cluster(
    boxrig_screen *screen,
    boxrig_cell *prepared,
    bool remember)
{
    boxrig_cell *cell;
    size_t right = effective_right_margin(screen);
    size_t left = effective_left_margin(screen);
    size_t column;
    uint8_t column_width = prepared->column_width;

    if (screen->wrap_pending) {
        if (screen->auto_wrap) {
            screen->cursor_column = left;
            linefeed(screen, true);
        } else {
            screen->wrap_pending = false;
        }
    }
    if ((size_t)column_width > right - screen->cursor_column + 1) {
        if (screen->auto_wrap && screen->cursor_column > left) {
            screen->cursor_column = left;
            linefeed(screen, true);
        } else {
            column_width = 1;
            prepared->column_width = 1;
        }
    }
    mark_cursor(screen);
    if ((int64_t)screen->cursor_row < screen->active->output_origin_row ||
        ((int64_t)screen->cursor_row == screen->active->output_origin_row &&
         screen->cursor_column < screen->active->output_origin_column)) {
        screen->active->output_origin_row = (int32_t)screen->cursor_row;
        screen->active->output_origin_column = screen->cursor_column;
    }
    cell = cell_at(screen, screen->cursor_row, screen->cursor_column);
    bool text_changed = true;
    bool repaint = true;
    if (screen->insert_mode) {
        boxrig_screen_insert_cells(
            screen,
            screen->cursor_row,
            screen->cursor_column,
            right + 1,
            column_width);
    } else if (column_width != 1 || cell->column_width != 1 || cell->continuation ||
               screen->columns == 1) {
        /* move_cell releases an overwritten single-width cluster. A full
         * row erase also clears the soft-wrap flag on one-column screens. */
        boxrig_screen_erase_cells(
            screen,
            screen->cursor_row,
            screen->cursor_column,
            screen->cursor_column + column_width);
    } else if (cell->text_length == prepared->text_length && cell->text_length) {
        /* Repainting an existing glyph can change its style and link without
         * changing the projected line. Keep all cursor and REP updates. */
        text_changed = memcmp(boxrig_cell_text(cell), boxrig_cell_text(prepared),
                              cell->text_length) != 0;
        repaint = text_changed || screen->cursor_visible ||
            cell->hyperlink_handle != prepared->hyperlink_handle ||
            !boxrig_same_style(&cell->style, &prepared->style);
    }
    move_cell(screen->owner, cell, prepared);
    for (column = 1; column < column_width; column++) {
        boxrig_cell *continuation = cell_at(
            screen,
            screen->cursor_row,
            screen->cursor_column + column);

        set_blank(screen->owner, continuation, cell->style);
        continuation->column_width = 0;
        continuation->continuation = true;
        continuation->hyperlink_handle = cell->hyperlink_handle;
        retain_cell_hyperlink(screen->owner, continuation->hyperlink_handle);
        continuation->style = cell->style;
    }
    if (remember) {
        update_last_printed(
            screen,
            boxrig_cell_text(cell),
            cell->text_length,
            cell->column_width);
    }
    if (text_changed) mark_text(screen, screen->cursor_row);
    if (repaint) damage_interval(screen, screen->cursor_row, screen->cursor_column,
                                 screen->cursor_column + column_width);
    /* The cursor can stay at the right edge even when autowrap is disabled.
     * Retain the actual anchor for subsequent combining characters. */
    screen->grapheme_row = screen->cursor_row;
    screen->grapheme_column = screen->cursor_column;
    if (screen->cursor_column + column_width - 1 < right) {
        screen->cursor_column += column_width;
    } else {
        screen->cursor_column = right;
        screen->wrap_pending = screen->auto_wrap;
    }
    mark_cursor(screen);
}

static boxrig_status put_cluster(
    boxrig_screen *screen,
    const uint8_t *text,
    size_t text_length,
    uint8_t column_width,
    bool remember)
{
    size_t right = effective_right_margin(screen);
    size_t left = effective_left_margin(screen);

    if (column_width == 0) {
        column_width = 1;
    }
    if ((size_t)column_width > right - left + 1) {
        column_width = 1;
    }
    /* The destination is a fresh cell. Copy directly into its final storage
     * before a wrap or scroll can invalidate the borrowed source. */
    boxrig_cell prepared = {
        .text_length = text_length,
        .column_width = column_width,
        .hyperlink_handle = screen->active_hyperlink,
        .style = screen->style
    };
    if (text_length > BOXRIG_CELL_INLINE_BYTES) {
        prepared.text_storage.heap = malloc(text_length);
        if (!prepared.text_storage.heap) return BOXRIG_STATUS_OUT_OF_MEMORY;
        memcpy(prepared.text_storage.heap, text, text_length);
    } else if (text_length == 1) {
        prepared.text_storage.bytes[0] = (char)text[0];
    } else if (text_length) {
        memcpy(prepared.text_storage.bytes, text, text_length);
    }
    retain_cell_hyperlink(screen->owner, prepared.hyperlink_handle);

    place_cluster(screen, &prepared, remember);
    return BOXRIG_STATUS_OK;
}

static bool grapheme_cell_is_valid(const boxrig_screen *screen)
{
    const boxrig_cell *cell;

    if (!screen->grapheme_active ||
        screen->grapheme_buffer != screen->active ||
        screen->grapheme_row >= screen->rows ||
        screen->grapheme_column >= screen->columns) {
        return false;
    }
    cell = &screen->grapheme_buffer->row_cells[
        screen->grapheme_row][screen->grapheme_column];
    return !cell->continuation && cell->text_length != 0;
}

boxrig_status boxrig_screen_put_codepoint(
    boxrig_screen *screen,
    int32_t codepoint)
{
    uint8_t encoded[4];
    size_t encoded_length = boxrig_unicode_encode(codepoint, encoded);
    return boxrig_screen_put_encoded(screen, codepoint, encoded, encoded_length);
}

boxrig_status boxrig_screen_put_encoded(
    boxrig_screen *screen, int32_t codepoint, const uint8_t *encoded, size_t encoded_length)
{
    bool ambiguous_is_wide =
        screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_WIDE;

    if (encoded_length == 0) {
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
    if (grapheme_cell_is_valid(screen)) {
        boxrig_cell *cell = &screen->grapheme_buffer->row_cells[
            screen->grapheme_row][screen->grapheme_column];
        boxrig_unicode_cluster_analyzer candidate =
            screen->grapheme_analyzer;
        bool breaks = !boxrig_unicode_cluster_analyzer_accept(
            &candidate,
            codepoint,
            ambiguous_is_wide,
            screen->emoji_variation_width == BOXRIG_EMOJI_VARIATION_WIDTH_WIDE);

        if (!breaks &&
            cell->text_length >
                BOXRIG_TEXT_CLUSTER_CAPACITY_MAX - encoded_length) {
            breaks = true;
        }
        if (!breaks) {
            uint8_t new_width = candidate.column_width;
            if (screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_FONT) {
                uint8_t joined[BOXRIG_TEXT_CLUSTER_CAPACITY_MAX];
                boxrig_text_cluster_measurement measurement;
                memcpy(joined, boxrig_cell_text(cell), cell->text_length);
                memcpy(joined + cell->text_length, encoded, encoded_length);
                boxrig_status status = boxrig_screen_measure_text_cluster(screen,
                    joined, cell->text_length + encoded_length,
                    cell->style.attributes, &measurement);
                if (status != BOXRIG_STATUS_OK) return status;
                new_width = measurement.column_width;
            }
            if (new_width > effective_right_margin(screen) - effective_left_margin(screen) + 1)
                new_width = 1;
            boxrig_status status = append_cell_text(
                cell,
                encoded,
                encoded_length);

            if (status != BOXRIG_STATUS_OK) {
                return status;
            }
            if (new_width != cell->column_width) {
                boxrig_cell prepared;
                size_t old_width = cell->column_width;
                size_t old_row = screen->grapheme_row;
                size_t old_column = screen->grapheme_column;
                bool insert_mode = screen->insert_mode;
                /* Detach the whole grapheme before wrapping can scroll its
                 * row. Replacing a growing cluster must not insert it twice. */
                memset(&prepared, 0, sizeof(prepared));
                move_cell(screen->owner, &prepared, cell);
                prepared.column_width = new_width;
                for (size_t offset = 0; offset < old_width; offset++)
                    set_blank(screen->owner, cell_at(screen, old_row, old_column + offset), screen->style);
                mark_interval(screen, old_row, old_column, old_column + old_width);
                screen->cursor_row = old_row;
                screen->cursor_column = old_column;
                screen->wrap_pending = false;
                screen->insert_mode = false;
                place_cluster(screen, &prepared, false);
                screen->insert_mode = insert_mode;
                cell = cell_at(
                    screen, screen->grapheme_row, screen->grapheme_column);
            }
            screen->grapheme_analyzer = candidate;
            update_last_printed(
                screen,
                boxrig_cell_text(cell),
                cell->text_length,
                cell->column_width);
            mark_interval(
                screen,
                screen->grapheme_row,
                screen->grapheme_column,
                screen->grapheme_column + cell->column_width);
            return BOXRIG_STATUS_OK;
        }
        boxrig_screen_end_text(screen);
    } else if (screen->grapheme_active) {
        boxrig_screen_end_text(screen);
    }

    boxrig_unicode_cluster_analyzer_initialize(&screen->grapheme_analyzer);
    (void)boxrig_unicode_cluster_analyzer_accept(
        &screen->grapheme_analyzer,
        codepoint,
        ambiguous_is_wide,
        screen->emoji_variation_width == BOXRIG_EMOJI_VARIATION_WIDTH_WIDE);
    {
        uint8_t width = screen->grapheme_analyzer.column_width;
        if (screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_FONT) {
            boxrig_text_cluster_measurement measurement;
            boxrig_status status = boxrig_screen_measure_text_cluster(screen,
                encoded, encoded_length, screen->style.attributes, &measurement);
            if (status != BOXRIG_STATUS_OK) return status;
            width = measurement.column_width;
        }
        if (screen->owner != NULL) {
            boxrig_text_monitor_begin_mutation(screen->owner);
        }
        boxrig_status status = put_cluster(
            screen,
            encoded,
            encoded_length,
            width,
            true);

        if (status != BOXRIG_STATUS_OK) {
            if (screen->owner != NULL) {
                boxrig_text_monitor_end_mutation(screen->owner);
            }
            return status;
        }
    }
    screen->grapheme_active = true;
    screen->grapheme_buffer = screen->active;
    return BOXRIG_STATUS_OK;
}

size_t boxrig_screen_put_ascii_run(
    boxrig_screen *screen,
    const uint8_t *bytes,
    size_t length)
{
    boxrig_cell *row_cells;
    const boxrig_cell *anchor;
    size_t row;
    size_t start;
    size_t count;
    size_t end;
    size_t dirty_start;
    size_t dirty_end;

    if (screen == NULL || bytes == NULL || length == 0 ||
        screen->insert_mode || screen->left_right_margin_mode ||
        screen->line_drawing_character_sets[screen->active_character_set] ||
        screen->wrap_pending || screen->columns <= 2 ||
        screen->graphics_sink.text_row_changed != NULL ||
        screen->last_printed_capacity == 0 ||
        screen->last_printed_text == NULL ||
        (screen->owner != NULL &&
         boxrig_terminal_text_monitor_count(screen->owner) != 0) ||
        !grapheme_cell_is_valid(screen) ||
        screen->grapheme_row != screen->cursor_row ||
        screen->grapheme_column + 1 != screen->cursor_column) {
        return 0;
    }
    anchor = cell_at(screen, screen->grapheme_row, screen->grapheme_column);
    if (anchor->text_length != 1 || anchor->column_width != 1 ||
        (uint8_t)boxrig_cell_text(anchor)[0] < 0x20 ||
        (uint8_t)boxrig_cell_text(anchor)[0] > 0x7e) {
        return 0;
    }
    row = screen->cursor_row;
    start = screen->cursor_column;
    count = length < screen->columns - start
                ? length
                : screen->columns - start;
    end = start + count;
    row_cells = screen->active->row_cells[row];
    dirty_start = end;
    dirty_end = start;

    /* Only the two cells crossing the run boundary need separate erasure.
     * Replacing every cell through erase_cell_range would also clear the
     * row's soft-wrap flag when the run covers its full width. */
    boxrig_screen_end_text(screen);
    mark_cursor(screen);
    if (row_cells[start].continuation) {
        set_blank(screen->owner, &row_cells[start - 1], screen->style);
        dirty_start = start - 1;
    }
    if (end < screen->columns && row_cells[end].continuation) {
        set_blank(screen->owner, &row_cells[end], screen->style);
        dirty_end = end + 1;
    }
    bool text_changed = dirty_start < start || dirty_end > end;
    for (size_t index = 0; index < count; index++) {
        size_t column = start + index;
        boxrig_cell *cell = &row_cells[column];
        if (cell->text_length != 1 || cell->column_width != 1 ||
            (uint8_t)boxrig_cell_text(cell)[0] != bytes[index]) {
            text_changed = true;
        } else if (!screen->cursor_visible && cell->hyperlink_handle == screen->active_hyperlink &&
                   boxrig_same_style(&cell->style, &screen->style)) {
            continue;
        }
        if (column < dirty_start) dirty_start = column;
        if (column >= dirty_end) dirty_end = column + 1;
        set_blank(screen->owner, cell, screen->style);
        cell->text_storage.bytes[0] = (char)bytes[index];
        cell->text_length = 1;
        cell->hyperlink_handle = screen->active_hyperlink;
        retain_cell_hyperlink(screen->owner, cell->hyperlink_handle);
        cell->style = screen->style;
    }
    if (text_changed) mark_text(screen, row);
    if (dirty_start < dirty_end) damage_interval(screen, row, dirty_start, dirty_end);
    screen->grapheme_row = row;
    screen->grapheme_column = end - 1;
    screen->grapheme_buffer = screen->active;
    boxrig_unicode_cluster_analyzer_initialize(&screen->grapheme_analyzer);
    (void)boxrig_unicode_cluster_analyzer_accept(
        &screen->grapheme_analyzer,
        (int32_t)bytes[count - 1],
        screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_WIDE,
        screen->emoji_variation_width == BOXRIG_EMOJI_VARIATION_WIDTH_WIDE);
    screen->grapheme_active = true;
    screen->last_printed_text[0] = (char)bytes[count - 1];
    screen->last_printed_length = 1;
    screen->last_printed_width = 1;
    if (end < screen->columns) {
        screen->cursor_column = end;
    } else {
        screen->cursor_column = screen->columns - 1;
        screen->wrap_pending = screen->auto_wrap;
    }
    mark_cursor(screen);
    return count;
}

void boxrig_screen_put_byte(boxrig_screen *screen, uint8_t byte)
{
    (void)boxrig_screen_put_codepoint(screen, (int32_t)byte);
}

bool boxrig_screen_translate_byte(
    const boxrig_screen *screen,
    uint8_t byte,
    int32_t *codepoint_out)
{
    static const int32_t line_drawing[] = {
        0x25c6, 0x2592, 0x2409, 0x240c, 0x240d, 0x240a, 0x00b0, 0x00b1,
        0x2424, 0x240b, 0x2518, 0x2510, 0x250c, 0x2514, 0x253c, 0x23ba,
        0x23bb, 0x2500, 0x23bc, 0x23bd, 0x251c, 0x2524, 0x2534, 0x252c,
        0x2502, 0x2264, 0x2265, 0x03c0, 0x2260, 0x00a3, 0x00b7,
    };

    if (screen == NULL || codepoint_out == NULL || byte < 0x20 ||
        byte > 0x7e ||
        !screen->line_drawing_character_sets[screen->active_character_set]) {
        return false;
    }
    *codepoint_out = byte >= (uint8_t)'`'
                         ? line_drawing[byte - (uint8_t)'`']
                         : (int32_t)byte;
    return true;
}

void boxrig_screen_linefeed(boxrig_screen *screen, bool carriage_return)
{
    boxrig_screen_end_text(screen);
    linefeed(screen, false);
    if (carriage_return) {
        set_cursor(screen, screen->cursor_row, effective_left_margin(screen));
    }
}

void boxrig_screen_execute(boxrig_screen *screen, uint8_t control)
{
    size_t column;

    boxrig_screen_end_text(screen);

    switch (control) {
    case 0x0e:
        screen->active_character_set = 1;
        break;
    case 0x0f:
        screen->active_character_set = 0;
        break;
    case 0x08:
        mark_cursor(screen);
        screen->wrap_pending = false;
        if (screen->cursor_column > effective_left_margin(screen)) {
            screen->cursor_column =
                screen->cursor_column_mode == BOXRIG_CURSOR_COLUMN_MODE_UTF16
                    ? move_cursor_utf16(screen, 1, false)
                    : screen->cursor_column - 1;
        }
        mark_cursor(screen);
        break;
    case 0x09:
        mark_cursor(screen);
        screen->wrap_pending = false;
        column = screen->cursor_column + 1;
        while (column < effective_right_margin(screen) &&
               !screen->tab_stops[column]) {
            column++;
        }
        if (column > effective_right_margin(screen)) {
            column = effective_right_margin(screen);
        }
        screen->cursor_column = column;
        mark_cursor(screen);
        break;
    case 0x0a:
    case 0x0b:
    case 0x0c:
        boxrig_screen_linefeed(screen, screen->newline_mode);
        break;
    case 0x0d:
        set_cursor(
            screen,
            screen->cursor_row,
            effective_left_margin(screen));
        break;
    default:
        break;
    }
}

static void save_cursor_state(boxrig_screen *screen)
{
    screen->saved_cursor_row = screen->cursor_row;
    screen->saved_cursor_column = screen->cursor_column;
    screen->active->saved_cursor.pending_wrap = screen->wrap_pending;
    screen->saved_cursor_visible = screen->cursor_visible;
    screen->active->saved_cursor.auto_wrap = screen->auto_wrap;
    screen->active->saved_cursor.origin_mode = screen->origin_mode;
    memcpy(
        screen->active->saved_cursor.line_drawing_character_sets,
        screen->line_drawing_character_sets,
        sizeof(screen->line_drawing_character_sets));
    screen->active->saved_cursor.active_character_set =
        screen->active_character_set;
    screen->saved_style = screen->style;
}

static void restore_cursor_state(boxrig_screen *screen)
{
    mark_cursor(screen);
    screen->cursor_row = clamp_index(screen->saved_cursor_row, screen->rows);
    screen->cursor_column = clamp_index(
        screen->saved_cursor_column, screen->columns);
    screen->cursor_visible = screen->saved_cursor_visible;
    screen->auto_wrap = screen->active->saved_cursor.auto_wrap;
    screen->origin_mode = screen->active->saved_cursor.origin_mode;
    memcpy(
        screen->line_drawing_character_sets,
        screen->active->saved_cursor.line_drawing_character_sets,
        sizeof(screen->line_drawing_character_sets));
    screen->active_character_set =
        screen->active->saved_cursor.active_character_set;
    screen->style = screen->saved_style;
    screen->wrap_pending = screen->active->saved_cursor.pending_wrap;
    mark_cursor(screen);
}

void boxrig_screen_dispatch_escape(
    boxrig_screen *screen,
    const uint8_t *intermediates,
    size_t intermediate_count,
    uint8_t final_byte)
{
    boxrig_screen_end_text(screen);
    if (intermediate_count == 1 &&
        (intermediates[0] == (uint8_t)'(' ||
         intermediates[0] == (uint8_t)')') &&
        (final_byte == (uint8_t)'0' || final_byte == (uint8_t)'A' ||
         final_byte == (uint8_t)'B')) {
        size_t character_set = intermediates[0] == (uint8_t)'(' ? 0u : 1u;

        screen->line_drawing_character_sets[character_set] =
            final_byte == (uint8_t)'0';
        return;
    }
    if (intermediate_count != 0) {
        return;
    }
    switch (final_byte) {
    case '7':
        save_cursor_state(screen);
        break;
    case '8':
        restore_cursor_state(screen);
        break;
    case 'D':
        linefeed(screen, false);
        break;
    case 'E':
        set_cursor(
            screen,
            screen->cursor_row,
            effective_left_margin(screen));
        linefeed(screen, false);
        break;
    case 'H':
        screen->tab_stops[screen->cursor_column] = true;
        break;
    case 'M':
        reverse_index(screen);
        break;
    case 'c':
        boxrig_screen_reset(screen);
        break;
    default:
        break;
    }
}

static uint32_t parameter_value(
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    size_t index,
    uint32_t default_value,
    bool zero_is_default)
{
    uint32_t value;

    if (index >= parameter_count || parameters[index].subparameter ||
        !parameters[index].has_value) {
        return default_value;
    }
    value = parameters[index].value;
    if (zero_is_default && value == 0) {
        return default_value;
    }
    return value;
}

static size_t movement_parameter(
    const boxrig_parser_parameter *parameters,
    size_t parameter_count)
{
    uint32_t value = parameter_value(parameters, parameter_count, 0, 1, true);

#if SIZE_MAX < UINT32_MAX
    if (value > SIZE_MAX) {
        return SIZE_MAX;
    }
#endif
    return (size_t)value;
}

static void expand_wide_range(
    boxrig_screen *screen,
    size_t row,
    size_t *start,
    size_t *end)
{
    boxrig_text_workload_observe_wide_range();
    if (*end > screen->columns) {
        *end = screen->columns;
    }
    while (*start > 0 && cell_at(screen, row, *start)->continuation) {
        (*start)--;
    }
    while (*end < screen->columns &&
           cell_at(screen, row, *end)->continuation) {
        (*end)++;
    }
}

static void erase_cell_range(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end,
    bool selective)
{
    size_t column;
    size_t changed_start = screen->columns;
    size_t changed_end = 0;

    if (row >= screen->rows || start >= screen->columns || start >= end) {
        return;
    }
    expand_wide_range(screen, row, &start, &end);
    for (column = start; column < end; column++) {
        if (selective && cell_at(screen, row, column)->style.protected_cell) {
            continue;
        }
        set_blank(screen->owner, cell_at(screen, row, column), screen->style);
        if (changed_start > column) {
            changed_start = column;
        }
        changed_end = column + 1;
    }
    if (changed_start == 0 && changed_end == screen->columns) {
        screen->active->line_soft_wrapped[row] = false;
    }
    mark_interval(screen, row, changed_start, changed_end);
}

void boxrig_screen_erase_cells(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end)
{
    erase_cell_range(screen, row, start, end, false);
}

static void repair_wide_cells(boxrig_screen *screen, size_t row)
{
    repair_buffer_wide_cells(screen->owner,
        screen->active, screen->columns, row, screen->style);
}

void boxrig_screen_insert_cells(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end,
    size_t count)
{
    size_t width;
    size_t column;

    if (row >= screen->rows || start >= screen->columns || start >= end ||
        count == 0) {
        return;
    }
    if (end > screen->columns) {
        end = screen->columns;
    }
    while (start > 0 && cell_at(screen, row, start)->continuation) {
        start--;
    }
    width = end - start;
    if (count > width) {
        count = width;
    }
    if (count < width) {
        column = end - count;
        while (column > start) {
            column--;
            move_cell(screen->owner,
                cell_at(screen, row, column + count),
                cell_at(screen, row, column));
        }
    }
    for (column = start; column < start + count; column++) {
        set_blank(screen->owner, cell_at(screen, row, column), screen->style);
    }
    repair_wide_cells(screen, row);
    mark_interval(screen, row, 0, screen->columns);
}

void boxrig_screen_delete_cells(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end,
    size_t count)
{
    size_t width;
    size_t column;

    if (row >= screen->rows || start >= screen->columns || start >= end ||
        count == 0) {
        return;
    }
    if (end > screen->columns) {
        end = screen->columns;
    }
    while (start > 0 && cell_at(screen, row, start)->continuation) {
        start--;
    }
    width = end - start;
    if (count > width) {
        count = width;
    }
    if (count < width) {
        for (column = start; column < end - count; column++) {
            move_cell(screen->owner,
                cell_at(screen, row, column),
                cell_at(screen, row, column + count));
        }
    }
    for (column = end - count; column < end; column++) {
        set_blank(screen->owner, cell_at(screen, row, column), screen->style);
    }
    repair_wide_cells(screen, row);
    mark_interval(screen, row, 0, screen->columns);
}

static void erase_row(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end,
    bool selective)
{
    erase_cell_range(screen, row, start, end, selective);
}

static void erase_display(
    boxrig_screen *screen,
    uint32_t mode,
    bool selective)
{
    size_t row;

    if (!selective && (mode == 2 ||
            (mode == 0 && screen->cursor_row == 0 && screen->cursor_column == 0) ||
            (mode == 1 && screen->cursor_row + 1 == screen->rows && screen->cursor_column + 1 == screen->columns))) {
        screen->active->output_origin_row = 0;
        screen->active->output_origin_column = 0;
    }
    if (mode == 3) {
        if (!selective) {
            if (screen->graphics_sink.erase_display != NULL) {
                screen->graphics_sink.erase_display(screen->owner, mode);
            }
            clear_history(screen);
            if (screen->graphics_sink.viewport_did_change != NULL) {
                screen->graphics_sink.viewport_did_change(screen->owner);
            }
            boxrig_screen_mark_all(screen);
        }
    } else if (mode == 0) {
        erase_row(
            screen,
            screen->cursor_row,
            screen->cursor_column,
            screen->columns,
            selective);
        for (row = screen->cursor_row + 1; row < screen->rows; row++) {
            erase_row(screen, row, 0, screen->columns, selective);
        }
    } else if (mode == 1) {
        for (row = 0; row < screen->cursor_row; row++) {
            erase_row(screen, row, 0, screen->columns, selective);
        }
        erase_row(
            screen,
            screen->cursor_row,
            0,
            screen->cursor_column + 1,
            selective);
    } else if (mode == 2) {
        if (!selective && screen->graphics_sink.erase_display != NULL) {
            screen->graphics_sink.erase_display(screen->owner, mode);
        }
        for (row = 0; row < screen->rows; row++) {
            erase_row(screen, row, 0, screen->columns, selective);
        }
    }
}

static void erase_line(
    boxrig_screen *screen,
    uint32_t mode,
    bool selective)
{
    if (mode == 0) {
        erase_row(
            screen,
            screen->cursor_row,
            screen->cursor_column,
            screen->columns,
            selective);
    } else if (mode == 1) {
        erase_row(
            screen,
            screen->cursor_row,
            0,
            screen->cursor_column + 1,
            selective);
    } else if (mode == 2) {
        erase_row(
            screen,
            screen->cursor_row,
            0,
            screen->columns,
            selective);
    }
}

static boxrig_color indexed_color(uint8_t index)
{
    boxrig_color color;

    memset(&color, 0, sizeof(color));
    color.kind = BOXRIG_COLOR_INDEXED;
    color.index = index;
    return color;
}

static boxrig_color rgb_color(uint8_t red, uint8_t green, uint8_t blue)
{
    boxrig_color color;

    memset(&color, 0, sizeof(color));
    color.kind = BOXRIG_COLOR_RGB;
    color.red = red;
    color.green = green;
    color.blue = blue;
    return color;
}

static bool byte_parameter(
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    size_t index,
    uint8_t *value_out)
{
    if (index >= parameter_count || parameters[index].subparameter ||
        !parameters[index].has_value || parameters[index].value > 255) {
        return false;
    }
    *value_out = (uint8_t)parameters[index].value;
    return true;
}

static void set_underline_style(
    boxrig_screen *screen,
    boxrig_underline_style underline_style)
{
    screen->style.underline_style = underline_style;
    if (underline_style == BOXRIG_UNDERLINE_NONE) {
        screen->style.attributes &= ~(uint32_t)BOXRIG_CELL_UNDERLINE;
    } else {
        screen->style.attributes |= BOXRIG_CELL_UNDERLINE;
    }
}

static bool any_byte_parameter(
    const boxrig_parser_parameter *parameters,
    size_t index,
    uint8_t *value_out)
{
    if (!parameters[index].has_value || parameters[index].value > 255) {
        return false;
    }
    *value_out = (uint8_t)parameters[index].value;
    return true;
}

static bool colon_color(
    const boxrig_parser_parameter *parameters,
    size_t start,
    size_t end,
    boxrig_color *color_out)
{
    uint8_t component0;
    uint8_t component1;
    uint8_t component2;

    if (start + 2 < end && parameters[start + 1].has_value &&
        parameters[start + 1].value == 5 &&
        any_byte_parameter(parameters, start + 2, &component0)) {
        *color_out = indexed_color(component0);
        return true;
    }
    if (start + 4 < end && parameters[start + 1].has_value &&
        parameters[start + 1].value == 2 &&
        any_byte_parameter(parameters, end - 3, &component0) &&
        any_byte_parameter(parameters, end - 2, &component1) &&
        any_byte_parameter(parameters, end - 1, &component2)) {
        *color_out = rgb_color(component0, component1, component2);
        return true;
    }
    return false;
}

static void assign_sgr_color(
    boxrig_screen *screen,
    uint32_t selector,
    boxrig_color color)
{
    if (selector == 38) {
        screen->style.foreground = color;
    } else if (selector == 48) {
        screen->style.background = color;
    } else {
        screen->style.underline_color = color;
    }
}

static void select_graphic_rendition(
    boxrig_screen *screen,
    const boxrig_parser_parameter *parameters,
    size_t parameter_count)
{
    size_t index = 0;

    if (parameter_count == 0) {
        screen->style = default_style();
        return;
    }
    /* A single semicolon RGB color is common in full-screen applications.
     * Leave omitted values, colon groups and mixed attributes to the loop. */
    if (parameter_count == 5 &&
        (parameters[0].value == 38 || parameters[0].value == 48) &&
        parameters[1].value == 2 &&
        parameters[0].has_value && parameters[1].has_value &&
        !parameters[0].subparameter && !parameters[1].subparameter) {
        uint8_t red, green, blue;
        if (byte_parameter(parameters, 5, 2, &red) &&
            byte_parameter(parameters, 5, 3, &green) &&
            byte_parameter(parameters, 5, 4, &blue)) {
            assign_sgr_color(screen, parameters[0].value, rgb_color(red, green, blue));
            return;
        }
    }
    while (index < parameter_count) {
        size_t group_end = index + 1;
        uint32_t value;
        uint8_t component0;
        uint8_t component1;
        uint8_t component2;

        if (parameters[index].subparameter) {
            index++;
            continue;
        }
        while (group_end < parameter_count &&
               parameters[group_end].subparameter) {
            group_end++;
        }
        value = parameters[index].has_value ? parameters[index].value : 0;
        if (group_end > index + 1) {
            if (value == 4 && parameters[index + 1].has_value) {
                switch (parameters[index + 1].value) {
                case 0:
                    set_underline_style(screen, BOXRIG_UNDERLINE_NONE);
                    break;
                case 1:
                    set_underline_style(screen, BOXRIG_UNDERLINE_SINGLE);
                    break;
                case 2:
                    set_underline_style(screen, BOXRIG_UNDERLINE_DOUBLE);
                    break;
                case 3:
                    set_underline_style(screen, BOXRIG_UNDERLINE_CURLY);
                    break;
                case 4:
                    set_underline_style(screen, BOXRIG_UNDERLINE_DOTTED);
                    break;
                case 5:
                    set_underline_style(screen, BOXRIG_UNDERLINE_DASHED);
                    break;
                default:
                    break;
                }
            } else if (value == 38 || value == 48 || value == 58) {
                boxrig_color color;

                if (colon_color(parameters, index, group_end, &color)) {
                    assign_sgr_color(screen, value, color);
                }
            }
            index = group_end;
            continue;
        }
        switch (value) {
        case 0:
            screen->style = default_style();
            break;
        case 1:
            screen->style.attributes |= BOXRIG_CELL_BOLD;
            break;
        case 2:
            screen->style.attributes |= BOXRIG_CELL_FAINT;
            break;
        case 3:
            screen->style.attributes |= BOXRIG_CELL_ITALIC;
            break;
        case 4:
            set_underline_style(screen, BOXRIG_UNDERLINE_SINGLE);
            break;
        case 5:
            screen->style.attributes |= BOXRIG_CELL_BLINK;
            screen->style.attributes &= ~(uint32_t)BOXRIG_CELL_RAPID_BLINK;
            break;
        case 6:
            screen->style.attributes |= BOXRIG_CELL_BLINK | BOXRIG_CELL_RAPID_BLINK;
            break;
        case 7:
            screen->style.attributes |= BOXRIG_CELL_INVERSE;
            break;
        case 8:
            screen->style.attributes |= BOXRIG_CELL_CONCEALED;
            break;
        case 9:
            screen->style.attributes |= BOXRIG_CELL_STRIKETHROUGH;
            break;
        case 21:
            set_underline_style(screen, BOXRIG_UNDERLINE_DOUBLE);
            break;
        case 22:
            screen->style.attributes &=
                ~(uint32_t)(BOXRIG_CELL_BOLD | BOXRIG_CELL_FAINT);
            break;
        case 23:
            screen->style.attributes &= ~(uint32_t)BOXRIG_CELL_ITALIC;
            break;
        case 24:
            set_underline_style(screen, BOXRIG_UNDERLINE_NONE);
            break;
        case 25:
            screen->style.attributes &=
                ~(uint32_t)(BOXRIG_CELL_BLINK | BOXRIG_CELL_RAPID_BLINK);
            break;
        case 27:
            screen->style.attributes &= ~(uint32_t)BOXRIG_CELL_INVERSE;
            break;
        case 28:
            screen->style.attributes &= ~(uint32_t)BOXRIG_CELL_CONCEALED;
            break;
        case 29:
            screen->style.attributes &= ~(uint32_t)BOXRIG_CELL_STRIKETHROUGH;
            break;
        case 30:
        case 31:
        case 32:
        case 33:
        case 34:
        case 35:
        case 36:
        case 37:
            screen->style.foreground = indexed_color((uint8_t)(value - 30));
            break;
        case 39:
            screen->style.foreground = default_color();
            break;
        case 40:
        case 41:
        case 42:
        case 43:
        case 44:
        case 45:
        case 46:
        case 47:
            screen->style.background = indexed_color((uint8_t)(value - 40));
            break;
        case 49:
            screen->style.background = default_color();
            break;
        case 59:
            screen->style.underline_color = default_color();
            break;
        case 90:
        case 91:
        case 92:
        case 93:
        case 94:
        case 95:
        case 96:
        case 97:
            screen->style.foreground =
                indexed_color((uint8_t)(value - 90 + 8));
            break;
        case 100:
        case 101:
        case 102:
        case 103:
        case 104:
        case 105:
        case 106:
        case 107:
            screen->style.background =
                indexed_color((uint8_t)(value - 100 + 8));
            break;
        case 38:
        case 48:
        case 58:
            if (index + 2 < parameter_count &&
                parameter_value(parameters, parameter_count, index + 1, 0, false) ==
                    5 &&
                byte_parameter(
                    parameters,
                    parameter_count,
                    index + 2,
                    &component0)) {
                assign_sgr_color(
                    screen, value, indexed_color(component0));
                index += 2;
            } else if (index + 4 < parameter_count &&
                       parameter_value(
                           parameters,
                           parameter_count,
                           index + 1,
                           0,
                           false) == 2 &&
                       byte_parameter(
                           parameters,
                           parameter_count,
                           index + 2,
                           &component0) &&
                       byte_parameter(
                           parameters,
                           parameter_count,
                           index + 3,
                           &component1) &&
                       byte_parameter(
                           parameters,
                           parameter_count,
                           index + 4,
                           &component2)) {
                assign_sgr_color(
                    screen,
                    value,
                    rgb_color(component0, component1, component2));
                index += 4;
            }
            break;
        default:
            break;
        }
        index++;
    }
}

static size_t subtract_clamped(
    size_t value,
    size_t amount,
    size_t minimum)
{
    if (value <= minimum || amount > value - minimum) {
        return minimum;
    }
    return value - amount;
}

static size_t add_clamped(size_t value, size_t amount, size_t maximum)
{
    if (value >= maximum || amount > maximum - value) {
        return maximum;
    }
    return value + amount;
}

static size_t cursor_top(const boxrig_screen *screen)
{
    return screen->origin_mode ? screen->scroll_top : 0;
}

static size_t cursor_bottom(const boxrig_screen *screen)
{
    return screen->origin_mode ? screen->scroll_bottom : screen->rows - 1;
}

static size_t cursor_left(const boxrig_screen *screen)
{
    return screen->origin_mode && screen->left_right_margin_mode
               ? screen->active->horizontal_margin_left
               : 0;
}

static size_t cursor_right(const boxrig_screen *screen)
{
    return screen->origin_mode && screen->left_right_margin_mode
               ? screen->active->horizontal_margin_right
               : screen->columns - 1;
}

typedef struct utf16_unit_counter {
    size_t count;
} utf16_unit_counter;

static boxrig_status count_utf16_units(
    void *context, int32_t codepoint, const uint8_t *bytes, size_t length)
{
    (void)bytes;
    (void)length;
    utf16_unit_counter *counter = context;

    counter->count += codepoint > 0xffff ? 2 : 1;
    return BOXRIG_STATUS_OK;
}

static size_t cell_utf16_units(const boxrig_cell *cell)
{
    boxrig_unicode_decoder decoder;
    utf16_unit_counter counter = {0};
    size_t index;

    if (cell->text_length == 0) {
        return 1;
    }
    boxrig_unicode_decoder_initialize(&decoder);
    for (index = 0; index < cell->text_length; index++) {
        if (boxrig_unicode_decoder_put(
                &decoder,
                (uint8_t)boxrig_cell_text(cell)[index],
                count_utf16_units,
                &counter) != BOXRIG_STATUS_OK) {
            return 1;
        }
    }
    if (boxrig_unicode_decoder_flush(
            &decoder,
            count_utf16_units,
            &counter) != BOXRIG_STATUS_OK ||
        counter.count == 0) {
        return 1;
    }
    return counter.count;
}

static void cursor_cell_metrics(
    boxrig_screen *screen,
    size_t row,
    size_t column,
    size_t right,
    size_t *width_out,
    size_t *utf16_units_out)
{
    boxrig_cell *cell = cell_at(screen, row, column);
    size_t width = cell->continuation || cell->column_width == 0
                       ? 1
                       : cell->column_width;

    if (width > right - column + 1) {
        width = right - column + 1;
    }
    *width_out = width;
    *utf16_units_out = cell->continuation ? 1 : cell_utf16_units(cell);
}

static size_t utf16_column_from_visual(
    boxrig_screen *screen,
    size_t row,
    size_t visual_column,
    size_t left,
    size_t right)
{
    size_t column = left;
    size_t utf16_column = 0;

    if (visual_column <= left) {
        return 0;
    }
    if (visual_column > right) {
        visual_column = right;
    }
    while (column < visual_column && column <= right) {
        size_t width;
        size_t units;
        size_t visual_offset;

        cursor_cell_metrics(
            screen,
            row,
            column,
            right,
            &width,
            &units);
        visual_offset = visual_column - column;
        if (visual_offset < width) {
            utf16_column +=
                (units * visual_offset + width - 1) / width;
            break;
        }
        utf16_column += units;
        column += width;
    }
    return utf16_column;
}

static size_t visual_column_from_utf16(
    boxrig_screen *screen,
    size_t row,
    size_t utf16_column,
    size_t left,
    size_t right)
{
    size_t column = left;
    size_t consumed = 0;

    while (column < right && consumed < utf16_column) {
        size_t width;
        size_t units;
        size_t remaining = utf16_column - consumed;

        cursor_cell_metrics(
            screen,
            row,
            column,
            right,
            &width,
            &units);
        if (remaining < units) {
            size_t visual_offset =
                (remaining * width + units - 1) / units;

            return add_clamped(column, visual_offset, right);
        }
        consumed += units;
        column = add_clamped(column, width, right);
    }
    return column;
}

static size_t move_cursor_utf16(
    boxrig_screen *screen,
    size_t amount,
    bool forward)
{
    size_t left = cursor_left(screen);
    size_t right = cursor_right(screen);
    size_t current = utf16_column_from_visual(
        screen,
        screen->cursor_row,
        screen->cursor_column,
        left,
        right);
    size_t target = forward
                        ? add_clamped(current, amount, SIZE_MAX)
                        : subtract_clamped(current, amount, 0);

    return visual_column_from_utf16(
        screen,
        screen->cursor_row,
        target,
        left,
        right);
}

static void set_cursor_style(boxrig_screen *screen, uint32_t style)
{
    boxrig_cursor_shape shape;
    bool blinking;

    switch (style) {
    case 0:
    case 1:
        shape = BOXRIG_CURSOR_BLOCK;
        blinking = true;
        break;
    case 2:
        shape = BOXRIG_CURSOR_BLOCK;
        blinking = false;
        break;
    case 3:
        shape = BOXRIG_CURSOR_UNDERLINE;
        blinking = true;
        break;
    case 4:
        shape = BOXRIG_CURSOR_UNDERLINE;
        blinking = false;
        break;
    case 5:
        shape = BOXRIG_CURSOR_BAR;
        blinking = true;
        break;
    case 6:
        shape = BOXRIG_CURSOR_BAR;
        blinking = false;
        break;
    default:
        return;
    }
    mark_cursor(screen);
    screen->cursor_shape = shape;
    screen->cursor_blinking = blinking;
    mark_cursor(screen);
}

static void set_character_protection(boxrig_screen *screen, uint32_t mode)
{
    if (mode == 1) {
        screen->style.protected_cell = true;
    } else if (mode == 0 || mode == 2) {
        screen->style.protected_cell = false;
    }
}

static void repeat_last_character(boxrig_screen *screen, size_t amount)
{
    size_t width;
    size_t settling_count;
    size_t index;

    if (screen->last_printed_length == 0) {
        return;
    }
    if (screen->ambiguous_width == BOXRIG_AMBIGUOUS_WIDTH_FONT) {
        boxrig_text_cluster_measurement measurement;
        if (boxrig_screen_measure_text_cluster(screen,
                (const uint8_t *)screen->last_printed_text,
                screen->last_printed_length, screen->style.attributes,
                &measurement) != BOXRIG_STATUS_OK) return;
        screen->last_printed_width = measurement.column_width;
    }
    width = effective_right_margin(screen) - effective_left_margin(screen) + 1;
    settling_count = (screen->rows + 1) * screen->columns;
    if (amount > settling_count) {
        size_t excess = amount - settling_count;

        /* Whole rows no longer change a screen filled with the repeated cell. */
        amount -= excess - excess % width;
    }
    for (index = 0; index < amount; index++) {
        if (put_cluster(
                screen,
                (const uint8_t *)screen->last_printed_text,
                screen->last_printed_length,
                screen->last_printed_width,
                false) != BOXRIG_STATUS_OK) {
            return;
        }
    }
}

static void switch_screen_buffer(boxrig_screen *screen, bool alternate)
{
    if (!BOXRIG_FEATURE_ALT_SCREEN) return;
    bool changed = screen->alternate_active != alternate;

    if (changed && screen->graphics_sink.buffer_will_switch != NULL) {
        screen->graphics_sink.buffer_will_switch(screen->owner);
    }
    screen->alternate_active = alternate;
    screen->active = alternate ? &screen->alternate : &screen->primary;
    if (changed) {
        boxrig_screen_change_history_view(screen, screen->viewport_offset);
        screen->active_buffer_revision++;
        if (screen->active_buffer_revision == 0) {
            screen->active_buffer_revision = 1;
        }
        if (screen->graphics_sink.buffer_did_switch != NULL) {
            screen->graphics_sink.buffer_did_switch(screen->owner);
        }
    }
    boxrig_screen_damage_all(screen);
}

static void set_alternate_screen_mode(
    boxrig_screen *screen,
    uint32_t mode,
    bool enabled)
{
    if (!BOXRIG_FEATURE_ALT_SCREEN && mode != 1048) return;
    if (mode == 47) {
        switch_screen_buffer(screen, enabled);
        return;
    }
    if (mode == 1047) {
        if (enabled) {
            switch_screen_buffer(screen, true);
        } else if (screen->alternate_active) {
            if (screen->graphics_sink.buffer_reset != NULL) {
                screen->graphics_sink.buffer_reset(screen->owner, true);
            }
            reset_buffer(screen, &screen->alternate, screen->style);
            switch_screen_buffer(screen, false);
        }
        return;
    }
    if (mode == 1048) {
        if (enabled) {
            save_cursor_state(screen);
        } else {
            restore_cursor_state(screen);
        }
        return;
    }
    if (mode == 1049) {
        if (enabled && !screen->alternate_active) {
            save_cursor_state(screen);
            if (screen->graphics_sink.buffer_reset != NULL) {
                screen->graphics_sink.buffer_reset(screen->owner, true);
            }
            reset_buffer(screen, &screen->alternate, screen->style);
            switch_screen_buffer(screen, true);
        } else if (!enabled && screen->alternate_active) {
            if (screen->graphics_sink.buffer_reset != NULL) {
                screen->graphics_sink.buffer_reset(screen->owner, true);
            }
            reset_buffer(screen, &screen->alternate, screen->style);
            switch_screen_buffer(screen, false);
            restore_cursor_state(screen);
        }
    }
}

void boxrig_screen_update_synchronized_output_time(
    boxrig_screen *screen,
    uint64_t milliseconds)
{
    if (!screen->synchronized_output) {
        screen->synchronized_output_deadline_set = false;
        return;
    }
    if (!screen->synchronized_output_deadline_set) {
        /* A missing end marker must not hide subsequent shell output forever.
         * Repeated begin markers do not prolong an already open batch. */
        screen->synchronized_output_deadline_milliseconds =
            milliseconds > UINT64_MAX - UINT64_C(1000)
                ? UINT64_MAX : milliseconds + UINT64_C(1000);
        screen->synchronized_output_deadline_set = true;
    }
    if (milliseconds >= screen->synchronized_output_deadline_milliseconds) {
        screen->synchronized_output = false;
        screen->synchronized_output_deadline_set = false;
        boxrig_screen_damage_all(screen);
    }
}

static void set_private_modes(
    boxrig_screen *screen,
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    bool enabled)
{
    size_t index;

    for (index = 0; index < parameter_count; index++) {
        if (parameters[index].subparameter || !parameters[index].has_value) {
            continue;
        }
        switch (parameters[index].value) {
        case 5:
            if (screen->reverse_video != enabled) {
                screen->reverse_video = enabled;
                boxrig_screen_damage_all(screen);
            }
            break;
        case 6:
            screen->origin_mode = enabled;
            home_cursor(screen);
            break;
        case 7:
            screen->auto_wrap = enabled;
            if (!enabled) {
                screen->wrap_pending = false;
            }
            break;
        case 12:
            mark_cursor(screen);
            screen->cursor_blinking = enabled;
            mark_cursor(screen);
            break;
        case 25:
            mark_cursor(screen);
            screen->cursor_visible = enabled;
            mark_cursor(screen);
            break;
        case 69:
            screen->left_right_margin_mode = enabled;
            if (!enabled) {
                screen->active->horizontal_margin_left = 0;
                screen->active->horizontal_margin_right = screen->columns - 1;
            }
            home_cursor(screen);
            break;
        case 2026:
            screen->synchronized_output = enabled;
            if (!enabled) {
                screen->synchronized_output_deadline_set = false;
            } else if (screen->owner != NULL &&
                       screen->owner->animation_clock == NULL &&
                       screen->owner->graphics_protocol.monotonic_time_set) {
                boxrig_screen_update_synchronized_output_time(
                    screen,
                    screen->owner->graphics_protocol.monotonic_time_milliseconds);
            }
            break;
        case 47:
        case 1047:
        case 1048:
        case 1049:
            set_alternate_screen_mode(
                screen, parameters[index].value, enabled);
            break;
        default:
            break;
        }
    }
}

static void set_standard_modes(
    boxrig_screen *screen,
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    bool enabled)
{
    size_t index;

    for (index = 0; index < parameter_count; index++) {
        if (parameters[index].subparameter || !parameters[index].has_value) {
            continue;
        }
        switch (parameters[index].value) {
        case 4:
            screen->insert_mode = enabled;
            break;
        case 20:
            screen->newline_mode = enabled;
            break;
        default:
            break;
        }
    }
}

static bool cursor_in_scroll_region(const boxrig_screen *screen)
{
    if (screen->cursor_row < screen->scroll_top ||
        screen->cursor_row > screen->scroll_bottom) {
        return false;
    }
    return !screen->left_right_margin_mode ||
           (screen->cursor_column >=
                screen->active->horizontal_margin_left &&
            screen->cursor_column <=
                screen->active->horizontal_margin_right);
}

void boxrig_screen_dispatch_csi(
    boxrig_screen *screen,
    uint8_t private_marker,
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    const uint8_t *intermediates,
    size_t intermediate_count,
    uint8_t final_byte)
{
    size_t amount;
    size_t row;
    size_t column;
    uint32_t mode;

    if (screen->grapheme_active) boxrig_screen_end_text(screen);
    if (final_byte == 'm' && !private_marker && !intermediate_count) {
        select_graphic_rendition(screen, parameters, parameter_count);
        return;
    }
    if (private_marker == 0 && intermediate_count == 1 &&
        final_byte == (uint8_t)'q' && intermediates[0] == (uint8_t)' ') {
        mode = parameter_value(parameters, parameter_count, 0, 0, false);
        set_cursor_style(screen, mode);
        return;
    }
    if (private_marker == 0 && intermediate_count == 1 &&
        final_byte == (uint8_t)'q' && intermediates[0] == (uint8_t)'"') {
        mode = parameter_value(parameters, parameter_count, 0, 0, false);
        set_character_protection(screen, mode);
        return;
    }
    if (intermediate_count != 0) {
        return;
    }
    if (private_marker == (uint8_t)'?' &&
        (final_byte == (uint8_t)'J' || final_byte == (uint8_t)'K')) {
        mode = parameter_value(parameters, parameter_count, 0, 0, false);
        if (final_byte == (uint8_t)'J') {
            erase_display(screen, mode, true);
        } else {
            erase_line(screen, mode, true);
        }
        return;
    }
    if (private_marker == (uint8_t)'?' &&
        (final_byte == (uint8_t)'h' || final_byte == (uint8_t)'l')) {
        set_private_modes(
            screen,
            parameters,
            parameter_count,
            final_byte == (uint8_t)'h');
        return;
    }
    if (private_marker == 0 &&
        (final_byte == (uint8_t)'h' || final_byte == (uint8_t)'l')) {
        set_standard_modes(
            screen,
            parameters,
            parameter_count,
            final_byte == (uint8_t)'h');
        return;
    }
    if (private_marker != 0) {
        return;
    }
    amount = movement_parameter(parameters, parameter_count);
    switch (final_byte) {
    case 'A':
        set_cursor(
            screen,
            subtract_clamped(
                screen->cursor_row,
                amount,
                cursor_top(screen)),
            screen->cursor_column);
        break;
    case 'B':
        set_cursor(
            screen,
            add_clamped(screen->cursor_row, amount, cursor_bottom(screen)),
            screen->cursor_column);
        break;
    case 'C':
        set_cursor(
            screen,
            screen->cursor_row,
            screen->cursor_column_mode == BOXRIG_CURSOR_COLUMN_MODE_UTF16
                ? move_cursor_utf16(screen, amount, true)
                : add_clamped(
                      screen->cursor_column,
                      amount,
                      cursor_right(screen)));
        break;
    case 'D':
        set_cursor(
            screen,
            screen->cursor_row,
            screen->cursor_column_mode == BOXRIG_CURSOR_COLUMN_MODE_UTF16
                ? move_cursor_utf16(screen, amount, false)
                : subtract_clamped(
                      screen->cursor_column,
                      amount,
                      cursor_left(screen)));
        break;
    case 'E':
        set_cursor(
            screen,
            add_clamped(screen->cursor_row, amount, cursor_bottom(screen)),
            cursor_left(screen));
        break;
    case 'F':
        set_cursor(
            screen,
            subtract_clamped(
                screen->cursor_row,
                amount,
                cursor_top(screen)),
            cursor_left(screen));
        break;
    case 'G':
        column = (size_t)parameter_value(
            parameters,
            parameter_count,
            0,
            1,
            true);
        if (screen->cursor_column_mode == BOXRIG_CURSOR_COLUMN_MODE_UTF16) {
            column = visual_column_from_utf16(
                screen,
                screen->cursor_row,
                column - 1,
                cursor_left(screen),
                cursor_right(screen));
        } else {
            column = add_clamped(
                cursor_left(screen),
                column - 1,
                cursor_right(screen));
        }
        set_cursor(screen, screen->cursor_row, column);
        break;
    case 'H':
    case 'f':
        row = (size_t)parameter_value(
            parameters,
            parameter_count,
            0,
            1,
            true);
        column = (size_t)parameter_value(
            parameters,
            parameter_count,
            1,
            1,
            true);
        row = add_clamped(
            cursor_top(screen),
            row - 1,
            cursor_bottom(screen));
        if (screen->cursor_column_mode == BOXRIG_CURSOR_COLUMN_MODE_UTF16) {
            column = visual_column_from_utf16(
                screen,
                row,
                column - 1,
                cursor_left(screen),
                cursor_right(screen));
        } else {
            column = add_clamped(
                cursor_left(screen),
                column - 1,
                cursor_right(screen));
        }
        set_cursor(screen, row, column);
        break;
    case 'd':
        row = (size_t)parameter_value(
            parameters,
            parameter_count,
            0,
            1,
            true);
        row = add_clamped(
            cursor_top(screen),
            row - 1,
            cursor_bottom(screen));
        set_cursor(screen, row, screen->cursor_column);
        break;
    case '@':
        if (screen->cursor_column >= effective_left_margin(screen) &&
            screen->cursor_column <= effective_right_margin(screen)) {
            boxrig_screen_insert_cells(
                screen,
                screen->cursor_row,
                screen->cursor_column,
                effective_right_margin(screen) + 1,
                amount);
        }
        break;
    case 'P':
        if (screen->cursor_column >= effective_left_margin(screen) &&
            screen->cursor_column <= effective_right_margin(screen)) {
            boxrig_screen_delete_cells(
                screen,
                screen->cursor_row,
                screen->cursor_column,
                effective_right_margin(screen) + 1,
                amount);
        }
        break;
    case 'X':
        if (screen->cursor_column >= effective_left_margin(screen) &&
            screen->cursor_column <= effective_right_margin(screen)) {
            erase_cell_range(
                screen,
                screen->cursor_row,
                screen->cursor_column,
                add_clamped(
                    screen->cursor_column,
                    amount,
                    effective_right_margin(screen) + 1),
                false);
        }
        break;
    case 'L':
        if (cursor_in_scroll_region(screen)) {
            scroll_down(
                screen,
                screen->cursor_row,
                screen->scroll_bottom,
                amount);
        }
        break;
    case 'M':
        if (cursor_in_scroll_region(screen)) {
            scroll_up(
                screen,
                screen->cursor_row,
                screen->scroll_bottom,
                amount);
        }
        break;
    case 'S':
        scroll_up(screen, screen->scroll_top, screen->scroll_bottom, amount);
        break;
    case 'T':
    case '^':
        scroll_down(screen, screen->scroll_top, screen->scroll_bottom, amount);
        break;
    case 'b':
        repeat_last_character(screen, amount);
        break;
    case 'g':
        mode = parameter_value(parameters, parameter_count, 0, 0, false);
        if (mode == 0) {
            screen->tab_stops[screen->cursor_column] = false;
        } else if (mode == 3) {
            memset(
                screen->tab_stops,
                0,
                screen->columns * sizeof(*screen->tab_stops));
        }
        break;
    case 'J':
        mode = parameter_value(parameters, parameter_count, 0, 0, false);
        erase_display(screen, mode, false);
        break;
    case 'K':
        mode = parameter_value(parameters, parameter_count, 0, 0, false);
        erase_line(screen, mode, false);
        break;
    case 'r':
        row = (size_t)parameter_value(
            parameters,
            parameter_count,
            0,
            1,
            true);
        column = (size_t)parameter_value(
            parameters,
            parameter_count,
            1,
            (uint32_t)screen->rows,
            true);
        if (row < column && column <= screen->rows) {
            screen->scroll_top = row - 1;
            screen->scroll_bottom = column - 1;
            home_cursor(screen);
        }
        break;
    case 's':
        if (screen->left_right_margin_mode) {
            row = (size_t)parameter_value(
                parameters,
                parameter_count,
                0,
                1,
                true);
            column = (size_t)parameter_value(
                parameters,
                parameter_count,
                1,
                (uint32_t)screen->columns,
                true);
            if (row < column && column <= screen->columns) {
                screen->active->horizontal_margin_left = row - 1;
                screen->active->horizontal_margin_right = column - 1;
                home_cursor(screen);
            }
        } else {
            save_cursor_state(screen);
        }
        break;
    case 'u':
        restore_cursor_state(screen);
        break;
    default:
        break;
    }
}

bool boxrig_screen_query_mode(
    const boxrig_screen *screen,
    bool private_mode,
    uint32_t mode,
    bool *enabled_out)
{
    if (enabled_out == NULL) {
        return false;
    }
    if (!private_mode) {
        if (mode == 4) {
            *enabled_out = screen->insert_mode;
            return true;
        }
        if (mode == 20) {
            *enabled_out = screen->newline_mode;
            return true;
        }
        return false;
    }
    switch (mode) {
    case 5:
        *enabled_out = screen->reverse_video;
        return true;
    case 6:
        *enabled_out = screen->origin_mode;
        return true;
    case 7:
        *enabled_out = screen->auto_wrap;
        return true;
    case 12:
        *enabled_out = screen->cursor_blinking;
        return true;
    case 25:
        *enabled_out = screen->cursor_visible;
        return true;
    case 47:
    case 1047:
    case 1049:
        *enabled_out = screen->alternate_active;
        return true;
    case 69:
        *enabled_out = screen->left_right_margin_mode;
        return true;
    case 1048:
        *enabled_out = false;
        return true;
    case 2026:
        *enabled_out = screen->synchronized_output;
        return true;
    default:
        return false;
    }
}
