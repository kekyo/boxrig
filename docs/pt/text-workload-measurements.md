# Volume de processamento e volume de armazenamento de processamento de caracteres

[English](../en/text-workload-measurements.md) · [العربية](../ar/text-workload-measurements.md) · [Español](../es/text-workload-measurements.md) · [Français](../fr/text-workload-measurements.md) · [हिन्दी](../hi/text-workload-measurements.md) · [日本語](../ja/text-workload-measurements.md) · [한국어](../ko/text-workload-measurements.md) · Português · [Русский](../ru/text-workload-measurements.md) · [简体中文](../zh-CN/text-workload-measurements.md)

Explicaremos como verificar o consumo de processamento e a quantidade de memória utilizados em busca, monitoramento de ocorrências, reconhecimento de expressões regulares e cópia e colagem. O driver de medição gera uma entrada que contém um histórico longo e muitas correspondências, e exibe as células e bytes visitados, a quantidade alocada e o número máximo de itens na fila de notificações. Para saber como usar a API e ver exemplos de código curtos, consulte o [Guia de Strings](./text.md).

## Funcionalidade-alvo

Abrange a retomada da busca de correspondência exata, a varredura inicial do monitoramento de ocorrências e as notificações de alterações, o reconhecimento por expressão regular, bem como a cópia e a colagem de strings. Conta as células e bytes processados, a unidade de trabalho da API pública e a quantidade alocada, verificando os limites de volume processado e de volume retido. O tempo decorrido não é utilizado para determinar o sucesso ou o fracasso do teste normal.

## Como executar

Execute na raiz do repositório. Consulte o [guia de compilação](./building.md) para o ambiente de compilação.

```sh
make measure-text-workloads
```

Inicie cada workload em um processo separado e exiba as linhas que começam com `MEASURE text workload=...` na saída padrão. Apenas a compilação de medição define `BOXRIG_MEASURE_TEXT_WORKLOADS`. A biblioteca normal não inclui contador nem ramificações de medição. A configuração de compilação padrão é `-O2 -g`, e ASan/UBSan não são incluídos. A criação da entrada e o processamento de medição podem ser verificados em [measure_text_workloads.c](../../tests/measure_text_workloads.c), enquanto a compilação e os objetos de execução podem ser verificados em [Makefile](../../Makefile).

A condição de atualização, mantendo inúmeras correspondências existentes, pode ser executada individualmente após a compilação.

```sh
build/text-measurement/measure_text_workloads recognizer-retained-matches
```

Nos testes gerais, utiliza-se o `self-test` deste driver para verificar a consistência entre a contagem e o resultado com entradas pequenas. Caso deseje salvar o resultado, registre também o commit alvo, a entrada, as configurações de compilação e o ambiente de execução.

## Entrada e Métricas

| workload | Entrada, Objetivo |
| --- | --- |
| `maximum-scrollback` | 1 coluna, busca por não correspondência com histórico de rolagem de 1.048.576 linhas |
| `long-soft-wrap` | busca por não correspondência em 1 linha lógica composta por 262.145 `a` |
| `many-matches` | enumerar `hit` de 65.536 linhas no monitoramento inicial |
| `continuous-output` | adicionar `hit` de 256 linhas antes de escanear os dados iniciais de 1 MiB |
| `large-copy-paste` | enviar um snapshot de 1 MiB em 16 fragmentos de 64 KiB cada |
| `recognizer-long-line` | Reconhecer 1.048.576 caracteres `a` como 1 ocorrência com `a+` |
| `recognizer-many-patterns` | Registrar 32 reconhecedores para 4.096 caracteres `a` |
| `recognizer-continuous-output` | Alterar alternadamente a mesma linha lógica para `hit` e `miss` 4.096 vezes |
| `recognizer-off-viewport` | Reconhecer o `target` localizado no início do histórico de rolagem de 262.143 linhas |
| `recognizer-retained-matches` | Atualiza outra linha mantendo as 1.024 correspondências existentes, e verifica o identificador da correspondência |

A última condição é para execução individual, e `make measure-text-workloads` executa as 9 condições iniciais. Nas 9 condições iniciais, o espaço de capacidade não abrangido, como imagens e notificações, é definido como 0. Para a capacidade de eventos, são reservados o número necessário e uma margem no final, distinguindo-se a verificação de overflow da medição da quantidade retida. Dentre essas, as 4 condições do reconhecedor definem a capacidade da linha suja como 1, e também se confirma que todo o histórico de discrepâncias não é retido.

| Item de Saída | Significado |
| --- | --- |
| `fragments`, `projected_bytes` | Número de fragmentos de linha física no histórico de rolagem e na exibição, número de bytes UTF-8 do texto lógico alvo |
| `visited_cells`, `visited_bytes` | Quantidade efetivamente visitada por hash, projeção, busca e monitoramento |
| `work_units`, `dispatches` | Quantidade consumida a partir do budget público, número de chamadas com budget 4.096 |
| `recognizers`, `events`, `matches` | Reconhecedores registrados, eventos extraídos, número de correspondências |
| `input_bytes`, `paste_chunks` | Número de bytes de entrada a serem processados, número de fragmentos enviados por colagem |
| `allocations`, `allocation_peak_bytes` | Número de alocações no intervalo de medição, valor máximo de alocações simultaneamente ativas iniciadas nesse intervalo |
| `peak_rss_kib` | Máximo RSS durante o período de vida do processo, incluindo a construção da entrada |
| `event_queue_high_water`, `staging_queue_high_water` | Número máximo de eventos mantidos simultaneamente nas filas pública e em espera de monitoramento |
| `recognizer_event_queue_high_water` | Número máximo de itens retidos na fila de eventos de reconhecimento |
| `recognizer_prepare_steps`, `recognizer_unbudgeted_prepare_steps` | Número de etapas do processamento de fim de linha, UTF-8, limite e preparação do reconhecimento, sendo esse o número que não foi incluído no orçamento |
| `recognizer_cursor_creations` | Número de vezes em que a região de estados do NFA foi alocada novamente |
| `recognizer_match_identity_comparisons` | Número de comparações entre correspondências preservadas e identificadores |

Os itens medidos variam conforme a condição, e os itens para os quais nenhum valor é definido resultam em 0. Por exemplo, `recognizer-retained-matches` é uma condição que verifica a retenção de identificadores e o número de comparações, e o RSS não é medido.

## Como interpretar a quantidade de processamento e a quantidade mantida

A busca de correspondência exata não possui um índice adicional e continua uma varredura linear com orçamento. Mesmo linhas lógicas longas podem ser processadas em várias partes, e o total de consumo e o número de retomadas podem ser verificados com `work_units` e `dispatches`. No monitoramento, varre-se um snapshot inicial que não é alterado, e os eventos futuros nesse intervalo são mantidos com capacidade fixa. O hash do conteúdo é recalculado para as linhas alteradas.

O reconhecedor também inclui na verba as buscas no final de linha e os processos preparatórios para UTF-8, reutilizando a região de estados do NFA. `recognizer_unbudgeted_prepare_steps` é uma métrica que verifica se houve omissão na inclusão de passos preparatórios na verba. Em `recognizer-retained-matches`, também se confirma que os identificadores das correspondências das linhas que não foram atualizadas são preservados.

Na cópia, é criado um snapshot que contém os dados da faixa necessária. Na colagem, eles são enviados divididos em transações existentes. Mesmo que `work_units` dessa condição seja 0, isso não significa que não houve cópia nem envio. Por favor, leia separadamente as unidades consumidas pelo processo de retomada da busca, dos bytes e dos fragmentos da cópia e da colagem.

O tamanho alocado é contado pelo wrapper do linker. Em condições de medição a partir da construção dos dados iniciais, o tamanho alocado desses dados não é incluído em `allocation_peak_bytes`. Como o RSS também inclui os dados iniciais, os dois têm faixas de medição diferentes.

## Limites e APIs relacionadas

Com esta medição, é possível verificar o volume de processamento, o volume retido e a consistência dos resultados com a entrada especificada e a configuração de capacidade. O RSS também depende do SO e do allocator. Não o interprete como tempo de operação geral nem como comparação de velocidade com outros terminais.

Para a especificação de orçamento e capacidade, bem como a obtenção de resultados, consulte o [Guia de strings](./text.md). Para o método de gerenciamento atual, consulte o [Projeto interno](./development/internals.md). A diferença entre o protótipo de conversão Unicode e a funcionalidade pública é explicada na [Avaliação do protótipo de conversão de busca](./search-capability-prototype.md).

[Índice de Documentação](./index.md)
