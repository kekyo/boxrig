# Integrar em aplicativos Win32

[English](../../en/platforms/win32.md) · [العربية](../../ar/platforms/win32.md) · [Español](../../es/platforms/win32.md) · [Français](../../fr/platforms/win32.md) · [हिन्दी](../../hi/platforms/win32.md) · [日本語](../../ja/platforms/win32.md) · [한국어](../../ko/platforms/win32.md) · Português · [Русский](../../ru/platforms/win32.md) · [简体中文](../../zh-CN/platforms/win32.md)

Ao usar o componente Win32 da boxrig UI, é possível posicionar janelas filhas do terminal dentro de um `HWND` existente. É possível exibir caracteres e imagens interpretados pelo boxrig core, e operá-los por meio de teclado, mouse e IME. É possível utilizar operações comuns de entrada, posicionamento e manipulação de quadros na renderização padrão, OpenGL e Direct3D 11.

A janela pai e o loop de mensagens são fornecidos pelo aplicativo. Ao executar um shell, conecta-se um PTY, mas o recurso também pode ser utilizado com apenas uma string fixa ou um canal de comunicação próprio.

## SDK e arquitetura-alvo

O SDK gera amd64 e i686 separadamente. A versão padrão usa o alvo `make install-win32-amd64 PREFIX=...`. A versão de 32 bits usa um alvo com `i686` no final. Certifique-se de que as arquiteturas do aplicativo a ser vinculado e do SDK estejam alinhadas.

Os requisitos do SO diferem para core, UI e PTY. O fato de a UI funcionar não significa que o ConPTY fornecido com o SO esteja disponível. Consulte o [guia de compilação](../building.md) para a geração e vinculação do SDK, e o [sessão](../sessions.md) para a conexão da console simulada.

## Posicionar na janela pai

A seguir, encontra-se um exemplo de função que cria uma janela filho de terminal dentro de uma janela pai existente. São passadas a janela pai criada no mesmo thread da UI e o modelo de UI que referencia o terminal. Como se trata de um trecho da parte de geração, conecte o posicionamento e o processamento dos quadros de mensagem conforme as explicações posteriores.

```c
#include <boxrig/win32.h>

boxrig_ui_status create_terminal_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    return boxrig_win32_terminal_component_create_child(
        instance, parent, model, &config, component_out);
}
```

Após a geração, aloca-se uma área e a visualização é ativada. O componente possui a janela filho e o destino de renderização, enquanto o pai e o modelo os tomam emprestados. Em `create_on_target()`, que se conecta a um destino de renderização de propriedade do aplicativo, a transferência de mensagens e a vida útil do destino de renderização também passam a ser responsabilidade do aplicativo.

## Processamento de mensagens e renderização

Chame `pretranslate_message()` a partir do loop de mensagens e verifique se o processamento foi concluído. Se o resultado da entrada transferida diretamente pelo aplicativo for `BLOCKED`, mantenha essa entrada e tente novamente após a recuperação de capacidade. Registre também a geração da entrada durante o armazenamento e, se a geração retornada por `get_input_state()` mudar, descarte a entrada antiga. As mensagens das janelas pai e irmãs devem ser processadas pelo aplicativo como de costume.

Processamos sequencialmente o tratamento da sessão, a sincronização do modelo e o `frame()` dos componentes. Se não houver `additional_dispatch`, aguardamos em conjunto as mensagens nativas, a atividade do PTY e a conclusão necessária da renderização.

Dependendo do modo de renderização, `activity_handle()` retorna um handle. Chame `dispatch_activity()` somente quando estiver em espera e receber uma notificação desse handle. Este não é um uso para chamar sem aguardar a notificação e prosseguir com a renderização. Para a conexão completa, consulte [Exemplo de componente](../../../examples/win32/component.c).

## Proibir temporariamente a entrada

É possível bloquear a entrada com `boxrig_win32_terminal_component_set_input_enabled(component, false)`. Isso interrompe teclas não enviadas ao terminal, a confirmação do IME e a colagem da área de transferência. Os rotas de entrada de seleção, cópia, navegação no histórico de rolagem, renderização e aplicativos continuam disponíveis.

Com `get_input_state()`, obtenha as gerações de entrada `ENABLED`, `STOPPING` e `DISABLED`. Enquanto o final de um paste já iniciado não puder ser colocado no buffer de envio, o pedido de proibição retornará `BUSY` e ficará em `STOPPING`. Tente novamente com `frame()`, e após ficar em `DISABLED`, retome com `true`. Se o pedido for feito a partir do meio de um callback de entrada, também será retornado `BUSY`, mas, nesse caso, o estado não será alterado.
Os bytes inseridos no core antes da proibição são mantidos e também respondem às consultas do terminal. Confirme no lado do aplicativo a conclusão da descarga para o destino.

Teclas que atravessam um período de suspensão e retomada não são enviadas ao terminal até que sejam soltas. O antigo `WM_CHAR` é descartado até a nova pressionada após a retomada, e a confirmação do IME não é aceita até o início de uma nova conversão ou reconvertência. A geração de entrada no momento da retenção também deve ser aplicada a mensagens nativas retidas pelo aplicativo e a callbacks de composição chamados diretamente. Durante a suspensão, o contexto IMM é temporariamente removido da janela, e ele é restaurado na retomada e na liberação.
Durante esse período, o aplicativo deve manter o contexto de origem do empréstimo vivo e não modificar a associação. Esta condição de empréstimo segue o [contrato de vida útil do ImmAssociateContext](https://learn.microsoft.com/en-us/windows/win32/api/imm/nf-imm-immassociatecontext).

## Mover para outra janela pai

Com `boxrig_win32_terminal_component_reparent(component, parent)`, é possível mover as janelas filhas que possui para outro pai. A mesma API é usada para renderização padrão, OpenGL e Direct3D 11. Mantém o HWND filho, a view, a seleção, as configurações de exibição e a sessão de comunicação com o terminal.

Crie o pai no mesmo processo e thread de UI, e defina o DPI awareness igual ao do filho. A `create_on_target()`, que é usada para si mesmo, para descendentes ou para locais de empréstimo, não se aplica. Para restrições de alteração de pai e de DPI awareness impostas pelo SO, consulte a [especificação do SetParent](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-setparent).

Durante a pressionamento de teclas ou do mouse, durante a captura de entrada, durante entrada não confirmada do IME, durante a colagem, durante callbacks de renderização e de entrada, etc., retorna `BUSY`. Após concluir esse processamento, tente novamente no loop de eventos. A entrada pendente pelo aplicativo é descartada quando a geração de `get_input_state()` mudar.

Se for `OK`, a troca do pai foi concluída e o pai antigo pode ser descartado. Em caso de falha, o pai antigo será mantido. Mantenha o novo pai ativo até a próxima realocação ou até o descarte do componente. Como o posicionamento e o número de linhas e colunas não mudam, passe a área de destino para `allocate()`. O foco deve ser especificado separadamente com `request_focus()`. Se a DPI do destino mudar, também será necessário atualizar o tamanho da fonte na seção seguinte.

O [exemplo de movimentação bidirecional](../../../examples/win32/transfer.c) move a mesma sessão ConPTY entre duas janelas com F6. Pode ser gerado com `make build/win32/amd64/examples/win32_transfer.exe`. Na versão de 32 bits, substitua `amd64` por `i686` no caminho.

## DPI e Redimensionamento

Passe a área real do cliente para `allocate()` e reflita o número de linhas e colunas finalizado no terminal e no PTY. Como as dimensões da célula também mudam com alterações de DPI e de fonte, não continue calculando o número de colunas a partir das dimensões antigas. Se o DPI de saída mudar, atualize `dpi_x` e `dpi_y` da configuração obtida com `get_font_rendering_policy()` e passe-os para `set_font_rendering_policy()`.
Em seguida, passe a nova área para `allocate()` e conclua o pedido de layout como de costume. A própria API de realocação não obtém o DPI e mantém as configurações de fonte. Há apenas um fator responsável pela determinação do número de linhas e colunas para o modelo.

Se o pai se mover pela tela, isso também será refletido na posição da janela candidata. `resynchronize_ime_placement()` é uma API que notifica novamente a posição do IME após o movimento. Ela em si não realiza renderização nem sincronização de modelo.

## Selecionar o modo de renderização

| Uso | API e Guia |
| --- | --- |
| Exibição padrão Win32 | `create_child()` desta página |
| Janela filho OpenGL | [Componente OpenGL](../../../include/boxrig/win32/opengl_component.h) e [modo de renderização](../renderers.md) |
| Janela filho Direct3D 11 | [Componente Direct3D 11](../d3d11-component.md) |
| Destino de renderização Direct3D de propriedade do aplicativo | [Renderizador Direct3D 11](../d3d11-renderer.md) |

Mesmo ao alternar o modo, é possível manter o terminal e o modelo. Libere o poder de decisão sobre o layout e os recursos de renderização detidos pelo componente antigo e, em seguida, conecte o novo componente.

## Transparência e condições da janela pai

A configuração para aplicar alpha ao plano de fundo do terminal e a configuração para tornar o nível superior transparente em relação à área de trabalho são distintas. É necessária uma configuração da janela pai compatível com o modo de renderização, e os componentes não alteram o estilo da janela pai.

Um exemplo de renderização padrão está em [host_opacity.c](../../../examples/win32/host_opacity.c) e um exemplo do Direct3D 11 está no [guia dedicado](../d3d11-component.md#transparência-e-alteração-de-tamanho). Não considere como sucesso apenas com base no valor definido. Obtenha o estado real de transparência.

## Verificação da Liberação e dos Destinos de Distribuição

No thread da UI criado, interrompa o registro de espera e a entrada antes de descartar o componente. Em seguida, libere os recursos do modelo, do terminal e do pai. Se houver uma sessão de comunicação, pare-a também antes do terminal e do PTY.

No local de distribuição, verificamos separadamente a disponibilidade da API de renderização, da GPU e do ConPTY. Exemplos de instalação e detalhes da API pública podem ser consultados nos [headers Win32](../../../include/boxrig/win32.h) e na [compilação do SDK](../building.md).

[índice da documentação](../index.md)
