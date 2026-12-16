# Unicode 单词边界数据

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · 简体中文

`18.0.0/` 中收录了用于实现和验证 [UAX #29 默认词边界](https://www.unicode.org/reports/tr29/tr29-49.html) 的固定数据。使用与 core 中所用的 utf8proc 相同的 Unicode 18.0.0。

原始获取来源如下。

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download` 会获取原始内容，与固定的 SHA-256 进行比对，然后再重新生成 `src/ui/word_break_data.inc`。常规重新生成会使用已保存的输入，且不连接网络。`--check` 会验证输入的 SHA-256 与生成结果，不会修改文件。

数据和生成的表格均适用 `18.0.0/LICENSE.txt` 中载明的 Unicode License V3。
