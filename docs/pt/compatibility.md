# Status de compatibilidade

[English](../en/compatibility.md) · [العربية](../ar/compatibility.md) · [Español](../es/compatibility.md) · [Français](../fr/compatibility.md) · [हिन्दी](../hi/compatibility.md) · [日本語](../ja/compatibility.md) · [한국어](../ko/compatibility.md) · Português · [Русский](../ru/compatibility.md) · [简体中文](../zh-CN/compatibility.md)

Este é um resumo sobre as [funcionalidades do README](../../README_pt.md#recursos), para verificar o escopo de uso e a configuração necessária. A sequência de controle de caracteres e imagens é interpretada pelo boxrig core, e a exibição e a entrada podem ser integradas por meio do boxrig UI. Primeiro, confira o resumo das funcionalidades e, em seguida, prossiga para as condições do ambiente a ser utilizado. Os detalhes da sequência de controle, os requisitos mínimos do SO e o ambiente de validação estão reunidos nas referências no final.

## Como ler a tabela de correspondência

"Suporte" refere-se a funcionalidades tratadas por meio da API pública ou da implementação inclusa. As condições de uso variam conforme o SO, o método de renderização, o método de entrada e a conexão do lado do aplicativo. As condições mínimas no código e o ambiente verificado por execução não são os mesmos.

## Visão Geral das Funcionalidades do Terminal

A obtenção e busca de strings, bem como a conversão para a coluna de entrada, podem ser utilizadas apenas com o core. Para a exibição com fontes e para a decoração de texto em composição, sugestões e seleções, utiliza-se a UI. A comunicação com o shell, bem como as operações do sistema operacional, como títulos e notificações, são conectadas no lado da aplicação.

| Uso | Conteúdo correspondente | Detalhes |
| --- | --- | --- |
| Caracteres e Controle | UTF-8, caracteres combinados, emojis, cores ANSI, cores RGB, decorações, intermitência, tela e histórico de rolagem | [sequência de controle](./reference/terminal-sequences.md) |
| Entrada | Configuração de quebra de linha, configuração de teclas, teclado Kitty, colar, mouse, foco | [configurações de envio e recebimento](./terminal-io.md) |
| Uso do texto principal | Captura de tela, seleção, busca de correspondência exata, monitoramento de ocorrências, reconhecimento de expressão regular com escopo limitado | [string](./text.md) |
| Imagens | Imagens estáticas do Kitty graphics, posicionamento, transferência externa, animação | [especificações de imagem](./reference/graphics.md) |
| Integração com host | Título, link, área de transferência, notificações, solicitação de imagens externas | [Integração com host](./host-integration.md) |
| Aparência | Fonte, ampliação, plano de fundo, transparência, correção de cor, cursor e seleção | [índice da documentação](./index.md) |

## Diferenças por ambiente

A [boxrig UI para LovyanGFX](./platforms/lovyangfx.md) pode ser usada com Arduino e ESP-IDF. A versão Compact oferece exibição de log em ASCII e com 16 cores. A versão VT suporta UTF-8, especificação de RGB, respostas do terminal e entrada. A largura dos caracteres e o intervalo de glifos que podem ser exibidos com a fonte interna são independentes. O dispositivo físico testado foi o ESP-WROVER-KIT equipado com ILI9341. A tabela de compatibilidade das funcionalidades para desktop a seguir não se aplica à versão embarcada.

A UI pode ser incorporada ao X11, GTK 3, GTK 4, Wayland nativo e Win32. Além da renderização padrão, é possível escolher OpenGL arbitrário e Direct3D 11 do Windows. Se for apenas o core, não são necessários janelas nem bibliotecas de renderização.

Efeitos de fundo, janelas candidatas, área de transferência e acessibilidade também dependem de funcionalidades do próprio SO. Consulte a [tabela de compatibilidade por ambiente](./reference/platform-support.md) para verificar as condições de uso.

## String periférica do IME e edição síncrona

Suporta a exibição de texto em composição e o envio de caracteres confirmados pelo IME normal. Se o aplicativo registrar um documento editado, também será possível consultar strings adjacentes e realizar edição sincronizada.

Uma conexão que apenas passa uma string periférica é diferente de uma conexão cujo proprietário pode confirmar solicitações de edição. Em GTK 3/4, Wayland nativo e XIM, quando o proprietário de edição é conectado, a exclusão e a confirmação do documento são executadas apenas uma vez. Em Win32, são tratados documentos periféricos e retransformação, mas a confirmação normal do IME continua enviando para o PTY. O simples fato de existirem funções de configuração comuns não significa que o caminho de edição seja o mesmo em todos os ambientes.

[Entrada e IME](./input-ime.md) descreve o procedimento de conexão, e [Compatibilidade por ambiente](./reference/platform-support.md#ime-notificações-área-de-transferência-acessibilidade) registra as condições para cada método de entrada.

## Requisitos mínimos por camada para Windows

A parte básica da comunicação com o core, a renderização de caracteres, a renderização por GPU e as versões do Windows necessárias variam em ConPTY. Como o core pode ser vinculado a sistemas operacionais mais antigos, não conclua que todo o demo do terminal também funcionará.

A parte básica i686 do SDK baseia-se no Windows 2000, e a amd64 baseia-se no Windows XP x64. A UI padrão requer DirectWrite, e o D3D11 requer Direct2D 1.1, entre outros. O ConPTY fornecido com o SO está disponível a partir do Windows 10 1809. Para versões detalhadas e o escopo de verificação, consulte [Condições por camada do Windows](./reference/platform-support.md#condições-por-camada-do-windows).

<a id="osc-99-desktop-notification"></a>

## Tratamento de notificações

Analisa o título, o corpo, o identificador, as condições de exibição e o nível de urgência do OSC 99. O terminal associado se conecta ao provedor de notificações em todos os 5 ambientes, mas, por padrão, recusa a exibição. A permissão é concedida somente quando iniciado com `BOXRIG_ALLOW_NOTIFICATIONS=1`, e a frequência também é limitada.

A consulta sobre a capacidade de análise de notificações não representa a permissão de exibição do SO. Para mais detalhes, consulte [sequência de controle](./reference/terminal-sequences.md#notificação-do-osc-99) e [compatibilidade por ambiente](./reference/platform-support.md).

## Não suportado

As imagens do sixel e do iTerm2 não são compatíveis com a saída em impressora. O GTK 3/4, além do role do terminal, oferece, por padrão, a publicação de texto não ativa. Ao ativá-la, é possível obter do suporte técnico o texto em exibição, o caret, a seleção, os atributos de caracteres e as notificações de alteração. O GTK 4 não oferece a obtenção de coordenadas de texto, nem alterações de caret e seleção provenientes do suporte técnico. Consulte [GTK](./platforms/gtk.md#obter-o-texto-a-partir-da-tecnologia-de-suporte) para saber como configurar e quais são os limites.

O reconhecimento de expressões regulares possui limitações de sintaxe e de carga computacional, e a busca por correspondência exata não dispõe de opções de busca como normalização de caso Unicode ou normalização. O [protótipo de conversão de busca](./search-capability-prototype.md) anterior não é considerado uma funcionalidade pública.

## Guia para as Especificações Detalhadas

| O que deseja pesquisar | Documentação |
| --- | --- |
| Sequência de controle recebida, resposta, tecla de envio | [Sequência de controle](./reference/terminal-sequences.md) |
| Formato de imagem, disposição, transferência, tamanho | [Especificações de imagem](./reference/graphics.md) |
| Condições de SO, IME e renderização, e escopo de verificação | [Suporte por ambiente](./reference/platform-support.md) |
| Cabeçalhos públicos adequados ao uso | [Índice da API](./reference/api.md) |
| Conteúdo incluído, dependências em tempo de execução, licença | [Condições de distribuição](./reference/distribution.md) |

[Índice de Documentação](./index.md)
