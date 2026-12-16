# Реализация простого приложения терминала (UI)

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · [Español](../../es/step-by-step/step-by-step-ui.md) · [Français](../../fr/step-by-step/step-by-step-ui.md) · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · [Português](../../pt/step-by-step/step-by-step-ui.md) · Русский · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

Используя библиотеку boxrig UI, можно реализовать приложение терминала, добавив лишь небольшой объём кода. В составе boxrig имеется boxrig core — библиотека, выполняющая более низкоуровневую обработку данных. Ниже кратко показаны различия

- boxrig core разбирает и интерпретирует последовательности байтов. Библиотека не привязана к определённой среде и не имеет внешних зависимостей. Поэтому её можно использовать и на устройствах или платформах, для которых в boxrig нет встроенной поддержки. Управление дисплеем, приём ввода и обработку проходящего через эти устройства текста реализует приложение.
- boxrig UI использует boxrig core для вывода на экран и приёма ввода с конкретных устройств. С помощью API библиотеки можно встроить в приложение виджет X11 или элемент управления Win32 и управлять им с помощью нескольких строк кода.

Это руководство является учебным материалом для поэтапной реализации приложения терминала, работающего в среде X11, на основе публичного API boxrig UI. Также в нём приведён обзор использования в таких средах, как Wayland, OpenGL, Win32 (GDI), Direct 2D/3D.

boxrig UI разработан для обычных разработчиков и не подходит для разработчиков, которые хотят получить очень детальный контроль или желают реализовать терминал в совершенно другой среде, не поддерживаемой boxrig UI. В таких случаях рекомендуется сначала ознакомиться с [руководством для boxrig core](./step-by-step-core.md).

Целевая аудитория — разработчики, понимающие язык C (C99).

---

## Основы boxrig UI и общий поток данных

boxrig UI взаимодействует с boxrig core, осуществляет отрисовку символов, интерпретированных boxrig core, и их оформления, а также предоставляет абстрактную модель и компоненты для передачи в boxrig core таких данных, как ввод клавиш, полученный от системы окон.

В руководстве для boxrig core была показана процедура получения и отрисовки ячеек — единиц отображения символов — по одной, однако в boxrig UI не требуется самостоятельно реализовывать эту обработку.

Сначала ознакомьтесь с ролью следующих трёх структур

| Структура | Роль |
| :--- | :--- |
| `boxrig_terminal` | Сам boxrig core, управляет логическим состоянием терминала. Интерпретирует получаемые данные и сохраняет символы, оформление, курсор и т. д. |
| `boxrig_ui_model` | Управляет логическим состоянием пользовательского интерфейса boxrig. Соединяет терминал и boxrig UI и передаёт изменения терминала подключённому представлению. |
| `boxrig_x11_terminal_component` | Компонент boxrig UI для X11. Имеет дочерние окна и обрабатывает отрисовку символов, ввод клавиш, управление мышью, IME и т. п. Кроме того, предусмотрено несколько специализированных компонентов для различных платформ, таких как Wayland/OpenGL/Win32 |

Это непрозрачные структуры, которые управляются с помощью функций создания и функций операций. В этом руководстве создаётся только по одному терминалу, модели UI и компоненту.

Компонент boxrig UI размещается внутри родительского окна, созданного вами. Генерацию родительского окна, цикл обработки событий, запуск дочернего процесса и взаимодействие с ним необходимо реализовать на стороне приложения. Ниже приведена простая схема

```mermaid
flowchart LR
    child["Дочерний процесс"] -->|"Входящие данные"| session["Обмен данными<br/>Подключаете вы"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"Изменения текста и оформления"| model["Модель boxrig UI"]
    model -->|"Синхронизация изменений"| component["Компонент boxrig UI"]
    component -->|"Отрисовка"| window["Дочернее окно X11"]
    events["Цикл событий X11<br/>Реализуете вы"] -->|"Передача событий"| component
    component -->|"Нажатия клавиш и другой ввод"| terminal
    terminal -->|"Выходные данные"| session
    session -->|"Исходящие данные"| child
    terminal -->|"События и запросы к хосту"| host["Управление терминалом<br/>Реализуете вы"]
```

### Подключение терминала к boxrig UI

Терминал создаётся с помощью `boxrig_terminal_create()` из boxrig core. Затем создаётся модель UI, соответствующая терминалу

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

Модель UI ссылается на терминал, но терминал не уничтожается. Терминал необходимо поддерживать до тех пор, пока модель UI не будет использована полностью.

Далее генерируется компонент boxrig UI для X11

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

Эта функция создаёт дочернее окно, предназначенное исключительно для компонента, внутри указанного родительского окна. Одновременно подготавливаются рендерер, шрифты и обработка ввода. Поскольку родительское окно и модель UI используются только для ссылок, сохраняйте их до тех пор, пока компонент не будет уничтожен.

### Отображение полученных данных

Полученные данные подаются в `boxrig_terminal_feed()` из boxrig core. При изменении содержимого терминала обновление отображения в boxrig UI выполняется в следующем порядке

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

`boxrig_ui_model_synchronize()` распространяет изменения, возникшие в терминале, по представлениям, подключённым к модели UI. `boxrig_x11_terminal_component_frame()` выполняет отрисовку на основе этих изменений. Обе функции вызываются со стороны приложения, и отрисовка не происходит автоматически просто после подачи данных.

> Причина, по которой это не компонент, подобный виджетам или элементам управления, который начинает функционировать сразу после размещения, заключается в том, чтобы оставить возможность для настройки с учётом особенностей отрисовки на стороне приложения-хоста. Однако такие усилия спроектированы так, чтобы быть минимальными.

Далее, вокруг этого вызова, мы последовательно будем добавлять необходимые операции.

## Реализация первой версии

Сначала в окне размером 80 символов на 25 строк отображается фиксированная строка `"Hello boxrig UI!"`.

В этом примере начальный размер родительского окна определяется на основе размеров ячеек терминала, выделение родителя передаётся компоненту, а полученное количество строк и символов отображается в терминале. Благодаря такой последовательности родительское окно, компонент и терминал используют одну и ту же сетку.

Поскольку шрифты подготавливает boxrig UI, вам не нужно самостоятельно загружать шрифты X11. `boxrig_x11_terminal_component_get_effective_metrics()` возвращает ширину и высоту одной ячейки, фактически используемые, и в этом примере определяет размер родительного окна, соответствующий 80 символам и 25 строкам.

`boxrig_x11_terminal_component_allocate()` задаёт положение и размер компонента внутри родительного окна. Поскольку компонент размещается на всей области родителя, начало координат — `0, 0`. `BOXRIG_UI_WINDOW_EMBEDDED` означает, что размер компонента должен соответствовать выделенной области родителя.

В этом примере полоса прокрутки не отображается, чтобы упростить расчёт начального размера. Если не указать `scrollbar_presentation`, по умолчанию будет добавлена полоса прокрутки, предназначенная исключительно для компонента.

`apply_grid_resize()` — это процесс отражения в терминале количества строк и символов, определённых компонентом. Перед началом отрисовки необходимо выполнить этот процесс. Подробнее об этом рассказано в разделе об изменении размера.

Сохраните приведённый ниже код в файл `hello_ui_term.c`.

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

### Сборка и запуск

В этом примере используются библиотека boxrig UI для X11, общая для всех платформ библиотека boxrig UI и библиотека boxrig core. Требуются пакеты для разработки под X11, а также Pango, Cairo, Fontconfig, D-Bus и `pkg-config`. Информацию об окружении сборки для всего репозитория см. в [README](../../../README_ru.md).

Сохраните следующий `Makefile` в той же директории, что и код. Если вы хотите сохранить уже существующий Makefile для готовой версии, сохраните оба файла в другой директории и укажите абсолютный путь к репозиторию boxrig в `BOXRIG_ROOT`.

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

Ниже выполняется сборка и запуск

```sh
make
./hello_ui_term
```

Если файл сохранён в другом каталоге, сборка выполняется, например, следующим образом

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

В окне отображается `Hello boxrig UI!`, и если программа завершится при выполнении действия по закрытию, это означает успех. Действие по закрытию родительского окна обрабатывается приложением, а событие Expose, необходимое для отрисовки символов, обрабатывается boxrig UI.

### Порядок уничтожения ресурсов

В первом коде компонент, модель UI, терминал, родительское окно и X11-соединение удаляются в таком порядке. Это связано с тем, что компонент ссылается на модель UI, родительское окно и X11-соединение, а модель UI ссылается на терминал.

При уничтожении компонента также уничтожаются его дочерние окна и рендереры. Нет необходимости дополнительно уничтожать дочерние окна со стороны приложения. Поскольку родительское окно и соединение X11 принадлежат приложению, в конце оно уничтожает их само.

## Эффективная отрисовка ячеек

Первый код при отрисовке вызывает `boxrig_ui_model_synchronize()` и `boxrig_x11_terminal_component_frame()`. Уже этого достаточно, чтобы boxrig UI обновлял отображение, сосредотачиваясь на ячейках, в которых произошли изменения. Получение областей с изменениями и отрисовка по ячейкам, реализованные в руководстве для core, не требуются.

Кроме того, отрисовку цвета символов, цвета фона, курсора, многобайтовых символов и т. п. также выполняет boxrig UI. Попробуйте изменить `message` в первом коде, например, следующим образом

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

При сборке и запуске строки разделяются, а также отображаются красным цветом и жирным шрифтом. `\033` обозначает ESC, и последующую последовательность экранирования интерпретирует boxrig core. Поскольку результат интерпретации отрисовывает boxrig UI, на стороне приложения не требуется добавлять код для оформления.

> Пока используется boxrig UI, не расходуйте области dirty boxrig core на стороне приложения. `boxrig_ui_model_synchronize()` получает области dirty и передаёт их компонентам.

`boxrig_x11_terminal_component_frame()` не выполняет ожидание и продвигает один цикл отрисовки. Если возвращённое значение `frame.additional_dispatch` равно true, значит, остались задачи, которые можно обработать на следующем шаге, поэтому фрейм снова выполняется без ожидания событий.

`frame.frame_pending` также указывает на незавершённые задачи, но включает и случаи, когда ожидается завершение изменения размера или события X11. Если, опираясь только на него, повторять цикл, обработка будет продолжать выполняться в ситуациях, когда следует ждать. В первом коде для определения необходимости повторного выполнения используется `additional_dispatch`.

## Загрузка данных взаимодействия

В руководстве для core ввод с клавиатуры X11 преобразовывался в события клавиш boxrig core и отправлялся с помощью `boxrig_terminal_send_key()` и т. п. В boxrig UI это преобразование выполняется простым передачей событий X11 компонентам.

В первом коде уже содержатся следующие операции

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

Компонент обрабатывает события, связанные с вводом клавиш, управлением мышью, перемещением фокуса, IME, а также с выбором и отрисовкой. По значению возврата можно определить, обработал ли компонент это событие

| Возвращаемое значение | Значение |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | Обработано компонентом |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | Это событие, связанное не с компонентом, например, с родительским окном. Обрабатывается на стороне приложения |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | Недостаточно свободного места для хранения выходных данных. Сохраните то же событие и повторите попытку после освобождения места |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | Обработка не удалась |

Передавайте все события всем компонентам, не ограничивая целевое окно на стороне приложения. Это связано с тем, что для обмена данными с IME также используются события, нацеленные не на подокно для ввода. Действия, такие как закрытие родительского окна, возвращаются с пометкой `UNRELATED`, поэтому их можно обработать позже.

Первый код при переходе фокуса к родительскому элементу передаёт фокус компоненту с помощью `boxrig_x11_terminal_component_request_focus()`. Благодаря этому дочернее окно может получать ввод с клавиатуры. Настройка локали до создания компонента также является подготовкой к IME.

Однако на этом этапе дочерних процессов нет. Ввод клавиш становится данными вывода, но поскольку эти данные не подаются в качестве содержимого отображения, введённые символы не отображаются в окне. В следующей главе мы проверим сгенерированные данные вывода.

В первом коде `BLOCKED` также используется в качестве условия завершения. В разделе, отвечающем за подключение к дочернему процессу, измените его так, чтобы тот без завершения повторно пытался обработать то же событие.

## Отправка выходных данных

boxrig UI передаёт ввод с клавиатуры в boxrig core, но не определяет, куда отправлять сгенерированные данные вывода. Данные вывода необходимо получить на стороне приложения и отправить, например, в дочерний процесс. Ответ на запросы из терминала также содержится в этих же данных вывода.

Поскольку дочерний процесс ещё отсутствует, здесь мы записываем данные в стандартный вывод приложения для проверки. Пожалуйста, добавьте следующую функцию до `main()`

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

До `boxrig_ui_model_synchronize()` цикла событий добавьте следующее

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

Выполните сборку и запустите, затем введите буквы и цифры в окне boxrig UI. Если эти буквы и цифры будут выведены в терминале, из которого произошёл запуск, значит, всё прошло успешно. Чтобы отобразить введённые символы в окне boxrig UI, необходимо подать символы, возвращённые дочерним процессом, в качестве данных приёма.

Последовательность байтов, получаемая с помощью `boxrig_terminal_output_peek()`, управляется терминалом. Пожалуйста, потратьте её с помощью `boxrig_terminal_output_consume()` в количестве, равном числу отправленных байтов. Этот код для проверки может ожидать записи в стандартный вывод. В последующих главах он будет заменён на обмен данными через PTY без ожидания.

## Обработка хост-элемента

Отрисовка символов и курсора обрабатывается boxrig UI, однако изменение заголовка окна и такие элементы хоста, как звонок, необходимо обрабатывать на стороне приложения. Здесь, как и в руководстве для core, обрабатывается только звонок, а остальные элементы хоста игнорируются.

В boxrig UI можно создать один интерфейс для получения хост-объектов для модели UI. Сначала добавьте следующее в объявление переменных в `main()`

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

После успешного создания терминала и компонентов, до начальной настройки, добавьте следующее

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

Далее добавьте следующие функции перед `main()`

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

Перед `send_output()` цикла событий добавьте следующее

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

В обработчик завершения также, перед уничтожением модели UI, добавляется следующее

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

Чтобы проверить, добавьте `\a` в конец фиксированной строки

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

При сборке и запуске, помимо отображения, требуется звуковой сигнал. То, будет ли звучать сигнал, зависит от настроек среды X11. Подробнее о настройках и работе см. [Описание функции сигнала Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html).

Также расходуются не поддерживаемые элементы хоста, а для запросов, требующих ответа, уведомляется об окончании с сообщением «недоступно». Это связано с тем, что если оставить в очереди элементы, которые не будут обработаны, со временем станет невозможно продолжать подачу принимаемых данных.

## Управление размером терминала и курсором

Количество строк и символов в терминале хранится в boxrig core. Положение и форма курсора также интерпретируются boxrig core, а отрисовку выполняет boxrig UI, поэтому приложению не требуется получать координаты курсора и рисовать его самостоятельно.

Например, если изменить фиксированную строку на приведённую ниже, курсор будет отображаться на позиции после строки

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

В первом примере мигание отключено. Здесь подключается стандартный адаптер poll, а мигание курсора и анимация изображений включаются. Общий runtime управляет часами и сроками и запрашивает кадры только тогда, когда необходимо изменить отображение. Со стороны приложения требуются обычная обработка событий и обработка кадров.

Сначала добавьте следующее в начало файла, перед всеми `#include`.

```c
#define _POSIX_C_SOURCE 200809L
```

Кроме того, добавьте следующие заголовки.

```c
#include <errno.h>
#include <poll.h>
```

Сначала добавьте adapter в объявление переменных в `main()`.

```c
boxrig_ui_animation_poll *animations = NULL;
```

Перед созданием компонента замените две строки, в которых в первом примере было отключено мигание, на следующую обработку.

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

В `cleanup` освободите adapter сразу после уничтожения component.

```c
boxrig_ui_animation_poll_destroy(animations);
```

Весь цикл событий заменяется на приведённый ниже. Он также включает обработку элементов хоста и данных вывода, добавленную в предыдущей главе.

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

Роль `boxrig_ui_animation_poll_dispatch()` — обновление отображения по истечении срока и запрос необходимых кадров. Отрисовка выполняется обычным `frame()`. Время начала новой полученной анимации изображений и синхронной отрисовки также определяется runtime при синхронизации модели.

`boxrig_ui_animation_poll_prepare_wait()` отражает срок действия runtime для обычного ожидания. При отсутствии цели ожидание является бесконечным. Пользователю не нужно вычислять период или время следующего мигания. Поскольку ручное обновление часов того же терминала также приводит к состоянию `BUSY`, в этом примере API обновления времени не вызывается.

Как описано в [объяснении очереди событий Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management), события также хранятся внутри Xlib. Если ждать только файловый дескриптор соединения, можно упустить обработку уже полученных событий, поэтому перед ожиданием также проверяется `XPending()`. Кроме того, в соответствии с [объяснением poll](https://man7.org/linux/man-pages/man2/poll.2.html), при истечении таймаута adapter также dispatch'ится в следующей итерации цикла.

После сборки и запуска, когда окну будет передан фокус, мигание курсора будет продолжаться без необходимости выполнять другие действия.

## Подстраиваться под изменение размера окна

Далее, в соответствии с изменением размера родительного окна, изменяются размеры компонента и терминала. boxrig UI вычисляет количество строк и символов на основе числа пикселей и фактического шрифта. На стороне приложения нет необходимости выполнять деление с использованием размера одной ячейки.

Изменение размера обрабатывается в следующем порядке

1. Из `ConfigureNotify` родительного окна получить фактически назначенную ширину и высоту.
2. Передаются его ширина и высота в `boxrig_x11_terminal_component_allocate()`.
3. В `boxrig_x11_terminal_component_take_layout_action()` получают изменения количества строк и символов.
4. Изменяет количество строк и символов в терминале и сообщает компоненту, что изменения той же ревизии завершены.
5. Синхронизирует модель UI и выполняет кадр.

Только уведомление об ассигнации не изменяет количество строк и символов в терминале. При подключении к дочернему процессу необходимо одновременно изменить размер целевого объекта связи, поэтому применение изменений ложится на приложение.

### Передача размера родителя компоненту

В первом коде начальная конфигурация задаётся внутри `main()`. Поскольку та же логика используется и для изменения размера, добавьте следующую функцию до `main()`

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

Ширина включает полосу прокрутки компонента. Даже при включённой полосе прокрутки не вычитайте эту ширину на стороне приложения — передавайте ширину родительского элемента без изменений.

В процесс выбора событий родительного окна добавляется `StructureNotifyMask`

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### Применить изменения количества строк и знаков

Замените `apply_grid_resize()` из первого кода на следующий `process_layout()`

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

`GRID_RESIZE` содержит новое количество строк и столбцов, а также ревизию, идентифицирующую это изменение. Поскольку `take_layout_action()` получает одно изменение только один раз, завершите применение, используя полученный `action.revision`.

`CONTENT_SIZE` — это запрос на изменение размера родительского элемента, например при смене шрифта. В этом упрощённом приложении принята политика сохранения выделенной области родителя, и отклонение выполняется с текущей шириной и высотой. Поскольку координаты функции завершения задаются с фиксированной запятой 26.6, значение `BOXRIG_UI_FIXED_ONE` умножается на количество пикселей и передаётся. В этом руководстве изменение шрифта посредством операций не добавляется.

### Изменение начальной конфигурации и цикла событий

Блоки начальной конфигурации в `main()` заменяются на следующие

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

Далее, в части обработки `UNRELATED` цикла событий, перед условием `FocusIn` добавляется изменение размера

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

После обработки события в конце цикла добавьте следующее

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

Поскольку при выполнении кадра новое требование к размеру может быть окончательно определено, добавьте тот же вызов сразу после успешного завершения `boxrig_x11_terminal_component_frame()`.

После сборки и запуска, при увеличении размера окна увеличивается и область отображения терминала. В следующей главе будет выполнено подключение дочернего процесса, и его количество строк и символов также будет приведено в соответствие с этим же изменением.

## Подключение к дочернему процессу

Приведённый выше код подаёт фиксированную строку в качестве принимаемых данных и записывает данные вывода, сгенерированные на основе ввода клавиш, в стандартный вывод. Это заменяется на обмен данными с дочерним процессом с использованием PTY. PTY — это устройство ввода-вывода, которое дочерний процесс может использовать как терминал.

Компонент boxrig UI не создаёт дочерний процесс или Pty. На стороне приложения осуществляется подключение библиотеки boxrig для POSIX и библиотеки сессий. Сессия подаёт полученные данные в boxrig core и отправляет выходные данные в Pty. Сессия также отвечает за хранение данных, которые удалось обработать лишь частично.

### Создание PTY и сеанса

Пожалуйста, добавьте следующий заголовок

```c
#include "boxrig/posix.h"
#include <signal.h>
```

В объявление переменных в `main()` добавьте следующее

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

До начальной настройки добавляются следующие операции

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

`boxrig_posix_pty_spawn()` запускает дочерний процесс, подключённый к PTY. Второй аргумент `"xterm"` — это тип терминала, который устанавливается в переменную окружения `TERM` дочернего процесса. `TERM` — это не переменная, указывающая количество строк и символов, а параметр, задающий предполагаемые особенности, такие как последовательности экранирования, используемые дочерним процессом.

Здесь удаляем объявления переменных `message` и `consumed` с фиксированными строками, а также `boxrig_terminal_feed()` в начальной конфигурации и проверку объема потребления. Кроме того, удаляем `send_output()` и его вызовы. Поскольку прием и отправку поручаем сессии, нельзя самостоятельно потреблять те же данные вывода.

### Уведомление дочернего процесса о размере терминала

В функции `process_layout()` из предыдущей главы изменяются только количество строк и символов для boxrig core. Чтобы сообщить дочернему процессу тот же размер, второй аргумент изменяется с `boxrig_terminal *terminal` на `boxrig_session *session`, а применение `GRID_RESIZE` заменяется на следующее

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

Обработку уведомления о завершении оставьте без изменений. Во всех местах, где вызывается `process_layout()`, также измените второй аргумент с `terminal` на `session`.

`boxrig_session_resize()` изменяет как PTY, так и терминал. Реализация PTY для POSIX использует `TIOCSWINSZ`, а в Linux изменение размера уведомляется группе процессов на переднем плане как `SIGWINCH`. Благодаря этому vim и другие программы, запущенные из оболочки, также могут получить новый размер. Подробнее см. [объяснение изменения размера TTY](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).

### Обработка коммуникаций и событий в рамках одного и того же цикла

В цикле событий необходимо ожидать как подключения X11, так и PTY. Результат ожидания передаётся сессии в следующем соответствии

| Интерес сессии | Условие ожидания через poll | Состояние готовности, передаваемое сессии |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | Повторить попытку для сохранённых принятых данных | Выполнить dispatch даже при отсутствии состояния готовности |

Порядок циклов также изменяется следующим образом

1. Обновить текущее время и продолжить приём и отправку с помощью `boxrig_session_dispatch()`.
2. Обрабатывает хост-элемент.
3. Передаёт события X11 компонентам и также обрабатывает события родительного окна.
4. Применить изменения количества строк и символов к сессии.
5. Синхронизирует модель UI и выполняет кадр. Сразу после этого также проверяет запрос на размер.
6. Проверить следующие условия связи и сроки анимации, а затем ожидать подключения X11 и PTY.

Если `boxrig_session_dispatch()` не может продвинуть ввод принятых данных, он освобождает место путём потребления хост-объектов или отправки вывода и повторяет попытку для сохранённых данных. Если просто смотреть только на `INTEREST_DISPATCH` и устанавливать время ожидания равным 0, цикл может продолжать выполняться даже тогда, когда место не освобождается. В готовой версии также проверяется, застрял ли предыдущий dispatch, были ли потреблены хост-объекты и продвинулась ли отправка.

X11-события, ставшие `BLOCKED`, также нельзя извлекать и сразу удалять. В готовой версии они сохраняются в `blocked_event`, и перед извлечением нового события то же самое событие повторно обрабатывается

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

Когда накопилось много сохранённых событий, даже если в Xlib есть последующие события, по этой одной причине цикл сразу не повторяется. Ожидается условие, при котором можно будет отправить данные в PTY, продвинуть кадр и повторить попытку. В течение этого времени уведомления о возможности чтения по X11-соединению также исключаются из числа объектов ожидания, чтобы избежать перезапуска из-за событий, которые пока нельзя извлечь. Поскольку внутри компонента также могут сохраняться входные данные, пока `frame.input_blocked` равен true и отправка не продвинулась, сдерживается и немедленное повторное выполнение через `additional_dispatch`. Ожидается, когда PTY станет доступным для записи.
Кроме того, обрабатывая события X11 по одному в каждом цикле, мы возвращаем выполнение к коммуникации и отрисовке даже в течение последовательности событий.

Сначала добавим в объявление переменных в `main()` переменные, хранящие события для повторной попытки и состояние готовности к связи

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

Далее замените весь цикл событий на приведённый ниже. В него также включена обработка изменения размера, перемещения фокуса и операций завершения.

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

Даже при получении уведомления о разрыве соединения PTY сессия будет считать себя завершённой только после считывания оставшихся принятых данных. Когда `dispatched.peer_closed` становится равным true, приложение также завершается.

### Добавить обработку завершения

В обработке завершения сначала прекращается приём событий компонентом, после чего компонент уничтожается. После уничтожения сессии дочерний процесс завершается и освобождаются его ресурсы. Измените следующий участок между обработкой уничтожения компонента и обработкой уничтожения модели UI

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

Поскольку сессия ссылается на терминал и PTY, она уничтожается раньше, чем любой из них. Поскольку одного лишь уничтожения PTY недостаточно для освобождения дочернего процесса, также вызывается `boxrig_posix_pty_wait()`. В этом упрощённом приложении принята политика принудительного завершения непосредственного дочернего процесса при завершении работы.

### Сборка и проверка работы

Список библиотек в Makefile будет изменён на следующий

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

Это указание для замены существующих `LIBBOXRIG` и `libraries`. Помимо существующего `LDLIBS`, добавьте `-lutil`, и сборка будет возможна, даже если имена исходного кода и исполняемого файла останутся прежними.

После сборки и запуска вместо фиксированной строки будет отображаться промпт оболочки. Если вы введёте `echo hello` и т. п., и результат появится в окне boxrig UI, значит, всё прошло успешно.

Затем, при выполнении `stty size`, отображаются количество строк и количество символов. В исходном состоянии значение — `25 80`. Измените размер окна, затем выполните команду ещё раз и убедитесь, что значение изменилось. При запуске vim и подобных программ также будет использоваться то же уведомление об изменении размера.

## Выбор отображения IME и подсказок для GTK и Wayland

`ime_policy` в настройках генерации вижетов GTK 3/4 выбирается из значения по умолчанию `BOXRIG_GTK_IME_AUTO`, обычного значения GTK `BOXRIG_GTK_IME_GTK` и прямого значения IBus `BOXRIG_GTK_IME_IBUS`. AUTO сопоставляет фактический бэкенд GDK, версию GTK, функции ввода Wayland и указанный модуль. В GTK 4 начиная с 4.23.4 предпочтение отдается стандартному вводу Wayland, соответствующему атрибуту морфемы, а в старых средах или на X11 осуществляется прямое подключение к заданному IBus.

Способ отображения кандидатов задаётся параметром `candidate_policy` настроек генерации. По умолчанию `BOXRIG_UI_CANDIDATE_AUTO` использует отображение кандидатов непосредственно в терминале через IBus, а по стандартному пути — отображение кандидатов ОС. `BOXRIG_UI_CANDIDATE_SYSTEM` требует отображения ОС, а `BOXRIG_UI_CANDIDATE_CLIENT` — отображения внутри терминала. CLIENT выбирает IBus, доступный для автоматического выбора, но не перезаписывает явно указанный путь GTK или модуль. AUTO для GTK 4/X11 при указании SYSTEM обычно использует ввод GTK.

С помощью `boxrig_gtk3_terminal_widget_get_ime_state()` или `boxrig_gtk4_terminal_widget_get_ime_state()` можно узнать путь ввода, причину выбора, владельца отображения вариантов и причину недоступности. Публичный интерфейс находится в [общем заголовке ввода GTK](../../../include/boxrig/gtk/input.h). При неудачном подключении к IBus возвращается к обычному вводу, и не сообщается о том, что отображение вариантов доступно.

В нативном Wayland указываются `input_method` и `candidate_policy` из `boxrig_wayland_context_config`. По умолчанию для библиотеки используется `BOXRIG_WAYLAND_IME_WAYLAND`. Если требуется тот же автоматический выбор, что и в прилагаемом примере, укажите `BOXRIG_WAYLAND_IME_AUTO`. Настройки кандидатов совпадают с GTK. Фактический путь можно проверить с помощью диагностики контекста, а состояние кандидатов — с помощью `boxrig_wayland_terminal_component_get_diagnostic()`.

Варианты в терминале предоставляются как с использованием Cairo, так и OpenGL, и размещаются с учётом курсора и области отображения терминала. Отображается диапазон, включающий выбранный вариант. Если какая-либо строка не помещается полностью, указывается направление. Для управления используется ввод с клавиатуры IME, а клики и поворот колеса мыши по вариантам не передаются в стоящий за ними терминал. При потере фокуса варианты удаляются. Удаление отображения вариантов и правила подтверждения или отмены текста в процессе ввода регулируются отдельными настройками.

Кандидаты и текст в процессе ввода не включаются в основной текст screen или Pty терминала. В обычном терминале в Pty передаются только окончательные символы. Если у самого приложения есть документ для редактирования, владелец документа подключается с помощью API следующего раздела.

## Передача документа редактирования приложения в IME

В обычном терминале дочерний процесс, такой как оболочка, редактирует ввод. Окончательно выбранные символы из IME отправляются в PTY, и редактируемый документ не выводится на основе уже отображённого экрана. Если само приложение управляет основным текстом и курсором, можно использовать API редактируемого документа view.

Сохраните следующий пример как `editable_document.c`. Это пример, в котором проверяются публикация основного текста, синхронная замена и отклонение владельцем без открытия экрана. При встраивании в виджет, принимающий ввод от IME, также используется тот же владелец документа.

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

Выполняется следующей командой. Цель этого примера уже добавлена в существующий Makefile для руководства.

```sh
make editable_document
./editable_document
./editable_document --reject
```

При успехе отображается `前か語後 revision=2 cursor=9 pty=0`, при отклонении — `前かな後 revision=1 cursor=9 pty=0`. Запрос, применённый дважды в одном поколении ввода, становится `BOXRIG_UI_STALE`, и основной текст не изменяется дважды. Здесь публикуется весь основной текст. В крупных документах публикуется конечное окно, включающее курсор и anchor, а в `context_offset` указывается абсолютное байтовое положение начала окна.

### Подключение к виджету и владение им

При подключении к фактическому вводу view, сгенерированный в приведённом выше примере, заменяется на view компонента. Это пример получения места подключения документа с помощью компонента X11.

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

В GTK 3/4, а также в нативном Wayland используется `view()` соответствующего виджета или компонента. При отдельном использовании низкоуровневых адаптеров ввода для X11 и Win32 целевой объект указывается с помощью `set_editable_document()`. Для компонентов Win32 также требуется настройка `boxrig_win32_terminal_component_set_editable_document_provider(component, true)`.
Отображение документа и управление курсором приложения осуществляются владельцем документа. Опубликованная строка не отрисовывается автоматически на экране терминала.

Состояние основного текста и кольбэков принадлежит приложению, а view копирует публичный контекст. Ссылка на полученный документ имеет такую же продолжительность жизни, как и view. Строка внутри снимка является заимствованной и доступна для обращения только до следующего обновления состояния документа. При сохранении копируйте с использованием длины. Окно, возвращаемое `get_context()`, не обязательно завершается NUL в позиции, соответствующей указанной длине.

Колбэк синхронизации сопоставляет идентификатор документа запроса, revision тела и абсолютный диапазон байтов и выполняет замену только один раз. Перед возвратом `BOXRIG_UI_OK` тело обновляется, причём принимаются переданный следующий revision и позиция курсора. При возврате ошибки тело не изменяется. Ожидание обработки можно вернуть через `BOXRIG_UI_BUSY`. Внутри колбэка не выполняются ожидание ввода-вывода, повторный вход в цикл событий, обновление API документа и уничтожение view.
Если удаление на уровне символов относится к части составного символа, boxrig приводит его к замене всего графема, включая сохраняемые символы, и только затем передаёт результат.

После изменения основного текста на стороне приложения инкрементируют revision и публикуют заново. Если меняется только курсор, обновляются только значения cursor и anchor. Revision основного текста остаётся прежним. Поколение ввода, управляемое boxrig, отдельно от revision основного текста и отключает запросы IME до смены документа или изменения курсора. Для явного отмены ввода используется `boxrig_ui_editable_document_invalidate_input()`.
Операция удаления документа — `clear()`. Перед освобождением состояния владельца снимите регистрацию с помощью `set_apply_handler(document, NULL, NULL)`. Проверяйте возвращаемое значение каждой операции, а повторные попытки, ожидающие обработки, также выполняйте из обычного frame/dispatch.

### Разница между предоставлением контекста и редактированием

Если использовать только `publish_context()`, то контекст предоставляется, а при регистрации синхронного владельца можно принимать запросы на редактирование от GTK, Wayland и соответствующего XIM. Пустой документ и пустой выбор также допустимы. С помощью `capabilities()` можно отдельно проверить наличие контекста, синхронного редактирования и непустого выбора. Это значение является возможностью на стороне документа и не гарантирует поддержку со стороны подключаемого IME. Если документ, имеющий только контекст, откажется от удаления, GTK, Wayland и XIM не будут передавать последующие подтверждаемые символы в PTY.

Win32 предоставляет контекст через `IMR_DOCUMENTFEED` и обрабатывает повторную трансформацию явно указанного выбора в рамках существующего асинхронного запроса. Запрос извлекается с помощью `take_replacement()`, а результат применения к основному тексту один раз возвращается с помощью `complete_replacement()`. Простая регистрация синхронного владельца не приводит к переключению обычного подтверждения IME Win32 на ввод документа. Обычный символ подтверждения, как и прежде, отправляется в PTY.

По умолчанию лимит контекста составляет 64 KiB, а для выделения и замены — 4 KiB. При публикации, если лимит превышен, операция завершается неудачей, и сохраняется предыдущий документ. Окно, передаваемое в Wayland и XIM, имеет максимальный размер 4000 байт. Если не удаётся зарезервировать диапазон, включающий как курсор, так и anchor, поддержка отсутствует. GTK и Wayland не передают контекст, содержащий NUL, а XIM возвращает отсутствие поддержки для диапазона запроса, содержащего NUL или символы, которые невозможно представить с помощью локали. Список проверенных версий IME, ограничения на позицию выделения и поведение при отсутствии поддержки см. в [таблице соответствия](../compatibility.md#синхронное-редактирование-с-окружающими-строками-ime).

## Дальнейшее улучшение

Теперь готов упрощённый терминал с использованием boxrig UI. Отображение символов и декоративных элементов, ввод клавиш, управление мышью и т. п. переданы компонентам, а в приложении связаны родительское окно, цикл событий, обмен данными и изменение размера.

Если необходимо добавить дополнительные функции, следующие варианты могут быть рассмотрены

| Пункт улучшения | Направление реализации |
| :--- | :--- |
| Полоса прокрутки | Возвращает настройки компонента к значению по умолчанию `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD`. В начальную ширину также включается область полосы прокрутки |
| Заголовок окна или буфер обмена | Используется `boxrig_x11_host_adapter` для обработки хост-элемента. Указывается владелец родительского окна и данных выбора, а также настраиваются разрешённые операции |
| Изменение шрифта | Используется `boxrig_x11_terminal_component_set_font_specification()`. Если также разрешается изменение размера родителя, `CONTENT_SIZE` завершается до фактического выделения памяти |
| Обработка дочернего процесса при завершении | Добавляется подход к поэтапному отправлению запроса на завершение и сбору вместо принудительного завершения |
| Другие оконные системы | Используется boxrig UI для Win32, GTK и Wayland. Связь между моделью UI и терминалом общая, а способы передачи событий и размещения различаются |

Подробности публичного API см. в [общем заголовке boxrig UI](../../../include/boxrig/ui/view.h) и [заголовке компонента X11](../../../include/boxrig/x11/component.h). Реализация с подключением большего числа функций приведена в [примере терминального приложения](../../../examples/boxrig_term/).

---

## Приложение — Готовый упрощённый терминал

Полная версия этого руководства — это [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c), общая с японской версией. Начальный размер составляет 80 символов x 25 строк. При отсутствии указания аргументов запускается `/bin/sh -i`. В полной версии, чтобы было удобнее протестировать работу, также предусмотрена возможность указать другую команду через аргумент.

Из корня репозитория можно выполнить сборку и запуск следующим образом

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

Если вы хотите попробовать другую команду, запустите её, например, следующим образом

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

[Makefile](../../ja/step-by-step/Makefile) в той же директории, что и исходный код, выполняет сборку как готовой версии `simple_core_term` для core, так и готовой версии `simple_ui_term` для boxrig UI.

---

## Приложение — Поддержка других платформ

### Wayland

В нативном Wayland приложение управляет `wl_display` соединения, выделенной очередью событий и родительской поверхностью. Когда контекст управления соединением, созданный с помощью `boxrig_wayland_context_create()`, станет READY, с помощью `boxrig_wayland_terminal_component_create()` создаётся дочерняя поверхность под родительской.

После dispatch специальной очереди вызывается `boxrig_wayland_context_dispatch()`, модель синхронизируется, и продвигается `frame()` компонента. Размер передаётся в `allocate()` в логических координатах surface, а цель отрисовки, соответствующую масштабу отображения, готовит компонент. Изменения размещения, требующие родительского commit, принимаются с помощью `take_host_action()`, а после commit родителя завершение сообщается через `complete_parent_commit()`. Пока освобождается цель отрисовки или ожидается callback frame, возвращаются к ожиданию событий.

При завершении прекращаются регистрация в режиме ожидания и обработчики возврата, затем компонент и context уничтожаются в этом порядке, после чего освобождаются родительская surface, очередь и display. Обработка терминала и модели совпадает с основным текстом. Пример генерации и подключение в режиме ожидания см. в [native Wayland](../platforms/wayland.md).

### OpenGL

Если заменить функцию генерации X11 на `boxrig_x11_opengl_terminal_component_create_child()`, можно создать дочернее окно, отображаемое с помощью OpenGL. Родительское окно, `allocate()`, передача событий, синхронизация модели и `frame()` совпадают с примером для X11. Компонент управляет контекстом отрисовки и ресурсами отображения, а пока требуется ожидание завершения отрисовки, возвращается к ожиданию событий. При завершении компонент уничтожается раньше родительского окна и display.

В Wayland существует `boxrig_wayland_opengl_terminal_component_create()`, а в Win32 — `boxrig_win32_opengl_terminal_component_create_child()`. Используются родитель, позиционирование, обработка событий и порядок уничтожения для каждой среды. Для отрисовки на фреймбуферы (FBO) или текстуры, принадлежащие приложению, см. описание рендерера отдельно ниже и [способ отрисовки](../renderers.md#подготовить-цель-отрисовки-opengl).

### Проверка подключения OpenGL для GTK 3/4

Минимальный драйвер для отображения терминала в GtkGLArea можно собрать для каждой версии GTK. Текущий драйвер отображает фиксированный содержимое терминала, проверяет пиксели и диагностику, после чего завершается.

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

Первый аргумент выбирается из `cairo`, `prefer` и `require`. Каждый из них соответствует фиксированному использованию Cairo, приоритету OpenGL и обязательному использованию OpenGL. Значение `none` для второго аргумента означает обычный режим работы. При `context` имитируется неудача создания контекста, а при `capability` — отсутствие необходимых функций GL. `prefer` проверяет отображение с использованием Cairo, а `require` — возврат диагностики без завершения отрисовки.
Это аргументы драйвера для проверки.

В публичных виджетах GTK 3/4 `render_policy` устанавливается до генерации. Значение по умолчанию — фиксированный Cairo. В следующем примере предпочтение отдается GL, а при недоступности возвращается к Cairo.

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

Подготовка GL происходит во время realize через GTK и во время отрисовки, поэтому сразу после создания `active_backend` равен `NONE`. Как и прежде, вызовите `frame()` и верните управление в цикл событий GTK. Путь после отображения и причину ошибки можно получить с помощью `boxrig_gtk3_terminal_widget_get_render_state()`. Если использование GL невозможно по обязательному правилу и нет более раннего пути отрисовки, позволяющего продолжить, `frame()` завершится ошибкой.
Даже если по политике приоритетов вернуться к Cairo, диагностика GL останется. В GTK 4 замените `gtk3` на `gtk4` и `Gtk3` на `Gtk4` в том же примере.

В примерах обеих версий при запуске можно сделать следующий выбор

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` — приоритет OpenGL, `opengl` — OpenGL обязателен. Фактический путь отрисовки и диагностика записываются в стандартный вывод. При запуске примера с `BOXRIG_RENDERER_DEMO=1` переключение можно выполнить и во время выполнения. `Ctrl+Shift+F6` — фиксация на Cairo, `Ctrl+Shift+F7` — приоритет OpenGL, `Ctrl+Shift+F8` — OpenGL обязателен.
Во время переключения выводится `render-pending=1`, после завершения — `render-pending=0`, при этом сеанс терминала поддерживается.

Во время выполнения переключайте с помощью `set_render_policy()`. Вызывайте его из собственного потока GTK, вне `frame()` и вне процесса отрисовки GTK.

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

При получении запроса `pending` становится true, а после завершения отрисовки всего экрана на целевом бэкенде — false. Во время ожидания продолжайте вызывать `frame()` и обрабатывать события GTK. `active_backend` обновляется только после успешной отрисовки на целевом бэкенде. При неудачной подготовке сохраняется предыдущий путь, по которому можно продолжить, а ошибка записывается в `status` и `reason`. То же самое применяется при переключении с GL на Cairo.
При повторном выборе неудачной политики GL будет предпринята попытка инициализации. В обычной обработке кадров повторная попытка не выполняется автоматически. При изменении только способа отрисовки модель терминала, view, позиция в истории прокрутки, выбор, синтез IME и фактический размер ячейки сохраняются.

Для GL-отрисовки требуется OpenGL ES 3.0 и выше или десктопный OpenGL 3.3 core и выше. В GTK 3 в первую очередь запрашивается ES. Если он недоступен, пробуется десктопный GL. Фактический API также зависит от [общего контекста GDK](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c). В качестве цели отрисовки можно использовать RGBA по 8 бит на канал, sRGB8 alpha8 или непрозрачный RGB8. Мультипробы использовать нельзя. Непрозрачный путь GTK 3 — это RGB8 без альфа-канала. Для прозрачного отображения требуется цель отрисовки с альфа-каналом.
Политику требований и эффективный путь различают с помощью [общих на GTK настроек отрисовки](../../../include/boxrig/gtk/rendering.h). В GTK 4 [две API разрешаются в GtkGLArea](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html), и GTK выбирает API в зависимости от среды выполнения. API GL-контекста, проверенного в последний раз, можно определить по `is_gles` состояния отрисовки, а в `graphics-api` примера отображается `OpenGL` или `OpenGL ES`. GL-контекст и окончательную композицию управляет GTK, а boxrig отрисовывает терминал на полученной цели отрисовки.
Пользователь должен управлять виджетами в собственном потоке GTK и поддерживать модель терминала в живом состоянии до уничтожения виджетов. GL-ресурсы, принадлежащие виджетам, освобождаются при переключении или вызове unrealize, а при повторном отображении они создаются заново на основе содержимого терминала. Пользователю не требуется уничтожать GL-контекст GTK или цель отрисовки, а также самостоятельно заменять буферы. `GSK_RENDERER` в GTK 4 — это настройка собственного метода синтеза GTK. Способ отрисовки boxrig выбирается с помощью `render_policy`.
Даже если текстуры на стороне GTK заменяются, неизменённые части терминала передаются из буфера хранения boxrig.

Встраивание OpenGL в библиотеку GTK по умолчанию включено при `GTK_OPENGL=1`. Результаты, предназначенные исключительно для Cairo, можно создать с помощью `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...`. Даже в этой конфигурации доступны API стратегии отрисовки. При приоритете GL происходит возврат к Cairo, а генерация при обязательном использовании GL становится `UNAVAILABLE`. Причина диагностики — `NOT_BUILT`. Помимо собственных зависимостей GTK, не требуются заголовочные файлы boxrig для GL и libepoxy.
В конфигурации с поддержкой OpenGL при статической линковке требуется libepoxy. Восстановление Cairo во время выполнения не гарантирует запуск в случае отсутствия библиотеки, к которой производится линковка.

### Win32 (GDI)

`boxrig_win32_terminal_component_create_child()` создаёт дочернее окно под `HWND` существующего родительского окна. Приложение должно подготовить родительское окно и цикл обработки сообщений, а также выполнить `pretranslate_message()`, синхронизацию модели и `frame()`. Область клиента передаётся в `allocate()`, а окончательная сетка отображается в терминале и в PTY.

Если дополнительной обработки нет, ожидается уведомление о сообщении или связи. После прекращения регистрации в режиме ожидания и ввода в созданном потоке UI компонент уничтожается, а ресурсы модели, терминала и родителя освобождаются. Пример генерации и обработку завершения отрисовки см. в [Win32](../platforms/win32.md).

### Direct3D 11

`boxrig_win32_d3d11_terminal_component_create_child()` возвращает компонент, общий со стандартным Win32, и управляет отрисовкой дочернего окна на GPU. Ввод, `allocate()`, синхронизация модели и `frame()` такие же, как в стандартном Win32. Ожидается `activity_handle()` вместе с сообщением, а после уведомления завершение отрисовки обрабатывается с помощью `dispatch_activity()`. Генерация, отрисовка и уничтожение выполняются на созданном потоке UI, а родитель и модель сохраняются до уничтожения компонента.

При композиции на texture, принадлежащую приложению, используется рендерер Direct3D 11, который управляет устройством, целью отрисовки, а также приёмом или отменой результата отрисовки. Для подключений по каждому случаю использования см. [компонент Direct3D 11](../d3d11-component.md) и [рендерер Direct3D 11](../d3d11-renderer.md).

---

## Приложение — Использование рендерера

Компонент объединяет размещение в окне, ввод, шрифты, цель отрисовки и завершение отображения. Если терминал нужно синтезировать на FBO или texture, принадлежащих приложению, используется только рендерер.

При отдельном использовании модуля отрисовки приложение создаёт цель отрисовки, синхронизирует размещение представления UI, подготавливает кадры, принимает или отменяет результат отрисовки и управляет сроком жизни ресурсов. Сам модуль не выводит изображение в окно, не меняет буферы местами, не считывает пиксели обратно и не ждёт завершения операций.

Пример отрисовки в FBO OpenGL, пример отрисовки в текстуру Direct3D 11. Для общей обработки кадров см. [способ отрисовки](../renderers.md).
