# 将字符编码转换器连接到终端

[English](../en/encoding-hooks.md) · [العربية](../ar/encoding-hooks.md) · [Español](../es/encoding-hooks.md) · [Français](../fr/encoding-hooks.md) · [हिन्दी](../hi/encoding-hooks.md) · [日本語](../ja/encoding-hooks.md) · [한국어](../ko/encoding-hooks.md) · [Português](../pt/encoding-hooks.md) · [Русский](../ru/encoding-hooks.md) · 简体中文

boxrig 在屏幕和搜索中处理的正文，以及传递给 `boxrig_terminal_send_text()` 的字符串，均使用 UTF-8。对于使用 UTF-8 的通信对方，可在默认设置下收发多语言文本。当通信对方使用其他字符编码时，请为每个终端注册与该字符编码对应的转换器。

## 选择要转换的范围

终端接收到的数据包含要显示在屏幕上的字符，以及用于指示光标移动等的控制序列。用于控制序列开头的转义字节记为 `ESC`（`0x1b`）。

| 通信对方格式 | 设置 | 传递给转换器的数据 |
| --- | --- | --- |
| UTF-8，或在连接层中已转换为 UTF-8 | 不注册钩子 | 将 UTF-8 传递给 `boxrig_terminal_feed()`。若接收以未完成的字符结束，则在输入结束时显示 `�`（U+FFFD） |
| 正文和标题使用不同的字符编码，终端的控制序列仍以 ASCII 发送 | `BOXRIG_ENCODING_FIELDS` | 将接收到的正文和标题分别转换为 UTF-8。要发送的文本或粘贴的正文则转换为接收方的字符编码 |
| 同时对控制序列进行编码，或使用 ESC 切换字符集 | `BOXRIG_ENCODING_STREAM` | 先将包含控制序列的整个接收流转换为 UTF-8。在发送时，也会转换终端生成的键序列、粘贴分隔符以及查询响应 |

对于每个字段，请返回可用于屏幕正文和标题（`OSC 0/1/2`）的 UTF-8 字符串。例如，ISO-8859-1 正文中的 `E9` 应转换为 `é` 的 UTF-8 表示 `C3 A9`，而工作目录通知（`OSC 7`）的 UTF-8 URI 以及 Kitty 图像数据则可按原始字节序列处理。标题的处理需要扩展 VT。

在流单位层面，会在终端解释控制序列之前对其进行解码。例如，对以 UTF-16LE 形式接收到的 `1B 00 5B 00` 进行解码后，结果为表示控制序列开头的 `ESC [`。

解码后的字符的处理方式由应用程序所选的单元格格式决定。例如，将 `é` 写入 Unicode 单元格时，它会原样保留。而在 ASCII·16 色单元格中显示时，则为一列 `?`。[单元格格式与终端控制的选取方法](./core-features.md#从所需功能中选择架构)

## 在 C99 中注册转换器

接下来是发送目的地使用 7 位 ASCII 的示例。发送 UTF-8 的 `café` 时，通信对方会收到 `caf?`。在接收正文和标题中，会将除可打印 ASCII 以外的字符替换为 `?`。

```c
#include <boxrig/terminal.h>

#if BOXRIG_FEATURE_ENCODING_HOOKS
static size_t ascii_field(boxrig_encoding_channel channel, const uint8_t *input,
    size_t length, uint8_t *output)
{
    size_t count = 0;
    for (size_t i = 0; i < length; ++i) {
        uint8_t byte = input[i];
        if (channel == BOXRIG_ENCODING_SEND && (byte & 0xc0u) == 0x80u)
            continue; /* One output byte per UTF-8 scalar. */
        if (output) {
            bool ascii = byte < 0x80 &&
                (channel == BOXRIG_ENCODING_SEND || (byte >= 0x20 && byte != 0x7f));
            output[count] = ascii ? byte : (uint8_t)'?';
        }
        ++count;
    }
    return count;
}

static boxrig_status convert_ascii(void *context, boxrig_encoding_channel channel,
    const uint8_t *input, size_t length, bool finish,
    boxrig_encoding_buffer *buffer, size_t *written)
{
    (void)context;
    if (finish) return BOXRIG_STATUS_OK; /* ASCII has no pending shift or input. */
    size_t needed = ascii_field(channel, input, length, NULL);
    uint8_t *output;
    boxrig_status status = boxrig_encoding_reserve(buffer, needed, &output);
    if (status != BOXRIG_STATUS_OK) return status;
    *written = ascii_field(channel, input, length, output);
    return BOXRIG_STATUS_OK;
}

boxrig_status attach_ascii(boxrig_terminal *terminal)
{
    const boxrig_encoding_hooks hooks = {
        .mode = BOXRIG_ENCODING_FIELDS, .convert = convert_ascii
    };
    return boxrig_terminal_set_encoding_hooks(terminal, &hooks);
}
#endif
```

生成终端后，请在首次输入输出之前调用 `attach_ascii(terminal)`。boxrig 会复制注册内容。对于具有状态的转换器，请将应用所属的状态传递给 `hooks.context`，并在注册交换/解除成功或销毁终端之前保持该状态。在 `BOXRIG_FEATURE_ENCODING_HOOKS=0` 的 SDK 中，为了省略钩子的类型和函数，使用方也需如示例那样用 `#if` 包裹。[公开 API 与回调的类型](../../include/boxrig/terminal.h)

## 处理分割输入与等待发送

接收正文（`BOXRIG_ENCODING_RECEIVE`）、标题（`BOXRIG_ENCODING_TITLE`）、发送（`BOXRIG_ENCODING_SEND`）使用独立的转换状态。以流为单位的接收也会将标题用 `RECEIVE` 处理。接收的分隔方式取决于通信通道。如果仅收到了用多个字节表示的字符的一部分，可将其保留在转换器中，并以输出 0 字节的方式返回成功。

当 `convert` 成功时，即表示已完整接收该调用的输入。请使用 `boxrig_encoding_reserve()` 预留一次输出缓冲区，并将实际写入的字节数返回给 `*written`。其初始值为 0。拥有状态的转换器应在预留所需容量后推进转换状态。返回错误时，请保持调用前的状态。输入输出指针仅在回调期间有效。C++ 异常应在回调内部处理。对同一终端的操作，请在从回调返回后再执行。

| 调用结果 | 应用端处理 |
| --- | --- |
| `feed()`仅消耗部分输入 | 仅推进 `consumed_out` 字节，处理待发送及主机请求，然后将剩余接收字节再次传递 |
| 发送或终止处理为 `BOXRIG_STATUS_WOULD_BLOCK` | 使用 `boxrig_terminal_output_peek()` 取出数据并写入通信通道，使用 `boxrig_terminal_output_consume()` 消耗相应数量的已接收字节。若存在待处理的主机请求，则予以响应，并重试相同操作 |
| 发送时的`BOXRIG_STATUS_LIMIT_EXCEEDED` | 单次预约已超过设定上限。请按字符边界将发送字符串拆分，或调整生成时的`output_capacity` |

原始接收日志仅在通过通信通道读取时记录一次。对于转换后的日志和接收宏，可使用任意的 `hooks.received`。解析器会按顺序通知所接收到的字节（包括控制序列），因此重试时不会重复。X/Y/ZMODEM 等二进制接收会在通信通道中进行识别，并传递给转发处理。发送时，无论采用哪种转换方式，`boxrig_terminal_send_bytes()` 都会将指定的字节原样追加到发送队列中。

## 连接过程中切换字符编码

1. 暂时停止新的读取和发送操作。处理已使用旧字符编码接收到的数据，并完成已启动的粘贴操作。如果通信会话中有待处理输入，则利用队列空闲情况和主机响应，以 `BOXRIG_SESSION_READY_NONE` 继续处理。
2. 调用 `boxrig_terminal_finish_input()`。会向转换器传递 `finish=true`、`input=NULL`、`length=0`。未完成的字符按转换器的策略进行处理。例如，当输入在字符中途结束时，可对剩余字节返回 `�`（U+FFFD）。已结束的通道将以初始状态接收下一个输入。
3. 通过 `boxrig_terminal_finish_encoding_output()` 确定发送端，并将所需的终端移位序列也写入通信通道。若为 `WOULD_BLOCK`，请按照上表中的步骤重试，并发送旧转换器的全部输出。
4. 将以下注册项传递给 `boxrig_terminal_set_encoding_hooks()`。若为 `NULL`，则恢复为标准 UTF-8。若为 `BOXRIG_STATUS_BUSY`，请在保留旧注册项的情况下结束挂起处理并重试。若替换成功，则能够以新的字符编码显示同一画面及回滚历史的后续内容。

在保存检查点之前，请也按照此步骤解除注册。应用所属的转换状态不在保存范围内，注册中的导出状态为 `BOXRIG_STATUS_BUSY`。恢复后，请重新注册转换器，然后再恢复通信。[终端与会话的交接](./sessions.md#将正在运行的终端移至另一个进程)

## 迁移现有连接

以前使用 `boxrig_terminal_config.encoding` 和 `BOXRIG_ENCODING_SHIFT_JIS` 的应用，需准备并注册与连接相匹配的转换器。若要将已在连接层进行转换的应用迁移到钩子中，请在接收时将通信通道传来的字节直接传递给 `feed()`，在发送时则将从队列中获取的字节原样写入。粘贴的速度限制按转换后写入通信通道的字节数计算。

C++ 集成示例演示了如何注册 elder-terms 的 `TerminalTextStream`。先以 CP932 接收 `日` 和一个不完整字符的首字节，再切换到 UTF-8 接收 `語`，屏幕和转换后的日志中就会显示 `日�語`。原始日志仍保留接收到的字节。此示例还演示了分段接收 ISO-2022-JP、用 UTF-16LE 应答查询、每次发送 2 个字节的粘贴操作，以及发送 0 至 255 的所有字节值。参阅 [boxrig 连接示例](../../tests/test_elder_terms_encoding.cpp)和 [elder-terms 转换器](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/elder-terms-terminal/src/terminal-sessions/terminal-text-stream.cpp)。

```sh
make test-elder-terms-encoding ELDER_TERMS_DIR=../elder-terms
```

如果在旧 SDK 的创建步骤中指定了 `data/encoding/whatwg/LICENSE`，请从 SDK 的输入列表、安装对象以及分发包的检查中移除对该文件的引用。此文件曾附属于已废弃的 Shift_JIS 转换表。[旧 SDK 准备步骤示例](https://github.com/kekyo/elder-terms/blob/254bddc8816b38f2e74a8baa22c971492053fcf1/scripts/prepare-boxrig.mts#L189)

[收发设置](./terminal-io.md)、[文档目录](./index.md)
