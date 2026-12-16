# 使用附属终端

[English](../en/boxrig_term.md) · [العربية](../ar/boxrig_term.md) · [Español](../es/boxrig_term.md) · [Français](../fr/boxrig_term.md) · [हिन्दी](../hi/boxrig_term.md) · [日本語](../ja/boxrig_term.md) · [한국어](../ko/boxrig_term.md) · [Português](../pt/boxrig_term.md) · [Русский](../ru/boxrig_term.md) · 简体中文

`boxrig_term` 是一个终端实现代码示例，它使用 boxrig core 和 boxrig UI 的公开 API 来操作 Shell。您可以尝试彩色文字、图像、选择与复制、IME、背景透明等功能，并从源代码中确认如何将其嵌入到应用程序中。以下是使用 `boxrig_term` 显示 Shell 输出的示例。

![使用 boxrig_term 操作 shell 的显示示例](../../images/shell.png)

本页说明如何启动实现示例，并尝试其显示与操作。此处所示的环境变量和快捷键是专用于 `boxrig_term` 的设置。对于使用该库的应用程序，则通过各功能的 API 进行设置。

## 演示的目的与准备

在 `boxrig_term` 中，终端的内容由 core 负责，渲染与输入接收由 UI 负责，而 shell 的启动、通信和事件循环则由应用程序端进行连接。若想通过简短代码确认各角色，请参阅 [README 的实现示例](../../README_zh-CN.md#实现示例)。若要分阶段构建终端，请参阅 [面向 UI 的逐步指南](./step-by-step/step-by-step-ui.md)。整个实现可从 [X11](../../examples/boxrig_term/x11/application.c)、[GTK 3](../../examples/boxrig_term/gtk3/application.c)、[GTK 4](../../examples/boxrig_term/gtk4/application.c)、[Wayland](../../examples/boxrig_term/wayland/application.c)、[Win32](../../examples/boxrig_term/win32/application.c) 应用程序中追溯。

请按照[构建步骤](./building.md)，在 Linux 上使用 `make native`，在 Windows 上使用 `make win32` 进行构建。请准备好所需的 GUI 库和运行环境。仅构建 core 无法运行终端演示。

若要固定显示内容以便确认，可以将 [boxrig_emitter](./boxrig_emitter.md) 作为子进程启动。若要依次学习该库的使用方法，请参阅 [UI step-by-step](./step-by-step/step-by-step-ui.md)。

## 在每个环境中启动

从仓库根目录执行所使用环境的命令。

```sh
./build/boxrig_term/x11/boxrig_term
./build/boxrig_term/gtk3/boxrig_term
./build/boxrig_term/gtk4/boxrig_term
./build/boxrig_term/wayland/boxrig_term
```

在 Linux 上，会将 `SHELL` 作为子进程。若未设置，则将 `/bin/sh` 作为子进程。若要指定要执行的程序，则将其置于 `--` 之后。

```sh
./build/boxrig_term/x11/boxrig_term -- /bin/sh -l
```


原生 Wayland 版需要正在运行的 Wayland 组合器。在 `BOXRIG_WAYLAND_DECORATION=auto` 时，会按可用顺序依次选择 server decoration、libdecor 和无装饰。若指定的方式不可用，`server` 和 `client` 将失败，`none` 则不创建装饰。libdecor 是任意的构建依赖。

在 Windows 上，运行目标 ABI 的 `build\boxrig_term\win32\amd64\boxrig_term.exe` 或 `i686\boxrig_term.exe`。同一目录下的 `boxrig_term_launcher.exe` 也是必需的。默认子进程为命令提示符。若要从 Linux 通过 Wine 进行尝试，可以按如下方式运行，但请与实际 Windows 环境下的渲染及 ConPTY 验证区分开来。

```sh
wine ./build/boxrig_term/win32/amd64/boxrig_term.exe
```

## 按键、鼠标、复制、链接操作

| 操作 | 结果 |
| --- | --- |
| 按住鼠标左键拖动 | 按字符选择 |
| 双击或三击 | 双击按 Unicode 规则选择单词。三击选择整条逻辑行，包括自动换行的各段 |
| Ctrl + 按住左键拖动 | 按行列选择矩形区域 |
| Shift + 拖动 | 即使子进程已启用鼠标跟踪，也在终端内选择文本 |
| Ctrl + Shift + C | 将选区复制到 CLIPBOARD |
| Ctrl + Shift + V 或 Shift + Insert | 从 CLIPBOARD 粘贴 |
| 单击中键 | 在 Linux 下从可用的 PRIMARY 选区粘贴 |
| 单击右键 | 如果鼠标跟踪不优先，将有效选区复制到 CLIPBOARD |
| 滚轮 | 通常将历史记录滚动 3 行。若子进程启用了鼠标跟踪，则向它发送输入 |
| Shift + 滚轮 | 滚动终端的历史记录 |
| Ctrl＋滚轮 | 放大/缩小文字 |

按住 Ctrl 进行的多次点击也属于矩形文字选择。从开始选择时确定的目标位置会一直保持到结束，即使中途修饰键发生变化，也不会向 PTY 重复发送。矩形复制会以 LF 分隔显示行，默认会移除一直延伸到行右端的空单元格和半角空格。如果选区右侧存在文字，则会保留其前面的空白。通过 `BOXRIG_BLOCK_COPY_TRIM_TRAILING_SPACES=0` 保留空白，通过 `1` 移除空白。
指定此环境变量后，即使在运行过程中也可通过 Ctrl+Shift+F5 进行切换。可从相同选择项重新复制。也会保留已变空的行，并保持行间的 LF。不会在末尾添加多余的 LF。关于全角空格、连接字符等的处理，请参阅[选择与复制](./text.md#选择与复制)。Linux 会在选择结束时更新 PRIMARY。在 Win32 中，仅选择结束时不会重写系统剪贴板。

在 alternate screen 中，会禁用回滚历史栏。在没有鼠标追踪且模式 1007 有效的情况下，可将垂直滚轮设为用于子进程的上下键。复制与粘贴的上限及环境差异，请参阅[对应表](./reference/platform-support.md)。

不按修饰键时，单击鼠标左键即可打开 OSC 8 链接和自动识别的 HTTP/HTTPS 链接。为区分单击、拖动和连续单击，程序会在单击后稍作等待。如果指针移出链接范围、窗口失去焦点或文本更新，程序就取消打开操作。OSC 8 链接优先。如果 URI 不在允许范围内，程序也不会改为打开自动识别的链接。主机名为空、含有空白或控制字符或长度超过 8,192 字节的 URI 都不会打开。设置 `BOXRIG_AUTO_URLS=0` 可单独关闭自动识别。

## 更改字体与显示

使用 Ctrl＋`+`/`-` 可以放大/缩小文字，使用 Ctrl＋`0` 可以恢复为默认设置。光标默认为闪烁矩形。从 shell 执行 `printf '\033[5 q'` 时会变为闪烁竖线，执行 `printf '\033[1 q'` 时会变为矩形。`q` 前面需要有一个空格。

| 环境变量 | 测试内容 | 有效时的切换 |
| --- | --- | --- |
| `BOXRIG_SCROLLBAR=always/auto/never` | 始终显示条/存在回滚历史时/不显示 | Ctrl＋Shift＋F9 |
| `BOXRIG_GRID_ALIGNMENT=auto/top` | 在 Linux 上自动排列终端行或将其上对齐（默认为 `auto`） | 启动时指定 |
| `BOXRIG_SELECTION_STYLE_DEMO=1` | 选区的装饰 | Ctrl＋Shift＋F10 |
| `BOXRIG_CURSOR_STYLE_DEMO=1` | 光标装饰 | Ctrl＋Shift＋F11 |
| `BOXRIG_CURSOR_STYLE_DEMO=2` | 根据焦点进行着色的3种形状方块 | Ctrl＋Shift＋F11 |
| `BOXRIG_FONT_ANTIALIAS=system/grayscale` | 以系统标准或灰度方式绘制文字轮廓（默认为 `system`） | — |
| `BOXRIG_BOX_DRAWING=legacy/conservative/bulk` | Cairo 线条渲染（默认为 `conservative`） | — |
| `BOXRIG_COLOR_GLYPHS=0/1` | Linux 上的表情符号等的单色/彩色显示 | Ctrl＋Shift＋F11 |
| `BOXRIG_COLOR_FILTER_DEMO=1` | 显示颜色的校正 | Ctrl＋Shift＋F12 |
| `BOXRIG_AMBIGUOUS_WIDTH=narrow/wide/font` | 以单列/双列/字体相关方式显示宽度模糊的字符 | 启动时指定 |

若未作指定，则栏始终显示，彩色字体处于启用状态。模糊宽度字符的默认值为 `narrow` 的 1 列。若要固定为 2 列，请指定 `wide`。若要使其取决于字体，请指定 `font`。在字体依赖模式下，会将送假名宽度向上取整为整数列，并将字形以原始宽度居中放置。例如，若为 2.1 个单元格，则为 3 列。演示用的切换键仅在设置了相应环境变量时才能使用。
请分别测试使用 F11 的两个演示。

在 GTK3 版、X11 版和原生 Wayland 版中，拖动普通窗口边框时，终端的宽度和高度会以单元格为单位进行变化。在最大化或平铺布局时，则会使用窗口管理器分配的宽度和高度。

已在部分 Wayland 环境中确认到如下现象，松开鼠标按钮时，GTK3 版窗口会恢复为拖拽过程中的大小。该问题可在 Ubuntu 24.04 的 GTK3 软件包 `3.24.41-4ubuntu1.3` 与 Weston 13.0.0 的组合下复现。[GTK3 在 Wayland 下的大小恢复处理](https://github.com/GNOME/gtk/blob/11ba24a1f643447d98c09cf71dfe5be305d94733/gdk/wayland/gdkwindow-wayland.c#L1693-L1731)

默认的 `auto` 在输出的所有行都容纳在显示区域内的期间，会将内容靠上对齐。一旦因换行或换页而无法容纳，就会将最后一行对齐到底部。当窗口被拉宽使所有行都容纳进去时，或刚清除屏幕之后，会恢复为靠上对齐。

例如，将拥有 24 行输出的终端最大化后，如果显示区域的高度比 24 行少 1 像素，则在顶部仅会隐藏首行上方 1 像素的位置。若要始终靠上对齐，请指定 `top`。此时会显示到整行都能容纳为止，并在底部留出空白。无论采用哪种设置，列都只会从左向右显示整数列，小数部分则成为右端的空白。

```sh
BOXRIG_GRID_ALIGNMENT=top ./build/boxrig_term/wayland/boxrig_term
```


颜色校正会按“有校正”、“无校正”、“不改变颜色”的顺序切换。终端所保存的颜色和复制的字符串均不会改变。

```sh
BOXRIG_COLOR_FILTER_DEMO=1 ./build/boxrig_term/x11/boxrig_term --renderer=x11
```

若要通过 API 进行设置，请参阅 [字体](./fonts-and-layout.md)、[颜色校正](./color-filters.md)、[装饰](./decorations.md)、[栏](./scrollbars.md)。

## 选择输入与 IME

| 环境变量 | 选择 |
| --- | --- |
| `BOXRIG_GTK_IME=auto/gtk/ibus/fcitx5/fcitx4` | GTK自动选择、常规GTK、直接IBus、直接fcitx 5/4 |
| `BOXRIG_WAYLAND_IME=auto/wayland/ibus/fcitx5/fcitx4` | 原生Wayland自动选择、text-input-v3、直接IBus、直接fcitx 5/4 |
| `BOXRIG_IME_CANDIDATES=auto/system/client` | 自动、OS侧、终端内候选 |

非空的 `GTK_IM_MODULE` 会优先于 GTK 端的自动选择。通常，若只想选择 GTK，请使用 `BOXRIG_GTK_IME=gtk`。在 native Wayland 中显式指定的 `wayland` 也会优先于终端内的候选项指定。

终端内候选是直接渲染 IBus/fcitx 5/4 候选信息的功能。并不能从标准 GTK/Wayland 路径获取相同的候选列表。GTK 4 的 X11 路径会将候选的坐标处理交由 GTK module 处理，因此即使指定 `ibus`、`fcitx5`、`fcitx4`，也不会切换到直接连接。候选通过键盘进行选择，不会将候选区域的点击发送到 PTY。
失去焦点时会清除候选项，恢复焦点后也不会重新显示旧候选项。默认的 AUTO 会从设置和正在运行的服务中直接选择连接目标。GTK 会保留已选定的 fcitx 模块。可通过 `ime-route`、`direct-backend`、`direct-selection`、`candidate-owner`、`candidate-reason` 的诊断来确认实际路径。
即使在 fcitx 5/4 中请求 CLIENT，直到收到有效的候选项通知之前，候选项所有者都会为 NONE。4 系统中的终端内候选项是一个将预编辑文本与候选项合并而成的字符串面板。由于不会通知各个候选项的数量，因此在显示期间也会为 `candidate-count=0`。有关面板显示以及 4 系统兼容服务的限制，请参阅[输入与 IME](./input-ime.md#选择输入路径)。

常规演示不会提供应用程序所属的编辑文档。因此，当 IBus 请求周边字符串时所显示的未支持警告，并不意味着屏幕上无法显示文字。提供编辑文档的方法以及输入方法的限制，已记载于[输入与 IME](./input-ime.md)和[按环境区分的支持情况](./reference/platform-support.md)中。

## 选择渲染方式与背景

`--renderer=name`应置于指定子进程的`--`之前。

| 环境 | 可指定值 | auto 的选择 |
| --- | --- | --- |
| X11 | `auto`、`x11`、`opengl` | 尝试可用的 ES/GL，然后返回标准渲染 |
| GTK 3/4 | `auto`、`cairo`、`opengl` | 优先使用 OpenGL，然后返回 Cairo |
| 原生 Wayland | `auto`、`wayland`、`opengl` | 若生成时 OpenGL 为 UNAVAILABLE，则使用标准渲染 |
| Win32 | `auto`、`win32`、`opengl`、`d3d11` | 尝试 ES/GL，然后使用标准渲染。也取决于构建和诊断设置 |

`opengl` 的显式指定是必须的，因此如果无法使用，启动就会失败。native Wayland 由于正在运行的 context 异常，不会自动切换。GTK 小部件库本身的默认值是 Cairo，这与本演示中的 auto 不同。在 GTK 中，使用 `BOXRIG_RENDERER_DEMO=1` 也可以尝试通过 Ctrl＋Shift＋F6/F7/F8 实现 Cairo/OpenGL 优先/OpenGL 必须。

以下是使终端背景变为透明，并在其后方放置半透明红色的 X11 示例。需要 OpenGL 以及能够合成透明的窗口环境。

```sh
BOXRIG_BACKGROUND_OPACITY=0 BOXRIG_BACKGROUND_RGBA=255,0,0,128 \
    ./build/boxrig_term/x11/boxrig_term --renderer=opengl
```

背景不透明度为 0~100%，RGBA 各为 0~255。`BOXRIG_BACKGROUND_IMAGE=cover/contain/stretch` 是用于尝试内置棋盘格布局的设置，不接收图像文件名。

按 Ctrl＋`<` 降低 10%，按 Ctrl＋`>` 提高 10%。Ctrl＋Shift＋O 会在 100% 与上一个半透明值之间切换，初始值为 80%。由于 `<` 和 `>` 是逻辑符号，所以在普通数组中也需要按下 Shift。

背景效果为 `BOXRIG_BACKGROUND_EFFECT=none/prefer/require`。默认值为 none，prefer 即使不可用也会继续执行，require 若不可用则会失败。要尝试 GTK 的任意 provider，则使用通过 `make gtk-background-effects` 生成的 `gtk3/boxrig_term_effects` 或 `gtk4/boxrig_term_effects`。
标准二进制文件与操作系统的要求请参阅[背景](./background.md)。

Win32 的 `BOXRIG_TRANSPARENCY_MODE=background/window/opaque` 用于选择仅背景、整个窗口或不透明。整体透明默认值为 `BOXRIG_WINDOW_OPACITY=1..100`，默认为 100。当无法使用背景透明时，会默认恢复为整体透明。`BOXRIG_TRANSPARENCY_FALLBACK=opaque` 会禁止该替代方案。
从背景 0% 开始，不会变为完全透明，而是会恢复为不透明。

## 启动参数与环境变量

| 设置 | 值、目的 |
| --- | --- |
| `-- command ...` | 启动指定的子进程 |
| `BOXRIG_TERM` | 默认为 `xterm-256color`。也可指定 `xterm` |
| `BOXRIG_ALLOW_NOTIFICATIONS` | 仅当与 `1` 完全匹配时才允许通知 |
| `BOXRIG_ALLOW_GRAPHICS_EXTERNAL` | 仅当与 `1` 完全匹配时才允许外部图像数据 |
| `BOXRIG_AUTO_URLS` | `0` 时禁用自动 URL 识别 |
| `BOXRIG_CONPTY` | Win32 下的 `system`、`packaged-preferred`、`packaged-required` |
| `BOXRIG_CONPTY_DIRECTORY` | 随附版 ConPTY 的绝对路径 |

向子进程传递表示支持 24 位颜色的 `COLORTERM=truecolor`。即使父进程的 `COLORTERM` 未设置、为空字符串或为其他值，效果也相同。用于选择颜色显示的 `NO_COLOR` 和 `FORCE_COLOR` 会原样继承。

Linux 的通知使用会话 D-Bus 通知服务，Windows 则使用 Shell 通知功能。关于频率限制以及 OSC 52 的环境差异，请参阅 [主机联动](./host-integration.md) 和 [按环境应对](./reference/platform-support.md)。

## 诊断与退出

指定的方式与实际方式会在启动时的诊断中予以确认。仅凭 `auto` 这一指定名称，无法判断是否选择了 GPU 渲染。GPU、IME、ConPTY 的条件已汇总于[对应表](./reference/platform-support.md)。

关闭窗口时，会终止通信并回收子进程。在 POSIX 中执行包含 SIGHUP 的终止处理，在 Win32 中执行包含 launcher 的终止处理。即使在 Wine 的 ConPTY 中 Ctrl+C 被视为 shell 终止，也不会自动重新生成会丢失状态的另一个 shell。终止时的行为可在 [Win32 示例测试](../../tests/win32/test_win32_sample.c) 中确认。

关于 ConPTY 对 VT 列的重新输出，请参阅 [上游讨论](https://github.com/microsoft/terminal/issues/1985)。

[文档目录](./index.md)
