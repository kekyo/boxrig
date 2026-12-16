# boxrig UI से एक सरल टर्मिनल ऐप्लिकेशन बनाना

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · [Español](../../es/step-by-step/step-by-step-ui.md) · [Français](../../fr/step-by-step/step-by-step-ui.md) · हिन्दी · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · [Português](../../pt/step-by-step/step-by-step-ui.md) · [Русский](../../ru/step-by-step/step-by-step-ui.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

boxrig UI की मदद से आप थोड़ा सा कोड जोड़कर टर्मिनल ऐप्लिकेशन बना सकते हैं। boxrig में निचले स्तर पर डेटा प्रोसेस करने वाली लाइब्रेरी boxrig core भी है। आइए देखें कि दोनों की भूमिकाएँ कैसे अलग हैं।

- boxrig core बाइट्स के क्रम को पार्स करती है और उनका अर्थ समझती है। यह किसी खास परिवेश या बाहरी लाइब्रेरी पर निर्भर नहीं है। इसलिए आप इसे ऐसे डिवाइस या परिवेश में भी इस्तेमाल कर सकते हैं जिनके लिए boxrig में पहले से समर्थन नहीं है। डिस्प्ले को नियंत्रित करना, डिवाइस से इनपुट लेना और उनके बीच से गुज़रने वाले टेक्स्ट को संसाधित करना आपके ऐप्लिकेशन की ज़िम्मेदारी है।
- boxrig UI, boxrig core का इस्तेमाल करके अलग-अलग डिवाइस पर सामग्री दिखाती है और इनपुट लेती है। इसका API आपको थोड़े से कोड के साथ अपने ऐप्लिकेशन में X11 विजेट या Win32 कंट्रोल जोड़ने और उन्हें चलाने की सुविधा देता है।

इस गाइड में आप boxrig UI के सार्वजनिक API से X11 में चलने वाला टर्मिनल ऐप्लिकेशन चरण-दर-चरण बनाएँगे। इसमें Wayland, OpenGL, Win32 (GDI) और Direct2D/Direct3D के साथ इस्तेमाल की संक्षिप्त जानकारी भी है।

boxrig UI को आम ऐप्लिकेशन विकास के लिए बनाया गया है। अगर आपको हर छोटी चीज़ पर पूरा नियंत्रण चाहिए या आप किसी ऐसे परिवेश में टर्मिनल बनाना चाहते हैं जिसे boxrig UI सपोर्ट नहीं करती, तो पहले [boxrig core की गाइड](./step-by-step-core.md) देखें।

लक्षित व्यक्ति वे डेवलपर हैं जो C भाषा (C99) को समझते हैं।

---

## boxrig UI की बुनियादें और समग्र डेटा फ़्लो

boxrig UI, boxrig core के साथ मिलकर, boxrig core द्वारा व्याख्यायित अक्षरों और उनकी सजावट की रेंडरिंग करता है, तथा विंडो सिस्टम से प्राप्त कुंजी इनपुट आदि को boxrig core में प्रवेशित करने के लिए एक अमूर्त मॉडल और घटक प्रदान करता है।

boxrig core के लिए गाइड में, अक्षरों के प्रदर्शन इकाई अर्थात् सेल को एक-एक करके प्राप्त करके रेंडरिंग करने की प्रक्रिया दिखाई गई थी, लेकिन boxrig UI में उस प्रसंस्करण को स्वयं लागू करने की आवश्यकता नहीं है।

सबसे पहले, निम्नलिखित तीन संरचनाओं की भूमिकाओं को समझ लें

| संरचना | भूमिका |
| :--- | :--- |
| `boxrig_terminal` | यह स्वयं boxrig core है, जो टर्मिनल की तार्किक स्थिति का प्रबंधन करता है। यह प्राप्त डेटा की व्याख्या करता है और अक्षर, सजावट, कर्सर आदि को बनाए रखता है |
| `boxrig_ui_model` | यह boxrig उपयोगकर्ता इंटरफ़ेस की तार्किक स्थिति का प्रबंधन करता है। यह टर्मिनल और boxrig UI को जोड़ता है, तथा टर्मिनल में हुए परिवर्तनों को जुड़े हुए व्यू तक पहुँचाता है |
| `boxrig_x11_terminal_component` | X11 के लिए boxrig UI घटक है। इसमें एक सब-विंडो होती है, और यह अक्षरों की रेंडरिंग, कुंजी इनपुट, माउस संचालन, IME आदि को संभालता है। इसके अलावा, Wayland/OpenGL/Win32 आदि के लिए प्लेटफ़ॉर्म-विशिष्ट विशेषीकृत घटक भी कई उपलब्ध हैं |

ये अपारदर्शी संरचनाएँ हैं, जिन्हें जनरेशन फ़ंक्शन और ऑपरेशन फ़ंक्शन का उपयोग करके प्रबंधित किया जाता है। इस गाइड में, टर्मिनल, UI मॉडल और कंपोनेंट में से प्रत्येक केवल एक ही बनाया जाता है।

boxrig UI घटक को आपके द्वारा बनाए गए पेरेंट विंडो के भीतर रखें। पेरेंट विंडो का निर्माण, इवेंट लूप, चाइल्ड प्रोसेस को शुरू करना और उसके साथ संचार, एप्लिकेशन पक्ष पर लागू करना आवश्यक है। नीचे एक सरल आरेख दिया गया है

```mermaid
flowchart LR
    child["चाइल्ड प्रोसेस"] -->|"प्राप्त डेटा"| session["संचार<br/>आप जोड़ते हैं"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"टेक्स्ट और शैली में बदलाव"| model["boxrig UI मॉडल"]
    model -->|"बदलाव सिंक करना"| component["boxrig UI कंपोनेंट"]
    component -->|"रेंडरिंग"| window["X11 चाइल्ड विंडो"]
    events["X11 इवेंट लूप<br/>आप लागू करते हैं"] -->|"इवेंट भेजना"| component
    component -->|"कुंजी इनपुट आदि"| terminal
    terminal -->|"आउटपुट डेटा"| session
    session -->|"भेजा गया डेटा"| child
    terminal -->|"होस्ट के इवेंट और अनुरोध"| host["टर्मिनल नियंत्रण<br/>आप लागू करते हैं"]
```

### टर्मिनल और boxrig UI को जोड़ना

टर्मिनल को boxrig core के `boxrig_terminal_create()` द्वारा बनाया जाता है। इसके बाद, टर्मिनल के अनुरूप UI मॉडल बनाया जाता है

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

UI मॉडल टर्मिनल का संदर्भ लेता है, लेकिन टर्मिनल को नष्ट नहीं करता। UI मॉडल का उपयोग समाप्त होने तक टर्मिनल को बनाए रखना आवश्यक है।

अगले, X11 के लिए boxrig UI घटक बनाया जाता है

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

यह फ़ंक्शन निर्दिष्ट पैरेंट विंडो के भीतर कंपोनेंट के लिए विशेष सब-विंडो बनाता है। रेंडरर, फ़ॉन्ट और इनपुट प्रसंस्करण भी साथ ही तैयार किए जाते हैं। चूँकि पैरेंट विंडो और UI मॉडल केवल संदर्भ के लिए होते हैं, इसलिए कंपोनेंट को नष्ट करने तक उन्हें बनाए रखें।

### प्राप्त डेटा को प्रदर्शित करें

प्राप्त डेटा को boxrig core के `boxrig_terminal_feed()` में डालें। जब टर्मिनल की सामग्री बदल जाए, तो निम्नलिखित क्रम में boxrig UI पर प्रदर्शन को अपडेट करें

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

`boxrig_ui_model_synchronize()` टर्मिनल में हुए परिवर्तनों को UI मॉडल से जुड़े व्यू में वितरित करता है। `boxrig_x11_terminal_component_frame()` उन परिवर्तनों के आधार पर रेंडरिंग करता है। दोनों ही ऐप्लिकेशन पक्ष से कॉल किए जाने वाले फ़ंक्शन हैं, और केवल डेटा देने से ही स्वचालित रूप से रेंडरिंग नहीं हो जाती।

> विजेट और कंट्रोल की तरह, केवल रखने पर ही काम करने वाले कंपोनेंट न होने का कारण यह है कि होस्ट करने वाले एप्लिकेशन की ओर से रेंडरिंग की आवश्यकताओं के अनुसार अनुकूलित करने की गुंजाइश बनी रहे। हालाँकि, यह प्रयास न्यूनतम हो, इस प्रकार इसे डिज़ाइन किया गया है।

आगे, इस कॉल को केंद्र में रखते हुए, आवश्यक प्रक्रियाओं को क्रमशः जोड़ते जाएँगे।

## पहले संस्करण का कार्यान्वयन

सबसे पहले, 80 अंक x 25 पंक्तियों वाली विंडो में, स्थिर स्ट्रिंग `"Hello boxrig UI!"` को प्रदर्शित किया जाता है।

इस उदाहरण में, टर्मिनल के सेल आयामों से पैरेंट विंडो का प्रारंभिक आकार निर्धारित किया जाता है, पैरेंट का आवंटन कंपोनेंट को पास किया जाता है, और परिणामस्वरूप प्राप्त पंक्तियों तथा अंकों की संख्या को टर्मिनल में प्रतिबिंबित किया जाता है। इस क्रम के कारण, पैरेंट विंडो, कंपोनेंट और टर्मिनल एक ही ग्रिड का उपयोग करते हैं।

चूँकि फ़ॉन्ट boxrig UI द्वारा तैयार किया जाता है, इसलिए आपको X11 के फ़ॉन्ट को स्वयं लोड करने की आवश्यकता नहीं है। `boxrig_x11_terminal_component_get_effective_metrics()` वास्तव में उपयोग की जाने वाली एक सेल की चौड़ाई और ऊँचाई लौटाता है, और इस उदाहरण में यह पैरेंट विंडो का आकार निर्धारित करता है जो 80 कैरेक्टर और 25 पंक्तियों के अनुरूप है।

`boxrig_x11_terminal_component_allocate()` मातृ विंडो के भीतर कंपोनेंट की स्थिति और आकार निर्दिष्ट करता है। यहाँ कंपोनेंट को मातृ विंडो के पूरे क्षेत्र में रखा जाता है, इसलिए मूल बिंदु `0, 0` है। `BOXRIG_UI_WINDOW_EMBEDDED` यह दर्शाता है कि कंपोनेंट का आकार मातृ विंडो के आवंटन के अनुसार होगा।

इस उदाहरण में, प्रारंभिक आकार की गणना को सरल बनाने के लिए, स्क्रॉल बार नहीं दिखाया जाता है। यदि `scrollbar_presentation` का निर्देश छोड़ दिया जाता है, तो डिफ़ॉल्ट रूप से कंपोनेंट के लिए विशेष स्क्रॉल बार जोड़ा जाता है।

`apply_grid_resize()` वह प्रक्रिया है जो कंपोनेंट द्वारा निर्धारित पंक्तियों और कॉलमों की संख्या को टर्मिनल में लागू करती है। रेंडरिंग शुरू करने से पहले, इस प्रक्रिया को पूरा करना आवश्यक है। आकार परिवर्तन अध्याय में इसकी विस्तार से व्याख्या की जाएगी।

कृपया नीचे दिए गए कोड को `hello_ui_term.c` के रूप में सहेजें।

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

### बिल्ड करके चलाएँ

यह उदाहरण boxrig UI के X11 के लिए लाइब्रेरी, प्लेटफ़ॉर्म-साझा boxrig UI लाइब्रेरी, और boxrig core लाइब्रेरी का उपयोग करता है। X11 के लिए डेवलपमेंट पैकेज तथा Pango, Cairo, Fontconfig, D-Bus, `pkg-config` आवश्यक हैं। पूरे रिपॉज़िटरी के बिल्ड वातावरण के बारे में, कृपया [README](../../../README_hi.md) देखें।

निम्नलिखित `Makefile` को कोड के समान डायरेक्टरी में सहेजें। यदि आप पहले से मौजूद फाइनल संस्करण के लिए Makefile को बनाए रखना चाहते हैं, तो दोनों फ़ाइलों को किसी अलग डायरेक्टरी में सहेजें, और `BOXRIG_ROOT` में boxrig रिपॉज़िटरी का एब्सोल्यूट पाथ निर्दिष्ट करें।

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

नीचे बिल्ड और शुरूआत की जाएगी

```sh
make
./hello_ui_term
```

यदि इसे किसी अन्य डायरेक्टरी में सहेजा गया है, तो उदाहरण के लिए निम्नलिखित प्रकार से बिल्ड करें

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

विंडो में `Hello boxrig UI!` प्रदर्शित हो, और बंद करने की क्रिया से समाप्त हो जाए तो यह सफल है। मूल विंडो को बंद करने की क्रिया को एप्लिकेशन संसाधित करता है, और अक्षरों की रेंडरिंग के लिए आवश्यक एक्सपोज़ इवेंट को boxrig UI संसाधित करता है।

### संसाधनों को नष्ट करने का क्रम

पहले कोड में, कंपोनेंट, UI मॉडल, टर्मिनल, पैरेंट विंडो और X11 कनेक्शन के क्रम में उन्हें नष्ट किया जा रहा है। ऐसा इसलिए है क्योंकि कंपोनेंट, UI मॉडल और पैरेंट विंडो, X11 कनेक्शन का संदर्भ लेता है, और UI मॉडल टर्मिनल का संदर्भ लेता है।

कंपोनेंट को नष्ट करने पर, उसकी सब-विंडो और रेंडरर भी नष्ट हो जाते हैं। सब-विंडो को एप्लिकेशन की ओर से अतिरिक्त रूप से नष्ट करने की आवश्यकता नहीं है। चूँकि पैरेंट विंडो और X11 कनेक्शन एप्लिकेशन के स्वामित्व में होते हैं, इसलिए अंत में आप स्वयं उन्हें नष्ट करते हैं।

## कुशलतापूर्वक सेल की रेंडरिंग करना

पहला कोड, रेंडरिंग करते समय `boxrig_ui_model_synchronize()` और `boxrig_x11_terminal_component_frame()` को कॉल करता है। इतना ही करने से, boxrig UI परिवर्तित हुए सेल को केंद्र में रखकर प्रदर्शन को अपडेट कर देता है। core के लिए गाइड में लागू की गई, डर्टी क्षेत्र प्राप्त करने या प्रत्येक सेल के लिए रेंडरिंग करने की आवश्यकता नहीं है।

इसके अलावा, अक्षरों का रंग, पृष्ठभूमि रंग, कर्सर, बहु-बाइट अक्षर आदि की रेंडरिंग भी boxrig UI करता है। पहले कोड का `message` उदाहरण के लिए नीचे दिए गए अनुसार बदलकर देखें

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

बिल्ड करके चलाने पर, पंक्तियों को अलग करके लाल अक्षर और बोल्ड फॉन्ट में प्रदर्शित किया जाता है। `\033` ESC को दर्शाता है, और boxrig core बाद वाले एस्केप सीक्वेंस की व्याख्या करता है। चूँकि boxrig UI व्याख्या परिणाम की रेंडरिंग करता है, इसलिए एप्लिकेशन पक्ष पर सजावट के लिए कोड जोड़ने की आवश्यकता नहीं है।

> boxrig UI का उपयोग करते समय, कृपया एप्लिकेशन पक्ष पर boxrig core के dirty क्षेत्र का उपयोग न करें। `boxrig_ui_model_synchronize()` dirty क्षेत्र प्राप्त करता है और उसे कंपोनेंट को प्रेषित करता है।

`boxrig_x11_terminal_component_frame()` कोई प्रतीक्षा नहीं करता और एक बार की रेंडरिंग प्रक्रिया आगे बढ़ाता है। यदि वापस किया गया `frame.additional_dispatch` सत्य है, तो अगली प्रक्रिया में आगे बढ़ाए जाने वाले कार्य शेष हैं, इसलिए इवेंट की प्रतीक्षा किए बिना फिर से फ्रेम चलाया जाता है।

`frame.frame_pending` भी अपूर्ण कार्यों को दर्शाता है, लेकिन इसमें आकार परिवर्तन के पूरा होने या X11 इवेंट का इंतज़ार करने की स्थितियाँ भी शामिल हैं। केवल इसे देखकर लूप दोहराने पर, जिन स्थितियों में इंतज़ार करना चाहिए, वहाँ भी प्रोसेसिंग चलती रह जाती है। पहले कोड में, `additional_dispatch` का उपयोग करके पुनः निष्पादन का निर्णय लिया जाता है।

## इंटरैक्शन डेटा का इनपुट

core के लिए गाइड में, X11 की इनपुट को boxrig core के की इवेंट में बदला गया था, और `boxrig_terminal_send_key()` आदि के ज़रिए उसे भेजा गया था। boxrig UI में, केवल X11 इवेंट को कंपोनेंट को पास करने से ही वह रूपांतरण हो जाता है।

पहले कोड में पहले से ही निम्नलिखित प्रसंस्करण शामिल है

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

कंपोनेंट कुंजी इनपुट, माउस संचालन, फोकस का स्थानांतरण, IME, चयन और रेंडरिंग से संबंधित इवेंट्स को संभालता है। रिटर्न वैल्यू से यह निर्धारित किया जा सकता है कि कंपोनेंट ने उस इवेंट को संसाधित किया है या नहीं

| रिटर्न मान | अर्थ |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | घटक द्वारा संसाधित किया गया |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | यह मूल विंडो आदि जैसे घटकों के अलावा संबंधित घटनाएँ हैं। इन्हें एप्लिकेशन पक्ष द्वारा संसाधित किया जाता है |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | आउटपुट डेटा को रखने के लिए खाली क्षेत्र पर्याप्त नहीं है। इसी घटना को बचाकर रखें और जब खाली जगह उपलब्ध हो जाए तब पुनः प्रयास करें |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | प्रोसेसिंग विफल रही |

इवेंट्स को, लक्षित विंडो को एप्लिकेशन पक्ष पर सीमित किए बिना, सभी कंपोनेंट्स को पास करें। क्योंकि IME संचार में, इनपुट के लिए उपविंडो को छोड़कर अन्य लक्ष्यों पर लागू होने वाले इवेंट्स भी उपयोग किए जाते हैं। पैरेंट विंडो की समाप्ति क्रिया आदि `UNRELATED` के रूप में लौटाई जाती है, इसलिए उन्हें बाद में संसाधित किया जा सकता है।

पहला कोड, जब फोकस मूल पर स्थानांतरित होता है, तो `boxrig_x11_terminal_component_request_focus()` के माध्यम से कंपोनेंट को फोकस पास करता है। इससे सबविंडो कुंजी इनपुट प्राप्त कर सकती है। कंपोनेंट बनाने से पहले लोकेल की सेटिंग करना भी IME के लिए तैयारी है।

हालाँकि, इस चरण में कोई चाइल्ड प्रोसेस नहीं है। कुंजी इनपुट आउटपुट डेटा बन जाता है, लेकिन चूँकि वह डेटा प्रदर्शन सामग्री के रूप में नहीं डाला गया है, इसलिए अक्षर दर्ज करने पर भी वे विंडो में नहीं दिखाई देंगे। अगले अध्याय में, उत्पन्न आउटपुट डेटा की जाँच की जाएगी।

पहले कोड में `BLOCKED` को भी समाप्त होने की शर्त बनाया गया है। चाइल्ड प्रोसेस से जुड़ने वाले अध्याय में, इसे ऐसे बदला जाएगा कि यह समाप्त हुए बिना उसी इवेंट को दोबारा प्रयास करे।

## आउटपुट डेटा का प्रेषण

boxrig UI कुंजी इनपुट को boxrig core में भेजता है, लेकिन उत्पन्न आउटपुट डेटा का गंतव्य निर्धारित नहीं करता। आउटपुट डेटा को एप्लिकेशन पक्ष द्वारा प्राप्त करके चाइल्ड प्रोसेस आदि को भेजना आवश्यक है। टर्मिनल से आने वाले प्रश्नों के उत्तर भी उसी आउटपुट डेटा में शामिल होते हैं।

चूँकि अभी तक कोई चाइल्ड प्रोसेस नहीं है, इसलिए यहाँ हम इसे एप्लिकेशन के स्टैंडर्ड आउटपुट में लिखकर सत्यापित करेंगे। कृपया निम्नलिखित फ़ंक्शन को `main()` से पहले जोड़ें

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

इवेंट लूप के `boxrig_ui_model_synchronize()` से पहले, निम्नलिखित जोड़ें

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

बिल्ड करके इसे चलाएँ, और boxrig UI की विंडो में अंग्रेज़ी अक्षर तथा अंक दर्ज करें। यदि वे अंग्रेज़ी अक्षर तथा अंक शुरू करने वाले टर्मिनल में आउटपुट हो जाएँ, तो यह सफल हो गया। boxrig UI की विंडो में दर्ज किए गए अक्षरों को प्रदर्शित करने के लिए, चाइल्ड प्रोसेस की ओर से वापस किए गए अक्षरों को रिसीव्ड डेटा के रूप में डालें।

`boxrig_terminal_output_peek()` से प्राप्त बाइट श्रृंखला का प्रबंधन टर्मिनल द्वारा किया जाता है। भेजे जा सके वाले बाइटों की संख्या के बराबर `boxrig_terminal_output_consume()` द्वारा उन्हें उपभोग करें। यह सत्यापन कोड मानक आउटपुट पर लिखने की प्रतीक्षा कर सकता है। बाद के अध्यायों में, इसे प्रतीक्षा न करने वाले Pty संचार से बदल दिया जाएगा।

## होस्ट आइटम का प्रसंस्करण

अक्षरों और कर्सर की रेंडरिंग boxrig UI द्वारा संसाधित की जाती है, लेकिन विंडो शीर्षक बदलना और बेल जैसे होस्ट आइटम एप्लिकेशन पक्ष द्वारा संसाधित करने की आवश्यकता होती है। यहाँ, core के लिए गाइड की तरह ही, केवल बेल को संसाधित किया जाएगा और अन्य होस्ट आइटमों को नज़रअंदाज़ किया जाएगा।

boxrig UI में, UI मॉडल के लिए होस्ट आइटम प्राप्त करने के लिए एक इंटरफ़ेस बनाया जा सकता है। सबसे पहले, `main()` की वेरिएबल घोषणा में निम्नलिखित जोड़ें

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

टर्मिनल और कंपोनेंट के निर्माण में सफलता मिलने के बाद, प्रारंभिक व्यवस्था से पहले, निम्नलिखित को जोड़ें

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

इसके बाद, निम्नलिखित फ़ंक्शन को `main()` से पहले जोड़ें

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

इवेंट लूप के `send_output()` से पहले, निम्नलिखित को जोड़ें

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

समापन प्रक्रिया में भी, UI मॉडल को नष्ट करने से पहले, निम्नलिखित जोड़ें

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

पुष्टि करने के लिए, स्थिर स्ट्रिंग के अंत में `\a` जोड़ें

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

बिल्ड करके चलाने पर, प्रदर्शन के अलावा घंटी की आवश्यकता होती है। घंटी की आवाज़ बजेगी या नहीं, यह X11 वातावरण की सेटिंग पर निर्भर करता है। सेटिंग और कार्यप्रणाली के बारे में, [Xlib की घंटी सुविधा का विवरण](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html) देखें।

गैर-समर्थित होस्ट आइटम भी खपत करता है, और जिन अनुरोधों को प्रतिक्रिया की आवश्यकता होती है, उन्हें "उपलब्ध नहीं" के साथ पूर्ण होने की सूचना देता है। ऐसा इसलिए है क्योंकि यदि संसाधित न किए गए आइटम कतार में छोड़ दिए जाते हैं, तो अंततः प्राप्त डेटा को डालना आगे नहीं बढ़ाया जा सकेगा।

## टर्मिनल आकार और कर्सर का नियंत्रण

टर्मिनल की पंक्तियों और अक्षरों की संख्या को boxrig core बनाए रखता है। कर्सर की स्थिति और आकार की भी boxrig core व्याख्या करता है तथा boxrig UI रेंडरिंग करता है, इसलिए एप्लिकेशन की ओर से कर्सर के निर्देशांक प्राप्त करके उसे रेंडर करने की आवश्यकता नहीं है।

उदाहरण के लिए, यदि आप एक स्थिर स्ट्रिंग को नीचे दिए गए मान में बदलते हैं, तो स्ट्रिंग के अगले स्थान पर कर्सर प्रदर्शित होगा

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

पहले उदाहरण में ब्लिंकिंग को अक्षम किया गया है। यहाँ मानक poll adapter को कनेक्ट किया गया है, और कर्सर की ब्लिंकिंग तथा छवि एनीमेशन को सक्षम किया गया है। साझा runtime घड़ी और समय-सीमा का प्रबंधन करता है, और केवल तब ही फ्रेम माँगता है जब प्रदर्शन बदलने की आवश्यकता हो। एप्लिकेशन पक्ष पर आवश्यक बात सामान्य इवेंट प्रोसेसिंग और फ्रेम प्रोसेसिंग है।

सबसे पहले, फ़ाइल की शुरुआत में, सभी `#include` से पहले निम्नलिखित जोड़ें।

```c
#define _POSIX_C_SOURCE 200809L
```

इसके अलावा, कृपया निम्नलिखित हेडर जोड़ें।

```c
#include <errno.h>
#include <poll.h>
```

सबसे पहले, `main()` की वेरिएबल घोषणा में adapter जोड़ें।

```c
boxrig_ui_animation_poll *animations = NULL;
```

component बनाने से पहले, पहले उदाहरण में ब्लिंकिंग को अक्षम करने वाली दो पंक्तियों को निम्नलिखित प्रसंस्करण से बदल दें।

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

`cleanup` में, component को नष्ट करने के ठीक बाद adapter को मुक्त करें।

```c
boxrig_ui_animation_poll_destroy(animations);
```

पूरे इवेंट लूप को नीचे दिए गए रूप से बदल दिया जाएगा। इसमें पिछले अध्याय में जोड़ी गई होस्ट आइटम और आउटपुट डेटा की प्रोसेसिंग भी शामिल है।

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

`boxrig_ui_animation_poll_dispatch()` की भूमिका, समय-सीमा पूरी हो चुकी प्रदर्शन अद्यतनों और आवश्यक फ़्रेमों का अनुरोध करना है। रेंडरिंग सामान्य `frame()` द्वारा की जाती है। नई प्राप्त छवि एनीमेशन और सिंक्रोनस रेंडरिंग की शुरुआत का समय भी मॉडल सिंक्रोनाइज़ेशन के दौरान रनटाइम द्वारा निर्धारित किया जाता है।

`boxrig_ui_animation_poll_prepare_wait()` सामान्य प्रतीक्षा में रनटाइम की समय-सीमा को शामिल करता है। यदि कोई लक्ष्य न हो, तो यह अनिश्चितकालिक प्रतीक्षा करता है। उपयोगकर्ता को आवर्तकाल या अगले ब्लिंकिंग समय की गणना करने की आवश्यकता नहीं है। चूँकि उसी टर्मिनल की घड़ी को मैन्युअल रूप से अपडेट करने पर यह `BUSY` हो जाता है, इसलिए इस उदाहरण में समय-अपडेट API को नहीं बुलाया जाता है।

जैसा कि [Xlib की इवेंट क्यू की व्याख्या](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management) में बताया गया है, इवेंट Xlib के भीतर भी संग्रहीत रहते हैं। यदि केवल कनेक्शन के फ़ाइल डिस्क्रिप्टर का इंतज़ार किया जाए, तो पहले से प्राप्त इवेंटों को संसाधित नहीं किया जा पाएगा, इसलिए प्रतीक्षा से पहले `XPending()` भी जाँचा जाता है। साथ ही, [poll की व्याख्या](https://man7.org/linux/man-pages/man2/poll.2.html) के अनुसार, टाइमआउट होने पर भी अगले लूप में adapter को dispatch किया जाता है।

बिल्ड करके इसे चलाएँ, और जब विंडो को फोकस दिया जाए, तो बिना कोई अन्य कार्य किए भी कर्सर की ब्लिंकिंग आगे बढ़ती रहेगी।

## विंडो के आकार बदलने के अनुसार अनुकूलित होना

इसके बाद, मूल विंडो के आकार बदलने के अनुसार, कंपोनेंट और टर्मिनल का आकार बदला जाता है।boxrig UI, पिक्सेल संख्या और वास्तविक फ़ॉन्ट से पंक्तियों तथा अंकों की संख्या की गणना करता है।एप्लिकेशन पक्ष पर एक सेल के आकार का उपयोग करके भाग देने की आवश्यकता नहीं है।

आकार परिवर्तन निम्नलिखित क्रम में संसाधित किया जाता है

1. मूल विंडो के `ConfigureNotify` से, वास्तव में आवंटित चौड़ाई और ऊँचाई प्राप्त करें।
2. `boxrig_x11_terminal_component_allocate()` को उसकी चौड़ाई और ऊँचाई पास करें।
3. `boxrig_x11_terminal_component_take_layout_action()` में, पंक्तियों और अंकों की संख्या में परिवर्तन प्राप्त किया जाता है।
4. टर्मिनल की पंक्तियों और अंकों की संख्या बदलें, और इस बात को कंपोनेंट को बताएँ कि उसी रिवीज़न के परिवर्तन पूरे हो चुके हैं।
5. UI मॉडल को सिंक करें, और फ़्रेम चलाएँ।

केवल आवंटन की सूचना से टर्मिनल की पंक्तियों की संख्या और अंकों की संख्या नहीं बदलती। यदि चाइल्ड प्रोसेस से कनेक्शन है, तो संचार गंतव्य का आकार भी साथ ही बदलना आवश्यक होता है, इसलिए परिवर्तन लागू करना एप्लिकेशन पक्ष का काम है।

### कंपोनेंट को पैरेंट का आकार पास करें

पहले कोड में, प्रारंभिक विन्यास `main()` के भीतर निर्दिष्ट किया गया है। चूँकि वही प्रक्रिया आकार परिवर्तन के लिए भी उपयोग की जाएगी, कृपया निम्नलिखित फ़ंक्शन को `main()` से पहले जोड़ें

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

चौड़ाई में कंपोनेंट की स्क्रॉल बार भी शामिल है। स्क्रॉल बार सक्षम करने के मामले में भी, एप्लिकेशन की ओर से उस चौड़ाई को घटाएँ नहीं, बल्कि पैरेंट की चौड़ाई को जैसी है वैसी ही पास करें।

मूल विंडो की घटनाओं को चुनने की प्रक्रिया में, `StructureNotifyMask` जोड़ें

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### पंक्तियों एवं अंकों की संख्या में परिवर्तन लागू करें

पहले कोड के `apply_grid_resize()` को निम्नलिखित `process_layout()` से बदलें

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

`GRID_RESIZE` में नई पंक्तियों/अंकों की संख्या और उस परिवर्तन की पहचान करने वाला रिवीज़न शामिल है। `take_layout_action()` केवल एक बार एक ही परिवर्तन प्राप्त करता है, इसलिए लागू करने का परिणाम प्राप्त किए गए `action.revision` का उपयोग करके पूरा करें।

`CONTENT_SIZE` एक अनुरोध है कि उदाहरण के लिए फ़ॉन्ट बदलते समय पैरेंट का आकार भी बदल दिया जाए। इस सरल एप्लिकेशन में पैरेंट का आवंटन बनाए रखने की नीति अपनाई गई है, और वर्तमान चौड़ाई तथा ऊँचाई के साथ अस्वीकृति पूरी की जाती है। पूर्णता फ़ंक्शन के निर्देशांक 26.6 स्थिर दशमलव हैं, इसलिए पिक्सेल संख्या पर `BOXRIG_UI_FIXED_ONE` गुणा करके पास किया जाता है। इस गाइड में, ऑपरेशन द्वारा फ़ॉन्ट बदलना जोड़ा नहीं जाएगा।

### प्रारंभिक कॉन्फ़िगरेशन और इवेंट लूप को बदलें

`main()` में मौजूद प्रारंभिक विन्यास ब्लॉक को नीचे दिए गए से बदल दिया जाता है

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

इसके बाद, इवेंट लूप के `UNRELATED` को संसाधित करने वाले भाग में, `FocusIn` की शर्त से पहले आकार परिवर्तन जोड़ा जाता है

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

इवेंट को संसाधित करने के बाद, लूप के अंत में निम्नलिखित जोड़ें

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

चूँकि फ़्रेम के निष्पादन से नई आकार-अनुरोध स्थिर हो सकता है, इसलिए `boxrig_x11_terminal_component_frame()` में सफलता मिलने के ठीक बाद भी वही कॉल जोड़ें।

बिल्ड करके इसे चलाएँ, और जब विंडो को बड़ा किया जाता है, तो टर्मिनल का प्रदर्शन क्षेत्र भी बड़ा हो जाता है। अगले अध्याय में, चाइल्ड प्रोसेस को जोड़ा जाएगा, और उसकी पंक्तियों तथा अंकों की संख्या को भी उसी परिवर्तन के अनुसार बदला जाएगा।

## चाइल्ड प्रोसेस से कनेक्ट करें

अब तक का कोड एक स्थिर स्ट्रिंग को इनपुट डेटा के रूप में पास करता है, और की इनपुट से उत्पन्न आउटपुट डेटा को स्टैंडर्ड आउटपुट पर लिखता है। इसे Pty का उपयोग करके चाइल्ड प्रोसेस के साथ संचार से बदल दिया जाता है। Pty वह इनपुट/आउटपुट गंतव्य है जिसे चाइल्ड प्रोसेस से टर्मिनल के रूप में संभाला जा सकता है।

boxrig UI घटक चाइल्ड प्रोसेस या Pty नहीं बनाता है। एप्लिकेशन की ओर से boxrig की POSIX के लिए लाइब्रेरी और सत्र लाइब्रेरी को जोड़ा जाता है। सत्र, प्राप्त डेटा को boxrig core में डालता है और आउटपुट डेटा को Pty पर भेजता है। केवल आंशिक रूप से ही संसाधित किए जा सकने वाले डेटा को रखने का कार्य भी सत्र ही करता है।

### PTY और सत्र बनाना

कृपया निम्नलिखित हेडर जोड़ें

```c
#include "boxrig/posix.h"
#include <signal.h>
```

`main()` की वेरिएबल घोषणा में, निम्नलिखित जोड़ें

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

प्रारंभिक कॉन्फ़िगरेशन से पहले, निम्नलिखित प्रक्रिया को जोड़ा जाता है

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

`boxrig_posix_pty_spawn()` PTY से जुड़े चाइल्ड प्रोसेस को शुरू करता है। दूसरा आर्ग्यूमेंट `"xterm"` वह टर्मिनल प्रकार है जो चाइल्ड प्रोसेस के `TERM` एनवायरनमेंट वेरिएबल में सेट किया जाता है। `TERM` पंक्तियों और अक्षरों की संख्या दर्शाने वाला वेरिएबल नहीं है, बल्कि यह चाइल्ड प्रोसेस द्वारा उपयोग की जाने वाली एस्केप सीक्वेंस आदि जैसी पूर्वधारणाओं को निर्दिष्ट करता है।

यहाँ, स्थिर स्ट्रिंग `message` और `consumed` की वेरिएबल घोषणाएँ, तथा प्रारंभिक कॉन्फ़िगरेशन में मौजूद `boxrig_terminal_feed()` और उपभोग की जाँच को हटा दें। साथ ही, `send_output()` और उसके कॉल को भी हटा दें। चूँकि प्राप्ति और प्रेषण सत्र पर छोड़ दिए गए हैं, इसलिए आपको वही आउटपुट डेटा स्वयं उपभोग नहीं करना चाहिए।

### चाइल्ड प्रोसेस को टर्मिनल आकार सूचित करना

पिछले अध्याय के `process_layout()` में, केवल boxrig core की पंक्तियों की संख्या और अंकों की संख्या को बदला गया है। चाइल्ड प्रोसेस को भी वही आकार बताने के लिए, दूसरे आर्ग्यूमेंट को `boxrig_terminal *terminal` से `boxrig_session *session` में बदलें, और `GRID_RESIZE` के लागू होने को नीचे दिए गए रूप से प्रतिस्थापित करें

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

पूर्णता की सूचना देने वाली प्रक्रिया को जैसी है वैसी ही बनाए रखें। `process_layout()` को कॉल करने वाले सभी स्थानों पर भी, दूसरा आर्ग्यूमेंट `terminal` से `session` में बदल दें।

`boxrig_session_resize()` दोनों, अर्थात् PTY और टर्मिनल, को बदलता है। POSIX के लिए PTY का कार्यान्वयन `TIOCSWINSZ` का उपयोग करता है, और Linux में आकार परिवर्तन को फ़ोरग्राउंड प्रोसेस समूह को `SIGWINCH` के रूप में सूचित किया जाता है। शेल से चलाया गया vim आदि भी इसके द्वारा नया आकार प्राप्त कर सकता है। अधिक जानकारी के लिए [TTY के आकार परिवर्तन का विवरण](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html) देखें।

### संचार और इवेंट प्रोसेसिंग को एक ही लूप में आगे बढ़ाना

इवेंट लूप में, X11 कनेक्शन और Pty दोनों का इंतज़ार करना आवश्यक है। प्रतीक्षा परिणाम को निम्नलिखित मैपिंग के साथ सत्र को पास किया जाता है

| सत्र की रुचि | poll में प्रतीक्षा करने की शर्त | सत्र को पास किया जाने वाला तैयारी स्थिति |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | बनाए रखे गए प्राप्त डेटा को पुनः प्रयास करें | तैयारी अवस्था के बिना भी dispatch करें |

लूप का क्रम भी, नीचे दिए अनुसार बदला जाएगा

1. वर्तमान समय को अद्यतन करें, और `boxrig_session_dispatch()` में प्राप्ति एवं प्रेषण को आगे बढ़ाएँ।
2. होस्ट आइटम को संसाधित करता है।
3. X11 इवेंट्स को कंपोनेंट्स को पास करें, और पैरेंट विंडो के इवेंट्स को भी संसाधित करें।
4. सत्र पर पंक्तियों और अंकों की संख्या में परिवर्तन लागू करें।
5. UI मॉडल को सिंक करें, और फ़्रेम चलाएँ। ठीक उसके तुरंत बाद भी आकार अनुरोध की पुष्टि करें।
6. अगली संचार शर्तों और एनीमेशन की समाप्ति अवधि की जाँच करें, और X11 कनेक्शन तथा PTY का इंतज़ार करें।

जब `boxrig_session_dispatch()` प्राप्त डेटा को डालना आगे नहीं बढ़ा पाता है, तो वह होस्ट आइटम के उपभोग या आउटपुट को भेजकर जगह बनाता है और संग्रहीत डेटा को फिर से प्रयास करता है। केवल `INTEREST_DISPATCH` देखकर प्रतीक्षा समय को 0 कर देने पर, जब तक जगह न बने तब तक भी लूप चलता रह सकता है। तैयार संस्करण में, यह भी जाँचा जाता है कि ठीक पहले का dispatch अटका हुआ है या नहीं, होस्ट आइटम का उपभोग हुआ है या नहीं, और भेजना आगे बढ़ा है या नहीं।

`BLOCKED` हो चुके X11 इवेंट्स को भी निकालकर फेंक नहीं देना चाहिए। फाइनल संस्करण में, उन्हें `blocked_event` में सहेजा जाता है, और नया इवेंट निकालने से पहले उसी इवेंट को दोबारा प्रयास किया जाता है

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

जब संग्रहीत इवेंट जमा हो गए हों, तो Xlib में अगले इवेंट होने पर भी केवल इसी कारण से तुरंत लूप दोहराया नहीं जाता। PTY पर भेजना और फ़्रेम आगे बढ़ाना जारी रखा जाता है, तथा पुनः प्रयास करने की शर्तों का इंतज़ार किया जाता है। इस दौरान X11 कनेक्शन की पढ़ने योग्य होने की सूचना को भी प्रतीक्षा सूची से बाहर रखा जाता है, ताकि अभी निकाले न जा सकने वाले इवेंट के कारण पुनः आरंभ होने से बचा जा सके। चूँकि कंपोनेंट के भीतर भी इनपुट बना रह सकता है, इसलिए जब `frame.input_blocked` true हो और भेजना आगे न बढ़ रहा हो, तब `additional_dispatch` द्वारा तत्काल पुनः निष्पादन को भी रोका जाता है, और PTY लिखने योग्य होने का इंतज़ार किया जाता है।
इसके अलावा, X11 इवेंट्स को एक ही लूप में एक-एक करके संसाधित करके, जब तक इवेंट्स जारी रहते हैं, प्रोसेसिंग को संचार और रेंडरिंग पर वापस लौटाया जाता है।

सबसे पहले, `main()` की वेरिएबल घोषणा में, दोबारा प्रयास किए जाने वाले इवेंट और संचार की तैयारी की स्थिति को रखने वाली वेरिएबल जोड़ें

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

इसके बाद, पूरे इवेंट लूप को नीचे दिए गए कोड से बदल दें। इसमें आकार बदलना, फोकस स्थानांतरित करना, और समाप्ति क्रिया का प्रसंस्करण भी शामिल है।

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

जब PTY के कटने की सूचना मिलती है, तब भी शेष प्राप्त डेटा को पढ़ने के बाद सत्र को समाप्ति निर्धारित करने दी जाती है। जब `dispatched.peer_closed` सत्य हो जाता है, तो एप्लिकेशन भी समाप्त हो जाती है।

### समापन प्रक्रिया जोड़ें

समाप्ति प्रक्रिया में, कंपोनेंट की इवेंट प्राप्ति रोकने के बाद उसे नष्ट किया जाता है, और सत्र को नष्ट करने के बाद चाइल्ड प्रोसेस को समाप्त करके उसे वापस प्राप्त किया जाता है। कंपोनेंट को नष्ट करने की प्रक्रिया और UI मॉडल को नष्ट करने की प्रक्रिया के बीच को नीचे दिए अनुसार बदलें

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

सत्र टर्मिनल और PTY का संदर्भ लेता है, इसलिए इसे दोनों में से पहले नष्ट कर दिया जाता है। केवल PTY को नष्ट करने से चाइल्ड प्रोसेस वापस प्राप्त नहीं होते, इसलिए `boxrig_posix_pty_wait()` भी कॉल किया जाता है। इस सरल एप्लिकेशन में, समाप्ति के समय प्रत्यक्ष चाइल्ड प्रोसेस को जबरन समाप्त करने की नीति अपनाई गई है।

### बिल्ड करें और कार्यप्रणाली की जाँच करें

Makefile की लाइब्रेरी सूची को नीचे दिए अनुसार बदला जाएगा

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

यह मौजूदा `LIBBOXRIG` और `libraries` को बदलने का निर्देश है। मौजूदा `LDLIBS` में `-lutil` जोड़कर, स्रोत और एक्ज़ीक्यूटेबल फ़ाइल के नाम वैसे ही रखते हुए भी बिल्ड किया जा सकता है।

बिल्ड करके चलाने पर, स्थिर स्ट्रिंग के बजाय शेल का प्रॉम्प्ट प्रदर्शित होता है। `echo hello` आदि दर्ज करें, और यदि परिणाम boxrig UI की विंडो में प्रदर्शित हो जाए तो यह सफल है।

इसके बाद `stty size` को चलाने पर, पंक्तियों की संख्या और अंकों की संख्या प्रदर्शित होती है। प्रारंभिक अवस्था में यह `25 80` है। विंडो का आकार बदलने के बाद इसे फिर से चलाएँ, और सुनिश्चित करें कि मान बदल जाता है। vim आदि को शुरू करने पर भी, आकार परिवर्तन की वही सूचना प्रयोग में आती है।

## GTK और Wayland के लिए IME, प्रस्ताव प्रदर्शन चुनें

GTK 3/4 विजेट की जनरेशन सेटिंग में `ime_policy` को डिफ़ॉल्ट `BOXRIG_GTK_IME_AUTO`, सामान्यतः GTK का `BOXRIG_GTK_IME_GTK`, या सीधे IBus का `BOXRIG_GTK_IME_IBUS` में से चुना जाता है। AUTO वास्तविक GDK बैकएंड, GTK संस्करण, Wayland की इनपुट सुविधाओं, और निर्दिष्ट module की तुलना करता है। GTK 4.23.4 या उसके बाद के GTK 4 में, मॉर्फ़ेम गुणों के लिए उपयुक्त मानक Wayland इनपुट को प्राथमिकता दी जाती है, जबकि पुराने वातावरण या X11 में यह सेट किए गए IBus से सीधे जुड़ जाता है।

विकल्पों की प्रदर्शन विधि को जनरेशन सेटिंग के `candidate_policy` द्वारा निर्दिष्ट किया जाता है। डिफ़ॉल्ट `BOXRIG_UI_CANDIDATE_AUTO` सीधे IBus में टर्मिनल के भीतर, और मानक पथ पर OS के विकल्प प्रदर्शन का उपयोग करता है। `BOXRIG_UI_CANDIDATE_SYSTEM` OS प्रदर्शन की मांग करता है, जबकि `BOXRIG_UI_CANDIDATE_CLIENT` टर्मिनल के भीतर प्रदर्शन की मांग करता है। CLIENT स्वचालित चयन के लिए उपलब्ध IBus का चयन करता है, लेकिन स्पष्ट रूप से निर्दिष्ट GTK पथ या module को ओवरराइट नहीं करता। SYSTEM निर्दिष्ट करने पर GTK 4/X11 का AUTO सामान्यतः GTK इनपुट का उपयोग करता है।

`boxrig_gtk3_terminal_widget_get_ime_state()` या `boxrig_gtk4_terminal_widget_get_ime_state()` के माध्यम से, इनपुट पथ, चयन का कारण, विकल्पों को प्रदर्शित करने वाला मालिक और उपलब्ध न होने का कारण जाँचा जा सकता है। पब्लिक इंटरफ़ेस [GTK सामान्य इनपुट हेडर](../../../include/boxrig/gtk/input.h) में उपलब्ध है। IBus से कनेक्ट होने में विफलता होने पर, यह सामान्य इनपुट पर वापस आ जाता है और यह रिपोर्ट नहीं करता कि विकल्पों का प्रदर्शन उपलब्ध है।

नेटिव Wayland में, `boxrig_wayland_context_config` के `input_method` और `candidate_policy` को निर्दिष्ट किया जाता है। लाइब्रेरी का डिफ़ॉल्ट इनपुट `BOXRIG_WAYLAND_IME_WAYLAND` है। यदि संलग्न उदाहरण के समान स्वचालित चयन आवश्यक है, तो कृपया `BOXRIG_WAYLAND_IME_AUTO` निर्दिष्ट करें। उम्मीदवारों के सेटिंग मान GTK के साथ समान हैं। प्रभावी पथ का निदान context के माध्यम से किया जा सकता है, और उम्मीदवारों की स्थिति `boxrig_wayland_terminal_component_get_diagnostic()` से जाँची जा सकती है।

टर्मिनल के भीतर के विकल्प Cairo और OpenGL दोनों में होते हैं, और इन्हें कैरेट तथा टर्मिनल के प्रदर्शन क्षेत्र के अनुसार स्थित किया जाता है। चयनित विकल्प सहित क्षेत्र को प्रदर्शित किया जाता है, और यदि कोई पंक्ति पूरी तरह नहीं दिख पाती है तो दिशा दर्शाई जाती है। कार्यवाही IME के कीबोर्ड इनपुट का उपयोग करके की जाती है, और विकल्पों पर क्लिक या व्हील की घटना को पृष्ठभूमि टर्मिनल तक नहीं भेजा जाता। फोकस खोने पर विकल्पों को हटा दिया जाता है। विकल्प प्रदर्शन को हटाने तथा संयोजनाधीन पाठ को निश्चित या रद्द करने की नीति अलग सेटिंग है।

विकल्प और संयोजनाधीन पाठ टर्मिनल के screen या PTY के मुख्य पाठ में शामिल नहीं होते हैं। सामान्य टर्मिनल में केवल निश्चित अक्षरों को ही PTY को पास किया जाता है। यदि एप्लिकेशन के पास स्वयं संपादन दस्तावेज़ हो, तो अगले खंड के API के माध्यम से दस्तावेज़ के मालिक को जोड़ें।

## IME को एप्लिकेशन का संपादन दस्तावेज़ पास करना

सामान्य टर्मिनल में, शेल आदि चाइल्ड प्रोसेस इनपुट को संपादित करते हैं। IME से निर्धारित अक्षरों को Pty को भेजा जाता है, और पहले से प्रदर्शित स्क्रीन से संपादित दस्तावेज़ का अनुमान नहीं लगाया जाता। यदि एप्लिकेशन स्वयं मुख्य पाठ और कर्सर का प्रबंधन करती है, तो view के संपादित दस्तावेज़ API का उपयोग किया जा सकता है।

निम्नलिखित उदाहरण को `editable_document.c` के रूप में सहेजें। यह ऐसा उदाहरण है जो स्क्रीन न खोलते हुए मुख्य पाठ को सार्वजनिक करने, सिंक्रोनाइज़्ड प्रतिस्थापन करने, और मालिक द्वारा अस्वीकृत करने का प्रयास करता है। जब इसे IME इनपुट प्राप्त करने वाले विजेट में एम्बेड किया जाता है, तब भी वही दस्तावेज़ मालिक का उपयोग किया जाता है।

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

निम्नलिखित कमांड से निष्पादित किया जाता है। इस उदाहरण का लक्ष्य मौजूदा गाइड के लिए Makefile में पहले से जोड़ दिया गया है।

```sh
make editable_document
./editable_document
./editable_document --reject
```

अनुरोध स्वीकार होने पर `前か語後 revision=2 cursor=9 pty=0` और अस्वीकार होने पर `前かな後 revision=1 cursor=9 pty=0` दिखता है। एक ही इनपुट जनरेशन में उसी अनुरोध को दोबारा लागू करने पर `BOXRIG_UI_STALE` मिलता है और टेक्स्ट फिर से नहीं बदलता। इस उदाहरण में पूरा टेक्स्ट उपलब्ध कराया गया है। बड़े दस्तावेज़ों में सिर्फ़ इतना हिस्सा उपलब्ध कराएँ कि उसमें कर्सर और ऐंकर दोनों शामिल हों। `context_offset` में दस्तावेज़ की शुरुआत के सापेक्ष उस हिस्से के पहले बाइट की स्थिति दें।

### विजेट से कनेक्शन और स्वामित्व

जब वास्तविक इनपुट से जुड़ते हैं, तो ऊपर के उदाहरण में बनाए गए view को कंपोनेंट के view से बदल देते हैं। यह X11 कंपोनेंट में दस्तावेज़ के कनेक्शन गंतव्य को प्राप्त करने का एक उदाहरण है।

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

GTK 3/4 और नेटिव Wayland में भी, प्रत्येक विजेट या कंपोनेंट का `view()` उपयोग किया जाता है। X11 और Win32 के निम्न-स्तरीय input adapter का अलग से उपयोग करने पर, `set_editable_document()` के माध्यम से कनेक्शन गंतव्य स्पष्ट रूप से निर्दिष्ट करें। Win32 कंपोनेंट में, `boxrig_win32_terminal_component_set_editable_document_provider(component, true)` की सेटिंग भी आवश्यक है।
दस्तावेज़ का प्रदर्शन और एप्लिकेशन का कर्सर प्रबंधन दस्तावेज़ स्वामी द्वारा किया जाता है। प्रकाशित स्ट्रिंग स्वतः टर्मिनल स्क्रीन पर नहीं बनाई जाती।

मुख्य पाठ और कॉलबैक की स्थिति एप्लिकेशन के स्वामित्व में होती है, और view सार्वजनिक संदर्भ की प्रति बनाता है। प्राप्त दस्तावेज़ का कनेक्शन view के समान जीवनकाल रखता है। स्नैपशॉट के भीतर की स्ट्रिंग उधार ली गई होती है, और इसे केवल तब तक ही संदर्भित किया जा सकता है जब तक दस्तावेज़ की स्थिति अगली बार अपडेट न हो जाए। सहेजने के लिए, लंबाई का उपयोग करके प्रति बनाएँ। `get_context()` द्वारा लौटाया गया विंडो, निर्दिष्ट लंबाई के स्थान पर NUL से समाप्त हो, यह आवश्यक नहीं है।

सिंक्रोनस कॉलबैक, अनुरोध का दस्तावेज़ ID और मुख्य पाठ revision, तथा निरपेक्ष बाइट रेंज की तुलना करके केवल एक बार प्रतिस्थापन करता है। `BOXRIG_UI_OK` लौटाने से पहले मुख्य पाठ को अद्यतन करता है, और प्रदान किए गए अगले revision तथा कर्सर स्थिति को अपनाता है। यदि विफलता लौटाता है, तो मुख्य पाठ में परिवर्तन नहीं करता। प्रसंस्करण प्रतीक्षा को `BOXRIG_UI_BUSY` के साथ लौटाया जा सकता है। कॉलबैक के भीतर I/O प्रतीक्षा, इवेंट लूप में पुनःप्रवेश, दस्तावेज़ API का अद्यतन, या view का निपटान नहीं किया जाता।
यदि अक्षर-स्तरीय हटाव जोड़े गए अक्षर के किसी हिस्से को संदर्भित करता है, तो boxrig शेष अक्षरों सहित पूरे ग्राफेम के प्रतिस्थापन के लिए इसे तैयार करके ही पास करता है।

यदि एप्लिकेशन पक्ष पर मुख्य पाठ बदल दिया जाए, तो revision को आगे बढ़ाकर फिर से प्रकाशित किया जाता है। यदि केवल कर्सर बदलता है, तो अपडेट किए जाने वाले मान केवल cursor और anchor होते हैं। मुख्य पाठ revision वैसा ही रहता है। boxrig द्वारा प्रबंधित इनपुट पीढ़ी मुख्य पाठ revision से अलग होती है, और यह दस्तावेज़ बदलने तथा कर्सर बदलने से पहले के IME अनुरोधों को अमान्य कर देती है। स्पष्ट इनपुट रद्द करने के लिए `boxrig_ui_editable_document_invalidate_input()` का उपयोग किया जाता है।
दस्तावेज़ को हटाने का ऑपरेशन `clear()` है। मालिक की स्थिति को मुक्त करने से पहले, `set_apply_handler(document, NULL, NULL)` के साथ पंजीकरण हटा दें। प्रत्येक ऑपरेशन का रिटर्न मान जाँचें, और प्रसंस्करण की प्रतीक्षा में चल रहे पुनः प्रयासों को भी सामान्य frame/dispatch से आगे बढ़ाएँ।

### संदर्भ देने और संपादन करने में अंतर

यदि केवल `publish_context()` हो, तो यह संदर्भ प्रदान करता है, और सिंक्रोनाइज़ेशन मालिक पंजीकृत करने पर GTK, Wayland तथा संबंधित XIM के संपादन अनुरोध प्राप्त किए जा सकते हैं। खाली दस्तावेज़ और खाली चयन भी वैध हैं। `capabilities()` के माध्यम से संदर्भ, सिंक्रोनाइज़ेशन संपादन तथा गैर-खाली चयन के पुनः-रूपांतरण की अलग-अलग जाँच की जा सकती है। यह मान दस्तावेज़-पक्ष की क्षमता है, और यह कनेक्ट होने वाले IME के समर्थन की गारंटी नहीं देता। यदि केवल संदर्भ वाला दस्तावेज़ हटाने से इनकार कर दे, तो GTK, Wayland और XIM बाद के निश्चित अक्षरों को Pty पर नहीं भेजेंगे।

Win32, `IMR_DOCUMENTFEED` के साथ संदर्भ प्रदान करता है, और स्पष्ट रूप से निर्दिष्ट चयन के पुनः-रूपांतरण को मौजूदा असिंक्रोनस अनुरोध में संभालता है। `take_replacement()` के माध्यम से अनुरोध निकाला जाता है, और मुख्य पाठ पर लागू करने का परिणाम `complete_replacement()` द्वारा एक बार वापस किया जाता है। केवल सिंक्रोनस मालिक पंजीकृत करने से, Win32 की सामान्य IME पुष्टि दस्तावेज़ इनपुट पर नहीं बदलती। सामान्य पुष्टि अक्षर पहले की तरह ही PTY पर भेजे जाते हैं।

संदर्भ की डिफ़ॉल्ट सीमा 64 KiB है, जबकि चयन और प्रतिस्थापन के लिए 4 KiB है। प्रकाशित करते समय यदि सीमा से अधिक हो जाए तो विफलता होगी और पिछला दस्तावेज़ बना रहेगा। Wayland और XIM को भेजे जाने वाली विंडो अधिकतम 4000 बाइट की होती है, और यदि कर्सर तथा anchor दोनों को शामिल करने वाला दायरा सुनिश्चित न किया जा सके तो यह समर्थित नहीं है। GTK और Wayland NUL युक्त संदर्भ नहीं भेजते, और XIM NUL या लोकेल द्वारा व्यक्त न किए जा सकने वाले अक्षरों वाले अनुरोध दायरे के लिए "समर्थित नहीं" लौटाता है। जाँचे गए IME संस्करण, चयन स्थिति की प्रतिबंधात्मक शर्तें, और समर्थित न होने पर व्यवहार के लिए [समर्थन तालिका](../compatibility.md#ime-की-परिधीय-स्ट्रिंग-और-समकालिक-संपादन) देखें।

## और अधिक सुधार

इसके साथ, boxrig UI का उपयोग करके एक सरल टर्मिनल तैयार हो गया है। अक्षर, सजावट, कुंजी इनपुट, माउस संचालन आदि को कंपोनेंट्स पर छोड़ते हुए, एप्लिकेशन में पैरेंट विंडो, इवेंट लूप, संचार और आकार परिवर्तन को जोड़ा गया है।

यदि और अधिक सुविधाएँ जोड़ी जाएँ, तो निम्नलिखित विकल्प होंगे

| सुधार बिंदु | कार्यान्वयन की दिशा |
| :--- | :--- |
| स्क्रॉल बार | घटक की सेटिंग्स को डिफ़ॉल्ट `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD` पर वापस लाता है। प्रारंभिक चौड़ाई में स्क्रॉल बार का क्षेत्र भी जोड़ा जाता है |
| विंडो शीर्षक या क्लिपबोर्ड | `boxrig_x11_host_adapter` का उपयोग होस्ट आइटम के प्रसंस्करण के लिए किया जाता है। पैरेंट विंडो और चयनित डेटा के मालिक को निर्दिष्ट करता है, तथा अनुमत क्रियाओं को सेट करता है |
| फ़ॉन्ट बदलना | `boxrig_x11_terminal_component_set_font_specification()` का उपयोग करें। यदि पैरेंट आकार में बदलाव की भी अनुमति देनी है, तो `CONTENT_SIZE` को वास्तविक आवंटन तक पूरा करें |
| समाप्ति के समय चाइल्ड प्रोसेस का निपटान | जबरन समाप्त करने के बजाय, समाप्ति अनुरोध और संग्रहण को चरणबद्ध रूप से करने की नीति जोड़ें |
| अन्य विंडो सिस्टम | Win32, GTK, Wayland के लिए boxrig UI का उपयोग करें। UI मॉडल और टर्मिनल का कनेक्शन समान है, लेकिन इवेंट पास करने का तरीका और विन्यास करने का तरीका अलग है |

पब्लिक API के विवरण के लिए, कृपया [boxrig UI के सामान्य हेडर](../../../include/boxrig/ui/view.h) और [X11 कंपोनेंट के हेडर](../../../include/boxrig/x11/component.h) देखें। अधिक सुविधाओं वाला कनेक्टेड इम्प्लीमेंटेशन [टर्मिनल एप्लिकेशन के नमूने](../../../examples/boxrig_term/) में उपलब्ध है।

---

## परिशिष्ट — तैयार सरल टर्मिनल

इस गाइड का पूरा प्रोग्राम [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c) है। जापानी गाइड भी इसी फ़ाइल का इस्तेमाल करती है। इसका शुरुआती आकार 80 स्तंभ और 25 पंक्तियाँ है। कोई आर्ग्युमेंट न देने पर यह `/bin/sh -i` शुरू करता है। दूसरे कमांड आज़माने के लिए आप उन्हें आर्ग्युमेंट के रूप में भी दे सकते हैं।

रिपॉज़िटरी के रूट से, नीचे दिए गए तरीके से बिल्ड करके चलाया जा सकता है

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

यदि आप कोई अन्य कमांड आज़माना चाहते हैं, तो उदाहरण के लिए इस प्रकार चलाएँ

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

स्रोत के समान डायरेक्टरी में स्थित [Makefile](../../ja/step-by-step/Makefile), core के लिए तैयार `simple_core_term` और boxrig UI के लिए तैयार `simple_ui_term` दोनों का बिल्ड करता है।

---

## परिशिष्ट — अन्य प्लैटफ़ॉर्म पर इस्तेमाल

### Wayland

नेटिव Wayland में, एप्लिकेशन कनेक्शन का `wl_display`, समर्पित इवेंट क्यू, और पैरेंट सरफेस प्रबंधित करता है। `boxrig_wayland_context_create()` से बनाया गया कनेक्शन-प्रबंधन कॉन्टेक्स्ट READY हो जाने पर, `boxrig_wayland_terminal_component_create()` से पैरेंट के अंतर्गत एक चाइल्ड सरफेस बनाया जाता है।

एक समर्पित क्यू को डिस्पैच करने के बाद `boxrig_wayland_context_dispatch()` को कॉल करें, मॉडल को सिंक्रोनाइज़ करें और कंपोनेंट का `frame()` आगे बढ़ाएँ। आकार को सरफ़ेस के तार्किक निर्देशांकों में `allocate()` को पास करें, और डिस्प्ले स्केल के अनुरूप रेंडरिंग लक्ष्य को कंपोनेंट तैयार करेगा। जिन लेआउट परिवर्तनों के लिए पैरेंट कमिट आवश्यक है, उन्हें `take_host_action()` से प्राप्त करें, और पैरेंट के कमिट के बाद `complete_parent_commit()` से पूर्णता की सूचना दें। रेंडरिंग लक्ष्य को मुक्त करने या फ़्रेम कॉलबैक का इंतज़ार करने के दौरान, इवेंट प्रतीक्षा पर वापस लौट जाएँ।

समाप्ति पर, प्रतीक्षा पंजीकरण और कॉलबैक को रोकें, कंपोनेंट और context के क्रम में उन्हें नष्ट करें, और उसके बाद पैरेंट सरफ़ेस, क्यू और डिस्प्ले को मुक्त करें। टर्मिनल और मॉडल का प्रसंस्करण मुख्य पाठ के समान है। उत्पादन उदाहरण और प्रतीक्षा कनेक्शन के लिए [native Wayland](../platforms/wayland.md) देखें।

### OpenGL

यदि आप X11 के जनरेटर फ़ंक्शन को `boxrig_x11_opengl_terminal_component_create_child()` से बदल देते हैं, तो आप OpenGL में प्रदर्शित करने के लिए एक सब-विंडो बना सकते हैं। पेरेंट विंडो, `allocate()`, इवेंट ट्रांसफ़र, मॉडल सिंक्रोनाइज़ेशन और `frame()` X11 उदाहरण के समान हैं। कंपोनेंट रेंडरिंग कॉन्टेक्स्ट और प्रदर्शन संसाधनों का प्रबंधन करता है, और जब तक रेंडरिंग पूरी होने की प्रतीक्षा आवश्यक हो, तब तक यह इवेंट प्रतीक्षा पर वापस लौट जाता है। समाप्ति पर, कंपोनेंट को पेरेंट विंडो और display से पहले नष्ट कर दिया जाता है।

Wayland में `boxrig_wayland_opengl_terminal_component_create()` है, और Win32 में `boxrig_win32_opengl_terminal_component_create_child()` है। प्रत्येक वातावरण में पैरेंट, लेआउट, इवेंट प्रोसेसिंग और डिस्पोजल क्रम का उपयोग किया जाता है। एप्लिकेशन द्वारा स्वामित्व वाले फ्रेम बफर (FBO) या टेक्सचर पर रेंडरिंग करने के उद्देश्य के लिए, नीचे दिए गए केवल रेंडरर के विवरण और [रेंडरिंग पद्धति](../renderers.md#opengl-का-रेंडरिंग-लक्ष्य-तैयार-करें) देखें।

### GTK 3/4 का OpenGL कनेक्शन सत्यापित करें

GtkGLArea पर टर्मिनल प्रदर्शित करने वाला न्यूनतम ड्राइवर, GTK के प्रत्येक संस्करण के लिए बिल्ड किया जा सकता है। वर्तमान ड्राइवर निश्चित टर्मिनल सामग्री प्रदर्शित करता है, पिक्सेल और निदान की सत्यापना करता है और फिर समाप्त हो जाता है।

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

पहला आर्ग्यूमेंट `cairo`, `prefer`, या `require` में से चुना जाता है। ये क्रमशः Cairo स्थिर, OpenGL प्राथमिकता, और OpenGL अनिवार्य के अनुरूप होते हैं। दूसरे आर्ग्यूमेंट का `none` सामान्य संचालन है। `context` में कंटेक्स्ट बनाने में विफलता डाली जाती है, और `capability` में आवश्यक GL फ़ंक्शनों की कमी डाली जाती है। `prefer` Cairo पर प्रदर्शन की जाँच करता है, और `require` रेंडरिंग पूरी किए बिना निदान लौटाने की जाँच करता है।
ये सत्यापन ड्राइवर के आर्ग्यूमेंट हैं।

GTK 3/4 के सार्वजनिक विजेट में, जनरेशन से पहले `render_policy` सेट किया जाता है। डिफ़ॉल्ट मान Cairo फ़िक्स्ड है। निम्नलिखित उदाहरण GL को प्राथमिकता देता है, और यदि यह उपलब्ध न हो तो Cairo पर वापस आ जाता है।

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

चूँकि GL की तैयारी GTK द्वारा realize और रेंडरिंग के दौरान होती है, इसलिए उत्पन्न होने के तुरंत बाद `active_backend` `NONE` होता है। पहले की तरह `frame()` को कॉल करें और नियंत्रण GTK के इवेंट लूप पर वापस करें। प्रदर्शन के बाद का मार्ग और विफलता का कारण `boxrig_gtk3_terminal_widget_get_render_state()` से प्राप्त किया जा सकता है। यदि अनिवार्य नीति के कारण GL का उपयोग नहीं किया जा सकता और जारी रखने के लिए पहले का कोई रेंडरिंग मार्ग भी नहीं है, तो `frame()` विफल हो जाएगा।
यदि प्राथमिकता नीति के तहत Cairo पर वापस लौटा जाए, तो भी GL का निदान बना रहेगा। GTK 4 में, उसी उदाहरण में `gtk3` को `gtk4` और `Gtk3` को `Gtk4` से बदल दें।

दोनों संस्करणों के नमूनों में, शुरू करते समय आप निम्नलिखित तरह से चयन कर सकते हैं।

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` के लिए OpenGL प्राथमिकता है, और `opengl` के लिए OpenGL अनिवार्य है। वास्तविक प्रदर्शन मार्ग और निदान को मानक आउटपुट में दर्ज किया जाता है। यदि आप नमूने को `BOXRIG_RENDERER_DEMO=1` के साथ चलाते हैं, तो इसे चलने के दौरान भी बदला जा सकता है। `Ctrl+Shift+F6` Cairo को स्थिर रखता है, `Ctrl+Shift+F7` OpenGL को प्राथमिकता देता है, और `Ctrl+Shift+F8` OpenGL को अनिवार्य बनाता है।
स्विचिंग के दौरान `render-pending=1` और पूरा होने के बाद `render-pending=0` आउटपुट करता है, तथा टर्मिनल सत्र को बनाए रखता है।

निष्पादन के दौरान, `set_render_policy()` से बदलाव करें। GTK के स्वामित्व वाले थ्रेड से, `frame()` या GTK की रेंडरिंग प्रक्रिया के बाहर इसे कॉल करें।

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

जब अनुरोध स्वीकार किया जाता है, तो `pending` सत्य हो जाता है, और स्विच किए गए गंतव्य पर पूर्ण सतह रेंडरिंग पूरी होने पर यह असत्य हो जाता है। प्रतीक्षा के दौरान भी, `frame()` और GTK की इवेंट प्रोसेसिंग जारी रखें। `active_backend` को स्विच किए गए गंतव्य पर रेंडरिंग सफल होने के बाद ही अपडेट किया जाता है। यदि तैयारी विफल हो जाती है, तो पिछला वह मार्ग बनाए रखें जिस पर आगे बढ़ा जा सकता है, और विफलता को `status` तथा `reason` में दर्ज करें। GL से Cairo में स्विच करने पर भी यही व्यवहार लागू होता है।
यदि विफल हुई GL नीति को पुनः चुना जाता है, तो प्रारंभिकीकरण का प्रयास किया जाएगा। सामान्य फ़्रेम प्रसंस्करण में इसे स्वचालित रूप से पुनः प्रयास नहीं किया जाएगा। यदि केवल रेंडरिंग विधि बदली जाती है, तो टर्मिनल मॉडल, view, स्क्रॉलबैक इतिहास स्थिति, चयन, IME संश्लेषण और प्रभावी सेल आयाम बने रहेंगे।

GL रेंडरिंग के लिए OpenGL ES 3.0 या उससे अधिक, या डेस्कटॉप OpenGL 3.3 core या उससे अधिक आवश्यक है। GTK 3 में ES को प्राथमिकता देकर मांग किया जाता है, और यदि यह उपलब्ध न हो तो डेस्कटॉप GL को आज़माया जाता है। वास्तविक API [GDK के साझा कॉन्टेक्स्ट](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c) पर भी निर्भर करता है। रेंडरिंग लक्ष्य के रूप में RGBA प्रत्येक 8 बिट, sRGB8 alpha8, या अपारदर्शी RGB8 का उपयोग किया जा सकता है, लेकिन मल्टी-सैंपल का उपयोग नहीं किया जा सकता। GTK 3 का अपारदर्शी मार्ग alpha रहित RGB8 है। पारदर्शिता प्रदर्शन के लिए alpha वाला रेंडरिंग लक्ष्य आवश्यक है।
आवश्यकता नीति और प्रभावी मार्ग को [GTK साझा रेंडरिंग सेटिंग](../../../include/boxrig/gtk/rendering.h) द्वारा अलग किया जाता है। GTK 4 में [GtkGLArea में दोनों API की अनुमति](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html) दी जाती है, और GTK निष्पादन वातावरण के अनुसार API चुनता है। अंतिम रूप से सत्यापित GL कॉन्टेक्स्ट का API रेंडरिंग स्थिति के `is_gles` से पहचाना जा सकता है, और नमूने के `graphics-api` में `OpenGL` या `OpenGL ES` प्रदर्शित होता है। GL कॉन्टेक्स्ट और अंतिम संयोजन GTK द्वारा प्रबंधित किया जाता है, और boxrig द्वारा उधार लिए गए रेंडरिंग लक्ष्य पर टर्मिनल को रेंडर किया जाता है।
उपयोगकर्ता को GTK के स्वामित्व वाले थ्रेड में विजेट को संचालित करना चाहिए और विजेट को नष्ट करने तक टर्मिनल मॉडल को जीवित रखना चाहिए। विजेट के पास मौजूद GL संसाधन स्विच या unrealize द्वारा मुक्त किए जाते हैं, और पुनः प्रदर्शन के समय उन्हें टर्मिनल सामग्री से फिर से बनाया जाता है। उपयोगकर्ता को GTK के GL कॉन्टेक्स्ट या रेंडरिंग लक्ष्य को नष्ट करने की, या स्वयं बफ़र बदलने की आवश्यकता नहीं है। GTK 4 का `GSK_RENDERER` GTK की अपनी सिंथेसिस विधि की सेटिंग है। boxrig की रेंडरिंग विधि `render_policy` से चुनी जाती है।
GTK पक्ष की टेक्सचर बदल जाने पर भी, टर्मिनल के अपरिवर्तित भाग boxrig के रखरखाव बफ़र से स्थानांतरित किए जाते हैं।

GTK लाइब्रेरी में OpenGL का एम्बेड करना डिफ़ॉल्ट रूप से `GTK_OPENGL=1` है। केवल Cairo के लिए बने आउटपुट `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...` से बनाए जा सकते हैं। इस कॉन्फ़िगरेशन में भी रेंडरिंग नीति का API उपयोग किया जा सकता है। GL प्राथमिकता पर Cairo पर वापस जाया जाता है, और GL अनिवार्य होने पर जनरेशन `UNAVAILABLE` हो जाता है। निदान का कारण `NOT_BUILT` है। GTK के अपने निर्भरताओं के अलावा, यह boxrig के GL के लिए हेडर या libepoxy की मांग नहीं करता।
OpenGL-समर्थित कॉन्फ़िगरेशन में स्टैटिक लिंकिंग के समय libepoxy की आवश्यकता होती है। निष्पादन के समय Cairo की वापसी, लिंक की गई लाइब्रेरी मौजूद न होने की स्थिति में प्रोग्राम के शुरू होने की गारंटी नहीं देती है।

### Win32 (GDI)

`boxrig_win32_terminal_component_create_child()` मौजूदा पैरेंट विंडो के `HWND` के अंतर्गत एक चाइल्ड विंडो बनाता है। एप्लिकेशन पैरेंट और मैसेज लूप तैयार करती है, तथा `pretranslate_message()`, मॉडल सिंक्रोनाइज़ेशन, `frame()` को आगे बढ़ाती है। क्लाइंट क्षेत्र को `allocate()` को पास करती है, और निर्धारित ग्रिड को टर्मिनल तथा Pty में प्रतिबिंबित करती है।

यदि कोई अतिरिक्त प्रसंस्करण न हो, तो यह संदेशों या संचार की सूचनाओं की प्रतीक्षा करता है। प्रतीक्षा पंजीकरण और इनपुट रोकने के बाद, बनाए गए UI थ्रेड में घटक को नष्ट किया जाता है, और मॉडल, टर्मिनल तथा पैरेंट के संसाधन मुक्त किए जाते हैं। उत्पादन उदाहरण और रेंडरिंग पूर्ण होने के प्रबंधन के लिए [Win32](../platforms/win32.md) देखें।

### Direct3D 11

`boxrig_win32_d3d11_terminal_component_create_child()` मानक Win32 के साथ साझा घटक लौटाता है और सहायक विंडो के GPU प्रदर्शन का प्रबंधन करता है। इनपुट, `allocate()`, मॉडल सिंक्रोनाइज़ेशन और `frame()` मानक Win32 के समान हैं। `activity_handle()` को संदेशों के साथ प्रतीक्षा की जाती है, और सूचना के बाद `dispatch_activity()` द्वारा रेंडरिंग पूर्ण होने का प्रसंस्करण किया जाता है। जनरेशन, रेंडरिंग और नष्ट करना बनाए गए UI थ्रेड में किया जाता है, और पैरेंट तथा मॉडल को घटक के नष्ट होने तक बनाए रखा जाता है।

यदि एप्लिकेशन के स्वामित्व वाले टेक्सचर पर संयोजन किया जाता है, तो Direct3D 11 रेंडरर का उपयोग किया जाता है, और डिवाइस, रेंडरिंग लक्ष्य, तथा रेंडरिंग परिणाम को स्वीकार या रद्द करने का प्रबंधन किया जाता है। प्रत्येक उपयोग के लिए कनेक्शन के लिए [Direct3D 11 कंपोनेंट](../d3d11-component.md) और [Direct3D 11 रेंडरर](../d3d11-renderer.md) देखें।

---

## परिशिष्ट — रेंडरर का इस्तेमाल

कंपोनेंट विंडो में विन्यास, इनपुट, फ़ॉन्ट, रेंडरिंग लक्ष्य और प्रदर्शन पूर्ण होने को एक साथ संभालता है। यदि एप्लिकेशन के स्वामित्व वाले FBO या texture पर टर्मिनल को सिंथेसाइज़ किया जाता है, तो केवल रेंडरर का उपयोग किया जाता है।

रेंडरर अकेले में, व्यू का निर्माण, UI व्यू को व्यवस्थित करना और उसका सिंक्रनाइज़ करना, फ़्रेम की तैयारी, रेंडरिंग परिणाम को स्वीकार करना या रद्द करना, तथा संसाधनों की आयु का प्रबंधन एप्लिकेशन द्वारा किया जाता है। रेंडरर विंडो पर प्रदर्शन, स्वैप, पिक्सेलों को वापस पढ़ना, या पूरा होने की प्रतीक्षा नहीं करता।

OpenGL के FBO पर रेंडरिंग करने का उदाहरण, Direct3D 11 के texture पर रेंडरिंग करने का उदाहरण। सामान्य फ्रेम प्रोसेसिंग के लिए कृपया [रेंडरिंग पद्धति](../renderers.md) देखें।
