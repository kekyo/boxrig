# boxrig core से एक सरल टर्मिनल ऐप्लिकेशन बनाना

[English](../../en/step-by-step/step-by-step-core.md) · [العربية](../../ar/step-by-step/step-by-step-core.md) · [Español](../../es/step-by-step/step-by-step-core.md) · [Français](../../fr/step-by-step/step-by-step-core.md) · हिन्दी · [日本語](../../ja/step-by-step/step-by-step-core.md) · [한국어](../../ko/step-by-step/step-by-step-core.md) · [Português](../../pt/step-by-step/step-by-step-core.md) · [Русский](../../ru/step-by-step/step-by-step-core.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-core.md)

boxrig core टर्मिनल को मिलने वाले बाइट्स का क्रम पार्स करती है और उनका अर्थ समझती है। boxrig में इसके ऊपर काम करने वाली लाइब्रेरी boxrig UI भी है। आइए देखें कि दोनों की भूमिकाएँ कैसे अलग हैं।

- boxrig core बाइट्स के क्रम को पार्स करती है और उनका अर्थ समझती है। यह किसी खास परिवेश या बाहरी लाइब्रेरी पर निर्भर नहीं है। इसलिए आप इसे ऐसे डिवाइस या परिवेश में भी इस्तेमाल कर सकते हैं जिनके लिए boxrig में पहले से समर्थन नहीं है। डिस्प्ले को नियंत्रित करना, डिवाइस से इनपुट लेना और उनके बीच से गुज़रने वाले टेक्स्ट को संसाधित करना आपके ऐप्लिकेशन की ज़िम्मेदारी है।
- boxrig UI, boxrig core का इस्तेमाल करके अलग-अलग डिवाइस पर सामग्री दिखाती है और इनपुट लेती है। इसका API आपको थोड़े से कोड के साथ अपने ऐप्लिकेशन में X11 विजेट या Win32 कंट्रोल जोड़ने और उन्हें चलाने की सुविधा देता है।

इस गाइड में आप boxrig core के सार्वजनिक API से X11 में चलने वाला टर्मिनल ऐप्लिकेशन चरण-दर-चरण बनाएँगे। सीधे boxrig core का इस्तेमाल करने पर कई निचले स्तर के काम आपको खुद सँभालने पड़ते हैं। अगर आपका लक्ष्य अपने ऐप्लिकेशन में टर्मिनल जोड़ना है, तो पहले [boxrig UI की गाइड](./step-by-step-ui.md) देखें।

लक्षित व्यक्ति वे डेवलपर हैं जो C भाषा (C99) को समझते हैं।

आगे, जब तक कि विशेष रूप से अलग पहचान की आवश्यकता न हो, boxrig core को केवल "boxrig" कहा जाएगा।

---

## boxrig की बुनियाद और समग्र डेटा फ़्लो

boxrig, `boxrig_terminal` नामक एक अपारदर्शी संरचना द्वारा प्रबंधित किया जाता है। यह `boxrig_terminal_create()` द्वारा बनाया जाता है और टर्मिनल प्रसंस्करण के प्रबंधन से जोड़ा जाता है।

`boxrig_terminal_feed()` फ़ंक्शन में, प्राप्त डेटा (उदाहरण के लिए चाइल्ड प्रोसेस से मानक आउटपुट) दर्ज करने पर, उसे संसाधित किया जाता है और निम्नलिखित कई परिणाम लौटाए जाते हैं

| परिणाम का प्रकार | विवरण |
| :--- | :--- |
| सेल या डर्टी क्षेत्र | अक्षरों की रेंडरिंग से संबंधित डेटा है। सेल, प्रदर्शन क्षेत्र के एक अक्षर के बराबर क्षेत्र को दर्शाता है, और इसमें अक्षर का कोड तथा गुण दिए जाते हैं। डर्टी क्षेत्र वह दायरा दर्शाता है जिसका प्रदर्शन अमान्य है और जिसे पुनः रेंडर करने की आवश्यकता मानी गई है |
| होस्ट आइटम | टर्मिनल में निष्पादित की जाने वाली कार्यक्षमता से संबंधित डेटा है। उदाहरण के लिए, विशेष कोड या एस्केप अनुक्रम की सामग्री इसके अंतर्गत आती है, और यह टर्मिनल पर विशेष प्रभाव उत्पन्न करने के लिए निर्देश होता है |
| आउटपुट डेटा | यह अन्य वह डेटा है जिसकी व्याख्या नहीं की गई है। सामान्यतः, इसे चाइल्ड प्रोसेस के स्टैंडर्ड इनपुट पर भेजा जाता है और वैध की-इनपुट की जानकारी के रूप में संभाला जाता है। इसमें "ABC" जैसी विशेष प्रभाव रहित टेक्स्ट स्ट्रिंग शामिल होती है |

इसके अलावा, भेजे जाने वाले डेटा (इंटरैक्शन डेटा) को भी दर्ज करने की आवश्यकता होती है। इसका उपयोग `boxrig_terminal_send_*()` जैसे फ़ंक्शन में कुंजी इनपुट आदि के अनुरूप रेंडरिंग प्रसंस्करण तथा आउटपुट डेटा के निर्माण के लिए किया जाता है।

आपको लग सकता है कि ट्रांसमिट डेटा को बस सीधे गंतव्य पर भेज देना ही काफी है, लेकिन एस्केप सीक्वेंस में ऐसे मामले भी होते हैं जहाँ ट्रांसमिट डेटा की व्याख्या करके प्रतिक्रिया देनी होती है, या ट्रांसमिट डेटा का कुछ हिस्सा आउटपुट डेटा के रूप में वापस करना आवश्यक होता है। इसलिए ट्रांसमिट डेटा को भी ज़रूर boxrig से होकर भेजना पड़ता है।

नीचे, एक सरल आरेख दिया गया है

```mermaid
flowchart LR
    received["चाइल्ड प्रोसेस<br/>मानक आउटपुट"] --> receiver[boxrig]
    receiver["प्राप्त डेटा<br/>आप लागू करते हैं"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["X11 कीबोर्ड इनपुट<br/>आप लागू करते हैं"] -->|"boxrig_terminal_send_key()"| core
    core -->|"सेल या फिर से बनाए जाने वाले क्षेत्र"| renderer["रेंडरर का कोड<br/>आप लागू करते हैं"]
    renderer --> window["X11 विंडो"]
    core -->|"होस्ट के इवेंट और अनुरोध"| control["टर्मिनल नियंत्रण<br/>आप लागू करते हैं"]
    core -->|"आउटपुट डेटा"| sender["डेटा भेजना<br/>आप लागू करते हैं"]
    sender --> target["चाइल्ड प्रोसेस<br/>मानक इनपुट"]
```

### डेटा इनपुट प्रसंस्करण का केंद्रीय भाग

सबसे पहले, हम boxrig में डेटा डालने के तरीके की व्याख्या करेंगे। नीचे `boxrig_terminal_feed()` की घोषणा दी गई है

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes` और `length` वह इनपुट डेटा दर्शाते हैं जिसे दर्ज किया जाना चाहिए। `boxrig_terminal_feed()` सिंक्रोनस है। इनपुट को किसी भी बाइट सीमा पर विभाजित किया जा सकता है। यदि रिटर्न मान `BOXRIG_STATUS_WOULD_BLOCK` है, तो अगली बार `consumed_out` द्वारा संदर्भित अविनियोजित स्थिति से वही बाइट फिर से प्रयास करना आवश्यक है।

> boxrig को प्राप्त डेटा (चाइल्ड प्रोसेस से मानक आउटपुट), इंटरैक्शन डेटा (कुंजी इनपुट आदि), और प्रेषित डेटा (चाइल्ड प्रोसेस का मानक इनपुट) को एक साथ संसाधित करने की आवश्यकता होती है, इसलिए कृपया इन्हें आपस में न मिलाएँ।

इंटरैक्शन डेटा दर्ज करने के लिए, `boxrig_terminal_send_*()` जैसे फ़ंक्शन का उपयोग किया जाता है। नीचे `boxrig_terminal_send_key()` दिया गया है, जिसका उपयोग की-इनपुट डेटा दर्ज करने के समय किया जाता है

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

यहाँ हम अभी विवरण पर चर्चा नहीं करेंगे, लेकिन जब उपयोगकर्ता इंटरैक्शन होता है, तो इस तरह के फ़ंक्शन को कॉल करके आप boxrig में इंटरैक्शन से संबंधित डेटा दर्ज कर सकते हैं।

### boxrig के आउटपुट की व्याख्या करना

boxrig, प्रसंस्करण परिणाम को कॉलबैक के माध्यम से सूचित नहीं करता है। डेटा दर्ज करने के बाद, आवश्यक प्रकार के परिणाम प्रत्येक फ़ंक्शन से प्राप्त किए जाते हैं।

सामान्यतः, टर्मिनल को विंडो सिस्टम पर रेंडरिंग किया जाता है, लेकिन रेंडर किए जाने वाले अक्षरों की जानकारी "सेल" से प्राप्त की जा सकती है।

टर्मिनल को पंक्तियों और अक्षरों की संख्या के आधार पर बने सेलों से भरा हुआ माना जा सकता है। उदाहरण के लिए, 80 अक्षर x 25 पंक्तियों वाले टर्मिनल में 2000 सेल होते हैं, और प्रत्येक सेल में अक्षरों तथा उनके सजावटी डेटा होते हैं।

यदि सेल की जानकारी के आधार पर रेंडरिंग करनी है, तो इन सभी सेल समूहों की जानकारी प्राप्त करके उसके आधार पर रेंडरिंग करने की एक सरल विधि सोची जा सकती है। `boxrig_terminal_get_cell()` ऐसी बात को आसानी से साकार कर सकता है

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

`row` और `column` के द्वारा, निर्दिष्ट स्थान की सेल जानकारी तक पहुँचा जा सकता है। प्राप्त `boxrig_cell_view` में प्रदर्शित UTF-8 स्ट्रिंग, सेल की चौड़ाई, रंग, सजावट आदि शामिल होते हैं। यह डेटा boxrig के स्वामित्व वाला केवल-पठन व्यू है, और यह अगली बार `terminal` की स्थिति बदलने तक वैध रहता है। `boxrig_cell_view` निम्नलिखित जैसा संरचना है (कुछ हिस्से छोड़े गए हैं)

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

इसमें अन्य भी विविध गुणधर्म जानकारी शामिल है, लेकिन यह समझ लेना ही पर्याप्त है कि सेल में ऐसी जानकारी संग्रहीत होती है। अर्थात्, 80 अक्षर x 25 पंक्तियों की प्रत्येक सेल जानकारी प्राप्त करते हुए, X11 की रेंडरिंग सतह पर अक्षर रेंडर कर दिए जाएँ, तो टर्मिनल स्क्रीन प्रदर्शित की जा सकती है।

> यदि आप dirty क्षेत्र की जानकारी का उपयोग करें, तो आप अधिक कुशलता से रेंडरिंग प्राप्त कर सकते हैं, लेकिन यहाँ अभी तक dirty क्षेत्र पर चर्चा नहीं की गई है। साथ ही, आउटपुट डेटा (चाइल्ड प्रोसेस को भेजे जाने वाला डेटा) पर भी अभी तक चर्चा नहीं की गई है।

## पहले संस्करण का कार्यान्वयन

boxrig का उपयोग करने के लिए आप तैयार हैं। पहला संस्करण, निर्दिष्ट स्ट्रिंग "Hello boxrig!" को टर्मिनल में रेंडरिंग करके प्रदर्शित करने वाला है।

यह एक अत्यंत सरल X11 एप्लिकेशन का कार्यान्वयन है, जो न तो कोई चाइल्ड प्रोसेस शुरू करता है, न ही कोई डेटा प्रेषण/प्राप्ति करता है, और न ही किसी भी प्रकार की इंटरैक्शन स्वीकार करता है। फिर भी, पूरी प्रक्रिया को इससे समझा जा सकता है।

कृपया नीचे दिए गए कोड को `simple_core_term.c` के रूप में सहेजें।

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

> ऊपर दिया गया कोड, विशेष रूप से `boxrig_terminal_feed()` का केवल एक बार ही कॉल किया जाना, बहुत ही अजीब कार्यान्वयन है। वास्तविक टर्मिनल को ध्यान में रखते हुए, लगातार चाइल्ड प्रोसेस के आउटपुट डेटा और उपयोगकर्ता के की इनपुट को बार-बार `boxrig_terminal_feed()` के माध्यम से डालने की आवश्यकता होती है। चूँकि यह इस गाइड का पहला कार्यान्वयन उदाहरण है, कृपया ध्यान दें कि इसे अत्यधिक सरल बनाया गया है।

> साथ ही, कृपया ध्यान दें कि टर्मिनल के लिए अपेक्षित बहुत सारी सुविधाओं को लगभग पूरी तरह नज़रअंदाज़ किया गया है। उदाहरण के लिए, आपने शायद यह देखा हो कि इसी तरह तो बहुभाषी प्रदर्शन का समर्थन नहीं किया जा सकता, और विंडो के आकार के अनुसार अनुकूलित नहीं हो सकता, आदि।

बिल्ड करने के लिए, `boxrig/terminal.h` का संदर्भ और `libboxrig.a` का लिंक आवश्यक है। नीचे एक सरल Makefile का उदाहरण दिया गया है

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

## कुशलतापूर्वक सेल की रेंडरिंग करना

पहले संस्करण में, सभी सेलों को गिनती करके उन्हें टर्मिनल स्क्रीन पर रेंडरिंग करने वाली अत्यंत सरल रणनीति के साथ प्रदर्शन किया जाता था।

यह टर्मिनल के प्रदर्शन तरीके के रूप में पर्याप्त रूप से संतोषजनक है, लेकिन भले ही टर्मिनल पर केवल एक ही अक्षर बदला जाए, 80-कैरेक्टर 25-पंक्ति में हर बार 2000 सेलों की रेंडरिंग करनी पड़ेगी, जिससे रेंडरिंग भार बढ़ जाता है। टर्मिनल के सामान्य उपयोग के तरीके में यह माना जाता है कि उपयोगकर्ता द्वारा टाइप किया गया हर एक अक्षर हर बार प्रदर्शन में प्रतिबिंबित होगा, इसलिए टाइपिंग अनुभव बहुत खराब हो जाता है।

मूल रूप से, केवल बदले हुए सेलों की रेंडरिंग करनी चाहिए।boxrig में केवल बदले हुए सेलों को सूचीबद्ध करने का एक तरीका है, और इसका उपयोग करके लागत को काफी हद तक कम किया जा सकता है।

`boxrig_terminal_get_cell()` के द्वारा सभी सेलों को गिनने के बजाय, डर्टी क्षेत्रों को गिनने वाले `boxrig_terminal_take_dirty()` का उपयोग करके अमान्य क्षेत्र की गणना करें।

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

`boxrig_terminal_take_dirty()` प्राप्त dirty क्षेत्र को क्यू से हटा देता है। इसलिए, रेंडरर द्वारा लौटाए गए दायरे की रेंडरिंग करने के बाद, अगला dirty क्षेत्र प्राप्त किया जाता है।

रेंडरिंग भाग का सुधारित कार्यान्वयन दिखाया गया है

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

पूरी स्क्रीन को मिटाने वाले `XClearWindow()` को केवल लक्षित सेल को मिटाने वाले `XClearArea()` से बदल दिया गया है। जिन सेलों से अक्षर मिटाए गए हैं, उनकी पृष्ठभूमि भी मिटाई जाती है, जिससे पहले के अक्षर स्क्रीन पर बचे रहने से रोका जाता है। यदि अंतिम आर्ग्यूमेंट `False` रखा जाए, तो इस मिटाने के कारण कोई अतिरिक्त Expose इवेंट उत्पन्न नहीं होता। अधिक जानकारी के लिए, [Xlib संदर्भ के "Clearing Areas"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html) देखें।

चूँकि यह फ़ंक्शन डर्टी क्षेत्र से पंक्तियाँ और स्तंभ प्राप्त करता है, इसलिए आर्ग्यूमेंट `rows` और `columns` अब अनावश्यक हो गए हैं। पहले इम्प्लीमेंटेशन उदाहरण की Expose प्रक्रिया को भी निम्नलिखित रूप में बदल दें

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

Expose एक ऐसा अनुरोध है जो विंडो की सामग्री को पुनः रेंडर करने के लिए होता है, और यह यह नहीं दर्शाता कि सेल की सामग्री बदल गई है। इस मामले में, `boxrig_terminal_invalidate()` का उपयोग करके सभी सेलों को पुनः रेंडरिंग के लिए निर्धारित किया जाता है। इसके अलावा, डेटा दर्ज करने के बाद `draw_terminal()` को कॉल करके केवल बदले गए सेलों को ही रेंडर किया जा सकता है।

## इंटरैक्शन डेटा का इनपुट

इससे बुनियादी टर्मिनल रेंडरिंग प्रक्रिया को लागू कर दिया गया है। अब अगला कदम उपयोगकर्ता की इंटरैक्शन के अनुसार जानकारी को boxrig में डालने की प्रक्रिया है।

> वर्तमान में "Hello boxrig!" को चाइल्ड प्रोसेस से आने वाले आभासी स्टैंडर्ड आउटपुट के रूप में संसाधित किया जा रहा है, लेकिन इसी तरह, चाइल्ड प्रोसेस को स्टैंडर्ड इनपुट पर भेजने की क्रिया को भी आभासी रूप से लागू करना आवश्यक है। उस कार्यान्वयन को अगले अध्याय में किया जाएगा। फिलहाल, पहले उपयोगकर्ता के की-इनपुट को boxrig में भेजने वाला भाग लागू करेंगे।

इंटरैक्शन डेटा के उदाहरण के रूप में `boxrig_terminal_send_key()` दिखाया गया है। इस फ़ंक्शन को तब कॉल करना आवश्यक है जब की-इनपुट डेटा उत्पन्न हो

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` एक संरचना है जो कुंजी इनपुट डेटा की जानकारी को बनाती है। उदाहरण के लिए, इसे निम्नलिखित प्रकार से उत्पन्न किया जाता है

```c
//  कुंजी इनपुट डेटा की तैयारी (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // सामान्य कुंजी
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // कुंजी दबाई गई
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Ctrl कुंजी
    .text = "\x03",                         // स्ट्रिंग के रूप में कुंजी
    .text_length = 1,
};

// की इनपुट डेटा दर्ज करें
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` में साधारण ASCII अक्षर डेटा नहीं, बल्कि मॉडिफायर कुंजियों जैसी संलग्न जानकारी शामिल होती है। इससे boxrig उपयोगकर्ता द्वारा उपयोग की जा रही कीबोर्ड की स्थिति का विस्तार से निर्धारण कर सकता है।

इसी प्रकार, अन्य `boxrig_terminal_send_*()` फ़ंक्शन भी विभिन्न उपयोगकर्ता-इंटरैक्शन की विस्तृत जानकारी boxrig तक पहुँचाने के लिए उपयोग किए जाते हैं, ताकि टर्मिनल कार्य को साकार करने के लिए ये एक प्रेरक के रूप में काम कर सकें। दूसरे शब्दों में, इनमें से कुछ फ़ंक्शन वैकल्पिक रूप से उपयोग किए जा सकते हैं, और जिन फ़ंक्शन को नहीं बुलाया जाता, उनसे संबंधित कार्य टर्मिनल में प्रतिबिंबित नहीं होते।

उदाहरण के लिए, `boxrig_terminal_send_mouse()` माउस ऑपरेशन द्वारा इंटरैक्शन को संभव बनाता है, लेकिन यदि माउस ऑपरेशन के दौरान यह फ़ंक्शन नहीं बुलाया जाता है, तो टर्मिनल माउस ऑपरेशन पर प्रतिक्रिया नहीं देगा।

नीचे, यह उपयोगकर्ता के कुंजी इनपुट को पहचानता है, `boxrig_terminal_send_key()` को कॉल करता है, और boxrig को कुंजी इनपुट इंटरैक्शन डेटा सूचित करता है।

सबसे पहले, निम्नलिखित हेडर और फ़ंक्शन को `main()` से पहले जोड़ें। यहाँ, हम ASCII अक्षर दर्ज करने वाले बुनियादी कीबोर्ड मैपिंग पर ध्यान केंद्रित करेंगे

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

सामान्य अक्षर कुंजियों को `BOXRIG_KEY_NONE` और अक्षर की जानकारी से दर्शाया जाता है, तथा Enter या तीर कुंजियों के लिए `key` के अनुरूप मान निर्दिष्ट किया जाता है। Ctrl+C के मामले में भी, `codepoint` नियंत्रण कोड में रूपांतरण से पहले का `'c'` होता है। `text` में X11 द्वारा लौटाई गई स्ट्रिंग संग्रहीत की जाती है, और boxrig मॉडिफायर की जानकारी के साथ मिलाकर भेजे जाने वाला डेटा तैयार करता है। चूँकि आधार सरणी की जानकारी उपलब्ध नहीं है, इसलिए `base_layout_codepoint` को प्रारंभिक मान 0 पर ही रखा जाता है।

`XLookupString()` एक Latin-1 स्ट्रिंग लौटाता है, इसलिए इस उदाहरण में यह ASCII के अलावा के अक्षरों को स्वीकार नहीं करता है। साथ ही, मॉडिफायरों के आवंटन के रूप में Shift, Control, Caps Lock और Mod1 पर आवंटित Alt को माना गया है। अधिक जानकारी के लिए, [Xlib संदर्भ के "Using Keyboard Utility Functions" और "Using Latin-1 Keyboard Event Functions"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html) देखें।

अगले, `main()` के `XSelectInput()` को बदलें, ताकि कुंजी दबने की घटना भी प्राप्त हो सके

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

इवेंट लूप में, एक्सपोज़ प्रोसेस के बाद `else if` के रूप में निम्नलिखित प्रोसेस जोड़ें। मूल ClientMessage द्वारा समापन प्रोसेस इसके बाद जारी रहेगा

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

अब तक, कुंजी इनपुट से उत्पन्न डेटा boxrig की आउटपुट क्यू में जमा होता है। चूँकि boxrig स्वचालित रूप से इकोबैक नहीं करता, इसलिए केवल इस कोड से दर्ज की गई कुंजियों के अक्षर टर्मिनल पर प्रदर्शित नहीं होते।

जब आउटपुट क्यू भर जाता है, तो `BOXRIG_STATUS_WOULD_BLOCK` लौटाया जाता है, और इस चरण का उदाहरण त्रुटि प्रदर्शित करके समाप्त हो जाता है।

## आउटपुट डेटा का प्रसारण

पिछले अध्याय में कुंजी इनपुट को boxrig में भेजना संभव हो गया है, इसलिए boxrig भेजे जाने वाले आउटपुट डेटा को तैयार कर सकता है।

आउटपुट डेटा को `boxrig_terminal_output_peek()` द्वारा लगातार बाइट श्रृंखला के रूप में संदर्भित किया जाता है

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` boxrig के स्वामित्व में है, और केवल अगली बार `terminal` की स्थिति बदलने तक ही वैध रहता है। जब गंतव्य द्वारा प्राप्त किए गए बाइट्स की संख्या `boxrig_terminal_output_consume()` को पास की जाती है, तो उतने ही बाइट्स क्यू से हटा दिए जाते हैं

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

यदि एक बार में सब कुछ भेजा नहीं जा सकता है, तो केवल वास्तव में भेजे जा सके वाले बाइट्स को हटा दिया जाता है और शेष भाग अगली बार भेजा जाता है। इस तंत्र के कारण, की इनपुट से उत्पन्न डेटा और एस्केप सीक्वेंस के लिए प्रतिक्रिया डेटा को उनके उत्पन्न होने के क्रम में ही भेजा जा सकता है।

यहाँ, चूँकि अभी तक कोई वास्तविक चाइल्ड प्रोसेस शुरू या प्रबंधित नहीं किया गया है, इसलिए भेजे जाने वाले डेटा को सीधे (इस एप्लिकेशन के) स्टैंडर्ड आउटपुट पर आउटपुट किया जाएगा, ताकि कार्यप्रणाली की पुष्टि की जा सके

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

कृपया इस हेडर और फ़ंक्शन को `main()` से पहले जोड़ें। `write()` का रिटर्न मान लिखे गए बाइट्स की संख्या होता है, और उतनी ही मात्रा आउटपुट क्यू से घटाई जाती है। यदि कुछ शेष रह जाता है, तो अगले लूप में फिर से `boxrig_terminal_output_peek()` को कॉल करके उसे भेजें।

सिग्नल द्वारा होने वाले व्यवधान `EINTR` को पुनः प्रयास किया जाता है, और अन्य लेखन विफलताओं को कॉलर को वापस किया जाता है। अधिक जानकारी के लिए, [Linux man-pages के `write()` का विवरण](https://man7.org/linux/man-pages/man2/write.2.html) देखें।

इवेंट लूप के Expose, KeyPress, MappingNotify, ClientMessage शाखाओं के समाप्त होने के बाद, `while (running)` के अंत में निम्नलिखित प्रसंस्करण जोड़ें

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

इस प्रकार, कुंजी इनपुट से उत्पन्न बाइट स्ट्रिंग हर बार एप्लिकेशन के मानक आउटपुट पर लिखी जाती है। यहाँ स्ट्रिंग के NUL-टर्मिनेशन की धारणा नहीं की जाती, और नियंत्रण कोड सहित प्राप्त बाइट स्ट्रिंग को जैसी है वैसी ही भेजा जाता है।

boxrig की विंडो में लगातार "Hello boxrig!" प्रदर्शित होता रहेगा, और दर्ज किए गए अक्षर उस टर्मिनल पर आउटपुट होने चाहिए जिसने एप्लिकेशन शुरू किया है।

## होस्ट आइटम का प्रसंस्करण

अब तक, हमने एक साधारण "Hello boxrig!" को टर्मिनल पर प्रदर्शित करना, और दर्ज की गई कुंजी को एप्लिकेशन के मानक आउटपुट पर दिखाना लागू कर लिया है।

इससे, boxrig का उपयोग करके न्यूनतम आंतरिक संरचना बना ली गई है। आगे, इसे टर्मिनल के रूप में और अधिक व्यवस्थित बनाया जाएगा।

सबसे पहले, अब तक जिनका ज़िक्र नहीं हुआ है उन "होस्ट आइटम" को प्रोसेस करने के लिए सेट करेंगे।

होस्ट आइटम वह जानकारी है जो टर्मिनल में प्रदर्शित किए जाने वाले टेक्स्ट अक्षरों के अलावा अन्य प्रभाव डालने के लिए होती है। नीचे कुछ उदाहरण दिए गए हैं

| प्रकार | विवरण |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | BEL कोड प्राप्त हुआ। यह सामान्यतः टर्मिनल मशीन पर एक छोटी ध्वनि (बेल बीप आदि) उत्पन्न करता है |
| `BOXRIG_HOST_ITEM_TITLE` | विंडो या आइकन का शीर्षक बदलने की जानकारी प्राप्त हुई |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | चाइल्ड प्रोसेस के करंट डायरेक्टरी को दर्शाने वाला URI प्राप्त हुआ |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | क्लिपबोर्ड में डेटा लिखने का अनुरोध प्राप्त हुआ |

ऊपर दिए गए के अलावा भी विभिन्न होस्ट आइटम जानकारियाँ हैं। ये जानकारियाँ `boxrig_terminal_host_item_peek()` से प्राप्त की जाती हैं, और `boxrig_terminal_host_item_consume()` से प्राप्त जानकारी को क्यू से हटा दिया जाता है। यह प्रक्रिया-श्रृंखला डेटा भेजने की विधि के समान है।

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

`boxrig_host_item` में होस्ट आइटम की जानकारी संग्रहीत की जाती है। नीचे इसकी सामग्री दी गई है (कुछ हिस्सा छोड़ा गया है)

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

चूँकि `BOXRIG_HOST_ITEM_BELL` में कोई अतिरिक्त जानकारी या निर्णय शर्तें नहीं हैं, इसलिए केवल `type` मेल खाने की पुष्टि करने पर ही यह निर्धारित किया जा सकता है कि घंटी का ध्वनि संकेत कब दिया जाए। इसके अलावा, चूँकि घंटी को पूर्णता सूचना की आवश्यकता नहीं होती, इसलिए प्रक्रिया के बाद इसे क्यू से हटा देने पर प्रक्रिया पूरी हो जाती है।

यहाँ, X11 पर बेल ध्वनि को चलाकर प्राप्त किए जाने वाले कोड को दिखाया गया है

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

कृपया इस फ़ंक्शन को `main()` से पहले जोड़ें।

- `XBell(display, 0)` X सर्वर पर सेट किए गए मानक वॉल्यूम पर बेल बजाता है। अधिक जानकारी के लिए, [Xlib संदर्भ में `XBell()` का विवरण](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html) देखें।
- यहाँ केवल बेल को लागू किया जाता है, और अन्य प्रकारों को खपा कर नज़रअंदाज़ किया जाता है। जिन अनुरोधों के लिए पूर्णता सूचना आवश्यक है, उन्हें असमर्थ मानकर पूर्णता की सूचना दी जाती है।

कार्यप्रणाली की पुष्टि करने के लिए, `main()` की प्राप्त स्ट्रिंग को निम्नलिखित प्रकार से प्रतिस्थापित किया जाता है

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

अंत में `\a` एक BEL कोड है। इसे `boxrig_terminal_feed()` में पास करने से बेल का होस्ट आइटम बनता है। इसके बाद, इवेंट लूप के `XNextEvent()` से ठीक पहले प्रोसेसिंग जोड़ें

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

इससे, लॉन्च होने पर "Hello boxrig!" प्रदर्शित होता है, साथ ही X सर्वर को एक बार घंटी बजाने का अनुरोध भेजा जाता है। यह पुष्टि की जा सकती है कि BEL कोड प्रदर्शित अक्षर नहीं बनता, बल्कि होस्ट आइटम के रूप में संसाधित होता है।

## टर्मिनल आकार और कर्सर का नियंत्रण

पिछले अध्याय तक के उदाहरणों में, टर्मिनल का आकार 80 कैरेक्टर x 25 पंक्तियों के रूप में पहले से निर्धारित कर दिया गया था। यहाँ, टर्मिनल का आकार बदल सकता है इस धारणा पर आधारित संरचना में सुधार करके, कर्सर को प्रदर्शित करने का प्रयास करें।

> वास्तव में विंडो आकार का अनुसरण करने वाला कार्यान्वयन अभी तक नहीं किया गया है।

boxrig, एस्केप सीक्वेंस और कर्सर विस्थापन के डेटा, तथा और भी बुनियादी कैरेज रिटर्न और लाइन फीड जैसे विशेष कोड आदि को संसाधित करके, कर्सर के हमेशा उस स्थान पर होने का नियंत्रण करता है जहाँ उसे होना चाहिए। कर्सर की वर्तमान स्थिति होस्ट आइटम से नहीं, बल्कि `boxrig_terminal_get_cursor()` द्वारा प्राप्त की जा सकती है। इस जानकारी के आधार पर, टर्मिनल प्रदर्शन पर कर्सर की रेंडरिंग की जाती है।

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

प्राप्त किए जाने वाले `boxrig_cursor_view` के `row` और `column`, 0 से शुरू होने वाले सेल के स्थान को दर्शाते हैं। `visible`, यह दर्शाता है कि वर्तमान में कर्सर को प्रदर्शित किया जाना चाहिए या नहीं। कर्सर के आकार और ब्लिंकिंग की जानकारी भी है, लेकिन यहाँ इसे ब्लिंक न करने वाले वर्गाकार फ्रेम के रूप में रेंडर किया जाता है।

अब तक, टर्मिनल का आकार स्थिर रूप से 80 कैरेक्टर x 25 पंक्तियाँ निर्धारित कर दिया गया था। यहाँ, वर्तमान पंक्तियों और कैरेक्टरों की संख्या प्राप्त करने वाले `boxrig_terminal_size()` का उपयोग करके, इसे इस प्रकार सुधारा जाएगा कि boxrig के अंदर ज्ञात टर्मिनल आकार का उपयोग किया जाए।

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

boxrig, विशेष कोड और एस्केप सीक्वेंस आदि के प्रभाव के कारण, बहुत ही सूक्ष्म कर्सर गति नियम लागू कर सकता है। कर्सर गति सही ढंग से काम करने के लिए टर्मिनल का आकार हमेशा जानना आवश्यक होता है, इसलिए boxrig की जानकारी के आधार पर इसे चलाना बेहतर होता है।

कर्सर की रेंडरिंग `draw_terminal()` के डर्टी क्षेत्र के प्रोसेसिंग लूप समाप्त होने के बाद, अंतिम `XFlush()` से ठीक पहले करना उचित रहेगा। इससे सेल की रेंडरिंग के दौरान कर्सर मिट जाने की समस्या से बचा जा सकता है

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

पंक्ति और स्तंभ पर सेल के पिक्सेल आयामों को गुणा करके, अक्षरों के समान ही निर्देशांक प्रणाली में कर्सर की स्थिति निकाली जाती है। `XDrawRectangle()` का बॉक्स दाहिने छोर और निचले छोर को शामिल करता है, इसलिए चौड़ाई और ऊँचाई से 1 घटाकर इसे एक ही सेल के भीतर रखा गया है। अधिक जानकारी के लिए, [Xlib संदर्भ के "Drawing Single and Multiple Rectangles"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html) देखें।

वर्तमान boxrig, जब कर्सर को स्थानांतरित किया जाता है, तो स्थानांतरण से पहले और बाद के सेल को डर्टी क्षेत्र में शामिल करता है। पिछले अध्यायों तक की रेंडरिंग प्रक्रिया पुराने फ्रेम को मिटा देती है, और उसके बाद वर्तमान स्थिति पर फ्रेम बनाया जाता है। इसलिए एप्लिकेशन की ओर से पुरानी कर्सर स्थिति को बनाए रखने की आवश्यकता नहीं है।

कर्सर की गति को प्रतिबिंबित करने के मामले में भी, प्राप्त डेटा को `boxrig_terminal_feed()` में डालने के बाद `draw_terminal()` को कॉल करें। नियंत्रण कोड की एप्लिकेशन पक्ष पर व्याख्या करने या कर्सर की स्थिति की सीधे गणना करने की आवश्यकता नहीं है।

अगले, विंडो का निर्माण भी वर्तमान टर्मिनल आकार के आधार पर किया जाएगा। `main()` के `window = XCreateSimpleWindow(...)` भाग को नीचे दिए अनुसार बदलें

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

इससे, प्रारंभिक कॉन्फ़िगरेशन के `config.rows` और `config.columns` को बदलने पर भी, विंडो बनाने वाले कोड को बदलने की आवश्यकता नहीं है। अक्षरों और कर्सर की रेंडरिंग स्थिति, तथा बनाते समय का प्रदर्शन क्षेत्र, उसी टर्मिनल की सेलों की संख्या और पिक्सेल आयामों के आधार पर निर्धारित होता है।

परीक्षण के लिए, उदाहरण के लिए प्राप्त स्ट्रिंग को इस प्रकार बदलें

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

boxrig लाइन ब्रेक और बैकस्पेस को संसाधित करती है, जिससे दूसरी लाइन में "Next lin!" दिखाई देता है। कर्सर का फ़्रेम इसके ठीक बाद वाले सेल में दिखता है। 0 से गिनने पर यह पंक्ति 1 और स्तंभ 9 है। आख़िर में BEL मिलने पर पिछले अध्याय में जोड़ी गई घंटी की सुविधा भी पहले की तरह काम करनी चाहिए।

## विंडो के आकार बदलने के अनुसार अनुकूलित होना

यदि विंडो का आकार बदला जाता है, तो सामान्य टर्मिनल एम्यूलेटर में टर्मिनल के फ़ॉन्ट आकार को बदलने के बजाय टर्मिनल की पंक्ति-अक्षर-संख्या बढ़ाई या घटाई जाती है। इस गाइड के एप्लिकेशन में भी इस व्यवहार को पुनः उत्पन्न करने पर विचार किया जाएगा।

> इसके विपरीत, फ़ॉन्ट आकार बदलने का प्रस्ताव भी लागू किया जा सकता है।

विंडो के आकार को बदलते समय, विंडो सिस्टम द्वारा निर्धारित प्रदर्शन क्षेत्र, boxrig के सेलों की संख्या, और वास्तव में की जाने वाली रेंडरिंग को मेल खाना आवश्यक है। प्रदर्शन क्षेत्र को सेल इकाई में परिवर्तित करने के परिणाम से विंडो का आकार फिर से मांगने पर, उपयोगकर्ता की क्रिया और एप्लिकेशन की मांग आपस में टकरा सकती हैं, जिससे आकार आगे-पीछे हो सकता है।

ऑपरेटिंग वातावरण के आधार पर, आकार निर्धारित होने का स्थान और रेंडरिंग का समय भी अलग-अलग होता है। संभवतः यह आपके विचार से अधिक जटिल है, इसलिए अन्य वातावरणों में मौजूद अंतर भी यहाँ साथ में दर्ज कर दिए जाते हैं

| वातावरण | ध्यान देने योग्य बातें |
| :--- | :--- |
| X11 | विंडो मैनेजर `ConfigureNotify` के माध्यम से निर्धारित आंतरिक आयाम प्राप्त करता है। सेल चौड़ाई से कम होने वाले अतिरिक्त पिक्सेल भी हो सकते हैं, इसलिए वास्तविक आयाम स्वीकार करके रेंडरिंग की जाती है |
| GTK 3 | विजेट को क्षेत्र आवंटित करने और रेंडरिंग की सूचना अलग-अलग दी जाती है। आवंटन परिवर्तन के बाद रेंडरिंग की प्रतीक्षा शुरू करने पर, पहले ही पूरी हो चुकी रेंडरिंग चूक जा सकती है, जिससे सामग्री का अद्यतन देर हो सकता है |
| GTK 4 | GTK 3 में मौजूद geometry hints और `gtk_window_resize()` हटा दिए गए हैं। यदि प्रत्येक बार आवंटित आयामों को सेल इकाई में सुधारने का प्रयास किया जाए, तो आकार-परिवर्तन अनुरोधों का चक्र बनना आसान हो जाता है |
| Win32 | संवादात्मक विस्थापन/आकार-परिवर्तन के दौरान यह विशेष मोडल संदेश लूप में प्रवेश करता है। यदि अपडेट को केवल सामान्य इवेंट लूप पर छोड़ दिया जाए, तो संचालन के दौरान रेंडरिंग में देरी हो सकती है, और यह अन्य मार्ग से आने वाले आकार-परिवर्तन अनुरोधों के साथ भी टकराव कर सकता है |

> कृपया ध्यान दें कि मूल रूप से, सेल द्वारा घेरे गए आकार पर उपयोग की जा रही फ़ॉन्ट का आकार (पिक्सेल) प्रभाव डालता है। इस गाइड में यह मान लिया गया है कि उपयोग की जा रही फ़ॉन्ट केवल एक ही प्रकार की है, फ़ॉन्ट समान-चौड़ाई (fixed-pitch) है, और प्रदर्शन के समय फ़ॉन्ट आकार नहीं बदला जाता।

इस गाइड में, `ConfigureNotify` से प्राप्त आंतरिक चौड़ाई और ऊँचाई को फिक्स्ड फॉन्ट वाले सेल आयाम से विभाजित करके पंक्तियों और अंकों की संख्या निकाली जाती है। दशमलव भाग को छोड़ दिया जाता है, और शेष भाग को विंडो की पृष्ठभूमि के रूप में माना जाता है। उस सेलों की संख्या को `boxrig_terminal_resize()` को पास किया जाता है, और बदलाव के बाद के सेलों तथा कर्सर की रेंडरिंग की जाती है। इस सूचना को प्राप्त करने पर `XResizeWindow()` को वापस कॉल करने वाली प्रक्रिया न बनाकर, आकार-परिवर्तन अनुरोधों के चक्र को रोका जाता है।

`boxrig_terminal_resize()` एक पब्लिक API है जो पंक्तियों की संख्या और कैरेक्टरों की संख्या बदलता है

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

पंक्तियों की संख्या और अंकों की संख्या, दोनों के लिए 1 या उससे अधिक निर्दिष्ट करें। चूँकि सामान्य स्क्रीन पर स्ट्रिंगें लाइन ब्रेक और फ़्लोटिंग की जानकारी के आधार पर पुनः व्यवस्थित की जाती हैं, इसलिए परिवर्तन से पहले के सेल का व्यू आकार बदलने के बाद तक बनाए नहीं रखा जाता। यदि विफलता होती है तो त्रुटि लौटाई जाती है, और इस उदाहरण में रेंडरिंग जारी रखे बिना प्रक्रिया समाप्त हो जाती है।

कृपया निम्नलिखित फ़ंक्शन को `main()` से पहले जोड़ें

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

केवल तभी core का आकार बदला जाता है जब सेलों की संख्या बदल जाती है, लेकिन पुनः रेंडरिंग सेलों की संख्या समान होने पर भी की जाती है। दाएँ और निचले किनारों के अतिरिक्त हिस्सों को हटाकर, संकुचन से पहले के अक्षरों के सेल के बाहर बचे रहने को भी रोका जाता है। यदि विंडो एक सेल से छोटी है, तो core की सेलों की संख्या को 1 या उससे अधिक बनाए रखा जाता है, और स्क्रीन पर न आने वाला हिस्सा X11 क्लिपिंग पर छोड़ दिया जाता है।

अगले, `main()` के `XSelectInput()` को निम्नलिखित से बदल दें

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

`StructureNotifyMask` जोड़ने पर, लक्षित विंडो का `ConfigureNotify` प्राप्त किया जा सकता है। इवेंट लूप में, ClientMessage की समाप्ति प्रक्रिया से पहले निम्नलिखित शाखा जोड़ें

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

अलग विंडो के नोटिफिकेशन या धनात्मक आयाम न रखने वाले नोटिफिकेशन को अपनाया नहीं जाता, और core में परिवर्तन सफल होने के बाद रेंडरिंग की जाती है। `ConfigureNotify` विंडो को स्थानांतरित करने पर भी उत्पन्न होता है, इसलिए समान सेल संख्या होने पर पुनः व्यवस्था को छोड़ा जा सकना भी उपयोगी है। आंतरिक आयामों और नोटिफिकेशन सामग्री के विवरण के लिए, [Xlib संदर्भ के "ConfigureNotify Events"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html) देखें।

जब आप निष्पादित विंडो को चौड़ा या संकीर्ण करते हैं, तो अक्षरों का फ़्लैशबैक और कर्सर की स्थिति नई पंक्तियों और अंकों की संख्या के अनुसार बदलनी चाहिए।

> ध्यान दें, GTK और Win32 के लिए पूर्ण रेंडरिंग सिंक्रोनाइज़ेशन, DPI परिवर्तन, फ़ॉन्ट आकार परिवर्तन आदि के लिए boxrig UI के कार्यान्वयन को देखना बेहतर होगा।

## चाइल्ड प्रोसेस से कनेक्ट करें

boxrig core एक पूरी तरह से स्वतंत्र लाइब्रेरी है। न केवल टर्मिनल का प्रदर्शन और उपयोगकर्ता का इनपुट, बल्कि टर्मिनल के साथ इनपुट/आउटपुट किए जाने वाले वस्तु को चाइल्ड प्रोसेस तक सीमित न करना भी, अब तक के कार्यान्वयन से समझा जा सकता है, ऐसा मुझे लगता है।

उदाहरण के लिए, प्रत्यक्ष TCP सॉकेट कनेक्शन के लिए डेटा का प्रेषण और प्राप्ति किया जा सकता है, या इसे सीरियल जैसे डिवाइस से जोड़ा भी जा सकता है।

यहाँ आखिरकार हम चाइल्ड प्रोसेस से कनेक्ट होकर यह सत्यापित करेंगे कि इसे टर्मिनल एम्युलेटर के रूप में उपयोग किया जा सकता है।

> चाइल्ड प्रोसेस के साथ कनेक्शन इस गाइड का उद्देश्य नहीं है, लेकिन अगले अध्याय की व्याख्या के लिए यह आवश्यक है, इसलिए इसे यहाँ दिखाया गया है।

POSIX वातावरण में, चाइल्ड प्रोसेस के साथ कनेक्शन के लिए PTY (pseudo terminal, स्यूडो टर्मिनल) का उपयोग किया जाता है। PTY, एप्लिकेशन द्वारा पढ़ने-लिखने के लिए उपयोग किए जाने वाले मास्टर पक्ष और चाइल्ड प्रोसेस से टर्मिनल के रूप में दिखाई देने वाले स्लेव पक्ष का समूह है। चाइल्ड प्रोसेस के स्टैंडर्ड इनपुट, स्टैंडर्ड आउटपुट और स्टैंडर्ड एरर को स्लेव पक्ष से जोड़ने पर, मास्टर पक्ष के माध्यम से द्विदिशात्मक रूप से डेटा का आदान-प्रदान किया जा सकता है। सामान्य पाइप के विपरीत, चाइल्ड प्रोसेस टर्मिनल के रूप में इनपुट प्रसंस्करण और आकार प्राप्त करने का भी उपयोग कर सकता है।
अधिक जानकारी के लिए, कृपया [Linux man-pages में PTY का विवरण](https://man7.org/linux/man-pages/man7/pty.7.html) देखें।

```mermaid
flowchart LR
    key["X11 कीबोर्ड इनपुट"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"आउटपुट डेटा"| session["सत्र का इनपुट और आउटपुट"]
    session -->|"मास्टर पर लिखना"| pty[PTY]
    pty -->|"स्लेव से पढ़ना<br/>मानक इनपुट"| child["चाइल्ड प्रोसेस"]
    child -->|"स्लेव पर लिखना<br/>मानक आउटपुट और मानक त्रुटि"| pty
    pty -->|"मास्टर से पढ़ना"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"सेल और फिर से बनाए जाने वाले क्षेत्र"| draw["X11 रेंडरिंग"]
    core -->|"होस्ट के इवेंट और अनुरोध"| host["घंटी और अन्य इवेंट संभालना"]
```

इस उदाहरण में `/bin/sh -i` को शुरू किया जाता है। कनेक्शन भाग को छोटा करने के लिए, boxrig की सार्वजनिक लाइब्रेरियाँ `libboxrig-posix` और `libboxrig-session` का उपयोग किया जाता है। ये core से अलग लाइब्रेरियाँ हैं, और ये Pty को शुरू करने तथा नॉन-ब्लॉकिंग I/O का कार्य करती हैं। `boxrig_session_dispatch()` Pty से प्राप्त बाइट स्ट्रिंग को core में डालता है, और core के आउटपुट डेटा को Pty को भेजता है।
जो इनपुट पूरी तरह से डाला नहीं जा सका, उसे बनाए रखना और आंशिक लेखन के माध्यम से भेजा जा सका उतना ही आउटपुट क्यू से उपभोग करना—यह प्रक्रिया भी यह फ़ंक्शन करता है।

सबसे पहले, स्रोत फ़ाइल के सभी `#include` से पहले, निम्नलिखित परिभाषा जोड़ें। यह POSIX API की घोषणाओं को सक्षम करने के लिए परिभाषा है

```c
#define _POSIX_C_SOURCE 200809L
```

हेडर भी जोड़ेंगे

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

`main()` की स्थिर स्ट्रिंग `message` और उसकी इनपुट मात्रा प्राप्त करने वाला `consumed` अब आवश्यक नहीं रहेंगे, इसलिए उन्हें हटा दें। अब तक के `boxrig_terminal_create()` और `boxrig_terminal_feed()` को एक साथ लेकर बनाई गई प्रारंभिकीकरण प्रक्रिया को नीचे दिए गए कोड से बदल दें

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

`main()` में अन्य रिसोर्स चरों के समान स्थान पर, NULL से आरंभिकीकृत एक चर जोड़ें। यदि बीच में आरंभिकीकरण विफल हो जाए, तब भी मौजूदा `cleanup` द्वारा उसे मुक्त किया जा सके, ऐसा सुनिश्चित करें

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

X11 विंडो बनाने के बाद, इवेंट लूप से ठीक पहले निम्नलिखित जोड़ें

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

`boxrig_posix_pty_spawn()` एक PTY और चाइल्ड प्रोसेस बनाता है, और मास्टर पक्ष को नॉन-ब्लॉकिंग पर सेट करता है। प्रारंभिक आकार के लिए core की पंक्तियों की संख्या और कैरेक्टरों की संख्या पास की जाती है। चाइल्ड प्रोसेस का `TERM` इस उदाहरण में संभाली जा रही प्रदर्शन सुविधा के अनुरूप `dumb` रखा गया है। सत्र `terminal` और `pty` को उधार लेता है, इसलिए उन्हें सत्र से पहले मुक्त नहीं करना चाहिए।

अगले, `flush_terminal_output()` जो मानक आउटपुट पर लिख रहा था, और इवेंट लूप के अंत में होने वाली कॉल को हटा दें। ट्रांसमिशन का कार्य सत्र द्वारा किया जाएगा।

पहले का `XNextEvent()` X11 इवेंट आने तक प्रतीक्षा करता था। चाइल्ड प्रोसेस का आउटपुट ही आ जाने पर भी प्रोसेसिंग करने के लिए, X11 कनेक्शन और PTY को `poll()` के साथ एक साथ प्रतीक्षा करने के लिए बदला जाएगा। `while (running)` की शुरुआत से `XNextEvent()` तक को नीचे दिए गए भाग से बदल दें। उसके बाद के Expose,KeyPress,MappingNotify,ConfigureNotify,ClientMessage शाखाएँ और लूप को बंद करने वाले कोष्ठक जैसे ही उपयोग किए जाएँगे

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

`ready`, पिछले प्रतीक्षा चरण के बाद पढ़ना-लिखना संभव हो जाने की जानकारी अगले लूप में सत्र को देता है। लिखने की प्रतीक्षा केवल तब की जाती है जब आउटपुट क्यू में डेटा हो। यदि प्राप्त डेटा core पर रुक जाता है, तो होस्ट आइटम के उपभोग या भेजने से जगह खाली होने के बाद पुनः प्रयास किया जाता है। यदि जगह खाली नहीं हुई है, तो PTY की लेखन-योग्यता सूचना की प्रतीक्षा की जाती है, ताकि वही इनपुट दोहराकर CPU पर कब्ज़ा न किया जा सके। चूँकि सत्र एक बार में संसाधित की जाने वाली प्राप्त डेटा मात्रा पर भी अधिकतम सीमा रखता है, इसलिए लगातार चाइल्ड प्रोसेस का आउटपुट होने पर भी X11 इवेंट्स को संसाधित कर सकता है।

इसके अलावा, यदि Xlib के भीतर इवेंट बचे हों तो प्रतीक्षा नहीं की जाती, और यदि `XPending()` 0 हो तो `XNextEvent()` नहीं बुलाया जाता। प्रतीक्षा और इवेंट क्यू के बारे में विवरण के लिए, [Linux man-pages के `poll()` का विवरण](https://man7.org/linux/man-pages/man2/poll.2.html) और [Xlib रेफरेंस का "Event Queue Management"](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html) देखें।

`cleanup:` के ठीक बाद, निम्नलिखित मुक्त करने की प्रक्रिया जोड़ें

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

यह उदाहरण समाप्ति पर सीधे चाइल्ड प्रोसेस को रोकता है, समाप्ति स्थिति प्राप्त करता है, और उसके बाद Pty को मुक्त करता है। `kill()` के लक्ष्य और सिग्नल के विवरण के लिए, [Linux man-pages का विवरण](https://man7.org/linux/man-pages/man2/kill.2.html) देखें। इसके बाद मौजूदा X11 संसाधनों और core को मुक्त करने की प्रक्रिया जारी रहती है।

Makefile में, `LIBBOXRIG` की परिभाषा और उसका आर्काइव बनाने वाले नियम को निम्नलिखित से बदल दें। Linux पर PTY का उपयोग करने के लिए `-lutil` भी जोड़ें

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

मौजूदा `hello-boxrig` के लिंक नियम में इस चर का सीधे उपयोग किया जा सकता है। बिल्ड करके चलाने पर, विंडो में शेल का प्रॉम्प्ट प्रदर्शित होता है। `printf 'Hello boxrig!\n'` दर्ज करके Enter दबाने पर, चाइल्ड प्रोसेस का आउटपुट दिखाई देता है, और `exit` से विंडो भी समाप्त हो जाती है। विंडो को बंद करने की क्रिया से भी इसे समाप्त किया जा सकता है।

## चाइल्ड प्रोसेस को टर्मिनल आकार सूचित करना

पिछले अध्याय में हमने समझाया था कि boxrig अंदरूनी रूप से टर्मिनल का आकार प्रबंधित करता है। यहाँ, उस जानकारी का उपयोग करके, हम चाइल्ड प्रोसेस के Pty को टर्मिनल आकार की सूचना दे पाने की व्यवस्था करते हैं, ताकि चाइल्ड प्रोसेस विंडो परिवर्तनों का अनुसरण कर सके।

PTY में, core से अलग, पंक्तियों की संख्या और अंकों की संख्या दर्ज की जाती है। core का आकार बदलने पर भी Pty का आकार नहीं बदलता, इसलिए Pty में भी समान पंक्तियों की संख्या और अंकों की संख्या सेट करना आवश्यक है। चाइल्ड प्रोसेस यह आकार प्राप्त कर सकता है और इसका उपयोग प्रॉम्प्ट की व्यवस्था तथा स्क्रीन को फिर से बनाने के लिए कर सकता है।

POSIX कनेक्शन लाइब्रेरी का `boxrig_posix_pty_resize()` एक पब्लिक API है जो PTY पर आकार सेट करता है

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

Linux में, यह फ़ंक्शन `ioctl(TIOCSWINSZ)` का उपयोग करता है। जब PTY का आकार बदलता है, तो कर्नेल उस टर्मिनल के फ़ोरग्राउंड प्रोसेस ग्रुप को `SIGWINCH` भेजता है। इसलिए, एप्लिकेशन को चाइल्ड प्रोसेस को अलग से सिग्नल भेजने की आवश्यकता नहीं होती। अधिक जानकारी के लिए, [Linux man-pages के `TIOCSWINSZ` का विवरण](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html) देखें।
वास्तव में पुनः रेंडरिंग की जाएगी या नहीं, यह चाइल्ड प्रोसेस पर निर्भर करता है, और सभी प्रोग्राम आकार परिवर्तन पर प्रतिक्रिया नहीं देते।

कृपया पिछले अध्याय में बनाए गए `resize_terminal()` के आर्ग्यूमेंट में PTY जोड़ें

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

उस फ़ंक्शन के भीतर, core का वर्तमान आकार प्राप्त करके उसे पुनः आकारित करने वाले भाग को निम्नलिखित से बदल दिया जाता है

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

`boxrig_terminal_size()` के साथ वर्तमान आकार की तुलना करता है, और केवल तभी core तथा Pty को अद्यतन करता है जब कोई परिवर्तन हो। Pty को पास किया जाने वाला मान पिक्सेल आयाम नहीं, बल्कि core में अपनाई गई पंक्तियों की संख्या और कॉलमों की संख्या होता है। यदि इनमें से कोई भी विफल हो जाता है, तो प्रक्रिया मौजूदा कॉलर के त्रुटि-प्रबंधन के साथ समाप्त हो जाती है। चूँकि core और Pty में किए गए परिवर्तनों को एक साथ रद्द नहीं किया जा सकता, इसलिए आकार में असंगति बनी रहने पर प्रक्रिया आगे नहीं बढ़ती।

ConfigureNotify शाखा में, `resize_terminal()` के कॉल में भी `pty` जोड़ा जाता है। पिछले अध्याय के `draw_terminal()` के कॉल और त्रुटि प्रबंधन को जैसा है वैसा ही उपयोग करें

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

चालू किए गए शेल में `stty size` चलाने पर, PTY में दर्ज पंक्तियों की संख्या और अंकों की संख्या प्रदर्शित होती है। विंडो का आकार बदलने के बाद इसे फिर से चलाएँ, और सत्यापित करें कि यह मान प्रदर्शन क्षेत्र के सेलों की संख्या के अनुरूप है।

`stty size` द्वारा सत्यापन में, चाइल्ड प्रोसेस की पुनः रेंडरिंग सुविधा पर निर्भर किए बिना, आकार के सूचना परिणाम की जाँच की जा सकती है। शेल आकार परिवर्तन के अनुसार प्रदर्शन को अद्यतन करता है या नहीं, यह उस शेल या पंक्ति संपादन सुविधा के कार्यान्वयन पर निर्भर करता है।

यदि आप `vim` जैसे पूरी स्क्रीन का उपयोग करने वाले प्रोग्राम को चलाते हैं, तो कृपया पर्यावरण चर `TERM` में वह पहचानकर्ता सेट करें जो टर्मिनल द्वारा समर्थित स्क्रीन नियंत्रण कार्यक्षमता को दर्शाता है। इस उदाहरण में, चाइल्ड प्रोसेस शुरू करने वाले `boxrig_posix_pty_spawn()` के दूसरे आर्ग्यूमेंट को `"dumb"` से `"xterm"` में बदला जाता है। यह आर्ग्यूमेंट चाइल्ड प्रोसेस के `TERM` में सेट होता है और शेल से शुरू किए गए Vim में भी आगे स्थानांतरित हो जाता है।
`xterm` [core के संगतता प्रोफ़ाइल](../compatibility.md) का लक्ष्य है, लेकिन इस उदाहरण में रेंडरिंग प्रक्रिया अभी भी ASCII अक्षरों और सरल कर्सर प्रदर्शन तक सीमित रहती है।

`TERM` वह जानकारी है जिसका उपयोग Vim द्वारा terminfo आदि से कर्सर विस्थापन और स्क्रीन मिटाने आदि के लिए उपयोग किए जाने वाले नियंत्रण अनुक्रम प्राप्त करने हेतु किया जाता है। आकार परिवर्तन की सूचना उपर्युक्त PTY अद्यतन और `SIGWINCH` द्वारा दी जाती है। Vim इस सूचना को प्राप्त करके नई पंक्तियों और अक्षरों की संख्या प्राप्त करता है, और प्रदर्शन क्षेत्र के अनुसार स्क्रीन को अद्यतन करता है। अधिक जानकारी के लिए, [Vim की टर्मिनल जानकारी का विवरण](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) और [Unix के लिए आकार परिवर्तन प्रसंस्करण](https://github.com/vim/vim/blob/master/src/os_unix.c) देखें।

> कृपया ध्यान दें कि `vim` जैसे पूर्ण-क्षमता वाले CLI एप्लिकेशन में अन्य भी ऐसे कंट्रोल कोड और एस्केप सीक्वेंस होते हैं जिनका समर्थन करना आवश्यक है। इन्हें पूरा करने के लिए, यह अच्छा रहेगा कि आप अनुपस्थित होस्ट आइटमों के प्रसंस्करण को पूरा करने से शुरुआत करें।

## और अधिक सुधार

अब तक के कार्यान्वयन में, चाइल्ड प्रोसेस का आउटपुट boxrig में डालने वाला और की इनपुट से उत्पन्न डेटा को चाइल्ड प्रोसेस को भेजने वाला टर्मिनल बन गया है। विंडो का आकार बदलना भी core के प्रदर्शन क्षेत्र और चाइल्ड प्रोसेस के Pty में प्रतिबिंबित होता है।

इसके साथ, इस गाइड की व्याख्या पूरी हो गई है। बहुत-बहुत धन्यवाद।

यदि आप और अधिक सुधार करने का प्रयास करना चाहते हैं, तो निम्नलिखित जैसी चुनौतियाँ हैं। आपके लिए आवश्यक सुविधाओं को इंक्रीमेंटल रूप से लागू करना बेहतर होगा।

| सुविधा | कार्यान्वयन का सारांश |
| :--- | :--- |
| Unicode अक्षर का प्रदर्शन | केवल एक ASCII अक्षर को रेंडर करने वाली प्रक्रिया को, लंबाई वाली UTF-8 स्ट्रिंग संभालने वाले रेंडरर से बदलें। कंबाइंड अक्षर, पूर्ण-चौड़ाई वाले अक्षर और फ़ॉन्ट विकल्पों को भी संभालें, तथा `column_width` और `continuation` को ध्यान में रखते हुए एक ही अक्षर को दोहराकर न रेंडर करें |
| रंग और अक्षर सजावट | सेल के `foreground`, `background`, `attributes` आदि को रेंडरिंग में लागू करें। इंडेक्स रंग को पैलेट से, डिफ़ॉल्ट रंग को dynamic color प्राप्त करने वाले API से हल करें, और सबसे पहले पृष्ठभूमि रंग तथा अक्षर रंग से चरणबद्ध रूप से मेल खाना सुनिश्चित करें |
| कुंजी इनपुट और IME | की मैप से अक्षर की जानकारी और मॉडिफायर प्राप्त करता है, तथा वर्तमान उदाहरण में छोड़ी गई कुंजी, रिपीट और रिलीज़ को भी संभालता है। IME द्वारा निर्धारित UTF-8 स्ट्रिंग दर्ज करता है, और संपादनाधीन स्ट्रिंग तथा विकल्पों के प्रदर्शन स्थान का भी प्रबंधन करता है |
| माउस और फोकस | विंडो की घटनाओं को सेल निर्देशांक या फोकस स्थिति में बदलता है, और उन्हें `boxrig_terminal_send_mouse()` तथा `boxrig_terminal_send_focus()` में भेजता है। फोकस और माउस के रिपोर्ट डेटा, चाइल्ड प्रोसेस द्वारा सक्षम किए गए मोड के अनुसार उत्पन्न होते हैं |
| स्क्रॉलबैक | `boxrig_terminal_scrollback_rows()` द्वारा संग्रहीत पंक्तियों की संख्या प्राप्त करता है, और व्हील या स्क्रॉलबार के ऑपरेशन को `boxrig_terminal_set_viewport_offset()` में प्रतिबिंबित करता है। डिस्प्ले क्षेत्र बदलने के बाद सेल की पुनः रेंडरिंग करता है |
| चयन, कॉपी, पेस्ट | माउस द्वारा स्ट्रिंग का चयन और क्लिपबोर्ड एकीकरण जोड़ता है। पेस्ट को `boxrig_terminal_send_paste()` की प्रारंभ, डेटा, समाप्त प्रक्रियाओं के माध्यम से डाला जाता है। चयनित क्षेत्र या स्ट्रिंग प्राप्त करने के लिए [boxrig UI की गाइड](./step-by-step-ui.md) के सार्वजनिक API का भी उपयोग किया जा सकता है |
| बेल के अलावा के होस्ट आइटम | सबसे पहले शीर्षक परिवर्तन को लागू करें, और उसके बाद क्लिपबोर्ड तथा सूचनाओं आदि के लिए समर्थन बढ़ाएँ। पेलोड को उसकी लंबाई और वैधता अवधि का पालन करते हुए उपयोग करें, और `request_id` 0 से भिन्न होने वाले अनुरोधों के लिए उपभोग के बाद `boxrig_terminal_complete_host_request()` द्वारा केवल एक बार पूर्णता की सूचना दें |
| कर्सर का आकार और ब्लिंकिंग | `boxrig_cursor_view.shape` के अनुसार ब्लॉक, अंडरलाइन और ऊर्ध्वाधर रेखा को अलग-अलग रेंडर करता है। यदि `blinking` सक्रिय है, तो इवेंट लूप में प्रदर्शन बदलता है, और कर्सर को हटाते समय नीचे स्थित सेल का प्रदर्शन बहाल करता है |
| धारित छवि और रेंडरिंग का समय | विंडो से अलग रेंडरिंग परिणाम को धारित करता है, और Expose में धारित छवि को पुनः प्रस्तुत करता है। `boxrig_terminal_synchronized_output()` सक्रिय रहने तक डर्टी क्षेत्र का उपयोग किए बिना पिछला प्रदर्शन बनाए रखता है, और प्राप्त डेटा तथा होस्ट आइटम के प्रसंस्करण को जारी रखता है |

इसके अलावा, `boxrig_term` नमूना कोड वह उदाहरण है जिसे boxrig core का उपयोग करके व्यापक रूप से कार्यान्वित किया गया है, और यह इस गाइड में कार्यान्वित की गई सुविधाओं की तुलना में अधिक जटिल सुविधाएँ प्रदान करता है। गाइड को समझने के बाद इसे देखने से आपकी समझ और गहरी हो सकती है।

---

## परिशिष्ट — तैयार सरल टर्मिनल

अब तक के सभी परिवर्तनों को लागू करने वाला स्रोत कोड [simple_core_term.c](../../ja/step-by-step/simple_core_term.c) है। इसे स्रोत के समान डायरेक्टरी में स्थित [Makefile](../../ja/step-by-step/Makefile) के साथ बिल्ड किया जा सकता है।

रिपॉज़िटरी के रूट पर निम्नलिखित चलाएँ

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
