# Índice da API pública

[English](../../en/reference/api.md) · [العربية](../../ar/reference/api.md) · [Español](../../es/reference/api.md) · [Français](../../fr/reference/api.md) · [हिन्दी](../../hi/reference/api.md) · [日本語](../../ja/reference/api.md) · [한국어](../../ko/reference/api.md) · Português · [Русский](../../ru/reference/api.md) · [简体中文](../../zh-CN/reference/api.md)

Você pode buscar o cabeçalho público a partir da operação desejada, como interpretação da saída do terminal, busca por string, incorporação em janelas etc. Para processamentos que não utilizam a tela e para renderização personalizada, use o boxrig core. Para renderização e recebimento de entrada específicas para cada ambiente, use o boxrig UI. A API pública é em C99 e também pode ser chamada a partir de C++.

Consulte o [exemplo de implementação no README](../../../README_pt.md#exemplos-de-implementação) para o código e os resultados mínimos, e o [conceito básico](../architecture.md) para as relações entre objetos. A seguir, encontra-se um índice por uso. As condições de cada API podem ser verificadas nos comentários de cabeçalho dos links correspondentes.

## Comunicando-se com o core

| Uso | Cabeçalho Público | Guia |
| --- | --- | --- |
| Seleção de funcionalidades do core, valores de configuração do SDK distribuído | [config.h](../../../include/boxrig/config.h) | [Definições de funcionalidades e valores padrão](../core-features.md#definição-de-funções-e-valores-padrão) |
| Geração de terminal, análise, célula, histórico de rolagem, envio, solicitação ao host | [terminal.h](../../../include/boxrig/terminal.h) | [core passo a passo](../step-by-step/step-by-step-core.md) |
| Conversão de codificação de caracteres, reserva de saída, notificação de recebimento após conversão | [terminal.h](../../../include/boxrig/terminal.h) | [Registro e alternância de conversores](../encoding-hooks.md) |
| String, seleção, busca, monitoramento, reconhecimento, imagem, relógio | [terminal.h](../../../include/boxrig/terminal.h) | [String](../text.md), [Especificações de imagem](./graphics.md) |
| Expressão regular de string arbitrária, captura, validação de nome antes da comparação | [regex.h](../../../include/boxrig/regex.h) | [Expressão Regular](../regex.md) |
| Sessão de comunicação não bloqueante | [session.h](../../../include/boxrig/session.h) | [Sessão](../sessions.md) |
| fd POSIX e PTY | [posix.h](../../../include/boxrig/posix.h) | [Sessão](../sessions.md) |
| Comunicação Win32 e PTY | [session.h](../../../include/boxrig/win32/session.h), [pty.h](../../../include/boxrig/win32/pty.h) | [Win32](../platforms/win32.md) |

Ao exibir o corpo do texto do terminal, é possível obter o final do corpo da linha lógica por meio de `boxrig_text_fragment_view.projected_end_column`, retornado por `boxrig_terminal_get_text_fragment()`. O valor é o número da coluna da linha lógica, inclui o espaço em branco final exibido como caractere e não inclui células apagadas. Para cada linha física dividida por quebra automática, é retornado o mesmo final do corpo da linha lógica.

Em linhas lógicas com espaço após o texto, ao selecionar normalmente a 1ª célula logo após o texto, é possível selecionar o quebra de linha entre ela e a linha lógica seguinte. Se for selecionado até o quebra de linha, a cópia conterá LF (`\n`). Se for selecionado apenas o quebra de linha, será incluído apenas o LF. O preenchimento e o contorno da seleção não se estendem às células não utilizadas após o texto. O intervalo de uma seleção retangular é tratado de forma separada das regras desta seleção normal.

## UI e Entrada

| Uso | Cabeçalho Público | Guia |
| --- | --- | --- |
| Sincronização de modelo e alterações | [ui.h](../../../include/boxrig/ui.h) | [Conceitos básicos](../architecture.md) |
| Visualização, layout, quadro, componente comum | [view.h](../../../include/boxrig/ui/view.h), [component.h](../../../include/boxrig/ui/component.h) | [UI passo a passo](../step-by-step/step-by-step-ui.md) |
| Tecla, atalho, colar | [input.h](../../../include/boxrig/ui/input.h), [shortcut.h](../../../include/boxrig/ui/shortcut.h), [input_text.h](../../../include/boxrig/ui/input_text.h) | [Configurações de envio e recebimento](../terminal-io.md) |
| Texto em composição do IME, candidatos, documento editável | [composition.h](../../../include/boxrig/ui/composition.h), [candidates.h](../../../include/boxrig/ui/candidates.h), [editable.h](../../../include/boxrig/ui/editable.h) | [Entrada e IME](../input-ime.md) |
| Diagnóstico do modo direto do IME, estado de conexão e motivo da seleção | [ime.h](../../../include/boxrig/ime.h) | [Seleção do caminho de entrada](../input-ime.md#selecionar-caminho-de-entrada) |
| Fonte e disposição de caracteres | [text_layout.h](../../../include/boxrig/ui/text_layout.h) | [Fonte e disposição](../fonts-and-layout.md) |
| Relógio, intermitência, espera | [animation.h](../../../include/boxrig/ui/animation.h), [blink.h](../../../include/boxrig/ui/blink.h), [animation_poll.h](../../../include/boxrig/ui/animation_poll.h) | [intermitência](../blinking.md) |
| Cor, imagem de fundo, cursor, seleção, barra | [color.h](../../../include/boxrig/ui/color.h), [image.h](../../../include/boxrig/ui/image.h), [decoration.h](../../../include/boxrig/ui/decoration.h), [scrollbar.h](../../../include/boxrig/ui/scrollbar.h) | [fundo](../background.md), [decoração](../decorations.md), [barra](../scrollbars.md) |

## Componentes por Ambiente

| Ambiente | Cabeçalho público e descrição |
| --- | --- |
| X11 | [x11.h](../../../include/boxrig/x11.h), [component.h](../../../include/boxrig/x11/component.h), [Guia de Integração](../platforms/x11.md) |
| GTK 3 | [gtk3.h](../../../include/boxrig/gtk3.h), [terminal_widget.h](../../../include/boxrig/gtk3/terminal_widget.h), [Guia de Integração](../platforms/gtk.md) |
| GTK 4 | [gtk4.h](../../../include/boxrig/gtk4.h), [terminal_widget.h](../../../include/boxrig/gtk4/terminal_widget.h), [Guia de Integração](../platforms/gtk.md) |
| Wayland nativo | [wayland.h](../../../include/boxrig/wayland.h), [Guia de Integração](../platforms/wayland.md) |
| Win32 | [win32.h](../../../include/boxrig/win32.h), [component.h](../../../include/boxrig/win32/component.h), [Guia de Integração](../platforms/win32.md) |

Os adaptadores de entrada, as requisições do host e os detalhes de transparência de cada ambiente também estão no mesmo diretório. Mesmo que haja funções de configuração em uma interface comum, nem todos os ambientes implementam a mesma funcionalidade. Verifique em [Suporte por ambiente](./platform-support.md).

## Módulo de adição de renderização, notificações e plano de fundo

O OpenGL utiliza [opengl.h](../../../include/boxrig/render/opengl.h) e [runtime.h](../../../include/boxrig/render/runtime.h), e o Direct3D 11 utiliza [d3d11.h](../../../include/boxrig/render/d3d11.h). Para as diferenças entre janelas filhas por ambiente e os renderers que exportam para o destino de renderização emprestado, consulte [modo de renderização](../renderers.md).

As notificações são conectadas em [notification.h](../../../include/boxrig/ui/notification.h), [notification_dispatch.h](../../../include/boxrig/ui/notification_dispatch.h) e [freedesktop.h](../../../include/boxrig/notification/freedesktop.h). Os efeitos de fundo utilizam [background_effect.h](../../../include/boxrig/ui/background_effect.h) e o provider de cada ambiente. As formas de uso estão descritas em [Integração com o host](../host-integration.md) e [Plano de fundo](../background.md).

## Como ler a API e códigos de resultado

As definições públicas estão em `include/boxrig/`. Nos comentários de cada cabeçalho, estão descritos os argumentos, o valor de retorno, o período de empréstimo e o estado após falha. Não é necessário que o aplicativo consulte os cabeçalhos internos.

O `boxrig_status` do core é tratado da seguinte forma. Como as APIs por ambiente possuem tipos de resultado e diagnósticos dedicados, não faça a conversão presumindo que os valores sejam iguais.

| Estado | Tratamento pelo lado chamador |
| --- | --- |
| OK | O processamento foi concluído |
| INVALID_ARGUMENT | Verifique a combinação de argumentos e configurações |
| OUT_OF_MEMORY, LIMIT_EXCEEDED | Verifique a falta de memória e o limite de configuração |
| WOULD_BLOCK | Prossiga com a fila etc., e então tente novamente os itens não processados de acordo com o contrato |
| INCOMPLETE | O resultado atual da reconstrução está incompleto. Obtenha-o após prosseguir com a varredura ou nova varredura |
| STALE | A posição ou o intervalo mantidos estão desatualizados. Obter novamente |
| BUSY | Há outro proprietário ou processos incompletos |

No `feed()`, verificam-se tanto o estado quanto o número de bytes consumidos. Quando o evento de envio for `WOULD_BLOCK`, todo o evento é reintentado. Exemplos dessa diferença podem ser encontrados nas [configurações de envio e recebimento](../terminal-io.md) e na [sessão](../sessions.md).

## Propriedade e Guias Relacionadas

O terminal, o modelo e a visualização gerados são descartados primeiro pelo lado que os está emprestando. Normalmente, a ordem é visualização, modelo e terminal. O display externo, a janela pai, o contexto GL e o dispositivo D3D são mantidos até o término de seus respectivos contratos de empréstimo.

Os ponteiros retornados de células ou solicitações do host podem não permanecer válidos após as seguintes alterações. Para strings mantidas por longos períodos, use snapshots, e para solicitações assíncronas, respeite a ordem de conclusão, cancelamento e descarte. [Conceitos Básicos](../architecture.md), [String](../text.md) e [Integração com o Host](../host-integration.md) explicam a vida útil específica.

[Índice de Documentação](../index.md)
