# 开发时验证

[English](../../en/development/testing.md) · [العربية](../../ar/development/testing.md) · [Español](../../es/development/testing.md) · [Français](../../fr/development/testing.md) · [हिन्दी](../../hi/development/testing.md) · [日本語](../../ja/development/testing.md) · [한국어](../../ko/development/testing.md) · [Português](../../pt/development/testing.md) · [Русский](../../ru/development/testing.md) · 简体中文

面向修改了 boxrig 代码或公开示例的人员，说明如何确认解析结果、屏幕显示、输入以及从 SDK 进行使用的步骤。将在各自的测试中验证 core 的功能、UI 的显示与操作，以及与终端实现示例的连接。关于使用该库的应用程序的引入，请参阅[构建指南](../building.md)。

## 准备测试环境

请准备 C99 的 GCC、Make、Linux 的 GUI 开发包、MinGW 的 amd64/i686、Wine、Node.js 与 npm。进行 GUI 自动测试时，还需要根据目标选择相应的运行环境，例如 Xvfb、Weston、IBus 等。要构建 GTK 的 AT-SPI 测试，请准备一个能够通过 `pkg-config` 获取 `atspi-2` 和 `gobject-2.0` 的开发包。要运行 AT-SPI、Orca 测试，还需要 D-Bus 的无障碍服务、Xvfb、Orca 以及 `xdotool`。
在 Ubuntu 24.04 中，请准备好 `libatspi2.0-dev`、`libglib2.0-dev`、`at-spi2-core`、`dbus-daemon`、`orca`、`xvfb`、`xauth`、`xdotool`、`util-linux`、`bsdutils`。`dbus-run-session` 包含于 `dbus-daemon`，`setsid` 包含于 `util-linux`，在终端内启动 Orca 的 `script` 包含于 `bsdutils`。
具体的的构建依赖可在[构建与安装](../building.md)中确认，npm依赖可在[生成工具的package.json](../../../tools/codegen/package.json)和[Win32 P2的package.json](../../../tests/p2/win32/package.json)中确认。

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

如果没有所需的包，则记录名称以及无法运行的范围后进行引入。环境缺失不会导致测试失败。

## 不公开地尝试分发步骤

包含在整体测试中的 `make test-release` 需要 Bash、Git、jq、zip、unzip、sha256sum。会在临时仓库中测试标签判定、12点比对、分发失败以及重新执行。不会使用对 GitHub 的写入权限或私钥。

要在 Arduino CLI 和 PlatformIO 中测试面向嵌入式系统的草图，请运行 `make test-arduino-consumers`。

ESP-IDF 测试使用按照 [构建步骤](../building.md#生成分发用包) 生成的 ZIP。请将 ZIP 解压到临时仓库，并通过 Git 拉取 boxrig，以确认也能获取 LovyanGFX。请启用 ESP-IDF 开发环境，然后执行以下命令。

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

在 PlatformIO 中测试时，请将末尾的 `idf` 改为 `pio`。若改为 `examples`，则可在同一个 ZIP 中构建 ESP-WROVER-KIT 的四个示例。

## C/C++ 静态分析

整体测试包含由 Cppcheck 执行的静态分析。若要使用与 CI 相同的版本，请在 Ubuntu 24.04 上执行 `sudo apt install cppcheck`。

在 Linux 和 Win32 的 64 位配置下，会解析库（`src/`）和示例（`examples/`、`docs/ja/step-by-step/`）。如果存在错误、警告，或有关性能与可移植性的指正，测试将会失败。

如果有 Make 和 Cppcheck，就可以在仓库根目录下执行与 CI 相同的检查。

```sh
make test-cppcheck
```

## 运行完整测试

在仓库根目录下执行。

```sh
make -j1 test
```

由于包含 core、UI、渲染、各环境的组件、SDK、公开示例、生成工具等，因此需要一些时间。对于 native 目标，也会使用 ASan/UBSan。对于 Win32，则有一些需要在 Wine 中确认两种 ABI 的目标。为避免 GUI 和 Wine 的共享状态，请先使用顺序执行。

Windows 实机 的 P2 测试，在完成 [实机准备](#准备-windows-实机) 后，再通过 `make test-p2-win32` 单独执行。

在未配备无障碍总线的隔离环境中，仅限不需要连接辅助技术的 GTK 测试，才可以指定 `NO_AT_BRIDGE=1 GTK_A11Y=none`。`test-gtk3-atspi`、`test-gtk4-atspi`、`test-gtk3-orca`、`test-gtk4-orca` 在启动时会取消这些变量的设置，并连接到 D-Bus 无障碍服务。

若要仅确认 AT-SPI，请执行以下操作。Orca 测试除了 AT-SPI 之外，还会确认屏幕阅读器是否会朗读终端正文。

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## 按功能执行

在修改期间，请在相关的测试中复现问题，修改后请在相同条件下进行确认。最后，请运行整体测试。

| 对象 | 主要 target |
| --- | --- |
| 换行、按键、字符编码 | `test-terminal-newline`、`test-terminal-key-mapping`、`test-terminal-codec` |
| 字符编码转换钩子与分发SDK | `test-encoding-hooks`、`test-encoding-sdk`。使用实际外部转换器的测试需指定elder-terms的源码。[连接示例](../encoding-hooks.md#迁移现有连接) |
| core的功能选择、单元格的渲染、代码与堆大小、保存格式 | `test-core-features`、`test-embedded-log`、`test-checkpoint-builds`。[测量条件](../core-features.md#按配置划分的代码大小与内存占用) |
| 闪烁、装饰 | `test-text-blink`、`test-cursor-style`、`test-selection-style` |
| 背景、通知 | `test-background-layers`、`test-notification-dispatch`、`test-notification-samples` |
| GTK与IME | `test-ime-clause`、`test-gtk-ime-routing`、`test-gtk-ibus-direct` |
| fcitx 5 | `test-fcitx5`、`test-fcitx5-panels`、`test-fcitx5-auto` |
| fcitx 4 | `test-fcitx4`、`test-fcitx4-panels-core`、`test-fcitx4-panels-gtk`、`test-fcitx4-discovery` |
| Wayland 输入 | `test-wayland-input`、`test-wayland-candidates-startup` |
| 构建时的生成处理 | `test-codegen` |
| Win32 首次渲染的同步 | `test-win32-first-frame-fence`、`test-win32-sample-first-frame-fence` |

target 的依赖关系和运行条件由 [Makefile](../../../Makefile) 定义。请区分仅编译可执行文件的 target 与执行至启动的 target。

在实际守护进程测试中，会使用 Mozc 以及专用于测试的 D-Bus、显示服务器和配置目录。在将 4 系与 5 系分开的 Podman 环境中，可以确认 Debian 13、Ubuntu 24.04、Ubuntu 26.04 的收录包。不会共享主机的 IME 设置和用户词典。

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

第1个参数也可以指定`ubuntu2404`和`ubuntu2604`。结果位于`build/test-results/ime-distributions/`，其中会保存软件包版本、输入测试日志以及附属终端的图像和视频。4系将使用实际的4.2.9.9进行验证，在5系的测试中，也会确认选择4系兼容服务和AUTO。

## 查看 SDK 与文档中的使用示例

以下是从已安装的 SDK 构建使用示例的测试，以及提取 step-by-step 代码并执行的测试。旨在确认对应 README 简短摘录的完整示例，仅使用公开头文件和库即可使用。

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

SDK 测试会针对安装到临时前缀的公开头文件、库以及 pkg-config 来生成使用示例。仅在源代码树中的私有头文件恰好可见的情况下测试成功，是不够的。

UI 指南会让现有的提取器提取 Markdown 中的代码，并完成构建以及屏幕和输入的确认。[提取器](../../../tests/test_ui_guide.c)与[指南的 Makefile](../../ja/step-by-step/Makefile)是连接点。即使仅修改文档，若更改了被提取的代码或构建输入，也需要确认此连接。

## 检查 GUI、视频与实际设备

画面测试通过实际渲染期望的字符、颜色、图像、选择和坐标来进行确认。新建或更改主图像时，请由人员查看图像，确认其是否符合预期内容。

闪烁、IME 的确认与取消、候选项移动等，也包括时间方向上的行为。在现有的视频测试中，会确认 frame 的顺序与变化。不会将单张静态图像作为不存在闪烁或重复确认的证据。

## 确认LovyanGFX的渲染与输入输出

在 PC 上请执行 `make test-wrover-lcd test-lovyangfx test-lovyangfx-vt`。检查对象为Compact 版本中的 54 个屏幕的 RGB565 校验值与滚动顺序。VT 版本中的模拟 LCD 像素与双向字节序列。实际显色、传输过程中以及闪烁间隔，请在真实设备上一并确认。

在验证机上运行 `esp-wrover-kit-boxrig-check` 或 [ESP-IDF 的 `lcd`](../platforms/lovyangfx.md)，并以 115,200 bps 保存读取结果。请将前 54 条与 `tests/lovyangfx/demo.rgb565` 进行比较。LCD 视频会通过匹配画面四角来校正为 320×240 像素、每秒 30 帧。视频的终点为显示第 24 行后立即进入等待状态。Arduino 版本会自动重复，因此请在下一轮回到起始画面之前将其截断。

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

视频中的 `lines` 表示最底行编号发生变化的次数，`complete` 表示所需行的背景色均已按顺序排列的阶段数。请确认两者均为 24。`split_frames` 表示相邻编号看起来具有相同背景色的帧数。若不为 0，请对比该位置的前后内容，确认是否是在传输过程中拍摄的，还是显示一直异常直至下一阶段。

接下来请启动[Wi-Fi版VT终端](../platforms/wrover-notcurses.md#通过-wi-fi-连接)，并将显示出的IP地址指定为`HOST`。在闪烁测试中，请拍摄执行`blink.sh`之后的5秒钟。需检查正常闪烁与光标是否在相同时机切换，以及仅高速闪烁是否以较短间隔切换。

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

同步更新的测试请从使用 `prepare` 显示左侧方块处开始。开始拍摄约 1 秒后执行 `exercise`，总共录制 5 秒。更新过程中发送的中央方块是看不到的，更新结束后右侧方块才会出现。下一次更新是未发送结束指令即断开的测试。当终端的等待时间结束后，会回到左侧方块。

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### 检查回滚历史中的移动与选择

使用 `pio run -e esp-wrover-kit-scroll -t upload` 写入 [BoxrigScroll](../platforms/lovyangfx.md#尝试通过串行监视器进行操作)。启动后，请在可见第 11 行至第 25 行的状态下开始录制。以下脚本将测试回滚历史、普通选择、矩形选择、复制以及所选行数的上限。使用第一个命令检查实物设备的响应后，请停止录制，并使用已对齐 LCD 四角的视频来执行第二个命令。

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

在视频检测中，使用每秒30帧的视频，每14个显示阶段，都会核对全部15行的行号、选区以及滚动条。每个阶段都需要连续10帧或以上的匹配。仅在进入下一阶段时，才允许最多3帧的切换过程中的显示。

## 在 ESP-WROVER-KIT 上测量输入与渲染的时间

完成 [Wi-Fi版与相同基板的准备](../platforms/wrover-notcurses.md) 后，在拔下 JP14 和 microSD 卡的状态下使用。进行固定输入的播放时，无需连接无线 LAN。在以下示例中，通过 USB 将 7 种输入发送到基板，并测量从接收结束到最后一次 LCD 转送完成为止的处理时间。

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# 以 2000000 bps 确认 READY 后，在测量前关闭串口监视器。
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

要添加演示，请分别从各部分的开头录制 `grid.raw`、`view.raw`、`qrcode.raw`、`box.raw`、`dragon.raw`，并将保存目录指定为 `cases.sh` 的第二个参数。单条上限为 512 KiB。

在 `profile` 中，将相同固件下关闭详细测量（`off`）与开启详细测量（`on`）的情况视为一组，并交替更改其顺序。除第一组外，其余 5 组为统计对象。表中的时间均以微秒表示。

| 列 | 内容 |
| --- | --- |
| `median`、`min`、`max` | 关闭详细测量时的中位数、最小值、最大值 |
| `on` | 打开详细测量时的中位数 |
| `paired_delta` | 每组从 `on` 减去 `off` 所得差值的中位数 |

如果不包含详细测量，请将环境名替换为`esp-wrover-kit-replay`。`mode`列为`plain`的行是除首次之外的5次汇总结果。更换构建后，即使关闭测量，所需时间也可能发生变化。请将各处理的时间用于原因调查，并通过`plain`彼此之间以及使用普通 Wi-Fi 版重放相同记录的结果，来确认加速效果。

### 使用固定输入比较测量结果

对 ESP-WROVER-KIT 的 80 位×30 行 LCD 写入（40 MHz）进行了变更前（`35da31a`）与变更后（`3ff8c63`）的比较。输入均为每 4,096 字节提供相同的字节序列。表格为播放各演示开头时 `plain` 的中位数。不包含 USB 传输时间。

| 输入 | 字节数 | 变更前（ms） | 变更后（ms） | 缩短率 |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| 中位数总和 | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

对相同的 5 项进行详细测量后，渲染时统计到的单元格总数从 159,146 降至 90,507。发送到 LCD 的单元格数为 39,052，矩形数为 1,724，均无变化。包含逻辑行更新的输入解析后处理时间（`sync`）的中位数总和已从 505.255 ms 缩短至 211.534 ms。

若对不同构建的测量值进行相减，可能会高估测量处理的负载。例如，在优化前尝试绘制横线或点阵的 `rules`，`plain` 模式下耗时 242.767 ms。在包含详细测量的同一固件中，`off` 模式下为 313.285 ms，`on` 模式下为 313.438 ms。各组差值的中位数为 0.159 ms。

### 通过 Wi-Fi 播放相同记录

在[常规 Wi-Fi 版](../platforms/wrover-notcurses.md)中，播放了录制了 notcurses-demo 3.0.7 全 25 部分的 124,177,974 字节内容。计时从在 PC 上启动中继时开始。播放后，查询了终端的状态与光标位置，并测量了直到收到最后一个响应所花费的时间。每次都重新启动了基板，并按组交换了测试顺序。第一组使用的是变更前的版本。

| 组成 | 第1次（秒） | 第2次（秒） | 第3次（秒） | 中位数（秒） | 中位数下的有效速度 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 变更前 | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| 变更后 | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

以中位数为基准缩短了 47.701 秒（11.9%），有效速度提升了 13.6%。有效速度是将输入字节数除以所需时间所得的值。包含 TCP 通信、终端处理以及向 LCD 的渲染。变更后的最短值与最长值相差 20.175 秒，包含通信的测量结果仍存在波动。

6次全部的重放中，响应数据 7,186 字节均与 PC 版一致，重放后的光标位于第 30 行第 1 列。修改后运行演示本体时，全部 25 个部分也都完整跑完了。由于演示生成的数据量每次运行都会发生变化，请使用相同的记录来进行速度比较。

## 准备 Windows 实机

准备一台 Windows 11 的 amd64 电脑，以及用于测试的 GPU 和显示器。在屏幕与输入测试中，让用户登录本地控制台，并解除桌面锁定。请在该交互式桌面上启动 agent。确认物理屏幕时，不使用 Windows 服务或专用于 RDP 的会话。

在控制器和实体设备上均使用 agent-rover 0.11.0。默认连接节为 `win11`。[Win32 P2 的依赖设置](../../../tests/p2/win32/package.json) 将连接目标设置为不在版本管理之外的 `.agent-rover`。

```ini
[win11]
windows-test.example.invalid=<access-token>
```

SDK会先查找工作目录，如果没有文件或目标节，则会检查主目录。通过 npm 运行的 P2 的工作目录是 `tests/p2/win32/`。连接设置的详细信息见 agent-rover 的官方说明。[连接设置文件](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#接続設定ファイル) 默认端口为 39397，通信正文不加密。请使用限制了连接来源的 LAN、VPN 等，并且不要将 token 包含在日志或屏幕录制中。[agent-rover 的通信方式](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#特徴)

记录操作系统构建、GPU、驱动、屏幕缩放比例、所使用的字体和 IME，并确认目标窗口处于前台以及实际输入目标。准备完成后，在仓库根目录下执行。

```sh
make test-p2-win32
```

如果实物设备正在使用中，则会等待连接。测试主体结束后，回收所拥有的 process 和临时区域，恢复已更改的屏幕、focus、pointer 和设置，然后释放连接。对于因断开连接或锁定屏幕而无法确认的项目，请连同原因一并记录。请将 Wine、真实 Windows 和 GPU 实物设备的结果分开记录。

## 记录失败与未执行

结果中会保留目标提交、命令、环境、退出码、日志、PASS/FAIL/SKIP 以及原因。首次失败和重新执行成功都会一并保留，不会仅凭重新执行就判定已消除不稳定行为。

我们会分别排查编译器警告、运行时环境警告以及故障注入所期望得到的诊断信息。我们会确认失败是由计划变更引起的，还是源于现有实现或运行环境的问题。如有必要，则会回到原计划。我们不会根据模拟环境的测试成功，来推断在未连接的外部服务或未使用的操作系统上的成功。

[文档目录](../index.md)
