# 集成到 GTK 3/4

[English](../../en/platforms/gtk.md) · [العربية](../../ar/platforms/gtk.md) · [Español](../../es/platforms/gtk.md) · [Français](../../fr/platforms/gtk.md) · [हिन्दी](../../hi/platforms/gtk.md) · [日本語](../../ja/platforms/gtk.md) · [한국어](../../ko/platforms/gtk.md) · [Português](../../pt/platforms/gtk.md) · [Русский](../../ru/platforms/gtk.md) · 简体中文

使用 boxrig UI 的 GTK 版本，即可将终端小部件放置到 GTK 应用程序中。可以渲染终端的文字和图像，并将选择、复制、IME 输入集成到 GTK 界面中。终端内容由 boxrig core 管理，GTK 负责小部件布局与原生输入。应用程序负责连接通信、模型同步和帧处理。

## GTK 版本与所需库

boxrig 的构建以 GTK 3 3.24 及以上、GTK 4 4.14 及以上为构建条件。它们是不同的库、不同的类型，请在单个应用程序中链接与所使用的 GTK 相同版本的库。

| GTK | SDK 安装 | pkg-config | 公开头文件 |
| --- | --- | --- | --- |
| 3 | `make install-gtk3 PREFIX=...` | `boxrig-gtk3` | [gtk3.h](../../../include/boxrig/gtk3.h) |
| 4 | `make install-gtk4 PREFIX=...` | `boxrig-gtk4` | [gtk4.h](../../../include/boxrig/gtk4.h) |

有关依赖的准备工作以及 `PREFIX` 的使用方法，请参阅[构建指南](../building.md)。

## 放置小部件

以下是在 GTK 4 中用于创建要添加到现有容器中的终端控件的函数。这是对调用前初始化 GTK、终端和 UI 模型的生成部分的摘录。放置控件并连接后续的帧处理后，即可显示传递给终端的字符和图像。

```c
#include <boxrig/gtk4.h>

boxrig_ui_status create_terminal_widget(boxrig_ui_model *model,
    BoxrigGtk4TerminalWidget **widget_out)
{
    boxrig_gtk4_terminal_widget_config config =
        boxrig_gtk4_terminal_widget_config_default();
    return boxrig_gtk4_terminal_widget_create(model, &config, widget_out);
}
```

返回的是 floating reference。请将其放置到正在使用的 GTK 容器中，并管理该引用。在 GTK 3 中，需将头文件、类型名、函数名中的 `gtk4`/`Gtk4` 替换为对应的 GTK 3 版本。请比小部件更长时间地保留终端和模型。GTK 自身的布局与生命周期规则遵循 [GtkWidget 的说明](https://docs.gtk.org/gtk4/class.Widget.html)。

实际布局可在 [GTK 3 应用](../../../examples/boxrig_term/gtk3/application.c) 和 [GTK 4 应用](../../../examples/boxrig_term/gtk4/application.c) 中确认。

若要在创建时指定字体，请将 `boxrig_font_specification` 传递给设置的 `initial_font`。若为 `NULL`，则使用默认字体。字体名等数据会在创建时被复制。若要与现有的视图和模型共享，请指定具有相同单元格尺寸的字体。例如，在替换已停止的小部件时，可以将从旧小部件的 `get_font_specification()` 中获取的指定值传递过去。
可以在保留旧控件的情况下进行生成，从而避免因初始字体尺寸不一致而导致生成失败的情况。从文件或内存中注册的字体资源 ID 是控件特有的，无法复用于新控件。

## 将帧请求与通信连接起来

设置的 `frame_request_callback` 是用于将处理预留至应用程序主循环的通知。请勿在回调内部递归地进行渲染，而应汇总相同的请求并在稍后进行处理。

在该处理中，推进会话，并按顺序调用 `boxrig_ui_model_synchronize()` 和 `boxrig_gtk4_terminal_widget_frame()`。仅调用 GTK 的 draw 或 snapshot，core 的更改就不会同步到模型中。`frame()` 不会等待，而是返回剩余工作和动画计划。

关于将PTY的准备状态连接到GTK主循环的具体示例，请参阅[GTK 4的事件源](../../../examples/boxrig_term/gtk4/event_source.c)。

## 处理尺寸与滚动

布局根据 GTK 分配的区域来确定。所需行数和列数通过 `set_preferred_grid()` 指定，实际布局结果通过 `get_layout()` 获取。更改行数和列数后，请先将其反映至通信对方，再通过 `complete_grid_resize()` 返回完成状态。

滚动位置可通过与小部件所提供的 adjustment 共用的滚动条模型来处理。若要使用应用专用的滚动条，请参阅 [GTK 3 示例](../../../examples/gtk3/external_scrollbar.h) 或 [GTK 4 示例](../../../examples/gtk4/external_scrollbar.h)。这些是供应用引入的头文件示例，并非可独立运行的程序。

## 选择 Cairo 和 OpenGL

默认的 `render_policy` 是 Cairo。存在希望使用 OpenGL 的配置，以及强制要求使用 OpenGL 的配置。后者若无法获得所需的渲染环境，则会失败。任何对 OpenGL 的支持均可通过 `GTK_OPENGL=0` 从构建中排除。

仅生成成功并不意味着渲染方式的初始化已完成。在控件被 realize 且首个帧完成之后，通过 `get_render_state()` 来确认实际采用的渲染方式。在切换过程中的 `pending` 消除之前，请继续处理帧和 GTK 事件。对于失败的切换，可能会保留先前可用的渲染方式。

## 移至另一个窗口

将同一个终端小部件移动到另一个容器后，可以保留 view、选择、显示设置以及与终端的通信会话。在 Cairo 和 OpenGL 中，均使用 GTK 的标准移除与添加操作。请在输入和渲染回调返回之后，从 GTK 主循环中执行移动操作。

在移除之前，使用 `g_object_ref_sink()` 等方法保留对该小部件的引用。如果 GTK3 的直接父节点是 GtkWindow，则使用 `gtk_container_remove()` 和 `gtk_container_add()` 进行移动。如果是 GTK4 的 GtkWindow，则通过旧父节点的 `gtk_window_set_child(window, NULL)` 将其移除，并通过新父节点的同一函数将其添加。
当使用 GtkBox、GtkScrolledWindow 等时，请使用各自容器的移除/添加 API。附加后，请释放应用程序持有的引用，如有需要，请将焦点设置到控件上。关于引用的处理，请参阅 [GObject 的 floating reference](https://docs.gtk.org/gobject/floating-refs.html)。关于父子关系的变更，请参阅 [GTK3 的 remove](https://docs.gtk.org/gtk3/method.Container.remove.html) 和 [GTK4 的 set_child](https://docs.gtk.org/gtk4/method.Window.set_child.html)。

移除时，终止输入连接和未确定输入，并在重新配置后连接到新窗口。请将应用暂存的输入与`get_input_state()`的世代进行比对，不要重新发送旧世代的输入。请丢弃未开始的粘贴和旧的剪贴板响应。对于已开始发送到终端的粘贴，即使在迁移后，也要发送剩余正文和终止通知。若为进行迁移而调用`quiesce()`，则进入终止状态，无法恢复。
从 GTK 接收新的布局，并将行数和列数的变更反映到通信对象。

OpenGL 的渲染资源在移除时可能会被释放。即使在新的父对象中通过 realize 后，也请继续进行帧处理，并通过 `get_render_state()` 确认渲染方式和是否已准备就绪。保留同一个控件与保留同一个 GL 上下文是不同的条件。

[往返迁移示例](../../../examples/gtk/transfer.c)使用 F6 进行移动。通过 `make build/examples/gtk3_transfer` 或 `make build/examples/gtk4_transfer` 生成，OpenGL 版本在启动时指定 `--gl`。在此示例中，可以确认对同一PTY的输入与响应、选择与设置的保持，以及旧窗口的释放。

## 从支持技术中获取正文

GTK 3 小部件实现了 `AtkText`，GTK 4 小部件实现了 `GtkAccessibleText`。正文公开默认处于禁用状态。在使用朗读软件或获取正文的自动化测试中，请在生成时的设置中指定 `accessibility_enabled = true`。运行期间，可通过 `set_accessibility_enabled()` 切换，也可通过 `get_accessibility_enabled()` 获取该设置。
禁用后，将撤回已公开的正文，并停止正文数据的生成与变更通知。重新启用后，将在下一个 `frame()` 中公开当前显示范围。同步输出期间，会等待该输出完成后再进行公开。不会影响菜单、按钮等 GTK 标准辅助功能。即使处于启用状态，若正文、字符属性、布局、选区、光标位置均未发生变化，也会复用已公开的正文数据。仅凭闪烁或 IME 的预编辑文本显示，并不会重新生成正文。

通过 AT-SPI，可以获取正在显示的正文、与终端光标对应的 caret、以及每次显示对应的选区和字符属性。正文的位置以 Unicode 标量单位表示。全角字符的连续单元格不计入字符数，组合字符则分别计数各自的标量。在 GTK 3 中可获取的字符显示区域，对应于书写素所占用的单元格。

正文不包括显示区域内的行，也不包括整个回滚历史。它会跟随回滚历史移动、切换到替代画面以及因宽度变更而重新换行。自动换行时不添加换行符，对于实际换行和空行则返回 LF。未使用的行尾单元格会被省略，但明确输出的空白和行首空白会被保留。IME 的预编辑文本不会包含在正文中。

当应用程序处理 `frame()` 时，会通知正文、光标和选区的变更。在同步输出期间，会保持上一个正文，仅通过闪烁不会重新通知正文。在删除通知期间，可参考旧正文。在插入通知期间，可参考新正文。若光标位于显示范围之外，则返回正文末尾的位置。不接受来自辅助技术的光标移动和选区变更通知，也不会向子进程生成输入。

每次公开的正文与位置信息的保存量上限为 16MiB。若超过上限，`frame()` 将返回 `BOXRIG_UI_LIMIT_EXCEEDED`，并保留紧前的正文。获取 API 的契约请参阅 [AtkText](https://docs.gtk.org/atk/iface.Text.html) 与 [GtkAccessibleText](https://docs.gtk.org/gtk4/iface.AccessibleText.html)。

GTK 4 支持最低版本 4.14 的正文、光标、选择、字符属性以及变更通知。不提供 4.16 及以后版本的坐标获取，也不提供 4.22 及以后版本的光标和选择变更功能。在 GTK 4.14 中也已确认通过 AT-SPI 获取正文以及 Orca 生成朗读字符串的功能。如果仅字符属性发生变化，则可以获取新的属性，但 GTK 4.14 并没有专用于属性的公开通知 API。
可用的操作和通知遵循[GtkAccessibleText的版本别API](https://docs.gtk.org/gtk4/iface.AccessibleText.html)。

## 输入与丢弃注意事项

IME 的选择与渲染方式是独立的。通过 `ime_policy` 和 `candidate_policy` 指定期望，通过 `get_ime_state()` 确认实际的输入路径和候选项显示。普通终端的输入与应用程序所拥有的编辑文档的输入是不同的连接。

若要暂时禁止用户输入，请使用 `set_input_enabled(widget, false)`。它会停止目标控件的按键、IME 确定、粘贴以及面向终端的鼠标报告，但选择、复制、回滚历史移动、渲染以及终端响应会继续。恢复的指定方式是使用同一函数的 `true`。禁止前的 IME 和剪贴板响应会在恢复后被丢弃，跨越禁止状态持续按下的按键在松开前不会被发送。

如果无法将已开始的 paste 的终端追加到发送缓冲区，则在受理禁止请求后返回 `BUSY`。在 `get_input_state()` 返回的 `STOPPING` 期间，请继续正常的帧处理，并在变为 `DISABLED` 后再恢复处理。若从输入处理中的回调发起请求，同样返回 `BUSY`，但此时不会更改状态。`DISABLED` 表示已将终端投入 core 的状态，并不意味着已向通信对方完成发送。
已传递给 core 的数据，以及使用同一终端的其他小部件的输入，均不属于此 API 的适用范围。

销毁时，需解除帧预留和通信端的引用，通过 `quiesce()` 停止新的处理后，再销毁小部件。请勿先释放模型和终端。`quiesce()` 无法取消。

[GTK 3的API](../../../include/boxrig/gtk3/terminal_widget.h)、[GTK 4的API](../../../include/boxrig/gtk4/terminal_widget.h)、[文档目录](../index.md)
