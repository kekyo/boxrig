# Exportar para o destino de renderização Direct3D 11 de propriedade do aplicativo

[English](../en/d3d11-renderer.md) · [العربية](../ar/d3d11-renderer.md) · [Español](../es/d3d11-renderer.md) · [Français](../fr/d3d11-renderer.md) · [हिन्दी](../hi/d3d11-renderer.md) · [日本語](../ja/d3d11-renderer.md) · [한국어](../ko/d3d11-renderer.md) · Português · [Русский](../ru/d3d11-renderer.md) · [简体中文](../zh-CN/d3d11-renderer.md)

É possível renderizar caracteres e imagens posicionados na boxrig UI em uma texture do Direct3D 11 de propriedade do aplicativo. Isso é usado quando se deseja combinar outra renderização com um terminal ou ao criar imagens do terminal fora da tela. No [exemplo completo](../../examples/win32/d3d11_renderer.c), é possível ler os pixels renderizados e salvá-los em `boxrig-d3d11.ppm`.

O device e a texture, bem como o swapchain e o Present para exibição na tela, são gerenciados pelo aplicativo. O conteúdo do terminal é de responsabilidade do boxrig core, enquanto o posicionamento e a renderização dos caracteres são de responsabilidade do boxrig UI e deste renderizador.

## Escolha entre componentes e outras opções

Se você deseja posicioná-lo na janela pai e também receber entrada, use o [componente Direct3D 11](./d3d11-component.md). Com o renderizador isoladamente, a geração da visualização, o layout, a entrada e a sincronização do modelo são conectados no lado do aplicativo.

O SDK é criado para um alvo `make install-render-d3d11-amd64 PREFIX=...` ou para i686. O nome do pkg-config é `boxrig-render-d3d11`. O arquivo `share/boxrig/examples/win32/d3d11_renderer.c` no local de instalação é o exemplo completo.

## Passar o dispositivo e o destino de renderização

Preencha `device` e `target` nas configurações e passe-os para `boxrig_d3d11_renderer_create()`. É necessário que o device permita interoperabilidade BGRA e que o destino de renderização seja um recurso do mesmo device. Consulte também as [condições de surface do Direct2D](https://learn.microsoft.com/en-us/windows/win32/api/d2d1_1/nf-d2d1_1-id2d1devicecontext-createbitmapfromdxgisurface%28idxgisurface_constd2d1_bitmap_properties1_id2d1bitmap1%29).

| Item | Especificações aceitas |
| --- | --- |
| recurso | um de `texture` ou `surface` |
| configuração | único mip, único array, contagem de amostras 1, recurso comum que pode ser usado como destino de renderização |
| formato de cor | `B8G8R8A8_UNORM` ou `B8G8R8A8_UNORM_SRGB` |
| alpha | `PREMULTIPLIED` ou `IGNORE` |
| dimensões e DPI | dimensões em pixels físicos que correspondem ao recurso, DPI positivo |
| Geração | Geração não nula para device e target, respectivamente |

Não é possível usar diretamente como destino de renderização um resource para leitura pela CPU ou uma surface de outro dispositivo. A leitura é realizada pelo aplicativo usando outro resource.

## Renderizar o quadro e confirmar

A seguir, está a função que desenha o terminal na texture configurada, e a aplicação adota esses pixels. São passados o renderizador criado e a visualização da UI posicionada e sincronizada. Este é um trecho que não inclui a criação do device e da texture, nem a exibição na janela.

```c
#include <boxrig/render/d3d11.h>

boxrig_renderer_status render_terminal(boxrig_d3d11_renderer *renderer,
    boxrig_ui_view *view, uint64_t device_generation,
    uint64_t target_generation)
{
    boxrig_renderer_frame_token token;
    boxrig_renderer_status status = boxrig_d3d11_renderer_prepare_frame(
        renderer, view, NULL, device_generation, target_generation, &token);
    if (status != BOXRIG_RENDERER_OK) return status;

    /* Keep this target's pixels as the completed frame. */
    return boxrig_d3d11_renderer_accept_frame(renderer, &token);
}
```

No momento em que prepare for successful, a área que requer re-renderização ainda está sendo mantida. Se os resultados não forem adotados, chame abort em vez de accept. Não aceita accept duplo nem tokens de geração anterior. Do início da renderização até a conclusão, o aplicativo deve impedir outros acessos ao mesmo destino de renderização.

Por padrão, a chamada é feita apenas a partir do thread de criação. Mesmo em configurações para múltiplos threads, não é possível realizar chamadas simultâneas. A referência ao COM é mantida pelo renderizador, mas o renderizador é descartado antes que a referência final ao device do aplicativo e ao destino de renderização seja liberada.

## Manipulação de fontes e imagens

A seleção de fonte e o posicionamento de caracteres utilizam uma implementação comum do DirectWrite. Após registrar fontes de arquivo ou de memória, é possível passar o ID de recurso para a especificação da fonte. Os arquivos permanecem disponíveis durante a vida útil do renderizador, enquanto, no registro em memória, os dados de entrada são copiados.

O DPI alinha o destino de renderização com as configurações de renderização de caracteres. Em superfícies transparentes, em vez de ClearType, seleciona-se um método efetivamente disponível, como grayscale. Os caracteres coloridos que utilizam as camadas COLR/CPAL dependem da disponibilidade e da política do DirectWrite 2, podendo ser verificados em `color_layers`. Caracteres coloridos em formatos SVG ou bitmap também não são tratados como tendo a mesma capacidade.

Há limites para o número de imagens e o número de bytes, bem como para o número de células. Se uma única imagem exceder o limite, a frame falhará e deixará um pedido de re-renderização. É possível verificar o uso, a quantidade de re-renderizações e a capacidade efetiva com `get_statistics()` e `get_diagnostic()`.

## Alteração do destino de renderização e perda de dispositivo

Na alteração de tamanho, o novo resource e a geração de destino aumentada são passados para `set_target()`. Se a alteração normal falhar, o destino de renderização anterior é mantido. Não é possível realizar a alteração enquanto houver quadros em processamento. Ao alterar o destino de renderização do mesmo renderizador, o DPI é mantido. Caso o DPI mude, ele é redefinido e a geração é realizada.

Se o loss do diagnóstico for TARGET, um novo destino de renderização será preparado. Se for DEVICE, o aplicativo criará novamente o device e o renderizador. O próprio renderizador não resetará o device do aplicativo. O HRESULT original e o `device_reason` podem ser mantidos como diagnóstico.

## Exemplo de execução e condições

O [exemplo completo](../../examples/win32/d3d11_renderer.c) lê de volta os pixels do destino de renderização e os salva em `boxrig-d3d11.ppm`. Com `--check`, a gravação do arquivo é omitida, e a validação ocorre sobre a aceitação de pixels e quadros. Como este exemplo cria o device por conta própria, adiciona-se `-ld3d11` à especificação do link do SDK.

A distinção entre o SO e o ambiente de validação é a mesma que a das [condições de ambiente dos componentes](./d3d11-component.md#ambiente-e-sdk-suportados). Se não for possível criar a interface Direct2D necessária, a geração retornará HRESULT indicando falha, e a saída será NULL.

[Cabeçalho Público](../../include/boxrig/render/d3d11.h), [Modo de Renderização](./renderers.md), [Índice da Documentação](./index.md)
