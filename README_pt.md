# boxrig

Uma biblioteca em C99 para integrar um terminal aos seus aplicativos.

![boxrig](./images/boxrig-128.png)

[![Project Status: Active – The project has reached a stable, usable state and is being actively developed.](https://www.repostatus.org/badges/latest/active.svg)](https://www.repostatus.org/#active)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)

---

[English](./README.md) · [العربية](./README_ar.md) · [Español](./README_es.md) · [Français](./README_fr.md) · [हिन्दी](./README_hi.md) · [日本語](./README_ja.md) · [한국어](./README_ko.md) · Português · [Русский](./README_ru.md) · [简体中文](./README_zh-CN.md)

> Esta tradução automática do [original em japonês](./README_ja.md) pode conter erros. Agradecemos as correções por meio de pull requests.

## O que é o boxrig?

Com o boxrig, você pode criar aplicativos de terminal que mostram a saída de um shell ou de um comando e recebem entradas do teclado e do mouse.

O boxrig cuida da formatação do texto, da rolagem, das imagens, dos métodos de entrada (IME) e da seleção de texto. Você pode conectar o terminal a um shell ou a um servidor remoto e criar emuladores de terminal em modo texto.

Pense no mecanismo de terminal do `xterm` como uma biblioteca reutilizável. O boxrig acrescenta sequências de escape modernas, oferece elementos de interface de terminal e fornece uma API que se adapta a vários ambientes.

A API pública segue o padrão C99. Você pode chamá-la a partir de C++ ou por uma interface para funções externas (FFI).

## Recursos

- Exibição de texto em vários idiomas com UTF-8, caracteres combinantes, emojis, texto bidirecional e fontes alternativas
- 16 cores, 256 cores e RGB, estilos de texto, cursor, rolagem e alternância de telas
- Exibição de imagens no terminal com Kitty graphics
- Entrada pelo teclado e pelo mouse e colagem de texto
- Seleção, cópia e pesquisa de texto, monitoramento de ocorrências e destaque dos resultados de reconhecimento
- Entrada e exibição do texto em composição com IBus, fcitx 5/4 e o IME do Win32
- Configuração de fontes, cores, fundo, transparência e barras de rolagem
- Suporte a X11, Wayland, GTK 3/4 e Windows (Win32)
- Suporte a Arduino e ESP-IDF com [LovyanGFX](https://github.com/lovyan03/LovyanGFX)
- Aceleração com OpenGL (GL3, EGL) e Direct2D/Direct3D

As capturas de tela a seguir mostram o terminal de exemplo `boxrig_term`. Consulte a página de [compatibilidade](./docs/pt/compatibility.md) para saber quais recursos estão disponíveis em cada ambiente.

Um shell no boxrig

![Exemplo de um shell](./images/shell.png)

Uma imagem no terminal com Kitty graphics

![Imagem exibida com Kitty graphics](./images/kitty-image-static.png)

Fundo transparente

Neste exemplo, o [elder-terms](https://github.com/kekyo/elder-terms/) sobrepõe uma imagem ao fundo do terminal e aplica transparência.

![Exemplo de fundo transparente](./images/transparent-background.png)

Capa de álbum exibida pelo [scheme-cd-ripper cover-art](https://github.com/kekyo/scheme-cd-ripper/) com Kitty graphics

![scheme-cd-ripper cover-art](./images/scheme-cd-ripper.png)

A equipe do boxrig também desenvolve o [elder-terms](https://github.com/kekyo/elder-terms/). Experimente esse terminal para conhecer vários recursos do boxrig em um aplicativo real.

Para testar o boxrig em um dispositivo embarcado, use a demonstração para [ESP-WROVER-KIT](https://documentation.espressif.com/projects/esp-dev-kits/en/latest/esp32/esp-wrover-kit/user_guide.html).

![ESP-WROVER-KIT](./images/boxrig-wifi-with-kitty-graphics-compact.webp)

## Exemplos de implementação

O boxrig oferece duas bibliotecas, boxrig core e boxrig UI.

- O boxrig core analisa e interpreta sequências de bytes e gerencia caracteres, atributos, tela e histórico. Como é independente do sistema de janelas e dos dispositivos de entrada e saída, você pode usá-lo com seu próprio mecanismo de renderização. Ele também permite extrair e pesquisar texto e converter entradas em sequências de bytes para envio. O aplicativo cuida da renderização, da entrada dos dispositivos e da comunicação.
- O boxrig UI usa o boxrig core para renderizar o conteúdo e receber entradas em dispositivos específicos. Com a API, você controla widgets do X11 e controles do Win32 com poucas linhas de código e pode integrá-los ao seu aplicativo.

Os exemplos de uso do boxrig UI e do boxrig core a seguir são trechos de aplicativos.

### Adicionar um terminal a um aplicativo

No X11, crie primeiro o terminal, depois o modelo da interface e por fim o componente que contém a janela filha.

Este trecho usa o boxrig UI e pressupõe que você já tenha preparado a conexão X11 `display` e a janela pai `window`.

```c
    // Obter as configurações do boxrig UI
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_x11_terminal_component_config ui_config =
        boxrig_x11_terminal_component_config_default();

    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_x11_terminal_component *component = NULL;
    ui_config.view.blink.text_enabled = false;
    ui_config.view.blink.cursor_enabled = false;

    // Inicializar o boxrig UI
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK ||
        boxrig_ui_model_create(terminal, &model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_create_child(
            display, window, model, &ui_config, &component) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

Posicione o componente na janela pai e conecte-o ao loop de eventos. Para exibir texto, passe os dados recebidos ao terminal, sincronize as alterações e renderize o conteúdo.

O trecho a seguir exibe “Hello boxrig UI!” em vermelho.

```c
    // String com a sequência de escape que seleciona a cor vermelha
    const uint8_t text[] = "\033[31mHello boxrig UI!\033[0m";

    size_t consumed = 0;
    boxrig_ui_component_frame_result frame;

    // Enviar a string ao boxrig e pedir ao boxrig UI que a desenhe
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_ui_model_synchronize(model) != BOXRIG_UI_OK ||
        boxrig_x11_terminal_component_frame(component, &frame) != BOXRIG_UI_OK) {
        goto cleanup;
    }
```

Ao encerrar, libere cada objeto antes dos objetos aos quais ele faz referência. Em seguida, feche a janela pai e a conexão X11.

```c
cleanup:
    // Liberar os recursos
    boxrig_x11_terminal_component_destroy(component);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
```

Veja o exemplo completo no [tutorial passo a passo do boxrig UI](./docs/pt/step-by-step/step-by-step-ui.md#implementação-da-primeira-versão).

### Interpretar a saída do terminal sem uma tela

Com o boxrig core, você pode ler os caracteres e seus atributos depois que as sequências de controle forem interpretadas. O exemplo envia uma string com uma sequência que seleciona o vermelho e lê o caractere `H` e o índice de cor `1` da primeira célula.

```c
    // Obter as configurações do boxrig
    boxrig_terminal_config config = boxrig_terminal_config_default();

    // String com a sequência de escape que seleciona a cor vermelha
    const uint8_t text[] = "\033[31mHello\033[0m";

    boxrig_terminal *terminal = NULL;
    size_t consumed = 0;
    boxrig_cell_view cell;
    int result = 1;

    // Inicializar o boxrig core
    if (boxrig_terminal_create(&config, &terminal) != BOXRIG_STATUS_OK)
        return 1;

    // Enviar a string ao boxrig e obter as informações necessárias para desenhá-la
    if (boxrig_terminal_feed(terminal, text, sizeof(text) - 1, &consumed)
            != BOXRIG_STATUS_OK || consumed != sizeof(text) - 1 ||
        boxrig_terminal_get_cell(terminal, 0, 0, &cell) != BOXRIG_STATUS_OK)
        goto cleanup;

    // Verificar a cor e exibir os dados obtidos
    if (cell.foreground.kind != BOXRIG_COLOR_INDEXED)
        goto cleanup;
    printf("%.*s color=%u\n", (int)cell.text_length, cell.text,
        (unsigned int)cell.foreground.index);
    result = cell.text_length == 1 && cell.text[0] == 'H' &&
        cell.foreground.index == 1 ? 0 : 1;
cleanup:
    // Liberar os recursos
    boxrig_terminal_destroy(terminal);
    return result;
```

Este exemplo imprime os dados que acabou de ler. Com o boxrig core, a renderização do terminal fica a seu cargo. Por exemplo, se os atributos indicarem que o texto é vermelho, use os recursos gráficos do seu ambiente para desenhá-lo nessa cor.

Veja o exemplo completo no [tutorial de criação de um terminal com o boxrig core](./docs/pt/step-by-step/step-by-step-core.md).

## Como escolher as bibliotecas

| Objetivo | O que usar |
| --- | --- |
| Integrar um terminal a uma janela existente | boxrig UI e componentes para X11, GTK 3/4, Wayland nativo ou Win32 |
| Exibir um terminal na tela de um microcontrolador | [boxrig UI para LovyanGFX](./docs/pt/platforms/lovyangfx.md). Use a mesma biblioteca no Arduino IDE, no PlatformIO e no ESP-IDF e escolha os recursos ao compilar. |
| Implementar seu próprio mecanismo de renderização | boxrig core e, se necessário, as APIs de interface compartilhada e renderização |
| Comunicar-se com um shell ou outro processo | Sessão com PTY do POSIX ou do Win32 |
| Usar OpenGL ou Direct3D 11 | A biblioteca de renderização opcional correspondente |

Seu aplicativo fornece a janela, o loop de eventos e a conexão com a outra ponta. A página [Conceitos básicos](./docs/pt/architecture.md) explica o papel de cada componente. Os requisitos do sistema variam conforme a camada utilizada. O PTY do Windows exige o Windows 10 versão 1809 ou posterior. Consulte a página de [compatibilidade](./docs/pt/compatibility.md).

Os arquivos a distribuir com um aplicativo para Windows dependem do uso de vinculação estática ou DLLs e da versão do ConPTY escolhida. Consulte as [condições de distribuição](./docs/pt/reference/distribution.md).

---

## Primeiros passos

O [guia de introdução](./docs/pt/getting-started.md) ajuda você a escolher o ambiente e a configuração. Para compilar a partir do código-fonte, consulte [Compilação e instalação](./docs/pt/building.md).

Para aprender enquanto desenvolve um aplicativo, escolha o tutorial que melhor se adapta ao seu objetivo.

- [Integrar um terminal com o boxrig UI](./docs/pt/step-by-step/step-by-step-ui.md)
- [Criar um terminal com o boxrig core](./docs/pt/step-by-step/step-by-step-core.md)
- [Executar o terminal de exemplo](./docs/pt/boxrig_term.md)
- [Emitir sequências de controle para testar os efeitos](./docs/pt/boxrig_emitter.md)

## Guias detalhados

O [índice da documentação](./docs/pt/index.md) reúne instruções de integração, guias por recurso e as especificações compatíveis. Comece pelo guia de introdução e consulte as páginas dos recursos de que precisar.

Você pode ajustar o tamanho do código do core e a memória consumida por terminal escolhendo os recursos usados pelo aplicativo. Para conexões com uma codificação diferente de UTF-8, registre um conversor por terminal. Consulte [Recursos e tamanho do core](./docs/pt/core-features.md) e [Como usar conversores de codificação](./docs/pt/encoding-hooks.md).

---

## Licença

O boxrig é distribuído sob a [licença MIT](./LICENSE). As bibliotecas e os arquivos incluídos na distribuição mantêm suas próprias licenças. Consulte o [guia de licenças de terceiros](./packaging/licenses/README_pt.md).
