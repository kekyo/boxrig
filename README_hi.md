# boxrig

अपने ऐप्लिकेशन में टर्मिनल जोड़ने के लिए C99 लाइब्रेरी।

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · हिन्दी · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

> यह [मूल जापानी दस्तावेज़](./README_ja.md) का मशीन अनुवाद है। इसमें त्रुटियाँ हो सकती हैं। सुधार के लिए पुल रिक्वेस्ट का स्वागत है।

## boxrig क्या है?

boxrig की मदद से आप ऐसा टर्मिनल ऐप्लिकेशन बना सकते हैं जो शेल या किसी कमांड का आउटपुट स्क्रीन पर दिखाता है और कीबोर्ड व माउस से इनपुट लेता है।

टेक्स्ट की फ़ॉर्मैटिंग, स्क्रॉलिंग, इमेज दिखाने, इनपुट मेथड एडिटर (IME) और टेक्स्ट चुनने का काम boxrig संभालती है। आप टर्मिनल को किसी स्थानीय शेल या रिमोट सर्वर से जोड़ सकते हैं या टेक्स्ट टर्मिनल एमुलेटर बना सकते हैं।

इसे ऐसे समझें जैसे `xterm` की टर्मिनल सुविधाएँ एक लाइब्रेरी में उपलब्ध हों, जिसे आप अलग-अलग ऐप्लिकेशन में इस्तेमाल कर सकें। boxrig आधुनिक एस्केप सीक्वेंस और उनके एक्सटेंशन संभालती है, टर्मिनल के यूज़र इंटरफ़ेस (UI) के लिए घटक देती है और अलग-अलग परिवेशों में काम करने के लिए API उपलब्ध कराती है।

सार्वजनिक API, C99 मानक पर आधारित है। इसे C++ से या फ़ॉरेन फ़ंक्शन इंटरफ़ेस (FFI) के ज़रिए कॉल किया जा सकता है।

## सुविधाएँ

- UTF-8, संयोजक चिह्नों, इमोजी, दोनों दिशाओं में लिखे जाने वाले टेक्स्ट और वैकल्पिक फ़ॉन्ट की मदद से कई भाषाओं में टेक्स्ट दिखाना
- 16 रंग, 256 रंग, RGB, टेक्स्ट की फ़ॉर्मैटिंग, कर्सर, स्क्रॉलिंग और स्क्रीन बदलना
- Kitty graphics के ज़रिए टर्मिनल में इमेज दिखाना
- कीबोर्ड और माउस से इनपुट लेना और टेक्स्ट पेस्ट करना
- टेक्स्ट चुनना, कॉपी करना, खोजना, किसी स्ट्रिंग के दिखाई देने पर नज़र रखना और पहचाने गए टेक्स्ट को हाइलाइट करना
- IBus, fcitx 5/4 और Win32 IME से टेक्स्ट दर्ज करना और पुष्टि से पहले उसे दिखाना
- फ़ॉन्ट, रंग, बैकग्राउंड, पारदर्शिता और स्क्रॉलबार की सेटिंग
- X11, Wayland, GTK 3/4 और Windows (Win32) के लिए समर्थन
- [LovyanGFX](https://github.com/lovyan03/LovyanGFX) बैकएंड के ज़रिए Arduino और ESP-IDF के लिए समर्थन
- OpenGL (GL3, EGL), Direct2D और Direct3D से हार्डवेयर एक्सेलरेशन

ये स्क्रीनशॉट उदाहरण के तौर पर दिए गए टर्मिनल `boxrig_term` के हैं। किस परिवेश में कौन-सी सुविधा उपलब्ध है, इसके लिए [समर्थित सुविधाएँ](./docs/hi/compatibility.md) देखें।

boxrig में चल रहा शेल

![शेल का उदाहरण](./images/shell.png)

Kitty graphics से टर्मिनल में इमेज दिखाना

![Kitty graphics से दिखाई गई इमेज](./images/kitty-image-static.png)

पारदर्शी बैकग्राउंड

इस उदाहरण में [elder-terms](https://github.com/kekyo/elder-terms/) टर्मिनल के बैकग्राउंड पर एक इमेज लगाता है और बैकग्राउंड को पारदर्शी बनाता है।

![पारदर्शी बैकग्राउंड का उदाहरण](./images/transparent-background.png)

[scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/) में Kitty graphics से दिखाया गया एल्बम कवर

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

boxrig की टीम [elder-terms](https://github.com/kekyo/elder-terms/) टर्मिनल भी बनाती है। किसी वास्तविक ऐप्लिकेशन में boxrig की अलग-अलग सुविधाएँ आज़माने के लिए इसे इस्तेमाल करके देखें।

एम्बेडेड डिवाइस पर boxrig आज़माने के लिए [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html) का डेमो चलाएँ।

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## कोड के उदाहरण

boxrig में दो लाइब्रेरी हैं, boxrig core और boxrig UI।

- boxrig core बाइट्स के क्रम का विश्लेषण करके उनका अर्थ समझती है और अक्षरों, उनके गुणों, स्क्रीन तथा स्क्रॉल इतिहास की स्थिति सँभालती है। यह किसी विंडो सिस्टम या इनपुट-आउटपुट डिवाइस पर निर्भर नहीं है, इसलिए आप अपना रेंडरर भी इस्तेमाल कर सकते हैं। इससे टेक्स्ट निकालना, उसमें खोज करना और इनपुट को भेजे जाने वाले बाइट्स में बदलना भी संभव है। रेंडरिंग, डिवाइस से इनपुट और संचार की व्यवस्था आपका ऐप्लिकेशन करता है।
- boxrig UI, boxrig core का इस्तेमाल करके अलग-अलग डिवाइस पर सामग्री दिखाती है और इनपुट लेती है। इसका API आपको थोड़े से कोड के साथ अपने ऐप्लिकेशन में X11 विजेट या Win32 कंट्रोल जोड़ने और उन्हें चलाने की सुविधा देता है।

नीचे दिए गए कोड के अंश ऐसे ऐप्लिकेशन से लिए गए हैं जो boxrig UI और boxrig core का इस्तेमाल करते हैं।

### ऐप्लिकेशन में टर्मिनल जोड़ना

X11 में पहले टर्मिनल, फिर UI मॉडल और उसके बाद चाइल्ड विंडो वाला घटक बनाएँ।

इस उदाहरण में boxrig UI का इस्तेमाल होता है। माना गया है कि आपने X11 कनेक्शन `display` और पेरेंट विंडो `window` पहले से तैयार कर लिए हैं।

```c
    // boxrig UI की सेटिंग पाना
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // boxrig UI को शुरू करना
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

घटक को पेरेंट विंडो में रखें और उसे इवेंट लूप से जोड़ें। टेक्स्ट दिखाने के लिए मिला हुआ डेटा टर्मिनल को दें, बदलाव सिंक करें और फिर स्क्रीन पर रेंडर करें।

यह कोड “Hello boxrig UI!” को लाल रंग में दिखाता है।

```c
    // टेक्स्ट का रंग लाल करने वाला एस्केप सीक्वेंस इस स्ट्रिंग में है
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // स्ट्रिंग को boxrig को देना और boxrig UI से उसे रेंडर कराना
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

काम पूरा होने पर पहले उन ऑब्जेक्ट को रिलीज़ करें जो दूसरे ऑब्जेक्ट का संदर्भ रखते हैं। इसके बाद पेरेंट विंडो और X11 कनेक्शन बंद करें।

```c
cleanup:
    // संसाधन रिलीज़ करना
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

पूरा उदाहरण [boxrig UI की चरण-दर-चरण गाइड](./docs/hi/step-by-step/step-by-step-ui.md#पहले-संस्करण-का-कार्यान्वयन) में देखें।

### स्क्रीन के बिना टर्मिनल के आउटपुट को समझना

सिर्फ़ boxrig core की मदद से भी आप कंट्रोल सीक्वेंस का अर्थ समझने के बाद अक्षर और उनके गुण पढ़ सकते हैं। यह कोड लाल रंग का निर्देश देने वाली स्ट्रिंग टर्मिनल को देता है और पहले सेल से अक्षर `H` और रंग का नंबर `1` पढ़ता है।

```c
    // boxrig की सेटिंग पाना
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // टेक्स्ट का रंग लाल करने वाला एस्केप सीक्वेंस इस स्ट्रिंग में है
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // boxrig core को शुरू करना
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // स्ट्रिंग को boxrig को देना और रेंडरिंग के लिए ज़रूरी डेटा पाना
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // मिले हुए डेटा को दिखाना और रंग जाँचना
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // संसाधन रिलीज़ करना
    boxrig_terminal_destroy(terminal);
    return result;
```

यह उदाहरण पढ़ी गई जानकारी को सीधे प्रिंट करता है। boxrig core के साथ टर्मिनल को स्क्रीन पर दिखाने का काम आपका ऐप्लिकेशन करता है। उदाहरण के लिए, जब पता चले कि टेक्स्ट लाल होना चाहिए, तो अपने प्लैटफ़ॉर्म पर उपलब्ध सुविधाओं से उसे लाल रंग में दिखाएँ।

पूरा उदाहरण [boxrig core से टर्मिनल बनाने की गाइड](./docs/hi/step-by-step/step-by-step-core.md) में देखें।

## लाइब्रेरी कैसे चुनें

| लक्ष्य | क्या इस्तेमाल करें |
| --- | --- |
| मौजूदा विंडो में टर्मिनल जोड़ना | boxrig UI और X11, GTK 3/4, नेटिव Wayland या Win32 का घटक |
| माइक्रोकंट्रोलर की स्क्रीन पर टर्मिनल दिखाना | [LovyanGFX के लिए boxrig UI](./docs/hi/platforms/lovyangfx.md)। Arduino IDE, PlatformIO और ESP-IDF में एक ही लाइब्रेरी इस्तेमाल होती है। सुविधाएँ बिल्ड के समय चुन सकते हैं। |
| अपना रेंडरर बनाना | boxrig core और ज़रूरत के मुताबिक साझा UI या रेंडरिंग API |
| शेल या किसी दूसरी प्रोसेस से संचार करना | सेशन के साथ POSIX PTY या Win32 PTY |
| OpenGL या Direct3D 11 इस्तेमाल करना | चुनी हुई तकनीक को सपोर्ट करने वाली रेंडरिंग लाइब्रेरी |

विंडो, इवेंट लूप और दूसरे सिरे से कनेक्शन आपका ऐप्लिकेशन तैयार करता है। हर घटक की भूमिका [बुनियादी अवधारणाओं](./docs/hi/architecture.md) में समझाई गई है। ऑपरेटिंग सिस्टम की ज़रूरतें इस बात पर निर्भर करती हैं कि आप कौन-सी परत इस्तेमाल करते हैं। Windows में PTY के लिए Windows 10 का संस्करण 1809 या उसके बाद का संस्करण चाहिए। विवरण के लिए [समर्थित सुविधाएँ](./docs/hi/compatibility.md) देखें।

Windows ऐप्लिकेशन के साथ कौन-सी फ़ाइलें देनी हैं, यह स्टैटिक लिंकिंग या DLL के इस्तेमाल और चुने हुए ConPTY पर निर्भर करता है। [वितरण की शर्तें](./docs/hi/reference/distribution.md) देखें।

---

## शुरुआत कैसे करें

[शुरुआती गाइड](./docs/hi/getting-started.md) में अपना परिवेश और इस्तेमाल का तरीका चुनें। सोर्स कोड से लाइब्रेरी तैयार करने के लिए [बिल्ड और इंस्टॉलेशन](./docs/hi/building.md) देखें।

अगर आप ऐप्लिकेशन बनाते हुए सीखना चाहते हैं, तो अपने लक्ष्य के मुताबिक गाइड चुनें।

- [boxrig UI से टर्मिनल जोड़ें](./docs/hi/step-by-step/step-by-step-ui.md)
- [boxrig core से टर्मिनल बनाएँ](./docs/hi/step-by-step/step-by-step-core.md)
- [साथ में दिया गया टर्मिनल का उदाहरण चलाएँ](./docs/hi/boxrig_term.md)
- [कंट्रोल सीक्वेंस भेजकर जाँच करें](./docs/hi/boxrig_emitter.md)

## इस्तेमाल की विस्तृत जानकारी

[दस्तावेज़ों की विषय-सूची](./docs/hi/index.md) में टर्मिनल जोड़ने के तरीके, हर सुविधा के लिए गाइड और समर्थित विनिर्देश मिलेंगे। अगर आप पहली बार boxrig इस्तेमाल कर रहे हैं, तो शुरुआती गाइड से शुरू करें और फिर ज़रूरत के मुताबिक अलग-अलग सुविधाओं के पेज पढ़ें।

अपने ऐप्लिकेशन की ज़रूरत के मुताबिक सुविधाएँ चुनकर आप core के कोड का आकार और हर टर्मिनल की मेमोरी खपत बदल सकते हैं। UTF-8 के अलावा किसी और एन्कोडिंग का इस्तेमाल करने वाले कनेक्शन के लिए आप हर टर्मिनल पर अलग कन्वर्टर रजिस्टर कर सकते हैं। [core की सुविधाएँ और आकार](./docs/hi/core-features.md) और [कैरेक्टर एन्कोडिंग कन्वर्टर का इस्तेमाल](./docs/hi/encoding-hooks.md) देखें।

---

## लाइसेंस

boxrig [MIT लाइसेंस](./LICENSE) के तहत उपलब्ध है। साथ में शामिल लाइब्रेरी और वितरण पैकेज की फ़ाइलों पर उनके अपने लाइसेंस लागू होते हैं। [दूसरे पक्षों के लाइसेंस की जानकारी](./packaging/licenses/README_hi.md) देखें।
