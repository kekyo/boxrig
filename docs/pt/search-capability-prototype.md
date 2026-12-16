# Avaliação do protótipo de busca e conversão

[English](../en/search-capability-prototype.md) · [العربية](../ar/search-capability-prototype.md) · [Español](../es/search-capability-prototype.md) · [Français](../fr/search-capability-prototype.md) · [हिन्दी](../hi/search-capability-prototype.md) · [日本語](../ja/search-capability-prototype.md) · [한국어](../ko/search-capability-prototype.md) · Português · [Русский](../ru/search-capability-prototype.md) · [简体中文](../zh-CN/search-capability-prototype.md)

Esta página apresenta a avaliação do protótipo que adiciona à pesquisa de texto a conversão entre maiúsculas e minúsculas e a normalização Unicode. Primeiro, apresentamos a decisão sobre a adoção do protótipo. Em seguida, explicamos os motivos, abordando em ordem a conversão, a correspondência com as posições originais, a taxa de processamento e as expressões regulares. Consulte o [guia de texto](./text.md) para conhecer as APIs de pesquisa e reconhecimento disponíveis.

## Objetivo da avaliação e aprovação ou rejeição

Este é um registro que avalia se a conversão entre maiúsculas e minúsculas do Unicode, a normalização e a expressão regular podem ser adicionadas a uma busca com limites de volume de processamento e de uso de memória. A busca de correspondência exata atual utiliza correspondência de bytes do UTF-8 e não possui sinalizadores de case folding ou de normalização.

No protótipo, verificamos a correspondência após a conversão e a restauração para o intervalo de caracteres original. No entanto, como não foram atendidas as condições de interromper e retomar uma única conversão com um volume de processamento inteiro, além de manter a alocação dentro do limite em uma biblioteca externa, não foi adotada a inclusão na busca de correspondência exata.

## Diferença entre funcionalidades de protótipo e funcionalidades públicas

O protótipo está em [search_transform_prototype.c](../../tests/search_transform_prototype.c) e não faz link para a biblioteca do produto. Utiliza utf8proc 2.12.0 e Unicode 18.0.0 fixos, e também testa a conversão de um total de 1.112.064 escalares Unicode.

O reconhecimento de expressões regulares adicionado posteriormente é um recurso público separado. Não se trata de um método que utiliza um NFA com linguagem e volume de processamento limitados para aumentar o flag de busca por correspondência exata. Consulte [Obtenção, seleção e busca de strings](./text.md) para saber como utilizá-lo atualmente.

## Conversão entre maiúsculas e minúsculas e normalização

| Conversão avaliada | Significado | O que não incluir |
| --- | --- | --- |
| dobra de caso padrão | Igualdade de maiúsculas e minúsculas padrão do Unicode | Conversão e normalização específicas da locale |
| NFC | decomposição e composição canônicas | mapeamento de compatibilidade |
| canônico sem caso | dobra de caso padrão e composição canônica | conversão específica da locale |

NFKC, remoção de acentos, `UTF8PROC_IGNORE` não está incluído. Por exemplo, o NFC não trata `①` e `1` como iguais. Com o fold de caso padrão, `İ` se combina com `i` formando um ponto, e não corresponde apenas ao `i` ASCII. O significado e a propriedade são verificados em comparação com a [cabeçalho da versão fixa](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h) e a [API C oficial](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html).

## Correspondência com a posição original dos caracteres

Mantém em dois arrays a fronteira original de caracteres e a fronteira de bytes após a conversão até a mesma posição. Apenas quando tanto o início quanto o fim da correspondência estiverem no mapa de correspondência, retorna o intervalo original.

| string original | string de busca/conversão | resultado |
| --- | --- | --- |
| `Straße` | `STRASSE`, case fold | Coincide. 0 a 7 bytes originais |
| `ß` | `ss`, case fold | Coincide. 0 a 2 bytes originais |
| `ß` | `s`, case fold | Não coincide, pois termina durante a conversão |
| `Cafe`＋U+0301 | `Café`, NFC | Coincide. 0 a 6 bytes originais |
| `E`＋U+0301 | `é`, canonical caseless | Coincide. 0 a 3 bytes originais |

Estes intervalos não incluem o terminal. Para adotá-los no produto, é necessário verificar, com o NormalizationTest em versão Unicode fixa e em toda a fronteira, que o resultado da concatenação das conversões de cada caractere gráfico corresponda à conversão de todo o documento. O sucesso de apenas um exemplo representativo não consolida o contrato público.

## Condições de carga de processamento e memória

Os textos em UTF-8 original e convertido têm limite de 65.536 bytes cada. O grafema passado em uma única conversão ocupa até 4.096 bytes. Há no máximo 65.537 limites de grafema. O uso de memória não ultrapassa `65,537 + 2 × 65,537 × sizeof(size_t)`, ou seja, 1.114.129 bytes em sistemas de 64 bits e 589.833 bytes em sistemas de 32 bits. Em caso de falha, a operação não retorna um objeto parcial.

A saída máxima obtida ao converter todos os scalars individualmente foi de 2→6 bytes para o case fold de U+0390, e de 4→12 bytes para o NFC e o canonical caseless de U+1D160. Este é um resultado medido na versão com dados fixos e não será fixado como limite superior para versões futuras.

`utf8proc_map()` reserva internamente a quantidade necessária e não recebe o allocator do caller nem o hard limit antes da reserva. Também não existe uma API de retomada que retorne o estado intermediário de um único processamento. Devido a esta [condição da API pública](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h), não é possível implementar o mesmo contrato de volume de processamento e de reserva da busca atual.

Caso seja necessário reconsiderar, projetamos primeiro a conversão escalar, a ordenação canônica, o cursor que permite retomar a composição em unidades inteiras, o storage de capacidade fixa de propriedade do caller e o tratamento das fronteiras originais. Não se trata de uma alteração que basta adicionar apenas o resultado da conversão da string.

## expressão regular

O [regexec](https://pubs.opengroup.org/onlinepubs/9799919799/functions/regexec.html) do POSIX não foi adotado porque a API padrão não possui sujeito com comprimento, nem interrupção e retomada, nem limites para pilha/heap e para a carga de processamento, e também não permite uma implementação comum com o Win32.

[PCRE2](https://www.pcre.org/current/doc/html/pcre2api.html) possui subject com comprimento, limites de match, depth e heap, e interrupção por callout. No entanto, em vez de um cursor que continue a partir do estado interrompido, a busca é reiniciada em uma nova chamada. No JIT, o significado dos limites também muda. O método de passar uma cópia com limite do texto completo não corresponde à condição de busca que evita a cópia de todo o histórico de rolagem.

A funcionalidade de reconhecimento atual utiliza o Thompson NFA exclusivo do boxrig. São expostos os limites de state, volume de processamento, linhas lógicas, resultados e snapshot, bem como o evento pull. Não foram adicionadas busca regex interativa com retrocesso e quebra de linha, captura, backreference, lookaround, normalização e case folding.

## Método de revalidação e fonte

`make test` inclui funcionalidades de protótipo, garantia e verificação de todos os scalares. As conexões individuais podem ser verificadas no [Makefile](../../Makefile) e nos [testes de protótipo](../../tests/test_search_transform_prototype.c). Não é necessário vincular o protótipo ao ambiente de produção para testá-lo.

Consulte as [restrições do PCRE2](https://www.pcre.org/current/doc/html/pcre2limits.html) e os [limites de build e de recursos](https://www.pcre.org/current/doc/html/pcre2build.html) para as condições externas de expressões regulares, e consulte a [medição do processamento de caracteres](./text-workload-measurements.md) para a carga de processamento do reconhecedor adotado.

[Índice de Documentação](./index.md)
