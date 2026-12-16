# Selecionar o modo de renderização

[English](../en/renderers.md) · [العربية](../ar/renderers.md) · [Español](../es/renderers.md) · [Français](../fr/renderers.md) · [हिन्दी](../hi/renderers.md) · [日本語](../ja/renderers.md) · [한국어](../ko/renderers.md) · Português · [Русский](../ru/renderers.md) · [简体中文](../zh-CN/renderers.md)

A boxrig UI pode ser usada tanto em uma configuração em que o terminal é exibido dentro de uma janela existente quanto em uma configuração em que o terminal é renderizado no destino de renderização da GPU do aplicativo. Para o posicionamento na janela, selecione o componente específico do ambiente. Para a saída para o FBO ou texture do aplicativo, selecione o renderizador. O boxrig core, que mantém os caracteres e atributos do terminal, é comum em ambas as configurações.

Se você implementar toda a renderização por conta própria, também há uma forma de obter células a partir do core. Consulte o [README](../../README_pt.md#interpretar-a-saída-do-terminal-sem-uma-tela) para o exemplo mínimo e o [passo a passo para o core](./step-by-step/step-by-step-core.md) para as instruções de implementação.

## Componentes Padrão e API de Renderização

Ao usar o componente, é possível tratar de forma unificada entrada, posicionamento, fonte, destino de renderização e conclusão da exibição. Primeiro, selecione o ambiente entre [X11](./platforms/x11.md), [GTK](./platforms/gtk.md), [Wayland](./platforms/wayland.md) e [Win32](./platforms/win32.md).

Quando se usa apenas o renderizador, o aplicativo gerencia a criação e a alocação da visualização, a recepção de quadros, a exibição nativa e o ciclo de vida dos recursos. A sincronização entre os dados recebidos e o modelo é comum em ambos os casos.

## Selecionar o modo de renderização

| Modo | Uso principal | O que a aplicação deve fornecer |
| --- | --- | --- |
| Pango/Cairo | Componente padrão do Linux | Janela pai, contêiner GTK, superfície pai etc. |
| DirectWrite/GDI | Componente padrão do Win32 | Janela pai |
| Componente OpenGL | Exibição em GPU no X11, Wayland e Win32 | Pai correspondente e loop de eventos |
| Configuração OpenGL do GTK | Exibição em GPU dentro de widgets GTK | Layout do GTK e conexão de quadros |
| Renderizador OpenGL | Renderização para FBO do aplicativo etc. | contexto, resolução de funções, destino de renderização e sua geração |
| Componente Direct3D 11 | Exibição GPU e transparência no Win32 | Janela pai que atende aos critérios |
| Renderizador Direct3D 11 | Renderização para texture do aplicativo | dispositivo e destino de renderização |

Em qualquer método, os caracteres e atributos do terminal são mantidos no core. A escolha do método de renderização não é uma operação que altera o protocolo do terminal. Mesmo em uma configuração em que nenhuma biblioteca de renderização está vinculada, é possível utilizar os componentes padrão.

## Método de renderização de caracteres de bloco

No renderizador padrão, caracteres de bloco preenchido como `█` e `▀` são retângulos ajustados ao tamanho da célula. Isso alinha as bordas dos blocos adjacentes, evitando espaços causados pelas extremidades dos caracteres da fonte e listras coloridas. Como essa configuração é mantida para cada visualização, o mesmo modelo pode ser exibido com métodos diferentes.

Se você estiver usando o glifo da fonte, altere as configurações de criação da visualização.

```c
boxrig_ui_view_config config = boxrig_ui_view_config_default();
config.block_glyph_mode = BOXRIG_UI_BLOCK_GLYPH_FONT;
```

Na `view` já criada, é possível alternar para a renderização de retângulos usando a API a seguir. Quando a configuração é alterada, é solicitada uma nova renderização mesmo sem entrada adicional do terminal.

```c
boxrig_ui_status status = boxrig_ui_view_set_block_glyph_mode(
    view, BOXRIG_UI_BLOCK_GLYPH_RECTANGLES);
```

Se `status` for `BOXRIG_UI_OK`, a configuração foi bem-sucedida. A configuração atual pode ser obtida com `boxrig_ui_view_get_block_glyph_mode(view)`. O valor padrão é `BOXRIG_UI_BLOCK_GLYPH_RECTANGLES`.

Os alvos da renderização de retângulos são 29 caracteres de [Unicode Block Elements](https://www.unicode.org/charts/PDF/U2580.pdf), de U+2580 a U+2590 e de U+2594 a U+259F. Para blocos que incluem `░`, `▒`, `▓` sombreados, caracteres compostos etc., caracteres com linhas de contorno e caracteres durante a entrada por IME, utiliza-se uma fonte. Mesmo alterando o modo de renderização, os caracteres mantidos no terminal, a largura dos caracteres e o conteúdo copiado não mudam. Um bloco com largura de 2 colunas resulta em um retângulo com 2 colunas, e a cor, a seleção, o cursor e a intermitência seguem as mesmas configurações dos caracteres normais.
Consulte [view.h](../../include/boxrig/ui/view.h) para obter detalhes sobre a API.

## Preparar o destino de renderização do OpenGL

[A API pública do OpenGL](../../include/boxrig/render/opengl.h) destina-se ao OpenGL 3.3 core ou ao OpenGL ES 3.0. O aplicativo fornece o contexto current, o callback de resolução de funções e as informações de identificação do contexto e do thread. A biblioteca não cria contextos nem alterna arbitrariamente para o current.

É possível usar RGBA8, sRGB8 alpha8 e RGB8 opaco como destino de renderização. Deve-se especificar a interpretação do alpha, as dimensões dos pixels físicos e as gerações que aumentam monotonicamente. Como o RGB8 não possui canal alpha, especifique `BOXRIG_GL_ALPHA_OPAQUE`. O RGB8 pode ser usado em buffers de quadro com nome diferente de 0, nos quais é possível verificar a ausência de alpha. O contrato atual do destino de renderização não aceita múltiplos amostras.
As condições detalhadas estão em [runtime.h](../../include/boxrig/render/runtime.h).

Primeiro, usando o [exemplo de FBO executável](../../examples/opengl_renderer/main.c), é possível acompanhar desde a geração do context até a verificação dos pixels. O SDK é `make install-render-ogl PREFIX=...` e o nome do pkg-config é `boxrig-render-ogl`.

## Renderização concluída e re-renderização

A seguir, está a função que renderiza o terminal no FBO da aplicação e recebe o resultado dessa renderização. Deve ser chamada após preparar o renderizador e a visualização da UI correspondente, já posicionada e sincronizada. Este é um trecho que não inclui a exibição na janela, considerando-se concluído no momento em que os pixels do FBO são adotados.

```c
#include <boxrig/ui/renderer_lifecycle.h>

boxrig_renderer_status draw_frame(boxrig_renderer_lifecycle *lifecycle,
    boxrig_ui_view *view, uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_renderer_lifecycle_prepare_frame(
        lifecycle, view, NULL, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Accept the off-screen result without presenting a window. */
    return boxrig_renderer_lifecycle_accept_frame(lifecycle, &token);
}
```

Em aplicativos que são exibidos em uma janela, após o prepare, deve-se verificar se o processo de exibição foi bem-sucedido. Em caso de sucesso, chame accept, e, se for cancelado, chame abort. A área que requer re-renderização é mantida até que accept seja chamado. De prepare até accept ou abort, mantenha a visualização e os recursos de renderização.

O renderizador por si só não realiza swap, nem a leitura dos pixels, nem espera bloqueante até a conclusão. Em uma configuração em que a exibição e a espera são delegadas a um componente, ele segue a atividade desse componente e o contrato de eventos.

## Regeneração do destino de renderização

Caso o tamanho mude, prepare um novo destino de renderização e passe-o junto com a nova geração. Não aceite quadros da geração antiga no novo destino de renderização. O estado em caso de falha na alteração será verificado por meio do valor de retorno e do diagnóstico.

Caso o próprio contexto seja perdido, a renderização não é continuada usando informações de identificação antigas. Em vez disso, os recursos e o ciclo de vida são reconfigurados. Como o modelo e o terminal podem ser mantidos separadamente do destino de renderização, é possível recriar a parte de exibição sem perder o conteúdo da comunicação.

## Guia para Direct3D 11 e implementações personalizadas

O [componente Direct3D 11](./d3d11-component.md) lida até a exibição na janela, enquanto o [renderizador Direct3D 11](./d3d11-renderer.md) lida com a saída para o destino de renderização de propriedade do aplicativo.

Se você implementar um método de renderização próprio, verifique os contratos públicos de [visualização](../../include/boxrig/ui/view.h) e [lifecycle](../../include/boxrig/ui/renderer_lifecycle.h). É necessário lidar não apenas com a leitura do estado do terminal, mas também com o intervalo de redesenho, o posicionamento dos caracteres, o sobreposição de seleção e do IME, e a aceitação de quadros.

[índice da documentação](./index.md)
