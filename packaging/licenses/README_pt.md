# Licenças do boxrig e de componentes de terceiros

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · Português · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

O código do próprio boxrig está sob a licença MIT. O texto principal está em `LICENSE`. As bibliotecas incorporadas e os dados gerados estão sujeitos às respectivas declarações de direitos autorais e condições de distribuição. Mantenha o texto principal e as mensagens correspondentes aos resultados redistribuídos. Este diretório reúne as mensagens a serem usadas em cada configuração do SDK para o mesmo SO. Se você usar apenas bibliotecas individuais, nem sempre será necessário usar todos os componentes listados na tabela.

## Código e dados embarcados comuns

| Componente | Local de uso | Texto da licença |
| --- | --- | --- |
| [utf8proc](https://github.com/JuliaStrings/utf8proc) | Processamento de Unicode do core | `utf8proc-LICENSE.md`. Texto completo, incluindo MIT e exibição de dados Unicode |
| [libpng](https://github.com/pnggroup/libpng) | Processamento de PNG do core | `libpng-LICENSE`. Licença da Biblioteca de Referência PNG |
| [zlib](https://github.com/madler/zlib) | Processamento de compactação do core | `zlib-LICENSE` |
| [Unicode 18.0.0](https://www.unicode.org/Public/18.0.0/ucd/) | Tabela de limites de palavras da UI | `Unicode-LICENSE.txt`. Licença Unicode V3 |

A menção de agradecimento na distribuição binária do libpng e do zlib não é obrigatória, mas o SDK inclui o texto completo. Mantemos tanto a exibição dos dados Unicode contidos no utf8proc quanto a Licença Unicode V3 da UI. Isso não substitui a licença MIT do boxrig por esses arquivos.

## Linux

Para Linux, inclui-se o `cardio-LICENSE` do [cardio](https://github.com/kekyo/cardio) usado no processo de inicialização da URL do demo, bem como os arquivos `Wayland-protocols-COPYING` e `Wayland-protocols-NOTICES.md` do [Protocolo Wayland](https://gitlab.freedesktop.org/wayland/wayland-protocols). No último, mantiveram-se as informações de direitos autorais e os termos de cada XML que serviram de base para o código gerado.

Utiliza bibliotecas compartilhadas do sistema como GTK 3, GTK 4, Pango, GLib/GObject/GIO, IBus, ATK, glibc, entre outras. A LGPL se aplica a essas bibliotecas e ao seu uso. O texto principal está em `LGPL-2.1.txt`. O Cairo pode ser escolhido entre LGPL 2.1 ou MPL 1.1. Nesta distribuição, é escolhida a LGPL 2.1. As referências são [GTK](https://docs.gtk.org/gtk4/), [Cairo](https://www.cairographics.org/) e [LGPL 2.1](https://www.gnu.org/licenses/old-licenses/lgpl-2.1.html).

O arquivo executável distribuído pressupõe uma configuração que faz link dinâmico para bibliotecas compartilhadas presentes no sistema do usuário. Isso não impede a substituição por uma versão modificada compatível com a interface, nem a modificação ou engenharia reversa para verificação de seu funcionamento. Caso as próprias bibliotecas do sistema sejam incluídas no pacote ou incorporadas de forma estática, será necessário atender separadamente a condições de distribuição, como a disponibilização da fonte correspondente ou meios de realinkagem.

## Windows e Tempo de Execução GCC

Para o Windows, a exibição da runtime MinGW-w64 é incluída como `MinGW-w64-LICENSE.txt`. Quanto à runtime do GCC, são incluídos `GPL-3.0.txt` e `GCC-Runtime-Library-Exception.txt`. O demo em C++ para Linux também utiliza a runtime do GCC. Em uma compilação que atenda à [Cláusula de Exceção do GCC](https://www.gnu.org/licenses/gcc-exception-3.1.html), o código do próprio boxrig pode ser distribuído sob a MIT. Caso você redistribua a própria biblioteca da runtime, atenda às condições, como a disponibilização das fontes, para essa biblioteca. Consulte a [Descrição do GCC](https://www.gnu.org/licenses/gcc-exception-3.1-faq.html).

A configuração padrão do Windows utiliza o ConPTY fornecido com o SO e não inclui o executável da Microsoft. Se você escolher a versão do ConPTY incluída, mantenha `LICENSE.conpty.txt` e `NOTICE.conpty.md` juntamente com o executável. O NOTICE principal também contém informações para outras configurações do Windows Terminal. O alvo é o [ConPTY 1.24.260710001](https://www.nuget.org/packages/Microsoft.Windows.Console.ConPTY/1.24.260710001) e o correspondente [Windows Terminal v1.24.11911.0](https://github.com/microsoft/terminal/releases/tag/v1.24.11911.0).

## Origem e uso a partir do código-fonte

O texto upstream copiado para `packaging/licenses/` do repositório registra o URL de origem e o SHA-256 em `sources.json`. O texto do MinGW-w64 corresponde ao pacote de distribuição upstream 11.0.1, e o texto do GCC corresponde ao pacote de distribuição upstream 13.2.0. Ao criar um pacote de distribuição com uma cadeia de ferramentas diferente, verifique as condições dessa versão. A versão do código dependente pode ser consultada nas referências de submodule do repositório, e a versão dos dados gerados pode ser confirmada nas informações de origem de cada dado.

Mesmo ao usar o boxrig a partir de um submodule ou do ZIP de código-fonte do GitHub, mantenha as licenças que acompanham o código e os dados dependentes. Ao redistribuir o resultado, inclua a indicação correspondente à configuração utilizada. Na desinstalação parcial do SDK, deixe a indicação da licença que também é utilizada por outros módulos.
