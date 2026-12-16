# 公开 API 索引

[English](../../en/reference/api.md) · [العربية](../../ar/reference/api.md) · [Español](../../es/reference/api.md) · [Français](../../fr/reference/api.md) · [हिन्दी](../../hi/reference/api.md) · [日本語](../../ja/reference/api.md) · [한국어](../../ko/reference/api.md) · [Português](../../pt/reference/api.md) · [Русский](../../ru/reference/api.md) · 简体中文

可根据您想要执行的操作，例如终端输出的解析、字符串搜索、嵌入到窗口中等，来查找公开头文件。对于不使用屏幕的处理以及自定义渲染，请使用 boxrig core。对于针对不同环境的渲染和输入接收，请使用 boxrig UI。公开 API 为 C99，也可从 C++ 调用。

最小代码和结果请参见[README的实现示例](../../../README_zh-CN.md#实现示例)，对象之间的关系请参见[基本概念](../architecture.md)。以下是按用途划分的索引。各个 API 的条件可在链接指向的头文件注释中确认。

## 与 boxrig core 通信

| 用途 | 公开头文件 | 指南 |
| --- | --- | --- |
| core的功能选择、分发SDK的设置值 | [config.h](../../../include/boxrig/config.h) | [功能定义与默认值](../core-features.md#功能定义与默认值) |
| 终端生成、解析、单元格、回滚历史、发送、主机请求 | [terminal.h](../../../include/boxrig/terminal.h) | [core step-by-step](../step-by-step/step-by-step-core.md) |
| 字符编码转换、输出预留、转换后的接收通知 | [terminal.h](../../../include/boxrig/terminal.h) | [转换器的注册与切换](../encoding-hooks.md) |
| 字符串、选择、搜索、监控、识别、图像、时钟 | [terminal.h](../../../include/boxrig/terminal.h) | [字符串](../text.md)、[图像规格](./graphics.md) |
| 任意字符串的正则表达式、捕获、匹配前的名称验证 | [regex.h](../../../include/boxrig/regex.h) | [正则表达式](../regex.md) |
| 非阻塞通信会话 | [session.h](../../../include/boxrig/session.h) | [会话](../sessions.md) |
| POSIX 的 fd 与 PTY | [posix.h](../../../include/boxrig/posix.h) | [会话](../sessions.md) |
| Win32 通信与 PTY | [session.h](../../../include/boxrig/win32/session.h)、[pty.h](../../../include/boxrig/win32/pty.h) | [Win32](../platforms/win32.md) |

显示终端正文时，可通过 `boxrig_terminal_get_text_fragment()` 返回的 `boxrig_text_fragment_view.projected_end_column` 获取逻辑行的正文结束位置。该值是逻辑行的列号，包含作为字符输出的末尾空白，但不包含已被删除的单元格。对于因自动换行而分成的每一条物理行，都会返回同一逻辑行的正文结束位置。

在正文后方留有空白的逻辑行中，若使用常规选择选中正文紧随其后的 1 个单元格，则可以选择该行与下一逻辑行之间的换行符。若选中直至换行符，则复制内容中会包含 LF（`\n`）。若仅选中换行符，则只会包含 LF。选择的填充和轮廓不会扩展到正文后方的未使用单元格。矩形选择的范围将独立于此常规选择的规则进行处理。

## UI与输入

| 用途 | 公开头文件 | 指南 |
| --- | --- | --- |
| 模型、变更的同步 | [ui.h](../../../include/boxrig/ui.h) | [基本概念](../architecture.md) |
| 视图、布局、帧、通用component | [view.h](../../../include/boxrig/ui/view.h)、[component.h](../../../include/boxrig/ui/component.h) | [UI step-by-step](../step-by-step/step-by-step-ui.md) |
| 键、快捷键、粘贴 | [input.h](../../../include/boxrig/ui/input.h)、[shortcut.h](../../../include/boxrig/ui/shortcut.h)、[input_text.h](../../../include/boxrig/ui/input_text.h) | [收发设置](../terminal-io.md) |
| IME的预编辑文本、候选项、可编辑文档 | [composition.h](../../../include/boxrig/ui/composition.h)、[candidates.h](../../../include/boxrig/ui/candidates.h)、[editable.h](../../../include/boxrig/ui/editable.h) | [输入与IME](../input-ime.md) |
| 直接IME方式、连接状态、选择理由的诊断 | [ime.h](../../../include/boxrig/ime.h) | [输入路径的选择](../input-ime.md#选择输入路径) |
| 字体与字符布局 | [text_layout.h](../../../include/boxrig/ui/text_layout.h) | [字体与布局](../fonts-and-layout.md) |
| 时钟、闪烁、待机 | [animation.h](../../../include/boxrig/ui/animation.h)、[blink.h](../../../include/boxrig/ui/blink.h)、[animation_poll.h](../../../include/boxrig/ui/animation_poll.h) | [闪烁](../blinking.md) |
| 颜色、背景图像、光标、选择、条 | [color.h](../../../include/boxrig/ui/color.h)、[image.h](../../../include/boxrig/ui/image.h)、[decoration.h](../../../include/boxrig/ui/decoration.h)、[scrollbar.h](../../../include/boxrig/ui/scrollbar.h) | [背景](../background.md)、[装饰](../decorations.md)、[条](../scrollbars.md) |

## 按环境划分的组件

| 环境 | 公开头文件与说明 |
| --- | --- |
| X11 | [x11.h](../../../include/boxrig/x11.h)、[component.h](../../../include/boxrig/x11/component.h)、[内置指南](../platforms/x11.md) |
| GTK 3 | [gtk3.h](../../../include/boxrig/gtk3.h)、[terminal_widget.h](../../../include/boxrig/gtk3/terminal_widget.h)、[内置指南](../platforms/gtk.md) |
| GTK 4 | [gtk4.h](../../../include/boxrig/gtk4.h)、[terminal_widget.h](../../../include/boxrig/gtk4/terminal_widget.h)、[内置指南](../platforms/gtk.md) |
| 原生 Wayland | [wayland.h](../../../include/boxrig/wayland.h)、[内置指南](../platforms/wayland.md) |
| Win32 | [win32.h](../../../include/boxrig/win32.h)、[component.h](../../../include/boxrig/win32/component.h)、[内置指南](../platforms/win32.md) |

各环境的输入 adapter、主机请求、透明的详细信息也位于同一目录中。即使公共接口中有设置函数，也并不一定所有环境都实现相同的功能。请在[环境别对应](./platform-support.md)中确认。

## 渲染、通知、背景添加模块

OpenGL 使用 [opengl.h](../../../include/boxrig/render/opengl.h) 和 [runtime.h](../../../include/boxrig/render/runtime.h)，Direct3D 11 使用 [d3d11.h](../../../include/boxrig/render/d3d11.h)。关于按环境划分的子窗口与向借用的渲染目标输出渲染器的区别，请参阅 [渲染方式](../renderers.md)。

通过 [notification.h](../../../include/boxrig/ui/notification.h)、[notification_dispatch.h](../../../include/boxrig/ui/notification_dispatch.h) 和 [freedesktop.h](../../../include/boxrig/notification/freedesktop.h) 接入通知。背景效果使用 [background_effect.h](../../../include/boxrig/ui/background_effect.h) 和各环境的提供程序。用法见[宿主集成](../host-integration.md)和[背景](../background.md)。

## API 的读取方式与结果代码

公开定义位于 `include/boxrig/`。每个头文件的注释中都说明了参数、返回值、借用期以及失败后的状态。无需从应用程序中引用内部头文件。

core 的 `boxrig_status` 按如下方式处理。由于环境别 API 拥有专用的结果类型和诊断信息，请勿以数值相同为前提进行转换。

| 状态 | 调用方的处理 |
| --- | --- |
| OK | 处理已完成 |
| INVALID_ARGUMENT | 请确认参数或设置的组合 |
| OUT_OF_MEMORY、LIMIT_EXCEEDED | 请确认内存不足或设置上限 |
| WOULD_BLOCK | 请推进队列等，然后按照契约对未处理部分重试 |
| INCOMPLETE | 当前识别结果尚未完成。请推进扫描或重新扫描后再获取 |
| STALE | 保持的位置或范围已过时。重新获取 |
| BUSY | 存在其他所有者或未完成的处理 |

在 `feed()` 中，会同时确认状态和已消耗的字节数。当发送事件为 `WOULD_BLOCK` 时，会重新尝试整个该事件。这一差异在[收发设置](../terminal-io.md)和[会话](../sessions.md)中有示例。

## 所有权与相关指南

生成的终端、模型和视图，应由借用方先行销毁。通常顺序为视图、模型、终端。外部的 display、父窗口、GL context 或 D3D device，则应保持至各自的借用契约结束为止。

从单元格或主机请求返回的指针，在进行以下更改后未必仍然有效。对于需要长期保留的字符串，请使用快照。对于异步请求，请遵守完成、取消与丢弃的顺序。[基本概念](../architecture.md)、[字符串](../text.md)、[主机联动](../host-integration.md)中说明了具体的生命周期。

[文档目录](../index.md)
