# Run notcurses-demo on an ESP-WROVER-KIT display

Run [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) on Linux and display its output over USB on the ESP-WROVER-KIT. A relay starts the program on a pseudoterminal (PTY) and forwards the output unchanged. The ESP32 runs boxrig, interprets text and control sequences and answers terminal capability and cursor position queries.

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

When the LCD shows `Waiting for the host PTY relay...`, run the following command. The first demo, `dragon`, draws a growing red curve.

```sh
relay=build/examples/wrover-relay
"$relay" "$port"
```

The default command is `notcurses-demo -c d`. To try another demo, specify a command after `--`. This example draws a multicolored grid.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

The serial link runs at 2,000,000 bps. The relay waits for the ESP32 to process each packet before sending more data. The `grid` demo repeatedly changes colors across the screen. It produces about 50 MB of terminal output and takes several minutes to transfer. If you interrupt a transfer, reset the board before restarting the relay.

## Compare the same input on the PC

Use `--record` with a new file name to save terminal output, including text and control sequences. The `--replay` option sends the bytes in order without reproducing the original timing.

```sh
"$relay" "$port" --record dragon.bin -- notcurses-demo -c d
"$relay" "$port" --replay dragon.bin --verify > dragon.tsv
```

With `--verify`, the ESP32 reads the entire panel back after each packet that changes the display. This slows down playback. Verification data goes to standard output and byte counts go to standard error.

Prepare the [Linux build environment](../building.md), then replay the same recording on the PC. The desktop core uses the same 4×8 renderer on an in-memory display. The checker prints `PASS` when the screen checksums, reply lengths and reply checksums agree.

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin < dragon.tsv
```

## Display coverage

The renderer includes ASCII, box drawing, block elements and Braille patterns. Missing glyphs display as `?` and wide characters retain their column width. Japanese glyphs, emoji, complex text shaping and Kitty images are unsupported. Demos that use images depend on the application's fallback behavior.

The relay handles display output and terminal replies. It does not forward PC keyboard input. To type directly in a serial monitor, use [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
