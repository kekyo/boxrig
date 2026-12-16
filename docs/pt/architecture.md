# Conceitos Básicos do boxrig

[English](../en/architecture.md) · [العربية](../ar/architecture.md) · [Español](../es/architecture.md) · [Français](../fr/architecture.md) · [हिन्दी](../hi/architecture.md) · [日本語](../ja/architecture.md) · [한국어](../ko/architecture.md) · Português · [Русский](../ru/architecture.md) · [简体中文](../zh-CN/architecture.md)

Ao usar o boxrig, é possível criar aplicativos que incorporam um terminal em uma tela existente, ou programas que analisam a saída do terminal sem abrir uma tela. Escolha o boxrig core e o boxrig UI de acordo com o uso, e, quando for se comunicar com um shell etc., conecte o canal de comunicação. Nesta página, são explicados os processos que podem ser delegados à biblioteca e as partes que devem ser providenciadas pelo aplicativo.

## Papéis do núcleo, da UI e de comunicação

O boxrig core interpreta a sequência de bytes recebida e gerencia caracteres, cores, cursor e o estado da tela e do histórico de rolagem. Como não depende do sistema de janelas nem de dispositivos de entrada e saída, mesmo em ambientes de exibição não suportados pelo boxrig UI, é possível realizar renderização própria utilizando os resultados do core. Também é possível salvar e pesquisar strings sem usar a tela, ou monitorar uma saída específica.

A boxrig UI é uma biblioteca para exibir o estado do core e receber entrada de teclas, mouse e IME. Ela utiliza janelas filhas X11 ou Win32, widgets GTK e superfícies filhas Wayland, permitindo posicionar o terminal em aplicativos existentes. Para a comunicação, adiciona-se uma sessão ou conecta-se o processamento de comunicação existente no aplicativo.

Na API pública, esses papéis são tratados pelos seguintes objetos.

| Componente | Função | O que o aplicativo deve fornecer |
| --- | --- | --- |
| `boxrig_terminal` do core | Interpreta os dados recebidos e mantém a tela, os atributos dos caracteres, o cursor e o histórico de rolagem | Dados recebidos e eventos de entrada. Obtenção e processamento do resultado |
| `boxrig_ui_model` | Transmite as alterações do terminal para cada visualização | Chamada de sincronização após a atualização do terminal |
| Visualizações e componentes da UI | Lida com o posicionamento de caracteres, renderização, seleção, IME etc. | Janela pai, posicionamento, processamento de eventos, momento de prosseguir com a renderização |
| `boxrig_session` | Prosseguir com o envio e recebimento entre o canal de comunicação não bloqueante e o terminal | Canal de comunicação, processamento em espera, diretriz de encerramento |

O X11, o GTK e o PTY não são necessários para a reutilização do core. Para o processamento de Unicode e a decodificação de imagens, incluímos utf8proc, libpng e zlib, que foram integrados à biblioteca do core. Consulte as [condições de distribuição](./reference/distribution.md#licenças-de-terceiros-e-fontes) para as condições de cada biblioteca.

## Dados do terminal até a tela

Por exemplo, se você quiser exibir "Hello vermelho", passe a sequência de controle de especificação de cor e a string para `boxrig_terminal_feed()`. O core interpreta a sequência de controle e salva o caractere e o atributo vermelho na célula. Essa sequência de bytes é interpretada da mesma forma, seja passada diretamente do aplicativo, como no [exemplo de implementação do README](../../README_pt.md#exemplos-de-implementação), seja recebida de um destino de comunicação.

Ao usar a UI, chame `boxrig_ui_model_synchronize()` em seguida e realize a renderização no processamento de quadros dos componentes. A renderização não ocorre automaticamente apenas com a inserção de dados.

```mermaid
flowchart LR
    child["Processo filho"] -->|"Bytes recebidos"| session["Comunicação"]
    session -->|feed| terminal["Estado do terminal"]
    terminal -->|synchronize| model["Modelo da interface"]
    model --> view["Visualização"]
    view -->|frame| window["Tela"]
```

Se você usar apenas o core, obtenha o caractere, a largura e os atributos da célula com `boxrig_terminal_get_cell()` e faça a renderização por conta própria. A célula é a unidade de armazenamento na tela. Como existem caracteres compostos e caracteres de largura maior, uma única posição de código Unicode nem sempre corresponde a uma célula.

## Dados do teclado até o envio

Entradas como teclas, mouse e colagem são passadas para `boxrig_terminal_send_*()`. O core gera os dados de envio de acordo com o modo de terminal atual. Por exemplo, a sequência de bytes a ser enviada para as teclas de cursor varia conforme o modo escolhido pelo programa no terminal.

A sequência de bytes gerada é retirada da fila de saída e enviada ao parceiro de comunicação. As respostas às consultas recebidas também são inseridas nesta fila de saída. Ao usar a sessão, é possível conectar processos que incluam escrita parcial e espera por envio.

Títulos de janela, área de transferência, notificações etc. não podem ser implementados apenas com as células da tela. As solicitações são obtidas do core e processadas de acordo com a política do aplicativo. Distinga as operações tratadas pelos componentes da UI das solicitações enviadas ao host.

## Modelo e múltiplas visualizações

É possível conectar múltiplas visualizações a um único terminal. O conteúdo do terminal é compartilhado, enquanto configurações pertencentes às visualizações, como seleção e cor de exibição, são gerenciadas individualmente. A função `boxrig_ui_model_synchronize()` distribui as alterações do terminal para todas as visualizações atuais.

O número de linhas e colunas do terminal é um. Quando várias janelas são conectadas ao mesmo terminal, especifica qual visualização determinará o número de linhas e colunas. Quando uma solicitação de redimensionamento for gerada por uma alteração de layout, altera o tamanho do terminal e do interlocutor de comunicação, e retorna ao componente o sucesso ou o fracasso do processamento.

A posição de rolagem faz parte do estado do terminal. Quando múltiplas visualizações referenciam o mesmo terminal, elas não possuem históricos de rolagem separados.

## Propriedade e Encerramento

Quem destrói o objeto gerado é definido para cada API. A relação comum é a seguinte

| Objeto | O que referencia | Condição para libertar |
| --- | --- | --- |
| Modelo de UI | terminal | Liberar primeiro a visualização conectada |
| Componente de UI | modelo, janela pai, conexão específica do ambiente | Não descartar o modelo e a janela pai enquanto estiverem em uso |
| Sessão | terminal e canal de comunicação | A propriedade do canal de comunicação segue o método de criação e as configurações |
| Referência de célula | dados de caracteres internos do terminal | Não manter além da próxima alteração do terminal |

Normalmente, libere os componentes, o modelo e o terminal nessa ordem e, em seguida, feche a janela pai ou a conexão de tela. Se a sessão estiver conectada a um terminal, encerre-a antes de descartar o terminal.

As operações devem ser realizadas basicamente a partir da mesma thread de propriedade. Não projete para alterar simultaneamente o mesmo terminal a partir de threads distintas ou de callbacks. Solicitações assíncronas, como transferências para o clipboard, devem ser concluídas ou canceladas de acordo com o procedimento de encerramento de cada componente.

## Parte implementada pela aplicação

Conecte o processamento de exibição e comunicação ao loop de eventos da aplicação. Enquanto houver processos pendentes, prossiga com eles e, em seguida, aguarde. Observe que, mesmo que a entrada e a saída estejam vazias, existem prazos para renderização e intermitência.

| Ação a ser realizada | Informação a ser verificada |
| --- | --- |
| Prosseguir a comunicação | É necessário processar leitura, escrita e entrada retida? |
| Atualizar a tela | Restam alterações no modelo, solicitações de renderização ou processamento adicional? |
| Alterar o tamanho | Número de linhas e colunas calculado a partir da configuração e notificação de conclusão do processamento |
| Responder à solicitação do host | Operações permitidas, resultados de sucesso, recusa ou não suportado |
| Encerrar | Solicitações incompletas e ciclo de vida dos objetos emprestados |

Mesmo no GTK 3/4, posicionar widgets e conectar comunicação e solicitações de quadros são coisas distintas. Os widgets GTK tomam emprestado o modelo e o terminal. No tratamento de encerramento do lado da aplicação, a vida útil de cada um é gerenciada.

No Win32, o aplicativo deve fornecer a janela pai e o loop de mensagens. Mesmo ao usar componentes filhos, o componente deve ser liberado antes da destruição do pai.

Mesmo ao lidar com estados comuns do terminal, o suporte a IME, área de transferência, transparência etc. varia conforme o ambiente. Verifique a combinação de componentes utilizados e funcionalidades necessárias em [Situação de Suporte](./compatibility.md).

Se você deseja aprender as implementações em sequência, prossiga para [passo a passo para a UI](./step-by-step/step-by-step-ui.md). Se deseja realizar renderização personalizada, prossiga para [passo a passo para o core](./step-by-step/step-by-step-core.md).

[Voltar ao índice da documentação](./index.md)
