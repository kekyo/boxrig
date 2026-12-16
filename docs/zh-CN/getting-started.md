# 快速入门

[English](../en/getting-started.md) · [العربية](../ar/getting-started.md) · [Español](../es/getting-started.md) · [Français](../fr/getting-started.md) · [हिन्दी](../hi/getting-started.md) · [日本語](../ja/getting-started.md) · [한국어](../ko/getting-started.md) · [Português](../pt/getting-started.md) · [Русский](../ru/getting-started.md) · 简体中文

如果在 Arduino 或 ESP-IDF 中要在微控制器的屏幕上显示终端，请从 [LovyanGFX 的导入步骤](./platforms/lovyangfx.md) 开始。

我们将尝试 boxrig UI 中显示 shell 的示例，以及 boxrig core 中读取字符和颜色的示例。请先查看[README 的功能与显示示例](../../README_zh-CN.md#功能)，并选择与您想要构建的应用程序相近的配置。本示例以能够构建 C99 程序为前提。

## 选择要创建的内容

如果您想将终端嵌入到窗口中，请从 boxrig UI 开始。您可以将带有字体和输入处理的组件放置到 X11、GTK 3/4、原生 Wayland、Win32 应用程序中。

对于独特的渲染环境以及没有屏幕的分析处理，会使用 boxrig core。它可以解析流入终端的字节序列，并获取字符、颜色、光标等状态。

| 测试配置 | 本页确认的结果 | 实现学习指南 |
| --- | --- | --- |
| boxrig UI | 在 X11 窗口中操作 shell | [面向 UI 的逐步指南](./step-by-step/step-by-step-ui.md) |
| boxrig core | 不打开窗口，输出 `H color=1` | [面向 core 的逐步指南](./step-by-step/step-by-step-core.md) |

要操作 shell，除了显示之外，还需要 PTY 等通信通道。生成 core 与启动子进程是不同的操作。也请参阅[组成部分的作用](./architecture.md)。

## 准备所需环境和 SDK

若要从源代码树进行尝试，请准备好 Git、GCC、GNU Make 和 pkg-config，并按照[构建步骤](./building.md)获取依赖源代码。后续命令均在仓库根目录下执行。

```sh
git submodule update --init
make build/libboxrig.a
```

这样就可以准备好 core 的静态库了。无需将 X11 或 GTK 链接到终端解析中。不过，当前的通用 Makefile 在读取配置时会使用 pkg-config 查询各个 UI 依赖。如果出现依赖不足的消息，请查看[构建环境表](./building.md#准备源代码与依赖项)。

如果已安装 SDK，即可使用该 SDK 的公共头文件和库。当前提供的安装路径和 pkg-config 名称，请参阅 [安装列表](./building.md#安装所需的模块)。若不使用源码树而从 SDK 开始尝试，请继续阅读 [SDK 用 README 的使用示例](../../README_pack.md#your-first-example)。下文将使用在源码树中准备的库和运行示例。

## 运行最小使用示例

### 在 UI 中显示 shell

在可使用 X11 的环境中执行以下内容时，会打开一个可操作 shell 的终端窗口。这是汇总了面向 UI 的逐步操作全部阶段的执行示例。

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

`simple_ui_term` 将 boxrig UI 的显示与输入与 shell 启动及 PTY 通信相结合。如果您最初想从显示固定字符串的程序开始构建，请前往 [首个版本的实现](./step-by-step/step-by-step-ui.md#首个版本的实现)。若要在 X11 以外的环境中尝试显示，可从 [boxrig_term 的启动方法](./boxrig_term.md#在每个环境中启动) 中进行选择。

### 在 core 中获取字符和颜色

这是一个在不打开画面的情况下解析包含颜色指定的终端输出的示例。[README中的core示例](../../README_zh-CN.md#在无显示界面的情况下解析终端输出)是来自函数正文的摘录。在`hello_core.c`中写入`#include <boxrig/terminal.h>`和`#include <stdio.h>`，并将示例代码放入`int main(void) { ... }`的主体中。使用`include/`和`build/libboxrig.a`，按如下方式构建。

```sh
cc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  -Iinclude hello_core.c build/libboxrig.a -o hello_core
./hello_core
```

执行结果如下。

```text
H color=1
```

此示例向终端传入带有红色设置的 `Hello`，然后读取左上角的单元格。单元格中不包含控制序列本身，读取到的是字符 `H` 和调色板中的颜色编号 `1`。

## 确认执行结果

core 的示例会以退出码 0 返回成功。由于需要实际读取颜色编号和字符并进行判定，因此成功条件并不仅限于能够编译通过。

如果 UI 示例无法打开屏幕，请确认可以使用 X11 连接，并且拥有所需的字体。在 Wayland 上也可以使用 XWayland 的方式，但这与原生 Wayland 的内置方式不同。如果目标环境不是 X11，请选择 [附带演示的启动方法](./boxrig_term.md) 中所使用的前端。

## 选择以下指南

| 下一步操作 | 阅读文档 |
| --- | --- |
| 逐步构建小型终端 | [面向UI的分步指南](./step-by-step/step-by-step-ui.md) |
| 自己渲染单元格 | [面向core的分步指南](./step-by-step/step-by-step-core.md) |
| 了解应在应用程序中实现哪些处理 | [基本概念](./architecture.md) |
| 修改构建配置和安装路径 | [构建与安装](./building.md) |
| 使用特定功能 | [文档目录](./index.md) |

[返回文档目录](./index.md)
