# boxrig

用于在应用程序中嵌入终端功能的 C99 库。

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · 简体中文

> 本文由[日语原文](./README_ja.md)机器翻译而成，可能存在错误。欢迎提交拉取请求进行更正。

## 什么是 boxrig？

boxrig 是一个通用库，用于创建能显示 shell 和命令输出、接受键盘和鼠标操作的终端应用程序。

boxrig 负责文字样式、滚动、图像、输入法（IME）和选区等终端功能。您可以将终端连接到 shell 或远程服务器，也可以用它实现文本终端模拟器。

可以把 boxrig 理解为一个通用版的 `xterm` 终端引擎。它增加了对现代扩展转义序列的支持，提供终端所需的界面元素，并通过一套 API 适配多种环境。

公共 API 使用 C99，可以从 C++ 调用，也可以通过外部函数接口（FFI）调用。

## 功能

- 多语言显示，支持 UTF-8、组合字符、表情符号、双向文本和后备字体
- 16 色、256 色和 RGB 颜色，文字样式、光标、滚动和屏幕切换
- 使用 Kitty graphics 在终端内显示图像
- 键盘、鼠标和粘贴操作
- 文本选择、复制和搜索，监测特定文本的出现，为识别结果添加样式
- 通过 IBus、fcitx 5/4 和 Win32 IME 输入文字并显示预编辑文本
- 自定义字体、显示颜色、背景、透明度和滚动条
- 支持 X11、Wayland、GTK 3/4 和 Windows（Win32）
- 支持 Arduino 和 ESP-IDF。后端使用 [LovyanGFX](https://github.com/lovyan03/LovyanGFX)。
- 支持 OpenGL（GL3、EGL）和 Direct2D/Direct3D 硬件加速

以下截图来自终端示例程序 `boxrig_term`。各项功能的支持范围见[兼容性](./docs/zh-CN/compatibility.md)。

用 boxrig 显示 shell

![Shell 显示示例](./images/shell.png)

通过 Kitty graphics 在终端内显示图像

![使用 Kitty graphics 进行的图像显示](./images/kitty-image-static.png)

透明背景

[elder-terms](https://github.com/kekyo/elder-terms/) 在终端背景上叠加图像，并设置背景透明度。

![透明背景的显示示例](./images/transparent-background.png)

[scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/) 利用 Kitty graphics 显示封面图像

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

[elder-terms](https://github.com/kekyo/elder-terms/) 是 boxrig 团队开发的终端应用程序。它使用了 boxrig 的多项功能。想了解 boxrig 在实际应用中的表现，可以试用 elder-terms。

要在嵌入式设备上体验 boxrig，可以试试 [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html) 演示程序。

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## 实现示例

boxrig 提供两个库，分别是 boxrig core 和 boxrig UI。

- boxrig core 解析并解释字节序列，管理字符、属性、屏幕状态和滚动历史。它不依赖窗口系统或输入输出设备，可以在自定义渲染环境中复用。core 还可以提取和搜索文本，并将输入转换为待发送的字节序列。您需要自行接入渲染、设备输入和通信功能。
- boxrig UI 基于 boxrig core，使用特定的输入输出设备进行渲染并接收输入。借助它提供的 API，只需少量代码即可控制 X11 组件或 Win32 控件，并将终端嵌入应用程序。

以下 boxrig 示例分别摘自使用 UI 和 core 的应用程序。

### 为应用程序添加终端显示

在 X11 中，依次创建终端、UI 模型和带有子窗口的组件。

以下 boxrig UI 代码假定您已准备好 X11 连接 `display` 和父窗口 `window`。

```c
    // 获取 boxrig UI 构成信息
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // boxrig UI的初始化
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

将组件放在父窗口中，并接入事件处理循环。要显示文本，请把收到的数据传给终端，同步更改，然后渲染。

下面的代码将用红色显示“Hello boxrig UI!”。

```c
    // 包含用于渲染红色文字的转义序列的字符串
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // 将字符串输入到 boxrig 中，使其在 boxrig UI 中进行渲染。
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

退出时，先释放持有引用的对象，再释放它们引用的对象。最后关闭父窗口和 X11 连接。

```c
cleanup:
    // 终止处理
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

完整示例见 [boxrig UI 分步教程](./docs/zh-CN/step-by-step/step-by-step-ui.md#首个版本的实现)。

### 在无显示界面的情况下解析终端输出

只用 boxrig core 就能读取解释控制序列后得到的字符和属性。以下代码传入一段带有红色设置的文本，再从第一个单元格中读取字符 `H` 和颜色编号 `1`。

```c
    // 获取 boxrig 配置信息
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // 包含用于渲染红色文字的转义序列的字符串
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // 初始化 boxrig core
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // 将字符串输入到 boxrig 中，从 boxrig 获取应进行渲染的信息。
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // 显示获取到的信息（此处为确认颜色）
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // 终止处理
    boxrig_terminal_destroy(terminal);
    return result;
```

这个示例直接打印读取到的信息。使用 boxrig core 时，您需要自行渲染终端。比如，读取到文字颜色为红色后，就可以调用所在环境的绘图功能，用红色绘制这段文字。

完整示例见[使用 core 构建终端](./docs/zh-CN/step-by-step/step-by-step-core.md)。

## 库的组成

| 目标 | 所需组件 |
| --- | --- |
| 将终端嵌入现有画面 | boxrig UI 与 X11、GTK 3/4、原生 Wayland、Win32 组件 |
| 在微控制器画面上显示终端 | [面向 LovyanGFX 的 boxrig UI](./docs/zh-CN/platforms/lovyangfx.md)。可在 Arduino IDE、PlatformIO、ESP-IDF 中使用同一库，并在构建时选择功能。 |
| 自行实现渲染方法 | boxrig core。可根据需要添加通用 UI 或渲染 API |
| 与 Shell 或其他进程通信 | 会话与 POSIX PTY，或 Win32 PTY |
| 使用 OpenGL 或 Direct3D 11 | 任意相应的渲染库 |

窗口、事件循环和通信对方由应用程序提供。各组件的作用已在[基本概念](./docs/zh-CN/architecture.md)中说明。操作系统要求因所使用的层而异，Windows 的 PTY 需要 Windows 10 version 1809 及以上版本。请在[兼容性](./docs/zh-CN/compatibility.md)中确认。

随 Windows 应用程序一同打包的文件，会因采用静态链接还是 DLL，以及选择哪个 ConPTY 而有所不同。请参阅[分发条件](./docs/zh-CN/reference/distribution.md)。

---

## 快速入门

从[快速入门指南](./docs/zh-CN/getting-started.md)开始，您可以选择环境和使用方法。若要从源代码入手，请继续前往[构建与安装](./docs/zh-CN/building.md)。

如果在开发应用程序的同时进行学习，请根据目标选择相应的指南。

- [在 boxrig UI 中嵌入终端](./docs/zh-CN/step-by-step/step-by-step-ui.md)
- [从 boxrig core 创建终端](./docs/zh-CN/step-by-step/step-by-step-core.md)
- [运行附带的终端示例](./docs/zh-CN/boxrig_term.md)
- [输出控制序列进行测试](./docs/zh-CN/boxrig_emitter.md)

## 详细指南

从 [文档目录](./docs/zh-CN/index.md) 可以查找集成方法、按功能的使用方法以及支持的规范。首次使用时，请从入门指南开始阅读，然后进入所需功能的页面。

选择应用程序中使用的功能后，即可调整 core 的代码大小以及每个终端的内存占用量。对于使用 UTF-8 以外字符编码的连接，可以为每个终端注册转换器。[core 功能选择与大小](./docs/zh-CN/core-features.md)、[字符编码转换器的使用方法](./docs/zh-CN/encoding-hooks.md)

---

## 许可证

boxrig 以 [MIT 许可证](./LICENSE) 提供。所嵌入的库以及要包含在分发包中的文件，均分别适用各自的许可证。请查阅 [第三方许可证指南](./packaging/licenses/README_zh-CN.md)。
