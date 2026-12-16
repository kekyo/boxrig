# Compilação e instalação

[English](../en/building.md) · [العربية](../ar/building.md) · [Español](../es/building.md) · [Français](../fr/building.md) · [हिन्दी](../hi/building.md) · [日本語](../ja/building.md) · [한국어](../ko/building.md) · Português · [Русский](../ru/building.md) · [简体中文](../zh-CN/building.md)

Este é o procedimento para compilar o boxrig a partir do código-fonte e preparar os headers e bibliotecas a serem usados pelo aplicativo. Baseia-se no GCC e no GNU Make no Linux, e para o Windows, realiza-se a compilação cruzada com o MinGW-w64.

Use o boxrig core quando for interpretar a saída do terminal sem usar a tela ou quando for implementar a renderização por conta própria. Para incorporar em uma janela existente, adicione o boxrig UI e as bibliotecas do ambiente-alvo. Em uma configuração que se comunica com o shell, são necessárias também as bibliotecas de sessão e de PTY. Consulte [Configuração da biblioteca](../../README_pt.md#como-escolher-as-bibliotecas) para saber como escolher e [Primeiros passos](./getting-started.md) para o programa a ser testado após a criação.

## Preparar o código-fonte e as dependências

```sh
git clone --recursive https://github.com/kekyo/boxrig.git
cd boxrig
```

Se você quiser usar o código-fonte já obtido, execute `git submodule update --init` na raiz do repositório. O código-fonte das dependências da versão fixa será colocado em `deps/`. Não é necessário modificar o código externo diretamente.

Os principais ambientes de desenvolvimento referenciados pelo Makefile são os seguintes. As condições de versão baseiam-se nas definições de compilação desta árvore de código-fonte. Instale nos sistemas operacionais os pacotes de desenvolvimento necessários para a configuração que você utilizar.

| Uso | O que é necessário |
| --- | --- |
| Comum | GCC, GNU Make, Git, pkg-config |
| X11 | Xlib, XComposite, XRender, XFixes, GLib/GIO |
| Renderização de caracteres no Linux | Pango 1.50 ou posterior, Cairo 1.18 ou posterior, PangoCairo, PangoFT2, Fontconfig |
| GTK 3/4 | GTK 3.24 ou posterior/GTK 4.14 ou posterior, IBus 1.5.29 ou posterior, cliente Wayland. Na configuração padrão com suporte a GL, libepoxy |
| Wayland nativo | Cliente/servidor Wayland 1.22 ou posterior, xkbcommon 1.6 ou posterior, IBus 1.5.29 ou posterior, wayland-scanner, wayland-cursor |
| OpenGL | Pacotes de desenvolvimento para OpenGL e EGL. Na versão Wayland, também é usado wayland-egl |
| Windows | MinGW-w64 para amd64 e para i686. Nas partes de exemplo escritas em C++, também é usado o g++ correspondente |
| Geração de cabeçalhos de configuração do SDK e de informações de licença | Dependências de desenvolvimento do Node.js, npm e [ferramenta de geração](../../tools/codegen/package.json) |
| Geração de pacotes para distribuição | Bash, tar, gzip, zip. Para múltiplos alvos Linux, Podman e QEMU/binfmt |

O Makefile comum também consulta as dependências que não são o alvo especificado durante a leitura das configurações. Mesmo quando nenhuma UI desnecessária é vinculada, pode ser exibida uma mensagem de falta do pkg-config. Primeiro, verifique a configuração que está sendo instalada e o alvo que foi executado.

O core padrão inclui utf8proc para processamento de Unicode, libpng para imagens PNG e zlib, e os incorpora em `libboxrig.a`. Aplicações que utilizam apenas o core não precisam vincular X11 ou GTK. Consulte a tabela acima, por ambiente, as bibliotecas do sistema necessárias para compilar e executar a UI.

Como o caminho direto do fcitx 5/4 utiliza a comunicação D-Bus do GLib/GIO, o pacote de desenvolvimento para o fcitx não é necessário. Em tempo de execução, são necessários o daemon e o mecanismo de entrada da versão em uso. O funcionamento foi verificado nas versões 5.1.7, 5.1.12, 5.1.19 e 4.2.9.9. Ao usar o Mozc no Debian/Ubuntu, são necessários `fcitx5` e `fcitx5-mozc` para a série 5, e `fcitx` e `fcitx-mozc` para a série 4.
Ao exibir candidatos de sistema no X11 do sistema 4, também instale interfaces de usuário como `fcitx-ui-classic`. Se delegar a entrada ao GTK, instale também o módulo IME correspondente para GTK. Para saber a cobertura de conexão direta e delegação, consulte [Entrada e IME](./input-ime.md).

Antes de instalar o SDK para Linux ou Windows, prepare uma ferramenta para gerar cabeçalhos de configuração e outros arquivos. Mesmo quando você gerar apenas a versão para Windows com `./build_package.sh --target win32`, execute primeiro o seguinte comando.

```sh
npm ci --prefix tools/codegen
```

A definição das extensões Wayland é gerada a partir de um [wayland-protocols 1.50](https://gitlab.freedesktop.org/wayland/wayland-protocols/-/tags/1.50) fixo. Os arquivos de cabeçalho e de C gerados são colocados em `build/` e não são incluídos no SDK público.

## Compilar para Linux

Se você estiver criando uma biblioteca e demonstrações para Linux juntas, execute o seguinte.

```sh
make native
```

Ao executar apenas o `make`, será feito o compilar tanto para Linux quanto para amd64/i686 no Windows. Se você não estiver usando o Windows, especifique `native`.

| Resultados necessários | Comando | Principal local de saída |
| --- | --- | --- |
| apenas core | `make core` | `build/libboxrig.a` |
| Demonstração do GTK 3 | `make boxrig-term-gtk3` | `build/boxrig_term/gtk3/boxrig_term` |
| Demonstração do GTK 4 | `make boxrig-term-gtk4` | `build/boxrig_term/gtk4/boxrig_term` |
| demonstração nativa do Wayland | `make boxrig-term-wayland` | `build/boxrig_term/wayland/boxrig_term` |
| demonstração do X11 | `make build/boxrig_term/x11/boxrig_term` | mesmo caminho |

A UI comum, a comunicação e a conexão POSIX ficam em `build/libboxrig-ui.a`, `build/libboxrig-session.a` e `build/libboxrig-posix.a`, respectivamente. As bibliotecas estáticas por ambiente também são colocadas em `build/`.

### Usar bibliotecas compartilhadas do Linux

A versão compartilhada de core, UI, session, POSIX pode ser criada e instalada com o seguinte comando.

```sh
make shared-base BUILD_DIR=/tmp/boxrig-build
make install-shared-base BUILD_DIR=/tmp/boxrig-build PREFIX="$HOME/.local"
pkg-config --cflags --libs boxrig-ui boxrig-posix
```

O local de geração é `BUILD_DIR/shared/`. Se a especificação for omitida, será `build/shared/`. Como são utilizados objetos PIC para a versão compartilhada, o local de saída difere do de uma compilação estática normal. O local de instalação conterá tanto a versão compartilhada quanto a estática, e o SONAME da versão compartilhada é `libboxrig.so.0`, entre outros. No local de distribuição, inclua o `.so.0` da biblioteca a ser utilizada, bem como a biblioteca boxrig que é dependência dela.
É possível carregar dependências do mesmo diretório, mas é necessário um ajuste para que o aplicativo procure por esse diretório. Utilize o caminho de busca da biblioteca padrão, o RUNPATH do aplicativo ou `LD_LIBRARY_PATH`.

Especifique caminhos absolutos sem espaços para `PREFIX`, `LIBDIR`, `INCLUDEDIR` e `PKGCONFIGDIR`. Para o staging, você pode usar `DESTDIR`. As informações pkg-config geradas são caminhos relativos em relação ao local de instalação, portanto, elas permanecem disponíveis mesmo que todo o SDK seja movido. Se você as colocar em um local personalizado, adicione esse `lib/pkgconfig` ao `PKG_CONFIG_PATH`.
Se você também quiser obter as dependências da versão estática, use `pkg-config --static --libs`. Quando a versão compartilhada estiver no mesmo local de busca, a seleção do link estático também exigirá configurações no compilador e no linker. A API pública são as funções declaradas nos headers instalados. Os símbolos de `BOXRIG_PRIVATE_0` não são usados pela aplicação. As bibliotecas libpng, zlib e utf8proc incluídas não são publicadas e são independentes dos codecs usados pela aplicação ou pelo GTK.

Se você desejar usar os 15 tipos disponíveis para Linux na versão compartilhada, execute o seguinte.

```sh
make shared
make install-shared PREFIX="$HOME/.local"
PKG_CONFIG_PATH="$HOME/.local/lib/pkgconfig" pkg-config --cflags --libs boxrig-x11-ogl
```

`make native` isoladamente gera a versão estática. Para a versão compartilhada, especifique `shared` acima. O SDK Linux do pacote de distribuição inclui os seguintes 15 tipos de bibliotecas compartilhadas e estáticas no total. Os nomes da tabela terão `lib` e `.so.0`. O `.so` usado na vinculação também será incluído.

| Uso | Nome da biblioteca |
| --- | --- |
| Básico | `boxrig`, `boxrig-ui`, `boxrig-session`, `boxrig-posix` |
| Widgets GTK | `boxrig-gtk3`, `boxrig-gtk4` |
| X11, Wayland | `boxrig-x11`, `boxrig-wayland` |
| Renderização OpenGL | `boxrig-render-ogl`, `boxrig-x11-ogl`, `boxrig-wayland-ogl` |
| Notificações e efeitos de fundo | `boxrig-notification`, `boxrig-background-wayland`, `boxrig-background-gtk3`, `boxrig-background-gtk4` |

Se você usar apenas algumas configurações, especifique o seguinte alvo. As bibliotecas de dependência necessárias do boxrig também serão incluídas.

| Configuração necessária | compilar | Instalar |
| --- | --- | --- |
| 4 Tipos Básicos | `shared-base` | `install-shared-base` |
| GTK3 ou GTK4 | `shared-gtk3` ou `shared-gtk4` | `install-shared-gtk3` ou `install-shared-gtk4` |
| X11, Wayland | `shared-native` | `install-shared-native` |
| OpenGL e X11, Wayland | `shared-opengl` | `install-shared-opengl` |
| Notificações, Efeitos de Plano de Fundo e X11, Wayland | `shared-effects` | `install-shared-effects` |

Com `GTK_OPENGL=0`, também é possível selecionar uma configuração que use apenas o Cairo para os widgets GTK. A versão do `.pc` gerado pode ser especificada com `BOXRIG_VERSION`, e no pacote de distribuição será a versão obtida pelo `screw-up`. O nome do pkg-config é o mesmo que o nome da biblioteca acima. Para vinculação compartilhada, use `pkg-config --cflags --libs`. Para também obter as dependências necessárias para vinculação estática, adicione `--static`.

## Compilar de forma cruzada para Windows

```sh
make win32
```

Se for necessário apenas um deles, use `make win32-amd64` ou `make win32-i686`. A biblioteca será gerada em `build/win32/amd64/` ou `build/win32/i686/`, e o demo do terminal será gerado em `build/boxrig_term/win32/<arch>/`.

A conexão PTY normal utiliza o ConPTY fornecido com o Windows. Para compilar ou instalar o SDK padrão, não é necessário obter o ConPTY via NuGet. Consulte [status de compatibilidade](./compatibility.md) para as condições de execução no Windows.

## Gerar o pacote para distribuição

Para gerar apenas a [boxrig UI para Arduino e ESP-IDF](./platforms/lovyangfx.md), prepare o Git, o GNU Make, o compilador C, o Node.js 22.12 ou posterior, o npm, o npx e o zip, e execute `./build_package.sh --target arduino`. Um único ZIP conterá o core, a UI para LovyanGFX, exemplos de sketch, o guia de uso em japonês e inglês, o utf8proc, o libpng, o zlib e as respectivas licenças. A escolha entre Compact, VT e Kitty graphics será feita durante a compilação pelo usuário.

Para testar a biblioteca descompactada no host, execute `make test-arduino-package`. Ao instalar o ambiente de placa ESP32 da Espressif e o LovyanGFX na CLI do Arduino, e também preparar o PlatformIO, será possível compilar as três configurações em cada ambiente a partir do ZIP de distribuição com `make test-arduino-consumers`. Não será realizada a gravação no dispositivo físico.

A versão para Linux é gerada com contêineres do Podman para cada local de distribuição e CPU. Os alvos são os 9 tipos a seguir. A versão para Windows é gerada, como de costume, para amd64 e i686 com o MinGW-w64 do host.

| Local de distribuição | Versão | CPU |
| --- | --- | --- |
| Debian | 13（trixie） | x86_64、i686、arm64、armv7l、riscv64 |
| Ubuntu | 24.04 | x86_64、arm64 |
| Ubuntu | 26.04 | x86_64、arm64 |

O host requer Podman, GNU Make, Git, tar, Node.js 22.12 ou posterior, além de npm e npx. Utilize uma versão do Node.js que atenda às [dependências da ferramenta de geração](../../tools/codegen/package-lock.json). Para CPUs diferentes daquelas do host, também é necessário registrar os manipuladores QEMU e binfmt. Para mais detalhes, consulte a [compilação do Podman para múltiplas arquiteturas](https://docs.podman.io/en/v4.9.3/markdown/podman-build.1.html). Se também for gerar a versão para Windows, prepare o ambiente de compilação cruzada mencionado anteriormente.

Primeiro, crie uma imagem com as bibliotecas de dependência instaladas e, em seguida, gere o pacote.

```sh
./prereq.sh
./build_package.sh
```

O `prereq.sh` reutiliza a imagem já criada. Se você quiser atualizar as dependências, recrie com `./prereq.sh --force`. Para restringir o escopo, especifique os mesmos `--distro`, `--release` e `--arch` para ambos.

```sh
./prereq.sh --distro debian --arch i386,armhf,riscv64
./build_package.sh --target linux --distro debian --arch i386,armhf,riscv64 --jobs 8
```

É possível especificar vários filtros para cada um, separados por vírgulas. `amd64` é tratado como `x86_64`, `i386` como `i686`, `aarch64` como `arm64` e `armhf` como `armv7l`. Também é possível especificar `13`, `noble` e `resolute` para as versões, que correspondem a `trixie`, `24.04` e `26.04`, respectivamente. Ao adicionar `--list-targets`, é possível consultar a lista de alvos sem criar imagens ou pacotes.

`build_package.sh` inicializa os submódulos necessários. Exceto quando se gera apenas a versão para Windows, também executa `npm ci`. O destino de saída é `artifacts/` diretamente no repositório. Por padrão, gera 9 versões para Linux, 2 versões para Windows e 1 ZIP comum para Arduino e ESP-IDF. O número da versão é obtido executando o [comando format do screw-up](https://github.com/kekyo/screw-up#format-command) com `npx --yes screw-up format -f -e '{version}'`.

| Nome do arquivo | Alvo |
| --- | --- |
| `boxrig-<version>-linux-<distro>-<release>-<arch>.tar.gz` | SDK do Linux para o destino especificado e para CPU |
| `boxrig-<version>-win32-amd64.zip` | Windows de 64 bits |
| `boxrig-<version>-win32-i686.zip` | Windows de 32 bits |
| `boxrig-<version>-arduino.zip` | Biblioteca de código-fonte comum ao Arduino IDE, PlatformIO e ESP-IDF |

Por exemplo, a versão x86_64 do Ubuntu 24.04 é `boxrig-0.1.0-linux-ubuntu-24.04-x86_64.tar.gz`. O mesmo número de versão também é incluído nos nomes dos diretórios de descompactação das versões para Linux e Windows. O ZIP destinado ao Arduino e ao ESP-IDF é descompactado em `boxrig/`. Esta pasta também pode ser usada como componente do ESP-IDF.
Para a versão Linux, selecione de acordo com o local de distribuição e a CPU indicados no nome do arquivo.

Cada arquivo de compilação para Linux e Windows contém o SDK do SO-alvo, a demonstração do terminal, o emitter, o README em inglês e o documento de licença. O código-fonte dos exemplos de uso não é incluído. Consulte [examples/](../../examples/) no repositório. Os documentos em japonês não são incluídos. É possível acessar a versão em japonês na Web a partir do README. As demonstrações do terminal para Linux são `bin/boxrig_term_x11`, `boxrig_term_gtk3`, `boxrig_term_gtk4` e `boxrig_term_wayland`.
A versão para Windows inclui `bin/boxrig_term.exe` e o launcher.

Cada alvo é processado sequencialmente. `--jobs` é o número de processos paralelos do Make dentro de um único alvo. O valor padrão é a variável de ambiente `JOBS`, e, se não especificado, é o número de núcleos de CPU do host. Somente após todos os alvos selecionados terem sido bem-sucedidos, o arquivo compactado com o mesmo nome é substituído. Se a imagem para o contêiner ainda não tiver sido criada, são exibidas as comandos necessários do `prereq.sh` e o processo é encerrado.

Se você quiser gerar apenas a versão para Windows, use `./build_package.sh --target win32`. Se quiser gerar a versão para Linux no ambiente de desenvolvimento do host, use `./build_package.sh --target native`. Nesse caso, o nome será `boxrig-<version>-linux-<arch>.tar.gz`, onde `<arch>` é o resultado de `uname -m`.

A verificação de scripts sem compilação é executada com `bash tests/check_package_scripts.sh`, e os testes completos são executados com `make -j1 test`. A verificação de pacotes dos testes completos abrange as versões Linux e Windows do host.

## Instalar os módulos necessários

Especifique o local de instalação com `PREFIX`. Se quiser testar sem gravar no sistema, você pode especificar a pasta `build/` do repositório.

```sh
make install-gtk4 PREFIX="$PWD/build/sdk-gtk4"
```

| Configuração a ser usada | Alvo de instalação | Nome do pkg-config |
| --- | --- | --- |
| Apenas a biblioteca estática do core | `install-core` | Especifique diretamente `lib/libboxrig.a` |
| GTK 3 | `install-gtk3` | `boxrig-gtk3` |
| GTK 4 | `install-gtk4` | `boxrig-gtk4` |
| Wayland nativo | `install-wayland` | `boxrig-wayland` |
| API de renderização OpenGL | `install-render-ogl` | `boxrig-render-ogl` |
| Componente X11 OpenGL | `install-x11-opengl` | `boxrig-x11-ogl` |
| Componente Wayland OpenGL | `install-wayland-opengl` | `boxrig-wayland-ogl` |
| Núcleo Win32 | `install-core-win32-amd64` | `boxrig` |
| UI Padrão Win32 | `install-win32-amd64` | `boxrig-win32` |
| Win32 OpenGL | `install-win32-opengl-amd64` | `boxrig-render-ogl`, `boxrig-win32-ogl` |
| API de renderização Direct3D 11 | `install-render-d3d11-amd64` | `boxrig-render-d3d11` |
| Componente Direct3D 11 | `install-win32-d3d11-amd64` | `boxrig-win32-d3d11` |

A versão i686 para Windows substitui o final do alvo por `i686`. Para arquiteturas diferentes, especifique um local de instalação separado.

Existem também alvos de instalação separados para notificações e efeitos de fundo do GTK e Wayland. Ao utilizá-los, verifique o [guia de fundo](./background.md) e os headers públicos. Configurações autônomas sem alvo de instalação utilizam a biblioteca gerada na árvore de código-fonte. Caso deseje preparar conjuntamente os SDKs dos SOs-alvo, use o `build_package.sh` acima.

## Vincular a partir do local de instalação

Os headers públicos são colocados em `include/boxrig/`, a biblioteca em `lib/` e as informações do pkg-config em `lib/pkgconfig/`.

```sh
export PKG_CONFIG_PATH="$PWD/build/sdk-gtk4/lib/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
pkg-config --cflags --libs --static boxrig-gtk4
```

Os alvos de instalação individuais acima colocam o arquivo estático. Ao adicionar `--static`, você também pode obter as bibliotecas de dependência necessárias para o arquivo. Se estiver usando a versão compartilhada no Linux, selecione `install-shared`. Os pacotes de desenvolvimento das bibliotecas do sistema exibidos no comando também são necessários. Ao vincular dependências estáticas como o GTK no Ubuntu 24.04, instale também [`libsystemd-dev`](https://packages.ubuntu.com/noble/libsystemd-dev) para resolver o `libsystemd` especificado pelo D-Bus.

Para o Windows, a fim de não misturar bibliotecas do lado do host, especifique apenas o local de instalação alvo.

```sh
make install-win32-amd64 PREFIX="$PWD/build/sdk-win64"
PKG_CONFIG_LIBDIR="$PWD/build/sdk-win64/lib/pkgconfig" \
  pkg-config --cflags --libs --static boxrig-win32
```

Os exemplos de uso para instalação com `make install-*` variam de módulo para módulo. Em `share/boxrig/examples/`, são colocados exemplos executáveis para Win32, cabeçalhos para barras de rolagem externas em cada ambiente, entre outros. Nem todos os demos são instalados.

Ao vincular estáticamente a UI do Win32, não são necessárias DLLs adicionais provenientes do boxrig. Também não são necessárias DLLs ou EXEs adicionais para o ConPTY fornecido com o SO, mas, se uma DLL do boxrig arbitrária for escolhida, essa DLL deve ser incluída no pacote. Ao usar explicitamente o ConPTY incluído, são necessárias a DLL da arquitetura de destino, o host compatível com o SO e a exibição da licença. Consulte o [arquivo de distribuição do ConPTY](../../deps/conpty/README.md).

## Selecionar funcionalidade opcional

### Selecionar funcionalidades do core

É possível criar uma biblioteca estática do próprio terminal com `make core`. As definições e valores padrão disponíveis estão no cabeçalho de configuração. O terminal padrão lida com Unicode e permite o uso de todas as funcionalidades do terminal. [Cabeçalho de configuração](../../include/boxrig/config.h)

Por exemplo, é possível compilar um terminal que utiliza exibição Unicode e controle VT estendido, omitindo o processamento de imagens e a libpng.

```sh
make core BUILD_DIR=build/text-terminal CPPFLAGS='-DBOXRIG_FEATURE_KITTY_GRAPHICS=0'
```

| Definição (prefixo é `BOXRIG_FEATURE_`) | Opções disponíveis |
| --- | --- |
| `ENCODING_HOOKS` | Com `1`, é possível registrar um conversor externo de codificação de caracteres. O valor padrão é `1` para ambos os formatos de célula. [Codificação de caracteres e bytes brutos](./terminal-io.md#codificação-de-caracteres-e-bytes-brutos) |
| `KITTY_GRAPHICS` | Com `0`, é possível omitir o processamento de imagens e a libpng. |
| `TEXT_MONITOR`, `TEXT_RECOGNIZER` | É possível selecionar separadamente o monitoramento da ocorrência de strings e o reconhecimento de padrões. Em configurações Unicode, mesmo definindo ambos como `0`, é possível usar a busca normal. |
| `HISTORY_DEFLATE`, `CHECKPOINT` | É possível selecionar separadamente a compactação do histórico de rolagem e o salvamento/restauração do estado do terminal. Ao definir esses dois e a imagem como `0`, é possível omitir o zlib. O número de linhas do histórico a ser mantido é especificado por `scrollback_capacity` no momento da geração. |
| `ALT_SCREEN` | Com `0`, apenas a tela principal é reservada. |
| `EXTENDED_VT`, `LOG_CURSOR` | Com `EXTENDED_VT=0`, obtém-se uma exibição de log que utiliza retorno, quebra de linha, retrocesso, tabulação, quebra de linha em nova linha, rolagem, 16 cores e apagamento de linha. Ao adicionar `LOG_CURSOR=1`, também é possível usar o movimento do cursor, a alternância de exibição e o apagamento da tela. |
| `COMPACT_CELLS` | Com `1`, uma célula é mantida com 1 byte de caractere ASCII e 4 bits cada para a cor de primeiro plano e de fundo. Se o caractere a ser escrito na célula estiver fora do intervalo ASCII, cada posição de sinal resultará em uma coluna de `?`. Para exibir texto em múltiplos idiomas ou emojis, utiliza-se a célula Unicode padrão. |

A célula pequena destina-se ao core de tela única, sem histórico de rolagem. Os valores padrão para imagem, monitoramento e reconhecimento de caracteres, compactação do histórico, ponto de verificação, tela alternativa e VT estendido serão `0`. No lado da renderização, é possível obter a área alterada com `boxrig_terminal_take_dirty()` e ler novamente qualquer célula com `boxrig_terminal_get_cell()`. Ao alterar o tamanho da tela com a célula pequena, permanece uma área sobreposta com base no canto superior esquerdo.

Ao distribuir, especifique o mesmo `BUILD_DIR` e `CPPFLAGS` acima e execute `make install-core`. O arquivo `boxrig/config.h` no local de instalação conterá as configurações definitivas. Aplicativos que usam o SDK poderão determinar as APIs disponíveis por meio deste cabeçalho. O tamanho do código e das constantes e o heap inicial para cada configuração podem ser comparados no mesmo driver. [Valores medidos da seleção de funcionalidades e do tamanho do core](./core-features.md#tamanho-do-código-e-uso-de-memória-por-configuração)

Se o SDK for compilar a partir do código-fonte no destino de distribuição, é possível executar `make package-codegen` no host de compilação usando os mesmos `CPPFLAGS`. Ao incluir o arquivo gerado `$(BUILD_DIR)/generated/include/boxrig/config.h` e passar esse caminho ao Make do destino de distribuição com `BOXRIG_PREGENERATED_CONFIG`, a biblioteca e o SDK terão as mesmas configurações.

### Selecionar o modo de renderização da GUI

A compilação padrão do GTK inclui tanto o Cairo quanto o OpenGL. A configuração com apenas o Cairo é criada da seguinte forma.

```sh
make GTK_OPENGL=0 boxrig-term-gtk3 boxrig-term-gtk4
```

Ao especificar `GTK_OPENGL=1` novamente, você retorna à configuração compatível com GL. O padrão nas configurações da biblioteca é Cairo, mas o demo incluído dá prioridade a GL. Por favor, faça distinção entre o método de inclusão na compilação e o método de escolha em tempo de execução.

O demo nativo do Wayland detecta libdecor 0.2 ou posterior com o valor padrão `WAYLAND_LIBDECOR=auto`. `1` torna a instalação obrigatória, e `0` não a utiliza. O libdecor é uma dependência usada para a decoração do demo e não está incluído no SDK normal de componentes do Wayland.

## Quando a compilação falhar

O erro do pkg-config verifica a existência e a versão do pacote de desenvolvimento especificado. Se não houver um compilador para Windows, instale o MinGW-w64 ou especifique apenas o alvo Linux.

A compilação trata avisos como erros. Antes de desativar os avisos e continuar, verifique o compilador que está usando, as versões das dependências e o comando executado. Certifique-se também de não misturar arquivos da árvore de código-fonte com cabeçalhos de outro SDK.

[Voltar ao índice da documentação](./index.md)
