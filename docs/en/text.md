# Retrieving, selecting, and searching terminal text

English · [العربية](../ar/text.md) · [Español](../es/text.md) · [Français](../fr/text.md) · [हिन्दी](../hi/text.md) · [日本語](../ja/text.md) · [한국어](../ko/text.md) · [Português](../pt/text.md) · [Русский](../ru/text.md) · [简体中文](../zh-CN/text.md)

You can save terminal contents to a file, search text, and detect particular output.
These operations work with boxrig core alone and do not require a display.
With boxrig UI, you can also combine mouse selection, search highlighting, and recognition-result decorations.

Use snapshots to save contents, exact search for user searches, and monitors or recognizers to detect output.
First, here is an example that extracts text from an existing terminal.

## Retrieve text

This function extracts text from the primary screen and history of an existing terminal.
Call it after your application has passed received data to `boxrig_terminal_feed()`.
For example, the terminal in the [README core example](../../README.md#interpret-terminal-output-without-a-display) contains `Hello` in its text, without the red-color control sequence.
The caller owns the snapshot returned on success.

```c
#include <boxrig/terminal.h>

boxrig_status snapshot_text(boxrig_terminal *terminal,
    boxrig_text_snapshot **snapshot_out)
{
    boxrig_text_snapshot_options options = {
        .screen = BOXRIG_TEXT_SCREEN_PRIMARY,
        .range = NULL,
        .byte_capacity = 1024u * 1024u,
        .line_capacity = 12000
    };
    return boxrig_terminal_create_text_snapshot(terminal, &options, snapshot_out);
}
```

`boxrig_text_snapshot_data()` returns UTF-8 bytes and their length.
Use the length when saving; do not assume NUL termination.
Release the snapshot with `boxrig_text_snapshot_destroy()` when finished.
Terminal updates after creation do not change the snapshot.

Exceeding capacity returns `LIMIT_EXCEEDED`, not a successful partial document.
Borrowed results such as `get_cell()`, used to read screen cells temporarily, remain valid only until the next terminal update.

## Display rows and logical lines

Rows wrapped because of a narrow terminal are treated as one logical line.
A normal newline separates logical lines.
Snapshots and search add no characters at wraps and project logical-line boundaries as LF.

Positions include the screen kind, logical-line ID, column, and revision, rather than only an on-screen row number.
The primary screen includes history; the alternate screen is a separate document.
Arbitrary positions inside wide or combining characters cannot be selection boundaries.

## Selection and copying

Use `boxrig_ui_view_update_selection_with_options()` to change an active selection's shape or unit.
It retains the original anchor and last pointer focus independently of word/line expansion,
so switching to a rectangle and back to words or lines also works with offscreen endpoints.
Pass a current hit to update the focus and policy together, or `NULL` to retain the focus.
The operation publishes one complete selection and does not copy to OS clipboards.
Grid, metrics, layout-provider or retained-endpoint text changes invalidate the retained geometry.
Stale geometry, capacity limits and allocation failures preserve the previous selection.

UI views provide APIs for normal and rectangular selection.
Start with `begin_selection()` or `begin_selection_with_options()` and update the endpoint with `update_selection()`.
Using hit-test results based on text layout keeps interactions aligned with visual appearance even for bidirectional text.

Retrieve copied text with `boxrig_ui_view_create_selection_snapshot()`.
Rectangular selections are projected per display row, without duplicating wide characters, and with LF between rows.
Changing selection appearance does not change the extracted text.

By default, rectangular copying removes selected empty cells and lone ASCII spaces (U+0020) in the contiguous whitespace suffix at the visual right edge of each physical row.
If text exists to the right of the selection, spaces before that text are retained.
Full-width spaces, NBSP, and spaces with combining characters are retained.
The decision uses visual columns, while retained graphemes are emitted in logical order; this is not a simple string-suffix trim for bidirectional text.

To preserve spaces, set `boxrig_ui_view_config.rectangular_copy_policy` to `BOXRIG_UI_RECTANGULAR_COPY_PRESERVE_SPACES`.
The default is `BOXRIG_UI_RECTANGULAR_COPY_TRIM_TRAILING_SPACES`.
After creation, change it with `boxrig_ui_view_set_rectangular_copy_policy()` and read it with `boxrig_ui_view_get_rectangular_copy_policy()`.
Changing the policy preserves selection appearance and geometry, so the same selection can be copied again. Linear selection is unaffected.
Copies to PRIMARY and CLIPBOARD share this per-view policy.

Rows that become empty are retained, with one LF between rows.
For example, an empty second row produces `abc\n`, and three empty rows produce `\n\n`. No extra final LF is added.
A positive-width selection that becomes an empty string succeeds and can replace the clipboard with empty text.
The copy byte limit is checked after trimming. Capacity overflow, allocation failure, and stale selections return no partial text; callers should preserve the previous clipboard on failure.

Updating a rectangle to equal column boundaries retains its anchor as an empty selection.
The update succeeds, and moving left or right extends from the same anchor again.
Row and range queries return zero items, and there are no visual ranges.
Copying returns `BOXRIG_UI_UNAVAILABLE`; leave the existing clipboard unchanged.
Calling `clear_selection()` also removes the retained anchor.

Rectangular endpoints retain their logical line IDs and physical fragment offsets.
After scrolling, synchronize the model and update the endpoint using a fresh hit-test result.
Viewport row numbers are accompanied by `anchor_visual_row_valid`,
`focus_visual_row_valid`, `visual_start_row_valid`, and `visual_row_valid`.
When false, the row is outside the viewport or belongs to an inactive screen, and its row number is zero.
`row_sequence` describes the order within the entire rectangle, including offscreen rows.

Rectangles can extend beyond the viewport height into retained history.
Native rendering components attach the same text analysis used for display.
Unvisited rows preserve wide and combining graphemes and map bidirectional visual columns back to logical text.
Copying includes the entire rectangle, with LF between physical rows including soft wraps. Rendering covers only the visible portion.

Custom renderers create an analysis handle with `boxrig_ui_fragment_layout_provider_create()` and attach it using
`boxrig_ui_view_set_fragment_layout_provider()`.
The resolver returns an owned complete-grid layout for the requested screen and physical fragment.
It needs neither viewport movement nor drawing. Terminal mutation, selection reentry, and handle destruction during analysis are prohibited.
Register a revision reader too, and change its nonzero value when the font or direction policy changes.
Rectangles made with the previous policy become `STALE` and cannot be copied.

The owner calls `boxrig_ui_fragment_layout_provider_destroy()` before releasing its analysis context.
Views retain a handle but never call a destroyed provider's callbacks or context. A view may also be destroyed first.
Replacing or removing a registration invalidates existing rectangles.
When initially attaching a provider to an existing selection, use the same display policy.
Published text geometry remains available until the next frame is accepted.
New selections use the replacement provider's analysis instead.

Analysis results are processed one row at a time; `maximum_retained_layout_bytes` also bounds each returned layout.
Retained selection rows, logical ranges, and copied bytes remain subject to their respective view limits.
A limit, analysis, or allocation failure preserves the previous selection instead of committing a partial result.
An offscreen non-ASCII row without a provider or display layout makes the update return `UNAVAILABLE`.

Use `boxrig_terminal_get_text_fragment_cell()` to inspect retained cells without moving the viewport.
`boxrig_terminal_resolve_text_fragment_cell()` normalizes wide-character continuation cells and returns the complete grapheme range.
Physical fragment indices may change after terminal mutations; verify the logical line ID and revision before reusing them.

Passing a selection to the OS and handling an OSC 52 request from a terminal application are separate operations.
See [Host integration](./host-integration.md) for permission and completion handling of the latter.

## Search for exact matches

In core, create a search with `boxrig_terminal_create_text_search()` and advance it by passing a positive work budget to `boxrig_text_search_resume()`.
In UI, `boxrig_ui_view_begin_search()` and `resume_search()` manage search state and result highlighting.

The query matches UTF-8 bytes exactly.
You can specify forward or backward search, a starting position, and whether to wrap past that position once.
Case folding, Unicode normalization, and arbitrary regular-expression search are not part of this search API.

Results are “in progress,” “match,” or “not found.”
While in progress, return control to the event loop and resume later.
If `reveal_search_result()` moves the viewport after a match, synchronize the model before rendering.

## Monitor text occurrences

Pass a string, the screens to monitor, and whether to include existing contents to `register_text_monitor()`.
`FUTURE_ONLY` reports only matches produced by text changes after registration.
Viewport movement or rewrapping unchanged text does not create a new occurrence.

`EXISTING_AND_FUTURE` first searches a fixed snapshot of the text at registration.
Advance scanning with a work budget passed to `dispatch_text_monitors()`; existing matches are published in primary-then-alternate document order, followed by matches created meanwhile in mutation order.
Events distinguish existing matches from new occurrences.
The application peeks events and consumes them after processing.
Parsing does not invoke application callbacks.

Terminal input and screen updates continue even when capacity limits cause notifications to be lost.
`text_monitor_needs_rescan()` becomes true, and `RESCAN_REQUIRED` is delivered when the notification queue has room.
Process remaining events and call `rescan_text_monitor()` to scan the current text again.
The rescan requirement remains until successful.
A rescan recovers current matches; it cannot recover text that appeared and disappeared while notifications were lost.

Set monitor capacities in `boxrig_terminal_config` when creating the terminal.

| Resource | Default limit | On overflow |
| --- | --- | --- |
| Registrations / total pattern bytes | 32 / 256 KiB | Reject registration without leaving a partial registration |
| Snapshot of existing contents | 8 MiB, 262,144 logical lines | Reject registration or rescan without returning partial text as success |
| New occurrences retained during initial scanning | 1,024 per monitor | Require a rescan |
| Application notification queue | 4,096 per terminal | Require a rescan |
| Contents recorded from one text mutation | 1 MiB, 4,096 logical lines | Continue screen updates and require a rescan |

## Connect recognition results to decorations and actions

`register_text_recognizer()` is a bounded regular-expression API for detecting text such as URLs.
It accepts the following syntax.

| Syntax | Meaning |
| --- | --- |
| UTF-8 characters, `.` | Literal characters, or any one Unicode scalar value |
| Character classes, ranges, negation | Match the specified character set |
| Groups, alternatives | Group an expression or choose between expressions |
| `?`, `*`, `+`, `{m}`, `{m,n}` | Repetition; finite upper bounds also have a limit |
| `^`, `$` | Start and end of a logical line |
| `\n`, `\r`, `\t`, `\\`, `\u{scalar}` | Newline, carriage return, tab, backslash, or the specified scalar value |
| `\d`, `\s`, `\w` | ASCII digit, whitespace, or word characters |

Patterns that can match an empty string, backreferences, lookahead, lookbehind, recursion, and locale-dependent character classes are unsupported.
No Unicode normalization or case folding is performed.
If registration fails, inspect the diagnostic and byte position in the pattern.

Recognition runs per logical line, joining wrapped rows but not crossing normal newlines.
It selects the first match from the left and the longest match at the same starting position.
Matches do not overlap, and both endpoints must be grapheme boundaries that do not split combining characters.

At registration, specify limits for compilation, line length, result counts, and retained data.
The defaults from `boxrig_text_recognizer_limits_default()` allow up to 1 MiB and 1,048,576 columns per line, 4,096 matches per line, and 65,536 matches per recognizer.
Split work with `resume_text_recognizers()` and retrieve events and current results.
Document size limits are checked during resume after registration. A successful registration can still produce `SCOPE_INCOMPLETE` when the document exceeds those limits.
Notified results are fully committed, but releasing the previous results may still require work. Keep resuming until `more_work_out` becomes false.
The work budget is not a time limit. Operations such as memory allocation and materializing one capture result remain indivisible.

Apply UI text annotations to recognized ranges to add colors or underlines.
On `RESCAN_REQUIRED`, remove that recognizer's decorations and rescan.
`SCOPE_INCOMPLETE`, caused by reaching line-length or match-count limits, is not a complete result.
If a result query returns `INCOMPLETE` or `STALE`, do not apply previous results to current text.
On a click, query the current recognition result before executing the application's action.

Exact search, text monitoring, and regular-expression recognition are separate APIs.
The earlier transformation-search prototype cannot be used as a current search feature.

## Positions after updates and work budgets

Snapshots retain the text captured at creation, but terminal updates can affect search cursors and ranges.
If `STALE` is returned, do not apply an old position directly to current text.
Choose retrieval, a new search, or revalidation with `rebase_text_range()` as appropriate.

Work budgets are integers representing scanned cells, bytes, or similar units.
Split work into small budgets while also handling input and rendering.
Distinguishing capacity exhaustion, invalid ranges, and stale results lets you process long histories without blocking the UI.

[Core API](../../include/boxrig/terminal.h), [UI selection and search API](../../include/boxrig/ui/view.h), [Documentation index](./index.md)
