# 集成到原生 Wayland

[English](../../en/platforms/wayland.md) · [العربية](../../ar/platforms/wayland.md) · [Español](../../es/platforms/wayland.md) · [Français](../../fr/platforms/wayland.md) · [हिन्दी](../../hi/platforms/wayland.md) · [日本語](../../ja/platforms/wayland.md) · [한국어](../../ko/platforms/wayland.md) · [Português](../../pt/platforms/wayland.md) · [Русский](../../ru/platforms/wayland.md) · 简体中文

使用 boxrig UI 的原生 Wayland 版本时，可以将终端作为应用程序所拥有的 surface 的子级进行显示。这是一种将 Wayland 下的渲染与输入接收相结合的配置，由负责管理终端内容的 boxrig core 来实现。适用于希望不通过 GTK 而构建 Wayland 事件循环的情况。display、专用事件队列、父 surface 以及顶层配置均由应用程序管理。

## 所需协议与库

构建会使用 Wayland、xkbcommon、Pango/Cairo，以及已在仓库中固定的 wayland-protocols。通过 `make install-wayland PREFIX=...` 准备 SDK，即可使用 `boxrig-wayland` 的 pkg-config 信息进行链接。详情请参阅[构建指南](../building.md)。

运行时获得的协议因合成器而异。在必备功能齐全之前，context 将处于初始化状态，未支持的输入和缩放功能将通过诊断来判定。协议的定义也可参考[固定的 wayland-protocols](../../../deps/wayland-protocols)。

## 准备 surface 和组件

以下是一个用于在已准备的父 surface 中放置终端而创建子 surface 的函数示例。除父 surface、终端和 UI 模型外，还需准备一个包含 Wayland 连接信息的 context。

将连接和专用队列传递给 `boxrig_wayland_context_create()` 后，它会开始异步查询 registry。生成函数本身既不执行往返通信，也不读取事件。在处理完事件且 context 变为 READY 之后，才会调用下一个生成部分。向 `animations` 传递将在同一循环中使用的 [动画运行时](../blinking.md)。

```c
#include <boxrig/wayland.h>

boxrig_ui_status create_terminal_surface(boxrig_wayland_context *context,
    struct wl_surface *parent, boxrig_ui_model *model,
    boxrig_ui_animation_runtime *animations,
    boxrig_wayland_terminal_component **component_out)
{
    boxrig_wayland_terminal_component_config config =
        boxrig_wayland_terminal_component_config_default();
    config.animation_runtime = animations;
    return boxrig_wayland_terminal_component_create(
        context, parent, model, &config, component_out);
}
```

组件拥有子 surface 和 subsurface。它会借用父 surface、context 和模型。当前 API 采用子 surface 方式，并不会使用相同的生成 API 来处理对任意现有 surface 的渲染。

## 事件等待与渲染

在专用队列的 dispatch 之后调用 `boxrig_wayland_context_dispatch()`，并处理接收到的通知。将通信带来的变更同步到模型之后，再调用组件的 `frame()`。

向 display 的发送由应用程序进行 flush，并将成功情况通知给 `boxrig_wayland_context_note_flushed()`。包含读取准备和取消的 Wayland 等待流程，请参考[实际的事件循环](../../../examples/boxrig_term/wayland/event_loop.c)。display、PTY、剪贴板、IME、按键重复和闪烁的期限均汇总于同一个等待中。

即使 `frame_pending` 为真，若 `additional_dispatch` 为假，也可能正在等待缓冲区的 release 或 frame 回调。在此期间反复进行渲染也不会有任何进展。

## 大小、缩放比例、装饰

传递给 `allocate()` 的位置和尺寸为 surface 的逻辑坐标。组件会准备与输出缩放比例相匹配的物理像素渲染目标。它支持整数倍率，以及在可用时的 fractional scale。

在更改子项配置时，有时可能需要父项的 commit。应用会按照通过 `take_host_action()` 获取到的请求，先对父项执行 commit，然后再将相同的 revision 返回给 `complete_parent_commit()`。boxrig 绝不会擅自对正在借用的父项执行 commit。

顶层装饰是应用端的工作。附带的演示会在可用环境中使用 libdecor，但这并不是使用 boxrig 组件的必要条件。

## 移动到另一个父 surface

通过 `boxrig_wayland_terminal_component_request_reparent(component, parent, &revision)`，可以请求将该组件移动至同一连接的父 surface。适用对象为已完成首次布局的组件。在共享内存渲染和 OpenGL 两种情况下，都会保留子 surface、view、选择、显示设置以及与终端的通信会话。
请将有效的 surface 指定为父级。不能将该 surface 自身或它的后代指定为父级。

`OK` 表示接受请求。为在接收时解除与旧父节点的关系，旧父节点可在此时被销毁。新父节点即使在迁移完成后，也请使其继续存在，直至接受下一次迁移请求或销毁该组件。子 surface 在迁移期间会暂时隐藏。父子关系与 commit 条件遵循 [Wayland 的 subsurface 规范](https://wayland.freedesktop.org/docs/html/apa.html#protocol-spec-wl_subsurface)。

推进常规的 `frame()`，并提交 `take_host_action()` 返回的 `action.parent`。将该请求的 revision 返回给 `complete_parent_commit()`，并继续对队列和 context 进行 dispatch。当诊断的 `effective_reparent_revision` 与请求时的 revision 一致时，即表示服务器已处理完父级变更。
请与画面显示完成区分开来。在旧 revision 的完成通知中，新的迁移并未完成。

在输入、渲染、布局处理期间或另一次移动期间，会返回 `BUSY`，并保留旧状态。请在按键或鼠标按下、未确认输入、粘贴完成后再次尝试。若在接收前发生失败，则保留旧父节点。若在接收后，因资源不足而未能准备好新的关系，则在保留该请求的情况下，通过 `frame()` 再次尝试。连接断开时，请进入常规终止处理。

会话迁移期间的输入将被丢弃，应用暂存的旧世代输入也不会被重新发送。在等待完成期间，如果键盘焦点进入指定的父级，则在完成后恢复输入。其他情况下，请由应用端设置移动目标的焦点。迁移后，向父级转发输入也将仅针对明确指定的父级。确定移动目标的布局后，将其传递给 `allocate()`，并将行数和列数的变更反映到通信对方。

[往复移设的示例](../../../examples/wayland/transfer.c)使用 F6 进行移动。可通过 `make build/examples/wayland_transfer` 生成共享内存版，通过 `make build/examples/wayland_transfer_opengl` 生成 OpenGL 版。

## 输入与剪贴板

默认的 AUTO 会在候选策略为 CLIENT 之外且可使用 text-input-v3 version 2 时，优先使用经由合成器的输入。除此之外，会自动检测 IBus 与 fcitx 5/4。也可以从应用程序显式指定输入路径。周边字符串、候选项显示以及输入路径的结果，可通过 context 和组件的诊断来确认。

剪贴板传输的 FD 通过 `prepare_wait_sources()` 获取，并将准备状态传递给 `dispatch_wait_sources()`。FD 为借用，请勿关闭。Wayland 或传输的 dispatch 之后，会重新获取待机对象。对于直接连接 IME，也会使用 `prepare_ime_poll()` 和 `dispatch_ime_poll()`。

禁止从组件向终端发送输入的 API 是 `boxrig_wayland_terminal_component_set_input_enabled(component, false)`。每次禁止或恢复时，输入世代都会改变，并会使保留键、IME 确定、正在接收的剪贴板以及尚未开始的粘贴失效。跨越禁止状态而按下的按键，在松开之前不会被发送。
选择、复制、回滚历史移动、本地按键与鼠标操作、渲染以及针对终端查询的响应将继续进行。

如果无法向已启动的 paste 注入终止符，则禁止请求将返回 `BUSY`，状态变为 `STOPPING`。请在按常规处理 core 输出的同时，继续执行 context 的 dispatch。当 `get_input_state()` 返回的状态变为 `DISABLED` 时，即可请求恢复。停止完成是指已将所需的终止符注入 core 的时刻。向通信通道输出完成的处理由主机负责管理。
即使从输入处理中的回调中调用，也会返回 `BUSY`，但在这种情况下不会更改状态。由于禁止操作可能会导致转发表 FD 失效，请重新获取待机对象。

## OpenGL 的选择与结束

OpenGL 版使用 `boxrig-wayland-ogl` 以及[专用生成 API](../../../include/boxrig/wayland/opengl_component.h)。共同的输入、布局以及父 commit 的职责均不变。

在结束时，停止向待机状态注册和回调，销毁组件，并释放 context。之后请释放应用所属的 surface、队列和 display。该库不会断开借用的 display。

[Wayland 公开 API](../../../include/boxrig/wayland.h)、[演示启动](../boxrig_term.md)、[文档目录](../index.md)
