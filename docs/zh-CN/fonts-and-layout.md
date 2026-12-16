# 设置字体与屏幕布局

[English](../en/fonts-and-layout.md) · [العربية](../ar/fonts-and-layout.md) · [Español](../es/fonts-and-layout.md) · [Français](../fr/fonts-and-layout.md) · [हिन्दी](../hi/fonts-and-layout.md) · [日本語](../ja/fonts-and-layout.md) · [한국어](../ko/fonts-and-layout.md) · [Português](../pt/fonts-and-layout.md) · [Русский](../ru/fonts-and-layout.md) · 简体中文

在 boxrig UI 中，可以更改终端所使用的字体和字号，也可以指定替代字体和彩色字体。由于放大文字会改变能容纳在同一窗口中的行数和列数，因此会获取实际的单元格尺寸并将其反映到布局中。文字内容和列宽由 boxrig core 保存，而字体的选择与屏幕上的布局则由 UI 负责。

## 指定字体与字号

以下是用于将已创建的 X11 组件的字体更改为 16 DIP monospace 的函数。若继续进行组件布局和帧处理，即可以新尺寸显示文字。通过通用的 `boxrig_font_specification`，可指定字族、字号、粗细、字形、行距、备用字体等。

```c
#include <boxrig/x11.h>

boxrig_ui_status set_terminal_font(boxrig_x11_terminal_component *component)
{
    const boxrig_font_family family = {
        .name = "monospace", .name_length = 9,
        .resource_id = BOXRIG_FONT_RESOURCE_NONE
    };
    boxrig_font_specification font = boxrig_font_specification_default();
    font.families = &family;
    font.family_count = 1;
    font.size_dip = 16.0f;
    return boxrig_x11_terminal_component_set_font_specification(component, &font);
}
```

DIP 是以 1/96 英寸为基准的单位。设置成功时会被复制，失败时会保留先前的设置和有效尺寸。GTK、Wayland、Win32 也都有对应的 setter。屏幕上的文字会在常规布局和帧处理完成后发生变化。

## Unicode 与替代字体

在默认的 Unicode 单元格中，core 会基于 Unicode 18.0.0 保存字符组合与列宽，UI 会从可用字体中选择字形。在使用 UTF-8 的连接中，可使用标准解码器处理多语言正文。当通信对方使用其他字符编码时，请根据连接注册转换器。[字符编码转换器的使用方法](./encoding-hooks.md)

如“①”所示，能够在 Unicode 下既作为单列又作为双列处理的字符称为模糊宽度字符。在生成终端时，通过 `boxrig_terminal_config.ambiguous_width` 选择宽度，默认值为 `BOXRIG_AMBIGUOUS_WIDTH_NARROW`，即单列。若要固定为双列，请指定 `BOXRIG_AMBIGUOUS_WIDTH_WIDE`。若是依赖字体的情况，请指定 `BOXRIG_AMBIGUOUS_WIDTH_FONT`。
在依赖字体模式下，根据实际使用的字体的字宽来确定列数。字宽是指移动到下一个字符的距离，替代字体以及粗体和斜体也会反映在测量中。该宽度会统一用于渲染、光标、换行和选择。请将其与连接目标应用程序所预期的宽度相匹配后进行指定。分类依据请参阅 [Unicode 的 East Asian Width](https://www.unicode.org/reports/tr11/tr11-46.html) 和 [字符数据](https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt)。

在指定 1 列/2 列时，会按照已分配字形的那列宽度来显示字形。即使更改字体，保存正文的列数也不会改变。

在依赖字体模式下，使用将送假名宽度除以单元格宽度并向上取整所得的列数。例如，若为 2.1 个单元格，则预留 3 列，并将原宽度的字形置于中央。左右边距各为 0.45 个单元格，不会向要复制的正文添加空白。普通英数字、全角字符和表情符号的列数不会因此设置而改变。

GTK、X11、Wayland、Win32 终端组件会在接收输入之前连接字体测量。在依赖字体的终端中，更改字体或缩放比例时，会重新测量并重新布局包含回滚历史的正文。终端连接会保持不变。单独使用 X11、Win32、OpenGL 渲染器时，请在输入之前以及更改字体之后调用 `boxrig_*_renderer_bind_view()`。即使在渲染器的公共生命周期中准备帧时，也会连接测量。仅使用核心时，请向 `boxrig_terminal_set_font_width_resolver()` 注册同步回调。回调返回发送宽度与单元格宽度的比值。

如果没有仪表，或无法获得有效的测量值，则会变为1列。即使移除仪表，也会保留原有的正文和列数。单个字符最多为255列，超过该限制的测量值将变为`LIMIT_EXCEEDED`。宽度超过屏幕宽度的字符会暂时以1列保存，待再次扩展至足够宽度时再重新测量。由于无法从字体得知连接目标应用的预期列数，请根据需要使用1列/2列指定。

替代候选可限制为整个系统、仅已注册资源、仅指定 family。使用字体文件和内存的注册 API 时，可以指定应用程序自带的字体。请在各注册 API 中确认文件的生命周期和内存复制条件。字体本身的再分发条件也须遵循该字体的许可证。

## 与 TUI 的字符宽度和单元格顺序相匹配

TUI 是一个通过指定终端的行和列来放置边框和字符的应用程序。要使渲染位置一致，需让 TUI 与终端的字符宽度和排列顺序保持一致。该库及配套终端 `boxrig_term` 默认使用以下两项设置。

即使接收到指定表情符号显示的 VS16（U+FE0F），也不会增加原始字符宽度。生成终端时，`boxrig_terminal_config.emoji_variation_width` 的默认值为 `BOXRIG_EMOJI_VARIATION_WIDTH_PRESERVE`。例如，心形与 VS16 的组合仍保持为一列，从而防止覆盖为显示而分配区域的右侧。原本宽度较宽的表情符号、国旗和键帽的列宽不会改变。宽度测量、分割接收、换行和调整大小也采用相同策略。

屏幕上的文字会按照终端所持有的单元格排列顺序进行显示。组件和 GTK 小部件的默认值为 `BOXRIG_TEXT_DIRECTION_LOGICAL`。用于整理阿拉伯字母等字形的处理将继续使用，点击位置和选区也会对应单元格顺序。

也可以通过 API 选择传统模式。在 VS16 中将列数扩展为两列的设置是 `BOXRIG_EMOJI_VARIATION_WIDTH_WIDE`，执行双向文字排序的设置是 `BOXRIG_TEXT_DIRECTION_AUTO`。`FORCE_LTR` 和 `FORCE_RTL` 用于指定段落基准方向，并会对段落内的文字进行排序。

## 复杂字符与彩色字体

在 Linux 上使用 Pango 系，在 Windows 上使用 DirectWrite 系来布局字符。组合字符、双向字符和合字，其保存的逻辑位置与屏幕上的位置未必一致。复制和选择会使用字符布局的对应关系。

可以指定 OpenType 特性和可变字体的轴，但可用功能取决于渲染系统和字体。是否允许彩色字符由 `boxrig_font_rendering_policy.color_glyphs` 指定。仅允许并不会意味着能够显示所有带颜色的字体格式。请确认实际能力以及缺失字符的诊断情况。

Cairo 的边框渲染可通过 `boxrig_font_rendering_policy.box_drawing` 进行选择。默认值 `BOXRIG_BOX_DRAWING_CONSERVATIVE` 会复用工作图像，并绘制与传统方式相同的像素。若要使用单独的临时图像，请指定 `BOXRIG_BOX_DRAWING_LEGACY`。`BOXRIG_BOX_DRAWING_BULK` 用于批量渲染轮廓不重叠的不透明边框，因此轮廓像素可能会发生变化。
在 GTK3、GTK4、Wayland 中，通过目标输出的 `get_font_rendering_policy()` 获取设置，修改 `box_drawing` 后将其传递给 `set_font_rendering_policy()`。这也会反映到正在显示的边框上。

## 行数和列数与显示尺寸

分别确定终端的行数和列数以及窗口的像素尺寸。通过组件的 `get_effective_metrics()` 获取单元格尺寸，并将实际分配的区域传递给 `allocate()`。根据返回的布局和变更请求，调整 boxrig core 和 PTY 的大小。

如果字体更改失败，则将继续使用旧的生效尺寸进行显示。请勿将基于请求时的字体大小自行推测出的尺寸，作为成功值反映到终端中。

## DPI、缩放比例、缩放

DPI 是输出分辨率，缩放倍数是由 UI 或合成器带来的额外放大率。公共的渲染设置会分别保存这两者。在 Wayland 中，布局为 surface 的逻辑坐标，渲染目标为物理像素。

组件的视觉缩放会结合输入位置、IME 和布局来推进更改。即使所期望的更改已被接受，父级的尺寸请求或新帧也可能尚未完成。请继续正常的帧处理，并向尺寸请求返回完成状态。

## 多个视图与大小更改

可以将多个视图连接到同一模型。但是，需要与终端的行数和列数以及共同的字符尺寸保持一致，且布局的决定因素只有一个。无法从专用于显示的连接中确定相互冲突的尺寸。

如果配置发生冲突，请确认 `UNAVAILABLE` 等结果，然后选择分离模型，或采用使用相同有效尺寸的配置。有关父级、模型和视图的责任，请参阅[基本概念](./architecture.md)和[环境别指南](./index.md#集成到应用程序)。

[字体与字符布局 API](../../include/boxrig/ui/text_layout.h)、[文档目录](./index.md)

在 GTK3 中，可通过 `boxrig_gtk3_terminal_widget_set_grid_padding` 指定四边的内边距。单位为逻辑像素，默认值为 0。在自带的 GTK3 终端中，可通过环境变量 `BOXRIG_GRID_PADDING` 指定。内边距处会显示终端背景。单元格的点击位置以扣除内边距后的首个单元格为基准。

在默认的 `BOXRIG_UI_GRID_AUTO` 下，只要包含换行的所有行都能容纳，就会将内容上对齐。当输出不再能容纳时，会将最后一行对齐到底部，并根据顶部剩余的高度显示紧邻的前一条回滚历史行的下部。向终端内应用程序通知的行数，仅统计整行都能容纳的行。无论采用哪种布局，四边的内边距都会保持不变。

要在 GTK3 中始终向上对齐，请将 `BOXRIG_UI_GRID_TOP` 传递给 `boxrig_gtk3_terminal_widget_set_grid_alignment`。未填满一行的高度将作为底部边距。在水平方向上，始终左对齐，并渲染至整个列能够容纳的右端位置。

若要在普通窗口中按单元格粒度拖动边框，请将窗口和活动终端传递给 `boxrig_gtk3_terminal_widget_set_geometry_hints`。在最大化或平铺布局时，将使用窗口管理器分配的尺寸。
