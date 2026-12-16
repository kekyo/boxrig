# 选择渲染方式

[English](../en/renderers.md) · [العربية](../ar/renderers.md) · [Español](../es/renderers.md) · [Français](../fr/renderers.md) · [हिन्दी](../hi/renderers.md) · [日本語](../ja/renderers.md) · [한국어](../ko/renderers.md) · [Português](../pt/renderers.md) · [Русский](../ru/renderers.md) · 简体中文

boxrig UI 可用于将终端显示在现有窗口中的配置，也可用于将终端渲染到应用程序的 GPU 渲染目标中的配置。对于窗口中的布局，需选择环境专用组件。对于输出到应用程序的 FBO 或 texture，则需选择渲染器。用于保存终端字符和属性的 boxrig core 在这两种配置中均通用。

如果需要全部自行实现渲染，也可以从 core 获取单元格。其最小示例请参见 [README](../../README_zh-CN.md#在无显示界面的情况下解析终端输出)，实现步骤请参见 [面向 core 的逐步指南](./step-by-step/step-by-step-core.md)。

## 标准组件与渲染 API

使用组件后，可以统一处理输入、布局、字体、渲染目标以及显示完成。首先请从[X11](./platforms/x11.md)、[GTK](./platforms/gtk.md)、[Wayland](./platforms/wayland.md)、[Win32](./platforms/win32.md)中选择环境。

仅使用渲染器时，视图的生成、分配、帧的接收、原生显示以及资源的生命周期均由应用程序管理。接收数据与模型的同步在两者中是通用的。

## 选择渲染方式

| 方式 | 主要用途 | 应用程序需提供的内容 |
| --- | --- | --- |
| Pango/Cairo | Linux 标准组件 | 父窗口、GTK 容器、父 surface 等 |
| DirectWrite/GDI | Win32 标准组件 | 父窗口 |
| OpenGL 组件 | X11、Wayland、Win32 的 GPU 显示 | 对应的父对象与事件循环 |
| GTK 的 OpenGL 设置 | GTK 小部件内的 GPU 显示 | GTK 的布局与帧连接 |
| OpenGL 渲染器 | 向应用 FBO 等进行渲染 | context、函数解析、渲染目标及其世代 |
| Direct3D 11 组件 | Win32 GPU 显示与透明 | 符合条件的父窗口 |
| Direct3D 11 渲染器 | 向应用的 texture 进行渲染 | device 与渲染目标 |

无论采用哪种方式，终端的字符和属性都会保留在 core 中。渲染方式的选择并不属于更改终端协议的操作。即使在未链接任意渲染库的配置下，也可以使用标准组件。

## 方块字符的渲染方式

在标准渲染器中，`█` 和 `▀` 等实心方块字符均为与单元格尺寸相匹配的矩形。这样可以使相邻方块的边界对齐，避免因字体字符边缘而产生的间隙以及彩色条纹。由于该设置会按视图分别保存，因此可以用不同方式显示同一模型。

如果使用字体的字形，请更改视图的创建设置。

```c
boxrig_ui_view_config config = boxrig_ui_view_config_default();
config.block_glyph_mode = BOXRIG_UI_BLOCK_GLYPH_FONT;
```

在已创建的 `view` 中，可通过以下 API 切换到矩形渲染。一旦设置发生变化，即使没有来自终端的额外输入，也会要求重新渲染。

```c
boxrig_ui_status status = boxrig_ui_view_set_block_glyph_mode(
    view, BOXRIG_UI_BLOCK_GLYPH_RECTANGLES);
```

如果 `status` 为 `BOXRIG_UI_OK`，则表示设置成功。当前设置可通过 `boxrig_ui_view_get_block_glyph_mode(view)` 获取。默认值为 `BOXRIG_UI_BLOCK_GLYPH_RECTANGLES`。

矩形渲染的对象是 [Unicode Block Elements](https://www.unicode.org/charts/PDF/U2580.pdf) 中的 U+2580 至 U+2590 以及 U+2594 至 U+259F 这 29 个字符。对于带有点阵填充的 `░`、`▒`、`▓`、包含组合字符等的块、边框字符、IME 输入中的字符，则会使用字体。即使更改渲染方式，终端中保留的字符、字符宽度以及要复制的内容也不会改变。两列宽的块会形成两个列的矩形，其颜色、选择、光标、闪烁均遵循与普通字符相同的设置。
有关 API 的详细信息，请参阅 [view.h](../../include/boxrig/ui/view.h)。

## 准备 OpenGL 的渲染目标

[OpenGL 公开 API](../../include/boxrig/render/opengl.h) 面向 OpenGL 3.3 core 或 OpenGL ES 3.0。应用程序会传递 current context、函数解析回调以及 context 和线程的标识信息。库不会创建 context，也不会擅自切换到 current。

渲染目标可以使用 RGBA8、sRGB8 alpha8 和不透明 RGB8。请明确指定 alpha 的解释、物理像素尺寸以及单调递增的世代。由于 RGB8 没有 alpha 通道，请指定 `BOXRIG_GL_ALPHA_OPAQUE`。RGB8 可用于名称非 0 的帧缓冲区，因为可以验证其没有 alpha。当前渲染目标的契约不接受多采样。
详细条件见 [runtime.h](../../include/boxrig/render/runtime.h)。

首先使用[可运行的 FBO 示例](../../examples/opengl_renderer/main.c)，即可从 context 的生成到像素的确认进行追踪。SDK 为 `make install-render-ogl PREFIX=...`，pkg-config 名为 `boxrig-render-ogl`。

## 渲染完成与重渲染

以下是将终端渲染到应用程序的 FBO 并接收该渲染结果的函数。请在准备好渲染器以及与之对应的生命周期、已完成布局与同步的 UI 视图之后再调用该函数。此为不包含窗口显示、一旦采用 FBO 像素即视为完成的摘录。

```c
#include <boxrig/ui/renderer_lifecycle.h>

boxrig_renderer_status draw_frame(boxrig_renderer_lifecycle *lifecycle,
    boxrig_ui_view *view, uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_renderer_lifecycle_prepare_frame(
        lifecycle, view, NULL, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Accept the off-screen result without presenting a window. */
    return boxrig_renderer_lifecycle_accept_frame(lifecycle, &token);
}
```

在要显示到窗口的应用中，应在 prepare 之后判断显示处理的成败。成功时调用 accept，取消时调用 abort。在调用 accept 之前，需要重新渲染的范围会被保留。从 prepare 到 accept 或 abort，请维持视图和渲染资源。

渲染器本身不执行交换、像素回读以及直至完成时的阻塞等待。在将显示与等待交由组件处理的架构中，它会遵循该组件的 activity 以及事件契约。

## 渲染目标的重新生成

如果尺寸发生变化，则准备一个新的渲染目标，并随新世代一起传递。请勿将旧世代的帧接收至新的渲染目标。更改失败时的状态将通过返回值和诊断信息进行确认。

如果 context 本身丢失，则不会使用旧的标识信息继续渲染，而是重新构建资源和生命周期。由于模型和终端可以独立于渲染目标保存，因此无需丢失通信内容即可重新生成显示部分。

## Direct3D 11与自定义实现的指南

[Direct3D 11 组件](./d3d11-component.md)负责处理至窗口显示为止的部分，[Direct3D 11 渲染器](./d3d11-renderer.md)负责处理向应用所属的渲染目标进行输出。

若要实现自定义渲染方式，请确认 [视图](../../include/boxrig/ui/view.h) 与 [生命周期](../../include/boxrig/ui/renderer_lifecycle.h) 的公开契约。不仅需要读取终端状态，还需要处理重绘范围、字符布局、选择与 IME 的叠加渲染，以及帧的接收。

[文档目录](./index.md)
