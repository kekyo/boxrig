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
#if defined(ESP32)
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

#if BOXRIG_FEATURE_COMPACT_CELLS
static constexpr uint16_t palette[] = {
    wire(  0,   0,   0), wire(205,  49,  49), wire( 13, 188, 121), wire(229, 229,  16),
    wire( 36, 114, 200), wire(188,  63, 188), wire( 17, 168, 205), wire(229, 229, 229),
    wire(102, 102, 102), wire(241,  76,  76), wire( 35, 209, 139), wire(245, 245,  67),
    wire( 59, 142, 234), wire(214, 112, 214), wire( 41, 184, 219), wire(255, 255, 255)
};

#else
static uint16_t resolve(boxrig_terminal *terminal, const boxrig_color &color, boxrig_dynamic_color role)
{
    if (color.kind == BOXRIG_COLOR_RGB) return wire(color.red, color.green, color.blue);
    boxrig_rgb rgb;
    if (color.kind == BOXRIG_COLOR_INDEXED)
        boxrig_terminal_get_palette_color(terminal, color.index, &rgb);
    else
        boxrig_terminal_get_dynamic_color(terminal, role, &rgb);
    return wire(rgb.red, rgb.green, rgb.blue);
}
#endif

Boxrig::~Boxrig() { end(); }

boxrig_status Boxrig::begin(lgfx::LGFXBase &display, const BoxrigConfig &config)
{
    if (terminal_) return BOXRIG_STATUS_BUSY;
    if (config.x < 0 || config.y < 0 || config.x >= display.width() || config.y >= display.height())
        return BOXRIG_STATUS_INVALID_ARGUMENT;
    const size_t maxColumns = (display.width() - config.x) / cellWidth;
    const size_t maxRows = (display.height() - config.y) / cellHeight;
    const auto cols = config.columns ? config.columns : maxColumns;
    const auto lines = config.rows ? config.rows : maxRows;
    if (!cols || cols > maxColumns || !lines || lines > maxRows)
        return BOXRIG_STATUS_INVALID_ARGUMENT;

    const size_t rowBytes = cellWidth * cellHeight * sizeof(uint16_t) * (config.dma ? 2 : 1);
    if (cols > SIZE_MAX / rowBytes || lines > SIZE_MAX / sizeof(StoredCell) / cols)
        return BOXRIG_STATUS_LIMIT_EXCEEDED;

    auto settings = boxrig_terminal_config_default();
    settings.columns = cols;
    settings.rows = lines;
#if !BOXRIG_FEATURE_COMPACT_CELLS
    // Keep both screens and terminal replies, without desktop-sized queues.
    settings.scrollback_capacity = 0;
    settings.control_string_capacity = 4096;
    settings.output_capacity = 16384;
    settings.hyperlink_capacity = 4096;
    settings.host_item_capacity = 16;
    settings.host_payload_capacity = 4096;
    settings.notification_capacity = settings.notification_pending_capacity = 0;
    settings.clipboard_capacity = 0;
    // A desktop build of this cell renderer must not advertise image support.
    settings.graphics_storage_capacity = settings.graphics_decode_capacity = 0;
    settings.graphics_image_capacity = settings.graphics_placement_capacity = 0;
    settings.graphics_transport_name_capacity = 0;
    settings.graphics_animation_storage_capacity = settings.graphics_frame_capacity = 0;
#endif
    const auto status = boxrig_terminal_create(&settings, &terminal_);
    if (status != BOXRIG_STATUS_OK) return status;

#if !BOXRIG_FEATURE_COMPACT_CELLS
    const auto geometry = boxrig_terminal_set_cell_pixel_geometry(terminal_, cellWidth, cellHeight);
    if (geometry != BOXRIG_STATUS_OK) {
        end();
        return geometry;
    }
    repaint_ = true;
    revision_ = boxrig_terminal_color_revision(terminal_);
#endif
    // Zero cannot be an ASCII cell, including a blank or an inverted cursor.
    cache_ = static_cast<StoredCell *>(calloc(lines * cols, sizeof(StoredCell)));
#if defined(ESP32)
    if (config.dma)
        pixels_ = static_cast<uint16_t *>(heap_caps_malloc(cols * rowBytes, MALLOC_CAP_DMA | MALLOC_CAP_INTERNAL));
    else
#endif
        pixels_ = static_cast<uint16_t *>(malloc(cols * rowBytes));
    if (!cache_ || !pixels_) {
        end();
        return BOXRIG_STATUS_OUT_OF_MEMORY;
    }

    display_ = &display;
    columns_ = cols;
    rows_ = lines;
    x_ = config.x;
    y_ = config.y;
    dma_ = config.dma;
    return BOXRIG_STATUS_OK;
}

void Boxrig::end()
{
    boxrig_terminal_destroy(terminal_);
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

void Boxrig::invalidate()
{
    if (!terminal_) return;
#if BOXRIG_FEATURE_COMPACT_CELLS
    memset(cache_, 0, rows_ * columns_ * sizeof(*cache_));
#else
    repaint_ = true;
#endif
    boxrig_terminal_invalidate(terminal_);
}

void Boxrig::send(size_t row, size_t start, size_t end, uint16_t *&pixels)
{
    const auto width = (end - start) * cellWidth;
#ifdef BOXRIG_WROVER_PROFILE
    ++sample.spans;
    sample.sent += end - start;
    const auto begin = sample_time();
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
        if ((cell.mask == 0 || cell.mask == UINT32_MAX ||
             cell.mask == 0xffff0000 || cell.mask == 0xffff) || fg == bg) {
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
#endif
    }

    const auto left = x_ + start * cellWidth;
    const auto top = y_ + row * cellHeight;
#ifdef BOXRIG_WROVER_PROFILE
    auto stamp = sample_time();
    sample.raster += stamp - begin;
#endif
    if (dma_) {
        // Rasterize in the other half while the previous span is in flight.
        display_->waitDMA();
#ifdef BOXRIG_WROVER_PROFILE
        const auto ready = sample_time();
        sample.wait += ready - stamp;
        stamp = ready;
#endif
        display_->pushImageDMA(left, top, width, cellHeight, pixels);
        pixels = pixels == pixels_ ? pixels_ + columns_ * cellWidth * cellHeight : pixels_;
    } else {
        display_->pushImage(left, top, width, cellHeight, pixels);
    }
#ifdef BOXRIG_WROVER_PROFILE
    sample.push += sample_time() - stamp;
#endif
}

boxrig_status Boxrig::draw(size_t *updated)
{
    if (updated) *updated = 0;
    if (!terminal_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    size_t rows, columns;
    boxrig_terminal_size(terminal_, &rows, &columns);
    if (rows != rows_ || columns != columns_) return BOXRIG_STATUS_INVALID_ARGUMENT;

#if !BOXRIG_FEATURE_COMPACT_CELLS
    if (boxrig_terminal_synchronized_output(terminal_)) return BOXRIG_STATUS_OK;
    const auto revision = boxrig_terminal_color_revision(terminal_);
    if (revision_ != revision) {
        revision_ = revision;
        boxrig_terminal_invalidate(terminal_);
    }
#endif
    boxrig_cursor_view cursor;
#ifdef BOXRIG_WROVER_PROFILE
    const auto begin = sample_time();
#endif
    boxrig_terminal_get_cursor(terminal_, &cursor);
    boxrig_dirty dirty;
    auto *pixels = pixels_;
    size_t count = 0;
    const bool swap = display_->getSwapBytes();
    while (boxrig_terminal_take_dirty(terminal_, &dirty)) {
#ifdef BOXRIG_WROVER_PROFILE
        ++sample.rows;
        sample.cells += dirty.column_count;
#endif
        const auto end = dirty.column + dirty.column_count;
        auto start = dirty.column;
        for (auto column = start; column < end; ++column) {
            boxrig_cell_view cell;
            boxrig_terminal_get_cell(terminal_, dirty.row, column, &cell);
            const bool block = cursor.visible && cursor.row == dirty.row && cursor.column == column;
            auto &last = cache_[dirty.row * columns_ + column];
#if BOXRIG_FEATURE_COMPACT_CELLS
            const auto fg = block ? cell.background.index : cell.foreground.index;
            const auto bg = block ? cell.foreground.index : cell.background.index;
            const uint16_t value = cell.text[0] | (fg << 8) | (bg << 12);
            const bool unchanged = last == value;
#else
            const auto fg = resolve(terminal_, cell.foreground, BOXRIG_DYNAMIC_COLOR_FOREGROUND);
            const auto bg = resolve(terminal_, cell.background, BOXRIG_DYNAMIC_COLOR_BACKGROUND);
            const bool inverse = block != ((cell.attributes & BOXRIG_CELL_INVERSE) != 0);
            uint32_t mask = tinyGlyph(cell);
            if (cell.attributes & BOXRIG_CELL_UNDERLINE) mask |= 0xf;
            if (cell.attributes & BOXRIG_CELL_STRIKETHROUGH) mask |= 0x000f0000;
            if (cell.attributes & BOXRIG_CELL_CONCEALED) mask = 0;
#ifdef BOXRIG_WROVER_PROFILE
            sample.solid += mask == 0 || mask == UINT32_MAX || fg == bg;
            sample.half += mask == 0xffff0000 || mask == 0xffff;
#endif
            const StoredCell value{mask, inverse ? bg : fg, inverse ? fg : bg};
            const bool unchanged = !repaint_ && last.mask == value.mask &&
                last.foreground == value.foreground && last.background == value.background;
#endif
            if (unchanged) {
                if (start < column) send(dirty.row, start, column, pixels);
                start = column + 1;
            } else {
                if (!count) {
                    display_->setSwapBytes(false);
                    display_->startWrite();
                }
                last = value;
                ++count;
            }
        }
        if (start < end) send(dirty.row, start, end, pixels);
    }
    if (count) {
#ifdef BOXRIG_WROVER_PROFILE
        const auto stamp = sample_time();
#endif
        if (dma_) display_->waitDMA();
#ifdef BOXRIG_WROVER_PROFILE
        sample.wait += sample_time() - stamp;
#endif
        display_->endWrite();
        display_->setSwapBytes(swap);
    }
#if !BOXRIG_FEATURE_COMPACT_CELLS
    repaint_ = false;
#endif
    if (updated) *updated = count;
#ifdef BOXRIG_WROVER_PROFILE
    ++sample.draws;
    sample.changed += count;
    sample.draw += sample_time() - begin;
    sample_present();
#endif
    return BOXRIG_STATUS_OK;
}
