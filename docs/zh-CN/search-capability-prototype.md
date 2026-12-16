# 搜索转换的试作评估

[English](../en/search-capability-prototype.md) · [العربية](../ar/search-capability-prototype.md) · [Español](../es/search-capability-prototype.md) · [Français](../fr/search-capability-prototype.md) · [हिन्दी](../hi/search-capability-prototype.md) · [日本語](../ja/search-capability-prototype.md) · [한국어](../ko/search-capability-prototype.md) · [Português](../pt/search-capability-prototype.md) · [Русский](../ru/search-capability-prototype.md) · 简体中文

关于在字符串搜索中加入大小写转换和 Unicode 规范化的试验，现记录评估结果与是否采纳。先给出是否采纳的结论，随后依次按转换、与原始字符位置的对齐、处理量、正则表达式的顺序说明依据。当前可用的搜索与识别 API 请参阅[字符串指南](./text.md)。

## 评估目的与通过与否

这是一份评估记录，用于评估是否可将 Unicode 的大小写转换、规范化以及正则表达式加入处理量和内存量受限的搜索中。当前的全匹配搜索使用 UTF-8 字节匹配，不支持 case folding 或规范化标志。

在试作中，已确认转换后的匹配以及向原始字符范围的还原。但是，由于未满足以下条件，以整数处理量中断并恢复某一次转换，且外部库内的分配也控制在上限以内，因此未采用将其加入完全匹配搜索的做法。

## 试作与公开功能的区别

试作位于 [search_transform_prototype.c](../../tests/search_transform_prototype.c)，不会链接到产品库。使用固定的 utf8proc 2.12.0 和 Unicode 18.0.0，同时也会测试全部 1,112,064 个 Unicode 标量的转换。

后续添加的正则表达式识别是另一个公开功能。它并非采用具有受限范围和处理量的 NFA、并增加完全匹配搜索 flag 的方式。当前的使用方法请参阅[字符串的获取、选择、搜索](./text.md)。

## 大小写转换与规范化

| 评估的转换 | 含义 | 不包含的内容 |
| --- | --- | --- |
| 默认大小写折叠 | Unicode 默认的大小写视为相同 | 本地化特有的转换、规范化 |
| NFC | 规范分解与合成 | 兼容性映射 |
| 规范无大小写 | 默认大小写折叠与规范合成 | 本地化特有的转换 |

NFKC、重音符号去除、`UTF8PROC_IGNORE` 不在适用范围内。例如，NFC 不会将 `①` 与 `1` 视为相同。在 default case fold 中，`İ` 会与 `i` 结合成组合点，因此不会仅与 ASCII 的 `i` 匹配。含义与所有权均参照了[固定版头文件](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h)与[官方 C API](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html)。

## 与原始字符位置的对应

将原始记号边界以及转换至相同位置后的字节边界分别保存到两个数组中。仅当匹配的起始和结束位置均存在于对应表中时，才返回原始范围。

| 原始字符串 | 搜索字符串、转换 | 结果 |
| --- | --- | --- |
| `Straße` | `STRASSE`、大小写折叠 | 一致。原始 0~7 字节 |
| `ß` | `ss`、大小写折叠 | 一致。原始 0~2 字节 |
| `ß` | `s`、大小写折叠 | 转换中途结束，因此不一致 |
| `Cafe`＋U+0301 | `Café`、NFC | 一致。原始 0~6 字节 |
| `E`＋U+0301 | `é`、规范无大小写 | 一致。原始 0~3 字节 |

这些范围不包含终端。若要将其采用到产品中，则需要在固定 Unicode 版本的 NormalizationTest 以及整个边界上，确认每个书写单元的转换结果经连接后的结果与整个文档的转换结果一致。仅凭代表性示例的成功并不能确定公开契约。

## 处理量与内存条件

源与转换后的 UTF-8 分别为 65,536 字节，单次转换所传递的书写素为 4,096 字节，边界最多为 65,537 条。保留量的上限为 `65,537 + 2 × 65,537 × sizeof(size_t)`，64 位时为 1,114,129 字节，32 位时为 589,833 字节。失败时不会返回中途对象。

所有标量单独转换时的最大输出为case fold 对 U+0390 为 2→6 字节，NFC 与 canonical caseless 对 U+1D160 为 4→12 字节。这是固定数据版的实测值，并不会作为未来版本的上限予以固定。

`utf8proc_map()` 在内部会预留所需容量，不会接收 caller 的 allocator 或预留前的 hard limit。也没有返回单次处理中间状态的恢复 API。由于此 [公开 API 的条件](https://github.com/JuliaStrings/utf8proc/blob/v2.12.0/utf8proc.h)，无法实现与当前搜索相同的处理量与预留契约。

若要重新考虑，则需先设计以下内容，可在整数单位下重新开始标量转换、规范排序和合成的 cursor，以及由 caller 所拥有的固定容量 storage、对原始边界的处理。这并非只需追加字符串转换结果的改动。

## 正则表达式

POSIX 的 [regexec](https://pubs.opengroup.org/onlinepubs/9799919799/functions/regexec.html) 由于标准 API 缺乏带长度的 subject、中断/恢复、stack/heap 以及处理量上限，也无法实现与 Win32 的通用实现，因此并未采用。

[PCRE2](https://www.pcre.org/current/doc/html/pcre2api.html) 具有带长度的 subject、match、depth、heap limit，以及通过 callout 实现的中断。但是，它并非从已中断状态继续的 cursor，而是在重新调用时重新进行搜索。在 JIT 中，这些限制的含义也会发生变化。传递带上限的全正文副本的方法，与用于避免复制全部回滚历史的搜索条件并不匹配。

当前识别功能使用的是 boxrig 自有的 Thompson NFA。已公开 state、处理量、逻辑行、结果、snapshot 的上限以及 pull event。尚未添加带后向/回溯的交互式 regex search、capture、backreference、lookaround、正则化、case folding。

## 重新验证方法与来源

`make test` 包含了试作功能、保障以及全部标量检查。各个连接可在 [Makefile](../../Makefile) 和 [试作测试](../../tests/test_search_transform_prototype.c) 中确认。无需将试作链接到正式环境中进行测试。

正则表达式的外部条件请参阅[PCRE2的限制](https://www.pcre.org/current/doc/html/pcre2limits.html)与[build、resource limits](https://www.pcre.org/current/doc/html/pcre2build.html)，所采用的识别器的处理量请参阅[文字处理的测量](./text-workload-measurements.md)。

[文档目录](./index.md)
