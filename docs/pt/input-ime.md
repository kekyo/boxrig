# Conectar entrada e IME

[English](../en/input-ime.md) · [العربية](../ar/input-ime.md) · [Español](../es/input-ime.md) · [Français](../fr/input-ime.md) · [हिन्दी](../hi/input-ime.md) · [日本語](../ja/input-ime.md) · [한국어](../ko/input-ime.md) · Português · [Русский](../ru/input-ime.md) · [简体中文](../zh-CN/input-ime.md)

Ao usar os componentes padrão da boxrig UI, é possível operar o terminal com teclado e mouse e exibir texto em composição e sugestões do IME. O recebimento de entrada do SO é responsabilidade dos componentes, e o boxrig core converte a entrada em uma sequência de bytes compatível com o modo do terminal. O aplicativo passa essa sequência de bytes ao destinatário da comunicação, por exemplo, em uma sessão.

Ao criar um caminho de entrada personalizado, conecte-o distinguindo a entrada de teclado normal, a string confirmada e a colagem. Após explicar a entrada normal do terminal, explicaremos a conexão a um documento de edição no qual o aplicativo possui o corpo do texto.

## Receber teclas, mouse e colagem

As teclas recebidas de forma própria são passadas ao core como `boxrig_key_event`, e o mouse como `boxrig_mouse_event`. A seguir, está a função que adiciona o `日本語` já definido à fila de envio do terminal criado. Este é um exemplo de chamada a partir da recepção de entrada própria. Não é necessário chamá-la sobrepostamente à entrada que já foi processada por componentes padrão.

```c
#include <boxrig/terminal.h>

boxrig_status commit_text(boxrig_terminal *terminal)
{
    const char text[] = "日本語";
    return boxrig_terminal_send_text(terminal, text, sizeof(text) - 1);
}
```

Se for bem-sucedido, será adicionado à fila de envio. O `日本語` não é exibido diretamente na tela. O conteúdo recebido e respondido pelo destino da comunicação é refletido na tela. Se for `WOULD_BLOCK`, após prosseguir com o envio, tente novamente a mesma entrada de confirmação apenas uma vez.

A colagem utiliza as etapas BEGIN, CHUNK e END. Cada chunk deve conter caracteres UTF-8 completos. As configurações de quebra de linha para cópia e colagem nativas, bem como para envio e recebimento, estão reunidas em [Configurações de envio e recebimento](./terminal-io.md).

## Exibir texto em composição e candidatos

O texto em composição é sobreposto à exibição como composição. Isso ocorre porque, ao escrever em uma célula do terminal, ele deixa de ser possível distingui-lo da saída proveniente do destino da comunicação. O componente padrão também ajusta a exibição do cursor e a posição das sugestões de acordo com o IME. Nas sugestões dentro do terminal do fcitx 4, o texto em composição também é exibido no mesmo painel das sugestões.

As diretrizes de exibição de candidatos são AUTO, SYSTEM e CLIENT. Mesmo que se deseje CLIENT, se o caminho de entrada não puder fornecer candidatos, a exibição dentro do aplicativo não estará disponível. A configuração desejada, o candidate owner real e o motivo serão verificados a partir do diagnóstico.

## Selecionar caminho de entrada

| Ambiente | Principais caminhos de entrada | Informações a verificar |
| --- | --- | --- |
| X11 nativo | XIM | Estado da conexão, proprietário da entrada, proprietário dos candidatos |
| GTK 3/X11, GTK 3/4/Wayland | GtkIMContext, IBus direto, fcitx 5/4 direto | route, reason, direct de `get_ime_state()` |
| GTK 4/X11 | GtkIMContext | Módulo GTK selecionado |
| Wayland nativo | text-input do compositor, IBus direto, fcitx 5/4 direto | caminho de entrada do contexto e direct, diagnóstico de candidatos a componentes |
| Win32 | IMM, conexão TSF para documentos editáveis | capacidade de entrada, possibilidade de retransformação ou edição |

A diretriz padrão para GTK e Wayland nativo é AUTO. No GTK, prioriza-se o `GTK_IM_MODULE` especificado e o módulo fcitx já selecionado pelo GTK, delegando a entrada ao GTK. Ambientes Wayland que o GTK consegue processar também são alvo da delegação. Quando uma conexão direta é necessária, são detectados o IBus e o fcitx 5/4. O X11 nativo continua a usar o XIM.

O AUTO do Wayland nativo prioriza a entrada via compositor quando a diretriz de candidato for diferente de CLIENT e a text-input-v3 version 2 estiver disponível. Se CLIENT for especificado, busca-se uma conexão direta. Se o caminho de entrada for fixado em WAYLAND, essa especificação é mantida.

No AUTO de conexão direta, são utilizadas, na ordem, o módulo GTK aplicado a esse host, `XMODIFIERS` e o endereço explícito, como pistas de seleção. O endereço explícito é `IBUS_ADDRESS` do IBus e `FCITX_DBUS_ADDRESS` da versão 4. O Wayland nativo não consulta `GTK_IM_MODULE`. Como o nome do módulo `fcitx` e `@im=fcitx` representam tanto a versão 4 quanto a versão 5, verifica-se o serviço em execução para escolher a geração.

Quando não há pistas e vários serviços independentes estão em execução, a prioridade inicial é fcitx 5, IBus e fcitx 4. Serviços compatíveis do mesmo provedor não são contabilizados como duplicados, e a conexão direta do sistema 5 é priorizada. Mesmo que outro serviço apareça após a seleção, o método de conexão em uso é mantido. O daemon não é iniciado para detecção.

O aplicativo pode especificar a geração com `BOXRIG_GTK_IME_FCITX5`/`BOXRIG_GTK_IME_FCITX4` do GTK e `BOXRIG_WAYLAND_IME_FCITX5`/`BOXRIG_WAYLAND_IME_FCITX4` do Wayland nativo. O IBus também é alvo de especificação explícita. Caso o destino de conexão direta especificado não esteja disponível, em vez de alternar para outro destino de conexão direta, utiliza-se o caminho de entrada do framework. A especificação explícita para GTK 4/X11 também é delegada ao módulo correspondente do GTK. O modo de renderização e a política de IME são escolhidos separadamente.

O fcitx 4 utiliza o destino de conexão correspondente ao número de exibição do `DISPLAY`. Se o `DISPLAY` não existir, o valor é 0. Ao definir `FCITX_DBUS_ADDRESS`, essa адреса é priorizada, e mesmo que seja inválida ou não seja possível estabelecer a conexão, não ocorre a troca para outra адреса. Se não houver especificação, o fcitx 4 verifica as informações de conexão e o bus de sessão salvos. Não carregue as variáveis de ambiente de outra sessão de login. [Informações de conexão do fcitx 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxconnection.c)

O `direct` do diagnóstico contém o método selecionado, o estado da conexão, o motivo da seleção, conflitos de configuração, múltiplos candidatos, a presença ou ausência de serviços compatíveis, além do número de requisições, erros e contextos. `CONNECTING` indica detecção ou conexão em andamento. `UNAVAILABLE` indica que o serviço-alvo não está disponível. Se for `DISABLED`, a tarefa foi delegada ao framework. Mesmo em `READY`, a entrada pode aguardar até que a geração do contexto para cada destino de entrada seja concluída. Não determine o caminho em uso apenas pelo nome da configuração. Verifique route e `direct.backend`.

O candidato a cliente do fcitx 5 exibe as strings de sugestão da página recebida, bem como as strings auxiliares acima e abaixo. Ele lida com o número de sugestões dentro da página, a posição de seleção e a existência de páginas anteriores e posteriores, mas não estima o número total de sugestões nem o número absoluto da página.

No fcitx 4, o texto em composição, o cursor, as sugestões e as informações auxiliares superiores e inferiores são exibidos em um único painel de string. É possível selecionar as sugestões pelo teclado e realizar operações de navegação entre páginas, confirmação e cancelamento. A destaque de seleção e a decoração de sílabas para sugestões individuais que não estão incluídas nas notificações não são reproduzidas. As strings das sugestões são exibidas sem divisão, e o número de sugestões para diagnóstico é 0. O destino de renderização próprio utiliza o formato `STRING_PANEL` de `boxrig_ui_candidate_snapshot` e `panel_text`, `panel_preedit` e `panel_cursor`. A posição do cursor é em unidades de byte do UTF-8. [Notificação de sugestões do sistema 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/lib/fcitx-gclient/fcitxclient.c#L1097), [API de sugestões](../../include/boxrig/ui/candidates.h)

Na conexão direta com Wayland do sistema 4, o AUTO candidato seleciona o painel do cliente que pode ser renderizado. A posição quando SYSTEM é especificado depende da UI do sistema e não garante a disposição em todos os ambientes. Na exibição de SYSTEM do GTK 3/X11, é possível usar texto em composição decorado e candidatos do sistema. [Tratamento de coordenadas relativas do sistema 4](https://github.com/fcitx/fcitx/blob/4.2.9.9/src/ui/kimpanel/kimpanel.c#L488)

Em ambas as gerações, até receber uma notificação de candidato válida, o proprietário será reportado como NONE e o motivo como UNCONFIRMED. SYSTEM indica delegação à exibição do sistema e não é um valor que garanta que um pop-up seja efetivamente exibido. Como o caminho de compatibilidade com a série 4 do fcitx 5 contém implementações que não fornecem um painel de string, normalmente use AUTO ou uma especificação explícita da série 5. [Implementação de compatibilidade com a série 4 da série 5](https://github.com/fcitx/fcitx5/blob/5.1.12/src/frontend/fcitx4frontend/fcitx4frontend.cpp#L235)

Quando o destino da conexão é interrompido, o texto em composição e as sugestões são eliminados, e, mesmo ao se reconectar, a exibição antiga ou as teclas já enviadas não são reutilizadas. A confirmação ao perder o foco no sistema 4 segue a configuração do servidor. As instruções de operação contidas no painel não são enviadas como corpo da confirmação.

Para usar o candidato a cliente do fcitx 5 no X11, pode ser necessário o ajuste `FCITX_X11_USE_CLIENT_SIDE_UI=True` no lado do daemon. No Wayland também, as capacidades são ajustadas conforme o compositor e o ambiente de painel. Se os candidatos não forem exibidos, verifique as configurações e o diagnóstico do proprietário dos candidatos. [Ajuste das capacidades de exibição de candidatos do fcitx 5](https://github.com/fcitx/fcitx5/blob/5.1.7/src/frontend/dbusfrontend/dbusfrontend.cpp), [Guia oficial de configuração do Wayland](https://fcitx-im.org/wiki/Using_Fcitx_5_on_Wayland)

## Passar o documento de edição da aplicação

Como o conteúdo exibido no terminal é gerenciado pelo destino da comunicação, a exclusão ou substituição solicitada pelo IME não é substituída diretamente por alterações na célula do terminal. Em usos de editor em que o aplicativo é o proprietário do texto, parte do texto, o cursor, a seleção, o ID do documento e a revisão são disponibilizados para o documento editável da visualização.

A função `boxrig_ui_editable_document_publish_context()` copia a string circundante. A posição é a posição de byte absoluta em UTF-8, e o cursor e o ancoragem são posicionados em limites de caracteres. O texto em composição não é incluído no corpo do documento. Mesmo quando apenas a seleção é alterada sem modificar o corpo do documento, a geração no estado de entrada é atualizada separadamente.

Um pequeno exemplo de execução está no [documento de edição passo a passo](./step-by-step/step-by-step-ui.md). O [cabeçalho público](../../include/boxrig/ui/editable.h) descreve o tamanho, os limites e as condições para manter o estado anterior em caso de falha.

## Tratamento de confirmação e retransformação

Na edição síncrona, o callback do proprietário do aplicativo aplica a substituição solicitada apenas uma vez e aceita a nova revisão. Em caso de falha, o corpo do texto não é alterado. Não aguarde I/O, não crie loops de eventos aninhados e não altere nem descarte a visualização dentro do callback.

Na retransformação, o ID do documento alvo, a revisão e a seleção são fixados antes de prosseguir com a solicitação. O aplicativo extrai a solicitação de substituição retornada e a conclui aplicando-a, rejeitando-a ou usando uma solicitação anterior. Não aplique à documentação atual solicitações cujo corpo ou estado de entrada tenha mudado durante o processo.

O envio para um terminal comum e a substituição de documentos editados diferem no que diz respeito a para qual dos dois é passada a confirmação. É necessário não enviar a mesma confirmação para ambos.

No Win32, mesmo que a publicação de documentos periféricos e a retransformação da seleção sejam conectadas, a confirmação normal do IME é enviada para o PTY. Apenas registrar um callback comum de edição síncrona não altera esse destino de confirmação. Consulte a [tabela de correspondência do IME](./reference/platform-support.md#ime-notificações-área-de-transferência-acessibilidade) para verificar as diferenças entre cada caminho de entrada.

## Verificar as restrições de cada ambiente

A capacidade de obter strings periféricas, de editar de forma síncrona e de reconverter são habilidades distintas. Verifique se a API nativa, o IME, o caminho de entrada e o proprietário da edição do lado do aplicativo estão todos presentes.

O ponto de entrada das condições de compatibilidade é [Compatibilidade](./compatibility.md#string-periférica-do-ime-e-edição-síncrona), e a forma de escolha em tempo de execução é o [terminal anexo](./boxrig_term.md). Caso se deseje encerrar mantendo entradas em espera de processamento e o clipboard, desconecta-se o local de notificação de acordo com [Vida útil e encerramento](./architecture.md#propriedade-e-encerramento).

[índice da documentação](./index.md)
