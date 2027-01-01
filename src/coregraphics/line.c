/* boxrig - Under MIT. */
#include "line.h"
#include "ui/glyph_fit.h"
#include <limits.h>
#include <stdlib.h>

void mac_line_release(mac_line *line)
{
    if (line->line) CFRelease(line->line);
    boxrig_text_layout_destroy(line->layout);
    free(line->cells);
}

/* The cell owns all UTF-16 units of a grapheme, including combining marks
 * and the second surrogate of a supplementary character. */
static size_t owner(const mac_line *line, CFIndex index)
{
    size_t low = 0, high = line->count;
    while (high - low > 1) {
        size_t mid = low + (high - low) / 2;
        if (line->cells[mid].start <= index) low = mid;
        else high = mid;
    }
    return low;
}

bool mac_shape_line(const mac_fonts *fonts, const boxrig_terminal *terminal,
    boxrig_text_screen screen, size_t fragment, size_t columns, mac_line *line)
{
    bool ok = false;
    boxrig_text_cluster_input *clusters = calloc(columns, sizeof(*clusters));
    size_t *order = calloc(columns, sizeof(*order));
    line->cells = calloc(columns, sizeof(*line->cells));
    CFMutableAttributedStringRef text = CFAttributedStringCreateMutable(NULL, 0);
    if (!text || !line->cells || !clusters || !order || !columns) goto done;
    size_t byte_offset = 0;
    for (size_t column = 0; column < columns;) {
        mac_cell *item = &line->cells[line->count];
        boxrig_cell_view *cell = &item->cell;
        if (boxrig_terminal_get_text_fragment_cell(terminal, screen, fragment, column, cell) != BOXRIG_STATUS_OK ||
            cell->continuation || cell->text_length > LONG_MAX) goto done;
        size_t width = cell->column_width ? cell->column_width : 1;
        size_t bytes = cell->text_length ? cell->text_length : 1;
        if (width > columns - column || byte_offset > SIZE_MAX - bytes) goto done;
        CFStringRef value = CFStringCreateWithBytes(NULL,
            (const UInt8 *)(cell->text_length ? cell->text : " "), (CFIndex)bytes, kCFStringEncodingUTF8, false);
        if (!value) goto done;
        item->start = CFAttributedStringGetLength(text);
        CFRange span = CFRangeMake(item->start, CFStringGetLength(value));
        CFAttributedStringReplaceString(text, CFRangeMake(item->start, 0), value);
        CFRelease(value);
        unsigned int face = !!(cell->attributes & BOXRIG_CELL_BOLD) +
            2u * !!(cell->attributes & BOXRIG_CELL_ITALIC);
        CFAttributedStringSetAttribute(text, span, kCTFontAttributeName, fonts->faces[face]);
        clusters[line->count++] = (boxrig_text_cluster_input){
            .logical_column = column, .column_count = width,
            .text_offset = byte_offset, .text_length = bytes,
            .style_key = cell->attributes, .hyperlink_key = cell->hyperlink_handle
        };
        column += width;
        byte_offset += bytes;
    }
    CFRange all = CFRangeMake(0, CFAttributedStringGetLength(text));
    CFAttributedStringSetAttribute(text, all, kCTForegroundColorFromContextAttributeName, kCFBooleanTrue);
    /* Fix the paragraph origin at the left grid edge even for RTL prompts. */
    CTWritingDirection direction = kCTWritingDirectionLeftToRight;
    CTParagraphStyleSetting setting = {kCTParagraphStyleSpecifierBaseWritingDirection, sizeof(direction), &direction};
    CTParagraphStyleRef paragraph = CTParagraphStyleCreate(&setting, 1);
    if (!paragraph) goto done;
    CFAttributedStringSetAttribute(text, all, kCTParagraphStyleAttributeName, paragraph);
    CFRelease(paragraph);
    line->line = CTLineCreateWithAttributedString(text);
    if (!line->line) goto done;
    CFArrayRef runs = CTLineGetGlyphRuns(line->line);
    size_t count = 0;
    for (CFIndex n = 0; n < CFArrayGetCount(runs); ++n) {
        CTRunRef run = CFArrayGetValueAtIndex(runs, n);
        CFRange range = CTRunGetStringRange(run);
        if (!range.length) continue;
        size_t first = owner(line, range.location);
        size_t last = owner(line, range.location + range.length - 1);
        bool rtl = (CTRunGetStatus(run) & kCTRunStatusRightToLeft) != 0;
        for (size_t k = 0; k <= last - first; ++k) {
            size_t logical = rtl ? last - k : first + k;
            /* A fallback run may start inside a cluster already visited. */
            if (line->cells[logical].start < range.location) continue;
            if (count == line->count) goto done;
            clusters[logical].bidi_level = rtl;
            clusters[logical].font_key = (uint64_t)n + 1;
            order[count++] = logical;
        }
    }
    if (count != line->count || boxrig_ui_text_layout_create_ordered(
        clusters, count, columns, order, &line->layout) != BOXRIG_TEXT_LAYOUT_OK) goto done;
    size_t visual = 0;
    for (size_t i = 0; i < count; i++) {
        line->cells[order[i]].visual = visual;
        visual += clusters[order[i]].column_count;
    }
    ok = true;
done:
    if (text) CFRelease(text);
    free(order);
    free(clusters);
    return ok;
}

/* Keep Core Text's contextual shaping, then move each glyph group to its
 * terminal cell. CTRun positions are relative to the line, not to the run. */
void mac_draw_text(const mac_line *line, CGContextRef context, CGRect row,
    const boxrig_font_effective_metrics *metrics, boxrig_ui_view *view)
{
    CFArrayRef runs = CTLineGetGlyphRuns(line->line);
    for (CFIndex n = 0; n < CFArrayGetCount(runs); n++) {
        CTRunRef run = CFArrayGetValueAtIndex(runs, n);
        CFIndex length = CTRunGetGlyphCount(run);
        for (CFIndex begin = 0; begin < length;) {
            CFIndex index;
            CTRunGetStringIndices(run, CFRangeMake(begin, 1), &index);
            size_t logical = owner(line, index);
            const mac_cell *item = &line->cells[logical];
            CFIndex end = begin + 1;
            while (end < length) {
                CTRunGetStringIndices(run, CFRangeMake(end, 1), &index);
                if (owner(line, index) != logical) break;
                end++;
            }
            CFRange glyphs = CFRangeMake(begin, end - begin);
            begin = end;
            if (!item->cell.text_length || (item->cell.attributes & BOXRIG_CELL_CONCEALED) ||
                !boxrig_ui_view_text_blink_visible(view, item->cell.attributes)) continue;
            CGPoint origin;
            CTRunGetPositions(run, CFRangeMake(glyphs.location, 1), &origin);
            CGFloat x = item->visual * metrics->cell_width;
            CGFloat width = (item->cell.column_width ? item->cell.column_width : 1) * metrics->cell_width;
            CGFloat natural = CTRunGetTypographicBounds(run, glyphs, NULL, NULL, NULL);
            boxrig_rgb color = item->paint.colors.foreground;
            CGContextSaveGState(context);
            CGContextClipToRect(context, CGRectMake(x, row.origin.y, width, row.size.height));
            CGContextSetRGBFillColor(context, color.red / 255., color.green / 255., color.blue / 255., 1);
            CGContextTranslateCTM(context, x + (natural < width ? (width - natural) / 2 : 0),
                CGRectGetMaxY(row) - metrics->baseline);
            if (natural > width) CGContextScaleCTM(context, width / natural, 1);
            CGContextSetTextMatrix(context, CGAffineTransformIdentity);
            CGContextSetTextPosition(context, -origin.x, 0);
            CTRunDraw(run, context, glyphs);
            CGContextRestoreGState(context);
        }
    }
}
