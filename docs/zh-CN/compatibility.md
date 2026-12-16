# 支持情况

[English](../en/compatibility.md) · [العربية](../ar/compatibility.md) · [Español](../es/compatibility.md) · [Français](../fr/compatibility.md) · [हिन्दी](../hi/compatibility.md) · [日本語](../ja/compatibility.md) · [한국어](../ko/compatibility.md) · [Português](../pt/compatibility.md) · [Русский](../ru/compatibility.md) · 简体中文

关于[README的功能](../../README_zh-CN.md#功能)，这是用于确认可用范围及所需配置的概要。可在boxrig core中解析字符和图像的控制序列，并在boxrig UI中集成显示与输入功能。请先确认功能概要，然后再查看所使用环境的要求。控制序列的详细信息、操作系统的最低要求以及验证环境均已汇总于文末的参考链接处。

## 对照表的阅读方法

“支持”指的是通过公开 API 或附带实现来处理的功能。根据操作系统、渲染方式、输入方法以及应用程序端的连接，使用条件会有所不同。代码层面的最低条件与实际运行确认过的环境并不相同。

## 终端功能概览

字符串的获取/搜索以及向输入列的转换，仅使用 core 也可实现。基于字体的显示，以及对预编辑文本、候选项和选区的装饰，则使用 UI。与 shell 的通信，以及标题、通知等操作系统操作，均由应用程序端进行连接。

| 用途 | 对应的内容 | 详情 |
| --- | --- | --- |
| 字符与控制 | UTF-8、组合字符、表情符号、ANSI 颜色、RGB 颜色、装饰、闪烁、画面与回滚历史 | [控制序列](./reference/terminal-sequences.md) |
| 输入 | 换行设置、按键设置、Kitty 键盘、粘贴、鼠标、焦点 | [收发设置](./terminal-io.md) |
| 正文的使用 | 快照、选择、完全匹配搜索、出现监视、限定范围的正则表达式识别 | [字符串](./text.md) |
| 图像 | Kitty graphics 的静态图像、布局、外部传输、动画 | [图像规格](./reference/graphics.md) |
| 主机集成 | 标题、链接、剪贴板、通知、外部图像请求 | [主机集成](./host-integration.md) |
| 外观 | 字体、放大、背景、透明、颜色校正、光标与选区 | [文档目录](./index.md) |

## 按环境划分的差异

[面向LovyanGFX的boxrig UI](./platforms/lovyangfx.md)可在Arduino和ESP-IDF中使用。Compact版支持ASCII和16色日志显示，VT版支持UTF-8、RGB指定、终端响应及输入。字符宽度与内置字体可显示的字形范围是分开的。已在实物上验证的是搭载ILI9341的ESP-WROVER-KIT。以下面向桌面的功能对应表不适用于嵌入式版。

UI 可嵌入 X11、GTK 3、GTK 4、原生 Wayland 和 Win32。除标准渲染外，还可选择任意的 OpenGL 和 Windows 的 Direct3D 11。若仅使用 core，则无需窗口和渲染库。

背景效果、候选窗口、剪贴板、无障碍功能也依赖于操作系统侧的功能。请在[环境别对应表](./reference/platform-support.md)中确认使用条件。

## IME的周边字符串与同步编辑

支持预编辑文本的显示以及常规 IME 确定字符的发送。当应用程序注册了编辑文档时，也可使用周边字符串的引用和同步编辑。

仅传递周边字符串的连接，与能够确定编辑请求的所有者连接是不同的。在 GTK 3/4、native Wayland、XIM 中，当连接编辑所有者时，文档的删除与确认仅执行一次。在 Win32 中会处理周边文档和重新转换，但常规的 IME 确认会继续向PTY发送数据。仅仅存在通用的设置函数，并不意味着所有环境的编辑路径都会相同。

[输入与IME](./input-ime.md)中记载了连接步骤，[环境别对应](./reference/platform-support.md#ime通知剪贴板无障碍)中记载了各输入方法的条件。

## Windows 分层最低要求

与 core 通信的基础部分、字符渲染、GPU 渲染，在 ConPTY 中所需的 Windows 版本各不相同。由于可以为旧版操作系统链接 core，请勿因此判定整个终端演示也能运行。

SDK 的 i686 基础部分以 Windows 2000 为基准，amd64 以 Windows XP x64 为基准。标准 UI 需要 DirectWrite，D3D11 需要 Direct2D 1.1 等，OS 附带的 ConPTY 为 Windows 10 1809 及以后版本。详细版本与确认范围请参阅 [Windows 的分层条件](./reference/platform-support.md#windows的分层条件)。

<a id="osc-99-desktop-notification"></a>

## 通知处理

解析 OSC 99 的标题、正文、标识符、显示条件和紧急程度。附属终端会在全部 5 个环境中连接到通知提供者，但默认情况下会拒绝显示。仅在以 `BOXRIG_ALLOW_NOTIFICATIONS=1` 启动时才允许，并且也会限制频率。

对通知解析能力的咨询并不表示 OS 已授予显示许可。详情请参阅[控制序列](./reference/terminal-sequences.md#osc-99-通知)和[环境别对应](./reference/platform-support.md)。

## 不支持

sixel 和 iTerm2 的图像、打印机输出不支持。GTK 3/4 除了终端的 role 之外，还默认提供无效的文本公开功能。启用后，可从辅助技术获取当前显示的文本、光标、选区、字符属性以及变更通知。GTK 4 不提供文本坐标获取功能，也不提供来自辅助技术的光标和选区变更功能。设置方法和范围请参阅 [GTK](./platforms/gtk.md#从支持技术中获取正文)。

正则表达式识别存在语法和处理量限制，完全匹配搜索不提供 Unicode case folding 或规范化等搜索选项。过往的[搜索转换的试作](./search-capability-prototype.md)不作为公开功能处理。

## 详细规格指南

| 想要查询的内容 | 文档 |
| --- | --- |
| 接受的控制序列、响应和按键编码 | [控制序列](./reference/terminal-sequences.md) |
| 图像格式、布局、传输和容量 | [图像规范](./reference/graphics.md) |
| 操作系统、IME、渲染环境的要求和验证范围 | [平台支持](./reference/platform-support.md) |
| 按用途查找公共头文件 | [API 索引](./reference/api.md) |
| 随附文件、运行时依赖和许可证 | [分发条件](./reference/distribution.md) |

[文档目录](./index.md)
