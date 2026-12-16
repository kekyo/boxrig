# 간이 터미널 애플리케이션 구현하기 (UI)

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · [Español](../../es/step-by-step/step-by-step-ui.md) · [Français](../../fr/step-by-step/step-by-step-ui.md) · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · 한국어 · [Português](../../pt/step-by-step/step-by-step-ui.md) · [Русский](../../ru/step-by-step/step-by-step-ui.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

boxrig UI 라이브러리를 사용하면 소량의 코드만 추가하면 터미널 애플리케이션을 구현할 수 있습니다. boxrig에는 더 낮은 수준의 데이터 처리를 수행하는 라이브러리로서 boxrig core가 있습니다. 아래에 차이점을 간단히 나타냅니다

- boxrig core는 바이트 시퀀스를 분석하고 해석하는 라이브러리입니다. 특정 환경이나 외부 구성 요소에 의존하지 않아 boxrig이 기본으로 지원하지 않는 장치나 환경에서도 재사용할 수 있습니다. 디스플레이 장치 제어, 입력 처리, 장치를 거쳐 가는 텍스트 조작은 애플리케이션에서 직접 구현해야 합니다.
- boxrig UI는 boxrig core를 바탕으로 특정 입출력 장치에 화면을 그리거나 입력을 받는 라이브러리입니다. API를 사용하면 적은 코드로 X11 위젯이나 Win32 컨트롤을 제어해 애플리케이션에 터미널을 쉽게 추가할 수 있습니다.

이 가이드는 boxrig UI의 공개 API를 통해 X11 환경에서 동작하는 터미널 애플리케이션을 단계적으로 구현하기 위한 학습 자료입니다. 또한 Wayland, OpenGL, Win32 (GDI), Direct 2D/3D 등에서 사용하는 경우의 개요도 기재되어 있습니다.

boxrig UI는 일반적인 개발자를 위해 설계되었으며, 매우 세밀한 제어를 적용하고자 하는 경우나, boxrig UI가 지원하지 않는 완전히 다른 환경에 터미널을 구현하고자 하는 개발자에게는 적합하지 않습니다. 그러한 경우에는 [boxrig core용 가이드](./step-by-step-core.md)를 먼저 확인하시기를 권장합니다.

대상은 C 언어(C99)를 이해하는 개발자입니다.

---

## boxrig UI의 기초와 전체 데이터 흐름

boxrig UI는 boxrig core와 연동하여, boxrig core가 해석한 문자 및 그 장식을 렌더링하고, 윈도우 시스템으로부터 받은 키 입력 등을 boxrig core에 전달하기 위한 추상 모델과 컴포넌트를 공개합니다.

boxrig core용 가이드에서는 문자 표시 단위인 셀을 하나씩 가져와 렌더링하는 절차를 보여 주었지만, boxrig UI에서는 그 처리를 직접 구현할 필요가 없습니다.

먼저, 다음의 세 개 구조체의 역할을 파악해 주십시오

| 구조체 | 역할 |
| :--- | :--- |
| `boxrig_terminal` | boxrig core 그 자체로, 터미널의 논리적 상태를 관리합니다. 수신 데이터를 해석하고, 문자나 장식, 커서 등을 유지합니다 |
| `boxrig_ui_model` | boxrig 사용자 인터페이스의 논리적 상태를 관리합니다. 터미널과 boxrig UI를 연결하고, 터미널의 변경을 연결된 뷰에 전달합니다 |
| `boxrig_x11_terminal_component` | X11용 boxrig UI 컴포넌트입니다. 자식 창을 가지며, 문자 렌더링과 키 입력, 마우스 조작, IME 등을 처리합니다. 그 외에도 Wayland/OpenGL/Win32 등 플랫폼별로 특화된 컴포넌트가 몇 개 준비되어 있습니다 |

이들은 불투명한 구조체이며, 생성 함수와 조작 함수를 사용하여 관리합니다. 이 가이드에서는 터미널, UI 모델, 컴포넌트를 각각 하나씩만 생성합니다.

boxrig UI 컴포넌트는 사용자가 생성한 부모 창 안에 배치합니다. 부모 창의 생성, 이벤트 루프, 자식 프로세스의 시작 및 통신은 애플리케이션 측에서 구현해야 합니다. 아래에 간단한 모식도를 나타냅니다

```mermaid
flowchart LR
    child["자식 프로세스"] -->|"수신 데이터"| session["통신 처리<br/>직접 연결"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"문자 및 스타일 변경"| model["boxrig UI 모델"]
    model -->|"변경 사항 동기화"| component["boxrig UI 컴포넌트"]
    component -->|"렌더링"| window["X11 자식 창"]
    events["X11 이벤트 루프<br/>직접 구현"] -->|"이벤트 전달"| component
    component -->|"키 입력 등"| terminal
    terminal -->|"출력 데이터"| session
    session -->|"송신 데이터"| child
    terminal -->|"호스트 이벤트 및 요청"| host["터미널 제어<br/>직접 구현"]
```

### 터미널과 boxrig UI를 연결하는

터미널은 boxrig core의 `boxrig_terminal_create()`로 생성합니다. 이어서, 터미널에 대응하는 UI 모델을 생성합니다

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

UI 모델은 터미널을 참조하지만, 터미널을 폐기하지는 않습니다. UI 모델을 사용하기를 마칠 때까지 터미널을 유지해야 합니다.

다음으로, X11용 boxrig UI 컴포넌트를 생성합니다

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

이 함수는 지정된 부모 창 내에 컴포넌트 전용의 자식 창을 생성합니다. 렌더러, 글꼴, 입력 처리도 동시에 준비됩니다. 부모 창이나 UI 모델은 참조만 하므로, 컴포넌트를 폐기할 때까지 유지해 주십시오.

### 수신 데이터 표시

수신 데이터는 boxrig core의 `boxrig_terminal_feed()`에 투입합니다. 터미널의 내용이 변경되면, 다음 순서로 boxrig UI에 표시를 업데이트하게 합니다

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

`boxrig_ui_model_synchronize()`는 터미널에서 발생한 변경을 UI 모델에 연결된 뷰로 배포합니다. `boxrig_x11_terminal_component_frame()`는 그 변경을 바탕으로 렌더링합니다. 둘 다 애플리케이션 측에서 호출하는 함수이며, 데이터를 투입했을 뿐으로 자동으로 렌더링되는 것은 아닙니다.

> 위젯이나 컨트롤처럼 배치만 해도 동작하는 컴포넌트가 아닌 이유는, 호스트하는 애플리케이션 측의 렌더링 상황에 맞춰 커스터마이즈할 여지를 남겨두기 위해서입니다. 다만, 그 수고는 최소화되도록 설계되어 있습니다.

이후에는 이 호출을 중심으로 필요한 처리를 순차적으로 추가해 나갑니다.

## 첫 번째 버전의 구현

먼저, 80자리 x 25행의 창에 고정 문자열 `"Hello boxrig UI!"`을 표시합니다.

이 예에서는 터미널의 셀 크기로부터 부모 창의 초기 크기를 결정하고, 부모의 할당을 컴포넌트에 전달하며, 그 결과인 행 수와 자릿수를 터미널에 반영합니다. 이 순서에 의해 부모 창, 컴포넌트, 터미널이 동일한 그리드를 사용합니다.

폰트는 boxrig UI가 준비하므로, X11 폰트를 직접 로드할 필요는 없습니다. `boxrig_x11_terminal_component_get_effective_metrics()`는 실제로 사용되는 하나의 셀의 너비와 높이를 반환하며, 이 예에서는 80자 25행에 해당하는 상위 창의 크기를 결정합니다.

`boxrig_x11_terminal_component_allocate()`는 부모 창 내에서 컴포넌트의 위치와 크기를 지정합니다. 여기서는 부모의 전체 영역에 배치하므로 원점은 `0, 0`입니다. `BOXRIG_UI_WINDOW_EMBEDDED`는 컴포넌트의 크기를 부모의 할당에 따르게 함을 나타냅니다.

이 예에서는 초기 크기 계산을 간단히 하기 위해 스크롤바를 표시하지 않습니다. `scrollbar_presentation` 지정을 생략하면 기본적으로 컴포넌트 전용 스크롤바가 추가됩니다.

`apply_grid_resize()`는 컴포넌트가 결정한 행 수·칸 수를 터미널에 반영하는 처리입니다. 렌더링을 시작하기 전에 이 처리를 마쳐야 합니다. 크기 변경 장에서 자세히 설명하겠습니다.

다음 코드를 `hello_ui_term.c`로 저장해 주세요.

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

### 빌드하여 실행하기

이 예제는 boxrig UI의 X11용 라이브러리, 플랫폼 공통의 boxrig UI 라이브러리, boxrig core 라이브러리를 사용합니다. X11용 개발 패키지와 Pango, Cairo, Fontconfig, D-Bus, `pkg-config`가 필요합니다. 리포지토리 전체의 빌드 환경에 대해서는, [README](../../../README_ko.md)를 참조하십시오.

다음 `Makefile`을 코드와 같은 디렉터리에 저장하십시오. 이미 존재하는 완성판용 Makefile을 유지하고 싶은 경우에는 다른 디렉터리에 두 파일을 저장하고, `BOXRIG_ROOT`에 boxrig 리포지토리의 절대 경로를 지정하십시오.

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

다음에서 빌드와 실행을 수행합니다

```sh
make
./hello_ui_term
```

다른 디렉터리에 저장한 경우에는, 예를 들어 다음과 같이 빌드합니다

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

창에 `Hello boxrig UI!`이 표시되고, 닫기 조작으로 종료되면 성공입니다. 상위 창을 닫는 조작은 애플리케이션이 처리하며, 문자 렌더링에 필요한 Expose 이벤트는 boxrig UI가 처리합니다.

### 리소스를 폐기하는 순서

첫 번째 코드에서는 컴포넌트, UI 모델, 터미널, 부모 창, X11 연결의 순서로 해제하고 있습니다. 이는 컴포넌트가 UI 모델과 부모 창, X11 연결을 참조하고, UI 모델이 터미널을 참조하기 때문입니다.

컴포넌트를 소멸시키면 그 자식 창과 렌더러도 소멸됩니다. 자식 창은 애플리케이션 측에서 중첩하여 소멸시킬 필요가 없습니다. 부모 창과 X11 연결은 애플리케이션이 소유하므로, 마지막에 직접 소멸시킵니다.

## 효율적으로 셀을 렌더링하기

첫 번째 코드는 렌더링할 때 `boxrig_ui_model_synchronize()`와 `boxrig_x11_terminal_component_frame()`를 호출하고 있습니다. 이것만으로도 boxrig UI는 변경된 셀을 중심으로 표시를 업데이트합니다. core용 가이드에서 구현한 더티 영역 획득이나 셀별 렌더링은 필요하지 않습니다.

또한, 문자의 색상이나 배경색, 커서, 다중 바이트 문자 등도 boxrig UI가 렌더링합니다. 첫 번째 코드의 `message`를 예를 들어 다음과 같이 변경해 보세요

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

빌드하여 실행하면 줄을 나누어 빨간색 문자와 굵은 글씨가 표시됩니다. `\033`은 ESC를 나타내며, 뒤따르는 이스케이프 시퀀스는 boxrig core가 해석합니다. 해석 결과를 boxrig UI가 렌더링하므로, 애플리케이션 측에서 장식을 위한 코드를 추가할 필요는 없습니다.

> boxrig UI를 사용하는 동안에는 애플리케이션 측에서 boxrig core의 dirty 영역을 소비하지 마십시오. `boxrig_ui_model_synchronize()`가 dirty 영역을 가져와 컴포넌트에 전달합니다.

`boxrig_x11_terminal_component_frame()`는 대기를 수행하지 않고 한 번분의 렌더링 처리를 진행합니다. 반환된 `frame.additional_dispatch`가 true이면 다음 처리에서 진행할 작업이 남아 있으므로, 이벤트를 기다리지 않고 다시 프레임을 실행합니다.

`frame.frame_pending` 역시 미완료된 작업을 나타내지만, 크기 변경 완료나 X11 이벤트를 기다리는 경우도 포함합니다. 이것만 보고 루프를 반복하면, 기다려야 할 상황에서도 처리를 계속 실행하게 됩니다. 첫 번째 코드에서는 `additional_dispatch`를 사용하여 재실행 여부를 판단하고 있습니다.

## 인터랙션 데이터의 투입

core용 가이드에서는 X11 키 입력을 boxrig core의 키 이벤트로 변환하여 `boxrig_terminal_send_key()` 등을 통해 입력했습니다. boxrig UI에서는 X11 이벤트를 컴포넌트에 전달하기만 하면 해당 변환이 이루어집니다.

첫 번째 코드에는 이미 다음 처리가 포함되어 있습니다

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

컴포넌트는 키 입력, 마우스 조작, 포커스 이동, IME, 선택 및 렌더링과 관련된 이벤트를 처리합니다. 반환 값을 통해 컴포넌트가 해당 이벤트를 처리했는지 여부를 판단할 수 있습니다

| 반환값 | 의미 |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | 컴포넌트가 처리했습니다 |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | 상위 창 등 컴포넌트 외부와 관련된 이벤트입니다. 애플리케이션 측에서 처리합니다 |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | 출력 데이터를 보유할 여유 공간이 부족합니다. 동일한 이벤트를 보유한 후, 여유 공간이 생기면 다시 시도합니다 |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | 처리에 실패했습니다 |

이벤트는 대상 창을 애플리케이션 측에서 필터링하지 말고, 모두 컴포넌트에 전달해 주십시오. IME 통신에서는 입력용 하위 창 이외를 대상으로 하는 이벤트도 사용되기 때문입니다. 상위 창의 종료 조작 등은 `UNRELATED`로 반환되므로, 그 후에 처리할 수 있습니다.

첫 번째 코드는 부모로 포커스가 이동했을 때, `boxrig_x11_terminal_component_request_focus()`를 통해 컴포넌트에 포커스를 전달하고 있습니다. 이로써 자식 창이 키 입력을 받을 수 있습니다. 로캘 설정을 컴포넌트 생성 전에 수행하는 것도 IME를 위한 준비입니다.

단, 이 단계에서는 자식 프로세스가 없습니다. 키 입력은 출력 데이터가 되지만, 그 데이터를 표시 내용으로 투입하지 않기 때문에 문자를 입력해도 창에는 표시되지 않습니다. 다음 장에서는 생성된 출력 데이터를 확인합니다.

첫 번째 코드에서는 `BLOCKED`도 종료 조건으로 하고 있습니다. 자식 프로세스와 연결하는 부분에서, 종료하지 않고 동일한 이벤트를 재시도하도록 변경합니다.

## 출력 데이터 전송

boxrig UI는 키 입력을 boxrig core로 전달하지만, 생성된 출력 데이터의 전송 대상은 정하지 않습니다. 출력 데이터는 애플리케이션 측에서 수신하여 자식 프로세스 등으로 전송해야 합니다. 터미널로부터의 요청에 대한 응답도 동일한 출력 데이터에 포함됩니다.

아직 자식 프로세스가 없으므로, 여기서는 애플리케이션의 표준 출력으로 기록하여 확인합니다. 다음 함수를 `main()`보다 앞에 추가해 주세요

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

이벤트 루프의 `boxrig_ui_model_synchronize()` 이전에 다음을 추가합니다

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

빌드하여 실행한 후, boxrig UI 창에서 영숫자를 입력해 주세요. 실행 원본인 터미널에 해당 영숫자가 출력되면 성공입니다. boxrig UI 창에 입력 문자를 표시하려면, 자식 프로세스 측에서 반환된 문자를 수신 데이터로 넣습니다.

`boxrig_terminal_output_peek()`에서 얻어지는 바이트 문자열은 터미널이 관리하고 있습니다. 전송할 수 있었던 바이트 수만큼 `boxrig_terminal_output_consume()`로 소비해 주십시오. 이 확인용 코드는 표준 출력으로의 쓰기를 기다릴 수 있습니다. 이후 장에서는 대기하지 않는 Pty 통신으로 대체하겠습니다.

## 호스트 아이템 처리

문자 및 커서의 렌더링은 boxrig UI가 처리하지만, 창 제목 변경이나 벨과 같은 호스트 아이템은 애플리케이션 측에서 처리해야 합니다. 여기서는 core용 가이드와 마찬가지로 벨만 처리하고, 다른 호스트 아이템은 무시합니다.

boxrig UI에서는 UI 모델에 대해 호스트 아이템을 가져오는 인터페이스를 하나 생성할 수 있습니다. 먼저, `main()`의 변수 선언에 다음을 추가합니다

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

터미널과 컴포넌트 생성에 성공한 후, 초기 배치 이전에 다음을 추가하십시오

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

다음으로, 다음 함수들을 `main()`보다 앞에 추가합니다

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

이벤트 루프의 `send_output()` 이전에 다음을 추가하십시오

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

종료 처리에도, UI 모델을 폐기하기 전에 다음을 추가합니다

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

확인하려면 고정 문자열의 끝에 `\a`을 추가하십시오

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

빌드하여 실행하면, 표시 외에 벨이 요구됩니다. 벨 소리가 울리는지 여부는 X11 환경의 설정에 따라 달라집니다. 설정과 동작에 대해서는 [Xlib의 벨 기능에 대한 설명](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html)을 참조하십시오.

지원되지 않는 호스트 아이템도 소비하며, 응답이 필요한 요청에는 "사용할 수 없음"이라는 완료 알림을 보냅니다. 처리하지 않는 아이템을 큐에 남겨 두면, 이윽고 수신 데이터의 투입을 진행할 수 없게 되기 때문입니다.

## 터미널 크기 및 커서 제어

터미널의 행 수 및 자릿수는 boxrig core가 유지합니다. 커서의 위치와 형태도 boxrig core가 해석하고 boxrig UI가 렌더링하므로, 애플리케이션 측에서 커서의 좌표를 가져와 그릴 필요는 없습니다.

예를 들어, 고정 문자열을 아래와 같이 변경하면 문자열 다음 위치에 커서가 표시됩니다

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

첫 번째 예제에서는 깜박임을 비활성화하고 있습니다. 여기서는 표준 poll adapter를 연결하고, 커서의 깜박임과 이미지 애니메이션을 활성화합니다. 공유 runtime이 시계와 기한을 관리하며, 표시를 바꿀 때만 프레임을 요청합니다. 애플리케이션 측에서 필요한 것은 일반적인 이벤트 처리와 프레임 처리입니다.

먼저, 파일의 맨 앞, 모든 `#include`보다 앞에 다음 내용을 추가합니다.

```c
#define _POSIX_C_SOURCE 200809L
```

또한, 다음 헤더를 추가하십시오.

```c
#include <errno.h>
#include <poll.h>
```

먼저, `main()`의 변수 선언에 adapter를 추가합니다.

```c
boxrig_ui_animation_poll *animations = NULL;
```

component를 만들기 전에, 첫 번째 예제에서 깜박임을 비활성화한 2줄을 다음 처리로 바꿉니다.

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

`cleanup`에서는 component를 파기한 직후에 adapter를 해제하십시오.

```c
boxrig_ui_animation_poll_destroy(animations);
```

이벤트 루프 전체를 다음으로 바꿉니다. 이전 장에서 추가한 호스트 아이템과 출력 데이터 처리도 포함되어 있습니다.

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

`boxrig_ui_animation_poll_dispatch()`의 역할은 기한이 도래한 표시의 업데이트와 필요한 프레임의 요청입니다. 렌더링은 일반적인 `frame()`에서 수행합니다. 새로 수신한 이미지 애니메이션 및 동기 렌더링의 시작 시각도 모델 동기화 시 runtime에서 확정됩니다.

`boxrig_ui_animation_poll_prepare_wait()`는 일반 대기에 런타임의 기한을 반영합니다. 대상이 없는 경우에는 무기한 대기입니다. 사용자는 주기나 다음 깜박임 시각을 계산할 필요가 없습니다. 동일한 터미널의 시계를 수동으로 업데이트하면 `BUSY`가 되므로, 이 예에서는 시각 업데이트 API를 호출하지 않습니다.

[Xlib 이벤트 큐 설명](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management)에 나와 있는 바와 같이, 이벤트는 Xlib 내부에도 보유됩니다. 연결의 파일 디스크립터만 기다리면 이미 수신된 이벤트를 처리하지 못하게 되므로, 대기하기 전에 `XPending()`도 확인하고 있습니다. 또한, [poll 설명](https://man7.org/linux/man-pages/man2/poll.2.html)에 따라, 타임아웃 시에도 다음 루프에서 adapter를 dispatch합니다.

빌드하여 실행하고 창에 포커스를 주면, 다른 조작을 하지 않아도 커서의 깜박임이 진행됩니다.

## 창 크기 변경에 따라 동기화하기

다음으로, 상위 창의 크기 변경에 맞춰 컴포넌트와 터미널의 크기를 변경합니다. boxrig UI는 픽셀 수와 실제 글꼴로부터 행 수 및 자릿수를 계산합니다. 애플리케이션 측에서 하나의 셀 크기를 사용하여 나눗셈을 할 필요는 없습니다.

크기 변경은 다음 순서로 처리합니다

1. 상위 창의 `ConfigureNotify`에서 실제로 할당된 너비와 높이를 가져옵니다.
2. `boxrig_x11_terminal_component_allocate()`에 그 너비와 높이를 전달한다.
3. `boxrig_x11_terminal_component_take_layout_action()`에서 행 수 및 자릿수 변경을 가져옵니다.
4. 터미널의 행 수 및 자릿수를 변경하고, 동일한 리비전의 변경이 완료되었음을 컴포넌트에 전달한다.
5. UI 모델을 동기화하고, 프레임을 실행한다.

할당 알림만으로는 터미널의 행 수 및 자릿수가 변경되지 않습니다. 자식 프로세스와 연결되어 있는 경우에는 통신 상대의 크기도 동시에 변경해야 하므로, 변경 적용은 애플리케이션 측의 업무가 됩니다.

### 부모 크기를 컴포넌트에 전달하기

첫 번째 코드에서는 초기 배치를 `main()` 내에서 지정하고 있습니다. 동일한 처리를 크기 변경에도 사용하므로, 다음 함수를 `main()`보다 앞에 추가해 주세요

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

너비에는 컴포넌트의 스크롤바도 포함됩니다. 스크롤바를 활성화하는 경우에도 애플리케이션 측에서 해당 너비를 빼지 말고, 부모의 너비를 그대로 전달해 주세요.

상위 창의 이벤트를 선택하는 처리에 `StructureNotifyMask`를 추가합니다

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### 행 수 및 자릿수 변경 적용

첫 번째 코드의 `apply_grid_resize()`를 다음의 `process_layout()`로 바꿉니다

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

`GRID_RESIZE`에는 새로운 행 수 및 열 수와, 해당 변경을 식별하는 리비전이 포함되어 있습니다. `take_layout_action()`은 하나의 변경을 한 번만 가져오므로, 적용 결과는 가져온 `action.revision`을 사용하여 완료해 주십시오.

`CONTENT_SIZE`는 예를 들어 글꼴을 변경할 때 부모의 크기도 함께 변경해 달라는 요청입니다. 이 간이 애플리케이션에서는 부모의 할당을 유지하는 방침을 채택하고, 현재의 너비와 높이로 거부를 완료합니다. 완료 함수의 좌표는 26.6 고정 소수점이므로, 픽셀 수에 `BOXRIG_UI_FIXED_ONE`을 곱하여 전달하고 있습니다. 이 가이드에서는 조작에 의한 글꼴 변경은 추가하지 않습니다.

### 초기 설정 및 이벤트 루프 변경

`main()`에 있는 초기 배치 블록을 다음으로 바꿉니다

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

다음으로, 이벤트 루프의 `UNRELATED`를 처리하는 부분에서 `FocusIn` 조건보다 앞에 크기 변경을 추가합니다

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

이벤트를 처리한 후, 루프의 끝에 다음을 추가합니다

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

프레임 실행 시 새로운 크기 요청이 확정되는 경우도 있으므로, `boxrig_x11_terminal_component_frame()`에 성공한 직후에도 동일한 호출을 추가해 주십시오.

빌드하여 실행하고 창을 키우면 터미널의 표시 영역도 커집니다. 다음 장에서는 자식 프로세스를 연결하고, 그 줄 수와 자릿수도 같은 변경에 따르도록 합니다.

## 자식 프로세스와 연결하기

지금까지의 코드는 고정 문자열을 수신 데이터로 넣고, 키 입력으로부터 생성된 출력 데이터를 표준 출력으로 기록하고 있습니다. 이를 PTY를 사용한 자식 프로세스와의 통신으로 바꿉니다. PTY는 자식 프로세스로부터 터미널로 취급할 수 있는 입출력 대상입니다.

boxrig UI 컴포넌트는 자식 프로세스나PTY를 생성하지 않습니다. 애플리케이션 측에서 boxrig의 POSIX용 라이브러리와 세션 라이브러리를 연결합니다. 세션은 수신 데이터를 boxrig core로 투입하고, 출력 데이터를PTY로 전송합니다. 중간까지만 처리할 수 있었던 데이터의 보유도 세션이 담당합니다.

### PTY 및 세션 생성

다음 헤더를 추가해 주세요

```c
#include "boxrig/posix.h"
#include <signal.h>
```

`main()`의 변수 선언에 다음을 추가합니다

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

초기 설정 이전에 다음 처리를 추가합니다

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

`boxrig_posix_pty_spawn()`는 PTY에 연결된 자식 프로세스를 시작합니다. 두 번째 인수인 `"xterm"`은 자식 프로세스의 `TERM` 환경 변수에 설정되는 터미널의 종류입니다. `TERM`은 줄 수·자릿수를 나타내는 변수가 아니라, 자식 프로세스가 사용하는 이스케이프 시퀀스 등의 전제를 지정합니다.

여기서, 고정 문자열인 `message`와 `consumed`의 변수 선언, 그리고 초기 구성에 있는 `boxrig_terminal_feed()`와 소비량 확인을 삭제합니다. 또한, `send_output()`와 그 호출도 삭제합니다. 수신과 송신은 세션에 맡기므로, 동일한 출력 데이터를 직접 소비해서는 안 됩니다.

### 자식 프로세스에 터미널 크기를 알리기

이전 장의 `process_layout()`에서는 boxrig core의 행 수와 자릿수만 변경하고 있습니다. 자식 프로세스에도 동일한 크기를 알리기 위해, 두 번째 인수를 `boxrig_terminal *terminal`에서 `boxrig_session *session`로 변경하고, `GRID_RESIZE`의 적용을 다음과 같이 바꿉니다

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

완료를 알리는 처리는 그대로 유지합니다. `process_layout()`를 호출하는 모든 위치에서도 두 번째 인수를 `terminal`에서 `session`으로 변경해 주세요.

`boxrig_session_resize()`는 PTY와 터미널 모두를 변경합니다. POSIX용 PTY 구현은 `TIOCSWINSZ`를 사용하며, Linux에서는 크기 변경이 포어그라운드 프로세스 그룹에 `SIGWINCH`로 알립니다. 셸에서 실행한 vim 등도 이를 통해 새로운 크기를 얻을 수 있습니다. 자세한 내용은 [TTY 크기 변경 설명](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html)을 참조하십시오.

### 통신과 이벤트 처리를 동일한 루프에서 진행하기

이벤트 루프에서는 X11 연결과 Pty 모두를 기다려야 합니다. 대기 결과는 다음 대응을 통해 세션에 전달됩니다

| 세션 관심사 | poll로 대기할 조건 | 세션에 전달할 준비 상태 |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | 보유하고 있는 수신 데이터를 재시도한다 | 준비 상태가 없어도 dispatch한다 |

루프 순서도 다음과 같이 변경합니다

1. 현재 시각을 업데이트하고, `boxrig_session_dispatch()`에서 수신 및 송신을 진행한다.
2. 호스트 아이템을 처리합니다.
3. X11 이벤트를 컴포넌트에 전달하고, 상위 창의 이벤트도 처리합니다.
4. 행 수 및 자릿수 변경을 세션에 적용합니다.
5. UI 모델을 동기화하고, 프레임을 실행한다. 그 직후에도 크기 요청을 확인한다.
6. 다음 통신 조건과 애니메이션 기한을 확인하고, X11 연결과 PTY를 기다립니다.

`boxrig_session_dispatch()`가 수신 데이터의 투입을 진행할 수 없을 때는 호스트 아이템 소비나 출력 전송을 통해 여유 공간을 만들고, 보유하고 있는 데이터를 재시도합니다. 단순히 `INTEREST_DISPATCH`만 보고 대기 시간을 0으로 하면, 여유 공간이 생기지 않는 동안에도 루프를 계속 돌릴 수 있습니다. 완성된 버전에서는 직전 dispatch가 막혀 있는지, 호스트 아이템을 소비했는지, 전송이 진행되었는지도 확인하고 있습니다.

`BLOCKED`가 된 X11 이벤트도 추출한 채로 버려서는 안 됩니다. 완성된 버전에서는 `blocked_event`에 저장하고, 새로운 이벤트를 추출하기 전에 동일한 이벤트를 재시도합니다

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

저장된 이벤트가 쌓여 있는 경우, Xlib에 후속 이벤트가 있더라도 그것만을 이유로 즉시 루프를 반복하지 않습니다. PTY로의 전송이나 프레임 진행을 수행하고, 재시도할 수 있는 조건을 기다립니다. 이 기간 동안에는 X11 연결의 읽기 가능 알림도 대기 대상에서 제외하여, 아직 꺼내지 못한 이벤트로 인한 재시작을 피합니다. 컴포넌트 내에도 입력이 보유될 수 있으므로, `frame.input_blocked`가 true이고 전송이 진행되지 않는 동안에는 `additional_dispatch`에 의한 즉시 재실행도 억제하고, PTY가 쓰기 가능해지기를 기다립니다.
또한, X11 이벤트를 한 번의 루프에서 하나씩 처리함으로써, 이벤트가 계속되는 동안에도 통신과 렌더링으로 처리를 돌립니다.

먼저, `main()`의 변수 선언에 재시도할 이벤트와 통신의 준비 상태를 유지하는 변수를 추가합니다

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

다음으로, 이벤트 루프 전체를 아래와 같이 바꿔 주세요. 크기 변경, 포커스 이동, 종료 조작 처리도 포함되어 있습니다.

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

PTY 연결이 끊겼다는 알림을 받았을 때도, 남아 있는 수신 데이터를 읽은 후 세션에 종료를 판정하도록 합니다. `dispatched.peer_closed`가 true가 되면 애플리케이션도 종료됩니다.

### 종료 처리 추가

종료 처리에서는 컴포넌트의 이벤트 수신을 중지한 후 폐기하고, 세션을 폐기한 뒤 자식 프로세스를 종료시켜 회수합니다. 컴포넌트를 폐기하는 처리와 UI 모델을 폐기하는 처리 사이를 다음과 같이 변경해 주십시오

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

세션은 터미널과 PTY를 참조하므로, 둘 중 먼저 폐기합니다. PTY만 폐기하면 자식 프로세스를 회수하지 못하므로, `boxrig_posix_pty_wait()`도 호출하고 있습니다. 이 간이 애플리케이션에서는 종료 시 직접적인 자식 프로세스를 강제 종료시키는 방침을 채택하고 있습니다.

### 빌드하여 동작을 확인하는

Makefile의 라이브러리 목록을 다음과 같이 변경합니다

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

이것은 기존의 `LIBBOXRIG`와 `libraries`를 대체하는 지정입니다. 기존의 `LDLIBS`에 `-lutil`을 추가하면, 소스와 실행 파일의 이름을 그대로 두고도 빌드할 수 있습니다.

빌드하여 실행하면, 고정 문자열 대신 셸 프롬프트가 표시됩니다. `echo hello` 등을 입력하여 결과가 boxrig UI의 창에 표시되면 성공입니다.

다음으로 `stty size`을 실행하면 줄 수와 자릿수가 표시됩니다. 초기 상태에서는 `25 80`입니다. 창의 크기를 변경한 후 다시 한 번 실행하여 값이 변하는 것을 확인해 주세요. vim 등을 실행한 경우에도 동일한 크기 변경 알림이 사용됩니다.

## GTK와 Wayland의 IME·후보 표시 선택

GTK 3/4 위젯 생성 설정에 있는 `ime_policy`는 기본값인 `BOXRIG_GTK_IME_AUTO`, 일반적인 GTK의 `BOXRIG_GTK_IME_GTK`, 직접 IBus의 `BOXRIG_GTK_IME_IBUS` 중에서 선택합니다. AUTO는 실제 GDK 백엔드, GTK 버전, Wayland의 입력 기능, 명시된 module을 대조합니다. GTK 4.23.4 이후의 GTK 4에서는 절 속성에 대응하는 표준 Wayland 입력을 우선하며, 구 환경이나 X11에서는 설정된 IBus에 직접 연결합니다.

후보 표시 방식은 생성 설정의 `candidate_policy`로 지정합니다. 기본값인 `BOXRIG_UI_CANDIDATE_AUTO`은 직접 IBus에서는 터미널 내, 표준 경로에서는 OS의 후보 표시를 사용합니다. `BOXRIG_UI_CANDIDATE_SYSTEM`는 OS 표시를, `BOXRIG_UI_CANDIDATE_CLIENT`은 터미널 내 표시를 요구합니다. CLIENT는 자동 선택으로 사용할 수 있는 IBus를 선택하지만, 명시된 GTK 경로나 module은 덮어쓰지 않습니다. SYSTEM을 지정한 GTK 4/X11의 AUTO는 일반적으로 GTK 입력을 사용합니다.

`boxrig_gtk3_terminal_widget_get_ime_state()` 또는 `boxrig_gtk4_terminal_widget_get_ime_state()`를 사용하면 입력 경로, 선택 이유, 후보 표시 소유자 및 사용할 수 없는 이유를 확인할 수 있습니다. 공개형은 [GTK 공통 입력 헤더](../../../include/boxrig/gtk/input.h)에 있습니다. IBus 연결에 실패한 경우에는 일반 입력으로 돌아가며, 후보 표시가 사용 가능하다고 보고하지 않습니다.

네이티브 Wayland에서는 `boxrig_wayland_context_config`의 `input_method`와 `candidate_policy`를 지정합니다. 라이브러리의 기본 입력은 `BOXRIG_WAYLAND_IME_WAYLAND`입니다. 첨부된 샘플과 동일한 자동 선택이 필요한 경우 `BOXRIG_WAYLAND_IME_AUTO`를 지정하십시오. 후보 설정값은 GTK와 공통입니다. 실제 경로는 context의 진단에서, 후보의 상태는 `boxrig_wayland_terminal_component_get_diagnostic()`로 확인할 수 있습니다.

터미널 내의 후보는 Cairo/OpenGL 양쪽 모두이며, caret과 터미널의 표시 영역에 맞춰 배치합니다. 선택 중인 후보를 포함하는 범위를 표시하고, 표시하지 못하는 행이 있는 경우 방향을 표시합니다. 조작은 IME의 키보드 입력을 사용하며, 후보 위의 클릭이나 휠을 배경에 있는 터미널로 전달하지 않습니다. focus를 잃었을 때는 후보를 사라지게 합니다. 후보 표시의 소거와 조합 중인 텍스트를 확정하거나 취소하는 방침은 별도의 설정입니다.

후보와 조합 중인 텍스트는 터미널의 screen이나PTY의 본문에는 포함되지 않습니다. 일반 터미널에서는 확정 문자만을PTY로 전달합니다. 애플리케이션 자체가 편집 문서를 가지고 있는 경우에는 다음 절의 API를 통해 문서의 소유자를 연결합니다.

## IME에 애플리케이션의 편집 문서를 전달하기

일반 터미널에서는 셸 등의 자식 프로세스가 입력을 편집합니다. IME에서 확정된 문자는 Pty로 보내며, 표시된 화면으로부터 편집 문서를 추측하지 않습니다. 애플리케이션 자체가 본문과 커서를 관리하는 경우에는 view의 편집 문서 API를 사용할 수 있습니다.

다음 예제를 `editable_document.c`로 저장하십시오. 이는 화면을 열지 않고 본문의 공개, 동기화 교체, 소유자에 의한 거부를 시도하는 예제입니다. IME 입력을 받는 위젯에 포함하는 경우에도 동일한 문서 소유자를 사용합니다.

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

다음 명령으로 실행합니다. 이 예제의 대상은 기존 가이드용 Makefile에 추가되어 있습니다.

```sh
make editable_document
./editable_document
./editable_document --reject
```

성공 시에는 `前か語後 revision=2 cursor=9 pty=0`, 거부 시에는 `前かな後 revision=1 cursor=9 pty=0`로 표시합니다. 동일한 입력 세대에서 두 번 적용된 요청은 `BOXRIG_UI_STALE`이 되며, 본문을 두 번 변경하지 않습니다. 여기서는 본문 전체를 공개하고 있습니다. 큰 문서에서는 커서와 앵커를 포함하는 유한한 창을 공개하고, `context_offset`에 창의 시작점인 절대 바이트 위치를 지정합니다.

### 위젯 연결 및 소유권

실제 입력에 연결할 때는 위 예제에서 생성한 view를 컴포넌트의 view로 바꿉니다. X11 컴포넌트에서 문서의 연결 대상을 가져오는 예입니다.

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

GTK 3/4와 네이티브 Wayland에서도 각각의 위젯 또는 컴포넌트의 `view()`를 사용합니다. X11과 Win32의 저수준 input adapter를 단독으로 사용하는 경우, `set_editable_document()`로 연결 대상을 명시합니다. Win32 컴포넌트에서는 `boxrig_win32_terminal_component_set_editable_document_provider(component, true)`의 설정도 필요합니다.
문서의 표시와 애플리케이션의 커서 관리는 문서 소유자가 담당합니다. 공개된 문자열이 터미널 화면에 자동으로 그려지는 것은 아닙니다.

본문과 콜백의 상태는 애플리케이션이 소유하며, view는 공개된 컨텍스트를 복사합니다. 획득한 문서의 연결 대상은 view와 동일한 수명을 가집니다. 스냅샷 내의 문자열은 차용된 것이며, 다음에 문서의 상태가 업데이트될 때까지만 참조할 수 있습니다. 저장할 경우 길이를 사용하여 복사합니다. `get_context()`가 반환하는 창은 지정된 길이 위치에서 NUL로 종료되어 있지 않을 수 있습니다.

동기 콜백은 요청의 문서 ID와 본문 revision, 절대 바이트 범위를 대조하여 한 번만 치환합니다. `BOXRIG_UI_OK`를 반환하기 전에 본문을 업데이트하고, 전달된 다음 revision과 커서 위치를 채택합니다. 실패를 반환하는 경우 본문을 변경하지 않습니다. 처리 대기는 `BOXRIG_UI_BUSY`로 반환할 수 있습니다. 콜백 내에서는 I/O 대기, 이벤트 루프의 재진입, 문서 API의 업데이트, view의 폐기를 수행하지 않습니다.
문자 단위의 삭제가 결합 문자의 일부를 가리키는 경우, boxrig은 남길 문자를 포함한 표기소 전체의 치환으로 정리한 뒤 전달합니다.

애플리케이션 측에서 본문을 변경하면 revision을 진행하여 다시 공개합니다. 커서만 변경되는 경우, 업데이트할 값은 cursor와 anchor뿐입니다. 본문 revision은 그대로 유지됩니다. boxrig이 관리하는 입력 세대는 본문 revision과 별개이며, 문서 전환이나 커서 변경 이전의 IME 요청을 무효화합니다. 명시적인 입력 취소에는 `boxrig_ui_editable_document_invalidate_input()`를 사용합니다.
문서를 제거하는 작업은 `clear()`입니다. 소유자의 상태를 해제하기 전에, `set_apply_handler(document, NULL, NULL)`로 등록을 해제합니다. 각 작업의 반환값을 확인하고, 처리 대기 중인 재시도도 일반적인 frame/dispatch에서 진행합니다.

### 컨텍스트 제공과 편집의 차이

`publish_context()`만 사용하면 컨텍스트를 제공하고 동기 소유자를 등록하면 GTK, Wayland, 해당 XIM의 편집 요청을 받을 수 있습니다. 빈 문서와 빈 선택도 유효합니다. `capabilities()`에서 컨텍스트, 동기 편집, 비빈 선택의 재변환을 각각 확인할 수 있습니다. 이 값은 문서 측의 능력이며, 연결 대상 IME의 지원을 보장하지 않습니다. 컨텍스트만 있는 문서가 삭제를 거부하면 GTK, Wayland, XIM은 후속 확정 문자를 PTY로 전송하지 않습니다.

Win32는 `IMR_DOCUMENTFEED`로 맥락을 제공하고, 명시된 선택의 재변환을 기존 비동기 요청에서 처리합니다. `take_replacement()`로 요청을 꺼내어 본문에 적용한 결과를 `complete_replacement()`로 한 번 반환합니다. 동기 소유자만 등록한다고 해서 Win32의 일반 IME 확정이 문서 입력으로 전환되지는 않습니다. 일반 확정 문자는 기존과 같이 PTY로 전송됩니다.

컨텍스트의 기본 상한은 64 KiB이며, 선택 및 바꾸기는 4 KiB입니다. 공개 시 상한을 초과하면 실패하며 이전 문서를 유지합니다. Wayland와 XIM에 전달하는 창은 최대 4000바이트이며, 커서와 앵커를 모두 포함하는 범위를 확보할 수 없는 경우는 미지원입니다. GTK와 Wayland는 NUL을 포함하는 컨텍스트를 전송하지 않으며, XIM은 NUL이나 로캘로 표현할 수 없는 문자를 포함하는 요청 범위에 대해 미지원을 반환합니다. 검증한 IME의 버전, 선택 위치의 제약, 미지원 시 동작은 [대응표](../compatibility.md#ime의-주변-문자열-및-동기-편집)를 참조하십시오.

## 추가 개선

이로써 boxrig UI를 사용한 간이 터미널이 완성되었습니다. 문자나 장식, 키 입력, 마우스 조작 등은 컴포넌트에 맡기고, 애플리케이션에서는 부모 창, 이벤트 루프, 통신 및 크기 변경을 연결하고 있습니다.

추가 기능을 추가할 경우, 다음이 후보가 됩니다

| 개선 항목 | 구현 방향 |
| :--- | :--- |
| 스크롤바 | 컴포넌트 설정을 기본 `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD`으로 되돌립니다. 초기 너비에는 스크롤바 영역도 포함합니다 |
| 윈도우 제목 또는 클립보드 | `boxrig_x11_host_adapter`를 호스트 아이템 처리에 사용합니다. 상위 윈도우와 선택 데이터의 소유처를 지정하고, 허용할 작업을 설정합니다 |
| 글꼴 변경 | `boxrig_x11_terminal_component_set_font_specification()`를 사용합니다. 부모 크기 변경도 허용하는 경우, `CONTENT_SIZE`를 실제 할당이 완료될 때까지 진행합니다 |
| 종료 시 자식 프로세스 처리 | 강제 종료 대신, 종료 요청과 회수를 단계적으로 수행하는 방침을 추가합니다 |
| 다른 윈도우 시스템 | Win32, GTK, Wayland용 boxrig UI를 사용합니다. UI 모델과 터미널의 연결은 공통이며, 이벤트 전달 방식과 배치 방법이 다릅니다 |

공개 API의 세부 사항은 [boxrig UI의 공통 헤더](../../../include/boxrig/ui/view.h)와 [X11 컴포넌트의 헤더](../../../include/boxrig/x11/component.h)를 참조하십시오. 더 많은 기능을 연결한 구현은 [터미널 애플리케이션의 샘플](../../../examples/boxrig_term/)에 있습니다.

---

## 부록 — 완성된 간이 터미널

이 가이드의 완성판은 일본어판과 공통인 [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c)입니다. 초기 크기는 80자리 x 25행이며, 인수를 지정하지 않으면 `/bin/sh -i`을 실행합니다. 완성판에서는 동작을 쉽게 테스트할 수 있도록 인수로 다른 명령도 지정할 수 있도록 하고 있습니다.

리포지토리 루트에서 다음 명령으로 빌드한 후 실행할 수 있습니다

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

다른 명령을 시도할 경우, 예를 들어 다음과 같이 실행합니다

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

소스와 같은 디렉터리에 있는 [Makefile](../../ja/step-by-step/Makefile)은 core용 완성판 `simple_core_term`과 boxrig UI용 완성판 `simple_ui_term` 모두를 빌드합니다.

---

## 부록 — 다른 플랫폼 지원

### Wayland

네이티브 Wayland에서는 애플리케이션이 연결의 `wl_display`, 전용 이벤트 큐, 부모 surface를 관리합니다. `boxrig_wayland_context_create()`로 만든 연결 관리용 context가 READY가 되면, `boxrig_wayland_terminal_component_create()`로 부모 아래에 자식 surface를 만듭니다.

전용 큐를 dispatch한 후 `boxrig_wayland_context_dispatch()`를 호출하고, 모델을 동기화하여 컴포넌트의 `frame()`를 진행합니다. 크기는 surface의 논리 좌표로 `allocate()`에 전달하며, 표시 배율에 대응하는 렌더링 대상은 컴포넌트가 준비합니다. 부모 커밋이 필요한 배치 변경은 `take_host_action()`로 받아들이고, 부모의 커밋 후에 `complete_parent_commit()`로 완료를 전달합니다. 렌더링 대상의 해제나 frame 콜백을 기다리는 동안에는 이벤트 대기로 돌아갑니다.

종료 시에는 대기 등록과 콜백을 중지하고, 컴포넌트, context 순으로 소멸시킨 후, 부모 surface, 큐, display를 해제합니다. 터미널과 모델의 처리는 본문과 동일합니다. 생성 예와 대기의 연결은 [native Wayland](../platforms/wayland.md)를 참조하십시오.

### OpenGL

X11 생성 함수를 `boxrig_x11_opengl_terminal_component_create_child()`로 바꾸면, OpenGL로 표시할 자식 창을 만들 수 있습니다. 부모 창, `allocate()`, 이벤트 전송, 모델 동기화 및 `frame()`는 X11 예제와 공통입니다. 컴포넌트가 렌더링 컨텍스트와 표시 리소스를 관리하며, 렌더링 완료를 기다려야 하는 동안에는 이벤트 대기로 돌아갑니다. 종료 시에는 컴포넌트를 부모 창과 디스플레이보다 먼저 소멸시킵니다.

Wayland에는 `boxrig_wayland_opengl_terminal_component_create()`가 있고, Win32에는 `boxrig_win32_opengl_terminal_component_create_child()`가 있습니다. 각 환경의 부모, 배치, 이벤트 처리 및 소멸 순서를 사용합니다. 애플리케이션이 소유하는 프레임 버퍼(FBO)나 텍스처에 그리는 용도는 아래 렌더러 단독 설명과 [렌더링 방식](../renderers.md#opengl의-렌더링-대상을-준비하기)을 참조하십시오.

### GTK 3/4의 OpenGL 연결 확인

GtkGLArea에 터미널을 표시하는 최소 드라이버를 GTK의 버전별로 빌드할 수 있습니다. 현재 드라이버는 고정된 터미널 내용을 표시하고, 픽셀과 진단을 검증한 후 종료합니다.

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

첫 번째 인수는 `cairo`, `prefer`, `require` 중에서 선택합니다. 각각 Cairo 고정, OpenGL 우선, OpenGL 필수에 해당합니다. 두 번째 인수의 `none`은 일반 동작입니다. `context`에서는 컨텍스트 생성 실패를, `capability`에서는 필요한 GL 함수의 부족을 주입합니다. `prefer`는 Cairo로 표시하고, `require`는 렌더링을 완료하지 않고 진단을 반환하는 것을 검증합니다.
이것들은 검증용 드라이버의 인수입니다.

GTK 3/4의 공개 위젯에서는 생성 전에 `render_policy`를 설정합니다. 기본값은 Cairo 고정입니다. 다음 예는 GL을 우선시하며, 이용할 수 없으면 Cairo로 돌아갑니다.

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

GL 준비는 GTK에 의한 realize와 렌더링 시에 진행되므로, 생성 직후의 `active_backend`는 `NONE`입니다. 기존과 같이 `frame()`를 호출하여 GTK의 이벤트 루프로 제어를 돌려 주십시오. 표시 후의 경로와 실패 이유는 `boxrig_gtk3_terminal_widget_get_render_state()`로 가져올 수 있습니다. 필수 방침으로 인해 GL을 사용할 수 없고, 계속할 수 있는 이전의 렌더링 경로도 없는 경우 `frame()`가 실패합니다.
우선순위 정책에 따라 Cairo로 돌아간 경우에도 GL 진단은 유지됩니다. GTK 4에서는 동일한 예제의 `gtk3`를 `gtk4`로, `Gtk3`를 `Gtk4`로 바꾸십시오.

두 버전의 샘플에서는 시작 시 다음과 같이 선택할 수 있습니다.

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto`는 OpenGL 우선, `opengl`은 OpenGL 필수입니다. 실제 표시 경로와 진단 정보를 표준 출력으로 기록합니다. `BOXRIG_RENDERER_DEMO=1`을 붙여 샘플을 실행하면, 실행 중에도 전환할 수 있습니다. `Ctrl+Shift+F6`은 Cairo 고정, `Ctrl+Shift+F7`은 OpenGL 우선, `Ctrl+Shift+F8`은 OpenGL 필수입니다.
전환 중에는 `render-pending=1`을, 완료 후에는 `render-pending=0`을 출력하여 터미널 세션을 유지합니다.

실행 중에는 `set_render_policy()`로 전환합니다. GTK의 소유 스레드에서, `frame()`나 GTK의 렌더링 처리 외부에서 호출하십시오.

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

요청을 수락하면 `pending`가 true가 되고, 전환 대상의 전체 화면 렌더링이 완료되면 false가 됩니다. 대기 중에도 `frame()`와 GTK의 이벤트 처리를 계속하십시오. `active_backend`는 전환 대상의 렌더링이 성공한 후에 업데이트됩니다. 준비에 실패한 경우에는 계속 진행할 수 있는 이전 경로를 유지하고, 실패를 `status`와 `reason`에 기록합니다. GL에서 Cairo로의 전환에서도 동일하게 처리됩니다.
실패한 GL 방침을 다시 선택하면 초기화를 시도합니다. 일반적인 프레임 처리에서는 자동으로 재시도하지 않습니다. 렌더링 방식만 변경하는 경우, 터미널 모델, view, 스크롤 기록 위치, 선택, IME 합성 및 실제 셀 크기는 유지됩니다.

GL 렌더링에는 OpenGL ES 3.0 이상 또는 데스크톱 OpenGL 3.3 core 이상이 필요합니다. GTK 3에서는 ES를 우선적으로 요구하며, 이용할 수 없으면 데스크톱 GL을 시도합니다. 실제 API는 [GDK의 공유 컨텍스트](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c)에도 의존합니다. 렌더링 대상으로는 RGBA 각 8비트, sRGB8 alpha8 또는 불투명한 RGB8을 사용할 수 있으며, 멀티샘플은 사용할 수 없습니다. GTK 3의 불투명 경로는 alpha가 없는 RGB8입니다. 투명 표시에는 alpha가 있는 렌더링 대상이 필요합니다.
요구 방침과 실제 경로는 [GTK 공통의 렌더링 설정](../../../include/boxrig/gtk/rendering.h)으로 구분합니다. GTK 4에서는 [GtkGLArea에서 두 API를 허용](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html)하며, GTK가 실행 환경에 따라 API를 선택합니다. 마지막으로 검증된 GL 컨텍스트의 API는 렌더링 상태의 `is_gles`로 판별할 수 있으며, 샘플의 `graphics-api`에는 `OpenGL` 또는 `OpenGL ES`을 표시합니다. GL 컨텍스트와 최종 합성은 GTK가 관리하고, boxrig은 빌린 렌더링 대상에 터미널을 렌더링합니다.
사용자는 GTK의 소유 스레드에서 위젯을 조작하고, 위젯이 소멸될 때까지 터미널 모델을 생존시켜 주십시오. 위젯이 보유한 GL 리소스는 전환 또는 unrealize를 통해 해제되며, 재표시 시에는 터미널 내용으로부터 다시 생성합니다. 사용자가 GTK의 GL 컨텍스트나 렌더링 대상을 소멸시키거나, 독자적으로 버퍼를 교체할 필요는 없습니다. GTK 4의 `GSK_RENDERER`는 GTK 자체의 합성 방식 설정입니다. boxrig의 렌더링 방식은 `render_policy`로 선택합니다.
GTK 측의 텍스처가 바뀌더라도, 터미널의 변경되지 않은 부분은 boxrig의 보유용 버퍼에서 전송됩니다.

GTK 라이브러리에 OpenGL을 포함하는 것은 `GTK_OPENGL=1`이 기본값입니다. Cairo 전용 결과물은 `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...`로 생성할 수 있습니다. 이 구성에서도 렌더링 방침의 API는 사용할 수 있으며, GL 우선일 경우 Cairo로 돌아가고, GL 필수로 생성하는 경우 `UNAVAILABLE`이 됩니다. 진단 이유는 `NOT_BUILT`입니다. GTK 자체의 종속성과는 별도로, boxrig의 GL용 헤더나 libepoxy를 요구하지 않습니다.
OpenGL 지원 구성에서는 정적 링크 시 libepoxy가 필요합니다. 실행 시 Cairo 복귀는 링크 대상 라이브러리가 존재하지 않는 경우의 실행을 보장하지 않습니다.

### Win32 (GDI)

`boxrig_win32_terminal_component_create_child()`는 기존의 부모 창의 `HWND` 아래에 자식 창을 생성합니다. 애플리케이션은 부모와 메시지 루프를 준비하고, `pretranslate_message()`, 모델 동기화, `frame()`를 진행합니다. 클라이언트 영역을 `allocate()`에 전달하고, 확정된 그리드를 터미널과 Pty에 반영합니다.

추가 처리가 없으면 메시지나 통신 알림을 기다립니다. 대기 등록과 입력을 중단한 후, 생성한 UI 스레드에서 컴포넌트를 폐기하고, 모델, 터미널, 부모의 리소스를 해제합니다. 생성 예와 렌더링 완료 처리에 대해서는 [Win32](../platforms/win32.md)를 참조하십시오.

### Direct3D 11

`boxrig_win32_d3d11_terminal_component_create_child()`는 표준 Win32와 공통인 컴포넌트를 반환하며, 자식 창의 GPU 표시를 관리합니다. 입력, `allocate()`, 모델 동기화 및 `frame()`은 표준 Win32와 동일합니다. `activity_handle()`를 메시지와 함께 대기하고, 알림 후 `dispatch_activity()`로 렌더링 완료를 처리합니다. 생성, 렌더링, 소멸은 생성한 UI 스레드에서 수행하며, 부모와 모델은 컴포넌트가 소멸될 때까지 유지합니다.

애플리케이션이 소유한 texture에 합성하는 경우 Direct3D 11 렌더러를 사용하며, device, 렌더링 대상, 렌더링 결과의 수락 또는 취소를 관리합니다. 용도별 연결은 [Direct3D 11 컴포넌트](../d3d11-component.md)와 [Direct3D 11 렌더러](../d3d11-renderer.md)를 참조하십시오.

---

## 부록 — 렌더러 사용

컴포넌트는 창에의 배치, 입력, 글꼴, 렌더링 대상, 표시 완료를 통합적으로 처리합니다. 애플리케이션이 소유한 FBO나 texture에 터미널을 합성하는 경우에는 렌더러 단독을 사용합니다.

렌더러 단독으로는, 뷰 생성, UI 뷰 배치와의 동기화, 프레임 준비, 렌더링 결과 수락 또는 취소, 리소스 수명을 애플리케이션이 관리합니다. 렌더러는 윈도우로의 표시, 스왑, 픽셀 읽어오기, 완료 대기를 수행하지 않습니다.

OpenGL의 FBO에 렌더링하는 예, Direct3D 11의 texture에 렌더링하는 예, 공통의 프레임 처리는 [렌더링 방식](../renderers.md)을 참조하십시오.
