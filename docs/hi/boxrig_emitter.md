# नियंत्रण अनुक्रम को आउटपुट करके सत्यापित करें

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · [Español](../es/boxrig_emitter.md) · [Français](../fr/boxrig_emitter.md) · हिन्दी · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · [Português](../pt/boxrig_emitter.md) · [Русский](../ru/boxrig_emitter.md) · [简体中文](../zh-CN/boxrig_emitter.md)

`boxrig_emitter` का उपयोग करके, आप रंग, कर्सर, छवियाँ, कुंजी इनपुट आदि को एक-एक करके आज़मा सकते हैं और टर्मिनल के प्रदर्शन तथा प्रतिक्रिया की जाँच कर सकते हैं। यह जाँच के लिए अक्षर, नियंत्रण अनुक्रम और प्रश्न आउटपुट करने वाला CLI टूल है, जिसे boxrig के अलावा अन्य टर्मिनलों पर भी चलाया जा सकता है। यदि आप प्रदर्शन परिणाम जानना चाहते हैं, तो इस पृष्ठ के छोटे निष्पादन उदाहरण से शुरू करें। यदि आप भेजे गए बाइट अनुक्रम की व्याख्या या समर्थित दायरे की जाँच करना चाहते हैं, तो अंत में दिए गए स्पेसिफिकेशन गाइड पर जाएँ।

## बिल्ड और निष्पादन

Linux संस्करण `make native` और Windows संस्करण `make win32` के साथ बनाया जाता है। यदि केवल टूल हो, तो आप निम्नलिखित आउटपुट को सीधे निर्दिष्ट कर सकते हैं।

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

Windows संस्करण `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` और `i686\boxrig_emitter.exe` हैं। इन्हें उस टर्मिनल के समान ABI होने की आवश्यकता नहीं है जिस पर आप इसे चलाते हैं, लेकिन कृपया वह संस्करण चुनें जो आपके OS पर चल सके।

## प्रारंभिक सत्यापन

नीचे boxrig के X11 टर्मिनल में बैकस्पेस की जाँच करने का एक उदाहरण दिया गया है। आप `ABC` के अंत का C गायब होने और `AB` बचने का परिणाम देख सकते हैं। पहले [बिल्ड गाइड](./building.md#linux-के-लिए-बिल्ड-करना) में `boxrig_term` भी बनाएँ।

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

केस `ABC` आउटपुट करने के बाद, BS और खाली स्थान का उपयोग करके अंतिम C को हटा देता है। `EXPECT` के विवरण और `BEGIN` से `END` तक के प्रदर्शन की तुलना करें, और यह सत्यापित करें कि `AB` बचा रहता है। समाप्ति पर Enter की प्रतीक्षा छोड़ने के लिए `--no-hold` जोड़ें।

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## केस चुनें

नीचे दिया गया कमांड उन मामलों की सूची की जाँच करने, Kitty graphics का विवरण पढ़ने के बाद उन मामलों को चलाने के लिए है। संबंधित टर्मिनल पर इसे चलाने पर, छवि के स्थानांतरण और विन्यास का उपयोग करके प्रदर्शन की जाँच की जा सकती है।

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list` नाम, श्रेणी और इनपुट/आउटपुट प्रकार की सूची बनाता है, और `--describe` अपेक्षित परिणाम तथा क्रियाओं को प्रदर्शित करता है। `-t` के लिए एक नाम निर्दिष्ट किया जाता है। नीचे `boxrig_term` में `kitty-image-static` को प्रदर्शित करने का उदाहरण दिया गया है।

![Kitty graphics का प्रदर्शन उदाहरण](../../images/kitty-image-static.png)

## आउटपुट और प्रतिक्रिया की जाँच करें

आउटपुट हुआ है इस तथ्य और व्यू ने सही ढंग से व्याख्या की है इस परिणाम की अलग-अलग जाँच करें।

`output` वह मामला है जहाँ प्रदर्शन का निरीक्षण किया जाता है, `round-trip` वह मामला है जहाँ टर्मिनल से प्राप्त प्रतिक्रिया पढ़ी जाती है, और `interactive` वह मामला है जहाँ उपयोगकर्ता कुंजियाँ आदि दर्ज करता है। `frontend` आकार बदलना या IME का संयोजनाधीन पाठ आदि ऐसे ऑपरेशन आज़माता है जो केवल नियंत्रण अनुक्रम से नहीं किए जा सकते।

`--no-hold` अंतिम प्रतीक्षा को हटा देता है। यह क्वेरी या संवादात्मक संचालन को स्वयं स्वचालित करने वाला निर्देश नहीं है। केवल आउटपुट को फ़ाइल में सहेजने पर भी टर्मिनल के उत्तर या रेंडरिंग का सत्यापन नहीं किया जा सकता। मौजूदा स्वचालित सत्यापन [tests/test_emitter.c](../../tests/test_emitter.c) में वास्तविक आउटपुट और core के परिणामों की जाँच करता है।

`host-effect` वाले मामले शीर्षक, क्लिपबोर्ड, सूचनाएँ आदि जैसी स्क्रीन के बाहर की स्थितियों से भी संबंधित होते हैं। `clipboard-write` `boxrig clipboard fixture` में सामग्री बदलता है, और `clipboard-read` अनुमति होने पर सामग्री को चाइल्ड प्रोसेस को वापस करता है। संलग्न टर्मिनल से पढ़ना डिफ़ॉल्ट रूप से अस्वीकार कर दिया जाता है। सूचनाओं और बाहरी छवियों के लिए क्रमशः `BOXRIG_ALLOW_NOTIFICATIONS=1` और `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1` आवश्यक हैं।

अनुमतियाँ सेट करने पर भी, यदि कनेक्शन गंतव्य पर वह सुविधा न हो तो यह सफल नहीं होगा। उदाहरण के लिए, नेटिव Wayland के साथ आने वाला टर्मिनल OSC 52 प्रोवाइडर से जुड़ा नहीं है। Windows में ConPTY द्वारा नियंत्रण अनुक्रम का पुनः आउटपुट भी प्रभाव डालता है। कृपया [पर्यावरण-वार समर्थन](./reference/platform-support.md) भी साथ में देखें।

## मामलों की सूची

एक्ज़ीक्यूटेबल फ़ाइल का `--list` वर्तमान सूची है। नीचे उपयोग के अनुसार संकलित सभी मामले दिए गए हैं।

| उपयोग | केस नाम |
| --- | --- |
| संचार | `transport-bytes` |
| अक्षर | `text-ascii`, `text-cjk`, `text-combining`, `text-long-grapheme`, `text-ligatures`, `text-complex-scripts`, `text-bidi`, `text-emoji`, `text-ambiguous-width`, `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| कर्सर, संपादन | `cursor-movement`, `character-editing`, `line-scrolling`, `tab-stops`, `erase-display`, `erase-line`, `selective-erase`, `margins`, `save-restore-soft-reset`, `cursor-style-protection` |
| मोड | `standard-modes`, `private-modes`, `alternate-screen-modes`, `title-stack` |
| सजावट, रंग | `sgr-attributes`, `sgr-ansi-colors`, `sgr-extended-colors`, `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| छवि | `kitty-image-static`, `kitty-image-external`, `kitty-animation-direct`, `kitty-animation-client`, `kitty-animation-loop`, `kitty-animation-compose` |
| प्रश्न | `query-cursor-position`, `query-device-status`, `query-device-attributes`, `query-modes`, `query-decrqss`, `query-colors`, `clipboard-read`, `notification-query`, `query-kitty-graphics`, `query-kitty-keyboard` |
| संवाद इनपुट | `input-key`, `input-application-cursor`, `input-application-keypad`, `input-kitty-keyboard`, `input-paste`, `input-focus`, `input-mouse`, `input-ime-commit` |
| विंडो संचालन | `frontend-resize`, `frontend-scrollback`, `frontend-font-zoom`, `frontend-ime-preedit` |
| असमर्थता से पुनर्प्राप्ति | `safe-no-op`, `unsupported-recovery` |

## संगत विनिर्देशों के लिए मार्गदर्शन

नियंत्रण अनुक्रम और प्रतिक्रिया के मानों के लिए [टर्मिनल अनुक्रम](./reference/terminal-sequences.md), छवि प्रारूप और अधिकतम सीमा के लिए [छवि विनिर्देश](./reference/graphics.md), तथा OS, IME, रेंडरिंग की शर्तों के लिए [पर्यावरण-वार समर्थन](./reference/platform-support.md) देखें।boxrig_term की सेटिंग [संलग्न टर्मिनल](./boxrig_term.md) में है।

[दस्तावेज़ विषय-सूची](./index.md)
