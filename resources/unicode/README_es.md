# Datos de límites de palabras Unicode

[English](./README.md) · [العربية](./README_ar.md) · Español · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

`18.0.0/` contiene datos fijos para implementar y verificar los [límites de palabra predeterminados de UAX #29](https://www.unicode.org/reports/tr29/tr29-49.html). Se utiliza la misma Unicode 18.0.0 que utf8proc en core.

La fuente original es la siguiente.

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download` obtiene el original, lo compara con un SHA-256 fijo y, a continuación, regenera `src/ui/word_break_data.inc`. La regeneración normal utiliza la entrada guardada y no se conecta a la red. Con `--check` se verifica el SHA-256 de la entrada y el resultado generado, pero el archivo no se modifica.

A los datos y a las tablas generadas se les aplica la Licencia Unicode V3 descrita en `18.0.0/LICENSE.txt`.
