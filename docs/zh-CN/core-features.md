# 调整 boxrig core 的功能和大小

[English](../en/core-features.md) · [العربية](../ar/core-features.md) · [Español](../es/core-features.md) · [Français](../fr/core-features.md) · [हिन्दी](../hi/core-features.md) · [日本語](../ja/core-features.md) · [한국어](../ko/core-features.md) · [Português](../pt/core-features.md) · [Русский](../ru/core-features.md) · 简体中文

boxrig core 允许在编译时选择应用程序中使用的功能。例如，可以在桌面终端中使用 Unicode 显示和替代屏幕，同时仅排除图像处理功能并进行分发。选择配置时，请同时比较可执行文件中包含的代码和常量的大小，以及为每个终端预留的内存。

## 从所需功能中选择架构

单元格是保存屏幕上字符与显示属性的单位。光标位置、屏幕切换等，均通过通信对方发送的 VT 控制序列来指定。

| 用途 | 构建时的指定 | 所获得的运行行为及对大小的影响 |
| --- | --- | --- |
| 对话式终端 | 默认 Unicode 单元格与扩展 VT 控制 | 可使用全屏应用的替代画面、图像、搜索等 |
| 处理文本的桌面终端 | `BOXRIG_FEATURE_KITTY_GRAPHICS=0` | 保留 Unicode 显示和替代画面，同时移除 Kitty 图像的处理以及 libpng 从链接目标中 |
| 不在屏幕上显示终端输出而进行搜索的工具 | `BOXRIG_FEATURE_TEXT_MONITOR=0`、`BOXRIG_FEATURE_TEXT_RECOGNIZER=0` | 使用常规字符串搜索，并省略用于监控和正则表达式识别的缓冲区 |
| 以彩色显示命令输出的日志查看器 | `BOXRIG_FEATURE_EXTENDED_VT=0` | 使用 Unicode 单元格，将控制序列仅限于用于日志显示中的颜色指定、行清除等用途 |
| 用 ASCII 和 16 色即可满足的日志显示 | `BOXRIG_FEATURE_COMPACT_CELLS=1` | 使用无回滚历史的单屏幕，以 2 字节保存 1 个单元格 |

Unicode 单元格会保留字符组合与显示宽度。在默认设置下，例如 `e` 与组合重音符号（U+0301）合计占 1 列，韩文字母 `가`（U+AC00）占 2 列。屏幕上的字形由渲染方从字体中获取。[字符宽度与字体](./fonts-and-layout.md)

小型单元格的 2 字节用于 1 字节的 ASCII 字符以及前景色和背景色各 4 比特。无法显示的 Unicode 符号位置，每个位置都会显示为一列 `?`。用于通信通道的字符编码与单元格格式是独立的设置。可使用标准 UTF-8 接收多语言字符串，对于使用其他字符编码的连接，可以注册转换器。[字符编码转换器的连接](./encoding-hooks.md)

## 指定功能创建 SDK

这是一个为不处理图像的终端创建静态 SDK 的示例。请在源代码树的根目录下执行。[构建准备](./building.md)

```sh
make install-core BUILD_DIR=build/text-terminal \
  CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0' PREFIX="$PWD/build/text-sdk"
```

静态库和头文件会放入 `build/text-sdk` 中。如果仅要构建库，请使用相同的 `BUILD_DIR` 和 `CPPFLAGS` 执行 `make core`。

源代码中的 `<boxrig/config.h>` 已通过 `#ifndef` 定义了默认值。`CPPFLAGS` 中可使用的值为整数字面量 `0` 和 `1`。由于发布的 SDK 中会包含已确定构建时值的头文件，使用方应使用与该头文件相同的 SDK 的库。功能判定是按值进行的，例如 `#if BOXRIG_FEATURE_ENCODING_HOOKS`。与 SDK 冲突的重定义会导致编译错误。[配置头文件](../../include/boxrig/config.h)

## 功能定义与默认值

所有表格名称均需添加 `BOXRIG_FEATURE_`。右侧数值列是在指定 `COMPACT_CELLS=1` 时的默认值。

| 定义 | Unicode 单元格 | ASCII、16色 单元格 | `1` 可用的功能 |
| --- | ---: | ---: | --- |
| `COMPACT_CELLS` | 0 | 1 | 保留 ASCII 与 16 色、无回滚历史的单屏幕 |
| `EXTENDED_VT` | 1 | 0 | 扩展 VT 控制以及标题等主机请求 |
| `LOG_CURSOR` | 0 | 0 | 为日志显示添加光标移动、显示切换和屏幕清除。扩展 VT 控制默认已包含 |
| `ENCODING_HOOKS` | 1 | 1 | 按终端注册外部字符编码转换器 |
| `KITTY_GRAPHICS` | 1 | 0 | Kitty 图像的传输与放置。使用 libpng 和 zlib |
| `TEXT_MONITOR` | 1 | 0 | 监控指定字符串的出现 |
| `TEXT_RECOGNIZER` | 1 | 0 | 使用正则表达式识别终端上的字符串 |
| `HISTORY_DEFLATE` | 1 | 0 | 使用 zlib 压缩滚动回滚历史 |
| `CHECKPOINT` | 1 | 0 | 使用 zlib 的检查点保存并恢复终端状态 |
| `ALT_SCREEN` | 1 | 0 | 除主画面外，为全屏应用预留替代画面 |

在 Unicode 配置中，可以单独选择各项功能。例如，即使设置 `HISTORY_DEFLATE=0`，如果在生成时为 `scrollback_capacity` 指定行数，也可以在不进行压缩的情况下保留回滚历史。即使移除了监控与识别，常规字符串搜索仍然有效。如果同时移除图像、回滚历史压缩和检查点，也就不再依赖 zlib 了。

例如，使用以下命令，即可创建一个 core，它保留 Unicode 字符、列宽和外部转换钩子，同时将控制序列限定用于日志。这是下一节表格中所比较的配置之一。

```sh
flags='-DBOXRIG_FEATURE_EXTENDED_VT=0 -DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
flags="$flags -DBOXRIG_FEATURE_TEXT_MONITOR=0 -DBOXRIG_FEATURE_TEXT_RECOGNIZER=0"
flags="$flags -DBOXRIG_FEATURE_HISTORY_DEFLATE=0 -DBOXRIG_FEATURE_CHECKPOINT=0"
make core BUILD_DIR=build/unicode-log CPPFLAGS="$flags -DBOXRIG_FEATURE_ALT_SCREEN=0"
```

在小型单元格中，可以省略 utf8proc、libpng 和 zlib。可与此配置组合使用的只有 `LOG_CURSOR` 和 `ENCODING_HOOKS`。若显式启用扩展 VT 以及上表中的 6 项终端功能，则会在设置头文件中引发错误。小型配置的公开 API 包括终端的生成与调整大小、接收、获取单元格与光标，以及发送文本与原始字节。使用标准 UI 或按键/粘贴事件的应用程序，请选择 Unicode 配置。[终端的公开 API](../../include/boxrig/terminal.h)

## 按配置划分的代码大小与内存占用

下表是在 Linux x86-64、GCC 13.3.0、`-O2` 下，将处理相同日志的 C 驱动程序静态链接时得到的实测值。各终端均统一设置为 80 列×24 行、回滚历史 0 行。代码和只读数据为链接后 ELF 的段大小，堆为终端生成后立即分配时的所需字节数。

| 组成 | 代码（`.text`） | 常量（`.rodata`） | 初始堆 |
| --- | ---: | ---: | ---: |
| 默认 Unicode 终端 | 435,168 B | 385,492 B | 5,287,962 B |
| Unicode 终端，无图像、监控、识别、回滚历史压缩、检查点、替代画面 | 131,646 B | 348,724 B | 1,226,544 B |
| 与上述相同的 Unicode 终端，将控制序列限制用于日志 | 123,278 B | 348,340 B | 160,920 B |
| ASCII 日志，带有转换钩子 | 15,167 B | 872 B | 4,848 B |
| ASCII 日志，无转换钩子 | 11,614 B | 872 B | 4,768 B |

堆内存使用量也会随屏幕的行数和列数而变化。在 40 列×15 行的情况下，600 个 ASCII·16 色单元格占用 1,200 字节。该终端的初始堆内存为无钩子时 1,984 字节，有钩子时为 2,064 字节。对于同时打开多个终端的应用程序，每个终端都需要用于屏幕和回滚历史的内存。估算整个应用程序的内存时，请将峰值时的收发数据、转换器、字体、渲染缓冲区以及分配器的管理区域也包含在内。
使用 `make test-embedded-log` 即可复现相同条件下的测量。[用于测量的驱动程序](../../tests/measure_embedded_core.c)

## 可在日志中使用的控制序列

在 `EXTENDED_VT=0` 下，会处理回车（CR）、换行（LF）、退格（BS）和水平制表符（HT）。在行尾换行，并在屏幕底部滚动。表的 `CSI` 是 ESC 字节（`0x1b`）与 `[` 的组合。

| 用途 | 指定 |
| --- | --- |
| 字符颜色、背景颜色 | `CSI … m`。前景`30–37`、`90–97`、背景`40–47`、`100–107`。`39`和`49`可将各颜色恢复为默认值，`0`可将两者都恢复为默认值 |
| 行的删除 | `CSI 0 K`从光标到行尾，`CSI 1 K`从行首到光标，`CSI 2 K`删除整行 |
| `LOG_CURSOR=1`时的位置指定 | `CSI n A/B/C/D`进行相对移动，`CSI n G`指定列，`CSI row ; column H/f`指定行和列。行和列从1开始计数 |
| `LOG_CURSOR=1` 时的显示与清除 | 通过 `CSI ? 25 h/l` 显示/隐藏光标。通过 `CSI 0/1/2 J` 从光标处清除至屏幕末尾、从屏幕开头清除至光标处、清除整个屏幕 |

例如 `"\r\033[32mOK\033[K"` 会在行首显示绿色的 `OK`，并清除其右侧残留的旧显示内容。标题指定（OSC）和设备控制字符串（DCS）在日志显示中会一直读取到终端为止。Unicode 构成下的 Kitty 图像是通过 `KITTY_GRAPHICS` 选择的另一项功能。[普通终端所处理的控制序列](./reference/terminal-sequences.md)

## ASCII与16色日志显示

这是一个显示以 UTF-8 格式接收的英数字串行日志的示例。选择 ASCII·16 色单元格，并使用省略了外部转换钩子的 SDK。

```sh
sdk="$PWD/build/serial-sdk"
flags='-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0'
make install-core BUILD_DIR=build/serial CPPFLAGS="$flags" PREFIX="$sdk"
cc -std=c99 -I"$sdk/include" tests/test_embedded_log.c \
  "$sdk/lib/libboxrig.a" -lm -o build/serial/log-demo
build/serial/log-demo
```

最后一个命令会将日志发送到终端，随后检查回车、滚动、颜色、行尾清除以及更改范围，并输出 `PASS`。[发送日志的 C 驱动](../../tests/test_embedded_log.c)

### 绘制发生变更的单元格

通过 `boxrig_terminal_config_default()` 获取初始值，设置 `columns` 和 `rows` 以生成终端。对于小型单元格，请将 `scrollback_capacity` 设为默认值 `0`。将接收到的字节传递给 `boxrig_terminal_feed()`，确认处理过的字节数后，可使用下一个函数绘制变更范围。`paint` 参数中需传递应用端的函数，该函数用于在指定位置绘制字符和背景色。

```c
#include <boxrig/terminal.h>

void draw_log(boxrig_terminal *terminal,
    void (*paint)(size_t row, size_t column, const boxrig_cell_view *cell))
{
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        for (size_t i = 0; i < dirty.column_count; ++i) {
            size_t column = dirty.column + i;
            boxrig_cell_view cell;
            if (boxrig_terminal_get_cell(terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK)
                paint(dirty.row, column, &cell);
        }
    }
}
```

在 API 中使用的行和列的起始位置均为 0。对于小型单元格，`cell.text[0]` 为 ASCII 字符，`foreground.index` 和 `background.index` 为 0～15 的颜色编号。被擦除的空白也请用背景色重新填充。只能读取单元格中的文字，直到下次更改终端为止。

当使用 ASCII、16 色单元格的画面调整大小时，左上角重叠的单元格会保留，整个画面将成为下一次渲染的对象。若要从应用中请求全屏重新渲染，请使用 `boxrig_terminal_invalidate()`。若要使光标重叠，请使用 `boxrig_terminal_get_cursor()` 获取其位置和显示状态。在 Arduino 或 ESP-IDF 中使用 LovyanGFX 时，[boxrig UI 的 `draw()`](./platforms/lovyangfx.md) 将负责此渲染处理。若使用 [LVGL](https://github.com/lvgl/lvgl/) 等自行进行渲染，请准备与上述 `paint` 相对应的处理。

[文档目录](./index.md)
