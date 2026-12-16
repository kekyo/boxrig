# Examinar o design interno

[English](../../en/development/internals.md) · [العربية](../../ar/development/internals.md) · [Español](../../es/development/internals.md) · [Français](../../fr/development/internals.md) · [हिन्दी](../../hi/development/internals.md) · [日本語](../../ja/development/internals.md) · [한국어](../../ko/development/internals.md) · Português · [Русский](../../ru/development/internals.md) · [简体中文](../../zh-CN/development/internals.md)

Este documento é um material para desenvolvedores que modificam o boxrig, a fim de investigar o módulo alvo de alterações e suas dependências. Ele explica os limites que preservam a independência do core, o gerenciamento do estado do terminal e dos recursos de renderização, bem como os pontos de conexão das implementações por ambiente. Para os papéis e responsabilidades que o aplicativo em uso deve compreender, consulte [Conceitos Básicos](../architecture.md). Para a API pública, consulte [Índice da API](../reference/api.md).

## Módulo e direção de dependência

O core é responsável pelo estado do terminal e pela sequência de controle, e não possui janelas, PTYs ou fontes do SO. A UI comum utiliza a API pública do core, e as entradas e renderizadores específicos de cada ambiente se conectam à UI comum. A sessão conecta o core a um transporte não bloqueante.

```text
application
  ├─ X11 / GTK / Wayland / Win32 ─ UI ─ core
  └─ POSIX / Win32 transport ─ session ─ core
```

O tipo e as funções de utf8proc são encapsulados dentro do core. A UI comum e as implementações específicas por ambiente são compiladas sem `src/core` nem o caminho de inclusão de utf8proc. Essa fronteira é verificada por meio de um teste que cria uma UI própria usando apenas os artefatos públicos instalados, e pela verificação de símbolos não definidos no archive.

O utf8proc para processamento de Unicode, o libpng para imagens PNG e o zlib serão incorporados às bibliotecas estáticas do core. A independência do core refere-se à capacidade de manipular o estado do terminal sem se conectar a janelas do sistema operacional ou a dispositivos de entrada e saída. A forma de incluir as fontes dependentes pode ser verificada no [Makefile](../../../Makefile), e o tratamento na distribuição pode ser verificado nas [Condições de Distribuição](../reference/distribution.md).

## Análise e estado do terminal

[parser.c](../../../src/core/parser.c) é uma máquina de estados para sequências de bytes, e [screen.c](../../../src/core/screen.c) é responsável pela tela, pelo cursor, pelos atributos, pelo espaço em branco e pela edição. Como mantém o UTF-8 e os estados intermediários da sequência de controle, é possível obter o mesmo resultado mesmo dividindo a entrada em qualquer posição.

Ao gerar um terminal, especifica-se a configuração de capacidade e largura de caracteres, retornando como resultado ultrapassagem do limite, consumo parcial e espera de envio. A capacidade do histórico de rolagem pode ser alterada mesmo após a geração, sendo distinguida de configurações definidas no momento da geração, como a largura de caracteres. OSC/DCS/APC são tratados como processos com limite e terminação. Após concluir a leitura de especificações desconhecidas ou inválidas, retorna-se à análise normal.

A divisão de clusters de caracteres e a largura de coluna original são de responsabilidade do core. A família de fontes, o glifo, o ajuste, a exibição bidirecional e a largura em pixels são de responsabilidade da UI e do renderer. Os textos em composição do IME também utilizam a API pública de medição de caracteres e trocam o estado somente após o UTF-8 e a reserva terem sido totalmente bem-sucedidos.

## Gerenciamento de string, imagem e informações de renderização novamente

Distingue-se entre a linha física da tela e a linha lógica resultante da combinação de quebras de linha. Se o mesmo caractere continua a ser referenciado após a exclusão do histórico de rolagem, a divisão ou combinação de linhas, ou o redimensionamento, é determinado pelo identificador da linha e pela revision. Se a posição mantida se tornar inválida, o status é STALE.

A projeção, seleção, busca, monitoramento e reconhecimento do texto principal utilizam a mesma posição de caractere. A busca é retomada com o volume de processamento limitado, e a varredura inicial do monitoramento utiliza um snapshot inalterado. Os eventos futuros durante a varredura são mantidos com capacidade fixa. O recálculo do hash do conteúdo é restrito às linhas lógicas alteradas, e as células de todo o histórico não são lidas novamente a cada vez.

O reconhecimento de expressões regulares também inclui no custo de processamento a busca até o final da linha, a decodificação UTF-8, a resolução de fronteiras e a preparação do NFA. O histórico completo de não correspondências não é mantido como correspondência atual. Para saber como verificar o custo de processamento e o custo de armazenamento, consulte [Medição do processamento de caracteres](../text-workload-measurements.md).

A decodificação e o registro de imagens são tratados como uma transação, e nenhuma imagem válida é substituída antes do sucesso. Os recursos de imagem e o posicionamento são separados, e as áreas necessárias são desativadas usando a revisão do recurso compartilhado e a ordem de renderização. Para animações, o frame atual é obtido a partir de um relógio de aumento monótono, e todos os frames do atraso não são renderizados.

## Ordem de entrada, solicitação ao host e envio

O adapter por ambiente cria entradas de tecla lógica, ponteiro e IME comuns a partir dos eventos do SO. Ele determina para onde enviar atalhos, seleções, links e entradas para processos filhos, e não envia a mesma operação duas vezes. Os eventos de envio são adicionados de forma atômica. Se for WOULD_BLOCK, a mesma operação pode ser reintentada.

Os pedidos do host não chamam a API do SO durante o feed, mas são retirados da fila tipada. A espera pela resposta do OSC 52 possui uma fronteira para manter a ordem de envio, e entradas de teclado posteriores não antecipam as anteriores. Verifica-se a ordem de ID do pedido, consume e conclusão, e a conclusão ocorre apenas uma vez.

As notificações montam os fragmentos no core, determinam as condições de exibição e a frequência na policy, e as enviam ao SO no provider. O dispatcher assíncrono mantém as requisições e, mesmo em caso de cancelamento ou descarte, conclui tudo de uma só vez. Imagens externas também delegam o processamento ao host da mesma forma.

## Gerenciamento da UI e dos recursos de renderização

O modelo sincroniza as alterações no core. Cada visualização mantém seu próprio estado de decoração e renderização. Uma única visualização determina o número de linhas e colunas do terminal e as dimensões das células usadas pelo protocolo. As demais respeitam esses valores e rejeitam as configurações que impedem um novo cálculo do layout.

O processamento de quadros distingue alterações de modelo, posicionamento, recursos de renderização e apresentação. Se for possível manter a tela finalizada, apenas o present é reexecutado, e os caracteres não são rasterizados novamente. As opções de geração e as generation já confirmadas são separadas, para que estados incompletos não sejam confirmados em caso de falha ou retry.

O contexto GL, o dispositivo D3D e a vida útil e a geração do destino de saída são condições de invalidação dos recursos de renderização. Não é emitida uma instrução de liberação para o contexto perdido. Em vez disso, os recursos necessários são recriados no momento da recuperação. Não confunde-se a perda do dispositivo com a espera temporária por envio ou com a ausência de alocação.

## Pontos de conexão da implementação por ambiente

| Implementação | O que possui e pontos de conexão |
| --- | --- |
| Componente X11/Win32 | Janela filho ou local de empréstimo, adaptador de entrada, renderer. O aplicativo possui o pai, o loop de eventos e o process |
| Widget GTK | Layout do GTK e conexão ao frame. Ao ser descartado, o callback é interrompido, e o modelo e o terminal emprestados são liberados posteriormente pelo aplicativo |
| Wayland nativo | Subsurface assíncrono e buffer de renderização. Leitura/flush do display, role do pai e commit ficam do lado do aplicativo |
| sessão POSIX | Retorna para o aplicativo as condições de espera do fd não bloqueante |
| sessão Win32 | Conecta o pipe ConPTY síncrono a um processamento de leitura e escrita dedicado. O thread do aplicativo que faz o dispatch é o responsável por alterar o estado do terminal |

Em um alvo borrowed, as dimensões de toda a área de saída e a viewport do componente são separadas. Como o ponteiro subtrai o origem da viewport e as sugestões do IME somam o origem, a renderização e a entrada coincidem mesmo em disposições em que o origem não é 0. O processamento de subtração da largura da barra também se limita a uma única vez dentro do componente.

Ao descartar, interrompe-se o callback nativo, bem como as referências pendentes à área de transferência, ao IME e à renderização, e somente então os recursos sob posse são liberados. O display, o pai, o modelo e o terminal de propriedade do caller não são descartados do componente. As condições comuns de cada implementação são verificadas por meio do [frontend fixture](../../../tests/frontend_component_fixture.c) e da [matriz de correspondência](../../../tests/frontend_conformance_matrix.def) comuns.

## Documentos a serem verificados durante a alteração

Se você alterar a API pública, consulte o cabeçalho em questão no [Índice da API](../reference/api.md) e compare-o com a implementação atual e os testes de funcionalidade. Para as restrições da conversão de busca e as diferenças em relação às funcionalidades públicas, consulte a [Avaliação do Protótipo](../search-capability-prototype.md). Para o método de verificação após a alteração, consulte o [Procedimento de Teste](./testing.md).

Por favor, alinhe a descrição do cabeçalho público, os exemplos de uso da documentação e o comportamento esperado dos testes com a API após a alteração.

[Índice de Documentação](../index.md)
