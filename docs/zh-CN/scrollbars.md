# 处理滚动位置与滚动条

[English](../en/scrollbars.md) · [العربية](../ar/scrollbars.md) · [Español](../es/scrollbars.md) · [Français](../fr/scrollbars.md) · [हिन्दी](../hi/scrollbars.md) · [日本語](../ja/scrollbars.md) · [한국어](../ko/scrollbars.md) · [Português](../pt/scrollbars.md) · [Русский](../ru/scrollbars.md) · 简体中文

在 boxrig UI 中，您可以滚动阅读过去的输出，并返回到当前的输出位置。有两种方式，使用组件附带的标准栏，以及连接应用程序的栏。回滚历史的范围和当前位置由 boxrig core 管理，可从 UI 中获取和修改。

## 处理滚动位置

以下是用于将应用程序自行管理的 UI 视图恢复至当前输出位置的函数。需要传入已创建并已同步的视图，以及指向接收是否发生移动的 `bool` 变量的指针。若要使用标准组件的栏，请前往[标准栏的设置](#设置标准栏)。

```c
#include <boxrig/ui.h>

boxrig_ui_status scroll_to_output(boxrig_ui_view *view, bool *changed_out)
{
    return boxrig_ui_view_apply_scrollbar_action(
        view, BOXRIG_SCROLLBAR_BOTTOM, 0, changed_out);
}
```

如果正在查看回滚历史的中途，则会跳转至最新位置。若已处于同一位置、无回滚历史，或在 alternate 画面中，则不会发生任何变化。结果可通过返回值和 `changed_out` 两者来确认。

`apply_scrollbar_action()`在更改位置时也会同步模型。应用程序会推进所需的帧处理，并渲染新位置。通过`get_scrollbar_state()`可以获取以下状态。

| 状态 | 含义 |
| --- | --- |
| `history_rows` | 换行后的回滚历史行数 |
| `viewport_rows` | 显示区域的行数 |
| `viewport_offset` | 从当前输出位置向回滚历史方向回退的行数 |
| `position` | 最旧为 0，当前输出位置为 `history_rows` 的位置 |
| `enabled` | 当前屏幕上是否可以移动回滚历史 |
| `revision` | 状态发生变化时更新的编号 |

前 5 个项目位于 `state.model` 内。同一模型的视图会共享滚动位置和 revision。revision 的比较仅在同一模型仍然存在期间有效。

## 更改回滚历史容量

保存到 primary 画面的回滚历史上限以物理行为单位。可在运行期间通过 `boxrig_terminal_set_scrollback_capacity()` 进行更改，当前值可通过 `boxrig_terminal_scrollback_capacity()` 获取。增加时保留现有回滚历史，减少时则立即从最旧的行开始丢弃。指定 0 时会清除回滚历史。可指定的最大值为 `BOXRIG_SCROLLBACK_CAPACITY_MAX`。若因超过上限或内存不足而失败，则容量、回滚历史、显示位置等均不会发生更改。
如果直接修改了 core，请在同步当前使用的 UI 模型之后，再继续进行帧处理。

## 选择回滚历史压缩方式

生成后立即的终端会以未压缩方式保存回滚历史。若要减少用于屏幕外回滚历史的内存，可针对每个终端使用 `boxrig_terminal_set_scrollback_compression()` 选择压缩方式。

| 指定值 | 保存方式 |
| --- | --- |
| `BOXRIG_SCROLLBACK_COMPRESSION_NONE` | 无压缩（默认） |
| `BOXRIG_SCROLLBACK_COMPRESSION_PACKED` | 按行汇总单元格的字符与属性的自定义格式 |
| `BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1` | 汇总自定义格式的行后，以 DEFLATE 1 级进行压缩 |

已持有的回滚历史也是切换的对象。如果无法确保切换所需的内存，则会返回 `BOXRIG_STATUS_OUT_OF_MEMORY`，此时仍可按原有方式查看回滚历史。当前设置通过 `boxrig_terminal_scrollback_compression()` 获取。

无论采用哪种方式，当前显示的行和写入目标的屏幕均不压缩。滚动、选区复制和搜索均使用现有 API。

## 设置标准栏

显示策略为 ALWAYS、AUTO、NEVER。常量的前缀为 `BOXRIG_UI_SCROLLBAR_`。默认的 ALWAYS 会始终预留区域，当无法移动时则将其设为无效显示。AUTO 仅在可进行回滚历史移动时才显示，NEVER 则将宽度归还给正文。

通过各组件的 `set_scrollbar_visibility()` 进行设置，并通过 `get_scrollbar_visibility()` 获取请求和实际布局。若 `pending` 为真，则布局或行列数的更改尚未完成。即使隐藏滚动条，回滚历史也不会消失，但正文列数可能会发生变化。

在 X11 和 Win32 中，可通过生成设置的 `scrollbar_presentation` 选择原生子滚动条或渲染区域内的滚动条。若以 NONE 生成，则仅更改显示策略也不会添加标准滚动条。Wayland 的默认值为渲染区域内的滚动条。

在 GTK 中，会在将终端小部件添加到父容器之前，使用 `create_scroll_container()` 生成标准容器。请由应用程序接管返回的浮动引用，并放置该容器。请勿自行覆盖创建后的 GTK 端显示策略，而应使用 boxrig 的设置。

## 连接应用端的栏

在帧处理中读取状态，仅在 revision 发生变化时更新条的区间和位置。若直接修改 core，则需先同步模型。仅获取状态时，不会执行位置变更或消耗重绘信息。

条状栏的操作会转换为 LINE_UP/DOWN、PAGE_UP/DOWN、TOP、BOTTOM、POSITION。POSITION 的值是以最旧者为 0 的绝对位置。其他操作不使用位置参数。

请确保反映状态的通知显示在栏中时，不会再次成为对终端的操作。[X11](../../examples/x11/external_scrollbar.h)、[Win32](../../examples/win32/external_scrollbar.h)、[GTK 3](../../examples/gtk3/external_scrollbar.h)、[GTK 4](../../examples/gtk4/external_scrollbar.h)、[Wayland](../../examples/wayland/external_scrollbar.h)的连接示例中均包含此处理。

## 更改配置与倍率

标准栏所确保的宽度在 X11 和 Win32 中为像素，在 GTK 和 Wayland 中为逻辑像素。原生 Wayland 的默认值为 14 逻辑像素。对于外部栏，布局和缩放由应用端管理。

当更改发生冲突时，将返回 `BUSY`，且不接受新的策略。接受后，将完成常规的事件、帧及行数和列数更改。如果在拖动期间隐藏条，该拖动将结束，且剩余的释放事件不会被转发至终端输入。

## 在演示中验证

可以通过指定 `BOXRIG_SCROLLBAR=auto` 等来启动[附属终端](./boxrig_term.md)。若已明确指定，则通过 Ctrl＋Shift＋F9 在 ALWAYS、AUTO、NEVER 之间切换。未设置时为 ALWAYS，且不会采用此快捷键。

对于自定义绘制的滑块，可以使用 `boxrig_scrollbar_calculate_thumb()` 和 `position_from_thumb()`。定义及各状态的含义请参阅[公开头文件](../../include/boxrig/ui/scrollbar.h)。

[文档目录](./index.md)
