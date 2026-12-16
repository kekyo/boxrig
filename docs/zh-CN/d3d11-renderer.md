# 输出到应用程序所属的 Direct3D 11 渲染目标

[English](../en/d3d11-renderer.md) · [العربية](../ar/d3d11-renderer.md) · [Español](../es/d3d11-renderer.md) · [Français](../fr/d3d11-renderer.md) · [हिन्दी](../hi/d3d11-renderer.md) · [日本語](../ja/d3d11-renderer.md) · [한국어](../ko/d3d11-renderer.md) · [Português](../pt/d3d11-renderer.md) · [Русский](../ru/d3d11-renderer.md) · 简体中文

可以将 boxrig UI 中布置的文字和图像渲染到应用程序所拥有的 Direct3D 11 texture 上。适用于将另一渲染内容与终端合成，或在屏幕外生成终端图像的情况。[整体示例](../../examples/win32/d3d11_renderer.c) 中，可以读取已渲染的像素并保存到 `boxrig-d3d11.ppm`。

device 与 texture，以及在屏幕上显示时所需的 swapchain 与 Present，均由应用程序管理。终端的内容由 boxrig core 负责，字符的布局与渲染则由 boxrig UI 以及此渲染器负责。

## 与组件的使用区分

如果希望将其放置在父窗口中并接收输入，请使用 [Direct3D 11 组件](./d3d11-component.md)。仅使用渲染器时，视图、布局、输入和模型同步均需在应用端进行连接。

SDK 通过 `make install-render-d3d11-amd64 PREFIX=...` 或用于 i686 的目标进行构建。pkg-config 名称是 `boxrig-render-d3d11`。安装路径下的 `share/boxrig/examples/win32/d3d11_renderer.c` 即为完整示例。

## 传递设备和渲染目标

填写配置中的 `device` 和 `target`，然后将配置传给 `boxrig_d3d11_renderer_create()`。设备必须支持 BGRA 互操作，渲染目标必须是同一设备的资源。另请参阅 [Direct2D 对绘图表面的要求](https://learn.microsoft.com/en-us/windows/win32/api/d2d1_1/nf-d2d1_1-id2d1devicecontext-createbitmapfromdxgisurface%28idxgisurface_constd2d1_bitmap_properties1_id2d1bitmap1%29)。

| 项目 | 接受的指定 |
| --- | --- |
| 资源 | `texture` 或 `surface` 中的任意一个 |
| 配置 | 单一 MIP、单一数组、采样数 1、可作为渲染目标的普通资源 |
| 颜色格式 | `B8G8R8A8_UNORM` 或 `B8G8R8A8_UNORM_SRGB` |
| alpha | `PREMULTIPLIED` 或 `IGNORE` |
| 尺寸与 DPI | 与资源一致的物理像素尺寸、正 DPI |
| 世代 | device与target各自均非零的世代 |

不能将用于 CPU 读取的资源或另一个设备的 surface 直接用作渲染目标。读取操作由应用程序使用另一个资源来执行。

## 渲染帧并确认

以下是向已设置的 texture 绘制终端、并由应用程序采用该像素的函数。需传入已创建的渲染器以及已放置并同步的 UI 视图。此为不包含 device 和 texture 的创建以及向窗口显示的摘录。

```c
#include <boxrig/render/d3d11.h>

boxrig_renderer_status render_terminal(boxrig_d3d11_renderer *renderer,
    boxrig_ui_view *view, uint64_t device_generation,
    uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_d3d11_renderer_prepare_frame(
        renderer, view, NULL, device_generation, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Keep this target's pixels as the completed frame. */
    return boxrig_d3d11_renderer_accept_frame(renderer, &token);
}
```

在 prepare 成功时，仍会保留需要重新渲染的范围。如果不采用该结果，则调用 abort 而非 accept。不接受双重 accept 或旧代际 token。从渲染完成起，应用程序请排除对同一渲染目标的其它访问。

默认情况下，仅从创建线程中调用。即使针对多线程进行设置，也无法同时调用。COM 引用由渲染器持有，但在释放应用程序的 device 和渲染目标的最终引用之前，会销毁渲染器。

## 处理字体和图像

字体选择与字符布局均使用相同的 DirectWrite 实现。在注册文件或内存字体之后，即可将 resource ID 传递给字体指定。文件会在渲染器生命周期内保持可用状态，而内存注册则会复制输入数据。

DPI 会使渲染目标与字符渲染设置保持一致。对于透明表面，不会选择 ClearType，而是选择 grayscale 等实际可用的方式。使用 COLR/CPAL 层的颜色字符取决于 DirectWrite 2 的支持情况与策略，可通过 `color_layers` 进行确认。SVG 或 bitmap 格式的颜色字符也不视为具备相同能力。

图像的数量和字节数、单元格数量均有限制。若单个图像超过限制，则帧将失败，并留下重绘请求。可通过 `get_statistics()` 和 `get_diagnostic()` 查看使用量、重绘量和有效容量。

## 渲染目标更改与设备丢失

在更改尺寸时，将新的 resource 和增加后的 target 世代传递给 `set_target()`。若常规更改失败，则保持之前的渲染目标。只要仍有正在处理的帧，就无法进行更改。对于同一渲染器的渲染目标更改，会保持 DPI。若 DPI 发生变化，则重新设置并生成。

如果诊断的 loss 为 TARGET，则会准备一个新的渲染目标。如果为 DEVICE，则应用会重新创建 device 和渲染器。渲染器本身不会重置应用的 device。可以将原始 HRESULT 和 `device_reason` 作为诊断信息保留下来。

## 执行示例与条件

[整体示例](../../examples/win32/d3d11_renderer.c)会读取渲染目标的像素，并将其保存到`boxrig-d3d11.ppm`中。在`--check`模式下，会省略文件保存，以验证像素和帧的接收情况。由于本示例需要自行创建device，因此在SDK的链接指定中会添加`-ld3d11`。

操作系统与验证环境的区分与[组件的环境条件](./d3d11-component.md#可用环境与-sdk)相同。若无法创建所需的 Direct2D 接口，生成将返回 HRESULT 从而失败，输出将为 NULL。

[公开头文件](../../include/boxrig/render/d3d11.h)、[渲染方式](./renderers.md)、[文档目录](./index.md)
