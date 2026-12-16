# Testing during development

English · [العربية](../../ar/development/testing.md) · [Español](../../es/development/testing.md) · [Français](../../fr/development/testing.md) · [हिन्दी](../../hi/development/testing.md) · [日本語](../../ja/development/testing.md) · [한국어](../../ko/development/testing.md) · [Português](../../pt/development/testing.md) · [Русский](../../ru/development/testing.md) · [简体中文](../../zh-CN/development/testing.md)

This guide explains how to check parsing, display, input, and SDK usage after changing boxrig code or public examples.
The tests cover core features, UI display and interaction, and integration into the terminal implementation examples.
For getting started with an application that uses the library, see the [build guide](../building.md).

## Prepare a test environment

Prepare a C99 GCC compiler, Make, Linux GUI development packages, MinGW amd64/i686, Wine, Node.js, and npm.
GUI automation also requires the runtime appropriate to each target, such as Xvfb, Weston, and IBus.
Building the GTK AT-SPI tests requires development packages that make `atspi-2` and `gobject-2.0` available through `pkg-config`. Running the AT-SPI and Orca tests also requires the D-Bus accessibility service, Xvfb, Orca, and `xdotool`.
On Ubuntu 24.04, install `libatspi2.0-dev`, `libglib2.0-dev`, `at-spi2-core`, `dbus-daemon`, `orca`, `xvfb`, `xauth`, `xdotool`, `util-linux`, and `bsdutils`. `dbus-daemon` provides `dbus-run-session`, `util-linux` provides `setsid`, and `bsdutils` provides `script`, used to launch Orca in a terminal.
See [Building and installing](../building.md) for build dependencies, and the [code generation package.json](../../../tools/codegen/package.json) and [Win32 P2 package.json](../../../tests/p2/win32/package.json) for npm dependencies.

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

If packages are missing, record their names and the tests that cannot run, then install them.
An unavailable environment does not count as a passing test.

## Test the release process locally

The full suite includes `make test-release`, which requires Bash, Git, jq, zip, unzip, and sha256sum. It checks tag eligibility, all 12 attachments, and recovery from interrupted releases using temporary repositories. It needs no GitHub write access or private key.

Run `make test-arduino-consumers` to compile the sketches with Arduino CLI and PlatformIO.

For ESP-IDF tests, build the ZIP using the [packaging instructions](../building.md#build-distribution-packages). The tests extract the ZIP into a temporary repository and verify that adding boxrig as a Git dependency also pulls in LovyanGFX. Activate the ESP-IDF environment and run the following commands.

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

Replace `idf` with `pio` to test the same configurations with PlatformIO. Use `examples` to build the four ESP-WROVER-KIT examples with the same ZIP.

## C/C++ static analysis

The full test suite includes Cppcheck. To use the same version as CI, run `sudo apt install cppcheck` on Ubuntu 24.04.

Cppcheck analyzes the libraries in `src/` and the examples in `examples/` and `docs/ja/step-by-step/` using separate 64-bit Linux and Windows configurations. Errors, warnings, performance findings, and portability findings fail the test.

To run the analysis with just Make and Cppcheck, use the same command as CI from the repository root.

```sh
make test-cppcheck
```

## Run the full suite

Run from the repository root.

```sh
make -j1 test
```

This takes time because it includes core, UI, rendering, platform components, SDKs, public examples, and code generation tools.
Native targets also use ASan/UBSan, and some Win32 targets test both ABIs through Wine.
Start with sequential execution to avoid shared GUI and Wine state.

Run physical Windows P2 tests separately with `make test-p2-win32` after [preparing the machine](#prepare-a-physical-windows-machine).

In an isolated environment without an accessibility bus, set `NO_AT_BRIDGE=1 GTK_A11Y=none` only for GTK tests that do not require an assistive-technology connection.
`test-gtk3-atspi`, `test-gtk4-atspi`, `test-gtk3-orca`, and `test-gtk4-orca` clear these variables before startup and connect to the D-Bus accessibility service.

Run the following commands for AT-SPI alone. The Orca tests additionally verify that the screen reader generates speech from the terminal text.

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## Run tests by feature

During a fix, reproduce the problem with related tests and check the same conditions after the change.
Run the full suite at the end.

| Area | Main targets |
| --- | --- |
| Newlines, keys, encodings | `test-terminal-newline`, `test-terminal-key-mapping`, `test-terminal-codec` |
| Encoding hooks and installed SDKs | `test-encoding-hooks`, `test-encoding-sdk`. The external converter test takes an elder-terms source checkout. [Integration example](../encoding-hooks.md#migrate-an-existing-connection) |
| Core feature selection, rendering, code and heap sizes, and checkpoint format | `test-core-features`, `test-embedded-log`, `test-checkpoint-builds`. [Measurement conditions](../core-features.md#compare-code-size-and-memory-use) |
| Blinking and decorations | `test-text-blink`, `test-cursor-style`, `test-selection-style` |
| Backgrounds and notifications | `test-background-layers`, `test-notification-dispatch`, `test-notification-samples` |
| GTK and IME | `test-ime-clause`, `test-gtk-ime-routing`, `test-gtk-ibus-direct` |
| Fcitx 5 | `test-fcitx5`, `test-fcitx5-panels`, `test-fcitx5-auto` |
| Fcitx 4 | `test-fcitx4`, `test-fcitx4-panels-core`, `test-fcitx4-panels-gtk`, `test-fcitx4-discovery` |
| Wayland input | `test-wayland-input`, `test-wayland-candidates-startup` |
| Build-time code generation | `test-codegen` |
| Win32 first-frame synchronization | `test-win32-first-frame-fence`, `test-win32-sample-first-frame-fence` |

The [Makefile](../../../Makefile) defines target dependencies and execution conditions.
Distinguish targets that only compile an executable from targets that run it.

Real-daemon tests use Mozc with private D-Bus, display servers, and configuration directories.
Separate Podman environments for 4 and 5 test the packaged versions from Debian 13, Ubuntu 24.04, and Ubuntu 26.04.
They do not share the host's IME settings or user dictionary.

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

The first argument also accepts `ubuntu2404` and `ubuntu2604`.
Results under `build/test-results/ime-distributions/` include package versions, input-test logs, and images and videos of the sample terminal.
Generation 4 is tested with a real 4.2.9.9 daemon; generation 5 tests also cover its 4 compatibility service and AUTO selection.

## Check SDK and documentation examples

The following tests build examples from installed SDKs and extract and run step-by-step code.
They check that the complete examples corresponding to short README excerpts work with public headers and libraries alone.

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

SDK tests build examples from public headers, libraries, and pkg-config files installed in a temporary prefix.
Success that accidentally depends on visible private source-tree headers is insufficient.

For the UI guide, the existing extractor takes code from Markdown, followed by compilation and display/input checks.
The [extractor](../../../tests/test_ui_guide.c) and shared [guide Makefile](../../ja/step-by-step/Makefile) are the integration points.
Even for documentation-only changes, check this connection if extracted code or build inputs change.

## Check GUI, video, and physical machines

Screen tests actually render and check expected characters, colors, images, selections, and coordinates.
When adding or changing a reference image, inspect it visually to confirm that it represents the intended result.

Blinking, IME commits and cancellation, and candidate movement also require temporal checks.
Existing video tests verify frame order and changes.
A single still image is not evidence of an absence of flicker or duplicate commits.

## Check LovyanGFX rendering and I/O

Run `make test-wrover-lcd test-lovyangfx test-lovyangfx-vt` on the host. The Compact checks cover 54 RGB565 screen hashes and scrolling order. VT tests check pixels on a memory display and byte streams in both directions. Check panel colors, intermediate frames and blink timing on hardware too.

Run `esp-wrover-kit-boxrig-check` or [ESP-IDF's `lcd` example](../platforms/lovyangfx.md) on the test board. Save the readbacks at 115,200 bps and compare the first 54 against `tests/lovyangfx/demo.rgb565`. Align the four display corners and convert the video to 320×240 at 30 fps. End the recording during the pause after line 24. The Arduino example repeats automatically, so trim the recording before the next cycle clears the screen.

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

The video check reports the number of bottom-row changes in `lines` and the number of states with all expected row colors in order in `complete`. Both must reach 24. The `split_frames` count records adjacent numbers with the same apparent background color. If nonzero, inspect neighboring frames to distinguish a captured transition from an error that persists until the next update.

Start the [Wi-Fi VT example](../platforms/wrover-notcurses.md#connect-over-wi-fi) and set `HOST` to the printed IP address. Record five seconds after running `blink.sh`. The test checks that slow blink and cursor blink switch together while rapid blink switches more frequently.

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

For synchronized output, use `prepare` to show the left square. Start a five-second recording and run `exercise` about one second into it. The intermediate center square must stay hidden. The right square appears when the first batch ends. The next batch omits the closing sequence and disconnects. The left square must reappear when the terminal timeout expires.

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### Check history navigation and selection

Upload [BoxrigScroll](../platforms/lovyangfx.md#try-the-serial-controls) with `pio run -e esp-wrover-kit-scroll -t upload`. Start recording once rows 11 through 25 are visible. The script exercises navigation, linear and rectangular selection, copying and the selection row limit. Stop recording when the first command completes its serial checks. Align the four corners of the LCD in the video before running the second command.

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

At 30 frames per second the video check compares all 15 line numbers, the highlight and the scrollbar at each of 14 stages. Each stage must match for at least 10 consecutive frames. The check allows up to three partial frames only at a transition to the next stage.

## Measure input and drawing on the ESP-WROVER-KIT

Follow the [Wi-Fi board setup](../platforms/wrover-notcurses.md), with both JP14 jumpers and the microSD card removed. Fixed replay works offline. These commands send seven inputs over USB. Timing starts after the board receives each input and includes the last LCD transfer.

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# Wait for READY at 2000000 bps and close the serial monitor before measuring.
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

To add demo scenes, record `grid.raw`, `view.raw`, `qrcode.raw`, `box.raw` and `dragon.raw` separately from the start of each part. Pass their directory as the second argument to `cases.sh`. The limit is 512 KiB per replay input.

The `profile` firmware pairs a run with probes disabled (`off`) and a run with probes enabled (`on`), reversing the order on each pair. The report discards the warm-up pair. It shows the median, minimum and maximum of the five remaining runs with probes disabled. The `on` column gives the median with probes enabled. The `paired_delta` column gives the median of the five individual differences, each computed as `on` minus `off`. All times are in microseconds.

Use `esp-wrover-kit-replay` to omit the probes entirely. Rows with `plain` in the `mode` column summarize five runs after warm-up. Elapsed time can differ across builds even with probes disabled. Use stage timings to investigate costs. Check improvements by comparing `plain` runs and replaying the same recording on the regular Wi-Fi firmware.

### Compare fixed inputs

We compared `35da31a` with `3ff8c63` on an ESP-WROVER-KIT at 80 columns by 30 rows with a 40 MHz LCD write clock. Both versions consumed identical bytes in chunks of 4,096. The table shows median `plain` times for the opening of each demo, excluding USB transfer time.

| Input | Bytes | Before (ms) | After (ms) | Time saved |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| Sum of medians | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

With probes enabled, the renderer examined 90,507 cells across the five inputs, down from 159,146. Both versions sent 39,052 cells in 1,724 rectangles. The sum of median times for work after parsing, including logical line updates (`sync`), fell from 505.255 ms to 211.534 ms.

Subtracting measurements from different builds can overstate probe overhead. Before optimization, the `rules` case with line drawing and Braille took 242.767 ms in `plain`. With both modes in one firmware image, it took 313.285 ms with probes `off` and 313.438 ms with probes `on`. The median paired difference was 0.159 ms.

### Replay the same recording over Wi-Fi

We replayed a 124,177,974-byte recording of all 25 parts of notcurses-demo 3.0.7 on the [standard Wi-Fi firmware](../platforms/wrover-notcurses.md). Timing began when the PC started the relay and ended when it received the last reply to the status and cursor position queries sent after replay. We rebooted before each run and alternated the order of the three pairs, starting with the older version.

| Version | Run 1 (s) | Run 2 (s) | Run 3 (s) | Median (s) | Throughput at median time |
| --- | ---: | ---: | ---: | ---: | ---: |
| Before | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| After | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

Median time fell by 47.701 seconds (11.9%), and throughput rose by 13.6%. Throughput is the number of input bytes divided by elapsed time, including TCP, terminal processing and drawing on the LCD. The fastest and slowest runs after optimization differed by 20.175 seconds. Timing over the network still varies.

All six runs matched the PC's 7,186 reply bytes during playback and ended with the cursor at row 30, column 1. A live demo on the updated firmware also completed all 25 parts. Use the same recording for speed comparisons because the demo generates a different amount of data on each run.

## Prepare a physical Windows machine

Prepare an amd64 Windows 11 PC with the GPU and monitor used for testing.
For display and input tests, sign in to the local console and unlock the desktop.
Run the agent on that interactive desktop.
Do not use a Windows service or an RDP-only session to verify the physical display.

Use agent-rover 0.11.0 on both the controller and the physical machine. The default connection section is `win11`. [Win32 P2 dependencies](../../../tests/p2/win32/package.json)
Configure the endpoint in an untracked `.agent-rover` file.

```ini
[win11]
windows-test.example.invalid=<access-token>
```

The SDK searches the working directory first, then the home directory if the file or requested section is absent.
P2 tests run through npm have `tests/p2/win32/` as their working directory.
The agent-rover guide describes how to configure the connection. [Connection configuration](https://github.com/kekyo/agent-rover/blob/0.11.0/README.md#connection-configuration)
The default port is 39397, and protocol messages are not encrypted.
Use an access-controlled LAN or VPN and keep tokens out of logs and screen recordings. [agent-rover transport](https://github.com/kekyo/agent-rover/blob/0.11.0/README.md#features)

Record the OS build, GPU and driver, display scaling, font, and IME, and check that the target window is in the foreground and receives input.
After preparation, run from the repository root.

```sh
make test-p2-win32
```

Wait for a connection if the physical machine is in use.
Once the tests finish, clean up owned processes and temporary files, restore changed screen, focus, pointer, and settings state, and release the connection.
Record any checks prevented by disconnection or desktop locking, along with their reasons.
Record Wine, real-Windows, and physical-GPU results separately.

## Record failures and untested conditions

Record the target commit, command, environment, exit code, logs, PASS/FAIL/SKIP, and reasons.
Keep both an initial failure and a successful rerun; a rerun alone does not establish that instability is resolved.

Investigate compiler warnings, runtime environment warnings, and expected fault-injection diagnostics separately.
Determine whether a failure comes from the planned change, existing implementation, or environment, and revisit the plan when needed.
Do not infer success with unconnected external services or unused OS versions from tests using simulated environments.

[Documentation index](../index.md)
