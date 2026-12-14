/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#ifndef BOXRIG_TERMINAL_INTERNAL_H
#define BOXRIG_TERMINAL_INTERNAL_H

#include "boxrig/terminal.h"
#include "dcs.h"
#include "graphics.h"
#include "parser.h"
#include "unicode.h"
#include "codec.h"

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

typedef struct boxrig_cell_style {
    uint32_t attributes;
    boxrig_underline_style underline_style;
    boxrig_color underline_color;
    boxrig_color foreground;
    boxrig_color background;
    bool protected_cell;
} boxrig_cell_style;

static inline bool boxrig_same_color(boxrig_color a, boxrig_color b)
{
    return a.kind == b.kind && a.index == b.index && a.red == b.red &&
        a.green == b.green && a.blue == b.blue;
}

static inline bool boxrig_same_style(const boxrig_cell_style *a, const boxrig_cell_style *b)
{
    return a->attributes == b->attributes && a->underline_style == b->underline_style &&
        a->protected_cell == b->protected_cell && boxrig_same_color(a->foreground, b->foreground) &&
        boxrig_same_color(a->background, b->background) && boxrig_same_color(a->underline_color, b->underline_color);
}

/* Reuse the pointer slot without enlarging cells on 32-bit targets. */
enum { BOXRIG_CELL_INLINE_BYTES = sizeof(char *) };

typedef struct boxrig_cell {
    union {
        char *heap;
        char bytes[BOXRIG_CELL_INLINE_BYTES];
    } text_storage;
    size_t text_length;
    uint8_t column_width;
    bool continuation;
    /* Read-only cells decoded from history borrow even short strings. */
    bool borrowed_text;
    uint32_t hyperlink_handle;
    boxrig_cell_style style;
} boxrig_cell;

/* Derive the address after a cell move; inline text never owns a self-pointer. */
static inline const char *boxrig_cell_text(const boxrig_cell *cell)
{
    if (cell->text_length == 0) {
        return NULL;
    }
    return !cell->borrowed_text && cell->text_length <= BOXRIG_CELL_INLINE_BYTES
               ? cell->text_storage.bytes : cell->text_storage.heap;
}

/* Projection state at the end of a soft-wrapped fragment. The next
 * fragment can resume hashing, including spaces between occupied cells. */
typedef struct boxrig_text_prefix {
    uint64_t hash_a;
    uint64_t hash_b;
    size_t byte_length;
    size_t end_column;
} boxrig_text_prefix;

typedef struct boxrig_text_fragment_metadata {
    boxrig_text_line_id line_id;
    size_t logical_column_offset;
    uint64_t line_revision;
    uint64_t content_hash_a;
    uint64_t content_hash_b;
    size_t projected_length;
    size_t projected_end_column;
    bool needs_sync;
    bool newly_created;
    bool prefix_valid;
    boxrig_text_prefix prefix;
} boxrig_text_fragment_metadata;

typedef struct boxrig_hyperlink_entry {
    char *uri;
    size_t uri_length;
    char *id;
    size_t id_length;
    /* Live cells only; active_hyperlink is retained independently. Temporary
     * resize copies join these counts only after the replacement is committed. */
    size_t cell_references;
} boxrig_hyperlink_entry;

typedef struct boxrig_history_cache boxrig_history_cache;
typedef struct boxrig_history_block boxrig_history_block;

typedef struct boxrig_history_line {
    union {
        boxrig_cell *raw;
        boxrig_history_block *block;
    } storage;
    bool soft_wrapped;
    bool encoded;
    bool has_links;
    uint32_t block_offset;
    boxrig_text_fragment_metadata text;
} boxrig_history_line;

typedef struct boxrig_saved_cursor {
    size_t row;
    size_t column;
    bool pending_wrap;
    bool visible;
    bool auto_wrap;
    bool origin_mode;
    bool line_drawing_character_sets[2];
    unsigned int active_character_set;
    boxrig_cell_style style;
} boxrig_saved_cursor;

typedef struct boxrig_cell_position {
    size_t row;
    size_t column;
} boxrig_cell_position;

typedef struct boxrig_host_item_entry {
    boxrig_host_item item;
    uint8_t *payload_storage;
    size_t payload_storage_length;
    boxrig_notification_view notification;
    boxrig_notification_text_view notification_types[16];
    boxrig_graphics_transport_view graphics_transport;
} boxrig_host_item_entry;

typedef struct boxrig_notification_state boxrig_notification_state;
typedef struct boxrig_text_monitor_state boxrig_text_monitor_state;
typedef struct boxrig_text_recognizer_state boxrig_text_recognizer_state;

typedef struct boxrig_pending_request {
    uint64_t request_id;
    boxrig_host_item_type type;
    bool active;
} boxrig_pending_request;

typedef enum boxrig_output_segment_kind {
    BOXRIG_OUTPUT_SEGMENT_DATA = 0,
    BOXRIG_OUTPUT_SEGMENT_BARRIER
} boxrig_output_segment_kind;

typedef struct boxrig_output_segment {
    struct boxrig_output_segment *next;
    boxrig_output_segment_kind kind;
    uint8_t *bytes;
    size_t length;
    size_t offset;
    size_t spare; /* Unused bytes after length, never counted as pending output. */
    size_t reservation;
    uint64_t request_id;
    uint8_t clipboard_selectors[12];
    size_t clipboard_selector_count;
    boxrig_parser_string_terminator terminator;
} boxrig_output_segment;

enum {
    BOXRIG_KITTY_KEYBOARD_STACK_CAPACITY = 16,
    BOXRIG_KITTY_DISAMBIGUATE = 1u << 0,
    BOXRIG_KITTY_REPORT_EVENTS = 1u << 1,
    BOXRIG_KITTY_REPORT_ALTERNATE_KEYS = 1u << 2,
    BOXRIG_KITTY_REPORT_ALL_KEYS = 1u << 3,
    BOXRIG_KITTY_REPORT_ASSOCIATED_TEXT = 1u << 4,
    BOXRIG_KITTY_ALL_FLAGS = (1u << 5) - 1
};

typedef enum boxrig_mouse_tracking_mode {
    BOXRIG_MOUSE_TRACKING_NONE = 0,
    BOXRIG_MOUSE_TRACKING_X10,
    BOXRIG_MOUSE_TRACKING_VT200,
    BOXRIG_MOUSE_TRACKING_BUTTON_EVENT,
    BOXRIG_MOUSE_TRACKING_ANY_EVENT
} boxrig_mouse_tracking_mode;

typedef struct boxrig_kitty_keyboard_mode {
    uint32_t flags;
    uint32_t stack[BOXRIG_KITTY_KEYBOARD_STACK_CAPACITY];
    size_t stack_count;
} boxrig_kitty_keyboard_mode;

typedef struct boxrig_input_state {
    bool application_cursor;
    bool application_keypad;
    bool bracketed_paste;
    bool focus_reporting;
    bool sgr_mouse;
    bool pixel_mouse;
    bool alternate_scroll;
    bool eight_bit_meta;
    boxrig_mouse_tracking_mode mouse_tracking;
    bool paste_active;
    bool paste_bracketed;
    boxrig_kitty_keyboard_mode primary_keyboard;
    boxrig_kitty_keyboard_mode alternate_keyboard;
} boxrig_input_state;

typedef struct boxrig_screen_buffer {
    /* Owns every cell; row_cells only permutes row starts in this allocation. */
    boxrig_cell *cell_storage;
    boxrig_cell **row_cells;
    bool *line_soft_wrapped;
    boxrig_text_fragment_metadata *text_fragments;
    boxrig_cell_position cursor;
    /* Start of the output since the last screen erase, relative to live row zero.
     * A negative row records overflow even when scrollback is disabled. */
    int32_t output_origin_row;
    size_t output_origin_column;
    size_t scroll_region_top;
    size_t scroll_region_bottom;
    size_t horizontal_margin_left;
    size_t horizontal_margin_right;
    bool pending_wrap;
    boxrig_saved_cursor saved_cursor;
} boxrig_screen_buffer;

typedef struct boxrig_screen_reflow_marker {
    void *context;
    size_t source_row;
    size_t source_column;
    size_t logical_offset;
    bool width_mapped;
    int64_t anchor_delta;
    int64_t destination_row;
    size_t destination_column;
} boxrig_screen_reflow_marker;

typedef struct boxrig_screen_graphics_sink {
    void (*text_row_changed)(boxrig_terminal *terminal, size_t row);
    void (*scroll_will_change)(
        boxrig_terminal *terminal,
        size_t top,
        size_t bottom,
        size_t count,
        bool downward);
    void (*scroll_did_change)(boxrig_terminal *terminal);
    void (*erase_display)(boxrig_terminal *terminal, uint32_t mode);
    void (*viewport_will_change)(boxrig_terminal *terminal);
    void (*viewport_did_change)(boxrig_terminal *terminal);
    void (*buffer_will_switch)(boxrig_terminal *terminal);
    void (*buffer_did_switch)(boxrig_terminal *terminal);
    void (*buffer_reset)(boxrig_terminal *terminal, bool alternate);
} boxrig_screen_graphics_sink;

enum {
    BOXRIG_SYNC_PRIMARY = 1,
    BOXRIG_SYNC_ALTERNATE = 2,
    BOXRIG_SYNC_BOTH = BOXRIG_SYNC_PRIMARY | BOXRIG_SYNC_ALTERNATE
};

typedef struct boxrig_screen {
    boxrig_terminal *owner;
    boxrig_screen_graphics_sink graphics_sink;
    size_t rows;
    size_t columns;
    boxrig_screen_buffer primary;
    boxrig_screen_buffer alternate;
    boxrig_screen_buffer *active;
    bool *tab_stops;
    size_t *dirty_start;
    size_t *dirty_end;
    bool cursor_visible;
    bool auto_wrap;
    bool origin_mode;
    bool insert_mode;
    bool newline_mode;
    bool left_right_margin_mode;
    bool reverse_video;
    bool synchronized_output;
    bool synchronized_output_deadline_set;
    uint64_t synchronized_output_deadline_milliseconds;
    bool alternate_active;
    uint64_t active_buffer_revision;
    uint64_t text_epoch;
    uint64_t next_text_line_serial;
    uint64_t text_revision;
    uint64_t text_layout_revision;
    bool text_identity_limit;
    /* Input changed text fragments since the last document sync. Structural
     * operations such as resize and checkpoint restore can force a full sync. */
    uint8_t text_sync_pending;
    boxrig_cursor_shape cursor_shape;
    bool cursor_blinking;
    boxrig_history_line *history;
    boxrig_history_cache *history_cache;
    boxrig_scrollback_compression history_mode;
    bool history_pack_pending;
    size_t history_capacity;
    size_t history_start;
    size_t history_count;
    /* History before this index is synchronized, except a truncated first line.
     * Visible rows remain candidates even when this equals history_count. */
    size_t text_history_sync_start;
    size_t viewport_offset;
    size_t viewport_anchor_column;
    boxrig_ambiguous_width ambiguous_width;
    boxrig_emoji_variation_width emoji_variation_width;
    boxrig_font_width_resolver font_width_resolver;
    void *font_width_context;
    bool remeasure_widths;
    boxrig_cursor_column_mode cursor_column_mode;
    char *last_printed_text;
    size_t last_printed_length;
    size_t last_printed_capacity;
    uint8_t last_printed_width;
    bool grapheme_active;
    boxrig_screen_buffer *grapheme_buffer;
    size_t grapheme_row;
    size_t grapheme_column;
    boxrig_unicode_cluster_analyzer grapheme_analyzer;
    uint32_t active_hyperlink;
    size_t test_scrollback_allocation_countdown;
    size_t test_text_snapshot_allocation_countdown;
    bool line_drawing_character_sets[2];
    unsigned int active_character_set;
    boxrig_cell_style style;
} boxrig_screen;

struct boxrig_animation_clock {
    boxrig_terminal *terminal;
};

bool boxrig_monitor_checkpoint_config(const boxrig_terminal *terminal, boxrig_terminal_config *config);
bool boxrig_recognizer_checkpoint_config(const boxrig_terminal *terminal, boxrig_terminal_config *config);
bool boxrig_notification_checkpoint_ready(const boxrig_terminal *terminal);

#if BOXRIG_FEATURE_ENCODING_HOOKS
boxrig_status boxrig_encoding_resolve_barrier(boxrig_terminal *terminal, boxrig_output_segment *barrier,
    const uint8_t *response, size_t length);
#endif

struct boxrig_terminal {
    boxrig_parser parser;
    boxrig_unicode_decoder decoder;
#if BOXRIG_FEATURE_ENCODING_HOOKS
    boxrig_encoding_hooks encoding_hooks;
    uint8_t *decoded_bytes;
    size_t decoded_capacity;
    size_t decoded_length;
    size_t decoded_offset;
    boxrig_encoding_channel receive_channel;
    bool receive_active;
    bool decoded_for_input;
    bool send_active;
    bool osc_title;
    bool osc_selector_done;
#endif
    size_t output_capacity;
    size_t output_usage;
    boxrig_output_segment *output_head;
    boxrig_output_segment *output_tail;
#if BOXRIG_FEATURE_COMPACT_CELLS
    struct boxrig_compact_cell { uint8_t character, colors; } *cells;
    struct boxrig_compact_damage { size_t start, end; } *damage;
    size_t rows, columns, row, column;
    uint8_t colors;
#if BOXRIG_FEATURE_LOG_CURSOR
    bool cursor_hidden;
#endif
    bool pending_wrap;
    boxrig_receive_newline receive_newline;
#else
    boxrig_dcs_state dcs;
#if BOXRIG_FEATURE_KITTY_GRAPHICS
    boxrig_kitty_graphics_state graphics;
    boxrig_kitty_graphics_protocol_state graphics_protocol;
#else
    struct {
        uint32_t cell_pixel_width, cell_pixel_height;
        uint64_t monotonic_time_milliseconds;
        bool monotonic_time_set;
    } graphics_protocol;
#endif
    boxrig_screen screen;
    boxrig_input_state input;
    boxrig_rgb palette[256];
    boxrig_rgb dynamic_colors[3];
    uint64_t color_revision;
    boxrig_hyperlink_entry *hyperlinks;
    size_t hyperlink_entry_capacity;
    size_t hyperlink_slot_count;
    size_t hyperlink_capacity;
    size_t hyperlink_length;
    boxrig_host_item_entry *host_items;
    size_t host_item_capacity;
    size_t host_item_head;
    size_t host_item_count;
    size_t host_payload_capacity;
    size_t host_payload_length;
    boxrig_pending_request *pending_requests;
    size_t pending_request_count;
    uint64_t next_request_id;
    uint8_t *osc_buffer;
    size_t osc_buffer_capacity;
    size_t osc_buffer_length;
    boxrig_parser_string_kind active_string_kind;
    size_t clipboard_capacity;
    size_t notification_capacity;
    size_t notification_pending_capacity;
    boxrig_notification_state *notification_state;
    /* The input config owns one allocation for mapping entries and bytes. */
    boxrig_input_config input_config;
    boxrig_tty_erase tty_erase;
    boxrig_newline paste_newline;
    boxrig_receive_newline receive_newline;
    uint64_t next_text_search_result_id;
    bool text_search_result_limit;
#if BOXRIG_FEATURE_TEXT_MONITOR
    boxrig_text_monitor_state *text_monitor_state;
#endif
#if BOXRIG_FEATURE_TEXT_RECOGNIZER
    boxrig_text_recognizer_state *text_recognizer_state;
#endif
    boxrig_animation_clock *animation_clock;
#endif
};

boxrig_status boxrig_screen_initialize(
    boxrig_screen *screen,
    size_t rows,
    size_t columns);
boxrig_status boxrig_screen_initialize_configured(
    boxrig_screen *screen,
    size_t rows,
    size_t columns,
    size_t scrollback_capacity,
    boxrig_ambiguous_width ambiguous_width,
    boxrig_emoji_variation_width emoji_variation_width,
    boxrig_cursor_column_mode cursor_column_mode);
boxrig_status boxrig_update_monotonic_time(boxrig_terminal *terminal, uint64_t milliseconds);
void boxrig_screen_destroy(boxrig_screen *screen);
boxrig_status boxrig_screen_measure_text_cluster(const boxrig_screen *screen,
    const uint8_t *text, size_t text_length, uint32_t attributes,
    boxrig_text_cluster_measurement *measurement_out);
boxrig_status boxrig_screen_resize(
    boxrig_screen *screen,
    size_t rows,
    size_t columns);
/* A non-NULL array reserves one additional marker for the screen's output origin. */
boxrig_status boxrig_screen_resize_with_markers(
    boxrig_screen *screen,
    size_t rows,
    size_t columns,
    boxrig_screen_reflow_marker *markers,
    size_t marker_count);
bool boxrig_screen_prepare_viewport_reflow_marker(
    const boxrig_screen *screen,
    boxrig_screen_reflow_marker *marker_out);
void boxrig_screen_apply_viewport_reflow_marker(
    boxrig_screen *screen,
    const boxrig_screen_reflow_marker *marker);
boxrig_status boxrig_screen_set_scrollback_capacity(
    boxrig_screen *screen,
    size_t row_capacity);
boxrig_status boxrig_screen_set_history_compression(
    boxrig_screen *screen, boxrig_scrollback_compression mode);
boxrig_history_cache *boxrig_history_cache_create(size_t rows, size_t columns,
    boxrig_scrollback_compression mode);
void boxrig_history_cache_destroy(boxrig_history_cache *cache);
void boxrig_history_forget_reads(boxrig_history_cache *cache);
void boxrig_history_block_release(boxrig_history_block *block);
boxrig_status boxrig_history_pack_row(boxrig_history_line *line,
    const boxrig_cell *source, size_t columns);
const boxrig_cell *boxrig_history_read(const boxrig_screen *screen, size_t logical_row);
const boxrig_cell *boxrig_history_decode(boxrig_history_cache *cache,
    const boxrig_history_line *line);
void boxrig_history_refresh_view(boxrig_screen *screen);
void boxrig_screen_change_history_view(boxrig_screen *screen, size_t offset);
void boxrig_screen_pack_pending_history(boxrig_screen *screen);
void boxrig_history_advance_head(boxrig_screen *screen, size_t discarded);
boxrig_status boxrig_history_seal(boxrig_screen *screen, size_t first, size_t count);
void boxrig_history_seal_tail(boxrig_screen *screen);
void boxrig_history_finish_slot(boxrig_screen *screen, size_t slot);
void boxrig_screen_text_initialize(boxrig_screen *screen);
void boxrig_screen_text_reset_fragment(
    boxrig_screen *screen,
    boxrig_text_fragment_metadata *fragment);
void boxrig_screen_text_sync(boxrig_screen *screen);
void boxrig_screen_text_sync_pending(boxrig_screen *screen);
/* Borrows a document cell, validating the namespace and physical coordinates. */
const boxrig_cell *boxrig_screen_text_fragment_cell(
    const boxrig_screen *screen, boxrig_text_screen text_screen,
    size_t fragment_index, size_t column);
typedef struct boxrig_text_fragment_info {
    size_t fragment_count;
    boxrig_text_position position;
    size_t projected_length;
    bool soft_wrapped;
} boxrig_text_fragment_info;
/* Read one synchronized physical fragment in constant time. The projected
 * length is for its whole logical line and is counted only at line starts. */
boxrig_status boxrig_screen_text_fragment_info(
    const boxrig_screen *screen, boxrig_text_screen text_screen,
    size_t fragment_index, boxrig_text_fragment_info *info_out);
typedef struct boxrig_text_line_projection_cursor
    boxrig_text_line_projection_cursor;
/* The cursor owns only its progress state; the caller owns the reusable
 * snapshot. No terminal cell pointer survives a resume call. */
boxrig_status boxrig_text_line_projection_cursor_create(
    boxrig_text_line_projection_cursor **cursor_out);
/* The caller has already found the complete logical-line extent with
 * budgeted fragment inspection. Reset does not traverse that extent. */
boxrig_status boxrig_text_line_projection_cursor_reset(
    boxrig_text_line_projection_cursor *cursor,
    const boxrig_terminal *terminal, boxrig_text_screen text_screen,
    size_t first_fragment, size_t next_fragment);
/* Inspect at most work_budget cells, emitted gap spaces, or UTF-8 bytes.
 * Keep snapshot_inout and its owned snapshot stable across resume calls. The
 * snapshot is usable for this line only after complete_out becomes true.
 * STALE means the caller must discard this cursor state and reset it. */
boxrig_status boxrig_text_line_projection_cursor_resume(
    boxrig_text_line_projection_cursor *cursor,
    const boxrig_terminal *terminal, size_t work_budget,
    boxrig_text_snapshot **snapshot_inout, size_t *work_used_out,
    bool *complete_out);
void boxrig_text_line_projection_cursor_destroy(
    boxrig_text_line_projection_cursor *cursor);
boxrig_status boxrig_screen_text_document_size(
    const boxrig_screen *screen,
    boxrig_text_screen text_screen,
    size_t *bytes_out,
    size_t *lines_out);
boxrig_status boxrig_terminal_reuse_text_line_snapshot(
    const boxrig_terminal *terminal,
    boxrig_text_screen text_screen,
    size_t fragment_index,
    boxrig_text_snapshot **snapshot_inout,
    size_t *next_fragment_out);
void boxrig_screen_reset(boxrig_screen *screen);
void boxrig_screen_update_synchronized_output_time(
    boxrig_screen *screen,
    uint64_t milliseconds);
void boxrig_screen_soft_reset(boxrig_screen *screen);
void boxrig_screen_insert_rows(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count);
void boxrig_screen_delete_rows(
    boxrig_screen *screen,
    size_t top,
    size_t bottom,
    size_t count);
void boxrig_screen_erase_cells(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end);
void boxrig_screen_insert_cells(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end,
    size_t count);
void boxrig_screen_delete_cells(
    boxrig_screen *screen,
    size_t row,
    size_t start,
    size_t end,
    size_t count);
void boxrig_screen_put_byte(boxrig_screen *screen, uint8_t byte);
bool boxrig_screen_translate_byte(
    const boxrig_screen *screen,
    uint8_t byte,
    int32_t *codepoint_out);
boxrig_status boxrig_screen_put_codepoint(
    boxrig_screen *screen,
    int32_t codepoint);
/* Encoded bytes must be the validated UTF-8 for this scalar. */
boxrig_status boxrig_screen_put_encoded(
    boxrig_screen *screen, int32_t codepoint, const uint8_t *encoded, size_t encoded_length);
/* Consumes a printable-ASCII span within the current row when its state is
 * equivalent to separate scalar writes. Returns zero to use that path. */
size_t boxrig_screen_put_ascii_run(
    boxrig_screen *screen,
    const uint8_t *bytes,
    size_t length);
void boxrig_screen_end_text(boxrig_screen *screen);
void boxrig_screen_move_cursor_for_image(
    boxrig_screen *screen,
    size_t rows,
    size_t columns);
const boxrig_cell *boxrig_screen_view_cell(
    const boxrig_screen *screen,
    size_t row,
    size_t column);
/* Performs one display line feed without changing the stored LNM mode. */
void boxrig_screen_linefeed(boxrig_screen *screen, bool carriage_return);
void boxrig_screen_execute(boxrig_screen *screen, uint8_t control);
void boxrig_screen_dispatch_escape(
    boxrig_screen *screen,
    const uint8_t *intermediates,
    size_t intermediate_count,
    uint8_t final_byte);
void boxrig_screen_dispatch_csi(
    boxrig_screen *screen,
    uint8_t private_marker,
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    const uint8_t *intermediates,
    size_t intermediate_count,
    uint8_t final_byte);
void boxrig_screen_mark_all(boxrig_screen *screen);
/* Redraw the viewport without invalidating measured logical text. */
void boxrig_screen_damage_all(boxrig_screen *screen);
bool boxrig_screen_query_mode(
    const boxrig_screen *screen,
    bool private_mode,
    uint32_t mode,
    bool *enabled_out);

void boxrig_input_reset(boxrig_input_state *input);
void boxrig_input_soft_reset(boxrig_input_state *input);
void boxrig_input_dispatch_escape(
    boxrig_input_state *input,
    const uint8_t *intermediates,
    size_t intermediate_count,
    uint8_t final_byte);
void boxrig_input_set_private_modes(
    boxrig_input_state *input,
    const boxrig_parser_parameter *parameters,
    size_t parameter_count,
    bool enabled);
bool boxrig_input_query_mode(
    const boxrig_input_state *input,
    bool private_mode,
    uint32_t mode,
    bool *enabled_out);
uint32_t boxrig_input_kitty_flags(
    const boxrig_input_state *input,
    bool alternate_screen);
void boxrig_input_set_kitty_flags(
    boxrig_input_state *input,
    bool alternate_screen,
    uint32_t flags,
    uint32_t mode);
void boxrig_input_push_kitty_flags(
    boxrig_input_state *input,
    bool alternate_screen,
    uint32_t flags);
void boxrig_input_pop_kitty_flags(
    boxrig_input_state *input,
    bool alternate_screen,
    uint32_t count);

boxrig_status boxrig_terminal_push_host_item(
    boxrig_terminal *terminal,
    boxrig_host_item_type type,
    uint64_t request_id,
    uint32_t flags,
    const uint8_t *payload,
    size_t payload_length);
boxrig_status boxrig_terminal_push_grid_resize(
    boxrig_terminal *terminal,
    const boxrig_grid_size_request *request);
boxrig_status boxrig_terminal_set_active_hyperlink(
    boxrig_terminal *terminal,
    const uint8_t *id,
    size_t id_length,
    const uint8_t *uri,
    size_t uri_length);
boxrig_status boxrig_terminal_queue_clipboard_request(
    boxrig_terminal *terminal,
    bool read,
    uint32_t flags,
    const uint8_t *payload,
    size_t payload_length,
    const uint8_t *selectors,
    size_t selector_count,
    boxrig_parser_string_terminator terminator,
    size_t response_reservation);
boxrig_status boxrig_terminal_queue_graphics_request(
    boxrig_terminal *terminal,
    const boxrig_graphics_transport_view *transport,
    size_t response_reservation,
    uint64_t *request_id_out);
boxrig_status boxrig_terminal_resolve_graphics_barrier(
    boxrig_terminal *terminal,
    uint64_t request_id,
    const uint8_t *response,
    size_t response_length);
bool boxrig_terminal_remove_queued_graphics_request(
    boxrig_terminal *terminal,
    uint64_t request_id);
void boxrig_terminal_test_fail_scrollback_allocation(
    boxrig_terminal *terminal,
    size_t allocation_countdown);
void boxrig_terminal_test_fail_text_snapshot_allocation(
    boxrig_terminal *terminal,
    size_t allocation_countdown);
boxrig_status boxrig_text_validate_current_grapheme_range(
    const boxrig_terminal *terminal,
    const boxrig_text_range *range);
boxrig_status boxrig_text_monitor_initialize(
    boxrig_terminal *terminal,
    const boxrig_terminal_config *config);
void boxrig_text_monitor_destroy(boxrig_terminal *terminal);
void boxrig_text_monitor_begin_mutation(boxrig_terminal *terminal);
void boxrig_text_monitor_end_mutation(boxrig_terminal *terminal);
void boxrig_text_monitor_test_set_mutation_serial(
    boxrig_terminal *terminal,
    uint64_t mutation_serial);
boxrig_status boxrig_text_recognizer_initialize(
    boxrig_terminal *terminal,
    const boxrig_terminal_config *config);
void boxrig_text_recognizer_destroy(boxrig_terminal *terminal);
#ifdef BOXRIG_MEASURE_TEXT_WORKLOADS
typedef struct boxrig_text_workload_counters {
    size_t visited_cells;
    size_t visited_bytes;
    size_t synced_fragments;
    size_t placeholder_cells;
    size_t ascii_batches;
    size_t ascii_batch_bytes;
    size_t monitor_event_queue_high_water;
    size_t monitor_staging_queue_high_water;
    size_t recognizer_event_queue_high_water;
    size_t recognizer_prepare_steps;
    size_t recognizer_unbudgeted_prepare_steps;
    size_t recognizer_cursor_creations;
    size_t recognizer_match_identity_comparisons;
    size_t recognizer_line_lookup_probes;
    size_t recognizer_result_lookup_probes;
    size_t recognizer_metadata_steps;
    size_t recognizer_finalize_steps;
    size_t hyperlink_scan_cells;
    size_t wide_range_checks;
} boxrig_text_workload_counters;

void boxrig_text_workload_counters_reset(void);
void boxrig_text_workload_counters_read(
    boxrig_text_workload_counters *counters_out);
void boxrig_text_workload_observe_placeholder_cell(void);
void boxrig_text_workload_observe_wide_range(void);
void boxrig_text_workload_observe_ascii_batch(size_t count);
void boxrig_text_workload_observe_recognizer_event_queue(size_t count);
void boxrig_text_workload_observe_recognizer_prepare_step(bool budgeted);
void boxrig_text_workload_observe_recognizer_cursor_creation(void);
void boxrig_text_workload_observe_recognizer_match_identity_comparison(void);
void boxrig_text_workload_observe_recognizer_line_lookup(void);
void boxrig_text_workload_observe_recognizer_result_lookup(void);
void boxrig_text_workload_observe_recognizer_metadata(size_t count);
void boxrig_text_workload_observe_recognizer_finalize(size_t count);
void boxrig_text_workload_observe_hyperlink_scan_cells(size_t count);
#else
#define boxrig_text_workload_observe_placeholder_cell() ((void)0)
#define boxrig_text_workload_observe_wide_range() ((void)0)
#define boxrig_text_workload_observe_ascii_batch(count) ((void)(count))
#define boxrig_text_workload_observe_recognizer_event_queue(count) \
    ((void)(count))
#define boxrig_text_workload_observe_recognizer_prepare_step(budgeted) \
    ((void)(budgeted))
#define boxrig_text_workload_observe_recognizer_cursor_creation() ((void)0)
#define boxrig_text_workload_observe_recognizer_match_identity_comparison() \
    ((void)0)
#define boxrig_text_workload_observe_recognizer_line_lookup() ((void)0)
#define boxrig_text_workload_observe_recognizer_result_lookup() ((void)0)
#define boxrig_text_workload_observe_recognizer_metadata(count) ((void)(count))
#define boxrig_text_workload_observe_recognizer_finalize(count) ((void)(count))
#define boxrig_text_workload_observe_hyperlink_scan_cells(count) ((void)(count))
#endif
boxrig_status boxrig_terminal_queue_notification(
    boxrig_terminal *terminal,
    const boxrig_notification_view *notification);
boxrig_status boxrig_terminal_append_output(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length);
bool boxrig_terminal_reset_palette_color(
    boxrig_terminal *terminal,
    uint8_t index);
bool boxrig_terminal_reset_dynamic_color(
    boxrig_terminal *terminal,
    boxrig_dynamic_color color);

boxrig_status boxrig_notification_initialize(boxrig_terminal *terminal);
void boxrig_notification_destroy(boxrig_terminal *terminal);
void boxrig_notification_reset(boxrig_terminal *terminal);
boxrig_status boxrig_notification_dispatch(
    boxrig_terminal *terminal,
    const uint8_t *payload,
    size_t payload_length,
    boxrig_parser_string_terminator terminator);

boxrig_parser_actions boxrig_interpreter_actions(boxrig_terminal *terminal);

#if !BOXRIG_FEATURE_TEXT_MONITOR
#define boxrig_text_monitor_begin_mutation(terminal) ((void)(terminal))
#define boxrig_text_monitor_end_mutation(terminal) ((void)(terminal))
#endif

#endif
