# 构建与安装

[English](../en/building.md) · [العربية](../ar/building.md) · [Español](../es/building.md) · [Français](../fr/building.md) · [हिन्दी](../hi/building.md) · [日本語](../ja/building.md) · [한국어](../ko/building.md) · [Português](../pt/building.md) · [Русский](../ru/building.md) · 简体中文

这是从源代码构建 boxrig，并准备供应用程序使用的头文件和库的步骤。以 Linux 上的 GCC 和 GNU Make 为基础，针对 Windows 则使用 MinGW-w64 进行交叉构建。

在不使用画面的情况下解析终端输出，或自行实现渲染时，会使用 boxrig core。若要嵌入到现有窗口中，则需添加 boxrig UI 以及目标环境的库。对于与 shell 进行通信的配置，还需要会话和PTY的库。选择方式请参阅[库的配置](../../README_zh-CN.md#库的组成)，创建后用于测试的程序请参阅[快速入门](./getting-started.md)。

## 准备源代码与依赖项

```sh
git clone --recursive https://github.com/kekyo/boxrig.git
cd boxrig
```

如果使用已获取的源码，请在仓库根目录下执行 `git submodule update --init`。固定版本的依赖源码将被放置在 `deps/` 中。无需直接修改外部代码。

Makefile 所引用的主要开发环境如下。版本条件基于此源代码树的构建定义。请将所使用配置所需的开发包安装到操作系统上。

| 用途 | 所需内容 |
| --- | --- |
| 公共 | GCC、GNU Make、Git、pkg-config |
| X11 | Xlib、XComposite、XRender、XFixes、GLib/GIO |
| Linux 字符渲染 | Pango 1.50 及以后、Cairo 1.18 及以后、PangoCairo、PangoFT2、Fontconfig |
| GTK 3/4 | GTK 3.24 及以后/GTK 4.14 及以后、IBus 1.5.29 及以后、Wayland 客户端。默认的 GL 支持配置中为 libepoxy |
| 原生 Wayland | Wayland 客户端/服务器 1.22 及以后、xkbcommon 1.6 及以后、IBus 1.5.29 及以后、wayland-scanner、wayland-cursor |
| OpenGL | OpenGL 与 EGL 的开发包。Wayland 版本中也使用 wayland-egl |
| Windows | 面向 amd64 和 i686 的 MinGW-w64。在用 C++ 编写的示例部分中也使用相应的 g++ |
| SDK配置头文件及许可证信息的生成 | Node.js、npm、[生成工具](../../tools/codegen/package.json)的开发依赖 |
| 发布用包的生成 | Bash、tar、gzip、zip。针对Linux多个目标，则需要Podman和QEMU/binfmt |

通用 Makefile 会在读取配置时，查询除指定目标之外的依赖项。即使不链接不必要的 UI，也可能出现 pkg-config 的缺失消息。请首先确认所引入的配置以及已执行的目标。

默认 core 会一并包含用于 Unicode 处理的 utf8proc、PNG 图像的 libpng 和 zlib，并将其嵌入到 `libboxrig.a` 中。仅使用 core 的应用程序无需链接 X11 或 GTK。UI 构建与运行所需的系统库，请根据上述表格按环境进行确认。

直接使用 fcitx 5/4 的路径会使用 GLib/GIO 的 D-Bus 通信，因此无需 fcitx 的开发包。运行时需要所使用的版本对应的守护进程和输入引擎。已在 5.1.7、5.1.12、5.1.19 以及 4.2.9.9 上确认了其运行情况。在 Debian/Ubuntu 上使用 Mozc 时，5 系需要 `fcitx5` 和 `fcitx5-mozc`，4 系需要 `fcitx` 和 `fcitx-mozc`。
在 4 系 X11 中显示系统候选项时，也需要引入 `fcitx-ui-classic` 等 UI。若要将输入委托给 GTK，请一并引入相应的 GTK 用 IME 模块。直接连接与委托的对应范围，请参阅[输入与 IME](./input-ime.md)。

在安装 Linux 或 Windows SDK 之前，请准备好用于生成配置头文件等内容的工具。即使使用 `./build_package.sh --target win32` 仅生成 Windows 版本，也请先执行以下命令。

```sh
npm ci --prefix tools/codegen
```

Wayland 扩展的定义是从固定的 [wayland-protocols 1.50](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tags/1.50) 生成的。生成的头文件和 C 文件会被放置在 `build/` 目录中，不会包含在公开 SDK 中。

## 为 Linux 进行构建

如果要一并构建面向 Linux 的库和演示，执行以下操作。

```sh
make native
```

仅执行 `make` 时，除了针对 Linux 之外，还会构建 Windows 的 amd64/i686 版本。如果不使用 Windows，请指定 `native`。

| 所需成果物 | 命令 | 主要输出目标 |
| --- | --- | --- |
| 仅 core | `make core` | `build/libboxrig.a` |
| GTK 3 演示 | `make boxrig-term-gtk3` | `build/boxrig_term/gtk3/boxrig_term` |
| GTK 4 演示 | `make boxrig-term-gtk4` | `build/boxrig_term/gtk4/boxrig_term` |
| 原生 Wayland 演示 | `make boxrig-term-wayland` | `build/boxrig_term/wayland/boxrig_term` |
| X11 演示 | `make build/boxrig_term/x11/boxrig_term` | 同上路径 |

公共 UI、通信、POSIX 连接分别对应 `build/libboxrig-ui.a`、`build/libboxrig-session.a`、`build/libboxrig-posix.a`。各环境对应的静态库也会放置在 `build/` 目录中。

### 使用 Linux 共享库

core、UI、session、POSIX 的共享版可通过以下命令创建和安装。

```sh
make shared-base BUILD_DIR=/tmp/boxrig-build
make install-shared-base BUILD_DIR=/tmp/boxrig-build PREFIX="$HOME/.local"
pkg-config --cflags --libs boxrig-ui boxrig-posix
```

生成目标为 `BUILD_DIR/shared/`。若省略该指定，则为 `build/shared/`。由于会使用共享版 PIC 对象，因此输出目标与常规静态构建不同。安装目录中会同时包含共享版和静态版，共享版的 SONAME 为 `libboxrig.so.0` 等。分发目录中请包含所使用的库的 `.so.0`，以及作为其依赖的 boxrig 库。
可以加载同一目录下的依赖项，但需要配置应用程序去搜索该目录。可使用标准库搜索路径、应用程序的 RUNPATH，或 `LD_LIBRARY_PATH`。

请为 `PREFIX`、`LIBDIR`、`INCLUDEDIR`、`PKGCONFIGDIR` 指定不包含空格的绝对路径。对于暂存目录，可以使用 `DESTDIR`。生成的 pkg-config 信息是相对于安装位置的路径，因此即使整个 SDK 被移动，也可继续使用。若将其放置在自定义位置，请将该 `lib/pkgconfig` 添加到 `PKG_CONFIG_PATH` 中。
若要获取静态版本的依赖项，则使用 `pkg-config --static --libs`。当共享版本位于同一搜索路径时，选择静态链接还需要在编译器和链接器端进行设置。公开 API 是在已安装的头文件中声明的函数。`BOXRIG_PRIVATE_0` 符号不应从应用程序中使用。随附的 libpng、zlib、utf8proc 均不公开，且与应用程序或 GTK 所使用的 codec 是独立的。

若要在共享版中使用面向 Linux 的全部 15 种类型，则执行以下操作。

```sh
make shared
make install-shared PREFIX="$HOME/.local"
PKG_CONFIG_PATH="$HOME/.local/lib/pkgconfig" pkg-config --cflags --libs boxrig-x11-ogl
```

单独运行 `make native` 时会生成静态版本。要生成共享版本，请指定上述的 `shared`。分发包的 Linux SDK 中会包含以下全部 15 种共享库和静态库。表名会带有 `lib` 和 `.so.0`。链接时使用的 `.so` 也会一并打包。

| 用途 | 库名 |
| --- | --- |
| 基础 | `boxrig`、`boxrig-ui`、`boxrig-session`、`boxrig-posix` |
| GTK 小部件 | `boxrig-gtk3`、`boxrig-gtk4` |
| X11、Wayland | `boxrig-x11`、`boxrig-wayland` |
| OpenGL 渲染 | `boxrig-render-ogl`、`boxrig-x11-ogl`、`boxrig-wayland-ogl` |
| 通知、背景效果 | `boxrig-notification`、`boxrig-background-wayland`、`boxrig-background-gtk3`、`boxrig-background-gtk4` |

如果仅使用部分配置，则指定以下目标。其中也包含所需的 boxrig 依赖库。

| 所需配置 | 构建 | 安装 |
| --- | --- | --- |
| 基础4种 | `shared-base` | `install-shared-base` |
| GTK3或GTK4 | `shared-gtk3`或`shared-gtk4` | `install-shared-gtk3`或`install-shared-gtk4` |
| X11、Wayland | `shared-native` | `install-shared-native` |
| OpenGL 与 X11、Wayland | `shared-opengl` | `install-shared-opengl` |
| 通知、背景效果与 X11、Wayland | `shared-effects` | `install-shared-effects` |

GTK 小部件也可以通过 `GTK_OPENGL=0` 选择仅使用 Cairo 的配置。生成的 `.pc` 版本可通过 `BOXRIG_VERSION` 指定，在分发包中则采用 `screw-up` 获取的版本。pkg-config 名称与上述库名称相同。对于共享链接，使用 `pkg-config --cflags --libs`。若要同时获取静态链接所需的依赖项，则添加 `--static`。

## 针对 Windows 进行交叉构建

```sh
make win32
```

如果只需要其中一方，则使用 `make win32-amd64` 或 `make win32-i686`。库会被生成到 `build/win32/amd64/` 或 `build/win32/i686/`，终端演示会被生成到 `build/boxrig_term/win32/<arch>/`。

常规的PTY连接使用Windows自带的ConPTY。进行构建或安装标准SDK时，无需通过NuGet获取ConPTY。关于在Windows上运行的条件，请确认[支持情况](./compatibility.md)。

## 生成分发用包

要仅生成[面向 Arduino 和 ESP-IDF 的 boxrig UI](./platforms/lovyangfx.md)，请准备好 Git、GNU Make、C 编译器、Node.js 22.12 及以上版本、npm、npx、zip，然后执行 `./build_package.sh --target arduino`。单个 ZIP 将包含 core、面向 LovyanGFX 的 UI、示例代码、日英版使用指南、utf8proc、libpng、zlib 以及各项许可证。Compact、VT、Kitty graphics 的选择将在使用方构建时进行。

要在主机上测试已展开的库，请执行 `make test-arduino-package`。若在 Arduino CLI 中引入 Espressif 的 ESP32 板级环境与 LovyanGFX，并准备好 PlatformIO，则可通过 `make test-arduino-consumers` 在各自环境中从分发 ZIP 文件构建这 3 种配置。不会向实际硬件进行烧录。

Linux 版会根据分发地址和 CPU 生成 Podman 容器。对象为以下 9 种。Windows 版则如往常一样，在宿主机的 MinGW-w64 中为 amd64 和 i686 生成。

| 发布位置 | 版本 | CPU |
| --- | --- | --- |
| Debian | 13（trixie） | x86_64、i686、arm64、armv7l、riscv64 |
| Ubuntu | 24.04 | x86_64、arm64 |
| Ubuntu | 26.04 | x86_64、arm64 |

主机需要 Podman、GNU Make、Git、tar、Node.js 22.12 及以上版本，以及 npm 和 npx。请使用满足[生成工具依赖条件](../../tools/codegen/package-lock.json)的 Node.js 版本。若要针对与主机不同的 CPU，还需要注册 QEMU 和 binfmt 处理程序。详情请参阅[Podman 的多架构构建](https://docs.podman.io/en/v4.9.3/markdown/podman-build.1.html)。如果也要生成 Windows 版本，请准备前述的交叉构建环境。

首先构建已引入依赖库的镜像，随后生成包。

```sh
./prereq.sh
./build_package.sh
```

`prereq.sh` 会复用已创建的镜像。如果要更新依赖，请使用 `./prereq.sh --force` 重新生成。如果要限定范围，请为两者指定相同的 `--distro`、`--release` 和 `--arch`。

```sh
./prereq.sh --distro debian --arch i386,armhf,riscv64
./build_package.sh --target linux --distro debian --arch i386,armhf,riscv64 --jobs 8
```

每个过滤器均可用逗号分隔指定多个。`amd64` 会被视为 `x86_64`，`i386` 会被视为 `i686`，`aarch64` 会被视为 `arm64`，`armhf` 会被视为 `armv7l`。也可指定 `13`、`noble`、`resolute` 作为发行版，它们分别对应 `trixie`、`24.04`、`26.04`。添加 `--list-targets` 后，无需构建镜像或包即可查看目标列表。

`build_package.sh` 会初始化所需的子模块。除非仅生成 Windows 版本，否则也会执行 `npm ci`。默认情况下，脚本会在仓库根目录的 `artifacts/` 中生成 9 种 Linux 包、2 种 Windows 包和 1 个供 Arduino 与 ESP-IDF 共用的 ZIP 包。脚本通过 `npx --yes screw-up format -f -e '{version}'` 调用 [screw-up 的 format 命令](https://github.com/kekyo/screw-up#format-command) 获取版本号。

| 文件名 | 对象 |
| --- | --- |
| `boxrig-<version>-linux-<distro>-<release>-<arch>.tar.gz` | 针对指定分发目标和 CPU 的 Linux SDK |
| `boxrig-<version>-win32-amd64.zip` | 64 位 Windows |
| `boxrig-<version>-win32-i686.zip` | 32 位 Windows |
| `boxrig-<version>-arduino.zip` | Arduino IDE、PlatformIO、ESP-IDF 共通的源代码库 |

例如，Ubuntu 24.04 的 x86_64 版本是 `boxrig-0.1.0-linux-ubuntu-24.04-x86_64.tar.gz`。Linux 版和 Windows 版的解压目标目录名中也包含相同的版本号。面向 Arduino、ESP-IDF 的 ZIP 会解压到 `boxrig/`。此文件夹也可作为 ESP-IDF 的组件使用。
请选择 Linux 版本时，使其与文件名中注明的分发地址及 CPU 相匹配。

Linux 版和 Windows 版各自的归档中均包含目标操作系统的 SDK、终端演示、emitter、英文 README 以及许可文档。使用示例的源代码不会随附。请参阅仓库中的 [examples/](../../examples/)。不会随附日文文档，可从 README 中链接至网上的日文版本。Linux 的终端演示为 `bin/boxrig_term_x11`、`boxrig_term_gtk3`、`boxrig_term_gtk4`、`boxrig_term_wayland`。
Windows 版包含 `bin/boxrig_term.exe` 和 launcher。

将依次处理每个目标。`--jobs` 表示单个目标内 Make 的并行数，默认为 `JOBS` 环境变量，若未指定则为宿主机的 CPU 数。只有所有选定的目标均成功后，才会替换同名归档。若未创建用于容器的镜像，则会显示所需的 `prereq.sh` 命令后退出。

仅生成 Windows 版本时，使用 `./build_package.sh --target win32`。在主机开发环境中生成 Linux 版本时，使用 `./build_package.sh --target native`。此情况下的文件名为 `boxrig-<version>-linux-<arch>.tar.gz`，其中 `<arch>` 为 `uname -m` 的输出结果。

不涉及构建的脚本验证通过 `bash tests/check_package_scripts.sh` 执行，整体测试通过 `make -j1 test` 执行。整体测试中的包验证针对主机 Linux 版和 Windows 版。

## 安装所需的模块

使用 `PREFIX` 指定安装位置。若不写入系统而进行尝试，则可指定仓库下的 `build/` 目录。

```sh
make install-gtk4 PREFIX="$PWD/build/sdk-gtk4"
```

| 使用的配置 | 安装目标 | pkg-config名称 |
| --- | --- | --- |
| 仅 core 静态库 | `install-core` | 直接指定 `lib/libboxrig.a` |
| GTK 3 | `install-gtk3` | `boxrig-gtk3` |
| GTK 4 | `install-gtk4` | `boxrig-gtk4` |
| 原生 Wayland | `install-wayland` | `boxrig-wayland` |
| OpenGL 渲染 API | `install-render-ogl` | `boxrig-render-ogl` |
| X11 OpenGL 组件 | `install-x11-opengl` | `boxrig-x11-ogl` |
| Wayland OpenGL 组件 | `install-wayland-opengl` | `boxrig-wayland-ogl` |
| Win32 core | `install-core-win32-amd64` | `boxrig` |
| Win32 标准 UI | `install-win32-amd64` | `boxrig-win32` |
| Win32 OpenGL | `install-win32-opengl-amd64` | `boxrig-render-ogl`、`boxrig-win32-ogl` |
| Direct3D 11渲染API | `install-render-d3d11-amd64` | `boxrig-render-d3d11` |
| Direct3D 11组件 | `install-win32-d3d11-amd64` | `boxrig-win32-d3d11` |

Windows 的 i686 版本会将目标末尾替换为 `i686`。对于不同的架构，请指定另一个安装路径。

通知与 GTK、Wayland 背景效果还有另一个安装目标。使用时请确认[背景指南](./background.md)和公共头文件。没有安装目标的独立配置会使用在源代码树中生成的库。若要统一准备目标操作系统的 SDK，则使用上述 `build_package.sh`。

## 从安装位置链接

公共头文件位于 `include/boxrig/`，库位于 `lib/`，pkg-config 信息位于 `lib/pkgconfig/`。

```sh
export PKG_CONFIG_PATH="$PWD/build/sdk-gtk4/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
pkg-config --cflags --libs --static boxrig-gtk4
```

上述各个安装目标会放置静态归档。添加 `--static` 后，也可以获取归档所需的依赖库。在 Linux 上同时使用共享版本时，请选择 `install-shared`。命令中显示的系统库开发包也是必需的。在 Ubuntu 24.04 上链接 GTK 等静态依赖时，为了解析 D-Bus 指定的 `libsystemd`，也请引入 [`libsystemd-dev`](https://packages.ubuntu.com/noble/libsystemd-dev)。

对于 Windows，为避免混入主机端的库，仅指定目标安装路径。

```sh
make install-win32-amd64 PREFIX="$PWD/build/sdk-win64"
PKG_CONFIG_LIBDIR="$PWD/build/sdk-win64/lib/pkgconfig" \
  pkg-config --cflags --libs --static boxrig-win32
```

使用 `make install-*` 进行安装的示例因模块而异。`share/boxrig/examples/` 中会放置 Win32 可执行示例以及各环境用于外部滚动条的头文件等。并非所有演示都会被安装。

当以静态链接方式链接 Win32 UI 时，无需 boxrig 派生的额外 DLL。OS 自带的 ConPTY 也不需要额外的 DLL 或 EXE，但如果选择了任意 boxrig DLL，则需要将该 DLL 同梱。若明确使用同梱版 ConPTY，则需要目标架构的 DLL、与 OS 匹配的主机以及许可证显示。[ConPTY 的分发文件](../../deps/conpty/README.md) 请予以确认。

## 选择任意功能

### 选择 core 的功能

使用 `make core` 可以生成终端本体的静态库。可用的定义和默认值位于配置头文件中。默认终端支持 Unicode，并可使用所有终端功能。[配置头文件](../../include/boxrig/config.h)

例如，可以使用 Unicode 显示和扩展 VT 控制，构建一个省略了图像处理和 libpng 的终端。

```sh
make core BUILD_DIR=build/text-terminal CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
```

| 定义（前缀为`BOXRIG_FEATURE_`） | 可选内容 |
| --- | --- |
| `ENCODING_HOOKS` | 设置为 `1` 可注册外部字符编码转换器。两种单元格格式的默认值均为 `1`。[字符编码与原始字节](./terminal-io.md#字符编码与原始字节) |
| `KITTY_GRAPHICS` | 设置为 `0` 可省略图像处理和 libpng。 |
| `TEXT_MONITOR`、`TEXT_RECOGNIZER` | 可分别选择字符串出现监控与模式识别。在 Unicode 构成下，即使将两者均设为 `0`，也可使用常规搜索。 |
| `HISTORY_DEFLATE`、`CHECKPOINT` | 可以分别选择压缩回滚历史以及保存/恢复终端状态。若将这两项和图像都设为`0`，则可省去 zlib。要保留的回滚历史行数通过生成时的`scrollback_capacity`指定。 |
| `ALT_SCREEN` | 设为`0`时，仅预留主屏幕。 |
| `EXTENDED_VT`、`LOG_CURSOR` | 当 `EXTENDED_VT=0` 时，将进入使用回车、换行、后退、制表符、换页、滚动、16 色、行清除的日志显示模式。若添加 `LOG_CURSOR=1`，则还可使用光标移动、显示切换以及屏幕清除功能。 |
| `COMPACT_CELLS` | 当值为 `1` 时，每个单元格由 1 字节的 ASCII 字符以及各 4 位的前景色和背景色组成。若写入单元格的字符超出 ASCII 范围，则每 1 个符号位置会变为 1 列的 `?`。显示多语言正文或表情符号时，将使用默认的 Unicode 单元格。 |

小型单元格适用于无回滚历史的单屏 core。图像、字符监控与识别、回滚历史压缩、检查点、替代画面、扩展 VT 的默认值均为 `0`。渲染端可通过 `boxrig_terminal_take_dirty()` 获取变更范围，并通过 `boxrig_terminal_get_cell()` 重新读取任意单元格。在小型单元格中更改屏幕尺寸时，会以左上角为基准保留重叠区域。

分发时，请指定与上方相同的 `BUILD_DIR` 和 `CPPFLAGS`，然后执行 `make install-core`。安装目标处的 `boxrig/config.h` 中会写入确定的配置。使用 SDK 的应用程序可通过此头文件判断可用的 API。各配置下的代码与常量大小以及初始堆，可在相同驱动下进行比较。[core 的功能选择与大小实测值](./core-features.md#按配置划分的代码大小与内存占用)

如果在分发目标处从源码构建 SDK，可以在构建主机上使用相同的 `CPPFLAGS` 执行 `make package-codegen`。将生成的 `$(BUILD_DIR)/generated/include/boxrig/config.h` 同步打包，并通过 `BOXRIG_PREGENERATED_CONFIG` 将其路径传递给分发目标的 Make，这样库与 SDK 就会采用相同的配置。

### 选择 GUI 的渲染方式

GTK 的默认构建包含 Cairo 和 OpenGL 两者。仅包含 Cairo 的配置如下创建。

```sh
make GTK_OPENGL=0 boxrig-term-gtk3 boxrig-term-gtk4
```

再次指定 `GTK_OPENGL=1` 时，就会恢复到支持 GL 的配置。库的默认设置是 Cairo，但附带的演示会优先使用 GL。请区分“纳入构建”的方式与“运行时选择”的方式。

原生 Wayland 演示会在默认的 `WAYLAND_LIBDECOR=auto` 下检测 libdecor 0.2 及以上版本。`1` 表示强制引入，`0` 表示不使用。libdecor 是用于演示装饰的依赖项，不包含在常规 Wayland 组件 SDK 中。

## 构建失败时

pkg-config 错误会检查指定开发包是否存在以及其版本。如果没有 Windows 编译器，请安装 MinGW-w64，或者仅指定 Linux 目标。

构建会将警告视为错误。在禁用警告并继续之前，请确认您使用的编译器、依赖的版本以及已执行的命令。同时请确认不要将源代码树中的文件与另一个 SDK 的头文件混用。

[返回文档目录](./index.md)
