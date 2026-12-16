/* boxrig - Under MIT. Local scrollback and selection over a 115200 baud monitor. */
#include <boxrig.h>

#if BOXRIG_LGFX_SCROLLBACK && BOXRIG_LGFX_SELECTION
#include "WroverKit.h"

static lgfx::LGFX_Device display;
static Boxrig vt;

static boxrig_status show_copy()
{
    boxrig_text_snapshot *copy = nullptr;
    const auto status = vt.copySelection(&copy);
    if (status == BOXRIG_STATUS_OK) {
        size_t length;
        const auto *bytes = boxrig_text_snapshot_data(copy, &length);
        Serial.println("Copy:");
        if (length) Serial.write(bytes, length);
        Serial.println();
        boxrig_text_snapshot_destroy(copy);
    }
    return status;
}

static boxrig_status command(int key)
{
    switch (key) {
    case 'h': return vt.scrollTo(vt.historyRows());
    case 'u': return vt.scrollBy(1);
    case 'd': return vt.scrollBy(-1);
    case 'l': return vt.scrollTo(0);
    case 's':
    case 'r': {
        // Select from the first digit of row 2 to the last digit of row 4.
        const auto status = vt.beginSelection(1, 4, key == 'r');
        return status == BOXRIG_STATUS_OK ? vt.extendSelection(3, 5) : status;
    }
    case 'e': return vt.extendSelection(3, 5);
    case 'c': return show_copy();
    case 'x': vt.clearSelection(); return BOXRIG_STATUS_OK;
    default: return BOXRIG_STATUS_INVALID_ARGUMENT;
    }
}

/** Populate the local terminal with numbered lines and leave it at live output. */
void setup()
{
    Serial.begin(115200);
    BoxrigConfig config;
    config.cellWidth = 8;
    config.cellHeight = 16;
    config.scrollbarWidth = 4;
    config.limits.scrollbackRows = 12;
    config.limits.selectionRows = 8;
    config.limits.copyBytes = 256;
    if (!begin_wrover_lcd(display) || vt.begin(display, config) != BOXRIG_STATUS_OK) return;
    vt.print("\033[?25l\033[38;2;185;236;242;48;2;8;25;41m\033[2J");
    for (int i = 1; i <= 25; ++i) {
        if (i > 1) vt.print("\r\n");
        vt.printf("Row %02d   boxrig   local selection", i);
    }
    if (vt.draw() != BOXRIG_STATUS_OK) return;
    Serial.println("h oldest, u up, d down, l live, s text, r rectangle, e extend, c copy, x clear");
}

/** Interpret serial keystrokes locally. No input is sent to a remote process. */
void loop()
{
    const int key = Serial.read();
    if (key < 0 || !vt.terminal()) {
        delay(10);
        return;
    }
    if (key == '\r' || key == '\n') return;
    const auto status = command(key);
    const auto draw = vt.draw();
    Serial.printf("key=%c offset=%u status=%d draw=%d\n", key, unsigned(vt.scrollOffset()), int(status), int(draw));
}
#else
/** Explain how to build the library and sketch with matching settings. */
void setup()
{
    Serial.begin(115200);
    Serial.println("Enable BOXRIG_VT, BOXRIG_LGFX_SCROLLBACK and BOXRIG_LGFX_SELECTION in build_opt.h.");
}

/** No terminal is attached when the optional features are disabled. */
void loop() { delay(1000); }
#endif
