# Primeiros passos

[English](../en/getting-started.md) · [العربية](../ar/getting-started.md) · [Español](../es/getting-started.md) · [Français](../fr/getting-started.md) · [हिन्दी](../hi/getting-started.md) · [日本語](../ja/getting-started.md) · [한국어](../ko/getting-started.md) · Português · [Русский](../ru/getting-started.md) · [简体中文](../zh-CN/getting-started.md)

Se você deseja exibir um terminal na tela de um microcontrolador com Arduino ou ESP-IDF, comece pelos [Passos de instalação para LovyanGFX](./platforms/lovyangfx.md).

Vamos testar um exemplo de exibição de um shell na boxrig UI e um exemplo de leitura de caracteres e cores no boxrig core. Primeiro, consulte [Funcionalidades e Exemplos de Exibição do README](../../README_pt.md#recursos) e escolha uma configuração próxima à aplicação que deseja criar. Presume-se que você seja capaz de compilar programas em C99.

## Selecionar o que criar

Se você deseja incorporar um terminal em uma janela, comece pelo boxrig UI. É possível posicionar componentes com fonte e processamento de entrada em aplicativos X11, GTK 3/4, Wayland nativo e Win32.

Para ambientes de renderização próprios e para processos de análise que não possuem tela, utiliza-se o boxrig core. É possível interpretar a sequência de bytes enviada ao terminal e obter estados como caracteres, cores e cursor.

| Configuração para testar | Resultado a ser verificado nesta página | Guia para aprender a implementação |
| --- | --- | --- |
| boxrig UI | Operar o shell em uma janela X11 | [Passo a passo para UI](./step-by-step/step-by-step-ui.md) |
| boxrig core | Não abrir janelas e exibir `H color=1` | [Passo a passo para core](./step-by-step/step-by-step-core.md) |

Para operar o shell, além da exibição, é necessário um canal de comunicação, como o PTY. A geração do core e o início do processo filho são operações distintas. Consulte também [Papel dos componentes](./architecture.md).

## Preparar o ambiente e o SDK necessários

Se quiser testar a partir da árvore de código-fonte, prepare o Git, o GCC, o GNU Make e o pkg-config, e obtenha os códigos-fonte de dependência seguindo as [etapas de compilação](./building.md). Execute os comandos a seguir na raiz do repositório.

```sh
git submodule update --init
make build/libboxrig.a
```

Com isso, você pode preparar a biblioteca estática do core. Não é necessário vincular X11 ou GTK à análise do terminal. No entanto, o Makefile comum atual verifica cada dependência de UI com pkg-config ao ler as configurações. Se aparecer uma mensagem de dependência insuficiente, verifique na [tabela de ambientes de compilação](./building.md#preparar-o-código-fonte-e-as-dependências).

Se o SDK já estiver instalado, você poderá usar seus cabeçalhos públicos e bibliotecas. Para os locais de instalação e nomes de pkg-config atualmente disponibilizados, consulte a [lista de instalações](./building.md#instalar-os-módulos-necessários). Se quiser testar a partir do SDK sem usar a árvore de código-fonte, prossiga para o [exemplo de uso do README para o SDK](../../README_pack.md#your-first-example). A seguir, serão utilizadas as bibliotecas e os exemplos de execução preparados na árvore de código-fonte.

## Executar o exemplo mínimo de uso

### Exibir o shell na UI

Ao executar o seguinte em um ambiente onde o X11 está disponível, será aberta uma janela de terminal na qual você poderá operar o shell. Este é um exemplo de execução que reúne todas as etapas passo a passo destinadas à UI.

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

`simple_ui_term` combina a exibição e a entrada via boxrig UI com o início do shell e a comunicação com o PTY. Se, inicialmente, você deseja criar a partir de um programa que exibe uma string fixa, prossiga para a [implementação da primeira versão](./step-by-step/step-by-step-ui.md#implementação-da-primeira-versão). Se quiser testar a exibição em um ambiente que não seja o X11, você pode escolher a partir da [forma de iniciar o boxrig_term](./boxrig_term.md#executar-em-cada-ambiente).

### Obter caracteres e cores no core

Este é um exemplo de interpretação de saída de terminal, incluindo especificações de cor, sem abrir a tela. O [exemplo do core no README](../../README_pt.md#interpretar-a-saída-do-terminal-sem-uma-tela) é um trecho do corpo da função. Escreva `#include <boxrig/terminal.h>` e `#include <stdio.h>` em `hello_core.c` e coloque o código do exemplo no corpo de `int main(void) { ... }`. Use `include/` e `build/libboxrig.a` e compile da seguinte forma.

```sh
cc -std=c99 -Wall -Wextra -Wpedantic -Werror \
  -Iinclude hello_core.c build/libboxrig.a -o hello_core
./hello_core
```

O resultado da execução é o seguinte.

```text
H color=1
```

Este exemplo envia `Hello` com especificação de texto em vermelho para o terminal e lê a célula no canto superior esquerdo. A própria sequência de controle não aparece na célula, podendo ser obtida como o caractere `H` e o número de cor da paleta `1`.

## Verificar o resultado da execução

O exemplo do core retorna sucesso com o código de saída 0. Como os números de cor e os caracteres são lidos e avaliados de fato, a condição de sucesso não se limita ao simples fato de o código ter sido compilado.

Se o exemplo da UI não abrir a tela, verifique se a conexão X11 está disponível e se os fontes necessários existem. Em Wayland, também é possível usar XWayland, mas isso difere do método de integração nativo do Wayland. Se o ambiente alvo não for X11, escolha a interface frontal usada em [Como iniciar o demo incluso](./boxrig_term.md).

## Selecione o seguinte guia

| Próximos passos | Documento a ser lido |
| --- | --- |
| Criar um terminal pequeno de forma gradual | [passo a passo para UI](./step-by-step/step-by-step-ui.md) |
| Renderizar células por conta própria | [passo a passo para core](./step-by-step/step-by-step-core.md) |
| Saber quais processos implementar no aplicativo | [conceitos básicos](./architecture.md) |
| Alterar a configuração de compilação e o local de instalação | [compilação e instalação](./building.md) |
| Usar uma funcionalidade específica | [índice da documentação](./index.md) |

[Voltar ao índice da documentação](./index.md)
