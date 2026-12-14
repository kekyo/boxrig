# Run notcurses-demo on an ESP-WROVER-KIT display

Run [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) on Linux and display its output on the ESP-WROVER-KIT over USB serial or Wi-Fi. The PC relay starts the demo on a pseudoterminal (PTY) and forwards the bytes it reads from the PTY unchanged to the ESP32. On the ESP32, boxrig interprets text and control sequences and draws the screen. When the demo queries terminal capabilities or the cursor position, the relay sends the ESP32's reply back to the PTY unchanged.

The example uses the same Unicode cells and VT interpreter as the desktop edition. It fits 80 columns and 30 rows on the LCD with 4×8 pixel cells. It supports primary and alternate screens, synchronized updates, 256 colors and RGB colors. The panel uses five bits of red, six of green and five of blue.

The [compact Arduino log terminal](./lovyangfx.md) still uses 8×13 pixel cells. Build the following example with PlatformIO from a repository checkout.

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

To display the recording on the LCD again, reset the board and run the following command. The `--replay` option sends the bytes in order without reproducing their original timing.

```sh
"$relay" "$port" --replay dragon.bin
```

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

The renderer includes ASCII, box drawing, block elements and Braille patterns. ASCII supports bold, italic and both together. Missing glyphs display as `?` and wide characters retain their column width. The SD test uses the same built-in font. Japanese glyphs, emoji, complex text shaping and Kitty images are unsupported. Demos that use images depend on the application's fallback behavior.

The relay handles display output and terminal replies. It does not forward PC keyboard input. For normal text, the [PTY line settings](https://man7.org/linux/man-pages/man3/termios.3.html) make new lines start in the first column. Programs that write binary data should put the PTY in raw mode.

To type directly in a serial monitor, use [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
