# Comparação de expressão regular com uma string arbitrária

[English](../en/regex.md) · [العربية](../ar/regex.md) · [Español](../es/regex.md) · [Français](../fr/regex.md) · [हिन्दी](../hi/regex.md) · [日本語](../ja/regex.md) · [한국어](../ko/regex.md) · Português · [Русский](../ru/regex.md) · [简体中文](../zh-CN/regex.md)

`boxrig/regex.h` é uma API para comparar strings UTF-8 sem gerar um terminal ou uma GUI. É utilizada vinculando-se a `libboxrig.a` ou à biblioteca compartilhada `libboxrig.so`. É possível realizar a comparação com a mesma gramática e regras de correspondência do reconhecedor de strings na tela.

## Testar na CLI

O exemplo a seguir é um comando que busca a correspondência mais longa à esquerda a partir da entrada padrão.

```sh
make boxrig-regex
printf 'zaaa' | build/boxrig-regex 'a|aa' 0 1
```

O `match 1 3` do resultado indica a correspondência até imediatamente antes das posições de byte 1 a 3 da entrada. `work` é a quantidade de processamento utilizada na comparação. Ao definir o último argumento como 1, o processamento é retomado em unidades de 1. O valor padrão para a posição de byte de início é 0, e o valor padrão para a quantidade de processamento por vez é 4096. O valor de término é 0 em caso de correspondência, 1 em caso de não correspondência, e 2 em caso de erro na entrada ou no padrão.

Para padrões que contêm NUL, use `--pattern-file FILE`. O NUL presente na entrada também é considerado para a comparação. A capacidade da CLI é de 64 KiB para o padrão e 1 MiB para a entrada. Se ultrapassar esses limites, ocorrerá um erro.

## Usar na API

Crie a configuração de capacidade com `boxrig_regex_limits_default()` e passe o padrão e o comprimento em bytes para `boxrig_regex_compile()`. O resultado da compilação obtido é o `boxrig_regex_program` imutável. Em caso de falha, verifique a causa e a posição com o código de `boxrig_text_regex_diagnostic` e o `pattern_offset`.
O tipo de diagnóstico é comum ao reconhecedor de tela.

Para a comparação, use `boxrig_regex_matcher_create()`. Ao especificar o input, o comprimento em bytes e a posição do byte de início, é possível obter um matcher que valida o input e o copia. A validação e a cópia no momento da criação são operações síncronas que levam um tempo proporcional ao comprimento do input. Para UTF-8 inválido ou posição de início inválida, verifique na posição de erro retornada.

Ao passar um volume de processamento positivo para `boxrig_regex_matcher_resume()`, a comparação avança. Durante `IN_PROGRESS`, o mesmo comparador é retomado. Em `MATCH`, o intervalo de correspondência vai de `start` até pouco antes de `end`, e a posição é em bytes da entrada original. Em `NOT_FOUND`, a comparação foi concluída. Um comparador concluído não pode ser retomado.

Como o verificador mantém a entrada e o resultado da compilação, após sua criação é possível modificar ou liberar a entrada do lado que o chama. A referência do programa do lado que o chama também pode ser liberada com `boxrig_regex_program_destroy()`. Ao manter um programa com vários proprietários, use `boxrig_regex_program_retain()`. É necessário liberar cada referência obtida. As operações de compartilhamento e as alterações no número de referências do mesmo programa devem ser serializadas no lado que o chama.
O próprio verificador é liberado com `boxrig_regex_matcher_destroy()`.

## Gramática e Regras de Concordância

É possível usar literais, `.`, classes de caracteres, grupos, `|`, `?`, `*`, `+`, `{m}`, `{m,n}`, `^`, `$`. Também é possível usar a escape de metacaracteres, `\n`, `\r`, `\t`, `\u{hex}`. `\d`, `\s`, `\w` são classes de caracteres ASCII. Também é compatível com `\p{L}`, que especifica tipos de caracteres Unicode, entre outros. Isso será explicado na seção "Tipos de caracteres Unicode", descrita posteriormente.
Não é compatível com expressões que correspondem a texto vazio, referências retroativas, antecipação e pós-leitura, nem com especificadores de quantidade consecutivos.

Compara os caracteres em unidades escalares Unicode e limita as extremidades de toda a correspondência às fronteiras de grafemas estendidos. Por exemplo, um caractere que combina `a` com um acento agudo combinado não corresponderá apenas a `.`. Se a posição de início estiver no meio de um grafema, a busca será iniciada a partir da próxima fronteira de grafema. Se um byte contínuo UTF-8 for especificado como posição de início, ocorrerá um erro.

`^` e `$` referem-se ao início e ao fim de toda a entrada. Mesmo que a posição de início seja alterada, o significado de "início" não muda. `.` também corresponde a quebras de linha, e não realiza normalização nem conversão entre maiúsculas e minúsculas. Se houver múltiplas correspondências na mesma posição de início, retorna a mais longa.

É possível definir capacidades individuais para o comprimento do padrão, o número de estados, o número de iterações e o comprimento da entrada. O valor 0 não é usado para significar ilimitado. Em padrões fixos, mesmo em caso de não correspondência, o volume total de processamento de comparação é proporcional ao comprimento da entrada. Uma unidade de volume de processamento corresponde à visita a um estado, à transição entre estados ou à verificação da posição de entrada. Na visita a uma classe de caracteres, compara-se o intervalo contido nessa classe. Em classes que incluem tipos de caracteres Unicode, o tipo de caractere é verificado no máximo uma vez por visita, em intervalos de tempo fixos.

## Tipo de caractere Unicode

A categoria geral é uma classificação de caracteres, números, símbolos etc. `\p{category}` corresponde a um único escalar Unicode que pertence a essa categoria. `\P{category}` corresponde a um escalar Unicode que não pertence a essa categoria. O critério de classificação são os dados Unicode do utf8proc incluídos no boxrig. Consulte a [Tabela de categorias gerais do Unicode](https://www.unicode.org/reports/tr44/#General_Category_Values) para as definições das categorias e a [documentação oficial do utf8proc](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html) para a API de classificação.

Os nomes que podem ser usados são os seguintes abreviaturas. A distinção entre maiúsculas e minúsculas é obrigatória, e as aspas onduladas não podem ser omitidas.

| Nome | Significado | Subcategoria |
|---|---|---|
| `L` | Caractere | `Lu`, `Ll`, `Lt`, `Lm`, `Lo` |
| `M` | Símbolo de ligação | `Mn`, `Mc`, `Me` |
| `N` | Número | `Nd`, `Nl`, `No` |
| `P` | Símbolo de separação, como ponto de interrogação | `Pc`, `Pd`, `Ps`, `Pe`, `Pi`, `Pf`, `Po` |
| `S` | Símbolo | `Sm`, `Sc`, `Sk`, `So` |
| `Z` | Separação de espaços em branco, linhas e parágrafos | `Zs`, `Zl`, `Zp` |
| `C` | Caracteres de controle, controle de formatação, privados, não alocados, etc. | `Cc`, `Cf`, `Cs`, `Co`, `Cn` |
| `LC` | Maiúsculas, minúsculas, caracteres de título | Conjunto de `Lu`, `Ll`, `Lt` |

As subcategorias também podem ser especificadas exatamente como estão. Por exemplo, `\p{Lu}` corresponde a letras maiúsculas, e `\p{Nd}` corresponde a dígitos decimais. `Cs` é a classificação de surrogate, mas não corresponde, pois entradas UTF-8 válidas não contêm surrogates. Sistemas de escrita como `\p{Greek}`, atributos que não sejam categorias gerais como `\p{White_Space}`, e nomes longos como `Letter` não são considerados. Nomes não suportados ou problemas com as chaves curvas resultam em `BOXRIG_TEXT_REGEX_INVALID_ESCAPE`, e a posição refere-se à barra invertida no início do escape.

`\p` e `\P` podem ser usados isoladamente ou dentro de `[]`. Cada elemento de uma classe de caracteres é uma união. Por exemplo, `[\P{L}A]` corresponde a "qualquer caractere que não seja uma letra, ou A". `[^\P{L}]` nega esse conjunto, portanto o tipo de caractere alvo é o mesmo que `\p{L}`. Quando um tipo de caractere é usado nos extremos de um intervalo, como em `[a-\p{L}]`, obtém-se `BOXRIG_TEXT_REGEX_INVALID_RANGE`.
Se você quiser incluir um hífen como caractere, coloque-o no início ou no final da classe, ou escape-o.

Na seguinte expressão, é possível obter o nome do host que contém japonês e o esquema anterior a ele.

```sh
printf '前 https://example.みんな/' | build/boxrig-regex --captures '(?<scheme>https?)://(?<host>[\p{L}0-9.-]+)' 0 1
```

A correspondência completa começa no byte 4 da entrada e vai até o byte 29, sem incluí-lo. As posições dos grupos capturados são relativas ao início da correspondência. O grupo `scheme` vai de 0 a 5 e `host` de 8 a 25. A expressão extrai possíveis nomes de host sem verificar se o domínio inteiro é válido.

`\d`, `\s` e `\w` continuam limitados a ASCII. Por exemplo, os dígitos de largura total correspondem a `\p{Nd}`, mas não a `\d`. Além disso, `\p{Zs}` contém espaço de largura total, mas não contém tabulação nem quebra de linha.

As regras de fronteira de grafemas também se aplicam. Em caracteres que combinam `e` com um acento agudo, `e` pertence a `L` e o acento pertence a `M`. Como `\p{L}+` não pode concluir a correspondência inteira no meio de um grafema, ele não corresponde a este caractere. Se você também quiser incluir os sinais de ligação, use `[\p{L}\p{M}]+`.

## Obter captura

`(expression)` cria um grupo de captura numerado e `(?<name>expression)` cria um grupo nomeado. Os grupos são numerados a partir de 1 na ordem de abertura dos parênteses. O número 0 representa a correspondência completa. `(?:expression)` apenas agrupa a expressão, sem atribuir número. Cada nome deve ser uma string ASCII que corresponda a `[A-Za-z_][A-Za-z_0-9]*`. Não se pode repetir um nome.

Se o intervalo de correspondência total for o mesmo, dá-se prioridade à opção da esquerda e à iteração gulosa. Por exemplo, ao corresponder `(a|aa)(a?)` a `aa`, o grupo 1 é `a`. Ao corresponder `(a*)(a*)b` a `aaab`, o grupo 1 torna-se `aaa`. Na iteração vazia, interrompe-se o caminho que visita novamente a mesma posição de entrada e o mesmo estado. Portanto, ao corresponder `(a?)*b` a `aaab`, o grupo 1 é o último `a`. Se for apenas `b`, resulta em string vazia.
Em um grupo iterado, permanece o valor que participou por último. Se o grupo não for percorrido em iterações posteriores, permanece o valor de participação anterior.

Ao chamar `boxrig_regex_matcher_result()` após `MATCH`, é possível obter um resultado imutável. Para obter por número, use `boxrig_regex_result_get_capture()`, e para obter por nome, use `boxrig_regex_result_get_named_capture()`. Se `participated` for false, significa que não houve participação. Se a participação ocorreu com string vazia, o valor será true, e `start` e `end` serão iguais.

A posição da captura é medida em bytes UTF-8, com o início da parte correspondente retornada por `boxrig_regex_result_data()` como 0. O referencial é diferente da posição em relação à entrada inteira retornada pelo comparador. As extremidades da captura são fronteiras escalares Unicode, e também é possível especificar o interior de um grafema. Por exemplo, se `(a)\u{0301}` corresponder a um caractere composto por `a` e um acento agudo ligado, o grupo 1 é o intervalo de bytes `[0, 1)`.

Os resultados podem ser lidos mesmo após liberar o verificador ou o programa. Chame `boxrig_regex_result_destroy()` para cada referência após utilizá-la. Na CLI, ao especificar `--captures` no início, é possível exibir os intervalos por número e os não capturados.

```sh
printf 'zb' | build/boxrig-regex --captures '(?<missing>a)?(a*)b' 0 1
```

## Validar o nome antes de salvar as configurações

Ao chamar `boxrig_regex_program_find_named_group()` em um programa compilado, é possível obter a existência e o número de um nome. Não é necessário preparar entrada, um comparador ou um terminal. Por exemplo, para validar `${path}` em um template no momento do salvamento com configuração, passe o nome `path`.

```c
bool found;
size_t group;
boxrig_status status = boxrig_regex_program_find_named_group(
    program, "path", &found, &group);
```

Se o nome estiver definido, `status` será `BOXRIG_STATUS_OK`, `found` será true e `group` será um número igual ou superior a 1. Se não estiver definido, permanecerá `OK`, `found` será false e `group` será 0. No lado do aplicativo, use esse resultado para rejeitar referências não definidas. É feita distinção entre maiúsculas e minúsculas, e strings vazias ou com caracteres que não seguem a gramática do nome também são tratadas como não definidas. Se houver NULL como argumento, retorna `INVALID_ARGUMENT`. Para destinos que não sejam NULL, retorna false e 0.

O `path` de `(?<path>a)?b` já está definido, mesmo que não participe da comparação. Também é possível pesquisar grupos com o número de iterações definido como 0 usando `{0}`. A referência por número é válida de 0 a `boxrig_regex_program_group_count()`. O número 0 corresponde à correspondência total e não possui nome. Na busca, não há alocação de memória nem recompilação, e nem o conteúdo do programa nem o número de referências são alterados. A serialização, no caso de compartilhamento do mesmo programa, é necessária, assim como em outras APIs.

## Compartilhado com o reconhecedor de tela

Para compartilhar um programa, registre-o com `boxrig_terminal_register_compiled_text_recognizer()`. Como o reconhecedor mantém uma referência ao programa, você pode liberar a referência do lado que o chama após o registro. O tamanho da compilação já está definido no programa. No momento do registro, são utilizados os tamanhos da varredura, do snapshot e do resultado. Mesmo nas APIs de registro existentes que recebem um padrão, a mesma captura está disponível.

O resultado da tela é obtido passando o ID do reconhecedor, `match_id` e `result_set_revision` para `boxrig_terminal_text_recognizer_result()`. Como ele retorna a captura feita no momento do reconhecimento, a comparação não é refeita no momento da obtenção. Após alterações no texto ou no layout, atualização da revisão do resultado ou desativação do reconhecedor, o valor torna-se `STALE`. Resultados obtidos antes disso permanecem válidos mesmo após atualizações ou descarte do terminal.

## Tamanho da captura

É possível limitar o número de grupos com `capture_capacity` e a quantidade de capturas mantidas durante a verificação com `capture_byte_capacity`. Os valores padrão são 32 grupos e 16 MiB, e os valores máximos são 256 grupos e 256 MiB. Mesmo que a entrada fique longa, a quantidade de capturas mantidas durante a verificação não aumenta. Uma expressão que não se encaixe na capacidade resulta em erro de compilação. Cada unidade de carga de processamento também inclui a cópia das informações dos grupos dentro do limite máximo.

O `result_byte_capacity` do reconhecedor de tela limita a soma da sequência de bytes da parte correspondente e das informações de captura para cada conjunto de resultados. O valor padrão é 16 MiB. Como o conjunto atual e o próximo conjunto em varredura existem simultaneamente, são mantidos no máximo dois conjuntos. Se o limite for ultrapassado, é retornado um aviso indicando que os resultados estão incompletos, e os resultados parciais não são disponibilizados. A referência aos resultados obtidos e mantidos pelo aplicativo não está incluída nesse limite. O aplicativo deve gerenciar o momento da liberação e o número de conjuntos a serem mantidos.
