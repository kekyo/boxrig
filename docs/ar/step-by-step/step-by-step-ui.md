# تنفيذ تطبيق طرفية بسيط (واجهة المستخدم)

[English](../../en/step-by-step/step-by-step-ui.md) · العربية · [Español](../../es/step-by-step/step-by-step-ui.md) · [Français](../../fr/step-by-step/step-by-step-ui.md) · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · [Português](../../pt/step-by-step/step-by-step-ui.md) · [Русский](../../ru/step-by-step/step-by-step-ui.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

عند استخدام مكتبة مكتبة boxrig UI، يمكنك تنفيذ تطبيق طرفية بمجرد إضافة كمية صغيرة من الكود. يحتوي boxrig على boxrig core كمكتبة تقوم بمعالجة البيانات على مستوى أدنى. فيما يلي عرض موجز للاختلافات

- تحلّل مكتبة boxrig core تسلسلات البايتات وتفسّرها. تعمل باستقلال عن البيئة ومن دون تبعيات خارجية، لذا يمكنك استخدامها حتى مع الأجهزة والبيئات التي لا تدعمها boxrig افتراضيًا. ويتولى تطبيقك التحكم في جهاز العرض واستقبال الإدخال ومعالجة النصوص التي تمر عبر تلك الأجهزة.
- تستخدم مكتبة boxrig UI مكتبة boxrig core للرسم واستقبال الإدخال عبر أجهزة محددة. وتتيح لك واجهة البرمجة دمج عناصر X11 أو عناصر تحكم Win32 في تطبيقك والتحكم فيها ببضعة أسطر من الشيفرة.

هذا الدليل هو مادة تعليمية لتنفيذ تطبيق طرفية يعمل في بيئة X11 تدريجيًا، انطلاقًا من واجهة برمجة التطبيقات العامة الخاصة بـ boxrig UI. كما يتضمن نظرة عامة على الاستخدام في Wayland وOpenGL وWin32 (GDI) وDirect 2D/3D وغيرها.

واجهة boxrig UI مصممة للمطورين العامين، وليست مناسبة للمطورين الذين يرغبون في إضافة تحكم دقيق للغاية، أو الذين يرغبون في تنفيذ الطرفية في بيئة مختلفة تمامًا لا تدعمها واجهة boxrig UI. في مثل هذه الحالات، نوصي بمراجعة [دليل boxrig core](./step-by-step-core.md) أولًا.

الجمهور المستهدف هو المطورون الذين يفهمون لغة C (C99).

---

## أساسات مكتبة boxrig UI وتدفق البيانات الكلي

يتعاون مكتبة boxrig UI مع مكتبة boxrig core لتصيير الأحرف التي فسرتها مكتبة boxrig core وزخارفها، كما يوفر نموذجًا مجردًا ومكونات لإدخال مدخلات المفاتيح وما شابهها التي تتلقاها من نظام النوافذ إلى مكتبة boxrig core.

في الدليل الموجه لـ boxrig core، تم عرض خطوات الحصول على خلية، وهي وحدة عرض الأحرف، واحدة تلو الأخرى وتنفيذ التصيير لها، لكن في boxrig UI لا حاجة إلى تنفيذ هذه العملية بنفسك.

أولاً، يرجى فهم أدوار الهياكل الثلاثة التالية

| هيكل | دور |
| :--- | :--- |
| `boxrig_terminal` | هو boxrig core نفسه، ويدير الحالة المنطقية للطرفية. يفسر البيانات الواردة، ويحتفظ بالأحرف والزخارف والمؤشر وما إلى ذلك |
| `boxrig_ui_model` | يدير الحالة المنطقية لمكتبة boxrig UI. يربط الطرفية بـ boxrig UI، وينقل تغييرات الطرفية إلى واجهة العرض المتصلة بها |
| `boxrig_x11_terminal_component` | مكوّن boxrig UI لـ X11. يحتوي على نافذة فرعية، ويتعامل مع التصيير النصي وإدخال المفاتيح وتشغيل الماوس وIME وغيرها. بالإضافة إلى ذلك، تتوفر عدة مكوّنات متخصصة حسب المنصة مثل Wayland/OpenGL/Win32 |

هذه هياكل غير شفافة، ويتم إدارتها باستخدام دوال التوليد ودوال المعالجة. في هذا الدليل، يتم توليد طرفية واحدة فقط، ونموذج واجهة مستخدم واحد فقط، ومكوّن واحد فقط.

يتم وضع مكونات مكتبة boxrig UI داخل نافذة الوالد التي أنشأتها. يجب تنفيذ إنشاء نافذة الوالد، وحلقة الأحداث، وبدء العملية الفرعية والتواصل معها على جانب التطبيق. فيما يلي رسم تخطيطي بسيط

```mermaid
flowchart LR
    child["العملية الفرعية"] -->|"البيانات المستلمة"| session["معالجة الاتصال<br/>توصله بنفسك"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"تغييرات النص وتنسيقه"| model["نموذج boxrig UI"]
    model -->|"مزامنة التغييرات"| component["مكوّن boxrig UI"]
    component -->|"التصيير"| window["نافذة X11 فرعية"]
    events["حلقة أحداث X11<br/>تنفّذه بنفسك"] -->|"تمرير الأحداث"| component
    component -->|"ضغطات المفاتيح وغيرها"| terminal
    terminal -->|"بيانات الخرج"| session
    session -->|"البيانات المرسلة"| child
    terminal -->|"أحداث وطلبات المضيف"| host["التحكم في الطرفية<br/>تنفّذه بنفسك"]
```

### ربط الطرفية بـ boxrig UI

تُنشأ الطرفية باستخدام `boxrig_terminal_create()` في boxrig core. بعد ذلك، يتم إنشاء نموذج واجهة المستخدم المقابل للطرفية

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

يشير نموذج واجهة المستخدم إلى الطرفية، لكنه لا يتخلص من الطرفية. يجب الحفاظ على الطرفية حتى الانتهاء من استخدام نموذج واجهة المستخدم.

بعد ذلك، سيتم إنشاء مكون boxrig UI لـ X11

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

تُنشئ هذه الدالة نافذة فرعية مخصصة للمكوّن داخل نافذة الوالد المحددة. كما يتم إعداد المُحوّل والخطوط ومعالجة الإدخال في الوقت نفسه. نظرًا لأن نافذة الوالد ونموذج واجهة المستخدم يتم الرجوع إليهما فقط، يُرجى الاحتفاظ بهما حتى يتم التخلص من المكوّن.

### عرض البيانات الواردة

يتم إدخال البيانات المستلمة إلى `boxrig_terminal_feed()` في boxrig core. وعند تغيّر محتوى الطرفية، يتم تحديث العرض في boxrig UI وفق الترتيب التالي

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

تقوم دالة `boxrig_ui_model_synchronize()` بتوزيع التغييرات التي حدثت في الطرفية إلى واجهة العرض المتصلة بنموذج واجهة المستخدم. أما دالة `boxrig_x11_terminal_component_frame()` فتقوم بالتصيير استنادًا إلى تلك التغييرات. كلتا الدالتين هما دوال تُستدعى من جانب التطبيق، وليس من المفترض أن يتم التصيير تلقائيًا مجرد إدخال البيانات.

> السبب في أنها ليست مكونات تعمل بمجرد وضعها، مثل الودجات والتحكمات، هو ترك مجال للتخصيص وفقًا لمتطلبات التصيير لدى التطبيق المضيف. غير أن هذا العناء مصمم ليكون في أدنى حد ممكن.

فيما يلي، سنقوم بإضافة العمليات اللازمة تباعًا، مع التركيز على هذه الاستدعاء.

## تنفيذ الإصدار الأول

أولاً، نعرض السلسلة النصية الثابتة `"Hello boxrig UI!"` في نافذة بحجم 80 خانة × 25 سطرًا.

في هذا المثال، يتم تحديد الحجم الأولي للنافذة الأصلية من أبعاد خلايا الطرفية، ثم تمرير تخصيص الأصل إلى المكوّن، ويتم عكس عدد الصفوف وعدد الأرقام الناتجين إلى الطرفية. وبفضل هذا الترتيب، تستخدم النافذة الأصلية والمكوّن والطرفية نفس الشبكة.

نظرًا لأن boxrig UI هو من يُعد الخطوط، فلا حاجة لتحميل خطوط X11 بنفسك. تُرجع دالة `boxrig_x11_terminal_component_get_effective_metrics()` عرض وارتفاع خلية واحدة المستخدمة فعليًا، وفي هذا المثال تحدد حجم النافذة الأصلية المقابلة لـ 80 عمودًا و25 سطرًا.

تحدد دالة `boxrig_x11_terminal_component_allocate()` موضع المكوّن وحجمه داخل النافذة الأصل. وبما أنه يتم وضعه في المساحة الكاملة للنافذة الأصل، فإن نقطة الأصل هي `0, 0`. وتشير `BOXRIG_UI_WINDOW_EMBEDDED` إلى أن حجم المكوّن يجب أن يتبع تخصيص النافذة الأصل.

في هذا المثال، لتبسيط حساب الحجم الأولي، لا يتم عرض شريط التمرير. إذا تم حذف تحديد `scrollbar_presentation`، فبشكل افتراضي سيتم إضافة شريط تمرير خاص بالمكوّن.

`apply_grid_resize()` هي عملية تطبيق عدد الصفوف وعدد الأعمدة الذي حدده المكوّن على الطرفية. يجب إتمام هذه العملية قبل بدء التصيير. سيتم شرحها بالتفصيل في فصل تغيير الحجم.

يرجى حفظ الكود التالي باسم `hello_ui_term.c`.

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

### البناء ثم التشغيل

يستخدم هذا المثال مكتبة boxrig UI لـ X11، ومكتبة boxrig UI المشتركة بين المنصات، ومكتبة boxrig core. يلزم وجود حزمة التطوير الخاصة بـ X11 بالإضافة إلى Pango وCairo وFontconfig وD-Bus و`pkg-config`. لمعرفة بيئة البناء الخاصة بالمستودع بأكمله، يُرجى الرجوع إلى [README](../../../README_ar.md).

احفظ ملف `Makefile` التالي في نفس المجلد الذي يحتوي على الكود. إذا كنت ترغب في الاحتفاظ بملف Makefile الخاص بالنسخة النهائية الموجود بالفعل، فاحفظ الملفين في مجلد منفصل، وحدد المسار المطلق لمستودع boxrig في `BOXRIG_ROOT`.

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

سيتم البناء والتشغيل أدناه

```sh
make
./hello_ui_term
```

إذا تم حفظه في دليل آخر، فسيتم البناء على النحو التالي مثلاً

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

يتم عرض `Hello boxrig UI!` في النافذة، وإذا انتهى الأمر بعملية الإغلاق فهذا يعني النجاح. تتولى التطبيق معالجة عملية إغلاق النافذة الأصلية، بينما تتولى boxrig UI معالجة حدث Expose اللازم لتصيير النصوص.

### ترتيب تدمير الموارد

في الكود الأول، يتم التخلص من المكوّن، ونموذج واجهة المستخدم، والطرفية، والنافذة الأصل، واتصال X11 بالترتيب. وذلك لأن المكوّن يشير إلى نموذج واجهة المستخدم والنافذة الأصل واتصال X11، بينما يشير نموذج واجهة المستخدم إلى الطرفية.

عند تدمير المكوّن، يتم أيضًا تدمير نوافذه الفرعية ومُحوّلات العرض الخاصة به. لا حاجة إلى تدمير النوافذ الفرعية بشكل متراكم من جانب التطبيق. وبما أن النافذة الأصلية واتصال X11 مملوكان للتطبيق، فإن التطبيق هو من يقوم بتدميرهما في النهاية.

## تصيير الخلايا بكفاءة

الكود الأول يستدعي `boxrig_ui_model_synchronize()` و`boxrig_x11_terminal_component_frame()` أثناء التصيير. بهذا وحده، تقوم واجهة boxrig UI بتحديث العرض مع التركيز على الخلايا التي طرأت عليها تغييرات. لا حاجة إلى الحصول على مناطق dirty أو التصيير لكل خلية، وهما ما تم تنفيذهما في الدليل المخصص لـ core.

كما أن واجهة boxrig UI تقوم بالتصيير لألوان النصوص وألوان الخلفية والمؤشر والنصوص متعددة البايتات وما إلى ذلك. جرّب تغيير `message` في الكود الأول، على سبيل المثال، كما هو موضح أدناه

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

عند البناء والتشغيل، تُعرض الأسطر منفصلةً بنص أحمر وخط عريض. `\033` يمثل ESC، ويقوم boxrig core بتفسير تسلسل الهروب اللاحق. وبما أن boxrig UI يقوم بتصيير نتيجة التفسير، فلا حاجة إلى إضافة كود للزخرفة على جانب التطبيق.

> أثناء استخدام واجهة boxrig UI، يُرجى عدم استهلاك منطقة dirty الخاصة بـ boxrig core على جانب التطبيق. تقوم دالة `boxrig_ui_model_synchronize()` باسترجاع منطقة dirty وإرسالها إلى المكونات.

`boxrig_x11_terminal_component_frame()` لا ينتظر، بل ينفّذ دورة واحدة من عملية التصيير. إذا كان `frame.additional_dispatch` المُرجَع هو true، فهذا يعني أن هناك مهامًا لا تزال معلّقة للمعالجة في الخطوة التالية، لذا يُنفّذ الإطار مرة أخرى دون انتظار الأحداث.

`frame.frame_pending` يشير أيضًا إلى المهام غير المكتملة، لكنه يشمل أيضًا الحالات التي يكون فيها الانتظار جاريًا لإتمام تغيير الحجم أو لحدث X11. إذا نظرت إلى هذا الخاصية وحدها وكررت الحلقة، فستستمر في تشغيل المعالجة في الحالات التي ينبغي فيها الانتظار. في الكود الأول، يتم استخدام `additional_dispatch` لتحديد ما إذا كان سيتم إعادة التنفيذ.

## إدخال بيانات التفاعل

في الدليل المخصص للنواة، تم تحويل إدخال المفاتيح عبر X11 إلى أحداث مفاتيح لـ boxrig core، ثم إرسالها باستخدام `boxrig_terminal_send_key()` وما شابه. أما في boxrig UI، فيتم هذا التحويل بمجرد تمرير أحداث X11 إلى المكون.

يتضمن الكود الأول بالفعل المعالجات التالية

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

تتعامل المكونات مع أحداث إدخال المفاتيح، وتشغيل الفأرة، ونقل التركيز، وIME، والتحديد والتصيير. ومن خلال القيمة المرتجعة، يمكن تحديد ما إذا كان المكون قد معالج ذلك الحدث أم لا

| قيمة الإرجاع | المعنى |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | تمت معالجته بواسطة المكوّن |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | هذا حدث يتعلق بأشياء غير المكوّن، مثل النافذة الأصلية. يتم معالجته على جانب التطبيق |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | لا توجد مساحة فارغة كافية لتخزين بيانات الإخراج. سيتم الاحتفاظ بنفس الحدث، وإعادة المحاولة بعد توفر مساحة فارغة |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | فشلت المعالجة |

يرجى تمرير جميع الأحداث إلى جميع المكونات دون تضييق نطاق النافذة المستهدفة من جانب التطبيق. وذلك لأن اتصالات IME تستخدم أيضًا أحداثًا تستهدف كل شيء باستثناء النافذة الفرعية المخصصة للإدخال. أما عمليات إنهاء النافذة الأصلية وما شابه فتُرجع كـ `UNRELATED`، لذا يمكن معالجتها لاحقًا.

الكود الأول، عندما ينتقل التركيز إلى العنصر الأب، ينقل التركيز إلى المكوّن عبر `boxrig_x11_terminal_component_request_focus()`. وبذلك يمكن للنافذة الفرعية استقبال إدخالات المفاتيح. كما أن إجراء إعدادات الموقع اللغوي قبل إنشاء المكوّن هو أيضًا استعداد لـ IME.

ومع ذلك، في هذه المرحلة لا توجد عملية فرعية. إدخال المفاتيح يصبح بيانات خرج، ولكن نظرًا لأن تلك البيانات لا تُدخل كمحتوى عرض، فإن إدخال الأحرف لن يظهر في النافذة. في الفصل التالي، سنتحقق من بيانات الخرج المولدة.

في الكود الأول، يتم أيضًا جعل `BLOCKED` شرطًا للإنهاء. في القسم الخاص بالاتصال بالعملية الفرعية، سيتم تغييره بحيث يعيد محاولة نفس الحدث دون إنهاء.

## إرسال بيانات الإخراج

تقوم واجهة boxrig UI بإرسال إدخالات المفاتيح إلى boxrig core، لكنها لا تحدد وجهة إرسال بيانات الإخراج المولدة. يجب على جانب التطبيق استرداد بيانات الإخراج وإرسالها إلى عملية فرعية وما شابه. كما أن الاستجابة للاستعلامات القادمة من الطرفية تكون مضمنة أيضًا في بيانات الإخراج نفسها.

نظرًا لعدم وجود عملية فرعية بعد، فسنقوم هنا بكتابة الناتج إلى مخرجات التطبيق القياسية للتحقق منه. يُرجى إضافة الدالة التالية قبل `main()`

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

قبل `boxrig_ui_model_synchronize()` في حلقة الأحداث، أضف ما يلي

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

قم بالبناء والتشغيل، ثم أدخل أحرفًا وأرقامًا في نافذة boxrig UI. إذا تم كتابة تلك الأحرف والأرقام في الطرفية التي تم منها التشغيل، فهذا يعني أن العملية ناجحة. ولعرض الأحرف المدخلة في نافذة boxrig UI، يتم إدخال الأحرف التي تم إرجاعها من جانب العملية الفرعية كبيانات استقبال.

تُدار سلسلة البايتات التي يتم الحصول عليها عبر `boxrig_terminal_output_peek()` بواسطة الطرفية. يرجى استهلاك عدد البايتات التي تم إرسالها فقط باستخدام `boxrig_terminal_output_consume()`. قد ينتظر هذا الكود المخصص للتحقق كتابة البيانات إلى المخرجات القياسية. في الفصول اللاحقة، سيتم استبداله باتصال PTY الذي لا ينتظر.

## معالجة عنصر المضيف

يتولى boxrig UI عملية التصيير للأحرف والمؤشر، لكن تغيير عنوان النافذة وعناصر المضيف مثل الجرس يجب معالجتها على جانب التطبيق. وهنا، وكما في الدليل المخصص لـ core، سنعالج الجرس فقط، وسنتجاهل عناصر المضيف الأخرى.

في boxrig UI، يمكنك إنشاء نافذة واحدة لاسترجاع عناصر المضيف بالنسبة لنموذج UI. أولاً، أضف ما يلي إلى إعلان المتغيرات في `main()`

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

بعد نجاح إنشاء الطرفية والمكونات، قبل التكوين الأولي، يُرجى إضافة ما يلي

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

بعد ذلك، أضف الدوال التالية قبل `main()`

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

قبل `send_output()` في حلقة الأحداث، يُرجى إضافة ما يلي

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

في معالجة الإنهاء أيضًا، قبل تدمير نموذج واجهة المستخدم، يتم إضافة ما يلي

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

للتحقق، أضف `\a` في نهاية السلسلة النصية الثابتة

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

عند القيام بالبناء وتشغيله، يُطلب رنين الجرس بالإضافة إلى العرض. ما إذا كان صوت الجرس سيُسمع أم لا يعتمد على إعدادات بيئة X11. لمعرفة التفاصيل حول الإعدادات والسلوك، يُرجى الرجوع إلى [شرح وظيفة الجرس في Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html).

كما يتم استهلاك عناصر المضيف غير المدعومة، وبالنسبة للطلبات التي تتطلب استجابة، يتم إرسال إشعار إتمام يفيد بأنها "غير متاحة". وذلك لأن ترك العناصر غير المعالجة في الطابور سيؤدي في النهاية إلى عدم القدرة على مواصلة إدخال بيانات الاستقبال.

## تحكم حجم الطرفية والمؤشر

يحتفظ boxrig core بعدد الأسطر وعدد الخانات في الطرفية. كما يفسر boxrig core موضع المؤشر وشكله، ويقوم boxrig UI بالتصيير، لذلك لا حاجة إلى أن تحصل التطبيقات على إحداثيات المؤشر وتقوم برسمها.

على سبيل المثال، عند تغيير سلسلة النصوص الثابتة إلى ما يلي، سيظهر المؤشر في الموضع التالي لسلسلة النصوص

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

في المثال الأول، تم تعطيل الوميض. هنا، نقوم بتوصيل محول poll القياسي، ونفعّل وميض المؤشر ورسوم متحركة الصور. يدير runtime المشترك الساعة والمواعيد النهائية، ولا يطلب الإطارات إلا عند تغيير العرض. كل ما يحتاجه جانب التطبيق هو معالجة الأحداث العادية ومعالجة الإطارات.

أولاً، أضف ما يلي في بداية الملف، قبل جميع `#include`.

```c
#define _POSIX_C_SOURCE 200809L
```

بالإضافة إلى ذلك، يرجى إضافة الرؤوس التالية.

```c
#include <errno.h>
#include <poll.h>
```

أولاً، أضف adapter إلى إعلانات المتغيرات في `main()`.

```c
boxrig_ui_animation_poll *animations = NULL;
```

قبل إنشاء component، قم باستبدال السطرين اللذين تم تعطيل وميضهما في المثال الأول بالعملية التالية.

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

في `cleanup`، يرجى تحرير adapter مباشرةً بعد التخلص من component.

```c
boxrig_ui_animation_poll_destroy(animations);
```

سيتم استبدال حلقة الأحداث بأكملها بما يلي. وهذا يشمل أيضًا معالجة عنصر المضيف وبيانات الإخراج التي أُضيفت في الفصل السابق.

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

دور `boxrig_ui_animation_poll_dispatch()` هو تحديث العرض الذي حان موعده وطلب الإطارات اللازمة. يتم التصيير باستخدام `frame()` العادي. كما يحدد runtime وقت بدء الرسوم المتحركة للصور المستلمة حديثًا والتصيير المتزامن أثناء مزامنة النموذج.

تعكس دالة `boxrig_ui_animation_poll_prepare_wait()` مهلة runtime في الانتظار العادي. إذا لم يكن هناك هدف، فإن الانتظار يكون غير محدود. لا يحتاج المستخدم إلى حساب الفترة أو وقت الوميض التالي. وبما أن تحديث ساعة نفس الطرفية يدويًا يجعلها في حالة `BUSY`، فإن هذا المثال لا يستدعي واجهة برمجة تحديث الوقت.

كما هو موضح في [شرح قائمة انتظار الأحداث في Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management)، تُحفظ الأحداث أيضًا داخل Xlib. فإذا انتظرنا فقط مؤشر ملف الاتصال، فقد نفوت معالجة الأحداث التي تم استقبالها بالفعل، ولذلك نتحقق أيضًا من `XPending()` قبل الانتظار. كما أنه، وفقًا لـ [شرح poll](https://man7.org/linux/man-pages/man2/poll.2.html)، نقوم بإرسال الـ adapter في حلقة التالية أيضًا عند حدوث انتهاء المهلة.

عند القيام بالبناء وتشغيله، ومنح النافذة التركيز، فإن وميض المؤشر يستمر حتى دون إجراء أي عمليات أخرى.

## متابعة تغيير حجم النافذة

بعد ذلك، يتم تغيير حجم المكون والطرفية بما يتوافق مع تغيير حجم النافذة الأصلية. تقوم واجهة boxrig UI بحساب عدد الأسطر وعدد الخانات من عدد البكسلات والخط الفعلي. لا حاجة إلى إجراء عملية قسمة باستخدام حجم خلية واحدة على جانب التطبيق.

يتم معالجة تغيير الحجم وفق الترتيب التالي

1. من `ConfigureNotify` للنافذة الأصلية، يتم الحصول على العرض والارتفاع المخصصين فعليًا.
2. يتم تمرير عرضه وارتفاعه إلى `boxrig_x11_terminal_component_allocate()`.
3. في `boxrig_x11_terminal_component_take_layout_action()`، يتم الحصول على تغييرات عدد الأسطر وعدد الخانات.
4. تغيير عدد الأسطر وعدد الخانات في الطرفية، وإبلاغ المكوّن بأن تغييرات نفس الإصدار قد اكتملت.
5. مزامنة نموذج واجهة المستخدم، وتنفيذ الإطار.

إشعار التخصيص وحده لا يغير عدد أسطر الطرفية وعدد الخانات. وعند الاتصال بعملية فرعية، فإنه نظرًا لضرورة تغيير حجم جهة الاتصال في الوقت نفسه، فإن تطبيق التغيير يصبح مسؤولية جانب التطبيق.

### تمرير حجم العنصر الأب إلى المكوّن

في الكود الأول، يتم تحديد التكوين الأولي داخل `main()`. ولأن نفس المعالجة تُستخدم أيضًا لتغيير الحجم، يُرجى إضافة الدالة التالية قبل `main()`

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

يشمل العرض أيضًا شريط التمرير الخاص بالمكوّن. حتى عند تفعيل شريط التمرير، يُرجى عدم خصم هذا العرض على جانب التطبيق، وتمرير عرض العنصر الأب كما هو.

يتم إضافة `StructureNotifyMask` إلى عملية اختيار أحداث النافذة الأصلية

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### تطبيق تغييرات عدد الأسطر وعدد الخانات

يتم استبدال `apply_grid_resize()` في الكود الأول بـ `process_layout()` التالي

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

يتضمن `GRID_RESIZE` عدد الصفوف والأعمدة الجديد، بالإضافة إلى الإصدار الذي يحدد هذا التغيير. نظرًا لأن `take_layout_action()` تحصل على تغيير واحد مرة واحدة فقط، يرجى إتمام نتيجة التطبيق باستخدام `action.revision` الذي تم الحصول عليه.

`CONTENT_SIZE` هو طلب بتغيير حجم العنصر الأب أيضًا، على سبيل المثال عند تغيير الخط. في هذا التطبيق البسيط، تم اعتماد سياسة الحفاظ على تخصيص العنصر الأب، ويتم إتمام الرفض بالعرض والارتفاع الحاليين. نظرًا لأن إحداثيات دالة الإتمام هي عشرية ثابتة 26.6، فإن عدد البكسلات يُضرب في `BOXRIG_UI_FIXED_ONE` ثم يُمرر. لن يتم إضافة تغيير الخط عبر الإجراءات في هذا الدليل.

### تعديل الإعدادات الأولية وحلقة الأحداث

يتم استبدال كتلة الإعداد الأولي الموجودة في `main()` بما يلي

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

بعد ذلك، في الجزء الذي يعالج `UNRELATED` ضمن حلقة الأحداث، نضيف تغيير الحجم قبل شرط `FocusIn`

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

بعد معالجة الحدث، أضف ما يلي في نهاية الحلقة

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

نظرًا لأنه قد تتحدد متطلبات حجم جديدة أثناء تنفيذ الإطار، فأضف نفس الاستدعاء مباشرةً بعد نجاح `boxrig_x11_terminal_component_frame()` أيضًا.

بعد البناء والتشغيل، عند تكبير النافذة، تزداد أيضًا منطقة عرض الطرفية. في الفصل التالي، سنربط عملية فرعية، وسنجعل عدد الأسطر وعدد الخانات لديها يتبع نفس التغيير.

## الاتصال بعملية فرعية

يقوم الكود حتى هذه النقطة بإدخال سلسلة نصية ثابتة كبيانات واردة، وكتابة بيانات الإخراج المولدة من إدخال المفاتيح إلى الإخراج القياسي. سيتم استبدال ذلك بالاتصال مع عملية فرعية باستخدام PTY. PTY هو وجهة إدخال/إخراج يمكن التعامل معها كطرفية من العملية الفرعية.

لا تُنشئ مكونات مكتبة boxrig UI عمليات فرعية أو PTY. يقوم جانب التطبيق بربط مكتبة boxrig الخاصة بـ POSIX بمكتبة الجلسة. تُدخل الجلسة البيانات الواردة إلى boxrig core، وتُرسل البيانات الصادرة إلى PTY. كما تتولى الجلسة أيضًا الاحتفاظ بالبيانات التي لم يتسن معالجتها سوى جزئيًا.

### إنشاء PTY والجلسة

يرجى إضافة الرأس التالي

```c
#include "boxrig/posix.h"
#include <signal.h>
```

أضف ما يلي إلى إعلان المتغيرات في `main()`

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

قبل الإعداد الأولي، نضيف العمليات التالية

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

تقوم دالة `boxrig_posix_pty_spawn()` بتشغيل عملية فرعية متصلة بـ PTY. المعامل الثاني `"xterm"` هو نوع الطرفية الذي يتم تعيينه لمتغير البيئة `TERM` للعملية الفرعية. `TERM` ليس متغيرًا يشير إلى عدد الأسطر أو عدد الخانات، بل يحدد افتراضات مثل تسلسلات الهروب التي تستخدمها العملية الفرعية.

هنا، نقوم بحذف إعلانات متغيرات `message` و`consumed` الثابتتين كسلاسل نصية، وكذلك `boxrig_terminal_feed()` في الإعداد الأولي والتحقق من كمية الاستهلاك. كما نحذف `send_output()` واستدعاءه. بما أن عمليات الاستقبال والإرسال تُترك للجلسة، فلا يجوز استهلاك نفس بيانات الإخراج بنفسك.

### إخطار العملية الفرعية بحجم الطرفية

في `process_layout()` من الفصل السابق، يتم تغيير عدد الأسطر وعدد الخانات فقط في boxrig core. ولإبلاغ العملية الفرعية بنفس الحجم، يتم تغيير المعامل الثاني من `boxrig_terminal *terminal` إلى `boxrig_session *session`، واستبدال تطبيق `GRID_RESIZE` بما يلي

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

احتفظ بعملية إشعار الإتمام كما هي. كما يرجى تغيير المعامل الثاني من `terminal` إلى `session` في جميع الأماكن التي تُستدعى فيها `process_layout()`.

تقوم دالة `boxrig_session_resize()` بتغيير كل من PTY والطرفية. تستخدم تنفيذية PTY الخاصة بـ POSIX الدالة `TIOCSWINSZ`، وفي Linux يتم إبلاغ مجموعة العمليات في المقدمة بتغيير الحجم عبر `SIGWINCH`. وبفضل ذلك، يمكن لبرامج مثل vim التي تُشغَّل من الصدفة أن تحصل على الحجم الجديد أيضًا. لمزيد من التفاصيل، يُرجى الرجوع إلى [شرح تغيير حجم TTY](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).

### تنفيذ الاتصال ومعالجة الأحداث في نفس الحلقة

في حلقة الأحداث، يجب الانتظار لكل من اتصال X11 وPTY. تُمرَّر نتيجة الانتظار إلى الجلسة وفقًا للمطابقة التالية

| اهتمام الجلسة | شرط الانتظار باستخدام poll | حالة الاستعداد المُمرَّرة إلى الجلسة |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | إعادة محاولة بيانات الاستقبال المحتفظ بها | تنفيذ dispatch حتى في غياب حالة الاستعداد |

يتم أيضًا تغيير ترتيب الحلقة على النحو التالي

1. تحديث الوقت الحالي، ومتابعة الاستقبال والإرسال عبر `boxrig_session_dispatch()`.
2. معالجة عنصر المضيف.
3. يُمرر أحداث X11 إلى المكون، ويتم أيضًا معالجة أحداث النافذة الأصلية.
4. تطبيق تغييرات عدد الأسطر وعدد الأرقام على الجلسة.
5. يتم مزامنة نموذج واجهة المستخدم، وتنفيذ الإطار. وفور ذلك مباشرةً، يتم أيضًا التحقق من طلب الحجم.
6. تحقق من شروط الاتصال التالية ومواعيد انتهاء الرسوم المتحركة، ثم انتظر اتصال X11 وPTY.

عندما لا تتمكن `boxrig_session_dispatch()` من المضي قدمًا في إدخال البيانات الواردة، فإنها تُنشئ مساحة فارغة عبر استهلاك عناصر المضيف أو إرسال المخرجات، ثم تعيد محاولة البيانات المحتفظ بها. إذا اقتصر الأمر على النظر إلى `INTEREST_DISPATCH` وتم تعيين وقت الانتظار إلى 0، فقد تستمر الدالة في تنفيذ الحلقة حتى عندما لا تتوفر مساحة فارغة. في النسخة النهائية، تتحقق أيضًا مما إذا كانت عملية dispatch السابقة متعطلة، أو ما إذا كانت عناصر المضيف قد استُهلكت، أو ما إذا كان الإرسال قد تقدم.

لا يجوز التخلص من أحداث X11 التي أصبحت `BLOCKED` بعد استخراجها. في النسخة النهائية، تُحفظ في `blocked_event`، وقبل استخراج حدث جديد، يتم إعادة محاولة نفس الحدث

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

عندما تكون الأحداث المحفوظة متراكمة، فحتى لو كانت هناك أحداث لاحقة في Xlib، فلن يتم تكرار الحلقة فورًا لمجرد ذلك. بل سيتم تقديم البيانات إلى PTY وتقدم الإطار، وانتظار شروط تتيح إعادة المحاولة. خلال هذه الفترة، لن تُدرج أيضًا إشعارات القابلية للقراءة الخاصة باتصال X11 ضمن مجموعة الانتظار، لتجنب إعادة التشغيل بسبب أحداث لا يمكن استخراجها بعد. وبما أن المدخلات قد تُحتفظ بها داخل المكوّن أيضًا، فطالما أن `frame.input_blocked` صحيح وأن عملية الإرسال لم تتقدم، فسيتم كبح إعادة التنفيذ الفوري عبر `additional_dispatch` أيضًا، وانتظار أن تصبح PTY قابلة للكتابة.
علاوة على ذلك، من خلال معالجة أحداث X11 واحدًا تلو الآخر في كل حلقة، يتم إعادة المعالجة إلى الاتصال والتصيير طوال استمرار الأحداث.

أولاً، نضيف إلى إعلانات المتغيرات في `main()` متغيرًا يحتفظ بحالة الاستعداد للأحداث التي سيتم إعادة محاولتها وللاتصال

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

بعد ذلك، قم بتعويض حلقة الأحداث بأكملها بما يلي. وهذا يشمل أيضًا معالجة تغيير الحجم ونقل التركيز وعمليات الإنهاء.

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

حتى عند إشعار قطع الـPTY، يتم قراءة بيانات الاستقبال المتبقية أولاً، ثم يتم تحديد انتهاء الجلسة. عندما يصبح `dispatched.peer_closed` بقيمة true، تنتهي التطبيق أيضًا.

### إضافة معالجة الإنهاء

في معالجة الإنهاء، يتم إيقاف استقبال أحداث المكوّن ثم تدميره، وبعد تدمير الجلسة، يتم إنهاء العملية الفرعية واستردادها. يُرجى تغيير الجزء الواقع بين عملية تدمير المكوّن وعملية تدمير نموذج واجهة المستخدم كما يلي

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

نظرًا لأن الجلسة تشير إلى الطرفية وPTY، فإنها تُتلف قبل أي منهما. وبما أن مجرد تدمير Pty لا يؤدي إلى استرداد العملية الفرعية، فإننا نستدعي أيضًا `boxrig_posix_pty_wait()`. في هذا التطبيق البسيط، نتبع سياسة إجبار العمليات الفرعية المباشرة على الإنهاء عند الانتهاء.

### البناء والتحقق من العمل

سيتم تغيير قائمة المكتبات في Makefile إلى ما يلي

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

هذا تعيين لاستبدال `LIBBOXRIG` و`libraries` القائمين. يمكنك إضافة `-lutil` إلى `LDLIBS` القائم، ويمكنك إجراء البناء حتى مع الاحتفاظ بأسماء المصدر وملف التنفيذ كما هي.

عند القيام بالبناء وتشغيله، ستظهر رسالة استدعاء الصدفة بدلاً من سلسلة نصية ثابتة. أدخل `echo hello` وما شابه، وإذا ظهرت النتيجة في نافذة boxrig UI فهذا يعني أن العملية ناجحة.

بعد ذلك، عند تنفيذ `stty size`، سيتم عرض عدد الأسطر وعدد الأرقام. في الحالة الأولية، يكون `25 80`. قم بتغيير حجم النافذة ثم نفّذ مرة أخرى، وتأكد من أن القيمة تتغير. حتى عند تشغيل vim أو ما شابه، سيتم استخدام إشعار تغيير الحجم نفسه.

## اختيار أسلوب الإدخال (IME) وطريقة عرض الاقتراحات في GTK وWayland

في إعدادات إنشاء ويدجتات GTK 3/4، يتم اختيار `ime_policy` من بين `BOXRIG_GTK_IME_AUTO` الافتراضي، و`BOXRIG_GTK_IME_GTK` الخاص بـ GTK عادةً، و`BOXRIG_GTK_IME_IBUS` المباشر لـ IBus. تقوم AUTO بمطابقة الخلفية الفعلية لـ GDK، وإصدار GTK، ووظائف إدخال Wayland، والوحدة المحددة صراحةً. في GTK 4 ابتداءً من 4.23.4، تُعطى الأولوية لإدخال Wayland القياسي المتوافق مع خصائص المقطع، بينما في البيئات القديمة أو X11 يتم الاتصال مباشرةً بـ IBus المحدد.

يتم تحديد طريقة عرض المرشحات عبر `candidate_policy` في إعدادات التوليد. القيمة الافتراضية `BOXRIG_UI_CANDIDATE_AUTO` تستخدم عرض المرشحات داخل الطرفية مباشرةً عبر IBus، وعبر مسار قياسي تستخدم عرض المرشحات الخاص بنظام التشغيل. `BOXRIG_UI_CANDIDATE_SYSTEM` تطلب عرض نظام التشغيل، و`BOXRIG_UI_CANDIDATE_CLIENT` تطلب العرض داخل الطرفية. يختار CLIENT IBus القابل للاستخدام مع الاختيار التلقائي، لكنه لا يكتب فوق مسار GTK أو module المحدد صراحةً. AUTO لـ GTK 4/X11 عند تحديد SYSTEM يستخدم عادةً إدخال GTK.

من خلال `boxrig_gtk3_terminal_widget_get_ime_state()` أو `boxrig_gtk4_terminal_widget_get_ime_state()`، يمكنك التحقق من مسار الإدخال، وسبب الاختيار، ومالك عرض الخيارات، وسبب عدم توفرها. النوع العام موجود في [رأس إدخال GTK المشترك](../../../include/boxrig/gtk/input.h). في حال فشل الاتصال بـ IBus، يعود إلى إدخال عادي ولا يبلغ بأن عرض الخيارات متاح.

في Wayland الأصلي، يتم تحديد `input_method` و`candidate_policy` في `boxrig_wayland_context_config`. طريقة الإدخال الافتراضية للمكتبة هي `BOXRIG_WAYLAND_IME_WAYLAND`. إذا كنت بحاجة إلى نفس اختيار التلقائي الموجود في الأمثلة المرفقة، فحدد `BOXRIG_WAYLAND_IME_AUTO`. قيم إعدادات المرشحات مشتركة مع GTK. يمكن التحقق من المسار الفعّال عبر تشخيص السياق، ومن حالة المرشحات باستخدام `boxrig_wayland_terminal_component_get_diagnostic()`.

الخيارات داخل الطرفية متاحة في كل من Cairo وOpenGL، وتُرتَّب وفقًا لمؤشر الاختيار ومنطقة عرض الطرفية. تُعرض النطاق الذي يتضمن الخيار المحدد، وإذا وُجدت أسطر لا يمكن عرضها بالكامل، فتُشار إلى الاتجاه. تُستخدم عمليات التحكم عبر إدخال لوحة المفاتيح في برنامج IME، ولا يتم إرسال النقر أو تدوير عجلة الماوس فوق الخيارات إلى الطرفية الخلفية. عند فقدان التركيز، تُحذف الخيارات. إن مسح عرض الخيارات، وسياسة تأكيد أو إلغاء النص قيد التحرير، هما إعدادان منفصلان.

لا تتضمن النصوص الأصلية لـ screen أو Pty في الطرفية المرشحات والنص قيد التحرير. في الطرفية العادية، لا يتم تمرير سوى الأحرف المؤكدة إلى Pty. وإذا كان التطبيق نفسه يمتلك مستندًا قابلًا للتحرير، فيتم ربط مالك المستند عبر واجهة برمجة التطبيقات في القسم التالي.

## تمرير مستند التطبيق القابل للتحرير إلى أسلوب الإدخال (IME)

في الطرفية العادية، تتولى العملية الفرعية، مثل الصدفة، تحرير نص الإدخال. تُرسل المحارف التي يؤكّدها أسلوب الإدخال (IME) إلى PTY، ولا يُستنتج المستند الجاري تحريره من محتوى الشاشة المعروض. إذا كان التطبيق نفسه يدير النص والمؤشر، فيمكنه استخدام واجهة برمجة المستند القابل للتحرير في واجهة العرض.

احفظ المثال التالي باسم `editable_document.c`. يتيح لك تجربة إتاحة النص والاستبدال المتزامن ورفض التغييرات من قِبل مالك المستند دون فتح نافذة. استخدم مالك المستند نفسه عند دمج المثال في عنصر واجهة يستقبل الإدخال من IME.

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

يتم تنفيذه باستخدام الأمر التالي. هدف هذا المثال قد تمت إضافته إلى ملف Makefile القائم الخاص بالدليل.

```sh
make editable_document
./editable_document
./editable_document --reject
```

تظهر نتيجة النجاح بالشكل `前か語後 revision=2 cursor=9 pty=0` ونتيجة الرفض بالشكل `前かな後 revision=1 cursor=9 pty=0`. إذا طُبّق الطلب مرتين في جيل الإدخال نفسه، تُرجع المحاولة الثانية `BOXRIG_UI_STALE` ولا يتغير النص مرة أخرى. يتيح هذا المثال النص كاملًا. في المستندات الكبيرة، أتح جزءًا محدودًا يشمل المؤشر ونقطة الارتكاز، وحدّد في `context_offset` موضع أول بايت في هذا الجزء بالنسبة إلى بداية المستند.

### الاتصال بالويدجت والملكية

عند الاتصال بمدخلات فعلية، يتم استبدال الـ view الذي تم إنشاؤه في المثال أعلاه بـ view المكوّن. هذا مثال على الحصول على وجهة الاتصال للمستند باستخدام مكوّن X11.

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

في GTK 3/4 وWayland الأصلي أيضًا، يتم استخدام `view()` الخاص بكل ويدجت أو مكوّن على حدة. عند استخدام محولات الإدخال منخفضة المستوى لـ X11 وWin32 بشكل منفصل، يتم تحديد نقطة الاتصال صراحةً باستخدام `set_editable_document()`. بالنسبة لمكوّنات Win32، يلزم أيضًا إعداد `boxrig_win32_terminal_component_set_editable_document_provider(component, true)`.
يتولى مالك المستند عرض المستند وإدارة المؤشر في التطبيق. لا تُرسم السلسلة النصية المنشورة تلقائيًا على شاشة الطرفية.

حالة النص الأساسي والدالة المرتجعة تكون مملوكة للتطبيق، بينما تنسخ العرض السياق المعلن. مصدر الوثيقة المسترجعة له نفس عمر العرض. السلاسل النصية داخل اللقطة مستعارة، ولا يمكن الرجوع إليها إلا حتى تتم تحديث حالة الوثيقة التالية. عند الحفظ، يتم النسخ باستخدام الطول. النافذة التي تُرجعها `get_context()` قد لا تكون مُنهاة بـ NUL عند الموضع المحدد بالطول.

تقوم دالة الاستدعاء المتزامنة بمطابقة معرّف المستند للطلب مع نسخة المحتوى ونطاق البايتات المطلق، ثم تقوم بالاستبدال مرة واحدة فقط. تقوم بتحديث المحتوى قبل إرجاع `BOXRIG_UI_OK`، وتعتمد نسخة المحتوى التالية الممررة وموضع المؤشر. عند إرجاع فشل، لا تقوم بتغيير المحتوى. يمكن إرجاع حالة الانتظار في المعالجة بقيمة `BOXRIG_UI_BUSY`. داخل دالة الاستدعاء، لا يتم الانتظار في الإدخال/الإخراج، ولا إعادة الدخول إلى حلقة الأحداث، ولا تحديث واجهة برمجة تطبيقات المستند، ولا إتلاف العرض.
عندما يشير حذف على مستوى الحرف إلى جزء من حرف مركب، فإن boxrig يُعدّله ليصبح استبدالًا للوحدة الكتابية بأكملها بما في ذلك الحروف المتبقية، ثم يمرره.

عند تغيير النص على جانب التطبيق، قم بتقديم revision وإعادة النشر. إذا تغير المؤشر فقط، فإن القيم التي تُحدّث هي cursor وanchor فقط. يبقى revision النص كما هو. توليد المدخلات الذي يديره boxrig منفصل عن revision النص، ويعطّل طلبات IME قبل تبديل المستند أو تغيير المؤشر. لإلغاء المدخلات صراحةً، استخدم `boxrig_ui_editable_document_invalidate_input()`.
عملية إزالة الوثيقة هي `clear()`. قبل تحرير حالة المالك، قم بإلغاء التسجيل باستخدام `set_apply_handler(document, NULL, NULL)`. تحقق من قيمة الإرجاع لكل عملية، وقم أيضًا بتنفيذ محاولات إعادة التنفيذ المعلقة أثناء الانتظار في المعالجة من خلال الـ frame/dispatch العادي.

### الفرق بين توفير السياق والتحرير

يتيح استدعاء `publish_context()` وحده توفير السياق. عند تسجيل مالك يدعم التحرير المتزامن، يمكن أيضًا تلقي طلبات التحرير من GTK وWayland وإصدارات XIM المتوافقة. ويُسمح بالمستند الفارغ والتحديد الفارغ. استخدم `capabilities()` لفحص إتاحة السياق والتحرير المتزامن وإعادة تحويل تحديد غير فارغ، كلًّا على حدة. تعبّر النتيجة عن إمكانات المستند ولا تضمن دعم أسلوب الإدخال (IME) المتصل. إذا رفض مستند يوفّر السياق فقط طلب حذف، فلن تمرّر GTK وWayland وXIM المحارف المؤكدة اللاحقة إلى PTY.

يوفر Win32 سياقًا باستخدام `IMR_DOCUMENTFEED`، ويتعامل مع إعادة تحويل الاختيار المحدد ضمن طلبات غير متزامنة قائمة. يتم استخراج الطلب باستخدام `take_replacement()`، ويتم إرجاع نتيجة تطبيقه على النص مرة واحدة عبر `complete_replacement()`. مجرد تسجيل مالك متزامن لا يؤدي إلى التبديل إلى إدخال المستند في تأكيد IME العادي لـ Win32. تُرسل أحرف التأكيد العادية إلى PTY كما كان الحال سابقًا.

الحد الافتراضي للسياق هو 64 KiB، وللتحديد والاستبدال 4 KiB. عند تجاوز الحد، تفشل إتاحة المستند الجديد ويُحتفظ بالمستند السابق. الحد الأقصى للجزء المرسل إلى Wayland وXIM هو 4000 بايت، ولا تُدعم العملية إذا تعذّر تضمين المؤشر ونقطة الارتكاز معًا في هذا الجزء. لا ترسل GTK وWayland سياقًا يحتوي على NUL. ويُرجع XIM نتيجة تفيد بعدم الدعم إذا احتوى النطاق المطلوب على NUL أو محارف لا يمكن تمثيلها بترميز الإعدادات المحلية. راجع [جدول الدعم](../compatibility.md#سلسلة-النصوص-المحيطة-بـ-ime-والتحرير-المتزامن) لمعرفة إصدارات IME المختبَرة والقيود على موضع التحديد وسلوك النظام عند عدم توفر الدعم.

## تحسينات إضافية

وبذلك، أصبحت الطرفية البسيطة باستخدام مكتبة boxrig UI جاهزة. تُترك مسائل الأحرف والزخارف وإدخال المفاتيح وتحكم الماوس وما إلى ذلك للمكونات، بينما تربط التطبيق النافذة الأصلية وحلقة الأحداث والاتصالات وتغيير الحجم.

في حال إضافة ميزات إضافية، فإن ما يلي يُعد خيارات

| بند التحسين | اتجاه التنفيذ |
| :--- | :--- |
| شريط التمرير | يعيد إعدادات المكوّن إلى `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD` الافتراضي. يتم أيضًا إضافة منطقة شريط التمرير إلى العرض الأولي |
| عنوان النافذة أو الحافظة | يُستخدم `boxrig_x11_host_adapter` في معالجة عنصر المضيف. يتم تحديد مالك النافذة الأصل وبيانات التحديد، وضبط العمليات المسموح بها |
| تغيير الخط | يتم استخدام `boxrig_x11_terminal_component_set_font_specification()`. إذا كان يُسمح أيضًا بتغيير حجم العنصر الأصلي، فيتم إكمال `CONTENT_SIZE` حتى الحجز الفعلي |
| معالجة العملية الفرعية عند الإنهاء | يتم إضافة سياسة لتنفيذ طلب الإنهاء واسترجاع الموارد تدريجيًا بدلًا من الإنهاء القسري |
| أنظمة نوافذ أخرى | يتم استخدام واجهة boxrig UI لـ Win32 وGTK وWayland. اتصال نموذج الواجهة بالطرفية مشترك، بينما تختلف طريقة نقل الأحداث وطريقة التخطيط |

لمزيد من التفاصيل حول واجهة برمجة التطبيقات العامة، يُرجى الرجوع إلى [الرأس المشترك لـ boxrig UI](../../../include/boxrig/ui/view.h) و[رأس مكون X11](../../../include/boxrig/x11/component.h). أما التنفيذ الذي يربط مزيدًا من الوظائف فهو موجود في [مثال تطبيق الطرفية](../../../examples/boxrig_term/).

---

## الملحق — طرفية بسيطة مكتملة

النسخة الكاملة من هذا الدليل هي [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c) المشتركة مع النسخة اليابانية. الحجم الأولي هو 80 خانة × 25 سطرًا، وعند عدم تحديد معامل، يتم تشغيل `/bin/sh -i`. في النسخة الكاملة، ولتسهيل اختبار العمل، أصبح من الممكن أيضًا تحديد أمر آخر عبر معامل.

يمكنك البناء وتشغيله من جذر المستودع باستخدام ما يلي

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

إذا كنت تريد تجربة أمر آخر، فقم بتشغيله على سبيل المثال كما يلي

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

ملف [Makefile](../../ja/step-by-step/Makefile) الموجود في نفس مجلد المصدر يقوم بالبناء لكل من النسخة النهائية `simple_core_term` المخصصة لـ core، والنسخة النهائية `simple_ui_term` المخصصة لـ boxrig UI.

---

## الملحق — دعم المنصات الأخرى

### Wayland

في Wayland الأصلي، تدير التطبيقات `wl_display` للاتصال، وطابور الأحداث المخصص، والسطح الأب. عندما يصبح السياق المخصص لإدارة الاتصال الذي يُنشأ بواسطة `boxrig_wayland_context_create()` في حالة READY، فإنه يتم إنشاء سطح فرعي تحت السطح الأب باستخدام `boxrig_wayland_terminal_component_create()`.

بعد إرسال الطابور المخصص، يتم استدعاء `boxrig_wayland_context_dispatch()`، ويتم مزامنة النموذج وتقديم `frame()` للمكوّن. تُمرَّر الأبعاد إلى `allocate()` باستخدام الإحداثيات المنطقية للسطح، ويقوم المكوّن بتجهيز هدف التصيير المقابل لمعامل التكبير. تُستقبل تغييرات الترتيب التي تتطلب commit والدي باستخدام `take_host_action()`، وبعد commit الوالد يتم إبلاغ الإتمام عبر `complete_parent_commit()`. أثناء تحرير هدف التصيير أو انتظار انعكاس frame، يعود النظام إلى حالة انتظار الأحداث.

عند الإنهاء، يتم إيقاف التسجيل في حالة الانتظار والدالة المرتدة، ثم تدمير المكونات والـ context بالترتيب، وبعد ذلك يتم تحرير surface الأصلي والطابور والعرض. معالجة الطرفية والنموذج مشتركة مع النص الرئيسي. للاطلاع على مثال توليد واتصال الانتظار، راجع [native Wayland](../platforms/wayland.md).

### OpenGL

عند استبدال دالة التوليد الخاصة بـ X11 بـ `boxrig_x11_opengl_terminal_component_create_child()`، يمكنك إنشاء نافذة فرعية تُعرض باستخدام OpenGL. النافذة الأصلية، و`allocate()`، ونقل الأحداث، ومزامنة النموذج، و`frame()` مشتركة مع مثال X11. تدير المكون سياق التصيير وموارد العرض، وطالما كان هناك حاجة إلى الانتظار حتى اكتمال التصيير، فإنه يعود إلى الانتظار للأحداث. عند الإنهاء، يتم تدمير المكون قبل النافذة الأصلية والـ display.

في Wayland توجد `boxrig_wayland_opengl_terminal_component_create()`، وفي Win32 توجد `boxrig_win32_opengl_terminal_component_create_child()`. يتم استخدام الوالد والترتيب ومعالجة الأحداث وترتيب التدمير الخاص بكل بيئة. أما الاستخدامات المتعلقة بالرسم على مخزن الإطارات (FBO) أو النسيج (texture) الذي تمتلكه التطبيقات، فيُرجى الرجوع إلى شرح مُجسِّد العرض المنفرد أدناه وإلى [طريقة التصيير](../renderers.md#إعداد-هدف-التصيير-لـ-opengl).

### التحقق من اتصال OpenGL لـ GTK 3/4

يمكن بناء أدنى محرك لعرض الطرفية في GtkGLArea لكل إصدار من GTK. يعرض المحرك الحالي محتوى طرفية ثابتًا، ثم يتحقق من البكسلات والتشخيص وينتهي.

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

يتم اختيار المعامل الأول من بين `cairo` و`prefer` و`require`. ويتوافق كل منها مع Cairo ثابت، وOpenGL مفضل، وOpenGL إلزامي. قيمة `none` للمعامل الثاني تمثل السلوك العادي. يقوم `context` بإدخال فشل إنشاء السياق، بينما يقوم `capability` بإدخال نقص الدوال GL اللازمة. يتحقق `prefer` من عرض الشاشة باستخدام Cairo، ويتحقق `require` من إرجاع تشخيص دون إكمال التصيير.
هذه هي معاملات برنامج التشغيل المستخدم للتحقق.

في الويدجتات العامة لـ GTK 3/4، يتم تعيين `render_policy` قبل الإنشاء. القيمة الافتراضية هي Cairo الثابت. المثال التالي يعطي الأولوية لـ GL، وإذا لم يكن متاحًا فيعود إلى Cairo.

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

نظرًا لأن إعداد GL يتقدم أثناء realize الخاص بـ GTK وأثناء التصيير، فإن `active_backend` فور التوليد يكون `NONE`. يُرجى استدعاء `frame()` كما في السابق وإعادة التحكم إلى حلقة أحداث GTK. يمكن الحصول على مسار ما بعد العرض وسبب الفشل باستخدام `boxrig_gtk3_terminal_widget_get_render_state()`. إذا لم يكن من الممكن استخدام GL وفقًا للسياسة الإلزامية، ولم يكن هناك مسار تصيير سابق يمكن الاستمرار عبره، فإن `frame()` سيفشل.
حتى في حال العودة إلى Cairo وفقًا لسياسة الأولوية، ستظل أداة تشخيص GL قائمة. في GTK 4، يُرجى استبدال `gtk3` بـ `gtk4` و`Gtk3` بـ `Gtk4` في نفس المثال.

في أمثلة كلا الإصدارين، يمكنك الاختيار عند بدء التشغيل على النحو التالي

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` يعطي الأولوية لـ OpenGL، و`opengl` يتطلب OpenGL. يتم تسجيل مسار العرض الفعلي والتشخيص في المخرجات القياسية. عند تشغيل النموذج مع `BOXRIG_RENDERER_DEMO=1`، يمكن التبديل أثناء التنفيذ أيضًا. `Ctrl+Shift+F6` يثبت Cairo، و`Ctrl+Shift+F7` يعطي الأولوية لـ OpenGL، و`Ctrl+Shift+F8` يتطلب OpenGL.
أثناء التبديل، يُخرج `render-pending=1`، وبعد الانتهاء يُخرج `render-pending=0`، مع الحفاظ على جلسة الطرفية.

أثناء التنفيذ، يتم التبديل باستخدام `set_render_policy()`. يُرجى استدعاؤه من خيط مملوك لـ GTK، وخارج `frame()` أو عملية التصيير الخاصة بـ GTK.

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

عند استقبال الطلب، تصبح `pending` بقيمة true، وعند اكتمال التصيير الكامل للهدف المحول تصبح بقيمة false. حتى أثناء الانتظار، واصل استدعاء `frame()` ومعالجة أحداث GTK. يتم تحديث `active_backend` بعد نجاح التصيير للهدف المحول. في حال فشل الاستعداد، احتفظ بالمسار السابق الذي يمكنك المتابعة عبره، وسجّل الفشل في `status` و`reason`. ينطبق نفس المعاملة عند التحويل من GL إلى Cairo.
عند إعادة اختيار سياسة GL التي فشلت، سيتم محاولة التهيئة. لن يتم إعادة المحاولة تلقائيًا أثناء معالجة الإطار العادية. عند تغيير طريقة التصيير فقط، سيتم الحفاظ على نموذج الطرفية، والعرض، وموضع سجل التمرير، والتحديد، وتركيب IME، وأبعاد الخلية الفعالة.

يتطلب التصيير بـ GL OpenGL ES 3.0 أو أعلى، أو OpenGL لسطح المكتب 3.3 core أو أعلى. في GTK 3، يتم إعطاء الأولوية لـ ES وطلبه، وإذا لم يكن متاحًا، يتم تجربة GL لسطح المكتب. كما يعتمد API الفعلي أيضًا على [سياق مشترك في GDK](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c). يمكن استخدام هدف التصيير بـ RGBA بـ 8 بت لكل منها، أو sRGB8 alpha8، أو RGB8 غير شفاف، ولا يمكن استخدام المسح المتعدد. مسار GTK 3 غير الشفاف هو RGB8 بدون alpha. يتطلب العرض الشفاف هدف تصيير يحتوي على alpha.
يتم التمييز بين سياسة المتطلبات ومسار التنفيذ الفعلي عبر [إعدادات التصيير المشتركة في GTK](../../../include/boxrig/gtk/rendering.h). في GTK 4، [يُسمح بكلا واجهتي البرمجة عبر GtkGLArea](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html)، وتختار GTK واجهة البرمجة وفقًا لبيئة التشغيل. يمكن تحديد واجهة برمجة سياق GL التي تم التحقق منها أخيرًا باستخدام `is_gles` الخاص بحالة التصيير، ويعرض `graphics-api` في العينة `OpenGL` أو `OpenGL ES`. تدير GTK سياق GL والتركيب النهائي، بينما تقوم boxrig برسم الطرفية على هدف التصيير المستعار.
يجب على المستخدم التحكم في الودجات في خيط مملوك لـ GTK، والحفاظ على نموذج الطرفية قيد التشغيل حتى التخلص من الودجات. تُحرَّر موارد GL الخاصة بالودجات عبر التبديل أو unrealize، وعند إعادة العرض تُعاد بناؤها من محتوى الطرفية. لا يلزم المستخدم بالتخلص من سياق GL أو هدف التصيير الخاص بـ GTK، ولا بتبديل البافر بشكل مستقل. `GSK_RENDERER` في GTK 4 هو إعداد طريقة التركيب الخاصة بـ GTK نفسها. تُختار طريقة التصيير الخاصة بـ boxrig عبر `render_policy`.
حتى لو تم استبدال النسيج على جانب GTK، فإن الأجزاء غير المعدلة من الطرفية ستُنقل من مخزن بافر الاحتفاظ الخاص بـ boxrig.

إدراج OpenGL في مكتبة GTK هو الافتراضي مع `GTK_OPENGL=1`. يمكن إنشاء المخرجات المخصصة لـ Cairo باستخدام `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...`. حتى في هذا الإعداد، يمكن استخدام واجهات برمجة التطبيقات الخاصة بسياسة التصيير، وفي حالة أولوية GL يتم العودة إلى Cairo، أما التوليد مع إلزامية GL فيكون `UNAVAILABLE`. سبب التشخيص هو `NOT_BUILT`. بصرف النظر عن اعتمادات GTK نفسها، لا يتطلب رؤوس boxrig الخاصة بـ GL ولا libepoxy.
في التكوينات المتوافقة مع OpenGL، يلزم وجود libepoxy أثناء الربط الثابت. إعادة تحميل Cairo أثناء التنفيذ لا تضمن بدء التشغيل في حال عدم وجود مكتبة الربط.

### Win32 (GDI)

تقوم دالة `boxrig_win32_terminal_component_create_child()` بإنشاء نافذة فرعية تحت `HWND` الخاص بنافذة الوالد الموجودة. على التطبيق أن يُعدّ الوالد وحلقة الرسائل، ثم ينفّذ `pretranslate_message()` ومزامنة النموذج و`frame()`. يتم تمرير منطقة العميل إلى `allocate()`، ويتم عكس الشبكة المحددة إلى الطرفية وPTY.

إذا لم تكن هناك معالجة إضافية، فسينتظر إشعارات الرسائل والاتصالات. بعد إيقاف التسجيل في حالة الانتظار والإدخال، يتم التخلص من المكونات في خيط واجهة المستخدم الذي تم إنشاؤه، ويتم تحرير موارد النموذج والطرفية والعنصر الأب. للاطلاع على مثال توليدي وكيفية التعامل مع اكتمال التصيير، راجع [Win32](../platforms/win32.md).

### Direct3D 11

تُرجع دالة `boxrig_win32_d3d11_terminal_component_create_child()` مكوّنًا مشتركًا مع Win32 القياسي، وتدير عرض نافذة الطفل على وحدة معالجة الرسومات. إدخالات `allocate()` ومزامنة النموذج و`frame()` هي نفسها في Win32 القياسي. تنتظر `activity_handle()` مع الرسائل، وبعد الإشعار تتعامل مع اكتمال التصيير عبر `dispatch_activity()`. يتم إنشاء العناصر وتصييرها وتدميرها في خيط واجهة المستخدم الذي تم إنشاؤه، بينما يُحافظ على الوالد والنموذج حتى تدمير المكوّن.

عند دمج البيانات في texture تملكها التطبيق، يتم استخدام مُجسِّد Direct3D 11، مع إدارة الجهاز وهدف التصيير واستلام نتيجة التصيير أو إلغائها. للاطلاع على الاتصالات الخاصة بكل استخدام، راجع [مكوّن Direct3D 11](../d3d11-component.md) و[مُجسِّد Direct3D 11](../d3d11-renderer.md).

---

## الملحق — استخدام محرّك الرسم

يتعامل المكوّن بشكل موحّد مع ترتيب الطرفية داخل النافذة، والإدخال، والخطوط، وهدف التصيير، واكتمال العرض. وعند دمج الطرفية في FBO أو texture تملكها التطبيقات، يُستخدم مُجرّد مُجسّد الرسومات.

بالنسبة للمُرنّد وحده، تقوم التطبيقات بإدارة إنشاء واجهة العرض، ومزامنة ترتيب واجهة المستخدم مع واجهة العرض، وإعداد الإطارات، واستلام نتائج التصيير أو إلغائها، وعمر الموارد. لا يقوم المُرنّد بالعرض على النافذة، ولا بالتبديل، ولا باسترجاع البكسلات، ولا بالانتظار حتى الانتهاء.

مثال على التصيير إلى FBO في OpenGL، ومثال على التصيير إلى texture في Direct3D 11. بالنسبة لمعالجة الإطارات المشتركة، يُرجى الرجوع إلى [طريقة التصيير](../renderers.md).
