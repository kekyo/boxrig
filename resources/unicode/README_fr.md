# Données de délimitation des mots Unicode

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · Français · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · [Português](./README_pt.md) · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

`18.0.0/` contient des données fixes permettant d'implémenter et de valider les [frontières de mots par défaut de UAX #29](https://www.unicode.org/reports/tr29/tr29-49.html). Il utilise la même Unicode 18.0.0 que utf8proc utilisée dans core.

L'endroit d'origine d'obtention est le suivant.

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download` récupère l'original, le compare avec un SHA-256 fixe, puis regénère `src/ui/word_break_data.inc`. La régénération normale utilise les entrées déjà sauvegardées et ne se connecte pas au réseau. Avec `--check`, il vérifie le SHA-256 des entrées et le résultat de la génération, sans modifier le fichier.

La licence Unicode V3 décrite dans `18.0.0/LICENSE.txt` s'applique aux données et aux tableaux générés.
