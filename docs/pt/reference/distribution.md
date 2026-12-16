# Distribuição de aplicações que utilizam o SDK

[English](../../en/reference/distribution.md) · [العربية](../../ar/reference/distribution.md) · [Español](../../es/reference/distribution.md) · [Français](../../fr/reference/distribution.md) · [हिन्दी](../../hi/reference/distribution.md) · [日本語](../../ja/reference/distribution.md) · [한국어](../../ko/reference/distribution.md) · Português · [Русский](../../ru/reference/distribution.md) · [简体中文](../../zh-CN/reference/distribution.md)

O pacote de distribuição de uma aplicação que incorpora o boxrig varia conforme se utiliza apenas o core ou se adiciona a UI e o PTY. Nesta página, após apresentar os SDKs atualmente disponíveis, explicamos as dependências no momento do link e na execução, os arquivos incluídos por sistema operacional e a licença. Para o procedimento de criação do SDK, consulte [Compilar e instalar](../building.md). Para o primeiro exemplo de uso, consulte [README para o SDK](../../../README_pack.md).

## SDK e módulos atualmente disponíveis

O SDK é um formato que instala headers, bibliotecas, definições pkg-config, exemplos de uso e materiais de licença em qualquer prefixo. Não se trata de uma descrição de que seja possível baixar um arquivo compactado comum que contenha todas as funcionalidades.

| Configuração | Alvo de instalação, nome do pkg-config |
| --- | --- |
| Apenas core estático | `install-core`. Vinculação direta usando o cabeçalho de configuração incluso e `libboxrig.a`. [Criar SDK especificando funcionalidades](../core-features.md#criar-um-sdk-especificando-funcionalidades) |
| Bibliotecas básicas 4 da versão compartilhada para Linux | `install-shared-base`. `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| GTK compartilhado para Linux | `install-shared-gtk3`/`install-shared-gtk4`. Para ambas as versões, `install-shared`. `boxrig-gtk3`/`boxrig-gtk4` e as 4 bibliotecas básicas |
| GTK 3/4 | `install-gtk3`/`install-gtk4`, `boxrig-gtk3`/`boxrig-gtk4` |
| Wayland nativo | `install-wayland`, `boxrig-wayland` |
| Renderizador OpenGL comum | `install-render-ogl`, `boxrig-render-ogl` |
| Componente OpenGL para X11/Wayland | `install-x11-opengl`/`install-wayland-opengl`, `boxrig-x11-ogl`/`boxrig-wayland-ogl` |
| core para Windows, componente padrão | `install-core-win32-{amd64,i686}`, `install-win32-{amd64,i686}`. `boxrig`, `boxrig-win32` |
| OpenGL para Windows | `install-win32-opengl-{amd64,i686}`. `boxrig-render-ogl`, `boxrig-win32-ogl` |
| D3D11 para Windows | `install-render-d3d11-{amd64,i686}`, `install-win32-d3d11-{amd64,i686}`. `boxrig-render-d3d11`, `boxrig-win32-d3d11` |

O alvo install convencional fornece uma biblioteca estática. Os alvos de versão compartilhada para Linux e os pacotes de distribuição também incluem os `.so.0` de core, UI, session, POSIX, GTK3 e GTK4. Para OpenGL no Windows, também há uma configuração com DLL e biblioteca de importação. A instalação atual do D3D11 é uma biblioteca estática. Por favor, use prefixos separados para cada ABI alvo.

## Dependências no momento do link e no momento da execução

O cabeçalho fica em `include/boxrig/`, a biblioteca e os arquivos `.pc` em `lib/` e `lib/pkgconfig/`, os exemplos de uso em `share/boxrig/examples/`, e os materiais da licença em `share/licenses/boxrig/`. Os exemplos de uso incluídos variam conforme o módulo.

Você pode mover o diretório inteiro, pois cada arquivo `.pc` calcula o prefixo com base em sua própria localização. Nos seis arquivos `.pc` das bibliotecas compartilhadas para Linux, é possível definir a versão com `BOXRIG_VERSION`. Nos pacotes distribuídos, ela corresponde à versão da distribuição. Nos demais arquivos `.pc`, a versão é `0.0.0`. Ao vincular as bibliotecas para Windows, configure `PKG_CONFIG_LIBDIR` apenas para o SDK de destino e exclua os arquivos `.pc` do sistema Linux usado para a compilação.
A dependência para adicionar links estáticos é obtida com `pkg-config --static --libs`.

Mesmo que você vincule uma biblioteca estática, as bibliotecas compartilhadas do sistema, como GTK, Pango e Cairo, não serão incluídas no arquivo executável. As dependências em tempo de execução necessárias variam conforme a configuração escolhida.

O core padrão inclui utf8proc, libpng e zlib. Em células pequenas, o utf8proc é omitido. Como libpng é usado para imagens e zlib para compressão de imagens e do histórico de rolagem, bem como para pontos de verificação, o alvo do link muda conforme a funcionalidade escolhida. [Licença de terceiros](#licenças-de-terceiros-e-fontes)

## Distribuir no Linux

As dependências de Unicode, PNG e compactação do core estão contidas em `libboxrig.a` e `libboxrig.so.0`, e os símbolos do codec não são disponibilizados na versão compartilhada. Ao usar a versão compartilhada, coloque o `.so.0` do boxrig necessário no mesmo diretório. Defina esse diretório como local de busca de bibliotecas no RUNPATH da aplicação, em `LD_LIBRARY_PATH`, etc.
Funções de `BOXRIG_PRIVATE_0` que não estejam no cabeçalho público não devem ser usadas pela aplicação, e as bibliotecas dentro do SDK devem estar alinhadas na mesma versão. Aplicações que utilizam a UI precisam das bibliotecas compartilhadas escolhidas, como X11, GTK, Wayland, Pango, Cairo, IBus etc. Para OpenGL, também são necessários o EGL/GL do ambiente-alvo e os drivers.

Para o início do terminal anexo via URL, utiliza-se o cardio, mas o aplicativo embutido pode escolher seu próprio processamento de host. Não é necessário impor todas as dependências do terminal anexo a um aplicativo que utilize apenas o core.

Para o tratamento da licença na distribuição, verifique a configuração efetivamente utilizada de acordo com os [documentos de licença de terceiros auditados](../../../packaging/licenses/README_pt.md). As condições a serem verificadas diferem entre o uso de uma biblioteca compartilhada pelo sistema e a inclusão da própria biblioteca ou sua vinculação estática. Você também pode consultar o [texto original da LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html).

## Distribuir no Windows

Com a vinculação estática padrão, não é necessária a DLL do próprio boxrig. Se você escolher a configuração de DLL do OpenGL, as DLLs vinculadas e os runtimes necessários serão incluídos com a ABI correspondente. Verifique as importações, incluindo as dependências adicionadas pelo arquivo executável.

O terminal anexo utiliza o `boxrig_term_launcher.exe`, que está no mesmo local que o `boxrig_term.exe`. Este launcher é destinado à inicialização de processos filhos em demonstrações e não é um arquivo obrigatório para todas as aplicações que utilizam o SDK.

DirectWrite, DWM, Direct3D e OpenGL são fornecidos pelo SO e pelos drivers. Não é possível adicionar esses recursos a um SO antigo apenas colocando os arquivos do boxrig. As condições necessárias para transparência de fundo e renderização por GPU estão divididas em [Compatibilidade por ambiente](./platform-support.md).

## Escolher a versão incluída com o ConPTY fornecido pelo SO

O padrão é `BOXRIG_WIN32_PTY_RUNTIME_SYSTEM`, que carrega dinamicamente o ConPTY fornecido pelo SO. Nessa configuração, as DLLs e os arquivos executáveis da Microsoft não são incluídos.

| Seleção | Ação |
| --- | --- |
| SYSTEM | Usar a versão incluída no SO |
| PACKAGED_PREFERRED | Priorizar a versão incluída no pacote no diretório especificado. Voltar para a versão incluída no SO em condições em que os arquivos ou funcionalidades alvo não estejam disponíveis |
| PACKAGED_REQUIRED | Usar apenas a versão incluída no pacote. Em caso de falha, não voltar para a versão incluída no SO |

PREFERRED não é uma configuração que oculta todos os erros. Não são realizados erros como falta de permissões ou escassez de recursos, nem são feitas alterações para reiniciar um processo filho já iniciado. As informações sobre candidatos a host exibidas no diagnóstico também são distinguidas da comprovação do processo que foi efetivamente iniciado. Consulte [pty.h](../../../include/boxrig/win32/pty.h) para a definição da configuração.

Qualquer `make conpty-runtime-assets` obtém o ConPTY 1.24.260710001 fixado no Makefile e verifica o SHA-256. Ajuste `conpty.dll` à ABI do aplicativo e `OpenConsole.exe` à arquitetura do SO. Na distribuição, mantenha as configurações de host necessárias para x86/x64/arm64 e inclua também `LICENSE.conpty.txt` e `NOTICE.conpty.md`.
[Pacote-alvo](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) e [versão upstream correspondente](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0) são as fontes.

## Licenças de Terceiros e Fontes

boxrig possui a [Licença MIT](../../../LICENSE). As condições do código e dos dados de terceiros mantêm seus respectivos textos originais. A pasta `share/licenses/boxrig/` do SDK contém materiais como utf8proc, libpng, zlib, Unicode, Wayland por configuração, cardio, MinGW-w64, GCC, entre outros.

A URL de origem e o hash estão em [sources.json](../../../packaging/licenses/sources.json), e as descrições para cada configuração encontram-se em [documentação de licenças de terceiros](../../../packaging/licenses/README_pt.md). A [GCC Runtime Library Exception](https://www.gnu.org/licenses/gcc-exception-3.1.html) também está relacionada à biblioteca de tempo de execução do GCC. Caso distribua com uma cadeia de ferramentas de outra versão, verifique a correspondência com o texto original dessa versão.

## Função de distribuição não fornecida

O SDK pode ser criado com o alvo install do Makefile e também pode ser arquivado com o `build_package.sh`. A versão compartilhada para Linux possui SONAME e a versão dos símbolos, mas não oferece garantia de compatibilidade ABI entre versões nem automação de verificação de compatibilidade.

[Índice de Documentação](../index.md)
