/* boxrig - Under MIT. */
#include "Boxrig.h"
#include "font8x13.h"
#include <stdlib.h>
#include <string.h>
#if defined(ESP32)
#include <esp_heap_caps.h>
#endif

#if !BOXRIG_FEATURE_COMPACT_CELLS || !BOXRIG_FEATURE_LOG_CURSOR
#error "The LovyanGFX UI requires the compact boxrig log terminal with cursor controls."
#endif

// Prepare wire-order RGB565 once. LovyanGFX can transfer the row without a copy.
static constexpr uint16_t wire(uint8_t r, uint8_t g, uint8_t b)
{
    return static_cast<uint16_t>(((g & 0x1c) << 11) | ((b >> 3) << 8) | (r & 0xf8) | (g >> 5));
}

static constexpr uint16_t palette[] = {
    wire(  0,   0,   0), wire(205,  49,  49), wire( 13, 188, 121), wire(229, 229,  16),
    wire( 36, 114, 200), wire(188,  63, 188), wire( 17, 168, 205), wire(229, 229, 229),
    wire(102, 102, 102), wire(241,  76,  76), wire( 35, 209, 139), wire(245, 245,  67),
    wire( 59, 142, 234), wire(214, 112, 214), wire( 41, 184, 219), wire(255, 255, 255)
};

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
    if (cols > SIZE_MAX / rowBytes || lines > SIZE_MAX / sizeof(uint16_t) / cols)
        return BOXRIG_STATUS_LIMIT_EXCEEDED;

    auto settings = boxrig_terminal_config_default();
    settings.columns = cols;
    settings.rows = lines;
    const auto status = boxrig_terminal_create(&settings, &terminal_);
    if (status != BOXRIG_STATUS_OK) return status;

    // Zero cannot be an ASCII cell, including a blank or an inverted cursor.
    cache_ = static_cast<uint16_t *>(calloc(lines * cols, sizeof(uint16_t)));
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
    cache_ = pixels_ = nullptr;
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
    memset(cache_, 0, rows_ * columns_ * sizeof(*cache_));
    boxrig_terminal_invalidate(terminal_);
}

void Boxrig::send(size_t row, size_t start, size_t end, uint16_t *&pixels)
{
    const auto width = (end - start) * cellWidth;
    for (size_t column = start; column < end; ++column) {
        const auto cell = cache_[row * columns_ + column];
        const auto fg = palette[(cell >> 8) & 15];
        const auto bg = palette[cell >> 12];
        const auto *glyph = glyphs[(cell & 255) - ' '];
        for (int y = 0; y < cellHeight; ++y) {
            auto *dst = pixels + y * width + (column - start) * cellWidth;
            for (int x = 0; x < cellWidth; ++x)
                dst[x] = (glyph[y] & (1u << x)) ? fg : bg;
        }
    }

    const auto left = x_ + start * cellWidth;
    const auto top = y_ + row * cellHeight;
    if (dma_) {
        // Rasterize in the other half while the previous span is in flight.
        display_->waitDMA();
        display_->pushImageDMA(left, top, width, cellHeight, pixels);
        pixels = pixels == pixels_ ? pixels_ + columns_ * cellWidth * cellHeight : pixels_;
    } else {
        display_->pushImage(left, top, width, cellHeight, pixels);
    }
}

boxrig_status Boxrig::draw(size_t *updated)
{
    if (updated) *updated = 0;
    if (!terminal_) return BOXRIG_STATUS_INVALID_ARGUMENT;
    size_t rows, columns;
    boxrig_terminal_size(terminal_, &rows, &columns);
    if (rows != rows_ || columns != columns_) return BOXRIG_STATUS_INVALID_ARGUMENT;

    boxrig_cursor_view cursor;
    boxrig_terminal_get_cursor(terminal_, &cursor);
    boxrig_dirty dirty;
    auto *pixels = pixels_;
    size_t count = 0;
    const bool swap = display_->getSwapBytes();
    while (boxrig_terminal_take_dirty(terminal_, &dirty)) {
        const auto end = dirty.column + dirty.column_count;
        auto start = dirty.column;
        for (auto column = start; column < end; ++column) {
            boxrig_cell_view cell;
            boxrig_terminal_get_cell(terminal_, dirty.row, column, &cell);
            const bool block = cursor.visible && cursor.row == dirty.row && cursor.column == column;
            const auto fg = block ? cell.background.index : cell.foreground.index;
            const auto bg = block ? cell.foreground.index : cell.background.index;
            const uint16_t value = cell.text[0] | (fg << 8) | (bg << 12);
            auto &last = cache_[dirty.row * columns_ + column];
            if (last == value) {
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
        if (dma_) display_->waitDMA();
        display_->endWrite();
        display_->setSwapBytes(swap);
    }
    if (updated) *updated = count;
    return BOXRIG_STATUS_OK;
}
