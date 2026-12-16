# Configurar fonte e disposição da tela

[English](../en/fonts-and-layout.md) · [العربية](../ar/fonts-and-layout.md) · [Español](../es/fonts-and-layout.md) · [Français](../fr/fonts-and-layout.md) · [हिन्दी](../hi/fonts-and-layout.md) · [日本語](../ja/fonts-and-layout.md) · [한국어](../ko/fonts-and-layout.md) · Português · [Русский](../ru/fonts-and-layout.md) · [简体中文](../zh-CN/fonts-and-layout.md)

Na boxrig UI, é possível alterar a fonte e o tamanho da fonte usados no terminal, além de especificar fontes alternativas e fontes coloridas. Como aumentar o tamanho das letras altera o número de linhas e colunas que cabem na mesma janela, obtém-se as dimensões reais das células e elas são refletidas no layout. O conteúdo das letras e a largura das colunas são mantidos pelo boxrig core, enquanto a seleção da fonte e o posicionamento na tela são de responsabilidade da UI.

## Especificar fonte e tamanho da fonte

A seguir, está a função que altera a fonte de um componente X11 já criado para monoespaçada de 16 DIP. Ao continuar com o posicionamento do componente e o processamento de quadros, será possível exibir caracteres no novo tamanho. Com a `boxrig_font_specification` comum, especifica-se a família, o tamanho da fonte, a espessura, o glifo, o espaçamento entre linhas, a fonte alternativa, entre outros.

```c
#include <boxrig/x11.h>

boxrig_ui_status set_terminal_font(boxrig_x11_terminal_component *component)
{
    const boxrig_font_family family = {
        .name = "monospace", .name_length = 9,
        .resource_id = BOXRIG_FONT_RESOURCE_NONE
    };
    boxrig_font_specification font = boxrig_font_specification_default();
    font.families = &family;
    font.family_count = 1;
    font.size_dip = 16.0f;
    return boxrig_x11_terminal_component_set_font_specification(component, &font);
}
```

DIP é uma unidade baseada em 1/96 polegada. A configuração é copiada em caso de sucesso e, em caso de falha, mantém a configuração anterior e as dimensões válidas. Também existem setters compatíveis com GTK, Wayland e Win32. As letras na tela são alteradas somente após a conclusão do arranjo normal e do processamento de quadros.

## Unicode e Fontes Alternativas

Na célula Unicode padrão, o core mantém os agrupamentos de caracteres e a largura da coluna com base no Unicode 18.0.0, e a UI seleciona glifos a partir das fontes disponíveis. Em conexões que usam UTF-8, o texto multilíngue pode ser processado com o decodificador padrão. Quando o parceiro de comunicação usar outra codificação de caracteres, registre um conversor de acordo com a conexão. [Como usar o conversor de codificação de caracteres](./encoding-hooks.md)

Como em "①", os caracteres que podem ser tratados tanto em uma coluna quanto em duas colunas no Unicode são chamados de caracteres de largura ambígua. Escolha a largura com `boxrig_terminal_config.ambiguous_width` durante a geração do terminal. O valor padrão é 1 coluna, ou seja, `BOXRIG_AMBIGUOUS_WIDTH_NARROW`. Para fixar em 2 colunas, especifique `BOXRIG_AMBIGUOUS_WIDTH_WIDE`. Se for dependente da fonte, especifique `BOXRIG_AMBIGUOUS_WIDTH_FONT`.
No modo dependente da fonte, o número de colunas é determinado com base na largura de avanço da fonte efetivamente utilizada. A largura de avanço é a distância percorrida para avançar ao caractere seguinte, e fontes alternativas, bem como negrito e itálico, também são refletidos na medição. Essa largura é utilizada de forma comum para renderização, cursor, quebra de linha e seleção. Especifique-a de modo a coincidir com a largura esperada pelo aplicativo de destino. Para a base da classificação, consulte [Largura do Leste Asiático do Unicode](https://www.unicode.org/reports/tr11/tr11-46.html) e [Dados do Caractere](https://www.unicode.org/Public/18.0.0/ucd/EastAsianWidth.txt).

Na especificação de 1 coluna/2 colunas, o glifo é exibido de acordo com a largura da coluna à qual foi atribuído. Mesmo alterando a fonte, o número de colunas em que o texto principal é salvo não muda.

No modo dependente da fonte, utiliza-se o número de colunas obtido ao dividir a largura de espaçamento pela largura da célula e arredondando para cima. Por exemplo, para 2,1 células, reservam-se 3 colunas e o glifo com a largura original é posicionado no centro. As margens esquerda e direita são de 0,45 células cada, e nenhum espaço é adicionado ao texto principal a ser copiado. O número de colunas para letras e números comuns, caracteres de largura completa e emojis não muda com esta configuração.

Os componentes de terminal GTK, X11, Wayland e Win32 conectam a medição de fonte antes de receber entrada. Em terminais dependentes de fonte, ao alterar a fonte ou o fator de escala, o texto principal, incluindo o histórico de rolagem, é remedido e reposicionado. A conexão do terminal é mantida. Ao usar os renderizadores X11, Win32 e OpenGL isoladamente, chame `boxrig_*_renderer_bind_view()` antes da entrada e após a alteração da fonte. Mesmo ao preparar quadros no ciclo de vida comum dos renderizadores, a medição é conectada. Ao usar apenas o núcleo, registre um callback síncrono em `boxrig_terminal_set_font_width_resolver()`. O callback retorna a razão entre a largura enviada e a largura da célula.

Se não houver medidor ou se não for possível obter um valor de medição válido, será exibida uma única coluna. Mesmo ao remover o medidor, o texto existente e o número de colunas serão mantidos. Um caractere ocupa no máximo 255 colunas. Valores de medição que excederem isso serão convertidos para `LIMIT_EXCEEDED`. Caracteres mais largos que a largura da tela serão temporariamente mantidos em uma única coluna e remedidos quando forem novamente expandidos para uma largura suficiente. Como não é possível saber o número de colunas esperado pelo aplicativo de destino a partir da fonte, utilize a especificação de 1 coluna/2 colunas conforme necessário.

As opções alternativas podem ser limitadas ao sistema inteiro, apenas aos recursos registrados ou apenas à family especificada. Ao usar as APIs de registro de arquivos de fonte e de memória, é possível especificar as fontes incluídas no aplicativo. Consulte cada API de registro para saber as condições de vida útil dos arquivos e as condições de cópia na memória. As condições de redistribuição da própria fonte também seguem a licença dessa fonte.

## Ajustar à largura dos caracteres da TUI e à ordem das células

O TUI é um aplicativo que posiciona bordas e caracteres especificando linhas e colunas do terminal. Para alinhar as posições de renderização, é necessário sincronizar a largura dos caracteres e a ordem de disposição entre o TUI e o terminal. A biblioteca e o terminal anexo `boxrig_term` usam por padrão as duas configurações a seguir.

Mesmo ao receber o VS16 (U+FE0F) que especifica a exibição de emojis, a largura original dos caracteres não é aumentada. O valor padrão de `boxrig_terminal_config.emoji_variation_width` na geração do terminal é `BOXRIG_EMOJI_VARIATION_WIDTH_PRESERVE`. Por exemplo, o conjunto de coração e VS16 permanece em uma única coluna, evitando que o lado direito da área alocada para exibição seja sobrescrito. A largura das colunas de emojis, bandeiras nacionais e capas de teclas que já possuem largura maior não muda. A mesma diretriz é utilizada para medição de largura, recebimento por divisão, quebra de linha e redimensionamento.

Os caracteres na tela são exibidos na ordem em que as células são mantidas pelo terminal. O valor padrão dos componentes e dos widgets GTK é `BOXRIG_TEXT_DIRECTION_LOGICAL`. O processamento de alinhamento de glifos, como os caracteres árabes, continua sendo utilizado, e a posição do clique e a seleção também correspondem à ordem das células.

O comportamento convencional também pode ser selecionado por meio da API. A configuração para expandir para duas colunas no VS16 é `BOXRIG_EMOJI_VARIATION_WIDTH_WIDE`, e a configuração para realizar a reorganização bidirecional dos caracteres é `BOXRIG_TEXT_DIRECTION_AUTO`. `FORCE_LTR` e `FORCE_RTL` especificam a direção de referência do parágrafo e realizam a reorganização dentro do parágrafo.

## Caracteres Complexos e Fontes Coloridas

No Linux, os caracteres são posicionados com base no sistema Pango. No Windows, com base no sistema DirectWrite. Para caracteres compostos, caracteres bidirecionais e caracteres combinados, a posição lógica salva pode não coincidir com a posição na tela. A correspondência de posicionamento de caracteres é utilizada para cópia e seleção.

É possível especificar recursos OpenType e eixos de fontes variáveis, mas as funcionalidades disponíveis dependem do sistema de renderização e da fonte. A permissão para caracteres coloridos é especificada por `boxrig_font_rendering_policy.color_glyphs`. Apenas permitir não significa que todos os formatos de fonte colorida possam ser exibidos. Verifique a capacidade real e o diagnóstico de caracteres ausentes.

A renderização de linhas de grade do Cairo pode ser escolhida via `boxrig_font_rendering_policy.box_drawing`. O valor padrão `BOXRIG_BOX_DRAWING_CONSERVATIVE` reutiliza a imagem de trabalho e desenha os mesmos pixels do método convencional. Para usar uma imagem temporária separada, especifique `BOXRIG_BOX_DRAWING_LEGACY`. `BOXRIG_BOX_DRAWING_BULK` desenha coletivamente linhas de grade opacas cujos contornos não se sobrepõem, portanto os pixels dos contornos podem mudar.
No GTK3, GTK4 e Wayland, as configurações são obtidas com `get_font_rendering_policy()` da saída-alvo, o `box_drawing` é alterado e passado para `set_font_rendering_policy()`. Isso também é refletido nas linhas de grade em exibição.

## número de linhas e colunas e dimensões de exibição

O número de linhas e colunas do terminal e as dimensões em pixels da janela são definidos separadamente. A dimensão da célula é obtida com `get_effective_metrics()` do componente, e a área efetivamente alocada é passada para `allocate()`. De acordo com o layout retornado e as solicitações de alteração, o core e o PTY são redimensionados.

Se a alteração da fonte falhar, a exibição continuará com as dimensões válidas antigas. Não reflita nas dimensões do terminal, como valor bem-sucedido, as dimensões que você inferiu de forma independente a partir do tamanho da fonte solicitado.

## DPI, Tamanho, Zoom

A DPI é a resolução de saída, e o fator de escala é o grau adicional de ampliação aplicado pela UI ou pelo compositor. As configurações de renderização comuns são mantidas separadamente para ambos. Em Wayland, o posicionamento fica nas coordenadas lógicas da superfície, e o destino de renderização fica nos pixels físicos.

O zoom visual do componente é ajustado em conjunto com a posição de entrada, o IME e o layout. Mesmo após a alteração desejada ser aceita, pode haver solicitações de tamanho do pai ou novos quadros ainda em andamento. Continue o processamento normal de quadros e retorne o status de conclusão para a solicitação de tamanho.

## Múltiplas visualizações e alteração de tamanho

É possível conectar múltiplas visualizações ao mesmo modelo. No entanto, é necessário que o número de linhas e colunas do terminal esteja alinhado com o tamanho de caractere comum, e apenas uma delas determina o layout. Não é possível definir tamanhos conflitantes a partir de conexões destinadas exclusivamente à visualização.

Caso haja conflito de configurações, verifique resultados como `UNAVAILABLE` e escolha entre separar os modelos ou optar por uma configuração que utilize as mesmas dimensões válidas. Para as responsabilidades do pai, do modelo e da visualização, consulte [Conceitos Básicos](./architecture.md) e [Guia por Ambiente](./index.md#integrar-o-boxrig-a-um-aplicativo).

[API de fontes e disposição de caracteres](../../include/boxrig/ui/text_layout.h), [índice da documentação](./index.md)

No GTK3, o espaçamento nas quatro bordas pode ser especificado com `boxrig_gtk3_terminal_widget_set_grid_padding`. A unidade é pixel lógico, e o valor padrão é 0. No terminal GTK3 fornecido, ele pode ser especificado com a variável de ambiente `BOXRIG_GRID_PADDING`. O plano de fundo do terminal é exibido no espaço em branco. A posição do clique na célula é referenciada em relação à primeira célula, excluindo o espaço em branco.

No `BOXRIG_UI_GRID_AUTO` padrão, o conteúdo é alinhado na parte superior enquanto todas as linhas, incluindo as quebradas, cabem. Quando a saída não couber mais, a última linha é alinhada na parte inferior, e, de acordo com a altura restante na parte superior, é exibida a parte inferior da linha de histórico imediatamente anterior. Para o número de linhas a ser notificado ao aplicativo dentro do terminal, somam-se apenas as linhas inteiras que cabem. O espaçamento nas quatro bordas é mantido em ambos os arranjos.

Para sempre alinhar para cima no GTK3, passe `BOXRIG_UI_GRID_TOP` para `boxrig_gtk3_terminal_widget_set_grid_alignment`. Alturas inferiores a uma linha se tornarão margem inferior. Na direção horizontal, o alinhamento será sempre à esquerda, e a renderização será feita até o ponto em que toda a coluna se encaixe à direita.

Para permitir que a borda de uma janela normal seja arrastada em incrementos de célula, passe a janela e o terminal ativo para `boxrig_gtk3_terminal_widget_set_geometry_hints`. No modo de maximização ou de disposição em ladrilhos, são usadas as dimensões atribuídas pelo gerenciador de janelas.
