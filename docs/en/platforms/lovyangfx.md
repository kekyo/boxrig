# Display a boxrig terminal with LovyanGFX

boxrig UI draws a terminal on a [LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1) display initialized by your application. Arduino and ESP-IDF share the drawing API. Choose Compact for logs or VT for a two-way connection to a terminal application.

| Feature | Compact | VT |
| --- | --- | --- |
| Display | Printable ASCII, 16 colors | UTF-8, 256 colors and RGB, text styles, alternate screen |
| Default cell | 8×13 pixels | 4×8 pixels, configurable at startup |
| On a 320×240 display | 40 columns × 18 rows, leaving 6 pixels at the bottom | 80 columns × 30 rows |
| I/O | Log output, cursor controls, erase | Terminal replies, keys, paste, focus, mouse |
| Arduino option | Default | `BOXRIG_VT=1` |
| Sketch | `BoxrigWrover` | `BoxrigVT`, [`BoxrigScroll`](#try-the-serial-controls), `BoxrigGraphics` |

Use `#include <boxrig.h>` in every configuration. The library compiles with your sketch, so each project can select its own features. To display [Kitty graphics](#display-images-in-vt), enable both VT and image support.

Compact displays one `?` for each non-ASCII code point. VT accounts for combining marks and wide characters. Its built-in font covers ASCII, box drawing, block elements and Braille patterns. Your application can supply additional glyphs.

## Prepare the display

Use a device that provides `lgfx::LGFXBase` or an existing memory surface (`LGFX_Sprite`). Follow the [LovyanGFX configuration example](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino) to set the pins, panel, bus speed, rotation and backlight. Your application initializes and owns the display.

The sketches' `WroverKit.h` targets the ESP-WROVER-KIT used in hardware tests. Espressif has [discontinued this board](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). You can use your existing compatible display. Replace the display setup with the configuration for your hardware.

On the test board, the LCD data/command signal [shares GPIO21 with microSD card detection](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html). Remove the card before powering on. The examples stop initialization if the pin reads LOW.

## Run an example in Arduino IDE

1. Install the board support package in Boards Manager.
2. Once the library is indexed, search for `boxrig` in Library Manager and install it with LovyanGFX. To install manually, install LovyanGFX 1.3.1 or later and download `boxrig-<version>-arduino.zip` from [boxrig releases](https://github.com/kekyo/boxrig/releases). Select Sketch → Include Library → Add .ZIP Library.
3. Under File → Examples, open `BoxrigWrover`, `BoxrigVT` or `BoxrigGraphics`. Check the display configuration and upload.
4. `BoxrigGraphics` displays a landscape and an animation on startup. For the other two examples, select 115,200 bps and both CR and LF in Serial Monitor, then send `Hello boxrig`. The text appears at the cursor. `BoxrigVT` also shows custom glyphs for `é` and `字` at startup.

On ESP32, place compiler options in `build_opt.h` next to the sketch. Compact needs no options. Use the first line for VT and both lines for images. The examples include their own settings.

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[Arduino compiles the sketch and library separately](https://docs.arduino.cc/arduino-cli/sketch-build-process/), so a `#define` inside the `.ino` file does not configure the library. [Espressif's ESP32 platform](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt) passes `build_opt.h` to both C and C++ compilers. On other platforms, select the same options for the entire project, for example with PlatformIO.

## Use PlatformIO

Select the library in [`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html) and features in `build_flags`. This Arduino example uses VT with images once boxrig is available in the PlatformIO Registry. Set `board` to your board ID. PlatformIO installs LovyanGFX as a dependency.

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

To install from a ZIP, save it as `boxrig.zip` in the project root and use `lib_deps = file://boxrig.zip`. Omit `build_flags` for Compact or keep just `-DBOXRIG_VT=1` for VT without images. Copy the example's `.ino` and header files to `src/`. Run `pio run -e console -t upload`.

## Use ESP-IDF

This configuration runs without Arduino. Specify the release tag in your application's `main/idf_component.yml`. [IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies) downloads boxrig and LovyanGFX 1.3.1 and records their commits in `dependencies.lock`.

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

After adding the manifest, run `idf.py reconfigure`. Compact is the default. To enable VT or images, use Component config → boxrig in `idf.py menuconfig` and run `idf.py build`. You can also set [`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults) before the first build.

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

With PlatformIO, set `src_dir = main` under `[platformio]` and use `framework = espidf` in the environment. Keep the same manifest and configuration files. Omit LovyanGFX from `lib_deps`.

From the repository root, build the [PlatformIO project](https://docs.platformio.org/en/latest/frameworks/espidf.html) for the test board. To flash one environment, append `-t upload` to the corresponding command.

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

`lcd` displays 54 Compact screens and prints readback results at 115,200 bps. `uart` runs VT at 2 Mbps without flow control. `wifi` reads connection settings over USB and listens on TCP port 8023. Leave both JP14 jumpers off for the two VT examples. See the [notcurses-demo guide](https://github.com/kekyo/boxrig/blob/main/docs/en/platforms/wrover-notcurses.md) for connection instructions.

## Create a terminal

This Compact example leaves 26 pixels at the top for another view. Arduino applications can also use `Print` methods such as `print()` and `println()`.

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    const uint8_t text[] = "\033[92m[OK]\033[0m Ready\r\n";
    if (logView.write(text, sizeof(text) - 1) != sizeof(text) - 1) return false;
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

`write(data, length)` returns the number of bytes consumed. It accepts UTF-8 and control sequences split across calls. Use `columns()` and `rows()` to read the resulting grid dimensions.

| `BoxrigConfig` option | Default | Effect |
| --- | --- | --- |
| `x`, `y` | 0, 0 | Pixel offsets from the top left after rotation. |
| `columns`, `rows` | 0, 0 | Zero uses as many complete cells as fit. Remaining pixels stay untouched. |
| `dma` | `true` | Draw into a second row buffer while DMA transfers the first. Use `false` for synchronous transfer with one buffer. |
| `mergeGap` | Compact 0, VT 1 | Maximum unchanged cells between two changes in a single transfer on one row. |
| `cellWidth`, `cellHeight` | 4, 8 | VT cell dimensions in pixels. Both must be positive. |

When columns 1 and 3 change, `mergeGap = 0` sends two transfers. With `mergeGap = 1`, one transfer includes column 2. A custom glyph provider or nonstandard cell dimensions cause the affected span of each row to be redrawn directly, bypassing `mergeGap`.

## Redrawing and memory

`draw()` presents pending changes and finishes all transfers before returning. Serialize access to the terminal and the display. If something else draws in the viewport, call `invalidate()` and then `draw()`. To change rotation or resize the terminal, call `end()` and create it again. Recreating a terminal clears its contents.

| `begin()` result | Meaning |
| --- | --- |
| `BOXRIG_STATUS_OK` | Ready to use. |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | Check the viewport, cell dimensions and capacities. |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | Insufficient memory. |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | A size exceeds its supported limit. |
| `BOXRIG_STATUS_BUSY` | A terminal is already attached. |

At 40×18, the Compact cells and drawing cache each occupy 1,440 bytes. Each RGB565 row buffer uses columns × cell width × cell height × 2 bytes. This comes to 8,320 bytes for 40 Compact columns or 5,120 bytes for 80 default VT columns. Allow additional space for terminal state and LovyanGFX. If memory is tight, try `config.dma = false` or fewer columns.

VT exposes the following limits through `BoxrigConfig::limits`. Actual allocation depends on the data received.

| Option | Default | Limit |
| --- | ---: | --- |
| `scrollbackRows` | 0 rows | Primary screen history |
| `controlStringBytes` | 4,096 bytes, or 5,122 with graphics compiled in | One control string |
| `outputBytes` | 16,384 bytes | Replies and input events combined |
| `hyperlinkBytes` | 4,096 bytes | Link targets and identifiers combined |
| `hostItems`, `hostPayloadBytes` | 16 items, 4,096 bytes | Events and requests for the application |
| `clipboardBytes` | 0 bytes | One clipboard operation |
| `notificationBytes`, `pendingNotifications` | 0 bytes, 0 items | Data per notification and incomplete transactions |

Zero disables history, clipboard operations and notifications. Set both notification limits together. The other limits in the table must be positive. Allow enough output space for a single reply or input event. Increasing capacities cannot enable features omitted from the embedded build, including compressed history and checkpoints.

## Display images in VT

Use [Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/) to send RGB, RGBA or PNG images directly to the terminal. VT supports uploads, display, deletion, stacking, transparency, scaling, cropping, relative placement, Unicode placeholders and animation. Direct transfers can use zlib compression. Transfers that require access to host files or shared memory are disabled.

The library includes a standalone demo in `boxrig/examples/BoxrigGraphics`. It runs without an external font, SD card or network. Look for a cyan marker at the top right, a landscape scaled up by a factor of two in the center, and a rectangle cycling through red, green and blue at the bottom right. The ESP-WROVER-KIT serves as a technology demo. Video playback speed depends on transfer volume and hardware.

To try the examples from the repository, fetch the dependencies and build the desired environment.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

On Arduino select `BOXRIG_VT=1` and `BOXRIG_KITTY_GRAPHICS=1`. On ESP-IDF use `CONFIG_BOXRIG_VT=y` and `CONFIG_BOXRIG_KITTY_GRAPHICS=y`.

All six image limits default to zero even in the graphics build. In that state, the terminal ignores graphics queries. To enable still images, set all four limits below to positive values. This example starts a terminal on an initialized `display` with the same limits as the Wi-Fi demo.

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| Setting | Limit |
| --- | --- |
| `graphicsStorageBytes` | Total bytes of stored RGBA pixels |
| `graphicsDecodeBytes` | Working bytes for decoding one upload |
| `graphicsImages` | Number of registered images |
| `graphicsPlacements` | Number of placements, excluding placeholder instances |
| `graphicsAnimationBytes` | Storage in bytes for additional frames |
| `graphicsFrames` | Number of additional frames |

For animation, also set the last two limits to positive values and [update the display during idle periods](#update-a-vt-display). The header and payload of a graphics control string can occupy up to 5,122 bytes. When images are enabled, `begin()` returns `BOXRIG_STATUS_INVALID_ARGUMENT` if `controlStringBytes` is smaller.

A 320×240 image occupies 300 KiB in memory regardless of the PNG file size. The terminal allocates pixel storage as needed. Allow additional space for decoding, placement records and drawing buffers. Registering a virtual placement for Unicode placeholders adds about 338 KiB on the 80×30 test board. See [terminal graphics](https://github.com/kekyo/boxrig/blob/main/docs/en/reference/graphics.md) for replies and eviction when a limit is reached.

## Browse history and select VT text

Scrollback stores lines that have moved off the top of the primary screen so you can read them later. You can enable browsing and selection independently. For example, you can copy from the visible grid without saving any history.

### Choose features at build time

| Macro | Default | Features enabled by 1 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | Local viewport navigation and an optional scrollbar |
| `BOXRIG_LGFX_SELECTION` | 0 | Linear and rectangular selection, search match highlighting and UTF-8 copy |

In PlatformIO add these [build flags](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html) to your environment. Keep only the flags you need.

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

In Arduino IDE for ESP32, put the `-D` lines above in `build_opt.h`. In ESP-IDF, use `CONFIG_BOXRIG_VT=y` and add `CONFIG_BOXRIG_LGFX_SCROLLBACK=y` or `CONFIG_BOXRIG_LGFX_SELECTION=y` as needed.

### Set per-terminal budgets

Choose limits for the available memory in the `BoxrigConfig` you pass to `begin()`. These values come from the `BoxrigScroll` example.

```cpp
BoxrigConfig config;
config.limits.scrollbackRows = 12;
#if BOXRIG_LGFX_SCROLLBACK
config.scrollbarWidth = 4;
#endif
#if BOXRIG_LGFX_SELECTION
config.limits.selectionRows = 8;
config.limits.copyBytes = 256;
#endif
```

| Setting | Default | Meaning |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | Physical primary rows to retain. Zero disables storage. The core can retain history even if local navigation is omitted |
| `scrollbarWidth` | 0 | Pixels reserved to the right of the grid, up to one cell width. Zero hides the bar. Automatic column fitting deducts this width first |
| `limits.selectionRows` | 0 | Maximum selected physical rows. Zero uses the viewport height. Each wrapped row counts separately |
| `limits.copyBytes` | 4,096 | Maximum bytes of copied UTF-8 including line breaks. Zero disables copying |

Selection storage grows on demand up to the row limit times `sizeof(boxrig_text_snapshot_row_range)`. Clearing the selection releases that storage. Copies need additional memory for text and position data. Exceeding the row or byte limit returns `BOXRIG_STATUS_LIMIT_EXCEEDED`, preserves the selection and produces no partial copy.

### Move the viewport and select text

For an initialized terminal `vt`, use `vt.scrollBy(1)` for one older row or `vt.scrollBy(-1)` for one newer row. Use `vt.scrollTo(vt.historyRows())` for the oldest retained row and `vt.scrollTo(0)` for live output. `vt.scrollOffset()` counts rows above live output. Scrolling is unavailable on the alternate screen. While you read history, the terminal keeps processing input and reports the live cursor position.

Start with `vt.beginSelection(row, column)` and move the endpoint with `vt.extendSelection(row, column)`. Both endpoints are inclusive. Coordinates start at zero at the top left of the current viewport. Either half selects the entire wide character. For a rectangle pass `true` as the third argument to `beginSelection`. You can scroll between setting the two endpoints.

Pass a `boxrig_text_search_result` from the core to `vt.selectMatch(result)` to select that match without moving the viewport. Use `vt.clearSelection()` to clear it. Call `vt.draw()` after changing the viewport or selection. Changes to selected lines, eviction from history or a switch between primary and alternate screens clear the selection.

`vt.copySelection(&copy)` returns an independent text snapshot that remains valid after you clear the selection. Linear copies join soft wraps. Rectangles preserve spaces and separate physical rows with LF. The application chooses the destination. This example sends the bytes over the serial port.

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### Try the serial controls

Enable both features and open the VT example `BoxrigScroll`. For the test board in the repository, upload with `pio run -e esp-wrover-kit-scroll -t upload`. Set the serial monitor to 115,200 bps. Send `h`, `r` and `c` in order. On the test board this moves to the oldest row, selects the row numbers `02`, `03` and `04` in a rectangle, and prints them on separate lines.

Use `u` and `d` to move one row up or down, and `l` to return to live output. Use `s` for a linear selection, `r` for a rectangle, `e` to extend to the fourth visible row, `c` to copy and `x` to clear.

## Update a VT display

Pass monotonically increasing milliseconds from a fixed origin to `advanceTime(ms)`. When `nextDeadline(deadline)` returns `true`, call `advanceTime(ms, &redraw)` at that time even if input has stopped. If `redraw` is true, call `draw()`. The application's event loop can handle this timing.

- Slow text blink and blinking cursors switch every 500 ms. Rapid blink switches every 150 ms. Synchronized output holds updates until the closing sequence or a timeout.
- VT supports faint, bold, italic, inverse, concealed and struck text. Underlines can be colored, single, double, curly, dotted or dashed. The cursor can be a block, underline or bar.
- Four pixels across give an approximation of line weights and fractional blocks. The right eighth block `▕` occupies one pixel. Transfers use five red, six green and five blue bits.

### Add glyphs

`BoxrigVT/SampleGlyphs.h` draws `e` with a combining acute accent, `é` and the two-column character `字`. Set `config.glyph = sample_glyph` before `begin()`. You can pass application state through `glyphContext`. Keep it alive until `end()`.

The `boxrig_render_cell` argument supplies the UTF-8 cluster, byte length, column count and attributes. The UI provides a zeroed row-major buffer with one byte per pixel, starting at the top left. Its width is the cell width times the number of columns. Set each ink pixel to one and return `true`. Returning `false` selects the built-in glyph for the first code point or `?` when unavailable. Scaling the fallback glyph to the requested cell dimensions preserves the column count.

The text and buffer are valid only during the callback. The UI releases them. Do not modify the terminal from the callback.

### Send replies and input

`drainOutput(stream)` sends replies and input in order. Have `stream.write(data, length)` return the number of bytes accepted. If it returns zero, `drainOutput` retains unsent bytes and returns `BOXRIG_STATUS_WOULD_BLOCK`. Retry when the stream is writable. If `write()` consumed only part of an incoming buffer, drain the queues and retry only the unconsumed suffix.

The application initializes its input devices. You can try these events without any peripherals. Here `vt` is an initialized `Boxrig`. Key events use the client's current legacy or Kitty keyboard mode.

```cpp
boxrig_key_event key{};
key.key = BOXRIG_KEY_UP;
vt.sendKey(key);
vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0});
vt.sendPaste({BOXRIG_PASTE_CHUNK, "hello", 5});
vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0});
vt.sendFocus(true);

boxrig_mouse_event tap{};
tap.button = BOXRIG_MOUSE_BUTTON_LEFT;
vt.sendPointer(12, 24, tap);
tap.action = BOXRIG_MOUSE_RELEASE;
vt.sendPointer(12, 24, tap);
```

Check every result in your application. On `BOXRIG_STATUS_WOULD_BLOCK`, drain output and retry the same event. Split paste chunks at UTF-8 character boundaries. The client must enable focus and mouse reporting.

`sendPointer()` subtracts the viewport origin from the rotated display coordinates and divides by the cell dimensions to obtain the column and row. Out-of-bounds positions return `BOXRIG_STATUS_INVALID_ARGUMENT`. Use `sendMouse()` if you already have terminal-local pixel and cell coordinates.

### Receive events in the application

Set `config.hostObserver` to observe bells, titles, working directories and grid resize requests during `drainOutput()`. This example records the bell count, the title and directory lengths in bytes and the requested grid size. Pass the configuration to `begin()`.

```cpp
struct Observed {
    unsigned bells = 0;
    size_t titleBytes = 0;
    size_t directoryBytes = 0;
    boxrig_grid_size_request requested{};
};
static Observed state;
BoxrigConfig config;
config.hostContext = &state;
config.hostObserver = [](void *context, const boxrig_host_item &item) {
    auto &seen = *static_cast<Observed *>(context);
    switch (item.type) {
    case BOXRIG_HOST_ITEM_BELL: ++seen.bells; break;
    case BOXRIG_HOST_ITEM_TITLE: seen.titleBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_WORKING_DIRECTORY: seen.directoryBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_GRID_RESIZE: seen.requested = item.grid_resize; break;
    default: break;
    }
};
```

Keep `hostContext` alive until `end()`. For titles (OSC 0, 1, 2) and working directories (OSC 7), read `item.payload_length` bytes from `item.payload`. Copy any data you need during the callback and leave the terminal unchanged. A zero `request_id` needs no reply. With or without an observer, the UI completes nonzero requests as `BOXRIG_HOST_REQUEST_UNAVAILABLE`. It never resizes the grid or performs clipboard operations automatically.

Read `hyperlink_uri` and `hyperlink_uri_length` from the `boxrig_cell_view` returned through `boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)`. The UI leaves links unopened. The core returned by `terminal()` belongs to the UI. Leave destruction, resizing and damage consumption to the UI.

## Tested environments

The physical test board was an ESP-WROVER-KIT with an ILI9341, running LovyanGFX 1.3.1 and either Arduino ESP32 2.0.17 or ESP-IDF 6.0. The examples follow the [LovyanGFX configuration](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039) at 40 MHz for writes and 20 MHz for reads. These exceed the four-wire SPI conditions in [section 18.3.4 of the ILI9341 datasheet](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243). Readback showed errors at 80 MHz.

On that board a 55×91 `LGFX_Sprite` test also preserved pixels outside the viewport. ESP32-S3 and ESP8266 coverage is limited to compiling a Compact memory-display sketch. Verify display operation and DMA availability on your hardware.

boxrig uses the MIT license. The 8×13 glyphs come from [public-domain X11 Misc Fixed](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243). The library includes [utf8proc](https://github.com/JuliaStrings/utf8proc), [libpng](https://github.com/pnggroup/libpng) and [zlib](https://github.com/madler/zlib) with their licenses.
