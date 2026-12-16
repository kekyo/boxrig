# Definir a cor de plano de fundo, a imagem e a transparência

[English](../en/background.md) · [العربية](../ar/background.md) · [Español](../es/background.md) · [Français](../fr/background.md) · [हिन्दी](../hi/background.md) · [日本語](../ja/background.md) · [한국어](../ko/background.md) · Português · [Русский](../ru/background.md) · [简体中文](../zh-CN/background.md)

Na boxrig UI, é possível colocar cores ou imagens atrás do terminal e, em ambientes compatíveis, ativar a transparência da área de trabalho. Por exemplo, é possível criar uma exibição em que os caracteres permaneçam opacos e apenas o plano de fundo fique semitransparente. Também há uma configuração para solicitar ao SO o efeito de vidro fosco.

| O que deseja exibir | Configuração a ser usada |
| --- | --- |
| Cor monocromática a ser colocada atrás do terminal | Cor de fundo da visualização |
| Imagem de fundo que não se move com o scroll | Imagem de fundo da visualização |
| Tornar opaca apenas a cor de fundo das células de texto explicitadas | Modo de cor de fundo de célula da visualização |
| Janelas e área de trabalho ao fundo | Configuração de transparência do componente e preparação da janela pai |
| Área de trabalho desfocada | Efeito de fundo do SO compatível |

## Definir a cor de fundo

A seguir, está a função que define vermelho semitransparente para a visualização da UI já criada. Ao chamá-la com uma configuração que torna o plano de fundo do terminal transparente e ao prosseguir com o processamento normal dos quadros, o vermelho será sobreposto aos caracteres. Para a criação da visualização, consulte [Passo a passo para UI](./step-by-step/step-by-step-ui.md). Para as condições de transparência, consulte [Transparência do plano de fundo do terminal](#transparência-do-plano-de-fundo-do-terminal).

```c
#include <boxrig/ui.h>

boxrig_ui_status set_red_background(boxrig_ui_view *view)
{
    return boxrig_ui_view_set_background_color(
        view, (boxrig_ui_rgba){255, 0, 0, 128});
}
```

Esta cor é posicionada abaixo do terminal. O design permite que o plano de fundo do terminal também tenha transparência. Verifique a diferença após a renderização. Ao definir alpha como 0, é possível tornar invisível a cor sólida adicionada. Como não se trata de alteração da cor do texto ou da paleta do terminal, a configuração é feita separadamente da [correção de cor](./color-filters.md).

## Como os planos de fundo se sobrepõem

Da frente para trás, sobreponha os caracteres e imagens do terminal, a cor monocromática adicionada, a imagem de fundo, a janela posterior e a área de trabalho, nessa ordem. Cada camada é sintetizada em modo source-over. Em locais onde o fundo do terminal é opaco, a cor ou a imagem por trás dele não são visíveis.

As cores são especificadas em sRGB de 8 bits sem multiplicação por alpha. A paleta do terminal, as cores monocromáticas adicionadas, a imagem de fundo e os efeitos do SO não substituem as configurações uns dos outros.

## Passar a imagem de fundo

Configure pixels RGBA8, largura, altura, stride, número de bytes disponíveis, opacidade total e método de posicionamento para `boxrig_ui_background_image`, e passe para `set_background_image()`. Ao ter sucesso, os pixels são copiados, portanto o buffer original pode ser liberado posteriormente. Em caso de falha, a imagem anterior é mantida.

| fit | resultado |
| --- | --- |
| `COVER` | Preenche toda a área mantendo a proporção, recortando as partes excedentes a partir do centro |
| `CONTAIN` | Centraliza o conteúdo inteiro mantendo a proporção, tornando as margens transparentes |
| `STRETCH` | Ajusta a largura e a altura respectivamente à área de exibição |

O prefixo da constante é `BOXRIG_UI_BACKGROUND_`. A opacidade total e o alfa do pixel são multiplicados apenas uma vez. Ao passar `NULL`, é possível desativar. A imagem é fixada à visualização e não é movida nem excluída com o scroll do terminal ou com a exclusão da imagem Kitty.

O limite padrão de tamanho de reserva é de 64 MiB, o valor máximo configurável é de 256 MiB, e cada lado tem no máximo 16384 pixels. Também é necessário atender às condições de capacidade do renderizador. A decodificação dos arquivos é feita no lado do aplicativo, e o posicionamento de telhas, bem como a composição por adição e multiplicação, não estão disponíveis na API atual.

## Transparência do plano de fundo do terminal

Na configuração de transparência de cada componente, especifique a opacidade do plano de fundo e a faixa exigida. O alfa da superfície de exibição e a transparência do nível mais alto até a área de trabalho são capacidades distintas. Você também pode optar por torná-las obrigatórias ou por usá-las somente quando disponíveis.

Não considere como sucesso apenas com os valores solicitados. Verifique o intervalo válido e a opacidade por meio de `get_transparency()` etc. O preparo da janela pai é realizado pelo proprietário do pai. Em particular, consulte o [Guia Win32](./platforms/win32.md#transparência-e-condições-da-janela-pai) para a configuração do pai em Win32.

## Tornar opaca apenas a cor de fundo da célula especificada

Por padrão, a opacidade do plano de fundo do terminal é usada no plano de fundo de todas as células de caracteres. Para tornar opaca apenas a cor de plano de fundo especificada por uma sequência de escape, defina o seguinte modo na visualização. `view` é uma visualização da UI já criada.

```c
boxrig_ui_status status = boxrig_ui_view_set_cell_background_mode(
    view, BOXRIG_UI_CELL_BACKGROUND_OPAQUE_EXPLICIT);
```

Neste modo, o plano de fundo da célula especificado em 16 cores, 256 cores ou RGB é renderizado com alpha 255. Para distinguir também os casos em que o plano de fundo padrão é o mesmo que o RGB, as células após a inserção de espaços ou a exclusão de caracteres também são abrangidas. O plano de fundo padrão normal, o plano de fundo restaurado com SGR 49 ou com reset, e o plano de fundo padrão cuja cor foi alterada com OSC 11 seguem as configurações de transparência convencionais.

Na exibição invertida, a origem da cor que passou para o plano de fundo após a inversão é utilizada para o julgamento. A cor de primeiro plano padrão também será tornada opaca se, por meio da inversão, passar para o plano de fundo. Caso o plano de fundo tenha sido sobrescrito por uma anotação, será utilizada a origem dessa cor especificada. Apenas o ajuste RGB não altera a origem. Seleção, cursor, IME e imagens mantêm suas respectivas opacidades.

O escopo das configurações é cada visualização individual. Ao alternar durante a execução, as células existentes e o histórico de rolagem são redesenhados, e a mesma regra é usada também na tela alternativa. Para retornar ao comportamento de transparência original, defina `BOXRIG_UI_CELL_BACKGROUND_TRANSPARENT`. O modo atual pode ser obtido com `boxrig_ui_view_get_cell_background_mode()`. Como as cores lógicas e os caracteres do terminal não são alterados, não é necessário reenviar para o terminal durante a alternância.


## Requerer o efeito de vidro fosco do SO

O proprietário de nível superior cria o provedor de efeito de plano de fundo por ambiente. Quando vários terminais usam o mesmo nível superior, o host agrupa as áreas. Esta não é uma configuração que aplica desfoque aos caracteres do terminal ou às próprias imagens do Kitty.

| Requisito | Resultado |
| --- | --- |
| `NONE` | Cancelar o pedido do host |
| `PREFER` | Solicitar se suportado. Mesmo sem suporte, continuar com a transparência normal |
| `REQUIRE` | `UNAVAILABLE` se não suportado. `BUSY` durante a busca no Wayland. Em caso de falha, manter o pedido anterior |

O `accepted` do `get_state()` indica que o SO ou o protocolo aceitou o pedido. Não é uma prova de que os pixels reais estejam desfocados. No Wayland, também é necessário o commit da surface do proprietário após a configuração.

## Comportamento em caso de não suporte e condições de distribuição

| Ambiente | Condições de conexão |
| --- | --- |
| Win32 | [system backdrop](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type) a partir da versão 22621 do Windows 11 |
| X11 | O compositor estar em funcionamento e expor a capacidade de desfoque no estilo KDE na janela raiz. Utiliza a mesma propriedade `_KDE_NET_WM_BLUR_BEHIND_REGION` que a [implementação do KDE](https://github.com/KDE/kwindowsystem/blob/master/src/platforms/xcb/kwindoweffects.cpp) |
| Wayland | Capacidade de desfoque do [ext-background-effect-v1](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/blob/1.50/staging/ext-background-effect/ext-background-effect-v1.xml) |
| GTK 3 | Conexão de qualquer adapter a um provider X11 ou Wayland |
| GTK 4/Wayland | Caminhos válidos exigem a [API de solicitação de commit](https://docs.gtk.org/gdk4-wayland/method.WaylandSurface.force_next_commit.html) a partir da versão 4.18 |
| GTK 4/X11 | Atualmente não disponível. Não adota a conexão padrão devido à [desrecomendação da API de obtenção de XID](https://docs.gtk.org/gdk4-x11/method.X11Surface.get_xid.html) |

Os alvos de qualquer SDK são `install-background-wayland`, `install-background-gtk3` e `install-background-gtk4`. Essa dependência não é obrigatória para os widgets padrão do GTK. A configuração faz com que o adapter compilado com GTK 4.14 a 4.16 reporte indisponibilidade.

No X11 nativo, as regiões são medidas em pixels físicos. O Wayland e o adaptador GTK usam coordenadas lógicas. Com 0 regiões, o X11 nativo considera toda a superfície, enquanto o GTK e o Wayland consideram a região vazia. Use o provedor na thread da interface e libere-o antes de liberar os recursos nativos que ele usa por empréstimo.

[API de plano de fundo](../../include/boxrig/ui/view.h), [estado dos efeitos de plano de fundo](../../include/boxrig/ui/background_effect.h), [configuração do demo](./boxrig_term.md), [índice da documentação](./index.md)
