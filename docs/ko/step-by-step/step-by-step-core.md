# 간이 터미널 애플리케이션 구현하기 (core)

[English](../../en/step-by-step/step-by-step-core.md) · [العربية](../../ar/step-by-step/step-by-step-core.md) · [Español](../../es/step-by-step/step-by-step-core.md) · [Français](../../fr/step-by-step/step-by-step-core.md) · [हिन्दी](../../hi/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md) · 한국어 · [Português](../../pt/step-by-step/step-by-step-core.md) · [Русский](../../ru/step-by-step/step-by-step-core.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-core.md)

boxrig core 라이브러리는 터미널 애플리케이션을 구현할 때 필요한 바이트 시퀀스의 파싱 및 해석을 수행합니다. boxrig에는 더 상위 레이어의 라이브러리로서 boxrig UI가 있습니다. 아래에 차이점을 간단히 나타냅니다

- boxrig core는 바이트 시퀀스를 분석하고 해석하는 라이브러리입니다. 특정 환경이나 외부 구성 요소에 의존하지 않아 boxrig이 기본으로 지원하지 않는 장치나 환경에서도 재사용할 수 있습니다. 디스플레이 장치 제어, 입력 처리, 장치를 거쳐 가는 텍스트 조작은 애플리케이션에서 직접 구현해야 합니다.
- boxrig UI는 boxrig core를 바탕으로 특정 입출력 장치에 화면을 그리거나 입력을 받는 라이브러리입니다. API를 사용하면 적은 코드로 X11 위젯이나 Win32 컨트롤을 제어해 애플리케이션에 터미널을 쉽게 추가할 수 있습니다.

이 가이드는 boxrig core의 공개 API를 통해 X11 환경에서 동작하는 터미널 애플리케이션을 단계적으로 구현하기 위한 학습 자료입니다. 위에 나타낸 바와 같이, boxrig core를 직접 사용하는 경우 매우 낮은 수준의 조작이 필요하므로 일반적인 개발자에게는 적합하지 않습니다. 만약 애플리케이션에 터미널 기능을 도입하고자 한다면, [boxrig UI용 가이드](./step-by-step-ui.md)를 먼저 확인하시기를 권장합니다.

대상은 C 언어(C99)를 이해하는 개발자입니다.

이하에서는 특별히 구별할 필요가 있는 경우를 제외하고, boxrig core를 단순히 "boxrig"라고 표기합니다.

---

## boxrig의 기초와 전체 데이터 흐름

boxrig은 `boxrig_terminal`이라고 불리는 불투명한 구조체로 관리됩니다. 이는 `boxrig_terminal_create()`에서 생성되며, 터미널 처리 관리에 연결됩니다.

자식 프로세스의 표준 출력처럼 수신한 데이터를 `boxrig_terminal_feed()`에 전달하면 함수가 데이터를 처리하고 다음과 같은 결과를 반환합니다.

| 결과 종류 | 내용 |
| :--- | :--- |
| 셀 또는 dirty 영역 | 문자 렌더링에 관한 데이터입니다. 셀은 표시 영역의 한 문자에 해당하는 영역을 나타내며, 문자의 코드나 속성이 표시됩니다. dirty 영역은 표시가 비활성화되고 재렌더링이 필요하다고 판단된 범위를 나타냅니다 |
| 호스트 아이템 | 터미널에서 실행해야 할 기능에 관한 데이터입니다. 예를 들어 특수 코드나 이스케이프 시퀀스의 내용이 해당하며, 터미널에 특수한 효과를 발생시키는 지시가 됩니다 |
| 출력 데이터 | 해석되지 않은 기타 데이터입니다. 일반적으로 자식 프로세스의 표준 입력으로 전송하며, 유효한 키 입력 정보로 처리합니다. 특수 효과가 없는 "ABC"와 같은 텍스트 문자열이 해당됩니다 |

그 외에도 전송해야 할 데이터(인터랙션 데이터)를 입력해야 합니다. 이는 `boxrig_terminal_send_*()`와 같은 함수로, 키 입력 등에 대응하는 렌더링 처리나 출력 데이터 생성에 사용됩니다.

전송 데이터는 그냥 전송 대상으로 직접 보내면 되는 것이 아닐까 생각하실 수도 있지만, 이스케이프 시퀀스 중에는 전송 데이터를 해석하여 반응하는 경우나, 전송 데이터의 일부를 출력 데이터로 반환해야 하는 경우도 있으므로, 전송 데이터도 반드시 boxrig을 거쳐야 합니다.

아래에 간단한 모식도를 나타냅니다

```mermaid
flowchart LR
    received["자식 프로세스<br/>표준 출력"] --> receiver[boxrig]
    receiver["수신 데이터<br/>직접 구현"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["X11 키 입력<br/>직접 구현"] -->|"boxrig_terminal_send_key()"| core
    core -->|"셀 또는 다시 그릴 영역"| renderer["렌더러 코드<br/>직접 구현"]
    renderer --> window["X11 창"]
    core -->|"호스트 이벤트 및 요청"| control["터미널 제어<br/>직접 구현"]
    core -->|"출력 데이터"| sender["데이터 전송<br/>직접 구현"]
    sender --> target["자식 프로세스<br/>표준 입력"]
```

### 데이터 투입 처리의 중심 부분

먼저, boxrig에 데이터를 투입하는 방법에 대해 설명하겠습니다. 다음은 `boxrig_terminal_feed()`의 선언입니다

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes`와 `length`는 입력해야 할 입력 데이터를 나타냅니다. `boxrig_terminal_feed()`는 동기식입니다. 임의의 바이트 경계에서 입력을 분할할 수 있습니다. 반환 값이 `BOXRIG_STATUS_WOULD_BLOCK`이면, 다음에는 `consumed_out`이 가리키는 미소비 위치부터 동일한 바이트를 다시 시도해야 합니다.

> boxrig은 수신 데이터(자식 프로세스로부터의 표준 출력), 인터랙션 데이터(키 입력 등), 송신 데이터(자식 프로세스의 표준 입력)를 동시에 처리해야 하므로, 이들을 혼동하지 않도록 주의하시기 바랍니다.

인터랙션 데이터를 입력하려면 `boxrig_terminal_send_*()`와 같은 함수를 사용합니다. 다음은 키 입력 데이터를 입력할 때 사용하는 `boxrig_terminal_send_key()`입니다

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

여기서는 아직 세부 사항에 대해 설명하지 않겠지만, 사용자 상호작용이 발생하면 이와 같은 함수를 호출함으로써 boxrig에 상호작용에 관한 데이터를 입력할 수 있습니다.

### boxrig의 출력을 해석하기

boxrig은 처리 결과를 콜백으로 알리지 않습니다. 데이터를 입력한 후, 필요한 종류의 결과를 각 함수에서 가져옵니다.

일반적으로 터미널은 윈도우 시스템에 렌더링하게 되지만, 렌더링해야 할 문자 정보는 "셀"에서 가져올 수 있습니다.

터미널은 행 수와 자릿수에 따른 셀로 가득 차 있다고 생각할 수 있습니다. 예를 들어, 80자릿수 x 25행의 터미널의 경우 2000개의 셀이 있으며, 각각에 문자나 그 장식에 대한 데이터를 가지고 있다는 것이 됩니다.

셀의 정보를 바탕으로 렌더링하려면, 이러한 셀 그룹의 정보를 모두 가져와 이를 기반으로 렌더링하는 간단한 방법을 생각할 수 있습니다. `boxrig_terminal_get_cell()`는 이와 같은 것을 간단히 구현할 수 있습니다

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

`row`와 `column`을 사용하여 지정된 위치의 셀 정보를 참조할 수 있습니다. 가져온 `boxrig_cell_view`에는 표시할 UTF-8 문자열, 셀의 너비, 색상, 장식 등이 포함됩니다. 이 데이터는 boxrig이 소유하는 읽기 전용 뷰이며, 다음에 `terminal`의 상태를 변경할 때까지 유효합니다. `boxrig_cell_view`는 다음과 같은 구조체입니다(일부 생략)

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

기타 다양한 속성 정보도 포함되어 있지만, 셀에 이러한 정보가 저장되어 있다는 점을 이해하면 충분합니다. 즉, 80자리 x 25행의 각 셀 정보를 가져오면서 X11 렌더링 화면에 문자를 렌더링하면, 터미널 화면을 표시할 수 있습니다.

> dirty 영역의 정보를 사용하면 더 효율적으로 렌더링을 구현할 수 있지만, 여기서는 아직 dirty 영역에 대해서는 다루지 않습니다. 또한, 출력 데이터(자식 프로세스에 전송해야 할 데이터)도 아직 다루지 않습니다.

## 첫 번째 버전의 구현

boxrig을 사용할 준비가 되었습니다. 첫 번째 버전은 지정된 문자열 "Hello boxrig!"를 터미널에 렌더링하여 표시하는 것입니다.

이것은 자식 프로세스를 시작하지도 않고 송수신도 하지 않으며, 어떠한 상호작용도 전혀 받아들이지 않는 매우 단순한 X11 애플리케이션의 구현이지만, 전체 흐름은 이것으로 이해할 수 있을 것입니다.

다음 코드를 `simple_core_term.c`로 저장해 주세요.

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

> 위 코드, 특히 `boxrig_terminal_feed()`가 단 한 번만 호출된 것은 매우 이상한 구현입니다. 실제 터미널을 가정하면, 연속된 자식 프로세스의 출력 데이터나 사용자의 키 입력을 반복적으로 `boxrig_terminal_feed()`로 투입할 필요가 있습니다. 이것은 이 가이드의 첫 번째 구현 예이므로, 극단적으로 단순화되어 있다는 점에 유의하시기 바랍니다.

> 또한, 터미널에 예상되는 매우 많은 기능이 거의 무시되고 있다는 점에도 유의하시기 바랍니다. 예를 들어, 이대로라면 다국어 표시를 지원할 수 없다는 점이나, 창 크기에 따라 적응할 수 없다는 점 등을 알아차리셨을지도 모릅니다.

빌드하려면 `boxrig/terminal.h`에 대한 참조와 `libboxrig.a`에 대한 링크가 필요합니다. 아래에 간단한 Makefile 예시를 나타냅니다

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

## 효율적으로 셀을 렌더링하기

첫 번째 버전에서는 모든 셀을 열거한 뒤, 그것을 터미널 화면에 렌더링하는 매우 단순한 전략으로 표시를 수행하고 있었습니다.

이는 터미널의 표시 방식으로서는 충분히 만족스럽지만, 설령 터미널 상의 1자만 변경된다 하더라도 80칸 25행에서는 매번 2000개의 셀을 렌더링하게 되어 렌더링 부하가 높아집니다. 터미널의 전형적인 사용 방식에서는 사용자가 입력한 1자 1자를 그때그때 표시에 반영하는 것이 예상되므로, 타이핑 경험이 매우 나빠집니다.

원래라면 변경된 셀만 렌더링하면 될 것입니다. boxrig에는 변경된 셀만 열거하는 방법이 있으며, 이를 사용하면 비용을 대폭 절감할 수 있습니다.

`boxrig_terminal_get_cell()`로 모든 셀을 열거하는 대신, dirty 영역을 열거하는 `boxrig_terminal_take_dirty()`를 사용하여 무효 영역을 계산합니다.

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

`boxrig_terminal_take_dirty()`는 가져온 더티 영역을 큐에서 제거합니다. 따라서 렌더러는 반환된 범위를 렌더링한 후 다음 더티 영역을 가져옵니다.

렌더링 부분의 개선된 구현을 보여줍니다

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

전체 화면을 지우던 `XClearWindow()`를 대상 셀만 지우는 `XClearArea()`로 대체했습니다. 문자가 지워진 셀도 배경을 지움으로써 이전 문자가 화면에 남는 것을 방지합니다. 마지막 인수를 `False`로 하면, 이 지우기로 인한 추가적인 Expose 이벤트는 발생하지 않습니다. 자세한 내용은 [Xlib 참조의 "Clearing Areas"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)를 참조하십시오.

이 함수는 dirty 영역에서 행과 열을 가져오므로, 인수인 `rows`와 `columns`는 더 이상 필요하지 않습니다. 첫 번째 구현 예제의 Expose 처리도 다음과 같이 바꿔 주세요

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

Expose는 창의 내용을 재렌더링하라는 요청이며, 셀의 내용이 변경되었음을 나타내는 것은 아닙니다. 이 경우 `boxrig_terminal_invalidate()`를 사용하여 모든 셀을 재렌더링 대상으로 합니다. 그 외의 경우에는 데이터를 입력한 후 `draw_terminal()`을 호출함으로써 변경된 셀만 렌더링할 수 있습니다.

## 인터랙션 데이터의 투입

이로써 기본적인 터미널 렌더링 처리를 구현할 수 있었습니다. 다음은 사용자의 상호작용에 따른 정보를 boxrig에 투입하는 처리입니다.

> 현재는 "Hello boxrig!"를 자식 프로세스로부터의 의사 표준 출력으로 처리하고 있지만, 마찬가지로 자식 프로세스의 표준 입력으로 전송하는 동작을 의사적으로 구현할 필요가 있습니다. 그 구현은 다음 장에서 수행하기로 하고, 우선 사용자의 키 입력을 boxrig에 전달하는 부분을 구현합니다.

인터랙션 데이터의 예로 `boxrig_terminal_send_key()`를 보여줍니다. 이 함수는 키 입력 데이터가 발생한 경우에 호출해야 합니다

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event`는 키 입력 데이터의 정보를 구성하는 구조체입니다. 예를 들어, 다음과 같이 생성합니다

```c
//  키 입력 데이터 준비 (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // 일반 키
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // 키가 눌렸습니다
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Ctrl 키
    .text = "\x03",                         // 문자열로서의 키
    .text_length = 1,
};

// 키 입력 데이터를 투입
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event`는 단순한 ASCII 문자 데이터가 아니라, 수정자 키 등의 부가 정보를 포함합니다. 이를 통해 boxrig은 사용자가 조작하는 키보드의 상태를 세밀하게 판단할 수 있습니다.

마찬가지로, 다른 `boxrig_terminal_send_*()` 함수들도 다양한 사용자 상호작용에 대한 상세한 정보를 boxrig에 전달하여 터미널 동작을 구현하기 위한 계기로 사용합니다. 다시 말해, 이러한 함수 중 일부는 선택적으로 사용할 수 있으며, 호출되지 않은 함수에 해당하는 기능은 터미널에 반영되지 않는다는 것입니다.

예를 들어 `boxrig_terminal_send_mouse()`는 마우스 조작을 통한 상호작용을 구현하지만, 마우스 조작으로 이 함수를 호출하지 않으면 터미널은 마우스 조작에 반응하지 않게 됩니다.

아래에서는 사용자의 키 입력을 인식하여 `boxrig_terminal_send_key()`를 호출하고, boxrig에 키 입력 상호작용 데이터를 알립니다.

먼저, 다음 헤더와 함수를 `main()`보다 앞에 추가해 주세요. 여기서는 ASCII 문자를 입력하기 위한 기본적인 키보드 매핑을 대상으로 합니다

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

일반 문자 키는 `BOXRIG_KEY_NONE`과 문자 정보로 표현하고, Enter나 방향키는 `key`에 해당하는 값을 지정합니다. Ctrl+C의 경우에도 `codepoint`는 제어 코드로 변환하기 전의 `'c'`입니다. `text`에는 X11이 반환한 문자열을 저장하며, boxrig이 모디파이어 정보와 함께 송신 데이터를 생성합니다. 기준 배열 정보가 없으므로 `base_layout_codepoint`는 초기값인 0 그대로 둡니다.

`XLookupString()`는 Latin-1 문자열을 반환하므로, 이 예에서는 ASCII 이외의 문자를 받아들이지 않습니다. 또한, 모디파이어 할당은 Shift, Control, Caps Lock과 Mod1에 할당된 Alt를 가정합니다. 자세한 내용은 [Xlib 참조의 "Using Keyboard Utility Functions"와 "Using Latin-1 Keyboard Event Functions"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)를 참조하십시오.

다음으로, `main()`의 `XSelectInput()`를 대체하여 키가 눌린 이벤트도 받도록 합니다

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

이벤트 루프에서는 Expose 처리에 이어 `else if`로서 다음 처리를 추가하십시오. 원래 ClientMessage에 의한 종료 처리는 이 후에 이어집니다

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

지금까지는 키 입력으로부터 생성된 데이터가 boxrig의 출력 큐에 축적됩니다. boxrig이 자동으로 에코백하는 것은 아니므로, 이 코드만으로는 입력한 키의 문자가 터미널에 표시되지 않습니다.

출력 큐가 가득 차면 `BOXRIG_STATUS_WOULD_BLOCK`이 반환되며, 이 단계의 예제는 오류를 표시한 후 종료됩니다.

## 출력 데이터 전송

이전 장에서 키 입력을 boxrig에 전달할 수 있게 되었으므로, boxrig은 전송해야 할 출력 데이터를 준비할 수 있습니다.

출력 데이터는 `boxrig_terminal_output_peek()`를 통해 연속된 바이트 문자열로 참조합니다

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes`는 boxrig이 소유하며, 다음에 `terminal`의 상태가 변경될 때까지만 유효합니다. 전송 대상이 수신한 바이트 수를 `boxrig_terminal_output_consume()`에 전달하면, 그만큼 큐에서 제거됩니다

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

한 번에 모든 것을 전송하지 못한 경우에는 실제로 전송할 수 있었던 바이트 수만 제거하고, 나머지는 다음에 전송합니다. 이러한 방식을 통해 키 입력으로부터 생성된 데이터와 이스케이프 시퀀스에 대한 응답 데이터를 생성된 순서 그대로 전송할 수 있습니다.

여기서는 아직 실제 자식 프로세스를 시작하거나 관리하지 않았으므로, 전송해야 할 데이터는 단순히 (이 애플리케이션의) 표준 출력으로 출력하도록 하여 동작을 확인할 수 있도록 합니다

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

이 헤더와 함수를 `main()`보다 앞에 추가해 주세요. `write()`의 반환값은 쓸 수 있었던 바이트 수이며, 그만큼 출력 큐에서 소비합니다. 남은 데이터가 있을 경우, 다음 루프에서 다시 `boxrig_terminal_output_peek()`를 호출하여 전송합니다.

신호에 의한 중단인 `EINTR`은 재시도하고, 그 외의 쓰기 실패는 호출자에게 반환합니다. 자세한 내용은 [Linux man-pages의 `write()` 설명](https://man7.org/linux/man-pages/man2/write.2.html)을 참조하십시오.

이벤트 루프의 Expose, KeyPress, MappingNotify, ClientMessage 분기가 끝난 후에, `while (running)`의 끝에 다음 처리를 추가해 주세요

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

이제 키 입력으로 생성된 바이트 문자열이 매번 애플리케이션의 표준 출력으로 기록됩니다. 여기서는 문자열의 NUL 종료를 가정하지 않고, 제어 코드를 포함하여 획득한 바이트 문자열을 그대로 전송합니다.

boxrig의 창에는 계속해서 "Hello boxrig!"가 표시되며, 입력한 문자는 애플리케이션을 실행한 쪽의 터미널에 출력될 것입니다.

## 호스트 아이템 처리

지금까지 간단한 "Hello boxrig!"를 터미널에 표시하고, 입력한 키가 애플리케이션의 표준 출력에 표시되는 부분까지 구현했습니다.

이로써 boxrig을 사용한 최소한의 내부 구조를 구축할 수 있었습니다. 이후에는 터미널로서의 외형을 더욱 다듬어 나가겠습니다.

먼저, 지금까지 다루지 않았던 "호스트 아이템"을 처리하도록 합니다.

호스트 아이템이란 터미널에 표시되어야 하는 텍스트 문자 이외에 영향을 주기 위한 정보입니다. 다음에 몇 가지 예를 나타냅니다

| 종류 | 내용 |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | 벨 코드를 수신했습니다. 이는 일반적으로 터미널 머신에서 짧은 소리(벨 비프 등)를 발생시킵니다 |
| `BOXRIG_HOST_ITEM_TITLE` | 창이나 아이콘의 제목을 변경하는 정보를 수신했습니다 |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | 자식 프로세스의 현재 디렉터리를 나타내는 URI를 수신했습니다 |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | 클립보드에 데이터를 쓰는 요청을 수신했습니다 |

위 외에도 다양한 호스트 아이템 정보가 있습니다. 이러한 정보는 `boxrig_terminal_host_item_peek()`로 가져오며, `boxrig_terminal_host_item_consume()`로 가져온 정보는 큐에서 제거합니다. 이 일련의 절차는 데이터 전송 방식과 유사합니다.

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

`boxrig_host_item`에는 호스트 아이템의 정보가 저장됩니다. 다음에 내용을 나타냅니다 (일부 생략)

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

`BOXRIG_HOST_ITEM_BELL`에는 추가 정보나 판정 조건이 없으므로, `type`이 일치하는지만 확인하면 벨 소리를 울리는 타이밍으로 판단할 수 있습니다. 또한, 벨은 완료 알림을 필요로 하지 않으므로, 처리 후 큐에서 소비하면 절차가 완료됩니다.

여기서는 X11에서 벨 소리를 구동함으로써 구현하는 코드를 보여줍니다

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

이 함수를 `main()`보다 앞에 추가해 주세요.

- `XBell(display, 0)`은 X 서버에 설정된 기준 음량으로 벨을 울립니다. 자세한 내용은 [Xlib 참조의 `XBell()` 설명](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)을 참조하십시오.
- 여기서는 벨만 구현하고, 다른 종류는 소비한 후 무시합니다. 완료 알림이 필요한 요청에 대해서는 미지원으로 간주하여 완료를 알립니다.

동작을 확인하기 위해, `main()`의 수신 문자열을 다음과 같이 바꿉니다

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

마지막의 `\a`은 BEL 코드입니다. 이것이 `boxrig_terminal_feed()`에 투입됨으로써 벨의 호스트 아이템이 생성됩니다. 다음으로, 이벤트 루프의 `XNextEvent()` 바로 직전에 처리를 추가해 주세요

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

이로써 시작 시 "Hello boxrig!"가 표시되는 동시에, 벨을 한 번 울리라는 요청이 X 서버로 전송됩니다. BEL 코드는 표시되는 문자가 되지 않고 호스트 아이템으로 처리된다는 점을 확인할 수 있습니다.

## 터미널 크기 및 커서 제어

이전 장까지의 예에서는 터미널의 크기를 80칸 x 25행으로 미리 정해 두었습니다. 여기서는 터미널의 크기가 변경될 수 있다는 전제에 따른 구조로 개선하여, 커서를 표시하도록 하겠습니다.

> 실제로 창 크기에 따라 동적으로 조정하는 구현은 아직 수행하지 않았습니다.

boxrig은 이스케이프 시퀀스나 커서 이동 데이터, 그리고 더 기본적인 캐리지 리턴이나 라인 피드 같은 특수 코드 등을 처리하여, 커서가 존재해야 할 위치를 항상 제어하고 있습니다. 커서의 현재 상태는 호스트 아이템이 아니라 `boxrig_terminal_get_cursor()`를 통해 가져올 수 있습니다. 이 정보를 바탕으로 터미널 표시 위에 커서를 렌더링합니다.

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

획득하는 `boxrig_cursor_view`의 `row`와 `column`은 0부터 시작하는 셀의 위치를 나타냅니다. `visible`은 현재 커서를 표시해야 하는지 여부를 나타냅니다. 커서의 형태나 깜박임에 관한 정보도 있지만, 여기서는 깜박이지 않는 사각형 테두리로 렌더링합니다.

지금까지는 터미널의 크기를 고정적으로 80칸 x 25행으로 정해 두었습니다. 여기서 현재의 행 수와 칸 수를 가져오는 `boxrig_terminal_size()`를 사용하여, boxrig 내부에서 파악하고 있는 터미널 크기를 사용하도록 개선합니다.

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

boxrig은 특수 코드나 이스케이프 시퀀스 등의 영향으로 매우 세밀한 커서 이동 규칙을 적용할 수 있습니다. 커서 이동이 올바르게 작동하려면 터미널 크기를 항상 파악할 필요가 있기 때문에, boxrig의 정보를 바탕으로 구동시키는 편이 좋기 때문입니다.

커서의 렌더링은 `draw_terminal()`의 더티 영역 처리 루프가 끝난 후, 마지막 `XFlush()` 직전에 수행하는 것이 좋습니다. 이렇게 하면 셀의 렌더링으로 인해 커서가 지워지는 문제를 피할 수 있습니다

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

행과 열에 셀의 픽셀 크기를 곱함으로써, 문자와 동일한 좌표계에서 커서의 위치를 구합니다. `XDrawRectangle()`의 프레임은 오른쪽 끝과 아래쪽 끝을 포함하므로, 너비와 높이에서 1을 빼서 하나의 셀 안에 수용하고 있습니다. 자세한 내용은 [Xlib 참조의 "Drawing Single and Multiple Rectangles"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)를 참조하십시오.

현재의 boxrig은 커서를 이동하면 이동 전과 이동 후의 셀을 dirty 영역에 포함합니다. 이전 장까지의 렌더링 처리가 이전의 테두리를 지우고, 그 후 현재 위치에 테두리를 그리기 때문에, 애플리케이션 측에서 이전 커서 위치를 유지할 필요는 없습니다.

커서 이동을 반영하는 경우에도 수신 데이터를 `boxrig_terminal_feed()`에 투입한 후 `draw_terminal()`을 호출합니다. 제어 코드를 애플리케이션 측에서 해석하거나, 커서 위치를 직접 계산할 필요는 없습니다.

다음으로, 창 생성도 현재 터미널 크기를 기준으로 수행하도록 합니다. `main()`의 `window = XCreateSimpleWindow(...)` 부분을 다음과 같이 바꿔 주세요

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

이제 초기 설정의 `config.rows`와 `config.columns`를 변경하더라도, 창을 생성하는 코드를 변경할 필요는 없습니다. 문자와 커서의 렌더링 위치, 생성 시의 표시 영역은 동일한 터미널의 셀 수와 픽셀 크기를 기준으로 결정됩니다.

동작 확인을 위해, 예를 들어 수신 문자열을 다음과 같이 변경합니다

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

boxrig이 줄 바꿈과 백스페이스를 처리하면 두 번째 줄에 "Next lin!"이 표시됩니다. 바로 다음 셀인 1행 9열에 커서 테두리가 나타납니다. 행과 열 번호는 0부터 셉니다. 마지막 BEL에 대해서도 앞 장에서 구현한 벨 처리가 계속 동작합니다.

## 창 크기 변경에 따라 동기화하기

창의 크기를 변경한 경우, 일반적인 터미널 에뮬레이터에서는 터미널의 글꼴 크기를 변경하는 것이 아니라, 터미널의 줄 수를 늘리거나 줄입니다. 이 가이드의 애플리케이션에서도 이 동작을 재현하는 것을 고려합니다.

> 반대로, 글꼴 크기를 변경하도록 하는 방안도 구현은 가능합니다.

창 크기 변경 시에는 창 시스템이 정한 표시 영역, boxrig의 셀 수, 실제로 렌더링할 내용을 일치시켜야 합니다. 표시 영역을 셀 단위로 환산한 결과로부터 창 크기를 다시 요청하면, 사용자의 조작과 애플리케이션의 요청이 충돌하여 크기가 왔다 갔다 할 수 있습니다.

작동 환경에 따라 크기가 확정되는 위치와 렌더링 타이밍도 달라집니다. 아마도 이것은 당신이 생각하는 것보다 복잡하기 때문에, 다른 환경에서의 차이도 여기에 함께 기재해 둡니다

| 환경 | 주의사항 |
| :--- | :--- |
| X11 | 윈도우 매니저가 확정한 내부 크기를 `ConfigureNotify`로 받습니다. 셀 너비에 미치지 못하는 잉여 픽셀도 있을 수 있으므로, 실제 크기를 받아들여 렌더링합니다 |
| GTK 3 | 위젯에 대한 영역 할당과 렌더링 알림은 별도로 진행됩니다. 할당 변경 후 렌더링 대기를 시작하면 이미 끝난 렌더링을 놓쳐 콘텐츠 업데이트가 지연될 수 있습니다 |
| GTK 4 | GTK 3에 있던 geometry hints나 `gtk_window_resize()`가 제거되어 있다. 할당된 크기를 매번 셀 단위로 보정하려고 하면, 크기 변경 요청의 순환을 만들기 쉽다 |
| Win32 | 대화형 이동·크기 변경에서는 전용 모달 메시지 루프로 들어간다. 일반 이벤트 루프만으로 업데이트를 맡기면 조작 중인 렌더링이 지연되며, 별 경로에서 오는 크기 변경 요청과도 충돌할 수 있다 |

> 본래 셀이 차지하는 크기가 사용하는 글꼴의 크기(픽셀)에 영향을 받는다는 점에 유의하시기 바랍니다. 이 가이드에서는 사용하는 글꼴이 1종류로 제한되어 있고, 글꼴이 등폭(fixed-pitch)이며, 표시 시 글꼴 크기를 변경하지 않는다는 전제를 두고 있습니다.

이 가이드에서는 `ConfigureNotify`에서 받은 내부 너비와 높이를 고정 글꼴 셀 크기로 나누어 행 수와 자릿수를 구합니다. 소수점 이하는 버리고, 남는 부분은 창의 배경으로 처리합니다. 그 셀 수를 `boxrig_terminal_resize()`에 전달하여 변경된 셀과 커서를 렌더링합니다. 이 알림을 받고 `XResizeWindow()`를 호출하는 처리를 만들지 않음으로써, 크기 변경 요청의 루프를 방지합니다.

`boxrig_terminal_resize()`는 행 수와 문자 수를 변경하는 공개 API입니다

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

행 수와 자릿수는 둘 다 1 이상으로 지정합니다. 일반적으로 화면의 문자열은 줄 바꿈과 줄 바꿈 반복 정보를 기반으로 재배치되므로, 변경 전 셀의 뷰는 크기 조정 후까지 유지하지 않습니다. 실패한 경우에는 오류를 반환하며, 이 예에서는 렌더링을 계속하지 않고 종료합니다.

다음 함수를 `main()`보다 앞에 추가해 주세요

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

셀 수가 변경된 경우에만 core를 리사이즈하지만, 재렌더링은 셀 수가 같은 경우에도 수행합니다. 오른쪽 끝과 아래쪽 끝의 여분 부분을 제거함으로써, 축소 전의 문자가 셀의 바깥쪽에 남는 것도 방지합니다. 창이 하나의 셀보다 작은 경우에는 core의 셀 수를 1 이상으로 유지하고, 화면에 들어가지 않는 부분은 X11의 클리핑에 맡깁니다.

다음으로, `main()`의 `XSelectInput()`를 다음으로 바꿔 주세요

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

`StructureNotifyMask`를 추가하면 대상 창의 `ConfigureNotify`를 받을 수 있습니다. 이벤트 루프에는 ClientMessage의 종료 처리보다 앞에 다음 분기를 추가합니다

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

다른 창의 알림이나 양의 크기를 가지지 않는 알림은 채택하지 않으며, core의 변경이 성공한 후에 렌더링합니다. `ConfigureNotify`는 창 이동 시에도 발생하므로, 셀 수가 같다면 재배치를 생략할 수 있다는 점도 도움이 됩니다. 내부 크기와 알림 내용의 자세한 사항은 [Xlib 참조의 "ConfigureNotify Events"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)를 참조하십시오.

실행한 창을 넓히거나 좁히면, 문자 줄바꿈과 커서 위치가 새로운 줄 수와 자릿수에 맞춰지도록 될 것입니다.

> 참고로, GTK나 Win32용의 본격적인 렌더링 동기화, DPI 변경, 글꼴 크기 변경 등은 boxrig UI의 구현을 참조하는 것이 좋겠습니다.

## 자식 프로세스와 연결하기

boxrig core는 완전히 독립적인 라이브러리입니다. 터미널의 표시나 사용자 입력뿐만 아니라, 터미널로의 입출력을 수행하는 대상을 자식 프로세스로 한정하지 않는다는 점은 지금까지의 구현에서도 이해할 수 있을 것이라 생각합니다.

예를 들어, 직접적인 TCP 소켓 연결에 대해 데이터의 송수신을 수행하거나, 시리얼과 같은 장치에 결합시키는 것도 가능합니다.

여기서는 마침내 자식 프로세스와 연결하여 터미널 에뮬레이터로 사용할 수 있음을 확인합니다.

> 자식 프로세스와의 연결은 이 가이드의 목적은 아니지만, 다음 장의 설명에 필요하므로 여기에서 제시합니다.

POSIX 환경에서는 자식 프로세스와의 연결에 Pty(가상 터미널, pseudo terminal)를 사용합니다. Pty는 애플리케이션이 읽기/쓰기를 수행하는 마스터 측과, 자식 프로세스에서 터미널로 보이는 슬레이브 측의 조합입니다. 자식 프로세스의 표준 입력·표준 출력·표준 오류를 슬레이브 측에 연결하면, 마스터 측을 통해 양방향으로 데이터를 교환할 수 있습니다. 일반적인 파이프와 달리, 자식 프로세스는 터미널로서의 입력 처리나 크기 취득도 이용할 수 있습니다.
자세한 내용은 [Linux man-pages의PTY 설명](https://man7.org/linux/man-pages/man7/pty.7.html)을 참조하십시오.

```mermaid
flowchart LR
    key["X11 키 입력"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"출력 데이터"| session["세션 송수신"]
    session -->|"마스터에 쓰기"| pty[PTY]
    pty -->|"슬레이브에서 읽기<br/>표준 입력"| child["자식 프로세스"]
    child -->|"슬레이브에 쓰기<br/>표준 출력 및 표준 오류"| pty
    pty -->|"마스터에서 읽기"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"셀과 다시 그릴 영역"| draw["X11 렌더링"]
    core -->|"호스트 이벤트 및 요청"| host["벨 등 이벤트 처리"]
```

이 예에서는 `/bin/sh -i`을 실행합니다. 연결 부분을 작게 하기 위해, boxrig의 공개 라이브러리인 `libboxrig-posix`와 `libboxrig-session`을 사용합니다. 이들은 core와는 별개의 라이브러리이며, PTY의 실행과 비블로킹 I/O를 담당합니다. `boxrig_session_dispatch()`는 PTY에서 수신한 바이트 문자열을 core로 넘기고, core의 출력 데이터를 PTY로 전송합니다.
투입하지 못한 입력을 보유하고, 부분 쓰기로 전송할 수 있었던 만큼만 출력 큐에서 소비하는 처리도 이 함수가 수행합니다.

먼저, 소스 파일의 모든 `#include` 앞에 다음 정의를 추가하십시오. POSIX API 선언을 활성화하기 위한 정의입니다

```c
#define _POSIX_C_SOURCE 200809L
```

헤더도 추가합니다

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

`main()`의 고정 문자열 `message`와, 그 투입량을 받는 `consumed`는 더 이상 필요하지 않으므로 삭제합니다. 지금까지의 `boxrig_terminal_create()`와 `boxrig_terminal_feed()`를 통합한 초기화 처리를 다음으로 바꿔 주세요

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

`main()`의 다른 리소스 변수와 같은 위치에, NULL로 초기화한 변수를 추가합니다. 중간에 초기화에 실패하더라도 기존의 `cleanup`에서 해제할 수 있도록 합니다

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

X11 창을 생성한 후, 이벤트 루프 바로 직전에 다음을 추가합니다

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

`boxrig_posix_pty_spawn()`는 PTY와 자식 프로세스를 생성하고, 마스터 측을 비블로킹으로 설정합니다. 초기 크기에는 core의 행 수와 문자 수를 전달합니다. 자식 프로세스의 `TERM`은 이 예제가 다루는 표시 기능에 맞춰 `dumb`으로 설정되어 있습니다. 세션은 `terminal`과 `pty`를 차용하므로, 이들을 세션보다 먼저 해제해서는 안 됩니다.

다음으로, 표준 출력에 쓰고 있던 `flush_terminal_output()`와 이벤트 루프 말미의 호출을 삭제해 주세요. 전송은 세션에서 담당하게 됩니다.

지금까지의 `XNextEvent()`는 X11 이벤트가 도착할 때까지 대기하고 있었습니다. 자식 프로세스의 출력만 도착한 경우에도 처리하기 위해, X11 연결과 PTY를 `poll()`로 함께 대기하도록 변경합니다. `while (running)`의 시작부터 `XNextEvent()`까지를 다음으로 바꿔 주세요. 그 이후의 Expose,KeyPress,MappingNotify,ConfigureNotify,ClientMessage 분기와, 루프를 닫는 괄호는 그대로 사용합니다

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

`ready`는 바로 이전 대기에서 읽기/쓰기가 가능해졌음을 다음 루프에서 세션에 전달합니다. 쓰기를 기다리는 것은 출력 큐에 데이터가 있는 경우에만 합니다. 수신 데이터가 core에서 멈춘 경우에는 호스트 아이템의 소비나 전송으로 여유 공간이 생긴 뒤에 재시도합니다. 여유 공간이 생기지 않은 경우에는 PTY의 쓰기 가능 알림을 기다려 동일한 입력을 반복함으로써 CPU를 점유하는 것을 방지합니다. 세션은 한 번에 처리하는 수신량에도 상한을 두고 있으므로, 연속된 자식 프로세스의 출력이 있더라도 X11 이벤트를 처리할 수 있습니다.

또한, Xlib 내부에 이벤트가 남아 있는 경우 대기하지 않으며, `XPending()`가 0이면 `XNextEvent()`를 호출하지 않습니다. 대기와 이벤트 큐에 대한 자세한 내용은 [Linux man-pages의 `poll()` 설명](https://man7.org/linux/man-pages/man2/poll.2.html)과 [Xlib 참조의 "Event Queue Management"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html)를 참조하십시오.

`cleanup:` 바로 뒤에 다음 해제 처리를 추가합니다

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

이 예제는 종료 시 직접적인 자식 프로세스를 중지하고, 종료 상태를 수집한 후에 PTY를 해제합니다. `kill()`의 대상과 신호에 대한 자세한 내용은 [Linux man-pages의 설명](https://man7.org/linux/man-pages/man2/kill.2.html)을 참조하십시오. 그 후에는 기존의 X11 리소스와 core의 해제 처리가 이어집니다.

Makefile에서는 `LIBBOXRIG`의 정의와 해당 아카이브를 생성하는 룰을 다음으로 바꿔 주세요. Linux에서 PTY를 사용하기 위한 `-lutil`도 추가합니다

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

기존의 `hello-boxrig` 링크 규칙은 이 변수를 그대로 사용할 수 있습니다. 빌드하여 실행하면 창에 셸 프롬프트가 표시됩니다. `printf 'Hello boxrig!\n'`을 입력하고 Enter를 누르면 자식 프로세스의 출력이 표시되며, `exit`로 창도 종료됩니다. 창을 닫는 조작으로도 종료할 수 있습니다.

## 자식 프로세스에 터미널 크기를 알리기

boxrig이 내부에서 터미널 크기를 관리하고 있다는 점은 이전 장에서 설명했습니다. 여기서는 그 정보를 사용하여 자식 프로세스의 Pty에 터미널 크기를 알릴 수 있도록 하고, 자식 프로세스가 창 변경을 따라갈 수 있도록 합니다.

PTY에는 core와는 별도로 행 수와 자릿수가 기록되어 있습니다. core를 리사이즈해도 Pty의 크기는 변하지 않으므로, 동일한 행 수와 자릿수를 Pty에도 설정할 필요가 있습니다. 자식 프로세스는 이 크기를 가져와 프롬프트 배치나 화면 재그리기에 사용할 수 있습니다.

POSIX 연결 라이브러리의 `boxrig_posix_pty_resize()`는 PTY에 크기를 설정하는 공개 API입니다

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

Linux에서는 이 함수가 `ioctl(TIOCSWINSZ)`를 사용합니다. PTY의 크기가 변경되면 커널이 해당 터미널의 포어그라운드 프로세스 그룹에 `SIGWINCH`를 보냅니다. 따라서 애플리케이션에서 자식 프로세스로 별도로 신호를 보낼 필요는 없습니다. 자세한 내용은 [Linux man-pages의 `TIOCSWINSZ` 설명](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html)을 참조하십시오.
실제로 재렌더링할지 여부는 자식 프로세스에 달려 있으며, 모든 프로그램이 크기 변경에 반응하는 것은 아닙니다.

이전 장에서 생성한 `resize_terminal()`의 인수에 PTY를 추가해 주세요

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

해당 함수 내에서 core의 현재 크기를 가져와 리사이즈하는 부분을 다음으로 바꿉니다

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

`boxrig_terminal_size()`에서 현재 크기와 비교하고, 변경이 있는 경우에만 core와PTY를 업데이트합니다.PTY에 전달하는 값은 픽셀 크기가 아니라, core에 채택한 행 수와 문자 수입니다. 어느 쪽이라도 실패하면, 기존의 호출자 에러 처리로 종료됩니다. core와PTY의 변경은 일괄적으로 취소할 수 없으므로, 크기가 일치하지 않은 채로 처리를 계속하지 않습니다.

ConfigureNotify 분기에서는 `resize_terminal()` 호출에도 `pty`를 추가합니다. 이전 장의 `draw_terminal()` 호출과 오류 처리는 그대로 사용하십시오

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

실행된 셸에서 `stty size`을 실행하면 PTY에 기록된 행 수와 자릿수가 표시됩니다. 창의 크기를 조정한 후 다시 실행하여, 해당 값이 표시 영역의 셀 수를 따라가는지 확인하십시오.

`stty size`을 통한 확인에서는 자식 프로세스의 재렌더링 기능에 의존하지 않고 크기 통지 결과를 확인할 수 있습니다. 셸이 크기 변경에 따라 표시를 업데이트할지 여부는 해당 셸이나 줄 편집 기능의 구현에 따라 결정됩니다.

`vim`과 같이 화면 전체를 사용하는 프로그램을 실행하는 경우, 환경 변수 `TERM`에 터미널이 지원하는 화면 제어 기능을 나타내는 식별자를 설정해 주십시오. 이 예에서는 자식 프로세스를 시작하는 `boxrig_posix_pty_spawn()`의 두 번째 인수를 `"dumb"`에서 `"xterm"`으로 변경합니다. 이 인수는 자식 프로세스의 `TERM`에 설정되며, 셸에서 시작한 Vim에도 계승됩니다.
`xterm`은 [core의 호환성 프로필](../compatibility.md)의 대상이지만, 이 예의 렌더링 처리는 계속해서 ASCII 문자와 단순한 커서 표시로 제한됩니다.

`TERM`은 Vim이 커서 이동이나 화면 지우기 등에 사용하는 제어 시퀀스를 terminfo 등에서 가져오기 위한 정보입니다. 크기 변경 알림은 앞서 언급한 PTY의 업데이트와 `SIGWINCH`에 의해 이루어집니다. Vim은 이 알림을 받아 새로운 줄 수와 문자 수를 가져오고, 표시 영역에 맞춰 화면을 업데이트합니다. 자세한 내용은 [Vim의 터미널 정보 설명](https://github.com/vim/vim/blob/master/runtime/doc/term.txt)과 [Unix용 크기 변경 처리](https://github.com/vim/vim/blob/master/src/os_unix.c)를 참조하십시오.

> `vim`과 같은 본격적인 CLI 애플리케이션에는 다른 제어 코드나 이스케이프 시퀀스도 지원해야 한다는 점에 유의하십시오. 이러한 것들을 구현하려면, 누락된 호스트 아이템 처리를 충족하는 것부터 시작하는 것이 좋겠습니다.

## 추가적인 개선

지금까지의 구현으로, 자식 프로세스의 출력을 boxrig에 넣고, 키 입력으로부터 생성된 데이터를 자식 프로세스로 전송하는 터미널이 완성되었습니다. 창 크기 변경도 core의 표시 영역과 자식 프로세스의 Pty에 반영됩니다.

이상으로 이 가이드의 설명은 완료됩니다. 수고하셨습니다.

더 나은 개선에 도전하려면 다음과 같은 과제가 있습니다. 귀하가 필요로 하는 기능을 점진적으로 구현하는 것이 좋겠습니다.

| 기능 | 구현 개요 |
| :--- | :--- |
| 유니코드 문자 표시 | 길이가 지정된 UTF-8 문자열을 처리하는 렌더러로, ASCII 문자 하나만 렌더링하는 처리를 대체한다. 결합 문자, 전각 문자, 글꼴 대체도 처리하며, `column_width`와 `continuation`을 고려하여 동일한 문자를 중복 렌더링하지 않도록 한다 |
| 색상과 문자 장식 | 셀의 `foreground`, `background`, `attributes` 등을 렌더링에 반영한다. 인덱스 색상은 팔레트로, 기본 색상은 dynamic color의 가져오기 API로 해결하며, 먼저 배경색과 문자색부터 단계적으로 대응한다 |
| 키 입력과 IME | 키맵에서 문자 정보와 수정자를 가져오며, 현재 예제에서 생략한 키, 반복, 릴리스도 처리한다. IME가 확정한 UTF-8 문자열을 전달하고, 편집 중인 문자열과 후보의 표시 위치도 관리한다 |
| 마우스와 포커스 | 창의 이벤트를 셀 좌표나 포커스 상태로 변환하여 `boxrig_terminal_send_mouse()` 및 `boxrig_terminal_send_focus()`에 전달한다. 포커스나 마우스의 보고 데이터는 자식 프로세스가 활성화한 모드에 따라 생성된다 |
| 스크롤 백 | `boxrig_terminal_scrollback_rows()`에서 유지된 행 수를 가져와 휠이나 스크롤 바 조작을 `boxrig_terminal_set_viewport_offset()`에 반영한다. 표시 영역이 변경된 후 셀을 재렌더링한다 |
| 선택·복사·붙여넣기 | 마우스를 통한 문자열 선택과 클립보드 연동을 추가합니다. 붙여넣기는 `boxrig_terminal_send_paste()`의 시작·데이터·종료 절차를 통해 수행합니다. 선택 영역이나 문자열을 가져오는 데에는 [boxrig UI 가이드](./step-by-step-ui.md)의 공개 API도 사용할 수 있습니다 |
| 벨 이외의 호스트 아이템 | 먼저 제목 변경을 구현하고, 그 후 클립보드나 알림 등으로 대응을 확장한다. 페이로드는 길이와 유효 기간을 준수하여 사용하며, `request_id`가 0이 아닌 요청은 소비 후 `boxrig_terminal_complete_host_request()`로 한 번만 완료를 알린다 |
| 커서의 형태와 깜박임 | `boxrig_cursor_view.shape`에 따라 블록, 밑줄, 세로막대를 구분하여 렌더링한다. `blinking`이 활성화된 경우 이벤트 루프에서 표시를 전환하며, 커서를 제거할 때는 아래에 있는 셀의 표시를 복원한다 |
| 보유 이미지와 렌더링 타이밍 | 창과는 별도로 렌더링 결과를 보유하고, Expose에서는 보유 이미지를 다시 표시한다. `boxrig_terminal_synchronized_output()`가 활성화된 동안에는 dirty 영역을 소비하지 않고 이전 표시를 유지하며, 수신 데이터나 호스트 아이템 처리는 계속한다 |

또한, `boxrig_term` 샘플 코드는 boxrig core를 사용하여 포괄적으로 구현한 예이며, 이 가이드에서 구현한 기능보다 더 복잡한 기능을 구현하고 있습니다. 가이드를 이해한 후 참조한다면, 이해를 더욱 깊게 할 수 있을 것입니다.

---

## 부록 — 완성된 간이 터미널

지금까지의 변경 사항을 모두 구현한 소스 코드는 [simple_core_term.c](../../ja/step-by-step/simple_core_term.c)입니다. 소스와 같은 디렉터리의 [Makefile](../../ja/step-by-step/Makefile)에서 빌드할 수 있습니다.

리포지토리 루트에서 다음을 실행하십시오

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
