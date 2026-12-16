# Intermitência de caracteres e cursor

[English](../en/blinking.md) · [العربية](../ar/blinking.md) · [Español](../es/blinking.md) · [Français](../fr/blinking.md) · [हिन्दी](../hi/blinking.md) · [日本語](../ja/blinking.md) · [한국어](../ko/blinking.md) · Português · [Русский](../ru/blinking.md) · [简体中文](../zh-CN/blinking.md)

No boxrig UI, é possível ativar a intermitência de caracteres e do cursor, bem como alterar o intervalo de cada um. Como as configurações são mantidas para cada visualização, o mesmo terminal pode ser exibido simultaneamente em uma tela com intermitência e em uma tela com exibição fixa.

Nos componentes padrão, o runtime de animação compartilhado na mesma loop de UI gerencia o relógio e a próxima notificação. O renderizador personalizado também possui uma API para avançar o relógio manualmente.

## Ativar a intermitência

A seguir, está a função que altera o tempo de visualização do cursor para 600 ms e o tempo de ocultação para 400 ms. Ela recebe a visualização da UI já conectada ao runtime da animação e continua o processamento normal de eventos e quadros. Para a preparação do runtime, consulte [Conexão a componentes padrão](#conectar-se-a-componentes-padrão). Caso você queira avançar o relógio de forma própria, consulte [Conexão ao processamento de espera](#conectar-se-ao-processamento-de-espera-personalizado).

```c
#include <boxrig/ui.h>

boxrig_ui_status set_cursor_timing(boxrig_ui_view *view)
{
    boxrig_ui_blink_config blink = boxrig_ui_blink_config_default();
    blink.cursor.visible_milliseconds = 600;
    blink.cursor.hidden_milliseconds = 400;
    return boxrig_ui_view_set_blink_config(view, &blink);
}
```

Quando o terminal e o style especificam um cursor com intermitência, a exibição e o ocultamento alternam nesse intervalo. Para caracteres, SGR 5 significa lento, SGR 6 significa rápido e SGR 25 significa desativado. Ao desativar a intermitência, os caracteres e o cursor são exibidos de forma fixa, mas o ocultamento explicitamente indicado pelo terminal não é desfeito.

## Intervalo e comportamento no foco

Por padrão, a intermitência de caracteres e do cursor está ativada. Para slow e o cursor, são 500 ms cada. Para rapid, são 150 ms cada. Cada tempo deve ser um número positivo, e a soma do par deve caber em `uint64_t`.

O cursor retorna à fase de visualização ao se mover, ao realizar entrada local e ao recuperar o foco. Ao perder o foco, ele fixa a visualização. A intermitência dos caracteres continua de forma independente do foco e para quando a visualização é ocultada. Ao ser exibido novamente, ele recomeça a partir da fase de visualização.

Na fase de ocultação de caracteres, os caracteres, os sublinhados e os traços de cancelamento desaparecem. O plano de fundo, as imagens, as bordas de seleção ou pesquisa e o texto a ser copiado não mudam.

## Conectar-se a componentes padrão

| Ambiente | Método de conexão |
| --- | --- |
| X11 | Crie um adapter com `boxrig_x11_animation_poll_create()` e passe-o para `animation_runtime` da config |
| Wayland | Use `boxrig_wayland_animation_poll_create()` da mesma forma |
| GTK 3/4 | O widget se conecta automaticamente ao contexto main do thread de criação |
| Win32 | O componente se conecta automaticamente às notificações do thread de UI que ele criou |

No X11 e no Wayland, a geração que não passa o runtime com a intermitência ativada retorna `UNAVAILABLE`. Se a intermitência não for usada, como no primeiro exemplo de string fixa, é possível desativar tanto o text quanto o cursor nas configurações de geração.

Do adaptador de polling, obtém-se o runtime com `boxrig_ui_animation_poll_runtime()`. Logo antes da espera, reflete-se o próximo prazo no timeout com `prepare_wait()`, e após a espera, o processamento é realizado com `dispatch()`. Ele é compartilhado entre múltiplos componentes, e o adaptador é liberado somente após todos os componentes serem descartados.

## Conectar-se ao processamento de espera personalizado

No scheduler próprio, implementa-se a obtenção do horário, a reserva única com prazo absoluto e o cancelamento. Durante a reserva, não se chama dispatch síncrono, e as notificações são entregues ao thread da UI proprietário. A geração da reserva é retornada tal como está, e as notificações de cancelamento são processadas somente após verificar se o registro ainda está ativo.

O [exemplo de relógio manual](../../examples/ui/animation_manual.c) verifica o estado ao passar o mesmo tempo monótono para o core e para a visualização. Caso não esteja conectado a um runtime compartilhado, obtenha os prazos tanto para a intermitência da visualização quanto para a animação de imagem e a renderização sincronizada do core, e reflita o prazo mínimo no modo de espera.

```sh
make build/tests/animation-scheduler-example build/tests/animation-manual-example
build/tests/animation-scheduler-example
build/tests/animation-manual-example
```

No [exemplo de agendador compartilhado](../../examples/ui/animation_scheduler.c), você pode verificar como duas visualizações lidam com pausas prolongadas, períodos em que ficam ocultas e notificações antigas.

## Vida útil do relógio e tratamento em caso de falha

Use valores absolutos em milissegundos de um relógio monotônico. Repetir o mesmo valor não tem efeito. Informar um valor anterior gera um erro. Após uma pausa longa, o cursor ou o texto avança para a fase atual da intermitência sem reproduzir os ciclos anteriores.

Quando se tenta atualizar um terminal ou uma visualização conectado a um runtime compartilhado em outro runtime ou com um relógio manual, o status é `BUSY`. Uma falha na reserva durante uma alteração de configuração mantém a configuração e a reserva anteriores. Em caso de falha na reserva em execução, verifique o status do runtime e o diagnóstico dos componentes.

No momento da conclusão, desconecte o local de notificação e remova a visualização antes de liberar o runtime. Não envie notificações tardias para ponteiros já descartados.

[API de Animação](../../include/boxrig/ui/animation.h), [API de Intermiteência](../../include/boxrig/ui/blink.h), [Índice da Documentação](./index.md)
