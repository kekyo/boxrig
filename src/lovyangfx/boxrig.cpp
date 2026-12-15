/* boxrig - Under MIT. */
#include "boxrig.h"
#if BOXRIG_FEATURE_COMPACT_CELLS
#include "font8x13.h"
#else
#include "font4x8.h"
#endif
#include <stdlib.h>
#include <string.h>
#ifdef BOXRIG_WROVER_PROFILE
#include "wrover_profile.h"
#endif
#if defined(ESP_PLATFORM) || defined(ESP32)
#include <esp_heap_caps.h>
#endif

#if BOXRIG_FEATURE_COMPACT_CELLS && !BOXRIG_FEATURE_LOG_CURSOR
#error "The LovyanGFX UI requires cursor controls with the compact boxrig log terminal."
#endif

// Prepare wire-order RGB565 once. LovyanGFX can transfer the row without a copy.
static constexpr uint16_t wire(uint8_t r, uint8_t g, uint8_t b)
{
    return static_cast<uint16_t>(((g & 0x1c) << 11) | ((b >> 3) << 8) | (r & 0xf8) | (g >> 5));
}

#if BOXRIG_LGFX_KITTY_GRAPHICS
#include <new>
#include "images.h"
#endif

#if BOXRIG_FEATURE_COMPACT_CELLS
static constexpr uint16_t palette[] = {
    wire(  0,   0,   0), wire(205,  49,  49), wire( 13, 188, 121), wire(229, 229,  16),
    wire( 36, 114, 200), wire(188,  63, 188), wire( 17, 168, 205), wire(229, 229, 229),
    wire(102, 102, 102), wire(241,  76,  76), wire( 35, 209, 139), wire(245, 245,  67),
    wire( 59, 142, 234), wire(214, 112, 214), wire( 41, 184, 219), wire(255, 255, 255)
};

#else
// Mix the foreground and background per RGB565 channel, in host order.
static uint16_t faint(uint16_t foreground, uint16_t background)
{
    const auto a = uint16_t(foreground << 8 | foreground >> 8);
    const auto b = uint16_t(background << 8 | background >> 8);
    const auto mid = (a & b) + (((a ^ b) & 0xf7de) >> 1);
    return uint16_t(mid << 8 | mid >> 8);
}

// Bottom three scan lines of a 4x8 cell, in SGR underline order.
static constexpr uint16_t lines[] = {0, 0x00f, 0xf0f, 0x069, 0x00a, 0x00e};

static uint16_t resolve(boxrig_terminal *terminal, const boxrig_color &color, uint16_t fallback)
{
    if (color.kind == BOXRIG_COLOR_RGB) return wire(color.red, color.green, color.blue);
    if (color.kind != BOXRIG_COLOR_INDEXED) return fallback;
    boxrig_rgb rgb;
    boxrig_terminal_get_palette_color(terminal, color.index, &rgb);
    return wire(rgb.red, rgb.green, rgb.blue);
}
#endif

Boxrig::~Boxrig() { end(); }

boxrig_status Boxrig::begin(lgfx::LGFXBase &display, const BoxrigConfig &config)
{
    if (terminal_) return BOXRIG_STATUS_BUSY;
    if (config.x < 0 || config.y < 0 || config.x >= display.width() || config.y >= display.height())
        return BOXRIG_STATUS_INVALID_ARGUMENT;
#if !BOXRIG_FEATURE_COMPACT_CELLS
    width_ = config.cellWidth;
    height_ = config.cellHeight;
    if (!width_ || !height_) return BOXRIG_STATUS_INVALID_ARGUMENT;
#endif
    size_t available = display.width() - config.x;
#if !BOXRIG_FEATURE_COMPACT_CELLS && BOXRIG_LGFX_SCROLLBACK
    if (config.scrollbarWidth > width_ || config.scrollbarWidth >= available)
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    barWidth_ = config.scrollbarWidth;
    barEnd_ = SIZE_MAX;
    available -= barWidth_;
#endif
    const size_t maxColumns = available / width_;
    const size_t maxRows = (display.height() - config.y) / height_;
    const auto cols = config.columns ? config.columns : maxColumns;
    const auto lines = config.rows ? config.rows : maxRows;
    if (!cols || cols > maxColumns || !lines || lines > maxRows)
        return BOXRIG_STATUS_INVALID_ARGUMENT;

    const size_t bytes = sizeof(uint16_t) * (config.dma ? 2 : 1);
    if (width_ > SIZE_MAX / bytes / height_) return BOXRIG_STATUS_LIMIT_EXCEEDED;
    const size_t rowBytes = width_ * height_ * bytes;
    if (cols > SIZE_MAX / rowBytes || lines > SIZE_MAX / sizeof(StoredCell) / cols)
        return BOXRIG_STATUS_LIMIT_EXCEEDED;

    auto settings = boxrig_terminal_config_default();
    settings.columns = cols;
    settings.rows = lines;
#if !BOXRIG_FEATURE_COMPACT_CELLS
    // Keep both screens and terminal replies, without desktop-sized queues.
    const auto &limits = config.limits;
    settings.scrollback_capacity = limits.scrollbackRows;
#if BOXRIG_LGFX_SELECTION
    selectionLimit_ = limits.selectionRows ? limits.selectionRows : lines;
    copyLimit_ = limits.copyBytes;
#endif
    settings.control_string_capacity = limits.controlStringBytes;
    settings.output_capacity = limits.outputBytes;
    settings.hyperlink_capacity = limits.hyperlinkBytes;
    settings.host_item_capacity = limits.hostItems;
    settings.host_payload_capacity = limits.hostPayloadBytes;
    settings.notification_capacity = limits.notificationBytes;
    settings.notification_pending_capacity = limits.pendingNotifications;
    settings.clipboard_capacity = limits.clipboardBytes;
    // Only direct transfers make sense across the UART or network.
    settings.graphics_transport_name_capacity = 0;
#if BOXRIG_LGFX_KITTY_GRAPHICS
    if (limits.graphicsStorageBytes && limits.controlStringBytes < 5122)
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    settings.graphics_storage_capacity = limits.graphicsStorageBytes;
    settings.graphics_decode_capacity = limits.graphicsDecodeBytes;
    settings.graphics_image_capacity = limits.graphicsImages;
    settings.graphics_placement_capacity = limits.graphicsPlacements;
    settings.graphics_animation_storage_capacity = limits.graphicsAnimationBytes;
    settings.graphics_frame_capacity = limits.graphicsFrames;
#else
    // A desktop build of the text-only renderer must not advertise image support.
    settings.graphics_storage_capacity = settings.graphics_decode_capacity = 0;
    settings.graphics_image_capacity = settings.graphics_placement_capacity = 0;
    settings.graphics_animation_storage_capacity = settings.graphics_frame_capacity = 0;
#endif
#endif
    const auto status = boxrig_terminal_create(&settings, &terminal_);
    if (status != BOXRIG_STATUS_OK) return status;

#if !BOXRIG_FEATURE_COMPACT_CELLS
    const auto geometry = boxrig_terminal_set_cell_pixel_geometry(terminal_, width_, height_);
    if (geometry != BOXRIG_STATUS_OK) {
        end();
        return geometry;
    }
    timed_ = cursorBlink_ = off_[0] = off_[1] = false;
    blinking_[0] = blinking_[1] = 0;
    repaint_ = true;
    revision_ = 0;
    glyph_ = config.glyph;
    glyphContext_ = config.glyphContext;
    hostObserver_ = config.hostObserver;
    hostContext_ = config.hostContext;
#if BOXRIG_LGFX_KITTY_GRAPHICS
    if (limits.graphicsStorageBytes) {
        images_ = new (std::nothrow) Images;
        if (images_) images_->damage = static_cast<Images::Row *>(calloc(lines, sizeof(Images::Row)));
        if (!images_ || !images_->damage) {
            end();
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
    }
#endif
    if (glyph_ || width_ != cellWidth || height_ != cellHeight) {
        glyphBits_ = static_cast<uint8_t *>(malloc(2 * width_ * height_));
        glyphBlink_ = static_cast<uint8_t *>(calloc(lines * cols, 1));
        if (!glyphBits_ || !glyphBlink_) {
            end();
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
    } else
#endif
    {
        // Zero cannot be an ASCII cell, including a blank or an inverted cursor.
        cache_ = static_cast<StoredCell *>(calloc(lines * cols, sizeof(StoredCell)));
        if (!cache_) {
            end();
            return BOXRIG_STATUS_OUT_OF_MEMORY;
        }
    }
#if defined(ESP_PLATFORM) || defined(ESP32)
    if (config.dma)
        pixels_ = static_cast<uint16_t *>(heap_caps_malloc(cols * rowBytes, MALLOC_CAP_DMA | MALLOC_CAP_INTERNAL));
    else
#endif
        pixels_ = static_cast<uint16_t *>(malloc(cols * rowBytes));
    if (!pixels_) {
        end();
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }

    display_ = &display;
    columns_ = cols;
    rows_ = lines;
    x_ = config.x;
    y_ = config.y;
    dma_ = config.dma;
    mergeGap_ = config.mergeGap;
    return BOXRIG_STATUS_OK;
}

void Boxrig::end()
{
    boxrig_terminal_destroy(terminal_);
#if !BOXRIG_FEATURE_COMPACT_CELLS
#if BOXRIG_LGFX_KITTY_GRAPHICS
    delete images_;
    images_ = nullptr;
#endif
#if BOXRIG_LGFX_SELECTION
    free(selection_);
    selection_ = nullptr;
    selectionCount_ = 0;
#endif
    free(glyphBits_);
    free(glyphBlink_);
    glyphBits_ = glyphBlink_ = nullptr;
    glyph_ = nullptr;
    glyphContext_ = nullptr;
    hostObserver_ = nullptr;
    hostContext_ = nullptr;
#endif
    free(cache_);
    free(pixels_);
    terminal_ = nullptr;
    display_ = nullptr;
    cache_ = nullptr;
    pixels_ = nullptr;
    columns_ = rows_ = 0;
}

size_t Boxrig::write(uint8_t byte)
{
    return write(&byte, 1);
}

size_t Boxrig::write(const uint8_t *data, size_t length)
{
    if (!terminal_ || !data || !length) return 0;
    size_t used = 0;
    boxrig_terminal_feed(terminal_, data, length, &used);
    return used;
}

#if !BOXRIG_FEATURE_COMPACT_CELLS
#if BOXRIG_LGFX_SCROLLBACK
boxrig_status Boxrig::scrollBy(int32_t delta)
{
    const auto current = scrollOffset();
    const auto position = int64_t(current) + delta;
    const auto limit = historyRows();
    return scrollTo(position <= 0 ? 0 : (uint64_t(position) > limit ? limit : size_t(position)));
}

// Reuse the two text row buffers (one with synchronous writes). Invalidate
// the gutter separately: new history can move the thumb without changing text.
bool Boxrig::drawScrollbar(uint16_t *&pixels, bool writing)
{
    if (!barWidth_) return writing;
    const auto count = boxrig_terminal_active_text_screen(terminal_) == BOXRIG_TEXT_SCREEN_PRIMARY
        ? historyRows() : 0;
    size_t start = 0, end = 0;
    if (count) {
        const size_t height = rows_ * height_;
        const auto span = size_t(uint64_t(height) * rows_ / (rows_ + count));
        const auto thumb = span ? span : 1;
        start = size_t((uint64_t(height - thumb) * (count - scrollOffset()) + count / 2) / count);
        end = start + thumb;
    }
    if (barStart_ == start && barEnd_ == end) return writing;
    barStart_ = start;
    barEnd_ = end;
    if (!writing) {
        display_->setSwapBytes(false);
        display_->startWrite();
    }
    for (size_t row = 0; row < rows_; ++row) {
        for (size_t y = 0; y < height_; ++y) {
            const auto line = row * height_ + y;
            const auto color = line >= start && line < end ? wire(192, 192, 192) : wire(32, 32, 32);
            for (size_t x = 0; x < barWidth_; ++x) pixels[y * barWidth_ + x] = color;
        }
        transfer(row, columns_, barWidth_, pixels);
    }
    return true;
}
#endif

#if BOXRIG_LGFX_SELECTION
static size_t viewportStart(const boxrig_terminal *terminal)
{
    return boxrig_terminal_active_text_screen(terminal) == BOXRIG_TEXT_SCREEN_PRIMARY
        ? boxrig_terminal_scrollback_rows(terminal) - boxrig_terminal_viewport_offset(terminal) : 0;
}

void Boxrig::clearSelection()
{
    if (!selection_) return;
    free(selection_);
    selection_ = nullptr;
    selectionCount_ = 0;
    boxrig_terminal_invalidate(terminal_);
}

// The history ring can evict rows above a selection without changing the
// selected text. Validate every row, including the interior of a rectangle,
// against its original line identity, revision and soft-wrap fragment.
bool Boxrig::refreshSelection()
{
    if (!selection_) return false;
    if (selectionBuffer_ != boxrig_terminal_active_buffer_revision(terminal_)) {
        clearSelection();
        return false;
    }
    const auto revision = boxrig_terminal_text_revision(terminal_);
    if (selection_[0].range.start.text_revision == revision) return true;

    const auto screen = boxrig_terminal_active_text_screen(terminal_);
    const auto count = boxrig_terminal_text_fragment_count(terminal_, screen);
    const auto matches = [&](size_t index, size_t i) {
        const auto &p = selection_[i].range.start;
        boxrig_text_fragment_view fragment;
        return boxrig_terminal_get_text_fragment(terminal_, screen, index, &fragment) == BOXRIG_STATUS_OK &&
            fragment.line_id.serial == p.line_id.serial && fragment.line_id.epoch == p.line_id.epoch &&
            fragment.line_revision == p.line_revision &&
            fragment.logical_column_offset == p.column - p.column % columns_;
    };
    auto first = selectionFirst_;
    if (!matches(first, 0)) {
        first = 0;
        while (first < count && !matches(first, 0)) ++first;
    }
    if (first > count || selectionCount_ > count - first) {
        clearSelection();
        return false;
    }
    for (size_t i = 0; i < selectionCount_; ++i) {
        if (!matches(first + i, i)) {
            clearSelection();
            return false;
        }
        auto &range = selection_[i].range;
        range.start.text_revision = range.end.text_revision = revision;
    }
    selectionFirst_ = first;
    return true;
}

bool Boxrig::hasSelection()
{
    return refreshSelection();
}

void Boxrig::selectionColumns(size_t row, size_t &first, size_t &end) const
{
    first = end = 0;
    if (!selection_) return;
    const auto index = viewportStart(terminal_) + row;
    if (index < selectionFirst_ || index - selectionFirst_ >= selectionCount_) return;
    const auto &range = selection_[index - selectionFirst_].range;
    first = range.start.column % columns_;
    end = first + (range.end.column - range.start.column);
}

boxrig_status Boxrig::beginSelection(size_t row, size_t column, bool rectangular)
{
    if (row >= rows_ || column >= columns_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    const auto index = viewportStart(terminal_) + row;
    return updateSelection(index, column, index, column, rectangular);
}

boxrig_status Boxrig::extendSelection(size_t row, size_t column)
{
    if (!selection_ || row >= rows_ || column >= columns_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    if (!refreshSelection()) return BOXRIG_STATUS_STALE;
    return updateSelection(selectionFirst_ + anchorRow_, anchorColumn_,
        viewportStart(terminal_) + row, column, rectangle_);
}

boxrig_status Boxrig::updateSelection(size_t anchor, size_t left, size_t focus, size_t right, bool rectangle)
{
    const auto first = anchor < focus ? anchor : focus;
    const auto last = anchor < focus ? focus : anchor;
    const auto count = last - first + 1;
    if (count > selectionLimit_ || count > SIZE_MAX / sizeof(*selection_))
        return BOXRIG_STATUS_LIMIT_EXCEEDED;
    if (count > selectionCount_) {
        auto *grown = static_cast<boxrig_text_snapshot_row_range *>(
            realloc(selection_, count * sizeof(*selection_)));
        if (!grown) return BOXRIG_STATUS_OUT_OF_MEMORY;
        selection_ = grown;
    }
    const auto screen = boxrig_terminal_active_text_screen(terminal_);
    const bool reverse = rectangle || anchor == focus ? left > right : anchor > focus;
    const auto from = reverse ? right : left;
    const auto through = reverse ? left : right;
    // Expand both edges outward independently on each row. In particular,
    // a rectangle can intersect different halves of wide characters.
    for (size_t i = 0; i < count; ++i) {
        const auto x0 = rectangle || i == 0 ? from : 0;
        const auto x1 = rectangle || i + 1 == count ? through : columns_ - 1;
        auto &part = selection_[i];
        part.row_sequence = i;
        boxrig_viewport_cell_resolution cell;
        auto status = boxrig_terminal_resolve_text_fragment_cell(terminal_, screen, first + i, x0, &cell);
        if (status == BOXRIG_STATUS_OK) {
            part.range.start = cell.range.start;
            status = boxrig_terminal_resolve_text_fragment_cell(terminal_, screen, first + i, x1, &cell);
        }
        if (status != BOXRIG_STATUS_OK) {
            clearSelection();
            return status;
        }
        part.range.end = cell.range.end;
    }
    selectionFirst_ = first;
    selectionCount_ = count;
    selectionBuffer_ = boxrig_terminal_active_buffer_revision(terminal_);
    anchorRow_ = anchor - first;
    anchorColumn_ = left;
    rectangle_ = rectangle;
    boxrig_terminal_invalidate(terminal_);
    return BOXRIG_STATUS_OK;
}

boxrig_status Boxrig::selectMatch(const boxrig_text_search_result &match)
{
    if (!terminal_ || match.screen != boxrig_terminal_active_text_screen(terminal_) ||
        match.range.start.screen != match.screen) return BOXRIG_STATUS_INVALID_ARGUMENT;
    if (match.text_revision != boxrig_terminal_text_revision(terminal_)) return BOXRIG_STATUS_STALE;
    boxrig_text_range range;
    auto status = boxrig_terminal_rebase_text_range(terminal_, &match.range, &range);
    if (status != BOXRIG_STATUS_OK) return status;

    // At a soft wrap the same logical boundary ends one row and starts
    // the next. Prefer the next row for the inclusive start only.
    const auto count = boxrig_terminal_text_fragment_count(terminal_, match.screen);
    size_t first = count, left = 0;
    for (size_t i = 0; i < count; ++i) {
        boxrig_text_fragment_view fragment;
        status = boxrig_terminal_get_text_fragment(terminal_, match.screen, i, &fragment);
        if (status != BOXRIG_STATUS_OK) return status;
        const auto offset = fragment.logical_column_offset;
        const auto contains = [&](const boxrig_text_position &position) {
            return position.line_id.epoch == fragment.line_id.epoch &&
                position.line_id.serial == fragment.line_id.serial &&
                position.column >= offset && position.column - offset <= columns_;
        };
        if (first == count && contains(range.start) &&
            (!fragment.soft_wrapped || range.start.column - offset < columns_)) {
            first = i;
            left = range.start.column - offset;
        }
        if (first == count || !contains(range.end)) continue;
        const auto end = range.end.column - offset;
        if (first == i && left >= end) return BOXRIG_STATUS_INVALID_ARGUMENT;
        // A leading or trailing LF alone has no selectable storage cell.
        // Bound the anchor to the grid, then preserve the exact boundaries.
        status = updateSelection(first, left < columns_ ? left : columns_ - 1, i, end ? end - 1 : 0, false);
        if (status != BOXRIG_STATUS_OK) return status;
        selection_[0].range.start = range.start;
        selection_[selectionCount_ - 1].range.end = range.end;
        return BOXRIG_STATUS_OK;
    }
    return BOXRIG_STATUS_INVALID_ARGUMENT;
}

boxrig_status Boxrig::copySelection(boxrig_text_snapshot **snapshot)
{
    if (!snapshot) return BOXRIG_STATUS_INVALID_ARGUMENT;
    *snapshot = nullptr;
    if (!selection_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    if (!refreshSelection()) return BOXRIG_STATUS_STALE;
    if (!copyLimit_) return BOXRIG_STATUS_LIMIT_EXCEEDED;
    const auto screen = boxrig_terminal_active_text_screen(terminal_);
    if (rectangle_) {
        const boxrig_text_snapshot_rows_options options{
            screen, selection_, selectionCount_, selectionCount_, copyLimit_};
        return boxrig_terminal_create_text_snapshot_rows(terminal_, &options, snapshot);
    }
    const boxrig_text_range range{selection_[0].range.start, selection_[selectionCount_ - 1].range.end};
    const boxrig_text_snapshot_options options{screen, &range, copyLimit_, selectionCount_};
    return boxrig_terminal_create_text_snapshot(terminal_, &options, snapshot);
}
#endif

boxrig_status Boxrig::dispatchHost(bool *progress)
{
    boxrig_host_item item;
    while (boxrig_terminal_host_item_peek(terminal_, &item)) {
        if (hostObserver_) hostObserver_(hostContext_, item);
        const auto id = item.request_id;
        auto status = boxrig_terminal_host_item_consume(terminal_);
        if (status != BOXRIG_STATUS_OK) return status;
        if (progress) *progress = true;
        if (id) {
            status = boxrig_terminal_complete_host_request(terminal_, id,
                BOXRIG_HOST_REQUEST_UNAVAILABLE, nullptr, 0);
            if (status != BOXRIG_STATUS_OK) return status;
        }
    }
    return BOXRIG_STATUS_OK;
}

boxrig_status Boxrig::sendPointer(int32_t x, int32_t y, boxrig_mouse_event event)
{
    if (!terminal_ || x < x_ || y < y_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    event.x = x - x_;
    event.y = y - y_;
    event.column = size_t(event.x) / width_;
    event.row = size_t(event.y) / height_;
    if (event.column >= columns_ || event.row >= rows_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    return sendMouse(event);
}

// Match the slow text, rapid text and cursor intervals of the desktop UI.
static constexpr uint64_t intervals[] = {500, 150};

boxrig_status Boxrig::advanceTime(uint64_t milliseconds, bool *redraw)
{
    if (redraw) *redraw = false;
    if (!terminal_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    const bool wasHeld = boxrig_terminal_synchronized_output(terminal_);
#if BOXRIG_LGFX_KITTY_GRAPHICS
    const auto before = images_ ? boxrig_terminal_image_revision(terminal_) : 0;
#endif
    const auto status = boxrig_terminal_update_monotonic_time(terminal_, milliseconds);
    if (status != BOXRIG_STATUS_OK) return status;
    if (!timed_) {
        timed_ = true;
        origin_ = milliseconds;
    }
    now_ = milliseconds;
    bool changed = false;
    for (unsigned i = 0; i < 2; ++i) {
        const bool hidden = ((now_ - origin_) / intervals[i]) & 1;
        if (hidden != off_[i] && (blinking_[i] || (i == 0 && cursorBlink_))) changed = true;
        off_[i] = hidden;
    }
    // Preserve the pixel cache. Only cells whose appearance changes are sent.
    if (changed) boxrig_terminal_invalidate(terminal_);
#if BOXRIG_LGFX_KITTY_GRAPHICS
    // Animation changes already carry damage for the affected placements.
    if (images_ && before != boxrig_terminal_image_revision(terminal_)) changed = true;
#endif
    if (redraw) *redraw = (wasHeld || changed) && !boxrig_terminal_synchronized_output(terminal_);
    return BOXRIG_STATUS_OK;
}

bool Boxrig::nextDeadline(uint64_t &milliseconds) const
{
    if (!terminal_) return false;
    bool found = boxrig_terminal_next_animation_deadline(terminal_, &milliseconds);
    if (!timed_ || boxrig_terminal_synchronized_output(terminal_)) return found;
    for (unsigned i = 0; i < 2; ++i) {
        if (!blinking_[i] && (i || !cursorBlink_)) continue;
        const auto remaining = intervals[i] - (now_ - origin_) % intervals[i];
        if (remaining > UINT64_MAX - now_) continue;
        const auto next = now_ + remaining;
        if (!found || next < milliseconds) milliseconds = next;
        found = true;
    }
    return found;
}
#endif

void Boxrig::invalidate()
{
    if (!terminal_) return;
#if BOXRIG_FEATURE_COMPACT_CELLS
    memset(cache_, 0, rows_ * columns_ * sizeof(*cache_));
#else
    repaint_ = true;
#if BOXRIG_LGFX_SCROLLBACK
    barEnd_ = SIZE_MAX;
#endif
#endif
    boxrig_terminal_invalidate(terminal_);
}

void Boxrig::send(size_t row, size_t start, size_t end, uint16_t *&pixels)
{
    const auto width = (end - start) * cellWidth;
#ifdef BOXRIG_WROVER_PROFILE
    const bool profile = sample_enabled;
    const auto begin = profile ? sample_time() : 0;
#endif
    for (size_t column = start; column < end; ++column) {
        const auto cell = cache_[row * columns_ + column];
#if BOXRIG_FEATURE_COMPACT_CELLS
        const auto fg = palette[(cell >> 8) & 15];
        const auto bg = palette[cell >> 12];
        const auto *glyph = glyphs[(cell & 255) - ' '];
        for (int y = 0; y < cellHeight; ++y) {
            auto *dst = pixels + y * width + (column - start) * cellWidth;
            for (int x = 0; x < cellWidth; ++x)
                dst[x] = (glyph[y] & (1u << x)) ? fg : bg;
        }
#else
        auto *dst = pixels + (column - start) * cellWidth;
        const auto fg = cell.foreground;
        const auto bg = cell.background;
        const uint32_t ink = fg * 0x10001u, paper = bg * 0x10001u;
        if (cell.mask == 0 || cell.mask == 0xffff) {
            // Each half of a block glyph is a solid rectangle.
            for (int half = 0; half < 2; ++half) {
                const auto pair = (cell.mask & (0x80000000u >> (16 * half))) ? ink : paper;
                for (int y = 0; y < 4; ++y) {
                    auto *line = dst + (4 * half + y) * width;
                    memcpy(line, &pair, sizeof(pair));
                    memcpy(line + 2, &pair, sizeof(pair));
                }
            }
        } else {
            // Two adjacent RGB565 pixels per lookup, preserving wire byte order.
            const uint16_t pairs[4][2] = {{bg, bg}, {bg, fg}, {fg, bg}, {fg, fg}};
            auto mask = cell.mask;
            for (int y = 0; y < cellHeight; ++y, mask <<= 4) {
                auto *line = dst + y * width;
                memcpy(line, pairs[mask >> 30], 4);
                memcpy(line + 2, pairs[(mask >> 28) & 3], 4);
            }
        }
        if (cell.underline) {
            const auto pattern = lines[cell.underline];
            for (int i = 0; i < 12; ++i) {
                if (pattern & (0x800 >> i)) dst[(5 + i / 4) * width + i % 4] = cell.lineColor;
            }
        }
        if (cell.caret == BOXRIG_CURSOR_BAR) {
            for (int y = 0; y < cellHeight; ++y) dst[y * width] = cursorColor_;
        } else if (cell.caret == BOXRIG_CURSOR_UNDERLINE) {
            for (int x = 0; x < cellWidth; ++x) dst[(cellHeight - 1) * width + x] = cursorColor_;
        }
#if BOXRIG_LGFX_SELECTION
        if (cell.selected) {
            for (int y = 0; y < cellHeight; ++y)
                for (int x = 0; x < cellWidth; ++x) dst[y * width + x] ^= 0xffff;
        }
#endif
#endif
    }

#ifdef BOXRIG_WROVER_PROFILE
    if (profile) sample.raster += sample_time() - begin;
#endif
    transfer(row, start, width, pixels);
}

void Boxrig::transfer(size_t row, size_t start, size_t width, uint16_t *&pixels)
{
    const auto left = x_ + start * width_;
    const auto top = y_ + row * height_;
#ifdef BOXRIG_WROVER_PROFILE
    const bool profile = sample_enabled;
    const auto rasterized = profile ? sample_time() : 0;
    auto ready = rasterized;
#endif
    if (dma_) {
        // Rasterize in the other half while the previous span is in flight.
        display_->waitDMA();
#ifdef BOXRIG_WROVER_PROFILE
        if (profile) ready = sample_time();
#endif
        display_->pushImageDMA(left, top, width, height_, pixels);
        pixels = pixels == pixels_ ? pixels_ + columns_ * width_ * height_ : pixels_;
    } else {
        display_->pushImage(left, top, width, height_, pixels);
    }
#ifdef BOXRIG_WROVER_PROFILE
    if (profile) {
        sample.push += sample_time() - ready;
        sample.wait += ready - rasterized;
        ++sample.spans;
        sample.sent += width / width_;
    }
#endif
}

#if !BOXRIG_FEATURE_COMPACT_CELLS
// A custom glyph is temporary. Rasterize the affected interval directly into
// the current row buffer and expand damage to cover both halves of a wide cell.
size_t Boxrig::drawGlyphs(const boxrig_dirty &dirty, const boxrig_cursor_view &cursor, uint16_t *&pixels)
{
    auto first = dirty.column;
    auto end = first + dirty.column_count;
    boxrig_render_cell cell;
    boxrig_terminal_get_render_cells(terminal_, dirty.row, first, 1, &cell);
    if (first && cell.continuation) --first;
    if (end < columns_) {
        boxrig_terminal_get_render_cells(terminal_, dirty.row, end, 1, &cell);
        if (cell.continuation) ++end;
    }
    const auto stride = (end - first) * width_;
#if BOXRIG_LGFX_SELECTION
    size_t selectedFirst, selectedEnd;
    selectionColumns(dirty.row, selectedFirst, selectedEnd);
#endif
    for (size_t col = first; col < end;) {
        boxrig_terminal_get_render_cells(terminal_, dirty.row, col, 1, &cell);
        const size_t span = cell.column_width == 2 && col + 1 < end ? 2 : 1;
        const auto width = span * width_;
        const auto attr = cell.attributes;
        auto ink = resolve(terminal_, cell.foreground, foreground_);
        auto paper = resolve(terminal_, cell.background, background_);
        if (attr & BOXRIG_CELL_FAINT) ink = faint(ink, paper);
        if (attr & BOXRIG_CELL_INVERSE) {
            const auto swap = ink;
            ink = paper;
            paper = swap;
        }
        const auto underline = resolve(terminal_, cell.underline_color, ink);
        const uint8_t blink = attr & BOXRIG_CELL_RAPID_BLINK ? 2 : (attr & BOXRIG_CELL_BLINK ? 1 : 0);
        for (size_t i = 0; i < span; ++i) {
            const auto slot = dirty.row * columns_ + col + i;
            const auto previous = glyphBlink_ ? glyphBlink_[slot] : cache_[slot].blink;
            if (previous) --blinking_[previous - 1];
            if (blink) ++blinking_[blink - 1];
            if (glyphBlink_) glyphBlink_[slot] = blink;
#if BOXRIG_LGFX_KITTY_GRAPHICS
            else {
                // The fast path no longer describes these LCD pixels.
                cache_[slot].blink = blink;
                cache_[slot].layered = true;
            }
#endif
        }
        const bool hidden = (attr & BOXRIG_CELL_CONCEALED) || (blink && off_[blink - 1]);
        if (glyphBits_) memset(glyphBits_, 0, width * height_);
        const bool supplied = !hidden && glyph_ && glyph_(glyphContext_, cell, glyphBits_, width, height_);
        const auto mask = supplied || hidden ? 0 : tinyGlyph(cell);
        for (size_t y = 0; y < height_; ++y) {
            auto *dst = pixels + y * stride + (col - first) * width_;
            for (size_t x = 0; x < width; ++x) {
                const auto bit = (y * 8 / height_) * 4 + x * 4 / width_;
                bool on = supplied ? glyphBits_[y * width + x] != 0 :
                    x < width_ && (mask & (0x80000000u >> bit));
                if (!hidden && (attr & BOXRIG_CELL_STRIKETHROUGH) && y == (height_ - 1) / 2) on = true;
                const auto bottom = height_ - y - 1;
                const bool line = !hidden && (attr & BOXRIG_CELL_UNDERLINE) && bottom < 3 &&
                    (lines[cell.underline_style] & (8u << (bottom * 4) >> (x % 4)));
                const bool caret = cursor.visible && cursor.row == dirty.row && cursor.column == col + x / width_;
                // A default underline belongs to the glyph. A colored one overlays
                // the block cursor, but stays below a bar or underline cursor.
                const bool coloredLine = line && cell.underline_color.kind != BOXRIG_COLOR_DEFAULT;
                auto color = coloredLine ? underline : on || line ? ink : paper;
#if BOXRIG_LGFX_KITTY_GRAPHICS
                if (images_ && images_->count) {
                    const bool filled = cell.background.kind != BOXRIG_COLOR_DEFAULT || (attr & BOXRIG_CELL_INVERSE);
                    color = images_->pixel(col * width_ + x, dirty.row * height_ + y, color, on || line, filled);
                }
#endif
                if (caret && cursor.shape == BOXRIG_CURSOR_BLOCK && !coloredLine)
                    color = on || line ? (paper == cursorColor_ ? ink : paper) : cursorColor_;
                if (caret && ((cursor.shape == BOXRIG_CURSOR_BAR && x % width_ == 0) ||
                              (cursor.shape == BOXRIG_CURSOR_UNDERLINE && bottom == 0)))
                    color = cursorColor_;
#if BOXRIG_LGFX_SELECTION
                if (col >= selectedFirst && col < selectedEnd) color ^= 0xffff;
#endif
                dst[x] = color;
            }
        }
        col += span;
    }
    transfer(dirty.row, first, stride, pixels);
    return end - first;
}
#endif

boxrig_status Boxrig::draw(size_t *updated)
{
    if (updated) *updated = 0;
    if (!terminal_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    size_t rows, columns;
    boxrig_terminal_size(terminal_, &rows, &columns);
    if (rows != rows_ || columns != columns_) return BOXRIG_STATUS_INVALID_ARGUMENT;

#if !BOXRIG_FEATURE_COMPACT_CELLS
    if (boxrig_terminal_synchronized_output(terminal_)) return BOXRIG_STATUS_OK;
#if BOXRIG_LGFX_SELECTION
    refreshSelection();
#endif
    const auto previousCursor = cursorColor_;
    const auto revision = boxrig_terminal_color_revision(terminal_);
    if (revision_ != revision) {
        // Color changes already damage every row in the core.
        boxrig_rgb rgb;
        boxrig_terminal_get_dynamic_color(terminal_, BOXRIG_DYNAMIC_COLOR_FOREGROUND, &rgb);
        foreground_ = wire(rgb.red, rgb.green, rgb.blue);
        boxrig_terminal_get_dynamic_color(terminal_, BOXRIG_DYNAMIC_COLOR_BACKGROUND, &rgb);
        background_ = wire(rgb.red, rgb.green, rgb.blue);
        boxrig_terminal_get_dynamic_color(terminal_, BOXRIG_DYNAMIC_COLOR_CURSOR, &rgb);
        cursorColor_ = wire(rgb.red, rgb.green, rgb.blue);
        revision_ = revision;
    }
#endif
    boxrig_cursor_view cursor;
#ifdef BOXRIG_WROVER_PROFILE
    const bool profile = sample_enabled;
    const auto begin = profile ? sample_time() : 0;
#endif
    boxrig_terminal_get_cursor(terminal_, &cursor);
#if !BOXRIG_FEATURE_COMPACT_CELLS
    cursorBlink_ = cursor.visible && cursor.blinking;
    if (cursorBlink_ && off_[0]) cursor.visible = false;
#endif
    boxrig_dirty dirty;
    auto *pixels = pixels_;
    size_t count = 0;
#ifdef BOXRIG_WROVER_PROFILE
    size_t changed = 0;
#endif
    const bool swap = display_->getSwapBytes();
#if BOXRIG_LGFX_KITTY_GRAPHICS
    if (images_) {
        const auto status = images_->prepare(terminal_, rows_, width_, height_);
        if (status != BOXRIG_STATUS_OK) return status;
    }
    while (images_ ? images_->take(rows_, dirty) : boxrig_terminal_take_dirty(terminal_, &dirty)) {
#else
    while (boxrig_terminal_take_dirty(terminal_, &dirty)) {
#endif
#ifdef BOXRIG_WROVER_PROFILE
        if (profile) {
            ++sample.rows;
            sample.cells += dirty.column_count;
        }
#endif
#if !BOXRIG_FEATURE_COMPACT_CELLS
        if (glyphBits_
#if BOXRIG_LGFX_KITTY_GRAPHICS
            || (images_ && images_->damage[dirty.row].image)
#endif
        ) {
            if (!count) {
                display_->setSwapBytes(false);
                display_->startWrite();
            }
            count += drawGlyphs(dirty, cursor, pixels);
            continue;
        }
#endif
        const auto end = dirty.column + dirty.column_count;
        auto start = dirty.column;
        auto spanEnd = start;
#if !BOXRIG_FEATURE_COMPACT_CELLS
        // Bound stack usage independently of the display's row length.
#if BOXRIG_LGFX_SELECTION
        size_t selectedFirst, selectedEnd;
        selectionColumns(dirty.row, selectedFirst, selectedEnd);
#endif
        constexpr size_t batch = 16;
        boxrig_render_cell cells[batch];
#endif
        for (auto column = start; column < end; ++column) {
#if BOXRIG_FEATURE_COMPACT_CELLS
            boxrig_cell_view cell;
            boxrig_terminal_get_cell(terminal_, dirty.row, column, &cell);
#else
            const auto offset = (column - dirty.column) % batch;
            if (!offset) {
                const auto count = end - column < batch ? end - column : batch;
                boxrig_terminal_get_render_cells(terminal_, dirty.row, column, count, cells);
            }
            const auto &cell = cells[offset];
#endif
            const bool block = cursor.visible && cursor.row == dirty.row && cursor.column == column;
            auto &last = cache_[dirty.row * columns_ + column];
#if BOXRIG_FEATURE_COMPACT_CELLS
            const auto fg = block ? cell.background.index : cell.foreground.index;
            const auto bg = block ? cell.foreground.index : cell.background.index;
            const uint16_t value = cell.text[0] | (fg << 8) | (bg << 12);
            const bool unchanged = last == value;
#else
            auto fg = resolve(terminal_, cell.foreground, foreground_);
            auto bg = resolve(terminal_, cell.background, background_);
            bool inverse = (cell.attributes & BOXRIG_CELL_INVERSE) != 0;
            const auto caret = uint8_t(block ? cursor.shape : BOXRIG_CURSOR_BLOCK);
            if (cell.attributes & BOXRIG_CELL_FAINT) fg = faint(fg, bg);
            uint32_t mask = tinyGlyph(cell);
            uint8_t underline = 0;
            uint16_t lineColor = 0;
            if ((cell.attributes & (BOXRIG_CELL_UNDERLINE | BOXRIG_CELL_CONCEALED)) == BOXRIG_CELL_UNDERLINE) {
                if (cell.underline_color.kind == BOXRIG_COLOR_DEFAULT)
                    mask |= lines[cell.underline_style];
                else {
                    underline = cell.underline_style;
                    lineColor = resolve(terminal_, cell.underline_color, fg);
                }
            }
            if (cell.attributes & BOXRIG_CELL_STRIKETHROUGH) mask |= 0x000f0000;
            const uint8_t blink = cell.attributes & BOXRIG_CELL_RAPID_BLINK ? 2 :
                (cell.attributes & BOXRIG_CELL_BLINK ? 1 : 0);
            if (blink != last.blink) {
                if (last.blink) --blinking_[last.blink - 1];
                if (blink) ++blinking_[blink - 1];
                last.blink = blink;
            }
            if ((cell.attributes & BOXRIG_CELL_CONCEALED) || (blink && off_[blink - 1])) {
                mask = 0;
                underline = 0;
                lineColor = 0;
            }
            if (block && cursor.shape == BOXRIG_CURSOR_BLOCK) {
                // Cut the glyph out of the cursor using the underlying paper.
                const auto paper = inverse ? fg : bg;
                fg = paper != cursorColor_ ? paper : (inverse ? bg : fg);
                bg = cursorColor_;
                inverse = false;
            }
#ifdef BOXRIG_WROVER_PROFILE
            if (profile) {
                sample.solid += mask == 0 || mask == UINT32_MAX || fg == bg;
                sample.half += mask == 0xffff0000 || mask == 0xffff;
            }
#endif
            // Store the top-left pixel as background. Complementary masks
            // with exchanged colors and all single-color fills then compare equal.
            const bool complement = (mask >> 31) != 0;
            const bool swapColors = inverse != complement;
            if (complement) mask = ~mask;
            if (fg == bg) mask = 0;
            const auto paper = swapColors ? fg : bg;
            const StoredCell value{mask, mask ? (swapColors ? bg : fg) : paper, paper, lineColor, underline, caret, blink
#if BOXRIG_LGFX_KITTY_GRAPHICS
                , false
#endif
#if BOXRIG_LGFX_SELECTION
                , column >= selectedFirst && column < selectedEnd
#endif
            };
            const bool unchanged =
#if BOXRIG_LGFX_KITTY_GRAPHICS
                !last.layered &&
#endif
#if BOXRIG_LGFX_SELECTION
                last.selected == value.selected &&
#endif
                !repaint_ && last.mask == value.mask &&
                last.foreground == value.foreground && last.background == value.background &&
                last.underline == underline && last.lineColor == lineColor &&
                last.caret == caret && (!caret || previousCursor == cursorColor_);
#endif
            if (!unchanged) {
                if (!count) {
                    display_->setSwapBytes(false);
                    display_->startWrite();
                }
                // A 4x8 cell costs 64 bytes. Never extend a span until
                // another changed cell actually follows the gap.
                if (start == spanEnd || column - spanEnd > mergeGap_) {
                    if (start < spanEnd) send(dirty.row, start, spanEnd, pixels);
                    start = column;
                } else {
                    count += column - spanEnd;
                }
                spanEnd = column + 1;
                last = value;
                ++count;
#ifdef BOXRIG_WROVER_PROFILE
                if (profile) ++changed;
#endif
            }
        }
        if (start < spanEnd) send(dirty.row, start, spanEnd, pixels);
    }
#if !BOXRIG_FEATURE_COMPACT_CELLS && BOXRIG_LGFX_SCROLLBACK
    if (drawScrollbar(pixels, count != 0)) {
#else
    if (count) {
#endif
#ifdef BOXRIG_WROVER_PROFILE
        const auto stamp = profile ? sample_time() : 0;
#endif
        if (dma_) display_->waitDMA();
#ifdef BOXRIG_WROVER_PROFILE
        if (profile) sample.wait += sample_time() - stamp;
#endif
        display_->endWrite();
        display_->setSwapBytes(swap);
    }
#if !BOXRIG_FEATURE_COMPACT_CELLS
    repaint_ = false;
#endif
    if (updated) *updated = count;
#ifdef BOXRIG_WROVER_PROFILE
    if (profile) {
        ++sample.draws;
        sample.changed += changed;
        sample.draw += sample_time() - begin;
    }
    sample_present();
#endif
    return BOXRIG_STATUS_OK;
}
