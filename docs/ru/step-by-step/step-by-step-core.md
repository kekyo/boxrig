# Реализация простого приложения терминала (core)

[English](../../en/step-by-step/step-by-step-core.md) · [العربية](../../ar/step-by-step/step-by-step-core.md) · [Español](../../es/step-by-step/step-by-step-core.md) · [Français](../../fr/step-by-step/step-by-step-core.md) · [हिन्दी](../../hi/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md) · [한국어](../../ko/step-by-step/step-by-step-core.md) · [Português](../../pt/step-by-step/step-by-step-core.md) · Русский · [简体中文](../../zh-CN/step-by-step/step-by-step-core.md)

Библиотека boxrig core выполняет парсинг и интерпретацию последовательностей байтов, необходимых при реализации приложений терминала. В составе boxrig имеется более высокоуровневая библиотека boxrig UI. Ниже кратко показаны различия

- boxrig core разбирает и интерпретирует последовательности байтов. Библиотека не привязана к определённой среде и не имеет внешних зависимостей. Поэтому её можно использовать и на устройствах или платформах, для которых в boxrig нет встроенной поддержки. Управление дисплеем, приём ввода и обработку проходящего через эти устройства текста реализует приложение.
- boxrig UI использует boxrig core для вывода на экран и приёма ввода с конкретных устройств. С помощью API библиотеки можно встроить в приложение виджет X11 или элемент управления Win32 и управлять им с помощью нескольких строк кода.

Это руководство является учебным материалом для поэтапной реализации приложения терминала, работающего в среде X11, на основе публичного API boxrig core. Как показано выше, прямое использование boxrig core требует операций очень низкого уровня, поэтому оно не подходит для обычных разработчиков. Если вы хотите добавить функциональность терминала в своё приложение, рекомендуется сначала ознакомиться с [руководством для boxrig UI](./step-by-step-ui.md).

Целевая аудитория — разработчики, понимающие язык C (C99).

В дальнейшем, за исключением случаев, когда требуется особое различение, boxrig core будет обозначаться просто как "boxrig".

---

## Основы boxrig и общий поток данных

boxrig управляется непрозрачной структурой под названием `boxrig_terminal`. Она создаётся с помощью `boxrig_terminal_create()` и связывается с управлением обработкой терминала.

При подаче принятых данных (например, стандартного вывода из дочернего процесса) с помощью функции `boxrig_terminal_feed()` они обрабатываются, и возвращается несколько следующих результатов

| Тип результата | Содержимое |
| :--- | :--- |
| Ячейка или область dirty | Данные, относящиеся к отрисовке символов. Ячейка представляет область, соответствующую одному символу области отображения, и в ней указываются код символа и его атрибуты. Область dirty обозначает диапазон, отображение которого отключено и для которого определено, что требуется повторная отрисовка |
| Элемент хоста | Данные, относящиеся к функциям, которые должны выполняться в терминале. К ним относятся, например, содержимое специальных кодов и последовательностей экранирования. Это указания, вызывающие в терминале особые эффекты |
| Выходные данные | Это другие данные, которые не были интерпретированы. Как правило, они отправляются в стандартный ввод дочернего процесса и обрабатываются как информация о допустимом вводе клавиш. К этой категории относятся текстовые строки, такие как "ABC", не имеющие специальных эффектов |

Кроме того, необходимо подавать данные, которые следует отправить (данные взаимодействия). Это делается с помощью таких функций, как `boxrig_terminal_send_*()`, которые используются для обработки отрисовки, соответствующей вводу клавиш и т. п., а также для генерации данных вывода.

Возможно, вам покажется, что достаточно просто отправить данные получателю, однако среди последовательностей экранирования бывают случаи, когда необходимо интерпретировать отправляемые данные и на них реагировать, либо когда часть отправляемых данных нужно вернуть в качестве данных вывода. Поэтому отправляемые данные также обязательно должны проходить через boxrig.

Ниже приведена простая схематическая диаграмма

```mermaid
flowchart LR
    received["Дочерний процесс<br/>Стандартный вывод"] --> receiver[boxrig]
    receiver["Входящие данные<br/>Реализуете вы"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["Ввод с клавиатуры X11<br/>Реализуете вы"] -->|"boxrig_terminal_send_key()"| core
    core -->|"Ячейки или области для перерисовки"| renderer["Код отрисовки<br/>Реализуете вы"]
    renderer --> window["Окно X11"]
    core -->|"События и запросы к хосту"| control["Управление терминалом<br/>Реализуете вы"]
    core -->|"Выходные данные"| sender["Отправка данных<br/>Реализуете вы"]
    sender --> target["Дочерний процесс<br/>Стандартный ввод"]
```

### Основная часть обработки загрузки данных

Сначала мы рассмотрим способ подачи данных в boxrig. Ниже приведено объявление `boxrig_terminal_feed()`

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes` и `length` указывают данные для ввода, которые необходимо передать. `boxrig_terminal_feed()` является синхронной. Ввод можно разбивать на любых границах байтов. Если возвращаемое значение равно `BOXRIG_STATUS_WOULD_BLOCK`, необходимо повторить попытку с теми же байтами, начиная с неиспользованной позиции, на которую указывает `consumed_out` в следующий раз.

> boxrig требуется одновременно обрабатывать принимаемые данные (стандартный вывод из дочернего процесса), данные взаимодействия (ввод клавиш и т. п.) и отправляемые данные (стандартный ввод дочернего процесса), поэтому обратите внимание, чтобы не путать их.

Для ввода данных взаимодействия используются функции вроде `boxrig_terminal_send_*()`. Ниже приведена функция `boxrig_terminal_send_key()`, которая применяется при вводе данных о нажатии клавиш

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

Здесь мы пока не будем подробно останавливаться на этом, но при возникновении взаимодействия с пользователем, вызвав такую функцию, можно передать данные об этом взаимодействии в boxrig.

### Интерпретация вывода boxrig

boxrig не уведомляет о результатах обработки с помощью коббека. После подачи данных результаты нужных типов получаются из соответствующих функций.

Обычно терминал выполняет отрисовку в оконной системе, однако информацию о символах, подлежащих отрисовке, можно получить из «ячейки».

Можно считать, что терминал полностью заполнен ячейками, определяемыми числом строк и числом символов. Например, в терминале размером 80 символов на 25 строк будет 2000 ячеек, и каждая из них будет содержать данные символа и его оформления.

Простой способ отрисовать экран по содержимому ячеек — получить данные обо всех ячейках и нарисовать их по очереди. Для этого удобно использовать `boxrig_terminal_get_cell()`.

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

С помощью `row` и `column` можно получить информацию о ячейке в указанной позиции. Полученный `boxrig_cell_view` содержит строку UTF-8 для отображения, ширину ячейки, цвет, оформление и т. д. Эти данные представляют собой режим только для чтения, принадлежащий boxrig, и остаются действительными до следующего изменения состояния `terminal`. `boxrig_cell_view` — это структура следующего вида (частично опущено)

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

Кроме того, здесь содержится разнообразная атрибутивная информация, но достаточно понимать, что в ячейке хранится именно такая информация. Иными словами, если получать информацию о каждой ячейке размером 80 символов на 25 строк и при этом отрисовывать символы на экране отрисовки X11, то можно отобразить экран терминала.

> Если использовать информацию о загрязнённых областях, можно реализовать отрисовку более эффективно, однако здесь загрязнённые области пока не рассматриваются. Кроме того, выходные данные (данные, которые следует отправить дочернему процессу) также пока не рассматриваются.

## Реализация первой версии

Вы готовы использовать boxrig. Первая версия предназначена для отрисовки и отображения в терминале указанной строки "Hello boxrig!".

Это реализация очень простого приложения X11, которое не запускает дочерний процесс, не выполняет ни отправку, ни приём данных и совсем не принимает никакого взаимодействия, но, думаю, по этому можно понять общий порядок действий.

Сохраните приведённый ниже код как `simple_core_term.c`.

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

> То, что приведённый выше код, в частности `boxrig_terminal_feed()`, вызывается только один раз, — это крайне странная реализация. Если исходить из реального терминала, необходимо повторно подавать с помощью `boxrig_terminal_feed()` последовательные данные вывода дочерних процессов, а также ввод пользователя с клавиатуры. Обратите внимание, что поскольку это первый пример реализации в данном руководстве, он сильно упрощён.

> Также обратите внимание, что очень многие функции, предполагаемые для терминала, практически игнорируются. Например, вы, возможно, заметили, что в текущем виде невозможно поддержать многоязычный отображение и что невозможно адаптироваться к размеру окна.

Для сборки требуется ссылка на `boxrig/terminal.h` и подключение `libboxrig.a`. Ниже приведён пример простого Makefile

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

## Эффективная отрисовка ячеек

В первой версии программа перебирала все ячейки и рисовала каждую из них на экране терминала.

Этот способ достаточно хорошо подходит для отображения в терминале, однако даже если изменяется лишь один символ в терминале, при 80 символах в строке и 25 строках каждый раз будет выполняться отрисовка 2000 ячеек, что приводит к высокой нагрузке на отрисовку. Поскольку при типичном использовании терминала предполагается, что каждый введённый пользователем символ будет немедленно отображаться, пользовательский опыт ввода становится крайне плохим.

Изначально следовало бы выполнять отрисовку только тех ячеек, в которых произошли изменения. В boxrig существует способ перечислить только изменённые ячейки, и при использовании этого способа можно значительно сократить затраты.

Вместо перечисления всех ячеек с помощью `boxrig_terminal_get_cell()` вычисляется недействительная область с использованием `boxrig_terminal_take_dirty()`, который перечисляет область с изменениями.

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

`boxrig_terminal_take_dirty()` удаляет полученную область dirty из очереди. Следовательно, рендерер выполняет отрисовку возвращённого диапазона, а затем получает следующую область dirty.

Показан улучшенный вариант реализации части отрисовки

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

Функцию `XClearWindow()`, которая очищала весь экран, заменена на `XClearArea()`, очищающую только целевую ячейку. При очистке фона ячейки, в которой были символы, предотвращается оставление прежних символов на экране. Если последний аргумент установить в `False`, дополнительные события Expose, вызванные этой очисткой, не генерируются. Подробнее см. раздел «Clearing Areas» в [справочнике Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Поскольку эта функция получает строки и столбцы из области dirty, аргументы `rows` и `columns` стали не нужны. Обработку Expose из первого примера реализации также замените следующим образом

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

Expose — это запрос на повторную отрисовку содержимого окна, и он не указывает на то, что содержимое ячеек изменилось. В этом случае с помощью `boxrig_terminal_invalidate()` все ячейки становятся объектами повторной отрисовки. В остальных случаях после ввода данных можно вызвать `draw_terminal()`, чтобы отрисовать только изменённые ячейки.

## Загрузка данных взаимодействия

Теперь реализована базовая обработка рендеринга терминала. Далее — обработка, предназначенная для передачи в boxrig информации, соответствующей взаимодействию пользователя.

> В настоящее время "Hello boxrig!" обрабатывается как эмулированный стандартный вывод из дочернего процесса, но аналогичным образом необходимо эмулированно реализовать действие по отправке данных в стандартный ввод дочернего процесса. Реализацию этого мы проведём в следующей главе, а пока реализуем часть, которая передаёт ввод пользователя в boxrig.

В качестве примера данных взаимодействия приводится `boxrig_terminal_send_key()`. Эту функцию необходимо вызывать при возникновении данных о вводе клавиш

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` — это структура, формирующая информацию о данных ввода клавиш. Например, она генерируется следующим образом

```c
//  Подготовка данных ввода клавиш (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // Обычная клавиша
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // Нажата клавиша
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Клавиша Ctrl
    .text = "\x03",                         // Ключ как строка
    .text_length = 1,
};

// Подача данных о вводе клавиш
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` содержит не просто данные простых ASCII-символов, а также сопутствующую информацию, такую как модификаторные клавиши. Благодаря этому boxrig может точно определять состояние клавиатуры, которой управляет пользователь.

Аналогичным образом, другие функции `boxrig_terminal_send_*()` также передают boxrig подробную информацию о различных взаимодействиях пользователя и используются в качестве триггера для реализации работы терминала. Иными словами, некоторые из этих функций могут применяться выборочно, и функции, которые не вызываются, не отражаются в терминале.

Например, `boxrig_terminal_send_mouse()` обеспечивает взаимодействие с помощью управления мышью, однако если эту функцию не вызывать с помощью мыши, терминал не будет реагировать на действия мыши.

Далее осуществляется распознавание ввода клавиш пользователя, вызывается `boxrig_terminal_send_key()`, и boxrig уведомляется о данных взаимодействия с клавишами.

Сначала добавьте следующие заголовки и функции перед `main()`. Здесь рассматривается базовая раскладка клавиатуры для ввода символов ASCII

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

Обычные клавиши с символами представляются как `BOXRIG_KEY_NONE` и информация о символе, а для Enter и клавиш со стрелками указывается значение, соответствующее `key`. В случае Ctrl+C `codepoint` также равен `'c'` до преобразования в код управления. В `text` сохраняется строка, возвращённая X11, а boxrig генерирует данные для отправки вместе с информацией о модификаторах. Поскольку информация о базовом массиве отсутствует, `base_layout_codepoint` оставляется равным начальному значению 0.

Поскольку `XLookupString()` возвращает строку в кодировке Latin-1, в этом примере не принимаются символы, отличные от ASCII. Кроме того, при назначении модификаторов предполагается использование Shift, Control, Caps Lock, а также Alt, назначенного Mod1. Подробнее см. разделы [«Using Keyboard Utility Functions» и «Using Latin-1 Keyboard Event Functions» в руководстве Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Далее заменим `XSelectInput()` в `main()` так, чтобы также принимались события нажатия клавиш

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

В цикле событий добавьте следующую обработку в качестве `else if` после обработки Expose. Обработка завершения на основе исходного ClientMessage будет выполняться после этого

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

На данном этапе данные, сгенерированные на основе ввода клавиш, накапливаются в очереди вывода boxrig. Поскольку boxrig не выполняет автоматического эхо-вывода, только этот код не приведёт к отображению символов введённых клавиш в терминале.

Когда очередь вывода заполняется, возвращается `BOXRIG_STATUS_WOULD_BLOCK`, и пример на этом этапе завершается с отображением ошибки.

## Отправка выходных данных

Поскольку в предыдущей главе стало возможным подавать ввод с клавиатуры в boxrig, boxrig может подготовить данные вывода, которые необходимо отправить.

Выходные данные обращаются с помощью `boxrig_terminal_output_peek()` как последовательность байтов

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` принадлежит boxrig и действителен только до следующего изменения состояния `terminal`. При передаче в `boxrig_terminal_output_consume()` количества байт, полученных получателем, столько же байт удаляется из очереди

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

Если не удалось отправить всё сразу, удаляются только те байты, которые действительно были отправлены, а оставшаяся часть отправляется в следующий раз. Благодаря этому механизму данные, сгенерированные на основе ввода клавиш, и данные ответа на последовательности экранирования могут отправляться в том порядке, в котором они были сгенерированы.

Здесь, поскольку реальный дочерний процесс ещё не запускался и не управлялся, данные, которые следует отправить, просто выводятся в стандартный вывод (этого приложения), чтобы можно было проверить работу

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

Пожалуйста, добавьте этот заголовок и функцию до `main()`. Значение, возвращаемое `write()`, — это количество записанных байтов. Столько же байтов удаляется из очереди вывода. Если остались байты, в следующей итерации цикла повторно вызовите `boxrig_terminal_output_peek()` и отправьте их.

Прерывание по сигналу `EINTR` повторяется, а все остальные неудачи записи возвращаются вызывающей стороне. Подробнее см. [описание `write()` в Linux man-pages](https://man7.org/linux/man-pages/man2/write.2.html).

После завершения ветвлений Expose, KeyPress, MappingNotify и ClientMessage цикла событий добавьте следующую обработку в конец `while (running)`

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

Теперь строка байтов, сгенерированная на основе ввода клавиш, каждый раз записывается в стандартный вывод приложения. Здесь не предполагается NUL-терминация строки. Полученная строка байтов, включая коды управления, передаётся без изменений.

В окне boxrig по-прежнему отображается "Hello boxrig!", и введённые символы должны выводиться в терминал, с которого было запущено приложение.

## Обработка хост-элемента

На этом этапе мы реализовали отображение простого "Hello boxrig!" в терминале, а также вывод введённой клавиши в стандартный поток вывода приложения.

Теперь мы смогли построить минимальную внутреннюю структуру с использованием boxrig. Далее мы будем дополнительно приводить её в вид, соответствующий терминалу.

Сначала настроим обработку «хост-элементов», которые не рассматривались до сих пор.

Хост-элемент — это информация, предназначенная для воздействия на терминал помимо текстовых символов, которые должны отображаться в терминале. Ниже приведены несколько примеров

| Тип | Содержимое |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | Получен код звонка. Обычно это приводит к генерации короткого звука (звонка, пибопа и т. п.) на терминальной машине |
| `BOXRIG_HOST_ITEM_TITLE` | Получена информация об изменении заголовка окна или значка |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | Получен URI, указывающий на текущий каталог дочернего процесса |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | Получен запрос на запись данных в буфер обмена |

Помимо вышеуказанного, существует множество различных сведений об элементах хоста. Эти сведения получаются с помощью `boxrig_terminal_host_item_peek()`, а сведения, полученные с помощью `boxrig_terminal_host_item_consume()`, удаляются из очереди. Эта последовательность операций аналогична методу передачи данных.

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

В `boxrig_host_item` хранится информация об элементе хоста. Ниже приведено содержимое (частично опущено)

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

Поскольку в `BOXRIG_HOST_ITEM_BELL` нет дополнительной информации или условий проверки, достаточно убедиться, что `type` совпадает, чтобы определить момент воспроизведения звонка. Кроме того, поскольку звонок не требует уведомления о завершении, после обработки достаточно извлечь его из очереди, и процедура будет завершена.

Здесь показан код, реализуемый путем управления звуковым сигналом в X11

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

Пожалуйста, добавьте эту функцию до `main()`.

- `XBell(display, 0)` издаёт звонок с использованием базовой громкости, заданной для X-сервера. Подробнее см. описание функции `XBell()` в [справочнике Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).
- Здесь реализуется только звонок, а остальные типы расходуются и игнорируются. Для запросов, требующих уведомления об успешном завершении, завершение уведомляется как необработанное.

Для проверки работы строка, принимаемая в `main()`, заменяется следующим образом

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

В конце строки `\a` обозначает код BEL. Когда он поступает в `boxrig_terminal_feed()`, терминал создаёт запрос к хосту на подачу звукового сигнала. Добавьте следующий код в цикл событий непосредственно перед вызовом `XNextEvent()`.

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

Теперь при запуске отображается "Hello boxrig!", а также в X-сервер отправляется запрос на один разовый звонок колокола. Можно подтвердить, что код BEL не становится отображаемым символом, а обрабатывается как хост-элемент.

## Управление размером терминала и курсором

В примерах из предыдущих глав размер терминала задавался жёстко — 80 символов по ширине и 25 строк. Давайте улучшим структуру, исходя из того, что размер терминала может изменяться, и настроим отображение курсора.

> Реализация, которая бы фактически подстраивалась под размер окна, пока не выполнена.

boxrig обрабатывает последовательности экранирования, данные перемещения курсора, а также более базовые специальные коды, такие как возврат каретки и перевод строки, и постоянно управляет тем местом, где должен находиться курсор. Текущее состояние курсора можно получить с помощью `boxrig_terminal_get_cursor()`, а не через хост-элемент. На основе этой информации курсор отрисовывается на отображении терминала.

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

Поля `row` и `column` объекта `boxrig_cursor_view`, который извлекается, обозначают координаты ячейки, начинающиеся с 0. Поле `visible` указывает, следует ли в настоящее время отображать курсор. Также имеются сведения о форме курсора и его мигании, но здесь он отрисовывается как прямоугольная рамка без мигания.

До сих пор размер терминала фиксировался как 80 символов x 25 строк. Теперь мы улучшим реализацию так, чтобы использовался размер терминала, известный внутри boxrig, с применением `boxrig_terminal_size()`, который получает текущее количество строк и символов.

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

boxrig может применять очень детальные правила перемещения курсора под влиянием специальных кодов, последовательностей экранирования и т. п. Для корректной работы перемещения курсора необходимо постоянно знать размер терминала, поэтому лучше управлять процессом на основе информации от boxrig.

Отрисовку курсора следует выполнять после завершения цикла обработки грязных областей в `draw_terminal()`, непосредственно перед последним вызовом `XFlush()`. Это позволит избежать проблемы, при которой курсор стирается при отрисовке ячеек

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

Умножая размеры ячеек в строках и столбцах на пиксель, определяют положение курсора в той же системе координат, что и для символов. Поскольку рамка `XDrawRectangle()` включает правый и нижний края, из ширины и высоты вычитается 1, чтобы рамка помещалась в одну ячейку. Подробнее см. раздел «Drawing Single and Multiple Rectangles» в [справочнике Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

В текущей версии boxrig при перемещении курсора ячейки до и после перемещения включаются в область dirty. Поскольку процесс отрисовки, описанный в предыдущих главах, удаляет предыдущую рамку, а затем рисует рамку в текущей позиции, приложению не требуется сохранять предыдущую позицию курсора.

Даже при отображении перемещения курсора сначала подавайте полученные данные в `boxrig_terminal_feed()`, а затем вызывайте `draw_terminal()`. Не требуется интерпретировать код управления на стороне приложения или напрямую вычислять положение курсора.

Далее сделаем так, чтобы создание окна также выполнялось на основе текущего размера терминала. Замените следующую часть `window = XCreateSimpleWindow(...)` в `main()`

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

Теперь, даже если изменить начальные значения `config.rows` и `config.columns`, не требуется изменять код создания окна. Позиции отрисовки символов и курсора, а также область отображения при создании определяются на основе количества ячеек и пиксельных размеров одного и того же терминала.

Для проверки работы, например, изменяют принимаемую строку следующим образом

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

boxrig обрабатывает перевод строки и возврат на одну позицию, поэтому во второй строке появляется "Next lin!". Рамка курсора отображается в следующей ячейке, в строке 1 и столбце 9 при отсчёте от 0. Реализованная в предыдущей главе обработка звукового сигнала должна по-прежнему срабатывать при получении завершающего BEL.

## Подстраиваться под изменение размера окна

При изменении размера окна в обычных эмуляторах терминала вместо изменения размера шрифта терминала увеличивается или уменьшается количество символов в строке терминала. В приложении из этого руководства также рассматривается воспроизведение такого поведения.

> Напротив, реализовать вариант с изменением размера шрифта также возможно.

При изменении размера окна необходимо согласовать область отображения, определённую системой окон, количество ячеек в boxrig и фактический контент, отрисовываемый на экране. Если после перевода области отображения в единицы ячеек повторно запросить размер окна, действия пользователя и запросы приложения могут вступить в конфликт, что приведёт к колебаниям размера.

В зависимости от среды выполнения различаются как место, где определяется размер, так и момент отрисовки. Вероятно, это сложнее, чем вы думаете, поэтому различия в других средах также приведены здесь

| Среда | Примечания |
| :--- | :--- |
| X11 | Менеджер окон получает окончательные внутренние размеры через `ConfigureNotify`. Поскольку могут присутствовать избыточные пиксели, не заполняющие ширину ячейки, отрисовка выполняется с использованием фактических размеров |
| GTK 3 | Выделение области для виджета и уведомление об отрисовке происходят отдельно. Если после изменения выделения начать ожидание отрисовки, можно упустить уже завершившуюся отрисовку, из-за чего обновление содержимого может задержаться |
| GTK 4 | Подсказки geometry, существовавшие в GTK 3, и `gtk_window_resize()` удалены. Если при каждом разе пытаться скорректировать назначенные размеры с учётом ячейки, легко создать цикл запросов на изменение размера |
| Win32 | При диалоговом перемещении и изменении размера входит в специальный модальный цикл сообщений. Если поручать обновления только обычному циклу событий, отрисовка во время операции будет задерживаться, и может возникнуть конфликт с запросами на изменение размера из другого пути |

> Обратите внимание, что размер, занимаемый ячейкой, изначально зависит от размера используемого шрифта (в пикселях). В данном руководстве предполагается, что используется только один тип шрифта, что шрифт имеет фиксированный интервал (fixed-pitch), и что размер шрифта при отображении не изменяется.

В этом руководстве внутренняя ширина и высота, полученные с помощью `ConfigureNotify`, делятся на размер ячейки с фиксированным шрифтом для определения количества строк и символов. Округление производится без учёта дробной части, а избыточная область рассматривается как фон окна. Это количество ячеек передаётся в `boxrig_terminal_resize()`, после чего выполняется отрисовка изменённых ячеек и курсора. Не создавая обработчика, который при получении этого уведомления вызывает `XResizeWindow()`, предотвращается цикл запросов изменения размера.

`boxrig_terminal_resize()` — это публичный API для изменения количества строк и символов

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

Количество строк и количество символов задаются как целые числа, большие или равные 1. Поскольку строки на обычном экране обычно перераспределяются на основе информации о переводах строк и переносах, представление ячейки до изменения не сохраняется до момента изменения размера. В случае неудачи возвращается ошибка, и в этом примере отрисовка не продолжается, а выполняется завершение.

Пожалуйста, добавьте следующую функцию до `main()`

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

Core перерисовывается только при изменении количества ячеек, однако повторная отрисовка выполняется и при неизменном количестве ячеек. Удаление избыточных частей с правого и нижнего краёв также предотвращает оставление символов до уменьшения за пределами ячейки. Если окно меньше одной ячейки, количество ячеек в core поддерживается равным 1 или больше, а часть, не помещающаяся на экране, передаётся на обработку обрезки X11.

Далее замените `XSelectInput()` в `main()` на следующий

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

При добавлении `StructureNotifyMask` можно получить `ConfigureNotify` для целевого окна. В цикл событий перед обработкой завершения ClientMessage добавьте следующую ветку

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

Уведомления в отдельном окне и уведомления без положительных размеров не используются. Отрисовка выполняется после успешного изменения core. Поскольку `ConfigureNotify` также срабатывает при перемещении окна, полезно и то, что при одинаковом количестве ячеек можно опустить перераспределение. Подробности внутренних размеров и содержимого уведомлений см. в разделе [«ConfigureNotify Events» референса Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

При увеличении или уменьшении размера открытого окна перенос символов и положение курсора должны адаптироваться к новому числу строк и символов.

> Кроме того, для полноценной синхронизации отрисовки, изменения DPI, изменения размера шрифта и т. п. для GTK и Win32 рекомендуется обратиться к реализации boxrig UI.

## Подключение к дочернему процессу

boxrig core — это полностью независимая библиотека. Думаю, из реализации, представленной до сих пор, становится понятно, что она не ограничивает объект, с которым осуществляются ввод-вывод в терминал, дочерним процессом — это касается не только отображения терминала и ввода пользователя, но и ввода-вывода в терминал.

Например, можно осуществлять отправку и приём данных для прямого TCP-сокетного подключения, а также подключать к устройствам вроде последовательных портов.

Здесь мы наконец подключаемся к дочернему процессу и проверяем, что его можно использовать в качестве терминального эмулятора.

> Подключение к дочернему процессу не является целью данного руководства, однако оно необходимо для объяснений в следующей главе, поэтому здесь оно приводится.

В системах POSIX для связи с дочерним процессом используют псевдотерминал (PTY). У него две стороны. Приложение читает и записывает данные на ведущей стороне (master), а дочерний процесс видит ведомую сторону (slave) как терминал. Подключите стандартные потоки ввода, вывода и ошибок дочернего процесса к ведомой стороне. Тогда приложение сможет обмениваться с ним данными в обоих направлениях через ведущую сторону. В отличие от обычного канала, PTY позволяет дочернему процессу пользоваться обработкой ввода терминала и узнавать размеры экрана.
Для получения подробной информации см. [описание PTY в Linux man-pages](https://man7.org/linux/man-pages/man7/pty.7.html).

```mermaid
flowchart LR
    key["Ввод с клавиатуры X11"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"Выходные данные"| session["Ввод и вывод сеанса"]
    session -->|"Запись в ведущую сторону"| pty[PTY]
    pty -->|"Чтение с ведомой стороны<br/>Стандартный ввод"| child["Дочерний процесс"]
    child -->|"Запись в ведомую сторону<br/>Стандартный вывод и поток ошибок"| pty
    pty -->|"Чтение с ведущей стороны"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"Ячейки и области для перерисовки"| draw["Отрисовка в X11"]
    core -->|"События и запросы к хосту"| host["Обработка звонка и других событий"]
```

В этом примере запускается `/bin/sh -i`. Чтобы уменьшить размер части, отвечающей за подключение, используются публичные библиотеки boxrig — `libboxrig-posix` и `libboxrig-session`. Это библиотеки, отдельные от core. Они отвечают за запуск PTY и неблокирующий ввод-вывод. `boxrig_session_dispatch()` передаёт полученную из PTY последовательность байтов в core и отправляет данные вывода core в PTY.
Эта функция также выполняет обработку, при которой сохраняются вводные данные, не вставленные полностью, а из очереди вывода потребляются только те данные, которые удалось отправить путем частичной записи.

Сначала, перед всеми `#include` в исходном файле, добавьте следующее определение. Это определение предназначено для включения объявлений POSIX API

```c
#define _POSIX_C_SOURCE 200809L
```

Также добавим заголовок

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

Фиксированная строка `message` функции `main()` и `consumed`, принимающий её объём ввода, становятся не нужными, поэтому их удаляем. Замените текущую процедуру инициализации, объединяющую `boxrig_terminal_create()` и `boxrig_terminal_feed()`, на следующую

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

В тот же раздел, что и другие переменные ресурсов в `main()`, добавляется переменная, инициализированная как NULL. Это позволяет освободить её с помощью существующего `cleanup`, даже если инициализация по какой-либо причине завершится неудачно

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

После создания X11-окна, непосредственно перед циклом событий добавьте следующее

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

`boxrig_posix_pty_spawn()` создаёт PTY и дочерний процесс, а также устанавливает сторону master в неблокирующий режим. В качестве начального размера передаются количество строк и символов core. Значение `TERM` для дочернего процесса установлено в `dumb` в соответствии с функцией отображения, рассматриваемой в этом примере. Поскольку сессия берёт в аренду `terminal` и `pty`, их нельзя освобождать раньше сессии.

Далее удалите `flush_terminal_output()`, который записывал в стандартный вывод, а также вызов в конце цикла событий. Отправкой будет заниматься сессия.

Ранее `XNextEvent()` ожидал поступления события X11. Чтобы обрабатывать случаи, когда поступает только вывод дочернего процесса, изменяем поведение так, чтобы одновременно ожидать X11-соединение и PTY с помощью `poll()`. Замените участок от начала `while (running)` до `XNextEvent()` на следующий. Остальные ветки на Expose, KeyPress, MappingNotify, ConfigureNotify, ClientMessage, а также скобки, закрывающие цикл, оставьте без изменений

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

`ready` сообщает сессии в следующей итерации цикла о том, что после предыдущего ожидания стало возможным чтение и запись. Ожидание записи происходит только в том случае, когда в очереди вывода есть данные. Если приём данных остановился из-за core, повторная попытка выполняется после того, как освободится место в результате потребления или отправки элементов хоста. Если место не освободилось, ожидается уведомление о возможности записи в PTY, чтобы избежать занятия CPU повторением того же ввода. Поскольку сессия также устанавливает лимит на объём принимаемых данных, обрабатываемый за один раз, она может обрабатывать события X11 даже при наличии последовательного вывода дочернего процесса.

Кроме того, если внутри Xlib остались события, ожидание не выполняется, и если `XPending()` равен 0, то `XNextEvent()` не вызывается. Подробнее об ожидании и очереди событий см. [описание `poll()` в Linux man-pages](https://man7.org/linux/man-pages/man2/poll.2.html) и [раздел «Event Queue Management» в Xlib Reference](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Сразу после `cleanup:` добавьте следующую операцию освобождения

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

В этом примере при завершении останавливается непосредственный дочерний процесс, считывается его состояние завершения, после чего освобождается PTY. Подробности о цели вызова `kill()` и сигналах см. в [описании на Linux man-pages](https://man7.org/linux/man-pages/man2/kill.2.html). После этого продолжается освобождение существующих ресурсов X11 и core.

В Makefile замените определение `LIBBOXRIG` и правило для создания его архива на следующее. Также добавьте `-lutil` для использования PTY в Linux

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

Существующее правило ссылок `hello-boxrig` позволяет использовать эту переменную без изменений. При сборке и запуске в окне отобразится промпт оболочки. При вводе `printf 'Hello boxrig!\n'` и нажатии Enter будет отображён вывод дочернего процесса, а с помощью `exit` также завершится окно. Окно можно закрыть и так.

## Уведомление дочернего процесса о размере терминала

В предыдущей главе было объяснено, что boxrig управляет размером терминала внутри себя. Здесь эта информация используется для того, чтобы можно было уведомить дочерний процесс о размере терминала через его PTY, благодаря чему дочерний процесс сможет адаптироваться к изменениям окна.

В PTY, отдельно от core, записываются количество строк и количество символов. Поскольку при изменении размера core размер PTY не меняется, необходимо также задать PTY те же количество строк и количество символов. Дочерний процесс может получить этот размер и использовать его для размещения подсказки и перерисовки экрана.

Функция `boxrig_posix_pty_resize()` из библиотеки POSIX-соединений — это публичный API для установки размера PTY

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

В Linux эта функция использует `ioctl(TIOCSWINSZ)`. При изменении размера PTY ядро отправляет `SIGWINCH` группе процессов на переднем плане этого терминала. Поэтому не требуется отдельно отправлять сигнал из приложения в дочерний процесс. Подробнее см. [описание `TIOCSWINSZ` в Linux man-pages](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).
Фактическое повторное выполнение отрисовки зависит от дочернего процесса, и не все программы реагируют на изменение размера.

Пожалуйста, добавьте PTY в аргументы `resize_terminal()`, созданные в предыдущей главе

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

Внутри этой функции часть, которая получает текущий размер core и изменяет размер, заменяется на следующую

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

Сравнивает с текущим размером с помощью `boxrig_terminal_size()`, и обновляет core и PTY только в случае изменений. Значение, передаваемое в PTY, — это не размер в пикселях, а количество строк и символов, принятое для core. Если какой-либо из этих шагов завершится неудачей, выполнение прерывается с использованием существующей обработки ошибок вызывающего кода. Поскольку изменения core и PTY нельзя отменить сразу, выполнение не продолжается при несоответствии размеров.

В ветке ConfigureNotify `pty` также добавляется к вызову `resize_terminal()`. Используйте без изменений вызов `draw_terminal()` и обработку ошибок из предыдущей главы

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

При выполнении `stty size` в запущенном оболочечном процессе отображаются количество строк и количество символов, зарегистрированных в PTY. Перемените размер окна, затем выполните команду снова и убедитесь, что эти значения соответствуют количеству ячеек в области отображения.

При проверке с помощью `stty size` можно убедиться в результатах уведомления о размере, не полагаясь на функцию повторной отрисовки дочернего процесса. То, обновляет ли оболочка отображение в ответ на изменение размера, определяется реализацией самой оболочки или функции редактирования строки.

При запуске программ, таких как `vim`, которые используют весь экран, установите в переменную окружения `TERM` идентификатор, указывающий на поддерживаемую терминалом функцию управления экраном. В этом примере второй аргумент функции `boxrig_posix_pty_spawn()`, запускающей дочерний процесс, изменяется с `"dumb"` на `"xterm"`. Этот аргумент устанавливается в `TERM` дочернего процесса и передаётся также Vim, запущенному из оболочки.
`xterm` является объектом [профиля совместимости core](../compatibility.md), однако процесс отрисовки в этом примере по-прежнему ограничивается ASCII-символами и простым отображением курсора.

`TERM` — это информация для получения из таких источников, как terminfo, управляющих последовательностей, которые Vim использует для перемещения курсора, очистки экрана и т. п. Уведомление об изменении размера передаётся посредством упомянутого выше обновления PTY и сигнала `SIGWINCH`. Получив это уведомление, Vim определяет новое количество строк и символов и обновляет экран в соответствии с областью отображения. Подробнее см. [Описание информации о терминале в Vim](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) и [Обработка изменения размера для Unix](https://github.com/vim/vim/blob/master/src/os_unix.c).

> Обратите внимание, что у полноценных CLI-приложений, таких как `vim`, есть и другие коды управления и последовательности экранирования, которые также необходимо поддерживать. Чтобы их обработать, стоит начать с обеспечения обработки отсутствующих элементов хоста.

## Дальнейшее улучшение

В реализации, представленной до этого момента, был создан терминал, который подаёт вывод дочернего процесса в boxrig и передаёт дочернему процессу данные, сгенерированные на основе ввода клавиш. Изменение размера окна также отражается в области отображения core и в Pty дочернего процесса.

На этом объяснение данного руководства завершено. Спасибо за работу.

Если вы решите взяться за дальнейшее улучшение, существуют следующие задачи. Лучше будет поэтапно реализовывать функции, которые вам нужны.

| Функция | Краткое описание реализации |
| :--- | :--- |
| Отображение символов Unicode | Заменяет процесс отрисовки только одного символа ASCII на рендерер, работающий со строками UTF-8 с указанием длины. Также обрабатывает составные символы, символы полной ширины и замену шрифтов, учитывая `column_width` и `continuation`, чтобы не выполнять дублирующую отрисовку одинаковых символов |
| Цвета и оформление символов | Отражает в отрисовке такие параметры ячейки, как `foreground`, `background`, `attributes` и т. п. Цвета по индексу определяются через палитру, а цвета по умолчанию — через API получения dynamic color. Сначала поэтапно обрабатываются цвет фона и цвет символов |
| Ввод клавиш и IME | Получает информацию о символах и модификаторах из карты клавиш, а также обрабатывает клавиши, повтор и отпускание, опущенные в текущем примере. Подаёт окончательную строку UTF-8 от IME и также управляет позицией отображения редактируемой строки и вариантов |
| Мышь и фокус | Преобразует события окна в координаты ячейки и состояние фокуса, а затем передаёт их в `boxrig_terminal_send_mouse()` и `boxrig_terminal_send_focus()`. Данные отчётов о фокусе и мыши генерируются в соответствии с режимом, включённым дочерним процессом |
| Откат прокрутки | Получает количество строк, сохранённых с помощью `boxrig_terminal_scrollback_rows()`, и отражает действия колеса прокрутки или ползунка прокрутки в `boxrig_terminal_set_viewport_offset()`. После изменения области отображения выполняется повторная отрисовка ячеек |
| Выделение, копирование, вставка | Добавляет выделение строки с помощью мыши и интеграцию с буфером обмена. Вставка осуществляется с помощью процедур начала, данных и завершения `boxrig_terminal_send_paste()`. Для получения выделения или строки также можно использовать публичный API из [руководства по boxrig UI](./step-by-step-ui.md) |
| Хост-элементы, отличные от звонка | Сначала реализовать изменение заголовка, а затем расширить поддержку на буфер обмена, уведомления и т. п. Используйте полезную нагрузку с соблюдением длины и срока действия. Для запросов, у которых `request_id` отличен от 0, после потребления один раз уведомляйте об окончании с помощью `boxrig_terminal_complete_host_request()`. |
| Форма курсора и мигание | В зависимости от `boxrig_cursor_view.shape` отрисовываются блок, подчёркивание или вертикальная черта. При включённом `blinking` в цикле событий происходит переключение отображения, а при скрытии курсора восстанавливается отображение ячейки, расположенной ниже |
| Изображение для хранения и момент отрисовки | Результат отрисовки сохраняется отдельно от окна, а в Expose повторно отображается сохранённое изображение. Пока `boxrig_terminal_synchronized_output()` включён, предыдущее отображение поддерживается без использования области dirty, при этом продолжается обработка получаемых данных и элементов хоста |

Кроме того, пример кода `boxrig_term` представляет собой исчерпывающую реализацию с использованием boxrig core и реализует более сложные функции, чем те, что были реализованы в этом руководстве. Если обратиться к нему после изучения руководства, это, вероятно, позволит углубить понимание.

---

## Приложение — Готовый упрощённый терминал

Исходный код, в котором реализованы все изменения до этого момента, — [simple_core_term.c](../../ja/step-by-step/simple_core_term.c). Его можно собрать с помощью [Makefile](../../ja/step-by-step/Makefile) в той же директории, что и исходный код.

Выполните следующее в корне репозитория

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
