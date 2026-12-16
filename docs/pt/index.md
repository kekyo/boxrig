# Documentação do boxrig

[English](../en/index.md) · [العربية](../ar/index.md) · [Español](../es/index.md) · [Français](../fr/index.md) · [हिन्दी](../hi/index.md) · [日本語](../ja/index.md) · [한국어](../ko/index.md) · Português · [Русский](../ru/index.md) · [简体中文](../zh-CN/index.md)

O boxrig é uma biblioteca em C99 para integrar um terminal a aplicativos. O [README](../../README_pt.md) apresenta os recursos, capturas de tela e exemplos curtos do boxrig UI e do boxrig core. Neste índice você encontra guias por recurso e por plataforma e os detalhes das especificações compatíveis.

## Primeiros passos

Use o boxrig UI para integrar um terminal a uma janela existente. Se quiser implementar a renderização ou trabalhar sem tela, use o boxrig core. Confira os resultados dos exemplos no [guia de introdução](./getting-started.md) e siga um dos tutoriais para criar um pequeno aplicativo.

| Documento | Conteúdo |
| --- | --- |
| [README](../../README_pt.md) | O que é possível fazer com o boxrig e exemplos curtos de código |
| [Primeiros passos](./getting-started.md) | Etapas para escolher uma configuração e executar os exemplos |
| [compilar e instalar](./building.md) | Preparação de código-fonte, dependências, SDK e links |
| [Ajustar funcionalidades e tamanho do core](./core-features.md) | Funcionalidades disponíveis durante a compilação, além do tamanho do código e do uso de memória por configuração |
| [Conceitos básicos](./architecture.md) | Papéis do core, da UI, da comunicação e da aplicação |

## Adicionar recursos

Mesmo sem uma tela, o boxrig core permite obter e pesquisar texto e configurar o envio e o recebimento de dados. O boxrig UI cuida das fontes, do fundo, dos métodos de entrada e da exibição da seleção. Os guias apresentam primeiro os recursos e os exemplos de código, depois as configurações e os requisitos.

| Documento | Conteúdo |
| --- | --- |
| [Configurações de envio e recebimento](./terminal-io.md) | Quebra de linha, sequência de bytes a enviar, codificação de caracteres |
| [Usar conversor externo de codificação de caracteres](./encoding-hooks.md) | Seleção do intervalo de conversão, exemplo de registro C99, log, bytes brutos, alternância durante a conexão |
| [Obtenção, seleção e busca de strings](./text.md) | Obtenção do corpo do texto, busca de correspondência exata, monitoramento, reconhecimento |
| [Comparação de expressões regulares com strings arbitrárias](./regex.md) | Comparação UTF-8 sem uso do terminal, diagnóstico, execução dividida |
| [Entrada e IME](./input-ime.md) | Texto em composição, sugestões, edição de documentos de propriedade do aplicativo |
| [Fonte e posicionamento](./fonts-and-layout.md) | Fonte, tamanho da fonte, DPI, número de linhas e colunas |
| [Integração com host](./host-integration.md) | Título, área de transferência, notificações, imagens externas |
| [Plano de fundo](./background.md) | Cor do plano de fundo, imagem, transparência, efeitos de plano de fundo do SO |
| [Correção das cores de visualização](./color-filters.md) | Alteração das cores para cada visualização |
| [Cursor e seleção](./decorations.md) | Configurações de forma e aparência |
| [intermitência](./blinking.md) | intermitência de caracteres e cursor |
| [barra de rolagem](./scrollbars.md) | barra padrão e barra do lado do aplicativo |

## Integrar o boxrig a um aplicativo

O [tutorial do boxrig UI](./step-by-step/step-by-step-ui.md) ensina a criar um terminal a partir da exibição de uma string fixa. Para implementar a renderização por conta própria, siga o [tutorial do boxrig core](./step-by-step/step-by-step-core.md).

O [boxrig_term](./boxrig_term.md) é um exemplo de terminal que combina a exibição e a entrada de cada plataforma com a comunicação com um shell. Experimente os recursos e consulte o código-fonte para ver como integrá-los ao seu aplicativo.

| Documento | Conteúdo |
| --- | --- |
| [Sessão de comunicação](./sessions.md) | Envio e recebimento de PTY e de canais de comunicação personalizados, espera e encerramento |
| [X11](./platforms/x11.md) | Conexão à janela pai e ao loop de eventos |
| [GTK 3/4](./platforms/gtk.md) | Posicionamento de widgets e processamento de quadros |
| [native Wayland](./platforms/wayland.md) | Surface filho, espera por eventos, commit do pai |
| [Win32](./platforms/win32.md) | Janela filho, mensagens, DPI |
| [terminal do LovyanGFX](./platforms/lovyangfx.md) | Introdução no Arduino e no ESP-IDF, seleção entre a versão Compact e a versão VT, configuração de glifos e de entrada/saída |
| [ESP-WROVER-KIT e notcurses-demo](./platforms/wrover-notcurses.md) | Repetição bidirecional de dados entre Linux e ESP32, e comparação da resposta do terminal com a versão para PC |
| [Modo de renderização](./renderers.md) | Renderização padrão, OpenGL, destino de renderização próprio |
| [Componente Direct3D 11](./d3d11-component.md) | Janela filho do Win32 que realiza renderização na GPU |
| [Renderizador Direct3D 11](./d3d11-renderer.md) | Saída para texture de propriedade do aplicativo |

## Consultar as especificações

A página de [compatibilidade](./compatibility.md) detalha as sequências de controle e as plataformas compatíveis. O [boxrig_emitter](./boxrig_emitter.md) emite sequências de controle para testes.

| Documento | Conteúdo |
| --- | --- |
| [Sequência de controle](./reference/terminal-sequences.md) | Sequência de controle, consulta e protocolo de entrada aceitos |
| [Especificações de imagem](./reference/graphics.md) | Transferência, posicionamento, tamanho e resposta dos Kitty graphics |
| [Compatibilidade por ambiente](./reference/platform-support.md) | Condições e escopo de verificação para SO, renderização, IME, notificações etc. |
| [Índice da API](./reference/api.md) | Cabeçalhos públicos para seleção por uso |
| [Condições de distribuição](./reference/distribution.md) | Configuração do SDK, dependências em tempo de execução, arquivos inclusos e licença |
| [README para o pacote de distribuição](../../README_pack.md) | Como executar o primeiro exemplo a partir do SDK |

## Desenvolvimento e testes do boxrig

| Documento | Conteúdo |
| --- | --- |
| [Procedimento de teste](./development/testing.md) | Verificação geral, por funcionalidade, do SDK, da GUI e do dispositivo físico |
| [Projeto interno](./development/internals.md) | Gerenciamento de módulos, estados, ordem de envio e recursos de renderização |
| [Medição do processamento de caracteres](./text-workload-measurements.md) | Volume de processamento e volume retido para busca, monitoramento, reconhecimento e cópia |
| [Avaliação de protótipo de conversão de busca](./search-capability-prototype.md) | Aceitação ou rejeição da conversão Unicode e diferenças em relação às funcionalidades públicas |
