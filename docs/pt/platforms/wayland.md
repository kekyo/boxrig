# Integrar ao Wayland nativo

[English](../../en/platforms/wayland.md) · [العربية](../../ar/platforms/wayland.md) · [Español](../../es/platforms/wayland.md) · [Français](../../fr/platforms/wayland.md) · [हिन्दी](../../hi/platforms/wayland.md) · [日本語](../../ja/platforms/wayland.md) · [한국어](../../ko/platforms/wayland.md) · Português · [Русский](../../ru/platforms/wayland.md) · [简体中文](../../zh-CN/platforms/wayland.md)

Ao usar a versão nativa do Wayland da boxrig UI, é possível exibir o terminal como filho de uma surface de propriedade do aplicativo. Trata-se de uma configuração que combina renderização no Wayland e recebimento de entrada no boxrig core, que gerencia o conteúdo do terminal. É utilizada quando se deseja montar o loop de eventos do Wayland sem passar pelo GTK. O aplicativo gerencia o display, a fila de eventos dedicada, a surface pai e a configuração de nível superior.

## Protocolos e bibliotecas necessários

Para compilar, utiliza-se Wayland, xkbcommon, Pango/Cairo e wayland-protocols, que está fixado no repositório. Prepare o SDK em `make install-wayland PREFIX=...` e você poderá fazer a vinculação com as informações pkg-config do `boxrig-wayland`. Para mais detalhes, consulte o [Guia de Compilação](../building.md).

O protocolo obtido em tempo de execução varia conforme o compositor. Até que as funcionalidades obrigatórias estejam disponíveis, o contexto permanecerá em inicialização, e as funcionalidades de entrada e de escala não suportadas serão identificadas por meio do diagnóstico. A definição do protocolo também pode ser consultada nos [wayland-protocols fixos](../../../deps/wayland-protocols).

## Preparar a superfície e os componentes

A seguir, está um exemplo de função que cria uma surface filho para posicionar um terminal dentro de uma surface pai já preparada. Além da surface pai, do terminal e do modelo de UI, prepara-se um contexto que contém as informações de conexão do Wayland.

Ao passar a conexão e a fila dedicada para `boxrig_wayland_context_create()`, ele começa a consultar o registry de forma assíncrona. A própria função de geração não realiza nem roundtrip nem leitura de eventos. Somente após processar os eventos e o context ficar em READY é que a próxima parte de geração é chamada. Para `animations`, passa-se o [runtime de animação](../blinking.md) a ser usado na mesma loop.

```c
#include <boxrig/wayland.h>

boxrig_ui_status create_terminal_surface(boxrig_wayland_context *context,
    struct wl_surface *parent, boxrig_ui_model *model,
    boxrig_ui_animation_runtime *animations,
    boxrig_wayland_terminal_component **component_out)
{
    boxrig_wayland_terminal_component_config config =
        boxrig_wayland_terminal_component_config_default();
    config.animation_runtime = animations;
    return boxrig_wayland_terminal_component_create(
        context, parent, model, &config, component_out);
}
```

O componente possui surface e subsurface filhos. Ele empresta a surface pai, o contexto e o modelo. A API atual adota o padrão de surface filho, e a renderização em qualquer surface existente não é tratada pela mesma API de geração.

## Espera por eventos e renderização

Após o dispatch da fila dedicada, chame `boxrig_wayland_context_dispatch()` e processe as notificações recebidas. Após sincronizar as alterações provenientes da comunicação com o modelo, chame o `frame()` do componente.

O envio para o display é efetuado pelo aplicativo, que realiza o flush e comunica o sucesso a `boxrig_wayland_context_note_flushed()`. Para o procedimento de espera do Wayland, incluindo a preparação para leitura e o cancelamento, consulte a [loop de eventos real](../../../examples/boxrig_term/wayland/event_loop.c). Os prazos para display,PTY, área de transferência,IME, repetição de teclas e intermitência são agrupados em uma única espera.

Mesmo que `frame_pending` seja verdadeiro, se `additional_dispatch` for falso, pode haver um caso em que se esteja aguardando o release do buffer ou o callback de frame. Repetir a renderização durante esse período não fará com que o processo avance.

## Tamanho, Escala e Decoração

A posição e as dimensões passadas para `allocate()` são coordenadas lógicas da surface. O componente prepara o destino de renderização em pixels físicos de acordo com o fator de saída. Ele lida com fatores inteiros e, quando disponível, com o fractional scale.

Na alteração de posicionamento de um filho, pode ser necessário um commit do pai. Em conformidade com a solicitação extraída por `take_host_action()`, o aplicativo faz o commit do pai e, em seguida, retorna a mesma revisão para `complete_parent_commit()`. O boxrig não fará commit arbitrariamente em um pai que esteja sendo emprestado.

A decoração de nível superior é responsabilidade do aplicativo. O demo incluso utiliza o libdecor em ambientes disponíveis, mas isso não é um requisito obrigatório para usar os componentes do boxrig.

## Mover para outra superfície pai

Com `boxrig_wayland_terminal_component_request_reparent(component, parent, &revision)`, é possível solicitar a realocação para a superfície pai da mesma conexão. Isso se aplica a componentes que concluíram sua primeira configuração. Tanto na renderização com memória compartilhada quanto no OpenGL, mantém-se a superfície filho, a view, a seleção, as configurações de exibição, o terminal e a sessão de comunicação.
Indique uma superfície pai válida. A própria superfície e suas descendentes não podem ser usadas como pai.

`OK` indica a aceitação do pedido. Como a relação com o antigo pai é rompida no momento da aceitação, o antigo pai pode ser descartado nesse instante. Mantenha o novo pai ativo após a conclusão da realocação, até que o próximo pedido de realocação seja aceito ou o componente seja descartado. A superfície filho ficará temporariamente oculta durante a realocação. As condições de relação pai-filho e de commit seguem a [especificação Wayland de subsurface](https://wayland.freedesktop.org/docs/html/apa.html#protocol-spec-wl_subsurface).

Prossiga com o `frame()` normal e comite o `action.parent` retornado por `take_host_action()`. Retorne a revisão desse pedido para `complete_parent_commit()` e continue o dispatch da fila e do contexto. Quando a `effective_reparent_revision` do diagnóstico corresponder à revisão no momento do pedido, o servidor já processou a alteração de pai.
Por favor, distinga isso da conclusão da exibição na tela. Nas notificações de conclusão de revisões antigas, a nova realocação não é concluída.

Durante o processamento de entrada, renderização e posicionamento, ou durante outra movimentação, retorna `BUSY` e mantém o estado anterior. Tente novamente após o pressionamento de teclas ou do mouse, a entrada não confirmada e a colagem serem concluídas. Em caso de falha antes da aceitação, o pai anterior é mantido. Se a preparação de uma nova relação após a aceitação falhar devido à falta de recursos, tente novamente com `frame()` mantendo a solicitação. Ao se desconectar, prossiga com o processo de encerramento normal.

Os dados de entrada em processo de realocação são descartados, e os dados de entrada da geração anterior que estavam em espera no aplicativo também não são reenviados. Se o foco do teclado for colocado no pai especificado enquanto se aguarda a conclusão, a entrada será retomada após a conclusão. Caso contrário, o aplicativo deve definir o foco no destino da realocação. Após a realocação, a transferência de entrada para o pai também será aplicada apenas ao pai especificado explicitamente. Quando a disposição do destino for definida, passe-a para `allocate()` e reflita a alteração do número de linhas e colunas no destino da comunicação.

O [exemplo de movimentação bidirecional](../../../examples/wayland/transfer.c) é movido com F6. É possível gerar a versão de memória compartilhada com `make build/examples/wayland_transfer` e a versão OpenGL com `make build/examples/wayland_transfer_opengl`.

## Entrada e Área de Transferência

O AUTO padrão prioriza a entrada via compositor quando a política de sugestões for diferente de CLIENT e a text-input-v3 version 2 estiver disponível. Caso contrário, detecta automaticamente o IBus e o fcitx 5/4. Também é possível especificar explicitamente o caminho de entrada a partir do aplicativo. Os resultados das strings periféricas, da exibição de sugestões e do caminho de entrada são verificados a partir do contexto e do diagnóstico do componente.

O FD para transferência para o clipboard é obtido em `prepare_wait_sources()` e o estado de preparo é passado para `dispatch_wait_sources()`. Como o FD é emprestado, não o feche. Após Wayland ou após o dispatch da transferência, os objetos de espera são recuperados. Para a conexão direta com o IME, também são usados `prepare_ime_poll()` e `dispatch_ime_poll()`.

A API que impede a entrada enviada de um componente para o terminal é `boxrig_wayland_terminal_component_set_input_enabled(component, false)`. A cada proibição e retomada, a geração de entrada muda, e teclas em espera, confirmação do IME, clipboard em recebimento e colagem não iniciada são desativadas. Teclas pressionadas durante a proibição não são enviadas até serem soltas.
A seleção, a cópia, o deslocamento no histórico de rolagem, as operações locais de teclado e mouse, a renderização e as respostas às consultas ao terminal continuarão.

Se não for possível inserir o terminal da paste já iniciada, o pedido de proibição retornará `BUSY` e o estado se tornará `STOPPING`. Continue o dispatch do context enquanto processa a saída do core normalmente. Quando o estado retornado por `get_input_state()` se tornar `DISABLED`, será possível solicitar a retomada. A conclusão da parada ocorre no momento em que o terminal necessário for inserido no core. A conclusão da emissão para o canal de comunicação é gerenciada pelo host.
Mesmo quando chamado a partir de um callback durante o processamento de entrada, retorna `BUSY`, mas, nesse caso, não altera o estado. Como a proibição pode invalidar o FD de transferência, redefina o objeto a ser aguardado.

## Seleção e encerramento do OpenGL

A versão OpenGL usa `boxrig-wayland-ogl` e uma [API de geração dedicada](../../../include/boxrig/wayland/opengl_component.h). As responsabilidades comuns de entrada, posicionamento e commit pai não mudam.

Ao finalizar, registre-se no modo de espera e pare os callbacks, descarte o componente e libere o context. Em seguida, libere a surface, a fila e o display de propriedade do aplicativo. A biblioteca não desconecta o display emprestado.

[API pública do Wayland](../../../include/boxrig/wayland.h), [iniciar o demo](../boxrig_term.md), [índice da documentação](../index.md)
