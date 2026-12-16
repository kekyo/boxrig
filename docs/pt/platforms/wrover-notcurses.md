# Exibir o notcurses-demo no ESP-WROVER-KIT

[English](../../en/platforms/wrover-notcurses.md) · [العربية](../../ar/platforms/wrover-notcurses.md) · [Español](../../es/platforms/wrover-notcurses.md) · [Français](../../fr/platforms/wrover-notcurses.md) · [हिन्दी](../../hi/platforms/wrover-notcurses.md) · [日本語](../../ja/platforms/wrover-notcurses.md) · [한국어](../../ko/platforms/wrover-notcurses.md) · Português · [Русский](../../ru/platforms/wrover-notcurses.md) · [简体中文](../../zh-CN/platforms/wrover-notcurses.md)

Execute [notcurses-demo](https://github.com/dankamongmen/notcurses/blob/v3.0.7/doc/man/man1/notcurses-demo.1.md) no Linux, e você poderá exibir na LCD do ESP-WROVER-KIT via USB serial ou Wi-Fi. O programa de retransmissão no PC inicia o demo em um terminal pseudo (PTY) e envia diretamente ao ESP32 a sequência de bytes lida a partir do PTY. É o boxrig no ESP32 que interpreta os caracteres e comandos de controle e realiza a renderização na LCD. Quando o demo consulta as funcionalidades do terminal e a posição do cursor, a resposta do ESP32 é devolvida diretamente ao PTY.

Para a retenção de caracteres e o controle do terminal, são utilizadas células Unicode e controle VT comuns à versão para PC. A exibição é de 4×8 pixels por caractere, com 80 colunas e 30 linhas. Suporta alternância entre tela normal e tela alternativa, atualização síncrona, 256 cores e especificação RGB. As cores do LCD são vermelho com 5 bits, verde com 6 bits e azul com 5 bits.

Neste exemplo, usamos a versão VT da [boxrig UI para LovyanGFX](./lovyangfx.md). O ESP-WROVER-KIT usado nos testes no dispositivo real é um [produto descontinuado](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/eol/eol-boards.html). Ao usá-lo em outros modelos, altere o processo de inicialização da tela e o cabeamento, e verifique a capacidade de memória. Para terminais de log compactos, também há uma versão Compact de 8×13 pixels.

## Comparar a imagem do dispositivo real no YouTube

Executei `notcurses-demo`, incluído no pacote padrão do Ubuntu, sem argumentos, e capturei a tela do ESP-WROVER-KIT conectado via Wi-Fi. É possível comparar como a exibição da mesma cena muda com e sem a funcionalidade de enviar imagens para o terminal (Kitty graphics).

| Com Kitty graphics | Sem Kitty graphics |
| --- | --- |
| [![Reproduzir o demo desenhado com imagens e caracteres no YouTube](https://i.ytimg.com/vi/sW5of4ly_M8/mqdefault.jpg)](https://youtu.be/sW5of4ly_M8) | [![Reproduzir o demo desenhado apenas com células de caracteres no YouTube](https://i.ytimg.com/vi/QqDR9FsX1C8/mqdefault.jpg)](https://youtu.be/QqDR9FsX1C8) |

## Preparar

Utilizaremos o ESP-WROVER-KIT equipado com PSRAM e ILI9341. Como os terminais de detecção do LCD e do microSD [compartilham o GPIO21](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html), retire o cartão.

Prepare o Linux com PlatformIO, GNU Make, o compilador C e notcurses-demo. No Ubuntu, o demo está incluído em `notcurses-bin`. Feche o monitor serial e execute o seguinte comando na raiz do repositório. O nome da porta pode ser verificado em `pio device list`. Em um FTDI de dupla porta, selecione o lado UART.

```sh
port=/dev/ttyUSB1
relay=build/examples/wrover-relay
git submodule update --init deps/utf8proc
make example-wrover-relay
```

O programa de retransmissão não adiciona cabeçalhos nem confirmações de recebimento. Também transfere inalterados os caracteres de controle que indicam a retomada e a interrupção da transmissão (XON e XOFF).

## Testar no ESP-IDF

O seguinte comando de programação é para o Arduino. Se você não estiver usando o Arduino, remova ambos os JP14 e substitua apenas o comando de programação por um dos seguintes.

```sh
pio run -d examples/esp_wrover_idf -e wifi -t upload --upload-port "$port"
pio run -d examples/esp_wrover_idf -e uart -t upload --upload-port "$port"
```

Por favor, envie as configurações de conexão do `wifi` a 115.200 bps. Para obter a quantidade de dados aguardando recebimento, o exemplo tem o [ESP-IDF `CONFIG_LWIP_SO_RCVBUF`](https://github.com/espressif/esp-idf/blob/v6.0/components/lwip/Kconfig#L185-L189) ativado. O `uart` será alterado para 2 Mbps após a inicialização. Utilize um procedimento sem controle de fluxo. Os exemplos de medição de RTS/CTS e microSD são para Arduino.

## Conectar via Wi-Fi

Prepare uma rede Wi-Fi de 2,4 GHz disponível para o ESP32. Se for possível se conectar ao ESP32 a partir do PC, a conexão do PC pode ser por cabo. Como o demo aceita conexões TCP sem autenticação nem criptografia, use-o em uma rede confiável. A versão padrão para Wi-Fi não requer nem modificação do circuito impresso nem cartão SD.

Desligue a alimentação do circuito impresso, desconecte o cabo USB e remova ambos os jumpers do JP14. Reconecte o USB, ligue a alimentação e faça a gravação com o seguinte comando.

```sh
pio run -e esp-wrover-kit-notcurses-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Pressione e solte o EN. Quando for exibido `Send SSID and password on two lines.`, envie o nome da rede (SSID) e a senha, uma linha por vez. O final deve ser LF ou CRLF. O ESP32 não envia de volta o conteúdo inserido e [mantém as configurações de conexão na RAM](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/network/esp_wifi.html). Ao reiniciar, insira novamente.

Ao se conectar, os argumentos de inicialização do retransmissor serão exibidos no USB. Em outro shell, substitua o endereço do exemplo a seguir pelo endereço IPv4 exibido. Verifique a resposta com o primeiro comando e execute o demo na ordem padrão com o comando seguinte.

```sh
board=192.0.2.1
make check-wrover-tcp HOST="$board"
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

Apenas um dispositivo pode estar conectado simultaneamente. A saída do demo e as respostas do terminal são transmitidas via TCP, e o USB é usado para configuração e diagnóstico. Por padrão, o PC não limita o intervalo entre transmissões. Nos exemplos subsequentes para serial, substitua `"$port"` por `--tcp "$board" 8023` para que seja possível gravar e reproduzir também via Wi-Fi. O `--rtscts` é exclusivo para serial.

## Exibir imagens do Kitty via Wi-Fi

Para testar também cenários que utilizam imagens, selecione a [versão compatível com Kitty graphics](./lovyangfx.md#exibir-imagem-na-versão-vt). Com o mesmo cabeamento da versão Wi-Fi normal, execute o seguinte comando. Se estiver usando o ESP-IDF, substitua o comando de gravação por `pio run -d examples/esp_wrover_idf -e graphics-wifi -t upload --upload-port "$port"`.

```sh
git submodule update --init deps/utf8proc deps/libpng deps/zlib
pio run -e esp-wrover-kit-graphics-wifi -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Conecte-se seguindo os [passos do Wi-Fi](#conectar-via-wi-fi) e configure no outro shell o endereço exibido em `board`. O exemplo a seguir é um `box` em que a imagem do navio se move. O seed do número aleatório foi fixado e o tempo de espera foi reduzido para 0,1 vezes. Se você omitir o último `b`, poderá executar todas as cenas padrão.

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c -d 0.1 b
```

Nos casos em que aparece `SKIPPED` na lista de resultados de execução, o demo omite a renderização. Por exemplo, a [versão DFSG do notcurses 3.0.7](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/demo.c#L67-L100) desativa 6 cenários, como `eagle`, por motivos de distribuição.

É o ESP32 que decodifica a imagem e a desenha no LCD. O limite para armazenamento e decodificação de imagens é de 1 MiB cada, o número máximo de imagens registradas é 8 e o número máximo de posicionamentos é 16. O demo envia repetidamente imagens estáticas para representar o movimento. Um exemplo de uso da função de animação do Kitty é `BoxrigGraphics`.

A exibição no ESP-WROVER-KIT é uma demonstração técnica. Consiste em uma única imagem RGBA de 320×240 pixels, que ocupa aproximadamente 400 KiB durante a transferência. Também é possível testar via serial com `esp-wrover-kit-graphics-uart`. Utilize o [procedimento sem controle de fluxo](#se-o-jp14-não-for-conectado) com o JP14 removido. A 2 Mbps, enviar uma única imagem leva cerca de 2 segundos, e a taxa de transmissão também é limitada para evitar transbordamento na recepção.

## Conectar via serial

A velocidade de comunicação é de 2 Mbps. Configure os dados em 8 bits, sem paridade, e o bit de parada em 1 bit. De acordo com a conexão do terminal de jumpers JP14 da placa, faça a gravação seguindo um dos procedimentos a seguir.

### Ao instalar um jumper no JP14

No ESP-WROVER-KIT v4.1, além do envio e recebimento, é possível usar os sinais RTS e CTS. Enquanto o recebimento do ESP32 não consegue acompanhar, o envio a partir do PC é interrompido e, quando há disponibilidade, é retomado. Este é o controle de fluxo por hardware.

Desligue a alimentação da placa e desconecte o cabo USB. Instale os dois jumpers na mesma orientação da [foto de JP14](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/_images/esp-wrover-kit-v4.1-jp14.jpg). Deixe o jumper de transmissão/recepção de JP2 como está. Conforme o [diagrama de circuito](https://dl.espressif.com/dl/schematics/ESP-WROVER-KIT_V4_1.pdf), o CTS do ESP32 é o GPIO13 e o RTS é o GPIO15. Como [compartilha terminais com o JTAG](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins), o JTAG não pode ser usado simultaneamente.

Conecte o cabo USB e ligue o dispositivo. Como o RTS também é usado para [reinicialização automática](https://docs.espressif.com/projects/esptool/en/latest/esp32/advanced-topics/boot-mode-selection.html), nessa configuração você entra no modo de gravação com um botão. Mantenha o BOOT pressionado, pressione e solte o EN, e, após 1 segundo, solte o BOOT.

```sh
pio run -e esp-wrover-kit-notcurses-rtscts -t upload --upload-port "$port"
```

Quando a escrita for concluída, mantenha o monitor serial fechado e pressione e solte apenas o EN. Quando o cursor aparecer no canto superior esquerdo da tela preta, inicie o demo com o comando a seguir.

```sh
"$relay" "$port" --rtscts
```

Ao especificar `--rtscts`, a transferência é realizada no lado do PC sem fixar o intervalo de transmissão. Nos exemplos de demonstração, gravação e reprodução a seguir, adicione `--rtscts` imediatamente após `"$port"`.

### Se o JP14 não for conectado

Se for usar com o cabeamento padrão, escreva com o seguinte comando.

```sh
pio run -e esp-wrover-kit-notcurses -t upload --upload-port "$port"
```

Quando o cursor aparecer no canto superior esquerdo da tela preta, execute o seguinte comando.

```sh
"$relay" "$port"
```

Para evitar transbordamento de recebimento durante a renderização, o volume de envio do PC é, por padrão, de aproximadamente 80.000 bytes por segundo. As respostas do ESP32 chegam ao demo mesmo enquanto aguardam envio.

## Selecionar demonstração

Se a opção de comando for omitida, executa-se `notcurses-demo -c d` e exibe-se o `dragon`, no qual uma curva vermelha se expande. Ao testar outros demos, especifique o comando após `--`. O exemplo a seguir é o `grid`, que desenha uma grade colorida.

```sh
"$relay" "$port" -- notcurses-demo -c g
```

Mesmo após encerrar a transmissão, o ESP32 mantém a tela e a posição do cursor. Para recomeçar do início, encerre a transmissão e, em seguida, pressione EN.

Ao usar `--rate` em cada configuração, é possível especificar a taxa de envio por segundo no intervalo de 1 a 200.000 bytes. `--rate 0` é uma especificação que desativa o ajuste do intervalo de envio. Se `Terminal error` for exibido no LCD devido a transbordamento de recepção, etc., pare a retransmissão e resete a placa. No exemplo a seguir, a taxa de envio está reduzida para 40.000 bytes por segundo.

```sh
"$relay" "$port" --rate 40000 -- notcurses-demo -c d
```

## Verificar se o ESP32 mantém o estado do terminal

O próximo teste inicializa a tela do terminal. Execute o comando adequado à configuração de fiação quando nenhum outro programa estiver usando a porta.

| Conexão | Comando |
|---|---|
| Conectar o JP14 | `make check-wrover-uart-rtscts PORT="$port"` |
| Fiação padrão | `make check-wrover-uart PORT="$port"` |

Antes de iniciar a retransmissão, escreva `ABCDE` na 14ª posição do 7º linha a partir do porto serial. A posição do cursor retornada pelo ESP32 é na 19ª posição do 7º linha, o tamanho do caractere é de 4×8 pixels e a tela tem 320×240 pixels. Em seguida, inicie a retransmissão e consulte apenas a posição do cursor. Se o programa recém-iniciado também retornar a 19ª posição do 7º linha, essa verificação foi bem-sucedida.

Nos testes com o JP14 conectado e na versão Wi-Fi, consulta-se a posição do cursor 8.192 vezes, alterando continuamente a posição de escrita. Em cada configuração, também são enviadas 3 tipos de string que contêm caracteres não incluídos e caracteres compostos. Se o conteúdo e a ordem de todas as respostas coincidirem, o teste é bem-sucedido.

## Comparar a resposta da versão para PC com a do terminal

Redefina a placa e, quando o cursor aparecer, execute o seguinte comando. Use `--record` para registrar a saída do PTY e `--replies` para registrar as respostas do ESP32. Para cada um, especifique um novo nome de arquivo no local de salvamento.

```sh
"$relay" "$port" --record dragon.bin --replies dragon.replies
```

Prepare o [ambiente de compilação para Linux](../building.md) e faça com que a versão para PC do boxrig leia a mesma saída do PTY. Se todos os bytes da resposta coincidirem, será exibido `PASS`. Registros sem resposta não podem ser comparados. Verifique a exibição no LCD no dispositivo real.

```sh
git submodule update --init
make wrover-reference
build/tests/wrover-reference dragon.bin dragon.replies
```

Na versão compatível com imagens, a resposta à consulta muda. Por favor, compare os 2 arquivos obtidos na versão compatível com imagens usando o comando a seguir, no qual a mesma capacidade de imagem foi definida.

```sh
make wrover-graphics-reference
build/tests/wrover-graphics-reference dragon.bin dragon.replies
```

Para exibir novamente na LCD a saída gravada, redefina o circuito impresso e execute o seguinte comando. O `--replay` envia a sequência de bytes em ordem, sem reproduzir o intervalo de tempo original.

```sh
"$relay" "$port" --replay dragon.bin
```

## Medir o stack e o heap da versão Wi-Fi

A margem de memória ao integrar o aplicativo pode ser verificada na versão Wi-Fi para medição. Com o mesmo cabeamento da versão normal, execute o seguinte comando. Se estiver usando imagens, altere o nome do ambiente para `esp-wrover-kit-graphics-wifi-memory`.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-memory -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

Conecte-se à rede seguindo o mesmo procedimento da versão Wi-Fi normal. Como o demo será medido na primeira conexão após o início, desta vez omitiremos `make check-wrover-tcp`. Especifique o endereço em outro shell e execute o demo.

```sh
board=192.0.2.1
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo
```

Ao fechar com sucesso a conexão TCP, são exibidas no USB quatro linhas que começam com `MEM`. Cada linha é composta pelo momento da medição e por 10 valores em unidades de byte.

| Ordem numérica | Objeto de medição | Sequência de valores |
| --- | --- | --- |
| 1–2 | Pilha de tarefas que executam `setup()` e `loop()` do Arduino | Quantidade alocada, capacidade livre mínima desde o início até esse momento |
| 3–6 | Heap da RAM interna | Alocado, livre, livre mínimo, maior região contígua que pode ser alocada |
| 7–10 | Heap da RAM externa (PSRAM) | Mesma ordem que a RAM interna |

A estimativa do uso do stack é o valor obtido subtraindo a [capacidade livre mínima](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/freertos.html#uxTaskGetStackHighWaterMark__TaskHandle_t) do valor definido. O heap abrange áreas acessíveis em unidades de 1 byte. A [capacidade livre mínima do heap](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/system/mem_alloc.html#heap_caps_get_minimum_free_size__uint32_t) é a soma dos valores mínimos de cada área. O momento em que cada área atinge o mínimo pode ser diferente.

Para comparar com a mesma entrada, reinicie a placa e, em seguida, reproduza o mesmo registro com `--replay`. Se a saída USB tiver sido salva em um arquivo, você poderá verificar a ordem das linhas e a consistência do espaço livre com `awk -f tests/performance/wrover/check-memory.awk usb.log`.

### Exemplo de medição no ESP-WROVER-KIT

Em um terminal de 80 caracteres por 30 linhas, reproduzi via Wi-Fi 124.177.974 bytes que gravam todas as 25 partes do notcurses-demo 3.0.7. Na inicialização do terminal e na primeira renderização, a capacidade alocada do heap aumentou em 22.824 bytes na RAM interna e em 283.008 bytes na PSRAM.

O tamanho configurado da pilha é de 8.192 bytes. Neste teste, foram utilizados no máximo cerca de 5.732 bytes, restando 2.460 bytes livres. Todas as unidades na tabela são bytes.

| Momento | Espaço livre mínimo da pilha | RAM interna alocada | RAM interna livre | RAM interna livre mínima | Maior região contígua de RAM interna |
| --- | ---: | ---: | ---: | ---: | ---: |
| Após inicialização do `lcd` LCD | 6,576 | 28,004 | 247,100 | 241,804 | 110,580 |
| Após a primeira renderização do `terminal` terminal | 6,092 | 50,828 | 224,052 | 218,756 | 110,580 |
| `ready` Aguardando conexão TCP | 6,092 | 99,532 | 172,716 | 168,292 | 110,580 |
| `closed` Após o primeiro fechamento | 2,460 | 100,168 | 171,936 | 154,552 | 110,580 |

| Momento | PSRAM alocado | PSRAM livre | PSRAM mínimo livre | Máximo intervalo contínuo de PSRAM |
| --- | ---: | ---: | ---: | ---: |
| `lcd` | 0 | 4,192,123 | 4,192,123 | 4,128,756 |
| `terminal` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `ready` | 283,008 | 3,909,051 | 3,909,051 | 3,866,612 |
| `closed` | 283,008 | 3,909,051 | 3,890,755 | 3,866,612 |

Os valores da heap incluem o uso total do firmware, como o do Wi-Fi. A RAM estática reportada pelo PlatformIO foi de 49.644 bytes na versão padrão e de 49.884 bytes na versão de medição. Como a quantidade necessária varia conforme a entrada e a configuração do aplicativo, verifique também os dados efetivamente utilizados.

### Exemplo de medição da versão com suporte a imagens

Com o ESP-WROVER-KIT, usando o Arduino ESP32 2.0.17 e o LovyanGFX 1.3.1, realizamos medições via Wi-Fi. A versão normal do Wi-Fi que utiliza imagens consome 1.298.545 bytes dos 1.310.720 bytes de área de flash destinada ao aplicativo. Isso representa um aumento de 107.736 bytes em comparação com o caso em que não se utilizam imagens, restando 12.175 bytes. Ao adicionar funcionalidades, verifique as configurações de área do dispositivo utilizado e o espaço livre após a compilação.

A tabela a seguir é a versão Wi-Fi para medição, mostrando os resultados do envio de cada entrada na primeira conexão após o inicialização. O espaço livre indica o valor mínimo após o inicialização, em bytes. O tamanho definido para a pilha é de 8.192 bytes.

| Entrada | Volume enviado (bytes) | Tempo gasto | Espaço livre na pilha | Espaço livre na RAM interna | Espaço livre na PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Apenas `box` | 4,992,790 | 16.69 segundos | 2,524 | 162,468 | 3,866,983 |
| Total de 25 cenas da versão upstream | 188,150,277 | 501.81 segundos | 2,492 | 160,796 | 3,043,703 |
| 16 imagens RGBA de tela cheia | 6,568,476 | 12.91 segundos | 5,964 | 164,112 | 3,289,479 |

No notcurses-demo 3.0.7, foi especificado `-c -d 0.1`. Nas 25 cenas no total, as respostas do terminal de 7.217 bytes coincidiram com as da versão para PC, e 78.212.867 bytes foram utilizados para o envio e o controle de imagens. Como também há [cenas em que o número de imagens enviadas varia de acordo com a velocidade de execução](https://github.com/dankamongmen/notcurses/blob/v3.0.7/src/demo/xray.c#L1-L10), não é possível comparar a velocidade de renderização apenas com base no tempo necessário para a demonstração.

No teste em tela cheia, enviamos uma imagem não comprimida de 320×240 pixels com uma faixa vertical em movimento, sem tempo de espera. Em uma gravação a 30 fps, verificamos 16 imagens sequencialmente. A mediana do intervalo entre exibições foi de 0,80 segundo, e a média foi de aproximadamente 1,25 imagens por segundo. Isso inclui a transferência via Wi-Fi, a decodificação e a renderização no LCD. A quantidade de dados transferidos muda quando se alternam imagens registradas ou quando se sobrepõem imagens menores.

### Quando o limite máximo da fila é reduzido

Usando o mesmo registro, também realizamos medições com `esp-wrover-kit-notcurses-wifi-memory-small`. Nessa configuração, definimos a string de controle, os hiperlinks e os dados destinados ao host de `BoxrigConfig::limits` em 1.024 bytes cada. A saída é de 4.096 bytes, e o limite máximo de eventos e solicitações ao host é de 4. O histórico de rolagem não é salvo em nenhuma das duas configurações.

| Configuração | Aumento da RAM interna até a primeira renderização | Aumento da PSRAM | Espaço livre mínimo no stack | Espaço livre mínimo na RAM interna | Espaço livre mínimo na PSRAM |
| --- | ---: | ---: | ---: | ---: | ---: |
| Padrão | 22,824 | 283,008 | 2,460 | 154,552 | 3,890,755 |
| Baixa capacidade | 20,720 | 278,400 | 2,604 | 154,832 | 3,913,675 |

O valor de aumento até a primeira renderização é a diferença entre a capacidade alocada de `terminal` e `lcd`. Em capacidade pequena, a RAM interna e a PSRAM somadas diminuíram em 6.712 bytes. Em ambas as configurações, a resposta de 7.186 bytes coincidiu com a versão para PC. Se o limite for reduzido, pode haver casos em que uma sequência de controle longa não seja recebida, ou em que o número de espera por envio aumente. Verifique também a resposta com entrada real.

## Quando medir a leitura do microSD embutido via Wi-Fi

Este teste é opcional. Ele se aplica a um circuito impresso no qual, conforme o [fiação do ESP-WROVER-KIT v4.1](https://docs.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html#allocation-of-esp32-pins), o resistor R167 foi removido e o fio de detecção de cartão foi desconectado do GPIO21. Em um circuito impresso não modificado, deixe o slot vazio e utilize a versão padrão com Wi-Fi.

Remova ambos os jumpers do JP14, não use o JTAG e verifique as [condições de pull-up do GPIO12 e do GPIO13](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sd_pullup_requirements.html) de acordo com o módulo instalado. Neste exemplo, não alteramos o eFuse.

O comando a seguir criará um arquivo de medição de 4 MiB. Copie `build/tests/BOXRIG.BIN` para a raiz do cartão no formato FAT. Insira o cartão com o circuito impresso desligado.

```sh
make wrover-sd-sample
```

Primeiro, comece com uma configuração em que o limite da [transferência de 4 bits do SDMMC](https://docs.espressif.com/projects/esp-idf/en/v4.4.7/esp32/api-reference/peripherals/sdmmc_host.html) esteja definido para 20 MHz. Ligue o dispositivo, faça a gravação e conecte-se seguindo o mesmo procedimento da versão padrão com Wi-Fi. Mantendo o monitor USB aberto, execute `grid` em outro shell.

```sh
pio run -e esp-wrover-kit-notcurses-wifi-sd20 -t upload --upload-port "$port"
pio device monitor --port "$port" --baud 115200
```

```sh
build/examples/wrover-relay --tcp "$board" 8023 -- notcurses-demo -c g
```

No USB são exibidos o nome de identificação do cartão, a largura de transferência, o limite de configuração e a frequência escolhida pelo driver (`selected_khz`). Existem dois tipos de medições realizadas alternadamente com a recepção TCP. Primeiro, 1.024 leituras consecutivas de 4 KiB cada. Em seguida, 4.096 leituras de 8 bytes cada a partir de posições diferentes. Quando todo o conteúdo lido for idêntico, são exibidas a velocidade efetiva de cada modo, os tempos de espera médio e máximo, e `SD PASS errors=0`. Se a entrada for curta, execute a demonstração em seguida. É necessário reiniciar para realizar uma nova medição.

Após o sucesso a 20 MHz, em placas compatíveis, você pode realizar a mesma medição substituindo o nome do ambiente por `esp-wrover-kit-notcurses-wifi-sd40`. Mesmo definindo o limite para 40 MHz, o clock selecionado dependerá da placa. O demo abre o arquivo de medição em modo somente leitura e não formata a placa.

## Intervalo de exibição

Neste demo, não é utilizada a [função de adicionar glifos da versão VT](./lovyangfx.md#adicionar-glifo). A renderização é feita com os padrão de 4×8 pixels. Os glifos preparados são ASCII, linhas, caracteres de bloco e padrões em braile. No ASCII, é possível usar simultaneamente negrito e itálico. Os caracteres não incluídos são substituídos por `?`, mantendo-se a largura da coluna dos caracteres de largura completa. As versões compatível com imagens e de medição SD também possuem o mesmo fonte interno. Não é suportada a renderização de glifos em japonês, emojis ou composição de caracteres complexos. A exibição em uma configuração que não utiliza imagens do Kitty depende de representações alternativas no lado do programa.

Este exemplo lida com a exibição e com as respostas do terminal. A entrada do teclado do PC não é transferida. Em texto normal, de acordo com as [configurações do PTY](https://man7.org/linux/man-pages/man3/termios.3.html), o cursor retorna ao início da linha ao saltar para uma nova linha. Ao enviar dados binários, altere o PTY para o modo raw no programa iniciado.

Para inserir caracteres em um monitor serial comum, use o [BoxrigWrover](../../../examples/BoxrigWrover/BoxrigWrover.ino).
