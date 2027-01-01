/* boxrig - Under MIT. */
#include "line.h"

#include <limits.h>
#include <math.h>
#include <stdlib.h>

typedef struct mac_image {
    boxrig_image_handle handle;
    uint64_t revision;
    boxrig_premultiplied_image pixels;
    bool used;
    struct mac_image *next;
} mac_image;

typedef struct mac_placement {
    boxrig_image_placement_view placement;
    mac_image *image;
} mac_placement;

struct boxrig_coregraphics_renderer {
    mac_fonts fonts;
    CGContextRef context, candidate;
    boxrig_renderer_target target;
    boxrig_renderer_lifecycle *lifecycle;
    boxrig_ui_fragment_layout_provider *provider;
    size_t redrawn, placement_count;
    mac_placement *placements;
    mac_image *images;
    bool force, valid, preedit;
    uint64_t revision;
};

static uint64_t revision(void *context)
{
    return ((boxrig_coregraphics_renderer *)context)->fonts.metrics.layout_revision;
}

static boxrig_ui_status analyze(void *context, const boxrig_terminal *terminal,
    boxrig_text_screen screen, size_t fragment, size_t limit, boxrig_text_layout **out)
{
    boxrig_coregraphics_renderer *renderer = context;
    size_t rows, columns;
    boxrig_terminal_size(terminal, &rows, &columns);
    mac_line line = {0};
    *out = NULL;
    boxrig_ui_status result = BOXRIG_UI_UNAVAILABLE;
    if (mac_shape_line(&renderer->fonts, terminal, screen, fragment, columns, &line)) {
        if (boxrig_text_layout_estimated_bytes(line.layout) <= limit) {
            *out = line.layout;
            line.layout = NULL;
            result = BOXRIG_UI_OK;
        } else result = BOXRIG_UI_LIMIT_EXCEEDED;
    }
    mac_line_release(&line);
    return result;
}

static boxrig_ui_status provider(void *context, boxrig_ui_fragment_layout_provider **out)
{
    *out = ((boxrig_coregraphics_renderer *)context)->provider;
    return BOXRIG_UI_OK;
}

static int prepare_target(void *context, const boxrig_renderer_target *target)
{
    boxrig_coregraphics_renderer *r = context;
    if (target->width > INT_MAX || target->height > INT_MAX ||
        target->width > SIZE_MAX / 4 / target->height) return -1;
    CGColorSpaceRef space = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
    if (!space) return -1;
    r->candidate = CGBitmapContextCreate(NULL, target->width, target->height, 8,
        (size_t)target->width * 4, space,
        (CGBitmapInfo)kCGImageAlphaPremultipliedFirst | kCGBitmapByteOrder32Host);
    CGColorSpaceRelease(space);
    return r->candidate ? 0 : -1;
}

static int commit_target(void *context)
{
    boxrig_coregraphics_renderer *r = context;
    if (r->context) CGContextRelease(r->context);
    r->context = r->candidate;
    r->candidate = NULL;
    r->valid = false;
    return 0;
}

static void abort_target(void *context)
{
    boxrig_coregraphics_renderer *r = context;
    if (r->candidate) CGContextRelease(r->candidate);
    r->candidate = NULL;
}

static void invalidate(void *context)
{
    boxrig_coregraphics_renderer *r = context;
    r->valid = false;
}

static int compare_placements(const void *left, const void *right)
{
    const boxrig_image_placement_view *a = left, *b = right;
    if (a->z_index != b->z_index) return a->z_index < b->z_index ? -1 : 1;
    if (a->resource_creation_serial != b->resource_creation_serial)
        return a->resource_creation_serial < b->resource_creation_serial ? -1 : 1;
    return (a->placement_creation_serial > b->placement_creation_serial) -
        (a->placement_creation_serial < b->placement_creation_serial);
}

static void finish_images(boxrig_coregraphics_renderer *r, boxrig_renderer_frame_work *work)
{
    free(r->placements);
    r->placements = NULL;
    r->placement_count = 0;
    mac_image **link = &r->images;
    while (*link) {
        mac_image *entry = *link;
        if (work && entry->used) {
            entry->used = false;
            work->cache_entry_count++;
            link = &entry->next;
        } else {
            *link = entry->next;
            boxrig_premultiplied_image_destroy(&entry->pixels);
            free(entry);
            if (work) work->eviction_count++;
        }
    }
}

/* Retain a single conversion per visible resource revision. Placement
 * cropping and z-order are independent of the shared image pixels. */
static bool prepare_images(boxrig_coregraphics_renderer *r, const boxrig_terminal *terminal,
    boxrig_renderer_frame_work *work)
{
    boxrig_image_placement_view *placements;
    size_t count;
    if (boxrig_ui_snapshot_image_placements(terminal, &placements, &count, compare_placements)) return false;
    r->placements = count ? calloc(count, sizeof(*r->placements)) : NULL;
    bool ok = !count || r->placements;
    for (size_t i = 0; ok && i < count; i++) {
        if (!placements[i].clip_width || !placements[i].clip_height) continue;
        boxrig_image_view image;
        if (boxrig_terminal_get_image(terminal, placements[i].image_handle, &image) != BOXRIG_STATUS_OK) {
            ok = false;
            break;
        }
        mac_image *entry = r->images;
        while (entry && (entry->handle != image.handle || entry->revision != image.revision))
            entry = entry->next;
        if (entry) {
            work->cache_hit_count++;
        } else {
            entry = calloc(1, sizeof(*entry));
            if (!entry || !boxrig_premultiplied_image_create(&image, &entry->pixels)) {
                free(entry);
                ok = false;
                break;
            }
            entry->handle = image.handle;
            entry->revision = image.revision;
            entry->next = r->images;
            r->images = entry;
            work->upload_bytes += entry->pixels.stride * entry->pixels.height * sizeof(uint32_t);
            work->rebuild_count++;
        }
        entry->used = true;
        r->placements[r->placement_count++] = (mac_placement){placements[i], entry};
    }
    free(placements);
    return ok;
}

static bool paint_images(boxrig_coregraphics_renderer *r, size_t row, int layer)
{
    const boxrig_font_effective_metrics *m = &r->fonts.metrics;
    for (size_t i = 0; i < r->placement_count; i++) {
        const boxrig_image_placement_view *p = &r->placements[i].placement;
        int z = p->z_index < INT32_MIN / 2 ? -2 : p->z_index < 0 ? -1 : 0;
        if (z != layer) continue;
        size_t x = p->cell_x_offset, y = p->cell_y_offset;
        if (p->kind != BOXRIG_IMAGE_PLACEMENT_PLACEHOLDER) {
            x += p->clip_x;
            y = (y + p->clip_y) % m->cell_height;
            if (p->kind == BOXRIG_IMAGE_PLACEMENT_RELATIVE) x %= m->cell_width;
        }
        boxrig_image_composite_operation op = {
            .source_x = p->source_x, .source_y = p->source_y,
            .source_width = p->source_width, .source_height = p->source_height,
            .destination_width = p->destination_pixel_width, .destination_height = p->destination_pixel_height,
            .destination_clip_x = p->clip_x, .destination_clip_y = p->clip_y,
            .destination_clip_width = p->clip_width, .destination_clip_height = p->clip_height,
            .target_x = (int64_t)(p->visual_column * m->cell_width + x),
            .target_y = (int64_t)(p->visual_row * m->cell_height + y),
            .dirty = {0, row * m->cell_height, r->target.width, m->cell_height}
        };
        size_t top = (size_t)op.target_y;
        if (top >= op.dirty.y + op.dirty.height ||
            (top < op.dirty.y && op.dirty.y - top >= op.destination_clip_height)) continue;
        CGContextFlush(r->context);
        size_t painted;
        if (!boxrig_composite_premultiplied_image(CGBitmapContextGetData(r->context),
            r->target.width, r->target.height, r->target.width,
            &r->placements[i].image->pixels, &op, &painted)) return false;
    }
    return true;
}

static void fill(CGContextRef cg, CGRect rect, boxrig_rgb rgb)
{
    CGContextSetRGBFillColor(cg, rgb.red / 255., rgb.green / 255., rgb.blue / 255., 1);
    CGContextFillRect(cg, rect);
}

static void draw_decoration(CGContextRef cg, CGRect rect, const mac_cell *item)
{
    const boxrig_cell_view *cell = &item->cell;
    const boxrig_ui_color_filter_result *paint = &item->paint.colors;
    if (cell->attributes & BOXRIG_CELL_STRIKETHROUGH)
        fill(cg, CGRectMake(rect.origin.x, floor(CGRectGetMidY(rect)), rect.size.width, 1), paint->foreground);
    boxrig_underline_style style = cell->underline_style;
    if (style == BOXRIG_UNDERLINE_NONE && !(cell->attributes & BOXRIG_CELL_UNDERLINE) &&
        !(item->state & BOXRIG_UI_COLOR_HYPERLINK_HOVER)) return;
    boxrig_rgb ink = paint->underline_follows_foreground ? paint->foreground : paint->underline;
    CGFloat step = style == BOXRIG_UNDERLINE_DOTTED ? 2 : style == BOXRIG_UNDERLINE_DASHED ? 6 :
        style == BOXRIG_UNDERLINE_CURLY ? 1 : rect.size.width;
    for (CGFloat x = 0; x < rect.size.width; x += step) {
        CGFloat y = style == BOXRIG_UNDERLINE_CURLY ? ((int)x / 2) % 2 : 0;
        CGFloat width = style == BOXRIG_UNDERLINE_DASHED ? 4 : style == BOXRIG_UNDERLINE_DOTTED ? 1 : step;
        fill(cg, CGRectMake(rect.origin.x + x, rect.origin.y + y, fmin(width, rect.size.width - x), 1), ink);
    }
    if (style == BOXRIG_UNDERLINE_DOUBLE)
        fill(cg, CGRectMake(rect.origin.x, rect.origin.y + 2, rect.size.width, 1), ink);
}

static bool color_line(mac_line *line, boxrig_ui_view *view, size_t row, bool preedit)
{
    size_t count = 0;
    boxrig_ui_status status = boxrig_ui_view_query_text_annotation_visual_ranges(view, row, NULL, 0, &count);
    if (status != BOXRIG_UI_OK && status != BOXRIG_UI_LIMIT_EXCEEDED) return false;
    boxrig_ui_text_annotation_visual_range *ranges = count ? calloc(count, sizeof(*ranges)) : NULL;
    if (count && (!ranges || boxrig_ui_view_query_text_annotation_visual_ranges(
        view, row, ranges, count, &count) != BOXRIG_UI_OK)) {
        free(ranges);
        return false;
    }
    boxrig_terminal *terminal = boxrig_ui_view_terminal(view);
    bool ok = true;
    for (size_t i = 0, logical = 0; ok && i < line->count; i++) {
        mac_cell *item = &line->cells[i];
        const boxrig_ui_text_annotation_style *style = NULL;
        for (size_t j = 0; j < count; j++) {
            boxrig_text_layout_range range = ranges[j].visual_range;
            if (item->visual >= range.column && item->visual - range.column < range.column_count)
                style = &ranges[j].annotation.style;
        }
        boxrig_ui_color_filter_input input;
        boxrig_ui_color_filter_result colors;
        item->cell.underline_style = boxrig_ui_annotation_underline_style(&item->cell, style);
        if (boxrig_ui_color_resolve_cell(terminal, &item->cell, style, 255, &colors, &input) != BOXRIG_UI_OK) {
            ok = false;
            break;
        }
        boxrig_ui_view_apply_color_state(view, row, logical, item->cell.hyperlink_handle, preedit, &input);
        item->state = input.state_flags;
        ok = boxrig_ui_view_resolve_cell_paint(view, row, item->visual, &input, &item->paint) == BOXRIG_UI_OK;
        logical += item->cell.column_width ? item->cell.column_width : 1;
    }
    free(ranges);
    return ok;
}

static bool paint_line(boxrig_coregraphics_renderer *r, boxrig_ui_view *view, size_t row,
    mac_line *line, boxrig_cursor_view cursor)
{
    const boxrig_font_effective_metrics *m = &r->fonts.metrics;
    CGContextRef cg = r->context;
    CGRect band = CGRectMake(0, r->target.height - (row + 1) * m->cell_height,
        r->target.width, m->cell_height);
    boxrig_ui_selection_style selection = boxrig_ui_selection_style_default();
    (void)boxrig_ui_view_get_selection_style(view, &selection);
    if (!color_line(line, view, row, r->preedit)) return false;
    for (int pass = 0; pass < 2; ++pass) {
        for (size_t i = 0; i < line->count; i++) {
            mac_cell *item = &line->cells[i];
            const boxrig_cell_view *cell = &item->cell;
            bool explicit_bg = (cell->attributes & BOXRIG_CELL_INVERSE ? cell->foreground : cell->background).kind
                != BOXRIG_COLOR_DEFAULT;
            if (pass == 1 && !explicit_bg && !(item->state & BOXRIG_UI_COLOR_SELECTED)) continue;
            CGRect rect = CGRectMake(item->visual * m->cell_width, band.origin.y,
                (cell->column_width ? cell->column_width : 1) * m->cell_width, band.size.height);
            fill(cg, rect, item->paint.underlay.background);
            if (pass == 1 && (item->state & BOXRIG_UI_COLOR_SELECTED) &&
                selection.presentation != BOXRIG_UI_SELECTION_FILL) {
                fill(cg, CGRectMake(rect.origin.x, rect.origin.y, rect.size.width, 1), selection.marker);
                fill(cg, CGRectMake(rect.origin.x, CGRectGetMaxY(rect) - 1, rect.size.width, 1), selection.marker);
            }
        }
        if (!paint_images(r, row, pass - 2)) return false;
    }
    for (size_t i = 0; i < line->count; i++) {
        const mac_cell *item = &line->cells[i];
        if (!(item->cell.attributes & BOXRIG_CELL_CONCEALED) &&
            boxrig_ui_view_text_blink_visible(view, item->cell.attributes)) {
            draw_decoration(cg, CGRectMake(item->visual * m->cell_width, band.origin.y,
                (item->cell.column_width ? item->cell.column_width : 1) * m->cell_width, band.size.height), item);
        }
    }
    boxrig_terminal *terminal = boxrig_ui_view_terminal(view);
    if (row == cursor.row && cursor.visible && !r->preedit && boxrig_ui_view_cursor_blink_visible(view)) {
        boxrig_ui_view_apply_cursor_style(view, &cursor);
        boxrig_text_layout_range range;
        boxrig_rgb color;
        boxrig_ui_color_source_role source = BOXRIG_UI_COLOR_DEFAULT_CURSOR;
        if (!boxrig_ui_cursor_visual_range(terminal, &cursor, line->layout, &range) ||
            boxrig_terminal_get_dynamic_color(terminal, BOXRIG_DYNAMIC_COLOR_CURSOR, &color) != BOXRIG_STATUS_OK)
            return false;
        boxrig_ui_view_cursor_base_color(view, &color, &source);
        unsigned int width = range.column_count * m->cell_width;
        CGFloat x = range.column * m->cell_width;
        if (boxrig_ui_view_cursor_filled(view, &cursor)) {
            fill(cg, CGRectMake(x, band.origin.y, width, m->cell_height), color);
            for (size_t i = 0; i < line->count; i++) {
                mac_cell *item = &line->cells[i];
                if (item->visual == range.column)
                    item->paint.colors.foreground = boxrig_ui_cursor_contrast_color(color, item->paint.underlay.background);
            }
        } else {
            boxrig_ui_cursor_rectangle rects[4];
            size_t count = boxrig_ui_view_cursor_rectangles(view, &cursor, m->dpi_x, m->dpi_y,
                m->output_scale, width, m->cell_height, rects);
            for (size_t i = 0; i < count; i++) {
                boxrig_ui_cursor_rectangle rect = rects[i];
                fill(cg, CGRectMake(x + rect.x, CGRectGetMaxY(band) - rect.y - rect.height,
                    rect.width, rect.height), color);
            }
        }
    }
    mac_draw_text(line, cg, band, m, view);
    return paint_images(r, row, 0);
}

static bool paint_preedit(boxrig_coregraphics_renderer *r, boxrig_composition *composition)
{
    boxrig_composition_view info;
    if (boxrig_composition_get_view(composition, &info) != BOXRIG_COMPOSITION_OK) return false;
    const boxrig_font_effective_metrics *m = &r->fonts.metrics;
    if (!info.visible) return true;
    for (size_t n = 0; n < info.cluster_count; n++) {
        boxrig_composition_cluster_view item;
        if (boxrig_composition_get_cluster(composition, n, &item) != BOXRIG_COMPOSITION_OK) return false;
        if (!item.visible) continue;
        CFStringRef string = CFStringCreateWithBytes(NULL, (const UInt8 *)item.text, item.text_length,
            kCFStringEncodingUTF8, false);
        if (!string) return false;
        CFMutableAttributedStringRef text = CFAttributedStringCreateMutable(NULL, 0);
        if (!text) { CFRelease(string); return false; }
        CFAttributedStringReplaceString(text, CFRangeMake(0, 0), string);
        CFAttributedStringSetAttribute(text, CFRangeMake(0, CFStringGetLength(string)),
            kCTFontAttributeName, r->fonts.faces[0]);
        CTLineRef line = CTLineCreateWithAttributedString(text);
        CFRelease(text);
        CFRelease(string);
        if (!line) return false;
        CGFloat x = item.column * m->cell_width;
        CGFloat y = r->target.height - (item.row + 1) * m->cell_height;
        CGFloat width = item.column_count * m->cell_width;
        CGContextSaveGState(r->context);
        CGRect rect = CGRectMake(x, y, width, m->cell_height);
        CGContextClipToRect(r->context, rect);
        fill(r->context, rect, item.selected ? (boxrig_rgb){150, 203, 255} : (boxrig_rgb){255, 255, 255});
        fill(r->context, CGRectMake(x, y, width, item.selected ? 2 : 1), (boxrig_rgb){0, 85, 175});
        CGContextSetTextMatrix(r->context, CGAffineTransformIdentity);
        CGContextSetTextPosition(r->context, x, y + m->cell_height - m->baseline);
        CTLineDraw(line, r->context);
        CGContextRestoreGState(r->context);
        CFRelease(line);
    }
    if (info.caret_visible && info.candidate.visible)
        fill(r->context, CGRectMake(info.candidate.spot_x,
            r->target.height - info.candidate.exclude_y - m->cell_height, 1, m->cell_height),
            (boxrig_rgb){0, 100, 245});
    return true;
}

static int prepare_frame(void *context, boxrig_ui_view *view, boxrig_composition *composition,
    const boxrig_renderer_target *target, boxrig_renderer_frame_work *work)
{
    boxrig_coregraphics_renderer *r = context;
    boxrig_terminal *terminal = boxrig_ui_view_terminal(view);
    boxrig_text_screen screen = boxrig_terminal_active_text_screen(terminal);
    size_t total = boxrig_terminal_text_fragment_count(terminal, screen);
    size_t offset = boxrig_terminal_viewport_offset(terminal);
    size_t rows, columns;
    boxrig_terminal_size(terminal, &rows, &columns);
    if (total < rows || offset > total - rows || target->generation != r->target.generation) return -1;
    boxrig_cursor_view cursor;
    boxrig_terminal_get_cursor(terminal, &cursor);
    boxrig_composition_view info = {0};
    if (composition && boxrig_composition_get_view(composition, &info) != BOXRIG_COMPOSITION_OK) return -1;
    bool full = r->force || !r->valid || r->preedit || info.active;
    r->preedit = info.active;
    r->redrawn = 0;
    if (!full && !work->dirty_rectangle_count) return 0;
    if (!prepare_images(r, terminal, work)) return -1;
    if (++r->revision == 0) r->revision = 1;
    for (size_t row = 0; row < rows; ++row) {
        bool dirty = full;
        for (int layer = 0; !dirty && layer < BOXRIG_UI_DIRTY_LAYER_COUNT; ++layer) {
            boxrig_ui_dirty change;
            dirty = boxrig_ui_view_get_row_dirty(view, (boxrig_ui_dirty_layer)layer, row, &change);
        }
        if (!dirty) continue;
        mac_line line = {0};
        bool ok = mac_shape_line(&r->fonts, terminal, screen, total - rows - offset + row, columns, &line);
        if (ok && info.active && row == cursor.row) {
            const boxrig_font_effective_metrics *m = &r->fonts.metrics;
            ok = boxrig_composition_synchronize(composition, line.layout,
                m->cell_width, m->cell_height, m->baseline) == BOXRIG_COMPOSITION_OK;
        }
        if (ok) ok = paint_line(r, view, row, &line, cursor);
        if (ok) {
            boxrig_ui_status status = boxrig_ui_view_store_row_layout(view, row, line.layout,
                boxrig_text_layout_estimated_bytes(line.layout), r->revision);
            if (status == BOXRIG_UI_OK) line.layout = NULL;
            else if (status != BOXRIG_UI_LIMIT_EXCEEDED) ok = false;
        }
        mac_line_release(&line);
        if (!ok) return -1;
        ++r->redrawn;
    }
    if (r->preedit && !paint_preedit(r, composition)) return -1;
    finish_images(r, work);
    work->draw_count = r->redrawn;
    return 0;
}

static int finish_frame(void *context, boxrig_renderer_frame_work *work)
{
    boxrig_coregraphics_renderer *r = context;
    if (work->draw_count) CGContextFlush(r->context);
    r->valid = true;
    return 0;
}

void boxrig_coregraphics_destroy(boxrig_coregraphics_renderer *r)
{
    if (!r) return;
    finish_images(r, NULL);
    boxrig_renderer_lifecycle_destroy(r->lifecycle);
    boxrig_ui_fragment_layout_provider_destroy(r->provider);
    if (r->context) CGContextRelease(r->context);
    for (size_t i = 0; i < 4; i++) if (r->fonts.faces[i]) CFRelease(r->fonts.faces[i]);
    free(r);
}

boxrig_renderer_status boxrig_coregraphics_create(double points, double scale,
    boxrig_coregraphics_renderer **out, boxrig_font_effective_metrics *metrics)
{
    if (!out) return BOXRIG_RENDERER_INVALID_ARGUMENT;
    *out = NULL;
    if (!metrics || !(points > 0 && points <= 256 && scale > 0 && scale <= 8))
        return BOXRIG_RENDERER_INVALID_ARGUMENT;
    boxrig_coregraphics_renderer *r = calloc(1, sizeof(*r));
    if (!r) return BOXRIG_RENDERER_OUT_OF_MEMORY;
    const CFStringRef names[] = {CFSTR("Menlo-Regular"), CFSTR("Menlo-Bold"),
        CFSTR("Menlo-Italic"), CFSTR("Menlo-BoldItalic")};
    for (size_t i = 0; i < 4; i++) {
        r->fonts.faces[i] = CTFontCreateWithName(names[i], points * scale, NULL);
        if (!r->fonts.faces[i]) goto failed;
    }
    CTFontRef font = r->fonts.faces[0];
    UniChar letter = 'M';
    CGGlyph glyph;
    if (!CTFontGetGlyphsForCharacters(font, &letter, &glyph, 1)) goto failed;
    CGFloat width = CTFontGetAdvancesForGlyphs(font, kCTFontOrientationHorizontal, &glyph, NULL, 1);
    CGFloat ascent = CTFontGetAscent(font), descent = CTFontGetDescent(font);
    CGFloat leading = fmax(0, CTFontGetLeading(font));
    r->fonts.metrics = (boxrig_font_effective_metrics){
        .requested_size_dip = points, .primary_face_key = 1, .dpi_x = 72, .dpi_y = 72, .output_scale = scale,
        .glyph_width = width, .glyph_height = ascent + descent, .ascent = ascent, .descent = descent,
        .line_gap = leading, .cell_width = ceil(width / scale) * scale,
        .cell_height = ceil((ascent + descent + leading + 1) / scale) * scale,
        .baseline = ceil(ascent), .layout_revision = 1
    };
    if (!r->fonts.metrics.cell_width || !r->fonts.metrics.cell_height ||
        boxrig_ui_fragment_layout_provider_create(analyze, revision, r, &r->provider) != BOXRIG_UI_OK) goto failed;
    boxrig_renderer_lifecycle_config config = boxrig_renderer_lifecycle_config_default();
    config.backend_context = r;
    config.operations = (boxrig_renderer_backend_operations){
        .prepare_frame = prepare_frame, .finish_frame = finish_frame, .abort_frame = invalidate,
        .prepare_target = prepare_target, .commit_target = commit_target, .abort_target = abort_target,
        .target_lost = invalidate, .release_resources = invalidate, .fragment_layout_provider = provider
    };
    if (boxrig_renderer_lifecycle_create(&config, &r->lifecycle) != BOXRIG_RENDERER_OK) goto failed;
    r->target = config.initial_target;
    *metrics = r->fonts.metrics;
    *out = r;
    return BOXRIG_RENDERER_OK;
failed:
    boxrig_coregraphics_destroy(r);
    return BOXRIG_RENDERER_UNAVAILABLE;
}

boxrig_renderer_status boxrig_coregraphics_render(boxrig_coregraphics_renderer *r,
    boxrig_ui_view *view, boxrig_composition *composition, bool force)
{
    if (!r || !view) return BOXRIG_RENDERER_INVALID_ARGUMENT;
    boxrig_terminal *terminal = boxrig_ui_view_terminal(view);
    r->redrawn = 0;
    if (boxrig_terminal_synchronized_output(terminal)) return BOXRIG_RENDERER_OK;
    if (boxrig_ui_model_synchronize(boxrig_ui_view_model(view)) != BOXRIG_UI_OK) return BOXRIG_RENDERER_UNAVAILABLE;
    size_t rows, columns;
    boxrig_terminal_size(terminal, &rows, &columns);
    unsigned int w = r->fonts.metrics.cell_width, h = r->fonts.metrics.cell_height;
    if (columns > INT_MAX / w || rows > INT_MAX / h) return BOXRIG_RENDERER_LIMIT_EXCEEDED;
    boxrig_renderer_status status;
    if (!r->context || r->target.width != columns * w || r->target.height != rows * h) {
        boxrig_renderer_target next = r->target;
        next.width = columns * w;
        next.height = rows * h;
        next.generation++;
        status = boxrig_renderer_lifecycle_prepare_target(r->lifecycle, &next);
        if (status != BOXRIG_RENDERER_OK) return status;
        status = boxrig_renderer_lifecycle_commit_target(r->lifecycle);
        if (status != BOXRIG_RENDERER_OK) return status;
        r->target = next;
    }
    r->force = force;
    boxrig_renderer_frame_token token;
    status = boxrig_renderer_lifecycle_prepare_frame(r->lifecycle, view, composition, r->target.generation, &token);
    if (status != BOXRIG_RENDERER_OK) {
        finish_images(r, NULL);
        return status;
    }
    return boxrig_renderer_lifecycle_accept_frame(r->lifecycle, &token);
}

CGImageRef boxrig_coregraphics_copy_image(const boxrig_coregraphics_renderer *r)
{
    return r && r->valid ? CGBitmapContextCreateImage(r->context) : NULL;
}

size_t boxrig_coregraphics_redrawn_rows(const boxrig_coregraphics_renderer *r)
{
    return r ? r->redrawn : 0;
}

boxrig_renderer_status boxrig_coregraphics_get_counters(const boxrig_coregraphics_renderer *r,
    boxrig_renderer_counters *out)
{
    return boxrig_renderer_lifecycle_get_counters(r ? r->lifecycle : NULL, out);
}
