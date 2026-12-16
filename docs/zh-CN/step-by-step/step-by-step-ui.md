# 实现简易终端应用程序 (UI)

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · [Español](../../es/step-by-step/step-by-step-ui.md) · [Français](../../fr/step-by-step/step-by-step-ui.md) · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · [Português](../../pt/step-by-step/step-by-step-ui.md) · [Русский](../../ru/step-by-step/step-by-step-ui.md) · 简体中文

使用 boxrig UI 库，只需添加少量代码，即可实现终端应用程序。boxrig 还拥有作为执行更低层级数据处理的库的 boxrig core。以下简要说明二者之间的区别

- boxrig core 负责解析和解释字节序列。它不依赖特定环境或外部组件，因此也可以用于 boxrig 默认不支持的设备和平台。显示设备控制、输入处理以及对传输中文本的操作都需要由应用自行实现。
- boxrig UI 基于 boxrig core，使用特定的输入输出设备进行渲染并接收输入。借助它提供的 API，只需少量代码即可控制 X11 组件或 Win32 控件，并将终端嵌入应用程序。

本指南是用于从 boxrig UI 的公开 API 开始，逐步实现可在 X11 环境中运行的终端应用程序的学习资料。此外，也记载了在 Wayland、OpenGL、Win32 (GDI)、Direct 2D/3D 等环境下使用时的大致情况。

boxrig UI 是为普通开发者设计的，不适合希望进行非常精细控制的开发者，也不适合希望将终端实现到 boxrig UI 不支持的完全不同环境中的开发者。在这种情况下，建议先查看 [boxrig core 指南](./step-by-step-core.md)。

目标对象是理解 C 语言（C99）的开发者。

---

## boxrig UI的基础与整体数据流

boxrig UI 与 boxrig core 协同工作，用于渲染 boxrig core 解析出的字符及其装饰，并公开抽象模型和组件，以便将从窗口系统接收到的按键输入等提交给 boxrig core。

在面向 boxrig core 的指南中，展示了逐个获取作为文字显示单位的单元格并进行渲染的步骤，但在 boxrig UI 中，无需自行实现该处理。

首先，请理解以下三个结构体的作用

| 结构体 | 作用 |
| :--- | :--- |
| `boxrig_terminal` | 即为 boxrig core，用于管理终端的逻辑状态。它解析接收到的数据，并保存字符、装饰、光标等内容 |
| `boxrig_ui_model` | 用于管理 boxrig 用户界面的逻辑状态。它将终端与 boxrig UI 连接起来，并将终端的变更传递给所连接的视图 |
| `boxrig_x11_terminal_component` | 用于 X11 的 boxrig UI 组件。它拥有子窗口，负责文字渲染以及按键输入、鼠标操作、IME 等。此外，还提供了若干针对不同平台的特化组件，例如 Wayland/OpenGL/Win32 等 |

这些是不透明结构体，通过生成函数和操作函数进行管理。本指南中，仅生成一个终端、一个 UI 模型和一个组件。

将 boxrig UI 组件放置在您创建的父窗口中。父窗口的生成、事件循环、子进程的启动与通信，都需要在应用程序端实现。以下是一个简单的示意图

```mermaid
flowchart LR
    child["子进程"] -->|"接收的数据"| session["通信处理<br/>由您接入"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"字符或样式的变化"| model["boxrig UI 模型"]
    model -->|"同步更改"| component["boxrig UI 组件"]
    component -->|"渲染"| window["X11 子窗口"]
    events["X11 事件循环<br/>由您实现"] -->|"传递事件"| component
    component -->|"按键等输入"| terminal
    terminal -->|"输出数据"| session
    session -->|"发送的数据"| child
    terminal -->|"宿主事件与请求"| host["终端控制<br/>由您实现"]
```

### 连接终端与 boxrig UI

终端通过 boxrig core 的 `boxrig_terminal_create()` 生成。随后，生成与该终端对应的 UI 模型

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

UI 模型会引用终端，但不会销毁终端。在用完 UI 模型之前，都需要维持该终端。

接下来，将生成用于 X11 的 boxrig UI 组件

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

此函数会在指定的父窗口内生成专用于该组件的子窗口。渲染器、字体和输入处理也会同时准备就绪。由于仅引用父窗口和 UI 模型，请在销毁该组件之前一直保留它们。

### 显示接收到的数据

将接收到的数据输入到 boxrig core 的 `boxrig_terminal_feed()` 中。当终端内容发生变化时，按以下顺序让 boxrig UI 更新显示

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

`boxrig_ui_model_synchronize()` 会将发生在终端中的变更分发到连接到 UI 模型的视图。`boxrig_x11_terminal_component_frame()` 会基于该变更进行渲染。二者均为从应用程序端调用的函数，仅注入数据并不会自动进行渲染。

> 之所以它不像小部件或控件那样，仅仅放置即可发挥作用的组件，是为了留出可按托管应用程序端的渲染需求进行定制的余地。不过，其设计旨在将此类工作量降至最低。

接下来，将以此调用为中心，依次添加所需的处理。

## 首个版本的实现

首先，在 80 位 x 25 行的窗口中，显示固定字符串 `"Hello boxrig UI!"`。

在此示例中，根据终端的单元格尺寸确定父窗口的初始大小，将父窗口的分配传递给组件，并将所得的行数和列数反映到终端中。通过这种顺序，父窗口、组件和终端将使用相同的网格。

由于字体由 boxrig UI 准备，因此无需自行加载 X11 字体。`boxrig_x11_terminal_component_get_effective_metrics()` 会返回实际使用的一个单元格的宽度和高度，在本示例中，据此确定对应于 80 个字符、25 行的父窗口大小。

`boxrig_x11_terminal_component_allocate()` 用于指定组件在父窗口内的位置和大小。此处因要将其放置在父窗口的整个区域内，故原点为 `0, 0`。`BOXRIG_UI_WINDOW_EMBEDDED` 表示使组件的大小遵循父窗口的分配。

在此示例中，为简化初始尺寸的计算，不显示滚动条。若省略对 `scrollbar_presentation` 的指定，则默认会添加专用于该组件的滚动条。

`apply_grid_resize()` 是将组件确定的行数和列数反映到终端中的处理。在开始渲染之前，需要完成此处理。将在尺寸更改章节中详细说明。

请将以下代码保存为 `hello_ui_term.c`。

<!-- ui-guide-source: hello_ui_term.c -->
```c
/* The guide uses the public boundary and no private boxrig headers. */
#include "boxrig/terminal.h"
#include "boxrig/x11.h"

#include <X11/Xlib.h>

#include <limits.h>
#include <locale.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

/* Display the number of rows and columns determined by the component in the terminal */
static int apply_grid_resize(
    boxrig_x11_terminal_component *component,
    boxrig_terminal *terminal)
{
    boxrig_ui_layout_action action;

    while (boxrig_x11_terminal_component_take_layout_action(component, &action)) {
        if (action.kind != BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
            return -1;
        }
        const bool succeeded = boxrig_terminal_resize(
            terminal, action.value.grid_resize.rows,
            action.value.grid_resize.columns) == BOXRIG_STATUS_OK;

        if (boxrig_x11_terminal_component_complete_grid_resize(
                component, action.revision, succeeded) != BOXRIG_UI_OK ||
            !succeeded) {
            return -1;
        }
    }
    return 0;
}

int main(void)
{
    static const uint8_t message[] = "Hello boxrig UI!";

    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config component_config =
        boxrig_x11_terminal_component_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    Display *display = NULL;
    Window window = None;
    Atom delete_window = None;
    Atom protocols = None;
    boxrig_font_effective_metrics metrics;
    unsigned int width;
    unsigned int height;
    size_t consumed = 0;
    bool running = true;
    int result = 1;

    /* Select the application locale before creating the XIM input adapter. */
    if (setlocale(LC_ALL, "") == NULL || XSetLocaleModifiers("") == NULL) {
        goto cleanup;
    }
    display = XOpenDisplay(NULL);
    if (display == NULL) {
        fprintf(stderr, "hello-ui-term: could not open X display\n");
        goto cleanup;
    }
    window = XCreateSimpleWindow(
        display, DefaultRootWindow(display), 0, 0, 1, 1, 0, 0, 0);
    if (window == None) {
        goto cleanup;
    }
    XSelectInput(display, window, FocusChangeMask);
    delete_window = XInternAtom(display, "WM_DELETE_WINDOW", False);
    protocols = XInternAtom(display, "WM_PROTOCOLS", False);
    if (delete_window == None || protocols == None ||
        XSetWMProtocols(display, window, &delete_window, 1) == 0) {
        goto cleanup;
    }
    XStoreName(display, window, "boxrig UI guide: step 1");

    /* The component owns its child, renderer, fonts, and input adapter. */
    config.rows = 25;
    config.columns = 80;
    component_config.scrollbar_presentation = BOXRIG_UI_COMPONENT_SCROLLBAR_NONE;
    /* This first example has no animation adapter yet. */
    component_config.view.blink.text_enabled = false;
    component_config.view.blink.cursor_enabled = false;
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &component_config, &component) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_get_effective_metrics(
            component, &metrics) != BOXRIG_FONT_CATALOG_OK ||
        metrics.cell_width == 0 || metrics.cell_height == 0 ||
        metrics.cell_width > UINT_MAX / config.columns ||
        metrics.cell_height > UINT_MAX / config.rows) {
        goto cleanup;
    }
    width = (unsigned int)config.columns * metrics.cell_width;
    height = (unsigned int)config.rows * metrics.cell_height;
    XResizeWindow(display, window, width, height);

    {
        const boxrig_ui_component_allocation allocation = {
            0, 0, width, height, BOXRIG_UI_WINDOW_EMBEDDED
        };
        boxrig_ui_layout_result layout;

        if (boxrig_x11_terminal_component_allocate(
                component, &allocation, &layout) != BOXRIG_UI_OK ||
            apply_grid_resize(component, terminal) == -1 ||
            boxrig_x11_terminal_component_set_visible(component, true) != BOXRIG_UI_OK ||
            boxrig_terminal_feed(
                terminal, message, sizeof(message) - 1, &consumed) != BOXRIG_STATUS_OK ||
            consumed != sizeof(message) - 1) {
            goto cleanup;
        }
    }
    XMapWindow(display, window);

    while (running) {
        boxrig_ui_component_frame_result frame;
        XEvent event;
        boxrig_ui_component_event_result handled;

        if (boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
            boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
            goto cleanup;
        }
        if (frame.additional_dispatch && XPending(display) == 0) {
            continue;
        }
        XNextEvent(display, &event);
        handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
        if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE ||
            handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED) {
            goto cleanup;
        }
        if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
            if (event.type == FocusIn && event.xfocus.window == window) {
                if (boxrig_x11_terminal_component_request_focus(component) != BOXRIG_UI_OK) {
                    goto cleanup;
                }
            } else if (event.type == ClientMessage &&
                       event.xclient.window == window &&
                       event.xclient.message_type == protocols &&
                       event.xclient.format == 32 &&
                       (Atom)event.xclient.data.l[0] == delete_window) {
                running = false;
            }
        }
    }
    result = 0;

cleanup:
    if (result != 0) {
        fprintf(stderr, "hello-ui-term: terminal operation failed\n");
    }
    /* Destroy borrowers before their model, terminal, parent, and Display. */
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    if (display != NULL) {
        if (window != None) {
            XDestroyWindow(display, window);
        }
        XCloseDisplay(display);
    }
    return result;
}
```

### 构建并运行

本示例使用 boxrig UI 的 X11 用库、平台通用的 boxrig UI 库以及 boxrig core 库。需要用于 X11 的开发包以及 Pango、Cairo、Fontconfig、D-Bus、`pkg-config`。关于整个仓库的构建环境，请参阅 [README](../../../README_zh-CN.md)。

将以下 `Makefile` 保存在与代码相同的目录中。如果希望保留已存在的用于完整版本的 Makefile，请将这两个文件保存到另一个目录中，并在 `BOXRIG_ROOT` 中指定 boxrig 仓库的绝对路径。

<!-- ui-guide-source: Makefile -->
```make
CC ?= cc
BOXRIG_ROOT ?= ../../..
ROOT := $(abspath $(BOXRIG_ROOT))
PACKAGES := x11 xcomposite xrender xfixes 'pango >= 1.50' pangocairo pangoft2 fontconfig dbus-1

CPPFLAGS += -I$(ROOT)/include $(shell pkg-config --cflags $(PACKAGES))
CFLAGS ?= -O2 -g
CFLAGS += -std=c99 -Wall -Wextra -Wpedantic -Werror
LDLIBS += $(shell pkg-config --libs $(PACKAGES))
LIBBOXRIG := $(ROOT)/build/libboxrig-x11.a \
             $(ROOT)/build/libboxrig-ui.a \
             $(ROOT)/build/libboxrig.a

.PHONY: all clean libraries

all: hello_ui_term

libraries:
	$(MAKE) -C $(ROOT) build/libboxrig-x11.a build/libboxrig-ui.a build/libboxrig.a

$(LIBBOXRIG): libraries

hello_ui_term: hello_ui_term.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< $(LIBBOXRIG) $(LDLIBS) -o $@

editable_document: editable_document.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< $(ROOT)/build/libboxrig-ui.a $(ROOT)/build/libboxrig.a -o $@

clean:
	$(RM) hello_ui_term editable_document
```

以下将进行构建和启动

```sh
make
./hello_ui_term
```

如果保存到其他目录，则例如按如下方式构建

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

窗口中显示 `Hello boxrig UI!`，若通过关闭操作退出，则表示成功。父窗口的关闭操作由应用程序处理，而文字渲染所需的Expose事件则由boxrig UI处理。

### 资源销毁顺序

在第一个代码中，按组件、UI 模型、终端、父窗口、X11 连接的顺序进行销毁。这是因为组件引用 UI 模型、父窗口和 X11 连接，而 UI 模型引用终端。

销毁组件时，其子窗口和渲染器也会被销毁。无需从应用程序端再叠加销毁子窗口。由于父窗口和 X11 连接由应用程序持有，因此最后由应用程序自行销毁。

## 高效渲染单元格

第一条代码在渲染时会调用 `boxrig_ui_model_synchronize()` 和 `boxrig_x11_terminal_component_frame()`。仅凭这一点，boxrig UI就会以发生变更的单元格为中心更新显示。无需实现面向 core 的指南中所做的脏区域获取以及按单元格进行的渲染。

此外，文字颜色、背景色、光标、多字节字符等也由 boxrig UI 进行渲染。请尝试将第一个代码中的 `message` 改为如下示例

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

构建并启动后，会分行显示红色加粗文字。`\033` 表示 ESC，后续的转义序列由 boxrig core 解释。由于 boxrig UI 会渲染解释结果，因此应用程序端无需添加用于装饰的代码。

> 在使用 boxrig UI 的期间，请勿在应用程序端消耗 boxrig core 的 dirty 区域。`boxrig_ui_model_synchronize()` 会获取 dirty 区域，并将其传递给组件。

`boxrig_x11_terminal_component_frame()` 不会进行等待，而是推进一次渲染处理。如果返回的 `frame.additional_dispatch` 为 true，则说明还有待在后续处理中推进的工作，因此会在不等待事件的情况下再次执行该帧。

`frame.frame_pending` 也表示未完成的工作，但也包括正在等待尺寸变更完成或 X11 事件的情况。如果仅看这一项并重复循环，就会在应当等待的场景下继续执行处理。在最初的代码中，使用 `additional_dispatch` 来判断是否重新执行。

## 交互数据输入

在面向 core 的指南中，我们将 X11 键输入转换为 boxrig core 的键事件，并通过 `boxrig_terminal_send_key()` 等函数发送。在 boxrig UI 中，只需将 X11 事件传递给组件，便会进行该转换。

第一个代码已经包含了以下处理

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

组件处理按键输入、鼠标操作、焦点移动、IME，以及与选择和渲染相关的事件。可通过返回值判断组件是否已处理该事件

| 返回值 | 含义 |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | 组件已处理 |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | 与组件无关的事件，例如父窗口等。由应用程序端处理 |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | 缺少用于保存输出数据的空闲区域。将保留同一事件，待有空闲空间后再重试 |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | 处理失败 |

请将事件全部传递给所有组件，而无需在应用程序端对目标窗口进行筛选。这是因为 IME 通信也会使用针对输入子窗口以外的对象的事件。父窗口的关闭操作等会作为 `UNRELATED` 返回，因此可以在之后进行处理。

第一条代码在焦点转移到父组件时，通过 `boxrig_x11_terminal_component_request_focus()` 将焦点传递给该组件。这样一来，子窗口便能够接收按键输入。在生成组件之前进行区域设置，也是为了 IME 做的准备。

但是，在此阶段没有子进程。按键输入会成为输出数据，但由于并未将该数据作为显示内容输入，因此即使输入字符也不会显示在窗口中。下一章将确认所生成的输出数据。

在最初的代码中，也将 `BLOCKED` 设为终止条件。在连接子进程的章节中，将修改为不终止，而是重试同一事件。

## 输出数据的发送

boxrig UI 会将按键输入投递给 boxrig core，但不会决定所生成的输出数据的发送目的地。输出数据需要由应用程序端获取，并发送至子进程等。针对来自终端的查询的响应也包含在同一输出数据中。

由于还没有子进程，因此在此处将其输出到应用程序的标准输出以进行确认。请在 `main()` 之前添加以下函数

```c
static int send_output(boxrig_terminal *terminal)
{
    const uint8_t *bytes;
    size_t length;

    while ((length = boxrig_terminal_output_peek(terminal, &bytes)) != 0) {
        const size_t written = fwrite(bytes, 1, length, stdout);

        if (written != 0 &&
            boxrig_terminal_output_consume(terminal, written) != BOXRIG_STATUS_OK) {
            return -1;
        }
        if (written != length) {
            return -1;
        }
    }
    return fflush(stdout) == 0 ? 0 : -1;
}
```

在事件循环的 `boxrig_ui_model_synchronize()` 之前，添加以下内容

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

请进行构建并启动，在 boxrig UI 的窗口中输入英数字。如果这些英数字被输出到启动源终端中，即表示成功。要在 boxrig UI 的窗口中显示输入字符，需要将子进程侧返回的字符作为接收数据放入其中。

`boxrig_terminal_output_peek()` 所获得的字节序列由终端管理。请使用 `boxrig_terminal_output_consume()` 消耗与已成功发送的字节数相等的字节。此确认用代码可能会等待向标准输出写入。在后续章节中，将替换为不等待的PTY通信。

## 主机项的处理

文字和光标的渲染由 boxrig UI 处理，但窗口标题的更改以及铃声等主机项，则需要由应用程序端进行处理。此处与面向 core 的指南相同，仅处理铃声，忽略其他主机项。

在 boxrig UI 中，可以为 UI 模型生成一个用于获取主机项的窗口。首先，在 `main()` 的变量声明中添加以下内容

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

在成功生成终端和组件之后，在初始配置之前，请添加以下内容

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

接下来，将以下函数添加到 `main()` 之前

```c
static int process_host_items(
    Display *display,
    boxrig_ui_host_item_consumer *consumer)
{
    boxrig_host_item item;

    while (boxrig_ui_host_item_consumer_peek(consumer, &item)) {
        const uint64_t request_id = item.request_id;

        /* Handle bells and ignore unsupported host operations. */
        if (item.type == BOXRIG_HOST_ITEM_BELL) {
            (void)XBell(display, 0);
        }
        if (boxrig_ui_host_item_consumer_consume(consumer) != BOXRIG_UI_OK ||
            (request_id != 0 &&
             boxrig_ui_host_item_consumer_complete(
                 consumer, request_id, BOXRIG_HOST_REQUEST_UNAVAILABLE,
                 NULL, 0) != BOXRIG_UI_OK)) {
            return -1;
        }
    }
    return 0;
}
```

在事件循环的 `send_output()` 之前，请添加以下内容

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

在终止处理中，也在销毁 UI 模型之前，添加以下内容

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

要确认，请在固定字符串末尾添加 `\a`

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

构建并启动后，除了显示之外，还会要求响铃。是否发出铃声取决于 X11 环境的设置。关于设置和运行方式，请参阅 [Xlib 铃声功能的说明](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html)。

也会消耗未支持的宿主项，并对需要响应的请求通知“不可用”以示完成。这是因为若将不处理的项留在队列中，最终将无法继续投入接收到的数据。

## 终端大小与光标的控制

终端的行数和字符数由 boxrig core 保存。光标的位置和形状也由 boxrig core 解析，由 boxrig UI 渲染，因此应用程序无需自行获取光标坐标并进行绘制。

例如，将固定字符串更改为以下内容后，光标会显示在字符串的下一个位置

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

在第一个示例中，已禁用闪烁。此处连接标准的 poll adapter，并启用光标的闪烁和图像动画。共享运行时负责管理时钟和期限，仅在需要更改显示时才请求帧。应用程序端所需的内容仅为常规事件处理和帧处理。

首先，在文件开头、所有 `#include` 之前添加以下内容。

```c
#define _POSIX_C_SOURCE 200809L
```

此外，请添加以下头文件。

```c
#include <errno.h>
#include <poll.h>
```

首先，将 adapter 添加到 `main()` 的变量声明中。

```c
boxrig_ui_animation_poll *animations = NULL;
```

在创建 component 之前，将第一个示例中禁用了闪烁的这两行替换为以下处理。

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

在 `cleanup` 中，请在 component 被销毁后立即释放 adapter。

```c
boxrig_ui_animation_poll_destroy(animations);
```

将整个事件循环替换为以下内容。其中也包含了在前一章中添加的、对主机项和输出数据的处理。

```c
while (running) {
    boxrig_ui_component_frame_result frame;
    XEvent event;
    boxrig_ui_component_event_result handled;
    struct pollfd descriptor = { ConnectionNumber(display), POLLIN, 0 };
    int timeout;

    if (boxrig_ui_animation_poll_dispatch(animations) != BOXRIG_UI_OK ||
        process_host_items(display, consumer) == -1 ||
        send_output(terminal) == -1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    timeout = frame.additional_dispatch || XPending(display) > 0 ? 0 : -1;
    if (boxrig_ui_animation_poll_prepare_wait(animations, timeout, &timeout) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    XFlush(display);
    if (poll(&descriptor, 1, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        goto cleanup;
    }
    if ((descriptor.revents & (POLLERR | POLLHUP | POLLNVAL)) != 0) {
        goto cleanup;
    }
    if (XPending(display) == 0) {
        continue;
    }
    XNextEvent(display, &event);
    handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
    if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE ||
        handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED) {
        goto cleanup;
    }
    if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
        if (event.type == FocusIn && event.xfocus.window == window) {
            if (boxrig_x11_terminal_component_request_focus(component) != BOXRIG_UI_OK) {
                goto cleanup;
            }
        } else if (event.type == ClientMessage &&
                   event.xclient.window == window &&
                   event.xclient.message_type == protocols &&
                   event.xclient.format == 32 &&
                   (Atom)event.xclient.data.l[0] == delete_window) {
            running = false;
        }
    }
}
```

`boxrig_ui_animation_poll_dispatch()` 的作用是处理已到期的显示更新，并请求所需的帧。渲染通过常规的 `frame()` 执行。新接收到的图像动画以及同步渲染的开始时间，也由运行时在模型同步时确定。

`boxrig_ui_animation_poll_prepare_wait()` 会将运行时的期限反映到常规等待中。如果没有目标对象，则为无限期等待。用户无需计算周期或下一次闪烁时间。因为即使手动更新同一终端的时钟也会变为 `BUSY`，所以本示例中不调用时间更新 API。

如 [Xlib 事件队列说明](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management) 所述，事件也会保留在 Xlib 内部。如果仅等待连接的文件描述符，就会错过已接收到的事件，因此在等待前也会确认 `XPending()`。此外，按照 [poll 说明](https://man7.org/linux/man-pages/man2/poll.2.html)，在超时时也会在下一个循环中 dispatch adapter。

构建并启动后，将焦点置于窗口上，即使不进行其他操作，光标的闪烁也会继续进行。

## 随窗口大小调整而变化

接下来，会根据父窗口的大小调整组件和终端的大小。boxrig UI 会根据像素数和实际字体计算行数和列数。应用程序端无需使用单单元格的大小进行除法运算。

尺寸更改按以下顺序处理

1. 从父窗口的 `ConfigureNotify` 获取实际分配的宽度和高度。
2. 将宽度和高度传递给 `boxrig_x11_terminal_component_allocate()`。
3. 在 `boxrig_x11_terminal_component_take_layout_action()` 中，获取行数和字符数的变更。
4. 更改终端的行数与字符数，并将同一修订版的更改已完成一事通知组件。
5. 同步 UI 模型，并执行帧。

仅通过分配通知，不会更改终端的行数和字符数。若与子进程相连，则还需要同时更改通信对象的大小，因此应用端负责应用该更改。

### 将父级大小传递给组件

在第一个代码中，初始布局是在 `main()` 内指定的。为了将相同处理也用于大小更改，请在 `main()` 之前添加以下函数

```c
static int allocate_component(
    boxrig_x11_terminal_component *component,
    unsigned int width,
    unsigned int height)
{
    const boxrig_ui_component_allocation allocation = {
        0, 0, width, height, BOXRIG_UI_WINDOW_EMBEDDED
    };
    boxrig_ui_layout_result layout;

    return boxrig_x11_terminal_component_allocate(
        component, &allocation, &layout) == BOXRIG_UI_OK ? 0 : -1;
}
```

宽度中还包括组件的滚动条。即使启用滚动条，也请不要在应用程序端减去该宽度，而请直接传递父容器的宽度。

在用于选择父窗口事件的处理中，添加 `StructureNotifyMask`

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### 应用行数、位数更改

将第一个代码中的 `apply_grid_resize()` 替换为以下的 `process_layout()`

```c
static int process_layout(
    boxrig_x11_terminal_component *component,
    boxrig_terminal *terminal,
    unsigned int width,
    unsigned int height)
{
    boxrig_ui_layout_action action;

    while (boxrig_x11_terminal_component_take_layout_action(component, &action)) {
        if (action.kind == BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
            const bool succeeded = boxrig_terminal_resize(
                terminal, action.value.grid_resize.rows,
                action.value.grid_resize.columns) == BOXRIG_STATUS_OK;

            if (boxrig_x11_terminal_component_complete_grid_resize(
                    component, action.revision, succeeded) != BOXRIG_UI_OK ||
                !succeeded) {
                return -1;
            }
        } else {
            bool applied;
            boxrig_ui_layout_result layout;

            /* This host keeps its parent allocation for content-size requests. */
            if (boxrig_x11_terminal_component_complete_size_command(
                    component, action.revision, BOXRIG_UI_SIZE_REJECTED,
                    (boxrig_ui_fixed)width * BOXRIG_UI_FIXED_ONE,
                    (boxrig_ui_fixed)height * BOXRIG_UI_FIXED_ONE,
                    &applied, &layout) != BOXRIG_UI_OK) {
                return -1;
            }
        }
    }
    return 0;
}
```

`GRID_RESIZE` 包含新的行数、列数，以及用于标识该变更的修订号。`take_layout_action()` 一次仅获取一个变更，因此请使用所获取的 `action.revision` 来完成应用结果。

`CONTENT_SIZE` 是一种要求，例如在更改字体时，也希望更改父容器的大小。在此简易应用程序中，我们采用维持父容器分配的策略，并以当前宽度和高度完成拒绝。由于完成函数的坐标为 26.6 固定小数点，因此会将像素数乘以 `BOXRIG_UI_FIXED_ONE` 后再传入。本指南不添加通过操作进行的字体更改。

### 修改初始配置与事件循环

将 `main()` 中的初始配置块替换为以下内容

```c
if (allocate_component(component, width, height) == -1 ||
    process_layout(component, terminal, width, height) == -1 ||
    boxrig_x11_terminal_component_set_visible(component, true) != BOXRIG_UI_OK ||
    boxrig_terminal_feed(
        terminal, message, sizeof(message) - 1, &consumed) != BOXRIG_STATUS_OK ||
    consumed != sizeof(message) - 1) {
    goto cleanup;
}
```

接下来，在处理事件循环中 `UNRELATED` 的部分，会在 `FocusIn` 条件之前添加尺寸变更

```c
if (event.type == ConfigureNotify &&
    event.xconfigure.window == window &&
    event.xconfigure.width > 0 && event.xconfigure.height > 0) {
    width = (unsigned int)event.xconfigure.width;
    height = (unsigned int)event.xconfigure.height;
    if (allocate_component(component, width, height) == -1) {
        goto cleanup;
    }
} else if (event.type == FocusIn && event.xfocus.window == window) {
    /* Keep the existing focus handling here. */
}
```

处理完事件后，在循环末尾添加以下内容

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

由于在帧执行过程中有时也会确定新的尺寸请求，因此请在 `boxrig_x11_terminal_component_frame()` 成功后立即再添加相同的调用。

构建并启动后，如果增大窗口，终端的显示区域也会随之增大。下一章将连接子进程，并使其行数和字符数也跟随相同的更改。

## 与子进程连接

到目前为止的代码是将固定字符串作为接收数据输入，并将由按键输入生成的输出数据写入标准输出。现在将其替换为使用 PTY 与子进程进行的通信。PTY 是一个可从子进程中作为终端来使用的输入输出目标。

boxrig UI 组件不会生成子进程或PTY。应用程序端需将 boxrig 的 POSIX 用库与会话库连接起来。会话会将接收到的数据投入 boxrig core，并将输出数据发送至PTY。对仅处理到中途的数据的保存，也由会话负责。

### 生成 PTY 与会话

请添加以下头文件

```c
#include "boxrig/posix.h"
#include <signal.h>
```

在 `main()` 的变量声明中，添加以下内容

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

在初始配置之前，添加以下处理

```c
{
    char *child_arguments[] = { "/bin/sh", "-i", NULL };

    if (boxrig_posix_pty_spawn(
            child_arguments, "xterm", config.rows, config.columns, &pty) == -1 ||
        boxrig_posix_pty_session_create(
            terminal, pty, &session_config, &session) != BOXRIG_SESSION_OK) {
        goto cleanup;
    }
}
```

`boxrig_posix_pty_spawn()` 会启动一个已连接到 PTY 的子进程。第二个参数 `"xterm"` 是要设置到子进程 `TERM` 环境变量中的终端类型。`TERM` 并非表示行数和字符数的变量，而是指定子进程所使用的转义序列等前提条件。

在此，删除固定字符串的 `message` 和 `consumed` 变量声明，以及初始配置中的 `boxrig_terminal_feed()` 和消耗量确认。此外，也删除 `send_output()` 及其调用。由于接收和发送交由会话处理，因此不得自行消费相同的输出数据。

### 向子进程通知终端大小

在前一章的 `process_layout()` 中，仅更改了 boxrig core 的行数和列数。为了也将相同尺寸告知子进程，将第二个参数从 `boxrig_terminal *terminal` 更改为 `boxrig_session *session`，并将 `GRID_RESIZE` 的应用替换为如下内容

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

请保持用于通知完成的处理逻辑不变。对于所有调用 `process_layout()` 的位置，也请将第二个参数从 `terminal` 更改为 `session`。

`boxrig_session_resize()` 会同时更改 PTY 和终端。POSIX 用的 PTY 实现会使用 `TIOCSWINSZ`，在 Linux 上，尺寸变更会作为 `SIGWINCH` 通知到前台进程组。从 shell 启动的 vim 等程序也能借此获得新的尺寸。详情请参阅[TTY 尺寸变更说明](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html)。

### 在同一个循环中推进通信与事件处理

在事件循环中，需要同时等待 X11 连接和 PTY。等待结果将通过以下对应关系传递给会话

| 会话关注点 | 使用 poll 等待的条件 | 传递给会话的准备状态 |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | 重试所持有的接收数据 | 即使未处于准备状态也进行 dispatch |

循环顺序也如下所示进行更改

1. 更新当前时间，并通过 `boxrig_session_dispatch()` 继续接收和发送操作。
2. 处理主机项。
3. 将 X11 事件传递给组件，并处理父窗口的事件。
4. 将行数和位数更改应用到会话中。
5. 同步 UI 模型，并执行帧。紧接着也会确认尺寸请求。
6. 检查以下通信条件和动画期限，并等待 X11 连接与 PTY。

当 `boxrig_session_dispatch()` 无法推进接收数据的处理时，会通过消耗主机项或发送输出来腾出空间，并对暂存的数据进行重试。如果仅查看 `INTEREST_DISPATCH` 将等待时间设为 0，可能会在尚未腾出空间的情况下继续循环。在完整版本中，还会确认上一次 dispatch 是否卡住、是否已消耗主机项，以及发送是否已取得进展。

变为 `BLOCKED` 的 X11 事件也不得取出后直接丢弃。在完整版本中，会将其保存到 `blocked_event` 中，并在取出新事件之前，重新尝试相同的事件

```c
if (blocked) {
    event = blocked_event;
} else {
    XNextEvent(display, &event);
}
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE) {
    goto cleanup;
}
blocked = handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED;
if (blocked) {
    blocked_event = event;
} else if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
    /* Handle parent allocation, focus, and window close here. */
}
```

当已保存的事件堆积时，即使 Xlib 中存在后续事件，也不会仅以此为由立即重复循环。它会继续向 PTY 发送数据并推进帧，等待能够重试的条件。在此期间，也会将 X11 连接的可读通知排除在等待对象之外，以避免因尚无法取出的事件而重启。由于组件内部也可能保留输入，因此在 `frame.input_blocked` 为 true 且发送尚未推进时，也会抑制通过 `additional_dispatch` 进行的即时重执行，等待 PTY 变为可写入状态。
此外，通过在单次循环中逐个处理 X11 事件，即使在事件持续期间，也会将处理返回到通信与渲染。

首先，在 `main()` 的变量声明中，添加用于保存要重试的事件以及通信就绪状态的变量

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

接下来，请将整个事件循环替换为以下内容。其中也包括了大小调整、焦点移动以及退出操作的处理。

```c
while (running) {
    boxrig_session_dispatch_result dispatched;
    boxrig_ui_component_frame_result frame;
    boxrig_host_item item;
    bool had_host_items;
    uint32_t interests;
    bool retry_session;
    bool waiting_for_output;
    int timeout;
    struct pollfd descriptors[2] = {
        { ConnectionNumber(display), POLLIN, 0 },
        { boxrig_posix_pty_descriptor(pty), 0, 0 }
    };

    if (boxrig_ui_animation_poll_dispatch(animations) != BOXRIG_UI_OK ||
        boxrig_session_dispatch(session, ready, &dispatched) != BOXRIG_SESSION_OK) {
        goto cleanup;
    }
    ready = BOXRIG_SESSION_READY_NONE;
    had_host_items = boxrig_ui_host_item_consumer_peek(consumer, &item);
    if (process_host_items(display, consumer) == -1) {
        goto cleanup;
    }

    /* Handle at most one native event before servicing the PTY and frame. */
    if (blocked || XPending(display) > 0) {
        XEvent event;
        boxrig_ui_component_event_result handled;

        if (blocked) {
            event = blocked_event;
        } else {
            XNextEvent(display, &event);
        }
        handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
        if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE) {
            goto cleanup;
        }
        blocked = handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED;
        if (blocked) {
            blocked_event = event;
        } else if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
            if (event.type == ConfigureNotify &&
                event.xconfigure.window == window &&
                event.xconfigure.width > 0 && event.xconfigure.height > 0) {
                width = (unsigned int)event.xconfigure.width;
                height = (unsigned int)event.xconfigure.height;
                if (allocate_component(component, width, height) == -1) {
                    goto cleanup;
                }
            } else if (event.type == FocusIn && event.xfocus.window == window) {
                if (boxrig_x11_terminal_component_request_focus(component) !=
                    BOXRIG_UI_OK) {
                    goto cleanup;
                }
            } else if (event.type == ClientMessage &&
                       event.xclient.window == window &&
                       event.xclient.message_type == protocols &&
                       event.xclient.format == 32 &&
                       (Atom)event.xclient.data.l[0] == delete_window) {
                running = false;
            }
        }
    }
    if (!running) {
        break;
    }
    if (process_layout(component, session, width, height) == -1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK ||
        process_layout(component, session, width, height) == -1) {
        goto cleanup;
    }
    if (dispatched.peer_closed) {
        break;
    }

    interests = boxrig_session_interests(session);
    /* Later native events cannot advance a retained blocked event. */
    descriptors[0].events = blocked ? 0 : POLLIN;
    if ((interests & BOXRIG_SESSION_INTEREST_READ) != 0) {
        descriptors[1].events |= POLLIN;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) != 0) {
        descriptors[1].events |= POLLOUT;
    }
    retry_session = (interests & BOXRIG_SESSION_INTEREST_DISPATCH) != 0 &&
        (!dispatched.core_blocked || had_host_items ||
         dispatched.transport_bytes_written != 0);
    waiting_for_output = frame.input_blocked &&
        (interests & BOXRIG_SESSION_INTEREST_WRITE) != 0 &&
        dispatched.transport_bytes_written == 0;
    timeout = (frame.additional_dispatch && !waiting_for_output) || retry_session ||
        (blocked && dispatched.transport_bytes_written != 0) ||
        (!blocked && XPending(display) > 0) ? 0 : -1;
    if (boxrig_ui_animation_poll_prepare_wait(animations, timeout, &timeout) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    XFlush(display);
    /* poll with timeout zero still collects PTY readiness during UI work. */
    if (poll(descriptors, 2, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        perror("simple-ui-term: poll");
        goto cleanup;
    }
    if ((descriptors[0].revents & (POLLERR | POLLHUP | POLLNVAL)) != 0 ||
        (descriptors[1].revents & POLLNVAL) != 0) {
        goto cleanup;
    }
    /* Drain unread bytes on hangup before accepting transport EOF. */
    if ((descriptors[1].revents & (POLLIN | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_READ;
    }
    if ((descriptors[1].revents & (POLLOUT | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_WRITE;
    }
}

```

即使在收到 PTY 断开通知时，也会先读取剩余的接收数据，然后再让会话判定为结束。当 `dispatched.peer_closed` 变为 true 时，应用程序也会退出。

### 添加终止处理

在终止处理中，先停止组件的事件接收后再销毁组件。销毁会话之后，终止子进程并进行回收。请将组件销毁处理与 UI 模型销毁处理之间的内容修改为以下内容

```c
if (component != NULL) {
    (void)boxrig_x11_terminal_component_quiesce(component);
}
boxrig_x11_terminal_component_destroy(component);
boxrig_ui_animation_poll_destroy(animations);
boxrig_session_destroy(session);
boxrig_ui_host_item_consumer_destroy(consumer);
if (pty != NULL) {
    int child_status;

    /* This minimal host forcibly stops its direct child on window close. */
    (void)kill(boxrig_posix_pty_child(pty), SIGKILL);
    if (boxrig_posix_pty_wait(pty, &child_status) == -1) {
        result = 1;
    }
    boxrig_posix_pty_destroy(pty);
}
```

会话会引用终端和PTY，因此会先于二者被销毁。仅销毁PTY并不会回收子进程，因此也会调用 `boxrig_posix_pty_wait()`。在此简易应用程序中，采取的策略是在终止时强制终止直接子进程。

### 构建并确认运行情况

将 Makefile 中的库列表更改为以下内容

```make
LIBBOXRIG := $(ROOT)/build/libboxrig-x11.a \
             $(ROOT)/build/libboxrig-posix.a \
             $(ROOT)/build/libboxrig-session.a \
             $(ROOT)/build/libboxrig-ui.a \
             $(ROOT)/build/libboxrig.a
LDLIBS += -lutil

libraries:
	$(MAKE) -C $(ROOT) build/libboxrig-x11.a build/libboxrig-posix.a build/libboxrig-session.a build/libboxrig-ui.a build/libboxrig.a
```

这是用于替换现有 `LIBBOXRIG` 和 `libraries` 的指定。在现有 `LDLIBS` 之外追加 `-lutil`，即使源文件和可执行文件的名称保持不变，也可以进行构建。

构建并启动后，将显示 shell 提示符，而不是固定字符串。输入 `echo hello` 等内容，如果结果显示在 boxrig UI 的窗口中，则说明成功。

接下来执行 `stty size`，会显示行数和列数。初始状态为 `25 80`。请更改窗口大小后再次执行，确认数值发生了变化。即使启动了 vim 等程序，也会使用相同的大小变更通知。

## 选择 GTK 和 Wayland 的 IME 与候选项显示方式

在 GTK 3/4 小部件生成设置中，`ime_policy` 从默认值 `BOXRIG_GTK_IME_AUTO`、常规 GTK 的 `BOXRIG_GTK_IME_GTK`、直接 IBus 的 `BOXRIG_GTK_IME_IBUS` 中进行选择。AUTO 会匹配实际的 GDK 后端、GTK 版本、Wayland 输入功能以及显式指定的 module。在 GTK 4.23.4 及更高版本的 GTK 4 中，会优先使用支持词性属性的标准 Wayland 输入。在旧环境或 X11 中，则直接连接到已设置的 IBus。

候选项的显示方式通过生成配置中的 `candidate_policy` 指定。默认的 `BOXRIG_UI_CANDIDATE_AUTO` 会在 IBus 直接模式下使用终端内的候选项显示，在标准路径下使用操作系统的候选项显示。`BOXRIG_UI_CANDIDATE_SYSTEM` 要求使用操作系统显示，`BOXRIG_UI_CANDIDATE_CLIENT` 要求使用终端内的显示。CLIENT 会选取可用于自动选择的 IBus，但不会覆盖明确指定的 GTK 路径或 module。指定 SYSTEM 时的 GTK 4/X11 AUTO 通常会使用 GTK 输入。

通过 `boxrig_gtk3_terminal_widget_get_ime_state()` 或 `boxrig_gtk4_terminal_widget_get_ime_state()`，可以确认输入路径、选择原因、候选项的显示所有者以及不可用的原因。公开接口位于 [GTK 共通输入头文件](../../../include/boxrig/gtk/input.h) 中。若连接 IBus 失败，则会恢复为普通输入，且不会报告候选项显示可用。

在原生 Wayland 中，需指定 `boxrig_wayland_context_config` 的 `input_method` 和 `candidate_policy`。库的默认输入为 `BOXRIG_WAYLAND_IME_WAYLAND`。如果需要与附带的示例相同的自动选择，请指定 `BOXRIG_WAYLAND_IME_AUTO`。候选项的设置值与 GTK 相同。实际路径可通过 context 的诊断来确认，候选项的状态可通过 `boxrig_wayland_terminal_component_get_diagnostic()` 来确认。

终端内的候选项同时使用 Cairo 和 OpenGL，并根据 caret 以及终端的显示区域进行排列。会显示包含所选候选项的范围。若存在无法完整显示的行，则会指示方向。操作采用 IME 键盘输入，对候选项的点击或滚轮操作不会传递给背后的终端。失去 focus 时，会清除候选项。候选项显示的清除，以及预编辑文本的确认或取消策略，属于不同的设置。

候选项和预编辑文本不会包含在终端的 screen 或 PTY 的正文之中。在普通终端中，只会将已确定字符传递给 PTY。如果应用程序自身拥有编辑文档，则通过下一节的 API 连接文档所有者。

## 将应用程序的编辑文档传递给 IME

在普通终端中，shell 等子进程会编辑输入。从 IME 确定的字符会被发送到 PTY，而不会从已显示的屏幕推断编辑后的文档。如果应用程序自身管理正文和光标，则可以使用 view 的编辑文档 API。

将以下示例保存为 `editable_document.c`。这是一个在不打开界面的情况下，尝试公开正文、进行同步替换以及由所有者拒绝的示例。即使将其嵌入到接收 IME 输入的小部件中，也使用相同的文档所有者。

<!-- ui-guide-source: editable_document.c -->
```c
/* The application owns the body; boxrig owns a copied context. */
#include "boxrig/ui.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct document_state {
    char text[64];
    uint64_t revision;
    uint64_t cursor;
    bool accept;
} document_state;

static boxrig_ui_status apply_document_edit(
    const boxrig_ui_editable_replacement_request *request,
    const boxrig_ui_editable_document_snapshot *proposed, void *context)
{
    document_state *owner = context;
    if (request->document_identity != 1 ||
        request->base_document_revision != owner->revision)
        return BOXRIG_UI_STALE;
    if (!owner->accept) return BOXRIG_UI_UNAVAILABLE;

    size_t length = strlen(owner->text);
    if (request->range.offset > length ||
        request->range.length > length - (size_t)request->range.offset)
        return BOXRIG_UI_STALE;
    size_t retained = length - request->range.length;
    if (request->replacement_length >= sizeof(owner->text) - retained)
        return BOXRIG_UI_LIMIT_EXCEEDED;

    /* All checks precede mutation. No I/O, endpoint mutation or event loop
     * is permitted inside the synchronous owner callback. */
    size_t first = (size_t)request->range.offset;
    memmove(owner->text + first + request->replacement_length,
        owner->text + first + request->range.length,
        length - first - request->range.length + 1);
    if (request->replacement_length != 0)
        memcpy(owner->text + first, request->replacement,
            request->replacement_length);
    owner->revision = proposed->document_revision;
    owner->cursor = proposed->cursor;
    return BOXRIG_UI_OK;
}

int main(int argc, char **argv)
{
    if (argc > 2 || (argc == 2 && strcmp(argv[1], "--reject") != 0))
        return EXIT_FAILURE;
    document_state owner = {"前かな後", 1, 9, argc == 1};
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_ui_view *view = NULL;
    boxrig_terminal_config terminal_config = boxrig_terminal_config_default();
    boxrig_ui_view_config view_config = boxrig_ui_view_config_default();
    int result = EXIT_FAILURE;
    if (boxrig_terminal_create(&terminal_config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_ui_view_create(model, &view_config, &view) != BOXRIG_UI_OK)
        goto cleanup;

    boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(view);
    boxrig_ui_editable_context_input input = {
        .document_identity = 1,
        .document_revision = owner.revision,
        .context = owner.text,
        .context_length = strlen(owner.text),
        .context_offset = 0,
        .cursor = owner.cursor,
        .anchor = owner.cursor,
    };
    if (boxrig_ui_editable_document_set_apply_handler(
            document, apply_document_edit, &owner) != BOXRIG_UI_OK ||
        boxrig_ui_editable_document_publish_context(document, &input) != BOXRIG_UI_OK)
        goto cleanup;

    boxrig_ui_editable_document_snapshot snapshot;
    if (boxrig_ui_editable_document_get_context(document, 4000, &snapshot) != BOXRIG_UI_OK)
        goto cleanup;
    /* Replace the committed character before the cursor. Native frontends
     * normally translate an IME request into this public edit operation. */
    boxrig_ui_editable_edit edit = {
        .input_generation = snapshot.input_generation,
        .range = {6, 3},
        .replacement = "語",
        .replacement_length = 3,
        .cursor_after = 9,
        .anchor_after = 9,
    };
    boxrig_ui_status expected = owner.accept ? BOXRIG_UI_OK : BOXRIG_UI_UNAVAILABLE;
    if (boxrig_ui_editable_document_apply_edit(document, &edit) != expected)
        goto cleanup;
    if (owner.accept && boxrig_ui_editable_document_apply_edit(document, &edit) != BOXRIG_UI_STALE)
        goto cleanup;
    const uint8_t *output;
    size_t output_length = boxrig_terminal_output_peek(terminal, &output);
    printf("%s revision=%" PRIu64 " cursor=%" PRIu64 " pty=%zu\n",
        owner.text, owner.revision, owner.cursor, output_length);
    result = EXIT_SUCCESS;

cleanup:
    boxrig_ui_view_destroy(view);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    return result;
}
```

使用以下命令执行。本示例的目标已添加到现有的指南用 Makefile 中。

```sh
make editable_document
./editable_document
./editable_document --reject
```

成功时显示为`前か語後 revision=2 cursor=9 pty=0`，拒绝时显示为`前かな後 revision=1 cursor=9 pty=0`。在同一输入世代中两次应用该请求时，将返回`BOXRIG_UI_STALE`，不会两次修改正文。此处公开正文整体。对于大型文档，会公开包含光标和 anchor 的有限窗口，并在 `context_offset` 中指定窗口起始处的绝对字节位置。

### 与小部件的连接与所有权

当与实际输入连接时，将上述示例中生成的 view 替换为组件的 view。这是一个在 X11 组件中获取文档连接目标的示例。

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

在 GTK 3/4 以及原生 Wayland 中，也都使用各自小部件或组件的 `view()`。若单独使用 X11 和 Win32 的低级 input adapter，则需通过 `set_editable_document()` 明确指定连接目标。对于 Win32 组件，还需要执行 `boxrig_win32_terminal_component_set_editable_document_provider(component, true)` 这一设置。
文档的显示与应用程序的光标管理由文档所有者负责。已发布的字符串并不会自动绘制到终端屏幕上。

正文与回调的状态由应用程序拥有，view 会复制已公开的上下文。所获取文档的连接生命周期与 view 相同。快照中的字符串为借用，仅可在文档状态下一次更新之前进行引用。若要保存，则应使用长度进行复制。`get_context()` 返回的窗口未必在指定长度的位置处以 NUL 结尾。

同步回调会校验请求的文档 ID、正文 revision 以及绝对字节范围，仅执行一次替换。在返回 `BOXRIG_UI_OK` 之前会更新正文，并采用传入的下一个 revision 与光标位置。若返回失败，则不修改正文。可返回 `BOXRIG_UI_BUSY` 表示正在处理。在回调内部，不得进行 I/O 等待、事件循环递归进入、文档 API 更新或 view 销毁。
当按字符单位删除的操作指向组合字符的一部分时，boxrig 会先将其调整为包含保留字符的整个书写素的替换，然后再将其传递出去。

在应用程序端修改正文后，推进 revision 并重新发布。仅光标发生变化时，需要更新的值仅为 cursor 和 anchor。正文 revision 保持不变。boxrig 所管理的输入世代与正文 revision 是分开的，它会禁用文档切换以及光标变更之前的 IME 请求。要显式取消输入，请使用 `boxrig_ui_editable_document_invalidate_input()`。
移除文档的操作是 `clear()`。在释放所有者状态之前，使用 `set_apply_handler(document, NULL, NULL)` 取消注册。请确认各操作的返回值，并将处理等待期间的重试也从常规的 frame/dispatch 中推进。

### 上下文提供与编辑的区别

仅使用 `publish_context()` 时，它会提供上下文并注册同步所有者，从而可以接收 GTK、Wayland 以及相应 XIM 的编辑请求。空文档和空选择也是有效的。可通过 `capabilities()` 分别确认上下文、同步编辑以及非空选择的重新转换。该值属于文档侧的能力，并不保证连接目标 IME 具备相应支持。如果仅提供上下文的文档拒绝删除，GTK、Wayland 和 XIM 将不会将后续的确认字符转发至 PTY。

Win32 通过 `IMR_DOCUMENTFEED` 提供上下文，并在现有异步请求中处理显式选择的重新转换。通过 `take_replacement()` 获取请求，将应用到正文后的结果通过 `complete_replacement()` 一次性返回。仅注册同步所有者，并不会使 Win32 的常规 IME 确定切换到文档输入。常规确认字符仍会按以往方式发送到 PTY。

上下文的默认上限为 64 KiB，选择与替换为 4 KiB。发布时若超过上限则失败，并保留先前的文档。传递给 Wayland 和 XIM 的窗口最大为 4000 字节。若无法确保包含光标和锚点的整个范围，则不支持。GTK 和 Wayland 不会发送包含 NUL 的上下文，XIM 对于包含 NUL 或无法用区域设置表示的字符的请求范围会返回不支持。已验证的 IME 版本、选择位置的限制以及不支持时的行为，请参阅[对应表](../compatibility.md#ime的周边字符串与同步编辑)。

## 进一步改进

至此，使用 boxrig UI 的简易终端便完成了。字符、装饰、按键输入、鼠标操作等均交由组件处理，应用程序则将父窗口、事件循环、通信与大小调整连接起来。

如果要添加更多功能，以下为候选选项

| 改进项 | 实现方向 |
| :--- | :--- |
| 滚动条 | 将组件的设置恢复为默认的 `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD`。初始宽度还会包含滚动条的区域 |
| 窗口标题或剪贴板 | 使用 `boxrig_x11_host_adapter` 处理主机项。指定父窗口和所选数据的归属方，并设置允许的操作 |
| 字体更改 | 使用 `boxrig_x11_terminal_component_set_font_specification()`。若允许更改父窗口大小，则需将 `CONTENT_SIZE` 完整设置至实际分配完成 |
| 终止时的子进程处理 | 增加一项策略，改为分阶段执行终止请求与回收，而非强制终止 |
| 其他窗口系统 | 使用适用于 Win32、GTK、Wayland 的 boxrig UI。UI 模型与终端的连接方式是通用的，事件传递方式与布局方式有所不同 |

有关公开 API 的详细信息，请参阅 [boxrig UI 的公共头文件](../../../include/boxrig/ui/view.h) 和 [X11 组件头文件](../../../include/boxrig/x11/component.h)。连接了更多功能的实现示例，请参见 [终端应用程序示例](../../../examples/boxrig_term/)。

---

## 附录 已完成的简易终端

本指南的完整版本是与日文版共用的 [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c)。初始尺寸为 80 个字符 x 25 行，若未指定参数，则会启动 `/bin/sh -i`。在完整版本中，为了便于测试运行，也支持通过参数指定其他命令。

从仓库根目录，可通过以下方式构建并运行

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

如果要尝试其他命令，则例如按如下方式启动

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

与源代码位于同一目录下的 [Makefile](../../ja/step-by-step/Makefile) 会构建面向 core 的完整版本 `simple_core_term` 以及面向 boxrig UI 的完整版本 `simple_ui_term` 两者。

---

## 附录 对其他平台的支持

### Wayland

在原生 Wayland 中，应用程序负责管理连接的 `wl_display`、专用事件队列以及父 surface。当通过 `boxrig_wayland_context_create()` 创建的用于连接管理的 context 变为 READY 后，便通过 `boxrig_wayland_terminal_component_create()` 在父 surface 下创建子 surface。

调度专用队列后调用`boxrig_wayland_context_dispatch()`，同步模型并推进组件的`frame()`。将尺寸以surface的逻辑坐标传递给`allocate()`，对应显示倍率的渲染目标由组件准备。需要父commit的布局变更通过`take_host_action()`接收，在父commit之后通过`complete_parent_commit()`传达完成。在释放渲染目标或等待frame callback期间，返回事件等待状态。

终止时，停止待机注册和回调，按组件、context的顺序销毁后，再释放父 surface、队列和 display。终端与模型的处理与正文相同。生成示例及待机连接请参阅[native Wayland](../platforms/wayland.md)。

### OpenGL

将 X11 的生成函数替换为 `boxrig_x11_opengl_terminal_component_create_child()`，即可创建通过 OpenGL 显示的子窗口。父窗口、`allocate()`、事件转发、模型同步以及 `frame()` 与 X11 示例相同。组件负责管理渲染上下文和显示资源，在需要等待渲染完成期间会返回事件等待状态。结束时，需在父窗口和 display 之前销毁该组件。

Wayland 中有 `boxrig_wayland_opengl_terminal_component_create()`，Win32 中有 `boxrig_win32_opengl_terminal_component_create_child()`。请使用各自环境的父组件、布局、事件处理以及销毁顺序。关于向应用程序拥有的帧缓冲区（FBO）或纹理进行渲染的用途，请参阅下方的单独渲染器说明以及[渲染方式](../renderers.md#准备-opengl-的渲染目标)。

### 检查 GTK 3/4 的 OpenGL 连接

可以针对每个 GTK 版本，构建一个将终端显示到 GtkGLArea 的最小驱动程序。当前驱动程序会显示固定的终端内容，验证像素与诊断后结束。

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

第1个参数从`cairo`、`prefer`、`require`中选择。它们分别对应 Cairo 固定、OpenGL 优先、OpenGL 必须。第2个参数`none`为正常运行。`context`会注入上下文创建失败，`capability`会注入所需 GL 函数缺失。`prefer`会验证以 Cairo 进行显示，`require`会验证在不完成渲染的情况下返回诊断信息。
这些是验证用 driver 的参数。

在 GTK 3/4 的公开控件中，会在生成前设置 `render_policy`。默认值为 Cairo 固定。以下示例优先使用 GL，若不可用则回退到 Cairo。

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

由于 GL 的准备工作会在通过 GTK 进行 realize 以及进行渲染时推进，因此生成后立即的 `active_backend` 为 `NONE`。请照常调用 `frame()`，并将控制权交还给 GTK 的事件循环。显示后的路径与失败原因可通过 `boxrig_gtk3_terminal_widget_get_render_state()` 获取。若属于强制要求而无法使用 GL，且又没有可继续使用的先前渲染路径，则 `frame()` 会失败。
即使在优先策略下返回到 Cairo，GL 调试信息也会保留。在 GTK 4 中，请将同一示例中的 `gtk3` 替换为 `gtk4`，将 `Gtk3` 替换为 `Gtk4`。

在两个版本的示例中，启动时可以如下进行选择。

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` 表示 OpenGL 优先，`opengl` 表示必须使用 OpenGL。会将实际显示路径和诊断信息记录到标准输出。若带 `BOXRIG_RENDERER_DEMO=1` 启动示例，也可在执行过程中进行切换。`Ctrl+Shift+F6` 固定使用 Cairo，`Ctrl+Shift+F7` 表示 OpenGL 优先，`Ctrl+Shift+F8` 表示必须使用 OpenGL。
切换期间输出 `render-pending=1`，完成后输出 `render-pending=0`，以维持终端会话。

在运行过程中，通过 `set_render_policy()` 进行切换。请从 GTK 的拥有线程中，在 `frame()` 或 GTK 渲染处理之外调用。

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

接收请求后，`pending` 将变为 true。切换目标的全屏渲染完成后，它将变为 false。即使在等待期间，也请继续调用 `frame()` 以及处理 GTK 事件。`active_backend` 会在切换目标的渲染成功之后才被更新。如果准备失败，则保留仍可继续使用的先前路径，并将失败情况记录到 `status` 和 `reason` 中。从 GL 切换到 Cairo 时也采用相同处理方式。
重新选择失败的 GL 策略时，将尝试进行初始化。在常规帧处理中不会自动重试。仅更改渲染方式时，终端模型、view、回滚历史位置、选择、IME 合成以及有效单元格尺寸都将保持不变。

GL 渲染需要 OpenGL ES 3.0 及以上，或桌面 OpenGL 3.3 core 及以上。GTK 3 会优先要求 ES，若无法使用，则尝试桌面 GL。实际 API 也依赖于 [GDK 的共享上下文](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c)。渲染目标可使用 RGBA 各 8 位、sRGB8 alpha8，或不透明的 RGB8，不可使用多采样。GTK 3 的不透明路径为不带 alpha 的 RGB8。透明显示则需要带有 alpha 的渲染目标。
需求策略与实际生效路径通过[GTK通用渲染设置](../../../include/boxrig/gtk/rendering.h)加以区分。在 GTK 4 中，[允许 GtkGLArea 使用这两种 API](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html)，由 GTK 根据运行环境选择 API。最后验证过的 GL 上下文所使用的 API 可通过渲染状态的 `is_gles` 判断，示例中的 `graphics-api` 会显示 `OpenGL` 或 `OpenGL ES`。GL 上下文与最终合成由 GTK 管理，boxrig 则在借用的渲染目标上渲染终端。
请用户在 GTK 的自有线程中操作控件，并在控件被销毁前保持终端模型存活。控件所持有的 GL 资源会通过切换或 unrealize 释放，重新显示时则从终端内容重新构建。用户无需销毁 GTK 的 GL 上下文或渲染目标，也无需自行更换缓冲区。GTK 4 的 `GSK_RENDERER` 是 GTK 自身的合成方式设置。boxrig 的渲染方式通过 `render_policy` 选择。
即使 GTK 端的纹理被替换，终端中未更改的部分也会从 boxrig 的保留缓冲区中传输过来。

将 OpenGL 集成到 GTK 库中时，默认值为 `GTK_OPENGL=1`。仅用于 Cairo 的产物可通过 `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...` 生成。即使在此配置下，也可使用渲染策略相关的 API。若优先使用 GL，则会回退到 Cairo。若强制要求 GL 生成，则结果为 `UNAVAILABLE`。诊断原因为 `NOT_BUILT`。除 GTK 自身的依赖外，不会要求 boxrig 的 GL 用头文件或 libepoxy。
在支持 OpenGL 的配置中，静态链接时需要 libepoxy。运行时的 Cairo 回退并不能保证在链接目标库不存在时仍能成功启动。

### Win32 (GDI)

`boxrig_win32_terminal_component_create_child()`会在现有父窗口的`HWND`下创建子窗口。应用程序需准备父窗口和消息循环，并推进`pretranslate_message()`、模型同步以及`frame()`。将客户端区域传递给`allocate()`，并将确定的网格反映到终端和PTY中。

如果没有附加处理，则会等待消息或通信通知。在停止待机注册和输入后，将在创建的 UI 线程中销毁组件，并释放模型、终端和父级资源。生成示例以及渲染完成的处理方式，请参阅 [Win32](../platforms/win32.md)。

### Direct3D 11

`boxrig_win32_d3d11_terminal_component_create_child()` 返回与标准 Win32 共用的组件，并管理子窗口的 GPU 显示。输入、`allocate()`、模型同步和 `frame()` 与标准 Win32 相同。将 `activity_handle()` 与消息一起等待，通知后通过 `dispatch_activity()` 处理渲染完成。生成、渲染和销毁均在创建的 UI 线程中进行，父组件和模型则维持至组件被销毁为止。

当应用程序需要合成到其拥有的 texture 时，应使用 Direct3D 11 渲染器，并管理 device、渲染目标以及对渲染结果的接受或取消。各用途的连接请参阅 [Direct3D 11 组件](../d3d11-component.md) 和 [Direct3D 11 渲染器](../d3d11-renderer.md)。

---

## 附录 渲染器的使用

组件统一处理窗口中的布局、输入、字体、渲染目标以及显示完成。若要将终端合成到应用程序所拥有的 FBO 或 texture 中，则使用渲染器本身。

对于渲染器本身，视图的创建、UI视图与视图的同步、帧的准备、渲染结果的接受或取消，以及资源的生命周期，均由应用程序进行管理。渲染器不执行向窗口显示、交换、像素回读以及等待完成等操作。

向 OpenGL FBO 进行渲染的示例、向 Direct3D 11 texture 进行渲染的示例，通用帧处理请参阅[渲染方式](../renderers.md)。
