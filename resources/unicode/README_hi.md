# Unicode शब्द सीमा डेटा

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · हिन्दी · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

`18.0.0/` में [UAX #29 की डिफ़ॉल्ट शब्द सीमा](https://www.unicode.org/reports/tr29/tr29-49.html) को लागू और सत्यापित करने के लिए स्थिर डेटा शामिल है। core में उपयोग होने वाले utf8proc के समान ही Unicode 18.0.0 का उपयोग किया जाता है।

मूल प्राप्ति स्रोत निम्नलिखित है।

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download` मूल को प्राप्त करता है, उसे एक निश्चित SHA-256 से मिलाता है, और फिर `src/ui/word_break_data.inc` को पुनः उत्पन्न करता है। सामान्य पुनः उत्पादन सहेजे गए इनपुट का उपयोग करता है और नेटवर्क से कनेक्ट नहीं होता। `--check` में इनपुट का SHA-256 और उत्पादन परिणाम की सत्यापन किया जाता है, और फ़ाइल में कोई परिवर्तन नहीं किया जाता।

डेटा और उत्पन्न तालिका पर `18.0.0/LICENSE.txt` में वर्णित Unicode लाइसेंस V3 लागू होता है।
