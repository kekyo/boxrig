# Display a boxrig terminal with LovyanGFX

The Arduino edition of boxrig UI draws a 16-color terminal on a [LovyanGFX](https://github.com/lovyan03/LovyanGFX) display initialized by your sketch. Send log messages with the Arduino `Print` methods `print()` and `println()`, then call `draw()` to update the screen.

Each character occupies 8 × 13 pixels. The terminal decodes UTF-8, displays printable ASCII, and replaces each unsupported code point with one `?`. It handles newlines, wrapping, scrolling, colors, line and screen erase, cursor movement, and cursor visibility. Scrollback, images, selection, and keyboard handling are outside this edition.

## Run the example in Arduino IDE

1. Install the board support package in Boards Manager and LovyanGFX 1.3.1 or later in Library Manager.
2. Download `boxrig-<version>-arduino.zip` from [boxrig releases](https://github.com/kekyo/boxrig/releases) and select it under Sketch → Include Library → Add .ZIP Library.
3. On an ESP-WROVER-KIT with an ILI9341, remove the microSD card. Select your board and serial port, then upload File → Examples → boxrig → BoxrigWrover.
4. Set Serial Monitor to 115200 baud and both CR and LF. Send `Hello boxrig`. The LCD shows a 40-column, 18-row terminal and the text appears at the cursor.

On the ESP-WROVER-KIT, GPIO21 is shared between LCD data/command selection and microSD card detection. If the pin is low at startup, the example stops initialization. Remove the card and reset the board. See [Espressif’s pin assignments](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

## Use PlatformIO

Save the same archive as `boxrig.zip` in the project root and add it to [PlatformIO library dependencies](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html). PlatformIO installs LovyanGFX automatically.

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = file://boxrig.zip
```

To run the example, copy `BoxrigWrover.ino` and `WroverKit.h` from `boxrig/examples/BoxrigWrover/` in the ZIP to your project's `src/` directory and run `pio run -e console -t upload`.

## Use your own display

Your sketch chooses the panel, pin assignments, bus speed, rotation, and backlight. The example's `WroverKit.h` is specific to the test board. For another device, follow the [LovyanGFX configuration example](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino), check the display, then pass it to `begin()`. This example reserves the top 26 pixels for other content.

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    logView.println("\033[92m[OK]\033[0m Ready");
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

Call `startLog(display)` in `setup()` after initializing the screen. To append a line, call `logView.println("Next line")` and `logView.draw()`. Pass serial bytes to `logView.write(data, length)`. UTF-8 and control sequences can span multiple writes.

| `BoxrigConfig` field | Default | Behavior |
| --- | --- | --- |
| `x`, `y` | 0, 0 | Pixel offset from the top left after rotation. |
| `columns`, `rows` | 0, 0 | A zero dimension fits as many whole cells as possible in the remaining space. Partial cells are left untouched. |
| `dma` | `true` | Use two row buffers to prepare the next rectangle during transfer. Set to `false` for synchronous transfers with one buffer. |
| `mergeGap` | `0` | Allow 0 to 255 unchanged cells between two changes sent in one rectangle on the same row. |

If columns 1 and 3 change, `mergeGap = 0` sends two rectangles. With `mergeGap = 1`, a single transfer includes column 2 as well. This can help when starting each transfer is expensive. Use `0` to minimize pixel traffic. The compact 8×13 log terminal sends 208 bytes per cell. The [4×8 VT terminal](./wrover-notcurses.md) sends 64 bytes per cell and defaults to `1`.

Use a device that implements `lgfx::LGFXBase` or an allocated in-memory surface (`LGFX_Sprite`). The sketch owns the display and keeps it alive until `end()`. To change the rotation or grid size, call `end()` and create the terminal again. This resets its contents.

## Redrawing and memory use

Read the resulting grid size with `columns()` and `rows()`. A 320 × 240 screen fits 40 columns and 18 rows with six untouched pixel rows at the bottom.

`draw()` groups changed characters, colors, and cursor inversions and waits for transfers to finish. Serialize access to the terminal and the display. If another operation draws over the terminal, call `invalidate()` followed by `draw()`.

`terminal()` returns a borrowed `boxrig_terminal` handle. Let the UI manage its lifetime, size, and pending damage.

| Result of `begin()` | Meaning |
| --- | --- |
| `BOXRIG_STATUS_OK` | The terminal is ready. |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | The grid is empty or extends outside the display. |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | Insufficient memory. |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | The requested size exceeds the supported limit. |
| `BOXRIG_STATUS_BUSY` | A terminal is already attached. |

At 40 × 18, terminal cells and the previous screen each use 1,440 bytes. Each row buffer uses 8,320 bytes. Allow additional memory for terminal state and LovyanGFX. To reduce memory use, set `config.dma = false` or request fewer columns.

## Tested configurations

The physical display tested was an ESP-WROVER-KIT with an ILI9341. The example uses the [LovyanGFX board settings](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039) of 40 MHz for writes and 20 MHz for reads. These exceed the four-wire SPI limits in [section 18.3.4 of the ILI9341 datasheet](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243). Writes at 80 MHz produced readback mismatches.

On the same board, a 55 × 91 `LGFX_Sprite` test verified that pixels outside the requested terminal area stayed unchanged. The in-memory sketch also compiled for ESP32-S3 and ESP8266. Physical displays and DMA support on other devices require testing with your own configuration.

boxrig is distributed under the MIT license. The 8 × 13 glyphs come from the [public domain X11 Misc Fixed font](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243).
