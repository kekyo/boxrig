# 检查内部设计

[English](../../en/development/internals.md) · [العربية](../../ar/development/internals.md) · [Español](../../es/development/internals.md) · [Français](../../fr/development/internals.md) · [हिन्दी](../../hi/development/internals.md) · [日本語](../../ja/development/internals.md) · [한국어](../../ko/development/internals.md) · [Português](../../pt/development/internals.md) · [Русский](../../ru/development/internals.md) · 简体中文

本文档是供修改 boxrig 的开发者用于查询被修改模块及其依赖项的资料。文中说明了保持 core 独立性的边界、终端状态与渲染资源的管理，以及按环境划分的实现连接点。关于所使用应用程序应当理解的职责与所有权，请参阅[基本概念](../architecture.md)，关于公开 API 请参阅[API索引](../reference/api.md)。

## 模块与依赖方向

core 负责终端状态和控制序列，不拥有操作系统的窗口、PTY 和字体。公共 UI 使用公开的 core API，各环境的输入和 renderer 均连接到公共 UI。session 将 core 与非阻塞 transport 相连接。

```text
application
  ├─ X11 / GTK / Wayland / Win32 ─ UI ─ core
  └─ POSIX / Win32 transport ─ session ─ core
```

utf8proc 的类型和函数均封闭在 core 内部。公共 UI 与按环境划分的实现无需 `src/core` 或 utf8proc 的 include path 即可编译。仅使用已安装的公开成果物来构建自定义 UI 的测试，以及 archive 的未定义符号检查，用于确认这一边界。

Unicode 处理的 utf8proc、PNG 图像的 libpng 和 zlib 会嵌入到 core 的静态库中。core 的独立性指的是无需连接 OS 的窗口或输入输出设备，即可处理终端状态。依赖源的引入方式可在 [Makefile](../../../Makefile) 中确认，分发时的处理方式可在 [配布条件](../reference/distribution.md) 中确认。

## 解析与终端状态

[parser.c](../../../src/core/parser.c) 是字节序列的状态机，[screen.c](../../../src/core/screen.c) 负责屏幕、光标、属性、空白和编辑。由于会保存 UTF-8 和控制序列的中间状态，即使在任意位置分割输入，也能得到相同的结果。

在生成终端时，指定容量和字符宽度设置，并将超上限、部分消耗、等待发送作为结果返回。回滚历史容量在生成后仍可更改，需与生成时确定的字符宽度等设置区分开来。OSC/DCS/APC 被视为具有上限和终止的处理，读完未知或无效的指定后，会返回到常规解析。

字符簇分割与原始列宽由 core 负责，字体、字形、排版、双向显示和像素宽由 UI 和 renderer 负责。IME 的预编辑文本也使用公开的字符测量 API，在 UTF-8 解析和所有确认均成功之后再交换状态。

## 字符串、图像、重绘信息的管理

区分屏幕的物理行与将换行合并后的逻辑行。即使发生回滚历史丢弃、行拆分/合并或调整大小后，是否仍指向同一字符，也由行标识符和 revision 来判定。若所保留的位置失效，则为 STALE。

本文的投影、选择、搜索、监控、识别均使用相同的字符位置。搜索会限制处理量后重新开始，监控的初始扫描则使用未发生变化的快照。扫描过程中的未来事件以固定容量保存。内容哈希的重新计算仅针对已修改的逻辑行，不会每次都重新读取全部回滚历史中的单元格。

正则表达式识别也会将行尾扫描、UTF-8 解码、边界解析以及 NFA 准备计入处理量。不会将所有不匹配的回滚历史作为当前匹配保存。有关查询处理量和保存量的方法，请参阅[字符处理的测量](../text-workload-measurements.md)。

图像的解码与注册被视为一个 transaction，在成功之前不会替换有效的图像。将图像资源与布局分开，并使用共享资源的 revision 与渲染顺序来禁用所需区域。对于动画，从单调递增时钟中获取当前 frame，不会渲染滞后部分的所有 frame。

## 输入、主机请求、发送的顺序

按环境划分的 adapter 会从操作系统事件中生成通用的逻辑键、指针和 IME 输入。它会确定快捷键、选择、链接以及向子进程发送输入的目标，从而避免对同一操作进行双重发送。发送事件会以原子方式追加。若为 WOULD_BLOCK，则可重试同一操作。

主机请求不在 feed 期间调用 OS API，而是从带类型的队列中取出。OSC 52 的响应等待设有用于保持发送顺序的边界，后续按键输入不会提前处理。按请求 ID、consume、完成顺序进行检查，并仅完成一次。

通知在 core 中组装片段，在 policy 中判定显示条件和频率，并由 provider 发送给操作系统。异步 dispatcher 会持有请求，即使发生取消或丢弃，也会一次性完成。外部图像也同样将处理委托给主机。

## UI与渲染资源的管理

模型同步 core 的更改，各视图独立维护装饰和渲染状态。只有一个视图有权决定终端的行数、列数和协议中使用的单元格尺寸。其他视图不会修改这些设置。如果无法按现有条件重新布局，视图会拒绝该请求。

帧处理区分模型的变更、布局、渲染资源与呈现。若能够保留完成画面，则仅重新执行 present，而不重新光栅化字符。将生成候选与已确定的 generation 分开，以免因失败或 retry 而使未完成状态被确定。

GL context、D3D device、输出目标的生命周期与 generation 是渲染资源的失效条件。不会向已丢失的 context 发出释放命令，而是在恢复时重新创建所需的资源。不会将设备丢失与暂时的发送等待或未分配混淆。

## 按环境划分的实现连接点

| 实现 | 所拥有的内容与连接点 |
| --- | --- |
| X11/Win32 组件 | 子窗口或借用目标、输入适配器、渲染器。应用拥有父窗口、事件循环和进程 |
| GTK 小部件 | 连接到 GTK 的布局和框架。销毁时停止回调，应用稍后释放所借用的模型和终端 |
| 原生 Wayland | 异步次表面和渲染缓冲区。display 的 read/flush、父角色和 commit 均由应用侧负责 |
| POSIX 会话 | 将非阻塞 fd 的等待条件返回给应用 |
| Win32 会话 | 将同步 ConPTY pipe 连接到专用的读写处理。改变终端状态的是进行 dispatch 的应用线程 |

在 borrowed target 中，会将输出目标整体的尺寸与 component 的 viewport 分开。由于指针会减去 viewport 原点，IME 候选则会加上原点，因此即使原点不为 0 的布局，渲染与输入也会保持一致。减去条宽的处理也仅限于 component 内的一次。

销毁时，会先停止对 native callback、待处理的 clipboard、IME 以及渲染的引用，然后再释放所拥有的资源。不会从 component 中销毁 caller 所拥有的 display、父级、模型和终端。通过通用的 [frontend fixture](../../../tests/frontend_component_fixture.c) 和 [对应矩阵](../../../tests/frontend_conformance_matrix.def) 来确认各实现的通用条件。

## 变更时确认的资料

若要更改公开 API，请从 [API索引](../reference/api.md) 查找目标头文件，并与当前实现及功能测试进行核对。搜索转换的限制与公开功能之间的差异请参阅 [试作评估](../search-capability-prototype.md)，更改后的确认方法请参阅 [测试步骤](./testing.md)。

请将公开头文件的说明、文档中的使用示例以及测试的预期行为，与变更后的 API 保持一致。

[文档目录](../index.md)
