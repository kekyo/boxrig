# Implementar uma aplicação de terminal simples (core)

[English](../../en/step-by-step/step-by-step-core.md) · [日本語](../../ja/step-by-step/step-by-step-core.md)

A biblioteca boxrig core realiza a análise e a interpretação de sequências de bytes, necessárias ao implementar um aplicativo de terminal. O boxrig possui, como biblioteca de nível superior, o boxrig UI. A seguir, são mostradas brevemente as diferenças

- boxrig core é uma biblioteca que realiza a análise e a interpretação de sequências de bytes. É extremamente neutra e não possui dependências externas. Devido a esse alto grau de independência, ela pode ser reutilizada também em dispositivos e ambientes que não são suportados por padrão pelo boxrig. No entanto, ela não realiza de forma alguma operações em dispositivos de exibição ou entradas específicos, nem em textos que são processados ou transmitidos. Tais operações precisam ser implementadas pelo usuário.
- boxrig UI é uma biblioteca reutilizável que utiliza o boxrig core para realizar renderização e recebimento de entrada por meio de dispositivos de entrada e saída específicos. Uma API que permite controlar widgets X11 e controles Win32 com uma implementação mínima foi disponibilizada, e ela foi projetada para ser facilmente incorporada ao seu aplicativo.

Este guia é um material de aprendizagem para implementar, de forma gradual, uma aplicação de terminal que funcione em um ambiente X11 a partir da API pública do boxrig core. Como mostrado acima, ao usar o boxrig core diretamente, são necessárias operações de nível muito baixo, portanto ele não é adequado para desenvolvedores comuns. Se você deseja adicionar funcionalidades de terminal a uma aplicação, recomendamos que consulte primeiro o [guia para o boxrig UI](./step-by-step-ui.md).

O público-alvo são desenvolvedores que compreendem a linguagem C (C99).

Doravante, a menos que seja necessário fazer uma distinção especial, o boxrig core será simplesmente denominado "boxrig".

---

## Fundamentos do boxrig e fluxo de dados geral

O boxrig é gerenciado por uma estrutura opaca chamada `boxrig_terminal`. Ela é criada por `boxrig_terminal_create()` e associada ao gerenciamento do processamento do terminal.

Na função `boxrig_terminal_feed()`, ao inserir os dados recebidos (por exemplo, a saída padrão de um processo filho), eles são processados e são retornados os seguintes múltiplos resultados

| Tipo de resultado | Conteúdo |
| :--- | :--- |
| Célula ou área dirty | São dados relacionados à renderização de caracteres. Uma célula representa uma área correspondente a um único caractere da área de exibição, e nela são indicados o código e os atributos do caractere. A área dirty indica o intervalo cuja exibição foi invalidada e para o qual se determinou que é necessária uma nova renderização. |
| Item de host | São dados relacionados às funcionalidades a serem executadas no terminal. Por exemplo, correspondem ao conteúdo de códigos especiais ou sequências de escape, e constituem instruções que geram efeitos especiais no terminal. |
| Dados de saída | São outros dados que não foram interpretados. Tipicamente, são enviados para a entrada padrão de um processo filho e tratados como informações de entrada de tecla válida. Aplica-se a strings de texto como "ABC", sem efeitos especiais |

Além disso, também é necessário inserir os dados a serem enviados (dados de interação). Isso é feito por meio de funções como `boxrig_terminal_send_*()`, que são utilizadas para o processamento de renderização correspondente a entradas de teclado etc., bem como para a geração de dados de saída.

Pode parecer que os dados de envio bastariam ser enviados diretamente ao destino, mas, como algumas sequências de escape precisam interpretar os dados de envio e reagir a eles, ou precisam retornar parte dos dados de envio como dados de saída, os dados de envio também precisam obrigatoriamente passar pelo boxrig.

A seguir, é apresentado um diagrama esquemático simples

```mermaid
flowchart LR
    received["Processo filho<br/>Saída padrão"] --> receiver[boxrig]
    receiver["Dados recebidos<br/>Você implementa"] -->|"boxrig_terminal_feed()"| core[boxrig]
    input["Teclado do X11<br/>Você implementa"] -->|"boxrig_terminal_send_key()"| core
    core -->|"Células ou regiões a redesenhar"| renderer["Código do renderizador<br/>Você implementa"]
    renderer --> window["Janela X11"]
    core -->|"Eventos e solicitações ao host"| control["Controle do terminal<br/>Você implementa"]
    core -->|"Dados de saída"| sender["Envio de dados<br/>Você implementa"]
    sender --> target["Processo filho<br/>Entrada padrão"]
```

### Parte central do processamento de inserção de dados

Primeiramente, explicaremos como inserir dados no boxrig. A seguir está a declaração de `boxrig_terminal_feed()`

```c
boxrig_status boxrig_terminal_feed(
    boxrig_terminal *terminal,
    const uint8_t *bytes,
    size_t length,
    size_t *consumed_out);
```

- `bytes` e `length` indicam os dados de entrada que devem ser fornecidos. `boxrig_terminal_feed()` é síncrono. A entrada pode ser dividida em qualquer limite de byte. Se o valor de retorno for `BOXRIG_STATUS_WOULD_BLOCK`, será necessário tentar novamente os mesmos bytes a partir da posição não consumida apontada por `consumed_out` na próxima chamada.

> O boxrig precisa lidar simultaneamente com dados recebidos (saída padrão de um processo filho), dados de interação (entrada de teclas etc.) e dados enviados (entrada padrão de um processo filho). Portanto, tenha o cuidado de não confundir esses elementos.

A inserção de dados de interação é feita usando funções como `boxrig_terminal_send_*()`. A seguir está `boxrig_terminal_send_key()`, utilizada para inserir dados de entrada de teclado

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

Aqui ainda não discutiremos os detalhes, mas, quando ocorrer uma interação com o usuário, ao chamar uma função como esta, será possível enviar dados relacionados à interação para o boxrig.

### Interpretar a saída do boxrig

O boxrig não notifica os resultados do processamento por meio de callbacks. Após inserir os dados, obtém o tipo de resultado necessário de cada função.

Normalmente, o terminal realiza a renderização no sistema de janelas, mas as informações dos caracteres a serem renderizados podem ser obtidas a partir de "células".

Pode-se considerar que o terminal é preenchido por células com base no número de linhas e no número de caracteres. Por exemplo, no caso de um terminal de 80 caracteres x 25 linhas, há 2000 células, e cada uma delas possui dados de caracteres e de suas decorações.

Se a renderização for feita com base nas informações das células, pode-se considerar um método simples de obter todas as informações desses grupos de células e realizar a renderização com base nelas. A `boxrig_terminal_get_cell()` pode implementar facilmente algo assim

```c
boxrig_cell_view cell;
const boxrig_status status =
    boxrig_terminal_get_cell(terminal, row, column, &cell);
```

Com `row` e `column`, é possível consultar as informações da célula na posição especificada. A `boxrig_cell_view` obtida contém a string UTF-8 a ser exibida, a largura da célula, a cor, os adornos, entre outros. Esses dados são uma visualização somente de leitura de propriedade do boxrig e permanecem válidos até que o estado do `terminal` seja alterado em seguida. A `boxrig_cell_view` é uma estrutura como a seguinte (parte omitida)

```c
typedef struct boxrig_cell_view {
    /** Length-delimited UTF-8 extended grapheme cluster. */
    const char *text;
    /** Number of bytes in text. */
    size_t text_length;
    /** Logical foreground color. */
    boxrig_color foreground;
    /** Logical background color. */
    boxrig_color background;
} boxrig_cell_view;
```

Também há diversas outras informações de atributos, mas basta entender que informações desse tipo são armazenadas na célula. Em outras palavras, ao obter as informações de cada célula de 80 caracteres por 25 linhas e, ao mesmo tempo, desenhar caracteres na tela de renderização do X11, é possível exibir a tela do terminal.

> Se você usar as informações da área dirty, poderá realizar a renderização de forma mais eficiente, mas aqui ainda não abordaremos a área dirty. Além disso, também ainda não abordaremos os dados de saída (os dados que devem ser enviados ao processo filho).

## Implementação da primeira versão

Você está pronto para usar o boxrig. A primeira versão consiste em renderizar e exibir na terminal a string especificada "Hello boxrig!".

Esta é uma implementação de uma aplicação X11 muito simples, que nem inicia um processo filho, nem realiza envio ou recebimento, e que também não aceita qualquer tipo de interação. Porém, com isso você provavelmente conseguirá compreender o fluxo geral.

Salve o código a seguir como `simple_core_term.c`.

```c
/* The guide uses the public boundary and no private boxrig headers. */
#include "boxrig/terminal.h"

#include <X11/Xlib.h>
#include <X11/Xutil.h>

#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>

/* Draws every cell in the fixed-size terminal. */
static int draw_terminal(
    Display *display,
    Window window,
    GC graphics,
    XFontStruct *font,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height,
    size_t rows,
    size_t columns)
{
    size_t row;
    size_t column;

    XClearWindow(display, window);
    XSetForeground(display, graphics, BlackPixel(display, DefaultScreen(display)));

    /* Search all cells */
    for (row = 0; row < rows; row++) {
        for (column = 0; column < columns; column++) {
            boxrig_cell_view cell;
            char glyph;

            /* Finish using this view before any terminal mutation occurs. */
            if (boxrig_terminal_get_cell(
                    terminal,
                    row,
                    column,
                    &cell) != BOXRIG_STATUS_OK) {
                return -1;
            }

            /* The first example contains only one-byte ASCII cells. */
            if (cell.text_length != 1) {
                continue;
            }
            glyph = cell.text[0];
            XDrawString(
                display,
                window,
                graphics,
                (int)(column * cell_width),
                (int)(row * cell_height) + font->ascent,
                &glyph,
                1);
        }
    }
    XFlush(display);
    return 0;
}

int main(void)
{
    /* No control sequence is needed to create the first visible cells. */
    static const uint8_t message[] = "Hello boxrig!";

    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    Display *display = NULL;
    int screen = 0;
    Window window = None;
    XFontStruct *font = NULL;
    GC graphics = NULL;
    Atom delete_window = None;
    unsigned int cell_width;
    unsigned int cell_height;
    size_t consumed = 0;
    bool running = true;
    int result = 1;

    /* X11 resources remain owned by this frontend, never by boxrig. */
    display = XOpenDisplay(NULL);
    if (display == NULL) {
        fprintf(stderr, "hello-boxrig: could not open X display\n");
        goto cleanup;
    }
    screen = DefaultScreen(display);
    font = XLoadQueryFont(display, "fixed");
    if (font == NULL || font->max_bounds.width <= 0 ||
        font->ascent <= 0 || font->descent < 0) {
        fprintf(stderr, "hello-boxrig: fixed font is unavailable\n");
        goto cleanup;
    }
    cell_width = (unsigned int)font->max_bounds.width;
    cell_height = (unsigned int)(font->ascent + font->descent);

    /* Configure the model before creating the matching pixel-sized window. */
    config.rows = 25;
    config.columns = 80;

    /* feed() is synchronous and reports exactly how many bytes it consumed. */
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_terminal_feed(
            terminal,
            message,
            sizeof(message) - 1,
            &consumed) != BOXRIG_STATUS_OK ||
        consumed != sizeof(message) - 1) {
        fprintf(stderr, "hello-boxrig: could not build terminal cells\n");
        goto cleanup;
    }

    /* One fixed-font character cell maps to one terminal grid cell. */
    window = XCreateSimpleWindow(
        display,
        RootWindow(display, screen),
        0,
        0,
        (unsigned int)config.columns * cell_width,
        (unsigned int)config.rows * cell_height,
        0,
        BlackPixel(display, screen),
        WhitePixel(display, screen));
    if (window == None) {
        goto cleanup;
    }
    graphics = XCreateGC(display, window, 0, NULL);
    if (graphics == NULL) {
        goto cleanup;
    }
    XSetFont(display, graphics, font->fid);
    XSelectInput(display, window, ExposureMask);
    delete_window = XInternAtom(display, "WM_DELETE_WINDOW", False);
    if (delete_window == None ||
        XSetWMProtocols(display, window, &delete_window, 1) == 0) {
        goto cleanup;
    }
    XStoreName(display, window, "boxrig core guide: step 1");
    XMapWindow(display, window);

    /* This first event loop only redraws exposure and handles window close. */
    while (running) {
        XEvent event;

        XNextEvent(display, &event);
        if (event.type == Expose && event.xexpose.count == 0) {
            if (draw_terminal(
                    display,
                    window,
                    graphics,
                    font,
                    terminal,
                    cell_width,
                    cell_height,
                    config.rows,
                    config.columns) == -1) {
                goto cleanup;
            }
        } else if (event.type == ClientMessage &&
                   (Atom)event.xclient.data.l[0] == delete_window) {
            running = false;
        }
    }
    result = 0;

cleanup:
    /* No cell view survives here; release each owned resource exactly once. */
    if (display != NULL && graphics != NULL) {
        XFreeGC(display, graphics);
    }
    if (display != NULL && window != None) {
        XDestroyWindow(display, window);
    }
    if (display != NULL && font != NULL) {
        XFreeFont(display, font);
    }
    if (display != NULL) {
        XCloseDisplay(display);
    }
    boxrig_terminal_destroy(terminal);
    return result;
}
```

> O fato de o código acima, em particular `boxrig_terminal_feed()`, ser chamado apenas uma vez é uma implementação muito estranha. Considerando um terminal real, é necessário inserir repetidamente, por meio de `boxrig_terminal_feed()`, os dados de saída de processos filhos consecutivos, bem como as entradas de teclado do usuário. Como este é o primeiro exemplo de implementação deste guia, observe que ele foi extremamente simplificado.

> Além disso, observe que muitas das funcionalidades que se espera de um terminal estão sendo praticamente ignoradas. Por exemplo, você pode ter percebido que, nesse estado, não é possível suportar a exibição multilíngue, nem acompanhar o tamanho da janela, entre outras coisas.

Para compilar, são necessárias uma referência a `boxrig/terminal.h` e um link para `libboxrig.a`. A seguir, é apresentado um exemplo simples de Makefile

```makefile
CC ?= cc
# This default matches build/core-guide below the repository root.
BOXRIG_ROOT ?= ../..
# Only the public boxrig include directory and X11 headers are visible.
CPPFLAGS += -I$(BOXRIG_ROOT)/include $(shell pkg-config --cflags x11)
CFLAGS ?= -O2 -g
# Keep every checkpoint valid portable C99 with strict diagnostics.
CFLAGS += -std=c99 -Wall -Wextra -Wpedantic -Werror
LDLIBS += $(shell pkg-config --libs x11)
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig.a

.PHONY: all clean

all: hello-boxrig

# Reuse the repository's normal core archive target.
$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) build/libboxrig.a

hello-boxrig: main.c $(LIBBOXRIG)
	$(CC) $(CPPFLAGS) $(CFLAGS) $< $(LIBBOXRIG) $(LDLIBS) -o $@

clean:
	rm -f hello-boxrig
```

## Renderizar células de forma eficiente

Na primeira versão, o programa percorria todas as células e desenhava cada uma delas na tela do terminal.

Isso é suficientemente adequado como método de exibição para um terminal, mas, mesmo que apenas um único caractere no terminal seja alterado, em um layout de 80 colunas e 25 linhas serão renderizadas 2000 células a cada vez, o que aumenta a carga de renderização. Como no uso típico de um terminal se presume que cada caractere digitado pelo usuário seja refletido na exibição a cada instante, a experiência de digitação acaba sendo muito ruim.

Normalmente, bastaria realizar a renderização apenas das células que sofreram alterações. O boxrig dispõe de um método para listar apenas as células que sofreram alterações, e ao utilizá-lo é possível reduzir significativamente o custo.

Em vez de enumerar todas as células com `boxrig_terminal_get_cell()`, calcula a área inválida usando `boxrig_terminal_take_dirty()`, que enumera a área suja.

```c
boxrig_dirty dirty;

while (boxrig_terminal_take_dirty(terminal, &dirty)) {
    // Calculate the invalid region
    const size_t end = dirty.column + dirty.column_count;
    size_t column;

    for (column = dirty.column; column < end; column++) {
        boxrig_cell_view cell;

        if (boxrig_terminal_get_cell(
                terminal, dirty.row, column, &cell) == BOXRIG_STATUS_OK) {
            // Render the cell here.
        }
    }
}
```

A função `boxrig_terminal_take_dirty()` remove a área dirty obtida da fila. Portanto, o renderizador realiza a renderização do intervalo retornado e, em seguida, obtém a próxima área dirty.

Exibimos uma implementação aprimorada da seção de renderização

```c
/* Draws only the cells in changed row intervals. */
static int draw_terminal(
    Display *display,
    Window window,
    GC graphics,
    XFontStruct *font,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height)
{
    boxrig_dirty dirty;

    XSetForeground(display, graphics, BlackPixel(display, DefaultScreen(display)));

    while (boxrig_terminal_take_dirty(terminal, &dirty)) {
        const size_t end = dirty.column + dirty.column_count;
        size_t column;

        for (column = dirty.column; column < end; column++) {
            boxrig_cell_view cell;
            char glyph;
            const int x = (int)(column * cell_width);
            const int y = (int)(dirty.row * cell_height);

            /* Finish using this view before the next dirty is consumed. */
            if (boxrig_terminal_get_cell(
                    terminal,
                    dirty.row,
                    column,
                    &cell) != BOXRIG_STATUS_OK) {
                /* Restore redraw work if drawing cannot be completed. */
                boxrig_terminal_invalidate(terminal);
                return -1;
            }

            /* Clear old glyphs even when the updated cell is empty. */
            XClearArea(display, window, x, y, cell_width, cell_height, False);

            /* This version still supports only one-byte ASCII cells. */
            if (cell.text_length != 1) {
                continue;
            }
            glyph = cell.text[0];
            XDrawString(
                display,
                window,
                graphics,
                x,
                y + font->ascent,
                &glyph,
                1);
        }
    }
    XFlush(display);
    return 0;
}
```

Substituímos `XClearWindow()`, que apagava a tela inteira, por `XClearArea()`, que apaga apenas a célula-alvo. Ao apagar o plano de fundo também das células cujo texto foi removido, evitamos que o texto anterior permaneça na tela. Se o último argumento for `False`, nenhum evento Expose adicional será gerado por esse apagamento. Para mais detalhes, consulte [Clearing Areas na Referência do Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Como esta função obtém linhas e colunas da área dirty, os argumentos `rows` e `columns` tornaram-se desnecessários. Substitua também o processamento de Expose do primeiro exemplo de implementação da seguinte forma

```c
if (event.type == Expose && event.xexpose.count == 0) {
    /* Expose requires repainting even when terminal cells have not changed. */
    boxrig_terminal_invalidate(terminal);
    if (draw_terminal(
            display,
            window,
            graphics,
            font,
            terminal,
            cell_width,
            cell_height) == -1) {
        goto cleanup;
    }
}
```

O Expose é uma solicitação para redesenhar o conteúdo de uma janela e não indica que o conteúdo de uma célula foi alterado. Nesse caso, use `boxrig_terminal_invalidate()` para tornar todas as células alvo de redesenho. Caso contrário, após inserir os dados, chame `draw_terminal()` para renderizar apenas as células alteradas.

## Inserção de dados de interação

Com isso, foi possível implementar o processamento básico de renderização do terminal. Em seguida, vem o processamento de envio de informações, de acordo com a interação do usuário, para o boxrig.

> Atualmente, estamos processando "Hello boxrig!" como uma saída padrão simulada proveniente de um processo filho, mas, da mesma forma, é necessário implementar de forma simulada a operação de enviar dados para a entrada padrão desse processo filho. Deixando a implementação para o próximo capítulo, primeiro implementaremos a parte que envia as entradas de teclado do usuário para o boxrig.

Como exemplo de dados de interação, mostra-se `boxrig_terminal_send_key()`. Esta função deve ser chamada quando ocorrerem dados de entrada de tecla

```c
boxrig_status boxrig_terminal_send_key(
    boxrig_terminal *terminal,
    const boxrig_key_event *event);
```

`boxrig_key_event` é uma estrutura que compõe as informações dos dados de entrada de tecla. Por exemplo, é gerada da seguinte forma

```c
//  Preparação dos dados de entrada de teclado (Ctrl+C)
boxrig_key_event event = {
    .key = BOXRIG_KEY_NONE,                 // Tecla geral
    .codepoint = 'c',
    .shifted_codepoint = 'C',
    .base_layout_codepoint = 'c',
    .action = BOXRIG_KEY_PRESS,             // Tecla pressionada
    .modifiers = BOXRIG_MODIFIER_CONTROL,   // Tecla Ctrl
    .text = "\x03",                         // Chave como string.
    .text_length = 1,
};

// Inserir dados de entrada de teclado
const boxrig_status status =
    boxrig_terminal_send_key(terminal, &event);
```

`boxrig_key_event` não contém apenas dados de caracteres ASCII simples, mas também informações adicionais, como teclas modificadoras. Isso permite que o boxrig determine com precisão o estado do teclado operado pelo usuário.

Da mesma forma, as outras funções `boxrig_terminal_send_*()` também transmitem informações detalhadas sobre diversas interações do usuário ao boxrig, sendo utilizadas como gatilho para implementar o funcionamento do terminal. Em outras palavras, algumas dessas funções podem ser usadas de forma seletiva, e os recursos correspondentes às funções que não são chamadas não são refletidos no terminal.

Por exemplo, `boxrig_terminal_send_mouse()` implementa a interação por meio de operações do mouse, mas se essa função não for chamada com operações do mouse, o terminal não responderá a essas operações.

A seguir, o sistema reconhece a entrada de teclas do usuário, chama `boxrig_terminal_send_key()` e notifica o boxrig com os dados de interação de entrada de teclas.

Primeiro, adicione os seguintes cabeçalhos e funções antes de `main()`. Aqui, trataremos do arranjo básico de teclado para entrada de caracteres ASCII

```c
#include <X11/keysym.h>

/* Converts an X11 key press to one portable terminal input event. */
static boxrig_status send_key_press(
    boxrig_terminal *terminal,
    XKeyEvent *xevent)
{
    char text[32];
    KeySym keysym = NoSymbol;
    const int length = XLookupString(
        xevent, text, (int)sizeof(text), &keysym, NULL);
    boxrig_key_event event = {0};

    event.action = BOXRIG_KEY_PRESS;
    if (xevent->state & ShiftMask) {
        event.modifiers |= BOXRIG_MODIFIER_SHIFT;
    }
    if (xevent->state & ControlMask) {
        event.modifiers |= BOXRIG_MODIFIER_CONTROL;
    }
    /* This example assumes that Mod1 is assigned to Alt. */
    if (xevent->state & Mod1Mask) {
        event.modifiers |= BOXRIG_MODIFIER_ALT;
    }
    if (xevent->state & LockMask) {
        event.modifiers |= BOXRIG_MODIFIER_CAPS_LOCK;
    }

    switch (keysym) {
    case XK_Return:    event.key = BOXRIG_KEY_ENTER; break;
    case XK_BackSpace: event.key = BOXRIG_KEY_BACKSPACE; break;
    case XK_Tab:
    case XK_ISO_Left_Tab: event.key = BOXRIG_KEY_TAB; break;
    case XK_Escape:    event.key = BOXRIG_KEY_ESCAPE; break;
    case XK_Left:     event.key = BOXRIG_KEY_LEFT; break;
    case XK_Right:    event.key = BOXRIG_KEY_RIGHT; break;
    case XK_Up:       event.key = BOXRIG_KEY_UP; break;
    case XK_Down:     event.key = BOXRIG_KEY_DOWN; break;
    default: {
        const KeySym unshifted = XLookupKeysym(xevent, 0);
        const KeySym shifted = XLookupKeysym(xevent, 1);
        int index;

        /* Latin-1 bytes outside ASCII are not valid standalone UTF-8. */
        for (index = 0; index < length; index++) {
            if ((unsigned char)text[index] > 0x7f) {
                return BOXRIG_STATUS_OK;
            }
        }
        if (unshifted < 0x20 || unshifted > 0x7e) {
            return BOXRIG_STATUS_OK;
        }
        event.key = BOXRIG_KEY_NONE;
        event.codepoint = (uint32_t)unshifted;
        if (shifted >= 0x20 && shifted <= 0x7e) {
            event.shifted_codepoint = (uint32_t)shifted;
        }
        /* Keep the native text, including Control-generated ASCII bytes. */
        event.text = text;
        event.text_length = (size_t)length;
        break;
    }
    }

    /* The stack-owned text remains valid for this synchronous call. */
    return boxrig_terminal_send_key(terminal, &event);
}
```

As teclas de caractere comuns são representadas por `BOXRIG_KEY_NONE` e pelas informações do caractere, enquanto para Enter e as teclas de seta especifica-se o valor correspondente a `key`. No caso de Ctrl+C, o `codepoint` é `'c'` antes da conversão para o código de controle. O `text` armazena a string retornada pelo X11, e o boxrig gera os dados de envio junto com as informações dos modificadores. Como não há informações sobre o array de referência, `base_layout_codepoint` permanece com o valor inicial 0.

Como a `XLookupString()` retorna uma string Latin-1, neste exemplo ela não aceita caracteres que não sejam ASCII. Além disso, a atribuição de modificadores presume Shift, Control, Caps Lock e Alt atribuído a Mod1. Para mais detalhes, consulte [“Using Keyboard Utility Functions” e “Using Latin-1 Keyboard Event Functions” na Referência do Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Em seguida, substituiremos o `XSelectInput()` em `main()` para também receber eventos de tecla pressionada

```c
XSelectInput(display, window, ExposureMask | KeyPressMask);
```

No loop de eventos, adicione o seguinte processamento como `else if` após o processamento de Expose. O processamento de encerramento com base na ClientMessage original será realizado em seguida

```c
else if (event.type == KeyPress) {
    const boxrig_status status =
        send_key_press(terminal, &event.xkey);

    if (status != BOXRIG_STATUS_OK) {
        fprintf(stderr, "hello-boxrig: could not send key (%d)\n", (int)status);
        goto cleanup;
    }
} else if (event.type == MappingNotify) {
    /* Keep Xlib's cached keymap up to date. */
    XRefreshKeyboardMapping(&event.xmapping);
}
```

Até aqui, os dados gerados a partir da entrada de teclas são acumulados na fila de saída do boxrig. Como o boxrig não faz o eco automático, apenas com este código os caracteres das teclas digitadas não são exibidos no terminal.

Quando a fila de saída ficar cheia, `BOXRIG_STATUS_WOULD_BLOCK` será retornado, e o exemplo desta etapa exibirá um erro e terminará.

## Envio de dados de saída

Como no capítulo anterior você passou a conseguir enviar entrada de teclado para o boxrig, o boxrig agora pode preparar os dados de saída que devem ser transmitidos.

Os dados de saída são consultados como uma sequência contínua de bytes por meio de `boxrig_terminal_output_peek()`

```c
const uint8_t *bytes;
const size_t length = boxrig_terminal_output_peek(terminal, &bytes);

if (length != 0) {
    // Send bytes[0] through bytes[length - 1] to the terminal client.
}
```

`bytes` é de propriedade do boxrig e só é válido até que o estado do `terminal` seja alterado em seguida. Ao passar para `boxrig_terminal_output_consume()` o número de bytes recebidos pelo destino, esses bytes são removidos da fila na mesma proporção

```c
const boxrig_status status =
    boxrig_terminal_output_consume(terminal, sent_length);
```

Caso não seja possível enviar tudo de uma só vez, apenas os bytes que realmente puderam ser enviados serão removidos, e o restante será enviado na próxima oportunidade. Com esse mecanismo, os dados gerados a partir da entrada de teclas e os dados de resposta às sequências de escape podem ser enviados na ordem em que foram gerados.

Aqui, como ainda não iniciamos nem gerenciamos um processo filho real, faremos com que os dados a serem enviados sejam simplesmente exibidos na saída padrão (deste aplicativo), para que o funcionamento possa ser verificado

```c
#include <errno.h>
#include <unistd.h>

/* Writes queued bytes unchanged to the application's standard output. */
static int flush_terminal_output(boxrig_terminal *terminal)
{
    for (;;) {
        const uint8_t *bytes;
        const size_t length = boxrig_terminal_output_peek(terminal, &bytes);
        ssize_t written;

        if (length == 0) {
            return 0;
        }

        /* Retry interruptions that occurred before any bytes were written. */
        do {
            written = write(STDOUT_FILENO, bytes, length);
        } while (written == -1 && errno == EINTR);

        if (written <= 0) {
            return -1;
        }

        /* Consume only bytes that the destination actually accepted. */
        if (boxrig_terminal_output_consume(terminal, (size_t)written) !=
            BOXRIG_STATUS_OK) {
            return -1;
        }
        /* Obtain a fresh view after consume() changes the terminal state. */
    }
}
```

Adicione este cabeçalho e esta função antes de `main()`. O valor de retorno de `write()` é o número de bytes escritos, e essa quantidade é consumida da fila de saída. Se houver saldo, chame novamente `boxrig_terminal_output_peek()` no próximo loop e envie os dados.

O `EINTR` de interrupção por sinal é reintentado, e os demais falhas de escrita são retornadas ao chamador. Para mais detalhes, consulte a [documentação da `write()` nas man-pages do Linux](https://man7.org/linux/man-pages/man2/write.2.html).

Após o término das ramificações de Expose, KeyPress, MappingNotify e ClientMessage do loop de eventos, adicione o seguinte processamento ao final de `while (running)`

```c
if (flush_terminal_output(terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not write terminal output\n");
    goto cleanup;
}
```

Com isso, a string de bytes gerada a partir da entrada de teclas será escrita na saída padrão do aplicativo a cada vez. Aqui, não se presume o terminador NUL da string. A string de bytes obtida, incluindo os códigos de controle, é enviada exatamente como está.

A janela do boxrig continuará exibindo "Hello boxrig!", e os caracteres inseridos deverão ser exibidos no terminal do lado que iniciou o aplicativo.

## Processamento de itens do host

Até aqui, implementamos a exibição de um simples "Hello boxrig!" no terminal, bem como a exibição da tecla digitada na saída padrão do aplicativo.

Com isso, foi possível construir a estrutura interna mínima usando o boxrig. Nas próximas etapas, vamos aprimorar ainda mais o aspecto como terminal.

Primeiro, faremos com que sejam processados os "itens de host", aos quais não nos referimos até agora.

Um item de host é informação usada para afetar aspectos que vão além dos caracteres de texto a serem exibidos no terminal. A seguir, são apresentados alguns exemplos

| Tipo | Conteúdo |
| :--- | :--- |
| `BOXRIG_HOST_ITEM_BELL` | Recebeu um código BEL. Isso normalmente faz com que uma máquina terminal emita um som curto (como um toque de campainha, etc.). |
| `BOXRIG_HOST_ITEM_TITLE` | Recebeu informações para alterar o título de uma janela ou ícone. |
| `BOXRIG_HOST_ITEM_WORKING_DIRECTORY` | Recebeu um URI que indica o diretório atual de um processo filho. |
| `BOXRIG_HOST_ITEM_CLIPBOARD_WRITE` | Recebeu uma solicitação para escrever dados no clipboard |

Além do acima, existem diversas informações de itens do host. Essas informações são obtidas com `boxrig_terminal_host_item_peek()`, e as informações obtidas com `boxrig_terminal_host_item_consume()` são removidas da fila. Essa sequência de procedimentos é semelhante ao método de envio de dados.

```c
bool boxrig_terminal_host_item_peek(
    const boxrig_terminal *terminal,
    boxrig_host_item *item_out);
```

As informações do item do host são armazenadas em `boxrig_host_item`. A seguir, são mostrados os conteúdos (com algumas omissões)

```c
typedef enum boxrig_host_item_type {
    /** Audible or visible bell request without a payload. */
    BOXRIG_HOST_ITEM_BELL = 0,
} boxrig_host_item_type;

typedef struct boxrig_host_item {
    /** Event or request kind. */
    boxrig_host_item_type type;
    /** Nonzero identifier for a request requiring completion, otherwise zero. */
    uint64_t request_id;
} boxrig_host_item;
```

Como `BOXRIG_HOST_ITEM_BELL` não possui informações adicionais nem condições de verificação, basta confirmar que o `type` esteja de acordo para determinar o momento em que tocar o som de campainha. Além disso, como a campainha não requer uma notificação de conclusão, o procedimento é finalizado se ela for consumida da fila após o processamento.

Aqui, mostramos o código que é implementado ao acionar o som de campainha no X11

```c
/* Handles bell items without retaining any boxrig-owned view. */
static int process_host_items(
    Display *display,
    boxrig_terminal *terminal)
{
    boxrig_host_item item;

    while (boxrig_terminal_host_item_peek(terminal, &item)) {
        const uint64_t request_id = item.request_id;

        /* Handle bells and ignore unsupported host operations. */
        if (item.type == BOXRIG_HOST_ITEM_BELL) {
            (void)XBell(display, 0);
        }

        if (boxrig_terminal_host_item_consume(terminal) != BOXRIG_STATUS_OK) {
            return -1;
        }
        /* Resolve unsupported requests after consuming their items. */
        if (request_id != 0 &&
            boxrig_terminal_complete_host_request(
                terminal, request_id, BOXRIG_HOST_REQUEST_UNAVAILABLE,
                NULL, 0) != BOXRIG_STATUS_OK) {
            return -1;
        }
    }
    XFlush(display);
    return 0;
}
```

Adicione esta função antes de `main()`.

- `XBell(display, 0)` toca o sino com o volume padrão definido no servidor X. Para mais detalhes, consulte a [descrição de `XBell()` na Referência do Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).
- Aqui, apenas o sinal é implementado, e os outros tipos são consumidos e ignorados. Para solicitações que exigem notificação de conclusão, a conclusão é notificada como não suportada.

Para verificar o funcionamento, substituímos a string recebida por `main()` da seguinte forma

```c
static const uint8_t message[] = "Hello boxrig!\a";
```

O `\a` no final é um código BEL. Ao inseri-lo em `boxrig_terminal_feed()`, o item host de campainha é gerado. Em seguida, adicione o processamento imediatamente antes de `XNextEvent()` no loop de eventos

```c
if (process_host_items(display, terminal) == -1) {
    fprintf(stderr, "hello-boxrig: could not process host item\n");
    goto cleanup;
}
XNextEvent(display, &event);
```

Com isso, ao iniciar, será exibido "Hello boxrig!", e também será enviada uma solicitação para que o servidor X toque o sino uma vez. Pode-se confirmar que o código BEL não se torna o caractere exibido, mas é processado como um item de host.

## Controle do tamanho do terminal e do cursor

Nos exemplos dos capítulos anteriores, o tamanho do terminal era definido de forma fixa como 80 caracteres x 25 linhas. Aqui, vamos aprimorar a estrutura partindo do pressuposto de que o tamanho do terminal pode ser alterado e fazer com que o cursor seja exibido.

> A implementação que faça com que acompanhe efetivamente o tamanho da janela ainda não foi realizada.

O boxrig processa sequências de escape, dados de movimentação do cursor, códigos especiais mais básicos como retorno de carro e avanço de linha, entre outros, controlando sempre o local onde o cursor deve estar. O estado atual do cursor pode ser obtido com `boxrig_terminal_get_cursor()`, e não com o item host. Com base nessas informações, o cursor é renderizado na exibição do terminal.

```c
void boxrig_terminal_get_cursor(
    const boxrig_terminal *terminal,
    boxrig_cursor_view *cursor_out);
```

As `row` e `column` da `boxrig_cursor_view` obtidas representam as posições das células, que começam em 0. O `visible` indica se o cursor deve ser exibido no momento. Também há informações sobre a forma do cursor e sua intermitência, mas aqui ele é renderizado como uma moldura quadrada que não intermitente.

Até agora, o tamanho do terminal era fixado em 80 caracteres x 25 linhas. Aqui, vamos fazer uma melhoria para que se utilize o tamanho do terminal conhecido internamente pelo boxrig, usando a função `boxrig_terminal_size()`, que obtém o número atual de linhas e de caracteres.

```c
void boxrig_terminal_size(
    const boxrig_terminal *terminal,
    size_t *rows_out,
    size_t *columns_out);
```

O boxrig pode aplicar regras de movimento do cursor muito detalhadas devido ao efeito de códigos especiais, sequências de escape etc. Isso ocorre porque, para que o movimento do cursor funcione corretamente, é necessário conhecer sempre o tamanho do terminal. Portanto, é melhor fazer a execução com base nas informações do boxrig.

A renderização do cursor é melhor realizada após o término do loop de processamento da área suja de `draw_terminal()`, imediatamente antes do último `XFlush()`. Dessa forma, é possível evitar o problema de o cursor ser apagado durante a renderização das células

```c
// ...

{
    size_t rows;
    size_t columns;
    boxrig_cursor_view cursor;

    boxrig_terminal_size(terminal, &rows, &columns);
    boxrig_terminal_get_cursor(terminal, &cursor);
    if (cursor.visible && cursor.row < rows && cursor.column < columns) {
        /* Draw the cursor after the cells so that their backgrounds do not erase it. */
        XDrawRectangle(
            display,
            window,
            graphics,
            (int)(cursor.column * cell_width),
            (int)(cursor.row * cell_height),
            cell_width - 1,
            cell_height - 1);
    }
}
```

Ao multiplicar as dimensões em pixels da célula pela linha e pela coluna, calcula-se a posição do cursor no mesmo sistema de coordenadas dos caracteres. Como a moldura do `XDrawRectangle()` inclui as extremidades direita e inferior, subtrai-se 1 da largura e da altura para que ela fique contida em uma única célula. Para mais detalhes, consulte [“Drawing Single and Multiple Rectangles” na Referência Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

O boxrig atual, ao mover o cursor, inclui as células antes e depois do movimento na área dirty. Como o processo de renderização dos capítulos anteriores apaga a moldura anterior e, em seguida, desenha a moldura na posição atual, não é necessário que o aplicativo mantenha a posição anterior do cursor.

Mesmo quando for necessário refletir o movimento do cursor, insira os dados recebidos em `boxrig_terminal_feed()` e, em seguida, chame `draw_terminal()`. Não é necessário interpretar os códigos de controle no lado da aplicação nem calcular diretamente a posição do cursor.

Em seguida, faremos com que a criação da janela também seja realizada com base no tamanho atual do terminal. Por favor, substitua a parte `window = XCreateSimpleWindow(...)` em `main()` pela seguinte

```c
{
    size_t rows;
    size_t columns;

    /* Use the created terminal's dimensions for the initial window size. */
    boxrig_terminal_size(terminal, &rows, &columns);
    window = XCreateSimpleWindow(
        display,
        RootWindow(display, screen),
        0,
        0,
        (unsigned int)columns * cell_width,
        (unsigned int)rows * cell_height,
        0,
        BlackPixel(display, screen),
        WhitePixel(display, screen));
}
```

Com isso, mesmo que você altere `config.rows` e `config.columns` nas configurações iniciais, não é necessário modificar o código que cria a janela. As posições de renderização dos caracteres e do cursor, bem como a área de exibição no momento da criação, são determinadas com base no número de células e nas dimensões em pixels do mesmo terminal.

Para a verificação de funcionamento, altera-se, por exemplo, a string recebida da seguinte forma

```c
static const uint8_t message[] =
    "Hello boxrig!\r\nNext line\b!\a";
```

O boxrig processa a quebra de linha e o retrocesso. A segunda linha exibe “Next lin!”. O contorno do cursor aparece na próxima célula, na linha 1 e na coluna 9, contando a partir de 0. O código da seção anterior deve continuar acionando a campainha ao receber o BEL final.

## Ajustar-se à alteração de tamanho da janela

Quando se altera o tamanho de uma janela, em emuladores de terminal comuns, em vez de alterar o tamanho da fonte do terminal, aumenta-se ou diminui-se o número de caracteres por linha do terminal. Também consideraremos reproduzir esse comportamento na aplicação deste guia.

> Por outro lado, também é possível implementar a ideia de alterar o tamanho da fonte.

Ao alterar o tamanho de uma janela, é necessário alinhar a área de exibição definida pelo sistema de janelas, o número de células do boxrig e o conteúdo que será efetivamente renderizado. Se o tamanho da janela for solicitado novamente a partir do resultado da conversão da área de exibição para unidades de célula, as operações do usuário e as solicitações do aplicativo podem entrar em conflito, fazendo com que o tamanho oscile.

Dependendo do ambiente de execução, tanto o local onde o tamanho é definido quanto o momento da renderização também variam. Provavelmente isso é mais complexo do que você imagina. Por isso, também listamos aqui as diferenças em outros ambientes

| Ambiente | Observações |
| :--- | :--- |
| X11 | O gerenciador de janelas recebe as dimensões internas confirmadas via `ConfigureNotify`. Como também podem existir pixels excedentes que não preenchem a largura da célula, as dimensões reais são aceitas e utilizadas para a renderização. |
| GTK 3 | A alocação de área para o widget e a notificação de renderização ocorrem separadamente. Se o aguardo pela renderização for iniciado após uma alteração de alocação, a renderização que já foi concluída pode ser perdida, o que pode atrasar a atualização do conteúdo. |
| GTK 4 | As dicas de geometria e `gtk_window_resize()` presentes no GTK 3 foram removidas. Se tentar corrigir as dimensões atribuídas a cada vez em unidades de célula, é fácil criar um ciclo de solicitações de alteração de tamanho |
| Win32 | Em movimentos e alterações de tamanho interativos, entra-se em um loop de mensagens modal dedicado. Se as atualizações forem confiadas apenas ao loop de eventos normal, a renderização durante a operação sofrerá atraso, e também pode haver conflito com solicitações de alteração de tamanho vindas de outro caminho |

> Observe que, originalmente, o tamanho ocupado por uma célula é afetado pelo tamanho (em pixels) da fonte utilizada. Este guia parte do pressuposto de que apenas um tipo de fonte é utilizado, de que a fonte é de largura fixa (fixed-pitch) e de que o tamanho da fonte não é alterado durante a exibição.

Neste guia, a largura e a altura internas recebidas em `ConfigureNotify` são divididas pelas dimensões da célula com fonte fixa para determinar o número de linhas e o número de caracteres. Os decimais são arredondados para baixo, e a parte excedente é tratada como o plano de fundo da janela. Esse número de células é passado para `boxrig_terminal_resize()`, e as células e o cursor após a alteração são renderizados. Ao não criar um processo que, ao receber esse aviso, chame `XResizeWindow()`, evita-se um ciclo de solicitações de alteração de tamanho.

A `boxrig_terminal_resize()` é uma API pública que altera o número de linhas e o número de caracteres

```c
boxrig_status boxrig_terminal_resize(
    boxrig_terminal *terminal,
    size_t rows,
    size_t columns);
```

Tanto o número de linhas quanto o número de caracteres devem ser especificados como 1 ou mais. Como as strings da tela normal são reorganizadas com base nas informações de quebra de linha e quebra de página, a visualização da célula antes da alteração não é mantida até após o redimensionamento. Em caso de falha, um erro é retornado e, neste exemplo, a renderização é encerrada sem continuar.

Adicione as seguintes funções antes de `main()`

```c
/* Fits the terminal grid to the actual X11 window dimensions. */
static int resize_terminal(
    Display *display,
    Window window,
    boxrig_terminal *terminal,
    unsigned int cell_width,
    unsigned int cell_height,
    unsigned int width,
    unsigned int height)
{
    size_t rows;
    size_t columns;
    size_t current_rows;
    size_t current_columns;
    unsigned int grid_width;
    unsigned int grid_height;

    if (width == 0 || height == 0 || cell_width == 0 || cell_height == 0) {
        return -1;
    }

    /* Floor partial cells, keeping a minimum grid of one cell. */
    rows = height / cell_height;
    columns = width / cell_width;
    if (rows == 0) {
        rows = 1;
    }
    if (columns == 0) {
        columns = 1;
    }

    boxrig_terminal_size(terminal, &current_rows, &current_columns);
    if (rows != current_rows || columns != current_columns) {
        if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK) {
            return -1;
        }
    }

    /* Erase old glyphs in the strips outside the new complete-cell grid. */
    grid_width = (unsigned int)columns * cell_width;
    grid_height = (unsigned int)rows * cell_height;
    if (grid_width < width) {
        XClearArea(
            display, window, (int)grid_width, 0,
            width - grid_width, height, False);
    }
    if (grid_height < height) {
        XClearArea(
            display, window, 0, (int)grid_height,
            width, height - grid_height, False);
    }

    /* Pixel dimensions may change even when the cell count stays the same. */
    boxrig_terminal_invalidate(terminal);
    return 0;
}
```

O core é redimensionado somente quando o número de células muda, mas a renderização é realizada mesmo quando o número de células permanece o mesmo. Ao eliminar as partes excedentes nas extremidades direita e inferior, também se evita que os caracteres de antes da redução fiquem fora da célula. Se a janela for menor que uma célula, o número de células do core é mantido em 1 ou mais, e as partes que não cabem na tela são deixadas para o recorte do X11.

Em seguida, substitua `XSelectInput()` em `main()` pelo seguinte

```c
XSelectInput(display, window, ExposureMask | KeyPressMask | StructureNotifyMask);
```

Ao adicionar `StructureNotifyMask`, é possível receber o `ConfigureNotify` da janela-alvo. No loop de eventos, adicione o seguinte ramo antes do tratamento de conclusão do ClientMessage

```c
else if (event.type == ConfigureNotify &&
         event.xconfigure.window == window &&
         event.xconfigure.width > 0 && event.xconfigure.height > 0) {
    if (resize_terminal(
            display,
            window,
            terminal,
            cell_width,
            cell_height,
            (unsigned int)event.xconfigure.width,
            (unsigned int)event.xconfigure.height) == -1 ||
        draw_terminal(
            display,
            window,
            graphics,
            font,
            terminal,
            cell_width,
            cell_height) == -1) {
        fprintf(stderr, "hello-boxrig: could not resize terminal\n");
        goto cleanup;
    }
}
```

Não são adotadas notificações em janelas separadas nem notificações que não possuam dimensões positivas. A renderização é realizada após a alteração no core ter sido bem-sucedida. Como `ConfigureNotify` também é acionado ao mover a janela, o fato de ser possível omitir o rearranjo quando o número de células for o mesmo também é útil. Para detalhes sobre as dimensões internas e o conteúdo das notificações, consulte [“ConfigureNotify Events” na Referência Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Ao ampliar ou reduzir a janela executada, o quebramento de texto e a posição do cursor deverão acompanhar o novo número de linhas e de caracteres.

> Além disso, para sincronização completa de renderização, alteração de DPI, alteração do tamanho da fonte, etc., para GTK e Win32, é recomendável consultar a implementação da boxrig UI.

## Conectar-se a um processo filho

O boxrig core é uma biblioteca completamente independente. Acredito que, mesmo com a implementação até o momento, já seja possível compreender que ele não limita o alvo de entrada e saída para o terminal apenas a um processo filho, abrangendo não apenas a exibição do terminal e a entrada do usuário, mas também as operações de entrada e saída para o terminal.

Por exemplo, é possível realizar o envio e recebimento de dados para uma conexão direta com socket TCP, ou também é possível acoplar a dispositivos como os seriais.

Aqui, finalmente, conectamos ao processo filho e verificamos que ele pode ser usado como um terminal emulador.

> A conexão com um processo filho não é o objetivo deste guia, mas será apresentada aqui, pois é necessária para a explicação no próximo capítulo.

Em ambientes POSIX, utiliza-se um PTY (pseudo terminal, terminal pseudo) para a conexão com o processo filho. Um PTY é um conjunto formado pelo lado mestre, com o qual o aplicativo lê e escreve, e pelo lado escravo, que é visto pelo processo filho como um terminal. Ao conectar a entrada padrão, a saída padrão e o erro padrão do processo filho ao lado escravo, é possível trocar dados bidirecionalmente por meio do lado mestre. Diferentemente de um pipe comum, o processo filho também pode utilizar o processamento de entrada como terminal e a obtenção do tamanho.
Para mais detalhes, consulte a [explicação sobre PTY nas man-pages do Linux](https://man7.org/linux/man-pages/man7/pty.7.html).

```mermaid
flowchart LR
    key["Teclado do X11"] -->|"boxrig_terminal_send_key()"| core[boxrig core]
    core -->|"Dados de saída"| session["Entrada e saída da sessão"]
    session -->|"Escrita no lado mestre"| pty[PTY]
    pty -->|"Leitura do lado secundário<br/>Entrada padrão"| child["Processo filho"]
    child -->|"Escrita no lado secundário<br/>Saída e erro padrão"| pty
    pty -->|"Leitura do lado mestre"| session
    session -->|"boxrig_terminal_feed()"| core
    core -->|"Células e regiões a redesenhar"| draw["Renderização no X11"]
    core -->|"Eventos e solicitações ao host"| host["Tratamento da campainha e de outros eventos"]
```

Neste exemplo, inicia-se `/bin/sh -i`. Para reduzir a parte de conexão, utilizam-se as bibliotecas públicas do boxrig, `libboxrig-posix` e `libboxrig-session`. Essas são bibliotecas distintas do core e são responsáveis por iniciar o PTY e pelo E/S não bloqueante. A `boxrig_session_dispatch()` envia a sequência de bytes recebida do PTY para o core e transmite os dados de saída do core para o PTY.
Esta função também realiza o processamento de manter a entrada que não pôde ser totalmente inserida e de consumir da fila de saída apenas a parte que pôde ser enviada por meio de escrita parcial.

Primeiro, antes de todos os `#include` do arquivo-fonte, adicione a seguinte definição. Trata-se de uma definição para habilitar as declarações da API POSIX

```c
#define _POSIX_C_SOURCE 200809L
```

Também adicionaremos o cabeçalho

```c
#include "boxrig/posix.h"

#include <errno.h>
#include <poll.h>
#include <signal.h>
```

A string literal `message` de `main()` e `consumed`, que recebe seu valor de entrada, tornam-se desnecessários, portanto serão removidos. Substitua o processo de inicialização que reunia as funções anteriores `boxrig_terminal_create()` e `boxrig_terminal_feed()` pelo seguinte

```c
/* The child process supplies terminal input from this point on. */
if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK) {
    fprintf(stderr, "hello-boxrig: could not create terminal\n");
    goto cleanup;
}
```

Adicione uma variável inicializada com NULL na mesma posição que as outras variáveis de recursos de `main()`. Isso permitirá que ela seja liberada pela `cleanup` existente, mesmo em caso de falha na inicialização durante o processo

```c
boxrig_posix_pty *pty = NULL;
boxrig_session *session = NULL;
```

Após criar a janela X11, adicione o seguinte imediatamente antes do loop de eventos

```c
{
    char *arguments[] = { "/bin/sh", "-i", NULL };
    boxrig_session_config session_config = boxrig_session_config_default();
    size_t rows;
    size_t columns;

    boxrig_terminal_size(terminal, &rows, &columns);
    if (boxrig_posix_pty_spawn(arguments, "dumb", rows, columns, &pty) == -1 ||
        boxrig_posix_pty_session_create(
            terminal, pty, &session_config, &session) != BOXRIG_SESSION_OK) {
        fprintf(stderr, "hello-boxrig: could not connect child process\n");
        goto cleanup;
    }
}
```

A função `boxrig_posix_pty_spawn()` cria um PTY e um processo filho, e configura o lado master como não bloqueante. Para o tamanho inicial, são passados o número de linhas e o número de caracteres do core. O `TERM` do processo filho está definido como `dumb`, de acordo com a funcionalidade de exibição tratada neste exemplo. Como a sessão empresta `terminal` e `pty`, não se deve liberá-los antes da sessão.

Em seguida, remova a chamada a `flush_terminal_output()` que estava escrevendo na saída padrão, bem como a chamada no final do loop de eventos. O envio passará a ser responsabilidade da sessão.

O `XNextEvent()` anterior aguardava até que um evento X11 chegasse. Para também processar o caso em que apenas a saída do processo filho chega, alteraremos para aguardar juntos a conexão X11 e o PTY com `poll()`. Substitua o trecho desde o início de `while (running)` até `XNextEvent()` pelo seguinte. As ramificações subsequentes de Expose, KeyPress, MappingNotify, ConfigureNotify e ClientMessage, bem como as chaves que fecham o loop, serão mantidas exatamente como estão

```c
uint32_t ready = BOXRIG_SESSION_READY_NONE;

while (running) {
    XEvent event;
    boxrig_session_dispatch_result dispatched;
    boxrig_host_item item;
    uint32_t interests;
    bool had_host_items;
    bool retry_input;
    int timeout;
    struct pollfd descriptors[2] = {
        { XConnectionNumber(display), POLLIN, 0 },
        { boxrig_posix_pty_descriptor(pty), 0, 0 }
    };

    /* Retained input is retried even when ready is NONE. */
    if (boxrig_session_dispatch(session, ready, &dispatched) != BOXRIG_SESSION_OK) {
        fprintf(stderr, "hello-boxrig: could not exchange terminal data\n");
        goto cleanup;
    }
    had_host_items = boxrig_terminal_host_item_peek(terminal, &item);
    if (process_host_items(display, terminal) == -1 ||
        draw_terminal(
            display, window, graphics, font,
            terminal, cell_width, cell_height) == -1) {
        fprintf(stderr, "hello-boxrig: could not process terminal results\n");
        goto cleanup;
    }
    if (dispatched.peer_closed) {
        break;
    }

    interests = boxrig_session_interests(session);
    if ((interests & BOXRIG_SESSION_INTEREST_READ) != 0) {
        descriptors[1].events |= POLLIN;
    }
    if ((interests & BOXRIG_SESSION_INTEREST_WRITE) != 0) {
        descriptors[1].events |= POLLOUT;
    }

    /* Retry after capacity was freed; otherwise wait for PTY writability. */
    retry_input = (interests & BOXRIG_SESSION_INTEREST_DISPATCH) != 0 &&
        (!dispatched.core_blocked || had_host_items ||
         dispatched.transport_bytes_written != 0);
    timeout = XPending(display) > 0 || retry_input ? 0 : -1;
    ready = BOXRIG_SESSION_READY_NONE;
    if (poll(descriptors, 2, timeout) == -1) {
        if (errno == EINTR) {
            continue;
        }
        perror("hello-boxrig: poll");
        goto cleanup;
    }
    if ((descriptors[0].revents & (POLLERR | POLLHUP | POLLNVAL)) != 0 ||
        (descriptors[1].revents & POLLNVAL) != 0) {
        fprintf(stderr, "hello-boxrig: connection is unavailable\n");
        goto cleanup;
    }
    /* Read remaining bytes before treating a PTY hangup as EOF. */
    if ((descriptors[1].revents & (POLLIN | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_READ;
    }
    if ((descriptors[1].revents & (POLLOUT | POLLHUP | POLLERR)) != 0) {
        ready |= BOXRIG_SESSION_READY_WRITE;
    }

    /* Xlib may already have queued events even when its descriptor is quiet. */
    if (XPending(display) == 0) {
        continue;
    }
    XNextEvent(display, &event);
```

`ready` comunica à sessão, no próximo loop, que a leitura e a escrita se tornaram possíveis após a espera imediatamente anterior. A espera por escrita ocorre somente quando há dados na fila de saída. Se os dados recebidos ficarem travados no core, a tentativa será refeita após a liberação de espaço por meio do consumo ou envio de itens do host. Caso não haja espaço disponível, aguarda-se o aviso de que a PTY está pronta para escrita, repetindo a mesma entrada para evitar a ocupação da CPU. Como a sessão também impõe um limite à quantidade de dados recebidos processados de uma só vez, ela consegue processar eventos X11 mesmo em caso de saída contínua de processos filhos.

Além disso, se houver eventos pendentes no interior do Xlib, não se aguarda, e se `XPending()` for 0, `XNextEvent()` não é chamado. Para mais detalhes sobre a espera e a fila de eventos, consulte a [descrição da `poll()` nas man-pages do Linux](https://man7.org/linux/man-pages/man2/poll.2.html) e a seção "Event Queue Management" da [referência do Xlib](https://www.x.org/releases/current/doc/libX11/libX11/libX11.html).

Imediatamente após `cleanup:`, adicione o seguinte processo de liberação

```c
/* Release the borrower before its terminal and PTY. */
boxrig_session_destroy(session);
if (pty != NULL) {
    int child_status;

    /* Stop the direct child before waiting for its termination. */
    (void)kill(boxrig_posix_pty_child(pty), SIGKILL);
    if (boxrig_posix_pty_wait(pty, &child_status) == -1) {
        perror("hello-boxrig: could not reap child process");
        result = 1;
    }
    boxrig_posix_pty_destroy(pty);
}
```

Este exemplo interrompe o processo filho direto ao finalizar, recupera o estado de término e, em seguida, libera o PTY. Para detalhes sobre o alvo e o sinal do `kill()`, consulte a [documentação das man-pages do Linux](https://man7.org/linux/man-pages/man2/kill.2.html). Em seguida, prosseguem o processo de liberação dos recursos X11 existentes e do core.

No Makefile, substitua a definição de `LIBBOXRIG` e a regra que cria o arquivo da biblioteca pelo trecho a seguir. Adicione também `-lutil` para usar um PTY no Linux.

```makefile
# Link the PTY adapter, session, and core in dependency order.
LIBBOXRIG := $(BOXRIG_ROOT)/build/libboxrig-posix.a \
             $(BOXRIG_ROOT)/build/libboxrig-session.a \
             $(BOXRIG_ROOT)/build/libboxrig.a
LDLIBS += -lutil

$(LIBBOXRIG):
	$(MAKE) -C $(BOXRIG_ROOT) $(patsubst $(BOXRIG_ROOT)/%,%,$@)
```

As regras de link existentes do `hello-boxrig` podem usar essa variável exatamente como estão. Ao compilar e iniciar, o prompt do shell será exibido na janela. Ao digitar `printf 'Hello boxrig!\n'` e pressionar Enter, a saída do processo filho será exibida, e a janela também será encerrada com `exit`. É possível encerrar a janela também por meio de uma operação de fechamento.

## Notificar o processo filho sobre o tamanho do terminal

Explicamos em um capítulo anterior que o boxrig gerencia o tamanho do terminal internamente. Aqui, utilizamos essas informações para notificar o tamanho do terminal ao PTY do processo filho, de modo que o processo filho consiga acompanhar as alterações na janela.

No PTY, são registrados o número de linhas e o número de caracteres separadamente do core. Como o tamanho do PTY não muda mesmo quando o core é redimensionado, é necessário definir o mesmo número de linhas e o mesmo número de caracteres também no PTY. O processo filho pode obter esse tamanho e usá-lo para o posicionamento do prompt e para a redesenho da tela.

A função `boxrig_posix_pty_resize()` da biblioteca de conexão POSIX é uma API pública para definir o tamanho de um PTY

```c
int boxrig_posix_pty_resize(
    boxrig_posix_pty *pty,
    size_t rows,
    size_t columns);
```

No Linux, esta função utiliza `ioctl(TIOCSWINSZ)`. Quando o tamanho do PTY muda, o kernel envia `SIGWINCH` para o grupo de processos em primeiro plano desse terminal. Portanto, não é necessário enviar um sinal separadamente da aplicação para o processo filho. Para mais detalhes, consulte a [descrição de `TIOCSWINSZ` nas man-pages do Linux](https://man7.org/linux/man-pages/man2/TIOCSWINSZ.2const.html).
Se a renderização será efetivamente realizada ou não depende do processo filho, e nem todos os programas reagem à alteração de tamanho.

Adicione o PTY como argumento à `resize_terminal()` que você criou no capítulo anterior

```c
static int resize_terminal(
    Display *display,
    Window window,
    boxrig_terminal *terminal,
    boxrig_posix_pty *pty,
    unsigned int cell_width,
    unsigned int cell_height,
    unsigned int width,
    unsigned int height)
```

Substitua a parte dentro dessa função que obtém o tamanho atual do core e o redimensiona pela seguinte

```c
boxrig_terminal_size(terminal, &current_rows, &current_columns);
if (rows != current_rows || columns != current_columns) {
    if (boxrig_terminal_resize(terminal, rows, columns) != BOXRIG_STATUS_OK ||
        boxrig_posix_pty_resize(pty, rows, columns) == -1) {
        return -1;
    }
}
```

Compara com o tamanho atual usando `boxrig_terminal_size()` e atualiza apenas o core e o PTY se houver alteração. O valor passado ao PTY não é a dimensão em pixels, mas o número de linhas e o número de caracteres adotados no core. Se qualquer um deles falhar, o processo termina com o tratamento de erro do chamador existente. Como as alterações no core e no PTY não podem ser desfeitas de forma conjunta, o processamento não continua com tamanhos divergentes.

Na ramificação de ConfigureNotify, também adiciona `pty` à chamada de `resize_terminal()`. Utilize como está a chamada de `draw_terminal()` e o tratamento de erros do capítulo anterior

```c
resize_terminal(
    display,
    window,
    terminal,
    pty,
    cell_width,
    cell_height,
    (unsigned int)event.xconfigure.width,
    (unsigned int)event.xconfigure.height)
```

Ao executar `stty size` no shell iniciado, serão exibidos o número de linhas e o número de caracteres registrados no PTY. Redimensione a janela e execute novamente, verificando se esse valor acompanha o número de células na área de exibição.

Na verificação com `stty size`, é possível confirmar o resultado do aviso de tamanho sem depender da funcionalidade de re-renderização do processo filho. Se o shell atualiza a exibição em resposta à alteração de tamanho depende da implementação desse shell ou da funcionalidade de edição de linha.

Ao executar programas que utilizam toda a tela, como o `vim`, configure a variável de ambiente `TERM` com um identificador que indique a funcionalidade de controle de tela suportada pelo terminal. Neste exemplo, altera-se o segundo argumento da função `boxrig_posix_pty_spawn()`, que inicia o processo filho, de `"dumb"` para `"xterm"`. Esse argumento é definido como `TERM` do processo filho e também é herdado pelo Vim iniciado a partir do shell.
O `xterm` é alvo do [perfil de compatibilidade do core](../compatibility.md), mas o processo de renderização neste exemplo continua limitado a caracteres ASCII e à exibição simples do cursor.

`TERM` é a informação usada para obter, de fontes como o terminfo, as sequências de controle que o Vim utiliza para mover o cursor, apagar a tela etc. A notificação de alteração de tamanho é feita pela atualização doPTY mencionada anteriormente e pelo `SIGWINCH`. Ao receber essa notificação, o Vim obtém o novo número de linhas e de caracteres e atualiza a tela de acordo com a área de exibição. Para mais detalhes, consulte a [Descrição das informações de terminal do Vim](https://github.com/vim/vim/blob/master/runtime/doc/term.txt) e o [Processamento de alteração de tamanho para Unix](https://github.com/vim/vim/blob/master/src/os_unix.c).

> Observe que aplicativos CLI completos como o `vim` têm outros códigos de controle e sequências de escape que também precisam ser suportados. Para cobrir esses itens, pode ser uma boa ideia começar preenchendo o tratamento dos itens do host que estão faltando.

## Melhorias adicionais

Com a implementação até aqui, foi criado um terminal que envia a saída do processo filho para o boxrig e transmite para o processo filho os dados gerados a partir da entrada de teclas. A alteração do tamanho da janela também é refletida na área de exibição do core e no PTY do processo filho.

Com isso, a explicação deste guia está concluída. Obrigado pelo seu trabalho.

Se você pretender se aventurar em melhorias adicionais, existem desafios como os abaixo. Seria melhor implementar incrementalmente as funcionalidades de que você precisa.

| Funcionalidade | Visão geral da implementação |
| :--- | :--- |
| Exibição de caracteres Unicode | Substitui o processo de renderizar apenas um caractere ASCII por um renderizador que lida com strings UTF-8 com comprimento. Também lida com caracteres compostos, caracteres de largura completa e substituições de fonte, considerando `column_width` e `continuation` para evitar a renderização duplicada do mesmo caractere |
| Cor e decoração de caracteres | Reflete no renderizado valores como `foreground`, `background` e `attributes` da célula. As cores de índice são resolvidas por meio da API de obtenção da paleta, e as cores padrão por meio da API de obtenção de cor dinâmica. Inicialmente, a correspondência é feita de forma progressiva a partir da cor de fundo e da cor do caractere |
| Entrada de teclas eIME | Obtém informações de caracteres e modificadores a partir do mapeamento de teclas, e também lida com teclas, repetição e liberação omitidas no exemplo atual. Insere a string UTF-8 confirmada peloIME e também gerencia a posição de exibição da string em edição e das sugestões |
| Mouse e foco | Converte eventos de janela em coordenadas de célula e estado de foco, e os insere em `boxrig_terminal_send_mouse()` e `boxrig_terminal_send_focus()`. Os dados de relatório de foco e mouse são gerados de acordo com o modo ativado pelo processo filho |
| Rolar para trás | Obtém o número de linhas mantido por `boxrig_terminal_scrollback_rows()` e reflete as operações com a roda ou a barra de rolagem em `boxrig_terminal_set_viewport_offset()`. Re-renderiza as células após a área de exibição ter mudado |
| Seleção, cópia e colagem | Adiciona a seleção de strings pelo mouse e a integração com o clipboard. A colagem é inserida por meio dos procedimentos de início, dados e fim da `boxrig_terminal_send_paste()`. Para obter seleções ou strings, também é possível utilizar a API pública da [guia da boxrig UI](./step-by-step-ui.md) |
| Itens de host que não sejam sinais | Primeiro, implemente a alteração de título e, em seguida, amplie o suporte para o clipboard, notificações etc. Use a carga útil respeitando o comprimento e o período de validade, e para requisições com `request_id` diferente de 0, notifique a conclusão uma única vez com `boxrig_terminal_complete_host_request()` após o consumo |
| Formato do cursor e intermitência | Diferencia a renderização de bloco, sublinhado e barra vertical conforme `boxrig_cursor_view.shape`. Quando `blinking` estiver ativo, alterna a exibição no loop de eventos e, ao ocultar o cursor, restaura a exibição da célula abaixo |
| Imagem armazenada e momento da renderização | Armazena o resultado da renderização separadamente da janela e reapresenta a imagem armazenada em Expose. Enquanto `boxrig_terminal_synchronized_output()` estiver ativo, mantém a exibição anterior sem consumir a área dirty e continua o processamento dos dados recebidos e dos itens do host |

Além disso, o código de exemplo `boxrig_term` é um exemplo implementado de forma abrangente usando o boxrig core, e implementa funcionalidades mais complexas do que as implementadas neste guia. Se você o consultar após compreender o guia, provavelmente conseguirá aprofundar ainda mais seu entendimento.

---

## Apêndice. terminal simples concluído

O código-fonte que implementa todas as alterações até aqui é [simple_core_term.c](../../ja/step-by-step/simple_core_term.c). É possível compilar usando o [Makefile](../../ja/step-by-step/Makefile) na mesma pasta do código-fonte.

Execute o seguinte na raiz do repositório

```sh
make -C docs/ja/step-by-step simple_core_term
./docs/ja/step-by-step/simple_core_term
```
