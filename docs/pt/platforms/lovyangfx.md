# Exibir o terminal do boxrig na tela do LovyanGFX

[English](../../en/platforms/lovyangfx.md) · [العربية](../../ar/platforms/lovyangfx.md) · [Español](../../es/platforms/lovyangfx.md) · [Français](../../fr/platforms/lovyangfx.md) · [हिन्दी](../../hi/platforms/lovyangfx.md) · [日本語](../../ja/platforms/lovyangfx.md) · [한국어](../../ko/platforms/lovyangfx.md) · Português · [Русский](../../ru/platforms/lovyangfx.md) · [简体中文](../../zh-CN/platforms/lovyangfx.md)

A boxrig UI exibe o terminal na tela do [LovyanGFX](https://github.com/lovyan03/LovyanGFX/tree/1.3.1) inicializada pela aplicação. É possível usar a mesma API de renderização no Arduino e no ESP-IDF. Para a exibição de logs, selecione a versão Compact. Para terminais que se comunicam bidirecionalmente com a aplicação, selecione a versão VT.

| Uso | Versão Compacta | Versão VT |
| --- | --- | --- |
| Exibição | ASCII imprimível, 16 cores | UTF-8, 256 cores e especificação RGB, decoração de caracteres, tela alternativa |
| Célula padrão | 8×13 pixels | 4×8 pixels. Pode ser alterado na inicialização |
| No caso de 320×240 pixels | 40 caracteres × 18 linhas. Os 6 pixels da parte inferior estão fora da área de exibição | 80 caracteres × 30 linhas |
| Entrada/Saída | Escrita de logs, controle de cursor, exclusão | Resposta do terminal, teclas, colar, foco, mouse |
| Configuração para Arduino | Valor padrão | `BOXRIG_VT=1` |
| Exemplo de esboço | `BoxrigWrover` | `BoxrigVT`, [`BoxrigScroll`](#testar-operações-a-partir-do-monitor-serial), `BoxrigGraphics` |

Em qualquer configuração, usa-se `#include <boxrig.h>`. Como o código-fonte é compilado junto com o esboço, é possível escolher funcionalidades para cada projeto usando a mesma biblioteca. Se usar [Kitty graphics](#exibir-imagem-na-versão-vt), ative tanto o VT quanto o processamento de imagens.

A versão Compacta exibe cada posição de caractere que não seja ASCII como `?`. A versão VT interpreta a largura de caracteres compostos e caracteres de largura completa. Os glifos presentes na fonte interna são ASCII, linhas, blocos e padrões em braile. Os glifos necessários podem ser adicionados a partir do aplicativo.

## Preparar a tela

Como destino de renderização, passe um dispositivo no qual seja possível usar `lgfx::LGFXBase` ou uma tela de memória já criada (`LGFX_Sprite`). Configure fiação, painéis, velocidade de comunicação, rotação e retroiluminação de acordo com o [exemplo de configuração do LovyanGFX](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/examples/HowToUse/2_user_setting/2_user_setting.ino). A inicialização e a vida útil da tela são gerenciadas pelo aplicativo.

O `WroverKit.h` de exemplo é exclusivo para o ESP-WROVER-KIT usado nos testes em hardware real. Este placa [teve sua produção encerrada](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). O boxrig não recomenda a compra de um modelo específico. No seu modelo, substitua o processo de inicialização da tela.

No dispositivo de verificação, o GPIO21, usado para alternar entre os dados do LCD e os comandos, é [compartilhado com o terminal de detecção do microSD](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html). Por favor, inicie o sistema após remover o cartão. Se o GPIO21 estiver em LOW no momento da inicialização, o exemplo interromperá a inicialização.

## Executar o exemplo no Arduino IDE

1. Prepare o ambiente de desenvolvimento para o board-alvo no gerenciador de boards.
2. Após registrar no gerenciador de bibliotecas, pesquise por `boxrig` e instale-o junto com o LovyanGFX, do qual depende. Se for fazer a inclusão manual, prepare o LovyanGFX 1.3.1 ou posterior, obtenha o `boxrig-<version>-arduino.zip` a partir do [lançamento do boxrig](https://github.com/kekyo/boxrig/releases) e selecione-o em "Sketch" → "Incluir biblioteca" → "Instalar biblioteca em formato.ZIP".
3. A partir de "Arquivo" → "Exemplos de Sketch", abra `BoxrigWrover`, `BoxrigVT` ou `BoxrigGraphics`, verifique as configurações da tela e faça a gravação.
4. Ao ser iniciado, o `BoxrigGraphics` exibe uma paisagem e animações. Nos outros 2 exemplos, o monitor serial é configurado para 115.200 bps, com CR e LF como terminadores de linha, e `Hello boxrig` é enviado. Um caractere aparece na posição do cursor do LCD. Na tela de inicialização do `BoxrigVT`, também são exibidos `é` com um glifo adicionado e `字`.

No ESP32, escreva os argumentos do compilador no `build_opt.h` da mesma pasta do sketch. O Compact não requer configuração. Se for apenas o VT, use a primeira linha. Se também exibir imagens, use ambas as linhas. Cada exemplo de sketch inclui a configuração necessária.

```text
-DBOXRIG_VT=1
-DBOXRIG_KITTY_GRAPHICS=1
```

[No Arduino, como os sketches e as bibliotecas são compilados separadamente](https://docs.arduino.cc/arduino-cli/sketch-build-process/), os `#define` escritos apenas em `.ino` não são transmitidos à biblioteca. Aplicar `build_opt.h` tanto ao C quanto ao C++ é uma funcionalidade do [ambiente de placa da Espressif](https://github.com/espressif/arduino-esp32/blob/3.3.7/platform.txt). Em outros ambientes, forneça o mesmo valor para todo o projeto por meio das configurações do PlatformIO a seguir, entre outras.

## Usar no PlatformIO

No ambiente Arduino, selecione a biblioteca com [`lib_deps`](https://docs.platformio.org/en/latest/projectconf/sections/env/options/library/lib_deps.html) e as funcionalidades com `build_flags`. A seguir, um exemplo de uso de um VT com suporte a imagens após a publicação no PlatformIO Registry. Altere `board` de acordo com a placa-alvo. O PlatformIO também obtém o LovyanGFX.

```ini
[env:console]
platform = espressif32
framework = arduino
board = esp-wrover-kit
monitor_speed = 115200
lib_deps = kekyo/boxrig@^1.0.0
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_KITTY_GRAPHICS=1
```

Se usar o ZIP, salve-o diretamente na raiz do projeto como `boxrig.zip` e altere para `lib_deps = file://boxrig.zip`. No Compact, omita `build_flags`. Em VTs que não usem imagens, especifique apenas `-DBOXRIG_VT=1`. Ao usar o exemplo de esboço, copie o `.ino` e o cabeçalho para `src/` e execute `pio run -e console -t upload`.

## Usar a partir do ESP-IDF

O Arduino não é necessário. No `main/idf_component.yml` do aplicativo, especifique a tag da versão desejada. O [IDF Component Manager](https://docs.espressif.com/projects/idf-component-manager/en/latest/reference/manifest_file.html#component-dependencies) obtém o boxrig e o LovyanGFX 1.3.1, e registra o commit resolvido no `dependencies.lock`.

```yaml
dependencies:
  boxrig:
    git: https://github.com/kekyo/boxrig-artifacts.git
    version: "1.0.0"
```

Se um novo manifesto for adicionado, execute `idf.py reconfigure`. O padrão é Compact. Em `idf.py menuconfig`, em "Component config" → "boxrig", selecione VT e imagens, e execute `idf.py build`. Também é possível especificar em [`sdkconfig.defaults`](https://docs.espressif.com/projects/esp-idf/en/stable/esp32/api-guides/build-system.html#custom-sdkconfig-defaults) antes da primeira compilação.

```ini
CONFIG_BOXRIG_VT=y
CONFIG_BOXRIG_KITTY_GRAPHICS=y
```

No ambiente ESP-IDF do PlatformIO, especifique `src_dir = main` com `[platformio]` e selecione `framework = espidf` no ambiente-alvo. É possível usar o mesmo manifesto e o mesmo arquivo de configuração. Não é necessário adicionar LovyanGFX a `lib_deps`.

Ao executar o seguinte comando diretamente no diretório do repositório, é possível compilar o [projeto PlatformIO](https://docs.platformio.org/en/latest/frameworks/espidf.html) para a máquina de validação. Ao gravar, selecione um único ambiente no qual deseja executar e adicione `-t upload`.

```sh
pio run -d examples/esp_wrover_idf -e lcd
pio run -d examples/esp_wrover_idf -e uart
pio run -d examples/esp_wrover_idf -e wifi
```

O `lcd`, na versão Compact, exibe 54 telas sequencialmente e emite os resultados lidos de volta a 115.200 bps. O `uart` é um terminal VT de 2 Mbps sem controle de fluxo. O `wifi` é um terminal VT que recebe as configurações de conexão via USB e aguarda na porta TCP 8023. Nos dispositivos de verificação, ambos têm o JP14 removido. Consulte o [exemplo do notcurses-demo](https://github.com/kekyo/boxrig/blob/main/docs/ja/platforms/wrover-notcurses.md) para o procedimento de comunicação.

## Criar um terminal

O exemplo a seguir, na versão Compact, deixa os 26 pixels na parte superior da tela para outra exibição. No Arduino, também é possível usar `print()` e `println()` do `Print`.

```cpp
#include <boxrig.h>

static Boxrig logView;

static bool startLog(lgfx::LGFXBase &display)
{
    BoxrigConfig config;
    config.y = 26;
    if (logView.begin(display, config) != BOXRIG_STATUS_OK) return false;
    const uint8_t text[] = "\033[92m[OK]\033[0m Ready\r\n";
    if (logView.write(text, sizeof(text) - 1) != sizeof(text) - 1) return false;
    return logView.draw() == BOXRIG_STATUS_OK;
}
```

O valor de retorno de `write(data, length)` é o número de bytes processados. Mesmo que UTF-8 ou uma sequência de controle sejam divididos em múltiplas escritas, o restante é interpretado. É possível obter o número de caracteres e o número de linhas definidos por `columns()` e `rows()`.

| Itens do `BoxrigConfig` | Valor padrão | Comportamento |
| --- | --- | --- |
| `x`, `y` | 0, 0 | Especifica a distância a partir do canto superior esquerdo da tela após a rotação, em pixels. |
| `columns`, `rows` | 0, 0 | O item 0 utiliza o número de caracteres que cabe na largura ou altura restante. Os pixels fracionários não são substituídos. |
| `dma` | `true` | Realiza a renderização em outro buffer de linha durante a transferência DMA. Se for `false`, realiza a transferência síncrona em um único buffer. |
| `mergeGap` | 0 no Compact e 1 no VT | Especifica o limite máximo de células inalteradas que podem ser incluídas entre as alterações da mesma linha ao enviá-las agrupadas. |
| `cellWidth`, `cellHeight` | 4, 8 | Na versão VT, especifique a largura e a altura de 1 célula em pixels. Ambos devem ser 1 ou mais. |

Por exemplo, ao atualizar a 1ª e a 3ª células, se for `mergeGap = 0`, a transferência ocorre 2 vezes. Se for `mergeGap = 1`, é enviada uma única vez, incluindo a 2ª célula. No caso de adição de glifos e em dimensões de célula que não sejam padrão, como a faixa de alterações é redesenhada linha por linha, o `mergeGap` não é usado.

## Renderização novamente e memória

O `draw()` reflete as alterações na tela e retorna após a conclusão da transferência. Acesse a tela e o terminal na ordem. Quando outro processo desenhar na mesma área, chame `draw()` após `invalidate()`. Para rotacionar a tela ou alterar o tamanho do terminal, libere o terminal com `end()` e crie-o novamente. Ao recriá-lo, o conteúdo exibido retornará ao estado inicial.

| Valor de retorno de `begin()` | Significado |
| --- | --- |
| `BOXRIG_STATUS_OK` | O terminal está disponível. |
| `BOXRIG_STATUS_INVALID_ARGUMENT` | Verifique as especificações da área de exibição, do tamanho da célula e da capacidade. |
| `BOXRIG_STATUS_OUT_OF_MEMORY` | Não há memória suficiente. |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` | O tamanho especificado excede o limite máximo suportado. |
| `BOXRIG_STATUS_BUSY` | Um terminal já foi criado. |

Na versão Compacta de 40 caracteres × 18 linhas, a célula e o cache de renderização têm 1.440 bytes cada. No buffer de linha RGB565, são utilizados caracteres × largura da célula × altura da célula × 2 bytes por item. Na versão Compacta de 40 caracteres, são 8.320 bytes. Na versão VT padrão de 80 caracteres, são 5.120 bytes. Além disso, são necessárias informações de gerenciamento do terminal e a memória do LovyanGFX. Se não houver espaço suficiente na memória, especifique `config.dma = false` ou reduza o número de caracteres.

Na versão VT, é possível ajustar os seguintes limites com `BoxrigConfig::limits`. A quantidade efetivamente alocada varia conforme a entrada.

| Item | Valor padrão | Uso |
| --- | ---: | --- |
| `scrollbackRows` | 0 linhas | histórico de rolagem da tela normal |
| `controlStringBytes` | 4.096 bytes, 5.122 bytes na versão com suporte a imagens | 1 string de controle |
| `outputBytes` | 16.384 bytes | soma das respostas do terminal e dos eventos de entrada |
| `hyperlinkBytes` | 4.096 bytes | soma do destino do link e do identificador |
| `hostItems`, `hostPayloadBytes` | 16 itens, 4.096 bytes | eventos e requisições a serem passados ao aplicativo |
| `clipboardBytes` | 0 bytes | 1 operação com o clipboard |
| `notificationBytes`, `pendingNotifications` | 0 bytes, 0 itens | Dados de 1 notificação e número de notificações pendentes |

O histórico de rolagem, o clipboard e as notificações estão desativados para 0. Configure os dois itens de notificação simultaneamente. Para os demais itens da tabela, especifique valores positivos. Defina o limite de saída como um tamanho capaz de conter uma única resposta ou entrada. Funcionalidades omitidas na compilação para uso embutido, como compactação do histórico e pontos de verificação, não poderão ser usadas mesmo com aumento do espaço.

## Exibir imagem na versão VT

Ao usar [Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/), é possível enviar imagens RGB, RGBA e PNG para o terminal. O sistema suporta o registro e a exibição de imagens, sua exclusão, a ordem de sobreposição, a transparência, o redimensionamento, o recorte, o posicionamento relativo, o posicionamento usando caracteres substitutos Unicode e animações. Utilize o método de envio de dados diretamente para o terminal. Também é suportada a compactação zlib. Transfers que consultam arquivos do host ou memória compartilhada não são permitidos.

A versão integrada `boxrig/examples/BoxrigGraphics` contém um demo independente. Não são necessários fontes externas, cartão SD ou rede. Um marcador azul-claro aparece no canto superior direito, uma paisagem ampliada duas vezes no centro e um retângulo que alterna entre vermelho, verde e azul no canto inferior direito. A exibição no ESP-WROVER-KIT é um demo técnico. A velocidade de reprodução do vídeo depende do volume de transferência e do desempenho do dispositivo.

Se quiser testar a partir do repositório, obtenha as bibliotecas necessárias com o seguinte comando e compile o ambiente em que irá utilizá-las.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics
pio run -e esp-wrover-kit-graphics-wifi
pio run -d examples/esp_wrover_idf -e graphics-wifi
```

No Arduino, especifique `BOXRIG_VT=1` e `BOXRIG_KITTY_GRAPHICS=1`. No ESP-IDF, use `CONFIG_BOXRIG_VT=y` e `CONFIG_BOXRIG_KITTY_GRAPHICS=y`.

Mesmo na versão com suporte a imagens, todos os valores padrão dos 6 itens relacionados a imagens são 0. Nesse estado, não há resposta a consultas de imagem. Para habilitar imagens estáticas, especifique valores positivos para todos os primeiros 4 itens. No exemplo a seguir, cria-se um terminal na tela `display` já inicializada, com o mesmo limite do demo Wi-Fi.

```cpp
static Boxrig vt;
BoxrigConfig config;
config.limits.graphicsStorageBytes = 1024 * 1024;
config.limits.graphicsDecodeBytes = 1024 * 1024;
config.limits.graphicsImages = 8;
config.limits.graphicsPlacements = 16;
const auto status = vt.begin(display, config);
```

| Configuração | Quantidade a limitar |
| --- | --- |
| `graphicsStorageBytes` | Número total de bytes dos pixels RGBA de todas as imagens a serem mantidas |
| `graphicsDecodeBytes` | Número de bytes disponíveis para a decodificação de uma única transferência |
| `graphicsImages` | Número de imagens que podem ser registradas |
| `graphicsPlacements` | Número de posições de imagem. As posições de exibição geradas por caracteres substitutos são contadas separadamente |
| `graphicsAnimationBytes` | Número de bytes para manter quadros adicionais |
| `graphicsFrames` | Número de quadros adicionais |

Se você usar animação, especifique valores positivos também para os últimos 2 itens e [atualize a exibição mesmo na ausência de entrada](#atualizar-a-tela-da-versão-vt). Para o envio de imagens, utiliza-se uma string de controle com no máximo 5.122 bytes no total, somando cabeçalho e dados. Se `controlStringBytes` for menor que esse valor quando a imagem for válida, `begin()` retornará `BOXRIG_STATUS_INVALID_ARGUMENT`.

Para manter uma única imagem de 320×240 pixels, são necessários 300 KiB, independentemente do tamanho do arquivo PNG. O espaço máximo não é reservado de uma só vez no momento da inicialização. Além das imagens registradas, são necessários dados em decodificação, uma área de gerenciamento de disposição e um buffer de renderização. Ao registrar uma disposição virtual que utiliza caracteres substitutos Unicode, nas 80 colunas e 30 linhas da máquina de verificação, são utilizados aproximadamente mais 338 KiB para fins de gerenciamento. Para respostas em caso de exceder o espaço e para a substituição de imagens, consulte [Exibição de imagens no terminal](https://github.com/kekyo/boxrig/blob/main/docs/ja/reference/graphics.md).

## Navegar pelo histórico de rolagem na versão VT e selecionar caracteres

A função de salvar as linhas que deslizaram para cima da tela e exibi-las posteriormente é chamada de retrocesso de rolagem. A exibição do histórico de rolagem e a seleção de caracteres são funcionalidades independentes. Por exemplo, é possível copiar caracteres apenas da tela atual sem salvar o histórico de rolagem.

### Selecionar funcionalidades durante a compilação

| Macro | Valor padrão | Função disponível ao definir como 1 |
| --- | ---: | --- |
| `BOXRIG_LGFX_SCROLLBACK` | 0 | Alteração da posição de exibição do histórico de rolagem e barra de rolagem |
| `BOXRIG_LGFX_SELECTION` | 0 | Seleção normal, seleção retangular, destaque de resultados de busca, cópia em UTF-8 |

No PlatformIO, adicione o seguinte [flag de compilação](https://docs.platformio.org/en/latest/projectconf/sections/env/options/build/build_flags.html) ao ambiente-alvo. Mantenha apenas a linha da funcionalidade que será usada.

```ini
build_flags =
    -DBOXRIG_VT=1
    -DBOXRIG_LGFX_SCROLLBACK=1
    -DBOXRIG_LGFX_SELECTION=1
```

No Arduino IDE para ESP32, escreva a linha que começa com `-D` acima no `build_opt.h`. No ESP-IDF, especifique `CONFIG_BOXRIG_VT=y` e, se necessário, adicione `CONFIG_BOXRIG_LGFX_SCROLLBACK=y` e `CONFIG_BOXRIG_LGFX_SELECTION=y`.

### Definir a capacidade para cada terminal

Na `BoxrigConfig` passada para `begin()`, defina o limite de acordo com a memória disponível. Os valores a seguir são exemplos de configuração para `BoxrigScroll`.

```cpp
BoxrigConfig config;
config.limits.scrollbackRows = 12;
#if BOXRIG_LGFX_SCROLLBACK
config.scrollbarWidth = 4;
#endif
#if BOXRIG_LGFX_SELECTION
config.limits.selectionRows = 8;
config.limits.copyBytes = 256;
#endif
```

| Item | Valor padrão | Limite e funcionamento |
| --- | ---: | --- |
| `limits.scrollbackRows` | 0 | Número de linhas a serem mantidas na tela normal. Se for 0, não serão salvas. O histórico de rolagem do core pode ser configurado mesmo sem incorporar a funcionalidade de exibição |
| `scrollbarWidth` | 0 | Largura a ser reservada à direita da área de texto. Se for 0, a barra de rolagem ficará oculta, com no máximo o tamanho de 1 célula. Ao determinar automaticamente o número de dígitos, essa largura é subtraída primeiro |
| `limits.selectionRows` | 0 | Número de linhas que podem ser selecionadas simultaneamente. Se for 0, o número de linhas na tela será o limite máximo. As linhas que ultrapassarem a tela são contadas separadamente |
| `limits.copyBytes` | 4.096 | Número de bytes do resultado da cópia, incluindo quebras de linha. Se for 0, a cópia será desativada |

A área de gerenciamento necessária ao ampliar uma seleção é o número máximo de linhas selecionadas × `sizeof(boxrig_text_snapshot_row_range)`. Ao desfazer a seleção, essa área é liberada. Para a cópia, é necessária memória adicional para armazenar a string e as informações de posição. Se o número de linhas ou o número de bytes exceder o limite, será retornado `BOXRIG_STATUS_LIMIT_EXCEEDED`. A seleção original permanece, e a cópia parcial não é retornada.

### Alterar a posição de exibição e a seleção

O `vt` na tabela a seguir é um terminal inicializado.

| Ação | Chamada |
| --- | --- |
| Mover uma linha para cima ou para baixo | `vt.scrollBy(1)`, `vt.scrollBy(-1)` |
| Mover até a linha mais antiga mantida | `vt.scrollTo(vt.historyRows())` |
| Voltar à saída mais recente | `vt.scrollTo(0)` |
| Obter o número de linhas retrocedidas a partir da exibição mais recente | `vt.scrollOffset()` |

Na tela alternativa, não é possível navegar pelo histórico de rolagem. Mesmo enquanto o histórico de rolagem está sendo exibido, o terminal processa as entradas e responde com a posição mais recente do cursor.

Comece a seleção com `vt.beginSelection(row, column)` e mova o ponto final com `vt.extendSelection(row, column)`. A origem de linha e coluna é o canto superior esquerdo da tela atual (linha 0, coluna 0). Os caracteres do ponto inicial e do ponto final também são incluídos na seleção. Para caracteres de largura total, ao tocar em qualquer uma das colunas, todo o caractere é selecionado. Para seleção retangular, defina o terceiro argumento de `beginSelection` como `true`. Também é possível mover para o histórico de rolagem e, em seguida, especificar o ponto final.

Ao passar o `boxrig_text_search_result` obtido na busca por string do core para `vt.selectMatch(result)`, a faixa de correspondência é selecionada. A posição de exibição não muda. É possível desfazer com `vt.clearSelection()`. Se a posição de exibição ou a seleção for alterada, chame `vt.draw()`. A seleção é desfeita quando o conteúdo da linha selecionada mudar, quando ela for removida do histórico de rolagem, ou quando a tela normal e a tela alternativa forem trocadas.

A string obtida com `vt.copySelection(&copy)` permanece válida mesmo após a desseleção. Na seleção normal, o quebra de linha automática é concatenado. Na seleção retangular, os espaços são preservados e cada linha é separada por LF. O aplicativo pode escolher o destino da cópia. O exemplo a seguir é o código para saída serial.

```cpp
boxrig_text_snapshot *copy = nullptr;
if (vt.copySelection(&copy) == BOXRIG_STATUS_OK) {
    size_t length;
    const auto *bytes = boxrig_text_snapshot_data(copy, &length);
    if (length) Serial.write(bytes, length);
    boxrig_text_snapshot_destroy(copy);
}
```

### Testar operações a partir do monitor serial

Abra o `BoxrigScroll` com ambas as funcionalidades ativadas. Nas configurações para o dispositivo de verificação do repositório, você pode escrever com `pio run -e esp-wrover-kit-scroll -t upload`. Defina o monitor serial para 115,200 bps e envie `h`, `r` e `c` nessa ordem. No dispositivo de verificação, ele retornará ao início, selecionará em formato retangular as linhas com números `02`, `03` e `04` e as exibirá divididas em 3 linhas.

Use `u` e `d` para mover uma linha de cada vez, e `l` para voltar à saída mais recente. `s` é a seleção normal, `r` é a seleção retangular, `e` estende a seleção até a 4ª linha da exibição atual, `c` é copiar e `x` é desfazer.

## Atualizar a tela da versão VT

Para `advanceTime(ms)`, passe milissegundos que aumentem monotonicamente a partir de um ponto de partida, como no início da execução. Mesmo quando não houver entrada, se `nextDeadline(deadline)` retornar `true`, chame `advanceTime(ms, &redraw)` nesse momento. Se `redraw` for verdadeiro, atualize a exibição com `draw()`. O processo de passagem do tempo pode ser incorporado ao loop de eventos da aplicação.

- A intermitência normal dos caracteres e do cursor intermitente ocorre a cada 500 milissegundos, enquanto a intermitência rápida alterna a exibição a cada 150 milissegundos. Durante a atualização síncrona, a renderização é suspensa e retomada após um comando de término ou ao expirar o prazo.
- Suporta cor claro, negrito, itálico, invertido, oculto, sublinhado riscado e sublinhado colorido. O sublinhado pode ser simples, duplo, ondulado, pontilhado ou tracejado. O cursor pode ser escolhido entre bloco, sublinhado e barra vertical.
- Em uma largura de 4 pixels, a espessura da linha ou a largura fracionária é aproximada. Por exemplo, para o `▕` que preenche um oitavo da extremidade direita, é usado 1 pixel. Durante a transferência para o LCD, as cores são convertidas para 5 bits de vermelho, 6 bits de verde e 5 bits de azul.

### Adicionar glifo

O `BoxrigVT/SampleGlyphs.h` contém exemplos de desenho do `e` com acento agudo ligado, do `é` e do `字` com largura de dois dígitos. Por favor, especifique o `config.glyph = sample_glyph` antes do `begin()`. Se necessário, passe os dados da aplicação para o `glyphContext` e mantenha-os válidos até o `end()`.

Para a função, são passados pela `boxrig_render_cell` uma coluna UTF-8 que contém caracteres de ligação, o número de bytes, o número de caracteres ocupados e os atributos dos caracteres. A disposição dos pixels é em linhas, partindo do canto superior esquerdo, com 1 byte por pixel. A largura é largura da célula × número de caracteres. Entre as áreas inicializadas com zero pela UI, ele define os pixels dos caracteres como 1 e retorna `true`. Se retornar `false`, ele desenha a posição do caractere de sinalização no início da string passada com a fonte interna. Se o caractere não estiver incluído, substitui-o por `?`. Mesmo que o glifo interno seja ampliado ou reduzido para se ajustar às dimensões da célula, o número de caracteres ocupados não muda.

A string e a área de pixels só podem ser acessadas durante a execução da função. A liberação é realizada pela UI. Não altere o terminal a partir dentro da função.

### Enviar resposta e entrada do terminal

`drainOutput(stream)` envia as respostas e entradas do terminal na ordem em que ocorrem. `stream.write(data, length)` deve retornar o número de bytes que puderam ser enviados. Se for 0, retorna `BOXRIG_STATUS_WOULD_BLOCK` deixando os dados não enviados. A função é chamada novamente quando o envio se tornar possível. Mesmo que `write()` processe apenas parte dos dados recebidos, envie a saída e, em seguida, passe apenas a parte não processada.

O dispositivo de entrada é inicializado no lado da aplicação. As seguintes operações podem ser testadas mesmo sem um dispositivo. `vt` é um `Boxrig` já inicializado. Para a entrada de teclas, utiliza-se o formato padrão escolhido pelo destino de conexão ou o formato do teclado Kitty.

```cpp
boxrig_key_event key{};
key.key = BOXRIG_KEY_UP;
vt.sendKey(key);
vt.sendPaste({BOXRIG_PASTE_BEGIN, nullptr, 0});
vt.sendPaste({BOXRIG_PASTE_CHUNK, "hello", 5});
vt.sendPaste({BOXRIG_PASTE_END, nullptr, 0});
vt.sendFocus(true);

boxrig_mouse_event tap{};
tap.button = BOXRIG_MOUSE_BUTTON_LEFT;
vt.sendPointer(12, 24, tap);
tap.action = BOXRIG_MOUSE_RELEASE;
vt.sendPointer(12, 24, tap);
```

Durante o envio real, verifique cada valor de retorno e, se for `BOXRIG_STATUS_WOULD_BLOCK`, envie a saída e, em seguida, tente novamente a mesma operação. Separe cada fragmento colado por limites de caracteres UTF-8. As reportagens de foco e do mouse exigem uma solicitação do destino da conexão.

A função `sendPointer()` subtrai a posição de início da exibição das coordenadas de pixel após a rotação e divide pelo tamanho da célula para obter a coluna e a linha. Se estiver fora do intervalo, retorna `BOXRIG_STATUS_INVALID_ARGUMENT`. Se as coordenadas de pixel e de célula dentro do terminal já forem conhecidas, passe-as para `sendMouse()`.

### Recebendo eventos na aplicação

Ao especificar uma função para `config.hostObserver`, o `drainOutput()` notifica solicitações de alteração de campainha, título, diretório de trabalho, tamanho da tela, entre outras. Ao passar a seguinte configuração para `begin()`, é possível registrar o número de campainhas, o número de bytes do título e do diretório de trabalho, e o tamanho da tela solicitado.

```cpp
struct Observed {
    unsigned bells = 0;
    size_t titleBytes = 0;
    size_t directoryBytes = 0;
    boxrig_grid_size_request requested{};
};
static Observed state;
BoxrigConfig config;
config.hostContext = &state;
config.hostObserver = [](void *context, const boxrig_host_item &item) {
    auto &seen = *static_cast<Observed *>(context);
    switch (item.type) {
    case BOXRIG_HOST_ITEM_BELL: ++seen.bells; break;
    case BOXRIG_HOST_ITEM_TITLE: seen.titleBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_WORKING_DIRECTORY: seen.directoryBytes = item.payload_length; break;
    case BOXRIG_HOST_ITEM_GRID_RESIZE: seen.requested = item.grid_resize; break;
    default: break;
    }
};
```

Passe em `hostContext` dados que continuem acessíveis até a chamada a `end()`. O título (OSC 0, 1, 2) e o diretório de trabalho (OSC 7) ocupam `item.payload_length` bytes a partir de `item.payload`. Durante a chamada, copie a parte da notificação de que precisar. Não altere o terminal. Se `request_id` for 0, não é preciso responder. Para as solicitações com identificador diferente de 0, a UI conclui a solicitação com `BOXRIG_HOST_REQUEST_UNAVAILABLE`, independentemente de haver uma função registrada. A UI não redimensiona a tela nem manipula a área de transferência automaticamente.

O destino do link pode ser verificado com `hyperlink_uri` e `hyperlink_uri_length` de `boxrig_cell_view`, obtidos em `boxrig_terminal_get_cell(vt.terminal(), row, column, &cell)`. A UI não abre o link. Deixe a UI cuidar da destrução, da alteração de tamanho e da extração do intervalo alterado do core referenciado por `terminal()`.

## Ambiente verificado

O que foi verificado em hardware foi o ESP-WROVER-KIT equipado com ILI9341. Utilizamos LovyanGFX 1.3.1, bem como Arduino ESP32 2.0.17 ou ESP-IDF 6.0. De acordo com as [configurações do LovyanGFX](https://github.com/lovyan03/LovyanGFX/blob/1.3.1/src/lgfx/v1_autodetect/LGFX_AutoDetect_ESP32_all.hpp#L3013-L3039), a escrita no LCD é feita a 40 MHz e a leitura a 20 MHz. Essa configuração excede as condições de operação do SPI de 4 fios descritas na [seção 18.3.4 da especificação do ILI9341](https://cdn-shop.adafruit.com/datasheets/ILI9341.pdf#page=243). A 80 MHz, havia erros na tela lida.

No dispositivo de verificação, confirmamos que, mesmo com um `LGFX_Sprite` de 55×91 pixels, os pixels fora da faixa especificada não mudam. No ESP32-S3 e no ESP8266, verificamos apenas a compilação de sketches que utilizam a tela de memória na versão Compact. A exibição em outros modelos e a possibilidade de uso de DMA devem ser verificadas conforme a configuração de cada modelo.

O boxrig está sob a licença MIT. O glifo de 8×13 pixels deriva do [X11 Misc Fixed em domínio público](https://github.com/olikraus/Ucglib_Arduino/blob/1.5.2/src/clib/ucg_pixel_font_data.c#L9237-L9243). A versão integrada inclui [utf8proc](https://github.com/JuliaStrings/utf8proc), [libpng](https://github.com/pnggroup/libpng) e [zlib](https://github.com/madler/zlib), juntamente com suas respectivas licenças.
