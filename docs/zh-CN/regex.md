# 任意字符串的正则表达式匹配

[English](../en/regex.md) · [العربية](../ar/regex.md) · [Español](../es/regex.md) · [Français](../fr/regex.md) · [हिन्दी](../hi/regex.md) · [日本語](../ja/regex.md) · [한국어](../ko/regex.md) · [Português](../pt/regex.md) · [Русский](../ru/regex.md) · 简体中文

`boxrig/regex.h` 是一个在不生成终端或 GUI 的情况下匹配 UTF-8 字符串的 API。需链接 `libboxrig.a` 或共享库 `libboxrig.so` 后使用。可使用与屏幕字符串识别器相同的语法和匹配规则进行匹配。

## 在 CLI 中尝试

以下示例是一个从标准输入中查找最左最长匹配的命令。

```sh
make boxrig-regex
printf 'zaaa' | build/boxrig-regex 'a|aa' 0 1
```

结果 `match 1 3` 表示从输入的字节位置 1 起向前直到位置 3 之前的匹配。`work` 是用于匹配的处理量。将最后一个参数设为 1 时，会以 1 个单位为单位重新开始处理。起始字节位置的默认值为 0，单次处理量的默认值为 4096。结束值为，匹配时为 0，不匹配时为 1，输入或模式出错时为 2。

对于包含 NUL 的模式，请使用 `--pattern-file FILE`。输入中的 NUL 也属于匹配对象。CLI 的容量为模式 64KiB、输入 1MiB。超过这些容量时会报错。

## 在 API 中使用

使用 `boxrig_regex_limits_default()` 创建容量设置，并将模式和字节长度传递给 `boxrig_regex_compile()`。获取到的编译结果是不可变的 `boxrig_regex_program`。发生失败时，通过 `boxrig_text_regex_diagnostic` 的代码和 `pattern_offset` 来确认原因和位置。
诊断型与画面识别器相同。

匹配使用 `boxrig_regex_matcher_create()`。指定输入、字节长度和起始字节位置后，即可获得对输入进行验证并复制后的匹配器。创建时的验证与复制是随输入长度成正比的同步处理。对于无效的 UTF-8 或起始位置，请在返回的错误位置中进行确认。

向 `boxrig_regex_matcher_resume()` 传递正的处理量时，匹配就会继续进行。在 `IN_PROGRESS` 状态期间，会重新启动同一个匹配器。在 `MATCH` 状态下，从 `start` 到 `end` 之前的范围即为匹配区间，位置以原始输入的字节为单位。在 `NOT_FOUND` 状态下，匹配已经结束。已结束的匹配器无法重新启动。

匹配器用于保存输入和编译结果，因此创建后即可修改或释放调用方的输入。调用方程序的引用也可通过 `boxrig_regex_program_destroy()` 释放。当由多个所有者持有程序时，请使用 `boxrig_regex_program_retain()`。每个获取到的引用都需要释放。对同一程序的共享操作和引用计数修改，请在调用方中进行序列化。
匹配器本身通过 `boxrig_regex_matcher_destroy()` 释放。

## 语法与匹配规则

可以使用字面量、`.`、字符类、组、`|`、`?`、`*`、`+`、`{m}`、`{m,n}`、`^`、`$`。元字符转义、`\n`、`\r`、`\t`、`\u{hex}` 也可使用。`\d`、`\s`、`\w` 是 ASCII 字符类。同时也支持用于指定 Unicode 字符类的 `\p{L}` 等。将在后文“Unicode 字符类”中说明。
不支持与空字符串匹配的表达式、后向引用、预读/后读，以及连续的量指定符。

以 Unicode 标量单位进行字符串匹配，并将整个匹配范围限制在扩展书写单元边界之内。例如，对于由 `a` 与组合重音构成的字符，仅使用 `.` 无法匹配。如果起始位置位于书写单元中间，则从下一个书写单元边界开始查找。若将 UTF-8 的延续字节指定为起始位置，则会报错。

`^` 和 `$` 指的是整个输入的开头和结尾。即使改变起始位置，开头的意思也不会改变。`.` 也与换行符匹配，不会进行规范化或大小写转换。当同一起始位置存在多个匹配时，会返回最长的那个。

可以为模式长度、状态数、迭代次数和输入长度分别设置容量。0 不表示无限制。对于固定模式，即使发生不匹配，总匹配处理量也与输入长度成正比。处理量的 1 个单位是指访问状态、状态转移或确认输入位置。对于字符类的访问，会比较该类所包含的范围。对于包含 Unicode 字符种的类，每次访问最多检查一次字符种，并在固定时间内完成检查。

## Unicode 字符类型

一般类别是对字符、数字、符号等的分类。`\p{category}`匹配属于该类别的一个 Unicode 标量。`\P{category}`匹配不属于该类别的 Unicode 标量。分类依据是随 boxrig 一同提供的 utf8proc 的 Unicode 数据。类别定义请参阅[Unicode 一般类别表](https://www.unicode.org/reports/tr44/#General_Category_Values)，分类 API 请参阅[utf8proc 官方资料](https://juliastrings.github.io/utf8proc/doc/utf8proc_8h.html)。

可使用的名称为以下缩写。区分大小写，且不得省略波浪括号。

| 名称 | 含义 | 细分类 |
|---|---|---|
| `L` | 字符 | `Lu`、`Ll`、`Lt`、`Lm`、`Lo` |
| `M` | 连接符号 | `Mn`、`Mc`、`Me` |
| `N` | 数字 | `Nd`、`Nl`、`No` |
| `P` | 标点等分隔符号 | `Pc`、`Pd`、`Ps`、`Pe`、`Pi`、`Pf`、`Po` |
| `S` | 符号 | `Sm`、`Sc`、`Sk`、`So` |
| `Z` | 空白、行、段落分隔符 | `Zs`、`Zl`、`Zp` |
| `C` | 控制字符、格式控制、私有、未分配等 | `Cc`、`Cf`、`Cs`、`Co`、`Cn` |
| `LC` | 大写、小写、标题字符 | `Lu`、`Ll`、`Lt` 的集合 |

也可以直接指定子分类。例如，`\p{Lu}`匹配大写字母，`\p{Nd}`匹配十进制数字。`Cs`是代理字符的分类，但由于有效的 UTF-8 输入不包含代理字符，因此不会匹配。字符体系类如 `\p{Greek}`、一般类别以外的属性如 `\p{White_Space}`、以及长名称如 `Letter` 均不在范围内。未支持的名称或波浪括号错误将导致 `BOXRIG_TEXT_REGEX_INVALID_ESCAPE`，位置指向转义起始处的反斜杠。

`\p` 和 `\P` 可以单独使用，也可以放在 `[]` 中使用。字符类的各个元素均为并集。例如，`[\P{L}A]` 与“非字符，或 A”相匹配。`[^\P{L}]` 用于对该集合取否定，因此其匹配的字符类别与 `\p{L}` 相同。如果像 `[a-\p{L}]` 这样将字符类别用于范围的端点，则会引发 `BOXRIG_TEXT_REGEX_INVALID_RANGE`。
如果要将连字符作为字符包含在内，请将其置于类的开头或结尾，或者对其进行转义。

在以下公式中，可以获取包含日文的主机名以及其前面的协议。

```sh
printf '前 https://example.みんな/' | build/boxrig-regex --captures '(?<scheme>https?)://(?<host>[\p{L}0-9.-]+)' 0 1
```

整个匹配范围为输入字节位置 4 至 29 之前的部分。捕获位置以匹配部分的起始位置为基准，`scheme` 为 0 至 5，`host` 为 8 至 25。该表达式用于提取主机名候选，而非验证整个域名的有效性。

`\d`、`\s`、`\w` 仍仅限于 ASCII。例如，全角数字可通过 `\p{Nd}` 匹配，但无法通过 `\d` 匹配。此外，`\p{Zs}` 包含全角空格，但不包含制表符和换行符。

书写素边界规则也同样适用。对于将 `e` 与组合重音组合而成的字符，`e` 属于 `L`，重音属于 `M`。由于 `\p{L}+` 无法在书写素中途完成整个匹配，因此不会匹配该字符。若也要纳入组合符号，请使用 `[\p{L}\p{M}]+`。

## 获取捕获组

`(expression)` 是带编号的捕获组，`(?<name>expression)` 是带名称的捕获组。编号按左括号的顺序从 1 开始分配，0 表示整个匹配。`(?:expression)` 仅进行分组，不分配编号。名称必须是符合 `[A-Za-z_][A-Za-z_0-9]*` 的 ASCII 字符串，不能使用相同的名称。

当所有匹配的整体范围相同时，优先采用左侧选项和贪婪迭代。例如，将 `(a|aa)(a?)` 与 `aa` 匹配时，第 1 组为 `a`。将 `(a*)(a*)b` 与 `aaab` 匹配时，第 1 组为 `aaa`。在空迭代中，会终止重新访问相同输入位置和状态的路径。因此，将 `(a?)*b` 与 `aaab` 匹配时，第 1 组为最后一个 `a`。若仅为 `b`，则为空字符串。
对于重复的组，会保留最后加入的值。如果在后续迭代中未经过该组，则保留的是之前的加入值。

在 `MATCH` 之后调用 `boxrig_regex_matcher_result()`，即可获取不可变的结果。按编号获取时使用 `boxrig_regex_result_get_capture()`，按名称获取时使用 `boxrig_regex_result_get_named_capture()`。如果 `participated` 为 false，则表示未参与。若以空字符串参与，则为 true，且 `start` 与 `end` 相等。

捕获位置是以 UTF-8 字节为单位的，以 `boxrig_regex_result_data()` 返回的匹配部分起始位置为 0。其基准与匹配器返回的整个输入中的位置不同。捕获的两端为 Unicode 标量边界，也可以指定书写素内部。例如，当 `(a)\u{0301}` 匹配由 `a` 和组合重音构成的字符时，第 1 组为字节范围 `[0, 1)`。

即使在释放匹配器或程序之后，仍可读取结果。请对每个用完的引用调用 `boxrig_regex_result_destroy()`。在 CLI 中，若在开头指定 `--captures`，即可按编号显示捕获范围和未捕获内容。

```sh
printf 'zb' | build/boxrig-regex --captures '(?<missing>a)?(a*)b' 0 1
```

## 保存设置前验证名称

对已编译的程序调用 `boxrig_regex_program_find_named_group()`，即可获取名称的存在与否及其编号。无需准备输入、匹配器或终端。例如，要在设置保存时验证模板中的 `${path}`，请传递名称 `path`。

```c
bool found;
size_t group;
boxrig_status status = boxrig_regex_program_find_named_group(
    program, "path", &found, &group);
```

如果名称已定义，则 `status` 为 `BOXRIG_STATUS_OK`，`found` 为 true，`group` 为 1 或以上的数字。若未定义，则保持为 `OK`，`found` 为 false，`group` 为 0。应用端请使用此结果拒绝未定义的引用。区分大小写，空字符串以及不符合名称语法的字符串也会被视为未定义。若参数为 NULL，则返回 `INVALID_ARGUMENT`，并将非 NULL 的输出目标设为 false、0。

`(?<path>a)?b` 中的 `path` 即使不参与匹配也已定义。也可以搜索通过 `{0}` 将重复次数设为 0 的组。基于编号的引用，0 到 `boxrig_regex_program_group_count()` 均有效。编号 0 表示整个匹配，没有名称。搜索不会分配内存或重新编译，也不会更改程序内容或引用计数。在共享同一程序的情况下，序列化与其他 API 一样是必需的。

## 与画面识别器共享

要共享程序，请使用 `boxrig_terminal_register_compiled_text_recognizer()` 进行注册。由于识别器会保留对程序的引用，因此可以在注册后释放调用方的引用。编译占用空间已在程序中确定，注册时使用的是扫描、快照和结果的占用空间。即使在传递模式的现有注册 API 中，也可使用相同的捕获内容。

画面结果是通过将识别器 ID、`match_id` 和 `result_set_revision` 传递给 `boxrig_terminal_text_recognizer_result()` 来获取的。由于会返回识别时的捕获内容，因此在获取时不会重新进行匹配。在正文或布局发生变更、结果 revision 被更新、或识别器被解除后，结果将变为 `STALE`。在此之前已获取的结果，在更新或销毁终端之后仍然有效。

## 捕获容量

可通过 `capture_capacity` 限制组数，通过 `capture_byte_capacity` 限制比对中的捕获数据保留量。默认值为 32 组·16MiB，最大值为 256 组·256MiB。即使输入变长，比对中的捕获数据保留量也不会增加。超出容量的表达式会导致编译错误。处理量的 1 个单位也包括上限范围内的组信息的复制。

画面识别器的 `result_byte_capacity` 会针对每个结果集合，限制匹配部分的字节序列与捕获信息之和。默认值为 16MiB。由于当前集合与下一个正在扫描的集合会同时存在，因此最多会保留 2 个集合分的数据。若超过该容量，则会返回表示不完整的通知，且不会公开中途的结果。应用获取并保留的结果的引用不包含在此上限之内。请由应用方自行管理释放时机与保留数量。
