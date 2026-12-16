/* boxrig - Under MIT. Terminal UI for LovyanGFX. */
#ifndef BOXRIG_LOVYANGFX_H
#define BOXRIG_LOVYANGFX_H

#if defined(ARDUINO)
#include <Arduino.h>
#endif
#include <LovyanGFX.hpp>
#include <boxrig/terminal.h>

#if !BOXRIG_FEATURE_COMPACT_CELLS
#include "boxrig_options.h"
#endif
#if BOXRIG_LGFX_KITTY_GRAPHICS && !BOXRIG_FEATURE_KITTY_GRAPHICS
#error "Kitty graphics requires a VT core built with BOXRIG_FEATURE_KITTY_GRAPHICS=1."
#endif

#if !BOXRIG_FEATURE_COMPACT_CELLS
// The options change class and configuration layouts. Give each optional
// build distinct symbols so sketch-only defines fail at link time.
inline namespace boxrig_lgfx_vt {
#if BOXRIG_LGFX_KITTY_GRAPHICS
inline namespace boxrig_lgfx_graphics {
#endif
#if BOXRIG_LGFX_SCROLLBACK && BOXRIG_LGFX_SELECTION
inline namespace boxrig_lgfx_scrollback_selection {
#elif BOXRIG_LGFX_SCROLLBACK
inline namespace boxrig_lgfx_scrollback {
#elif BOXRIG_LGFX_SELECTION
inline namespace boxrig_lgfx_selection {
#endif

/**
 * Supply a monochrome glyph for one complete VT cluster.
 * @param context Borrowed application state, kept alive until end().
 * @param cell UTF-8 cluster, attributes and column width. Valid only during this call.
 * @param bits UI-owned zeroed row-major bytes, one per pixel. Set ink pixels to one.
 * @param width Full glyph width in pixels, including both columns for a wide glyph.
 * @param height Glyph height in pixels.
 * @return True to use the supplied glyph, false for the built-in fallback.
 * @remarks Do not retain the cell or buffer, or modify the terminal during the call.
 */
using BoxrigGlyph = bool (*)(void *context, const boxrig_render_cell &cell,
    uint8_t *bits, size_t width, size_t height);

/**
 * Observe events and requests during drainOutput().
 * @param context Borrowed application state, kept alive until end().
 * @param item View valid only until this callback returns.
 * @remarks Copy needed data. Do not modify the terminal or complete requests.
 * The UI resolves every nonzero request_id as unavailable after observation.
 */
using BoxrigHostObserver = void (*)(void *context, const boxrig_host_item &item);

/** VT capacities. Queue, control string and hyperlink limits must be positive.
 * Capacities bound usage without preallocating all storage. To enable direct
 * images set all four image and placement limits. Leave all six zero to disable. */
struct BoxrigLimits {
    size_t scrollbackRows = 0;      /**< Physical primary rows to keep above the screen. */
#if BOXRIG_LGFX_SELECTION
    size_t selectionRows = 0; /**< Maximum selected physical rows, zero uses the viewport height. */
    size_t copyBytes = 4096; /**< Maximum copied UTF-8 bytes including line breaks, zero disables copy. */
#endif
#if BOXRIG_LGFX_KITTY_GRAPHICS
    size_t graphicsStorageBytes = 0; /**< Combined committed RGBA pixel bytes. */
    size_t graphicsDecodeBytes = 0; /**< Working bytes per image upload, including decoding. */
    size_t graphicsImages = 0; /**< Maximum number of registered images. */
    size_t graphicsPlacements = 0; /**< Maximum placements, excluding placeholder instances. */
    size_t graphicsAnimationBytes = 0; /**< Extra animation storage, positive iff graphicsFrames is positive. */
    size_t graphicsFrames = 0; /**< Maximum extra animation frames, zero disables animation. */
    /** Maximum control string length. Images need G, 1024 header bytes, ';' and 4096 payload bytes. */
    size_t controlStringBytes = 5122;
#else
    size_t controlStringBytes = 4096; /**< Maximum bytes in one control string. */
#endif
    size_t outputBytes = 16384;     /**< Joint budget for input events and terminal replies. */
    size_t hyperlinkBytes = 4096;   /**< Combined URI and identifier bytes for OSC 8. */
    size_t hostItems = 16;          /**< Maximum pending host events and requests. */
    size_t hostPayloadBytes = 4096; /**< Total bytes retained by queued host items. */
    size_t clipboardBytes = 0;      /**< Decoded bytes per OSC 52 operation, zero disables it. */
    size_t notificationBytes = 0;   /**< Decoded bytes per OSC 99 notification, zero disables it. */
    size_t pendingNotifications = 0; /**< Incomplete transactions. Zero iff notificationBytes is zero. */
};
#endif

/** Location, grid and buffer policy for one terminal on an initialized display. */
struct BoxrigConfig {
    int32_t x = 0;       /**< Left edge in pixels after the application's rotation. */
    int32_t y = 0;       /**< Top edge in pixels after rotation. */
    size_t columns = 0;  /**< Number of cells, or zero to fit all remaining full columns. */
    size_t rows = 0;     /**< Number of cells, or zero to fit all remaining full rows. */
    bool dma = true;     /**< Use two row buffers and request DMA. False uses one synchronous buffer. */
    /** Maximum unchanged cells to send between two changes on the same row.
     * Zero sends only changed cells. Larger values trade pixels for fewer transfers. */
    uint8_t mergeGap = BOXRIG_FEATURE_COMPACT_CELLS ? 0 : 1;
#if !BOXRIG_FEATURE_COMPACT_CELLS
    uint16_t cellWidth = 4;  /**< Positive width of one VT column in pixels. */
    uint16_t cellHeight = 8; /**< Positive height of one VT row in pixels. */
#if BOXRIG_LGFX_SCROLLBACK
    /** Gutter in pixels immediately after the text grid, from zero (off) to one cell. */
    uint16_t scrollbarWidth = 0;
#endif
    BoxrigGlyph glyph = nullptr; /**< Optional provider. Unmapped glyphs use the scaled built-in font. */
    void *glyphContext = nullptr; /**< Borrowed state passed to glyph. */
    BoxrigLimits limits; /**< History, control string and queue capacities. */
    BoxrigHostObserver hostObserver = nullptr; /**< Optional observer for queued host items. */
    void *hostContext = nullptr; /**< Borrowed state passed to hostObserver. */
#endif
};

/**
 * A terminal on a borrowed LovyanGFX display. The compact core uses the 8x13
 * ASCII font and 16 colors. The Unicode core uses the 4x8 VT renderer.
 * @remarks Configure and initialize LovyanGFX before begin(). Serialize access to
 * the terminal and display. Writes update the model immediately, draw() presents
 * the current screen. Unsupported glyphs use '?' with core-defined widths.
 */
class Boxrig final
#if defined(ARDUINO)
    : public Print
#endif
{
public:
    /** Construct a detached terminal without allocating memory. */
    Boxrig() = default;
    /** Release all terminal storage. The display belongs to the application. */
    ~Boxrig();
    /** A terminal owns unique storage and cannot be copied. */
    Boxrig(const Boxrig &) = delete;
    /** A terminal owns unique storage and cannot be assigned. */
    Boxrig &operator=(const Boxrig &) = delete;

#if BOXRIG_FEATURE_COMPACT_CELLS
    static constexpr int cellWidth = 8;   /**< Width of one fixed-size character in pixels. */
    static constexpr int cellHeight = 13; /**< Height of one fixed-size character in pixels. */
#else
    static constexpr int cellWidth = 4;   /**< Width of a VT cell in pixels. */
    static constexpr int cellHeight = 8;  /**< Height of a VT cell in pixels. */
#endif

    /**
     * Create the core and reserve storage for the first redraw.
     * @param display Initialized LovyanGFX destination, borrowed until end().
     * @param config Optional viewport and transfer policy.
     * @return OK, BUSY if already attached, INVALID_ARGUMENT for an empty or
     * out-of-bounds grid, LIMIT_EXCEEDED for overflow, or OUT_OF_MEMORY.
     * @remarks Leave rotation and clipping unchanged while attached. Pixels
     * outside the grid and any reserved scrollbar are untouched. A failed first begin()
     * leaves the object detached and can be retried with a smaller grid.
     */
    boxrig_status begin(lgfx::LGFXBase &display, const BoxrigConfig &config = BoxrigConfig());
    /** Release the grid and row buffers without clearing or deinitializing the display. */
    void end();

#if defined(ARDUINO)
    using Print::write;
#endif
    /**
     * Feed one byte, preserving partial UTF-8 and escape sequences across calls.
     * @param byte Next input byte.
     * @return Number of bytes consumed, zero when detached.
     */
    size_t write(uint8_t byte);
    /**
     * Feed terminal data without issuing display transfers.
     * @param data Borrowed input, not necessarily NUL-terminated.
     * @param length Number of available bytes.
     * @return Number of bytes consumed, zero for invalid input or when detached.
     */
    size_t write(const uint8_t *data, size_t length);

    /**
     * Present pending changes and finish all transfers before returning.
     * @remarks The VT renderer defers synchronized updates. Advance the core's
     * monotonic clock to recover from an unterminated batch.
     * @param updated Optional output for the number of cells sent.
     * @return OK on success, INVALID_ARGUMENT if detached or the grid changed.
     */
    boxrig_status draw(size_t *updated = nullptr);
#if !BOXRIG_FEATURE_COMPACT_CELLS
#if BOXRIG_LGFX_SCROLLBACK
    /** @return Retained primary rows, including those hidden on the alternate screen. */
    size_t historyRows() const { return boxrig_terminal_scrollback_rows(terminal_); }
    /** @return Rows above live output, zero on the alternate screen or while detached. */
    size_t scrollOffset() const { return boxrig_terminal_viewport_offset(terminal_); }
    /**
     * Position the local viewport without moving the application's cursor.
     * @param offset Rows above live output, zero to return to live output.
     * @return OK or INVALID_ARGUMENT if detached, on the alternate screen or out of range.
     * @remarks Call draw() to display the new viewport.
     */
    boxrig_status scrollTo(size_t offset) {
        return boxrig_terminal_set_viewport_offset(terminal_, offset);
    }
    /**
     * Move the local viewport, stopping at either end of the primary document.
     * @param delta Positive toward older text, negative toward live output.
     * @return OK or INVALID_ARGUMENT if detached or on the alternate screen.
     */
    boxrig_status scrollBy(int32_t delta);
#endif
#if BOXRIG_LGFX_SELECTION
    /**
     * Select one visible cell and remember the anchor for extendSelection().
     * @param row Zero-based viewport row.
     * @param column Zero-based storage column, including either half of a wide cell.
     * @param rectangular Select independent column intervals on each physical row.
     * @return OK, INVALID_ARGUMENT for an unavailable cell, or OUT_OF_MEMORY.
     * @remarks Both endpoints are inclusive. Call draw() to update the display.
     */
    boxrig_status beginSelection(size_t row, size_t column, bool rectangular = false);
    /**
     * Move the end of the selection, including across local viewport changes.
     * @param row Zero-based row in the current viewport.
     * @param column Zero-based column in the current viewport.
     * @return OK, INVALID_ARGUMENT, STALE, LIMIT_EXCEEDED or OUT_OF_MEMORY.
     * @remarks A rejected extension leaves a still-valid selection intact.
     */
    boxrig_status extendSelection(size_t row, size_t column);
    /**
     * Highlight a literal core search result as the current linear selection.
     * @param match Current result from this terminal, in the active document.
     * @return OK, STALE, INVALID_ARGUMENT, LIMIT_EXCEEDED or OUT_OF_MEMORY.
     * @remarks The viewport stays in place. Newline bytes can be copied even
     * when no glyph belongs to that part of the selection.
     */
    boxrig_status selectMatch(const boxrig_text_search_result &match);
    /** @return True while the selection still refers to retained, unchanged text. */
    bool hasSelection();
    /** Release the selection and request removal of its highlight on the next draw(). */
    void clearSelection();
    /**
     * Copy the selection locally without writing into the terminal's I/O stream.
     * @param snapshot Receives an owned UTF-8 snapshot, null on failure. Release it
     * with boxrig_text_snapshot_destroy() even after end() or a change of selection.
     * @return OK, INVALID_ARGUMENT for no selection or null output, STALE for changed
     * text, LIMIT_EXCEEDED for a disabled or oversized copy, or OUT_OF_MEMORY.
     * @remarks Linear copy joins soft wraps. Rectangles preserve spaces and use
     * one LF between physical rows. Never truncates a selection.
     */
    boxrig_status copySelection(boxrig_text_snapshot **snapshot);
#endif
    /**
     * Advance the VT and blink clocks without transferring pixels.
     * @param milliseconds Absolute nondecreasing time since an application-defined epoch.
     * @param redraw Optional flag to request draw() when a timer changes the visible screen.
     * @return Core clock status, or INVALID_ARGUMENT before begin().
     */
    boxrig_status advanceTime(uint64_t milliseconds, bool *redraw = nullptr);
    /**
     * Return the earliest VT timeout or blink transition.
     * @param milliseconds Receives the absolute time in the advanceTime() clock domain.
     * @return True if a deadline exists. Call advanceTime() even during idle periods.
     */
    bool nextDeadline(uint64_t &milliseconds) const;

    /**
     * Queue a key using the current legacy or Kitty keyboard mode.
     * @param event Logical key transition with optional UTF-8 text.
     * @return Encoder status. Retry the same event on WOULD_BLOCK.
     */
    boxrig_status sendKey(const boxrig_key_event &event) {
        return boxrig_terminal_send_key(terminal_, &event);
    }
    /**
     * Queue a paste transaction, honoring bracketed paste mode.
     * @param event Begin, complete UTF-8 chunk without ESC, or end.
     * @return Encoder status. Retry the same phase on WOULD_BLOCK.
     */
    boxrig_status sendPaste(const boxrig_paste_event &event) {
        return boxrig_terminal_send_paste(terminal_, &event);
    }
    /**
     * Report focus when requested by the client.
     * @param focused True on focus gain, false on loss.
     * @return Encoder status. Retry on WOULD_BLOCK.
     */
    boxrig_status sendFocus(bool focused) {
        const boxrig_focus_event event{focused};
        return boxrig_terminal_send_focus(terminal_, &event);
    }
    /**
     * Report a mouse event using the client's tracking mode.
     * @param event Button state and zero-based content-local pixels and cells.
     * @return Encoder status. Retry on WOULD_BLOCK.
     */
    boxrig_status sendMouse(const boxrig_mouse_event &event) {
        return boxrig_terminal_send_mouse(terminal_, &event);
    }
    /**
     * Convert a display position to a local mouse event.
     * @param x Horizontal display pixel after rotation.
     * @param y Vertical display pixel after rotation.
     * @param event Button, action and modifiers. Coordinates are replaced.
     * @return INVALID_ARGUMENT outside the grid, otherwise sendMouse() status.
     */
    boxrig_status sendPointer(int32_t x, int32_t y, boxrig_mouse_event event);

    /**
     * Dispatch host items, then deliver queued terminal replies and input events in order.
     * @tparam Output Stream with write(const uint8_t *, size_t) returning the accepted count.
     * @param wire Destination borrowed for this call.
     * @param progress Optional indication that queue space was released.
     * @return OK if drained, WOULD_BLOCK on zero progress by the stream, or a core error.
     * @remarks Retry after the stream becomes writable. Only accepted bytes are removed.
     */
    template<typename Output>
    boxrig_status drainOutput(Output &wire, bool *progress = nullptr) {
        if (progress) *progress = false;
        if (!terminal_) return BOXRIG_STATUS_INVALID_ARGUMENT;
        const auto hostStatus = dispatchHost(progress);
        if (hostStatus != BOXRIG_STATUS_OK) return hostStatus;
        const uint8_t *data;
        while (const auto length = boxrig_terminal_output_peek(terminal_, &data)) {
            const size_t count = wire.write(data, length);
            if (!count) return BOXRIG_STATUS_WOULD_BLOCK;
            if (count > length) return BOXRIG_STATUS_INVALID_ARGUMENT;
            const auto status = boxrig_terminal_output_consume(terminal_, count);
            if (status != BOXRIG_STATUS_OK) return status;
            if (progress) *progress = true;
        }
        return BOXRIG_STATUS_OK;
    }
#endif
    /** Force a complete repaint on the next draw(), e.g. after external display writes. */
    void invalidate();
    /** @return Width in cells, or zero when detached. */
    size_t columns() const { return columns_; }
    /** @return Height in cells, or zero when detached. */
    size_t rows() const { return rows_; }
    /**
     * @return Borrowed core, or null before begin() and after end().
     * @remarks Do not destroy, resize or consume damage on this handle. Use
     * invalidate() to discard the UI's cache after modifying the display.
     */
    boxrig_terminal *terminal() const { return terminal_; }

private:
    void transfer(size_t row, size_t start, size_t width, uint16_t *&pixels);
    void send(size_t row, size_t start, size_t end, uint16_t *&pixels);

    lgfx::LGFXBase *display_ = nullptr;
    boxrig_terminal *terminal_ = nullptr;
#if BOXRIG_FEATURE_COMPACT_CELLS
    using StoredCell = uint16_t;
#else
#if BOXRIG_LGFX_KITTY_GRAPHICS
    struct Images;
    Images *images_ = nullptr;
#endif
#if BOXRIG_LGFX_SCROLLBACK
    bool drawScrollbar(uint16_t *&pixels, bool writing);
    size_t barWidth_ = 0, barStart_ = 0, barEnd_ = 0;
#endif
#if BOXRIG_LGFX_SELECTION
    boxrig_status updateSelection(size_t anchor, size_t left, size_t focus, size_t right, bool rectangle);
    bool refreshSelection();
    void selectionColumns(size_t row, size_t &first, size_t &end) const;
    boxrig_text_snapshot_row_range *selection_ = nullptr;
    size_t selectionFirst_ = 0, selectionCount_ = 0, selectionLimit_ = 0, copyLimit_ = 0;
    size_t anchorRow_ = 0, anchorColumn_ = 0;
    uint64_t selectionBuffer_ = 0;
    bool rectangle_ = false;
#endif
    struct StoredCell {
        uint32_t mask;
        uint16_t foreground, background;
        uint16_t lineColor;
        uint8_t underline;
        uint8_t caret : 2;
        uint8_t blink : 2;
#if BOXRIG_LGFX_KITTY_GRAPHICS
        uint8_t layered : 1;
#endif
#if BOXRIG_LGFX_SELECTION
        uint8_t selected : 1;
#endif
    };
    size_t drawGlyphs(const boxrig_dirty &dirty, const boxrig_cursor_view &cursor, uint16_t *&pixels);
    boxrig_status dispatchHost(bool *progress);
    BoxrigHostObserver hostObserver_ = nullptr;
    void *hostContext_ = nullptr;
    BoxrigGlyph glyph_ = nullptr;
    void *glyphContext_ = nullptr;
    uint8_t *glyphBits_ = nullptr, *glyphBlink_ = nullptr;
    size_t blinking_[2] = {};
    uint64_t now_ = 0, origin_ = 0;
    bool timed_ = false, off_[2] = {}, cursorBlink_ = false;
    bool repaint_ = true;
    uint64_t revision_ = 0;
    uint16_t foreground_ = 0, background_ = 0, cursorColor_ = 0;
#endif
    StoredCell *cache_ = nullptr;
    uint16_t *pixels_ = nullptr;
    size_t columns_ = 0, rows_ = 0;
    size_t width_ = cellWidth, height_ = cellHeight;
    int32_t x_ = 0, y_ = 0;
    bool dma_ = false;
    uint8_t mergeGap_ = 0;
};
#if !BOXRIG_FEATURE_COMPACT_CELLS && (BOXRIG_LGFX_SCROLLBACK || BOXRIG_LGFX_SELECTION)
}
#endif
#if BOXRIG_LGFX_KITTY_GRAPHICS
}
#endif
#if !BOXRIG_FEATURE_COMPACT_CELLS
}
#endif
#endif
