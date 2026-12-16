# Validação durante o desenvolvimento

[English](../../en/development/testing.md) · [العربية](../../ar/development/testing.md) · [Español](../../es/development/testing.md) · [Français](../../fr/development/testing.md) · [हिन्दी](../../hi/development/testing.md) · [日本語](../../ja/development/testing.md) · [한국어](../../ko/development/testing.md) · Português · [Русский](../../ru/development/testing.md) · [简体中文](../../zh-CN/development/testing.md)

Para quem modificou o código do boxrig ou exemplos públicos, são explicadas as etapas para verificar os resultados da análise, a exibição na tela, a entrada e o uso a partir do SDK. As funcionalidades do core, a exibição e o manuseio da UI, e a conexão a exemplos de implementação de terminal são verificados em cada teste, respectivamente. Para a implementação de aplicações que utilizam a biblioteca, consulte o [Guia de Compilação](../building.md).

## Preparar o ambiente de teste

Prepare o GCC para C99, o Make, o pacote de desenvolvimento de GUI do Linux, o MinGW para amd64/i686, o Wine, o Node.js e o npm. Para os testes automatizados da GUI, também são necessários ambientes de execução adequados ao caso, como Xvfb, Weston, IBus etc. Para compilar os testes AT-SPI do GTK, prepare um pacote de desenvolvimento que permita obter `atspi-2` e `gobject-2.0` com o `pkg-config`. Para executar os testes AT-SPI e Orca, também são necessários o serviço de acessibilidade do D-Bus, Xvfb, Orca e `xdotool`.
No Ubuntu 24.04, forneça `libatspi2.0-dev`, `libglib2.0-dev`, `at-spi2-core`, `dbus-daemon`, `orca`, `xvfb`, `xauth`, `xdotool`, `util-linux` e `bsdutils`. `dbus-run-session` está incluído em `dbus-daemon`, `setsid` está incluído em `util-linux`, e o `script` que inicia o Orca dentro do terminal está incluído em `bsdutils`.
As dependências específicas de compilação podem ser verificadas em [Compilação e Instalação](../building.md), e as dependências do npm podem ser verificadas em [package.json da ferramenta de geração](../../../tools/codegen/package.json) e [package.json do Win32 P2](../../../tests/p2/win32/package.json).

```sh
npm ci --prefix tools/codegen
npm ci --prefix tests/p2/win32
```

Se os pacotes necessários não estiverem presentes, registre o nome e a extensão em que não é possível executá-los e instale-os. A ausência de ambiente não impedirá o sucesso do teste.

## Testar o procedimento de distribuição sem publicar

O `make test-release` incluído no teste geral requer Bash, Git, jq, zip, unzip e sha256sum. A verificação de tags, a comparação de 12 pontos, o fracasso na distribuição e a reexecução são testados em um repositório temporário. Não são utilizados permissões de escrita no GitHub nem chaves privadas.

Para testar o esboço destinado à integração em dispositivos embarcados com o Arduino CLI e o PlatformIO, execute `make test-arduino-consumers`.

Para os testes do ESP-IDF, utiliza-se o ZIP gerado seguindo o [procedimento de compilação](../building.md#gerar-o-pacote-para-distribuição). Expanda o ZIP em um repositório temporário e verifique se o LovyanGFX também pode ser obtido ao incorporar o boxrig por meio do Git. Ative o ambiente de desenvolvimento do ESP-IDF e execute o seguinte comando.

```sh
archive="artifacts/boxrig-$(npx --yes screw-up format -f -e '{version}')-arduino.zip"
bash tests/check_espidf_consumers.sh "$archive" idf
```

Ao testar com o PlatformIO, substitua o `idf` no final por `pio`. Se substituir por `examples`, será possível compilar os quatro exemplos do ESP-WROVER-KIT no mesmo ZIP.

## Análise estática em C/C++

Os testes gerais incluem análise estática com o Cppcheck. Para usar a mesma versão da CI, execute `sudo apt install cppcheck` no Ubuntu 24.04.

Nas configurações de 64 bits para Linux e Win32, analisa a biblioteca (`src/`) e os exemplos (`examples/`, `docs/ja/step-by-step/`). Se houver erros, avisos ou observações sobre desempenho e portabilidade, o teste falhará.

Se você tiver Make e Cppcheck, poderá executar as mesmas verificações do CI na raiz do repositório.

```sh
make test-cppcheck
```

## Executar o teste completo

Execute na raiz do repositório.

```sh
make -j1 test
```

Como inclui core, UI, renderização, componentes de cada ambiente, SDK, exemplos públicos, ferramentas de geração etc., isso leva tempo. Para os alvos native, também são usados ASan/UBSan, e no Win32 há itens a serem verificados com ambas as ABI no Wine. Para evitar estados compartilhados da GUI e do Wine, use primeiro a execução sequencial.

O teste P2 em um dispositivo Windows real é executado separadamente com `make test-p2-win32` após concluir a [preparação do dispositivo real](#preparar-um-dispositivo-windows-físico).

Em ambientes isolados que não possuem o bus de acessibilidade, `NO_AT_BRIDGE=1 GTK_A11Y=none` só pode ser especificado para testes GTK que não exigem conexão a tecnologias de apoio. `test-gtk3-atspi`, `test-gtk4-atspi`, `test-gtk3-orca` e `test-gtk4-orca` desativam essas variáveis no início da execução e se conectam ao serviço de acessibilidade do D-Bus.

Para verificar apenas o AT-SPI, execute o seguinte. O teste Orca verifica se, além do AT-SPI, o leitor de tela lê o texto principal do terminal em voz alta.

```sh
make test-gtk3-atspi test-gtk4-atspi
make test-gtk3-orca test-gtk4-orca
```

## Executar por função

Durante a correção, reproduza o problema nos testes relacionados e, após a correção, verifique nas mesmas condições. Por fim, execute o teste completo.

| Alvo | Principal target |
| --- | --- |
| Quebra de linha, mapeamento de teclas e codificação de caracteres | `test-terminal-newline`, `test-terminal-key-mapping`, `test-terminal-codec` |
| Ganchos de conversão de codificação de caracteres e SDK de distribuição | `test-encoding-hooks`, `test-encoding-sdk`. Para testes que utilizam conversores externos reais, especifique o código-fonte do elder-terms. [Exemplo de conexão](../encoding-hooks.md#migrar-conexões-existentes) |
| seleção de funcionalidades do core, renderização de células, tamanho do código e do heap, formato de salvamento | `test-core-features`, `test-embedded-log`, `test-checkpoint-builds`. [Condições de medição](../core-features.md#tamanho-do-código-e-uso-de-memória-por-configuração) |
| intermitência e decoração | `test-text-blink`, `test-cursor-style`, `test-selection-style` |
| Plano de fundo e notificações | `test-background-layers`, `test-notification-dispatch`, `test-notification-samples` |
| GTK e IME | `test-ime-clause`, `test-gtk-ime-routing`, `test-gtk-ibus-direct` |
| fcitx 5 | `test-fcitx5`, `test-fcitx5-panels`, `test-fcitx5-auto` |
| fcitx 4 | `test-fcitx4`, `test-fcitx4-panels-core`, `test-fcitx4-panels-gtk`, `test-fcitx4-discovery` |
| Entrada Wayland | `test-wayland-input`, `test-wayland-candidates-startup` |
| Processo de geração durante a compilação | `test-codegen` |
| Sincronização da primeira renderização do Win32 | `test-win32-first-frame-fence`, `test-win32-sample-first-frame-fence` |

As dependências e condições de execução do target são definidas no [Makefile](../../../Makefile). Por favor, faça distinção entre targets que terminam apenas com a compilação do arquivo executável e targets que chegam até a inicialização.

Nos testes do daemon real, são utilizados o Mozc, bem como um servidor D-Bus, um servidor de exibição e um diretório de configurações exclusivos para os testes. Em um ambiente Podman com as versões 4 e 5 separadas, é possível verificar os pacotes incluídos para Debian 13, Ubuntu 24.04 e Ubuntu 26.04. As configurações de IME do host e os dicionários do usuário não são compartilhados.

```sh
bash tests/ime/run_distribution.sh debian13 fcitx5
bash tests/ime/run_distribution.sh debian13 fcitx4
```

Também é possível especificar `ubuntu2404` e `ubuntu2604` como primeiro argumento. O resultado fica em `build/test-results/ime-distributions/`, onde são salvadas a versão em pacote, os logs dos testes de entrada e as imagens e vídeos do terminal anexo. A série 4 é verificada com a versão real 4.2.9.9, e nos testes da série 5 também é confirmada a seleção do serviço compatível com a série 4 e de AUTO.

## Verificar o SDK e os exemplos de uso na documentação

A seguir, há um teste para compilar exemplos de uso a partir do SDK instalado e um teste para extrair e executar o código passo a passo. Verifica-se que o exemplo completo correspondente ao breve trecho do README pode ser utilizado apenas com o cabeçalho público e a biblioteca.

```sh
make test-gtk3-package test-gtk4-package test-wayland-package
make test-opengl-packages test-win32-sdk
make test-simple-ui-guide
```

O teste do SDK cria exemplos de uso a partir de cabeçalhos públicos, bibliotecas e pkg-config instalados em um prefixo temporário. Não é suficiente que ele tenha sido bem-sucedido apenas sob condições em que os cabeçalhos privados da árvore de código-fonte sejam acidentalmente visíveis.

O guia da UI extrai o código presente no Markdown com o extrator existente e realiza até a compilação e a verificação da tela e da entrada. O [extrator](../../../tests/test_ui_guide.c) e o [Makefile do guia](../../ja/step-by-step/Makefile) são os pontos de conexão. Mesmo em alterações apenas no documento, se o código extraído ou as entradas de compilação forem modificados, essa conexão deve ser verificada.

## Verificar GUI, vídeo e dispositivo físico

Os testes de tela são realizados verificando-se a renderização efetiva dos caracteres, cores, imagens, seleções e coordenadas esperados. Ao criar ou alterar uma imagem mestra, certifique-se de que uma pessoa examine a imagem e confirme se ela corresponde ao conteúdo pretendido.

A intermitência, a confirmação e o cancelamento do IME, o deslocamento de sugestões etc. também abrangem o comportamento no sentido temporal. Nos testes de vídeo existentes, verifica-se a ordem e as mudanças dos quadros. Uma única imagem estática não será usada como prova de ausência de piscar ou de confirmação duplicada.

## Verificar a renderização e as entradas/saídas do LovyanGFX

No PC, execute `make test-wrover-lcd test-lovyangfx test-lovyangfx-vt`. Os itens a serem verificados são, na versão Compact, os valores de correspondência de RGB565 de 54 telas e a ordem de rolagem. Na versão VT, os pixels do LCD simulado e as sequências de bytes bidirecionais. Confirme também no dispositivo real a cor real exibida, o processo de transferência e o intervalo de intermitência.

Execute `esp-wrover-kit-boxrig-check` ou [o `lcd` do ESP-IDF](../platforms/lovyangfx.md) no dispositivo de verificação e salve o resultado da leitura de volta a 115,200 bps. Compare os primeiros 54 registros com `tests/lovyangfx/demo.rgb565`. O vídeo do LCD será ajustado para 320×240 pixels, com as quatro bordas da tela alinhadas, a 30 quadros por segundo. O ponto final do vídeo é o período de espera logo após a exibição da 24ª linha. A versão para Arduino repetirá automaticamente, portanto, interrompa-a antes de retornar à tela inicial na próxima iteração.

```sh
ffmpeg -v error -i scroll.mp4 -pix_fmt rgb24 -f rawvideo - | build/wrover-lcd/video-check
```

`lines` do vídeo é o número de vezes em que a numeração da última linha mudou, e `complete` é o número de etapas em que as cores de fundo de todas as linhas necessárias estão dispostas em ordem. Verifique que ambos sejam 24. `split_frames` é o número de quadros em que números adjacentes pareciam ter a mesma cor de fundo. Se for diferente de 0, compare as partes antes e depois do trecho em questão para verificar se a gravação foi feita durante a transferência ou se a exibição permaneceu corrompida até a etapa seguinte.

Em seguida, inicie o [terminal VT versão Wi-Fi](../platforms/wrover-notcurses.md#conectar-via-wi-fi) e especifique o endereço IP exibido como `HOST`. No teste de intermitência, grave os 5 segundos após a execução de `blink.sh`. Será verificado se a intermitência normal e o cursor alternam no mesmo momento, e se apenas a intermitência rápida alterna em intervalos curtos.

```sh
bash tests/lovyangfx/blink.sh "$HOST"
ffmpeg -v error -i blink.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-blink-video
```

Comece o teste de atualização síncrona exibindo o quadrado da esquerda com o `prepare`. Após cerca de 1 segundo do início da gravação, execute o `exercise` e grave por um total de 5 segundos. O quadrado do meio enviado durante a atualização não será visível, e o quadrado da direita aparecerá ao final da atualização. A próxima atualização é um teste em que você interrompe sem enviar o comando de conclusão. Quando o tempo de espera do terminal expirar, você retornará ao quadrado da esquerda.

```sh
bash tests/lovyangfx/sync.sh "$HOST" prepare
bash tests/lovyangfx/sync.sh "$HOST" exercise
ffmpeg -v error -i sync.mp4 -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-sync-video
```

### Verificar o deslocamento e a seleção no histórico de rolagem

Escreva [BoxrigScroll](../platforms/lovyangfx.md#testar-operações-a-partir-do-monitor-serial) com `pio run -e esp-wrover-kit-scroll -t upload`. Após o inicialização, inicie a gravação com as linhas 11 a 25 visíveis. O script a seguir testa o deslocamento no histórico de rolagem, a seleção normal, a seleção retangular, a cópia e o limite máximo de linhas selecionadas. Depois de verificar a resposta do dispositivo real com o primeiro comando, pare a gravação e execute o segundo comando usando um vídeo com os quatro cantos do LCD alinhados.

```sh
bash tests/lovyangfx/scroll.sh /dev/ttyUSB1
ffmpeg -v error -i history.mp4 -vf scale=320:240:flags=area -pix_fmt rgb24 -f rawvideo - | make -s check-wrover-scroll-video
```

Na verificação de vídeo, utiliza-se uma imagem de 30 quadros por segundo e, a cada uma das 14 etapas de exibição, verifica-se o número de linha das 15 linhas totais, a seleção e a barra de rolagem. Em cada etapa, é necessária uma correspondência contínua de 10 quadros ou mais. Somente ao passar para a etapa seguinte é permitida uma exibição em transição de, no máximo, 3 quadros.

## Medir o tempo de entrada e de renderização no ESP-WROVER-KIT

Após concluir a [preparação da mesma placa que a versão Wi-Fi](../platforms/wrover-notcurses.md), utiliza-se o dispositivo com o JP14 e o cartão microSD removidos. Para a reprodução com entradas fixas, não é necessário conectar-se à rede LAN sem fio. No exemplo a seguir, enviam-se 7 tipos de entrada para a placa via USB, e mede-se o tempo de processamento desde o término da recepção até a conclusão da última transferência para o LCD.

```sh
port=/dev/ttyUSB1
bench=tests/performance/wrover
make test-wrover-replay
bash "$bench/cases.sh" build/wrover-cases
pio run -e esp-wrover-kit-profile -t upload --upload-port "$port"
# Após confirmar o READY a 2000000 bps, feche o monitor serial antes da medição.
bash "$bench/measure.sh" "$port" build/wrover-cases/* > build/wrover-runs.txt
awk -f "$bench/report.awk" build/wrover-runs.txt
```

Para adicionar uma demonstração, grave `grid.raw`, `view.raw`, `qrcode.raw`, `box.raw` e `dragon.raw` individualmente no início de cada parte e especifique o diretório de destino como o segundo argumento de `cases.sh`. O limite por item é de 512 KiB.

No `profile`, para o mesmo firmware, quando a medição detalhada está desativada (`off`) e quando está ativada (`on`), esses casos são considerados um conjunto, e as ordens são alternadas. Os 5 conjuntos, excluindo o primeiro, são objeto de agregação. Todos os tempos na tabela são expressos em microssegundos.

| Coluna | Conteúdo |
| --- | --- |
| `median`, `min`, `max` | Mediana, valor mínimo e valor máximo quando a medição detalhada está desativada |
| `on` | Mediana quando a medição detalhada está ativada |
| `paired_delta` | Mediana da diferença entre `on` e `off` para cada par |

Se não desejar incluir medições detalhadas, substitua o nome do ambiente por `esp-wrover-kit-replay`. As linhas com a coluna `mode` igual a `plain` representam os resultados da agregação para 5 execuções, exceto a primeira. Alterar a compilação pode fazer com que o tempo necessário mude mesmo com as medições desativadas. Use o tempo por processo para investigar a causa, e verifique o efeito do ganho de desempenho comparando entre registros `plain` e reproduzindo o mesmo registro na versão normal com Wi-Fi.

### Comparar resultados de medição com entrada fixa

Para o ESP-WROVER-KIT, com 80 dígitos × 30 linhas e escrita no LCD a 40 MHz, comparou-se o estado anterior à alteração (`35da31a`) com o estado posterior à alteração (`3ff8c63`). Como entrada, forneceram-se as mesmas sequências de bytes, em blocos de 4.096 bytes cada. A tabela mostra a mediana de `plain` ao reproduzir o início de cada demonstração. O tempo de transferência via USB não está incluído.

| Entrada | Número de bytes | Antes (ms) | Depois (ms) | Fator de redução |
| --- | ---: | ---: | ---: | ---: |
| `grid` | 242,571 | 358.438 | 302.987 | 15.5% |
| `view` | 231,473 | 581.666 | 409.423 | 29.6% |
| `qrcode` | 204,042 | 674.084 | 601.843 | 10.7% |
| `box` | 239,932 | 505.192 | 452.569 | 10.4% |
| `dragon` | 154,701 | 1,125.119 | 653.434 | 41.9% |
| Soma dos medianos | 1,072,719 | 3,244.499 | 2,420.256 | 25.4% |

Ao realizar medições detalhadas dos mesmos 5 itens, a soma do número de células verificadas durante a renderização diminuiu de 159.146 para 90.507. O número de células enviadas ao LCD é 39.052, e o número de retângulos é 1.724, sem alterações. O tempo de processamento após a análise de entrada, incluindo a atualização das linhas lógicas (`sync`), encurtou-se, em média, de 505,255 ms para 211,534 ms, considerando a soma das medianas.

Subtrair as medições de compilações diferentes pode levar a uma estimativa excessivamente alta da carga do processo de medição. Por exemplo, ao testar o `rules` que desenha linhas e pontos cegos antes da otimização, o `plain` levou 242,767 ms. Na mesma firmware com medições detalhadas, o `off` resultou em 313,285 ms e o `on` em 313,438 ms. A mediana da diferença entre os conjuntos é de 0,159 ms.

### Reproduzir o mesmo registro via Wi-Fi

Na [versão Wi-Fi normal](../platforms/wrover-notcurses.md), reproduziu-se 124.177.974 bytes, que correspondem a todos os 25 trechos do notcurses-demo 3.0.7. O início da medição ocorreu no momento em que o retransmissor foi iniciado no PC. Após a reprodução, consultou-se o estado do terminal e a posição do cursor, e mediu-se o tempo até a recepção da última resposta. Em cada execução, o circuito impresso foi reiniciado, e a ordem de teste foi trocada para cada conjunto. O primeiro conjunto utiliza a versão anterior às alterações.

| Configuração | 1ª vez (s) | 2ª vez (s) | 3ª vez (s) | Mediana (s) | Velocidade efetiva na mediana |
| --- | ---: | ---: | ---: | ---: | ---: |
| Antes da alteração | 398.970 | 399.790 | 399.211 | 399.211 | 311.058 kB/s |
| Depois da alteração | 351.510 | 368.014 | 347.839 | 351.510 | 353.270 kB/s |

Reduziu em 47,701 segundos (11,9%) em relação à mediana, e a velocidade efetiva aumentou 13,6%. A velocidade efetiva é o valor obtido ao dividir o número de bytes de entrada pelo tempo necessário. Inclui comunicação TCP, processamento do terminal e renderização no LCD. A diferença entre o menor e o maior valor após a alteração é de 20,175 segundos, e ainda há variação nas medições que incluem a comunicação.

Em todas as 6 execuções, a resposta de 7.186 bytes durante a reprodução coincidiu com a versão para PC, e o cursor após a reprodução estava na 30ª linha, na primeira coluna. Quando o corpo do demo foi executado após a alteração, todas as 25 partes também foram concluídas. Como a quantidade de dados gerados pelo demo varia a cada execução, utilize o mesmo registro para a comparação de velocidades.

## Preparar um dispositivo Windows físico

Prepare um PC amd64 com Windows 11, bem como a GPU e o monitor a serem usados no teste. Nos testes de tela e entrada, o usuário deve fazer login na console local e desbloquear a área de trabalho. Inicie o agent nessa área de trabalho de diálogo. Para verificar a tela física, não use serviços do Windows nem sessões dedicadas ao RDP.

Use o agent-rover 0.11.0 tanto no controlador quanto no dispositivo real. A seção de conexão padrão é `win11`. [Configuração de dependências do Win32 P2](../../../tests/p2/win32/package.json) Defina o destino de conexão para o `.agent-rover` fora do controle de versão.

```ini
[win11]
windows-test.example.invalid=<access-token>
```

O SDK procura primeiro no diretório de trabalho. Se o arquivo ou a seção necessária não estiver disponível, o SDK consulta o diretório pessoal. Ao executar o P2 com o npm, o diretório de trabalho é `tests/p2/win32/`. Consulte a [documentação oficial do arquivo de conexão do agent-rover](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#接続設定ファイル). A porta padrão é 39397 e as mensagens são transmitidas sem criptografia. Use uma rede local ou VPN que restrinja a origem das conexões. Evite expor o token nos logs e nas gravações de tela. Consulte o [protocolo de comunicação do agent-rover](https://github.com/kekyo/agent-rover/blob/0.11.0/README_ja.md#特徴).

Registra a compilação do SO, a GPU e o driver, a escala da tela, a fonte e o IME a serem usados, e verifica se a janela-alvo está em primeiro plano e qual é o destino real da entrada. Após concluir os preparativos, execute no diretório raiz do repositório.

```sh
make test-p2-win32
```

Se o dispositivo físico estiver em uso, aguardará a conexão. Após o término do corpo de teste, recuperará os processos e a área temporária de sua propriedade, restaurará as telas, o foco, o ponteiro e as configurações alterados, e liberará a conexão. Registre os itens que não puderam ser verificados devido à desconexão ou ao bloqueio da tela, juntamente com o motivo. Registre separadamente os resultados de Wine, do Windows real e do dispositivo físico com GPU.

## Registrar falhas e itens não implementados

No resultado, são mantidos o commit alvo, o comando, o ambiente, o código de saída, o log, PASS/FAIL/SKIP e o motivo. Tanto o primeiro falha quanto a reexecução bem-sucedida são mantidos. Não se considera que o comportamento instável tenha sido eliminado apenas pela reexecução.

Investigamos separadamente os avisos do compilador, os avisos do ambiente em tempo de execução e o diagnóstico esperado com injeção de falhas. Verificamos se a falha decorre de uma alteração no plano ou de um problema na implementação existente ou no ambiente de execução, e, se necessário, retornamos ao plano. Não inferimos o sucesso em serviços externos não conectados ou em sistemas operacionais não utilizados a partir do sucesso de testes que simulam o ambiente.

[Índice de Documentação](../index.md)
