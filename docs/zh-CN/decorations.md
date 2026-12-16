# 更改光标与选区的外观

[English](../en/decorations.md) · [العربية](../ar/decorations.md) · [Español](../es/decorations.md) · [Français](../fr/decorations.md) · [हिन्दी](../hi/decorations.md) · [日本語](../ja/decorations.md) · [한국어](../ko/decorations.md) · [Português](../pt/decorations.md) · [Русский](../ru/decorations.md) · 简体中文

在 boxrig UI 中，可以将光标改为细竖线，也可以用颜色填充选区。由于形状和颜色可以针对每个视图进行指定，因此也可以以不同外观显示同一个终端。boxrig core 所保存的字符属性以及要复制的范围本身均不会被更改。

## 设置光标

以下是用于将光标设为竖线并停止闪烁的函数。传入已创建的 UI 视图，继续进行常规帧处理后，外观将会发生变化。关于视图的创建与渲染，请参阅 [面向 UI 的逐步指南](./step-by-step/step-by-step-ui.md)。

```c
#include <boxrig/ui.h>

boxrig_ui_status use_steady_bar(boxrig_ui_view *view)
{
    boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
    style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
    style.blink = BOXRIG_UI_CURSOR_BLINK_STEADY;
    style.line_width_dip = 2.0f;
    return boxrig_ui_view_set_cursor_style(view, &style);
}
```

完成常规渲染后，逻辑上可显示的光标将变为 2 个 DIP 的竖线。线宽会根据 DPI 和输出缩放率舍入为像素，并限制在单元格范围内。来自终端的光标隐藏、由 IME 实施的抑制以及基于焦点的条件仍继续有效。

## 根据焦点改变填充方式

对于全框、竖框和下划线框，分别指定 BLOCK、BAR 和 UNDERLINE。将 `presentation` 设为 FOCUSED 时，输入焦点存在期间会填充该框，焦点移出期间则会绘制相同外形的轮廓。请将焦点状态通知给 `boxrig_ui_view_set_focused()`。在 boxrig 的标准控件中，会自动进行通知。

```c
boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
style.presentation = BOXRIG_UI_CURSOR_PRESENTATION_FOCUSED;
style.box_width_dip = 4.0f;
style.line_width_dip = 1.0f;
style.blink = BOXRIG_UI_CURSOR_BLINK_ENABLED;
boxrig_ui_view_set_cursor_style(view, &style);
```

`box_width_dip` 是竖向盒子的宽度与下划线盒子的高度，`line_width_dip` 是轮廓的宽度。默认值为 4 DIP 和 1 DIP。根据输出 DPI 和缩放比例舍入为像素，并使其容纳在单元格内。盒子的位置位于单元格的左端或下端。在较小的单元格中，将不再有镂空空间，轮廓也会显示为与填充相同的样式。若始终填充，请选择 FILL。若始终绘制轮廓，请选择 OUTLINE。

闪烁仅在拥有焦点期间进行，焦点返回时则从显示相位开始。即使将闪烁设为 STEADY，着色仍有效。来自终端的隐藏指定以及 IME 转换期间的抑制，对任何形状均优先生效。全框着色会以可读文字的颜色叠加，被隐藏属性或文字闪烁消除的文字则不予显示。

块状形状的宽度会与该位置字符所占的列数相匹配。全角字符会覆盖 2 个单元格，即使将光标移至后半部分单元格，也会覆盖整个相同字符。组合字符和复合表情符号也会作为终端所保持的一整段字符来处理。半角字符和空单元格的宽度为 1 个单元格。轮廓与填充使外形保持一致。

## 来自终端的形状指定

默认 style 会使形状、颜色和闪烁遵循终端的指定。当使用终端的 DECSCUSR 所提供的 block、underline、bar 时，应将 shape 设为 TERMINAL。

block 的默认显示为轮廓。将 `block_presentation` 设为 FILL 时，会填充单元格，并以可辨认文字的颜色叠加显示。即使指定了 BLOCK，也可使用此项。OUTLINE、UNDERLINE、BAR 不使用此项。`presentation` 的默认值 DEFAULT 会使用这种传统的指定方式。对于其他值，则以 `presentation` 优先于各形状各自的 `block_presentation`。
颜色可以跟随终端的光标颜色，也可以更改为固定 RGB。

使用 `reset_cursor_style()` 可将视图恢复为默认设置。这并非重置终端的 DECSCUSR 或 OSC 12 状态的操作。

## 更改选区的外观

在 `boxrig_ui_selection_style` 中，可从轮廓和填充两者中选择，并指定背景色、文字色、边框颜色以及不透明度。默认为蓝色轮廓。可通过 `set_selection_style()` 复制该样式，也可通过 `reset_selection_style()` 恢复为默认样式。

填充的 alpha 与边框的 alpha 是相互独立的。也可以选择是将文字颜色保持原样，还是设为固定颜色。由于这些是显示上的更改，因此会保留所选内容的逻辑范围以及快照的正文。

## 与颜色校正及闪烁相结合

确定装饰颜色后，应用[颜色校正](./color-filters.md)。光标的 FILL 会使用校正后的颜色和底色来绘制字符。选择的填充和边框也会分别成为对应的校正对象。

闪烁的启用/禁用及间隔由[闪烁设置](./blinking.md)管理。即使 style 要求闪烁，若视图的光标闪烁已禁用，则为固定显示。对于通过 concealed 或字符闪烁而隐藏的字符，不会通过选择或光标填充使其显现。

## 按视图分别进行更改

即使共享同一个终端和模型，style 仍由各个视图保持。例如，仅将正在操作的视图设为竖条，其他视图则可使用终端的指定。更改后，请按照常规的帧请求进行渲染。

演示的切换操作已汇总在[boxrig_term](./boxrig_term.md)中。style的所有项以及值的条件，请参阅[公开头文件](../../include/boxrig/ui/decoration.h)。

[文档目录](./index.md)
