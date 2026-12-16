# 字符处理的处理量与保持量

[English](../en/text-workload-measurements.md) · [العربية](../ar/text-workload-measurements.md) · [Español](../es/text-workload-measurements.md) · [Français](../fr/text-workload-measurements.md) · [हिन्दी](../hi/text-workload-measurements.md) · [日本語](../ja/text-workload-measurements.md) · [한국어](../ko/text-workload-measurements.md) · [Português](../pt/text-workload-measurements.md) · [Русский](../ru/text-workload-measurements.md) · 简体中文

本文将说明如何查看搜索、出现监视、正则表达式识别以及复制/粘贴所使用的处理量和内存量。测量驱动会生成包含较长回滚历史或大量匹配的输入，并输出已访问的单元格和字节、已分配量以及通知队列的最大条目数。有关 API 的使用方法及简短代码示例，请参阅[字符串指南](./text.md)。

## 目标功能

针对完全匹配搜索的恢复、出现监控的初始扫描与变更通知、正则表达式识别、字符串的复制与粘贴进行处理。统计已处理的单元格、字节、公开 API 的 work unit 以及已预留量，并确认处理量与保留量的上限。通常测试的通过与否不使用经过时间。

## 执行方法

在仓库根目录下执行。构建环境请参阅[构建指南](./building.md)。

```sh
make measure-text-workloads
```

在单独的进程中启动每个 workload，并将以 `MEASURE text workload=...` 开头的行输出到标准输出。仅用于测量的构建会定义 `BOXRIG_MEASURE_TEXT_WORKLOADS`，常规库则不包含 counter 或测量分支。默认编译设置为 `-O2 -g`，不添加 ASan/UBSan。输入的生成与测量处理可在 [measure_text_workloads.c](../../tests/measure_text_workloads.c) 中确认，构建与执行对象可在 [Makefile](../../Makefile) 中确认。

在保留大量现有匹配项的同时进行更新的条件，可在构建后单独执行。

```sh
build/text-measurement/measure_text_workloads recognizer-retained-matches
```

在整体测试中，使用该驱动的 `self-test`，通过少量输入来验证计数与结果的匹配性。若要保存结果，请一并记录目标提交、输入、构建配置以及运行环境。

## 输入与指标

| 工作负载 | 输入、目的 |
| --- | --- |
| `maximum-scrollback` | 1列，回滚历史1,048,576行进行不匹配搜索 |
| `long-soft-wrap` | 由262,145个`a`组成的1个逻辑行进行不匹配搜索 |
| `many-matches` | 在初始监控中枚举65,536行的`hit` |
| `continuous-output` | 在扫描1 MiB的初始数据之前，追加256行的`hit` |
| `large-copy-paste` | 将1 MiB的snapshot按64 KiB分块，以16个片段发送 |
| `recognizer-long-line` | 将 1,048,576 个 `a` 通过 `a+` 识别为 1 条 |
| `recognizer-many-patterns` | 为 4,096 个 `a` 注册 32 个识别器 |
| `recognizer-continuous-output` | 将同一逻辑行交替 4,096 次地更改为 `hit`/`miss` |
| `recognizer-off-viewport` | 识别位于 262,143 行回滚历史开头的 `target` |
| `recognizer-retained-matches` | 在保留 1,024 行现有匹配的情况下更新另一行，并确认匹配的标识符 |

最后一个条件用于单独执行，`make measure-text-workloads` 会执行前 9 个条件。在前 9 个条件中，会将图像、通知等不属于目标的容量设为 0。对于事件容量，会预留所需数量和终端余量，从而区分 overflow 的确认与保留量的测量。其中，识别器的 4 个条件会将 dirty line 容量设为 1，同时也会确认不会保留全部不一致的回滚历史。

| 输出项 | 含义 |
| --- | --- |
| `fragments`、`projected_bytes` | 回滚历史与当前显示的物理行片段数、目标逻辑正文对应的 UTF-8 字节数 |
| `visited_cells`、`visited_bytes` | 哈希、投影、搜索与监控中实际访问的量 |
| `work_units`、`dispatches` | 从公开 budget 中消耗的量、budget 为 4,096 时的调用次数 |
| `recognizers`、`events`、`matches` | 已注册的识别器、已提取的事件、匹配的条数 |
| `input_bytes`、`paste_chunks` | 需要处理的输入字节数、通过粘贴发送的片段数 |
| `allocations`、`allocation_peak_bytes` | 测量区间内的分配次数、该区间内启动的分配同时存活量的最大值 |
| `peak_rss_kib` | 包含输入构建在内的进程存活期间的最大 RSS |
| `event_queue_high_water`、`staging_queue_high_water` | 监控的已发布队列与暂存队列中同时保留的事件的最大数量 |
| `recognizer_event_queue_high_water` | 识别事件队列的最大保留件数 |
| `recognizer_prepare_steps`、`recognizer_unbudgeted_prepare_steps` | 识别行尾、UTF-8、边界及准备处理的步数，其中未计入预算的步数 |
| `recognizer_cursor_creations` | 新增预留 NFA 状态区域的次数 |
| `recognizer_match_identity_comparisons` | 已保存的匹配项与标识符进行比对的次数 |

每个条件下所测量的项目各不相同，未设置值的项将为 0。例如，`recognizer-retained-matches` 是用于查看标识符保留情况和比较次数的条件，不会测量 RSS。

## 处理量与保持量的读取方法

完全匹配搜索不持有额外索引，会继续进行带有预算的线性扫描。较长的单逻辑行也可以分多次处理，消耗总量和恢复次数可通过 `work_units` 和 `dispatches` 进行确认。监控时会扫描不会发生变化的初始快照，并以固定容量保存该期间内的未来事件。内容哈希会针对发生变更的行重新计算。

识别器会将行尾搜索和 UTF-8 预处理也计入 budget，并复用 NFA 的状态区域。`recognizer_unbudgeted_prepare_steps` 是用于检查预处理中是否存在未计入 budget 的项的指标。`recognizer-retained-matches` 还会确认未更新的行的匹配标识符得以保留。

复制时会创建拥有所需范围数据的 snapshot，粘贴则会分割后发送到现有 transaction。即使在此条件下 `work_units` 为 0，也并不意味着没有进行复制或发送。请将搜索恢复处理所消耗的单位，与复制、粘贴的字节数或片段数分开读取。

已分配内存量通过 linker wrapper 进行统计。在构建完初始数据后开始测量的条件下，该数据的已分配内存量不会计入 `allocation_peak_bytes`。由于 RSS 也包含初始数据，因此两者的测量范围不同。

## 限制与相关 API

此测量可确认的是，在指定输入和容量设置下的处理量、保留量以及结果的完整性。RSS 也依赖于操作系统和 allocator。请勿将其等同于一般操作时间，也请勿用于与其他终端的速度比较。

预算和容量的指定、结果的获取请参阅[字符串指南](./text.md)，当前的管理方式请参阅[内部设计](./development/internals.md)。Unicode转换的试作与公开功能之间的差异在[搜索转换的试作评估](./search-capability-prototype.md)中进行了说明。

[文档目录](./index.md)
