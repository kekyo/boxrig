# 在 ESP-WROVER-KIT 上显示 notcurses-demo

[English](../../en/platforms/wrover-notcurses.md) · [العربية](../../ar/platforms/wrover-notcurses.md) · [Español](../../es/platforms/wrover-notcurses.md) · [Français](../../fr/platforms/wrover-notcurses.md) · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · [日本語](../../ja/platforms/wrover-notcurses.md) · [한국어](../../ko/platforms/wrover-notcurses.md) · [Português](../../pt/platforms/wrover-notcurses.md) · [Русский](../../ru/platforms/wrover-notcurses.md) · 简体中文

在 Linux 上运行 [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md)，即可通过 USB 串口或 Wi-Fi 将其显示在 ESP-WROVER-KIT 的 LCD 上。PC 中继程序通过伪终端（PTY）启动演示，并将从 PTY 读取的字节序列原样发送给 ESP32。对字符和控制命令进行解析并在 LCD 上进行渲染的是 ESP32 上的 boxrig。当演示查询终端功能或光标位置时，ESP32 的响应会原样返回给 PTY。

文字的保留与终端的控制使用与 PC 版通用的 Unicode 单元格和 VT 控制。显示为每字符 4×8 像素，80 列×30 行。支持普通画面与替代画面的切换、同步更新、256 色以及 RGB 指定。LCD 的颜色为红色 5 位、绿色 6 位、蓝色 5 位。

本示例中使用的是[LovyanGFX用boxrig UI](./lovyangfx.md)的VT版。用于实物测试的ESP-WROVER-KIT是[已停产产品](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html)。在其他机型上使用时，请更改屏幕初始化处理和接线，并确认内存容量。小型日志终端也有8×13像素的Compact版。

## 在 YouTube 上对比实机画面

在无参数的情况下运行了 Ubuntu 标准软件包中包含的 `notcurses-demo`，并拍摄了通过 Wi-Fi 连接的 ESP-WROVER-KIT 的屏幕画面。通过对比有无将图像发送至终端的功能（Kitty graphics），可以观察同一场景下的显示会有怎样的差异。

| 有 Kitty graphics | 无 Kitty graphics |
| --- | --- |
| [![在 YouTube 上播放使用图像和文字绘制的演示](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![在 YouTube 上播放仅使用文字单元格绘制的演示](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## 准备

使用搭载 PSRAM 和 ILI9341 的 ESP-WROVER-KIT。由于 LCD 和 microSD 的检测引脚[共用 GPIO21](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)，请拔出 microSD 卡。

在 Linux 上准备 PlatformIO、GNU Make、C 编译器以及 notcurses-demo。在 Ubuntu 中，demo 包含在 `notcurses-bin` 中。请关闭串行监视器，并在仓库根目录下执行以下命令。端口名称可通过 `pio device list` 查看。对于双端口 FTDI，请选择 UART 端口。

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

中继程序不会添加头部或确认应答。指示恢复发送和停止发送的控制字符（XON 和 XOFF）也会原样转发。

## 在 ESP-IDF 中测试时

以下写入命令适用于 Arduino。如果不使用 Arduino，请同时拔掉 JP14，仅将写入命令替换为以下任一选项。

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

`wifi`的连接设置请以115,200 bps发送。为了获取待接收的数据量，示例中已启用[ESP-IDF的`CONFIG_LWIP_SO_RCVBUF`](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189)。`uart`在启动后会切换至2 Mbps。请使用无流控制的流程。RTS/CTS与microSD的测量示例适用于Arduino。

## 通过 Wi-Fi 连接

请准备支持 ESP32 的 2.4 GHz 无线 LAN。只要能从 PC 连接到 ESP32，PC 端使用有线连接也可以。演示会不进行认证或加密而接受 TCP 连接，请在可信的局域网内使用。标准 Wi-Fi 版无需进行电路板加工，也无需 SD 卡。

关闭基板电源，拔掉 USB 线缆，并拆下 JP14 的两个跳线。重新连接 USB 并开启电源，使用以下命令进行写入。

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

按下并松开 EN 键，当显示`Send SSID and password on two lines.` 时，请将网络名称（SSID）和密码各占一行发送。末尾为 LF 或 CRLF。ESP32 不会将输入内容发回，而是[将连接设置保留在 RAM 中](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html)。重启时请重新输入。

连接后，USB 上会显示中继的启动参数。请在另一个 shell 中，将以下示例中的地址替换为显示出的 IPv4 地址。使用第一个命令确认响应，然后使用下一个命令按默认顺序运行演示。

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

同时只能连接一台。演示输出和终端响应通过 TCP，USB 用于设置和诊断。PC 默认不限制发送间隔。在后续的串口示例中，将 `"$port"` 替换为 `--tcp "$board" 8023`，则即使在 Wi-Fi 环境下也能进行录制和播放。`--rtscts` 专用于串口。

## 通过 Wi-Fi 显示 Kitty 图像

要尝试使用图像的场景，请选择 [Kitty graphics 对应版](./lovyangfx.md#在-vt-版中显示图像)。使用与普通 Wi-Fi 版相同的接线，请执行以下命令。如果使用 ESP-IDF，请将烧录命令替换为 `pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`。

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

请按照[Wi-Fi的步骤](#通过-wi-fi-连接)进行连接，并在另一个 shell 中设置`board`上显示的地址。以下示例是一个船的图像会移动的`box`。固定了随机数种子，并将等待时间缩短为原来的 0.1 倍。省略最后的`b`即可运行默认的全部场景。

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

在运行结果列表中显示为`SKIPPED`的场景，是演示中省略了渲染的情况。例如[notcurses 3.0.7的DFSG版](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100)出于分发原因，已禁用`eagle`等6个场景。

解码图像并绘制到 LCD 的是 ESP32。图像保留与解码的上限均为 1 MiB，可注册 8 张图像，可配置 16 项。演示通过反复发送静态图像来表现动态效果。使用 Kitty 动画功能的示例为 `BoxrigGraphics`。

在 ESP-WROVER-KIT 上的显示属于技术演示。仅使用一张 320×240 像素的 RGBA 图像，传输时约为 400 KiB。也可以通过串口使用 `esp-wrover-kit-graphics-uart` 进行尝试。请使用移除了 JP14 的[无流控制的步骤](#不连接-jp14-的情况)。在 2 Mbps 下，仅发送一张图像就需要约 2 秒，为防止接收溢出，也会限制发送量。

## 通过串口连接

通信速率为 2 Mbps。数据设为 8 位、无校验，停止位设为 1 位。请根据电路板跳线端子 JP14 的连接方式，按照以下任一步骤进行写入。

### 在 JP14 上安装跳线时

在 ESP-WROVER-KIT v4.1 中，除了收发之外，还可以使用 RTS 和 CTS 信号线。在 ESP32 的接收跟不上时，来自 PC 的发送会停止。一旦有空闲，就会恢复发送。这就是硬件流控。

关闭基板电源并拔掉 USB 线缆，按与 [JP14 的照片](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg) 相同的方向安装 2 个跳线。JP2 的收发用跳线请保持原样。如 [电路图](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf) 所示，ESP32 的 CTS 为 GPIO13，RTS 为 GPIO15。由于 [与 JTAG 共用端子](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins)，JTAG 无法同时使用。

连接 USB 线缆并开启电源。由于 RTS 也用于 [自动复位](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html)，在此配置下，需通过按钮进入写入模式。请按住 BOOT 同时按下 EN 再松开，1 秒后松开 BOOT。

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

写入完成后，保持串行监视器关闭状态，仅按下 EN 然后松开。当黑色屏幕左上角出现光标时，请使用以下命令启动演示。

```sh
"$relay" "$port" --rtscts
```

指定 `--rtscts` 时，会在 PC 端不固定发送间隔地进行传输。在后续的演示、录制、播放示例中，也请在 `"$port"` 紧后加上 `--rtscts`。

### 不连接 JP14 的情况

若要按标准连线方式使用，则使用以下命令进行写入。

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

当黑色屏幕左上角出现光标后，请执行以下命令。

```sh
"$relay" "$port"
```

为避免渲染过程中出现接收溢出，来自 PC 的发送量默认约为每秒 80,000 字节。来自 ESP32 的响应即使在等待发送期间也会送达演示中。

## 选择演示

省略命令时，会执行 `notcurses-demo -c d`，并显示红色曲线扩散的 `dragon`。尝试其他演示时，请在 `--` 后指定命令。以下示例是绘制彩色网格的 `grid`。

```sh
"$relay" "$port" -- notcurses-demo -c g
```

即使结束中继，ESP32 上仍会保留画面和光标位置。若要从头开始，请在结束中继后按下 EN。

在每种配置中使用`--rate`时，可以在 1 到 200,000 字节范围内指定每秒的发送量。`--rate 0`是取消发送间隔调整的指定。如果因接收溢出等原因在 LCD 上显示`Terminal error`，请停止中继并复位基板。以下示例中将发送量降至每秒 40,000 字节。

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## 确认 ESP32 正在保持终端的状态

以下测试会初始化终端画面。当其他程序未使用该端口时，请执行与接线相匹配的命令。

| 连接 | 命令 |
|---|---|
| 连接 JP14 | `make check-wrover-uart-rtscts PORT="$port"` |
| 标准接线 | `make check-wrover-uart PORT="$port"` |

在启动中继之前，将 `ABCDE` 写入串口第 7 行第 14 列。ESP32 返回的光标位置为第 7 行第 19 列，字符大小为 4×8 像素，屏幕为 320×240 像素。接下来启动中继，仅查询光标位置。如果新启动的程序也返回第 7 行第 19 列，则此确认成功。

在连接 JP14 的情况下以及 Wi-Fi 版测试中，会连续地在改变写入位置的同时，查询光标位置 8,192 次。在每种配置下，也会发送包含未收录字符和组合字符的 3 种字符串。如果响应的内容和顺序全部一致，则视为成功。

## 比较 PC 版与终端的响应

请重置开发板，待光标出现后，请执行以下命令。使用 `--record` 记录 PTY 的输出，使用 `--replies` 记录来自 ESP32 的响应。请分别为保存路径指定新的文件名。

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

请准备好 [Linux 构建环境](../building.md)，将相同的 PTY 输出传给 PC 版 boxrig。若响应的所有字节均一致，程序就会显示 `PASS`。没有响应的记录无法进行比较。请在实际设备上检查 LCD 的显示效果。

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

在支持图像的版本中，对查询的响应会发生变化。请使用设置了相同图像容量的以下命令，对在支持图像的版本中获取的 2 个文件进行比对。

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

要将已记录的输出再次显示在 LCD 上，请先复位基板，然后执行以下命令。`--replay` 会按顺序发送字节序列，不会重现原始的时间间隔。

```sh
"$relay" "$port" --replay dragon.bin
```

## 测量 Wi-Fi 版的栈和堆

集成应用程序时的内存余量，可在用于测量的 Wi-Fi 版中确认。请使用与普通版相同的接线，执行以下命令。若要使用图像，请将环境名称更改为 `esp-wrover-kit-graphics-wifi-memory`。

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

请按照与普通 Wi-Fi 版相同的步骤连接到网络。由于要在启动后的首次连接时进行演示测试，本次将省略 `make check-wrover-tcp`。请在另一个 shell 中指定地址，并运行演示。

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

成功关闭 TCP 连接后，USB 上会显示以 `MEM` 开头的 4 行。每一行由测量时的时间点以及 10 个字节单位的数值组成。

| 数值顺序 | 测量对象 | 值的排列 |
| --- | --- | --- |
| 1～2 | 执行 Arduino 的 `setup()` 和 `loop()` 的任务栈 | 已分配量、从启动起至该时刻的最小可用容量 |
| 3～6 | 内部 RAM 的堆 | 已分配、空闲、最小空闲、可确保的最大连续区域 |
| 7～10 | 外部 RAM（PSRAM）的堆 | 与内部 RAM 相同的顺序 |

栈使用量的参考值是设定值减去[最小可用容量](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t)后的值。堆针对的是可按 1 字节单位访问的区域。[堆的最小可用容量](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t)是各区域最小值的总和。各区域达到最小值的时间可能不同。

要使用相同输入进行比较，请重启开发板，然后使用 `--replay` 播放相同的记录。如果已将 USB 输出保存为文件，则可以使用 `awk -f tests/performance/wrover/check-memory.awk usb.log` 来确认行顺序和可用空间的一致性。

### ESP-WROVER-KIT 上的测量示例

在 80 列×30 行的终端上，通过 Wi-Fi 播放了记录了 notcurses-demo 3.0.7 全 25 部分的 124,177,974 字节数据。在终端初始化和首次渲染时，堆的已分配容量在内部 RAM 中增加了 22,824 字节，在 PSRAM 中增加了 283,008 字节。

栈的设置量为 8,192 字节。在此测试中，最多使用了约 5,732 字节，剩余 2,460 字节空闲。表中的单位均为字节。

| 时间点 | 栈最小可用空间 | 内部 RAM 已分配 | 内部 RAM 可用空间 | 内部 RAM 最小可用空间 | 内部 RAM 最大连续区域 |
| --- | ---: | ---: | ---: | ---: | ---: |
| `lcd` LCD 初始化后 | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| `terminal` 终端首次渲染后 | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` 等待 TCP 连接 | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` 首次断开后 | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| 时间点 | 已分配 PSRAM | PSRAM 空闲 | PSRAM 最小空闲 | PSRAM 最大连续区域 |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

堆内存值包含 Wi-Fi 等整个固件所占用的部分。PlatformIO 报告的静态 RAM 在常规版中为 49,644 字节，在测试版中为 49,884 字节。由于所需量会因输入和应用程序配置而异，请也确认实际使用的数据。

### 图像支持版的测量示例

在 ESP-WROVER-KIT 上使用 Arduino ESP32 2.0.17 和 LovyanGFX 1.3.1，通过 Wi-Fi 进行了测量。使用图像的常规 Wi-Fi 版本，会在用于应用的闪存区域 1,310,720 字节中占用 1,298,545 字节。与不使用图像的情况相比增加了 107,736 字节，剩余 12,175 字节。添加功能时，请确认所使用设备的区域设置以及构建后的可用空间。

下表为用于测量的 Wi-Fi 版本，显示了启动后首次连接时向各输入发送数据的结果。可用空间表示启动后的最小值，单位为字节。栈的设置值为 8,192 字节。

| 输入 | 发送量（字节） | 所需时间 | 栈空闲 | 内部RAM空闲 | PSRAM空闲 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 仅 `box` | 4,992,790 | 16.69秒 | 2,524 | 162,468 | 3,866,983 |
| 上游版本的全部25个场景 | 188,150,277 | 501.81秒 | 2,492 | 160,796 | 3,043,703 |
| 全屏RGBA图像16张 | 6,568,476 | 12.91秒 | 5,964 | 164,112 | 3,289,479 |

在 notcurses-demo 3.0.7 中指定了 `-c -d 0.1`。在全部 25 个场景中，7,217 字节的终端响应与 PC 版一致，图像传输与控制共使用了 78,212,867 字节。由于也存在[视频发送张数会随执行速度而变化的场景](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10)，因此仅凭演示所需时间无法比较渲染速度。

在全屏测试中，我们无等待地发送了包含移动竖条的 320×240 像素未压缩图像。在 30 fps 录制下依次确认了 16 张图像，显示间隔的中位数为 0.80 秒，平均约为每秒 1.25 张。这包括通过 Wi-Fi 的传输、解码以及向 LCD 的渲染。在切换已注册图像或叠加较小图像时，传输量会发生变化。

### 当队列上限减小时

使用相同的记录，也在 `esp-wrover-kit-notcurses-wifi-memory-small` 上进行了测量。在此配置中，将 `BoxrigConfig::limits` 的控制字符串、超链接以及面向主机的数据各自设置为 1,024 字节。输出为 4,096 字节，发送至主机的事件和请求的上限为 4 条。两种配置均不保存回滚历史。

| 设置 | 到首次渲染为止的内部 RAM 增加量 | PSRAM 增加量 | 栈最小空闲 | 内部 RAM 最小空闲 | PSRAM 最小空闲 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 默认 | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| 小容量 | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

首次渲染之前的增量是 `terminal` 与 `lcd` 已分配容量的差值。在小容量情况下，内部 RAM 与 PSRAM 合计减少了 6,712 字节。两种配置下，7,186 字节的响应均与 PC 版一致。若将上限调小，可能会出现无法接收较长控制序列，或发送等待增加的情况。请在实际输入中确认响应。

## 通过 Wi-Fi 测量内置 microSD 的读取情况时

此测试为可选项。针对的是采用 [ESP-WROVER-KIT v4.1 的接线](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins)、已拆下电阻 R167 从而将卡检测线从 GPIO21 断开的电路板。对于未加工的电路板，请将插槽留空，并使用标准 Wi-Fi 版。

请将 JP14 的两个跳线全部拔下，不使用 JTAG，并根据所搭载的模块确认[GPIO12 与 GPIO13 的上拉条件](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html)。本示例中不修改 eFuse。

使用以下命令创建 4 MiB 的测量文件。请将 `build/tests/BOXRIG.BIN` 复制到 FAT 格式卡片的根目录。在电路板断电的情况下插入卡片。

```sh
make wrover-sd-sample
```

首先，请从将[SDMMC的4位传输](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html)上限设置为20 MHz的配置开始。通电后进行写入，并按照与标准Wi-Fi版相同的步骤进行连接。在保持USB显示器打开的状态下，于另一个shell中执行 `grid`。

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

USB 上会显示卡的设备名、传输宽度、设置上限以及驱动程序所选的时钟（`selected_khz`）。与 TCP 接收交替进行的测量共有两种。首先是每次 4 KiB、连续读取 1,024 次，其次是从不同位置每次读取 8 字节、共读取 4,096 次。当所有读取内容均一致时，会显示每种方式的实际速度、平均等待时间和最长等待时间，以及 `SD PASS errors=0`。如果输入较短，请继续执行演示。重新测量则需要重启。

在 20 MHz 处成功后，对于支持的卡，可将环境名改为 `esp-wrover-kit-notcurses-wifi-sd40`，然后进行相同的测量。即使将上限设为 40 MHz，所选时钟仍取决于卡。演示以只读方式打开测量文件，不会格式化卡。

## 显示范围

本演示不使用[VT版字形添加功能](./lovyangfx.md#添加字形)，而是以标准的 4×8 像素进行渲染。所准备的字形包括 ASCII、虚线、块字符和点阵图案。在 ASCII 中，可同时使用粗体和斜体。未收录的字符将替换为 `?`，全角字符的列宽则予以保持。图像对应版和 SD 测量版的内置字体也相同。不支持日文字形、表情符号以及复杂的字符排版。在不使用 Kitty 图像的配置下的显示，取决于程序端的替代表达方式。

本示例处理显示与终端响应。不转发 PC 键盘输入。在普通文本情况下，会按照[PTY 设置](https://man7.org/linux/man-pages/man3/termios.3.html)，在换行时回到行首。若要发送二进制数据，请在已启动的程序中将 PTY 切换为 raw 模式。

在普通串口监视器中输入字符时，请使用 [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino)。
