# 按视图分别校正颜色

[English](../en/color-filters.md) · [العربية](../ar/color-filters.md) · [Español](../es/color-filters.md) · [Français](../fr/color-filters.md) · [हिन्दी](../hi/color-filters.md) · [日本語](../ja/color-filters.md) · [한국어](../ko/color-filters.md) · [Português](../pt/color-filters.md) · [Русский](../ru/color-filters.md) · 简体中文

使用 boxrig UI 的颜色校正后，可以同时以普通颜色和高对比度显示同一个终端。该功能可在不更改 boxrig core 所保存的字符和颜色的情况下，更改每个视图的渲染颜色。

## 颜色校正能实现的功能

可根据要渲染的对象更改颜色，例如单元格、背景、光标、选择或搜索框、链接的悬停效果、IME 等。文字、属性以及要复制的正文均不会改变。背景的 alpha、Kitty 图像、彩色文字本身所对应的像素均不属于此校正的对象。

## 注册校正函数

以下是将单元格和 IME 的文字颜色更改为白色的示例。`white_text()` 是用于选择颜色的回调函数，`use_white_text()` 是用于将其注册到已创建的 UI 视图的函数。注册后，请在应用程序中继续进行常规帧处理。

```c
#include <boxrig/ui.h>

static boxrig_ui_color_filter_result white_text(
    const boxrig_ui_color_filter_input *input, void *context)
{
    (void)context;
    /* Keep the original colors for targets that are not changed below. */
    boxrig_ui_color_filter_result colors =
        boxrig_ui_color_filter_result_default(input);

    if (input->target == BOXRIG_UI_COLOR_CELL ||
        input->target == BOXRIG_UI_COLOR_IME)
        colors.foreground = (boxrig_rgb){255, 255, 255};
    return colors;
}

boxrig_ui_status use_white_text(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_color_filter(view, white_text, NULL);
}
```

继续正常的帧处理后，目标前景色会变为白色。首先在 default 函数中接收原始颜色，仅覆盖需要更改的项目。不会通过校正来显示具有隐藏属性的字符。

## 字符、背景、光标的颜色

输入包含已解析的原始颜色、颜色来源、属性以及选择或焦点状态。RGB 为未乘以 alpha 的 sRGB。单元格的 `background_opacity` 会传入应用了视图[单元格背景模式](./background.md#仅将指定的单元格背景设为不透明)后的值。无法通过校正函数更改 alpha 或颜色来源。由于反转等已应用，切勿在校正端重复相同的反转。

当仅对特定字符范围进行减光等情况时，可以指定 text annotation 的 `COLOR_TAG` 和 `color_tag`。由于相同的值会传递给单元格的校正输入 `annotation_color_tag`，因此可以在保持原始前景色和反转状态的情况下进行调整。该标签也会包含在颜色缓存输入中，对于单元格以外的渲染对象则设为 0。若仅添加下划线并保留终端指定的双线等，则需同时使用 `UNDERLINE_STYLE` 和 `UNDERLINE_FALLBACK`。仅对原本没有下划线的字符应用 annotation 的下划线。在自定义渲染器中，可通过 `boxrig_ui_annotation_underline_style()` 获得相同结果。

如果是下划线跟随前景色的设置，则会配合返回的前景色进行修正。在光标和边框的修正中，也可以参考背景已修正的单元格颜色。闪烁相位不会传递给修正函数。仅当相位发生变化时，才会重新使用已修正的颜色。

## 配置的更新与释放

若输入相同且设置相同，请将其设为返回相同结果的函数。不保证调用次数或调用顺序。不适用于通过未通知的外部状态或当前时间来改变结果的使用方式。

context 由应用程序拥有。若更改了内容，请使用 `boxrig_ui_view_invalidate_colors()` 请求重新计算。取消操作为 `set_color_filter(view, NULL, NULL)`。请在取消操作或视图的销毁完成之前保留 context。请勿在回调期间更新、渲染或销毁相同的视图或模型。

## 使用独立渲染的限制

在自定义渲染器中，通过 `boxrig_ui_color_resolve_cell()` 解析原始显示颜色，并统一选择等状态后，将其传递给 `boxrig_ui_view_resolve_colors()`。结果会与相应的渲染处理一起保存，不会重新投入至下一次校正输入中。

在[可运行的示例](../../examples/ui/color_filter.c)中，会根据背景亮度选择黑白，并可确认设置的更新与取消。同时也会验证保存在 core 的单元格中的颜色是否不变。当保留量超过设置上限时，或在校正过程中再次进入时，请将其视为失败。

[颜色校正API](../../include/boxrig/ui/color.h)、[视图API](../../include/boxrig/ui/view.h)、[文档目录](./index.md)
