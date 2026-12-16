# Exibir a sequência de controle para verificar

[English](../en/boxrig_emitter.md) · [العربية](../ar/boxrig_emitter.md) · [Español](../es/boxrig_emitter.md) · [Français](../fr/boxrig_emitter.md) · [हिन्दी](../hi/boxrig_emitter.md) · [日本語](../ja/boxrig_emitter.md) · [한국어](../ko/boxrig_emitter.md) · Português · [Русский](../ru/boxrig_emitter.md) · [简体中文](../zh-CN/boxrig_emitter.md)

Ao usar o `boxrig_emitter`, você pode testar cor, cursor, imagens, entrada de teclas etc., um por um, e verificar a exibição e a resposta do terminal. É uma ferramenta CLI que exibe caracteres de verificação, sequências de controle e consultas, e pode ser executada em terminais que não sejam o boxrig. Se quiser conhecer os resultados da exibição, comece com os exemplos de execução curtos desta página. Se quiser verificar a interpretação da sequência de bytes enviada e a faixa de cobertura, prossiga para o guia de especificações no final.

## Compilar e Executar

A versão para Linux será criada com `make native`, e a versão para Windows com `make win32`. Se for apenas a ferramenta, é possível especificar diretamente o seguinte produto.

```sh
make build/boxrig_emitter/posix/boxrig_emitter
./build/boxrig_emitter/posix/boxrig_emitter --help
```

As versões para Windows são `build\boxrig_emitter\win32\amd64\boxrig_emitter.exe` e `i686\boxrig_emitter.exe`. Não é necessário que sejam da mesma ABI do terminal em que serão executadas, mas escolha a versão que possa ser executada no sistema operacional.

## Primeira verificação

A seguir, está um exemplo de como verificar o caractere de retrocesso em um terminal X11 do boxrig. É possível observar o resultado em que o C no final de `ABC` é removido, restando `AB`. Primeiro, crie também o `boxrig_term` no [guia de compilação](./building.md#compilar-para-linux).

```sh
./build/boxrig_term/x11/boxrig_term -- \
    ./build/boxrig_emitter/posix/boxrig_emitter -t backspace
```

O caso, após exibir `ABC`, remove o C final usando BS e um espaço em branco. Compare a descrição de `EXPECT` com a exibição de `BEGIN` a `END` e confirme que `AB` permanece. Para omitir a espera pelo Enter no final, adicione `--no-hold`.

```sh
./build/boxrig_emitter/posix/boxrig_emitter -t backspace --no-hold
```

## Escolher um caso

A seguir, está o comando para verificar em uma lista os casos utilizáveis, ler a descrição do Kitty graphics e, em seguida, executar esse caso. Ao executá-lo no terminal correspondente, é possível verificar a exibição que utiliza o envio e o posicionamento de imagens.

```sh
./build/boxrig_emitter/posix/boxrig_emitter --list
./build/boxrig_emitter/posix/boxrig_emitter --describe kitty-image-static
./build/boxrig_emitter/posix/boxrig_emitter -t kitty-image-static
```

`--list` enumera o nome, a categoria e o tipo de entrada/saída, e `--describe` exibe o resultado esperado e a operação. Para `-t`, especifique um único nome. A seguir, um exemplo de exibição de `kitty-image-static` com `boxrig_term`.

![Exemplo de exibição dos Kitty graphics](../../images/kitty-image-static.png)

## Verificar saída e resposta

Verifique separadamente o fato de que a saída foi gerada e o resultado de que a visualização interpretou corretamente.

`output` é o caso em que se observa a exibição, `round-trip` é o caso em que se lê a resposta do terminal, e `interactive` é o caso em que o usuário insere teclas etc. `frontend` tenta operações que não podem ser realizadas apenas com a sequência de controle, como redimensionamento e texto em composição do IME.

`--no-hold` omite a espera no final. Não é uma especificação para automatizar consultas ou operações interativas em si. Mesmo que apenas a saída seja salva em um arquivo, não é possível verificar as respostas e a renderização do terminal. A verificação automática existente confere a saída real com os resultados do core em [tests/test_emitter.c](../../tests/test_emitter.c).

Os casos com `host-effect` também se relacionam a estados fora da tela, como título, área de transferência, notificações etc. `clipboard-write` altera o conteúdo para `boxrig clipboard fixture`, e `clipboard-read` retorna o conteúdo para o processo filho quando autorizado. A leitura do terminal anexado é recusada por padrão. Para notificações e imagens externas, são necessários `BOXRIG_ALLOW_NOTIFICATIONS=1` e `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`, respectivamente.

Mesmo que as permissões sejam definidas, o processo não terá sucesso se o destino não possuir a funcionalidade. Por exemplo, o terminal nativo do Wayland não conecta o provedor OSC 52. No Windows, a reemissão da sequência de controle por meio do ConPTY também tem impacto. Verifique também a [compatibilidade por ambiente](./reference/platform-support.md).

## Lista de Casos

O `--list` do arquivo executável é a lista atual. A seguir, estão todos os casos agrupados por finalidade.

| Uso | Nome do caso |
| --- | --- |
| Comunicação | `transport-bytes` |
| Caracteres | `text-ascii`, `text-cjk`, `text-combining`, `text-long-grapheme`, `text-ligatures`, `text-complex-scripts`, `text-bidi`, `text-emoji`, `text-ambiguous-width`, `text-invalid-utf8` |
| C0・ESC | `backspace`、`c0-controls`、`cancel-recovery`、`esc-indexing`、`character-sets`、`terminal-reset` |
| Cursor e Edição | `cursor-movement`, `character-editing`, `line-scrolling`, `tab-stops`, `erase-display`, `erase-line`, `selective-erase`, `margins`, `save-restore-soft-reset`, `cursor-style-protection` |
| Modo | `standard-modes`, `private-modes`, `alternate-screen-modes`, `title-stack` |
| Decoração e cor | `sgr-attributes`, `sgr-ansi-colors`, `sgr-extended-colors`, `sgr-underline-styles` |
| OSC | `osc-titles`、`osc-working-directory`、`osc-hyperlink`、`osc-palette`、`osc-dynamic-colors`、`clipboard-write`、`desktop-notification`、`desktop-notification-options` |
| Imagem | `kitty-image-static`, `kitty-image-external`, `kitty-animation-direct`, `kitty-animation-client`, `kitty-animation-loop`, `kitty-animation-compose` |
| Consulta | `query-cursor-position`, `query-device-status`, `query-device-attributes`, `query-modes`, `query-decrqss`, `query-colors`, `clipboard-read`, `notification-query`, `query-kitty-graphics`, `query-kitty-keyboard` |
| Entrada interativa | `input-key`, `input-application-cursor`, `input-application-keypad`, `input-kitty-keyboard`, `input-paste`, `input-focus`, `input-mouse`, `input-ime-commit` |
| Operações com janela | `frontend-resize`, `frontend-scrollback`, `frontend-font-zoom`, `frontend-ime-preedit` |
| Recuperação de estado não suportado | `safe-no-op`, `unsupported-recovery` |

## Guia para as especificações compatíveis

Consulte a [sequência de terminal](./reference/terminal-sequences.md) para os valores da sequência de controle e da resposta, a [especificação de imagem](./reference/graphics.md) para o formato de imagem e o limite, e a [compatibilidade por ambiente](./reference/platform-support.md) para as condições de SO, IME e renderização. As configurações do boxrig_term estão na [terminal inclusa](./boxrig_term.md).

[Índice de Documentação](./index.md)
