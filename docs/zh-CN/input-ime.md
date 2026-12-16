# 连接输入与 IME

[English](../en/input-ime.md) · [العربية](../ar/input-ime.md) · [Español](../es/input-ime.md) · [Français](../fr/input-ime.md) · [हिन्दी](../hi/input-ime.md) · [日本語](../ja/input-ime.md) · [한국어](../ko/input-ime.md) · [Português](../pt/input-ime.md) · [Русский](../ru/input-ime.md) · 简体中文

使用 boxrig UI 的标准组件，即可通过按键或鼠标操作终端，并显示 IME 的预编辑文本和候选项。组件负责接收来自操作系统的输入，boxrig core 则将输入转换为符合终端模式的发送的字节序列。应用程序会在会话等场景中将该发送的字节序列传递给通信对方。

若要创建自定义输入路径，则需区分普通按键输入、已确定的字符串和粘贴内容并进行连接。在说明普通终端输入之后，将说明应用程序对正文拥有所有权的编辑文档的连接。

## 接收按键、鼠标和粘贴操作

自行接收输入时，将按键和鼠标事件分别作为 `boxrig_key_event` 和 `boxrig_mouse_event` 传给 core。下面的函数把已提交的文本 `日本語` 添加到现有终端的发送队列中。只有自行处理输入时才需要这样调用。标准组件已处理的输入无需重复提交。

```c
#include <boxrig/terminal.h>

boxrig_status commit_text(boxrig_terminal *terminal)
{
    const char text[] = "日本語";
    return boxrig_terminal_send_text(terminal, text, sizeof(text) - 1);
}
```

成功后，会添加到发送队列中。并不会直接在屏幕上显示`日本語`，而是通信对方接收后响应的内容会反映到屏幕上。如果是`WOULD_BLOCK`，请在继续发送之后，仅重新尝试一次相同的确认输入。

粘贴会使用 BEGIN、CHUNK、END 三个阶段。每个 chunk 都必须包含完整的 UTF-8 字符。原生复制粘贴以及收发换行设置已汇总在[收发设置](./terminal-io.md)中。

## 显示预编辑文本与候选项

预编辑文本会作为组合内容叠加在显示上。这是因为若将其写入终端的单元格，就无法与来自通信端的输出区分开来。标准组件会配合 IME 调整光标的显示以及候选位置。在 fcitx 4 的终端内候选中，预编辑文本也会显示在与候选相同的面板上。

候选项显示策略为 AUTO、SYSTEM、CLIENT。即使希望使用 CLIENT，若输入路径无法提供候选项，则无法使用应用内显示。将从诊断中确认所期望的设置、实际的 candidate owner 以及原因。

## 选择输入路径

| 环境 | 主要输入路径 | 需确认的信息 |
| --- | --- | --- |
| 原生 X11 | XIM | 连接状态、输入所有者、候选所有者 |
| GTK 3/X11、GTK 3/4/Wayland | GtkIMContext、直接 IBus、直接 fcitx 5/4 | `get_ime_state()` 的 route、reason、direct |
| GTK 4/X11 | GtkIMContext | 已选 GTK 模块 |
| 原生 Wayland | 合成器的 text-input、直接 IBus、直接 fcitx 5/4 | context 的输入路径与 direct、组件候选诊断 |
| Win32 | IMM、面向编辑文档的 TSF 连接 | 输入能力、是否可重新转换或编辑 |

GTK 与原生 Wayland 的默认策略为 AUTO。在 GTK 中，会优先考虑显式指定的 `GTK_IM_MODULE` 以及 GTK 已选定的 fcitx 模块，并将输入委托给 GTK。GTK 能够处理的 Wayland 环境也属于委托对象。当需要直接连接时，会检测 IBus 与 fcitx 5/4。原生 X11 继续使用 XIM。

原生 Wayland 的 AUTO 会在候选策略为 CLIENT 之外且可使用 text-input-v3 version 2 时，优先使用经由合成器的输入。若明确指定 CLIENT，则会搜索直接连接。若将输入路径固定为 WAYLAND，则会维持该指定。

在直接连接的 AUTO 模式下，会按顺序使用适用于该主机的 GTK 模块、`XMODIFIERS` 和显式地址作为选择依据。显式地址为 IBus 的 `IBUS_ADDRESS` 以及 4 系的 `FCITX_DBUS_ADDRESS`。native Wayland 不会引用 `GTK_IM_MODULE`。由于模块名 `fcitx` 和 `@im=fcitx` 均可表示 4 系和 5 系，因此需要检查正在运行的服务来选择代数。

在没有线索且有多个独立服务正在运行的情况下，首次的优先级为 fcitx 5、IBus、fcitx 4。来自同一提供者的兼容服务不计入重复，优先采用 5 系列的直接连接。即使选择之后出现其他服务，也保持当前连接方式。不会为检测而启动守护进程。

应用程序可以通过 GTK 的 `BOXRIG_GTK_IME_FCITX5`/`BOXRIG_GTK_IME_FCITX4`、原生 Wayland 的 `BOXRIG_WAYLAND_IME_FCITX5`/`BOXRIG_WAYLAND_IME_FCITX4` 明确指定世代。IBus 也是明确指定的对象。当指定的直接连接目标不可用时，不会切换到其他直接连接目标，而是使用框架的输入路径。GTK 4/X11 的明确指定也会委托给 GTK 的对应模块。渲染方式和 IME 方针需分别选择。

fcitx 4 使用与 `DISPLAY` 显示编号对应的连接目标。若没有 `DISPLAY`，则使用 0。设置 `FCITX_DBUS_ADDRESS` 时，会优先使用该地址，即使地址无效或无法连接，也不会切换到其他地址。若未指定，则会检查 fcitx 4 保存的连接信息和会话总线。请勿带入其他登录会话的环境变量。[fcitx 4 的连接信息](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxconnection.c)

诊断的 `direct` 中包含所选方式、连接状态、选择理由、配置冲突、多个候选项、兼容服务的有无，以及请求、错误和上下文的数量。`CONNECTING` 表示正在检测或连接中，`UNAVAILABLE` 表示目标服务不可用。若为 `DISABLED`，则表示已委托给框架。即使在 `READY` 状态下，也可能在各个输入目标的上下文生成完成之前让输入处于等待状态。请勿仅凭配置名称来判断当前使用的路径，请确认 route 和 `direct.backend`。

fcitx 5 的客户端候选项会显示所接收页面的候选项以及上下辅助字符串。它会处理页面内的候选项数量、选择位置以及前后页面是否存在，而不会推测总候选项数量或绝对页面编号。

在 fcitx 4 中，会将预编辑文本、光标、候选项以及上下辅助信息显示在一个字符串面板中。可通过键盘选择候选项，并执行页面切换、确认、取消等操作。不会重现未包含在通知中的单个候选项的选择高亮以及词组装饰。候选项的字符串将不进行分割显示，诊断的候选项数量为 0。自定义渲染目标使用 `boxrig_ui_candidate_snapshot` 的 `STRING_PANEL` 格式以及 `panel_text`、`panel_preedit`、`panel_cursor`。光标位置以 UTF-8 的字节为单位。[4 系候选通知](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxclient.c#L1097)、[候选 API](../../include/boxrig/ui/candidates.h)

在 4 系的 Wayland 直接连接中，候选 AUTO 会选取可渲染的客户端面板。明确指定 SYSTEM 时的位置取决于系统侧的 UI，不保证在所有环境中的布局。在 GTK 3/X11 的 SYSTEM 显示中，可以使用带装饰的预编辑文本和系统候选项。[4 系的相对坐标处理](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/ui/kimpanel/kimpanel.c#L488)

对于两个世代，在接收到有效的候选通知之前，都会将所有者报告为 NONE，将原因报告为 UNCONFIRMED。SYSTEM 表示委托给系统显示，并非保证弹出窗口实际会显示的值。由于 fcitx 5 的 4 系兼容路径中存在不提供字符串面板的实现，通常请使用 AUTO 或显式指定 5 系。[5 系的 4 系兼容实现](https://github.com/fcitx/fcitx5/blob/5.1.12/src/frontend/fcitx4frontend/fcitx4frontend.cpp#L235)

当连接目标停止时，会清除预编辑文本和候选内容。即使重新连接，也不会重新使用旧的显示内容或已发送的按键。4系中失去焦点时的确认将遵循服务器的设置。不会将面板中包含的操作指引作为确认正文发送。

要在 X11 上使用 fcitx 5 的客户端候选项，有时需要在守护进程端设置 `FCITX_X11_USE_CLIENT_SIDE_UI=True`。在 Wayland 上，能力也会根据合成器或面板环境进行调整。如果未显示候选项，请确认设置以及候选项所有者的诊断信息。[fcitx 5 候选项显示能力的调整](https://github.com/fcitx/fcitx5/blob/5.1.7/src/frontend/dbusfrontend/dbusfrontend.cpp)、[官方 Wayland 设置指南](https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland)

## 传递应用程序的编辑文档

由于终端的显示内容由通信对方管理，因此不会直接以更改终端单元格的方式，来替代 IME 所请求的删除或替换操作。在应用拥有正文、用于编辑器的场景中，会将正文的一部分、光标、选中内容、文档 ID 以及 revision 公开至视图的可编辑文档中。

`boxrig_ui_editable_document_publish_context()` 会复制周边字符串。位置为 UTF-8 绝对字节位置，cursor 和 anchor 会置于字符边界。预编辑文本不会包含在正文内。即使不改变正文而仅改变选择，输入状态的 generation 也会另行更新。

小型运行示例位于[step-by-step的编辑文档](./step-by-step/step-by-step-ui.md)。[公开头文件](../../include/boxrig/ui/editable.h)中记载了容量、边界，以及在失败时保留先前状态的条件。

## 处理确认与重新转换

在同步编辑中，应用所有者回调仅应用一次所请求的替换，并接受新的 revision。失败时，不会更改正文。请勿在回调内进行 I/O 等待、嵌套的事件循环，或更改和销毁视图。

在二次转换中，需固定目标文档 ID、revision 和选区，然后再推进请求。应用需取出返回的替换请求，并以应用、拒绝或废弃旧请求其中之一的方式完成处理。请勿将正文或输入状态在过程中发生变化的请求应用到当前文档。

通常，向终端发送与替换编辑文档，二者传递确认的方式不同。需要确保同一个确认不会同时发送给两者。

在 Win32 中，即使连接了周边文档的公开和选区的重新转换，常规的 IME 确定也会发送到 PTY。仅注册了通用的同步编辑回调，也不会切换此确定目标。各输入路径的差异请在[IME 对应表](./reference/platform-support.md#ime通知剪贴板无障碍)中确认。

## 检查各环境的限制

能够获取周边字符串、能够进行同步编辑、能够进行重新转换，分别是不同的能力。请确认是否同时具备原生 API、IME、输入路径以及应用端的编辑所有权。

兼容条件的入口是[兼容性](./compatibility.md#ime的周边字符串与同步编辑)，运行时的选择方式是[附属终端](./boxrig_term.md)。若要在保持待处理输入和剪贴板的情况下退出，则需按照[寿命与退出](./architecture.md#所有权与终止)断开通知目的地。

[文档目录](./index.md)
