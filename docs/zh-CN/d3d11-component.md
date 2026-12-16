# 使用 Direct3D 11 子窗口

[English](../en/d3d11-component.md) · [العربية](../ar/d3d11-component.md) · [Español](../es/d3d11-component.md) · [Français](../fr/d3d11-component.md) · [हिन्दी](../hi/d3d11-component.md) · [日本語](../ja/d3d11-component.md) · [한국어](../ko/d3d11-component.md) · [Português](../pt/d3d11-component.md) · [Русский](../ru/d3d11-component.md) · 简体中文

使用 boxrig UI 的 Direct3D 11 组件，可以将使用 GPU 绘制的终端放置在现有的 Win32 窗口中。终端、模型、输入和布局的 API 与标准 Win32 组件相同。应用程序负责准备父窗口，组件则负责管理设备、交换链和显示的完成等待。

在[执行示例](#执行示例)中，您可以尝试固定字符串的显示、透明以及渲染方式的切换。若要绘制到应用程序已有的texture上，请使用[Direct3D 11渲染器](./d3d11-renderer.md)。

## 可用环境与 SDK

需要 Direct3D 11 和 Direct2D 1.1。API 的提供条件包括 Windows 7 SP1 的 Platform Update 或 Windows 8 及以后，但实际能够生成所需的接口和渲染目标也是条件之一。透明合成需要额外的功能。请参阅 [Microsoft 的 Platform Update 说明](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7)。
有关依赖操作系统和 GPU 的显示与透明效果的确认方法，请参阅 [实际设备的测试步骤](./development/testing.md#准备-windows-实机)。


在仓库根目录下，为每种架构创建不同的 SDK。

```sh
make install-win32-d3d11-amd64 PREFIX="$PWD/build/sdk-d3d11-amd64"
export PKG_CONFIG_LIBDIR="$PWD/build/sdk-d3d11-amd64/lib/pkgconfig"
x86_64-w64-mingw32-gcc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  build/sdk-d3d11-amd64/share/boxrig/examples/win32/d3d11_component.c \
  $(pkg-config --cflags --libs --static boxrig-win32-d3d11) \
  -o build/d3d11_component.exe
```

在 i686 上，将目标、前缀和编译器更改为适用于 i686 的版本。此模块为静态库。无需额外放置 boxrig 的 DLL。

## 放置到父窗口

以下是用于创建在 GPU 上进行渲染的终端子窗口的函数。这是调用生成部分的摘录，需在准备好 COM、父窗口、终端以及 UI 模型之后再调用。将布局与帧处理连接起来后，即可显示传递给 core 的字符。生成失败的详细原因会返回到 `native_result` 中。

```c
#include <boxrig/win32/d3d11_component.h>

boxrig_ui_status create_d3d11_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, HRESULT *native_result,
    boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    boxrig_win32_d3d11_config graphics = boxrig_win32_d3d11_config_default();
    graphics.creation_result = native_result;
    return boxrig_win32_d3d11_terminal_component_create_child(
        instance, parent, model, &config, &graphics, component_out);
}
```

默认会请求硬件设备。即使失败，也不会自动重新选择 WARP 或标准渲染。生成时的输出指针仅在生成过程中使用，不会保留在组件中。整体成败通过 `boxrig_ui_status` 判断。

## 推进渲染与待机

在模型同步之后，调用常规的 `boxrig_win32_terminal_component_frame()`。当 `additional_dispatch` 为假时，将原生消息与 `activity_handle()` 结合起来等待。在实际收到该句柄的通知之后，调用 `dispatch_activity()`，进而推进下一帧。

请不要仅仅因为 `frame_pending` 为真就继续循环。生成、输入、渲染和销毁均在创建线程中执行。在整体示例的 [run_component](../../examples/win32/d3d11_component.c) 中，可以确认其与等待状态的关联。

## 透明与大小更改

背景的 alpha 与顶层透明性是有所区分的。仅凭组件所提供的显示面的 alpha，并不一定能让内容透到桌面。管理父组件的应用会提供合成条件。

附带的 `--transparent` 示例是一种对非 layered 父窗口使用 `WS_EX_NOREDIRECTIONBITMAP` 的配置。有关父窗口样式含义，请参阅 [Windows 扩展窗口样式](https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles)。在 `--fallback` 下，会丢弃组件和父窗口，并重新创建用于标准渲染的父窗口。这是一种不会将透明用父窗口样式原样继承到不透明渲染中的配置。

在保持常规父节点的同时切换背景透明与整体半透明的配置，请参阅附属终端的[透明控制](../../examples/boxrig_term/win32/opacity.c)。父节点的背景渲染及属性应用由父节点所有者执行。

尺寸变更请传递给通用的 `allocate()`。即使在准备新的渲染目标期间，也要保留刚刚完成的显示。在确定原生尺寸和终端的行数和列数之后，请返回各自的完成处理。

## 排查故障并恢复

`get_diagnostics()` 中会保留 HRESULT、合成失败、设备和渲染目标的代数、实际 alpha 值以及已接收的帧数。如果仅 DirectComposition 无法使用，则有时可以使用不透明渲染。若无法满足强制性的透明要求，则会失败。

管理对象设备丢失时，组件会重新配置资源。若无法恢复，则应用程序会销毁该组件及其所需的父级，并使用相同的终端和模型生成另一种方式。选择切换的处理逻辑会明确置于应用端。

## 执行示例

在 Windows 上运行 `d3d11_component.exe` 时会显示固定字符串的终端。`--check` 会完成第一帧后退出。`--transparent --fallback` 会从透明显示重新进行标准渲染，`--warp` 会确认在指定的 WARP 下的行为。

[完整源码](../../examples/win32/d3d11_component.c)、[Win32 内置](./platforms/win32.md)、[文档目录](./index.md)
