# Dados de fronteira de palavras Unicode

[English](./README.md) · [日本語](./README_ja.md)

O `18.0.0/` contém dados fixos para implementar e validar a [fronteira de palavra padrão do UAX #29](https://www.unicode.org/reports/tr29/tr29-49.html). É utilizado o mesmo Unicode 18.0.0 usado pelo utf8proc no core.

A origem de obtenção original é a seguinte.

- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakProperty.txt
- https://www.unicode.org/Public/18.0.0/ucd/auxiliary/WordBreakTest.txt
- https://www.unicode.org/Public/18.0.0/ucd/emoji/emoji-data.txt
- https://www.unicode.org/license.txt

`node tools/unicode/generate-word-break.mjs --download` obtém o original, compara-o com um SHA-256 fixo e, em seguida, regera `src/ui/word_break_data.inc`. A regeneração normal utiliza a entrada salva e não se conecta à rede. Com `--check`, verifica-se o SHA-256 da entrada e o resultado da geração, sem alterar o arquivo.

A Licença Unicode V3, descrita em `18.0.0/LICENSE.txt`, aplica-se aos dados e às tabelas geradas.
