# Run notcurses-demo on an ESP-WROVER-KIT display

Run [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) on Linux and display its output over USB on the ESP-WROVER-KIT. The PC relay starts the demo on a pseudoterminal (PTY) and forwards the bytes it reads from the PTY unchanged to the serial port. On the ESP32, boxrig interprets text and control sequences and draws the screen. When the demo queries terminal capabilities or the cursor position, the relay sends the ESP32's reply back to the PTY unchanged.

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

The serial port runs at 2 Mbps with eight data bits, no parity and one stop bit. The relay adds no headers or acknowledgments. Even the start and stop characters for software flow control (XON and XOFF) pass through unchanged.

Choose one of the following procedures according to the jumpers on header JP14.

## With both JP14 jumpers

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

## Without JP14 jumpers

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

In either configuration, use `--rate` to set the number of bytes per second from 1 to 200,000. Use `--rate 0` to disable pacing. If the LCD shows `Terminal error` after a receive overflow or another error, stop the relay and reset the board. This example reduces the rate to 40,000 bytes per second.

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

With JP14 connected, the test then writes to varying positions and queries the cursor 8,192 times. It prints `PASS` if all replies match in content and order.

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

## Display coverage

The renderer includes ASCII, box drawing, block elements and Braille patterns. Missing glyphs display as `?` and wide characters retain their column width. Japanese glyphs, emoji, complex text shaping and Kitty images are unsupported. Demos that use images depend on the application's fallback behavior.

The relay handles display output and terminal replies. It does not forward PC keyboard input. For normal text, the [PTY line settings](https://man7.org/linux/man-pages/man3/termios.3.html) make new lines start in the first column. Programs that write binary data should put the PTY in raw mode.

To type directly in a serial monitor, use [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
