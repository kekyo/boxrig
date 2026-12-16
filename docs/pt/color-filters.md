# Corrigir a cor para cada visualização

[English](../en/color-filters.md) · [العربية](../ar/color-filters.md) · [Español](../es/color-filters.md) · [Français](../fr/color-filters.md) · [हिन्दी](../hi/color-filters.md) · [日本語](../ja/color-filters.md) · [한국어](../ko/color-filters.md) · Português · [Русский](../ru/color-filters.md) · [简体中文](../zh-CN/color-filters.md)

Ao usar o ajuste de cor da boxrig UI, é possível exibir o mesmo terminal simultaneamente com cores normais e com alto contraste. É uma funcionalidade que altera as cores de renderização para cada visualização, sem modificar os caracteres ou as cores mantidos pelo boxrig core.

## O que é possível fazer com a correção de cor

É possível alterar a cor conforme o objeto a ser renderizado, como células, plano de fundo, cursor, molduras de seleção e pesquisa, hover de links, IME etc. Os caracteres, atributos e o texto principal a ser copiado não mudam. O alfa do plano de fundo, as imagens Kitty e os próprios pixels dos caracteres coloridos não são alvo dessa correção.

## Registrar função de correção

A seguir, está um exemplo de como alterar a cor dos caracteres de uma célula e do IME para branco. `white_text()` é o callback que seleciona a cor, e `use_white_text()` é a função que a registra em uma visualização de UI já criada. Mesmo após o registro, continue com o processamento de quadros normal na aplicação.

```c
#include <boxrig/ui.h>

static boxrig_ui_color_filter_result white_text(
    const boxrig_ui_color_filter_input *input, void *context)
{
    (void)context;
    /* Keep the original colors for targets that are not changed below. */
    boxrig_ui_color_filter_result colors =
        boxrig_ui_color_filter_result_default(input);

    if (input->target == BOXRIG_UI_COLOR_CELL ||
        input->target == BOXRIG_UI_COLOR_IME)
        colors.foreground = (boxrig_rgb){255, 255, 255};
    return colors;
}

boxrig_ui_status use_white_text(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_color_filter(view, white_text, NULL);
}
```

Ao prosseguir com o processamento normal de quadros, a cor de primeiro plano do alvo torna-se branca. Primeiro, a função default recebe a cor original e sobrescreve apenas os itens que desejamos alterar. Os caracteres do atributo de ocultação não serão exibidos por meio de correção.

## Cor do caractere, do plano de fundo e do cursor

A entrada inclui a cor original resolvida, a origem da cor, os atributos, bem como os estados de seleção e foco. RGB é sRGB sem multiplicação por alpha. Para a `background_opacity` da célula, é passado um valor ao qual foi aplicado o [modo de fundo de célula](./background.md#tornar-opaca-apenas-a-cor-de-fundo-da-célula-especificada) da visualização. Não é possível alterar alpha ou a origem da cor com a função de correção. Como inversões etc. já foram aplicadas, não repita a mesma inversão no lado da correção.

Quando for necessário atenuar apenas uma faixa específica de caracteres, é possível especificar `COLOR_TAG` e `color_tag` na anotação de texto. Como o mesmo valor é passado para `annotation_color_tag` na entrada de correção da célula, é possível fazer o ajuste mantendo a cor de primeiro plano original e a inversão. O tag também é incluído na entrada do cache de cores e torna-se 0 em objetos de renderização que não sejam células. Para adicionar apenas o sublinhado e manter linhas duplas especificadas pelo terminal, use `UNDERLINE_STYLE` e `UNDERLINE_FALLBACK` em conjunto. O sublinhado da anotação é aplicado apenas a caracteres que não possuem sublinhado original. Em renderizadores personalizados, é possível obter o mesmo resultado com `boxrig_ui_annotation_underline_style()`.

Se a configuração for de sublinhado que segue a cor de primeiro plano, a resolução será feita de acordo com a cor de primeiro plano retornada. Nas correções do cursor e das bordas, também é possível consultar a cor da célula já corrigida do plano de fundo. A fase de intermitência não é passada à função de correção. Em mudanças que envolvem apenas a fase, a cor já corrigida é reutilizada.

## Atualização e liberação das configurações

Se a entrada e as configurações forem as mesmas, torne-a uma função que retorne o mesmo resultado. Não garantimos o número de chamadas nem a ordem delas. Não é adequada para usos que alteram o resultado com base em estados externos não notificados ou na hora atual.

O context é de propriedade do aplicativo. Se o conteúdo for alterado, solicite um novo cálculo com `boxrig_ui_view_invalidate_colors()`. A desativação é feita com `set_color_filter(view, NULL, NULL)`. Mantenha o context até que a desativação ou a destinação de visualização seja descartada. Não atualize, renderize nem descarte a mesma destinação de visualização ou modelo durante o callback.

## Uso e restrições na renderização personalizada

No renderizador próprio, a cor de exibição original é resolvida com `boxrig_ui_color_resolve_cell()`, e, após alinhar estados como a seleção, ela é passada para `boxrig_ui_view_resolve_colors()`. O resultado é mantido junto com o processo de renderização correspondente e não é reutilizado na próxima entrada de correção.

No [exemplo executável](../../examples/ui/color_filter.c), é possível escolher entre preto e branco de acordo com a luminosidade do fundo, e verificar a atualização e o cancelamento das configurações. Também se verifica que a cor salva na célula do core não muda. Caso o valor retido exceda o limite de configuração, ou haja nova entrada durante o ajuste, trate isso como um erro.

[API de correção de cor](../../include/boxrig/ui/color.h), [API de visualização](../../include/boxrig/ui/view.h), [índice da documentação](./index.md)
