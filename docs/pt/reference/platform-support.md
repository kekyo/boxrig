# Suporte por ambiente e escopo de verificação

[English](../../en/reference/platform-support.md) · [العربية](../../ar/reference/platform-support.md) · [Español](../../es/reference/platform-support.md) · [Français](../../fr/reference/platform-support.md) · [हिन्दी](../../hi/reference/platform-support.md) · [日本語](../../ja/reference/platform-support.md) · [한국어](../../ko/reference/platform-support.md) · Português · [Русский](../../ru/reference/platform-support.md) · [简体中文](../../zh-CN/reference/platform-support.md)

As configurações que interpretam a saída do terminal apenas com o boxrig core, as configurações que exibem na boxrig UI e as configurações que executam um shell via PTY possuem condições de ambiente distintas. Nesta tabela, é possível verificar o SO necessário e as funcionalidades de renderização e entrada conforme a configuração utilizada. Para uma visão geral das funcionalidades, consulte [Situação de compatibilidade](../compatibility.md). Para o procedimento de integração, consulte [Guia por ambiente](../index.md#integrar-o-boxrig-a-um-aplicativo).

Exibimos separadamente as condições de uso no código e as formas de verificar essa funcionalidade. A possibilidade de efetivamente utilizar a exibição e a entrada também depende das funcionalidades do destino da conexão, do SO e dos drivers.

## Requisitos de core, UI e PTY

| Camada | Requisitos | Principal método de verificação |
| --- | --- | --- |
| core | C99, biblioteca padrão C. Dependências de Unicode, PNG e compactação são incorporadas à biblioteca estática | teste do core portátil |
| UI comum | core. Não é necessário nenhum sistema de janelas específico | testes unitários de modelo, entrada, layout e relógio |
| UI por ambiente | bibliotecas de renderização e entrada da próxima seção | testes de componentes, SDK e tela |
| POSIX PTY | PTY POSIX e E/S não bloqueante | testes de sessão e processo filho |
| Win32 PTY | Ambiente de execução que fornece ConPTY | Teste separando versões inclusas no SO e versões empacotadas |

Consulte o [Compilar e Instalar](../building.md) para o método de compilação, e consulte a [Sessão](../sessions.md) para a conexão do canal de comunicação.

## Linux e cada frontend

| Configuração | Condições de compilação e conexão | Principais métodos de verificação |
| --- | --- | --- |
| X11 | Xlib, Pango 1.50 ou superior, Cairo 1.18 ou superior, IBus 1.5.29 ou superior | Teste de renderização, entrada e área de transferência no Xvfb |
| GTK 3 | GTK 3.24 ou superior, Pango, Cairo e IBus comuns | Teste de SDK de widgets GDK X11/Wayland, Cairo/OpenGL |
| GTK 4 | GTK 4.14 ou superior, Pango, Cairo e IBus comuns | Teste de SDK de widgets GDK X11/Wayland, Cairo/OpenGL |
| Wayland nativo | wayland-client 1.22 ou superior, xkbcommon 1.6 ou superior, Pango, Cairo, IBus | Testes de renderização e entrada no Weston, e testes de protocolo em um servidor simulado |
| OpenGL | OpenGL 3.3 core ou OpenGL ES 3.0. GTK usa libepoxy, X11/Wayland usa EGL, etc. | Teste de renderização com GL de software. GPU e drivers devem ser verificados no ambiente de uso |

A compilação do Wayland utiliza XML fixo do wayland-protocols 1.50. O wayland-server é para testes. O xdg-shell, as decorações de janela e qualquer libdecor 0.2 ou superior são usados no lado do terminal anexo que possui uma janela de nível superior.

Os componentes nativos do Wayland exigem `wl_compositor`, `wl_shm` e `wl_subcompositor`. Se não estiverem presentes no momento da geração, não poderão ser utilizados. Se forem perdidos durante a execução, serão tratados como um estado de conexão fatal. Para teclado e ponteiro, é necessário separadamente o seat. Para o IME, o text-input-v3. E para cópia, os protocolos data-device/primary-selection correspondentes.
viewporter e fractional-scale são combinados para suportar escalas fracionárias. Em configurações que não possuem o protocolo necessário, essa funcionalidade não pode ser utilizada.

Na versão 2 da interface do text-input-v3, são tratados atributos de sílaba. Na versão 1, são tratados os textos em composição convencionais. Mesmo atualizando apenas a definição do protocolo, não serão adicionadas funcionalidades que não estejam disponíveis no destino da conexão. Consulte [original do protocolo](https://github.com/wayland-mirror/wayland-protocols/blob/1.50/unstable/text-input/text-input-unstable-v3.xml) e [procedimento de integração](../platforms/wayland.md). Não é compatível com touch, DnD, nem com o clipboard de HTML e imagens.

## Condições por camada do Windows

| Funcionalidade | Condição no código | Principal método de verificação |
| --- | --- | --- |
| core para i686, UI comum e fundamentos de comunicação | Baseado no Windows 2000. `_WIN32_WINNT=0x0500`, PE 5.0 | Auditoria de importação dos artefatos e testes funcionais de core, UI comum e sessão |
| mesma parte fundamental para amd64 | Baseado no Windows XP x64. `_WIN32_WINNT=0x0502`, PE 5.2 | Auditoria de importação dos artefatos e testes funcionais de core, UI comum e sessão |
| UI padrão Win32 | Vista SP2+ Platform Update, ou DirectWrite a partir do Windows 7 | Teste de funcionalidades e renderização do Wine. O Windows real será verificado separadamente no teste P2 |
| Janela filho do OpenGL | Além das condições de renderização básica de caracteres, OpenGL 3.3 core ou a extensão WGL ES correspondente com ES 3.0 | Verificar as capacidades da GPU, ICD e do formato de pixels no momento da geração |
| Renderizador D3D11 | Direct2D 1.1 a partir do Windows 7 SP1+Platform Update, dispositivo compatível com BGRA | Teste independente do renderer |
| Componente D3D11 | HWND swapchain requer DXGI 1.2. Para composição alfa, requer DirectComposition a partir do Windows 8 | Teste do componente e SDK. A composição final deve ser verificada em hardware real |
| ConPTY fornecido pelo SO | Windows 10 1809 em diante | Resolvido dinamicamente. Caso não esteja disponível, não pode ser utilizado |
| plano de fundo do sistema | Windows 11 build 22621 ou posterior | Consultar a capacidade de efeitos de fundo em tempo de execução |

A parte básica para o Windows 2000 não inclui a UI nativa nem o ConPTY. Se não houver a nova API de fallback de fontes do DirectWrite, são usadas a factory básica e a lista de fontes. A nova API de DPI também possui um caminho alternativo em tempo de execução. Como o DirectComposition também não é fornecido na [Windows 7 Platform Update](https://learn.microsoft.com/en-us/windows/win32/direct3darticles/platform-update-for-windows-7), as condições de renderização do D3D11 e do alpha de plano de fundo são separadas.

A ABI básica é `make test-win32-core-artifacts test-win32-ui-artifacts` e audita o formato do artefato e as importações. Apenas a auditoria de importações e a execução no Wine não equivalem à confirmação do funcionamento em cada sistema operacional antigo. Para a escolha entre o ConPTY fornecido com o SO e a versão embutida, consulte as [condições de distribuição](./distribution.md).

## Modo de renderização e transparência e efeitos de plano de fundo

| Configuração | Alfa apenas de fundo | Desfoque do SO, etc. |
| --- | --- | --- |
| X11 | Requer visual ARGB e compositor | Requisitos para o gerenciador de janelas correspondente |
| GTK | Dependente do destino de renderização do GDK e do compositor | Qualquer provider. Conexões para GTK 4 Wayland têm condições adicionais |
| Wayland nativo | O compositor sintetiza o alfa da superfície | Requer o protocolo de efeitos de fundo correspondente |
| Renderização padrão Win32 | São necessárias condições como renderização DirectWrite com suporte a alpha e child layered | É necessário suporte ao DWM e ao SO-alvo |
| OpenGL Win32 | Depende do formato de pixels do WGL e da composição final da janela | Idem |
| D3D11 Win32 | Depende da composition swapchain e do DirectComposition | Idem |

Apenas definir o alpha para uma cor não garante que a área de trabalho ao fundo seja visível. Trata-se de uma funcionalidade distinta da transparência de toda a janela, incluindo os caracteres. As exigências e o estado real são explicados em [Plano de Fundo](../background.md) e [Modo de Renderização](../renderers.md). O resultado de uma API bem-sucedida no Wine não é considerado o mesmo que a composição final do Windows.

## IME, Notificações, Área de Transferência, Acessibilidade

### Caminho do IME

| Caminho | String periférica e edição | Condições e restrições |
| --- | --- | --- |
| GTK 3/4 | Referência ao documento e substituição pelo proprietário da sincronização | A API do GTK 3 não passa o anchor selecionado |
| GTK 4＋módulo IBus normal | Idem | No caminho de widget personalizado do IBus 1.5.29-rc2, o anchor não chega ao motor |
| IBus direto | Passa cursor e anchor, exibe candidatos dentro do terminal | É necessária uma conexão ao IBus |
| fcitx 5 direto | cursor e anchor, substituição sincronizada, texto em composição decorado, candidatos de página | Conexão ao sistema 5 em execução. A exibição CLIENT não foi confirmada até o recebimento das notificações de candidatos |
| fcitx 4 direto | Cursor e âncora, substituição síncrona e painel de texto com o texto em composição | Use o teclado para escolher os candidatos. No modo SYSTEM, o texto em composição é formatado. |
| Wayland nativo com text-input-v3 | Trata a exclusão e a confirmação como uma única substituição | Exige suporte ao protocolo na outra ponta |
| XIM | Oferece ao servidor compatível edição por contexto e por caractere | Indisponível quando o servidor não anuncia o recurso de conversão de strings |
| Win32 | DOCUMENTFEED, retransformação da string selecionada | A confirmação normal do IME é enviada para o PTY. A troca não ocorre apenas com um proprietário de sincronização comum |

Se o aplicativo não registrar o documento, ele envia o caractere de confirmação normal para o PTY. Em GTK/Wayland/XIM compatível que expõe apenas o contexto, ele recusa a exclusão do documento e não envia a confirmação subsequente para o PTY. A edição requer o registro de um proprietário síncrono. Consulte [Entrada e IME](../input-ime.md).

O contexto passado para GTK/Wayland não inclui NUL. A janela passada para Wayland/XIM tem no máximo 4.000 bytes. Se toda a seleção não couber, isso não é suportado. Também são rejeitadas solicitações que não possam ser representadas no locale do XIM. A decoração do GTK utiliza limites escalares UTF-8, excluindo apenas intervalos inválidos. Decorações que excedam 256 intervalos são omitidas. A versão 2 do Wayland limita a 128 intervalos distintos dentro de uma única chamada de done. Mesmo em caso de excedência, os caracteres válidos e a confirmação são mantidos.

A seleção automática do GTK dá prioridade a um `GTK_IM_MODULE` que não esteja vazio. Para a exibição de segmentos no GTK 4 Wayland, são necessários tanto o GTK 4.23.4 ou superior do runtime quanto o text-input-v3 versão 2. Caso isso não seja atendido, também há disponível um caminho direto de detecção do IBus/fcitx 5/4. As condições de seleção do caminho podem ser consultadas em [Implementação da seleção do IME](../../../src/gtk/ime_probe.c), e as condições de uso do contexto e da edição em [Entrada e IME](../input-ime.md).

No caminho padrão do GTK 4 do IBus 1.5.29-rc2, há restrições para as notificações de cancelamento do modo de sincronização padrão. O terminal associado seleciona `IBUS_ENABLE_SYNC_MODE=2` somente quando não está configurado. A biblioteca não altera o ambiente de processo. As fontes são [Processamento de sincronização do IBus](https://github.com/ibus/ibus/blob/1.5.29-rc2/src/ibusinputcontext.c#L1557) e [Módulo GTK](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L945).

### Notificações e Área de Transferência

Nos 5 ambientes, o terminal de exemplo encaminha OSC 99 ao provedor de notificações. No Linux, usa a interface freedesktop Notifications de forma assíncrona com GLib/GIO. No Win32, usa a área de notificações do Shell. Por padrão, o terminal recusa as notificações. Depois que você as permite, a cota inicial é de 5 notificações e aumenta em 1 a cada 2 segundos, até o máximo de 5. Se uma notificação enviada com sucesso for repetida em até 1 segundo com o mesmo ID não vazio e o mesmo conteúdo, o terminal evita reenviá-la ao sistema operacional. Quando a visibilidade é desconhecida, o terminal presume que está visível.

O título de uma notificação Win32 tem no máximo 63 unidades de código UTF-16, e o corpo tem 255. Em caso de excedência, o par suplementar é omitido sem ser dividido. Pode não ser exibido dependendo das configurações do SO. Consulte [NOTIFYICONDATA](https://learn.microsoft.com/en-us/windows/win32/api/shellapi/ns-shellapi-notifyicondataw) e [freedesktop Notifications](https://specifications.freedesktop.org/notification-spec/latest/).

| Configuração | Cópia e colagem pelo usuário | OSC 52 do terminal associado |
| --- | --- | --- |
| X11/GTK 3/4 | PRIMARY e CLIPBOARD | Escrita no destino de seleção correspondente. A leitura é negada por padrão |
| Wayland nativo | Lida com a seleção sob as condições de protocolo e serial de entrada | provider não conectado. A escrita é UNAVAILABLE, a leitura é DENIED |
| Win32 | `CF_UNICODETEXT`. Quebras de linha são convertidas conforme necessário | Mapeia `c/s/0` para o clipboard do sistema. A leitura é negada por padrão |

Por padrão, a UI aceita até 8 MiB por colagem e repete o envio em fragmentos de 4 KiB. O terminal de exemplo adota explicitamente os limites de 32 KiB/64 KiB do core. Ele converte as quebras de linha em LF e remove os caracteres de controle, exceto LF e tabulações. Se o envio ficar pendente, a mesma colagem continua de onde parou. No Win32, se `EmptyClipboard()` tiver êxito e a chamada seguinte a `SetClipboardData()` falhar, não há garantia de que o conteúdo anterior possa ser restaurado. Essa limitação decorre do [funcionamento da área de transferência do Windows](https://learn.microsoft.com/en-us/windows/win32/dataxchg/clipboard-operations).

O GTK 3 define `ATK_ROLE_TERMINAL` e o GTK 4 define `GTK_ACCESSIBLE_ROLE_TERMINAL`. Ao ativar a divulgação do texto, é possível obter, a partir do `AtkText` do GTK 3 e do `GtkAccessibleText` do GTK 4, o texto em exibição, o cursor, a seleção, os atributos de caracteres e as notificações de alteração. A divulgação do texto está desativada por padrão. O GTK 4 não oferece obtenção de coordenadas do texto nem alterações de cursor e seleção provenientes de tecnologias de assistência. Apenas o role não resulta na divulgação do texto. Consulte [GTK](../platforms/gtk.md#obter-o-texto-a-partir-da-tecnologia-de-suporte) para saber como configurar e qual é o escopo.

## Método de verificação e confirmação em ambiente real

Para o ponto de entrada dos testes normais e do teste P2 em um Windows real, consulte [Procedimento de teste](../development/testing.md). Em testes com Xvfb, Weston, Wine ou callbacks simulados, verificamos a renderização, a entrada e as transições de estado da API. Verifique também a posição dos candidatos do IME do SO, a composição com transparência em relação à área de trabalho e o comportamento dos drivers da GPU no ambiente real utilizado.

Normalmente, a posição de candidato do OS para GTK 4 Wayland depende do [processamento de multiplicação inteira do IBus](https://github.com/ibus/ibus/blob/1.5.29-rc2/client/gtk2/ibusimcontext.c#L1585) e do [processamento de coordenadas lógicas do GNOME Shell 46](https://github.com/GNOME/gnome-shell/blob/46.0/js/ui/ibusCandidatePopup.js#L211). Verifique a posição de candidato com multiplicação fracionária, incluindo o movimento do terminal e a alteração do foco.

Na conversão de strings do XIM, o sucesso de um callback simulado por si só não comprova que a comunicação com o servidor externo funcionou. O processamento de respostas na libX11 1.8.7 tem problemas com uma referência NULL e com a origem dos dados copiados. Consulte `modules/im/ximcp/imCallbk.c` no [código-fonte oficial](https://www.x.org/releases/individual/lib/libX11-1.8.7.tar.xz). Nas conexões IBus XIM sem suporte à conversão de strings, a entrada continua sem esse recurso.

## Fonte das especificações externas

Além das restrições acima, é possível consultar [DirectWrite](https://learn.microsoft.com/en-us/windows/win32/api/dwrite/nn-dwrite-idwritefactory), [ConPTY](https://learn.microsoft.com/en-us/windows/console/createpseudoconsole), [Efeitos de plano de fundo do DWM](https://learn.microsoft.com/en-us/windows/win32/api/dwmapi/ne-dwmapi-dwm_systembackdrop_type), [Strings periféricas do GTK](https://docs.gtk.org/gtk4/method.IMContext.set_surrounding_with_selection.html) e [Conversão de strings do Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html#String_Conversion_Callback). Verifique a existência de APIs externas e as condições de uso no boxrig em conjunto com esta tabela.

[Índice de Documentação](../index.md)
