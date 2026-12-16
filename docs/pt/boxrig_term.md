# Usar o terminal incluso

[English](../en/boxrig_term.md) · [العربية](../ar/boxrig_term.md) · [Español](../es/boxrig_term.md) · [Français](../fr/boxrig_term.md) · [हिन्दी](../hi/boxrig_term.md) · [日本語](../ja/boxrig_term.md) · [한국어](../ko/boxrig_term.md) · Português · [Русский](../ru/boxrig_term.md) · [简体中文](../zh-CN/boxrig_term.md)

`boxrig_term` é um exemplo de código de implementação de terminal que opera um shell usando as APIs públicas do boxrig core e do boxrig UI. É possível testar caracteres coloridos, imagens, seleção e cópia,IME, transparência de fundo etc., e verificar como integrar ao aplicativo a partir do código-fonte. A seguir, um exemplo de exibição da saída do shell com `boxrig_term`.

![Exemplo de exibição de operação do shell com o boxrig_term](../../images/shell.png)

Nesta página, é explicado como iniciar exemplos de implementação e testar a exibição e as operações. As variáveis de ambiente e atalhos mostrados aqui são configurações exclusivas para o `boxrig_term`. A partir de aplicativos que utilizam a biblioteca, as configurações são feitas por meio da API de cada funcionalidade.

## Objetivo e preparação do demo

No `boxrig_term`, o conteúdo do terminal é responsabilidade do core, enquanto a renderização e o recebimento de entrada são de responsabilidade da UI. O início do shell, a comunicação e o loop de eventos são conectados pelo lado da aplicação. Se desejar verificar os papéis a partir de um código curto, consulte o [exemplo de implementação no README](../../README_pt.md#exemplos-de-implementação). Se quiser criar um terminal de forma gradual, consulte o [passo a passo para a UI](./step-by-step/step-by-step-ui.md). A implementação completa pode ser acompanhada a partir de aplicações em [X11](../../examples/boxrig_term/x11/application.c), [GTK 3](../../examples/boxrig_term/gtk3/application.c), [GTK 4](../../examples/boxrig_term/gtk4/application.c), [Wayland](../../examples/boxrig_term/wayland/application.c) e [Win32](../../examples/boxrig_term/win32/application.c).

Siga as [Instruções de Compilação](./building.md) para criar com `make native` no Linux e com `make win32` no Windows. Prepare as bibliotecas de GUI e o ambiente de execução necessários. Apenas compilar o core não permite executar a demonstração do terminal.

Se você quiser manter o conteúdo exibido constante para verificação, pode iniciar o [boxrig_emitter](./boxrig_emitter.md) como um processo filho. Se quiser aprender o uso da biblioteca passo a passo, consulte [UI step-by-step](./step-by-step/step-by-step-ui.md).

## Executar em cada ambiente

A partir da raiz do repositório, execute o comando do ambiente a ser utilizado.

```sh
./build/boxrig_term/x11/boxrig_term
./build/boxrig_term/gtk3/boxrig_term
./build/boxrig_term/gtk4/boxrig_term
./build/boxrig_term/wayland/boxrig_term
```

No Linux, `SHELL` é usado como processo filho. Se não estiver definido, `/bin/sh` é usado. Quando se especifica um programa a ser executado, ele é colocado após `--`.

```sh
./build/boxrig_term/x11/boxrig_term -- /bin/sh -l
```


A versão nativa para Wayland requer um compositor Wayland em execução. Com `BOXRIG_WAYLAND_DECORATION=auto`, são selecionadas as decorações do servidor disponíveis, libdecor e, por último, sem decoração, nessa ordem. `server` e `client` falham se o modo especificado não puder ser usado, e `none` não cria decorações. libdecor é uma dependência de compilação opcional.

No Windows, execute `build\boxrig_term\win32\amd64\boxrig_term.exe` ou `i686\boxrig_term.exe` da ABI alvo. Também é necessário `boxrig_term_launcher.exe` na mesma pasta. O processo filho padrão é o Prompt de Comando. Se você tentar com Wine a partir do Linux, pode executar da seguinte forma, mas mantenha separado da verificação de renderização e ConPTY no Windows real.

```sh
wine ./build/boxrig_term/win32/amd64/boxrig_term.exe
```

## Operações de teclado, mouse, cópia e link

| Ação | Resultado |
| --- | --- |
| Arrastar com o botão esquerdo pressionado | Selecionar o texto caractere por caractere |
| Clique duplo ou triplo | O clique duplo seleciona uma palavra segundo as regras do Unicode. O triplo seleciona a linha lógica inteira, incluindo as linhas geradas pela quebra automática. |
| Ctrl + arrastar com o botão esquerdo | Selecionar um retângulo de linhas e colunas |
| Shift + arrastar | Selecionar no terminal mesmo quando o processo filho rastreia o mouse |
| Ctrl + Shift + C | Copiar a seleção para CLIPBOARD |
| Ctrl + Shift + V ou Shift + Insert | Colar de CLIPBOARD |
| Clique do meio | Colar de PRIMARY quando disponível no Linux |
| Clique com o botão direito | Copiar a seleção válida para CLIPBOARD se o rastreamento do mouse não tiver prioridade |
| Roda do mouse | Rolar o histórico em 3 linhas ou enviar a entrada ao processo filho se ele estiver rastreando o mouse |
| Shift + roda do mouse | Rolar o histórico do terminal |
| Ctrl＋roda do mouse | Ampliar/Reduzir caracteres |

Múltiplos cliques com o Ctrl também realizam uma seleção de caracteres em forma de retângulo. O destino definido no início da seleção é mantido até o final, e, mesmo que a tecla de modificação mude durante o processo, não há envio duplicado ao PTY. A cópia em retângulo separa as linhas exibidas por LF e, por padrão, remove células vazias que se estendem até a extremidade direita da linha, bem como espaços de um caractere. Se houver caracteres à direita da seleção, os espaços imediatamente anteriores a eles são mantidos. Com `BOXRIG_BLOCK_COPY_TRIM_TRAILING_SPACES=0`, os espaços são mantidos. Com `1`, eles são removidos.
Ao especificar esta variável de ambiente, é possível alternar mesmo enquanto o programa está em execução com Ctrl+Shift+F5. É possível copiar novamente a partir da mesma seleção. As linhas vazias também são mantidas, e o LF entre linhas é preservado. Não é adicionado nenhum LF extra no final. Para o tratamento de espaços de largura completa, caracteres de ligação etc., consulte [Seleção e cópia](./text.md#seleção-e-cópia). No Linux, o PRIMARY também é atualizado ao final da seleção. No Win32, o clipboard do sistema não é substituído apenas com o término da seleção.

Na tela alternativa, a barra de histórico de rolagem é desativada. Quando o rastreamento do mouse está desativado e o modo 1007 está ativo, a roda vertical pode ser configurada como teclas para cima e para baixo para o processo filho. Consulte a [tabela de correspondência](./reference/platform-support.md) para os limites de cópia e colagem e as diferenças entre ambientes.

Clique com o botão esquerdo, sem teclas modificadoras, para abrir links OSC 8 e links HTTP/HTTPS detectados automaticamente. O aplicativo aguarda um instante para distinguir o clique de um arrasto ou de vários cliques seguidos. Se o ponteiro sair do link, a janela perder o foco ou o texto mudar, o aplicativo cancela a abertura. Links OSC 8 têm prioridade. Se o URI não for permitido, o aplicativo também não abrirá o link detectado automaticamente em seu lugar. URIs sem nome de host, com espaços em branco ou caracteres de controle ou com mais de 8192 bytes não são abertos. A opção `BOXRIG_AUTO_URLS=0` desativa apenas a detecção automática.

## Alterar fonte e exibição

Use Ctrl＋`+`/`-` para ampliar ou reduzir o tamanho dos caracteres, e Ctrl＋`0` para retornar ao padrão. Por padrão, o cursor é um retângulo em intermitência. Ao executar `printf '\033[5 q'` a partir do shell, ele se torna uma barra vertical em intermitência. Com `printf '\033[1 q'`, torna-se um retângulo. É necessário um espaço imediatamente antes de `q`.

| Variável de ambiente | Conteúdo a testar | Troca quando ativo |
| --- | --- | --- |
| `BOXRIG_SCROLLBAR=always/auto/never` | Exibir a barra sempre / quando há histórico de rolagem / ocultar | Ctrl+Shift+F9 |
| `BOXRIG_GRID_ALIGNMENT=auto/top` | Alinhar automaticamente as linhas do terminal no Linux ou centralizá-las na parte superior (padrão é `auto`) | Especificar na inicialização |
| `BOXRIG_SELECTION_STYLE_DEMO=1` | Decoração da seleção | Ctrl+Shift+F10 |
| `BOXRIG_CURSOR_STYLE_DEMO=1` | Decoração do cursor | Ctrl+Shift+F11 |
| `BOXRIG_CURSOR_STYLE_DEMO=2` | 3 formas de caixas preenchidas conforme o foco | Ctrl+Shift+F11 |
| `BOXRIG_FONT_ANTIALIAS=system/grayscale` | Desenha os contornos dos caracteres no padrão do sistema ou em tons de cinza (por padrão, `system`) | — |
| `BOXRIG_BOX_DRAWING=legacy/conservative/bulk` | Renderização de linhas de contorno do Cairo (padrão é `conservative`) | — |
| `BOXRIG_COLOR_GLYPHS=0/1` | Exibição monocromática/colorida de emojis etc. no Linux | Ctrl+Shift+F11 |
| `BOXRIG_COLOR_FILTER_DEMO=1` | Correção das cores de exibição | Ctrl+Shift+F12 |
| `BOXRIG_AMBIGUOUS_WIDTH=narrow/wide/font` | Exibir caracteres de largura ambígua em 1 coluna / 2 colunas / dependendo da fonte | Especificar na inicialização |

Se não houver especificação, a barra será sempre exibida e a fonte colorida estará ativa. O valor padrão para caracteres de largura ambígua é 1 coluna de `narrow`. Para fixar em 2 colunas, especifique `wide`. Para deixar dependente da fonte, especifique `font`. No modo dependente da fonte, a largura de avanço é arredondada para cima para um número inteiro de colunas, e o glifo é posicionado no centro com a largura original. Por exemplo, para 2,1 células, resultam 3 colunas. A tecla de alternância para demonstração só pode ser usada quando a variável de ambiente correspondente estiver definida.
Teste individualmente os dois demos que utilizam a tecla F11.

Nas versões GTK3, X11 e nativa Wayland, ao arrastar a borda de uma janela normal, a largura e a altura do terminal mudam em incrementos de célula. No modo maximizado ou em disposição em ladrilhos, são utilizadas a largura e a altura atribuídas pelo gerenciador de janelas.

Em alguns ambientes Wayland, foi observado o fenômeno em que, ao soltar o botão do mouse, a janela da versão GTK3 retorna ao tamanho em que estava durante o arraste. O problema é reproduzido na combinação do pacote GTK3 `3.24.41-4ubuntu1.3` do Ubuntu 24.04 com o Weston 13.0.0. [Processo de restauração de tamanho do GTK3 em Wayland](https://github.com/GNOME/gtk/blob/11ba24a1f643447d98c09cf71dfe5be305d94733/gdk/wayland/gdkwindow-wayland.c#L1693-L1731)

O padrão `auto` posiciona todas as linhas da saída na parte superior, enquanto todas elas caberem na área de exibição. Quando não couberem mais devido a quebras de linha ou quebra de página, a última linha é alinhada na parte inferior. Ao ampliar a janela e fazer com que todas as linhas caibam, ou logo após limpar a tela, o posicionamento volta a ser na parte superior.

Por exemplo, ao maximizar um terminal com saída para 24 linhas, se a altura da área de exibição ficar 1 pixel menor que 24 linhas, apenas 1 pixel acima da primeira linha ficará oculto na parte superior. Para sempre alinhar para cima, especifique `top`. Nesse caso, a exibição será feita até onde couberem todas as linhas, deixando margem na parte inferior. Em ambas as configurações, serão exibidas apenas as colunas inteiras da esquerda, e os valores fracionários ficarão como margem na extremidade direita.

```sh
BOXRIG_GRID_ALIGNMENT=top ./build/boxrig_term/wayland/boxrig_term
```


O exemplo alterna entre aplicar a correção, desativá-la e aplicar uma correção que mantém as cores originais. As cores armazenadas pelo terminal e o texto copiado permanecem iguais.

```sh
BOXRIG_COLOR_FILTER_DEMO=1 ./build/boxrig_term/x11/boxrig_term --renderer=x11
```

Se estiver configurando via API, consulte [Fonte](./fonts-and-layout.md), [Correção de cor](./color-filters.md), [Decoração](./decorations.md) e [Barra](./scrollbars.md).

## Selecionar entrada e IME

| Variável de ambiente | Seleção |
| --- | --- |
| `BOXRIG_GTK_IME=auto/gtk/ibus/fcitx5/fcitx4` | Seleção automática do GTK, GTK padrão, IBus direto, fcitx 5/4 direto |
| `BOXRIG_WAYLAND_IME=auto/wayland/ibus/fcitx5/fcitx4` | Seleção automática nativa do Wayland, text-input-v3, IBus direto, fcitx 5/4 direto |
| `BOXRIG_IME_CANDIDATES=auto/system/client` | Automático, do lado do SO, candidatos dentro do terminal |

`GTK_IM_MODULE` não vazio tem prioridade sobre a seleção automática do lado do GTK. Normalmente, para selecionar apenas o GTK, use `BOXRIG_GTK_IME=gtk`. `wayland`, especificado no Wayland nativo, também tem prioridade sobre a especificação de candidatos dentro do terminal.

A funcionalidade de sugestões dentro do terminal é a capacidade de renderizar diretamente as informações de sugestões do IBus/fcitx 5/4. Não é possível obter a mesma lista de sugestões pela via padrão GTK/Wayland. Como a via X11 do GTK 4 deixa o processamento de coordenadas das sugestões a cargo do módulo GTK, mesmo especificando `ibus`, `fcitx5` ou `fcitx4`, não ocorre a troca para a conexão direta. As sugestões são selecionadas pelo teclado, e o clique na área de sugestões não é enviado ao PTY.
Ao perder o foco, os candidatos são removidos e, mesmo ao recuperá-lo, os candidatos antigos não são exibidos novamente. O AUTO padrão seleciona o destino de conexão diretamente a partir das configurações e dos serviços em execução. O GTK mantém o módulo fcitx já selecionado. É possível verificar o caminho efetivo por meio dos diagnósticos `ime-route`, `direct-backend`, `direct-selection`, `candidate-owner` e `candidate-reason`.
Mesmo quando se solicita CLIENT no fcitx 5/4, o proprietário do candidato permanece NONE até que se receba uma notificação de candidatos válidos. Os candidatos internos do terminal da série 4 são um painel de string que agrupa o texto em composição e os candidatos. Como o número de candidatos individuais não é notificado, `candidate-count=0` permanece durante a exibição. Para restrições à exibição do painel e a serviços compatíveis com a série 4, consulte [Entrada e IME](./input-ime.md#selecionar-caminho-de-entrada).

O demo normal não fornece um documento de edição de propriedade do aplicativo. Portanto, o aviso de não suporte quando o IBus solicita strings periféricas não significa que não será possível exibir caracteres na tela. As formas de fornecer um documento de edição e as restrições aos métodos de entrada estão descritas em [Entrada e IME](./input-ime.md) e [Suporte por ambiente](./reference/platform-support.md).

## Selecionar modo de renderização e plano de fundo

O `--renderer=name` deve ser colocado antes do `--` que especifica o processo filho.

| Ambiente | Valores especificáveis | Seleção de auto |
| --- | --- | --- |
| X11 | `auto`, `x11`, `opengl` | Testa ES/GL disponíveis e retorna à renderização padrão |
| GTK 3/4 | `auto`, `cairo`, `opengl` | Prioriza OpenGL e retorna ao Cairo |
| Wayland nativo | `auto`, `wayland`, `opengl` | Se OpenGL estiver UNAVAILABLE na geração, usa renderização padrão |
| Win32 | `auto`, `win32`, `opengl`, `d3d11` | Testa ES/GL e usa renderização padrão. Também depende da compilação e das configurações de diagnóstico |

A especificação explícita de `opengl` é obrigatória. Portanto, se não puder ser usada, a inicialização falhará. O Wayland nativo não realiza a troca automática devido a falhas no contexto em execução. O padrão da própria biblioteca de widgets GTK é o Cairo, o que difere do modo auto deste demo. No GTK, com `BOXRIG_RENDERER_DEMO=1`, também é possível testar a prioridade para Cairo/OpenGL/OpenGL obrigatório por meio de Ctrl+Shift+F6/F7/F8.

A seguir, está um exemplo para X11 que torna o plano de fundo do terminal transparente e coloca um vermelho semitransparente por trás dele. São necessários OpenGL e um ambiente de janelas capaz de combinar a transparência.

```sh
BOXRIG_BACKGROUND_OPACITY=0 BOXRIG_BACKGROUND_RGBA=255,0,0,128 \
    ./build/boxrig_term/x11/boxrig_term --renderer=opengl
```

A opacidade de fundo varia de 0 a 100%, e cada componente RGBA varia de 0 a 255. `BOXRIG_BACKGROUND_IMAGE=cover/contain/stretch` é uma configuração para testar o padrão de tabuleiro embutido, e não recebe o nome do arquivo de imagem.

Com Ctrl＋`<`, diminui em 10%. Com Ctrl＋`>`, aumenta em 10%. Ctrl＋Shift＋O alterna entre 100% e o valor translúcido anterior, sendo 80% no início. Como `<` e `>` são símbolos lógicos, em arrays comuns também se pressiona Shift.

O efeito de fundo é `BOXRIG_BACKGROUND_EFFECT=none/prefer/require`. O padrão é none. Prefer permite continuar mesmo que não esteja disponível. Require falha se não estiver disponível. Para testar um provider arbitrário do GTK, use `gtk3/boxrig_term_effects` ou `gtk4/boxrig_term_effects` criados com `make gtk-background-effects`.
Consulte a [página de fundo](./background.md) para as condições do binário padrão e do SO.

O `BOXRIG_TRANSPARENCY_MODE=background/window/opaque` do Win32 seleciona apenas o plano de fundo, a janela inteira ou opaco. O valor inicial para transparência total é `BOXRIG_WINDOW_OPACITY=1..100`, com o padrão sendo 100. Se a transparência do plano de fundo não puder ser usada, retorna-se automaticamente à transparência total como padrão. `BOXRIG_TRANSPARENCY_FALLBACK=opaque` proíbe essa alternativa.
A partir do plano de fundo 0%, não fica completamente transparente, retornando à opacidade.

## Argumentos de inicialização e variáveis de ambiente

| Configuração | Valor/Objetivo |
| --- | --- |
| `-- command ...` | Iniciar o processo filho especificado |
| `BOXRIG_TERM` | `xterm-256color` por padrão. Também é possível especificar `xterm` |
| `BOXRIG_ALLOW_NOTIFICATIONS` | Permitir notificações somente quando houver correspondência exata com `1` |
| `BOXRIG_ALLOW_GRAPHICS_EXTERNAL` | Permitir dados de imagem externos somente quando houver correspondência exata com `1` |
| `BOXRIG_AUTO_URLS` | Desativar o reconhecimento automático de URL com `0` |
| `BOXRIG_CONPTY` | No Win32, os valores possíveis são `system`, `packaged-preferred`, `packaged-required` |
| `BOXRIG_CONPTY_DIRECTORY` | Caminho absoluto do ConPTY incluído |

Ao processo filho, é passado `COLORTERM=truecolor`, que indica suporte a cores de 24 bits. O mesmo ocorre se o `COLORTERM` do pai não estiver definido, for uma string vazia ou tiver outro valor. `NO_COLOR` e `FORCE_COLOR`, usados na seleção da exibição de cores, são herdados inalterados.

Para notificações no Linux, utiliza-se o serviço de notificações da sessão D-Bus. Para o Windows, utiliza-se a funcionalidade de notificações do Shell. Para restrições de frequência e diferenças ambientais do OSC 52, consulte [Integração com o host](./host-integration.md) e [Suporte por ambiente](./reference/platform-support.md).

## Diagnóstico e Encerramento

O modo especificado e o modo real são verificados no diagnóstico na inicialização. Apenas com o nome de especificação `auto` não é possível determinar se a renderização por GPU foi selecionada. As condições para GPU, IME e ConPTY estão reunidas na [tabela de correspondência](./reference/platform-support.md).

Ao fechar a janela, a comunicação é encerrada e o processo filho é coletado. No POSIX, é realizada uma rotina de encerramento que inclui SIGHUP. No Win32, é realizada uma rotina de encerramento que inclui o launcher. Mesmo quando Ctrl+C é tratado como encerramento do shell no ConPTY do Wine, um novo shell diferente, que perderia seu estado, não é automaticamente regenerado. O comportamento no momento do encerramento pode ser verificado no [exemplo de teste do Win32](../../tests/win32/test_win32_sample.c).

Para a reemissão da coluna VT por meio do ConPTY, consulte a [discussão upstream](https://github.com/microsoft/terminal/issues/1985).

[Índice de Documentação](./index.md)
