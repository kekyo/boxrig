/* boxrig - Under MIT. Compact terminal UI for Arduino and LovyanGFX. */
#ifndef BOXRIG_LOVYANGFX_H
#define BOXRIG_LOVYANGFX_H

#include <Arduino.h>
#include <LovyanGFX.hpp>
#include <boxrig/terminal.h>

/** Location, grid and buffer policy for one terminal on an initialized display. */
struct BoxrigConfig {
    int32_t x = 0;       /**< Left edge in pixels after the application's rotation. */
    int32_t y = 0;       /**< Top edge in pixels after rotation. */
    size_t columns = 0;  /**< Number of cells, or zero to fit all remaining full columns. */
    size_t rows = 0;     /**< Number of cells, or zero to fit all remaining full rows. */
    bool dma = true;     /**< Use two row buffers and request DMA. False uses one synchronous buffer. */
};

/**
 * A single 16-color ASCII terminal with an Arduino Print input.
 * @remarks Configure and initialize LovyanGFX before begin(). Serialize access to
 * the terminal and display. Writes update the model immediately, draw() presents
 * the current screen. Unsupported Unicode scalars occupy one '?' cell.
 */
class Boxrig final : public Print {
public:
    /** Construct a detached terminal without allocating memory. */
    Boxrig() = default;
    /** Release all terminal storage. The display belongs to the application. */
    ~Boxrig();
    /** A terminal owns unique storage and cannot be copied. */
    Boxrig(const Boxrig &) = delete;
    /** A terminal owns unique storage and cannot be assigned. */
    Boxrig &operator=(const Boxrig &) = delete;

    static constexpr int cellWidth = 8;   /**< Width of one fixed-size character in pixels. */
    static constexpr int cellHeight = 13; /**< Height of one fixed-size character in pixels. */

    /**
     * Create the compact core and reserve storage for the first redraw.
     * @param display Initialized LovyanGFX destination, borrowed until end().
     * @param config Optional viewport and transfer policy.
     * @return OK, BUSY if already attached, INVALID_ARGUMENT for an empty or
     * out-of-bounds grid, LIMIT_EXCEEDED for overflow, or OUT_OF_MEMORY.
     * @remarks Leave rotation and clipping unchanged while attached. Pixels
     * outside the complete cells are never written. A failed first begin()
     * leaves the object detached and can be retried with a smaller grid.
     */
    boxrig_status begin(lgfx::LGFXBase &display, const BoxrigConfig &config = BoxrigConfig());
    /** Release the grid and row buffers without clearing or deinitializing the display. */
    void end();

    using Print::write;
    /**
     * Feed one byte, preserving partial UTF-8 and escape sequences across calls.
     * @param byte Next input byte.
     * @return Number of bytes consumed, zero when detached.
     */
    size_t write(uint8_t byte) override;
    /**
     * Feed terminal data without issuing display transfers.
     * @param data Borrowed input, not necessarily NUL-terminated.
     * @param length Number of available bytes.
     * @return Number of bytes consumed, zero for invalid input or when detached.
     */
    size_t write(const uint8_t *data, size_t length) override;

    /**
     * Present pending changes and finish all transfers before returning.
     * @param updated Optional output for the number of cells sent.
     * @return OK on success, INVALID_ARGUMENT if detached or the grid changed.
     */
    boxrig_status draw(size_t *updated = nullptr);
    /** Force a complete repaint on the next draw(), e.g. after external display writes. */
    void invalidate();
    /** @return Width in cells, or zero when detached. */
    size_t columns() const { return columns_; }
    /** @return Height in cells, or zero when detached. */
    size_t rows() const { return rows_; }
    /**
     * @return Borrowed compact core, or null before begin() and after end().
     * @remarks Do not destroy, resize or consume damage on this handle. Use
     * invalidate() to discard the UI's cache after modifying the display.
     */
    boxrig_terminal *terminal() const { return terminal_; }

private:
    void send(size_t row, size_t start, size_t end, uint16_t *&pixels);

    lgfx::LGFXBase *display_ = nullptr;
    boxrig_terminal *terminal_ = nullptr;
    uint16_t *cache_ = nullptr;
    uint16_t *pixels_ = nullptr;
    size_t columns_ = 0, rows_ = 0;
    int32_t x_ = 0, y_ = 0;
    bool dma_ = false;
};
#endif
