# sequência de controle e protocolo de entrada

[English](../../en/reference/terminal-sequences.md) · [العربية](../../ar/reference/terminal-sequences.md) · [Español](../../es/reference/terminal-sequences.md) · [Français](../../fr/reference/terminal-sequences.md) · [हिन्दी](../../hi/reference/terminal-sequences.md) · [日本語](../../ja/reference/terminal-sequences.md) · [한국어](../../ko/reference/terminal-sequences.md) · Português · [Русский](../../ru/reference/terminal-sequences.md) · [简体中文](../../zh-CN/reference/terminal-sequences.md)

Operações como tornar os caracteres vermelhos, mover o cursor e alternar a tela podem ser especificadas por meio de sequências de controle enviadas ao terminal. A tabela a seguir mostra as sequências de controle interpretadas pelo core padrão e as sequências de bytes retornadas conforme a entrada ou consulta. Se `BOXRIG_FEATURE_EXTENDED_VT=0` for selecionado, é possível usar as sequências de controle para exibição de logs. [Sequências de controle utilizáveis em logs](../core-features.md#sequência-de-controle-utilizável-no-log)

Por exemplo, no [exemplo de exibição de texto vermelho no README](../../../README_pt.md#adicionar-um-terminal-a-um-aplicativo), utiliza-se a especificação de cor via SGR. Para testar a exibição com uma saída curta, consulte [boxrig_emitter](../boxrig_emitter.md). Para definir quebras de linha e codificação de caracteres a partir da API, consulte [Configurações de envio e recebimento](../terminal-io.md).

## Perfis compatíveis e notação

O boxrig, com base no ECMA-48, DEC VT e xterm, lida com as extensões do Kitty mostradas na tabela. Isso não significa que todas as funcionalidades de cada especificação estejam implementadas. Caso seja necessário um parâmetro não listado na tabela, verifique a compatibilidade por meio da API pública e dos testes.

| Notação | Sequência de bytes e significado |
| --- | --- |
| ESC | `0x1b` |
| CSI | `ESC [` |
| OSC | `ESC ]` |
| DCS | `ESC P` |
| APC | `ESC _` |
| ST | `ESC \` |
| Ps, Pm | Parâmetro numérico, coluna de parâmetros |

A sequência de controle = sequência de controle. Os espaços dentro da sequência de controle são delimitadores. No entanto, o SP de `CSI Ps SP q` é um byte de espaço real. As coordenadas da sequência de controle geralmente começam em 1, enquanto as linhas e colunas da API C começam em 0. As fontes da especificação são [sequência de controle do xterm](https://invisible-island.net/xterm/ctlseqs/ctlseqs.html), [teclado do Kitty](https://sw.kovidgoyal.net/kitty/keyboard-protocol/) e [notificações da área de trabalho do Kitty](https://sw.kovidgoyal.net/kitty/desktop-notifications/).

## Caracteres e C0

Por padrão, o UTF-8 é interpretado sequencialmente. Os caracteres recebidos em partes são mantidos até a próxima entrada, e colunas inválidas são tratadas como caracteres de substituição. Os caracteres de ligação e os emojis são mantidos em unidades de cluster de caracteres, com limite de 4.096 bytes por cluster. É possível escolher a largura ambígua entre 1 coluna, 2 colunas ou o número de colunas com base na largura de avanço da fonte. Para configurações e tratamento do alinhamento central, consulte [Fonte e disposição de caracteres](../fonts-and-layout.md). As configurações de compatibilidade são explicadas em [Configurações de envio e recebimento](../terminal-io.md), e o formatação com fonte em [Fonte e disposição](../fonts-and-layout.md).

| Entrada | Ação/Condição |
| --- | --- |
| BEL | Notificar o sino como um evento do host |
| BS | Voltar o cursor uma coluna. Não apagar o caractere |
| HT | Mover para a próxima posição de tabulação |
| LF, VT, FF | Quebra de linha. Se acompanha CR depende das configurações de quebra de linha recebidas e do modo |
| CR | Mover para o início da linha |
| SO, SI | Alternar para o conjunto de caracteres G1, G0 |
| CAN, SUB | Interromper a sequência de controle em análise e retornar à entrada normal |

## ESC e CSI

| Especificação | Comportamento | Condição |
| --- | --- | --- |
| `ESC 7`, `ESC 8` | Salvar e restaurar cursor e atributos | Incluindo também estados como origem e quebra de linha |
| `ESC D`, `ESC E`, `ESC M` | Mover para baixo, para a próxima linha, mover na direção oposta | Rolagem, se necessário |
| `ESC H` | Definir posição da tabulação | Coluna atual |
| `ESC ( 0`, `ESC ) 0` | Definir o conjunto de caracteres especiais DEC para G0 e G1 | Selecionar com SO/SI |
| `ESC ( B`, `ESC ) B` | Definir ASCII para G0 e G1 | Idem |
| `ESC =`, `ESC >` | Modo de aplicativo/normal do teclado numérico | Refletir no botão de envio |
| `ESC c` | Resetar o terminal | RIS |
| `CSI Ps A/B/C/D` | Mover para cima, para baixo, para a direita, para a esquerda | O valor omitido e 0 são 1 |
| `CSI Ps E/F/G/d` | Próxima linha, linha anterior, coluna absoluta, linha absoluta | O valor omitido e 0 são 1 |
| `CSI row ; col H/f` | Mover para matriz | Refletir o modo de origem e o espaço em branco |
| `CSI Ps @/P/X` | Inserção, exclusão e apagamento de caracteres | Não fragmentar caracteres largos |
| `CSI Ps L/M` | Inserção e exclusão de linhas | Dentro da área de rolagem |
| `CSI Ps S/T`, `CSI Ps ^` | Rolar para cima e para baixo | `^` também para baixo |
| `CSI Ps b` | Repetir o caractere anterior | REP |
| `CSI 0 g`, `CSI 3 g` | Cancelar posição atual e todos os tabulações | TBC |
| `CSI Ps J`, `CSI Ps K` | Excluir tela e linhas | 0 é para trás, 1 é para frente, 2 é tudo. `CSI 3 J` é a exclusão do histórico de rolagem |
| `CSI ? Ps J/K` | Excluir células não protegidas | Exclusão seletiva |
| `CSI top ; bottom r` | Definir margens superior e inferior | Intervalos inválidos não são aceitos |
| `CSI left ; right s` | Definir margens esquerda e direita | Quando o modo 69 está ativo |
| `CSI s`, `CSI u` | Salvar e restaurar o cursor | `s` quando o modo de margens esquerda e direita está desativado |
| `CSI ! p` | Reset suave | DECSTR |
| `CSI Ps " q` | Configuração de proteção de célula | Ativado em 1, desativado em 0/2 |
| `CSI 22 ; Ps t`, `CSI 23 ; Ps t` | Solicitação de salvamento e restauração do título | 0 para ambos, 1 para ícone, 2 para janela. O host salva o título |
| `CSI 8 ; rows ; columns t` | [Solicitação ao host para alterar o número de linhas e colunas](../host-integration.md#tratamento-de-solicitações-de-alteração-do-número-de-linhas-e-colunas) | Omissão de cada eixo é mantida, 0 para dimensões da tela. Permissão e dimensões reais são definidas pelo host |

O `CSI 0/4/5 i` de controle de impressora e o bloqueio/desbloqueio de memória são aceitos, mas não realizam nenhuma ação. Para especificações desconhecidas, após ler o terminal, retorna-se à exibição normal de caracteres.

## Modo, Tela e Rolagem

O modo normal é ativado/desativado com `CSI Ps h/l`, e o modo privado DEC com `CSI ? Ps h/l`.

| Modo | Comportamento visível para o usuário |
| --- | --- |
| 4, 20 | Modo de inserção, quebra de linha |
| ?1, ?66 | Teclas de cursor, modo de aplicação do teclado numérico |
| ?5, ?6, ?7 | Inversão de tela, movimento com margens como origem, quebra automática de linha |
| ?12, ?25 | Intermitência do cursor, exibição |
| ?47, ?1047, ?1048, ?1049 | tela alternativa, alternância com exclusão, salvamento do cursor, salvamento e alternância de tela |
| ?69 | Margens esquerda e direita |
| ?9, ?1000, ?1002, ?1003 | Rastreamento do mouse para X10, botão, arraste e movimento total. Exclusivos entre si |
| ?1004 | Envio do foco |
| ?1006, ?1016 | Coordenadas de célula do SGR, coordenadas de pixels físicos. Exclusivos entre si |
| ?1007 | Converter a roda na tela alternativa para teclas de cima e baixo do cursor |
| ?1034 | Meta de 8 bits |
| ?2004 | colagem entre colchetes |
| ?2026 | atualização síncrona |

1007 está desativado por padrão. Em uma tela alternativa com rastreamento de mouse desativado, converte um passo vertical da roda do mouse para as teclas para cima e para baixo, refletindo o DECCKM. Essa conversão não utiliza o teclado Kitty nem configurações de teclas personalizadas. É mantido em soft reset e na troca de tela, sendo desativado no RIS.

Mesmo durante a atualização síncrona, a análise da entrada continua, e a UI exibe a tela que foi finalizada por último. Se não for cancelada, a recuperação ocorre após 1.000 ms desde o início. A reconfiguração ou o redimensionamento não prorrogam o prazo. O fornecimento do relógio e o processamento de quadros utilizam a mesma base de animação da [intermitência](../blinking.md).

O histórico de rolagem da tela primária e o conteúdo da tela alternativa são independentes. Somente quando se rola para cima a partir da parte superior da tela, cobrindo a largura total na tela primária, é que aquela linha é salva no histórico de rolagem. O mesmo vale quando a parte inferior da área de rolagem está acima do rodapé fixo. A rolagem em áreas que não incluem a parte superior da tela, em áreas que abrangem apenas parte da esquerda ou da direita, e na tela alternativa não aumenta o histórico de rolagem. Durante o redimensionamento, o texto principal é reorganizado usando as informações de quebra de página.
Consulte [Obtenção, seleção e pesquisa de strings](../text.md) para as APIs que lidam com o histórico de rolagem, a seleção e a posição de linhas lógicas.

## SGR e cursor

`CSI Pm m` altera as propriedades dos caracteres seguintes. A alteração de cores para cada modo de renderização está separada em [Correção de cores de exibição](../color-filters.md).

| Especificação | Atributo/Desativação |
| --- | --- |
| 0 | Inicializar todos os atributos |
| 1, 2, 3 | Negrito, cor clara, itálico. Em 22, remover negrito e cor clara. Em 23, remover itálico |
| 4, 21, 4:1–4:5 | Sublinhado de linha simples, linha dupla, linha simples/linha dupla/linha ondulada/linha pontilhada/linha tracejada |
| 24, 4:0 | Remover o sublinhado |
| 5, 6 | Intermitência lenta, intermitência rápida. Em 25, remover ambas |
| 7, 8, 9 | Inversão, ocultação, sublinhado tracejado. Desativar em 27, 28, 29 |
| 30–37, 40–47 | 8 cores básicas para primeiro plano e plano de fundo |
| 90–97, 100–107 | 8 cores claras para primeiro plano e plano de fundo |
| 38, 48, 58 | Cores estendidas para primeiro plano, plano de fundo e sublinhado. Cores por índice `5;n`, cores RGB `2;r;g;b`. Também suporta separação por dois-pontos |
| 39, 49, 59 | Restaurar as cores de primeiro plano, plano de fundo e sublinhado para os valores padrão |

Em DECSCUSR, `CSI Ps SP q` usa 0/1 para um bloco piscante e 2 para um bloco fixo. Os valores 3/4 correspondem a um sublinhado piscante ou fixo e 5/6 a uma barra vertical piscante ou fixa. Consulte [Cursor e seleção](../decorations.md) para saber como a UI substitui essas opções e [Intermitência](../blinking.md) para configurar o intervalo.

## OSC・DCS・APC

O OSC termina em BEL ou ST. DCS, APC, PM e SOS terminam em ST, e o BEL interno não é tratado como terminador. CAN/SUB interrompe colunas no meio. Não é compatível com DCS, APC e ST de 8 bits C1.

| Especificação | Conteúdo e condições correspondentes |
| --- | --- |
| OSC 0/1/2 | Solicitação de alteração de ambos os títulos/nome do ícone/nome da janela |
| OSC 4/104 | Configuração/consulta/Cancelamento da paleta |
| OSC 7 | Notificar o host sobre o diretório de trabalho |
| OSC 8 | Hiperlink. Mantém `id` e URI, e também acompanha o histórico e o redimensionamento |
| OSC 10/11/12 | Configuração/consulta das cores de primeiro plano, plano de fundo e cursor padrão |
| OSC 110/111/112 | Desfazer alteração da cor padrão |
| OSC 52 | Solicitação de leitura e gravação na área de transferência |
| OSC 99 | Notificação da área de trabalho descrita posteriormente |
| DCS `$q` | Consulta à string de status. Consulte a seção seguinte |
| APC `G` | Kitty graphics. Consulte a [especificação de imagem](./graphics.md) |

A cor está no formato `#RGB`, com 1 a 4 dígitos para cada componente, ou no formato `rgb:R/G/B`. Não há correspondência com nomes de cores. Para a consulta `?`, retorna `rgb:rrrr/gggg/bbbb`.

O link do OSC 8 é independente do SGR, e o core não é aberto automaticamente. O limite total de armazenamento de URI e id é de 1 MiB por padrão, e, para especificações nas quais não é possível registrar, o link não será ativado. A operação de abertura e as permissões são de responsabilidade da [Integração com Host](../host-integration.md).

O OSC 52 aceita os destinos `c,p,q,s,0〜7`. Se omitido, o valor é `0`. A escrita é lida como Base64 estrito, e conteúdo inválido resulta em uma solicitação de escrita vazia. `?` é uma solicitação de leitura. O limite padrão é 32 KiB. Definir o valor para 0 o desativa. O host extrai a solicitação e a conclui apenas uma vez. Enquanto aguarda a resposta de leitura, ele mantém a ordem de envio para que entradas subsequentes não ultrapassem a resposta.

### Notificação do OSC 99

| Item | Valores aceitos |
| --- | --- |
| `p` | `title`, `body`, `?`. Se omitido, title |
| `i` | Identificador de até 128 caracteres composto por letras, dígitos e `_+.-`. `0` significa sem identificador |
| `d` | 0 para continuar a divisão, 1 para finalizar. Se omitido, 1 |
| `e` | 0 para UTF-8, 1 para Base64 |
| `f`, `t` | Nome do aplicativo em Base64, tipo de notificação. O tipo pode ter até 16 itens |
| `o` | `always`, `unfocused`, `invisible` |
| `u` | Níveis de urgência 0, 1, 2 |

Os CRLF e CR do corpo do texto são convertidos para LF, e caracteres de controle que não sejam LF ou tabulação são rejeitados. Caracteres de controle não são permitidos em títulos, nomes de aplicativos e tipos. Se o título estiver vazio, o corpo do texto é usado como título. Se ambos estiverem vazios, nenhuma notificação é emitida. Fragmentos UTF-8 têm até 2.048 bytes, e fragmentos Base64 têm até 4.096 bytes. As notificações durante a montagem têm, por padrão, 16 itens, com cada item limitado a 32 KiB. Se ambos os valores forem definidos como 0, as consultas também serão desativadas.

A resposta de capacidade a consultas é `p=title,body,?:o=always,unfocused,invisible:u=0,1,2`. Esta é a capacidade de análise do terminal, e não a permissão de exibição do lado do SO. Não suporta operações de fechamento, confirmação de persistência, botões, ícones, relatórios de resultados de operações, som e prazos. Chaves de metadados desconhecidas são ignoradas. Consulte a [compatibilidade por ambiente](./platform-support.md) para as condições reais de notificação.

## Consulta e Resposta

| Consulta | Resposta |
| --- | --- |
| `CSI 5 n` | `CSI 0 n` |
| `CSI 6 n`, `CSI ? 6 n` | Retorna a linha e a coluna atuais como `CSI row ; col R`, no formato private |
| `CSI ? 15/25/26/75/85 n` | respectivamente `?10n`, `?20n`, `?27;1;0;0n`, `?70n`, `?83n` |
| `CSI c`, `CSI > c` | `CSI ? 62 ; 6 ; 22 c`, `CSI > 1 ; 0 ; 0 c` |
| `CSI > 0 q` | Retorna DCS, `>`, barra vertical, `boxrig` e ST na ordem |
| `CSI Ps $ p`, formato privado | `CSI Ps ; Pm $ y`. Pm vale 1 para ativo, 2 para inativo e 0 para desconhecido |
| `CSI 14 t`, `CSI 16 t` | Dimensões em pixels físicos da área de renderização e da célula configuradas |
| `DCS $q selector ST` | A especificação correspondente é `DCS 1$r state ST`. A não correspondente é `DCS 0$r ST` |

Os selectors do DECRQSS são `m`, `r`, `s`, `SP q`, `"q`. Colunas inválidas, colunas interrompidas no meio e ultrapassamento do limite máximo não respondem. Se a fila de envio estiver cheia, é possível tentar novamente sem gerar uma resposta duplicada.

## Colar teclas e envio do mouse

`send_key()` recebe a tecla lógica, modificações, pressionamento/repetição/liberação e a string associada. No formato legacy, são usados os números de coluna do xterm para F1 a F20, e os números de teclas de função do Kitty para F21 a F35 e teclas de mídia, etc. A repetição usa a mesma coluna do pressionamento, e a liberação normalmente não é enviada. Para caracteres com Alt, o ESC é colocado antes. Caracteres ASCII com Control são convertidos para o C0/DEL correspondente, e, no caso de Shift, o símbolo lógico real tem prioridade.
Confirmação do IME, colar. Esta conversão de teclas não será aplicada ao `send_text()`.

No teclado Kitty, consulta-se com `CSI ? u` e substitui-se/adiciona-se/remove-se com `CSI = flags ; 1/2/3 u`. Salva-se e configura-se com `CSI > flags u`, e restaura-se com `CSI < count u`. Existem pilhas independentes de 16 níveis para primary e alternate, e, quando ultrapassado o limite, o mais antigo é descartado. O RIS inicializa ambos.

| Sinalizador | Comportamento |
| --- | --- |
| 1 | Distinguir colunas de teclas ambíguas |
| 2 | Relatar os tipos de repetição e liberação |
| 4 | Adicionar teclas após a aplicação do Shift e do array básico |
| 8 | Relatar todas as teclas de caractere, teclas de função e teclas modificadoras |
| 16 | Quando usado em conjunto com 8, adicionar a string relacionada. Não adicionar na liberação |

A colagem entre colchetes é envolvida por `CSI 200 ~` e `CSI 201 ~`. Como as configurações iniciais são mantidas até o final, os pares não se desfazem mesmo com alterações de modo durante o processo. Fragmentos de colagem que contenham ESC são rejeitados para evitar a falsificação do terminal. O relatório de foco envia a obtenção de foco como `CSI I` e a perda de foco como `CSI O`.

No protocolo clássico do mouse, `CSI M` é seguido pelo botão e pelas coordenadas. Se a linha ou a coluna, contadas a partir de 0, forem iguais ou superiores a 223, o resultado será `LIMIT_EXCEEDED`. O modo 1006 usa coordenadas decimais de células a partir de 1. O modo 1016 usa pixels físicos a partir de 1 na origem da área de conteúdo e admite valores negativos ou superiores às dimensões dessa área. No formato SGR, pressionamentos e movimentos terminam em `M` e liberações em `m`.

A adição de 1 evento é atômica. Se for `WOULD_BLOCK`, o evento é reintentado após o envio à fila. Para prioridade de configuração de teclas e conversão de codificação de caracteres, consulte [Configurações de envio e recebimento](../terminal-io.md).

## terminfo e Restrições

O terminal incluído tem `TERM=xterm-256color` como padrão, e também é possível escolher `BOXRIG_TERM=xterm`. Não distribuímos um terminfo próprio. Não julgue o suporte a todas as extensões do xterm apenas com base neste nome.

O CSI tem 32 parâmetros, e o intermediate tem até 4 bytes. O CSI excedente é descartado até o byte final. A string de controle tem, por padrão, até 1 MiB. Caso exceda, é descartada até o final para recuperação. DCS/APC/PM/SOS desconhecidos, sixel e imagens do iTerm2 não são renderizados. As definições de capacidade e estado estão em [terminal.h](../../../include/boxrig/terminal.h), e as condições reais de aceitação podem ser verificadas nos [testes do core](../../../tests/test_terminal.c).

[Índice de Documentação](../index.md)
