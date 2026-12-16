# Usar janela filho do Direct3D 11

[English](../en/d3d11-component.md) · [العربية](../ar/d3d11-component.md) · [Español](../es/d3d11-component.md) · [Français](../fr/d3d11-component.md) · [हिन्दी](../hi/d3d11-component.md) · [日本語](../ja/d3d11-component.md) · [한국어](../ko/d3d11-component.md) · Português · [Русский](../ru/d3d11-component.md) · [简体中文](../zh-CN/d3d11-component.md)

Ao usar o componente Direct3D 11 da boxrig UI, é possível inserir um terminal renderizado por GPU dentro de uma janela Win32 existente. As APIs de terminal, modelo, entrada e posicionamento são comuns aos componentes Win32 padrão. O aplicativo fornece a janela pai, e o componente gerencia o aguardo da conclusão do dispositivo, da swapchain e da exibição.

No [exemplo de execução](#exemplo-de-execução), você pode testar a exibição de uma string fixa, a transparência e a alternância entre os modos de renderização. Se você estiver desenhando em uma texture já existente na aplicação, use o [renderizador Direct3D 11](./d3d11-renderer.md).

## Ambiente e SDK suportados

São necessários o Direct3D 11 e o Direct2D 1.1. Os requisitos para a disponibilização da API incluem o Platform Update do Windows 7 SP1 ou o Windows 8 em diante, mas também é condição que seja possível gerar a interface e o destino de renderização efetivamente necessários. A composição com transparência requer funcionalidades adicionais. Consulte a [Descrição do Platform Update da Microsoft](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7).
Consulte a [procedimento de teste em hardware real](./development/testing.md#preparar-um-dispositivo-windows-físico) para saber como verificar a exibição e a transparência, que dependem do SO e da GPU.


Na raiz do repositório, criamos um SDK diferente para cada arquitetura.

```sh
make install-win32-d3d11-amd64 PREFIX="$PWD/build/sdk-d3d11-amd64"
export PKG_CONFIG_LIBDIR="$PWD/build/sdk-d3d11-amd64/lib/pkgconfig"
x86_64-w64-mingw32-gcc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  build/sdk-d3d11-amd64/share/boxrig/examples/win32/d3d11_component.c \
  $(pkg-config --cflags --libs --static boxrig-win32-d3d11) \
  -o build/d3d11_component.exe
```

No i686, altere o alvo, o prefixo e o compilador para os destinados ao i686. Este módulo é uma biblioteca estática. Não é necessário adicionar e colocar a DLL do boxrig.

## Posicionar na janela pai

A seguir, está a função que cria uma janela filho de um terminal com renderização em GPU. Trata-se de um trecho da parte de geração chamada após preparar COM, a janela pai, o terminal e o modelo de UI. Ao conectar o posicionamento e o processamento de quadros, é possível exibir os caracteres passados ao core. O motivo detalhado do fracasso na geração é retornado para `native_result`.

```c
#include <boxrig/win32/d3d11_component.h>

boxrig_ui_status create_d3d11_child(HINSTANCE instance, HWND parent,
    boxrig_ui_model *model, HRESULT *native_result,
    boxrig_win32_terminal_component **component_out)
{
    boxrig_win32_terminal_component_config config =
        boxrig_win32_terminal_component_config_default();
    boxrig_win32_d3d11_config graphics = boxrig_win32_d3d11_config_default();
    graphics.creation_result = native_result;
    return boxrig_win32_d3d11_terminal_component_create_child(
        instance, parent, model, &config, &graphics, component_out);
}
```

Por padrão, solicita um dispositivo de hardware. Mesmo em caso de falha, não seleciona automaticamente novamente o WARP ou a renderização padrão. O ponteiro de saída durante a geração é usado apenas durante a geração e não é mantido no componente. O sucesso ou fracasso geral é determinado por `boxrig_ui_status`.

## Avançar com a renderização e a espera

Após a sincronização do modelo, chama-se o normal `boxrig_win32_terminal_component_frame()`. Se `additional_dispatch` se tornar falso, aguarda-se combinando a mensagem nativa com `activity_handle()`. Somente após receber efetivamente a notificação desse handle, chama-se `dispatch_activity()` e avança-se para o próximo frame.

Não continue executando o loop apenas porque `frame_pending` for verdadeiro. A geração, a entrada, a renderização e o descarte são realizados no thread de criação. Você pode verificar a conexão com o estado de espera no [run_component](../../examples/win32/d3d11_component.c) do exemplo completo.

## Transparência e alteração de tamanho

Distingue-se o alpha do plano de fundo da transparência de nível superior. Apenas o alpha da superfície de exibição fornecida por um componente não garante que haja transparência até a área de trabalho. O aplicativo que gerencia o pai prepara as condições de composição.

O exemplo `--transparent` incluído é uma configuração que usa `WS_EX_NOREDIRECTIONBITMAP` para um pai não layered. Para o significado do estilo do pai, consulte [Estilo de janela estendido do Windows](https://learn.microsoft.com/en-us/windows/win32/winmsg/extended-window-styles). Com `--fallback`, o componente e a janela pai são descartados, e um pai para renderização padrão é recriado. É uma configuração na qual o estilo do pai para transparência não é herdado diretamente para a renderização opaca.

Para a configuração que alterna entre transparência de fundo e semitransparência total mantendo o pai normal, consulte o [Controle de Transparência](../../examples/boxrig_term/win32/opacity.c) do terminal anexo. A renderização do fundo do pai e a aplicação de atributos são realizadas pelo proprietário do pai.

A alteração de tamanho é passada para o `allocate()` comum. Mesmo durante a preparação do novo destino de renderização, a exibição concluída imediatamente anterior é mantida. Após definir as dimensões nativas e o número de linhas e colunas do terminal, retorne o processo de conclusão de cada um.

## Investigar e recuperar falhas

`get_diagnostics()` retém HRESULT, falhas na composição, gerações do dispositivo e do destino de renderização, o alpha real e o número de quadros aceitos. Se apenas DirectComposition não estiver disponível, pode ser possível utilizar renderização opaca. Se a exigência obrigatória de transparência não puder ser atendida, ocorrerá falha.

A perda do dispositivo sob gerenciamento faz com que o componente reconfigure os recursos. Se a recuperação não for possível, o aplicativo descarta o componente e o pai necessário, e gera outro método com o mesmo terminal e modelo. O processo de seleção da alternativa é colocado explicitamente no lado do aplicativo.

## Exemplo de Execução

Ao executar `d3d11_component.exe` no Windows, é exibido um terminal com string fixa. O `--check` conclui a primeira frame e encerra. `--transparent --fallback` é a reconstrução da exibição de transparência para renderização padrão, e o `--warp` é a verificação de funcionamento com o WARP especificado.

[Código-fonte completo](../../examples/win32/d3d11_component.c), [Integração com Win32](./platforms/win32.md), [índice da documentação](./index.md)
