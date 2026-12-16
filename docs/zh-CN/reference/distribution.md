# 使用 SDK 的应用程序分发

[English](../../en/reference/distribution.md) · [العربية](../../ar/reference/distribution.md) · [Español](../../es/reference/distribution.md) · [Français](../../fr/reference/distribution.md) · [हिन्दी](../../hi/reference/distribution.md) · [日本語](../../ja/reference/distribution.md) · [한국어](../../ko/reference/distribution.md) · [Português](../../pt/reference/distribution.md) · [Русский](../../ru/reference/distribution.md) · 简体中文

集成了 boxrig 的应用程序的分发包，会因是仅使用 core，还是添加 UI 或 PTY 而有所不同。本页面在展示当前可提供的 SDK 之后，将说明链接时与运行时的依赖、各 OS 对应的打包内容以及许可证。SDK 的创建步骤请参阅[构建与安装](../building.md)，首个使用示例请参阅[面向 SDK 的 README](../../../README_pack.md)。

## 当前提供的 SDK 与模块

SDK 采用将头文件、库、pkg-config 定义、使用示例和许可资料安装到任意前缀的格式。这并不是指可以下载包含全部功能的通用归档。

| 组成 | 安装目标、pkg-config名称 |
| --- | --- |
| 仅静态 core | `install-core`。使用随附的配置头文件和 `libboxrig.a` 进行直接链接。[指定功能构建 SDK](../core-features.md#指定功能创建-sdk) |
| Linux 共享版基础 4 个库 | `install-shared-base`。`boxrig`、`boxrig-ui`、`boxrig-session`、`boxrig-posix` |
| Linux 共享版 GTK | `install-shared-gtk3`/`install-shared-gtk4`，若是两个版本则用 `install-shared`。`boxrig-gtk3`/`boxrig-gtk4` 与基础 4 个库 |
| GTK 3/4 | `install-gtk3`/`install-gtk4`，`boxrig-gtk3`/`boxrig-gtk4` |
| 原生 Wayland | `install-wayland`，`boxrig-wayland` |
| 公共 OpenGL 渲染器 | `install-render-ogl`、`boxrig-render-ogl` |
| X11/Wayland 的 OpenGL 组件 | `install-x11-opengl`/`install-wayland-opengl`、`boxrig-x11-ogl`/`boxrig-wayland-ogl` |
| Windows 的 core、标准 component | `install-core-win32-{amd64,i686}`、`install-win32-{amd64,i686}`。`boxrig`、`boxrig-win32` |
| Windows 的 OpenGL | `install-win32-opengl-{amd64,i686}`。`boxrig-render-ogl`、`boxrig-win32-ogl` |
| Windows 的 D3D11 | `install-render-d3d11-{amd64,i686}`、`install-win32-d3d11-{amd64,i686}`。`boxrig-render-d3d11`、`boxrig-win32-d3d11` |

传统的 install 目标提供静态库。Linux 的共享版目标与分发包中也包含 core、UI、session、POSIX、GTK3、GTK4 的 `.so.0`。Windows 的 OpenGL 还有 DLL 与 import library 的配置。D3D11 当前的安装为静态库。请按目标 ABI 分开前缀。

## 链接时与运行时的依赖

头文件位于 `include/boxrig/`，库和 `.pc` 文件位于 `lib/` 和 `lib/pkgconfig/`，使用示例位于 `share/boxrig/examples/`，许可资料位于 `share/licenses/boxrig/`。不同模块所包含的使用示例也有所不同。

`.pc` 用于根据自身位置获取前缀，因此可以随目录一起移动。Linux 共享版的 6 个 `.pc` 可通过 `BOXRIG_VERSION` 指定版本，在分发包中与分发版本保持一致。其余 `.pc` 的值为 `0.0.0`。针对 Windows 的链接时，请仅将 `PKG_CONFIG_LIBDIR` 设置为目标 SDK，不要混入主机 Linux 的 `.pc`。
静态链接的附加依赖项通过 `pkg-config --static --libs` 获取。

即使链接了静态库，GTK、Pango、Cairo 等系统共享库也不会一并进入可执行文件。所需的运行时依赖会因所选的配置而有所不同。

默认的 core 包含 utf8proc、libpng 和 zlib。对于小型单元格，会省略 utf8proc。libpng 用于图像，zlib 用于图像、回滚历史压缩和检查点，因此根据所选功能，链接目标会发生变化。[第三方许可证](#第三方许可证与来源)

## 在 Linux 上分发

core 的 Unicode、PNG、压缩依赖已包含在 `libboxrig.a` 和 `libboxrig.so.0` 中，codec 的符号不会从共享版本中公开。若使用共享版本，请将所需的 boxrig `.so.0` 放置在同一目录中。请通过应用程序的 RUNPATH 或 `LD_LIBRARY_PATH` 等，将该目录设为库搜索路径。
不在公开头文件中的 `BOXRIG_PRIVATE_0` 函数不应由应用程序使用，并且 SDK 内的库应保持同一版本。使用 UI 的应用程序需要所选的 X11、GTK、Wayland、Pango、Cairo、IBus 等共享库。OpenGL 还需要目标环境的 EGL/GL 以及驱动程序。

附属终端的 URL 启动会使用 cardio，但嵌入式应用程序可以选择自己的主机处理方式。无需将附属终端的全部依赖强加给仅使用 core 的应用程序。

关于分发时的许可证处理，请根据已审计的[第三方许可证资料](../../../packaging/licenses/README_zh-CN.md)，确认实际使用的配置。系统共享库的使用，与该库本身的随附及静态链接，所需要确认的条件是不同的。也可参考[LGPL 2.1原文](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html)。

## 在 Windows 上分发

使用标准静态链接时，无需 boxrig 自身的 DLL。若选择 OpenGL DLL 构成，则会将已链接的 DLL 以及所需的运行时，以对应的 ABI 形式一并打包。请确认可执行文件的 import，包括其新增的依赖项。

附属终端使用与`boxrig_term.exe`位于同一位置的`boxrig_term_launcher.exe`。此启动器用于演示中的子进程启动，并非所有使用SDK的应用程序都必需的文件。

DirectWrite、DWM、Direct3D、OpenGL 由操作系统和驱动程序提供。仅放置 boxrig 的文件，并不能向旧操作系统添加这些功能。背景透明和 GPU 渲染所需的条件已分类至[按环境划分的对应情况](./platform-support.md)。

## 选择与操作系统自带的 ConPTY 同捆的版本

默认为 `BOXRIG_WIN32_PTY_RUNTIME_SYSTEM`，会动态加载操作系统自带的 ConPTY。在此配置下，不会随包一同提供 Microsoft 的 DLL 或可执行文件。

| 选择 | 操作 |
| --- | --- |
| SYSTEM | 使用操作系统自带的版本 |
| PACKAGED_PREFERRED | 优先使用指定目录中的打包版本。在无法使用目标文件或功能的条件下，回退至操作系统自带版本 |
| PACKAGED_REQUIRED | 仅使用打包版本，失败时不会回退至操作系统自带版本 |

PREFERRED 并非会隐藏所有错误的设置。它不会处理权限、资源不足等错误，也不会执行为重新运行已启动的子进程而进行的切换。诊断中显示的 host 候选信息，也会与实际已启动进程的证明区分开来。有关该设置的定义，请参阅 [pty.h](../../../include/boxrig/win32/pty.h)。

任意执行 `make conpty-runtime-assets` 都会获取在 Makefile 中固定的 ConPTY 1.24.260710001，并进行 SHA-256 校验。`conpty.dll` 应与应用程序的 ABI 相匹配，`OpenConsole.exe` 应与操作系统的架构相匹配。分发时请保留所需的 x86/x64/arm64 host 配置，并包含 `LICENSE.conpty.txt` 和 `NOTICE.conpty.md`。
[目标包](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001)与[对应的上游版本](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0)即为来源。

## 第三方许可证与来源

boxrig 采用 [MIT License](../../../LICENSE)。第三方代码和数据的条款均保留各自原文。SDK 的 `share/licenses/boxrig/` 目录中包含 utf8proc、libpng、zlib、Unicode，以及按配置划分的 Wayland、cardio、MinGW-w64、GCC 等相关资料。

获取源 URL 和哈希位于 [sources.json](../../../packaging/licenses/sources.json)，各配置的说明见 [第三方许可证资料](../../../packaging/licenses/README_zh-CN.md)。GCC 运行时也与 [GCC Runtime Library Exception](https://www.gnu.org/licenses/gcc-exception-3.1.html) 相关。若要在其他版本的工具链中分发，请与该版本的原文进行核对。

## 未提供的分发功能

SDK 可以通过 Makefile 的 install 目标生成，也可以通过 `build_package.sh` 打包为归档文件。Linux 共享版具有 SONAME 和符号版本，但不提供跨版本的 ABI 兼容性保证，也不提供兼容性检查的自动化。

[文档目录](../index.md)
