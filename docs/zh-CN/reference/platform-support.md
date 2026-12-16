# 按环境划分的应对与验证范围

[English](../../en/reference/platform-support.md) · [العربية](../../ar/reference/platform-support.md) · [Español](../../es/reference/platform-support.md) · [Français](../../fr/reference/platform-support.md) · [हिन्दी](../../hi/reference/platform-support.md) · [日本語](../../ja/reference/platform-support.md) · [한국어](../../ko/reference/platform-support.md) · [Português](../../pt/reference/platform-support.md) · [Русский](../../ru/reference/platform-support.md) · 简体中文

仅使用 boxrig core 解析终端输出的配置、通过 boxrig UI 进行显示的配置、以及通过 PTY 运行 shell 的配置，各自都有不同的环境条件。在此表中，可根据所采用的配置查询所需的操作系统以及渲染与输入功能。功能的整体概览请参阅 [兼容性](../compatibility.md)，集成步骤请参阅 [按环境划分的指南](../index.md#集成到应用程序)。

我们将代码上的使用条件与确认该功能的方法分开说明。是否实际能够使用显示和输入，还取决于连接端的功能、操作系统以及驱动程序。

## core、UI、PTY 的要求

| 层 | 所需内容 | 主要确认方法 |
| --- | --- | --- |
| core | C99、标准C库。Unicode、PNG、压缩的依赖已集成到静态库中 | portable core测试 |
| 共通UI | core。无需特定窗口系统 | 模型、输入、布局、时钟的单元测试 |
| 环境别UI | 下一节的渲染·输入库 | 组件、SDK、画面的测试 |
| POSIX PTY | POSIX的PTY与非阻塞I/O | 会话与子进程的测试 |
| Win32 PTY | 提供 ConPTY 的运行环境 | 区分操作系统自带版与捆绑版的测试 |

构建方法请参阅[构建与安装](../building.md)，通信通道的连接请参阅[会话](../sessions.md)。

## Linux与各前端

| 配置 | 构建、连接条件 | 主要确认方法 |
| --- | --- | --- |
| X11 | Xlib、Pango 1.50及以上、Cairo 1.18及以上、IBus 1.5.29及以上 | 在 Xvfb 中进行渲染、输入及剪贴板的测试 |
| GTK 3 | GTK 3.24及以上、通用的 Pango、Cairo、IBus | GDK X11/Wayland、Cairo/OpenGL 的小部件 SDK 测试 |
| GTK 4 | GTK 4.14及以上、通用的 Pango、Cairo、IBus | GDK X11/Wayland、Cairo/OpenGL 的小部件 SDK 测试 |
| 原生 Wayland | wayland-client 1.22 及以上、xkbcommon 1.6 及以上、Pango、Cairo、IBus | 在 Weston 上的渲染与输入测试，以及在模拟服务器上的协议测试 |
| OpenGL | OpenGL 3.3 core 或 OpenGL ES 3.0。GTK 使用 libepoxy，X11/Wayland 使用 EGL 等 | 在软件 GL 上的渲染测试。GPU 与驱动程序请根据使用环境确认 |

Wayland 的构建使用固定的 wayland-protocols 1.50 XML。wayland-server 用于测试。xdg-shell 与窗口装饰、任意 libdecor 0.2 及以上版本，均用于拥有顶层窗口的附属终端侧。

原生 Wayland 组件需要 `wl_compositor`、`wl_shm` 和 `wl_subcompositor`。如果创建组件时缺少其中之一，组件便不可用。运行时失去其中之一则视为致命连接错误。键盘和指针还需要 seat，IME 需要 text-input-v3，复制功能需要相应的 data-device 或 primary-selection 协议。
viewporter 与 fractional-scale 组合使用以支持分数倍率。在缺少所需协议的配置中，无法使用该功能。

text-input-v3 的 interface version 2 处理词节属性，version 1 处理传统的预编辑文本。即使仅更新协议定义，也不会增加连接端不存在的功能。请参阅[协议原文](https://github.com/wayland-mirror/wayland-protocols/blob/1.50/unstable/text-input/text-input-unstable-v3.xml)和[集成步骤](../platforms/wayland.md)。不支持 touch、DnD、HTML、图像剪贴板。

## Windows的分层条件

| 功能 | 代码上的条件 | 主要确认方法 |
| --- | --- | --- |
| i686 的 core、通用 UI、通信基础 | 以 Windows 2000 为基准。`_WIN32_WINNT=0x0500`、PE 5.0 | 成果物的 import 审计与 core、通用 UI、session 的功能测试 |
| amd64 的相同基础部分 | 以 Windows XP x64 为基准。`_WIN32_WINNT=0x0502`、PE 5.2 | 成果物的 import 审计与 core、通用 UI、session 的功能测试 |
| 标准 Win32 UI | Vista SP2+Platform Update，或 Windows 7 及以后版本的 DirectWrite | Wine 的功能与渲染测试。实际 Windows 系统将在 P2 测试中另行确认 |
| OpenGL 子窗口 | 在基本字符渲染条件的基础上，使用 OpenGL 3.3 core 或相应的 WGL ES 扩展实现 ES 3.0 | 在生成时确认 GPU、ICD 和像素格式的能力 |
| D3D11 渲染器 | Windows 7 SP1+ Platform Update 之后的 Direct2D 1.1、支持 BGRA 的设备 | 独立的 renderer 测试 |
| D3D11 组件 | HWND swapchain 需要 DXGI 1.2。alpha 合成需要 Windows 8 之后的 DirectComposition | 组件·SDK 测试。最终合成需在实机上确认 |
| 操作系统自带 ConPTY | Windows 10 1809 之后 | 动态解析，若不存在则不可使用 |
| 系统背景 | Windows 11 build 22621 及以后 | 运行时查询背景效果能力 |

面向 Windows 2000 的基础部分不包含 native UI 和 ConPTY。如果没有新的 DirectWrite 字体 fallback API，则使用基础 factory 和字体列表。新的 DPI API 也有运行时的替代路径。由于 [Windows 7 Platform Update](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7) 中也不提供 DirectComposition，因此将 D3D11 的渲染与背景 alpha 的条件分开处理。

基础 ABI 为 `make test-win32-core-artifacts test-win32-ui-artifacts`，用于审计产物格式和 import。仅进行 import 审计以及在 Wine 中运行，并不等于已确认其在各旧操作系统上的运行情况。关于选择随操作系统附带的 ConPTY 还是打包版，请参阅[分发条件](./distribution.md)。

## 渲染方式与透明、背景效果

| 组成 | 仅背景的 alpha | 操作系统模糊等 |
| --- | --- | --- |
| X11 | 需要 ARGB visual 和 compositor | 对应窗口管理器的要求 |
| GTK | 依赖 GDK 的渲染目标和 compositor | 任意 provider。GTK 4 Wayland 的连接有额外条件 |
| native Wayland | compositor 合成 surface 的 alpha | 需要对应的背景效果协议 |
| Win32 标准渲染 | 需要支持 alpha 的 DirectWrite 渲染以及 layered child 等条件 | 需要 DWM 与目标操作系统的支持 |
| Win32 OpenGL | 依赖于 WGL 的像素格式与最终窗口合成 | 同上 |
| Win32 D3D11 | 依赖于 composition swapchain 与 DirectComposition | 同上 |

仅设置颜色的 alpha 值，并不一定就能看到背后的桌面。这与包含文字的整个窗口的透明效果也是不同的功能。需求与实际状态已在 [背景](../background.md) 和 [渲染方式](../renderers.md) 中说明。Wine 中 API 成功的结果，并不会被视为与 Windows 的最终合成相同。

## IME、通知、剪贴板、无障碍

### IME 路径

| 路径 | 边界字符串与编辑 | 条件、约束 |
| --- | --- | --- |
| GTK 3/4 | 文档的引用与对同步所有者的替换 | GTK 3 的 API 不传递所选 anchor |
| GTK 4＋常规 IBus module | 同上 | 在 IBus 1.5.29-rc2 的自定义小部件路径中，anchor 无法送达引擎 |
| 直接 IBus | 传递 cursor 和 anchor，并在终端内显示候选项 | 需要连接 IBus |
| 直接 fcitx 5 | cursor 和 anchor、同步替换、带装饰的预编辑文本、页面候选项 | 连接到正在运行的 5 系。在收到候选项通知之前，CLIENT 显示尚未确认 |
| 直接fcitx 4 | 光标与锚点、同步替换、包含预编辑文本的字符串面板 | 通过键盘操作候选项。在SYSTEM显示中会使用带装饰的预编辑文本 |
| native Wayland text-input-v3 | 将删除与确认视为同一个替换 | 需要目标连接协议 |
| XIM | 为对应的服务器提供上下文级和字符级编辑 | 若服务器不公开字符串转换能力，则无法使用 |
| Win32 | DOCUMENTFEED、所选字符串的重新转换 | 普通的IME确认会发送至PTY。仅凭共同的同步所有者是无法切换的 |

如果应用程序不注册文档，则会将常规确认字符发送到PTY。对于仅公开上下文的GTK/Wayland/兼容XIM，会拒绝删除文档，且不会将后续的确认发送到PTY。编辑需要注册同步所有者。请参阅[输入与IME](../input-ime.md)。

传递给 GTK/Wayland 的上下文中不包含 NUL。传递给 Wayland/XIM 的窗口最大为 4,000 字节，若整个选中内容无法容纳，则不支持。对于 XIM 本地化无法表示的请求也会予以拒绝。GTK 的装饰使用 UTF-8 的标量边界，仅排除无效范围。超过 256 个区间的装饰将被省略。Wayland version 2 以单次 done 内不同的 128 个区间为上限，超出时仍会保留有效字符和确认状态。

GTK 的自动选择会优先考虑非空的 `GTK_IM_MODULE`。GTK 4 Wayland 的词组显示需要 runtime 的 GTK 4.23.4 及以上版本以及 text-input-v3 version 2，若不满足该条件，也提供了直接检测 IBus/fcitx 5/4 的路径。路径的选择条件可在 [IME 选择的实现](../../../src/gtk/ime_probe.c) 中确认，上下文及编辑的使用条件可在 [输入与 IME](../input-ime.md) 中确认。

在 IBus 1.5.29-rc2 的常规 GTK 4 路径中，默认同步模式的取消通知存在限制。仅当未设置附属终端时，才会选择 `IBUS_ENABLE_SYNC_MODE=2`。库不会更改进程环境。[IBus 的同步处理](https://github.com/ibus/ibus/blob/1.5.29-rc2/src/ibusinputcontext.c#L1557) 和 [GTK module](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L945) 为来源。

### 通知与剪贴板

全部 5 种环境所附带的终端会将 OSC 99 传递给通知 provider。Linux 使用 GLib/GIO 的异步 freedesktop Notifications，Win32 则使用 Shell 的通知区域。默认为拒绝，即使已允许，也存在限制，初始最多 5 条，之后每 2 秒补充 1 条，最多累计 5 条。若在 1 秒内重新发送相同非空 ID 且内容相同的已成功通知，则不会向操作系统重复发送。若可见状态不明，则按正在显示处理。

Win32 通知的标题最大为 63 个 UTF-16 code unit，正文为 255 个。超出时，不会分割代理对，而是予以省略。根据操作系统设置，也可能不显示。请参阅 [NOTIFYICONDATA](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/ns-shellapi-notifyicondataw) 和 [freedesktop Notifications](https://specifications.freedesktop.org/notification-spec/latest/)。

| 组成 | 用户的复制与粘贴 | 附属终端的 OSC 52 |
| --- | --- | --- |
| X11/GTK 3/4 | PRIMARY与CLIPBOARD | 写入至对应的目标选择区。读取默认拒绝 |
| native Wayland | 在协议与输入serial条件下处理选择 | provider未连接。写入为UNAVAILABLE，读取为DENIED |
| Win32 | `CF_UNICODETEXT`。换行根据需要转换 | 将`c/s/0`对应至系统clipboard。读取默认拒绝 |

UI 默认允许一次粘贴最多 8 MiB 的数据，重试时每段为 4 KiB。示例终端显式采用 core 的 32 KiB/64 KiB 限制。它会将换行统一为 LF，保留 LF 和制表符，删除其他控制字符。即使发送需要等待，也会继续同一次粘贴操作。在 Win32 上，如果 `EmptyClipboard()` 成功而随后的 `SetClipboardData()` 失败，原剪贴板内容可能无法恢复。这一限制源自 [Windows 剪贴板操作](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-operations)。

设置 GTK 3 为 `ATK_ROLE_TERMINAL`，设置 GTK 4 为 `GTK_ACCESSIBLE_ROLE_TERMINAL`。启用正文公开后，可从 GTK 3 的 `AtkText` 和 GTK 4 的 `GtkAccessibleText` 获取正在显示的正文、光标、选区、字符属性以及变更通知。正文公开默认处于禁用状态。GTK 4 不提供正文坐标获取，也不提供来自辅助技术的光标和选区变更。仅设置 role 并不会使正文公开，请参阅 [GTK](../platforms/gtk.md#从支持技术中获取正文) 了解设置方法和范围。

## 验证方法与实际环境中的确认

有关常规测试和 Windows 实机 P2 测试的入口，请参阅[测试步骤](../development/testing.md)。在使用 Xvfb、Weston、Wine 或模拟回调进行测试时，需确认渲染、输入以及 API 的状态转换。请在所使用的实际环境中，一并确认操作系统的 IME 候选位置、与桌面的透明合成以及 GPU 驱动程序的行为。

通常，GTK 4 Wayland 的 OS 候选位置取决于 [IBus 的整数倍率处理](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L1585) 和 [GNOME Shell 46 的逻辑坐标处理](https://github.com/GNOME/gnome-shell/blob/46.0/js/ui/ibusCandidatePopup.js#L211)。对于分数倍率下的候选位置，请连同终端移动和焦点变更一并确认。

仅凭模拟回调成功，无法判断 XIM 字符串转换能否与外部服务器正常通信。libX11 1.8.7 的响应处理存在 NULL 指针解引用和复制源方面的问题。请参阅[官方源代码](https://www.x.org/releases/individual/lib/libX11-1.8.7.tar.xz)中的 `modules/im/ximcp/imCallbk.c`。若 IBus XIM 连接不支持字符串转换，则继续接收输入，但不使用该功能。

## 外部规范来源

除上述限制外，还可参考 [DirectWrite](https://learn.microsoft.com/en-us/windows/win32/api/dwrite/nn-dwrite-idwritefactory)、[ConPTY](https://learn.microsoft.com/en-us/windows/console/createpseudoconsole)、[DWM背景效果](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type)、[GTK周边字符串](https://docs.gtk.org/gtk4/method.IMContext.set_surrounding_with_selection.html)、[Xlib字符串转换](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html#String_Conversion_Callback)。请结合本表确认外部API的存在以及其在 boxrig 中的使用条件。

[文档目录](../index.md)
