# بيانات حدود الكلمات في Unicode

[English](./README.md) · العربية · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

يحتوي `18.0.0/` على بيانات ثابتة لتنفيذ والتحقق من [حدود الكلمات الافتراضية لـ UAX #29](https://www.unicode.org/reports/tr29/tr29-49.html). يتم استخدام Unicode 18.0.0 نفسه المستخدم في utf8proc في core.

مصدر النص الأصلي هو كما يلي

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

يحصل `node tools/unicode/generate-word-break.mjs --download` على النص الأصلي، ويقارنه بـ SHA-256 ثابت، ثم يعيد إنشاء `src/ui/word_break_data.inc`. يستخدم إعادة الإنشاء العادية المدخلات المحفوظة، ولا يتصل بالشبكة. في وضع `--check`، يتحقق من SHA-256 للمدخلات ونتائج الإنشاء، ولا يعدل الملف.

تنطبق رخصة Unicode V3 الموضحة في `18.0.0/LICENSE.txt` على البيانات والجدول المُنشأ.
