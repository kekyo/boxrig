# Ajustar as funcionalidades e o tamanho do boxrig core

[English](../en/core-features.md) · [العربية](../ar/core-features.md) · [Español](../es/core-features.md) · [Français](../fr/core-features.md) · [हिन्दी](../hi/core-features.md) · [日本語](../ja/core-features.md) · [한국어](../ko/core-features.md) · Português · [Русский](../ru/core-features.md) · [简体中文](../zh-CN/core-features.md)

No boxrig core, é possível selecionar as funcionalidades a serem usadas pelo aplicativo durante a compilação. Por exemplo, em um terminal de área de trabalho, é possível usar a exibição Unicode e telas alternativas, enquanto exclui apenas o processamento de imagens para distribuição. Ao escolher as configurações, compare tanto o tamanho do código e das constantes contidos no arquivo executável quanto a memória a ser alocada para cada terminal.

## Escolher a estrutura a partir das funcionalidades necessárias

A célula é a unidade que mantém os caracteres e os atributos de exibição na tela. A posição do cursor e a troca de tela são especificadas pela sequência de controle VT enviada pelo parceiro de comunicação.

| Uso | Especificação durante a compilação | Comportamento resultante e impacto no tamanho |
| --- | --- | --- |
| terminal interativo | célula Unicode padrão e controle VT estendido | é possível usar tela alternativa, imagens, busca etc. para aplicativos de tela cheia |
| terminal de área de trabalho que lida com texto | `BOXRIG_FEATURE_KITTY_GRAPHICS=0` | mantém a exibição Unicode e a tela alternativa, e remove o processamento de imagens Kitty e a libpng dos alvos de vinculação |
| Ferramenta para pesquisar saída de terminal sem exibi-la na tela | `BOXRIG_FEATURE_TEXT_MONITOR=0`, `BOXRIG_FEATURE_TEXT_RECOGNIZER=0` | Utiliza a busca normal por string e omite o buffer usado para monitoramento e reconhecimento por expressão regular |
| Visualizador de logs que exibe a saída de comandos com cores | `BOXRIG_FEATURE_EXTENDED_VT=0` | Utiliza células Unicode e limita a sequência de controle às opções usadas na exibição de logs, como especificação de cor e exclusão de linha |
| Exibição de log com ASCII e 16 cores | `BOXRIG_FEATURE_COMPACT_CELLS=1` | Utiliza uma única tela sem histórico de rolagem, mantendo 1 célula com 2 bytes |

A célula Unicode mantém o agrupamento de caracteres e a largura de exibição. Na configuração padrão, por exemplo, `e` e o acento agudo combinado (U+0301) ocupam uma única coluna, e `가` do Hangul (U+AC00) ocupa duas colunas. O glifo na tela é obtido pelo lado da renderização a partir da fonte. [Largura de caracteres e fonte](./fonts-and-layout.md)

Os 2 bytes da célula pequena são usados para 1 byte de caractere ASCII e 4 bits cada para a cor de primeiro plano e a cor de fundo. As posições de símbolo Unicode que não podem ser exibidas resultam em uma coluna de `?` por posição. A codificação de caracteres usada no canal de comunicação e o formato de célula são configurações separadas. É possível receber strings multilíngues com o UTF-8 padrão, e é possível registrar um conversor para conexões que usam outra codificação de caracteres.[Conexão do conversor de codificação de caracteres](./encoding-hooks.md)

## Criar um SDK especificando funcionalidades

Este é um exemplo de como criar um SDK estático para um terminal que não lida com imagens. Execute no raiz da árvore de código-fonte. [Preparação para compilar](./building.md)

```sh
make install-core BUILD_DIR=build/text-terminal \
  CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0' PREFIX="$PWD/build/text-sdk"
```

A biblioteca estática e os cabeçalhos serão incluídos em `build/text-sdk`. Se você quiser compilar apenas a biblioteca, execute `make core` com o mesmo `BUILD_DIR` e `CPPFLAGS`.

No `<boxrig/config.h>` da fonte, os valores padrão são definidos com `#ifndef`. Os valores que podem ser usados em `CPPFLAGS` são os literais inteiros `0` e `1`. Como o SDK distribuído inclui o cabeçalho com os valores definidos no momento da compilação, o lado que utiliza o SDK deve usar a biblioteca do mesmo SDK que esse cabeçalho. A verificação de funcionalidades é feita com base nos valores, como em `#if BOXRIG_FEATURE_ENCODING_HOOKS`. Redefinições que entram em conflito com o SDK resultam em erro de compilação. [Cabeçalho de configuração](../../include/boxrig/config.h)

## Definição de Funções e Valores Padrão

Todos os nomes de tabela receberão `BOXRIG_FEATURE_`. A coluna numérica à direita é o valor padrão quando `COMPACT_CELLS=1` é especificado.

| Definição | Célula Unicode | Célula ASCII/16 Cores | Funcionalidades disponíveis com `1` |
| --- | ---: | ---: | --- |
| `COMPACT_CELLS` | 0 | 1 | Tela única sem histórico de rolagem, mantendo ASCII e 16 cores |
| `EXTENDED_VT` | 1 | 0 | Controle VT estendido e solicitações do host, como título |
| `LOG_CURSOR` | 0 | 0 | Adiciona movimento do cursor, alternância de exibição e apagamento da tela à exibição de log. Incluído por padrão no controle VT estendido |
| `ENCODING_HOOKS` | 1 | 1 | Registrar um conversor externo de codificação de caracteres para cada terminal |
| `KITTY_GRAPHICS` | 1 | 0 | Transferência e posicionamento de imagens Kitty. Usa libpng e zlib |
| `TEXT_MONITOR` | 1 | 0 | Monitorar o aparecimento de uma string especificada |
| `TEXT_RECOGNIZER` | 1 | 0 | Reconhecer strings no terminal usando expressão regular |
| `HISTORY_DEFLATE` | 1 | 0 | Comprimir o histórico de rolagem com zlib |
| `CHECKPOINT` | 1 | 0 | Salvar e restaurar o estado do terminal em pontos de verificação que usam zlib |
| `ALT_SCREEN` | 1 | 0 | Reservar uma tela alternativa para aplicativos em tela cheia, separadamente da tela principal |

Na configuração Unicode, é possível selecionar cada funcionalidade individualmente. Por exemplo, mesmo com `HISTORY_DEFLATE=0`, se você especificar o número de linhas para `scrollback_capacity` no momento da geração, será possível manter o histórico de rolagem sem compactação. Mesmo em uma configuração sem monitoramento nem reconhecimento, a busca normal por string permanece ativa. Se você desativar imagens, compactação do histórico de rolagem e pontos de verificação, também deixará de haver dependência do zlib.

Por exemplo, com o seguinte comando, é possível criar um core que mantém os caracteres Unicode, a largura da coluna e o gancho de conversão externo, mas restringe a sequência de controle para uso em logs. É uma das configurações cujas capacidades foram comparadas na tabela da seção seguinte.

```sh
flags='-DBOXRIG_FEATURE_EXTENDED_VT=0 -DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
flags="$flags -DBOXRIG_FEATURE_TEXT_MONITOR=0 -DBOXRIG_FEATURE_TEXT_RECOGNIZER=0"
flags="$flags -DBOXRIG_FEATURE_HISTORY_DEFLATE=0 -DBOXRIG_FEATURE_CHECKPOINT=0"
make core BUILD_DIR=build/unicode-log CPPFLAGS="$flags -DBOXRIG_FEATURE_ALT_SCREEN=0"
```

Em células pequenas, é possível omitir utf8proc, libpng e zlib. Com esta configuração, só podem ser combinados `LOG_CURSOR` e `ENCODING_HOOKS`. Se as extensões VT ou as seis funcionalidades de terminal da tabela acima forem ativadas explicitamente, ocorrerá um erro no cabeçalho de configuração. A API pública da configuração pequena inclui a geração e redimensionamento do terminal, a recepção, a obtenção de células e cursor, e o envio de texto e bytes brutos. Aplicativos que utilizam a UI padrão ou eventos de tecla e colar devem escolher a configuração Unicode. [API pública do terminal](../../include/boxrig/terminal.h)

## Tamanho do código e uso de memória por configuração

A tabela a seguir mostra valores medidos quando um driver em C que lida com o mesmo log foi vinculado estaticamente em Linux x86-64, GCC 13.3.0, `-O2`. Cada terminal foi configurado com 80 colunas × 24 linhas e 0 linhas de histórico de rolagem. O código e os dados somente de leitura correspondem ao tamanho das seções do ELF após o vinculo. A heap representa o número de bytes solicitados durante a alocação imediatamente após a geração do terminal.

| Configuração | Código (`.text`) | Constante (`.rodata`) | Heap Inicial |
| --- | ---: | ---: | ---: |
| terminal Unicode padrão | 435,168 B | 385,492 B | 5,287,962 B |
| terminal Unicode, sem imagens, monitoramento, reconhecimento, compactação do histórico de rolagem, ponto de verificação ou tela alternativa | 131,646 B | 348,724 B | 1,226,544 B |
| mesmo terminal Unicode acima, com a sequência de controle limitada para logs | 123,278 B | 348,340 B | 160,920 B |
| log ASCII, com gancho de conversão | 15,167 B | 872 B | 4,848 B |
| Log em ASCII, sem hook de conversão | 11,614 B | 872 B | 4,768 B |

O uso da heap também varia conforme o número de linhas e colunas da tela. Em 40 colunas × 15 linhas, 600 células em ASCII com 16 cores consomem 1.200 bytes. A heap inicial deste terminal era de 1.984 bytes sem hooks e de 2.064 bytes com hooks. Em aplicativos que abrem vários terminais simultaneamente, é necessário memória para a tela e para o histórico de rolagem para cada terminal. Ao estimar a memória total da aplicação, inclua também os dados de envio e recebimento no pico, os conversores, as fontes, o buffer de renderização e a área de gerenciamento do alocador.
É possível reproduzir a medição com as mesmas condições em `make test-embedded-log`. [Driver usado para medição](../../tests/measure_embedded_core.c)

## Sequência de controle utilizável no log

Em `EXTENDED_VT=0`, são tratados o retorno de carro (CR), o salto de linha (LF), o retrocesso (BS) e o tab horizontal (HT). O texto é quebrado no final da linha e a tela é rolada na parte inferior. O `CSI` de uma tabela é uma sequência de byte ESC (`0x1b`) e `[`.

| Uso | Especificação |
| --- | --- |
| Cor do caractere, Cor de fundo | `CSI … m`. Plano de frente `30–37`, `90–97`, fundo `40–47`, `100–107`. Restaura cada cor ao valor padrão com `39` e `49`, e restaura ambas com `0` |
| Exclusão de linha | `CSI 0 K` do cursor até o final da linha, `CSI 1 K` do início da linha até o cursor, `CSI 2 K` a linha inteira |
| Especificação de posição com `LOG_CURSOR=1` | `CSI n A/B/C/D` para movimento relativo, `CSI n G` para especificação de coluna, `CSI row ; column H/f` para especificação de linha e coluna. Linhas e colunas são contadas a partir de 1 |
| Exibição e exclusão com `LOG_CURSOR=1` | Exibe ou oculta o cursor com `CSI ? 25 h/l`. Exclui do cursor até o final da tela, do início da tela até o cursor e toda a tela com `CSI 0/1/2 J` |

Por exemplo, `"\r\033[32mOK\033[K"` escreve `OK` em verde no início da linha e apaga a exibição antiga que permanece à sua direita. A especificação de título (OSC) e a string de controle de dispositivo (DCS) são ignoradas até o final na exibição de logs. A imagem do Kitty em composição Unicode é outra funcionalidade escolhida com `KITTY_GRAPHICS`. [Sequência de controle manipulada por um terminal comum](./reference/terminal-sequences.md)

## Exibição de log em ASCII e com 16 cores

Este é um exemplo de exibição de logs em série de caracteres alfanuméricos recebidos em UTF-8. Seleciona-se uma célula ASCII de 16 cores e utiliza-se um SDK sem o gancho de conversão externo.

```sh
sdk="$PWD/build/serial-sdk"
flags='-DBOXRIG_FEATURE_COMPACT_CELLS=1 -DBOXRIG_FEATURE_ENCODING_HOOKS=0'
make install-core BUILD_DIR=build/serial CPPFLAGS="$flags" PREFIX="$sdk"
cc -std=c99 -I"$sdk/include" tests/test_embedded_log.c \
  "$sdk/lib/libboxrig.a" -lm -o build/serial/log-demo
build/serial/log-demo
```

O último comando envia o log para o terminal e, em seguida, verifica o retorno de carro, o deslocamento, as cores, o apagamento do final da linha e a faixa de alteração, exibindo `PASS`. [Driver C para envio de log](../../tests/test_embedded_log.c)

### Desenhar a célula que sofreu alterações

Obtém os valores iniciais com `boxrig_terminal_config_default()`, define `columns` e `rows` e gera o terminal. Em células pequenas, defina `scrollback_capacity` como o valor padrão `0`. Passe os bytes recebidos para `boxrig_terminal_feed()`, e, após verificar o número de bytes processados, você pode desenhar a área de alteração na próxima função. Para `paint`, passe a função do lado do aplicativo que desenha caracteres e cor de fundo na posição especificada.

```c
#include <boxrig/terminal.h>

void draw_log(boxrig_terminal *terminal,
    void (*paint)(size_t row, size_t column, const boxrig_cell_view *cell))
{
    boxrig_dirty dirty;
    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        for (size_t i = 0; i < dirty.column_count; ++i) {
            size_t column = dirty.column + i;
            boxrig_cell_view cell;
            if (boxrig_terminal_get_cell(terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK)
                paint(dirty.row, column, &cell);
        }
    }
}
```

Os índices iniciais das linhas e colunas usados na API são 0. Em células pequenas, `cell.text[0]` é um caractere ASCII, e `foreground.index` e `background.index` são códigos de cor de 0 a 15. As áreas em branco apagadas também devem ser repintadas com a cor de fundo. O texto da célula só pode ser consultado até que o terminal seja alterado em seguida.

Ao redimensionar uma tela que utiliza células ASCII de 16 cores, as células sobrepostas no canto superior esquerdo permanecem, e toda a tela passa a ser o alvo da próxima renderização. Para solicitar uma nova renderização de toda a tela a partir do aplicativo, use `boxrig_terminal_invalidate()`. Caso o cursor esteja sobreposto, obtenha sua posição e estado de exibição com `boxrig_terminal_get_cursor()`. Ao usar LovyanGFX em Arduino ou ESP-IDF, a [função `draw()` da boxrig UI](./platforms/lovyangfx.md) é responsável por esse processo de renderização. Caso realize a renderização de forma personalizada usando [LVGL](https://github.com/lvgl/lvgl/) ou similar, prepare um processo equivalente ao `paint` acima.

[índice da documentação](./index.md)
