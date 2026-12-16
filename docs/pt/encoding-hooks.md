# Conectar um conversor de codificação de caracteres ao terminal

[English](../en/encoding-hooks.md) · [العربية](../ar/encoding-hooks.md) · [Español](../es/encoding-hooks.md) · [Français](../fr/encoding-hooks.md) · [हिन्दी](../hi/encoding-hooks.md) · [日本語](../ja/encoding-hooks.md) · [한국어](../ko/encoding-hooks.md) · Português · [Русский](../ru/encoding-hooks.md) · [简体中文](../zh-CN/encoding-hooks.md)

O boxrig utiliza UTF-8 para o texto principal manipulado na tela e na busca, bem como para a string passada a `boxrig_terminal_send_text()`. Com um interlocutor de comunicação que utiliza UTF-8, é possível enviar e receber texto multilíngue com as configurações padrão. Quando o interlocutor de comunicação utilizar outra codificação de caracteres, registre um conversor correspondente a essa codificação para cada terminal.

## Selecionar a área a ser convertida

Os dados recebidos pelo terminal incluem os caracteres a serem exibidos na tela e uma sequência de controle que instrui movimentos do cursor, entre outras ações. O byte de escape usado para iniciar a sequência de controle é representado por `ESC` (`0x1b`).

| Formato do interlocutor de comunicação | Configuração | Dados passados ao conversor |
| --- | --- | --- |
| UTF-8, ou já convertido para UTF-8 na camada de conexão | Não registrar o gancho | Passar UTF-8 para `boxrig_terminal_feed()`. Se a recepção terminar com um caractere incompleto, exibir `�` (U+FFFD) no final da entrada |
| Usar uma codificação de caracteres diferente para o corpo e para o título, e enviar a sequência de controle do terminal em ASCII | `BOXRIG_ENCODING_FIELDS` | Converter separadamente o corpo recebido e o título para UTF-8. Converter o texto a ser enviado e o corpo colado para a codificação de caracteres do destinatário |
| Codificar também a sequência de controle, ou usar ESC para alternar o conjunto de caracteres | `BOXRIG_ENCODING_STREAM` | Converter primeiro todo o fluxo recebido, incluindo a sequência de controle, para UTF-8. Na transmissão, converter também a sequência de teclas gerada pelo terminal, os delimitadores de colagem e as respostas a consultas |

Por campo, retorne o UTF-8 que pode ser impresso no corpo da tela e no título (`OSC 0/1/2`). Por exemplo, o `E9` do corpo em ISO-8859-1 deve ser convertido para a representação UTF-8 de `é`, `C3 A9`, e o URI UTF-8 do aviso do diretório de trabalho (`OSC 7`) ou os dados da imagem Kitty podem ser tratados como a sequência de bytes original. O processamento do título requer VT estendido.

Em nível de fluxo, a sequência de controle é decodificada antes de o terminal interpretá-la. Por exemplo, o resultado da decodificação de `1B 00 5B 00` recebido em UTF-16LE é `ESC [`, que representa o início da sequência de controle.

O tratamento dos caracteres decodificados é determinado pelo formato de célula escolhido pelo aplicativo. Por exemplo, ao escrever `é` em uma célula Unicode, ele é mantido exatamente como está. Na exibição em células ASCII ou de 16 cores, ele aparece como `?` em uma única coluna. [Como escolher o formato de célula e o controle de terminal](./core-features.md#escolher-a-estrutura-a-partir-das-funcionalidades-necessárias)

## Registrar conversor em C99

A seguir, um exemplo em que o destino utiliza ASCII de 7 bits. Ao enviar `café` em UTF-8, `caf?` chegará ao destinatário da comunicação. No corpo da mensagem e no título recebidos, qualquer caractere que não seja ASCII imprimível será substituído por `?`.

```c
#include <boxrig/terminal.h>

#if BOXRIG_FEATURE_ENCODING_HOOKS
static size_t ascii_field(boxrig_encoding_channel channel, const uint8_t *input,
    size_t length, uint8_t *output)
{
    size_t count = 0;
    for (size_t i = 0; i < length; ++i) {
        uint8_t byte = input[i];
        if (channel == BOXRIG_ENCODING_SEND && (byte & 0xc0u) == 0x80u)
            continue; /* One output byte per UTF-8 scalar. */
        if (output) {
            bool ascii = byte < 0x80 &&
                (channel == BOXRIG_ENCODING_SEND || (byte >= 0x20 && byte != 0x7f));
            output[count] = ascii ? byte : (uint8_t)'?';
        }
        ++count;
    }
    return count;
}

static boxrig_status convert_ascii(void *context, boxrig_encoding_channel channel,
    const uint8_t *input, size_t length, bool finish,
    boxrig_encoding_buffer *buffer, size_t *written)
{
    (void)context;
    if (finish) return BOXRIG_STATUS_OK; /* ASCII has no pending shift or input. */
    size_t needed = ascii_field(channel, input, length, NULL);
    uint8_t *output;
    boxrig_status status = boxrig_encoding_reserve(buffer, needed, &output);
    if (status != BOXRIG_STATUS_OK) return status;
    *written = ascii_field(channel, input, length, output);
    return BOXRIG_STATUS_OK;
}

boxrig_status attach_ascii(boxrig_terminal *terminal)
{
    const boxrig_encoding_hooks hooks = {
        .mode = BOXRIG_ENCODING_FIELDS, .convert = convert_ascii
    };
    return boxrig_terminal_set_encoding_hooks(terminal, &hooks);
}
#endif
```

Após gerar o terminal, chame `attach_ascii(terminal)` antes da primeira entrada e saída. O boxrig copiará o conteúdo registrado. Em conversores que possuem estado, passe o estado de propriedade do aplicativo para `hooks.context` e mantenha-o até que a troca ou remoção do registro seja bem-sucedida, ou até que o terminal seja descartado. No SDK com `BOXRIG_FEATURE_ENCODING_HOOKS=0`, como os tipos e funções dos ganchos são omitidos, o lado consumidor também deve envolvê-los em `#if`, como no exemplo. [Tipos da API pública e de callbacks](../../include/boxrig/terminal.h)

## Lidando com entrada dividida e espera de envio

O corpo da mensagem recebida (`BOXRIG_ENCODING_RECEIVE`), o título (`BOXRIG_ENCODING_TITLE`) e o envio (`BOXRIG_ENCODING_SEND`) utilizam estados de conversão independentes. A recepção por unidade de fluxo também trata o título como `RECEIVE`. O delimitador de recepção depende do canal de comunicação. Se apenas parte de um caractere representado por múltiplos bytes for recebida, mantenha-a no conversor e retorne sucesso com 0 bytes de saída.

Quando a `convert` for bem-sucedida, isso significa que toda a entrada dessa chamada foi recebida. O local de saída deve ser reservado uma única vez com `boxrig_encoding_reserve()`, e o número real de bytes escritos deve ser retornado para `*written`. O valor inicial é 0. Conversores que possuem estado devem reservar a quantidade necessária antes de avançar o estado de conversão. Ao retornar um erro, mantenha o estado anterior à chamada. Os ponteiros de entrada e saída são válidos apenas durante o callback. Exceções em C++ devem ser tratadas dentro do callback. As operações no mesmo terminal devem ser realizadas após o retorno do callback.

| Resultado da chamada | Processamento no lado do aplicativo |
| --- | --- |
| `feed()` consome apenas parte da entrada | Avança apenas `consumed_out` bytes, processa solicitações pendentes de envio e solicitações do host, e passa novamente os bytes de recebimento restantes |
| Envio ou processamento de encerramento é `BOXRIG_STATUS_WOULD_BLOCK` | Extrai com `boxrig_terminal_output_peek()` e escreve no canal de comunicação, consumindo com `boxrig_terminal_output_consume()` o número de bytes aceitos. Se houver solicitações do host pendentes, responde a elas e tenta novamente a mesma operação |
| `BOXRIG_STATUS_LIMIT_EXCEEDED` no envio | Uma única reserva excede o limite de configuração. Divida a string de envio em partes por limites de caracteres ou ajuste a `output_capacity` durante a geração |

O log bruto de recebimento é registrado apenas uma vez no momento em que é lido no canal de comunicação. Para o log após a conversão e para o macro de recebimento, é possível usar um `hooks.received` arbitrário. Como o parser notifica sequencialmente os bytes recebidos, incluindo a sequência de controle, não há duplicação em tentativas de retransmissão. A recepção binária, como X/Y/ZMODEM, é identificada no canal de comunicação e encaminhada ao processo de transferência. Na transmissão, em ambos os modos de conversão, a `boxrig_terminal_send_bytes()` adiciona os bytes especificados diretamente à fila de transmissão.

## Alterar a codificação de caracteres durante a conexão

1. Interrompe temporariamente as novas operações de leitura e envio. Processa os dados já recebidos com a codificação de caracteres antiga e conclui a colagem já iniciada. Se houver entrada pendente na sessão de comunicação, verifica a disponibilidade da fila e a resposta do host, e prossegue o processamento com `BOXRIG_SESSION_READY_NONE`.
2. Chama-se `boxrig_terminal_finish_input()`. São passados ao conversor `finish=true`, `input=NULL` e `length=0`. Os caracteres incompletos são processados de acordo com a política do conversor. Por exemplo, quando a entrada termina no meio de um caractere, pode-se retornar `�` (U+FFFD) para os bytes restantes. O canal encerrado aceita a próxima entrada no estado inicial.
3. Com `boxrig_terminal_finish_encoding_output()`, confirme o lado remetente e também escreva a sequência de deslocamento de terminação necessária no canal de comunicação. Se for `WOULD_BLOCK`, tente novamente seguindo os passos da tabela acima e envie toda a saída do conversor antigo.
4. Passe as seguintes inscrições para `boxrig_terminal_set_encoding_hooks()`. Se for `NULL`, retorna-se à UTF-8 padrão. Se for `BOXRIG_STATUS_BUSY`, conclua o processamento em espera mantendo a inscrição anterior e tente novamente. Se a substituição for bem-sucedida, será possível exibir a mesma tela e a continuação do histórico de rolagem com a nova codificação de caracteres.

Antes de salvar o ponto de controle, desregistre também seguindo este procedimento. O estado de conversão de propriedade do aplicativo não é salvo, e a exportação em andamento é `BOXRIG_STATUS_BUSY`. Após a restauração, registre um novo conversor e só então retome a comunicação. [Continuidade de terminal e sessão](./sessions.md#mover-o-terminal-em-execução-para-outro-processo)

## Migrar conexões existentes

Os aplicativos que anteriormente utilizavam `boxrig_terminal_config.encoding` e `BOXRIG_ENCODING_SHIFT_JIS` devem preparar e registrar um conversor adequado à conexão. Caso um aplicativo que já realize a conversão na camada de conexão seja movido para o hook, passe diretamente para `feed()` os bytes recebidos do canal de comunicação no momento da recepção, e, no momento do envio, escreva diretamente os bytes obtidos da fila. O limite de velocidade para a colagem é calculado com base no número de bytes escritos no canal de comunicação após a conversão.

Existe um exemplo de código C++ que registra efetivamente o `TerminalTextStream` do elder-terms. Ao receber `日` e um byte inicial incompleto em CP932, e ao mudar para UTF-8 e receber `語`, o que permanece na tela e no log após a conversão é `日�語`. No log bruto, permanecem os bytes recebidos originalmente. Neste exemplo, também é possível verificar a recepção dividida em ISO-2022-JP, a resposta a consultas em UTF-16LE, a colagem enviada em blocos de 2 bytes, e o envio de todos os valores de byte de 0 a 255. [Exemplo de conexão do lado do boxrig](../../tests/test_elder_terms_encoding.cpp), [Conversor do elder-terms](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/elder-terms-terminal/src/terminal-sessions/terminal-text-stream.cpp)

```sh
make test-elder-terms-encoding ELDER_TERMS_DIR=../elder-terms
```

Se, no procedimento de criação do SDK antigo, você especificou `data/encoding/whatwg/LICENSE`, remova essa referência da lista de entradas do SDK, dos alvos de instalação e da verificação do pacote de distribuição. Este arquivo fazia parte da tabela de conversão Shift_JIS descontinuada. [Exemplo do procedimento de preparação do SDK antigo](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/scripts/prepare-boxrig.mts#L189)

[Configurações de envio e recebimento](./terminal-io.md), [índice da documentação](./index.md)
