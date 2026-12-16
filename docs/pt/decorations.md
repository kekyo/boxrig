# Alterar a aparência do cursor e da seleção

[English](../en/decorations.md) · [العربية](../ar/decorations.md) · [Español](../es/decorations.md) · [Français](../fr/decorations.md) · [हिन्दी](../hi/decorations.md) · [日本語](../ja/decorations.md) · [한국어](../ko/decorations.md) · Português · [Русский](../ru/decorations.md) · [简体中文](../zh-CN/decorations.md)

Na boxrig UI, é possível alterar o cursor para uma barra vertical fina ou preencher a seleção com cor. Como o formato e a cor podem ser especificados para cada visualização, também é possível exibir o mesmo terminal com aparências diferentes. As propriedades de caracteres mantidas pelo boxrig core, bem como a própria área a ser copiada, não são alteradas.

## Definir o cursor

A seguir, está a função que transforma o cursor em uma barra vertical e interrompe a intermitência. Ao passar a visualização da UI já criada e prosseguir com o processamento de quadros normal, a aparência mudará. Para a criação e a renderização da visualização, consulte o [passo a passo para UI](./step-by-step/step-by-step-ui.md).

```c
#include <boxrig/ui.h>

boxrig_ui_status use_steady_bar(boxrig_ui_view *view)
{
    boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
    style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
    style.blink = BOXRIG_UI_CURSOR_BLINK_STEADY;
    style.line_width_dip = 2.0f;
    return boxrig_ui_view_set_cursor_style(view, &style);
}
```

Após a renderização normal, o cursor logicamente exibível torna-se uma barra vertical de 2 DIPs. A largura da linha é arredondada para pixels de acordo com o DPI e o fator de escala de saída, sendo mantida dentro dos limites da célula. As condições de ocultação do cursor pelo terminal, de supressão pelo IME e de foco continuam válidas.

## Alterar o modo de preenchimento conforme o foco

Para caixa cheia, caixa vertical e caixa sublinhada, especifique BLOCK, BAR e UNDERLINE, respectivamente. Ao definir `presentation` como FOCUSED, a caixa será preenchida enquanto o foco de entrada estiver nela. Quando o foco for removido, será desenhado um contorno com a mesma forma externa. Notifique `boxrig_ui_view_set_focused()` sobre o foco. Nos widgets padrão do boxrig, a notificação é feita automaticamente.

```c
boxrig_ui_cursor_style style = boxrig_ui_cursor_style_default();
style.shape = BOXRIG_UI_CURSOR_SHAPE_BAR;
style.presentation = BOXRIG_UI_CURSOR_PRESENTATION_FOCUSED;
style.box_width_dip = 4.0f;
style.line_width_dip = 1.0f;
style.blink = BOXRIG_UI_CURSOR_BLINK_ENABLED;
boxrig_ui_view_set_cursor_style(view, &style);
```

`box_width_dip` é a largura do box vertical e a altura do box com sublinhado, e `line_width_dip` é a largura do contorno. Os valores padrão são 4 DIP e 1 DIP. Arredonda-se para pixels com base no DPI e na escala de saída, acomodando dentro da célula. A posição do box é na extremidade esquerda ou inferior da célula. Em células pequenas, não há espaço para o vazio interno, e o contorno também será exibido da mesma forma que o preenchimento. Se quiser sempre preencher, escolha FILL. Se quiser sempre desenhar o contorno, escolha OUTLINE.

A intermitência ocorre apenas enquanto houver foco e, quando o foco retornar, começa a partir da fase de exibição. Mesmo com a intermitência definida como STEADY, a coloração é válida. As especificações de ocultação vindas do terminal e a supressão durante a conversão do IME têm prioridade sobre qualquer formato. A coloração do box completo é sobreposta com uma cor que permita ler os caracteres, e os caracteres apagados por atributos de ocultação ou intermitência de caracteres não são exibidos.

A largura da forma de bloco é ajustada ao número de colunas ocupadas pelo caractere naquela posição. Para caracteres de largura completa, ela ocupa 2 células. Mesmo quando o cursor é movido para a segunda metade das células, toda a mesma sequência de caracteres é coberta. Caracteres compostos e emojis compostos também são tratados como um único conjunto de caracteres mantido pelo terminal. Para caracteres de largura reduzida e células vazias, a largura é de 1 célula. O contorno e o preenchimento têm a mesma forma externa.

## Especificação de formato a partir do terminal

O estilo padrão faz com que a forma, a cor e a intermitência sigam as especificações do terminal. Quando forem usados blocos, sublinhados e barras via DECSCUSR do terminal, defina shape como TERMINAL.

A exibição padrão do bloco é o contorno. Ao definir `block_presentation` como FILL, a célula é preenchida e uma sobreposição é adicionada em uma cor que permite ler o texto. Este item também pode ser usado para BLOCKs especificados explicitamente. Não é usado para OUTLINE, UNDERLINE e BAR. O valor padrão DEFAULT de `presentation` utiliza este método de especificação convencional. Para valores diferentes, `presentation` tem prioridade sobre `block_presentation` por forma.
A cor pode seguir a cor do cursor do terminal ou ser alterada para um RGB fixo.

Com `reset_cursor_style()`, é possível restaurar a visualização às configurações padrão. Não se trata de uma operação que redefina o estado DECSCUSR ou OSC 12 do terminal.

## Alterar a aparência da seleção

Em `boxrig_ui_selection_style`, selecione entre contorno e preenchimento, e especifique a cor de fundo, a cor do texto, a cor da borda e sua opacidade. O padrão é um contorno azul. Ele é copiado com `set_selection_style()` e pode ser restaurado ao padrão com `reset_selection_style()`.

O alpha do preenchimento e o alpha da borda são independentes. Também é possível escolher se manter a cor do caractere como original ou definir uma cor fixa. Como se trata de alterações na exibição, o intervalo lógico da seleção e o corpo do snapshot são mantidos.

## Combinar com correção de cor e intermitência

O boxrig aplica a [correção de cores](./color-filters.md) depois de determinar as cores dos elementos de decoração. No modo FILL do cursor, o texto é desenhado usando a cor corrigida e o fundo. O preenchimento e o contorno da seleção têm correções independentes.

A ativação/desativação da intermitência e o intervalo são gerenciados nas [Configurações de intermitência](./blinking.md). Mesmo que o style exija intermitência, se a intermitência do cursor na visualização estiver desativada, a exibição será fixa. Caracteres ocultos por concealed ou intermitência de caracteres não serão revelados por seleção ou preenchimento do cursor.

## Alterar para cada visualização

Mesmo compartilhando o mesmo terminal e modelo, o style é mantido por cada visualização. Por exemplo, você pode usar barras verticais apenas na visualização que está sendo manipulada e usar a especificação do terminal em outra visualização. Após a alteração, realize a renderização de acordo com uma solicitação de quadro normal.

As operações de troca de demonstração estão reunidas em [boxrig_term](./boxrig_term.md). Consulte a [cabeçalho pública](../../include/boxrig/ui/decoration.h) para todos os itens de style e as condições dos valores.

[índice da documentação](./index.md)
