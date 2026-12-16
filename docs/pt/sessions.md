# Conectar o terminal ao canal de comunicação

[English](../en/sessions.md) · [العربية](../ar/sessions.md) · [Español](../es/sessions.md) · [Français](../fr/sessions.md) · [हिन्दी](../hi/sessions.md) · [日本語](../ja/sessions.md) · [한국어](../ko/sessions.md) · Português · [Русский](../ru/sessions.md) · [简体中文](../zh-CN/sessions.md)

Para exibir a saída do shell e operar pressionando teclas, conecte o shell ao terminal por meio de um canal de comunicação. Ao usar a API de sessão, você pode passar os dados recebidos de PTY ou de um canal de comunicação personalizado para o boxrig core, e enviar de volta ao destinatário as entradas de teclas e as respostas do terminal. Para a exibição na tela, combine com o boxrig UI. Caso use apenas a comunicação, obtenha os resultados do core a partir do aplicativo.

## Processamento responsabilidade da sessão

A sessão é responsável por receber, analisar e gravar os dados aguardando envio. A espera por eventos da janela, a sincronização do modelo e a renderização são tarefas da aplicação. Há um limite para a quantidade de processamento por vez. Mesmo que uma grande quantidade de saída continue, o controle é devolvido ao loop de eventos.

O valor padrão é um buffer de retenção de recebimento de 4 KiB, com limite máximo de 64 KiB para leitura em uma única dispatch. Se o core interromper a recepção devido à falta de espaço, os dados não processados serão retidos. Para mais detalhes, consulte a [cabeçalho pública](../../include/boxrig/session.h).

## Conectar-se a um POSIX PTY

A seguir, está a função que conecta o `sh` a um terminal já criado. Defina também o tamanho inicial do terminal como 24 linhas e 80 colunas. O PTY e a sessão retornados em caso de sucesso devem ser mantidos pelo lado que faz a chamada, e liberados ao final.

```c
#include <boxrig/posix.h>

int connect_shell(boxrig_terminal *terminal,
    boxrig_posix_pty **pty_out, boxrig_session **session_out)
{
    char *arguments[] = { "sh", NULL };
    boxrig_session_config config = boxrig_session_config_default();
    *pty_out = NULL;
    *session_out = NULL;

    /* Start the shell and attach its PTY to the existing terminal. */
    if (boxrig_posix_pty_spawn(arguments, "xterm-256color", 24, 80,
            pty_out) != 0) return -1;
    if (boxrig_posix_pty_session_create(terminal, *pty_out, &config,
            session_out) != BOXRIG_SESSION_OK) {
        boxrig_posix_pty_destroy(*pty_out);
        *pty_out = NULL;
        return -1;
    }
    return 0;
}
```

Esta função é um trecho da parte que conecta a comunicação ao core gerado. Para um exemplo de execução que inclui a janela e o loop de eventos, consulte o [passo a passo para a UI](./step-by-step/step-by-step-ui.md).

Neste ponto, a saída do shell não está sendo exibida. Monitora-se o estado de leitura e gravação de `boxrig_posix_pty_descriptor()` e chama-se o dispatch descrito posteriormente. O `TERM` passado no momento da criação é definido no ambiente do processo filho. A biblioteca não lê `BOXRIG_TERM`.

Para compilar, são necessárias as dependências de vinculação das bibliotecas core, UI, session e POSIX, bem como de PTY. É possível verificar a conexão real no [Guia de Compilação](./building.md) e nos [Exemplos de Uso do POSIX](../../examples/boxrig_term/common/posix_application.c).

## Separar os resultados de inicialização e os resultados de término do POSIX

No momento em que `boxrig_posix_pty_spawn()` retornar `0`, o que fica confirmado é que foi possível gerar o processo filho. Use `boxrig_posix_pty_get_spawn_result()` para obter o preparo do terminal e o resultado do `exec`. Essa obtenção não aguarda e também não recupera o processo filho.

| Estado de inicialização | Processamento do aplicativo |
| --- | --- |
| `PENDING` | Aguardando leitura e desconexão de `boxrig_posix_pty_spawn_descriptor()` e obtendo novamente |
| `SUCCEEDED` | Encerrando o monitoramento do diagnóstico de inicialização. O monitoramento subsequente de execução e término será feito separadamente |
| `FAILED` | Processando o erro com `stage` e `error_number`, e concluindo a recuperação do filho |

O FD de diagnóstico é possuído pelo PTY e mantém o mesmo FD até ser descartado. Não realize leituras diretas, calls de close nem alterações de flags. Após o estado ficar definido, remova o registro de espera. Para a verificação de sucesso, utilize o término de um [pipe com close-on-exec especificado](https://www.man7.org/linux/man-pages/man2/pipe.2.html). O sucesso do início não garante que o aplicativo esteja pronto nem que continue funcionando posteriormente.

Se você também desejar receber o erro de preparação no lado do processo pai em uma estrutura, use `boxrig_posix_pty_spawn_with_diagnostic()`. Se o valor de retorno for `-1`, a causa será registrada em `errno` e no diagnóstico do chamador, e o PTY e o processo filho não serão retornados. Se for `0`, o diagnóstico inicial será `PENDING`, e os resultados subsequentes poderão ser obtidos a partir do PTY retornado. O preparo no lado do processo pai é um processo síncrono. A área necessária para as variáveis de ambiente e para a busca no PATH também é preparada antes do fork.
O TERM do filho é definido sem alterar o TERM do pai, e o tratamento da busca no PATH e de scripts executáveis sem shebang equivale a `execvp()`. Se você alterar as variáveis de ambiente de um processo em outro thread, serialize esta chamada de inicialização e o processo de alteração.

Para um comando inexistente, o diagnóstico indica `FAILED`, `EXEC` e `ENOENT`. Para um comando iniciado com sucesso que termina com o código 127, indica `SUCCEEDED`. Nos dois casos, o processo filho termina com o código 127, portanto esse código por si só não permite distingui-los. Use apenas uma função para recolher o estado do processo filho, seja `boxrig_posix_pty_wait()` ou `waitpid()` no aplicativo. O diagnóstico final permanece disponível após essa operação. A destruição do PTY fecha a extremidade mestre e o descritor de diagnóstico.

## Conectar-se a um PTY Win32

No Windows, cria-se uma pseudo-console com a [PTY API](../../include/boxrig/win32/pty.h) e ela é passada para `boxrig_win32_pty_session_create()`. O [exemplo executável](../../examples/win32/pty.c) inclui o diagnóstico de falha na geração, o processo filho, o envio e recebimento, até o término.

A sessão Win32 possui uma função dedicada, `boxrig_win32_pty_session_dispatch()`. Para o modo de espera, utiliza-se `boxrig_win32_pty_session_activity_handle()`, aguardando em conjunto com as mensagens da janela. O worker de leitura e escrita é gerenciado pela biblioteca, mas a atualização do estado do terminal é realizada pelo thread que chama o dispatch.

A seleção do ConPTY na versão incluída com o SO é a configuração do PTY. Para o diagnóstico, permanecem registrados o método selecionado, a fase de tentativa e o motivo do fracasso. Não tente adivinhar se a geração foi bem-sucedida com base apenas na versão do Windows.

O diagnóstico de inicialização e o resultado de encerramento são mantidos separadamente. O diagnóstico retornado por `boxrig_win32_pty_spawn_with_config()` inclui o estágio de falha, o erro Win32, o HRESULT retornado pelo ConPTY e o andamento do fallback. O sucesso indica apenas o sucesso de `CreateProcessW()`, e não garante que o aplicativo esteja disponível ou que continue em execução posteriormente.
Consulte também o [Contrato dos resultados gerados pela Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw).

Para monitorar o término, use o HANDLE emprestado obtido com `boxrig_win32_pty_process_handle()`. Após verificar o estado signaled com `from_win32_handle()` do Cardio, etc., obtenha o código de saída do processo com `GetExitCodeProcess()`. O término normal 127 não indica falha na inicialização. O código de saída 259 também é o resultado real de término, caso esteja em signaled.
Comparar 259 com `STILL_ACTIVE` por si só pode fazer com que o programa continue aguardando mesmo após o término. Trata-se de uma observação presente na [Descrição dos valores de término da Microsoft](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getexitcodeprocess). Após concluir ou cancelar a espera, descarte o PTY e não feche diretamente o HANDLE emprestado.

Os drivers que verificam separadamente a inicialização e o encerramento estão em [POSIX](../../tests/test_posix_spawn.c) e [Win32](../../tests/win32/test_pty_spawn.cpp). Nessas APIs em C, a inicialização e a limpeza em caso de falha são operações síncronas.

## Iniciar e interromper a partir da GUI

[Driver de inicialização do C++20](../../examples/pty_spawn/main.cpp) é um exemplo de execução que opera processos filhos com Start e Cancel. É possível verificar separadamente o fracasso na inicialização, o término do processo filho e a recuperação de recursos após o cancelamento. A saída do processo filho é lida e o número de bytes é exibido. A tela do terminal e a entrada interativa não são fornecidas.

```sh
make example-pty-spawn
build/examples/pty_spawn /bin/sh -c 'read value'
# Executar uma vez, exibir o resultado da conclusão e fechar.
build/examples/pty_spawn --once /bin/sh -c 'exit 127'
```

A versão para Linux usa GTK3 e aguarda o término do processo filho com [pidfd](https://man7.org/linux/man-pages/man2/pidfd_open.2.html). São necessários o Linux 5.3 ou posterior e uma libc que forneça `sys/pidfd.h`. As versões amd64/i686 do MinGW são geradas com `make example-pty-spawn-win32`. No Windows, toda a linha de comando é passada como um único argumento. Por exemplo, `pty_spawn.exe --once "cmd.exe /d /c exit 259"`. Este GUI usa o ConPTY da versão do sistema.

[Proprietário da operação](../../examples/pty_spawn/operation.h) aceita apenas uma inicialização por vez e rejeita o próximo pedido enquanto estiver recuperando recursos. Cancel é um pedido de cancelamento, e não a conclusão da parada. Ele aguarda a conclusão da função de SO síncrona já iniciada, encerra os filhos gerados, se necessário, recupera os recursos de E/S e de PTY e, somente então, notifica `finished`. Notificações `ready` tardias antes do cancelamento são descartadas na verificação de geração. Mesmo ao fechar a janela, o dispatcher só pode ser encerrado após a conclusão da recuperação.

Para o processamento síncrono, utiliza-se [Cardio's `promises::start_new()`](../../deps/cardio/README.md). Ao coletar a saída no Win32, o ConPTY é fechado enquanto outra operação de leitura continua a ler o pipe síncrono. Se a saída for descartada, a ordem é que o destroy do PTY feche primeiro o pipe de saída. Essa distinção também é necessária em versões antigas do Windows, quando `ClosePseudoConsole()` aguarda a liberação da saída.
Consulte a [Descrição do processo de encerramento da Microsoft](https://learn.microsoft.com/en-us/windows/console/closepseudoconsole).

## Conectar a um canal de comunicação exclusivo

Quando usar sockets ou similares, registre operações de leitura e escrita não bloqueantes em `read` e `write` de `boxrig_session_transport`. Os significados do valor de retorno e do volume transferido são os seguintes

| Resultado | Volume de transferência | Significado no lado do aplicativo |
| --- | --- | --- |
| `BOXRIG_TRANSPORT_OK` | 1 byte ou mais | Retorna apenas o intervalo que pôde ser efetivamente transferido |
| `BOXRIG_TRANSPORT_WOULD_BLOCK` | 0 | Espera até o próximo aviso de gravação/leitura |
| `BOXRIG_TRANSPORT_CLOSED` | 0 | O outro lado fechou essa direção |
| `BOXRIG_TRANSPORT_ERROR` | 0 | Erro de comunicação que impede a continuação |

Não aguarde dentro do callback. O `resize` é opcional. Ao registrar o `destroy`, a sessão passa a possuir o contexto do canal de comunicação, e ele é chamado uma única vez no momento da destruição. Se não for registrado, ocorre um empréstimo, de modo que o contexto permanece vivo por mais tempo do que a sessão.

## Avançar com o modo de espera e a transmissão/recepção

1. Obtém solicitações de leitura, gravação e dispatch imediato a partir de `boxrig_session_interests()`.
2. Enquanto `INTEREST_DISPATCH` existir, o dispatch é realizado antes de entrar em espera. Os dados retidos são reprocessados mesmo quando `READY_NONE`.
3. Fora isso, aguarda em sincronia com os prazos do canal de comunicação e dos eventos da janela, da intermitência, etc.
4. Passa o estado real de preparação para `boxrig_session_dispatch()`. Se for `core_blocked`, processa a fila de envio e as requisições ao host para liberar recursos.
5. Após a atualização do terminal, chame `boxrig_ui_model_synchronize()` e realize a renderização dos componentes.

O espaço em disco pode não ser recuperado apenas com o reprocessamento de `INTEREST_DISPATCH`. Se o mesmo processamento for repetido sem avançar com as solicitações ou envios do host, formar-se-á um loop sem progresso. Na Win32, essa ordem também é a mesma, mas, em vez de passar argumentos no estado de preparação, utiliza-se um dispatch dedicado.

## Redimensionamento e encerramento

O número de linhas e colunas definido é refletido tanto no destino de comunicação quanto no terminal por meio de `boxrig_session_resize()` e, no Win32, por meio de `boxrig_win32_pty_session_resize()`. Mesmo que a alocação no lado do core falhe após a alteração de tamanho do PTY externo, a alteração externa não pode ser desfeita. Erros de redimensionamento são tratados como impedindo a continuação da sessão.

`peer_closed` indica não apenas o fechamento do canal de comunicação, mas também o término da recepção em andamento e do processamento do final da entrada. No POSIX, o processo filho é aguardado conforme necessário antes de liberar o PTY. A simples eliminação da sessão não libera o PTY que esteja emprestado.

A exclusão de uma sessão Win32 interrompe o worker e fecha a console simulada, mas o próprio objeto PTY emprestado é excluído separadamente. Em ambos os ambientes, exclua a sessão antes do terminal e do PTY. O ciclo de vida do lado da UI está resumido em [Conceitos Básicos](./architecture.md#propriedade-e-encerramento).

## Mover o terminal em execução para outro processo

Um ponto de verificação é um dado que inclui a tela e o histórico de rolagem do terminal, o modo de entrada, os caracteres e as sequências de controle em recebimento, as sequências de bytes não enviadas e a imagem Kitty finalizada. O aplicativo envia esses dados para um destino confiável e pode retomar as operações com o mesmo interlocutor de comunicação. O modelo de exibição, os widgets e o cache de renderização são criados no destino. Não é necessário chamar a API de ponto de verificação em operações normais de leitura e escrita. [API do terminal](../../include/boxrig/terminal.h)

No local de origem e no local de destino, use `BOXRIG_FEATURE_CHECKPOINT=1` e alinhe as configurações de tela, parser, compactação do histórico de rolagem, imagens, monitoramento e reconhecimento de caracteres. O valor de retorno ao carregar um formato antigo ou dados com essas configurações diferentes é `BOXRIG_STATUS_INVALID_ARGUMENT`. O conversor de codificação de caracteres externo deve confirmar a recepção e o envio antes do salvamento, enviar completamente a saída e só então desativá-lo, registrando-o novamente no local de destino. [Alternar conversor de codificação de caracteres](./encoding-hooks.md#alterar-a-codificação-de-caracteres-durante-a-conexão)

1. Na loop de eventos do proprietário anterior, interrompe a entrada de teclas, o redimensionamento, o temporizador e novas leituras. Se houver dados recebidos pendentes na sessão, conclui a resposta a solicitações do host e as gravações aguardando envio e, em seguida, dispara com `BOXRIG_SESSION_READY_NONE`. Processa os eventos de monitoramento e reconhecimento e remove as regras que estavam registradas.
2. Chama-se `boxrig_session_export_checkpoint()` e recebem-se os dados, o comprimento e o sinalizador de término da recepção. Se for `BOXRIG_STATUS_BUSY`, é possível retomar o antigo proprietário. Solicitações de área de transferência pendentes, imagens ou notificações em divisão, etc., serão reintentadas após o processamento ser concluído pelo antigo proprietário. Se você gerenciar o canal de comunicação por conta própria, também processe os dados em espera de envio e recebimento do lado do aplicativo e poderá usar `boxrig_terminal_export_checkpoint()`.
3. Especifique o mesmo limite de capacidade no destino e chame `boxrig_terminal_import_checkpoint()`. Ao passar o canal de comunicação e o sinalizador de término da recepção para `boxrig_session_create_resumed()`, é possível continuar a gravação a partir do conteúdo não enviado. Se a entrada já tiver terminado, também não será necessária uma nova leitura. O remetente libera o buffer de transferência com `boxrig_checkpoint_free()`.
4. Cria-se uma visualização com o número de linhas e colunas original no destino de movimentação. O aplicativo configura o callback de medição da largura da fonte, o relógio monótono, a seleção e as regras de monitoramento. Para a seleção, pode-se usar o `boxrig_text_range` salvo. Se desejar retomar o monitoramento do texto a partir dos novos itens, especifique `BOXRIG_TEXT_MONITOR_FUTURE_ONLY`. Como a primeira varredura do reconhecedor também abrange o texto existente, caso as notificações tenham efeitos colaterais, verifique a correspondência com a área já processada pelo aplicativo.
5. Quando a preparação do destino estiver concluída, altere o proprietário, e somente o novo proprietário retomará a comunicação e a entrada. Se houver falha antes da confirmação, reregistre a regra de monitoramento no proprietário anterior, e será possível retomar o temporizador e a comunicação. Se a resposta após a confirmação for perdida, verifique o ID da sessão e a geração de propriedade no aplicativo antes de retomar a operação. Caso o número de linhas e colunas do destino mude, notifique o parceiro de comunicação aqui.

No local PTY do Linux, é possível transferir o FD mestre por meio de um socket de domínio Unix. Após a transferência, o novo proprietário lê e escreve diretamente no FD, e o processo que iniciou o shell o recupera apenas uma vez ao finalizar. Para conexões da biblioteca SSH e para a transferência de ConPTY no Windows, são necessários procedimentos específicos para cada aplicativo. Em uma configuração em que a comunicação SSH é continuada pelo processo original, a comunicação entre processos também é adicionada à entrada e saída após a transferência. [Transferência de FD no Linux](https://man7.org/linux/man-pages/man7/unix.7.html), [Recuperação do processo filho](https://man7.org/linux/man-pages/man2/waitpid.2.html)

Com `make test-pty-handoff`, é possível testar a operação e o redimensionamento do shell transferido para outro processo, a realocação de volta ao processo original e o retorno caso o destino tenha terminado antes da troca. O atraso de entrada e a saída em grande volume em local PTY podem ser medidos com `make measure-checkpoint-pty`, e o tempo desde a transferência até a primeira renderização pode ser medido com `make measure-checkpoint-draw`. [Exemplo de execução de realocação de PTY](../../examples/pty_handoff/main.c)

Em uma máquina Linux com Core i9-12900KS, fizemos 5 medições por configuração. Testamos, em ordem, a conexão direta, a conexão direta após a transferência do descritor de arquivo (FD) e a retransmissão contínua. Para 400 envios de 1 byte, o percentil 95 do tempo de ida e volta foi de 9,9, 8,2 e 18,8 µs, respectivamente. O terminal processou 8 MiB de saída a 1,193, 1,186 e 1,191 MiB/s. Cada resultado é a mediana de 5 medições. Em um terminal de 24 linhas e 80 colunas, o tempo mediano para transferir 10.000 linhas de histórico e uma imagem de 768 KiB, concluir a primeira renderização com PangoCairo no destino e receber a resposta foi de 44,7 ms. Aplicativos Linux que gerenciam um shell em execução podem transferir o FD diretamente. Meça no próprio aplicativo o tempo via SSH ou até a exibição na área de trabalho.

[índice da documentação](./index.md)
