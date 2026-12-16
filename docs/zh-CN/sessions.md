# 连接终端与通信通道

[English](../en/sessions.md) · [العربية](../ar/sessions.md) · [Español](../es/sessions.md) · [Français](../fr/sessions.md) · [हिन्दी](../hi/sessions.md) · [日本語](../ja/sessions.md) · [한국어](../ko/sessions.md) · [Português](../pt/sessions.md) · [Русский](../ru/sessions.md) · 简体中文

要显示 shell 输出并通过按键进行操作，需用通信通道将 shell 与终端连接起来。使用会话 API 可将从 PTY 或自定义通信通道接收到的数据传递给 boxrig core，并将按键输入和终端响应发送回对方。显示到屏幕时需结合 boxrig UI。若仅使用通信，则从应用程序中获取 core 的结果。

## 会话负责的处理

会话负责接收、解析以及将待发送数据写入文件。窗口的事件等待、模型的同步和渲染都是应用程序的工作。单次处理量存在上限，即使持续产生大量输出，也会将控制权交还给事件循环。

默认情况下，接收缓冲区大小为 4 KiB，单次 dispatch 读取的上限为 64 KiB。若因容量不足导致 core 停止接收，将会保留未处理的数据。详情请参阅[公开头文件](../../include/boxrig/session.h)。

## 连接到 POSIX PTY

接下来是用于将 `sh` 连接到已创建的终端的函数。请将终端的初始大小也设为 24 行 80 列。成功时返回的PTY和会话由调用方持有，并在结束时释放。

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

此函数是用于将通信连接到已生成的 core 的部分摘录。包含窗口和事件循环的运行示例，请参阅 [面向 UI 的逐步指南](./step-by-step/step-by-step-ui.md)。

此时尚未显示 shell 的输出。会监视 `boxrig_posix_pty_descriptor()` 的可读写状态，并调用后文所述的 dispatch。创建时传入的 `TERM` 会被设置到子进程的环境中。库并不会读取 `BOXRIG_TERM`。

构建需要 core、使用 UI 时需要 UI、session、POSIX 各库以及与 PTY 的链接依赖。[构建指南](./building.md) 和 [POSIX 使用示例](../../examples/boxrig_term/common/posix_application.c) 中可以确认实际连接。

## 区分 POSIX 的启动结果与终止结果

当 `boxrig_posix_pty_spawn()` 返回 `0` 时，可确定的只是子进程已成功生成。请使用 `boxrig_posix_pty_get_spawn_result()` 获取终端的准备情况和 `exec` 的结果。此获取操作不会阻塞，也不会回收子进程。

| 启动状态 | 应用处理 |
| --- | --- |
| `PENDING` | 等待 `boxrig_posix_pty_spawn_descriptor()` 的可读/断开，并重新获取 |
| `SUCCEEDED` | 结束对启动诊断的监控。后续的运行/终止另行监控 |
| `FAILED` | 使用 `stage` 和 `error_number` 处理失败，并完成子进程的回收 |

诊断 FD 由 PTY 所有，并在销毁前一直持有同一 FD。请勿直接读取、close 或更改标志。状态确定后，请解除等待注册。成功判定使用 [指定了 close-on-exec 的 pipe](https://www.man7.org/linux/man-pages/man2/pipe.2.html) 的终止。启动成功并不保证应用程序已准备就绪，也不保证其此后仍能正常运行。

如果也想通过结构体接收父进程侧的准备失败情况，则使用 `boxrig_posix_pty_spawn_with_diagnostic()`。若返回值为 `-1`，则将原因保存到 `errno` 和调用方的诊断信息中，不返回 PTY 和子进程。若返回值为 `0`，则初始诊断为 `PENDING`，可从返回的 PTY 中获取后续结果。父进程侧的准备工作为同步处理。环境变量以及 PATH 搜索所需的区域也需在 fork 之前准备好。
子进程的 TERM 会在不更改父进程的 TERM 的情况下进行设置，PATH 搜索以及对无 shebang 的可执行脚本的处理相当于 `execvp()`。若要在另一个线程中更改进程的环境变量，请将此启动调用与更改处理串行化。

不存在的命令为 `FAILED`、`EXEC`、`ENOENT`，启动后以 127 结束的命令为 `SUCCEEDED`。两者子进程的退出值均为 127，因此仅凭退出值无法区分。子进程的回收统一交给 `boxrig_posix_pty_wait()` 或应用的 `waitpid()` 中的任意一个。最终诊断即使在子进程回收后仍可获取，而在销毁 PTY 时则会关闭 master 和诊断 FD。

## 连接到 Win32 PTY

在 Windows 上，使用 [PTY API](../../include/boxrig/win32/pty.h) 创建伪终端，并将其传递给 `boxrig_win32_pty_session_create()`。[可运行的示例](../../examples/win32/pty.c) 包含生成失败的诊断、子进程、收发以及终止等内容。

Win32 会话有专用的 `boxrig_win32_pty_session_dispatch()`。待机时使用 `boxrig_win32_pty_session_activity_handle()`，并结合窗口消息进行等待。读写工作线程由库管理，但终端状态的更新则在调用 dispatch 的线程中进行。

OS 自带版与捆绑版 ConPTY 的选择属于 PTY 设置。诊断中会保留所选方式、尝试阶段及失败原因。请勿仅凭 Windows 版本来推测生成是否成功。

启动诊断和结束结果会分别保存。`boxrig_win32_pty_spawn_with_config()` 返回的诊断中包含失败阶段、Win32 错误、ConPTY 返回的 HRESULT 以及 fallback 的过程。成功仅表示 `CreateProcessW()` 成功为止，并不保证应用程序已可用，也不保证其此后仍在运行。
也请参阅 [Microsoft 的生成结果合同](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-createprocessw)。

终止监控使用通过 `boxrig_win32_pty_process_handle()` 获取的借用 HANDLE。请先通过 Cardio 的 `from_win32_handle()` 等方法确认是否已收到信号，然后再获取 `GetExitCodeProcess()` 的退出码。通常退出码 127 并不表示启动失败。若已收到信号，退出码 259 也是实际的终止结果。
仅将 259 与 `STILL_ACTIVE` 进行比较，可能会导致在终止后仍继续等待。这是 [Microsoft 关于终止值的说明](https://learn.microsoft.com/en-us/windows/win32/api/processthreadsapi/nf-processthreadsapi-getexitcodeprocess) 中提到的注意事项。请在完成或取消等待后再销毁PTY，切勿直接关闭借用的 HANDLE。

分别验证启动与终止的驱动程序位于 [POSIX](../../tests/test_posix_spawn.c) 和 [Win32](../../tests/win32/test_pty_spawn.cpp) 中。在这些 C API 中，启动以及失败时的善后处理均为同步处理。

## 通过 GUI 进行启动和中止

[C++20 启动驱动](../../examples/pty_spawn/main.cpp) 是通过 Start 和 Cancel 操作子进程的执行示例。可以分别确认启动失败、子进程终止以及中止后的资源回收情况。会读取子进程的输出并显示字节数，但不提供终端画面和交互式输入。

```sh
make example-pty-spawn
build/examples/pty_spawn /bin/sh -c 'read value'
# 执行一次，显示结束结果后关闭
build/examples/pty_spawn --once /bin/sh -c 'exit 127'
```

Linux 版使用 GTK3，并通过 [pidfd](https://man7.org/linux/man-pages/man2/pidfd_open.2.html) 等待子进程终止。需要 Linux 5.3 及以上版本，以及提供 `sys/pidfd.h` 的 libc。MinGW 的 amd64/i686 版通过 `make example-pty-spawn-win32` 生成。在 Windows 上，将整个命令行作为单个参数传递。例如 `pty_spawn.exe --once "cmd.exe /d /c exit 259"`。此 GUI 使用系统版 ConPTY。

[操作的所有者](../../examples/pty_spawn/operation.h) 同时仅接受 1 项启动，并拒绝资源回收期间的后续请求。Cancel 是取消请求，并非停止完成。它会等待已启动的同步 OS 函数返回，必要时终止已生成的子进程，回收 I/O 与PTY 资源，然后再通知 `finished`。取消前的延迟 `ready` 通知会被世代比对排除。即使关闭窗口，也只有资源回收完成后才能终止 dispatcher。

同步处理使用 [Cardio 的 `promises::start_new()`](../../deps/cardio/README.md)。在 Win32 下回收输出时，会在另一个读取操作继续读取同步 pipe 的期间关闭 ConPTY。若要丢弃输出，则顺序为先通过PTY的destroy关闭输出pipe。这种区分在旧版 Windows 上，当 `ClosePseudoConsole()` 需要等待输出排出时也是必需的。
请参阅[Microsoft的终止处理说明](https://learn.microsoft.com/en-us/windows/console/closepseudoconsole)。

## 连接到专用的通信通道

当使用套接字等时，需将非阻塞读写处理注册到 `boxrig_session_transport` 的 `read` 和 `write` 中。返回值与传输量的含义如下。

| 结果 | 转送量 | 应用程序端的含义 |
| --- | --- | --- |
| `BOXRIG_TRANSPORT_OK` | 1字节以上 | 仅返回实际能够传输的范围 |
| `BOXRIG_TRANSPORT_WOULD_BLOCK` | 0 | 等待至下一个可读写通知 |
| `BOXRIG_TRANSPORT_CLOSED` | 0 | 对方已关闭该方向 |
| `BOXRIG_TRANSPORT_ERROR` | 0 | 无法继续的通信错误 |

请勿在回调中阻塞等待。`resize` 是可选的。注册 `destroy` 后，会话将拥有通信通道的 context，并在销毁时调用一次。若不注册，则为借用关系，因此会使 context 的存活时间长于会话。

## 推进待机与收发

1. 从 `boxrig_session_interests()` 获取读取、写入和即时 dispatch 请求。
2. 只要存在 `INTEREST_DISPATCH`，就会在进入待机状态之前进行 dispatch。正在持有的数据即使在 `READY_NONE` 时也会被重新处理。
3. 除此之外，会同步等待通信通道与窗口的事件、闪烁等的截止时间。
4. 将实际的准备状态传递给 `boxrig_session_dispatch()`。若为 `core_blocked`，则处理发送队列和主机请求以腾出空闲资源。
5. 在终端更新后调用 `boxrig_ui_model_synchronize()`，并对组件进行渲染。

仅重新处理 `INTEREST_DISPATCH` 并不一定就能恢复容量。如果不推进主机请求或发送而重复相同处理，就会陷入无法推进的循环。在 Win32 中顺序也相同，但会使用专用 dispatch，而不是传递处于准备状态的参数。

## 调整大小与退出

已确定的行数和列数会通过 `boxrig_session_resize()`、在 Win32 下通过 `boxrig_win32_pty_session_resize()` 同时反映到通信端点和终端上。即使在外部 PTY 调整大小后 core 端的分配失败，也无法撤销外部的更改。调整大小错误将被视为无法继续该会话。

`peer_closed` 不仅表示通信通道已关闭，还表示正在持有的接收以及输入末尾的处理均已完成。在 POSIX 中，会根据需要先对子进程执行 wait，然后再释放PTY。仅销毁会话并不会释放正在借用的PTY。

Win32 的会话销毁会停止工作线程并关闭伪控制台，但已借用的PTY对象本身需另行销毁。无论哪种环境，都请在销毁终端和PTY之前先销毁会话。UI侧的生命周期已在[基本概念](./architecture.md#所有权与终止)中汇总。

## 将正在运行的终端移至另一个进程

检查点包含终端画面与回滚历史、输入模式、正在接收的字符与控制序列、未发送的字节序列，以及已确定的 Kitty 图像在内的数据。应用程序可将此数据发送至可信的目标位置，从而能够与同一通信对方继续进行操作。用于显示的模型、小部件和渲染缓存均在目标位置创建。在常规读写过程中无需调用检查点 API。[终端 API](../../include/boxrig/terminal.h)

在源位置和目标位置均使用 `BOXRIG_FEATURE_CHECKPOINT=1`，请使屏幕、解析器、回滚历史压缩、图像、字符监控与识别的设置保持一致。读取旧格式或这些设置不同的数据时，返回值为 `BOXRIG_STATUS_INVALID_ARGUMENT`。外部字符编码转换器应在保存前确认接收与发送，并在输出全部发送完毕后再解除，然后在目标位置重新注册。[字符编码转换器的切换](./encoding-hooks.md#连接过程中切换字符编码)

1. 在旧所有者的事件循环中，停止按键输入、调整大小、定时器以及新的读取。如果会话中有未处理的接收数据，则在完成对主机请求的响应以及待发送的写入之后，以 `BOXRIG_SESSION_READY_NONE` 进行 dispatch。处理监控与识别事件，并移除已注册的规则。
2. 调用 `boxrig_session_export_checkpoint()`，并接收数据、长度和接收完成标志。若为 `BOXRIG_STATUS_BUSY`，则可恢复旧所有者。对于未完成的剪贴板请求、正在分割的图像或通知等，需在旧所有者处完成处理后再重试。若自行管理通信通道，则还需处理应用端的待发送/待接收数据，此时可使用 `boxrig_terminal_export_checkpoint()`。
3. 在目标位置指定相同的容量上限，然后调用 `boxrig_terminal_import_checkpoint()`。将通信通道和接收结束标志传递给 `boxrig_session_create_resumed()`，即可从未发送部分继续写入。如果输入已经结束，则也不会再次读取。发送方使用 `boxrig_checkpoint_free()` 释放转发表缓冲区。
4. 在移动目的地创建具有原始行数和列数的视图。字体宽度测量回调、单调时钟、选区以及监控规则由应用设置。选择时可以使用已保存的 `boxrig_text_range`。若要从最新内容重新开始正文监控，则指定 `BOXRIG_TEXT_MONITOR_FUTURE_ONLY`。由于识别器的首次扫描也会涵盖现有正文，因此如果通知会产生副作用，请与应用已处理过的范围进行比对。
5. 移动目的地准备完成后，切换所有者，仅新所有者恢复通信和输入。若在确认前失败，则向旧所有者重新注册监控规则，即可恢复定时器和通信。若确认后丢失响应，请在应用中确认会话 ID 和所有权代际后再继续操作。若移动目的地的行数和列数发生变化，则在此处通知通信对方。

在 Linux 的本地PTY中，可以通过 Unix 域套接字传递主 FD。移交后，新所有者会直接读写该 FD，而启动 shell 的进程仅在终止时回收一次该 FD。对于 SSH 库的连接以及 Windows 的 ConPTY 移交，则需要针对每个应用程序的相应步骤。在由原始进程继续进行 SSH 通信的配置下，移交后的输入输出也会加入进程间通信。[Linux 的 FD 转移](https://man7.org/linux/man-pages/man7/unix.7.html)、[子进程的回收](https://man7.org/linux/man-pages/man2/waitpid.2.html)

通过 `make test-pty-handoff`，可以测试已移至另一个进程的 shell 的操作与大小调整、重新移交给原始进程，以及在切换前目标进程已终止时的恢复。本地 PTY 下的输入延迟与大量输出可通过 `make measure-checkpoint-pty` 测量，从传输到首次渲染的时间可通过 `make measure-checkpoint-draw` 测量。[PTY 移交执行示例](../../examples/pty_handoff/main.c)

我们在配备 Core i9-12900KS 的 Linux 机器上依次测试了直接连接、移交文件描述符（FD）后的直接连接和持续中继，每种方式各测量 5 次。连续发送 400 次 1 字节的输入时，往返时间的第 95 百分位数依次为 9.9、8.2 和 18.8 µs。终端处理 8 MiB 输出的速度依次为 1.193、1.186 和 1.191 MiB/s。以上数据均为 5 次测量的中位数。在 24 行 80 列的终端上，从传输 1 万行历史记录和 768 KiB 的图像，到在目标端完成 PangoCairo 首次绘制并收到响应，耗时中位数为 44.7 ms。需要接管运行中 shell 的 Linux 应用可以直接移交 FD。通过 SSH 连接时的延迟或实际显示到桌面所需的时间，请在使用该功能的应用中测量。

[文档目录](./index.md)
