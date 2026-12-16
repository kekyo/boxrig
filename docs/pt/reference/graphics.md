# Exibição de imagens no terminal

[English](../../en/reference/graphics.md) · [العربية](../../ar/reference/graphics.md) · [Español](../../es/reference/graphics.md) · [Français](../../fr/reference/graphics.md) · [हिन्दी](../../hi/reference/graphics.md) · [日本語](../../ja/reference/graphics.md) · [한국어](../../ko/reference/graphics.md) · Português · [Русский](../../ru/reference/graphics.md) · [简体中文](../../zh-CN/reference/graphics.md)

Ao usar a Kitty graphics, é possível exibir imagens estáticas ou animações na mesma tela do terminal que os caracteres. O boxrig core interpreta os dados da imagem e o posicionamento, e o boxrig UI realiza a renderização sobrepondo-os aos caracteres. A seguir, um exemplo de exibição de `kitty-image-static` do `boxrig_emitter` em `boxrig_term`.

![Exibição de imagem dentro do terminal com Kitty graphics](../../../images/kitty-image-static.png)

Consulte [boxrig_emitter](../boxrig_emitter.md#escolher-um-caso) para saber como testar a mesma exibição. Este documento explica as especificações do lado que envia a imagem e o escopo de cobertura correspondente. Para permissões de arquivos externos e processamento assíncrono, consulte [Integração com o host](../host-integration.md). Para imagens de fundo a serem fixadas na tela, consulte [Configuração do fundo](../background.md).

## Protocolo de imagem correspondente

Interpreta o `APC G header ; payload ST` do [protocolo de Kitty graphics](https://sw.kovidgoyal.net/kitty/graphics-protocol/). Suporta imagens estáticas, transferência dividida, dados externos, posicionamento normal, posicionamento relativo, placeholder Unicode e animações. Não suporta imagens sixel nem iTerm2.

O plano de fundo dos caracteres, as imagens, os caracteres e o cursor são renderizados sobrepostos. Se o `z` da imagem for negativo, ela fica abaixo dos caracteres. Se for 0 ou maior, fica acima dos caracteres. Um `z` negativo suficientemente pequeno fica abaixo do plano de fundo da célula. O cursor e o texto em composição do IME são renderizados por cima disso.

## Registro e posicionamento de imagens

| Ação | Especificação | Resultado/Condição |
| --- | --- | --- |
| Registro | `a=t` | Mantém a imagem. O mesmo ocorre se omitido |
| Registro e posicionamento | `a=T` | Posiciona na posição do cursor quando a recepção for concluída |
| Consulta | `a=q` | Verifica a validade da transferência e não mantém a imagem |
| Posicionamento | `a=p` | Consulta a imagem registrada |
| Exclusão | `a=d` | Exclui o posicionamento e a imagem conforme as condições da próxima seção |

Ao registrar novamente um ID de imagem diferente de 0, a imagem e o posicionamento antigos são substituídos no momento em que a decodificação for bem-sucedida. Se o ID for 0 ou for omitido, é possível manter várias imagens anônimas, mas elas não poderão ser referenciadas a partir de um posterior `a=p`. Ao registrar usando um número de imagem, um novo ID é atribuído, e consultas e exclusões com o mesmo número são aplicadas à imagem ativa registrada por último. O ID de 32 bits na wire e o identificador de recurso de 64 bits obtido pela API são diferentes.

O layout lida com o recorte da imagem original `x/y/w/h`, o deslocamento em pixels dentro da célula `X/Y`, o número de colunas e linhas a serem exibidas `c/r`, a ordem de sobreposição `z`, o ID do layout e a especificação de movimento do cursor. Se o host não tiver definido dimensões positivas de célula com `boxrig_terminal_set_cell_pixel_geometry()`, o layout é `ENOTSUP`. Após a alteração da fonte, as posições dos pixels são resolvidas novamente, mantendo as condições lógicas do layout.

Na configuração virtual `U=1`, lê-se o ID da imagem a partir da cor de primeiro plano do placeholder U+10EEEE, o ID da configuração a partir da cor do sublinhado, e a matriz e o ID superior a partir do caractere de ligação definido nas especificações. Este caractere para configuração de imagem ocupa 1 célula, independentemente da configuração do caractere de largura ambígua ou da fonte. `P/Q/H/V` são configurações relativas em relação à configuração pai. Se não houver pai, resulta em `ENOPARENT`. Para ciclo, `ECYCLE`. E para uma relação pai-filho que ultrapassa 16 níveis, `ETOODEEP`.

## Atualização e exclusão

A especificação de minúsculas para exclusão remove a disposição, enquanto a especificação de maiúsculas também libera os dados de imagem que não são mais referenciados.

| Valor de `d` | Alvo |
| --- | --- |
| `a/A` | Posicionamento que cruza a área de exibição |
| `i/I`, `n/N` | ID da imagem, número da imagem. Ao adicionar `p`, também se especifica o ID do posicionamento |
| `r/R` | IDs de imagem de `x` a `y` |
| `c/C` | Posicionamento que cruza a célula do cursor atual |
| `p/P`, `q/Q` | Posicionamento que cruza a célula `x/y` com 1 ponto de referência. `q/Q` também exige que `z` coincida |
| `x/X`, `y/Y`, `z/Z` | Coluna, linha e ordem de sobreposição especificadas |

### Animação

| Ação | Principais especificações e condições |
| --- | --- |
| Adição e edição de quadros `a=f` | Adição com `r=0` ou omissão, edição com 1 ou mais. A primeira imagem é o quadro 1 |
| Composição `a=c` | Compor um retângulo do quadro `r` para o quadro `c`. `C=0` para composição source-over, 1 para substituição |
| Controle de reprodução `a=a` | `c` para quadro de exibição, `r/z` para tempo de exibição, `s` para estado, `v` para repetição |
| Remoção de quadros `a=d,d=f/F` | `r` para especificar o alvo. 0 é o início. Valores além do final são o final |

As dimensões do canvas de cada quadro são as mesmas da primeira imagem. O valor padrão de `z` ao adicionar é 40 ms. Um valor negativo significa sem tempo de espera. O valor 0 ao editar mantém o tempo existente. `X=0` significa sobreposição e 1 significa substituição. Se o retângulo de composição sair da imagem ou se regiões da mesma fonte de recursos se sobreporrem, a operação será rejeitada.

O `s=1` de reprodução significa parar, 2 significa em carregamento e 3 significa loop. `v=1` significa infinito. Se for maior que 1, são `v-1` iterações. 0 mantém o valor existente. Não executa loops sem quadros com tempo de espera positivo. Após a exclusão, os números são renumerados. Se o quadro em exibição for removido, escolhe o próximo. Caso contrário, escolhe o anterior. A exclusão em minúsculas no último quadro deixa a imagem. A exclusão em maiúsculas remove a própria imagem.

Para a reprodução, é necessária uma conta-regressiva monotonicamente crescente. Após um longo período de pausa, não se deve realizar a renderização de todos os quadros intermediários. Em vez disso, deve-se avançar para o estado correspondente ao tempo decorrido. A conexão entre a conta-regressiva e a nova renderização é a mesma que a da [intermitência](../blinking.md).

## Método de transferência e permissões do host

| `t` | Método de transferência | Condição |
| --- | --- | --- |
| `d` | Transferência direta em Base64 | Padrão. Continua com `m=1` e termina com `m=0` |
| `f` | Arquivo normal | Requer permissão de leitura do host |
| `t` | Arquivo temporário | O host é responsável pela leitura e exclusão |
| `s` | Memória compartilhada | O host resolve a memória compartilhada POSIX, mapeamento nomeado do Windows, etc. |

O Base64 não aceita espaços, caracteres URL-safe nem padding inválido. Os fragmentos contínuos de transferência direta são de 4 caracteres, e no cabeçalho subsequente deve-se especificar apenas `m/q`. Na transferência de quadros, também é possível usar `a=f`. A inserção de comandos diferentes interrompe a transferência. A posição de `a=T` é definida no momento em que o último ST é recebido.

Os nomes externos também são enviados em Base64, sem incluir NUL. `O/S` especifica o intervalo de leitura, e `S=0` realiza a leitura de terminação até o limite de capacidade. A especificação de divisão `m=1` não pode ser usada para transferência externa. O core não abre arquivos ou memória compartilhada diretamente, mas encaminha os pedidos ao host.

No terminal incluído, a transferência externa é recusada por padrão e é permitida com `BOXRIG_ALLOW_GRAPHICS_EXTERNAL=1`. Os arquivos temporários são alvo apenas daqueles cujo nome contém `tty-graphics-protocol` e que se encontram em um diretório temporário permitido. A tentativa de exclusão é feita independentemente do sucesso ou do fracasso da leitura. Os aplicativos embutidos devem implementar as permissões e o tratamento de conclusão adequados ao seu próprio uso.

## Restrições de formato, dimensões e capacidade

Os formatos são RGB com `f=24`, RGBA com `f=32` e PNG com `f=100`. `o=z` é a compactação no formato zlib e não identifica automaticamente raw deflate ou gzip. Internamente, é mantido como RGBA8 com alpha straight e em sRGB. Interpreta paleta, tons de cinza, 16 bits, entrelaçado e tRNS no PNG, mas não reproduz quadros adicionais de APNG como animação.

| Restrições e configurações | Valor padrão ou limite máximo fixo |
| --- | --- |
| Cabeçalho, payload de 1 coluna | 1.024 bytes, 4.096 bytes |
| Largura e altura da imagem | Máximo de 1.000.000 de pixels para cada uma. A limitação de capacidade também se aplica |
| `graphics_storage_capacity` | 128 MiB |
| `graphics_decode_capacity` | 192 MiB |
| `graphics_image_capacity` | 4.096 imagens |
| `graphics_placement_capacity` | Configuração 8.192 |
| `graphics_transport_name_capacity` | 4 KiB |
| `graphics_animation_storage_capacity` | 640 MiB |
| `graphics_frame_capacity` | 16.384 quadros |

O limite máximo de memória não é alocado no momento da geração. A memória é alocada conforme a necessidade, e imagens não utilizadas, entre outras, são liberadas de acordo com a quantidade mantida. Se uma nova transferência falhar, as imagens válidas até então são mantidas.

Ao definir todos os 7 itens como 0, a funcionalidade de imagem será desativada. Para os 4 itens básicos, não é possível definir apenas alguns deles como 0. Ao definir como 0 apenas a capacidade do nome externo, a transferência externa pode ser desativada. Ao definir como 0 ambos os 2 itens de animação, a animação pode ser desativada. Consulte [terminal.h](../../../include/boxrig/terminal.h) para as condições exatas de configuração.

## Especificações e respostas não suportadas

A resposta segue `APC G` com um ID de imagem, etc., seguido de `OK` ou do nome do erro. Os principais erros são `EINVAL`, `EBADZLIB`, `EBADPNG`, `ENOENT`, `ENOSPC`, `ENOTSUP`, `EACCES` e `EIO`. `q=0` significa todas as respostas, 1 apenas erros e 2 nenhuma resposta. Não há resposta se não houver ID de imagem nem número.

As respostas são adicionadas em até 160 bytes de cada vez. Se a fila de envio estiver cheia, o valor será `WOULD_BLOCK` no último ST, e mesmo com uma nova tentativa, o registro e a resposta não serão executados duas vezes.

No ConPTY fornecido pelo SO, a sequência de imagens pode ser perdida durante a interpretação VT e a reemissão antes de chegar ao boxrig. Consulte [Discussão em nível superior](https://github.com/microsoft/terminal/issues/1985) e [Ações por ambiente](./platform-support.md). O fato de ser possível realizar a análise no core e o fato de a sequência de imagens chegar intacta do processo filho são condições distintas.

[Índice de Documentação](../index.md)
