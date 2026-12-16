# 输出控制序列以进行确认

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · [Español](../es/boxrig_emitter.md) · [Français](../fr/boxrig_emitter.md) · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · [Português](../pt/boxrig_emitter.md) · [Русский](../ru/boxrig_emitter.md) · 简体中文

使用 `boxrig_emitter` 可以逐个测试颜色、光标、图像、按键输入等，并确认终端的显示和响应。这是一个用于输出确认用字符、控制序列和查询的 CLI 工具，也可以在 boxrig 以外的终端上运行。如果想了解显示结果，请从本页的简短执行示例开始。如果要查询所发送字节序列的解释及支持范围，请继续阅读末尾的规格指南。

## 构建与执行

Linux 版使用 `make native`，Windows 版使用 `make win32` 进行构建。如果仅需工具，则可直接指定以下生成物。

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

Windows 版为 `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` 和 `i686\boxrig_emitter.exe`。无需与要运行的终端使用相同的 ABI，但请选择可在操作系统上运行的版本。

## 首次确认

以下是在 boxrig 的 X11 终端中验证退格键的示例。可以看到，`ABC` 末尾的 C 被删除，仅剩 `AB` 的结果。请先在[构建指南](./building.md#为-linux-进行构建)中创建 `boxrig_term`。

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

case 在输出 `ABC` 后，使用 BS 和空格删除末尾的 C。请将 `EXPECT` 的说明与从 `BEGIN` 到 `END` 的显示进行比较，确认剩余 `AB`。若要省略结束时的 Enter 等待，请添加 `--no-hold`。

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## 选择案例

以下是在列表中确认可用场景、阅读 Kitty graphics 的说明之后，用于执行该场景的命令。在对应的终端中执行后，即可确认使用图像传输与放置的显示效果。

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list` 会列出名称、分类和输入输出类型，`--describe` 会显示预期结果和操作。`-t` 需要指定一个名称。以下是在 `boxrig_term` 中显示 `kitty-image-static` 的示例。

![Kitty graphics 显示示例](../../images/kitty-image-static.png)

## 检查输出与响应

请分别确认“已输出”这一事实，以及“视图”已正确解析的结果。

`output`用于观察显示的情况，`round-trip`用于读取来自终端的回复的情况，`interactive`用于用户输入按键等情况。`frontend`会尝试进行仅靠控制序列无法实现的操作，例如调整大小和 IME 的预编辑文本等。

`--no-hold` 会省略末尾的等待。它并不是用于自动化的指令，无法自动完成查询或交互操作本身。即使仅将输出保存到文件中，也无法验证终端的回复和渲染。现有的自动验证在 [tests/test_emitter.c](../../tests/test_emitter.c) 中会确认实际输出与 core 的结果。

带有 `host-effect` 的情况也会影响标题、剪贴板、通知等屏幕外的状态。`clipboard-write` 会将内容修改到 `boxrig clipboard fixture`，`clipboard-read` 在获得允许时会将内容返回给子进程。默认情况下会拒绝附属终端的读取。通知和外部图像分别需要 `BOXRIG_ALLOW_NOTIFICATIONS=1` 和 `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`。

即使设置了许可，如果连接端没有该功能，也不会成功。例如，原生 Wayland 所附带的终端并未连接 OSC 52 provider。在 Windows 上，由 ConPTY 引起的控制序列重输出也会产生影响。请一并确认[按环境区分的对应情况](./reference/platform-support.md)。

## 案例列表

可执行文件的 `--list` 即为当前列表。以下是按用途汇总的所有情况。

| 用途 | 情况名 |
| --- | --- |
| 通信 | `transport-bytes` |
| 文字 | `text-ascii`、`text-cjk`、`text-combining`、`text-long-grapheme`、`text-ligatures`、`text-complex-scripts`、`text-bidi`、`text-emoji`、`text-ambiguous-width`、`text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| 光标·编辑 | `cursor-movement`、`character-editing`、`line-scrolling`、`tab-stops`、`erase-display`、`erase-line`、`selective-erase`、`margins`、`save-restore-soft-reset`、`cursor-style-protection` |
| 模式 | `standard-modes`、`private-modes`、`alternate-screen-modes`、`title-stack` |
| 装饰、颜色 | `sgr-attributes`、`sgr-ansi-colors`、`sgr-extended-colors`、`sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| 图片 | `kitty-image-static`、`kitty-image-external`、`kitty-animation-direct`、`kitty-animation-client`、`kitty-animation-loop`、`kitty-animation-compose` |
| 查询 | `query-cursor-position`、`query-device-status`、`query-device-attributes`、`query-modes`、`query-decrqss`、`query-colors`、`clipboard-read`、`notification-query`、`query-kitty-graphics`、`query-kitty-keyboard` |
| 对话输入 | `input-key`、`input-application-cursor`、`input-application-keypad`、`input-kitty-keyboard`、`input-paste`、`input-focus`、`input-mouse`、`input-ime-commit` |
| 窗口操作 | `frontend-resize`、`frontend-scrollback`、`frontend-font-zoom`、`frontend-ime-preedit` |
| 从未支持状态恢复 | `safe-no-op`、`unsupported-recovery` |

## 对应规格指南

控制序列与回复值请参阅[终端序列](./reference/terminal-sequences.md)，图像格式与上限请参阅[图像规格](./reference/graphics.md)，OS、IME、渲染的条件请参阅[按环境区分的对应情况](./reference/platform-support.md)。boxrig_term 的设置位于[附属终端](./boxrig_term.md)中。

[文档目录](./index.md)
