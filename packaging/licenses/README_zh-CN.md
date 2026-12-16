# boxrig与第三方组件的许可证

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · 简体中文

boxrig 本身的代码采用 MIT 许可证。正文位于 `LICENSE` 中。所嵌入的库及生成数据均适用各自的版权声明和分发条件。请保留与重新分发成果物相对应的正文和显示内容。本目录汇总了面向同一操作系统的 SDK 各配置中所使用的显示内容。仅使用单个库时，未必会使用表中列出的所有组件。

## 通用的内置代码和数据

| 组件 | 使用位置 | 许可证正文 |
| --- | --- | --- |
| [utf8proc](https://github.com/JuliaStrings/utf8proc) | core的Unicode处理 | `utf8proc-LICENSE.md`。包含MIT与Unicode数据显示的完整文本 |
| [libpng](https://github.com/pnggroup/libpng) | core的PNG处理 | `libpng-LICENSE`。PNG Reference Library License |
| [zlib](https://github.com/madler/zlib) | core的压缩处理 | `zlib-LICENSE` |
| [Unicode 18.0.0](https://www.unicode.org/Public/18.0.0/ucd/) | UI单词边界表 | `Unicode-LICENSE.txt`。Unicode License V3 |

在分发 libpng 和 zlib 二进制文件时，致谢并非必需，但 SDK 中收录了正文。utf8proc 中所含的 Unicode 数据显示以及 UI 的 Unicode License V3 均予以保留。这并不取代这些文件的许可证为 boxrig 的 MIT 许可证。

## Linux

针对 Linux，会收录在演示 URL 启动处理中使用的 [cardio](https://github.com/kekyo/cardio) 的 `cardio-LICENSE`，以及 [Wayland 协议](https://gitlab.freedesktop.org/wayland/wayland-protocols) 的 `Wayland-protocols-COPYING`、`Wayland-protocols-NOTICES.md`。后者保留了作为生成代码基础的各 XML 的版权声明与条款。

使用 GTK 3、GTK 4、Pango、GLib/GObject/GIO、IBus、ATK、glibc 等系统共享库。这些库及其使用均受 LGPL 约束。正文位于 `LGPL-2.1.txt` 中。Cairo 可选择 LGPL 2.1 或 MPL 1.1，本发行版选择 LGPL 2.1。参考项为 [GTK](https://docs.gtk.org/gtk4/)、[Cairo](https://www.cairographics.org/)、[LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html)。

所分发可执行文件以动态链接至用户系统中所存共享库的配置为前提。不阻碍将其替换为接口兼容的修改版，也不阻碍为确认其运行而进行的修改或逆向工程。若要随附系统库本身或对其进行静态链接，则需要另行满足相应源代码、重新链接手段等分发条件。

## Windows与GCC运行时

针对 Windows，会将 MinGW-w64 运行时的显示内容收录为 `MinGW-w64-LICENSE.txt`。对于 GCC 运行时，则收录 `GPL-3.0.txt` 和 `GCC-Runtime-Library-Exception.txt`。Linux 下的 C++ 演示也会使用 GCC 运行时。在满足 [GCC 的例外条款](https://www.gnu.org/licenses/gcc-exception-3.1.html) 的构建中，可以将 boxrig 自身的代码保持 MIT 许可证原样进行分发。若要重新分发运行时库本身，请满足针对该库的提供源代码等条件。请参阅 [GCC 的说明](https://www.gnu.org/licenses/gcc-exception-3.1-faq.html)。

常规 Windows 配置使用操作系统自带的 ConPTY，不随附 Microsoft 可执行文件。若选择随附版 ConPTY，请与可执行文件一并保留 `LICENSE.conpty.txt` 和 `NOTICE.conpty.md`。上游 NOTICE 中还包含面向 Windows Terminal 其他配置的显示内容。适用对象为 [ConPTY 1.24.260710001](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) 以及相应的 [Windows Terminal v1.24.11911.0](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0)。

## 来源与从源代码中使用

复制到仓库 `packaging/licenses/` 的上游正文已在 `sources.json` 中记录了获取源 URL 和 SHA-256。MinGW-w64 的正文对应 11.0.1 版上游分发包，GCC 的正文对应 13.2.0 版上游分发包。若使用不同的工具链制作分发包，请核对该版本的约束条件。依赖代码的版本可在仓库的 submodule 中查看，生成数据的版本可通过各数据的来源信息进行确认。

即使从 submodule 或 GitHub 源码 ZIP 使用 boxrig，也请保留附加在依赖代码和数据上的许可证。重新分发成果物时，请一并附上与所使用配置相对应的说明。对 SDK 进行部分卸载时，也请保留其他模块同样使用的许可证说明。
