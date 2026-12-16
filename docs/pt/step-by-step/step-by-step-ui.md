# Implementar uma aplicação de terminal simplificada (UI)

[English](../../en/step-by-step/step-by-step-ui.md) · [العربية](../../ar/step-by-step/step-by-step-ui.md) · [Español](../../es/step-by-step/step-by-step-ui.md) · [Français](../../fr/step-by-step/step-by-step-ui.md) · [हिन्दी](../../hi/step-by-step/step-by-step-ui.md) · [日本語](../../ja/step-by-step/step-by-step-ui.md) · [한국어](../../ko/step-by-step/step-by-step-ui.md) · Português · [Русский](../../ru/step-by-step/step-by-step-ui.md) · [简体中文](../../zh-CN/step-by-step/step-by-step-ui.md)

Ao usar a biblioteca boxrig UI, é possível implementar uma aplicação de terminal adicionando apenas um pequeno trecho de código. O boxrig possui o boxrig core, que é uma biblioteca para realizar processamento de dados em nível mais baixo. A seguir, são mostradas brevemente as diferenças

- O boxrig core analisa e interpreta sequências de bytes. Como independe do ambiente e dispensa dependências externas, você também pode usá-lo em dispositivos e plataformas sem suporte nativo no boxrig. Cabe ao aplicativo controlar a tela, receber entradas e manipular o texto que passa por esses dispositivos.
- O boxrig UI usa o boxrig core para renderizar o conteúdo e receber entradas em dispositivos específicos. Com a API, você controla widgets do X11 e controles do Win32 com poucas linhas de código e pode integrá-los ao seu aplicativo.

Este guia é um material de aprendizagem para implementar gradualmente uma aplicação de terminal que funcione em um ambiente X11 a partir da API pública do boxrig UI. Também são descritos os conceitos gerais para uso em Wayland, OpenGL, Win32 (GDI), Direct 2D/3D, entre outros.

A boxrig UI foi projetada para desenvolvedores em geral e não é adequada para desenvolvedores que desejam aplicar controles muito detalhados ou que desejam implementar o terminal em um ambiente completamente diferente que não seja suportado pela boxrig UI. Nesses casos, recomendamos que você verifique primeiro o [guia para o boxrig core](./step-by-step-core.md).

O público-alvo são desenvolvedores que compreendem a linguagem C (C99).

---

## Fundamentos da boxrig UI e fluxo de dados geral

A boxrig UI, em colaboração com a boxrig core, realiza a renderização dos caracteres interpretados pela boxrig core e de suas decorações, e disponibiliza um modelo abstrato e componentes para encaminhar, à boxrig core, entradas de teclado recebidas do sistema de janelas, entre outras.

No guia para o boxrig core, mostramos o procedimento para obter e renderizar, uma a uma, as células, que são as unidades de exibição de caracteres. No entanto, no boxrig UI, não é necessário implementar esse processo por conta própria.

Primeiro, compreenda o papel das três seguintes estruturas

| Estrutura | Papel |
| :--- | :--- |
| `boxrig_terminal` | É o próprio boxrig core, e gerencia o estado lógico do terminal. Interpreta os dados recebidos e mantém caracteres, decorações, cursor etc. |
| `boxrig_ui_model` | Gerencia o estado lógico da interface de usuário do boxrig. Conecta o terminal à boxrig UI e transmite as alterações do terminal para a visualização conectada. |
| `boxrig_x11_terminal_component` | É um componente da boxrig UI para X11. Possui uma janela filho e lida com a renderização de caracteres, entrada de teclas, operações do mouse, IME, entre outros. Além disso, há vários componentes especializados por plataforma, como Wayland/OpenGL/Win32. |

Estes são estruturas opacas, gerenciadas por meio de funções de geração e funções de operação. Neste guia, é gerado apenas um terminal, um modelo de UI e um componente, respectivamente.

Os componentes da boxrig UI são posicionados dentro da janela pai que você criou. A geração da janela pai, o loop de eventos, o início e a comunicação com o processo filho precisam ser implementados no lado da aplicação. A seguir, é apresentado um diagrama esquemático simples

```mermaid
flowchart LR
    child["Processo filho"] -->|"Dados recebidos"| session["Comunicação<br/>Você conecta"]
    session -->|boxrig_terminal_feed| terminal[boxrig core]
    terminal -->|"Alterações de texto e estilo"| model["Modelo do boxrig UI"]
    model -->|"Sincronizar alterações"| component["Componente do boxrig UI"]
    component -->|"Renderização"| window["Janela filha do X11"]
    events["Loop de eventos X11<br/>Você implementa"] -->|"Encaminhar eventos"| component
    component -->|"Teclas e outras entradas"| terminal
    terminal -->|"Dados de saída"| session
    session -->|"Dados enviados"| child
    terminal -->|"Eventos e solicitações ao host"| host["Controle do terminal<br/>Você implementa"]
```

### Conectar o terminal e a boxrig UI

O terminal é gerado com `boxrig_terminal_create()` do boxrig core. Em seguida, gera-se o modelo de UI correspondente ao terminal

```c
boxrig_ui_status boxrig_ui_model_create(
    boxrig_terminal *terminal,
    boxrig_ui_model **model_out);
```

O modelo de UI faz referência ao terminal, mas o terminal não é descartado. É necessário manter o terminal até que o modelo de UI seja concluído.

Em seguida, gera o componente boxrig UI para X11

```c
boxrig_ui_status boxrig_x11_terminal_component_create_child(
    Display *display,
    Window parent,
    boxrig_ui_model *model,
    const boxrig_x11_terminal_component_config *config,
    boxrig_x11_terminal_component **component_out);
```

Esta função gera uma janela filho dedicada ao componente dentro da janela pai especificada. O renderizador, as fontes e o processamento de entrada também são preparados simultaneamente. Como a janela pai e o modelo de UI são apenas referenciados, mantenha-os até que o componente seja descartado.

### Exibir dados recebidos

Os dados recebidos são inseridos em `boxrig_terminal_feed()` do boxrig core. Quando o conteúdo do terminal mudar, atualize a exibição na boxrig UI na seguinte ordem

```c
boxrig_ui_model_synchronize(model);
boxrig_x11_terminal_component_frame(component, &frame);
```

A `boxrig_ui_model_synchronize()` distribui as alterações ocorridas no terminal para a visualização conectada ao modelo da UI. A `boxrig_x11_terminal_component_frame()` realiza a renderização com base nessas alterações. Ambas são funções chamadas pelo lado do aplicativo. A renderização não ocorre automaticamente apenas com o envio dos dados.

> O motivo pelo qual não se trata de um componente que funciona apenas ao ser posicionado, como widgets e controles, é deixar espaço para personalização de acordo com as necessidades de renderização do aplicativo anfitrião. No entanto, esse esforço foi projetado para ser mínimo.

A partir de agora, centrando-nos nessa chamada, iremos adicionando sequencialmente os processos necessários.

## Implementação da primeira versão

Primeiro, exibe a string fixa `"Hello boxrig UI!"` em uma janela de 80 caracteres por 25 linhas.

Neste exemplo, o tamanho inicial da janela pai é determinado a partir das dimensões da célula do terminal, a alocação do pai é passada ao componente, e o número de linhas e de caracteres resultantes é refletido no terminal. Com essa ordem, a janela pai, o componente e o terminal utilizam a mesma grade.

Como a boxrig UI prepara a fonte, não é necessário carregar você mesmo as fontes do X11. A função `boxrig_x11_terminal_component_get_effective_metrics()` retorna a largura e a altura de uma única célula que serão efetivamente usadas e, neste exemplo, determina o tamanho da janela pai correspondente a 80 caracteres por 25 linhas.

A `boxrig_x11_terminal_component_allocate()` especifica a posição e o tamanho do componente dentro da janela pai. Como o componente é posicionado em toda a área do pai, o ponto de origem é `0, 0`. `BOXRIG_UI_WINDOW_EMBEDDED` indica que o tamanho do componente deve seguir a alocação do pai.

Neste exemplo, para simplificar o cálculo do tamanho inicial, a barra de rolagem não é exibida. Se a especificação de `scrollbar_presentation` for omitida, por padrão será adicionada uma barra de rolagem dedicada ao componente.

`apply_grid_resize()` é o processo que reflete no terminal o número de linhas e de caracteres determinados pelo componente. É necessário concluir esse processo antes de iniciar a renderização. Será explicado em detalhes na seção sobre alteração de tamanho.

Salve o código a seguir como `hello_ui_term.c`.

<!-- ui-guide-source: hello_ui_term.c -->
```c
/* The guide uses the public boundary and no private boxrig headers. */
#include "boxrig/terminal.h"
#include "boxrig/x11.h"

#include <X11/Xlib.h>

#include <limits.h>
#include <locale.h>
#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

/* Display the number of rows and columns determined by the component in the terminal */
static int apply_grid_resize(
    boxrig_x11_terminal_component *component,
    boxrig_terminal *terminal)
{
    boxrig_ui_layout_action action;

    while (boxrig_x11_terminal_component_take_layout_action(component, &action)) {
        if (action.kind != BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
            return -1;
        }
        const bool succeeded = boxrig_terminal_resize(
            terminal, action.value.grid_resize.rows,
            action.value.grid_resize.columns) == BOXRIG_STATUS_OK;

        if (boxrig_x11_terminal_component_complete_grid_resize(
                component, action.revision, succeeded) != BOXRIG_UI_OK ||
            !succeeded) {
            return -1;
        }
    }
    return 0;
}

int main(void)
{
    static const uint8_t message[] = "Hello boxrig UI!";

    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config component_config =
        boxrig_x11_terminal_component_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    Display *display = NULL;
    Window window = None;
    Atom delete_window = None;
    Atom protocols = None;
    boxrig_font_effective_metrics metrics;
    unsigned int width;
    unsigned int height;
    size_t consumed = 0;
    bool running = true;
    int result = 1;

    /* Select the application locale before creating the XIM input adapter. */
    if (setlocale(LC_ALL, "") == NULL || XSetLocaleModifiers("") == NULL) {
        goto cleanup;
    }
    display = XOpenDisplay(NULL);
    if (display == NULL) {
        fprintf(stderr, "hello-ui-term: could not open X display\n");
        goto cleanup;
    }
    window = XCreateSimpleWindow(
        display, DefaultRootWindow(display), 0, 0, 1, 1, 0, 0, 0);
    if (window == None) {
        goto cleanup;
    }
    XSelectInput(display, window, FocusChangeMask);
    delete_window = XInternAtom(display, "WM_DELETE_WINDOW", False);
    protocols = XInternAtom(display, "WM_PROTOCOLS", False);
    if (delete_window == None || protocols == None ||
        XSetWMProtocols(display, window, &delete_window, 1) == 0) {
        goto cleanup;
    }
    XStoreName(display, window, "boxrig UI guide: step 1");

    /* The component owns its child, renderer, fonts, and input adapter. */
    config.rows = 25;
    config.columns = 80;
    component_config.scrollbar_presentation = BOXRIG_UI_COMPONENT_SCROLLBAR_NONE;
    /* This first example has no animation adapter yet. */
    component_config.view.blink.text_enabled = false;
    component_config.view.blink.cursor_enabled = false;
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &component_config, &component) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_get_effective_metrics(
            component, &metrics) != BOXRIG_FONT_CATALOG_OK ||
        metrics.cell_width == 0 || metrics.cell_height == 0 ||
        metrics.cell_width > UINT_MAX / config.columns ||
        metrics.cell_height > UINT_MAX / config.rows) {
        goto cleanup;
    }
    width = (unsigned int)config.columns * metrics.cell_width;
    height = (unsigned int)config.rows * metrics.cell_height;
    XResizeWindow(display, window, width, height);

    {
        const boxrig_ui_component_allocation allocation = {
            0, 0, width, height, BOXRIG_UI_WINDOW_EMBEDDED
        };
        boxrig_ui_layout_result layout;

        if (boxrig_x11_terminal_component_allocate(
                component, &allocation, &layout) != BOXRIG_UI_OK ||
            apply_grid_resize(component, terminal) == -1 ||
            boxrig_x11_terminal_component_set_visible(component, true) != BOXRIG_UI_OK ||
            boxrig_terminal_feed(
                terminal, message, sizeof(message) - 1, &consumed) != BOXRIG_STATUS_OK ||
            consumed != sizeof(message) - 1) {
            goto cleanup;
        }
    }
    XMapWindow(display, window);

    while (running) {
        boxrig_ui_component_frame_result frame;
        XEvent event;
        boxrig_ui_component_event_result handled;

        if (boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
            boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
            goto cleanup;
        }
        if (frame.additional_dispatch && XPending(display) == 0) {
            continue;
        }
        XNextEvent(display, &event);
        handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
        if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE ||
            handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED) {
            goto cleanup;
        }
        if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
            if (event.type == FocusIn && event.xfocus.window == window) {
                if (boxrig_x11_terminal_component_request_focus(component) != BOXRIG_UI_OK) {
                    goto cleanup;
                }
            } else if (event.type == ClientMessage &&
                       event.xclient.window == window &&
                       event.xclient.message_type == protocols &&
                       event.xclient.format == 32 &&
                       (Atom)event.xclient.data.l[0] == delete_window) {
                running = false;
            }
        }
    }
    result = 0;

cleanup:
    if (result != 0) {
        fprintf(stderr, "hello-ui-term: terminal operation failed\n");
    }
    /* Destroy borrowers before their model, terminal, parent, and Display. */
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    if (display != NULL) {
        if (window != None) {
            XDestroyWindow(display, window);
        }
        XCloseDisplay(display);
    }
    return result;
}
```

### Compilar e executar

Este exemplo utiliza a biblioteca para X11 do boxrig UI, a biblioteca boxrig UI comum a todas as plataformas e a biblioteca boxrig core. São necessários o pacote de desenvolvimento para X11, além de Pango, Cairo, Fontconfig, D-Bus e `pkg-config`. Para o ambiente de compilação de todo o repositório, consulte o [README](../../../README_pt.md).

Salve o seguinte `Makefile` na mesma pasta do código. Se desejar manter o Makefile já existente para a versão finalizada, salve os dois arquivos em uma pasta diferente e especifique o caminho absoluto do repositório boxrig em `BOXRIG_ROOT`.

<!-- ui-guide-source: Makefile -->
```make
CC ?= cc
BOXRIG_ROOT ?= ../../..
ROOT := $(abspath $(BOXRIG_ROOT))
PACKAGES := x11 xcomposite xrender xfixes 'pango >= 1.50' pangocairo pangoft2 fontconfig dbus-1

CPPFLAGS += -I$(ROOT)/include $(shell pkg-config --cflags $(PACKAGES))
CFLAGS ?= -O2 -g
CFLAGS += -std=c99 -Wall -Wextra -Wpedantic -Werror
LDLIBS += $(shell pkg-config --libs $(PACKAGES))
LIBBOXRIG := $(ROOT)/build/libboxrig-x11.a \
             $(ROOT)/build/libboxrig-ui.a \
             $(ROOT)/build/libboxrig.a

.PHONY: all clean libraries

all: hello_ui_term

libraries:
	$(MAKE) -C $(ROOT) build/libboxrig-x11.a build/libboxrig-ui.a build/libboxrig.a

$(LIBBOXRIG): libraries

hello_ui_term: hello_ui_term.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< $(LIBBOXRIG) $(LDLIBS) -o $@

editable_document: editable_document.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $(LDFLAGS) $< $(ROOT)/build/libboxrig-ui.a $(ROOT)/build/libboxrig.a -o $@

clean:
	$(RM) hello_ui_term editable_document
```

A seguir, será realizado o compilar e o iniciar

```sh
make
./hello_ui_term
```

Se for salvo em outro diretório, compila-se da seguinte forma, por exemplo

```sh
make BOXRIG_ROOT=/path/to/boxrig
./hello_ui_term
```

Se `Hello boxrig UI!` for exibido na janela e o processo for encerrado com uma operação de fechamento, haverá sucesso. A operação de fechamento da janela pai é processada pelo aplicativo, e o evento Expose necessário para a renderização dos caracteres é processado pela boxrig UI.

### Ordem de descarte de recursos

No primeiro código, os componentes, o modelo de UI, o terminal, a janela pai e a conexão X11 são descartados nessa ordem. Isso ocorre porque o componente faz referência ao modelo de UI, à janela pai e à conexão X11, e o modelo de UI faz referência ao terminal.

Ao descartar um componente, suas janelas filhas e seus renderizadores também são descartados. Não é necessário descartar as janelas filhas de forma sobreposta pelo lado do aplicativo. Como a janela pai e a conexão X11 são de propriedade do aplicativo, ele mesmo as descarta por último.

## Renderizar células de forma eficiente

O primeiro código chama `boxrig_ui_model_synchronize()` e `boxrig_x11_terminal_component_frame()` durante a renderização. Com isso, a interface do boxrig UI atualiza a exibição centrada nas células que sofreram alterações. Não é necessário obter a área suja nem realizar a renderização por célula, como implementado no guia para o core.

Além disso, a boxrig UI também realiza a renderização da cor do texto, da cor de fundo, do cursor, de caracteres multibyte e assim por diante. Tente alterar o `message` do primeiro código, por exemplo, da seguinte forma

```c
static const uint8_t message[] =
    "Hello boxrig UI!\r\n"
    "\033[31mRed text\033[0m\r\n"
    "\033[1mBold text\033[0m";
```

Ao compilar e iniciar, as linhas são separadas e texto vermelho em negrito é exibido. `\033` representa ESC, e o boxrig core interpreta a sequência de escape subsequente. Como o boxrig UI realiza a renderização do resultado da interpretação, não é necessário adicionar código para decoração no lado da aplicação.

> Enquanto estiver usando a boxrig UI, não consuma a área dirty do boxrig core no lado da aplicação. A `boxrig_ui_model_synchronize()` obtém a área dirty e a transmite aos componentes.

A função `boxrig_x11_terminal_component_frame()` não entra em espera e executa um único ciclo de renderização. Se o valor retornado por `frame.additional_dispatch` for true, há tarefas pendentes para serem processadas no próximo ciclo, portanto a função executa o frame novamente sem aguardar eventos.

`frame.frame_pending` também indica tarefas pendentes, mas inclui também casos em que se está aguardando a conclusão de uma alteração de tamanho ou eventos X11. Se apenas este valor for observado e o loop for repetido, o processamento continuará sendo executado em situações em que se deveria aguardar. No código inicial, `additional_dispatch` é usado para determinar se deve haver uma nova execução.

## Inserção de dados de interação

No guia para o core, a entrada de teclado do X11 foi convertida em eventos de teclado do boxrig core e enviada por meio de `boxrig_terminal_send_key()` etc. No boxrig UI, essa conversão é realizada simplesmente ao passar os eventos do X11 para os componentes.

O primeiro código já inclui o seguinte processamento

```c
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
```

Os componentes lidam com eventos relacionados a entrada de teclas, operações do mouse, movimentação do foco, IME, seleção e renderização. Pela valor de retorno, é possível determinar se o componente processou o evento

| Valor de retorno | Significado |
| :--- | :--- |
| `BOXRIG_UI_COMPONENT_EVENT_HANDLED` | Foi processado pelo componente |
| `BOXRIG_UI_COMPONENT_EVENT_UNRELATED` | É um evento relacionado a algo que não é um componente, como a janela pai. É processado pelo lado do aplicativo |
| `BOXRIG_UI_COMPONENT_EVENT_BLOCKED` | Não há espaço livre suficiente para armazenar os dados de saída. O mesmo evento será mantido e a tentativa será refeita assim que houver espaço livre |
| `BOXRIG_UI_COMPONENT_EVENT_FAILURE` | O processamento falhou |

Por favor, encaminhe todos os eventos para todos os componentes, sem restringir a janela-alvo no lado do aplicativo. Isso porque, na comunicação do IME, também são utilizados eventos que visam outros elementos que não a janela filho de entrada. Operações como o fechamento da janela pai são retornadas como `UNRELATED`, de modo que podem ser processadas posteriormente.

O primeiro código, quando o foco é transferido para o pai, passa o foco para o componente por meio de `boxrig_x11_terminal_component_request_focus()`. Com isso, a janela filho consegue receber entrada de teclado. O fato de a configuração da localização ser feita antes da geração do componente também é uma preparação para o IME.

No entanto, nesta fase, não há processo filho. A entrada de teclas se torna dados de saída, mas como esses dados não são inseridos como conteúdo a ser exibido, mesmo que caracteres sejam digitados, eles não serão exibidos na janela. No próximo capítulo, verificaremos os dados de saída gerados.

No primeiro código, também definimos `BLOCKED` como condição de término. Na seção de conexão com o processo filho, alteraremos para que o mesmo evento seja tentado novamente sem que ocorra o término.

## Envio de dados de saída

A boxrig UI envia a entrada de teclado para o boxrig core, mas não define o destino dos dados de saída gerados. Os dados de saída precisam ser obtidos pelo lado do aplicativo e enviados a um processo filho ou similar. A resposta a consultas provenientes do terminal também está contida nos mesmos dados de saída.

Como ainda não há um processo filho, aqui escreveremos no fluxo de saída padrão do aplicativo para verificar. Adicione a seguinte função antes de `main()`

```c
static int send_output(boxrig_terminal *terminal)
{
    const uint8_t *bytes;
    size_t length;

    while ((length = boxrig_terminal_output_peek(terminal, &bytes)) != 0) {
        const size_t written = fwrite(bytes, 1, length, stdout);

        if (written != 0 &&
            boxrig_terminal_output_consume(terminal, written) != BOXRIG_STATUS_OK) {
            return -1;
        }
        if (written != length) {
            return -1;
        }
    }
    return fflush(stdout) == 0 ? 0 : -1;
}
```

Antes de `boxrig_ui_model_synchronize()` no loop de eventos, adicione o seguinte

```c
if (send_output(terminal) == -1) {
    goto cleanup;
}
```

Compile e inicie, e insira caracteres alfanuméricos na janela da boxrig UI. Se esses caracteres alfanuméricos forem exibidos no terminal de onde o programa foi iniciado, o processo foi bem-sucedido. Para exibir os caracteres inseridos na janela da boxrig UI, insira os caracteres retornados pelo processo filho como dados recebidos.

A sequência de bytes obtida com `boxrig_terminal_output_peek()` é gerenciada pelo terminal. Consuma-a com `boxrig_terminal_output_consume()` no mesmo número de bytes que foram enviados. Este código de verificação pode aguardar a escrita na saída padrão. Em capítulos posteriores, ele será substituído por comunicação via PTY que não aguarda.

## Processamento de itens do host

A renderização de caracteres e do cursor é processada pela boxrig UI, mas alterações no título da janela e itens do host, como o sino, precisam ser processados pelo lado do aplicativo. Aqui, da mesma forma que no guia para o core, apenas o sino será processado, e os demais itens do host serão ignorados.

No boxrig UI, é possível gerar uma única interface para obter itens do host em relação ao modelo de UI. Primeiro, adicione o seguinte à declaração de variáveis em `main()`

```c
boxrig_ui_host_item_consumer *consumer = NULL;
```

Após o sucesso na geração do terminal e dos componentes, antes da configuração inicial, adicione o seguinte

```c
if (boxrig_ui_host_item_consumer_create(model, &consumer) != BOXRIG_UI_OK) {
    goto cleanup;
}
```

Em seguida, adicione as seguintes funções antes de `main()`

```c
static int process_host_items(
    Display *display,
    boxrig_ui_host_item_consumer *consumer)
{
    boxrig_host_item item;

    while (boxrig_ui_host_item_consumer_peek(consumer, &item)) {
        const uint64_t request_id = item.request_id;

        /* Handle bells and ignore unsupported host operations. */
        if (item.type == BOXRIG_HOST_ITEM_BELL) {
            (void)XBell(display, 0);
        }
        if (boxrig_ui_host_item_consumer_consume(consumer) != BOXRIG_UI_OK ||
            (request_id != 0 &&
             boxrig_ui_host_item_consumer_complete(
                 consumer, request_id, BOXRIG_HOST_REQUEST_UNAVAILABLE,
                 NULL, 0) != BOXRIG_UI_OK)) {
            return -1;
        }
    }
    return 0;
}
```

Antes do `send_output()` do loop de eventos, adicione o seguinte

```c
if (process_host_items(display, consumer) == -1) {
    goto cleanup;
}
```

Também se adiciona o seguinte ao tratamento de encerramento, antes de descartar o modelo de UI

```c
boxrig_ui_host_item_consumer_destroy(consumer);
```

Para verificar, adicione `\a` no final da string fixa

```c
static const uint8_t message[] = "Hello boxrig UI!\a";
```

Ao compilar e iniciar, além da exibição, é solicitado o toque do sino. Se o som do sino tocar ou não depende das configurações do ambiente X11. Para mais informações sobre as configurações e o funcionamento, consulte a [explicação sobre a função de sino do Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html).

Também consome itens de host não suportados e notifica o término, com a mensagem "não disponível", para solicitações que exigem resposta. Isso ocorre porque, se deixar itens que não serão processados na fila, eventualmente não será mais possível prosseguir com a inserção dos dados recebidos.

## Controle do tamanho do terminal e do cursor

O número de linhas e de caracteres do terminal é mantido pelo boxrig core. A posição e o formato do cursor também são interpretados pelo boxrig core e renderizados pela boxrig UI, portanto não é necessário que o aplicativo obtenha as coordenadas do cursor para desenhá-lo.

Por exemplo, se você alterar a string fixa para o valor abaixo, o cursor será exibido na posição seguinte à string

```c
static const uint8_t message[] = "Hello boxrig UI!\033[?25h";
```

No primeiro exemplo, a intermitência está desativada. Aqui, conecta-se o adaptador poll padrão e ativam-se a intermitência do cursor e a animação de imagem. O runtime compartilhado gerencia o relógio e os prazos, solicitando quadros somente quando for necessário alterar a exibição. Do lado da aplicação, o que é necessário são o processamento normal de eventos e o processamento de quadros.

Primeiro, adicione o seguinte no início do arquivo, antes de todos os `#include`.

```c
#define _POSIX_C_SOURCE 200809L
```

Além disso, adicione os seguintes cabeçalhos.

```c
#include <errno.h>
#include <poll.h>
```

Primeiro, adicione o adapter à declaração de variáveis da `main()`.

```c
boxrig_ui_animation_poll *animations = NULL;
```

Antes de criar o componente, substitua as duas linhas em que a intermitência foi desativada no primeiro exemplo pelo seguinte processamento.

```c
if (boxrig_x11_animation_poll_create(&animations) != BOXRIG_UI_OK) {
    goto cleanup;
}
component_config.animation_runtime = boxrig_ui_animation_poll_runtime(animations);
component_config.view.blink = boxrig_ui_blink_config_default();
```

Em `cleanup`, libere o adapter imediatamente após a destruição do componente.

```c
boxrig_ui_animation_poll_destroy(animations);
```

Substituirá todo o loop de eventos pela seguinte versão. Também inclui o processamento dos itens do host e dos dados de saída adicionados no capítulo anterior.

```c
while (running) {
    boxrig_ui_component_frame_result frame;
    XEvent event;
    boxrig_ui_component_event_result handled;
    struct pollfd descriptor = { ConnectionNumber(display), POLLIN, 0 };
    int timeout;

    if (boxrig_ui_animation_poll_dispatch(animations) != BOXRIG_UI_OK ||
        process_host_items(display, consumer) == -1 ||
        send_output(terminal) == -1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    timeout = frame.additional_dispatch || XPending(display) > 0 ? 0 : -1;
    if (boxrig_ui_animation_poll_prepare_wait(animations, timeout, &timeout) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    XFlush(display);
    if (poll(&descriptor, 1, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        goto cleanup;
    }
    if ((descriptor.revents & (POLLERR | POLLHUP | POLLNVAL)) != 0) {
        goto cleanup;
    }
    if (XPending(display) == 0) {
        continue;
    }
    XNextEvent(display, &event);
    handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
    if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE ||
        handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED) {
        goto cleanup;
    }
    if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
        if (event.type == FocusIn && event.xfocus.window == window) {
            if (boxrig_x11_terminal_component_request_focus(component) != BOXRIG_UI_OK) {
                goto cleanup;
            }
        } else if (event.type == ClientMessage &&
                   event.xclient.window == window &&
                   event.xclient.message_type == protocols &&
                   event.xclient.format == 32 &&
                   (Atom)event.xclient.data.l[0] == delete_window) {
            running = false;
        }
    }
}
```

O papel de `boxrig_ui_animation_poll_dispatch()` é a atualização de exibições com prazo vencido e a solicitação dos quadros necessários. A renderização é realizada pelo `frame()` normal. O runtime também determina, durante a sincronização do modelo, o momento de início das novas animações de imagem recebidas e da renderização síncrona.

A função `boxrig_ui_animation_poll_prepare_wait()` reflete o prazo do runtime para a espera normal. Se não houver alvo, a espera é ilimitada. O usuário não precisa calcular o período nem o próximo momento de intermitência. Como atualizar manualmente o relógio do mesmo terminal também torna o estado `BUSY`, neste exemplo a API de atualização de hora não é chamada.

Como explicado na [explicação da fila de eventos do Xlib](https://www.x.org/releases/X11R7.6/doc/libX11/specs/libX11/libX11.html#Event_Queue_Management), os eventos também são mantidos internamente no Xlib. Se se aguardar apenas o descritor de arquivo da conexão, podem-se perder eventos que já foram recebidos. Por isso, antes de aguardar, também se verifica com `XPending()`. Além disso, de acordo com a [explicação do poll](https://man7.org/linux/man-pages/man2/poll.2.html), o adapter também é dispatchado no próximo loop em caso de tempo limite.

Ao compilar e iniciar, e ao dar foco à janela, a intermitência do cursor prossegue mesmo sem realizar outras operações.

## Ajustar-se à alteração de tamanho da janela

Em seguida, altera o tamanho do componente e do terminal de acordo com a alteração de tamanho da janela pai. A boxrig UI calcula o número de linhas e o número de caracteres a partir do número de pixels e da fonte real. Não é necessário realizar uma divisão usando o tamanho de uma célula no lado da aplicação.

A alteração de tamanho é processada na seguinte ordem

1. Obtém a largura e a altura efetivamente atribuídas a partir do `ConfigureNotify` da janela pai.
2. Passe sua largura e sua altura para `boxrig_x11_terminal_component_allocate()`.
3. Em `boxrig_x11_terminal_component_take_layout_action()`, obtém-se as alterações no número de linhas e no número de caracteres.
4. Alterar o número de linhas e de caracteres do terminal e comunicar ao componente que as alterações da mesma revisão foram concluídas.
5. Sincroniza o modelo de UI e executa o quadro.

Apenas a notificação de alocação não altera o número de linhas e o número de caracteres do terminal. Quando há conexão com um processo filho, como também é necessário alterar simultaneamente o tamanho do destino da comunicação, a aplicação é responsável por aplicar a alteração.

### Passar o tamanho do pai para o componente

No primeiro código, o arranjo inicial é especificado dentro de `main()`. Para usar o mesmo processo também na alteração de tamanho, adicione a seguinte função antes de `main()`

```c
static int allocate_component(
    boxrig_x11_terminal_component *component,
    unsigned int width,
    unsigned int height)
{
    const boxrig_ui_component_allocation allocation = {
        0, 0, width, height, BOXRIG_UI_WINDOW_EMBEDDED
    };
    boxrig_ui_layout_result layout;

    return boxrig_x11_terminal_component_allocate(
        component, &allocation, &layout) == BOXRIG_UI_OK ? 0 : -1;
}
```

A largura inclui também a barra de rolagem do componente. Mesmo quando a barra de rolagem estiver habilitada, não subtraia essa largura no lado do aplicativo. Passe a largura do pai exatamente como está.

Adiciona-se `StructureNotifyMask` ao processo de seleção de eventos da janela pai

```c
XSelectInput(display, window, StructureNotifyMask | FocusChangeMask);
```

### Aplicar alterações no número de linhas e de dígitos

Substitua `apply_grid_resize()` no primeiro código pela seguinte `process_layout()`

```c
static int process_layout(
    boxrig_x11_terminal_component *component,
    boxrig_terminal *terminal,
    unsigned int width,
    unsigned int height)
{
    boxrig_ui_layout_action action;

    while (boxrig_x11_terminal_component_take_layout_action(component, &action)) {
        if (action.kind == BOXRIG_UI_LAYOUT_ACTION_GRID_RESIZE) {
            const bool succeeded = boxrig_terminal_resize(
                terminal, action.value.grid_resize.rows,
                action.value.grid_resize.columns) == BOXRIG_STATUS_OK;

            if (boxrig_x11_terminal_component_complete_grid_resize(
                    component, action.revision, succeeded) != BOXRIG_UI_OK ||
                !succeeded) {
                return -1;
            }
        } else {
            bool applied;
            boxrig_ui_layout_result layout;

            /* This host keeps its parent allocation for content-size requests. */
            if (boxrig_x11_terminal_component_complete_size_command(
                    component, action.revision, BOXRIG_UI_SIZE_REJECTED,
                    (boxrig_ui_fixed)width * BOXRIG_UI_FIXED_ONE,
                    (boxrig_ui_fixed)height * BOXRIG_UI_FIXED_ONE,
                    &applied, &layout) != BOXRIG_UI_OK) {
                return -1;
            }
        }
    }
    return 0;
}
```

`GRID_RESIZE` contém o novo número de linhas e de caracteres, além da revisão que identifica essa alteração. Como `take_layout_action()` obtém uma única alteração, por favor, finalize o resultado da aplicação usando a `action.revision` obtida.

`CONTENT_SIZE` é um requisito de que, por exemplo, ao alterar a fonte, o tamanho do pai também seja alterado. Nesta aplicação simplificada, adotou-se a política de manter a alocação do pai, e a rejeição é concluída com a largura e a altura atuais. Como as coordenadas da função de conclusão são em ponto flutuante fixo de 26,6, multiplica-se o número de pixels por `BOXRIG_UI_FIXED_ONE` e o valor é passado. Neste guia, não serão adicionadas alterações de fonte por meio de operações.

### Alterar a configuração inicial e o loop de eventos

Substitui os blocos da configuração inicial presentes em `main()` pelos seguintes

```c
if (allocate_component(component, width, height) == -1 ||
    process_layout(component, terminal, width, height) == -1 ||
    boxrig_x11_terminal_component_set_visible(component, true) != BOXRIG_UI_OK ||
    boxrig_terminal_feed(
        terminal, message, sizeof(message) - 1, &consumed) != BOXRIG_STATUS_OK ||
    consumed != sizeof(message) - 1) {
    goto cleanup;
}
```

Em seguida, na parte que processa `UNRELATED` do loop de eventos, adiciona-se a alteração de tamanho antes da condição de `FocusIn`

```c
if (event.type == ConfigureNotify &&
    event.xconfigure.window == window &&
    event.xconfigure.width > 0 && event.xconfigure.height > 0) {
    width = (unsigned int)event.xconfigure.width;
    height = (unsigned int)event.xconfigure.height;
    if (allocate_component(component, width, height) == -1) {
        goto cleanup;
    }
} else if (event.type == FocusIn && event.xfocus.window == window) {
    /* Keep the existing focus handling here. */
}
```

Após processar o evento, adicione o seguinte no final do loop

```c
if (process_layout(component, terminal, width, height) == -1) {
    goto cleanup;
}
```

Como uma nova solicitação de tamanho pode ser finalizada durante a execução de um quadro, adicione a mesma chamada também logo após o sucesso de `boxrig_x11_terminal_component_frame()`.

Ao compilar e iniciar, e ao aumentar a janela, a área de exibição do terminal também aumenta. No próximo capítulo, conectaremos o processo filho e faremos com que o número de linhas e o número de caracteres dele também sigam a mesma alteração.

## Conectar-se a um processo filho

O código até aqui insere uma string fixa como dados recebidos e escreve os dados de saída gerados a partir da entrada de teclado no fluxo de saída padrão. Isso será substituído pela comunicação com um processo filho usando um PTY. Um PTY é um destino de entrada/saída que pode ser tratado como um terminal por um processo filho.

O componente boxrig UI não gera processo filho nem PTY. No lado da aplicação, a biblioteca POSIX do boxrig e a biblioteca de sessão são conectadas. A sessão envia os dados recebidos para o boxrig core e transmite os dados de saída para o PTY. A sessão também é responsável pelo armazenamento de dados que só puderam ser processados parcialmente.

### Gerar PTY e sessão

Adicione o seguinte cabeçalho

```c
#include "boxrig/posix.h"
#include <signal.h>
```

Adicione o seguinte à declaração de variáveis da função `main()`

```c
boxrig_session_config session_config = boxrig_session_config_default();
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

Antes da configuração inicial, adiciona-se o seguinte processamento

```c
{
    char *child_arguments[] = { "/bin/sh", "-i", NULL };

    if (boxrig_posix_pty_spawn(
            child_arguments, "xterm", config.rows, config.columns, &pty) == -1 ||
        boxrig_posix_pty_session_create(
            terminal, pty, &session_config, &session) != BOXRIG_SESSION_OK) {
        goto cleanup;
    }
}
```

`boxrig_posix_pty_spawn()` inicia um processo filho conectado a um PTY. O segundo argumento, `"xterm"`, é o tipo de terminal que será definido na variável de ambiente `TERM` do processo filho. `TERM` não é uma variável que indica o número de linhas ou de caracteres, mas sim que especifica premissas, como as sequências de escape utilizadas pelo processo filho.

Aqui, removemos as declarações de variáveis `message` e `consumed` como strings fixas, bem como o `boxrig_terminal_feed()` na configuração inicial e a verificação do consumo. Também removemos `send_output()` e suas chamadas. Como a recepção e o envio serão deixados a cargo da sessão, você não deve consumir os mesmos dados de saída por conta própria.

### Notificar o processo filho sobre o tamanho do terminal

Na função `process_layout()` do capítulo anterior, apenas o número de linhas e de caracteres do boxrig core é alterado. Para informar ao processo filho o mesmo tamanho, a segunda argumento é alterada de `boxrig_terminal *terminal` para `boxrig_session *session`, e a aplicação de `GRID_RESIZE` é substituída pelo seguinte

```c
const bool succeeded = boxrig_session_resize(
    session, action.value.grid_resize.rows,
    action.value.grid_resize.columns) == BOXRIG_SESSION_OK;
```

Mantenha inalterado o processo de notificação de conclusão. Em todos os locais onde `process_layout()` é chamado, altere o segundo argumento de `terminal` para `session`.

A `boxrig_session_resize()` altera tanto o PTY quanto o terminal. A implementação de PTY para POSIX usa `TIOCSWINSZ` e, no Linux, a alteração de tamanho é notificada como `SIGWINCH` ao grupo de processos em primeiro plano. Até o vim iniciado a partir de um shell pode obter o novo tamanho por meio disso. Para mais detalhes, consulte a [explicação sobre a alteração de tamanho do TTY](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).

### Avançar o processamento de comunicação e eventos na mesma loop

No loop de eventos, é necessário aguardar tanto a conexão X11 quanto o PTY. O resultado do aguardo é passado para a sessão na seguinte correspondência

| Interesse da sessão | Condição para aguardar com poll | Estado de preparo a ser passado para a sessão |
| :--- | :--- | :--- |
| `BOXRIG_SESSION_INTEREST_READ` | `POLLIN` | `BOXRIG_SESSION_READY_READ` |
| `BOXRIG_SESSION_INTEREST_WRITE` | `POLLOUT` | `BOXRIG_SESSION_READY_WRITE` |
| `BOXRIG_SESSION_INTEREST_DISPATCH` | Tentar novamente os dados recebidos que estão sendo mantidos | Enviar dispatch mesmo sem estado de preparação |

A ordem do loop também será alterada da seguinte forma

1. Atualiza o horário atual e prossegue com a recepção e o envio em `boxrig_session_dispatch()`.
2. Processa o item host.
3. Encaminha eventos X11 para os componentes e também processa os eventos da janela pai.
4. Aplicar alterações no número de linhas e de dígitos à sessão.
5. Sincroniza o modelo de UI e executa o quadro. Logo em seguida, também verifica o pedido de tamanho.
6. Verifique as seguintes condições de comunicação e os prazos da animação, e aguarde a conexão X11 e o PTY.

Quando `boxrig_session_dispatch()` não consegue avançar com a inserção dos dados recebidos, ele cria espaço por meio do consumo de itens do host ou do envio de saída, e então tenta novamente os dados retidos. Se apenas `INTEREST_DISPATCH` for verificado e o tempo de espera for definido como 0, pode haver casos em que o loop continue rodando mesmo quando não há espaço disponível. Na versão finalizada, também é verificado se o dispatch anterior está travado, se um item do host foi consumido ou se o envio avançou.

Os eventos X11 que se tornaram `BLOCKED` também não devem ser descartados após serem extraídos. Na versão final, eles são salvos em `blocked_event`, e, antes de extrair um novo evento, o mesmo evento é reintentado

```c
if (blocked) {
    event = blocked_event;
} else {
    XNextEvent(display, &event);
}
handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE) {
    goto cleanup;
}
blocked = handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED;
if (blocked) {
    blocked_event = event;
} else if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
    /* Handle parent allocation, focus, and window close here. */
}
```

Quando há uma pilha de eventos salvos, mesmo que haja eventos subsequentes no Xlib, o loop não é repetido imediatamente apenas por esse motivo. O envio para o PTY e o avanço do frame são realizados, aguardando-se condições que permitam uma nova tentativa. Durante esse período, as notificações de disponibilidade para leitura na conexão X11 também são excluídas do conjunto de itens em espera, evitando-se um reinício causado por eventos que ainda não podem ser recuperados. Como a entrada também pode ser retida dentro do componente, enquanto `frame.input_blocked` for true e o envio não estiver avançando, a reexecução imediata por meio de `additional_dispatch` também é contida, aguardando-se que o PTY fique gravável.
Além disso, ao processar os eventos X11 um por um em cada iteração do loop, o processamento é retornado à comunicação e à renderização enquanto os eventos continuarem.

Primeiro, adicione à declaração de variáveis em `main()` uma variável que armazene o evento a ser reintentado e o estado de preparação da comunicação

```c
bool blocked = false;
XEvent blocked_event;
uint32_t ready = BOXRIG_SESSION_READY_NONE;
```

Em seguida, substitua todo o loop de eventos pelo seguinte. Isso também inclui o processamento de alterações de tamanho, movimentação de foco e operações de encerramento.

```c
while (running) {
    boxrig_session_dispatch_result dispatched;
    boxrig_ui_component_frame_result frame;
    boxrig_host_item item;
    bool had_host_items;
    uint32_t interests;
    bool retry_session;
    bool waiting_for_output;
    int timeout;
    struct pollfd descriptors[2] = {
        { ConnectionNumber(display), POLLIN, 0 },
        { boxrig_posix_pty_descriptor(pty), 0, 0 }
    };

    if (boxrig_ui_animation_poll_dispatch(animations) != BOXRIG_UI_OK ||
        boxrig_session_dispatch(session, ready, &dispatched) != BOXRIG_SESSION_OK) {
        goto cleanup;
    }
    ready = BOXRIG_SESSION_READY_NONE;
    had_host_items = boxrig_ui_host_item_consumer_peek(consumer, &item);
    if (process_host_items(display, consumer) == -1) {
        goto cleanup;
    }

    /* Handle at most one native event before servicing the PTY and frame. */
    if (blocked || XPending(display) > 0) {
        XEvent event;
        boxrig_ui_component_event_result handled;

        if (blocked) {
            event = blocked_event;
        } else {
            XNextEvent(display, &event);
        }
        handled = boxrig_x11_terminal_component_dispatch_event(component, &event);
        if (handled == BOXRIG_UI_COMPONENT_EVENT_FAILURE) {
            goto cleanup;
        }
        blocked = handled == BOXRIG_UI_COMPONENT_EVENT_BLOCKED;
        if (blocked) {
            blocked_event = event;
        } else if (handled == BOXRIG_UI_COMPONENT_EVENT_UNRELATED) {
            if (event.type == ConfigureNotify &&
                event.xconfigure.window == window &&
                event.xconfigure.width > 0 && event.xconfigure.height > 0) {
                width = (unsigned int)event.xconfigure.width;
                height = (unsigned int)event.xconfigure.height;
                if (allocate_component(component, width, height) == -1) {
                    goto cleanup;
                }
            } else if (event.type == FocusIn && event.xfocus.window == window) {
                if (boxrig_x11_terminal_component_request_focus(component) !=
                    BOXRIG_UI_OK) {
                    goto cleanup;
                }
            } else if (event.type == ClientMessage &&
                       event.xclient.window == window &&
                       event.xclient.message_type == protocols &&
                       event.xclient.format == 32 &&
                       (Atom)event.xclient.data.l[0] == delete_window) {
                running = false;
            }
        }
    }
    if (!running) {
        break;
    }
    if (process_layout(component, session, width, height) == -1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK ||
        process_layout(component, session, width, height) == -1) {
        goto cleanup;
    }
    if (dispatched.peer_closed) {
        break;
    }

    interests = boxrig_session_interests(session);
    /* Later native events cannot advance a retained blocked event. */
    descriptors[0].events = blocked ? 0 : POLLIN;
    if ((interests & BOXRIG_SESSION_INTEREST_READ) != 0) {
        descriptors[1].events |= POLLIN;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) != 0) {
        descriptors[1].events |= POLLOUT;
    }
    retry_session = (interests & BOXRIG_SESSION_INTEREST_DISPATCH) != 0 &&
        (!dispatched.core_blocked || had_host_items ||
         dispatched.transport_bytes_written != 0);
    waiting_for_output = frame.input_blocked &&
        (interests & BOXRIG_SESSION_INTEREST_WRITE) != 0 &&
        dispatched.transport_bytes_written == 0;
    timeout = (frame.additional_dispatch && !waiting_for_output) || retry_session ||
        (blocked && dispatched.transport_bytes_written != 0) ||
        (!blocked && XPending(display) > 0) ? 0 : -1;
    if (boxrig_ui_animation_poll_prepare_wait(animations, timeout, &timeout) != BOXRIG_UI_OK) {
        goto cleanup;
    }
    XFlush(display);
    /* poll with timeout zero still collects PTY readiness during UI work. */
    if (poll(descriptors, 2, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        perror("simple-ui-term: poll");
        goto cleanup;
    }
    if ((descriptors[0].revents & (POLLERR | POLLHUP | POLLNVAL)) != 0 ||
        (descriptors[1].revents & POLLNVAL) != 0) {
        goto cleanup;
    }
    /* Drain unread bytes on hangup before accepting transport EOF. */
    if ((descriptors[1].revents & (POLLIN | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_READ;
    }
    if ((descriptors[1].revents & (POLLOUT | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_WRITE;
    }
}

```

Mesmo quando é notificada a desconexão de um PTY, os dados de recebimento restantes são lidos antes de se determinar o encerramento da sessão. Quando `dispatched.peer_closed` se tornar true, o aplicativo também será encerrado.

### Adicionar tratamento de encerramento

No tratamento de encerramento, interrompe-se o recebimento de eventos do componente antes de descartá-lo e, após descartar a sessão, encerra-se o processo filho para realização da coleta. Altere o trecho entre o processo de descarte do componente e o processo de descarte do modelo de UI da seguinte forma

```c
if (component != NULL) {
    (void)boxrig_x11_terminal_component_quiesce(component);
}
boxrig_x11_terminal_component_destroy(component);
boxrig_ui_animation_poll_destroy(animations);
boxrig_session_destroy(session);
boxrig_ui_host_item_consumer_destroy(consumer);
if (pty != NULL) {
    int child_status;

    /* This minimal host forcibly stops its direct child on window close. */
    (void)kill(boxrig_posix_pty_child(pty), SIGKILL);
    if (boxrig_posix_pty_wait(pty, &child_status) == -1) {
        result = 1;
    }
    boxrig_posix_pty_destroy(pty);
}
```

A sessão referencia o terminal e o PTY, portanto é descartada antes de qualquer um deles. Como o descarte apenas do PTY não recupera o processo filho, também é chamada a `boxrig_posix_pty_wait()`. Neste aplicativo simples, adota-se a política de forçar o término do processo filho direto no momento do encerramento.

### Compilar e verificar o funcionamento

Alteraremos a lista de bibliotecas do Makefile para o seguinte

```make
LIBBOXRIG := $(ROOT)/build/libboxrig-x11.a \
             $(ROOT)/build/libboxrig-posix.a \
             $(ROOT)/build/libboxrig-session.a \
             $(ROOT)/build/libboxrig-ui.a \
             $(ROOT)/build/libboxrig.a
LDLIBS += -lutil

libraries:
	$(MAKE) -C $(ROOT) build/libboxrig-x11.a build/libboxrig-posix.a build/libboxrig-session.a build/libboxrig-ui.a build/libboxrig.a
```

Esta é uma especificação para substituir as `LIBBOXRIG` e `libraries` existentes. Adicionando `-lutil` às `LDLIBS` existentes, é possível compilar mantendo os nomes da fonte e do arquivo executável inalterados.

Ao compilar e iniciar, o prompt do shell será exibido em vez da string fixa. Se você inserir `echo hello` etc. e o resultado for exibido na janela da boxrig UI, o processo foi bem-sucedido.

Em seguida, ao executar `stty size`, serão exibidos o número de linhas e o número de caracteres. No estado inicial, é `25 80`. Altere o tamanho da janela e execute novamente para confirmar que o valor muda. Mesmo ao iniciar o vim ou similar, será utilizada a mesma notificação de alteração de tamanho.

## Selecionar a exibição de IME e de sugestões para GTK e Wayland

O `ime_policy` nas configurações de geração de widgets GTK 3/4 é selecionado entre o `BOXRIG_GTK_IME_AUTO` padrão, o `BOXRIG_GTK_IME_GTK` normal do GTK e o `BOXRIG_GTK_IME_IBUS` direto do IBus. AUTO compara o backend GDK real, a versão GTK, as funcionalidades de entrada do Wayland e o módulo especificado. No GTK 4 a partir da versão 4.23.4, dá prioridade à entrada Wayland padrão que corresponde ao atributo de morfema, e em ambientes antigos ou no X11 conecta-se diretamente ao IBus configurado.

O modo de exibição dos candidatos é especificado por `candidate_policy` nas configurações de geração. O valor padrão `BOXRIG_UI_CANDIDATE_AUTO` utiliza diretamente o exibidor de candidatos do terminal no IBus e, no caminho padrão, o exibidor de candidatos do SO. `BOXRIG_UI_CANDIDATE_SYSTEM` solicita a exibição do SO, e `BOXRIG_UI_CANDIDATE_CLIENT` solicita a exibição dentro do terminal. O CLIENT seleciona o IBus disponível para seleção automática, mas não sobrescreve caminhos GTK ou módulos especificados explicitamente. O AUTO do GTK 4/X11 com SYSTEM especificado normalmente utiliza a entrada GTK.

Com `boxrig_gtk3_terminal_widget_get_ime_state()` ou `boxrig_gtk4_terminal_widget_get_ime_state()`, é possível verificar o caminho de entrada, o motivo da seleção, o proprietário da exibição das sugestões e o motivo pelo qual elas não estão disponíveis. A interface pública está no [cabeçalho de entrada comum do GTK](../../../include/boxrig/gtk/input.h). Se a conexão ao IBus falhar, retorna-se à entrada padrão, e não é relatado que a exibição de sugestões está disponível.

No Wayland nativo, especifique `input_method` e `candidate_policy` de `boxrig_wayland_context_config`. O método de entrada padrão da biblioteca é `BOXRIG_WAYLAND_IME_WAYLAND`. Se for necessária a mesma seleção automática do exemplo fornecido, especifique `BOXRIG_WAYLAND_IME_AUTO`. Os valores de configuração das candidaturas são comuns ao GTK. O caminho efetivo pode ser verificado por meio do diagnóstico do contexto, e o estado das candidaturas pode ser confirmado com `boxrig_wayland_terminal_component_get_diagnostic()`.

As opções dentro do terminal são tanto em Cairo quanto em OpenGL, e são posicionadas de acordo com o caret e a área de exibição do terminal. É exibido o intervalo que contém a opção selecionada e, caso haja linhas que não cabem na exibição, é indicada a direção. As operações utilizam a entrada por teclado do IME, e o clique ou o uso da roda sobre as opções não é encaminhado ao terminal subjacente. Ao perder o foco, as opções são removidas. A remoção da exibição das opções e a política de confirmação ou cancelamento do texto em composição são configurações separadas.

Os candidatos e o texto em composição não são incluídos no corpo da tela ou do PTY do terminal. Em um terminal normal, apenas os caracteres definitivos são passados para o PTY. Se o próprio aplicativo possuir um documento editável, o proprietário do documento é conectado por meio da API da seção seguinte.

## Passar o documento de edição da aplicação para o IME

Em um terminal comum, um processo filho, como um shell, edita a entrada. Os caracteres confirmados pelo IME são enviados para o PTY, e o documento editado não é inferido a partir da tela já exibida. Se o próprio aplicativo gerenciar o texto e o cursor, é possível usar a API de documento editado da view.

Salve o exemplo a seguir como `editable_document.c`. Este é um exemplo que testa a publicação do corpo do documento, a substituição síncrona e a rejeição pelo proprietário sem abrir a tela. Mesmo ao incorporá-lo em um widget que recebe entrada do IME, deve-se usar o mesmo proprietário do documento.

<!-- ui-guide-source: editable_document.c -->
```c
/* The application owns the body; boxrig owns a copied context. */
#include "boxrig/ui.h"

#include <inttypes.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct document_state {
    char text[64];
    uint64_t revision;
    uint64_t cursor;
    bool accept;
} document_state;

static boxrig_ui_status apply_document_edit(
    const boxrig_ui_editable_replacement_request *request,
    const boxrig_ui_editable_document_snapshot *proposed, void *context)
{
    document_state *owner = context;
    if (request->document_identity != 1 ||
        request->base_document_revision != owner->revision)
        return BOXRIG_UI_STALE;
    if (!owner->accept) return BOXRIG_UI_UNAVAILABLE;

    size_t length = strlen(owner->text);
    if (request->range.offset > length ||
        request->range.length > length - (size_t)request->range.offset)
        return BOXRIG_UI_STALE;
    size_t retained = length - request->range.length;
    if (request->replacement_length >= sizeof(owner->text) - retained)
        return BOXRIG_UI_LIMIT_EXCEEDED;

    /* All checks precede mutation. No I/O, endpoint mutation or event loop
     * is permitted inside the synchronous owner callback. */
    size_t first = (size_t)request->range.offset;
    memmove(owner->text + first + request->replacement_length,
        owner->text + first + request->range.length,
        length - first - request->range.length + 1);
    if (request->replacement_length != 0)
        memcpy(owner->text + first, request->replacement,
            request->replacement_length);
    owner->revision = proposed->document_revision;
    owner->cursor = proposed->cursor;
    return BOXRIG_UI_OK;
}

int main(int argc, char **argv)
{
    if (argc > 2 || (argc == 2 && strcmp(argv[1], "--reject") != 0))
        return EXIT_FAILURE;
    document_state owner = {"前かな後", 1, 9, argc == 1};
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_ui_view *view = NULL;
    boxrig_terminal_config terminal_config = boxrig_terminal_config_default();
    boxrig_ui_view_config view_config = boxrig_ui_view_config_default();
    int result = EXIT_FAILURE;
    if (boxrig_terminal_create(&terminal_config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_ui_view_create(model, &view_config, &view) != BOXRIG_UI_OK)
        goto cleanup;

    boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(view);
    boxrig_ui_editable_context_input input = {
        .document_identity = 1,
        .document_revision = owner.revision,
        .context = owner.text,
        .context_length = strlen(owner.text),
        .context_offset = 0,
        .cursor = owner.cursor,
        .anchor = owner.cursor,
    };
    if (boxrig_ui_editable_document_set_apply_handler(
            document, apply_document_edit, &owner) != BOXRIG_UI_OK ||
        boxrig_ui_editable_document_publish_context(document, &input) != BOXRIG_UI_OK)
        goto cleanup;

    boxrig_ui_editable_document_snapshot snapshot;
    if (boxrig_ui_editable_document_get_context(document, 4000, &snapshot) != BOXRIG_UI_OK)
        goto cleanup;
    /* Replace the committed character before the cursor. Native frontends
     * normally translate an IME request into this public edit operation. */
    boxrig_ui_editable_edit edit = {
        .input_generation = snapshot.input_generation,
        .range = {6, 3},
        .replacement = "語",
        .replacement_length = 3,
        .cursor_after = 9,
        .anchor_after = 9,
    };
    boxrig_ui_status expected = owner.accept ? BOXRIG_UI_OK : BOXRIG_UI_UNAVAILABLE;
    if (boxrig_ui_editable_document_apply_edit(document, &edit) != expected)
        goto cleanup;
    if (owner.accept && boxrig_ui_editable_document_apply_edit(document, &edit) != BOXRIG_UI_STALE)
        goto cleanup;
    const uint8_t *output;
    size_t output_length = boxrig_terminal_output_peek(terminal, &output);
    printf("%s revision=%" PRIu64 " cursor=%" PRIu64 " pty=%zu\n",
        owner.text, owner.revision, owner.cursor, output_length);
    result = EXIT_SUCCESS;

cleanup:
    boxrig_ui_view_destroy(view);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    return result;
}
```

Executa-se com o seguinte comando. O alvo deste exemplo já foi adicionado ao Makefile existente para o guia.

```sh
make editable_document
./editable_document
./editable_document --reject
```

Em caso de sucesso, exibe `前か語後 revision=2 cursor=9 pty=0`. Em caso de recusa, exibe `前かな後 revision=1 cursor=9 pty=0`. Uma solicitação aplicada duas vezes na mesma geração de entrada torna-se `BOXRIG_UI_STALE`, e o corpo do texto não é alterado duas vezes. Aqui, todo o corpo do texto é exposto. Em documentos grandes, expõe-se uma janela finita que inclui o cursor e o anchor, e o `context_offset` especifica a posição absoluta em bytes do início da janela.

### Conexão e propriedade ao widget

Ao conectar-se à entrada real, substitua a view gerada no exemplo acima pela view do componente. Este é um exemplo de como obter o destino de conexão do documento em um componente X11.

```c
boxrig_ui_editable_document *document = boxrig_ui_view_editable_document(
    boxrig_x11_terminal_component_view(component));
```

Tanto no GTK 3/4 quanto no Wayland nativo, utiliza-se a `view()` de cada widget ou componente. Ao usar isoladamente os adaptadores de entrada de baixo nível do X11 e do Win32, especifique o destino com `set_editable_document()`. Nos componentes Win32, também é necessária a configuração de `boxrig_win32_terminal_component_set_editable_document_provider(component, true)`.
A exibição do documento e o gerenciamento do cursor da aplicação são de responsabilidade do proprietário do documento. A string publicada não é desenhada automaticamente na tela do terminal.

O estado do texto principal e dos callbacks é de propriedade da aplicação, e a view copia o contexto exposto. O destino da conexão do documento obtido tem a mesma duração que a view. As strings dentro do snapshot são emprestadas e só podem ser referenciadas até que o estado do documento seja atualizado novamente. Para salvar, faça a cópia usando o comprimento. A janela retornada por `get_context()` pode não estar terminada em NUL na posição do comprimento especificado.

O callback de sincronização compara o ID do documento da requisição, a revisão do corpo e o intervalo absoluto de bytes, e realiza a substituição apenas uma vez. Atualiza o corpo antes de retornar `BOXRIG_UI_OK`, adotando a próxima revisão passada e a posição do cursor. Caso retorne falha, não altera o corpo. O estado de espera pelo processamento pode ser retornado com `BOXRIG_UI_BUSY`. Dentro do callback, não se deve aguardar I/O, reentrar no loop de eventos, atualizar a API do documento ou descartar a view.
Quando a exclusão por caractere se referir a parte de um caractere composto, o boxrig ajustará para uma substituição de todo o grafema, incluindo os caracteres a serem mantidos, antes de passá-lo.

Se o conteúdo do documento for alterado no lado da aplicação, avance a revisão e publique novamente. Quando apenas o cursor mudar, os valores a serem atualizados serão apenas cursor e anchor. A revisão do conteúdo do documento permanecerá inalterada. A geração de entrada gerenciada pelo boxrig é separada da revisão do conteúdo do documento e invalida a solicitação do IME antes da troca de documento ou da alteração do cursor. Para cancelar a entrada de forma explícita, use `boxrig_ui_editable_document_invalidate_input()`.
A operação para remover o documento é `clear()`. Antes de liberar o estado do proprietário, remova o registro com `set_apply_handler(document, NULL, NULL)`. Verifique o valor de retorno de cada operação e prossiga também com as tentativas de repetição em espera de processamento a partir do frame/dispach normal.

### Diferença entre fornecimento de contexto e edição

Se for apenas `publish_context()`, ele fornece o contexto e, ao registrar o proprietário de sincronização, é possível receber solicitações de edição do GTK, Wayland e do XIM correspondente. Documentos vazios e seleções vazias também são válidos. Com `capabilities()`, é possível verificar separadamente o contexto, a edição sincronizada e a retransformação de seleção não vazia. Esse valor é uma capacidade do lado do documento e não garante suporte por parte do IME conectado. Se um documento com apenas contexto recusar a exclusão, o GTK, Wayland e o XIM não transferirão os caracteres confirmados subsequentes para o PTY.

O Win32 fornece contexto com `IMR_DOCUMENTFEED` e lida com a retransformação da seleção explícita em solicitações assíncronas existentes. A solicitação é extraída com `take_replacement()`, e o resultado da aplicação ao corpo do texto é retornado uma única vez com `complete_replacement()`. Apenas registrar um proprietário síncrono não faz com que a confirmação normal do IME do Win32 mude para entrada de documento. O caractere de confirmação normal é enviado para o PTY como de costume.

O limite padrão do contexto é de 64 KiB, e o de seleção e substituição é de 4 KiB. Se o limite for ultrapassado no momento da publicação, ocorrerá falha, e o documento anterior será mantido. As janelas enviadas ao Wayland e ao XIM têm no máximo 4000 bytes. Se não for possível reservar uma faixa que contenha tanto o cursor quanto o anchor, a funcionalidade não é suportada. O GTK e o Wayland não enviam contextos que contenham NUL, e o XIM retorna "não suportado" para uma faixa solicitada que contenha NUL ou caracteres que não possam ser representados pela localização. Consulte a [tabela de compatibilidade](../compatibility.md#string-periférica-do-ime-e-edição-síncrona) para as versões de IME verificadas, as restrições à posição de seleção e o comportamento em caso de não suporte.

## Melhorias adicionais

Com isso, o terminal simplificado usando a boxrig UI está pronto. Caracteres, decorações, entrada de teclas, operações do mouse etc. são deixados aos componentes, enquanto o aplicativo conecta a janela pai, o loop de eventos, a comunicação e a alteração de tamanho.

Se você desejar adicionar mais funcionalidades, as seguintes opções estão disponíveis

| Item de melhoria | Direção da implementação |
| :--- | :--- |
| Barra de rolagem | Restaura as configurações do componente para o `BOXRIG_UI_COMPONENT_SCROLLBAR_NATIVE_CHILD` padrão. A largura inicial também inclui a área da barra de rolagem |
| Título da janela ou área de transferência | Usa o `boxrig_x11_host_adapter` no processamento do item host. Especifica o proprietário da janela pai e dos dados selecionados, e configura as operações permitidas |
| Alteração de fonte | Utiliza `boxrig_x11_terminal_component_set_font_specification()`. Se também for permitida a alteração do tamanho do pai, conclua `CONTENT_SIZE` até a alocação real |
| Tratamento do processo filho ao finalizar | Adicione uma diretriz para realizar solicitação de encerramento e coleta de forma gradual, em vez de encerramento forçado |
| Outros sistemas de janelas | Utiliza a boxrig UI para Win32, GTK e Wayland. A conexão entre o modelo de UI e o terminal é comum. Apenas o modo de transmissão de eventos e o método de posicionamento diferem |

Para mais detalhes sobre a API pública, consulte a [cabeçalho comum da boxrig UI](../../../include/boxrig/ui/view.h) e a [cabeçalho do componente X11](../../../include/boxrig/x11/component.h). Uma implementação com mais funcionalidades conectadas está disponível no [exemplo de aplicativo terminal](../../../examples/boxrig_term/).

---

## Apêndice. terminal simples concluído

A versão final deste guia é o [simple_ui_term.c](../../ja/step-by-step/simple_ui_term.c), comum à versão em japonês. O tamanho inicial é de 80 caracteres x 25 linhas, e, se nenhum argumento for especificado, ele inicia o `/bin/sh -i`. Na versão final, para facilitar a testagem do funcionamento, também é possível especificar outro comando como argumento.

A partir da raiz do repositório, é possível compilar e executar com o seguinte

```sh
make -C docs/ja/step-by-step
./docs/ja/step-by-step/simple_ui_term
```

Se quiser testar outro comando, inicie-o da seguinte forma, por exemplo

```sh
./docs/ja/step-by-step/simple_ui_term /bin/sh -c 'printf "Hello boxrig UI!\r\n"; exec /bin/sh -i'
```

O [Makefile](../../ja/step-by-step/Makefile) no mesmo diretório da fonte compila tanto a versão final `simple_core_term` para o core quanto a versão final `simple_ui_term` para a boxrig UI.

---

## Apêndice. Suporte a outras plataformas

### Wayland

No Wayland nativo, o aplicativo gerencia o `wl_display` da conexão, a fila de eventos dedicada e a superfície pai. Quando o contexto de gerenciamento de conexões criado com `boxrig_wayland_context_create()` ficar em READY, cria-se uma superfície filho sob a superfície pai com `boxrig_wayland_terminal_component_create()`.

Após disparar a fila dedicada, chame `boxrig_wayland_context_dispatch()` e sincronize o modelo para avançar o `frame()` do componente. Passe o tamanho, em coordenadas lógicas da surface, para `allocate()`, e o destino de renderização correspondente ao fator de escala será preparado pelo componente. Alterações de posicionamento que exigem um commit pai são recebidas com `take_host_action()`, e, após o commit do pai, a conclusão é comunicada com `complete_parent_commit()`. Enquanto aguarda a liberação do destino de renderização ou o callback de frame, retorna ao aguardo de eventos.

No encerramento, interrompe o registro de espera e o callback, descarta os componentes e o context na ordem, e depois libera a surface pai, a fila e o display. O processamento do terminal e do modelo é comum ao do texto principal. Para exemplos de geração e conexão de espera, consulte [native Wayland](../platforms/wayland.md).

### OpenGL

Ao substituir a função de geração do X11 por `boxrig_x11_opengl_terminal_component_create_child()`, é possível criar uma janela filho a ser exibida com OpenGL. A janela pai, `allocate()`, o encaminhamento de eventos, a sincronização do modelo e `frame()` são comuns ao exemplo do X11. O componente gerencia o contexto de renderização e os recursos de exibição, e, enquanto for necessário aguardar a conclusão da renderização, retorna ao aguardo de eventos. Ao final, o componente é descartado antes da janela pai e do display.

No Wayland, existe `boxrig_wayland_opengl_terminal_component_create()`, e no Win32, existe `boxrig_win32_opengl_terminal_component_create_child()`. Utilize o pai, o posicionamento, o tratamento de eventos e a ordem de descarte de cada ambiente. Para fins de renderização em buffers de quadros (FBO) ou texturas de propriedade do aplicativo, consulte a descrição abaixo do renderizador isolado e o [modo de renderização](../renderers.md#preparar-o-destino-de-renderização-do-opengl).

### Verificar a conexão OpenGL do GTK 3/4

É possível compilar o driver mínimo para exibir um terminal na GtkGLArea para cada versão do GTK. O driver atual exibe um conteúdo de terminal fixo, verifica os pixels e o diagnóstico e, em seguida, encerra.

```sh
make gtk3-gl-driver gtk4-gl-driver
./build/tests/gtk3_gl_driver require none /tmp/gtk3-terminal.png
./build/tests/gtk4_gl_driver require none /tmp/gtk4-terminal.png
```

O primeiro argumento é escolhido entre `cairo`, `prefer` e `require`. Cada um corresponde a Cairo fixo, OpenGL preferencial e OpenGL obrigatório. O `none` como segundo argumento representa o funcionamento normal. Com `context`, injeta-se o fracasso na criação do contexto. Com `capability`, injeta-se a falta das funções GL necessárias. `prefer` verifica que a exibição seja feita com Cairo, e `require` verifica que o diagnóstico seja retornado sem concluir a renderização.
Estes são os argumentos do driver de verificação.

Nos widgets públicos do GTK 3/4, a `render_policy` é definida antes da geração. O valor padrão é fixo em Cairo. O exemplo a seguir dá prioridade ao GL e, se este não estiver disponível, volta para Cairo.

```c
boxrig_gtk3_terminal_widget_config config =
    boxrig_gtk3_terminal_widget_config_default();
config.render_policy = BOXRIG_GTK_RENDER_OPENGL_PREFERRED;
boxrig_gtk_render_state state;
BoxrigGtk3TerminalWidget *widget = NULL;
boxrig_ui_status status = boxrig_gtk3_terminal_widget_create_with_render_state(
    model, &config, &widget, &state);
```

Como os preparativos para o GL avançam durante o realize pelo GTK e a renderização, o `active_backend` imediatamente após a geração é `NONE`. Chame `frame()` como de costume e devolva o controle ao loop de eventos do GTK. O caminho após a exibição e o motivo do erro podem ser obtidos com `boxrig_gtk3_terminal_widget_get_render_state()`. Se o GL não puder ser usado devido a uma diretriz obrigatória e não houver caminho de renderização anterior que permita continuar, `frame()` falhará.
Mesmo que se retorne ao Cairo devido à política de prioridade, o diagnóstico do GL permanecerá. No GTK 4, substitua `gtk3` por `gtk4` e `Gtk3` por `Gtk4` no mesmo exemplo.

Nos exemplos de ambas as versões, é possível fazer a seleção da seguinte forma ao iniciar.

```sh
make boxrig-term-gtk3 boxrig-term-gtk4
./build/boxrig_term/gtk3/boxrig_term --renderer=cairo
./build/boxrig_term/gtk3/boxrig_term --renderer=auto
./build/boxrig_term/gtk3/boxrig_term --renderer=opengl
./build/boxrig_term/gtk4/boxrig_term --renderer=opengl
```

`auto` prioriza OpenGL, `opengl` exige OpenGL. O caminho real de exibição e o diagnóstico são registrados na saída padrão. Ao iniciar o exemplo com `BOXRIG_RENDERER_DEMO=1`, é possível alternar também durante a execução. `Ctrl+Shift+F6` fixa no Cairo, `Ctrl+Shift+F7` prioriza OpenGL, `Ctrl+Shift+F8` exige OpenGL.
Durante a troca, exibe `render-pending=1` e, após a conclusão, exibe `render-pending=0`, mantendo a sessão do terminal.

Durante a execução, faça a alteração com `set_render_policy()`. Chame-a a partir do thread de propriedade do GTK, fora de `frame()` e do processo de renderização do GTK.

```c
status = boxrig_gtk3_terminal_widget_set_render_policy(
    widget, BOXRIG_GTK_RENDER_OPENGL_PREFERRED);
```

Ao aceitar um requisito, `pending` torna-se true. Quando a renderização de toda a área do destino for concluída, torna-se false. Mesmo em espera, continue chamando `frame()` e processando os eventos do GTK. `active_backend` só é atualizado após a renderização do destino ter sido bem-sucedida. Caso a preparação falhe, mantenha o caminho anterior a partir do qual é possível continuar e registre o erro em `status` e `reason`. O mesmo tratamento é aplicado à mudança de GL para Cairo.
Ao selecionar novamente uma política GL falha, será tentada a inicialização. Não haverá nova tentativa automaticamente no processamento normal de quadros. Ao alterar apenas o modo de renderização, o modelo do terminal, a view, a posição do histórico de rolagem, a seleção, a síntese do IME e as dimensões efetivas da célula serão mantidos.

A renderização em GL requer OpenGL ES 3.0 ou superior, ou OpenGL 3.3 core para desktop ou superior. No GTK 3, é solicitado ES com prioridade. Se não estiver disponível, tenta-se o GL para desktop. A API real também depende do [contexto compartilhado do GDK](https://gitlab.gnome.org/GNOME/gtk/-/blob/3.24.41/gdk/x11/gdkglcontext-x11.c). O destino de renderização pode usar RGBA com 8 bits cada, sRGB8 alpha8 ou RGB8 opaco, mas não é permitido o uso de múltiplas amostras. O caminho opaco do GTK 3 é RGB8 sem alpha. Para exibição com transparência, é necessário um destino de renderização com alpha.
A política de requisitos e o caminho efetivo são distinguidos pelas [configurações de renderização comuns do GTK](../../../include/boxrig/gtk/rendering.h). No GTK 4, [ambas as APIs são permitidas em GtkGLArea](https://docs.gtk.org/gtk4/method.GLArea.set_allowed_apis.html), e o GTK seleciona a API de acordo com o ambiente de execução. A API do contexto GL verificada por último pode ser identificada pelo `is_gles` do estado de renderização, e o `graphics-api` do exemplo exibe `OpenGL` ou `OpenGL ES`. O GTK gerencia o contexto GL e a composição final, e o boxrig desenha o terminal no destino de renderização alugado.
O usuário deve manipular os widgets em um thread de propriedade do GTK e manter o modelo do terminal ativo até que o widget seja descartado. Os recursos GL possuídos pelo widget são liberados por meio de switch ou unrealize, e, na nova exibição, são reconstruídos a partir do conteúdo do terminal. O usuário não precisa descartar o contexto GL ou o destino de renderização do GTK, nem trocar manualmente o buffer. O `GSK_RENDERER` do GTK 4 é a configuração do método de composição do próprio GTK. O método de renderização do boxrig é escolhido por meio de `render_policy`.
Mesmo que as texturas do lado do GTK sejam substituídas, as partes inalteradas do terminal são transferidas a partir do buffer de retenção do boxrig.

A integração do OpenGL à biblioteca GTK tem `GTK_OPENGL=1` como padrão. Resultados exclusivos para Cairo podem ser criados com `make GTK_OPENGL=0 install-gtk3 install-gtk4 PREFIX=...`. Mesmo nessa configuração, a API de diretriz de renderização está disponível. Em modo GL prioritário, há retorno para Cairo, e a geração com GL obrigatório resulta em `UNAVAILABLE`. O motivo do diagnóstico é `NOT_BUILT`. Além das dependências do próprio GTK, não são exigidos os headers de GL do boxrig nem a libepoxy.
Em configurações compatíveis com OpenGL, o libepoxy é necessário durante o link estático. A restauração do Cairo em tempo de execução não garante o início do programa caso a biblioteca alvo de link não esteja presente.

### Win32 (GDI)

A `boxrig_win32_terminal_component_create_child()` cria uma janela filho sob o `HWND` de uma janela pai existente. O aplicativo deve preparar o pai e o loop de mensagens, e prosseguir com `pretranslate_message()`, a sincronização do modelo e `frame()`. A área do cliente deve ser passada para `allocate()`, e a grade finalizada deve ser refletida no terminal e no PTY.

Se não houver processamento adicional, aguarda notificações de mensagens e comunicação. Após cancelar o registro de espera e a entrada, descarta os componentes no thread de UI criado e libera os recursos do modelo, do terminal e do pai. Consulte [Win32](../platforms/win32.md) para exemplos de geração e para o tratamento da conclusão da renderização.

### Direct3D 11

A função `boxrig_win32_d3d11_terminal_component_create_child()` retorna um componente comum ao Win32 padrão e gerencia a exibição na GPU da janela filho. A entrada, `allocate()`, a sincronização do modelo e `frame()` são as mesmas do Win32 padrão. Aguarda-se `activity_handle()` junto com as mensagens e, após a notificação, o término da renderização é tratado com `dispatch_activity()`. A geração, a renderização e a destrução são realizadas no thread de UI criado, e o pai e o modelo são mantidos até a destruição do componente.

Quando for necessário composar em uma texture de propriedade do aplicativo, use o renderizador Direct3D 11 e gerencie o device, o destino de renderização e a aceitação ou cancelamento do resultado da renderização. Para as conexões por uso, consulte o [Componente Direct3D 11](../d3d11-component.md) e o [Renderizador Direct3D 11](../d3d11-renderer.md).

---

## Apêndice. Uso do renderizador

O componente lida de forma integrada com o posicionamento na janela, a entrada, a fonte, o destino de renderização e a conclusão da exibição. Quando o terminal for composado em um FBO ou texture de propriedade do aplicativo, utiliza-se o renderizador isoladamente.

Ao usar o renderizador de forma independente, o aplicativo cria o destino de renderização, sincroniza o layout da visualização da UI, prepara os quadros, aceita ou descarta o resultado e gerencia o ciclo de vida dos recursos. O renderizador não exibe o conteúdo na janela, troca buffers, lê os pixels de volta nem aguarda a conclusão das operações.

Para exemplos de renderização em um FBO do OpenGL e de renderização em uma texture do Direct3D 11, consulte o [modo de renderização](../renderers.md) para o processamento de quadros comum.
