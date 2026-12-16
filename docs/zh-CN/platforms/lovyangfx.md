# 在LovyanGFX的屏幕上显示boxrig的终端

[English](../../en/platforms/lovyangfx.md) · [العربية](../../ar/platforms/lovyangfx.md) · [Español](../../es/platforms/lovyangfx.md) · [Français](../../fr/platforms/lovyangfx.md) · [हिन्दी](../../hi/platforms/lovyangfx.md) · [日本語](../../ja/platforms/lovyangfx.md) · [한국어](../../ko/platforms/lovyangfx.md) · [Português](../../pt/platforms/lovyangfx.md) · [Русский](../../ru/platforms/lovyangfx.md) · 简体中文

boxrig UI 会在应用程序已初始化的 [LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1) 屏幕上显示终端。Arduino 和 ESP-IDF 均可使用相同的渲染 API。显示日志时请选择 Compact 版。对于与应用进行双向通信的终端，请选择 VT 版。

| 用途 | 紧凑版 | VT版 |
| --- | --- | --- |
| 显示 | 可打印 ASCII、16 色 | UTF-8、256 色与 RGB 指定、字符装饰、替代画面 |
| 标准单单元格 | 8×13 像素 | 4×8 像素。初始化时可更改 |
| 320×240 像素时 | 40 列×18 行。下端 6 像素位于显示区域之外 | 80 列×30 行 |
| 输入输出 | 日志写入、光标控制、清除 | 终端响应、按键、粘贴、焦点、鼠标 |
| Arduino 用设置 | 默认值 | `BOXRIG_VT=1` |
| 草图示例 | `BoxrigWrover` | `BoxrigVT`、[`BoxrigScroll`](#尝试通过串行监视器进行操作)、`BoxrigGraphics` |

无论采用哪种配置，都使用`#include <boxrig.h>`。由于会与草图一起编译源代码，因此可以在使用同一库的同时，为每个项目选择功能。若要使用[Kitty graphics](#在-vt-版中显示图像)，请同时启用 VT 和图像处理。

Compact版会逐个用`?`显示ASCII以外的符号位置。VT版会解析组合字符和全角字符的宽度。内置字体包含ASCII、虚线、块状以及点字图案。所需的字形可从应用程序中添加。

## 准备画面

将 `lgfx::LGFXBase` 可用的设备或已创建的内存画面（`LGFX_Sprite`）传递给渲染目标。请按照[LovyanGFX的设置示例](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino)设置连线、面板、通信速度、旋转和背光。画面的初始化与生命周期由应用程序管理。

示例中的 `WroverKit.h` 专用于实际设备测试所使用的 ESP-WROVER-KIT。该开发板已[停止生产](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html)。boxrig 并不推荐购买特定型号。对于您手头的型号，请替换屏幕初始化处理。

在验证机上，用于切换 LCD 数据与命令的 GPIO21 会与 [microSD 检测引脚共用](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html)。请在拔出卡后再启动。启动时若 GPIO21 为 LOW，示例将停止初始化。

## 在 Arduino IDE 中运行示例

1. 在板卡管理器中准备目标板卡的开发环境。
2. 在库管理器中注册后，搜索`boxrig`，并连同其依赖的LovyanGFX一起安装。若手动引入，请准备LovyanGFX 1.3.1及以上版本，从[boxrig的发布](https://github.com/kekyo/boxrig/releases)获取`boxrig-<version>-arduino.zip`，然后在“草图”→“包含库”→“安装ZIP格式库”中选择该文件。
3. 从“文件”→“示例草图”中打开 `BoxrigWrover`、`BoxrigVT` 或 `BoxrigGraphics` 中的任意一个，确认屏幕设置后进行写入。
4. `BoxrigGraphics` 启动后会显示风景和动画。在其他两个示例中，会将串行监视器设置为 115,200 bps，行尾设置为 CR 和 LF，并发送 `Hello boxrig`。字符会出现在 LCD 的光标位置。`BoxrigVT` 的启动画面也会显示添加了字形的 `é` 和 `字`。

在 ESP32 上，将编译器参数写入与 Sketch 同一文件夹中的 `build_opt.h`。Compact 不需要设置。如果仅使用 VT，则使用第 1 行。如果也要显示图像，则使用这两行。每个 Sketch 示例均已附带所需的设置。

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[在 Arduino 中，由于需要分别编译草图和库](https://docs.arduino.cc/arduino-cli/sketch-build-process/)，因此仅写在 `.ino` 中的 `#define` 无法传递给库。将 `build_opt.h` 应用于 C 和 C++ 两者，是[Espressif 板载环境](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt)的一项功能。在其他环境中，请通过以下 PlatformIO 配置等方式，将相同的值传递给整个项目。

## 在 PlatformIO 中使用

在 Arduino 环境中，通过 [`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html) 选择库，通过 `build_flags` 选择功能。以下是在发布到 PlatformIO Registry 后使用支持图像的 VT 的示例。请根据目标开发板更改 `board`。PlatformIO 也会获取 LovyanGFX。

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

使用 ZIP 时，请将其保存为项目根目录下的 `boxrig.zip`，并将相应配置改为 `lib_deps = file://boxrig.zip`。使用 Compact 时省略 `build_flags`。使用不带图像功能的 VT 时，只需指定 `-DBOXRIG_VT=1`。要使用示例草图，请将 `.ino` 和头文件复制到 `src/`，然后执行 `pio run -e console -t upload`。

## 从 ESP-IDF 使用

无需 Arduino。在应用程序的 `main/idf_component.yml` 中，指定所需版本的标签。[IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies) 会获取 boxrig 和 LovyanGFX 1.3.1，并将已解析的提交记录到 `dependencies.lock` 中。

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

如果新增了清单文件，请执行 `idf.py reconfigure`。默认为 Compact。请在 `idf.py menuconfig` 的“Component config”→“boxrig”中选择 VT 和图像，然后执行 `idf.py build`。在首次构建之前，也可以通过 [`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults) 进行指定。

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

在 PlatformIO 的 ESP-IDF 环境中，使用 `[platformio]` 指定 `src_dir = main`，并在目标环境中选择 `framework = espidf`。可以使用相同的 manifest 和配置文件。无需在 `lib_deps` 中添加 LovyanGFX。

在仓库根目录下执行以下命令，即可构建用于验证机的[PlatformIO项目](https://docs.platformio.org/en/latest/frameworks/espidf.html)。进行写入时，请选择一个想要运行的环境，并添加`-t upload`。

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

`lcd`在Compact版中依次显示54个画面，并以115,200 bps输出读取回来的结果。`uart`是一个2 Mbps、无流控制的VT终端。`wifi`是一个从USB接收连接配置、并在TCP的8023端口上监听的VT终端。在验证机上，两者均会拔掉JP14。通信步骤请参考[notcurses-demo的示例](https://github.com/kekyo/boxrig/blob/main/docs/ja/platforms/wrover-notcurses.md)。

## 创建终端

以下示例在 Compact 版中会将屏幕上部的 26 像素保留为其他显示内容。在 Arduino 中也可以使用 `Print` 的 `print()` 和 `println()`。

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

`write(data, length)` 的返回值是已处理的字节数。即使 UTF-8 或控制序列被拆分为多次写入，也会继续进行解析。可通过 `columns()` 和 `rows()` 获取已确定的字符数和行数。

| `BoxrigConfig` 的项 | 默认值 | 行为 |
| --- | --- | --- |
| `x`、`y` | 0、0 | 以像素指定旋转后距屏幕左上角的距离。 |
| `columns`、`rows` | 0、0 | 0 项使用可容纳于剩余宽度或高度的字符数。不会重绘小数像素。 |
| `dma` | `true` | 即使在 DMA 传输期间也向另一个行缓冲区进行渲染。若为 `false`，则使用一个缓冲区进行同步传输。 |
| `mergeGap` | Compact 为 0，VT 为 1 | 指定在将同一行的变更位置合并发送时，允许夹在其中的未变更单元格的上限。 |
| `cellWidth`、`cellHeight` | 4、8 | 在 VT 版中，以像素为单位指定一个单元格的宽度和高度。两者均须大于或等于 1。 |

例如，在更新第1位和第3位时，若 `mergeGap = 0`，则传输共2次。若 `mergeGap = 1`，则包括第2位在内，共传输1次。在添加了字形以及单元格尺寸非标准的情况下，由于需要逐行重新绘制变更范围，因此不使用 `mergeGap`。

## 重绘与内存

`draw()`会将更改反映到屏幕上，并在传输完成后返回。请按顺序访问屏幕和终端。当其他处理在同一区域绘制时，请在`invalidate()`之后调用`draw()`。若要旋转屏幕或更改终端大小，请使用`end()`释放终端后再重新创建。重新创建后，显示内容将恢复为初始状态。

| `begin()`的返回值 | 含义 |
| --- | --- |
| `BOXRIG_STATUS_OK` | 终端可用。 |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | 请确认显示范围、单元格尺寸和容量的指定。 |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | 内存不足。 |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | 指定大小已超过可处理的上限。 |
| `BOXRIG_STATUS_BUSY` | 已经创建了终端。 |

在 Compact 版的 40 位×18 行中，单元格和渲染缓存各为 1,440 字节。RGB565 的行缓冲区中，每个占用位数×单元格宽度×单元格高度×2 字节。Compact 版的 40 位则为 8,320 字节，VT 版的标准 80 位则为 5,120 字节。此外，还需要终端的管理信息和 LovyanGFX 的内存。如果内存不足，请指定 `config.dma = false`，或减少位数。

在 VT 版中，可通过 `BoxrigConfig::limits` 调整以下上限。实际预留的量会因输入而异。

| 项目 | 默认值 | 用途 |
| --- | ---: | --- |
| `scrollbackRows` | 0行 | 普通画面的滚动回滚历史 |
| `controlStringBytes` | 4,096字节，支持图像版本为5,122字节 | 1条控制字符串 |
| `outputBytes` | 16,384字节 | 终端响应与输入事件的总和 |
| `hyperlinkBytes` | 4,096字节 | 链接目标与标识符的总和 |
| `hostItems`、`hostPayloadBytes` | 16项，4,096字节 | 传递给应用程序的事件与请求 |
| `clipboardBytes` | 0字节 | 剪贴板操作1条 |
| `notificationBytes`、`pendingNotifications` | 0字节、0条 | 通知1条的数据与未完成通知数 |

回滚历史、剪贴板和通知默认为 0，即处于禁用状态。请同时设置通知的 2 个项。对于表格中的其他项，请指定正值。输出上限应设置为足以容纳一条响应或一次输入的大小。回滚历史压缩、检查点等功能是在用于嵌入的构建中省略的，即使增加容量也无法使用。

## 在 VT 版中显示图像

使用[Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/)时，可以向终端发送RGB、RGBA、PNG图像。支持图像的注册与显示、删除、重叠顺序、透明度、缩放、裁剪、相对定位、使用Unicode替代字符的定位以及动画。请使用直接将数据发送至终端的方式。也支持zlib压缩。引用主机文件或共享内存的传输无效。

集成版的 `boxrig/examples/BoxrigGraphics` 中收录了独立演示。无需外部字体、SD 卡和网络。右上会出现水蓝色标记，中央会出现放大两倍的风景，右下会出现在红色、绿色、蓝色之间切换的长方形。在 ESP-WROVER-KIT 上的显示属于技术演示。视频的播放速度会受到传输量及设备性能的影响。

若要从仓库尝试，请使用以下命令获取所需的库，并构建要使用的环境。

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

在 Arduino 中，指定 `BOXRIG_VT=1` 和 `BOXRIG_KITTY_GRAPHICS=1`。在 ESP-IDF 中，使用 `CONFIG_BOXRIG_VT=y` 和 `CONFIG_BOXRIG_KITTY_GRAPHICS=y`。

即使在支持图像的版本中，与图像相关的 6 项默认值也都为 0。在此状态下，不会响应图像查询。要启用静态图像，请为前 4 项全部指定正值。以下示例中，将在已初始化的屏幕 `display` 上创建终端，其上限与 Wi-Fi 演示相同。

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| 设置 | 限制的数量 |
| --- | --- |
| `graphicsStorageBytes` | 保存的完整图像的 RGBA 像素总字节数 |
| `graphicsDecodeBytes` | 每次传输可用的解码字节数 |
| `graphicsImages` | 可注册的图像数量 |
| `graphicsPlacements` | 图像的布局数量。由替代字符产生的显示位置另行计数 |
| `graphicsAnimationBytes` | 保存额外帧的字节数 |
| `graphicsFrames` | 额外帧数 |

如果使用动画，请也为最后两项指定正值，并[在无输入期间也更新显示](#更新-vt-版画面)。图像传输会使用将头部与数据合并后的、最大为 5,122 字节的控制字符串。当图像有效时，如果 `controlStringBytes` 小于此值，`begin()` 将返回 `BOXRIG_STATUS_INVALID_ARGUMENT`。

要保留一张 320×240 像素的图像，无论 PNG 文件大小如何，都需要 300 KiB。不会在启动时一次性预留上限容量。除已注册图像外，还需要解码中的数据、布局的管理区域以及用于渲染的缓冲区。若注册使用 Unicode 替代字符的虚拟布局，则在验证机的 80 位 30 行中，还会额外使用约 338 KiB 用于管理。关于超出容量时的响应以及图像替换，请参阅[终端内的图像显示](https://github.com/kekyo/boxrig/blob/main/docs/ja/reference/graphics.md)。

## 在 VT 版中追溯回滚历史，并选择字符

将从屏幕向上流出的行保存下来、稍后显示的功能称为滚动回退。回滚历史的显示与字符选择是独立的功能。例如，无需保存回滚历史，也可以仅从当前屏幕复制字符。

### 构建时选择功能

| 宏 | 默认值 | 设为 1 后可使用的功能 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | 回滚历史显示位置更改与滚动条 |
| `BOXRIG_LGFX_SELECTION` | 0 | 普通选择、矩形选择、搜索结果高亮显示、UTF-8复制 |

在 PlatformIO 中，向目标环境添加以下[构建标志](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html)。请仅保留使用该功能的那一行。

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

在 ESP32 的 Arduino IDE 中，将上面以 `-D` 开头的行写入 `build_opt.h`。在 ESP-IDF 中，指定 `CONFIG_BOXRIG_VT=y`，并根据需要添加 `CONFIG_BOXRIG_LGFX_SCROLLBACK=y` 和 `CONFIG_BOXRIG_LGFX_SELECTION=y`。

### 为每个终端确定容量

在传递给 `begin()` 的 `BoxrigConfig` 中，根据可用内存来设定上限。以下数值是 `BoxrigScroll` 的设置示例。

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

| 项目 | 默认值 | 上限与行为 |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | 在普通画面中保留的行数。若为 0，则不保存。即使不内置显示功能，也可以设置 core 的回滚历史 |
| `scrollbarWidth` | 0 | 在文本区域右侧预留的宽度。若为 0，则不可见，最大为 1 个单元格的宽度。当自动确定位数时，会先减去此宽度 |
| `limits.selectionRows` | 0 | 可同时选择的行数。若为 0，则画面行数为上限。换行后的行会分别计数 |
| `limits.copyBytes` | 4,096 | 包含换行的复制结果字节数。若为 0，则禁用复制 |

扩展选区时所需的管理区域为最大选行数 × `sizeof(boxrig_text_snapshot_row_range)`。取消选择时会释放该区域。复制则需要另外分配用于保存字符串和位置信息的内存。当行数或字节数超过上限时，将返回 `BOXRIG_STATUS_LIMIT_EXCEEDED`。原始选区仍保留，不会返回部分复制内容。

### 更改显示位置与选区

下表中的 `vt` 为已初始化的终端。

| 操作 | 调用 |
| --- | --- |
| 移动到前一行、后一行 | `vt.scrollBy(1)`、`vt.scrollBy(-1)` |
| 移动到当前保留的最旧行 | `vt.scrollTo(vt.historyRows())` |
| 返回到最新输出 | `vt.scrollTo(0)` |
| 获取从最新显示往回的行数 | `vt.scrollOffset()` |

在替代屏幕中无法切换至回滚历史。即使在查看回滚历史期间，终端也会处理输入，并响应最新的光标位置。

使用 `vt.beginSelection(row, column)` 开始选择，使用 `vt.extendSelection(row, column)` 移动终点。行和列的原点为当前屏幕的左上角（第0行第0列）。起点和终点的字符也包含在选区内。全角字符无论接触哪一侧列，都会选择整个字符。进行矩形选择时，请将 `beginSelection` 的第3个参数设为 `true`。也可以先切换到回滚历史，然后再指定终点。

将 core 的字符串搜索所得到的 `boxrig_text_search_result` 传递给 `vt.selectMatch(result)`，则会选中该匹配范围。显示位置不会改变。可通过 `vt.clearSelection()` 取消选中。若更改了显示位置或选中状态，请调用 `vt.draw()`。当选中的行内容发生变化、从回滚历史中消失，或正常画面与替代画面切换时，选中状态将被取消。

通过 `vt.copySelection(&copy)` 获取的字符串，在取消选择后仍然有效。对于普通选择，会将自动换行连接起来。对于矩形选择，则保留空白，并用 LF 分隔各行。复制目标可由应用程序自行选择。以下示例为串行输出时的代码。

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### 尝试通过串行监视器进行操作

打开已启用两项功能的 `BoxrigScroll`。在仓库的验证机配置下，可通过 `pio run -e esp-wrover-kit-scroll -t upload` 进行写入。请将串口监视器设置为 115,200 bps，并按 `h`、`r`、`c` 的顺序发送。在验证机上，会回到开头，将行号 `02`、`03`、`04` 以矩形选中，然后分三行输出。

使用 `u` 和 `d` 每行移动一次，使用 `l` 返回最新输出。`s` 表示普通选择，`r` 表示矩形选择，`e` 表示将选择扩展至当前显示内容的第 4 行，`c` 表示复制，`x` 表示取消。

## 更新 VT 版画面

向 `advanceTime(ms)` 传递以启动时等为起点的、单调递增的毫秒数。即使没有输入，只要 `nextDeadline(deadline)` 返回 `true`，也会在该时刻调用 `advanceTime(ms, &redraw)`。若 `redraw` 为真，请通过 `draw()` 更新显示。传递时间戳的处理可嵌入到应用程序的事件循环中。

- 普通文字闪烁与闪烁光标每 500 毫秒切换一次显示，高速闪烁每 150 毫秒切换一次显示。同步更新期间会暂缓渲染，待收到结束指令或超时后恢复。
- 支持浅色、粗体、斜体、反相、隐藏、删除线和带颜色的下划线。下划线包括单线、双线、波浪线、点线和虚线。光标可从块状、下划线和竖线中选择。
- 单元格宽度为 4 像素时，线条粗细和不足一格的宽度只能近似呈现。例如，`▕` 填充最右侧的 1/8，实际用 1 像素绘制。传输到 LCD 时，颜色转换为红色 5 位、绿色 6 位、蓝色 5 位。

### 添加字形

`BoxrigVT/SampleGlyphs.h` 中包含绘制带组合重音的 `e`、`é` 以及两位宽 `字` 的示例。请在 `begin()` 之前指定 `config.glyph = sample_glyph`。如有需要，请将应用程序的数据传递给 `glyphContext`，并使其在 `end()` 之前保持有效。

函数会通过 `boxrig_render_cell` 传入包含组合字符的 UTF-8 字符串、字节数、所占列数以及字符属性。像素排列为从左上角按行顺序，每个像素占 1 字节。宽度为单元格宽度 × 列数。对于 UI 用零初始化的区域，将字符像素设为 1 并返回 `true`。若返回 `false`，则使用内置字体绘制传入字符串起始处的符号位置。若该符号未收录，则替换为 `?`。即使将内置字形按单元格尺寸放大或缩小，所占列数也不会改变。

字符串和像素区域仅在函数执行期间可访问。释放工作由 UI 执行。请勿在函数内部更改终端。

### 发送终端响应和输入

`drainOutput(stream)` 按照生成顺序发送终端响应和输入。`stream.write(data, length)` 请返回已成功发送的字节数。若为 0，则保留未发送部分并返回 `BOXRIG_STATUS_WOULD_BLOCK`。待可发送时再调用一次。即使 `write()` 仅处理了部分接收到的数据，也请在发送输出后，仅将未处理的部分传递出去。

输入设备由应用程序端进行初始化。以下操作即使没有设备也可以尝试。`vt` 是已初始化的 `Boxrig`。按键输入时，使用连接端所选的常规格式或 Kitty 键盘格式。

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

在实际发送时，请确认各个返回值。如果是 `BOXRIG_STATUS_WOULD_BLOCK`，则在发送输出后再重试相同操作。请用 UTF-8 字符边界分隔粘贴的各个片段。焦点和鼠标报告需要连接目标端的请求。

`sendPointer()` 会从旋转后的像素坐标中减去显示起始位置，再除以单元格尺寸，从而求得列和行。若超出范围，则返回 `BOXRIG_STATUS_INVALID_ARGUMENT`。如果已经知道终端内像素和单元格的坐标，请将其传递给 `sendMouse()`。

### 在应用程序中接收事件

如果在 `config.hostObserver` 中指定函数，`drainOutput()` 将通知铃声、标题、工作目录、屏幕尺寸变更请求等。将以下设置传递给 `begin()`，即可记录铃声次数、标题和工作目录的字节数，以及所请求的屏幕尺寸。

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

请将 `hostContext` 设为在调用 `end()` 前始终可访问的数据。标题（OSC 0、1、2）和工作目录（OSC 7）的内容从 `item.payload` 开始，长度为 `item.payload_length` 字节。请在回调期间复制所需的通知内容，不要修改终端。若 `request_id` 为 0，则无需回复。对于非 0 的请求，无论是否注册了回调函数，UI 都会以 `BOXRIG_HOST_REQUEST_UNAVAILABLE` 完成该请求。UI 不会自动调整屏幕大小或操作剪贴板。

链接目标可通过 `boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)` 获取的 `boxrig_cell_view` 的 `hyperlink_uri` 和 `hyperlink_uri_length` 进行确认。UI 不会打开链接。core 的销毁、大小更改以及更改范围的提取，这些操作请交由 UI 处理，即通过 `terminal()` 所引用的 core 来执行。

## 已验证的环境

在实物上验证的是搭载 ILI9341 的 ESP-WROVER-KIT。使用了 LovyanGFX 1.3.1 以及 Arduino ESP32 2.0.17 或 ESP-IDF 6.0。[LovyanGFX 的设置](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039) 对应下，LCD 的写入为 40 MHz，读取为 20 MHz。该设置超过了 [ILI9341 规格书第 18.3.4 节](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243) 中规定的 4 线式 SPI 的工作条件。在 80 MHz 时，读回的画面存在错误。

在验证机上，已确认即使使用 55×91 像素的 `LGFX_Sprite`，位于指定范围外的像素也不会发生变化。在 ESP32-S3 和 ESP8266 上，已确认至 Compact 版中使用内存画面的草图的构建为止。其他机型上的显示情况以及 DMA 是否可用，请根据各机型的配置进行确认。

boxrig 采用 MIT 许可证。8×13 像素的字形源自 [公共领域的 X11 Misc Fixed](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243)。集成版包含 [utf8proc](https://github.com/JuliaStrings/utf8proc)、[libpng](https://github.com/pnggroup/libpng) 和 [zlib](https://github.com/madler/zlib)，并附带各自的许可证。
