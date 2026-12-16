# Manipulação da posição de rolagem e das barras

[English](../en/scrollbars.md) · [العربية](../ar/scrollbars.md) · [Español](../es/scrollbars.md) · [Français](../fr/scrollbars.md) · [हिन्दी](../hi/scrollbars.md) · [日本語](../ja/scrollbars.md) · [한국어](../ko/scrollbars.md) · Português · [Русский](../ru/scrollbars.md) · [简体中文](../zh-CN/scrollbars.md)

Com o boxrig UI, você pode rolar a tela para ler o histórico e voltar à posição atual da saída. Use a barra de rolagem padrão do componente ou conecte a do aplicativo. O boxrig core gerencia os limites do histórico e a posição atual. Você pode consultar e alterar esses valores pela UI.

## Manipulação da posição de rolagem

A seguir, está a função que retorna ao local de saída atual o local de visualização da UI gerenciado de forma independente pelo aplicativo. Forneça o local de visualização já criado e sincronizado, bem como um ponteiro para uma variável `bool` que indica se houve movimento. Se você usar as barras de componentes padrão, prossiga para [Configuração das barras padrão](#configurar-a-barra-padrão).

```c
#include <boxrig/ui.h>

boxrig_ui_status scroll_to_output(boxrig_ui_view *view, bool *changed_out)
{
    return boxrig_ui_view_apply_scrollbar_action(
        view, BOXRIG_SCROLLBAR_BOTTOM, 0, changed_out);
}
```

Se você estiver visualizando parte do histórico de rolagem, será movido para a posição mais recente. Se já estiver na mesma posição, não houver histórico ou estiver na tela alternate, nada mudará. O resultado será verificado tanto no valor de retorno quanto em `changed_out`.

A função `apply_scrollbar_action()` também sincroniza o modelo quando a posição é alterada. O aplicativo prossegue com o processamento do quadro solicitado e realiza a renderização da nova posição. Com `get_scrollbar_state()`, é possível obter os seguintes estados.

| Estado | Significado |
| --- | --- |
| `history_rows` | Número de linhas do histórico de rolagem após o recorte |
| `viewport_rows` | Número de linhas da área de exibição |
| `viewport_offset` | Número de linhas retrocedidas em direção ao histórico a partir da posição atual de saída |
| `position` | Posição, com o item mais antigo como 0 e a posição atual de saída como `history_rows` |
| `enabled` | Se o histórico pode ser navegado na tela atual |
| `revision` | Número atualizado quando o estado mudar |

Os 5 primeiros itens estão dentro de `state.model`. As visualizações do mesmo modelo compartilham a posição de rolagem e a revision. A comparação de revision é válida apenas enquanto o mesmo modelo estiver ativo.

## Alterar a capacidade do histórico de rolagem

O limite máximo de histórico de rolagem a ser salvo na tela primária é medido em linhas físicas. É possível alterá-lo durante a execução com `boxrig_terminal_set_scrollback_capacity()`, e o valor atual é obtido com `boxrig_terminal_scrollback_capacity()`. Ao aumentar, o histórico existente é mantido. Ao diminuir, a linha mais antiga é descartada imediatamente. Se 0 for especificado, o histórico é excluído. O valor máximo permitido é `BOXRIG_SCROLLBACK_CAPACITY_MAX`. Em caso de falha devido ao excedimento do limite ou à falta de memória, a capacidade, o histórico, a posição de exibição etc. não são alterados.
Se o core for alterado diretamente, sincronize o modelo de UI em uso antes de prosseguir com o processamento de quadros.

## Selecionar o método de compactação do histórico de rolagem

O terminal logo após a geração mantém o histórico de rolagem sem compressão. Para reduzir a memória utilizada pelo histórico fora da tela, selecione o método para cada terminal com `boxrig_terminal_set_scrollback_compression()`.

| Valor especificado | Modo de salvamento |
| --- | --- |
| `BOXRIG_SCROLLBACK_COMPRESSION_NONE` | Sem compressão (padrão) |
| `BOXRIG_SCROLLBACK_COMPRESSION_PACKED` | Formato proprietário que agrupa os caracteres e atributos de cada célula por linha |
| `BOXRIG_SCROLLBACK_COMPRESSION_DEFLATE_LEVEL_1` | Comprimir as linhas no formato proprietário de forma agrupada com DEFLATE nível 1 |

O histórico de rolagem que já está armazenado também é alvo da troca. Se não for possível alocar a memória necessária para a troca, `BOXRIG_STATUS_OUT_OF_MEMORY` será retornado, e o histórico poderá ser consultado no modo original. A configuração atual é obtida com `boxrig_terminal_scrollback_compression()`.

A linha em exibição e a tela de destino da escrita são não compactadas em qualquer modo. Para rolagem, cópia da seleção e pesquisa, são utilizadas as APIs existentes.

## Configurar a barra padrão

As diretrizes de exibição são ALWAYS, AUTO e NEVER. O prefixo da constante é `BOXRIG_UI_SCROLLBAR_`. O ALWAYS padrão reserva sempre a área e a torna inválida quando não for possível mover. O AUTO exibe apenas quando for possível navegar pelo histórico de rolagem, e o NEVER devolve a largura para o corpo do texto.

Configure com `set_scrollbar_visibility()` de cada componente e obtenha a solicitação e a configuração real com `get_scrollbar_visibility()`. Se `pending` for verdadeiro, as alterações de configuração ou de número de linhas e colunas ainda não foram concluídas. Mesmo que a barra seja ocultada, o histórico de rolagem não é eliminado, mas o número de colunas do conteúdo principal pode mudar.

No X11 e no Win32, é possível escolher entre a barra filho nativa ou a barra dentro da área de renderização usando `scrollbar_presentation` nas configurações de geração. Ao gerar com NONE, a barra padrão não é adicionada apenas alterando a política de exibição. O padrão no Wayland é a barra dentro da área de renderização.

No GTK, antes de adicionar o widget de terminal ao pai, gera-se o contêiner padrão com `create_scroll_container()`. A aplicação deve assumir a referência flutuante retornada e posicionar o contêiner. Não sobrescreva de forma própria a estratégia de exibição do lado do GTK após a criação. Utilize as configurações do boxrig.

## Conectar a barra do lado do aplicativo

Lê o estado no processamento de quadros e atualiza apenas o intervalo e a posição da barra quando a revision mudar. Caso o core seja alterado diretamente, o modelo é sincronizado primeiro. Apenas a obtenção do estado não consome alterações de posição nem informações de renderização novamente.

As operações de barra são convertidas para LINE_UP/DOWN, PAGE_UP/DOWN, TOP, BOTTOM e POSITION. O valor de POSITION é uma posição absoluta, com o mais antigo sendo 0. Nas demais operações, o parâmetro de posição não é usado.

Certifique-se de que as notificações que refletem o status na barra não se tornem novamente operações no terminal. Os exemplos de conexão para [X11](../../examples/x11/external_scrollbar.h), [Win32](../../examples/win32/external_scrollbar.h), [GTK 3](../../examples/gtk3/external_scrollbar.h), [GTK 4](../../examples/gtk4/external_scrollbar.h) e [Wayland](../../examples/wayland/external_scrollbar.h) incluem esse processamento.

## Alterar configuração e escala

A largura reservada pela barra padrão é em pixels no X11 e no Win32, e em pixels lógicos no GTK e no Wayland. O padrão do Wayland nativo é de 14 pixels lógicos. Nas barras externas, o posicionamento e o zoom são gerenciados pelo aplicativo.

Se houver conflito entre as alterações, retorna `BUSY` e não aceita a nova diretriz. Após aceitá-la, conclui as alterações normais de quadro de eventos e de número de linhas e colunas. Se a barra for ocultada durante um arraste, esse arraste é encerrado, e os eventos de liberação restantes não são encaminhados para a entrada do terminal.

## Verificar no demo

É possível iniciar o [terminal incluído](./boxrig_term.md) especificando `BOXRIG_SCROLLBAR=auto`, entre outros. Se for especificado, Ctrl+Shift+F9 alterna entre ALWAYS, AUTO e NEVER. Se não for definido, o valor é ALWAYS, e esse atalho não é aplicado.

Para controles desenhados de forma personalizada, você pode usar `boxrig_scrollbar_calculate_thumb()` e `position_from_thumb()`. Consulte a [cabeçalho pública](../../include/boxrig/ui/scrollbar.h) para as definições e o significado de cada estado.

[índice da documentação](./index.md)
