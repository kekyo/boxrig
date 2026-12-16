# 유니코드 단어 경계 데이터

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · 한국어 · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

`18.0.0/`에는 [UAX #29의 기본 단어 경계](https://www.unicode.org/reports/tr29/tr29-49.html)를 구현하고 검증하기 위한 고정 데이터가 포함되어 있습니다. core에서 사용하는 utf8proc와 동일한 Unicode 18.0.0을 사용합니다.

원본의 취득처는 다음과 같습니다.

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download`은 원본을 가져와 고정된 SHA-256과 대조한 후 `src/ui/word_break_data.inc`를 재생성합니다. 일반 재생성은 저장된 입력을 사용하며 네트워크에는 연결하지 않습니다. `--check`에서는 입력의 SHA-256과 생성 결과를 검증하며, 파일은 변경하지 않습니다.

데이터와 생성된 테이블에는 `18.0.0/LICENSE.txt`에 기재된 Unicode License V3가 적용됩니다.
