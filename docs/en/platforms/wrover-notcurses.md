# Run notcurses-demo on an ESP-WROVER-KIT display

Run [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) on Linux and display its output over USB on the ESP-WROVER-KIT. The PC relay starts the demo on a pseudoterminal (PTY) and forwards the bytes it reads from the PTY unchanged to the serial port. On the ESP32, boxrig interprets text and control sequences and draws the screen. When the demo queries terminal capabilities or the cursor position, the relay sends the ESP32's reply back to the PTY unchanged.

The example uses the same Unicode cells and VT interpreter as the desktop edition. It fits 80 columns and 30 rows on the LCD with 4×8 pixel cells. It supports primary and alternate screens, synchronized updates, 256 colors and RGB colors. The panel uses five bits of red, six of green and five of blue.

The [compact Arduino log terminal](./lovyangfx.md) still uses 8×13 pixel cells. Build the following example with PlatformIO from a repository checkout.

## Flash the board

Use an ESP-WROVER-KIT with PSRAM and the ILI9341 panel. Remove the microSD card because [GPIO21 serves both the LCD and card detection](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

Install PlatformIO, GNU Make, a C compiler and notcurses-demo on Linux. Ubuntu provides the demo in `notcurses-bin`. Close the serial monitor and run the following commands from the repository root. Use `pio device list` to find the UART port on the dual-port FTDI adapter.

```sh
port=/dev/ttyUSB1
git submodule update --init deps/utf8proc
make example-wrover-relay
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

## Run a demo

When a cursor appears in the upper left corner of the black screen, run the following command. The first demo, `dragon`, draws a growing red curve.

```sh
relay=build/examples/wrover-relay
"$relay" "$port"
```

The default command is `notcurses-demo -c d`. To try another demo, specify a command after `--`. This example draws a multicolored grid.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

The ESP32 keeps its screen and cursor position when the relay exits. Press the board's reset button to start over.

## Adjust the transfer rate

The serial port runs at 2 Mbps with eight data bits, no parity and one stop bit. The example uses just the transmit and receive signals available with the [default ESP-WROVER-KIT wiring](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html). The relay adds no headers or acknowledgments. Even the start and stop characters for software flow control (XON and XOFF) pass through unchanged.

To reduce the risk of overflowing the receive buffer during drawing, the PC sends about 80,000 bytes per second by default. Replies from the ESP32 can reach the demo between writes. At this rate, `grid` takes about 11 minutes to send roughly 50 MB.

Use `--rate` to set the number of bytes per second from 1 to 200,000. Use `--rate 0` to disable pacing. If the LCD shows `Terminal error` after a receive overflow or another error, stop the relay and reset the board. This example reduces the rate to 40,000 bytes per second.

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## Check that the ESP32 keeps terminal state

This check resets the terminal screen. Run it while the port is idle.

```sh
make check-wrover-uart PORT="$port"
```

Before starting the relay, the check writes `ABCDE` at row 7, column 14 directly over the serial port. The ESP32 reports a cursor at row 7, column 19, a 4×8 pixel cell and a 320×240 pixel display. The check then starts a new relay and queries only the cursor position. It prints `PASS` if the new program also receives row 7, column 19.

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
