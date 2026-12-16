# Configurar os caracteres e teclas a serem enviados e recebidos

[English](../en/terminal-io.md) · [العربية](../ar/terminal-io.md) · [Español](../es/terminal-io.md) · [Français](../fr/terminal-io.md) · [हिन्दी](../hi/terminal-io.md) · [日本語](../ja/terminal-io.md) · [한국어](../ko/terminal-io.md) · Português · [Русский](../ru/terminal-io.md) · [简体中文](../zh-CN/terminal-io.md)

É uma configuração para o retorno de carro do Enter e da colagem, para o retorno de carro recebido e para a adaptação da codificação de caracteres ao parceiro de comunicação. Por exemplo, pode ser usada para conexão com dispositivos que enviam LF ao pressionar Enter. Os valores iniciais de retorno de carro e de teclas são especificados no momento da geração do terminal. Conversores externos de codificação de caracteres são registrados após a geração. As configurações das teclas Enter, de exclusão e de seta também podem ser alteradas em lote após a geração. Várias visualizações que exibem o mesmo terminal utilizam as mesmas regras de envio e recebimento. É uma configuração independente das cores e fontes da UI.

## Diferença entre recebimento e envio

Na recepção, a sequência de bytes recebida do destino de comunicação é passada para `feed()`. O envio é uma operação que adiciona teclas, caracteres de confirmação, colagem etc. à fila de envio. A simples emissão de uma tecla não substitui o conteúdo da tela.

A seguir, está a função que gera um terminal no qual Enter é mapeado para LF, a colagem é mapeada para CRLF e o CRLF recebido é convertido em uma única quebra de linha. Não utiliza a UI e mostra a parte de configuração antes de conectar o processamento de comunicação. O terminal retornado em caso de sucesso deve ser mantido pelo aplicativo e, após o uso, liberado com `boxrig_terminal_destroy()`.

```c
#include <boxrig/terminal.h>

boxrig_status create_line_terminal(boxrig_terminal **terminal_out)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.input.enter_newline = BOXRIG_NEWLINE_LF;
    config.paste_newline = BOXRIG_NEWLINE_CRLF;
    config.receive_newline = BOXRIG_RECEIVE_NEWLINE_CRLF;
    return boxrig_terminal_create(&config, terminal_out);
}
```

As configurações são copiadas no momento da geração e são mantidas mesmo que sejam redefinidas com RIS ou DECSTR. Mesmo que você sobrescreva o `config` local após a geração, isso não será refletido no terminal.

## Quebra de linha ao pressionar Enter e ao colar

| Configuração | Valor padrão | Comportamentos disponíveis |
| --- | --- | --- |
| `input.enter_newline` | `BOXRIG_NEWLINE_TERMINAL` | Seguir o modo 20 do terminal ou fixar em CR/LF/CRLF |
| `paste_newline` | `BOXRIG_NEWLINE_LF` | Converter o LF do texto colado para CR/LF/CRLF |

Na configuração de TERMINAL do Enter, se o modo 20 estiver desativado, é CR. Se estiver ativado, é CRLF. A configuração fixa não muda com o modo 20. O relatório de teclas do Kitty e o Enter do application keypad seguem seus respectivos protocolos.

A colagem não aceita especificação de TERMINAL. A UI padrão normaliza CR e CRLF no clipboard para LF, e o core converte para a linha de quebra de destino. Essa conversão não é aplicada às colunas de início e fim da colagem entre colchetes. As configurações de colagem também não se aplicam a `send_text()`.

## CR/LF recebido

O prefixo do valor especificado é `BOXRIG_RECEIVE_NEWLINE_`.

| Valor | Resultado de CR | Resultado de LF |
| --- | --- | --- |
| `TERMINAL`, padrão | Início da mesma linha | Próxima linha. Se o modo 20 estiver ativo, mover para o início |
| `STANDARD` | Início da mesma linha | Mesma coluna da próxima linha |
| `LF` | Início da mesma linha | Início da próxima linha |
| `CR` | Início da próxima linha | Mesma coluna da próxima linha |
| `CRLF` | Início da próxima linha | Início da próxima linha. No entanto, a combinação com o CR imediatamente anterior ocorre uma única vez |

Na configuração CRLF, mesmo que CR e LF sejam separados em `feed()` distintos, se estiverem adjacentes, contam como um único evento. Se houver outro byte entre eles, incluindo NUL ou ESC, contam como dois eventos. Esta configuração não é aplicada ao conteúdo de VT, FF, IND, NEL ou de strings de caracteres de controle.

O [exemplo de execução de quebra de linha](../../examples/core/newline.c) pode ser criado com `make example-newline`. Em `build/examples/newline`, é possível verificar a sequência de bytes a enviar e a posição do cursor após o recebimento. Como não passa por um PTY, é possível observá-lo de forma distinta da conversão de quebra de linha do SO.

## Alterar a sequência de bytes a enviar do teclado

Em `input.key_mappings`, é possível especificar sequências de bytes com comprimento para as teclas direcionalas (cima, baixo, esquerda, direita) e para modificadores. As tabelas e as sequências de bytes são copiadas no momento da geração e na troca de configurações. Um comprimento de 0 indica a configuração de não enviar essa tecla. Sequências que contenham NUL também são válidas.

Utilizado quando há correspondência exata com o conjunto de modificadores correspondente. O Caps Lock e o Num Lock são excluídos da comparação. Configurações duplicadas são inválidas. O limite é de 64 itens, 4096 bytes cada, totalizando 65536 bytes.

A sequência de controle especificada é aplicada à entrada de teclas legacy e tem prioridade sobre o modo de cursor de aplicativo. A sequência resultante é enviada sem adicionar o ESC do Alt. Na conversão por campo, a sequência de bytes registrada é enviada exatamente como está. Na conversão por fluxo, ela é passada pelo gancho de envio junto com outras sequências de controle. [Selecionar o intervalo a ser convertido](./encoding-hooks.md#selecionar-a-área-a-ser-convertida) Os eventos que selecionam o relatório de teclas do Kitty mantêm o formato do Kitty. Ao criar [Exemplo de configuração de teclas](../../examples/core/key_mapping.c) com `make example-key-mapping`, é possível comparar a sequência padrão da tecla para cima com a sequência alterada para `55 00`.

## Backspace e Delete

Defina o comportamento de cada tecla separadamente com `input.backspace_binding` e `input.delete_binding`. O prefixo do valor é `BOXRIG_ERASE_`.

| Valor | Backspace | Delete |
| --- | --- | --- |
| `AUTO`, padrão | DEL, `0x7f` | `ESC [ 3 ~` |
| `ASCII_BACKSPACE` | BS, `0x08` | BS, `0x08` |
| `ASCII_DELETE` | DEL, `0x7f` | DEL, `0x7f` |
| `DELETE_SEQUENCE` | `ESC [ 3 ~` | `ESC [ 3 ~` |
| `TTY` | caractere de exclusão do canal de comunicação. Se não obtido, Auto | caractere de exclusão do canal de comunicação. Se não obtido, Auto |

BS/DEL se invertem mutuamente com Ctrl e, com Alt, precedem o ESC. A sequência de exclusão representa a modificação com `CSI 3 ; modifier ~` e não sobrepõe o ESC de Alt. A mesma configuração também é aplicada ao Delete do teclado numérico. Envia press e repeat, e não envia release do modo legacy. Os eventos processados pelo Kitty e as regras existentes do application keypad seguem esse protocolo.

## Alterar configurações durante a execução

`boxrig_terminal_config.input` é do tipo `boxrig_input_config`. Ao passar o mesmo tipo para `boxrig_terminal_set_input_config()`, é possível trocar em lote as configurações de Enter, das teclas de apagar ambas e das setas. Obtenha o valor padrão com `boxrig_input_config_default()`.

```c
boxrig_input_config input = boxrig_input_config_default();
input.enter_newline = BOXRIG_NEWLINE_LF;
input.backspace_binding = BOXRIG_ERASE_ASCII_BACKSPACE;
input.delete_binding = BOXRIG_ERASE_DELETE_SEQUENCE;
boxrig_status status = boxrig_terminal_set_input_config(terminal, &input);
```

Na troca de configurações, mantêm-se a tela, o histórico de rolagem, as seleções e o modo do terminal. A sequência de bytes a enviar que já está na fila também não é alterada. Em caso de valor inválido, excedência de capacidade ou falta de memória durante a cópia, a configuração anterior é mantida. Com `boxrig_terminal_get_input_config()`, é possível obter a configuração atual e a tabela de configurações de seta emprestada. Essa tabela só pode ser usada até a próxima troca bem-sucedida ou até o descarte do terminal. Também é possível passar a configuração obtida diretamente para o setter.

Para alterações a partir da UI, use a função `set_input_config()` do frontend. Em GTK3 e GTK4, use `boxrig_gtkN_terminal_widget_set_input_config()`, e em X11, Wayland e Win32, use `boxrig_PLATFORM_terminal_component_set_input_config()`. Os adaptadores de entrada do X11 e do Win32 também possuem a mesma API de configuração.
Enquanto a pressionamento de tecla, eventos pendentes,IME, colagem etc. do componente-alvo permanecerem, o valor será `BOXRIG_UI_BUSY`. Prossiga com o processamento de eventos existente e tente novamente após o término da sequência de entrada. É necessário chamar isso no thread de eventos que possui cada frontend. Caso o mesmo terminal seja compartilhado por vários componentes, confirme no lado do host que todas as sequências de entrada foram concluídas.

No [exemplo de configuração de teclas](../../examples/core/key_mapping.c), também é possível verificar a sequência de bytes a enviar que foi alterada durante a execução para as teclas de seta, Enter e de exclusão de ambos os lados.

## Usar o caractere de apagamento do TTY

`BOXRIG_ERASE_TTY` é uma configuração que utiliza o caractere de apagamento atual obtido do canal de comunicação. O estado de obtenção é representado por `boxrig_tty_erase.available`, e o valor é representado por `byte`. Como o core não consulta o SO, o host que possui o canal de comunicação deve passá-lo por meio de `boxrig_terminal_set_tty_erase()`. O estado passado por último pode ser obtido com `boxrig_terminal_get_tty_erase()`.
O estado inicial é não obtido, e o valor retorna para Auto para a tecla em questão.

No POSIX, utilize `boxrig_posix_get_tty_erase(fd, &erase)`. Chame-o imediatamente antes de enviar a tecla-alvo e passe o resultado para o core, seja com sucesso ou com falha. Esta API obtém o `VERASE` atual com [tcgetattr()](https://pubs.opengroup.org/onlinepubs/9799919799/functions/tcgetattr.html). Em caso de falha, retorna o valor não obtido, e o motivo pode ser verificado pelo valor de retorno e pelo `errno`. Como o valor na inicialização não é fixado, o `stty erase` realizado posteriormente por um processo filho também será refletido na próxima tecla.
Este processamento também está incorporado nos drivers GTK3, GTK4, X11 e Wayland incluídos.

NUL e `_POSIX_VDISABLE` também são enviados como um único byte já obtido. Apenas BS e DEL são invertidos com Ctrl. Os demais valores não são alterados nem com Ctrl, e com Alt, ESC é prefixado. As informações de TTY não são perdidas na troca de configurações ou no reset da tela, e podem ser atualizadas enquanto uma tecla estiver sendo pressionada continuamente. Ao desconectar ou alternar a conexão, o host deve passar `available = false` e descartar o valor do canal de comunicação anterior.

Em SSH, Telnet, serial etc., o valor é passado somente quando a camada de conexão consegue obtê-lo. Como o Win32 PTY não possui uma API de obtenção, o Auto é usado sem que o valor seja obtido. O comando para alterar o valor no driver POSIX e verificar os bytes recebidos é `make test-tty-erase`.

## Codificação de caracteres e bytes brutos

A codificação de caracteres padrão é UTF-8. No decodificador padrão, os caracteres recebidos incompletos tornam-se U+FFFD no final da entrada.

Ao usar um codificação de caracteres diferente, registre o conversor com `boxrig_terminal_set_encoding_hooks()` após a geração do terminal. A conversão com `BOXRIG_ENCODING_FIELDS` é feita no corpo do texto e nos títulos, enquanto URIs e dados de imagem permanecem na codificação original. Para a conversão de toda a conexão, como quando a sequência de controle também é representada na codificação de caracteres do parceiro de comunicação, use `BOXRIG_ENCODING_STREAM`.

O conversor mantém o estado de recebimento, título e envio no lado do aplicativo. O callback reserva o destino com `boxrig_encoding_reserve()`, depois avança o estado e retorna o número real de bytes escritos. Com `received`, é possível observar os bytes recebidos após a conversão, incluindo a sequência de controle. Ao trocar durante a conexão, processa a entrada em espera da sessão, chama `boxrig_terminal_finish_input()` e `boxrig_terminal_finish_encoding_output()`, envia o restante da saída e, em seguida, registra novamente. Antes do salvamento do ponto de verificação, o registro é desfeito seguindo o mesmo procedimento.

Na compilação exclusiva para UTF-8, especifique `CPPFLAGS=-DBOXRIG_FEATURE_ENCODING_HOOKS=0`. Ao incorporar o conversor, consulte o exemplo de registro em C99, a entrada dividida, o estado de espera para envio e o procedimento de comutação durante a conexão. [Conectar um conversor de codificação de caracteres ao terminal](./encoding-hooks.md)

Passe UTF-8 completo para `send_text()`. Não adicione strings inválidas ou incompletas e retorne um erro. Para sequências de controle convertidas ou sequências de controle personalizadas, use `send_bytes()`. Na conversão por campo, envie os dados de consulta/resposta e de imagem exatamente como estão. Na conversão por fluxo, as sequências de controle geradas pelo terminal também passam pelo gancho de envio.

[Exemplo de codificação de caracteres](../../examples/core/encoding.c) pode ser criado com `make example-encoding`. Neste exemplo, a string UTF-8 `日本語` é passada byte a byte, e o conteúdo da célula e da fila de envio é verificado.

## Espaço insuficiente e fim da recepção

O `WOULD_BLOCK` de envio é um estado em que é possível tentar novamente se for criado espaço na fila de envio. `LIMIT_EXCEEDED` excede o limite para uma única operação. A verificação é feita com base no comprimento após a conversão de quebras de linha e da codificação de caracteres, e não é adicionada apenas uma parte de uma única operação.

Na recepção, verifique o número de bytes consumidos por `feed()` e mantenha o restante. Carregue os caracteres incompletos e a sequência de controle para a próxima chamada. Quando a recepção terminar, chame `finish_input()` e processe o caractere incompleto no final. Apenas descartá-lo não adicionará o caractere final à tela.

Ao usar a [sessão](./sessions.md), após o encerramento do canal de comunicação, prossiga com o recebimento restante e o processamento de encerramento e, somente então, notifique `peer_closed`.

[índice da documentação](./index.md)
