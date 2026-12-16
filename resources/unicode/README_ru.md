# Данные о границах слов в Unicode

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · Русский · [简体中文](./README_zh-CN.md)

`18.0.0/` содержит фиксированные данные для реализации и проверки [стандартных границ слов по UAX #29](https://www.unicode.org/reports/tr29/tr29-49.html). Используется тот же Unicode 18.0.0, что и utf8proc, применяемый в core.

Исходный источник получения следующий

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download` получает исходный файл, сопоставляет его с фиксированным SHA-256, а затем пересоздаёт `src/ui/word_break_data.inc`. Обычное пересоздание использует сохранённый ввод и не подключается к сети. При `--check` проверяются SHA-256 ввода и результата генерации, при этом файл не изменяется.

К данным и сгенерированной таблице применяется лицензия Unicode V3, указанная в `18.0.0/LICENSE.txt`.
