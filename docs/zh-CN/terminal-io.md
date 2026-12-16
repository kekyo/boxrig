# 设置发送和接收的字符与按键

[English](../en/terminal-io.md) · [العربية](../ar/terminal-io.md) · [Español](../es/terminal-io.md) · [Français](../fr/terminal-io.md) · [हिन्दी](../hi/terminal-io.md) · [日本語](../ja/terminal-io.md) · [한국어](../ko/terminal-io.md) · [Português](../pt/terminal-io.md) · [Русский](../ru/terminal-io.md) · 简体中文

这是用于设置 Enter 键、粘贴时的换行、接收到的换行，以及使字符编码与通信对方相匹配的参数。例如，可用于连接会通过 Enter 键发送 LF 的设备。换行和按键的初始值在生成终端时指定。外部字符编码转换器则在生成后注册。Enter 键、删除键和方向键的设置，也可以在生成后批量更改。显示同一终端的多个视图会使用相同的收发规则。这是独立于 UI 颜色和字体的设置。

## 接收与发送的区别

接收时，将来自通信对方的字节序列传递给 `feed()`。发送是指将按键、确认字符、粘贴等内容添加到发送队列的操作。仅发送按键并不会重绘屏幕。

以下是用于生成终端的函数，该终端将 Enter 转换为 LF，将粘贴内容转换为 CRLF，并将接收到的 CRLF 转换为一次换行。此处不使用 UI，展示的是连接通信处理之前的设置部分。应用程序应保存该函数成功返回的终端，在使用后通过 `boxrig_terminal_destroy()` 释放它。

```c
#include <boxrig/terminal.h>

boxrig_status create_line_terminal(boxrig_terminal **terminal_out)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.input.enter_newline = BOXRIG_NEWLINE_LF;
    config.paste_newline = BOXRIG_NEWLINE_CRLF;
    config.receive_newline = BOXRIG_RECEIVE_NEWLINE_CRLF;
    return boxrig_terminal_create(&config, terminal_out);
}
```

配置会在生成时被复制，即使通过 RIS 或 DECSTR 重置也会保留。生成后即使改写手头的 `config`，也不会反映到终端上。

## Enter 与粘贴的换行

| 设置 | 默认值 | 可选操作 |
| --- | --- | --- |
| `input.enter_newline` | `BOXRIG_NEWLINE_TERMINAL` | 遵循终端的 mode 20，或固定为 CR/LF/CRLF |
| `paste_newline` | `BOXRIG_NEWLINE_LF` | 将粘贴正文中的 LF 转换为 CR/LF/CRLF |

在 Enter 的 TERMINAL 设置中，若 mode 20 无效则为 CR，若有效则为 CRLF。固定设置不会随 mode 20 而改变。Kitty 的按键报告以及 application keypad 的 Enter 均遵循各自的协议。

粘贴时不接受 TERMINAL 指定。标准 UI 会将剪贴板中的 CR 和 CRLF 规范化为 LF，随后由 core 转换为目标换行符。对 bracketed paste 的起始列和结束列不执行此转换。`send_text()` 也不适用粘贴设置。

## 接收 CR/LF

指定值的前缀是`BOXRIG_RECEIVE_NEWLINE_`。

| 值 | CR 的结果 | LF 的结果 |
| --- | --- | --- |
| `TERMINAL`，默认 | 同一行开头 | 下一行。若 mode 20 有效，则移至开头 |
| `STANDARD` | 同一行开头 | 下一行相同列 |
| `LF` | 同一行开头 | 下一行开头 |
| `CR` | 下一行开头 | 下一行相同列 |
| `CRLF` | 下一行开头 | 下一行开头。但与紧前 CR 的组合仅一次 |

在 CRLF 设置下，即使 CR 和 LF 被拆分为不同的 `feed()`，只要它们相邻，则计为一次。如果中间包含 NUL 或 ESC 的其他字节，则计为两次。此设置不适用于 VT、FF、IND、NEL 或控制字符串的内容。

[换行执行示例](../../examples/core/newline.c)可通过`make example-newline`生成。在`build/examples/newline`中可确认发送的字节序列以及接收后的光标位置。由于不经过PTY，因此可以将其与操作系统的换行转换区分开来进行观察。

## 更改按键的发送的字节序列

`input.key_mappings` 中可以指定针对上下左右键及修饰键的带长度的字节序列。表和字节序列会在生成时以及设置交换时被复制。长度为 0 表示不发送该键，包含 NUL 的序列也同样有效。

当与相应的修饰符组合完全匹配时使用，Caps Lock 和 Num Lock 将从比对中排除。重复的设置无效。上限为 64 项，每项 4096 字节，总计 65536 字节。

将指定的序列应用于 legacy 键输入，并优先于 application cursor mode。完成的序列在发送时不添加 Alt 的 ESC。在字段级转换中，原样发送已注册的字节序列。在流级转换中，则与其他控制序列一起通过发送钩子。[选择要转换的范围](./encoding-hooks.md#选择要转换的范围) 选择 Kitty 键报告的事件将保持 Kitty 格式。[键设置示例](../../examples/core/key_mapping.c) 通过 `make example-key-mapping` 创建后，即可比较上键的默认序列与已更改为 `55 00` 的序列。

## 退格与删除

请分别通过 `input.backspace_binding` 和 `input.delete_binding` 指定这两个按键的行为。值的前缀为 `BOXRIG_ERASE_`。

| 值 | Backspace | Delete |
| --- | --- | --- |
| `AUTO`，默认 | DEL，`0x7f` | `ESC [ 3 ~` |
| `ASCII_BACKSPACE` | BS，`0x08` | BS，`0x08` |
| `ASCII_DELETE` | DEL，`0x7f` | DEL，`0x7f` |
| `DELETE_SEQUENCE` | `ESC [ 3 ~` | `ESC [ 3 ~` |
| `TTY` | 通信通道的删除字符。若未获取，则为 Auto | 通信通道的删除字符。若未获取，则为 Auto |

BS/DEL 通过 Ctrl 相互反转，通过 Alt 则在前面加上 ESC。删除序列以 `CSI 3 ; modifier ~` 表示修饰，不会叠加 Alt 的 ESC。相同的设置也适用于 keypad Delete。会发送 press 和 repeat，不会发送 legacy 的 release。Kitty 处理过的事件以及 application keypad 的现有规则，均遵循该协议。

## 运行期间更改设置

`boxrig_terminal_config.input` 是 `boxrig_input_config` 类型。将相同类型传递给 `boxrig_terminal_set_input_config()`，即可批量替换 Enter 键、双删除键和方向键的设置。请通过 `boxrig_input_config_default()` 获取默认值。

```c
boxrig_input_config input = boxrig_input_config_default();
input.enter_newline = BOXRIG_NEWLINE_LF;
input.backspace_binding = BOXRIG_ERASE_ASCII_BACKSPACE;
input.delete_binding = BOXRIG_ERASE_DELETE_SEQUENCE;
boxrig_status status = boxrig_terminal_set_input_config(terminal, &input);
```

在设置交换中，会保留画面、回滚历史、选择和终端模式。已进入队列的发送的字节序列也不会更改。遇到无效值、容量超限或复制时内存不足时，会保留旧设置。通过 `boxrig_terminal_get_input_config()` 可以获取当前设置以及借用的箭头设置表。该表仅在下次交换成功或终端被销毁之前可用。也可以将获取到的设置原样传递给 setter。

对于来自 UI 的更改，请使用前端中的 `set_input_config()`。在 GTK3、GTK4 中为 `boxrig_gtkN_terminal_widget_set_input_config()`，在 X11、Wayland、Win32 中为 `boxrig_PLATFORM_terminal_component_set_input_config()`。X11 和 Win32 的 input adapter 也具有相同的设置 API。
只要目标组件的按键按下、挂起事件、IME、粘贴等仍存在，`BOXRIG_UI_BUSY` 就会保持为真。请继续执行现有的事件处理，待输入序列结束后再重试。需要在拥有各自前端的所有事件线程中调用。当多个组件共享同一终端时，请在主机端确认所有输入序列均已结束。

在[按键设置示例](../../examples/core/key_mapping.c)中，也可以确认运行期间修改过的箭头键、Enter键和双删除键的发送的字节序列。

## 使用 TTY 的删除字符

`BOXRIG_ERASE_TTY` 是一种使用从通信通道获取的当前删除字符的设置。获取状态由 `boxrig_tty_erase.available` 表示，其值为 `byte`。由于 core 不会向操作系统查询，因此请由拥有该通信通道的主机通过 `boxrig_terminal_set_tty_erase()` 传入该值。最后传入的状态可通过 `boxrig_terminal_get_tty_erase()` 获取。
初始状态为未获取，将返回至对应键的 Auto。

在 POSIX 中，请使用 `boxrig_posix_get_tty_erase(fd, &erase)`。在发送目标按键之前调用该函数，无论成功还是失败，都将结果传递给 core。此 API 通过 [tcgetattr()](https://pubs.opengroup.org/onlinepubs/9799919799/functions/tcgetattr.html) 获取当前的 `VERASE`。失败时将恢复为未获取状态，可通过返回值和 `errno` 查看原因。由于不会固定启动时的值，子进程之后执行的 `stty erase` 也会反映到下一个按键中。
随附的 GTK3、GTK4、X11、Wayland 驱动中也集成了此处理。

NUL 和 `_POSIX_VDISABLE` 也会作为已获取的 1 字节发送。只有 BS 和 DEL 会通过 Ctrl 进行反转。其他值即使使用 Ctrl 也不会改变，使用 Alt 时则会在前面加上 ESC。TTY 信息不会因设置交换或屏幕重置而丢失，并且可以在按键持续按下的期间进行更新。在连接断开或切换时，主机应传递 `available = false`，并丢弃前一个通信通道的值。

在 SSH、Telnet、串口等情况下，仅在连接层能够获取该值时才会将其传递。由于 Win32 PTY 没有获取 API，因此会保持未获取状态并使用 Auto。在 POSIX 驱动中，用于修改该值并确认接收字节的命令是 `make test-tty-erase`。

## 字符编码与原始字节

默认字符编码为 UTF-8。在标准解码器中，未完成的接收字符会在输入结束时变为 U+FFFD。

当使用其他字符编码时，请在生成终端后通过 `boxrig_terminal_set_encoding_hooks()` 注册转换器。通过 `BOXRIG_ENCODING_FIELDS` 进行转换的是正文和标题，而 URI 和图像数据则保持原始编码。例如在控制序列也需要用通信对方的字符编码来表示的情况下，对于整个连接的转换，请使用 `BOXRIG_ENCODING_STREAM`。

转换器在应用端维护接收、标题和发送状态。回调应在 `boxrig_encoding_reserve()` 中预留输出目的地后推进状态，并返回实际写入的字节数。可通过 `received` 观察包含控制序列的转换后接收字节。连接期间进行交换时，需处理会话的保留输入，调用 `boxrig_terminal_finish_input()` 和 `boxrig_terminal_finish_encoding_output()`，发送剩余输出后再重新注册。在保存检查点之前，也按相同步骤解除注册。

在仅支持 UTF-8 的构建中，请指定 `CPPFLAGS=-DBOXRIG_FEATURE_ENCODING_HOOKS=0`。集成转换器时，请参阅 C99 注册示例、分块输入与等待发送、连接中的交换步骤。[将字符编码转换器连接到终端](./encoding-hooks.md)

向 `send_text()` 传递完整的 UTF-8。若传入无效或不完整的字符串，则不添加该字符串并返回错误。对于已转换的序列或自定义控制序列，请使用 `send_bytes()`。在字段级转换中，查询响应和图像数据将原样发送。在流级转换中，终端生成的控制序列也会经过发送钩子。

[字符编码示例](../../examples/core/encoding.c)可通过`make example-encoding`生成。在此示例中，逐字节传递UTF-8字符串`日本語`，并确认单元格与发送队列的内容。

## 容量不足与接收结束

发送的 `WOULD_BLOCK` 表示只要为发送队列腾出空间，即可进入可重试的状态。`LIMIT_EXCEEDED` 表示单次操作已超过上限。判定依据转换换行和字符编码后的长度，不会仅追加单次操作的一部分。

在接收时，需确认`feed()`消耗的字节数，并保留剩余部分。未完成的字符或控制序列会延续至下一次调用。接收完成后，请调用`finish_input()`，以处理末尾的未完成字符。仅予以丢弃的话，末尾字符不会被添加到屏幕上。

使用[会话](./sessions.md)时，应在通信通道关闭后继续执行剩余的接收和终止处理，然后再通知`peer_closed`。

[文档目录](./index.md)
