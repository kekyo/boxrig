# Obter, selecionar e pesquisar strings do terminal

[English](../en/text.md) · [العربية](../ar/text.md) · [Español](../es/text.md) · [Français](../fr/text.md) · [हिन्दी](../hi/text.md) · [日本語](../ja/text.md) · [한국어](../ko/text.md) · Português · [Русский](../ru/text.md) · [简体中文](../zh-CN/text.md)

É possível salvar o conteúdo exibido no terminal em um arquivo, pesquisar uma string ou detectar a ocorrência de uma saída específica. Esses processos podem ser utilizados apenas com o boxrig core, sem a necessidade de abrir uma tela. Ao usar o boxrig UI, também é possível combinar seleção com o mouse, destaque dos resultados de busca e formatação dos resultados de reconhecimento.

Para salvar o conteúdo exibido, utiliza-se um snapshot. Para a busca do usuário, utiliza-se uma busca de correspondência exata. E para a detecção de saída, utilizam-se monitoramento e reconhecimento. Primeiramente, mostraremos um exemplo de extração de uma string de um terminal já criado.

## Obter string

A seguir, está a função que extrai a string da tela primary e do histórico de rolagem de um terminal já criado. Ela deve ser chamada após passar os dados recebidos para `boxrig_terminal_feed()` na aplicação. Por exemplo, no terminal do [exemplo do core no README](../../README_pt.md#interpretar-a-saída-do-terminal-sem-uma-tela), o texto `Hello`, excluindo a sequência de controle especificada em vermelho, estará contido no corpo do texto. O snapshot retornado em caso de sucesso fica sob a responsabilidade da parte que o chama.

```c
#include <boxrig/terminal.h>

boxrig_status snapshot_text(boxrig_terminal *terminal,
    boxrig_text_snapshot **snapshot_out)
{
    boxrig_text_snapshot_options options = {
        .screen = BOXRIG_TEXT_SCREEN_PRIMARY,
        .range = NULL,
        .byte_capacity = 1024u * 1024u,
        .line_capacity = 12000
    };
    return boxrig_terminal_create_text_snapshot(terminal, &options, snapshot_out);
}
```

É possível obter uma sequência de bytes UTF-8 e seu comprimento a partir de `boxrig_text_snapshot_data()`. Não presuma terminação em NUL. Use o comprimento para o armazenamento. Após a leitura, libere com `boxrig_text_snapshot_destroy()`. Mesmo que o terminal seja atualizado após a geração, o conteúdo do snapshot não se altera.

Se exceder o limite de capacidade, ocorrerá `LIMIT_EXCEEDED`, e o documento parcial não será retornado como um sucesso. Os resultados de empréstimo, como `get_cell()`, que lê temporariamente apenas as células na tela, são válidos apenas até a próxima atualização do terminal.

## Linha de exibição e linha lógica

As linhas quebradas devido à largura estreita do terminal são tratadas como uma única linha lógica. A quebra de linha normal é o delimitador de linhas lógicas. Em capturas de tela e buscas, não são adicionados caracteres às quebras de linha, e o delimitador de linhas lógicas é projetado para LF.

A posição é representada não apenas pelo número da linha na tela, mas também pelo tipo de tela, pelo ID da linha lógica, pela posição da coluna e pela revision. A tela primary contém o histórico de rolagem, enquanto a tela alternate é tratada como um documento separado. Não é possível tratar o meio de caracteres de largura ampla ou de caracteres combinados como uma fronteira de seleção livre.

## Seleção e cópia

A visualização da UI dispõe, normalmente, das APIs de seleção por escolha e de seleção por retângulo. Inicie com `begin_selection()` ou `begin_selection_with_options()` e atualize o ponto final com `update_selection()`. Ao usar o resultado do teste de colisão de acordo com o posicionamento dos caracteres, é possível alinhar a aparência e a operação, mesmo com caracteres bidirecionais.

Para alterar a forma ou a unidade durante a seleção, use `boxrig_ui_view_update_selection_with_options()`. Como as posições iniciais e finais do ponteiro são mantidas, é possível alternar da seleção normal para a seleção retangular e voltar novamente para a seleção por palavra ou linha. Mesmo que o ponto inicial ou final se mova para fora da tela, não é necessário restaurar a posição de rolagem. Ao passar o resultado do teste de colisão do novo ponto final, a forma e o ponto final são atualizados em conjunto. Se for `NULL`, o ponto final atual é usado.
É tratado como uma atualização da mesma seleção, e não ocorrem seleção vazia intermediária nem cópia para o clipboard do sistema operacional. Quando a grade, o tamanho dos caracteres, os componentes de análise ou os caracteres do ponto de partida e do ponto de chegada mantidos mudarem, essa posição será invalidada. Nesse caso, ou quando houver falha devido a exceder a capacidade ou a falta de memória, a forma e o intervalo anteriores serão mantidos.

A cópia é obtida com `boxrig_ui_view_create_selection_snapshot()`. A seleção retangular é projetada para cada linha na exibição, caracteres de largura total não são sobrepostos e LF é inserido entre as linhas. Mesmo que a aparência da seleção seja alterada, o texto principal obtido não muda.

Por padrão, a cópia retangular remove, somente dentro da seleção, células vazias que se estendem até a extremidade direita da exibição de cada linha física, bem como espaços de um único caractere (U+0020). Se houver caracteres à direita da seleção, os espaços imediatamente anteriores a eles são mantidos. Espaços de dois caracteres, NBSP e espaços acompanhados de caracteres combinados não são removidos. A verificação segue as colunas de exibição, e os caracteres restantes são emitidos na ordem lógica dentro da linha. Portanto, diferentemente de um processo que simplesmente corta o final da string, mesmo com caracteres bidirecionais, o comportamento é distinto.

Se você quiser manter o espaço em branco, defina `boxrig_ui_view_config.rectangular_copy_policy` como `BOXRIG_UI_RECTANGULAR_COPY_PRESERVE_SPACES`. O valor padrão é `BOXRIG_UI_RECTANGULAR_COPY_TRIM_TRAILING_SPACES`. Após a criação, você pode alterá-lo com `boxrig_ui_view_set_rectangular_copy_policy()` e obtê-lo com `boxrig_ui_view_get_rectangular_copy_policy()`.
Mesmo alterando a diretriz, a exibição da seleção e o intervalo permanecem inalterados, e é possível copiar novamente a partir da mesma seleção. Isso não afeta a seleção normal. Essa diretriz por unidade de exibição também se aplica à cópia para PRIMARY e para o CLIPBOARD.

Também são mantidas as linhas que ficam vazias após a remoção, e um LF é inserido entre cada linha. Por exemplo, se a segunda linha estiver vazia, resultará em `abc\n`. Se todas as três linhas estiverem vazias, resultará em `\n\n`. Não é adicionado nenhum LF extra no final. Se uma seleção com largura positiva resultar em uma string vazia, o procedimento é bem-sucedido, e o local de destino pode ser atualizado com o conteúdo vazio. A capacidade de cópia é verificada com o conteúdo após a remoção. Em caso de excedência de capacidade, falta de memória ou invalidação da seleção, o conteúdo parcial não é retornado. O chamador deve manter o clipboard existente.

Se os limites das colunas à esquerda e à direita coincidirem ao atualizar um retângulo, a seleção ficará vazia e manterá o ponto inicial. A atualização será bem-sucedida. Mova o ponteiro para a esquerda ou para a direita para continuar a seleção a partir do mesmo ponto. Nesse estado, as consultas de linhas e intervalos retornam 0 resultados e não há nada a desenhar. A cópia retorna `BOXRIG_UI_UNAVAILABLE`. Preserve o conteúdo da área de transferência. Chame `clear_selection()` para limpar a seleção e o ponto inicial.

Os pontos extremos do retângulo são mantidos com o ID de linha lógica e a posição de início da linha física. Após o deslocamento, sincronize o modelo e atualize o ponto final com o resultado do novo teste de colisão. Os números de linha na tela para seleção e fatiamento de linha correspondem a `anchor_visual_row_valid`, `focus_visual_row_valid`, `visual_start_row_valid` e `visual_row_valid`.
Se estes forem `false`, a linha-alvo está fora da tela ou em uma tela oculta, e o valor do número da linha é 0. `row_sequence` representa a ordem a partir do início de todo o retângulo, incluindo as áreas fora da tela.

Um retângulo pode ser estendido para ser mais longo que a altura da tela, incluindo o histórico de rolagem mantido. O componente de renderização nativo conecta à vista a mesma análise de caracteres que ocorre na exibição. Mesmo em linhas que nunca foram exibidas, os caracteres de largura total e os caracteres combinados não são divididos, e a coluna de exibição de caracteres bidirecionais é mapeada ao texto principal. A cópia abrange todo o retângulo, inserindo LF entre cada linha física, incluindo as linhas quebradas. A renderização ocorre apenas na parte atualmente visível.

Em componentes de renderização próprios, crie o manipulador do componente de análise com `boxrig_ui_fragment_layout_provider_create()` e registre-o em `boxrig_ui_view_set_fragment_layout_provider()`. A função de análise retorna a correspondência completa de colunas para a tela e a linha física especificadas, com posse. Não é necessário alterar a posição de exibição nem realizar renderização. É proibido atualizar o terminal durante a análise, reentrar em operações de seleção ou descartar o manipulador.
Registre também a função que retorna a revisão das condições de análise e, ao alterar a fonte ou a direção do texto, atualize o valor para algo distinto de zero. Os retângulos criados com as condições antigas ficarão `STALE` e não poderão mais ser copiados.

O proprietário do componente de análise chama `boxrig_ui_fragment_layout_provider_destroy()` ao finalizar. A vista mantém a referência, mas não chama funções de análise ou contextos após a destruição. É permitido que a vista termine primeiro. A substituição ou a remoção do registro é uma condição para que o retângulo existente seja invalidado. Se você desejar herdar a seleção existente no primeiro registro, use um componente de análise com a mesma política de exibição. As informações de posição dos caracteres exibidos antes da substituição são mantidas até que a próxima renderização seja finalizada.
No entanto, a nova seleção utilizará o resultado da análise após a substituição.

Os resultados da análise são tratados linha por linha, e o limite para uma linha também é verificado com `maximum_retained_layout_bytes`. Ao número de linhas a serem mantidas na seleção, à faixa de texto principal e ao tamanho da cópia são aplicados, respectivamente, os limites das configurações da exibição. Em caso de ultrapassamento do limite ou de falha na análise ou na reserva, a seleção até então feita não é substituída pelos resultados parciais. Ela é mantida. Linhas não ASCII fora da tela que não possuem nem componentes de análise nem layout de exibição têm a atualização recusada com `UNAVAILABLE`.

Para examinar a célula do histórico de rolagem sem mover sua posição de exibição, use `boxrig_terminal_get_text_fragment_cell()`. `boxrig_terminal_resolve_text_fragment_cell()` também normaliza as células contínuas de caracteres de largura variável para o início do caractere e retorna o intervalo de todo o caractere. Como o índice da linha física pode mudar com a atualização do terminal, ao salvá-lo, verifique o ID da linha lógica em relação à revisão.

O processo de passar o resultado da seleção para o SO e a solicitação OSC 52 proveniente de um aplicativo dentro do terminal são distintos. Para a autorização e o processamento de conclusão do último, consulte [Integração com o Host](./host-integration.md).

## Pesquisar por correspondência exata

No core, a busca é criada com `boxrig_terminal_create_text_search()` e é prosseguida passando um limite superior positivo de carga de processamento para `boxrig_text_search_resume()`. Na UI, `boxrig_ui_view_begin_search()` e `resume_search()` gerenciam o estado da busca e a destaque dos resultados.

A string de busca realiza correspondência exata em unidades de byte UTF-8. É possível especificar se a busca deve ser frontal ou posterior, a partir da posição inicial, ou se deve contornar uma única vez além da posição inicial. A ignoração de maiúsculas e minúsculas, a normalização Unicode e a busca com qualquer expressão regular não estão incluídas nesta API de busca.

Os resultados são "Em andamento", "Coincidente" e "Não encontrado". Se for "Em andamento", retorne o controle para o loop de eventos e continue. Se a posição de exibição for movida com `reveal_search_result()` após a coincidência, sincronize o modelo e então realize a renderização.

## Monitorar o aparecimento de string

Especifica para `register_text_monitor()` a string, a tela a ser monitorada e se o conteúdo existente no momento do registro deve ser incluído. `FUTURE_ONLY` notifica apenas as correspondências geradas por alterações no texto após o registro. O deslocamento da posição de exibição ou a requebra com o mesmo texto não constituem novas ocorrências.

`EXISTING_AND_FUTURE` é verificado primeiro a partir de um snapshot com o texto principal fixado no momento do registro. Ao passar o limite de carga de processamento para `dispatch_text_monitors()` e prosseguir com a varredura, as correspondências existentes são publicadas na ordem dos documentos primary e alternate, e as correspondências geradas nesse intervalo são publicadas na ordem de alteração. O evento contém informações que distinguem o conteúdo existente das novas ocorrências. O aplicativo faz um peek no evento e o consome após o processamento.
Não serão chamados callbacks do aplicativo durante a análise.

Mesmo que as notificações tenham sido perdidas devido à falta de espaço, a entrada do terminal e a atualização da tela continuarão. Quando `text_monitor_needs_rescan()` se tornar verdadeiro e houver espaço na fila de notificações, `RESCAN_REQUIRED` será recebido. O aplicativo deve processar os eventos restantes e chamar `rescan_text_monitor()` para rastrear novamente o texto atual. O estado que exige reescaneamento permanecerá até que seja bem-sucedido. O que pode ser obtido com o reescaneamento são as correspondências atuais. Strings que apareceram e desapareceram enquanto as notificações estavam perdidas não podem ser restauradas.

A capacidade de monitoramento é especificada em `boxrig_terminal_config` ao gerar o terminal.

| Alvo | Limite padrão | Tratamento em caso de excedência |
| --- | --- | --- |
| Número de registros/Total de strings registradas | 32 itens/256 KiB | Recusar o registro e não deixar um estado de registro intermediário |
| Captura de conteúdo existente | 8 MiB, 262.144 linhas lógicas | Recusar o registro ou a nova varredura e não retornar o texto intermediário como bem-sucedido |
| Novas ocorrências a serem mantidas durante a varredura inicial | 1.024 por monitoramento | Será necessária uma nova varredura |
| Fila de notificações a ser passada ao aplicativo | 4.096 itens em todo o terminal | Será necessária uma nova varredura |
| Conteúdo a ser registrado a partir de uma única alteração de texto | 1 MiB, 4.096 linhas lógicas | Continuar atualizando a tela. Será necessária uma nova varredura |

## Conectar os resultados de reconhecimento à decoração e às operações

`register_text_recognizer()` é uma API de expressão regular com escopo limitado para detectar URLs etc. A sintaxe aceita é a seguinte.

| Sintaxe | Significado |
| --- | --- |
| Caracteres UTF-8, `.` | O próprio caractere, um único valor escalar Unicode arbitrário |
| Classe de caracteres, intervalo, negação | Correspondência com o conjunto de caracteres especificado |
| Grupo, seleção | Agrupar expressões, escolher entre múltiplas expressões |
| `?`, `*`, `+`, `{m}`, `{m,n}` | Repetição. Também há um limite superior para a especificação finita |
| `^`, `$` | Início e fim da linha lógica |
| `\n`, `\r`, `\t`, `\\`, `\u{scalar}` | Quebra de linha, retorno, tabulação, barra invertida, valor escalar especificado |
| `\d`, `\s`, `\w` | Dígitos ASCII, espaços em branco, caracteres de palavra |

Não é possível usar expressões que também correspondam a texto vazio, referências retroativas, antecipação e pós-leitura, recursão, nem classes de caracteres dependentes da localização. Também não é realizada a normalização Unicode nem a equiparação entre maiúsculas e minúsculas. Em caso de falha no registro, verifique o diagnóstico e a posição dos bytes dentro do padrão.

O reconhecimento é realizado para cada linha lógica com quebras conectadas, sem ultrapassar quebras normais. É selecionada a primeira correspondência a partir da esquerda. Se houver múltiplas com a mesma posição de início, utiliza-se a correspondência mais longa. As correspondências não se sobrepõem, e as extremidades são limitadas às fronteiras de grafemas que não fragmentam o caractere de junção.

Durante o registro, especifique a compilação, o comprimento da linha, o número de resultados e o limite de memória retida. Com os valores padrão de `boxrig_text_recognizer_limits_default()`, é possível lidar com até 1 MiB e 1.048.576 colunas por linha, até 4.096 correspondências por linha e até 65.536 correspondências para o reconhecedor como um todo. Divida o processamento com `resume_text_recognizers()` e obtenha os eventos e os resultados atuais.
O limite de tamanho do documento será verificado no processo de continuação após o registro. Mesmo que o registro seja bem-sucedido, se o documento exceder o limite, será notificado `SCOPE_INCOMPLETE`. Todos os resultados notificados já estão finalizados, mas pode haver processos pendentes para liberar resultados antigos. Continue até que `more_work_out` se torne false. O limite de volume de trabalho não é uma restrição de tempo de execução. A alocação de memória e a geração de uma única captura, entre outras operações, não serão divididas durante o processo.

Se você definir anotações de texto na UI para o intervalo reconhecido, será possível aplicar cores e sublinhados. Ao receber `RESCAN_REQUIRED`, remova as decorações feitas por esse reconhecedor e execute uma nova varredura. Um `SCOPE_INCOMPLETE` cujo comprimento da linha ou número de correspondências atingiu o limite não representa um resultado completo. Mesmo que `INCOMPLETE` ou `STALE` sejam retornados ao consultar o resultado, não aplique o resultado anterior ao texto atual.
Ao clicar, o aplicativo consulta o resultado atual da detecção e, em seguida, executa a operação.

A busca de correspondência exata, o monitoramento de strings e o reconhecimento por expressão regular são APIs separadas. Não é possível usar o protótipo anterior de busca por conversão como a funcionalidade de busca atual.

## Tratamento da posição e do volume de processamento após a atualização

Os snapshots mantêm o texto original no momento da obtenção, mas o cursor de busca e a faixa são afetados pelas atualizações do terminal. Se `STALE` for retornado, não aplique a posição anterior diretamente ao texto atual. Escolha, conforme o uso, a obtenção novamente, a busca novamente ou a reconfirmação por meio de `rebase_text_range()`.

O limite de volume de processamento é especificado como um número inteiro, como o número de células ou bytes a serem varridos. Divida o trabalho em limites menores e processe também a entrada e a renderização. Ao distinguir entre falta de capacidade, intervalo inválido e resultados antigos, é possível lidar com um histórico de rolagem longo sem interromper a UI.

[API do núcleo](../../include/boxrig/terminal.h), [API de seleção e busca da UI](../../include/boxrig/ui/view.h), [índice da documentação](./index.md)
