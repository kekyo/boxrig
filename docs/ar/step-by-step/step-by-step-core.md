# تنفيذ تطبيق طرفية بسيط (core)

[English](../../en/step-by-step/step-by-step-core.md) · العربية · [Español](../../es/step-by-step/step-by-step-core.md) · [Français](../../fr/step-by-step/step-by-step-core.md) · [हिन्दी](../../hi/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md) · [한국어](../../ko/step-by-step/step-by-step-core.md) · [Português](../../pt/step-by-step/step-by-step-core.md) · [Русский](../../ru/step-by-step/step-by-step-core.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-core.md)

تقوم مكتبة boxrig core بتحليل سلاسل البايتات وتفسيرها، وهو أمر ضروري عند تنفيذ تطبيقات الطرفية. ويوجد لدى boxrig مكتبة أعلى مستوى تُسمى boxrig UI. فيما يلي عرض موجز للاختلافات

- تحلّل مكتبة boxrig core تسلسلات البايتات وتفسّرها. تعمل باستقلال عن البيئة ومن دون تبعيات خارجية، لذا يمكنك استخدامها حتى مع الأجهزة والبيئات التي لا تدعمها boxrig افتراضيًا. ويتولى تطبيقك التحكم في جهاز العرض واستقبال الإدخال ومعالجة النصوص التي تمر عبر تلك الأجهزة.
- تستخدم مكتبة boxrig UI مكتبة boxrig core للرسم واستقبال الإدخال عبر أجهزة محددة. وتتيح لك واجهة البرمجة دمج عناصر X11 أو عناصر تحكم Win32 في تطبيقك والتحكم فيها ببضعة أسطر من الشيفرة.

هذا الدليل هو مادة تعليمية لتنفيذ تطبيق طرفية يعمل في بيئة X11 تدريجيًا، انطلاقًا من واجهة برمجة التطبيقات العامة الخاصة بـ boxrig core. كما هو موضح أعلاه، عند استخدام boxrig core مباشرةً، فإن ذلك يتطلب عمليات على مستوى منخفض جدًا، لذا فهو غير مناسب للمطورين العاديين. إذا كنت ترغب في إضافة وظائف الطرفية إلى تطبيقك، فنوصيك بمراجعة [دليل boxrig UI](./step-by-step-ui.md) أولًا.

الجمهور المستهدف هو المطورون الذين يفهمون لغة C (C99).

فيما يلي، ما لم تكن هناك حاجة للتمييز بشكل خاص، سنشير إلى boxrig core ببساطة باسم "boxrig".

---

## أساسات boxrig ومسار البيانات الكلي

يتم إدارة boxrig بواسطة هيكل غير شفاف يُسمى `boxrig_terminal`. يتم إنشاؤه باستخدام `boxrig_terminal_create()`، ويُربط بإدارة معالجة الطرفية.

في دالة `boxrig_terminal_feed()`، عند إدخال البيانات المستلمة (مثل المخرجات القياسية من عملية فرعية)، فإنها تُعالَج وتُرجَع عدة نتائج كما يلي

| نوع النتيجة | المحتوى |
| :--- | :--- |
| خلية أو منطقة dirty | بيانات تتعلق بالتصيير النصي. تمثل الخلية منطقة تعادل حرفًا واحدًا في منطقة العرض، وتُعرض فيها رموز الأحرف وخصائصها. تشير منطقة dirty إلى النطاق الذي تم تعطيل عرضه وتم تحديد أن إعادة التصيير ضرورية له |
| عنصر النظام المضيف | بيانات تتعلق بالوظائف التي يجب تنفيذها في الطرفية. على سبيل المثال، تشمل محتويات الرموز الخاصة وتسلسلات الهروب، وتشكل تعليمات تُحدث تأثيرات خاصة في الطرفية |
| بيانات الإخراج | هي بيانات أخرى لم يتم تفسيرها. عادةً ما يتم إرسالها إلى مدخلات قياسية لعملية فرعية، ويتم التعامل معها كمعلومات عن إدخال مفاتيح صالح. وتنطبق هذه على سلاسل نصية مثل "ABC" التي لا تحتوي على تأثيرات خاصة |

بالإضافة إلى ذلك، هناك حاجة أيضًا إلى إدخال البيانات التي يجب إرسالها (بيانات التفاعل). يتم استخدام هذا مع دوال مثل `boxrig_terminal_send_*()` لمعالجة التصيير المقابلة لمدخلات المفاتيح وما شابه، وكذلك لتوليد بيانات الإخراج.

قد تشعر بأن بيانات الإرسال يكفي أن تُرسل مباشرةً إلى وجهة الإرسال فقط، لكن بعض تسلسلات الهروب تتطلب تفسير بيانات الإرسال والاستجابة لها، أو تتطلب إرجاع جزء من بيانات الإرسال كبيانات مخرجات، ولذلك يجب أيضًا تمرير بيانات الإرسال عبر boxrig دائمًا.

فيما يلي، رسم تخطيطي بسيط

```mermaid
flowchart LR
    received["العملية الفرعية<br/>المخرجات القياسية"] --> receiver[boxrig]
    receiver["البيانات المستلمة<br/>تنفّذه بنفسك"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["إدخال لوحة المفاتيح في X11<br/>تنفّذه بنفسك"] -->|"boxrig_terminal_send_key()"| core
    core -->|"الخلايا أو المناطق المطلوب إعادة رسمها"| renderer["شيفرة التصيير<br/>تنفّذه بنفسك"]
    renderer --> window["نافذة X11"]
    core -->|"أحداث وطلبات المضيف"| control["التحكم في الطرفية<br/>تنفّذه بنفسك"]
    core -->|"بيانات الخرج"| sender["إرسال البيانات<br/>تنفّذه بنفسك"]
    sender --> target["العملية الفرعية<br/>المدخلات القياسية"]
```

### الجزء الأساسي من معالجة إدخال البيانات

أولاً، سنشرح كيفية إدخال البيانات إلى boxrig. فيما يلي إعلان `boxrig_terminal_feed()`

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes` و`length` يشيران إلى بيانات الإدخال التي يجب تزويدها. `boxrig_terminal_feed()` متزامن. يمكن تقسيم الإدخال عند أي حدود بايت. إذا كانت القيمة المرجعة هي `BOXRIG_STATUS_WOULD_BLOCK`، فمن الضروري إعادة المحاولة لنفس البايتات ابتداءً من الموضع غير المستهلك الذي يشير إليه `consumed_out` في المرة التالية.

> نظرًا لأن boxrig يحتاج إلى معالجة بيانات الاستقبال (الإخراج القياسي من العملية الفرعية) وبيانات التفاعل (مدخلات المفاتيح وما إلى ذلك) وبيانات الإرسال (المدخل القياسي للعملية الفرعية) في الوقت نفسه، يُرجى الانتباه إلى عدم الخلط بين هذه البيانات.

يتم إدخال بيانات التفاعل باستخدام دوال مثل `boxrig_terminal_send_*()`. فيما يلي `boxrig_terminal_send_key()` المستخدم عند إدخال بيانات مدخلات المفاتيح

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

لن نتناول التفاصيل هنا بعد، ولكن عند حدوث تفاعل مع المستخدم، يمكنك إدخال بيانات التفاعل إلى boxrig عبر استدعاء دالة كهذه.

### تفسير مخرجات boxrig

لا يُخطر boxrig بنتائج المعالجة عبر اتصال ارتجاعي. بعد إدخال البيانات، يتم الحصول على أنواع النتائج المطلوبة من كل دالة على حدة.

عادةً، تقوم الطرفية بالتصيير في نظام النوافذ، لكن يمكن الحصول على معلومات الأحرف التي يجب تصييرها من "خلية".

يمكن اعتبار أن الطرفية ممتلئة بخلايا تُحدد بعدد الأسطر وعدد الحروف. على سبيل المثال، في حالة طرفية بعرض 80 حرفًا و25 سطرًا، توجد 2000 خلية، ولكل خلية بيانات تتعلق بحرف أو بزخارفه.

إذا كنت ستقوم بالتصيير استنادًا إلى معلومات الخلايا، فيمكن التفكير في طريقة بسيطة تتمثل في الحصول على جميع معلومات مجموعات الخلايا هذه، ثم إجراء العرض استنادًا إليها. يمكن لـ `boxrig_terminal_get_cell()` تحقيق شيء كهذا بسهولة

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

باستخدام `row` و `column`، يمكنك الرجوع إلى معلومات الخلية في الموضع المحدد. يتضمن `boxrig_cell_view` المسترجع سلسلة نصية UTF-8 للعرض، وعرض الخلية، ولونها، وزخارفها، وما إلى ذلك. هذه البيانات هي عرض للقراءة فقط يمتلكه boxrig، وتظل صالحة حتى تغيير حالة `terminal` التالي. `boxrig_cell_view` هو هيكل كما يلي (مع حذف بعض الأجزاء)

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

تتضمن أيضًا معلومات خصائص متنوعة أخرى، لكن يكفي أن تفهم أن هذه المعلومات تُخزَّن في الخلايا. بمعنى آخر، إذا حصلت على معلومات كل خلية من خلايا 80 حرفًا × 25 سطرًا، ورسمت الأحرف على سطح التصيير الخاص بـ X11، فيمكنك عرض شاشة الطرفية.

> إذا تم استخدام معلومات منطقة dirty، فيمكن تحقيق التصيير بكفاءة أعلى، لكننا لا نتناول منطقة dirty هنا بعد. كما أننا لا نتناول بيانات الإخراج (البيانات التي ينبغي إرسالها إلى العملية الفرعية) بعد.

## تنفيذ الإصدار الأول

لقد أصبحت جاهزًا لاستخدام boxrig. الإصدار الأول يقوم بتصيير سلسلة النصوص المحددة "Hello boxrig!" في الطرفية وعرضها.

هذه تنفيذ بسيط للغاية لتطبيق X11 لا يقوم بتشغيل عملية فرعية ولا بإرسال أو استقبال أي بيانات، ولا يقبل أي تفاعل على الإطلاق، لكن يمكنك فهم المسار العام من خلال هذا.

يرجى حفظ الكود التالي باسم `simple_core_term.c`.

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

> إن كون الكود أعلاه، وخاصةً `boxrig_terminal_feed()`، قد تم استدعاؤه مرة واحدة فقط، يُعد تنفيذًا غريبًا للغاية. وعند افتراض وجود طرفية حقيقية، فمن الضروري إدخال بيانات مخرجات العمليات الفرعية المتتالية ومدخلات المفاتيح الخاصة بالمستخدم بشكل متكرر عبر `boxrig_terminal_feed()`. وبما أن هذا هو مثال التنفيذ الأول في هذا الدليل، فانتبه إلى أنه مبسط إلى حد كبير.

> كما يرجى الانتباه إلى أن عددًا هائلًا جدًا من الوظائف المتوقعة في الطرفية يتم تجاهلها تقريبًا. على سبيل المثال، ربما لاحظت أنه بهذا الشكل لا يمكن دعم العرض متعدد اللغات، أو أنه لا يمكن متابعة حجم النافذة، وما إلى ذلك.

لإجراء البناء، يلزم وجود مرجع إلى `boxrig/terminal.h` وربط `libboxrig.a`. فيما يلي مثال على ملف Makefile بسيط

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

## تصيير الخلايا بكفاءة

في الإصدار الأول، كان العرض يتم باستخدام استراتيجية بسيطة للغاية، وهي حصر جميع الخلايا ثم التصيير بها على شاشة الطرفية.

هذا يكفي كطريقة عرض للطرفية، ولكن حتى لو تغيرت حرف واحد فقط على الطرفية، فإن 80 عمودًا و25 سطرًا سيؤديان إلى رسم 2000 خلية في كل مرة، مما يرفع عبء التصيير. وفي الاستخدام النموذجي للطرفية، يُفترض عرض كل حرف يكتبه المستخدم فورًا، لذا فإن تجربة الكتابة تصبح سيئة للغاية.

في الأصل، ينبغي أن يكفي التصيير لخلايا التي طرأت عليها تغييرات فقط. يوفر boxrig طريقة لسرد خلايا التي طرأت عليها تغييرات فقط، وباستخدام هذه الطريقة يمكن تقليل التكلفة بشكل كبير.

بدلاً من حصر جميع الخلايا باستخدام `boxrig_terminal_get_cell()`، يتم حساب المنطقة غير الصالحة باستخدام `boxrig_terminal_take_dirty()` الذي يحصر منطقة dirty.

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

تقوم دالة `boxrig_terminal_take_dirty()` بإزالة منطقة dirty المسترجعة من الطابور. وبالتالي، يقوم المُصيّر بتصيير النطاق المُرجَع ثم يسترجع منطقة dirty التالية.

نعرض تنفيذًا محسّنًا لجزء التصيير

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

تم استبدال `XClearWindow()` الذي كان يمسح الشاشة بأكملها بـ `XClearArea()` الذي يمسح الخلية المستهدفة فقط. ومن خلال مسح خلفية الخلية التي تم مسح نصها أيضًا، يتم منع بقاء النص السابق على الشاشة. عند تعيين المعامل الأخير إلى `False`، فلن تحدث أحداث Expose الإضافية الناتجة عن هذا المسح. لمزيد من التفاصيل، يُرجى الرجوع إلى [Clearing Areas في مرجع Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

نظرًا لأن هذه الدالة تحصل على الصفوف والأعمدة من منطقة dirty، فقد أصبحت معاملات `rows` و`columns` غير ضرورية. كما يرجى استبدال عملية Expose في مثال التنفيذ الأول بما يلي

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

Expose هو طلب لإعادة تصيير محتوى النافذة، وهو لا يشير إلى أن محتوى الخلايا قد تغير. في هذه الحالة، تُجعل جميع الخلايا موضوعًا لإعادة التصيير باستخدام `boxrig_terminal_invalidate()`. وخلاف ذلك، يمكن تصيير الخلايا المتغيرة فقط عبر استدعاء `draw_terminal()` بعد إدخال البيانات.

## إدخال بيانات التفاعل

بهذا، تم تنفيذ عملية عرض الطرفية الأساسية. التالي هو عملية إدخال المعلومات المتوافقة مع تفاعل المستخدم إلى boxrig.

> حاليًا، نقوم بمعالجة "Hello boxrig!" كمخرجات قياسية مزيفة من عملية فرعية، ولكن بالمثل، من الضروري تحقيق عملية إرسال البيانات إلى مدخلات قياسية لعملية فرعية بشكل مزيف. وبينما سيتم تنفيذ هذا التطبيق في الفصل التالي، سنقوم أولًا بتطبيق الجزء الذي يُدخل إدخالات المفاتيح الخاصة بالمستخدم إلى boxrig.

كمثال على بيانات التفاعل، نعرض `boxrig_terminal_send_key()`. يجب استدعاء هذه الدالة عند حدوث بيانات إدخال مفتاح

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` هو هيكل يُشكّل معلومات بيانات إدخال المفتاح. على سبيل المثال، يتم إنشاؤه كما يلي

```c
//  إعداد بيانات إدخال المفاتيح (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // مفتاح عام
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // تم الضغط على مفتاح
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // مفتاح Ctrl
    .text = "\x03",                         // مفتاح كسلسلة نصية
    .text_length = 1,
};

// إدخال بيانات إدخال المفاتيح
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` لا يحتوي على بيانات أحرف ASCII بسيطة فحسب، بل يتضمن أيضًا معلومات مرافقة مثل مفاتيح التعديل. وبفضل ذلك، يمكن لـ boxrig تحديد حالة لوحة المفاتيح التي يتحكم فيها المستخدم بدقة.

وبالمثل، تُستخدم دوال `boxrig_terminal_send_*()` الأخرى أيضًا لنقل معلومات مفصلة عن مختلف تفاعلات المستخدم إلى boxrig، وذلك كمحفز لتحقيق سلوك الطرفية. بعبارة أخرى، يمكن استخدام بعض هذه الدوال بشكل اختياري، ولا تنعكس الوظائف المقابلة للدوال غير المستدعاة في الطرفية.

على سبيل المثال، تُنفّذ `boxrig_terminal_send_mouse()` تفاعلًا عبر تحريك الماوس، ولكن إذا لم تُستدعَ هذه الدالة عبر تحريك الماوس، فلن تستجيب الطرفية لتحريك الماوس.

فيما يلي، يتم التعرف على إدخالات مفاتيح المستخدم، واستدعاء `boxrig_terminal_send_key()`، وإبلاغ boxrig ببيانات تفاعل إدخال المفاتيح.

أولاً، أضف الرؤوس والدوال التالية قبل `main()`. هنا، سنركز على ترتيب لوحة المفاتيح الأساسي لإدخال أحرف ASCII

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

تُمثَّل مفاتيح الأحرف العادية بـ `BOXRIG_KEY_NONE` ومعلومات الحرف، بينما تُحدَّد مفاتيح Enter ومفاتيح الأسهم بالقيمة المقابلة لـ `key`. وفي حالة Ctrl+C أيضًا، فإن `codepoint` هو `'c'` قبل تحويله إلى رمز تحكم. تُخزَّن سلسلة النصوص التي تُرجعها X11 في `text`، ويُنشئ boxrig بيانات الإرسال مع معلومات المعدِّلات. ونظرًا لعدم وجود معلومات الصفيف الأساسي، يُترك `base_layout_codepoint` عند قيمته الافتراضية 0.

نظرًا لأن `XLookupString()` تُرجع سلسلة نصية Latin-1، فإن هذا المثال لا يقبل أحرفًا غير ASCII. كما أن تعيين المعدّلات يفترض استخدام Shift وControl وCaps Lock، بالإضافة إلى Alt المعيّن لـ Mod1. لمزيد من التفاصيل، يُرجى الرجوع إلى [Xlib Reference، "Using Keyboard Utility Functions" و"Using Latin-1 Keyboard Event Functions"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

بعد ذلك، نستبدل `XSelectInput()` في `main()`، بحيث نتلقى أيضًا أحداث الضغط على المفاتيح

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

في حلقة الأحداث، أضف العملية التالية كـ `else if` بعد معالجة Expose. ستتبع عملية الإنهاء بناءً على ClientMessage الأصلي بعد ذلك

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

حتى هذه النقطة، تُخزَّن البيانات المُولَّدة من إدخال المفاتيح في قائمة انتظار الإخراج الخاصة بـ boxrig. وبما أن boxrig لا يقوم بإعادة الإرسال تلقائيًا، فإن هذا الكود وحده لا يجعل حروف المفاتيح المُدخَلة تظهر في الطرفية.

عندما تمتلئ قائمة الانتظار للإخراج، يتم إرجاع `BOXRIG_STATUS_WOULD_BLOCK`، ومثال هذه المرحلة يعرض خطأً ثم ينتهي.

## إرسال بيانات الإخراج

نظرًا لأنه أصبح بالإمكان إرسال إدخالات المفاتيح إلى boxrig في الفصل السابق، يمكن لـ boxrig الآن إعداد بيانات الإخراج التي يجب إرسالها.

يتم الرجوع إلى بيانات الإخراج كسلسلة متتالية من البايتات باستخدام `boxrig_terminal_output_peek()`

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` مملوك لـ boxrig، ولا يكون صالحًا إلا حتى تغيير حالة `terminal` التالي. عند تمرير عدد البايتات التي تلقاها المستقبل إلى `boxrig_terminal_output_consume()`، يتم إزالتها من الطابور بمقدار ذلك

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

إذا لم يتسن إرسال كل شيء دفعة واحدة، فسيتم حذف عدد البايتات التي تمكنت فعليًا من إرسالها فقط، وسيتم إرسال الباقي في المرة التالية. وبفضل هذه الآلية، يمكن إرسال البيانات المولدة من إدخال المفاتيح وبيانات الاستجابة لتسلسلات الهروب بنفس ترتيب توليدها.

هنا، بما أننا لم نقم بعد بتشغيل عملية فرعية حقيقية أو إدارتها، فسنجعل البيانات التي يجب إرسالها تُخرج ببساطة إلى المخرج القياسي (لهذا التطبيق)، لكي نتمكن من التحقق من سلوك النظام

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

يرجى إضافة هذا الهيدر وهذه الدالة قبل `main()`. قيمة إرجاع `write()` هي عدد البايتات التي تم كتابتها، ويتم استهلاك هذا العدد من طابور الإخراج. إذا كان هناك متبقٍ، ففي الحلقة التالية يتم استدعاء `boxrig_terminal_output_peek()` مرة أخرى وإرساله.

يتم إعادة محاولة `EINTR` الناتج عن مقاطعة بواسطة إشارة، أما فشل الكتابة الآخر فيُرجع إلى المستدعي. لمزيد من التفاصيل، يُرجى الرجوع إلى [شرح `write()` في man-pages لنظام Linux](https://man7.org/linux/man-pages/man2/write.2.html).

بعد انتهاء فروع Expose وKeyPress وMappingNotify وClientMessage في حلقة الأحداث، أضف المعالجة التالية في نهاية `while (running)`

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

وبذلك، تُكتب سلسلة البايتات المُولَّدة من إدخال المفاتيح إلى مخرجات التطبيق القياسية في كل مرة. هنا لا نفترض انتهاء سلسلة النصوص بـ NUL، بل نرسل سلسلة البايتات التي تم الحصول عليها بما في ذلك رموز التحكم كما هي.

ستظل عبارة "Hello boxrig!" معروضة في نافذة boxrig، ومن المفترض أن تُخرج الأحرف التي تم إدخالها إلى الطرفية التي قامت بتشغيل التطبيق.

## معالجة عنصر المضيف

حتى الآن، قمنا بتنفيذ عرض "Hello boxrig!" البسيط في الطرفية، وعرض المفتاح الذي تم إدخاله في المخرج القياسي للتطبيق.

وبذلك، تمكنا من بناء البنية الداخلية الدنيا باستخدام boxrig. وفيما يلي، سنعمل على تحسين مظهرها كطرفية أكثر.

أولاً، سنجعل النظام يعالج "عنصر المضيف" الذي لم نتطرق إليه حتى الآن.

عنصر المضيف هو معلومات تُستخدم للتأثير على أشياء أخرى غير الأحرف النصية التي يجب عرضها في الطرفية. فيما يلي بعض الأمثلة

| النوع | المحتوى |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | تم استقبال رمز BEL. عادةً ما يؤدي هذا إلى إصدار صوت قصير (مثل رنين جرس أو صفير) على آلة الطرفية |
| `BOXRIG_HOST_ITEM_TITLE` | تم استقبال معلومات لتغيير عنوان النافذة أو الأيقونة |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | تم استقبال URI يشير إلى المجلد الحالي للعملية الفرعية |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | تم استقبال طلب كتابة البيانات إلى الحافظة |

بالإضافة إلى ما سبق، هناك أنواع متنوعة أخرى من معلومات عناصر المضيف. تُسترجع هذه المعلومات باستخدام `boxrig_terminal_host_item_peek()`، وتُزال المعلومات التي تم استرجاعها باستخدام `boxrig_terminal_host_item_consume()` من الطابور. تشبه هذه السلسلة من الإجراءات طريقة إرسال البيانات.

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

يتم تخزين معلومات عنصر المضيف في `boxrig_host_item`. فيما يلي محتواه (مع حذف جزء)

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

نظرًا لعدم وجود معلومات إضافية أو شروط تحديد لـ `BOXRIG_HOST_ITEM_BELL`، فإنه بمجرد التحقق من تطابق `type` فقط، يمكن تحديد توقيت إصدار صوت الجرس. كما أن الجرس لا يحتاج إلى إشعار بالإتمام، لذا فإن استهلاكه من الطابور بعد المعالجة يُكمل الإجراء.

هنا، نعرض الكود الذي يتم تنفيذه عبر تشغيل صوت الجرس في X11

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

يرجى إضافة هذه الدالة قبل `main()`.

- `XBell(display, 0)` يُصدر رنينًا بمستوى الصوت القياسي المحدد في خادم X. لمزيد من التفاصيل، يُرجى الرجوع إلى [شرح `XBell()` في مرجع Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).
- هنا نُنفّذ الجرس فقط، ونستهلك أنواعًا أخرى ونتجاهلها. بالنسبة للطلبات التي تتطلب إشعار اكتمال، نُخطر بالاكتمال على أنه غير مدعوم.

للتحقق من السلوك، نقوم بتعويض سلسلة النصوص المستلمة في `main()` على النحو التالي

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

`\a` في النهاية هو رمز BEL. عند إدخال هذا إلى `boxrig_terminal_feed()`، يتم إنشاء عنصر المضيف للجرس. بعد ذلك، أضف المعالجة مباشرةً قبل `XNextEvent()` في حلقة الأحداث

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

بهذا، سيتم عرض "Hello boxrig!" عند بدء التشغيل، كما سيتم إرسال طلب لإصدار رنين جرس واحد إلى خادم X. يمكن التأكد من أن رمز BEL لا يصبح حرفًا معروضًا، بل يتم معالجته كعنصر مضيف.

## تحكم حجم الطرفية والمؤشر

في الأمثلة حتى الفصل السابق، كان حجم الطرفية قد تم تحديده مسبقًا على 80 عمودًا × 25 سطرًا. هنا، لنقم بتحسين البنية بحيث نفترض أن حجم الطرفية قد يتغير، ولنجعل المؤشر يظهر.

> لم يتم بعد تنفيذ الآلية التي تجعله يتبع حجم النافذة فعليًا.

يقوم boxrig بمعالجة تسلسلات الهروب وبيانات تحريك المؤشر، وكذلك الأكواد الخاصة الأكثر أساسية مثل إرجاع العربة وتقدم السطر، وذلك للتحكم دائمًا في الموضع الذي ينبغي أن يكون فيه المؤشر. لا يمكن الحصول على الحالة الحالية للمؤشر من عنصر المضيف، بل عبر `boxrig_terminal_get_cursor()`. واستنادًا إلى هذه المعلومات، يتم إجراء التصيير للمؤشر على عرض الطرفية.

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

تمثل `row` و`column` لـ `boxrig_cursor_view` التي يتم الحصول عليها مواقع الخلايا التي تبدأ من 0. أما `visible` فتمثل ما إذا كان يجب عرض المؤشر حاليًا أم لا. توجد أيضًا معلومات حول شكل المؤشر ووميضه، لكن هنا يتم التصيير على أنه إطار مربعي غير متومض.

حتى الآن، كان حجم الطرفية يُحدد بشكل ثابت عند 80 عمودًا × 25 سطرًا. هنا، سيتم إجراء تحسين باستخدام `boxrig_terminal_size()` الذي يحصل على عدد الأسطر والأعمدة الحاليين، بحيث يُستخدم حجم الطرفية المعروف داخل boxrig.

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

قد يطبق boxrig قواعد دقيقة للغاية لتحريك المؤشر، بسبب تأثيرات الأكواد الخاصة وتسلسلات الهروب وما إلى ذلك. وذلك لأنه من أجل عمل تحريك المؤشر بشكل صحيح، من الضروري معرفة حجم الطرفية دائمًا، لذا فمن الأفضل تشغيله بناءً على معلومات boxrig.

من الأفضل تنفيذ التصيير للمؤشر بعد انتهاء حلقة معالجة المنطقة المتسخة في `draw_terminal()`، ومباشرةً قبل آخر استدعاء لـ `XFlush()`. وبذلك، يمكن تجنب مشكلة محو المؤشر أثناء التصيير للخلايا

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

من خلال ضرب أبعاد بكسل الخلية في الصف والعمود، نحدد موضع المؤشر في نفس نظام الإحداثيات الخاص بالأحرف. نظرًا لأن إطار `XDrawRectangle()` يشمل الطرف الأيمن والطرف السفلي، فإننا نطرح 1 من العرض والارتفاع لجعله يقع ضمن خلية واحدة. لمزيد من التفاصيل، يُرجى الرجوع إلى [رسم المستطيلات الفردية والمتعددة في مرجع Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

يتضمن boxrig الحالي، عند تحريك المؤشر، خلية ما قبل الحركة وخلية ما بعد الحركة ضمن منطقة dirty. وبما أن عملية التصيير حتى الفصل السابق تمحو الإطار السابق، ثم ترسم الإطار في الموضع الحالي، فلا حاجة لجانب التطبيق إلى الاحتفاظ بموضع المؤشر السابق.

حتى عند عكس حركة المؤشر، يتم إدخال البيانات المستلمة إلى `boxrig_terminal_feed()` ثم استدعاء `draw_terminal()`. لا حاجة إلى تفسير رموز التحكم على جانب التطبيق، أو حساب موضع المؤشر مباشرةً.

بعد ذلك، سنجعل إنشاء النافذة يتم أيضًا بناءً على حجم الطرفية الحالي. يُرجى استبدال جزء `window = XCreateSimpleWindow(...)` في `main()` بما يلي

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

وبذلك، حتى لو قمت بتغيير `config.rows` و`config.columns` في الإعدادات الأولية، فلن تحتاج إلى تغيير كود إنشاء النافذة. إن مواقع التصيير للأحرف والمؤشر، ومنطقة العرض عند الإنشاء، تُحدد بناءً على عدد الخلايا وأبعاد البكسل في نفس الطرفية.

للتحقق من العمل، على سبيل المثال، يتم تغيير سلسلة النصوص المستلمة على النحو التالي

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

تعالج boxrig فاصل السطر ومحرف الرجوع للخلف، فيظهر النص "Next lin!" في السطر الثاني. يظهر إطار المؤشر في الخلية التالية مباشرةً، أي في الصف 1 والعمود 9 عند العد من 0. ويُفترض أن يستمر عمل الجرس الذي نفّذته في الفصل السابق عند ورود رمز BEL في النهاية.

## متابعة تغيير حجم النافذة

عند إجراء تغيير في حجم النافذة، فإن محاكيات الطرفية العادية لا تغيّر حجم خط الطرفية، بل تزيد أو تنقص عدد أعمدة السطر في الطرفية. وفي تطبيق هذا الدليل أيضًا، سنفكر في إعادة إنتاج هذا السلوك.

> على العكس من ذلك، فإن تنفيذ فكرة تغيير حجم الخط أمر ممكن أيضًا.

عند تغيير حجم النافذة، من الضروري مطابقة منطقة العرض التي يحددها نظام النوافذ، وعدد خلايا boxrig، والمحتوى الذي سيتم التصيير فعليًا. إذا تم طلب حجم النافذة مرة أخرى بناءً على نتيجة تحويل منطقة العرض إلى وحدات الخلايا، فقد تتعارض إجراءات المستخدم مع طلبات التطبيق، مما قد يؤدي إلى تذبذب الحجم.

اعتمادًا على بيئة التشغيل، تختلف أيضًا المواضع التي يتم فيها تحديد الحجم وتوقيت التصيير. وربما لأن هذا أكثر تعقيدًا مما تتصور، فسأذكر هنا أيضًا الاختلافات في بيئات أخرى

| البيئة | ملاحظات |
| :--- | :--- |
| X11 | يتلقى مدير النوافذ الأبعاد الداخلية المحددة عبر `ConfigureNotify`. وبما أنه قد توجد بكسلات زائدة لا تكفي لعرض الخلية، فإنه يقبل الأبعاد الفعلية ويقوم بالتصيير. |
| GTK 3 | تتم إخطارات تخصيص المساحة للودجات والتصيير بشكل منفصل. وإذا بدأ الانتظار للتصيير بعد تغيير التخصيص، فقد يفوت التصيير الذي اكتمل بالفعل، مما قد يؤدي إلى تأخر تحديث المحتوى. |
| GTK 4 | تمت إزالة تلميحات الهندسة الموجودة في GTK 3 ودالة `gtk_window_resize()`. إذا حاولت تصحيح الأبعاد المخصصة في كل مرة على مستوى الخلية، فمن السهل إنشاء حلقة متكررة من طلبات تغيير الحجم |
| Win32 | في عمليات النقل وتغيير الحجم التفاعلية، يتم الدخول إلى حلقة رسائل نمطية مخصصة. إذا تُركت عمليات التحديث لحلقة الأحداث العادية فقط، فقد يتأخر التصيير أثناء التشغيل، كما قد يحدث تعارض مع طلبات تغيير الحجم القادمة من مسار آخر |

> يرجى الانتباه إلى أن حجم الخلية الذي تشغله يتأثر بحجم الخط المستخدم (بالبكسلات). تفترض هذه الدليل أن الخط المستخدم محدود بنوع واحد فقط، وأن الخط ذو عرض ثابت (fixed-pitch)، وأن حجم الخط لا يتغير أثناء العرض.

في هذا الدليل، نقوم بقسمة العرض والارتفاع الداخليين المستلمين عبر `ConfigureNotify` على أبعاد خلية الخط الثابت لحساب عدد الأسطر وعدد الخانات. نقوم بتقريب الكسور للأسفل، ونعامل الجزء الزائد كخلفية للنافذة. نمرر عدد تلك الخلايا إلى `boxrig_terminal_resize()`، ثم نقوم بتصيير الخلايا والمؤشر بعد التغيير. ومن خلال عدم إنشاء معالجة تستدعي `XResizeWindow()` استجابةً لهذا الإشعار، نمنع حدوث حلقة في طلبات تغيير الحجم.

`boxrig_terminal_resize()` هي واجهة برمجة تطبيقات عامة لتغيير عدد الأسطر وعدد الخانات

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

يتم تحديد عدد الأسطر وعدد الخانات، كلاهما بقيمة 1 أو أكثر. نظرًا لأن سلاسل النصوص في الشاشة العادية تُعاد ترتيبها بناءً على معلومات السطور الجديدة والانكسار، فإن عرض الخلية قبل التغيير لا يُحفظ حتى بعد تغيير الحجم. في حال حدوث خطأ، يتم إرجاع خطأ، وفي هذا المثال ينتهي الأمر دون مواصلة التصيير.

يرجى إضافة الدالة التالية قبل `main()`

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

يتم إعادة تحجيم core فقط عندما يتغير عدد الخلايا، لكن إعادة التصيير تتم حتى عندما يبقى عدد الخلايا كما هو. ومن خلال إزالة الأجزاء الزائدة عند الطرف الأيمن والطرف السفلي، نمنع أيضًا بقاء النصوص قبل التصغير خارج الخلية. وإذا كانت النافذة أصغر من خلية واحدة، فإننا نحافظ على عدد خلايا core عند 1 أو أكثر، ونترك الأجزاء التي لا تتسع على الشاشة لعملية القص في X11.

بعد ذلك، يرجى استبدال `XSelectInput()` في `main()` بما يلي

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

عند إضافة `StructureNotifyMask`، يمكنك استقبال `ConfigureNotify` للنافذة المستهدفة. أضف الفرع التالي إلى حلقة الأحداث قبل معالجة انتهاء ClientMessage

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

لا يتم استخدام إشعارات النافذة الأخرى أو الإشعارات التي لا تمتلك أبعادًا موجبة، ويتم التصيير بعد نجاح تغيير core. وبما أن `ConfigureNotify` يحدث أيضًا عند نقل النافذة، فإن إمكانية حذف إعادة الترتيب عند تساوي عدد الخلايا تُعد مفيدة أيضًا. لمزيد من التفاصيل حول الأبعاد الداخلية ومحتوى الإشعار، يُرجى الرجوع إلى [أحداث ConfigureNotify في مرجع Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

عند توسيع النافذة التي تم تشغيلها أو تضييقها، ينبغي أن يتكيف انكسار النص وموضع المؤشر مع عدد الأسطر وعدد الخانات الجديدين.

> ملاحظة أنه بالنسبة لمزامنة التصيير الكاملة لـ GTK وWin32، وتغيير DPI، وتغيير حجم الخط، وما إلى ذلك، فمن الأفضل الرجوع إلى تنفيذ boxrig UI.

## الاتصال بعملية فرعية

boxrig core هي مكتبة مستقلة تمامًا. لا أعتقد أنه سيكون من الصعب فهم أنه، ليس فقط عرض الطرفية وإدخال المستخدم، بل أيضًا عدم اقتصار الكائن الذي تُجرى معه عمليات الإدخال والإخراج إلى الطرفية على عملية فرعية، أمر يمكن فهمه من التنفيذ حتى الآن.

على سبيل المثال، يمكن إجراء إرسال واستقبال البيانات لاتصال مأخذ TCP المباشر، كما يمكن ربطه بأجهزة مثل الأجهزة التسلسلية.

هنا، أخيرًا، سنتصل بعملية فرعية ونتحقق من إمكانية استخدامها كمحاكي طرفية.

> الاتصال بالعملية الفرعية ليس هدف هذا الدليل، ولكنه ضروري لشرح الفصل التالي، لذا سيتم عرضه هنا.

في بيئة POSIX، يتم استخدامPTY (طرفية وهمية) للاتصال بالعملية الفرعية.PTY هو مجموعة تتكون من الجانب master الذي تقوم التطبيقات بالقراءة والكتابة عليه، والجانب slave الذي تراه العملية الفرعية كطرفية. عند ربط مدخلات العملية الفرعية القياسية ومخرجاتها القياسية وأخطائها القياسية بالجانب slave، يمكن تبادل البيانات ثنائي الاتجاه عبر الجانب master. وعلى عكس الأنبوب العادي، يمكن للعملية الفرعية أيضًا استخدام معالجة المدخلات كطرفية واسترجاع الحجم.
لمزيد من التفاصيل، يُرجى الرجوع إلى [شرح PTY في صفحات man لنظام Linux](https://man7.org/linux/man-pages/man7/pty.7.html).

```mermaid
flowchart LR
    key["إدخال لوحة المفاتيح في X11"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"بيانات الخرج"| session["إرسال البيانات واستقبالها في الجلسة"]
    session -->|"كتابة إلى الطرف الرئيسي"| pty[PTY]
    pty -->|"قراءة من الطرف التابع<br/>المدخلات القياسية"| child["العملية الفرعية"]
    child -->|"كتابة إلى الطرف التابع<br/>المخرجات القياسية والأخطاء القياسية"| pty
    pty -->|"قراءة من الطرف الرئيسي"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"الخلايا والمناطق المطلوب إعادة رسمها"| draw["التصيير في X11"]
    core -->|"أحداث وطلبات المضيف"| host["معالجة الجرس والأحداث الأخرى"]
```

في هذا المثال، يتم تشغيل `/bin/sh -i`. ولتقليل جزء الاتصال، نستخدم `libboxrig-posix` و`libboxrig-session`، وهما مكتبتان عامتان لـ boxrig. هاتان المكتبتان منفصلتان عن core، وهما مسؤولتان عن تشغيلPTY والإدخال/الإخراج غير المحجوب. تقوم `boxrig_session_dispatch()` بإدخال سلسلة البايتات المستلمة منPTY إلى core، وإرسال بيانات مخرجات core إلىPTY.
تقوم هذه الدالة أيضًا بمعالجة الاحتفاظ بالمدخلات التي لم يتم إدخالها بالكامل، واستهلاك جزء فقط مما تمكن من إرساله عبر الكتابة الجزئية من قائمة انتظار الإخراج.

أولاً، قبل جميع `#include` في ملف المصدر، أضف التعريف التالي. هذا التعريف ضروري لتفعيل إعلانات واجهة برمجة تطبيقات POSIX

```c
#define _POSIX_C_SOURCE 200809L
```

سأضيف الرأس أيضًا

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

سيتم حذف سلسلة النصوص الثابتة `message` في `main()` و`consumed` التي تستقبل كمية إدخالها، لأنهما لم تعودا ضروريين. يُرجى استبدال عملية التهيئة التي جمعت بين `boxrig_terminal_create()` و`boxrig_terminal_feed()` السابقتين بما يلي

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

أضف متغيرًا مُهيأً بـ NULL في نفس موضع متغيرات الموارد الأخرى في `main()`. واجعل من الممكن تحريره عبر `cleanup` الموجود بالفعل حتى في حال فشل عملية التهيئة في منتصفها

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

بعد إنشاء نافذة X11، أضف ما يلي مباشرةً قبل حلقة الأحداث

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

تقوم دالة `boxrig_posix_pty_spawn()` بإنشاء PTY وعملية فرعية، وتضبط الجانب الرئيسي على وضع غير محظور. يتم تمرير عدد الأسطر وعدد الخانات الخاص بـ core كحجم أولي. تم تعيين `TERM` للعملية الفرعية إلى `dumb` بما يتوافق مع وظيفة العرض التي يتناولها هذا المثال. نظرًا لأن الجلسة تستعير `terminal` و`pty`، فلا يجوز تحريرهما قبل الجلسة.

بعد ذلك، يُرجى حذف `flush_terminal_output()` الذي كان يُكتب إلى المخرجات القياسية، وكذلك الاستدعاء الموجود في نهاية حلقة الأحداث. ستتولى الجلسة عملية الإرسال.

كانت دالة `XNextEvent()` السابقة تنتظر حتى تصل أحداث X11. ولمعالجة الحالات التي تصل فيها فقط مخرجات العملية الفرعية، سيتم تغيير الطريقة لتنتظر اتصال X11 وPTY معًا باستخدام `poll()`. يُرجى استبدال الجزء من بداية `while (running)` حتى `XNextEvent()` بالنص التالي. أما فروع Expose وKeyPress وMappingNotify وConfigureNotify وClientMessage اللاحقة، وكذلك أقواس إغلاق الحلقة، فسيتم استخدامها كما هي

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

تُخبر `ready` الجلسة، في حلقة التكرار التالية، بأن القراءة والكتابة أصبحت ممكنة بعد فترة الانتظار السابقة مباشرةً. لا يتم انتظار الكتابة إلا عندما تكون هناك بيانات في قائمة الإخراج. وإذا توقفت البيانات الواردة عند core، فسيتم إعادة المحاولة بعد أن تتوفر مساحة نتيجة استهلاك عنصر المضيف أو إرساله. وإذا لم تتوفر مساحة، فسيتم انتظار إشعار قابلية الكتابة لـ PTY، مع تكرار نفس المدخلات لمنع احتلال وحدة المعالجة المركزية. وبما أن الجلسة تضع حدًا أقصى أيضًا لكمية البيانات الواردة التي تُعالج دفعة واحدة، فإنها تستطيع معالجة أحداث X11 حتى في حال وجود إخراج متتالي من عمليات فرعية.

كما أنه إذا كانت هناك أحداث متبقية داخل Xlib، فلن ينتظر، وإذا كان `XPending()` يساوي 0 فلن يستدعي `XNextEvent()`. لمزيد من التفاصيل حول الانتظار وطابور الأحداث، يُرجى الرجوع إلى [شرح `poll()` في صفحات man لنظام Linux](https://man7.org/linux/man-pages/man2/poll.2.html) و[إدارة طابور الأحداث في مرجع Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

مباشرةً بعد `cleanup:`، أضف عملية التحرير التالية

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

يوقف هذا المثال العملية الفرعية المباشرة عند الانتهاء، ويسترجع حالة الانتهاء، ثم يحرر PTY. لمزيد من التفاصيل حول الهدف والإشارة لدالة `kill()`، يُرجى الرجوع إلى [شرح صفحات man لنظام Linux](https://man7.org/linux/man-pages/man2/kill.2.html). بعد ذلك، تتبع عملية تحرير موارد X11 القائمة والنواة.

في Makefile، يرجى استبدال تعريف `LIBBOXRIG` وقاعدة إنشاء أرشيفه بما يلي. كما سنضيف `-lutil` لاستخدام PTY على Linux

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

يمكن استخدام قواعد الارتباط الحالية لـ `hello-boxrig` كما هي مع هذه المتغيرة. عند البناء والتشغيل، سيظهر مؤشر أوامر الصدفة في النافذة. عند إدخال `printf 'Hello boxrig!\n'` والضغط على Enter، سيتم عرض مخرجات العملية الفرعية، وسيتم أيضًا إنهاء النافذة باستخدام `exit`. يمكن أيضًا إنهاء النافذة عبر عملية إغلاقها.

## إخطار العملية الفرعية بحجم الطرفية

لقد شرحنا في الفصل السابق أن boxrig يدير حجم الطرفية داخليًا. هنا، نستخدم تلك المعلومات لتمكين إخطار عملية فرعية بحجم الطرفية عبر Pty الخاص بها، بحيث تتمكن العملية الفرعية من متابعة تغييرات النافذة.

يتم تسجيل عدد الأسطر وعدد الخانات في PTY بشكل منفصل عن core. وبما أن حجم PTY لا يتغير حتى عند إعادة تحجيم core، فمن الضروري تعيين نفس عدد الأسطر وعدد الخانات لـ PTY أيضًا. يمكن للعملية الفرعية الحصول على هذا الحجم واستخدامه في ترتيب الإرشاد وإعادة رسم الشاشة.

دالة `boxrig_posix_pty_resize()` في مكتبة اتصال POSIX هي واجهة برمجة تطبيقات عامة لتعيين الحجم لـ PTY

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

في Linux، تستخدم هذه الدالة `ioctl(TIOCSWINSZ)`. عندما يتغير حجم PTY، ترسل النواة `SIGWINCH` إلى مجموعة العمليات في المقدمة الخاصة بتلك الطرفية. لذلك، لا حاجة لإرسال إشارة من التطبيق إلى عملية فرعية بشكل منفصل. لمزيد من التفاصيل، يُرجى الرجوع إلى [شرح `TIOCSWINSZ` في صفحات man لLinux](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).
ما إذا كان سيتم إعادة التصيير فعليًا أم لا يعتمد على العملية الفرعية، وليست كل البرامج تستجيب لتغيير الحجم.

أضف PTY إلى معامل `resize_terminal()` الذي أنشأته في الفصل السابق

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

يتم استبدال الجزء داخل تلك الدالة الذي يحصل على الحجم الحالي لـ core ويعيد تحديد حجمه بما يلي

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

يقارن باستخدام `boxrig_terminal_size()` مع الحجم الحالي، ولا يحدّث core وPTY إلا إذا كان هناك تغيير. القيمة المُمرَّرة إلى Pty ليست أبعادًا بالبكسل، بل عدد الأسطر وعدد الخانات المعتمدة في core. إذا فشل أحدهما، فإن العملية تنتهي عبر معالجة الأخطاء الخاصة بمكان الاستدعاء القائم. وبما أنه لا يمكن إلغاء تغييرات core وPTY دفعة واحدة، فإن العملية لا تستمر مع بقاء الأحجام غير متطابقة.

في فرع ConfigureNotify، يتم أيضًا إضافة `pty` إلى استدعاء `resize_terminal()`. يُرجى استخدام استدعاء `draw_terminal()` ومعالجة الأخطاء من الفصل السابق كما هما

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

عند تنفيذ `stty size` في الصدفة المُشغَّل، سيتم عرض عدد الأسطر وعدد الأحرف المسجلة في PTY. قم بتغيير حجم النافذة ثم نفّذ الأمر مرة أخرى، وتأكد من أن هذه القيمة تتبع عدد خلايا منطقة العرض.

من خلال التحقق باستخدام `stty size`، يمكنك التحقق من نتائج إشعار الحجم دون الاعتماد على وظيفة إعادة التصيير الخاصة بالعملية الفرعية. أما ما إذا كان الصدفة سيحدّث العرض استجابةً لتغيير الحجم، فهو يعتمد على تنفيذ ذلك الصدفة أو وظيفة تحرير السطر.

عند تشغيل برامج مثل `vim` تستخدم الشاشة بأكملها، يُرجى تعيين معرّف يُشير إلى وظيفة التحكم في الشاشة التي تدعمها الطرفية في متغير البيئة `TERM`. في هذا المثال، نُغيّر المعامل الثاني لدالة `boxrig_posix_pty_spawn()` التي تبدأ عملية فرعية من `"dumb"` إلى `"xterm"`. يتم تعيين هذا المعامل لـ `TERM` الخاص بالعملية الفرعية، ويُورَّث أيضًا إلى Vim الذي تم تشغيله من الصدفة.
`xterm` هو هدف [ملف توافق النواة](../compatibility.md)، لكن عملية التصيير في هذا المثال تظل مقتصرة على أحرف ASCII وعرض المؤشر البسيط.

`TERM` هي معلومات للحصول على تسلسل التحكم الذي تستخدمه Vim لتحريك المؤشر ومسح الشاشة وما إلى ذلك، من terminfo ومصادر أخرى. يتم إرسال إشعار تغيير الحجم عبر تحديث Pty المذكور سابقًا و`SIGWINCH`. بعد استلام هذا الإشعار، تحصل Vim على عدد الأسطر وعدد الخانات الجديدين، ثم تحدّث الشاشة لتتناسب مع منطقة العرض. لمزيد من التفاصيل، راجع [شرح معلومات الطرفية في Vim](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) و[معالجة تغيير الحجم لنظام Unix](https://github.com/vim/vim/blob/master/src/os_unix.c).

> يرجى ملاحظة أن التطبيقات CLI الكاملة مثل `vim` تحتوي على رموز تحكم وتسلسلات هروب أخرى يجب دعمها. لملء هذه، قد يكون من الأفضل البدء بتلبية معالجة عناصر المضيف الناقصة.

## تحسينات إضافية

من خلال التنفيذ حتى هذه النقطة، تم إنشاء طرفية تقوم بإدخال مخرجات العملية الفرعية إلى boxrig، وإرسال البيانات المولدة من إدخال المفاتيح إلى العملية الفرعية. كما أن تغيير حجم النافذة ينعكس على منطقة عرض core وعلى Pty الخاص بالعملية الفرعية.

بهذا تكتمل شرحات هذا الدليل. شكرًا لكم على جهودكم.

إذا كنت تنوي الشروع في تحسينات إضافية، فهناك تحديات من هذا القبيل. من الأفضل أن تقوم بتنفيذ الميزات التي تحتاجها بشكل تدريجي.

| ميزة | ملخص التنفيذ |
| :--- | :--- |
| عرض أحرف Unicode | استبدال عملية رسم حرف ASCII واحد فقط بمُحسِّن يتعامل مع سلسلة نصية UTF-8 ذات طول. كما يتم التعامل مع الأحرف المركبة والأحرف الكاملة العرض وبدائل الخطوط، مع مراعاة `column_width` و `continuation` لتجنب رسم نفس الحرف مرارًا |
| الألوان وزخارف الأحرف | يتم عكس `foreground` و `background` و `attributes` وغيرها الخاصة بالخلية في عملية التصيير. تُحل ألوان الفهرس عبر لوحة الألوان، وتُحل الألوان الافتراضية عبر واجهات استرجاع الألوان الديناميكية، مع التعامل تدريجيًا أولًا مع لون الخلفية ثم لون النص |
| إدخال المفاتيح وIME | يحصل على معلومات الأحرف والمعدلات من خريطة المفاتيح، كما يتعامل مع المفاتيح والتكرار والإطلاق التي تم حذفها في المثال الحالي. يُدخل سلسلة نصية UTF-8 المؤكدة من IME، ويدير أيضًا موضع عرض السلسلة النصية قيد التحرير والخيارات |
| الماوس والتركيز | يحوّل أحداث النافذة إلى إحداثيات الخلية أو حالة التركيز، ثم يُدخلها إلى `boxrig_terminal_send_mouse()` و `boxrig_terminal_send_focus()`. تُولَّد بيانات تقارير التركيز والماوس وفقًا للوضع الذي فعّلته العملية الفرعية |
| التمرير للخلف | الحصول على عدد الصفوف المحفوظة بواسطة `boxrig_terminal_scrollback_rows()`، وتطبيق عمليات عجلة التمرير أو شريط التمرير على `boxrig_terminal_set_viewport_offset()`. إعادة تصيير الخلايا بعد تغيّر منطقة العرض |
| تحديد ونسخ ولصق | يضيف تحديد السلسلة النصية باستخدام الفأرة والتكامل مع الحافظة. يتم إدخال اللصق عبر إجراءات البدء والبيانات والانتهاء لـ `boxrig_terminal_send_paste()`. يمكن أيضًا استخدام واجهة برمجة التطبيقات العامة في [دليل boxrig UI](./step-by-step-ui.md) للحصول على النطاق المحدد أو السلسلة النصية |
| طلبات المضيف وأحداثه عدا الجرس | ابدأ بتغيير العنوان ثم أضف دعم الحافظة والإشعارات وغيرها. التزم بطول البيانات ومدة صلاحيتها. لكل طلب لا تساوي فيه قيمة `request_id` الرقم 0، أبلغ عن اكتماله مرة واحدة فقط باستخدام `boxrig_terminal_complete_host_request()` بعد استهلاكه. |
| شكل المؤشر والوميض | يتم رسم الكتلة أو الخط المتسطر أو القضيب العمودي بناءً على `boxrig_cursor_view.shape`. عندما يكون `blinking` نشطًا، يتم تبديل العرض داخل حلقة الأحداث، وعند إخفاء المؤشر يتم استعادة عرض الخلية الواقعة أسفله |
| صورة التخزين وتوقيت التصيير | يتم الاحتفاظ بنتيجة التصيير بشكل منفصل عن النافذة، وفي Expose تُعرض صورة التخزين مرة أخرى. طالما أن `boxrig_terminal_synchronized_output()` نشط، يتم الحفاظ على العرض السابق دون استهلاك منطقة dirty، مع استمرار معالجة البيانات الواردة وعناصر المضيف |

بالإضافة إلى ذلك، فإن كود العينة `boxrig_term` هو مثال تم تنفيذه بشكل شامل باستخدام boxrig core، وهو يحقق وظائف أكثر تعقيدًا من الوظائف التي تم تنفيذها في هذا الدليل. وإذا رجعت إليه بعد فهم الدليل، فمن المرجح أن تعمق فهمك أكثر.

---

## الملحق — طرفية بسيطة مكتملة

كود المصدر الذي يطبق جميع التغييرات حتى هذه النقطة هو [simple_core_term.c](../../ja/step-by-step/simple_core_term.c). يمكن إجراء البناء باستخدام [Makefile](../../ja/step-by-step/Makefile) الموجود في نفس دليل المصدر.

يرجى تنفيذ ما يلي في جذر المستودع

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
