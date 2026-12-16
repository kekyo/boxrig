# 处理从终端到主机的请求

[English](../en/host-integration.md) · [العربية](../ar/host-integration.md) · [Español](../es/host-integration.md) · [Français](../fr/host-integration.md) · [हिन्दी](../hi/host-integration.md) · [日本語](../ja/host-integration.md) · [한국어](../ko/host-integration.md) · [Português](../pt/host-integration.md) · [Русский](../ru/host-integration.md) · 简体中文

根据在终端内运行的程序所发送的控制序列，可以更改窗口标题，或使用剪贴板与桌面通知。解析请求的是 boxrig core，实际操作操作系统的是嵌入了终端的应用程序。与渲染和接收输入一样，允许哪些操作以及如何连接到操作系统，都可以由应用程序来选择。

## 接收标题等请求

使用 `boxrig_terminal_host_item_peek()` 读取首个请求。可以获取类型、flags、带长度的 payload，以及在需要时获取 request ID。借用的数据在终端发生下一次变更前均有效，因此若要以异步方式保留，请复制所需内容。

以下是用于不提供 OS 集成的应用程序、用于处理第一条记录的函数。若传入放入接收数据后的终端，它会从队列中取出请求。若需要完成响应，则返回不可用。即使在仅包含 core 且没有窗口的配置下也可使用。

```c
#include <boxrig/terminal.h>

boxrig_status discard_host_item(boxrig_terminal *terminal)
{
    boxrig_host_item item;
    if (!boxrig_terminal_host_item_peek(terminal, &item))
        return BOXRIG_STATUS_OK;

    /* Copy the ID before consuming the borrowed queue item. */
    uint64_t request_id = item.request_id;
    boxrig_status status = boxrig_terminal_host_item_consume(terminal);
    if (status != BOXRIG_STATUS_OK || request_id == 0) return status;
    return boxrig_terminal_complete_host_request(terminal, request_id,
        BOXRIG_HOST_REQUEST_UNAVAILABLE, NULL, 0);
}
```

标题、铃声等不需要完成响应的项目，其 request ID 为 0。标题包含窗口/图标的对象，以及保存和恢复标志。

## 处理行列数变更请求

`CSI 8 ; rows ; columns t` 会作为 `BOXRIG_HOST_ITEM_GRID_RESIZE` 被通知。`item.grid_resize` 的类型是保存行和列各自指定值的 `boxrig_grid_size_request`。此值可以直接复制保存。

| 指定 | mode | 主机上解释 |
| --- | --- | --- |
| 省略 | `BOXRIG_GRID_SIZE_KEEP` | 保持处理时的当前尺寸 |
| 正整数 | `BOXRIG_GRID_SIZE_EXPLICIT` | 由 `cells` 指定的行数、列数 |
| `0` | `BOXRIG_GRID_SIZE_DISPLAY` | 根据显示尺寸确定行数、列数 |

例如，`CSI 8 ; ; 132 t`会在保持行数的同时请求 132 列。省略与 `0` 的区分遵循[XTerm 的规范](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html)。显式值范围为 `1` 至 `UINT32_MAX`，core 在接收时不会调整屏幕或回滚历史的大小。请让应用确认许可与资源上限，并确定实际的行数和列数。

在通用 UI 中，可以将已授予的行数和列数传递给拥有 layout authority 的 view 的 `boxrig_ui_view_set_preferred_grid()`。使用现有的 layout action 和 revision 调整窗口尺寸，并将确定的 grid 反映到 core 和通信通道中。若拒绝，则只需 consume host item 即可。request ID 为 `0`，无需调用完成 API，也无需向终端发送响应。
标准 X11、Win32 主机适配器及随附终端会在不应用来自通信端的大小变更的情况下消耗数据。使用自定义策略的应用程序在处理主机队列时，请处理此项。

如果 host 队列已满，`feed()` 将与普通请求一样返回 `WOULD_BLOCK`。请处理队列后，将 `consumed_out` 之后的未消费数据重新投入队列。

## 返回响应与完成状态

需要完成的要求在 consume 后，会针对同一 ID 仅返回一次结果。可以区分成功、基于应用策略的拒绝以及作为环境不可用。

为保持响应顺序，读取请求可能会使后续发送等待。对于未执行的请求，也请返回完成。对于仍留在队列中的 ID、未知 ID 以及已完成 ID，不得返回完成。成功时的读取数据具有请求所指定的容量上限。

## 处理剪贴板

在 OSC 52 中，会接收读写请求。将设置可接收的容量与访问操作系统上的剪贴板分开考虑。应用程序会根据使用目的进行授权，并返回读取结果或拒绝。

从 UI 进行的常规粘贴也可能变为异步。在终止时，请停止处理，以确保该完成通知不会引用已被销毁的终端或窗口。若使用标准组件的停止/销毁功能，请遵循各环境的契约。

## 处理链接和工作目录

OSC 7 的 URI 是通信对方报告的工作目录。OSC 8 的链接是伴随单元格的信息。二者仅仅是被接收，并不会导致主机更改目录或启动浏览器。

对于打开链接的操作，需关联用户点击等由应用选定的操作。允许的 URI 类型及启动方式也由应用决定。有关附属终端的具体操作，请参阅 [boxrig_term](./boxrig_term.md)。

## 连接桌面通知

OSC 99 的通知具有标题、正文、标识符、紧急程度、焦点等显示条件。可将 core 的规范化请求连接到通用的 [通知分发 API](../../include/boxrig/ui/notification_dispatch.h) 以及针对不同环境的 provider。

Linux 通知提供者是一个使用 GLib/GIO 的可选模块。通过 `make install-notification PREFIX=...` 进行安装，并链接 `boxrig-notification`。仅使用 GTK 小部件时，并不需要通知提供者。也请处理没有通知服务时的结果。

## 允许外部图像数据

Kitty 图像的文件或共享内存传输，并非 core 直接打开任意文件的功能。`GRAPHICS_DATA` 请求中会包含名称、offset、size、容量、读取后的删除请求等。主机在判定是否允许读取和删除之后，再返回结果。

即使使用 [POSIX 辅助 API](../../include/boxrig/posix.h)，许可策略也由调用方负责。请勿混淆是否成功读取了数据、是否允许了删除，以及是否向终端返回了完成状态。

## 确定应用程序的许可策略

对用户环境产生影响的功能，会根据应用程序的用途单独予以授权。例如，若仅用于日志显示，则可仅显示标题，并采用禁止读取剪贴板及使用外部图像数据的配置。

core 的容量限制并不能替代主机的许可。此外，附属终端所选择的初始设置也不是整个库的方针。请结合 [通信会话](./sessions.md) 实现所持有的请求、未发送响应以及终止的顺序。

[主机请求的 API](../../include/boxrig/terminal.h)、[文档目录](./index.md)
