# 设置背景颜色、图像和透明效果

[English](../en/background.md) · [العربية](../ar/background.md) · [Español](../es/background.md) · [Français](../fr/background.md) · [हिन्दी](../hi/background.md) · [日本語](../ja/background.md) · [한국어](../ko/background.md) · [Português](../pt/background.md) · [Русский](../ru/background.md) · 简体中文

在 boxrig UI 中，可以将颜色或图像置于终端后方，并在支持的环境中实现桌面透明效果。例如，可以让文字保持不透明，仅将背景设为半透明。此外，也提供有向操作系统请求磨砂玻璃效果的设置。

| 想要显示的内容 | 使用的设置 |
| --- | --- |
| 放置在终端背后的单色 | 视图的背景色 |
| 滚动时不移动的背景图像 | 视图的背景图像 |
| 仅将已显示的文字单元格背景设为不透明 | 视图的单元格背景模式 |
| 背后的窗口或桌面 | 组件的透明设置与父窗口的准备工作 |
| 模糊的桌面 | 支持的 OS 的背景效果 |

## 设置背景色

以下是用于将半透明红色设置到已创建的 UI 视图中的函数。以使终端侧背景透明的方式调用该函数，并继续进行常规帧处理时，红色会叠加在文字后方。关于视图的创建，请参阅[面向 UI 的逐步指南](./step-by-step/step-by-step-ui.md)。关于透明的条件，请参阅[终端背景透明](#使终端背景透明)。

```c
#include <boxrig/ui.h>

boxrig_ui_status set_red_background(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_background_color(
        view, (boxrig_ui_rgba){255, 0, 0, 128});
}
```

此颜色会放置在终端下方。其配置为也会对终端侧的背景进行透明处理，请确认渲染后的差异。将 alpha 设为 0 即可让添加的单一颜色不可见。由于这并非对文字颜色或终端调色板的更改，因此需与 [颜色校正](./color-filters.md) 分开进行设置。

## 背景的叠放方式

从最前方开始，按终端字符、图像、添加的单色、背景图像、后方的窗口和桌面的顺序进行叠加。各图层均采用 source-over 方式合成。在终端背景为不透明的位置，其背后的颜色或图像将不可见。

颜色使用未乘以 alpha 的 8 位 sRGB 指定。终端调色板、添加的单色、背景图像以及 OS 效果，彼此不会替换对方的设置。

## 传递背景图像

将 RGBA8 像素、宽度、高度、步长、可用字节数、整体不透明度以及布局方式设置到 `boxrig_ui_background_image`，并传入 `set_background_image()`。成功时像素会被复制，因此之后可以释放原始缓冲区。失败时则保持之前的图像。

| fit | 结果 |
| --- | --- |
| `COVER` | 保持宽高比并填满整个区域，从中心裁剪掉多余部分 |
| `CONTAIN` | 保持宽高比并将整体居中，使边距变为透明 |
| `STRETCH` | 分别将宽度和高度适配到显示区域 |

常量的前缀为 `BOXRIG_UI_BACKGROUND_`。整体不透明度和像素 alpha 仅乘算一次。传递 `NULL` 即可取消。图像会被固定于视图，不会随终端滚动或 Kitty 图像的清除而移动或被清除。

保留量的默认上限为 64 MiB，可设置的最大值为 256 MiB，每条边的最大像素数为 16384。也需要满足渲染器的容量条件。文件解码由应用端负责，而瓦片布局以及加法、乘法合成目前尚不包含在 API 中。

## 使终端背景透明

在每个组件的 transparency 设置中，指定背景的不透明度以及所需范围。显示面的 alpha 与从顶层到桌面的透明效果是不同的能力。也可以选择将其设为必选，或仅在可用时才使用。

不要仅凭请求的值就判定为成功，请通过 `get_transparency()` 等方法确认有效范围和不透明度。父窗口的准备工作由父窗口所有者负责。特别是 Win32 父窗口的配置，请参阅 [Win32 指南](./platforms/win32.md#透明与父窗口的条件)。

## 仅将指定的单元格背景设为不透明

默认情况下，所有字符单元格的背景都会使用终端背景的不透明度。若要仅使转义序列指定的背景色具有不透明度，请为视图设置以下模式。`view` 是已创建的 UI 视图。

```c
boxrig_ui_status status = boxrig_ui_view_set_cell_background_mode(
    view, BOXRIG_UI_CELL_BACKGROUND_OPAQUE_EXPLICIT);
```

在此模式下，将以 alpha 255 渲染以 16 色、256 色或 RGB 指定的单元格背景。即使默认背景与 RGB 相同，也会予以区分，因此空白单元格以及删除字符后的单元格也属于适用范围。常规默认背景、通过 SGR 49 或复位恢复的背景、以及通过 OSC 11 改变颜色的默认背景，均遵循原有的透明设置。

在反转显示中，会根据反转后移至背景的颜色来源进行判定。默认前景色若因反转而变为背景，也会设为不透明。若通过注释覆盖了背景，则使用该指定颜色的来源。仅进行 RGB 校正时，来源不会改变。选择、光标、IME 和图像均会保持各自的透明度。

设置范围为各个视图。运行期间切换时会重新渲染现有单元格和回滚历史，alternate screen 也使用相同规则。要恢复为原来的透明行为，请设置 `BOXRIG_UI_CELL_BACKGROUND_TRANSPARENT`。当前模式可通过 `boxrig_ui_view_get_cell_background_mode()` 获取。由于不会更改终端的逻辑颜色和字符，因此切换时无需向终端重新输出。


## 要求操作系统磨砂玻璃效果

顶级所有者会创建针对不同环境的 background effect provider。当多个终端使用同一个顶级时，主机会对区域进行汇总。这并非对终端的字符或 Kitty 图像本身应用模糊处理的设置。

| 要求 | 结果 |
| --- | --- |
| `NONE` | 取消主机请求 |
| `PREFER` | 若支持则发出请求，即使不支持也继续正常的透明显示 |
| `REQUIRE` | 若不支持则返回 `UNAVAILABLE`。Wayland 探索期间返回 `BUSY`。失败时保持之前的请求 |

`get_state()` 中的 `accepted` 表示操作系统或协议已接受该请求。它并非实际像素已模糊的证明。在 Wayland 中，设置之后还需要所有者的 surface commit。

## 不支持时的行为与分发条件

| 环境 | 连接条件 |
| --- | --- |
| Win32 | Windows 11 build 22621及以后的[system backdrop](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type) |
| X11 | 合成器正在运行，且根窗口已公开 KDE 方式的模糊能力。使用与[KDE 的实现](https://github.com/KDE/kwindowsystem/blob/master/src/platforms/xcb/kwindoweffects.cpp)相同的`_KDE_NET_WM_BLUR_BEHIND_REGION`属性 |
| Wayland | [ext-background-effect-v1](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/1.50/staging/ext-background-effect/ext-background-effect-v1.xml)的模糊能力 |
| GTK 3 | 从任意 adapter 连接到 X11 或 Wayland provider |
| GTK 4/Wayland | 有效路径需要 4.18 及更高版本的[commit要求API](https://docs.gtk.org/gdk4-wayland/method.WaylandSurface.force_next_commit.html) |
| GTK 4/X11 | 目前未提供。由于[XID获取API已弃用](https://docs.gtk.org/gdk4-x11/method.X11Surface.get_xid.html)，未采用标准连接 |

任意 SDK 的目标为 `install-background-wayland`、`install-background-gtk3`、`install-background-gtk4`。并未将该依赖设为 GTK 常规控件的必需项。在 GTK 4.14〜4.16 下构建的 adapter 会报告不可用的配置。

native X11 的区域为设备像素，Wayland 和 GTK adapter 则为逻辑坐标。区域数为 0 的含义也有所不同，在 native X11 中表示整体，在 GTK 和 Wayland 中表示空区域。provider 应在 UI 线程中使用，并请在借用的原生资源之前将其释放。

[背景API](../../include/boxrig/ui/view.h)、[背景效果的状态](../../include/boxrig/ui/background_effect.h)、[演示的设置](./boxrig_term.md)、[文档目录](./index.md)
