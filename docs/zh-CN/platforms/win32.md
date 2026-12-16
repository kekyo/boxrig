# 集成到 Win32 应用程序中

[English](../../en/platforms/win32.md) · [العربية](../../ar/platforms/win32.md) · [Español](../../es/platforms/win32.md) · [Français](../../fr/platforms/win32.md) · [हिन्दी](../../hi/platforms/win32.md) · [日本語](../../ja/platforms/win32.md) · [한국어](../../ko/platforms/win32.md) · [Português](../../pt/platforms/win32.md) · [Русский](../../ru/platforms/win32.md) · 简体中文

使用 boxrig UI 的 Win32 组件，可以将终端子窗口放置在现有的 `HWND` 内。可显示由 boxrig core 解析的字符和图像，并可通过按键、鼠标和 IME 进行操作。标准渲染、OpenGL 和 Direct3D 11 均可使用通用的输入、布局和帧操作。

父窗口和消息循环由应用程序提供。运行 shell 时需要连接 PTY，但仅使用固定字符串或自定义通信通道也同样可以使用。

## SDK与目标架构

SDK 会分别生成 amd64 和 i686。标准版使用 `make install-win32-amd64 PREFIX=...`，32 位版则使用末尾为 `i686` 的目标。请确保要链接的应用程序与 SDK 的架构保持一致。

core、UI、PTY 的操作系统要求各不相同。UI 能够运行并不意味着可以使用操作系统自带的 ConPTY。SDK 的生成与链接请参阅 [构建指南](../building.md)，伪终端的连接请参阅 [会话](../sessions.md)。

## 放置到父窗口

以下是在现有父窗口内创建终端子窗口的函数示例。需要传入在同一 UI 线程中创建的父窗口，以及引用该终端的 UI 模型。由于这是生成部分的摘录，请按照后续说明连接布局与消息帧处理。

```c
#include <boxrig/win32.h>

boxrig_ui_status create_terminal_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    return boxrig_win32_terminal_component_create_child(
        instance, parent, model, &config, component_out);
}
```

生成后分配区域，并启用显示。组件拥有子窗口和视图，而父级和模型则借用它们。对于连接到应用所属渲染目标的 `create_on_target()`，消息传递以及渲染目标的生命周期也由应用方负责。

## 消息处理与渲染

从消息循环中调用 `pretranslate_message()`，确认是否已处理。如果应用直接转发的输入结果为 `BLOCKED`，则保留该输入，并在容量恢复后重试。同时记录保留时的输入世代。当 `get_input_state()` 的世代发生变化时，请丢弃旧的输入。父窗口或兄弟窗口的消息请按常规由应用处理。

依次执行会话处理、模型同步以及组件的 `frame()`。如果没有 `additional_dispatch`，则统一等待原生消息、PTY 的 activity 以及所需的渲染完成。

根据渲染方式的不同，`activity_handle()` 会返回一个句柄。仅在待机状态下接收到该句柄的通知时，才调用 `dispatch_activity()`。它并非用于不等待通知而直接调用以推进渲染的场景。整体连接请参阅[组件示例](../../../examples/win32/component.c)。

## 临时禁止输入

使用 `boxrig_win32_terminal_component_set_input_enabled(component, false)` 可以禁用输入。这将停止向终端发送未发送的按键、IME 确定以及剪贴板粘贴。选择、复制、回滚历史移动、渲染以及应用的输入路由器仍可继续使用。

通过 `get_input_state()` 获取 `ENABLED`、`STOPPING`、`DISABLED` 这些输入状态。在无法将已启动的 paste 的终止符放入发送缓冲区期间，禁止请求会返回 `BUSY` 并变为 `STOPPING`。请在 `frame()` 中重试，并在变为 `DISABLED` 后以 `true` 重新开始。若从输入回调中途发起请求，也会返回 `BUSY`，但这种情况下状态不会改变。
禁止操作之前已投入 core 的字节会被保留，并且也会响应终端的查询。请在应用端确认数据已完整输出至发送目的地。

跨越禁用与恢复状态的按键，在松开之前不会发送到终端。旧的 `WM_CHAR` 会一直被丢弃，直到恢复后发生新的按键。IME 确定也不会被接收，直到开始新的转换或重新转换。对于应用已暂存的 native 消息以及直接调用的 composition callback，也请应用暂存时的输入世代。在禁用期间，会暂时将 IMM 上下文从窗口中移除，并在恢复与释放时将其恢复。
在此期间，应用程序请保持借入源上下文存活，且不得更改关联关系。此借用条件遵循[ImmAssociateContext的生命周期契约](https://learn.microsoft.com/en-us/windows/win32/api/imm/nf-imm-immassociatecontext)。

## 移动到另一个父窗口

通过 `boxrig_win32_terminal_component_reparent(component, parent)`，可以将所拥有的子窗口移动到另一个父级。标准渲染、OpenGL、Direct3D 11 均使用相同的 API。它会保留子 HWND、视图、选择、显示设置以及与终端的通信会话。

请在同一个进程/UI线程中创建父对象，并将其 DPI awareness 设置为与子对象相同。使用自身、子孙或借用对象的 `create_on_target()` 不在此范围内。有关操作系统对父对象变更和 DPI awareness 的限制，请参阅 [SetParent 的规范](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setparent)。

在按键或鼠标按下期间、输入捕获期间、IME未确认输入期间、粘贴期间、渲染/输入回调期间等，都会返回 `BUSY`。请在该处理结束后，在事件循环中重试。应用暂存的输入会在 `get_input_state()` 的世代发生变化时被丢弃。

如果为 `OK`，则父容器交换已完成，可以销毁旧父容器。失败时则保留旧父容器。请使新父容器一直存在，直到下一次迁移或销毁组件为止。由于布局和行列数均不变，因此将目标区域传递给 `allocate()`。焦点需通过 `request_focus()` 单独指定。如果目标 DPI 发生变化，则还需要执行下一节中的字体尺寸更新。

[往返移动示例](../../../examples/win32/transfer.c) 是使用 F6 将同一个 ConPTY 会话在两个窗口之间移动。可通过 `make build/win32/amd64/examples/win32_transfer.exe` 生成。32 位版本请将路径中的 `amd64` 替换为 `i686`。

## DPI 与调整大小

将实际的客户端区域传递给 `allocate()`，并将确定的行数和列数反映到终端和PTY中。由于DPI和字体变更也会导致单元格尺寸发生变化，请勿继续基于旧尺寸计算列数。当输出DPI发生变化时，更新通过 `get_font_rendering_policy()` 获取的设置中的 `dpi_x` 和 `dpi_y`，并将其传递给 `set_font_rendering_policy()`。
接下来，请将新区域传递给 `allocate()`，并按常规完成布局请求。迁移 API 本身不会获取 DPI，并会保留字体设置。对于模型而言，决定行数和列数的因素只有一个。

当父控件在屏幕上移动时，也会反映到候选窗口的位置上。`resynchronize_ime_placement()` 是用于重新通知移动后 IME 位置的 API。它本身不会执行渲染或模型同步。

## 选择渲染方式

| 用途 | API、指南 |
| --- | --- |
| 标准 Win32 显示 | 本页的 `create_child()` |
| OpenGL 子窗口 | [OpenGL 组件](../../../include/boxrig/win32/opengl_component.h) 与 [渲染方式](../renderers.md) |
| Direct3D 11 子窗口 | [Direct3D 11 组件](../d3d11-component.md) |
| 应用程序拥有的 Direct3D 渲染目标 | [Direct3D 11 渲染器](../d3d11-renderer.md) |

即使切换方式，也可以保留终端和模型。在释放旧组件所拥有的布局决定权与渲染资源之后，再连接新组件。

## 透明与父窗口的条件

为终端背景添加 alpha 的设置，与将顶层透明化到桌面的设置是分开的。需要与渲染方式相匹配的父窗口结构，组件并不会更改父窗口的样式。

标准渲染的示例位于[host_opacity.c](../../../examples/win32/host_opacity.c)，Direct3D 11的示例位于[专用指南](../d3d11-component.md#透明与大小更改)。请不要仅凭设置的值就判定为成功，而应获取实际的透明状态。

## 释放与分发地址的确认

在已创建的 UI 线程中，停止待机注册和输入后，销毁组件。随后释放模型、终端和父级资源。如果存在通信会话，请也在终端和PTY之前停止该会话。

在分发位置，会分别确认渲染 API、GPU 以及 ConPTY 的支持情况。安装示例与公开 API 的详情，可通过 [Win32 头文件](../../../include/boxrig/win32.h) 和 [SDK 构建](../building.md) 查阅。

[文档目录](../index.md)
