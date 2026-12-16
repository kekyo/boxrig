# Tratamento de solicitações do terminal para o host

[English](../en/host-integration.md) · [العربية](../ar/host-integration.md) · [Español](../es/host-integration.md) · [Français](../fr/host-integration.md) · [हिन्दी](../hi/host-integration.md) · [日本語](../ja/host-integration.md) · [한국어](../ko/host-integration.md) · Português · [Русский](../ru/host-integration.md) · [简体中文](../zh-CN/host-integration.md)

De acordo com a sequência de controle enviada por um programa que roda no terminal, é possível alterar o título da janela ou utilizar o clipboard e as notificações da área de trabalho. A análise das requisições é feita pelo boxrig core, enquanto a operação efetiva no SO é realizada pela aplicação que incorpora o terminal. Assim como na renderização e na recepção de entrada, a aplicação pode escolher quais operações permitir e como se conectar ao SO.

## Receber solicitações como títulos

A função `boxrig_terminal_host_item_peek()` lê a primeira solicitação. É possível obter o tipo, os flags, o payload com o comprimento e, se necessário, o ID da solicitação. Como os dados emprestados permanecem válidos até a próxima alteração no terminal, copie o conteúdo necessário caso os mantenha de forma assíncrona.

A seguir, está a função que processa o primeiro item em uma aplicação que não oferece integração com o SO. Ao passar o terminal após a inserção dos dados recebidos, ela retira o pedido da fila e, se uma resposta de conclusão for necessária, retorna "não disponível". Também pode ser usada em uma configuração composta apenas pelo core, sem janela.

```c
#include <boxrig/terminal.h>

boxrig_status discard_host_item(boxrig_terminal *terminal)
{
    boxrig_host_item item;
    if (!boxrig_terminal_host_item_peek(terminal, &item))
        return BOXRIG_STATUS_OK;

    /* Copy the ID before consuming the borrowed queue item. */
    uint64_t request_id = item.request_id;
    boxrig_status status = boxrig_terminal_host_item_consume(terminal);
    if (status != BOXRIG_STATUS_OK || request_id == 0) return status;
    return boxrig_terminal_complete_host_request(terminal, request_id,
        BOXRIG_HOST_REQUEST_UNAVAILABLE, NULL, 0);
}
```

O ID de requisição de itens que não exigem uma resposta de conclusão, como títulos e sinos, é 0. O título contém o alvo da janela/ícone e os flags de salvamento e restauração.

## Tratamento de solicitações de alteração do número de linhas e colunas

`CSI 8 ; rows ; columns t` é notificado como `BOXRIG_HOST_ITEM_GRID_RESIZE`. O tipo de `item.grid_resize` é `boxrig_grid_size_request`, que mantém as especificações para cada linha e coluna. Esse valor pode ser copiado diretamente e mantido.

| Especificação | modo | Interpretação no host |
| --- | --- | --- |
| Omitir | `BOXRIG_GRID_SIZE_KEEP` | Manter as dimensões atuais durante o processamento |
| Inteiro positivo | `BOXRIG_GRID_SIZE_EXPLICIT` | Número de linhas e colunas especificados em `cells` |
| `0` | `BOXRIG_GRID_SIZE_DISPLAY` | Determinar o número de linhas e colunas a partir das dimensões da tela |

Por exemplo, `CSI 8 ; ; 132 t` mantém o número de linhas e solicita 132 colunas. A distinção entre omissão e `0` segue as [especificações do XTerm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html). Os valores explícitos vão de `1` a `UINT32_MAX`, e o core não redimensiona a tela nem o histórico ao recebê-los. O aplicativo deve verificar as permissões e os limites de recursos, e definir o número real de linhas e colunas.

Na UI comum, é possível passar o número de linhas e colunas permitido para `boxrig_ui_view_set_preferred_grid()` da view que possui authority de layout. Ajustam-se as dimensões da janela com a ação de layout e a revisão existentes, e a grade definida é refletida no core e no canal de comunicação. Caso se recuse, basta consumir o host item. O ID da requisição é `0`, e não é necessário chamar a API de conclusão nem enviar resposta ao terminal.
O adaptador de host X11 e Win32 padrão e o terminal incluído consomem sem aplicar alterações de tamanho provenientes do destino da comunicação. Aplicativos que utilizam uma política própria devem tratar este item ao processar a fila do host.

Se a fila do host estiver cheia, o `feed()` retornará `WOULD_BLOCK`, assim como em uma solicitação normal. Após processar a fila, reenvie os dados não consumidos a partir de `consumed_out`.

## Retornar resposta e conclusão

Uma requisição que precisa ser concluída retorna o resultado apenas uma vez para o mesmo ID após ser consumida. É possível distinguir entre sucesso, recusa de acordo com a política do aplicativo e indisponibilidade como ambiente.

Para manter a ordem de resposta, as solicitações de leitura podem fazer com que transmissões subsequentes sejam aguardadas. Retorne "concluído" também para solicitações que não forem executadas. Não é possível retornar "concluído" para IDs que permanecerem na fila, IDs desconhecidos ou IDs já concluídos. Os dados de leitura em caso de sucesso têm um limite de tamanho indicado pela solicitação.

## Manipulação do Área de Transferência

No OSC 52, são recebidas solicitações de leitura e gravação. Consideramos separadamente o ajuste da capacidade de recebimento e o acesso à área de transferência no sistema operacional. O aplicativo concede permissão de acordo com o propósito de uso e retorna o resultado da leitura ou uma recusa.

A colagem normal a partir da UI também pode se tornar assíncrona. Ao finalizar, interrompa o processamento de modo que o aviso de conclusão não faça referência a terminais ou janelas já descartados. Ao usar a interrupção e o descarte de componentes padrão, siga o contrato de cada ambiente.

## Manipulação de links e diretório de trabalho

O URI do OSC 7 é o diretório de trabalho reportado pelo destino da comunicação. O link do OSC 8 é informação associada à célula. Em ambos os casos, o simples fato de recebê-los não resulta em alteração do diretório do host nem em inicialização de um navegador.

Para a operação de abrir um link, conecte a operação escolhida pelo aplicativo, como um clique do usuário. O tipo de URI permitido e o método de inicialização também são definidos pelo aplicativo. Consulte [boxrig_term](./boxrig_term.md) para as operações específicas do terminal associado.

## Conectar notificações da área de trabalho

As notificações do OSC 99 possuem condições de exibição, como título, corpo, identificador, nível de urgência e foco. É possível conectar os requisitos normalizados do core a uma [API comum de disparo de notificações](../../include/boxrig/ui/notification_dispatch.h) e a provedores específicos de cada ambiente.

O provider de notificações do Linux é um módulo opcional que usa GLib/GIO. Instale-o com `make install-notification PREFIX=...` e vincule `boxrig-notification`. O uso apenas de widgets GTK não torna o provider de notificações obrigatório. Por favor, também trate o resultado quando não houver serviço de notificações.

## Permitir dados de imagem externos

A transferência de arquivos de imagens Kitty ou de memória compartilhada não é uma funcionalidade do core para abrir diretamente qualquer arquivo. O `GRAPHICS_DATA` solicitação inclui nome, offset, tamanho, capacidade, solicitação de exclusão após a leitura, entre outros. O host decide se permite a leitura e a exclusão e, em seguida, retorna o resultado.

Mesmo ao usar a [API auxiliar POSIX](../../include/boxrig/posix.h), a política de permissão é responsabilidade da parte que faz a chamada. Não confunda se os dados foram lidos, se a exclusão foi autorizada ou se o status de conclusão foi retornado ao terminal.

## Definir a política de permissões do aplicativo

As funcionalidades que afetam o ambiente do usuário são autorizadas individualmente de acordo com o uso do aplicativo. Por exemplo, se for destinado exclusivamente à exibição de logs, é possível configurar o sistema para refletir apenas o título e desativar a leitura do clipboard e o uso de dados de imagem externos.

O limite de tamanho do core não substitui a permissão do host. Além disso, as configurações iniciais escolhidas pelo terminal anexo não constituem a diretriz de toda a biblioteca. Por favor, implemente a ordem das requisições em espera, das respostas não enviadas e do encerramento em conjunto com a [sessão de comunicação](./sessions.md).

[API de solicitação do host](../../include/boxrig/terminal.h), [índice da documentação](./index.md)
