# 实现简易终端应用程序 (core)

[English](../../en/step-by-step/step-by-step-core.md) · [العربية](../../ar/step-by-step/step-by-step-core.md) · [Español](../../es/step-by-step/step-by-step-core.md) · [Français](../../fr/step-by-step/step-by-step-core.md) · [हिन्दी](../../hi/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md) · [한국어](../../ko/step-by-step/step-by-step-core.md) · [Português](../../pt/step-by-step/step-by-step-core.md) · [Русский](../../ru/step-by-step/step-by-step-core.md) · 简体中文

boxrig core 库负责对字节串进行解析和解释，这是实现终端应用程序时所必需的。boxrig 还有一个更上层的库，即 boxrig UI。下面简要说明二者的区别

- boxrig core 负责解析和解释字节序列。它不依赖特定环境或外部组件，因此也可以用于 boxrig 默认不支持的设备和平台。显示设备控制、输入处理以及对传输中文本的操作都需要由应用自行实现。
- boxrig UI 基于 boxrig core，使用特定的输入输出设备进行渲染并接收输入。借助它提供的 API，只需少量代码即可控制 X11 组件或 Win32 控件，并将终端嵌入应用程序。

本指南是用于从 boxrig core 的公开 API 开始，逐步实现可在 X11 环境中运行的终端应用程序的学习资料。如上所述，直接使用 boxrig core 需要进行非常底层的操作，因此并不适合普通开发者。如果您希望为应用程序引入终端功能，建议先查看 [面向 boxrig UI 的指南](./step-by-step-ui.md)。

目标对象是理解 C 语言（C99）的开发者。

在下文中，除非有特别需要加以区分，否则 boxrig core 将简称为“boxrig”。

---

## boxrig 的基础与整体数据流

boxrig 由名为 `boxrig_terminal` 的不透明结构体进行管理。该结构体通过 `boxrig_terminal_create()` 生成，并与终端处理的管理相关联。

在 `boxrig_terminal_feed()` 函数中，当输入接收到的数据（例如来自子进程的标准输出）时，该数据会被处理，并返回以下多个结果

| 结果类型 | 内容 |
| :--- | :--- |
| 单元格或脏区域 | 与字符渲染相关的数据。单元格表示与显示区域中的一个字符相对应的区域，其中会标明字符的代码和属性。脏区域表示显示已被禁用、且判定为需要重新渲染的范围 |
| 主机项 | 与应在终端中执行的功能相关的数据。例如特殊代码或转义序列的内容即属此类，是用于对终端产生特殊效果的指令 |
| 输出数据 | 为其他未被解析的数据。通常将其发送至子进程的标准输入，并作为有效的按键输入信息进行处理。适用于诸如 "ABC" 这样的无特殊效果的文本字符串 |

此外，还需要输入应当发送的数据（交互数据）。这会通过 `boxrig_terminal_send_*()` 之类的函数来使用，用于处理按键输入等对应的渲染，以及生成输出数据。

您可能会觉得，发送数据只需直接发送到目的地即可，但由于某些转义序列需要解析发送数据并作出响应，或者需要将发送数据的一部分作为输出数据返回，因此发送数据也必须通过 boxrig。

以下是简单的示意图

```mermaid
flowchart LR
    received["子进程<br/>标准输出"] --> receiver[boxrig]
    receiver["接收的数据<br/>由您实现"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["X11 键盘输入<br/>由您实现"] -->|"boxrig_terminal_send_key()"| core
    core -->|"单元格或待重绘区域"| renderer["渲染器代码<br/>由您实现"]
    renderer --> window["X11 窗口"]
    core -->|"宿主事件与请求"| control["终端控制<br/>由您实现"]
    core -->|"输出数据"| sender["发送数据<br/>由您实现"]
    sender --> target["子进程<br/>标准输入"]
```

### 数据投入处理的核心部分

首先，将说明向 boxrig 输入数据的方法。以下是 `boxrig_terminal_feed()` 的声明

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes`与`length`表示应输入的数据。`boxrig_terminal_feed()`是同步的。可以在任意字节边界处分割输入。如果返回值为`BOXRIG_STATUS_WOULD_BLOCK`，则需要在下次从`consumed_out`所指向的未消费位置重新尝试输入相同的字节。

> boxrig 需要同时处理接收数据（来自子进程的标准输出）、交互数据（按键输入等）和发送数据（子进程的标准输入），因此请注意不要将这些数据混淆。

交互数据的输入使用诸如 `boxrig_terminal_send_*()` 之类的函数。以下是用于输入按键数据的 `boxrig_terminal_send_key()`

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

此处暂不详述细节，但当发生用户交互时，通过调用此类函数，即可向 boxrig 输入与交互相关的数据。

### boxrig的输出解析

boxrig 不会通过回调通知处理结果。在输入数据之后，再从各个函数中获取所需类型的结果。

通常，终端会向窗口系统进行渲染，但应当渲染的字符信息可从“单元格”中获取。

可以将终端视为由根据行数和列数构成的单元格所填满。例如，对于一个 80 列 x 25 行的终端，就会有 2000 个单元格，每个单元格都包含字符及其装饰的数据。

如果基于单元格信息进行渲染，可以获取所有这些单元格组的信息，并以此为基础进行渲染。`boxrig_terminal_get_cell()` 可以轻松实现此类操作

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

通过 `row` 和 `column`，可以查询指定位置的单元格信息。获取到的 `boxrig_cell_view` 包含要显示的 UTF-8 字符串、单元格宽度、颜色、装饰等。该数据是 boxrig 所拥有的只读视图，在下次更改 `terminal` 状态之前均有效。`boxrig_cell_view` 是如下所示的结构体（部分省略）

```c
typedef struct boxrig_cell_view {
    /** Length-delimited UTF-8 extended grapheme cluster. */
    const char *text;
    /** Number of bytes in text. */
    size_t text_length;
    /** Logical foreground color. */
    boxrig_color foreground;
    /** Logical background color. */
    boxrig_color background;
} boxrig_cell_view;
```

此外还包含各种属性信息，但只要理解单元格中存储着这类信息即可。也就是说，一边获取 80 位 x 25 行的各个单元格信息，一边在 X11 渲染面上绘制字符，就能显示终端画面。

> 如果使用脏区域的信息，就可以更高效地实现渲染，但此处暂不涉及脏区域。此外，输出数据（应发送给子进程的数据）也暂不涉及。

## 首个版本的实现

已准备好使用 boxrig。首个版本的功能是将指定的字符串 "Hello boxrig!" 渲染到终端中并显示出来。

这是一个极其简单的 X11 应用程序实现，既不启动子进程，也不进行收发操作，完全不接受任何交互。不过，通过这个应该就能理解整体流程了吧。

请将以下代码保存为 `simple_core_term.c`。

```c
/* The guide uses the public boundary and no private boxrig headers. */
#include "boxrig/terminal.h"

#include <X11/Xlib.h>
#include <X11/Xutil.h>

#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

/* Draws every cell in the fixed-size terminal. */
static int draw_terminal(
    Display *display,
    Window window,
    GC graphics,
    XFontStruct *font,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height,
    size_t rows,
    size_t columns)
{
    size_t row;
    size_t column;

    XClearWindow(display, window);
    XSetForeground(display, graphics, BlackPixel(display, DefaultScreen(display)));

    /* Search all cells */
    for (row = 0; row < rows; row++) {
        for (column = 0; column < columns; column++) {
            boxrig_cell_view cell;
            char glyph;

            /* Finish using this view before any terminal mutation occurs. */
            if (boxrig_terminal_get_cell(
                    terminal,
                    row,
                    column,
                    &cell) != BOXRIG_STATUS_OK) {
                return -1;
            }

            /* The first example contains only one-byte ASCII cells. */
            if (cell.text_length != 1) {
                continue;
            }
            glyph = cell.text[0];
            XDrawString(
                display,
                window,
                graphics,
                (int)(column * cell_width),
                (int)(row * cell_height) + font->ascent,
                &glyph,
                1);
        }
    }
    XFlush(display);
    return 0;
}

int main(void)
{
    /* No control sequence is needed to create the first visible cells. */
    static const uint8_t message[] = "Hello boxrig!";

    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    Display *display = NULL;
    int screen = 0;
    Window window = None;
    XFontStruct *font = NULL;
    GC graphics = NULL;
    Atom delete_window = None;
    unsigned int cell_width;
    unsigned int cell_height;
    size_t consumed = 0;
    bool running = true;
    int result = 1;

    /* X11 resources remain owned by this frontend, never by boxrig. */
    display = XOpenDisplay(NULL);
    if (display == NULL) {
        fprintf(stderr, "hello-boxrig: could not open X display\n");
        goto cleanup;
    }
    screen = DefaultScreen(display);
    font = XLoadQueryFont(display, "fixed");
    if (font == NULL || font->max_bounds.width <= 0 ||
        font->ascent <= 0 || font->descent < 0) {
        fprintf(stderr, "hello-boxrig: fixed font is unavailable\n");
        goto cleanup;
    }
    cell_width = (unsigned int)font->max_bounds.width;
    cell_height = (unsigned int)(font->ascent + font->descent);

    /* Configure the model before creating the matching pixel-sized window. */
    config.rows = 25;
    config.columns = 80;

    /* feed() is synchronous and reports exactly how many bytes it consumed. */
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_terminal_feed(
            terminal,
            message,
            sizeof(message) - 1,
            &consumed) != BOXRIG_STATUS_OK ||
        consumed != sizeof(message) - 1) {
        fprintf(stderr, "hello-boxrig: could not build terminal cells\n");
        goto cleanup;
    }

    /* One fixed-font character cell maps to one terminal grid cell. */
    window = XCreateSimpleWindow(
        display,
        RootWindow(display, screen),
        0,
        0,
        (unsigned int)config.columns * cell_width,
        (unsigned int)config.rows * cell_height,
        0,
        BlackPixel(display, screen),
        WhitePixel(display, screen));
    if (window == None) {
        goto cleanup;
    }
    graphics = XCreateGC(display, window, 0, NULL);
    if (graphics == NULL) {
        goto cleanup;
    }
    XSetFont(display, graphics, font->fid);
    XSelectInput(display, window, ExposureMask);
    delete_window = XInternAtom(display, "WM_DELETE_WINDOW", False);
    if (delete_window == None ||
        XSetWMProtocols(display, window, &delete_window, 1) == 0) {
        goto cleanup;
    }
    XStoreName(display, window, "boxrig core guide: step 1");
    XMapWindow(display, window);

    /* This first event loop only redraws exposure and handles window close. */
    while (running) {
        XEvent event;

        XNextEvent(display, &event);
        if (event.type == Expose && event.xexpose.count == 0) {
            if (draw_terminal(
                    display,
                    window,
                    graphics,
                    font,
                    terminal,
                    cell_width,
                    cell_height,
                    config.rows,
                    config.columns) == -1) {
                goto cleanup;
            }
        } else if (event.type == ClientMessage &&
                   (Atom)event.xclient.data.l[0] == delete_window) {
            running = false;
        }
    }
    result = 0;

cleanup:
    /* No cell view survives here; release each owned resource exactly once. */
    if (display != NULL && graphics != NULL) {
        XFreeGC(display, graphics);
    }
    if (display != NULL && window != None) {
        XDestroyWindow(display, window);
    }
    if (display != NULL && font != NULL) {
        XFreeFont(display, font);
    }
    if (display != NULL) {
        XCloseDisplay(display);
    }
    boxrig_terminal_destroy(terminal);
    return result;
}
```

> 上述代码，尤其是 `boxrig_terminal_feed()` 仅被调用了一次，这是一种非常奇怪的实现。若以实际终端为前提，则需要反复使用 `boxrig_terminal_feed()` 来输入连续的子进程输出数据以及用户的按键输入。请注意，这是本指南中的第一个实现示例，因此已进行了极度简化的处理。

> 另外，请注意，终端所预期的大量功能几乎都被忽视了。例如，您可能已经注意到，照此下去将无法支持多语言显示，也无法随窗口大小变化而调整等。

要进行构建，需要引用 `boxrig/terminal.h` 并链接 `libboxrig.a`。以下是一个简单的 Makefile 示例

```makefile
CC ?= cc
# This default matches build/core-guide below the repository root.
BOXRIG_ROOT ?= ../..
# Only the public boxrig include directory and X11 headers are visible.
CPPFLAGS += -I$(BOXRIG_ROOT)/include $(shell pkg-config --cflags x11)
CFLAGS ?= -O2 -g
# Keep every checkpoint valid portable C99 with strict diagnostics.
CFLAGS += -std=c99 -Wall -Wextra -Wpedantic -Werror
LDLIBS += $(shell pkg-config --libs x11)
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig.a

.PHONY: all clean

all: hello-boxrig

# Reuse the repository's normal core archive target.
$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) build/libboxrig.a

hello-boxrig: main.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(LIBBOXRIG) $(LDLIBS) -o $@

clean:
	rm -f hello-boxrig
```

## 高效渲染单元格

在最初版本中，采用的是一种非常简单的策略，枚举所有单元格，并将其渲染到终端屏幕上，从而进行显示。

这作为终端的显示方式已经足够充分了，但即便终端上仅有一个字符发生改变，在 80 列 25 行的规格下也每次都要渲染 2000 个单元格，从而导致渲染负载升高。在终端的典型使用方式中，通常会预期将用户输入的每一个字符都即时反映到显示上，因此打字体验会变得非常糟糕。

本来，只需渲染发生变更的单元格即可。boxrig 提供了一种仅枚举发生变更的单元格的方法，使用该方法即可大幅降低开销。

不使用 `boxrig_terminal_get_cell()` 枚举所有单元格，而是使用枚举脏区域的 `boxrig_terminal_take_dirty()` 来计算无效区域。

```c
boxrig_dirty dirty;

while (boxrig_terminal_take_dirty(terminal, &dirty)) {
    // Calculate the invalid region
    const size_t end = dirty.column + dirty.column_count;
    size_t column;

    for (column = dirty.column; column < end; column++) {
        boxrig_cell_view cell;

        if (boxrig_terminal_get_cell(
                terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK) {
            // Render the cell here.
        }
    }
}
```

`boxrig_terminal_take_dirty()` 会将获取到的脏区域从队列中移除。因此，渲染器在渲染返回的范围之后，再获取下一个脏区域。

以下是渲染部分的改进实现

```c
/* Draws only the cells in changed row intervals. */
static int draw_terminal(
    Display *display,
    Window window,
    GC graphics,
    XFontStruct *font,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height)
{
    boxrig_dirty dirty;

    XSetForeground(display, graphics, BlackPixel(display, DefaultScreen(display)));

    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        const size_t end = dirty.column + dirty.column_count;
        size_t column;

        for (column = dirty.column; column < end; column++) {
            boxrig_cell_view cell;
            char glyph;
            const int x = (int)(column * cell_width);
            const int y = (int)(dirty.row * cell_height);

            /* Finish using this view before the next dirty is consumed. */
            if (boxrig_terminal_get_cell(
                    terminal,
                    dirty.row,
                    column,
                    &cell) != BOXRIG_STATUS_OK) {
                /* Restore redraw work if drawing cannot be completed. */
                boxrig_terminal_invalidate(terminal);
                return -1;
            }

            /* Clear old glyphs even when the updated cell is empty. */
            XClearArea(display, window, x, y, cell_width, cell_height, False);

            /* This version still supports only one-byte ASCII cells. */
            if (cell.text_length != 1) {
                continue;
            }
            glyph = cell.text[0];
            XDrawString(
                display,
                window,
                graphics,
                x,
                y + font->ascent,
                &glyph,
                1);
        }
    }
    XFlush(display);
    return 0;
}
```

已将用于清除全屏的 `XClearWindow()` 替换为仅清除目标单元格的 `XClearArea()`。对于文字已被清除的单元格，也会清除其背景，从而防止先前的文字残留在屏幕上。若将最后一个参数设为 `False`，则不会因此次清除而产生额外的 Expose 事件。详情请参阅 [Xlib 参考手册中的“Clearing Areas”](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)。

由于此函数用于从 dirty 区域获取行和列，因此参数 `rows` 和 `columns` 已不再需要。请将第一个实现示例中的 Expose 处理也替换为如下内容

```c
if (event.type == Expose && event.xexpose.count == 0) {
    /* Expose requires repainting even when terminal cells have not changed. */
    boxrig_terminal_invalidate(terminal);
    if (draw_terminal(
            display,
            window,
            graphics,
            font,
            terminal,
            cell_width,
            cell_height) == -1) {
        goto cleanup;
    }
}
```

Expose 是一个要求重新渲染窗口内容的指令，并不表示单元格的内容已发生更改。在这种情况下，使用 `boxrig_terminal_invalidate()` 可将所有单元格设为重新渲染对象。除此之外，数据写入后调用 `draw_terminal()`，即可仅渲染已更改的单元格。

## 交互数据输入

至此，已实现基本的终端渲染处理。接下来是将对用户交互产生的信息输入到 boxrig 中的处理。

> 目前是将 "Hello boxrig!" 作为来自子进程的模拟标准输出进行处理，但同样地，也需要以模拟方式实现向子进程的标准输入发送数据的功能。该实现将在下一章中进行，首先实现将用户的按键输入传递给 boxrig 的部分。

作为交互数据的示例，这里展示 `boxrig_terminal_send_key()`。当发生按键输入数据时，需要调用此函数

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` 是用于构成按键输入数据信息的结构体。例如，如下所示进行生成

```c
//  键输入数据的准备 (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // 普通键
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // 按键被按下
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Ctrl键
    .text = "\x03",                         // 作为字符串的键
    .text_length = 1,
};

// 输入按键数据
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` 并非简单的 ASCII 字符数据，而是包含修饰键等附加信息。由此，boxrig 能够细致地判断用户所操作键盘的状态。

同样地，其他 `boxrig_terminal_send_*()` 函数也会将各种用户交互的详细信息传递给 boxrig，并用作实现终端行为的触发依据。换言之，这些函数中的一些可以选择性使用，未被调用的函数所对应的功能不会反映到终端中。

例如，`boxrig_terminal_send_mouse()` 可以实现通过鼠标操作进行的交互，但如果不通过鼠标操作调用此函数，终端就不会对鼠标操作作出响应。

以下，会识别用户的按键输入，调用 `boxrig_terminal_send_key()`，并将按键输入交互数据通知给 boxrig。

首先，请在 `main()` 之前添加以下头文件和函数。此处以输入 ASCII 字符的基本键盘布局为目标

```c
#include <X11/keysym.h>

/* Converts an X11 key press to one portable terminal input event. */
static boxrig_status send_key_press(
    boxrig_terminal *terminal,
    XKeyEvent *xevent)
{
    char text[32];
    KeySym keysym = NoSymbol;
    const int length = XLookupString(
        xevent, text, (int)sizeof(text), &keysym, NULL);
    boxrig_key_event event = {0};

    event.action = BOXRIG_KEY_PRESS;
    if (xevent->state & ShiftMask) {
        event.modifiers |= BOXRIG_MODIFIER_SHIFT;
    }
    if (xevent->state & ControlMask) {
        event.modifiers |= BOXRIG_MODIFIER_CONTROL;
    }
    /* This example assumes that Mod1 is assigned to Alt. */
    if (xevent->state & Mod1Mask) {
        event.modifiers |= BOXRIG_MODIFIER_ALT;
    }
    if (xevent->state & LockMask) {
        event.modifiers |= BOXRIG_MODIFIER_CAPS_LOCK;
    }

    switch (keysym) {
    case XK_Return:    event.key = BOXRIG_KEY_ENTER; break;
    case XK_BackSpace: event.key = BOXRIG_KEY_BACKSPACE; break;
    case XK_Tab:
    case XK_ISO_Left_Tab: event.key = BOXRIG_KEY_TAB; break;
    case XK_Escape:    event.key = BOXRIG_KEY_ESCAPE; break;
    case XK_Left:     event.key = BOXRIG_KEY_LEFT; break;
    case XK_Right:    event.key = BOXRIG_KEY_RIGHT; break;
    case XK_Up:       event.key = BOXRIG_KEY_UP; break;
    case XK_Down:     event.key = BOXRIG_KEY_DOWN; break;
    default: {
        const KeySym unshifted = XLookupKeysym(xevent, 0);
        const KeySym shifted = XLookupKeysym(xevent, 1);
        int index;

        /* Latin-1 bytes outside ASCII are not valid standalone UTF-8. */
        for (index = 0; index < length; index++) {
            if ((unsigned char)text[index] > 0x7f) {
                return BOXRIG_STATUS_OK;
            }
        }
        if (unshifted < 0x20 || unshifted > 0x7e) {
            return BOXRIG_STATUS_OK;
        }
        event.key = BOXRIG_KEY_NONE;
        event.codepoint = (uint32_t)unshifted;
        if (shifted >= 0x20 && shifted <= 0x7e) {
            event.shifted_codepoint = (uint32_t)shifted;
        }
        /* Keep the native text, including Control-generated ASCII bytes. */
        event.text = text;
        event.text_length = (size_t)length;
        break;
    }
    }

    /* The stack-owned text remains valid for this synchronous call. */
    return boxrig_terminal_send_key(terminal, &event);
}
```

普通字符键用 `BOXRIG_KEY_NONE` 和字符信息来表示，Enter 或方向键则指定与 `key` 对应的值。对于 Ctrl+C 也是如此，`codepoint` 是转换成控制码之前的 `'c'`。`text` 中存储 X11 返回的字符串，boxrig 会结合修饰符信息来生成发送数据。由于没有基准数组信息，`base_layout_codepoint` 保持为初始值 0。

`XLookupString()` 会返回 Latin-1 字符串，因此在此示例中不接受非 ASCII 字符。此外，修饰键的分配假定使用 Shift、Control、Caps Lock，以及分配给 Mod1 的 Alt。详情请参阅 [Xlib 参考手册中的“Using Keyboard Utility Functions”与“Using Latin-1 Keyboard Event Functions”](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)。

接下来，替换 `main()` 中的 `XSelectInput()`，使其也能接收按键被按下的事件

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

在事件循环中，请作为紧接在Expose处理之后的`else if`，添加以下处理。基于原始ClientMessage的结束处理将在此之后继续执行

```c
else if (event.type == KeyPress) {
    const boxrig_status status =
        send_key_press(terminal, &event.xkey);

    if (status != BOXRIG_STATUS_OK) {
        fprintf(stderr, "hello-boxrig: could not send key (%d)\n", (int)status);
        goto cleanup;
    }
} else if (event.type == MappingNotify) {
    /* Keep Xlib's cached keymap up to date. */
    XRefreshKeyboardMapping(&event.xmapping);
}
```

到目前为止，由按键输入生成的数据会被累积到 boxrig 的输出队列中。由于 boxrig 并不会自动回显，因此仅凭这段代码，所输入按键的字符不会显示在终端上。

当输出队列满时，会返回 `BOXRIG_STATUS_WOULD_BLOCK`，此阶段的示例会显示错误并终止。

## 输出数据的发送

由于上一章已能够将按键输入投送到 boxrig，boxrig 即可准备应当发送的输出数据。

输出数据通过 `boxrig_terminal_output_peek()` 作为连续的字节序列进行引用

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` 由 boxrig 所有，仅在接下来更改 `terminal` 状态之前有效。将接收方已接收的字节数传递给 `boxrig_terminal_output_consume()` 后，相应数量的字节将从队列中移除

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

如果无法一次性发送全部内容，则仅移除实际已发送的字节数，剩余部分在下一次发送。通过这一机制，可以按生成顺序发送由按键输入生成的数据以及针对转义序列的响应数据。

此处尚未启动和管理真实的子进程，因此应让需要发送的数据直接输出到（该应用程序的）标准输出，以便确认其运行情况

```c
#include <errno.h>
#include <unistd.h>

/* Writes queued bytes unchanged to the application's standard output. */
static int flush_terminal_output(boxrig_terminal *terminal)
{
    for (;;) {
        const uint8_t *bytes;
        const size_t length = boxrig_terminal_output_peek(terminal, &bytes);
        ssize_t written;

        if (length == 0) {
            return 0;
        }

        /* Retry interruptions that occurred before any bytes were written. */
        do {
            written = write(STDOUT_FILENO, bytes, length);
        } while (written == -1 && errno == EINTR);

        if (written <= 0) {
            return -1;
        }

        /* Consume only bytes that the destination actually accepted. */
        if (boxrig_terminal_output_consume(terminal, (size_t)written) !=
            BOXRIG_STATUS_OK) {
            return -1;
        }
        /* Obtain a fresh view after consume() changes the terminal state. */
    }
}
```

请将此头文件和函数添加到 `main()` 之前。`write()` 的返回值即为已写入的字节数，会按该数量从输出队列中消费数据。若仍有剩余，则在下一个循环中再次调用 `boxrig_terminal_output_peek()` 进行发送。

由信号导致的中断 `EINTR` 会进行重试，其他写入失败则会返回给调用者。详情请参阅 [Linux man-pages 中 `write()` 的说明](https://man7.org/linux/man-pages/man2/write.2.html)。

在事件循环的 Expose、KeyPress、MappingNotify、ClientMessage 分支结束后，请在 `while (running)` 的末尾添加以下处理

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

这样一来，由按键输入生成的字节串就会每次被写入应用程序的标准输出。此处不假设字符串以 NUL 结尾，而是将包含控制码在内的所获取字节串原样发送。

boxrig 的窗口中仍会显示 "Hello boxrig!"，输入的字符应当会输出到启动该应用程序的那一端。

## 主机项的处理

至此，我们已经实现了将简单的 "Hello boxrig!" 显示在终端中，并使输入的按键显示在应用程序的标准输出中的功能。

至此，我们已经构建出了使用 boxrig 的最小内部结构。接下来，将进一步完善其作为终端的外观与功能。

首先，将使其处理到目前为止尚未涉及的“主机项”。

主机项是指除应显示在终端中的文本字符之外，用于施加影响的信息。以下是一些示例

| 类型 | 内容 |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | 已收到 BEL 代码。这通常用于在终端机器上发出短促的声音（铃声、蜂鸣声等） |
| `BOXRIG_HOST_ITEM_TITLE` | 已收到用于更改窗口或图标标题的信息 |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | 已收到表示子进程当前目录的 URI |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | 已收到向剪贴板写入数据的请求 |

除上述内容外，还有各种主机项信息。这些信息通过 `boxrig_terminal_host_item_peek()` 获取，并通过 `boxrig_terminal_host_item_consume()` 将获取到的信息从队列中移除。这一系列操作与数据发送的方式类似。

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

`boxrig_host_item` 中存储主机项的信息。以下为内容示例（部分省略）

```c
typedef enum boxrig_host_item_type {
    /** Audible or visible bell request without a payload. */
    BOXRIG_HOST_ITEM_BELL = 0,
} boxrig_host_item_type;

typedef struct boxrig_host_item {
    /** Event or request kind. */
    boxrig_host_item_type type;
    /** Nonzero identifier for a request requiring completion, otherwise zero. */
    uint64_t request_id;
} boxrig_host_item;
```

`BOXRIG_HOST_ITEM_BELL` 没有额外的信息或判定条件，因此只需确认 `type` 一致，即可判断为播放铃声的时机。此外，铃声不需要完成通知，因此在处理后从队列中消费即可完成该流程。

此处展示通过 X11 驱动铃声来实现的代码

```c
/* Handles bell items without retaining any boxrig-owned view. */
static int process_host_items(
    Display *display,
    boxrig_terminal *terminal)
{
    boxrig_host_item item;

    while (boxrig_terminal_host_item_peek(terminal, &item)) {
        const uint64_t request_id = item.request_id;

        /* Handle bells and ignore unsupported host operations. */
        if (item.type == BOXRIG_HOST_ITEM_BELL) {
            (void)XBell(display, 0);
        }

        if (boxrig_terminal_host_item_consume(terminal) != BOXRIG_STATUS_OK) {
            return -1;
        }
        /* Resolve unsupported requests after consuming their items. */
        if (request_id != 0 &&
            boxrig_terminal_complete_host_request(
                terminal, request_id, BOXRIG_HOST_REQUEST_UNAVAILABLE,
                NULL, 0) != BOXRIG_STATUS_OK) {
            return -1;
        }
    }
    XFlush(display);
    return 0;
}
```

请将此函数添加到 `main()` 之前。

- `XBell(display, 0)` 会以设置在 X 服务器上的基准音量播放铃声。详情请参阅 [Xlib 参考手册中 `XBell()` 的说明](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)。
- 此处仅实现铃铛，其他类型则消耗后忽略。对于需要完成通知的请求，会将其标记为未支持并通知完成。

为了确认运行情况，将 `main()` 中接收到的字符串替换为如下内容

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

末尾的 `\a` 是 BEL 代码。将其投入 `boxrig_terminal_feed()`，即可生成铃铛主机项。接下来，请在事件循环的 `XNextEvent()` 之前添加处理逻辑

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

这样一来，启动时就会显示 "Hello boxrig!"，同时会向 X 服务器发送一次响铃请求。可以确认，BEL 代码不会成为显示的字符，而是作为主机项进行处理。

## 终端大小与光标的控制

在前几章的示例中，我们曾将终端的大小硬性设定为 80 列 x 25 行。在此，让我们将其改进为以终端大小可能发生变化为前提的结构，并实现光标的显示。

> 目前尚未实现真正跟随窗口尺寸的逻辑。

boxrig 会处理转义序列、光标移动数据，以及更基础的回车、换行等特殊代码，从而始终控制光标应有的位置。光标的当前状态不能通过 host item 获取，而应通过 `boxrig_terminal_get_cursor()` 获取。基于此信息，会在终端显示上渲染光标。

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

所获取的 `boxrig_cursor_view` 的 `row` 和 `column` 表示从 0 开始的单元格位置。`visible` 表示当前是否应显示光标。虽然也存在光标形状和闪烁的信息，但此处将其作为不闪烁的矩形边框进行渲染。

此前，终端的大小被固定为 80 列 x 25 行。现通过使用获取当前行数和列数的 `boxrig_terminal_size()`，进行改进，以使用 boxrig 内部所掌握的终端大小。

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

boxrig 可能会因特殊代码、转义序列等的影响，而应用非常细致的光标移动规则。这是因为要使光标移动正确工作，就必须始终掌握终端尺寸，所以最好基于 boxrig 的信息来进行驱动。

光标的渲染最好在 `draw_terminal()` 的脏区域处理循环结束后、最后一次 `XFlush()` 之前进行。这样一来，就可以避免在单元格渲染过程中把光标覆盖掉的问题

```c
// ...

{
    size_t rows;
    size_t columns;
    boxrig_cursor_view cursor;

    boxrig_terminal_size(terminal, &rows, &columns);
    boxrig_terminal_get_cursor(terminal, &cursor);
    if (cursor.visible && cursor.row < rows && cursor.column < columns) {
        /* Draw the cursor after the cells so that their backgrounds do not erase it. */
        XDrawRectangle(
            display,
            window,
            graphics,
            (int)(cursor.column * cell_width),
            (int)(cursor.row * cell_height),
            cell_width - 1,
            cell_height - 1);
    }
}
```

通过将单元格的像素尺寸乘以行和列，可在与字符相同的坐标系中求得光标的位置。由于 `XDrawRectangle()` 的边框包含右端和下端，因此从宽度和高度中减去 1，使其容纳在一个单元格内。详情请参阅 [Xlib 参考手册中的“Drawing Single and Multiple Rectangles”](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)。

当前的 boxrig 在移动光标时，会将移动前后的单元格都纳入 dirty 区域。由于前几章中的渲染处理会擦除之前的边框，随后再在当前位置绘制边框，因此应用程序端无需保存之前的光标位置。

即使在反映光标移动的情况下，也需先将接收到的数据投入 `boxrig_terminal_feed()`，然后再调用 `draw_terminal()`。无需在应用程序端解析控制码，也无需直接计算光标位置。

接下来，也将窗口的创建基于当前的终端大小来进行。请将 `main()` 中 `window = XCreateSimpleWindow(...)` 这一部分替换为以下内容

```c
{
    size_t rows;
    size_t columns;

    /* Use the created terminal's dimensions for the initial window size. */
    boxrig_terminal_size(terminal, &rows, &columns);
    window = XCreateSimpleWindow(
        display,
        RootWindow(display, screen),
        0,
        0,
        (unsigned int)columns * cell_width,
        (unsigned int)rows * cell_height,
        0,
        BlackPixel(display, screen),
        WhitePixel(display, screen));
}
```

这样一来，即使更改初始设置的 `config.rows` 和 `config.columns`，也无需更改创建窗口的代码。字符与光标的渲染位置、创建时的显示区域，都是基于同一终端的单元格数量和像素尺寸来确定的。

为了进行运行确认，例如将接收到的字符串修改为如下所示

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

换行和退格由 boxrig 处理，第二行会显示 "Next lin!"。在其紧随其后的单元格，即从 0 开始计数时的第 1 行第 9 列，会显示光标框。由末尾 BEL 所触发的响铃处理，也应继续在前一章的实现中执行。

## 随窗口大小调整而变化

当更改窗口大小时，一般的终端模拟器并不会更改终端的字体大小，而是增加或减少终端的行数。本指南中的应用程序也将考虑复现这一行为。

> 相反地，让字体大小发生变化这一方案也是可以实现的。

在更改窗口大小时，需要使窗口系统确定的显示区域、boxrig 的单元格数量以及实际要渲染的内容保持一致。若根据将显示区域换算为单元格数量后的结果重新请求窗口大小，则用户的操作与应用程序的请求可能会发生冲突，导致窗口大小来回变动。

根据运行环境，尺寸确定的位置以及渲染时机也会有所不同。这可能比您想象的更为复杂，因此也在此一并列出其他环境下的差异

| 环境 | 注意点 |
| :--- | :--- |
| X11 | 窗口管理器通过 `ConfigureNotify` 接收确定的内部尺寸。由于也可能存在未达到单元格宽度的剩余像素，因此应接受实际尺寸并进行渲染。 |
| GTK 3 | 向控件分配区域与渲染通知是分开进行的。如果在分配变更之后才开始等待渲染，可能会错过已经完成的渲染，从而导致内容更新延迟。 |
| GTK 4 | 已移除 GTK 3 中存在的 geometry hints 以及 `gtk_window_resize()`。若每次都尝试按单元格单位校正已分配的尺寸，就容易形成尺寸变更请求的循环 |
| Win32 | 在交互式移动/调整大小时，会进入专用的模态消息循环。若仅将更新交由普通事件循环处理，操作过程中的渲染就会延迟，还可能与其他路径传来的尺寸变更请求发生冲突 |

> 请注意，单元格所占的大小会受到所使用字体大小（像素）的影响。本指南基于以下前提，所使用的字体仅限一种、字体为等宽字体（fixed-pitch），且在显示时不会更改字体大小。

本指南中，将 `ConfigureNotify` 接收到的内部宽度和高度除以固定字体的单元格尺寸，从而求出行数和列数。舍去小数部分，将剩余部分作为窗口背景处理。将该单元格数量传递给 `boxrig_terminal_resize()`，并渲染变更后的单元格和光标。通过不编写在接收到此通知后调用 `XResizeWindow()` 的处理逻辑，可防止尺寸变更请求陷入循环。

`boxrig_terminal_resize()` 是用于更改行数和列数的公开 API

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

行数和字符数均需指定为 1 或以上。通常，屏幕上的字符串会基于换行和换页信息进行重新布局，因此不会在调整大小之前保留更改前的单元格视图。若失败，则返回错误。在此示例中，将不继续渲染，而是终止。

请在 `main()` 之前添加以下函数

```c
/* Fits the terminal grid to the actual X11 window dimensions. */
static int resize_terminal(
    Display *display,
    Window window,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height,
    unsigned int width,
    unsigned int height)
{
    size_t rows;
    size_t columns;
    size_t current_rows;
    size_t current_columns;
    unsigned int grid_width;
    unsigned int grid_height;

    if (width == 0 || height == 0 || cell_width == 0 || cell_height == 0) {
        return -1;
    }

    /* Floor partial cells, keeping a minimum grid of one cell. */
    rows = height / cell_height;
    columns = width / cell_width;
    if (rows == 0) {
        rows = 1;
    }
    if (columns == 0) {
        columns = 1;
    }

    boxrig_terminal_size(terminal, &current_rows, &current_columns);
    if (rows != current_rows || columns != current_columns) {
        if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK) {
            return -1;
        }
    }

    /* Erase old glyphs in the strips outside the new complete-cell grid. */
    grid_width = (unsigned int)columns * cell_width;
    grid_height = (unsigned int)rows * cell_height;
    if (grid_width < width) {
        XClearArea(
            display, window, (int)grid_width, 0,
            width - grid_width, height, False);
    }
    if (grid_height < height) {
        XClearArea(
            display, window, 0, (int)grid_height,
            width, height - grid_height, False);
    }

    /* Pixel dimensions may change even when the cell count stays the same. */
    boxrig_terminal_invalidate(terminal);
    return 0;
}
```

仅在单元格数量发生变化时才会调整 boxrig core 的大小，但即使单元格数量相同，也会进行重新渲染。通过消除右端和下端的多余部分，也能防止缩小前的字符残留在单元格之外。当窗口小于一个单元格时，会将 boxrig core 的单元格数量保持在 1 或以上，而无法容纳在屏幕内的部分则交由 X11 的裁剪处理。

接下来，请将 `main()` 中的 `XSelectInput()` 替换为以下内容

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

添加 `StructureNotifyMask` 后，即可接收目标窗口的 `ConfigureNotify`。在事件循环中，在 ClientMessage 的结束处理之前，添加以下分支

```c
else if (event.type == ConfigureNotify &&
         event.xconfigure.window == window &&
         event.xconfigure.width > 0 && event.xconfigure.height > 0) {
    if (resize_terminal(
            display,
            window,
            terminal,
            cell_width,
            cell_height,
            (unsigned int)event.xconfigure.width,
            (unsigned int)event.xconfigure.height) == -1 ||
        draw_terminal(
            display,
            window,
            graphics,
            font,
            terminal,
            cell_width,
            cell_height) == -1) {
        fprintf(stderr, "hello-boxrig: could not resize terminal\n");
        goto cleanup;
    }
}
```

不采用其他窗口的通知以及不具备正尺寸的通知，而是在 core 的更改成功之后进行渲染。由于 `ConfigureNotify` 也会在窗口移动时触发，因此若单元格数量相同即可省略重新布局，这一点也很有帮助。关于内部尺寸和通知内容的详细信息，请参阅 [Xlib 参考手册中的“ConfigureNotify Events”](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)。

当您放大或缩小已运行的窗口时，文字换行与光标位置应当会随之适应新的行数和字符数。

> 另外，针对 GTK 和 Win32 的完整渲染同步、DPI 更改、字体大小更改等，建议参考 boxrig UI 的实现。

## 与子进程连接

boxrig core 是一个完全独立的库。不仅涉及终端的显示和用户的输入，而且并未将向终端进行输入输出的对象限定为子进程，我想从迄今为止的实现中也能理解这一点。

例如，可以对直接的 TCP 套接字连接进行数据的收发，也可以将其绑定到串口之类的设备上。

在此，我们将终于连接到子进程，并确认其可作为终端模拟器使用。

> 与子进程的连接并非本指南的目的，但由于下一章的讲解需要，故在此予以说明。

在 POSIX 环境中，会使用 PTY（pseudo terminal，伪终端）来与子进程建立连接。PTY 是由应用程序进行读写的 master 端，以及从子进程看来如同终端的 slave 端所组成的组合。将子进程的标准输入、标准输出和标准错误连接到 slave 端后，即可通过 master 端进行双向数据交换。与普通管道不同，子进程还可以利用作为终端的输入处理以及获取大小等功能。
详情请参阅 [Linux man-pages 中的 PTY 说明](https://man7.org/linux/man-pages/man7/pty.7.html)。

```mermaid
flowchart LR
    key["X11 键盘输入"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"输出数据"| session["会话收发"]
    session -->|"写入主端"| pty[PTY]
    pty -->|"从从端读取<br/>标准输入"| child["子进程"]
    child -->|"写入从端<br/>标准输出和标准错误"| pty
    pty -->|"读取主端数据"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"单元格和待重绘区域"| draw["X11 渲染"]
    core -->|"宿主事件与请求"| host["处理响铃等事件"]
```

在此示例中，将启动 `/bin/sh -i`。为了减小连接部分，将使用 boxrig 的公开库 `libboxrig-posix` 和 `libboxrig-session`。这些是与 core 分开的库，负责启动 PTY 以及非阻塞 I/O。`boxrig_session_dispatch()` 会将从 PTY 接收到的字节序列投递给 core，并将 core 的输出数据发送到 PTY。
该函数还会保留未能全部投入的输入，并仅从输出队列中消费通过部分写入成功发送出去的那部分内容。

首先，请在源文件的所有 `#include` 之前添加以下定义。这是用于启用 POSIX API 声明的定义

```c
#define _POSIX_C_SOURCE 200809L
```

也会添加头文件

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

`main()` 中的固定字符串 `message` 以及用于接收其输入量的 `consumed` 已不再需要，因此将其删除。请将此前的 `boxrig_terminal_create()` 与 `boxrig_terminal_feed()` 合并而成的初始化处理替换为以下内容

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

在 `main()` 中，于其他资源变量所处的同一位置，添加一个已用 NULL 初始化的变量。即使初始化过程中发生失败，也要确保仍可通过现有的 `cleanup` 进行释放

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

创建 X11 窗口后，在事件循环紧之前添加以下内容

```c
{
    char *arguments[] = { "/bin/sh", "-i", NULL };
    boxrig_session_config session_config = boxrig_session_config_default();
    size_t rows;
    size_t columns;

    boxrig_terminal_size(terminal, &rows, &columns);
    if (boxrig_posix_pty_spawn(arguments, "dumb", rows, columns, &pty) == -1 ||
        boxrig_posix_pty_session_create(
            terminal, pty, &session_config, &session) != BOXRIG_SESSION_OK) {
        fprintf(stderr, "hello-boxrig: could not connect child process\n");
        goto cleanup;
    }
}
```

`boxrig_posix_pty_spawn()` 会创建 PTY 和子进程，并将 master 端设置为非阻塞。初始大小传入 core 的行数和列数。子进程的 `TERM` 根据本示例所处理的显示功能，设为 `dumb`。会话会借用 `terminal` 和 `pty`，因此不得在会话之前释放它们。

接下来，请删除原本写入标准输出的 `flush_terminal_output()`，以及事件循环末尾的该调用。发送工作将由会话负责。

此前的 `XNextEvent()` 会一直等待 X11 事件到来。为了在仅子进程输出到达时也能进行处理，我们将改为使用 `poll()` 同时等待 X11 连接和 PTY。请将 `while (running)` 开始处到 `XNextEvent()` 之间的代码替换为以下内容。此后的 Expose、KeyPress、MappingNotify、ConfigureNotify、ClientMessage 分支以及用于闭合循环的括号均保持不变

```c
uint32_t ready = BOXRIG_SESSION_READY_NONE;

while (running) {
    XEvent event;
    boxrig_session_dispatch_result dispatched;
    boxrig_host_item item;
    uint32_t interests;
    bool had_host_items;
    bool retry_input;
    int timeout;
    struct pollfd descriptors[2] = {
        { XConnectionNumber(display), POLLIN, 0 },
        { boxrig_posix_pty_descriptor(pty), 0, 0 }
    };

    /* Retained input is retried even when ready is NONE. */
    if (boxrig_session_dispatch(session, ready, &dispatched) != BOXRIG_SESSION_OK) {
        fprintf(stderr, "hello-boxrig: could not exchange terminal data\n");
        goto cleanup;
    }
    had_host_items = boxrig_terminal_host_item_peek(terminal, &item);
    if (process_host_items(display, terminal) == -1 ||
        draw_terminal(
            display, window, graphics, font,
            terminal, cell_width, cell_height) == -1) {
        fprintf(stderr, "hello-boxrig: could not process terminal results\n");
        goto cleanup;
    }
    if (dispatched.peer_closed) {
        break;
    }

    interests = boxrig_session_interests(session);
    if ((interests & BOXRIG_SESSION_INTEREST_READ) != 0) {
        descriptors[1].events |= POLLIN;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) != 0) {
        descriptors[1].events |= POLLOUT;
    }

    /* Retry after capacity was freed; otherwise wait for PTY writability. */
    retry_input = (interests & BOXRIG_SESSION_INTEREST_DISPATCH) != 0 &&
        (!dispatched.core_blocked || had_host_items ||
         dispatched.transport_bytes_written != 0);
    timeout = XPending(display) > 0 || retry_input ? 0 : -1;
    ready = BOXRIG_SESSION_READY_NONE;
    if (poll(descriptors, 2, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        perror("hello-boxrig: poll");
        goto cleanup;
    }
    if ((descriptors[0].revents & (POLLERR | POLLHUP | POLLNVAL)) != 0 ||
        (descriptors[1].revents & POLLNVAL) != 0) {
        fprintf(stderr, "hello-boxrig: connection is unavailable\n");
        goto cleanup;
    }
    /* Read remaining bytes before treating a PTY hangup as EOF. */
    if ((descriptors[1].revents & (POLLIN | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_READ;
    }
    if ((descriptors[1].revents & (POLLOUT | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_WRITE;
    }

    /* Xlib may already have queued events even when its descriptor is quiet. */
    if (XPending(display) == 0) {
        continue;
    }
    XNextEvent(display, &event);
```

`ready` 会在下一个循环中向会话告知，在前一次等待之后，读写已变为可行。仅在输出队列中有数据时才会等待写入。若接收数据因 core 而停滞，则会在通过消费或发送主机项腾出空间之后重试。若尚未腾出空间，则会等待 PTY 的可写入通知，从而避免重复相同输入而占用 CPU。由于会话也对一次处理的接收数据量设定了上限，因此即使存在连续的子进程输出，也能处理 X11 事件。

此外，如果 Xlib 内部仍有事件，则不进行等待。如果 `XPending()` 为 0，则不调用 `XNextEvent()`。关于等待和事件队列的详细信息，请参阅 [Linux man-pages 中 `poll()` 的说明](https://man7.org/linux/man-pages/man2/poll.2.html) 以及 [Xlib 参考手册中的“Event Queue Management”](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)。

在 `cleanup:` 之后紧接着，添加以下释放处理

```c
/* Release the borrower before its terminal and PTY. */
boxrig_session_destroy(session);
if (pty != NULL) {
    int child_status;

    /* Stop the direct child before waiting for its termination. */
    (void)kill(boxrig_posix_pty_child(pty), SIGKILL);
    if (boxrig_posix_pty_wait(pty, &child_status) == -1) {
        perror("hello-boxrig: could not reap child process");
        result = 1;
    }
    boxrig_posix_pty_destroy(pty);
}
```

此示例在退出时终止直接子进程，获取其退出状态后释放PTY。关于`kill()`的目标和信号详情，请参阅[Linux man-pages的说明](https://man7.org/linux/man-pages/man2/kill.2.html)。随后将继续执行现有X11资源的释放以及core的释放处理。

请在 Makefile 中，将 `LIBBOXRIG` 的定义以及用于创建其归档的规则替换为以下内容。同时也会添加用于在 Linux 上使用 PTY 的 `-lutil`

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

现有的 `hello-boxrig` 链接规则可以直接使用该变量。构建并启动后，窗口中会显示 shell 提示符。输入 `printf 'Hello boxrig!\n'` 并按 Enter，就会显示子进程的输出，使用 `exit` 也会结束该窗口。也可以通过关闭窗口的操作来结束。

## 向子进程通知终端大小

前一章已说明，boxrig 在内部管理终端大小。此处将使用该信息，以便能够将终端大小通知给子进程的 PTY，从而使子进程能够跟随窗口变化。

PTY 会与 core 分开记录行数和列数。即使调整 core 的大小，PTY 的大小也不会改变，因此也需要将相同的行数和列数设置给 Pty。子进程可以获取该大小，并用于提示符的布局以及屏幕的重新绘制。

POSIX 连接库的 `boxrig_posix_pty_resize()` 是用于向 PTY 设置大小的公开 API

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

在 Linux 上，此函数会使用 `ioctl(TIOCSWINSZ)`。当 PTY 的大小发生变化时，内核会向该终端的前台进程组发送 `SIGWINCH`。因此，无需从应用程序另行向子进程发送信号。详情请参阅 [Linux man-pages 中 `TIOCSWINSZ` 的说明](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html)。
是否实际进行重渲染取决于子进程，并非所有程序都会对大小更改作出响应。

请在上一章中创建的 `resize_terminal()` 的参数中添加 PTY

```c
static int resize_terminal(
    Display *display,
    Window window,
    boxrig_terminal *terminal,
    boxrig_posix_pty *pty,
    unsigned int cell_width,
    unsigned int cell_height,
    unsigned int width,
    unsigned int height)
```

将该函数内获取 core 当前大小并进行重置大小的代码段，替换为以下内容

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

使用 `boxrig_terminal_size()` 与当前大小进行比较，仅在发生变更时才更新 core 和 PTY。传递给 PTY 的值并非像素尺寸，而是应用于 core 的行数和列数。若其中任意一方失败，则终止于原有的调用方错误处理。由于 core 和 PTY 的更改无法批量撤销，因此不会在大小不一致的情况下继续处理。

在ConfigureNotify的分支中，也会在`resize_terminal()`的调用中添加`pty`。请直接沿用前一章中的`draw_terminal()`调用和错误处理

```c
resize_terminal(
    display,
    window,
    terminal,
    pty,
    cell_width,
    cell_height,
    (unsigned int)event.xconfigure.width,
    (unsigned int)event.xconfigure.height)
```

在已启动的 shell 中执行 `stty size`，会显示记录在 PTY 中的行数和字符数。请调整窗口大小后再次执行，并确认该值会与显示区域的单元格数保持一致。

通过 `stty size` 进行确认时，无需依赖子进程的重新渲染功能，即可确认尺寸的通知结果。Shell 是否会根据尺寸变更更新显示，取决于该 Shell 或行编辑功能的实现。

当运行 `vim` 等使用整个屏幕的程序时，请将终端所支持的屏幕控制功能标识符设置到环境变量 `TERM` 中。在此示例中，将启动子进程的 `boxrig_posix_pty_spawn()` 的第二个参数从 `"dumb"` 更改为 `"xterm"`。该参数会被设置为子进程的 `TERM`，并会传递给从 shell 启动的 Vim。
`xterm` 是 [core 的兼容性配置文件](../compatibility.md) 的对象，但本示例中的渲染处理仍仅限于 ASCII 字符和简单的光标显示。

`TERM` 是用于从 terminfo 等处获取 Vim 在光标移动、屏幕清除等操作中所使用的控制序列的信息。尺寸变更通知通过前述的 PTY 更新和 `SIGWINCH` 来实现。Vim 收到该通知后，会获取新的行数和列数，并根据显示区域更新屏幕。详情请参阅 [Vim 终端信息的说明](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) 与 [面向 Unix 的尺寸变更处理](https://github.com/vim/vim/blob/master/src/os_unix.c)。

> 请注意，像 `vim` 这样的完整 CLI 应用程序还有其他必须支持的控制代码和转义序列。要处理这些内容，最好从补全缺失的主机项的处理开始。

## 进一步改进

通过迄今为止的实现，已经构建出了一个终端，它将子进程的输出输入到 boxrig，并将按键输入生成的数据发送给子进程。窗口大小调整也会反映到 core 的显示区域以及子进程的 PTY 中。

至此，本指南的讲解已结束。辛苦了。

若要着手进行进一步改进，则存在以下挑战。建议以增量方式实现您所需的功能。

| 功能 | 实现概要 |
| :--- | :--- |
| Unicode 字符的显示 | 将仅渲染单个 ASCII 字符的处理替换为用于处理带长度 UTF-8 字符串的渲染器。同时处理组合字符、全角字符和字体替换，并考虑 `column_width` 和 `continuation`，以避免重复渲染相同的字符 |
| 颜色与字符装饰 | 将单元格的 `foreground`、`background`、`attributes` 等反映到渲染中。索引颜色通过调色板解决，默认颜色通过动态颜色的获取 API 解决，首先从背景色和文字色开始逐步对应 |
| 键输入与 IME | 从键映射中获取字符信息和修饰符，同时也处理当前示例中省略的按键、重复和释放操作。输入已确定的 UTF-8 字符串的 IME 数据，并管理正在编辑的字符串以及候选项的显示位置 |
| 鼠标与焦点 | 将窗口事件转换为单元格坐标或焦点状态，并将其输入到 `boxrig_terminal_send_mouse()` 和 `boxrig_terminal_send_focus()` 中。焦点和鼠标的报告数据会根据子进程启用的模式生成 |
| 滚动回退 | 获取由 `boxrig_terminal_scrollback_rows()` 保留的行数，并将滚轮或滚动条操作反映到 `boxrig_terminal_set_viewport_offset()` 中。显示区域发生变化后，重新渲染单元格 |
| 选择、复制、粘贴 | 添加通过鼠标选择字符串并与剪贴板交互的功能。粘贴需通过 `boxrig_terminal_send_paste()` 的开始、数据、结束流程来执行。获取选区或字符串时，也可使用 [boxrig UI 指南](./step-by-step-ui.md) 中公开的 API |
| 非铃声主机项 | 首先实现标题变更，之后将支持扩展至剪贴板、通知等。请遵守载荷长度与有效期来使用载荷，对于 `request_id` 非 0 的请求，在消耗后仅通过 `boxrig_terminal_complete_host_request()` 通知一次完成 |
| 光标的形状与闪烁 | 根据 `boxrig_cursor_view.shape` 区分绘制方块、下划线和竖线。当 `blinking` 有效时，在事件循环中切换显示。在隐藏光标时，恢复下方单元格的显示 |
| 保留图像与渲染时机 | 与窗口分开保存渲染结果，并在 Expose 时重新呈现保留图像。在 `boxrig_terminal_synchronized_output()` 有效期间，不消耗 dirty 区域，维持先前的显示，并继续处理接收到的数据及主机项 |

此外，`boxrig_term` 示例代码是使用 boxrig core 进行全面实现的示例，实现了比本指南中所实现功能更为复杂的功能。在理解本指南之后再参考该代码，应该能够进一步加深理解。

---

## 附录 已完成的简易终端

已实现至此所有更改的源代码为 [simple_core_term.c](../../ja/step-by-step/simple_core_term.c)。可在与源代码位于同一目录下的 [Makefile](../../ja/step-by-step/Makefile) 中进行构建。

请在仓库根目录下执行以下命令

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
