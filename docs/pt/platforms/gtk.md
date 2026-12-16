# Integrar ao GTK 3/4

[English](../../en/platforms/gtk.md) · [العربية](../../ar/platforms/gtk.md) · [Español](../../es/platforms/gtk.md) · [Français](../../fr/platforms/gtk.md) · [हिन्दी](../../hi/platforms/gtk.md) · [日本語](../../ja/platforms/gtk.md) · [한국어](../../ko/platforms/gtk.md) · Português · [Русский](../../ru/platforms/gtk.md) · [简体中文](../../zh-CN/platforms/gtk.md)

Ao usar a versão GTK da boxrig UI, é possível inserir um widget de terminal em uma aplicação GTK. É possível renderizar caracteres e imagens do terminal e integrar seleção, cópia e entrada por IME na tela GTK. O conteúdo do terminal é gerenciado pelo boxrig core, enquanto o GTK lida com o posicionamento do widget e a entrada nativa. A aplicação conecta comunicação, sincronização do modelo e processamento de quadros.

## Versão do GTK e bibliotecas necessárias

Para compilar com GTK 3, use a versão 3.24 ou posterior. Para GTK 4, use a versão 4.14 ou posterior. São bibliotecas distintas, com tipos diferentes. Vincule o aplicativo apenas à versão do GTK que ele utiliza.

| GTK | Instalação do SDK | pkg-config | Cabeçalhos públicos |
| --- | --- | --- | --- |
| 3 | `make install-gtk3 PREFIX=...` | `boxrig-gtk3` | [gtk3.h](../../../include/boxrig/gtk3.h) |
| 4 | `make install-gtk4 PREFIX=...` | `boxrig-gtk4` | [gtk4.h](../../../include/boxrig/gtk4.h) |

Consulte o [Guia de Compilação](../building.md) para preparar as dependências e saber como usar o `PREFIX`.

## Posicionar widgets

A seguir, em GTK 4, está a função que cria um widget de terminal a ser adicionado a um contêiner existente. Trata-se de um trecho da parte de geração que deve ser chamada após inicializar o GTK, o terminal e o modelo de UI. Ao posicionar o widget e conectar o processamento de quadros subsequente, é possível exibir os caracteres e imagens enviados ao terminal.

```c
#include <boxrig/gtk4.h>

boxrig_ui_status create_terminal_widget(boxrig_ui_model *model,
    BoxrigGtk4TerminalWidget **widget_out)
{
    boxrig_gtk4_terminal_widget_config config =
        boxrig_gtk4_terminal_widget_config_default();
    return boxrig_gtk4_terminal_widget_create(model, &config, widget_out);
}
```

O que é retornado é uma referência flutuante. Posicione-a no contêiner GTK em uso e gerencie a referência. No GTK 3, substitua `gtk4`/`Gtk4` em cabeçalhos, nomes de tipos e nomes de funções pelos correspondentes do GTK 3. Mantenha o terminal e o modelo por mais tempo do que o widget. As regras de posicionamento e ciclo de vida do próprio GTK seguem a [Descrição do GtkWidget](https://docs.gtk.org/gtk4/class.Widget.html).

O layout real pode ser verificado em [aplicativos GTK 3](../../../examples/boxrig_term/gtk3/application.c) e [aplicativos GTK 4](../../../examples/boxrig_term/gtk4/application.c).

Para especificar uma fonte desde a criação, passe a `boxrig_font_specification` para `initial_font` nas configurações. Se for `NULL`, será usada a fonte padrão. Dados como o nome da fonte são copiados no momento da criação. Se você estiver compartilhando uma visualização e um modelo existentes, especifique uma fonte com o mesmo tamanho de célula. Por exemplo, ao substituir um widget parado, você pode passar a especificação obtida com `get_font_specification()` do widget antigo.
É possível gerar mantendo os widgets antigos, evitando situações em que a geração falha devido à discrepância nas dimensões da fonte inicial. Os IDs de recurso das fontes registradas a partir de arquivos ou da memória são específicos de cada widget e não podem ser reutilizados em widgets novos.

## Conectar a solicitação de quadros à comunicação

O `frame_request_callback` das configurações é uma notificação para reservar o processamento para o loop principal da aplicação. Não realize renderização recursivamente a partir do callback. Agrupe as mesmas requisições e processe-as posteriormente.

Nesse processamento, avança a sessão e chama `boxrig_ui_model_synchronize()` e `boxrig_gtk4_terminal_widget_frame()` na ordem. Se o GTK apenas chamar draw ou snapshot, as alterações no core não serão sincronizadas para o modelo. `frame()` não aguarda e retorna o trabalho restante e o cronograma de animações.

Para um exemplo concreto de como conectar o estado de preparação do PTY ao loop principal do GTK, consulte a [fonte de eventos do GTK 4](../../../examples/boxrig_term/gtk4/event_source.c).

## Lidando com tamanho e rolagem

O layout é determinado de acordo com a área alocada pelo GTK. O número de linhas e colunas desejado deve ser especificado com `set_preferred_grid()`, e o resultado real do posicionamento é obtido com `get_layout()`. Após refletir a alteração do número de linhas e colunas no destino da comunicação, retorne `complete_grid_resize()` para concluir o processo.

A posição de rolagem pode ser tratada a partir de um modelo de barra de rolagem comum ao adjustment fornecido pelo widget. Caso utilize uma barra própria do aplicativo, consulte o [exemplo do GTK 3](../../../examples/gtk3/external_scrollbar.h) ou o [exemplo do GTK 4](../../../examples/gtk4/external_scrollbar.h). Estes são exemplos de cabeçalhos a serem incorporados ao aplicativo, e não programas executáveis de forma independente.

## Escolher Cairo e OpenGL

A `render_policy` padrão é Cairo. Existem configurações que desejam OpenGL e configurações que tornam o OpenGL obrigatório. Esta última falhará se o ambiente de renderização necessário não estiver disponível. Qualquer suporte a OpenGL pode ser excluído da compilação com `GTK_OPENGL=0`.

O sucesso da geração por si só não significa que a inicialização do modo de renderização foi concluída. Após o widget ser realizado e o primeiro quadro estar pronto, verifique o modo real com `get_render_state()`. Enquanto o `pending` durante a troca não for resolvido, processe os quadros e os eventos GTK. Em uma troca falha, pode ser que o modo de renderização anterior disponível seja mantido.

## Mover para outra janela

Ao mover o mesmo widget de terminal para outro contêiner, é possível manter a view, a seleção, as configurações de exibição e a sessão de comunicação com o terminal. Tanto no Cairo quanto no OpenGL, use as operações padrão de remoção e adição do GTK. Execute a movimentação a partir do loop principal do GTK após os callbacks de entrada e de renderização retornarem.

Antes de remover, mantenha uma referência ao widget com `g_object_ref_sink()` ou similar. Se o pai direto for um GtkWindow do GTK3, mova-o com `gtk_container_remove()` e `gtk_container_add()`. Se for um GtkWindow do GTK4, remova-o com o `gtk_window_set_child(window, NULL)` do pai anterior e adicione-o com a mesma função no novo pai.
Ao usar GtkBox, GtkScrolledWindow etc., utilize as APIs de remoção e adição de cada contêiner. Após a instalação, libere as referências mantidas pelo aplicativo e, se necessário, defina o foco no widget. Para o tratamento de referências, consulte [referência flutuante do GObject](https://docs.gtk.org/gobject/floating-refs.html). Para alterações na relação pai-filho, consulte [remove do GTK3](https://docs.gtk.org/gtk3/method.Container.remove.html) e [set_child do GTK4](https://docs.gtk.org/gtk4/method.Window.set_child.html).

Ao remover, encerre as conexões de entrada e as entradas não confirmadas, e, após a realocação, conecte-se à nova janela. Compare as entradas retidas pelo aplicativo com a geração de `get_input_state()` e não reenvie entradas de gerações anteriores. Descarte colagens não iniciadas e respostas antigas do clipboard. Colagens que já começaram a ser enviadas ao terminal continuarão enviando o texto restante e o aviso de término mesmo após a realocação. Se `quiesce()` for chamado para a realocação, o terminal entrará no estado de término e não poderá ser retomado.
O novo arranjo é recebido do GTK, e a alteração no número de linhas e colunas é refletida no destino da comunicação.

Os recursos de renderização do OpenGL podem ser liberados ao serem removidos. Continue o processamento de quadros mesmo após a realização com um novo pai, e verifique o modo de renderização e o estado de prontidão com `get_render_state()`. Manter o mesmo widget e manter o mesmo contexto GL são condições distintas.

O [exemplo de realocação bidirecional](../../../examples/gtk/transfer.c) é movido com F6. Gere com `make build/examples/gtk3_transfer` ou `make build/examples/gtk4_transfer`. Para a versão OpenGL, especifique `--gl` no momento da inicialização. Neste exemplo, é possível verificar a entrada e a resposta no mesmo PTY, a manutenção de seleções e configurações, e a liberação da janela antiga.

## Obter o texto a partir da tecnologia de suporte

Os widgets do GTK 3 implementam `AtkText`, e os widgets do GTK 4 implementam `GtkAccessibleText`. A publicação do texto principal está desativada por padrão. Em testes automatizados que utilizam softwares de leitura de tela ou obtenção de texto principal, especifique `accessibility_enabled = true` na configuração de geração. Durante a execução, você pode alternar com `set_accessibility_enabled()` e obter a configuração com `get_accessibility_enabled()`.
Ao desativar, retira o texto em tela já publicado e interrompe a geração de dados de texto e as notificações de alteração. Ao ativar novamente, publica a seleção atual na próxima `frame()`. Durante a saída síncrona, aguarda a publicação até que essa saída seja concluída. Não afeta recursos de suporte padrão do GTK, como menus e botões. Mesmo quando ativado, se não houver alterações no texto, nos atributos dos caracteres, no posicionamento, na seleção ou na posição do cursor, os dados de texto já publicados são reutilizados. O texto não é regenerado apenas devido à intermitência ou à exibição de texto em composição pelo IME.

Por meio do AT-SPI, é possível obter o texto em exibição, o caret correspondente ao cursor do terminal, bem como a seleção e os atributos de caracteres para cada exibição. A posição do texto em exibição é medida em unidades escalares Unicode. Células contínuas de caracteres de largura total não são somadas ao número de caracteres, e caracteres compostos têm cada um de seus escalares contados separadamente. A área de exibição dos caracteres que pode ser obtida no GTK 3 corresponde às células ocupadas pelos grafemas.

O corpo do texto não inclui a célula inteira do histórico de rolagem, incluindo as linhas dentro da área de exibição. Ele acompanha o deslocamento no histórico, a troca para telas alternativas e a reorganização do quebra de linha devido à alteração de largura. No quebra de linha automático, não são inseridos novos saltos de linha. Para saltos de linha reais e linhas em branco, é retornado LF. As células de fim de linha não utilizadas são omitidas, mas os espaços explicitamente emitidos e os espaços no início da linha são preservados. O texto em composição do IME não é incluído no corpo do texto.

Quando o aplicativo processa `frame()`, ele notifica as alterações no texto, no caret e na seleção. Durante a saída síncrona, mantém o texto imediatamente anterior e não notifica novamente o texto apenas por intermitência. Durante a notificação de exclusão, é possível consultar o texto anterior. Durante a notificação de inserção, é possível consultar o texto novo. Se o caret estiver fora da área de exibição, retorna a posição no final do texto. Não aceita movimentos do caret e alterações de seleção provenientes de tecnologias de assistência, e não gera entrada para o processo filho.

O limite máximo para o volume de texto principal e informações de posição publicados por vez é de 16 MiB. Se esse limite for ultrapassado, `frame()` retornará `BOXRIG_UI_LIMIT_EXCEEDED` e manterá o texto principal imediatamente anterior. Consulte [AtkText](https://docs.gtk.org/atk/iface.Text.html) e [GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html) para o contrato da API de obtenção.

O GTK 4 é compatível com texto, caret, seleção, atributos de caracteres e notificações de alteração a partir da versão mínima 4.14. Não oferece a obtenção de coordenadas a partir da versão 4.16, nem alterações de caret e seleção a partir da versão 4.22. Também foi verificado no GTK 4.14 a obtenção de texto por meio do AT-SPI e a geração de string de leitura em voz alta pelo Orca. Se apenas os atributos de caracteres mudarem, é possível obter os novos atributos, mas o GTK 4.14 não possui uma API pública de notificação dedicada a atributos.
As operações e notificações disponíveis seguem a [API por versão do GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html).

## Considerações sobre entrada e descarte

A seleção do IME é independente do método de renderização. Especifique suas preferências com `ime_policy` e `candidate_policy`, e verifique o caminho de entrada real e a exibição de candidatos com `get_ime_state()`. A entrada em um terminal normal e a entrada em um documento editável de propriedade do aplicativo são conexões distintas.

Se você quiser proibir temporariamente a entrada do usuário, use `set_input_enabled(widget, false)`. Isso interrompe as teclas, a confirmação do IME, a colagem e os relatórios de mouse para o terminal do widget-alvo, mas a seleção, a cópia, o deslocamento no histórico de rolagem, a renderização e a resposta do terminal continuam. Para retomar, especifique `true` na mesma função. As respostas do IME e do clipboard anteriores à proibição serão descartadas após a retomada, e as teclas pressionadas durante o período de proibição não serão enviadas até que sejam soltas.

Se não for possível adicionar o terminal de um paste já iniciado ao buffer de envio, a requisição de proibição será aceita e `BUSY` será retornado. Durante o `STOPPING` retornado por `get_input_state()`, continue o processamento normal de quadros e retome-o somente após entrar em `DISABLED`. Se a requisição for feita a partir de um callback em andamento no processamento de entrada, também será `BUSY`, mas, nesse caso, o estado não será alterado. `DISABLED` é o estado em que o terminal foi inserido no core, e não representa a conclusão do envio ao destino de comunicação.
Dados que já foram passados para o core, bem como as entradas de outros widgets que utilizam o mesmo terminal, não estão abrangidos por esta API.

Ao descartar, libere a reserva de quadros e as referências do lado da comunicação. Pare o novo processamento com `quiesce()` e só então descarte o widget. Não libere o modelo e o terminal antes disso. `quiesce()` não pode ser cancelado.

[API do GTK 3](../../../include/boxrig/gtk3/terminal_widget.h), [API do GTK 4](../../../include/boxrig/gtk4/terminal_widget.h), [índice da documentação](../index.md)
