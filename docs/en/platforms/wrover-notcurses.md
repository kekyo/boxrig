# Run notcurses-demo on an ESP-WROVER-KIT display

English · [العربية](../../ar/platforms/wrover-notcurses.md) · [Español](../../es/platforms/wrover-notcurses.md) · [Français](../../fr/platforms/wrover-notcurses.md) · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · [日本語](../../ja/platforms/wrover-notcurses.md) · [한국어](../../ko/platforms/wrover-notcurses.md) · [Português](../../pt/platforms/wrover-notcurses.md) · [Русский](../../ru/platforms/wrover-notcurses.md) · [简体中文](../../zh-CN/platforms/wrover-notcurses.md)

Run [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) on Linux and display its output on the ESP-WROVER-KIT over USB serial or Wi-Fi. The PC relay starts the demo on a pseudoterminal (PTY) and forwards the bytes it reads from the PTY unchanged to the ESP32. On the ESP32, boxrig interprets text and control sequences and draws the screen. When the demo queries terminal capabilities or the cursor position, the relay sends the ESP32's reply back to the PTY unchanged.

The example uses the same Unicode cells and VT interpreter as the desktop edition. It fits 80 columns and 30 rows on the LCD with 4×8 pixel cells. It supports primary and alternate screens, synchronized updates, 256 colors and RGB colors. The panel uses five bits of red, six of green and five of blue.

This example uses [boxrig UI for LovyanGFX](./lovyangfx.md) in VT mode. The ESP-WROVER-KIT used in testing is [discontinued](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). Adjust panel initialization and wiring for your board and check the available memory. Compact uses 8×13 cells for logging.

## Compare the LCD demos on YouTube

Both videos show the ESP-WROVER-KIT connected over Wi-Fi to a PC running `notcurses-demo` from the standard Ubuntu package with no arguments. With Kitty graphics enabled, the demo can send images to the terminal. With it disabled, the demo draws the same scenes using only text cells.

| With Kitty graphics | Without Kitty graphics |
| --- | --- |
| [![Watch the demo with images and text on YouTube](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![Watch the demo using only text cells on YouTube](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## Prepare the board and relay

Use an ESP-WROVER-KIT with PSRAM and the ILI9341 panel. Remove the microSD card because [GPIO21 serves both the LCD and card detection](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

Install PlatformIO, GNU Make, a C compiler and notcurses-demo on Linux. Ubuntu provides the demo in `notcurses-bin`. Close the serial monitor and run the following commands from the repository root. Use `pio device list` to find the UART port on the dual-port FTDI adapter.

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

The relay adds no headers or acknowledgments. Even the start and stop characters for software flow control (XON and XOFF) pass through unchanged.

## Use ESP-IDF

The upload commands below use Arduino. To run directly on ESP-IDF, remove both JP14 jumpers and replace the upload command with one of these.

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

Send `wifi` connection settings at 115,200 bps. The example enables [ESP-IDF's `CONFIG_LWIP_SO_RCVBUF`](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189) to query the amount of buffered data. The `uart` example switches to 2 Mbps after startup. Follow the instructions for operation without flow control. The RTS/CTS and microSD measurement examples use Arduino.

## Connect over Wi-Fi

Use a 2.4 GHz wireless network that lets the PC connect to the ESP32. The PC can use Ethernet. The demo accepts unencrypted TCP connections without authentication, so use it on a trusted LAN. The standard Wi-Fi example works on an unmodified board with an empty SD slot.

Turn the board off, unplug USB and remove both JP14 jumpers. Reconnect USB, turn on the board and upload the firmware.

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Press and release EN. When you see `Send SSID and password on two lines.`, send the network name (SSID) and password on separate lines, ending each with LF or CRLF. The ESP32 does not echo them. It [keeps the settings in RAM](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html). Enter them again after a reset.

Once connected, the board prints the relay arguments over USB. In another shell, replace the example address below with the IPv4 address from the board. The first command after setting the address checks the replies. The second runs the demo in its default order.

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

The board accepts one connection at a time. Demo output and terminal replies travel over TCP. USB carries configuration and diagnostics. The relay sends at full speed by default. To record or replay over Wi-Fi, substitute `--tcp "$board" 8023` for `"$port"` in the serial examples below. The `--rtscts` option applies only to serial connections.

## Display Kitty images over Wi-Fi

Choose [VT with Kitty graphics](./lovyangfx.md#display-images-in-vt) to try scenes with images. Use the same wiring as for the regular Wi-Fi example. For ESP-IDF, replace the upload command below with `pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Follow the [Wi-Fi instructions](#connect-over-wi-fi) and set `board` to the address shown on USB in another shell. This example runs `box` with moving ships, a fixed random seed and a delay multiplier of 0.1. Omit the last `b` to run the default sequence.

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

The demo omits scenes marked `SKIPPED` in its summary. For example, the [DFSG build of notcurses 3.0.7](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100) disables six scenes including `eagle` for redistribution reasons.

The ESP32 decodes the images and draws them on the LCD. The example allows 1 MiB each for image storage and decoding, eight registered images and 16 placements. The demo sends a sequence of still images to show motion. For an example of Kitty animation commands, see `BoxrigGraphics`.

The ESP-WROVER-KIT serves as a technology demo. A 320×240 RGBA image takes about 400 KiB on the wire. You can also try `esp-wrover-kit-graphics-uart` with the [instructions for serial without flow control](#without-jp14-jumpers). At 2 Mbps a single image takes at least two seconds. With JP14 disconnected, limit the sending rate to prevent receive overflows.

## Connect over USB serial

The serial port runs at 2 Mbps with eight data bits, no parity and one stop bit. Choose one of the following procedures according to the jumpers on header JP14.

### With both JP14 jumpers

The ESP-WROVER-KIT v4.1 can use RTS and CTS in addition to the data lines. These signals pause transmission from the PC when the ESP32 falls behind and resume it once there is space to receive more data. This is hardware flow control.

Switch off the board, unplug USB and fit both jumpers as shown in the [JP14 photo](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg). Leave the JP2 transmit and receive jumpers in place. The [schematic](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf) shows GPIO13 for ESP32 CTS and GPIO15 for ESP32 RTS. [JTAG shares these pins](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins) and cannot be used at the same time.

Reconnect USB and switch on the board. RTS also participates in [automatic reset](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html), so this configuration uses the buttons to enter download mode. Hold BOOT, press and release EN, then release BOOT one second later.

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

After the upload completes, keep the serial monitor closed and press and release EN alone. When the cursor appears at the top left of the black screen, start the demo.

```sh
"$relay" "$port" --rtscts
```

With `--rtscts`, the PC sends data without a fixed pacing interval. Add `--rtscts` immediately after `"$port"` in the demo, recording and replay examples below as well.

### Without JP14 jumpers

With the default wiring, flash the board with this command.

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

When a cursor appears at the top left of the black screen, run the following command.

```sh
"$relay" "$port"
```

To reduce the risk of overflowing the receive buffer during drawing, the PC sends about 80,000 bytes per second by default. Replies from the ESP32 can reach the demo between writes.

## Choose a demo

The default command, `notcurses-demo -c d`, runs `dragon`, which draws a growing red curve. To try another demo, specify a command after `--`. This example draws a multicolored grid.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

The ESP32 keeps its screen and cursor position when the relay exits. To start over, stop the relay and press EN.

In any configuration, use `--rate` to set the number of bytes per second from 1 to 200,000. Use `--rate 0` to disable pacing. If the LCD shows `Terminal error` after a receive overflow or another error, stop the relay and reset the board. This example reduces the rate to 40,000 bytes per second.

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## Check that the ESP32 keeps terminal state

This check resets the terminal screen. Run the command for your wiring while the port is idle.

| Wiring | Command |
|---|---|
| Both JP14 jumpers | `make check-wrover-uart-rtscts PORT="$port"` |
| Default wiring | `make check-wrover-uart PORT="$port"` |

Before starting the relay, the check writes `ABCDE` at row 7, column 14 directly over the serial port. The ESP32 reports a cursor at row 7, column 19, a 4×8 pixel cell and a 320×240 pixel display. The check then starts a new relay and queries only the cursor position. The new program must also receive row 7, column 19.

With JP14 connected or over Wi-Fi, the test then writes to varying positions and queries the cursor 8,192 times. All configurations also check three strings containing missing glyphs and combining characters. The replies must match in content and order.

## Compare terminal replies with the PC

Reset the board and wait for the cursor. Use `--record` to save the PTY output and `--replies` to save the ESP32's replies. Choose a new file name for each.

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

Prepare the [Linux build environment](../building.md) and feed the same PTY output to the desktop build of boxrig. The checker prints `PASS` if the replies match byte for byte. It rejects recordings without replies. Check the LCD on the board itself.

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

Enabling graphics changes the replies to terminal queries. For recordings made with graphics enabled, run the comparison with the same image limits as the board.

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

To display the recording on the LCD again, reset the board and run the following command. The `--replay` option sends the bytes in order without reproducing their original timing.

```sh
"$relay" "$port" --replay dragon.bin
```

## Measure stack and heap use over Wi-Fi

To estimate how much memory is available for your application, upload the measurement build using the standard Wi-Fi wiring. To measure with images enabled, change the environment name to `esp-wrover-kit-graphics-wifi-memory`.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Join the network as for the standard Wi-Fi example. Skip `make check-wrover-tcp` so the demo is the first connection after boot. In another shell, set the board address and start the demo.

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

After a clean TCP disconnect, the USB monitor shows four lines starting with `MEM`. Each line gives the stage followed by ten values in bytes.

| Values | Resource | Fields in order |
| --- | --- | --- |
| 1–2 | Stack of the Arduino task running `setup()` and `loop()` | Configured size, minimum free since task startup |
| 3–6 | Internal RAM heap | Allocated, free, minimum free, largest available block |
| 7–10 | External RAM (PSRAM) heap | Same order as internal RAM |

Estimate peak stack usage by subtracting the [minimum free stack](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t) from the configured size. Heap figures cover byte-addressable regions. The [minimum free heap](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t) adds the minima of those regions. Individual regions can reach their minima at different times.

For repeatable input, reboot before each measurement and use `--replay` with the same recording. If you save the USB output, run `awk -f tests/performance/wrover/check-memory.awk usb.log` to check stage order and consistency of free memory values.

### Sample measurements on the ESP-WROVER-KIT

We replayed a 124,177,974-byte recording of all 25 parts of notcurses-demo 3.0.7 over Wi-Fi on an 80-column, 30-row terminal. Initializing the terminal and drawing the first frame increased allocated heap memory by 22,824 bytes in internal RAM and 283,008 bytes in PSRAM.

The task used an estimated peak of 5,732 bytes of its 8,192-byte stack, leaving 2,460 bytes free. All figures in the tables are in bytes.

| Stage | Minimum free stack | Internal allocated | Internal free | Internal minimum free | Internal largest block |
| --- | ---: | ---: | ---: | ---: | ---: |
| `lcd` after LCD initialization | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| `terminal` after first draw | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` listening for TCP connections | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` after first disconnect | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| Stage | PSRAM allocated | PSRAM free | PSRAM minimum free | PSRAM largest block |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

Heap figures cover the whole firmware, including Wi-Fi. PlatformIO reported 49,644 bytes of static RAM for the standard build and 49,884 bytes for the measurement build. Memory requirements vary with the input and application configuration. Check your own workload as well.

### Measurements with images enabled

We tested Wi-Fi on the ESP-WROVER-KIT with Arduino ESP32 2.0.17 and LovyanGFX 1.3.1. The regular Wi-Fi build with graphics uses 1,298,545 of the 1,310,720 bytes available for the application in flash. Images add 107,736 bytes, leaving 12,175 bytes free. Check the partition layout and available space on your device when adding features.

Each run used the first connection after boot with the Wi-Fi measurement build. The free space columns show minimum free bytes since boot. The task stack size was 8,192 bytes.

| Input | Bytes sent | Elapsed time | Free stack | Free internal RAM | Free PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| `box` only | 4,992,790 | 16.69 s | 2,524 | 162,468 | 3,866,983 |
| All 25 scenes in the upstream demo | 188,150,277 | 501.81 s | 2,492 | 160,796 | 3,043,703 |
| 16 full-screen RGBA images | 6,568,476 | 12.91 s | 5,964 | 164,112 | 3,289,479 |

We ran notcurses-demo 3.0.7 with `-c -d 0.1`. Across all 25 scenes, the 7,217 reply bytes matched the PC terminal. Image data and control sequences accounted for 78,212,867 bytes. Some scenes [vary the number of frames sent with playback speed](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10), so elapsed time alone cannot measure rendering speed.

The full-screen test sent uncompressed 320×240 images of a moving vertical band without pauses. A 30 fps recording showed all 16 images in order. The median interval was 0.80 seconds, averaging about 1.25 images per second. This includes Wi-Fi transfer, decoding and LCD drawing. Switching between stored images or layering small images requires different amounts of data.

### Reducing queue limits

We also replayed the same recording with `esp-wrover-kit-notcurses-wifi-memory-small`. This configuration sets the control string, hyperlink and host payload limits in `BoxrigConfig::limits` to 1,024 bytes each. Output is capped at 4,096 bytes and the host queue holds four items. Both configurations disable scrollback.

| Configuration | Internal RAM increase through first draw | PSRAM increase | Minimum free stack | Minimum free internal RAM | Minimum free PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Default | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| Smaller | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

The increase through first draw is the allocated heap at `terminal` minus that at `lcd`. The smaller configuration saved 6,712 bytes across the two heaps. All 7,186 reply bytes matched the desktop build in both cases. Lower limits can reject long control strings or require more frequent output draining. Check the replies with your own workload.

## Optional microSD read test over Wi-Fi

This test requires an [ESP-WROVER-KIT v4.1](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins) with resistor R167 removed to isolate the card detect signal from GPIO21. On an unmodified board, leave the slot empty and use the standard Wi-Fi example.

Remove both JP14 jumpers, leave JTAG disconnected and check the [GPIO12 and GPIO13 pull-up requirements](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html) for your module. This example does not change eFuses.

Generate a 4 MiB test file with the following command. Copy `build/tests/BOXRIG.BIN` to the root of a FAT-formatted card. Turn the board off before inserting it.

```sh
make wrover-sd-sample
```

Start with [four-bit SDMMC](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html) capped at 20 MHz. Power on, upload the firmware and connect as in the standard Wi-Fi example. Leave the USB monitor open and run `grid` from another shell.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

USB reports the card name, bus width, clock limit and clock selected by the driver (`selected_khz`). The test interleaves TCP receives with 1,024 sequential 4 KiB reads and 4,096 scattered 8-byte reads. If all data matches, you will see throughput, mean and maximum latency for each mode and `SD PASS errors=0`. If the input ends early, run the demo again to continue. Reset the board to start a fresh measurement.

After a successful run at 20 MHz, repeat with `esp-wrover-kit-notcurses-wifi-sd40` on a high-speed card. The selected clock depends on the card even when the limit is 40 MHz. The demo opens the file for reading only and never formats the card.

## Display coverage

This example uses the standard 4×8 font without a [custom glyph provider](./lovyangfx.md#add-glyphs). The renderer includes ASCII, box drawing, block elements and Braille patterns. ASCII supports bold, italic and both together. Missing glyphs display as `?` and wide characters retain their column width. The graphics and SD examples use the same built-in font. Japanese glyphs, emoji and complex text shaping are unsupported. Configurations without Kitty graphics depend on the application's fallback behavior for images.

The relay handles display output and terminal replies. It does not forward PC keyboard input. For normal text, the [PTY line settings](https://man7.org/linux/man-pages/man3/termios.3.html) make new lines start in the first column. Programs that write binary data should put the PTY in raw mode.

To type directly in a serial monitor, use [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
