# 使文字和光标闪烁

[English](../en/blinking.md) · [العربية](../ar/blinking.md) · [Español](../es/blinking.md) · [Français](../fr/blinking.md) · [हिन्दी](../hi/blinking.md) · [日本語](../ja/blinking.md) · [한국어](../ko/blinking.md) · [Português](../pt/blinking.md) · [Русский](../ru/blinking.md) · 简体中文

在 boxrig UI 中，可以启用文字与光标的闪烁，也可以更改二者各自的间隔。由于设置是按视图持有的，因此可以将同一个终端同时显示在闪烁画面和固定显示画面上。

在标准组件中，同一 UI 循环内共享的动画运行时负责管理时钟和下一个通知。自定义渲染器也提供手动推进时钟的 API。

## 启用闪烁

以下是用于将光标的显示时间更改为 600 ms、隐藏时间更改为 400 ms 的函数。请传入已连接到动画 runtime 的 UI 视图，并继续执行常规事件和帧处理。关于 runtime 的准备，请参阅[连接到标准组件](#连接到标准组件)。若要自行推进时钟，请参阅[连接到等待处理](#连接到自定义待机处理)。

```c
#include <boxrig/ui.h>

boxrig_ui_status set_cursor_timing(boxrig_ui_view *view)
{
    boxrig_ui_blink_config blink = boxrig_ui_blink_config_default();
    blink.cursor.visible_milliseconds = 600;
    blink.cursor.hidden_milliseconds = 400;
    return boxrig_ui_view_set_blink_config(view, &blink);
}
```

当终端和 style 指定了正在闪烁的光标时，显示与隐藏会按此间隔切换。对于字符，SGR 5 表示慢速，SGR 6 表示快速，SGR 25 表示取消。禁用闪烁后，字符和光标将固定显示，但不会取消终端明确指定的隐藏状态。

## 间隔与获得焦点时的行为

默认情况下，字符和光标的闪烁是启用的。slow 和光标各为 500 ms，rapid 各为 150 ms。每个时间值均为正数，且各组之和必须落在 `uint64_t` 范围内。

光标在移动、本地输入和恢复焦点时会回到显示相位。失去焦点时，会固定显示。字符的闪烁会独立于焦点继续，当视图被隐藏时停止。重新显示时，会从显示相位继续。

在文字隐藏相位下，文字、下划线和删除线会消失。背景、图像、选择或搜索框以及要复制的正文均不会发生变化。

## 连接到标准组件

| 环境 | 连接方法 |
| --- | --- |
| X11 | 使用 `boxrig_x11_animation_poll_create()` 创建 adapter，并将其传递给 config 的 `animation_runtime` |
| Wayland | 同样使用 `boxrig_wayland_animation_poll_create()` |
| GTK 3/4 | 小部件会自动连接到创建线程的 main context |
| Win32 | 组件会自动连接到其创建的 UI 线程的通知 |

在 X11 和 Wayland 中，若保持闪烁启用状态却不传递 runtime，则生成结果为 `UNAVAILABLE`。如第一个固定字符串示例所示，若不使用闪烁，则可在生成设置中同时禁用 text 和 cursor。

从 poll adapter 中，通过 `boxrig_ui_animation_poll_runtime()` 获取 runtime。就在等待前，通过 `prepare_wait()` 将下一个期限反映到 timeout 中，等待后通过 `dispatch()` 进行处理。在多个组件中共享，并在销毁所有组件之后释放 adapter。

## 连接到自定义待机处理

在自定义 scheduler 中，实现时间获取、绝对截止时间的单次预约以及取消。预约期间不调用同步 dispatch，通知则发送至拥有该预约的 UI 线程。直接返回预约的 generation，对于已取消的通知，则在确认仍有存活的注册项后再进行处理。

[手动时钟示例](../../examples/ui/animation_manual.c)通过将相同的单调时间传递给 core 和视图，来确认状态。若未连接到共享 runtime，请获取视图的闪烁期限以及 core 的图像动画和同步渲染的期限，并将最小的期限反映到等待中。

```sh
make build/tests/animation-scheduler-example build/tests/animation-manual-example
build/tests/animation-scheduler-example
build/tests/animation-manual-example
```

在[共享scheduler示例](../../examples/ui/animation_scheduler.c)中，可以确认对两个视图、长时间停止、隐藏以及旧通知的处理。

## 时钟寿命与发生故障时的处理

时间使用单调递增的绝对毫秒值。相同时间无作用，倒退则为错误。长时间停止后不会重放所有过去的闪烁，而是进入当前相位。

当尝试在连接到共享 runtime 的终端或视图上，于其他 runtime 或手动时钟下进行更新时，会返回 `BUSY`。设置变更时的预留失败会保留先前的设置与预留。运行中的预留失败，请通过 runtime 的 status 和组件的诊断来确认。

在结束时，应断开通知目的地，并移除视图之后再释放 runtime。请勿向已销毁的指针发送延迟通知。

[动画API](../../include/boxrig/ui/animation.h)、[闪烁API](../../include/boxrig/ui/blink.h)、[文档目录](./index.md)
