# boxrig 文档

[English](../en/index.md) · [日本語](../ja/index.md)

boxrig 是一个用于将终端功能嵌入应用程序的 C99 库。[README](../../README_zh-CN.md) 在介绍功能和显示示例之后，还介绍了 UI 与 core 的简短实现示例。从本目录出发，您可以继续查看所需功能的指南、针对不同环境的嵌入步骤以及详细的对应规范。

## 首次使用

若要嵌入到现有窗口中，请使用 boxrig UI。若要自行实现渲染，或进行不使用画面的处理，则使用 boxrig core。请通过 [快速入门](./getting-started.md) 确认运行结果，之后即可逐步创建小型应用程序。

| 文档 | 内容 |
| --- | --- |
| [README](../../README_zh-CN.md) | boxrig 能做什么以及简短代码示例 |
| [快速入门](./getting-started.md) | 选择配置并运行示例的步骤 |
| [构建与安装](./building.md) | 源码、依赖项、SDK、链接的准备工作 |
| [调整 core 的功能与大小](./core-features.md) | 编译时可选择的功能，以及不同配置下的代码大小与内存占用 |
| [基本概念](./architecture.md) | core、UI、通信与应用程序的角色 |

## 添加功能

字符串的获取/搜索以及收发设置，即使在不使用界面的 boxrig core 中也可使用。字体、背景、IME、选区的显示由 boxrig UI 处理。各指南均先展示可使用的功能与代码示例，随后再说明设置与条件。

| 文档 | 可知内容 |
| --- | --- |
| [收发设置](./terminal-io.md) | 换行、按键的发送的字节序列、字符编码 |
| [使用外部字符编码转换器](./encoding-hooks.md) | 转换范围的选择、C99的注册示例、日志、原始字节、连接中的切换 |
| [字符串的获取、选择、搜索](./text.md) | 正文获取、完全匹配搜索、监控、识别 |
| [任意字符串的正则表达式匹配](./regex.md) | 不使用终端的UTF-8匹配、诊断、分割执行 |
| [输入与IME](./input-ime.md) | 预编辑文本、候选项、应用私有文档的编辑 |
| [字体与布局](./fonts-and-layout.md) | 字体、字号、DPI、行数和列数 |
| [主机集成](./host-integration.md) | 标题、剪贴板、通知、外部图像 |
| [背景](./background.md) | 背景颜色、图像、透明、操作系统的背景效果 |
| [显示颜色校正](./color-filters.md) | 按视图更改颜色 |
| [光标与选区](./decorations.md) | 形状与外观设置 |
| [闪烁](./blinking.md) | 文字与光标的闪烁 |
| [滚动条](./scrollbars.md) | 标准滚动条与应用端滚动条 |

## 集成到应用程序中

[面向 UI 的逐步指南](./step-by-step/step-by-step-ui.md) 中，将从显示固定字符串开始构建终端。若要自行实现渲染，请使用 [面向 core 的逐步指南](./step-by-step/step-by-step-core.md)。

[boxrig_term](./boxrig_term.md) 是一个将各环境的显示、输入以及与 Shell 的通信相结合的终端实现代码示例。您可以尝试显示和操作，并从源代码中查看连接到应用程序的处理过程。

| 文档 | 可知内容 |
| --- | --- |
| [通信会话](./sessions.md) | PTY 或自定义通信通道的收发、等待、终止 |
| [X11](./platforms/x11.md) | 与父窗口及事件循环的连接 |
| [GTK 3/4](./platforms/gtk.md) | 小部件布局与帧处理 |
| [native Wayland](./platforms/wayland.md) | 子 surface、事件等待、父方 commit |
| [Win32](./platforms/win32.md) | 子窗口、消息、DPI |
| [LovyanGFX 终端](./platforms/lovyangfx.md) | 在 Arduino 与 ESP-IDF 中的引入、Compact 版与 VT 版的选择、字形与输入输出的设置 |
| [ESP-WROVER-KIT 与 notcurses-demo](./platforms/wrover-notcurses.md) | 在 Linux 与 ESP32 之间双向中继数据，并将终端响应与 PC 版进行比较 |
| [渲染方式](./renderers.md) | 标准渲染、OpenGL、自定义渲染目标 |
| [Direct3D 11 组件](./d3d11-component.md) | 在 GPU 上渲染的 Win32 子窗口 |
| [Direct3D 11 渲染器](./d3d11-renderer.md) | 输出到应用拥有的 texture |

## 查看规格

通过[兼容性](./compatibility.md)，可以查询控制序列与环境的对应关系。[boxrig_emitter](./boxrig_emitter.md)是一个用于输出用于确认的控制序列的工具。

| 文档 | 可知内容 |
| --- | --- |
| [控制序列](./reference/terminal-sequences.md) | 接受的控制序列、查询、输入协议 |
| [图像规格](./reference/graphics.md) | Kitty graphics的传输、布局、容量、响应 |
| [环境别对应](./reference/platform-support.md) | OS、渲染、IME、通知等条件与验证范围 |
| [API索引](./reference/api.md) | 按用途选择的公开头文件 |
| [分发条件](./reference/distribution.md) | SDK的构成、运行时依赖、随附文件与许可证 |
| [分发包专用README](../../README_pack.md) | 如何从SDK运行第一个示例 |

## boxrig 的开发与验证

| 文档 | 可知内容 |
| --- | --- |
| [测试步骤](./development/testing.md) | 整体、按功能、SDK、GUI 与实机的确认 |
| [内部设计](./development/internals.md) | 模块、状态、发送顺序、渲染资源的管理 |
| [字符处理的测量](./text-workload-measurements.md) | 搜索、监控、识别、复制的处理量与保持量 |
| [搜索转换的试作评估](./search-capability-prototype.md) | Unicode 转换的采纳与否与公开功能之间的差异 |
