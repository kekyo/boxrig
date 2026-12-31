/* Retained backing store, Core Text cluster boundaries and visual order. */
#include <boxrig/coregraphics.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>

static void feed(boxrig_terminal *terminal, const char *text)
{
    size_t consumed;
    assert(boxrig_terminal_feed(terminal, (const uint8_t *)text, strlen(text), &consumed) == BOXRIG_STATUS_OK);
    assert(consumed == strlen(text));
}

static CFDataRef render(boxrig_coregraphics_renderer *renderer, boxrig_ui_view *view, bool force)
{
    assert(boxrig_coregraphics_render(renderer, view, NULL, force) == BOXRIG_RENDERER_OK);
    CGImageRef image = boxrig_coregraphics_copy_image(renderer);
    assert(image != NULL && CGImageGetBytesPerRow(image) == CGImageGetWidth(image) * 4);
    CFDataRef data = CGDataProviderCopyData(CGImageGetDataProvider(image));
    assert(data != NULL);
    CGImageRelease(image);
    return data;
}

static void test_grid(unsigned int scale)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    boxrig_terminal *terminal = NULL;
    boxrig_ui_model *model = NULL;
    boxrig_ui_view *view = NULL;
    boxrig_ui_view_config options = boxrig_ui_view_config_default();
    config.rows = 5;
    config.columns = 20;
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    assert(boxrig_ui_model_create(terminal, &model) == BOXRIG_UI_OK);
    assert(boxrig_ui_view_create(model, &options, &view) == BOXRIG_UI_OK);
    assert(boxrig_ui_view_acquire_layout_authority(view) == BOXRIG_UI_OK);
    boxrig_coregraphics_renderer *renderer = NULL;
    boxrig_font_effective_metrics metrics;
    assert(boxrig_coregraphics_create(15, scale, &renderer, &metrics) == BOXRIG_RENDERER_OK);
    assert(metrics.cell_width && metrics.cell_height && metrics.baseline < metrics.cell_height);
    assert(boxrig_ui_view_commit_cell_metrics(view, &metrics) == BOXRIG_UI_OK);
    unsigned int w = metrics.cell_width, h = metrics.cell_height, width = w * 20;
    boxrig_ui_allocation_input allocation = {
        .allocation_width = width * BOXRIG_UI_FIXED_ONE, .allocation_height = 5 * h * BOXRIG_UI_FIXED_ONE,
        .cell_width = w * BOXRIG_UI_FIXED_ONE, .cell_height = h * BOXRIG_UI_FIXED_ONE,
        .cell_metrics_revision = metrics.layout_revision
    };
    boxrig_ui_layout_result layout;
    assert(boxrig_ui_view_accept_allocation(view, &allocation, &layout) == BOXRIG_UI_OK);
    feed(terminal, "\033[?25l\033[40m\033[2J\033[H日e\xcc\x81😀\r\nAאב12גZ"
        "\033[3;1H\033[48;2;230;55;22m \033[0m"
        "\033[4;1H\033_Ga=T,f=32,s=1,v=1,c=1,r=1,i=10;/wAA/w==\033\\");
    CFDataRef first = render(renderer, view, false);
    const uint32_t *pixels = (const uint32_t *)CFDataGetBytePtr(first);
    assert(CFDataGetLength(first) == (CFIndex)(width * h * 5 * 4));
    assert(pixels[2 * h * width] == 0xffe63716);
    assert(pixels[3 * h * width] == 0xffff0000);
    const size_t edges[] = {0, 2, 3, 5};
    for (size_t n = 0; n < 3; n++) {
        bool painted = false, colored = false;
        for (size_t y = 0; y < h; y++) {
            for (size_t x = edges[n] * w; x < edges[n+1] * w; x++) {
                uint32_t p = pixels[y * width + x];
                painted |= p != pixels[width - 1];
                colored |= (p & 255) != ((p >> 16) & 255);
            }
        }
        assert(painted && (n != 2 || colored));
    }
    /* A, gimel, 1, 2, bet, aleph, Z */
    const size_t expected[] = {0, 5, 3, 4, 2, 1, 6};
    for (size_t i = 0; i < 7; i++) {
        boxrig_ui_hit_test_result hit;
        assert(boxrig_ui_view_hit_test(view, (i * w + 1) * BOXRIG_UI_FIXED_ONE,
            (h + 1) * BOXRIG_UI_FIXED_ONE, &hit) == BOXRIG_UI_OK);
        assert(hit.inside_grid && hit.logical_column == expected[i]);
    }
    feed(terminal, "\033[5;1H\033[4mTest\033[0m");
    CFDataRef changed = render(renderer, view, false);
    assert(!CFEqual(first, changed));
    assert(boxrig_coregraphics_redrawn_rows(renderer) < 5);
    CFDataRef complete = render(renderer, view, true);
    assert(CFEqual(changed, complete));
    CFRelease(complete);
    CFRelease(changed);
    CFRelease(first);
    /* Both the annotation's logical position and the cursor must map
     * through the visual ordering chosen by Core Text. */
    boxrig_ui_text_annotation annotation = {
        .source_id = 1, .item_id = 2,
        .style = {.field_mask = BOXRIG_UI_ANNOTATION_BACKGROUND,
            .background = {.kind = BOXRIG_COLOR_RGB, .red = 15, .green = 117, .blue = 208}}
    };
    boxrig_text_screen screen = boxrig_terminal_active_text_screen(terminal);
    assert(boxrig_terminal_get_text_position(terminal, screen, 1, 1, &annotation.range.start) == BOXRIG_STATUS_OK);
    assert(boxrig_terminal_get_text_position(terminal, screen, 1, 2, &annotation.range.end) == BOXRIG_STATUS_OK);
    assert(boxrig_ui_view_replace_text_annotations(view, annotation.source_id, screen,
        annotation.range.start.line_id, annotation.range.start.line_revision, &annotation, 1) == BOXRIG_UI_OK);
    CFDataRef annotated = render(renderer, view, false);
    pixels = (const uint32_t *)CFDataGetBytePtr(annotated);
    assert(pixels[h * width + w * 5] == 0xff0f75d0 && pixels[h * width + w] != 0xff0f75d0);
    CFRelease(annotated);
    assert(boxrig_ui_view_set_focused(view, true) == BOXRIG_UI_OK);
    feed(terminal, "\033[2;2H\033[?25h\033[2 q");
    CFDataRef cursor = render(renderer, view, false);
    boxrig_rgb rgb;
    assert(boxrig_terminal_get_dynamic_color(terminal, BOXRIG_DYNAMIC_COLOR_CURSOR, &rgb) == BOXRIG_STATUS_OK);
    uint32_t cursor_pixel = 0xff000000u | (rgb.red << 16) | (rgb.green << 8) | rgb.blue;
    pixels = (const uint32_t *)CFDataGetBytePtr(cursor);
    assert(pixels[h * width + w * 5] == cursor_pixel && pixels[h * width + w] != cursor_pixel);
    CFRelease(cursor);
    feed(terminal, "\033[?25l");
    CFDataRef restored = render(renderer, view, false);
    assert(((const uint32_t *)CFDataGetBytePtr(restored))[h * width + w * 5] == 0xff0f75d0);
    CFRelease(restored);
    /* Two placements share the same image, including on a full repaint.
     * Deleting the resource must also retire its converted pixels. */
    feed(terminal, "\033[4;3H\033_Ga=p,i=10,p=21,q=2,c=1,r=1,C=1\033\\");
    CFDataRef shared = render(renderer, view, true);
    pixels = (const uint32_t *)CFDataGetBytePtr(shared);
    assert(pixels[3 * h * width] == 0xffff0000 && pixels[3 * h * width + 2 * w] == 0xffff0000);
    CFRelease(shared);
    boxrig_renderer_counters stats;
    assert(boxrig_coregraphics_get_counters(renderer, &stats) == BOXRIG_RENDERER_OK);
    assert(stats.upload_bytes == 4 && stats.cache_hit_count >= 2);
    feed(terminal, "\033_Ga=d,d=I,i=10,q=2\033\\");
    CFDataRef deleted = render(renderer, view, false);
    pixels = (const uint32_t *)CFDataGetBytePtr(deleted);
    assert(pixels[3 * h * width] != 0xffff0000 && pixels[3 * h * width + 2 * w] != 0xffff0000);
    CFRelease(deleted);
    assert(boxrig_coregraphics_get_counters(renderer, &stats) == BOXRIG_RENDERER_OK);
    assert(stats.eviction_count == 1);
    boxrig_coregraphics_destroy(renderer);
    boxrig_ui_view_destroy(view);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
}

/* Record the actual backing pixels at 10 fps using the view's logical
 * clock. Padding preserves a fixed video size during live grid resize. */
static void test_video(const char *path)
{
    boxrig_terminal_config config = boxrig_terminal_config_default();
    config.rows = 6;
    config.columns = 24;
    boxrig_terminal *terminal;
    boxrig_ui_model *model;
    boxrig_ui_view *view;
    boxrig_ui_view_config options = boxrig_ui_view_config_default();
    assert(boxrig_terminal_create(&config, &terminal) == BOXRIG_STATUS_OK);
    assert(boxrig_ui_model_create(terminal, &model) == BOXRIG_UI_OK);
    assert(boxrig_ui_view_create(model, &options, &view) == BOXRIG_UI_OK);
    assert(boxrig_ui_view_acquire_layout_authority(view) == BOXRIG_UI_OK);
    assert(boxrig_ui_view_set_focused(view, true) == BOXRIG_UI_OK);
    boxrig_coregraphics_renderer *renderer;
    boxrig_font_effective_metrics metrics;
    assert(boxrig_coregraphics_create(15, 1, &renderer, &metrics) == BOXRIG_RENDERER_OK);
    assert(boxrig_ui_view_commit_cell_metrics(view, &metrics) == BOXRIG_UI_OK);
    unsigned w = metrics.cell_width, h = metrics.cell_height, width = w * 24, height = h * 6;
    uint8_t *frame = malloc(width * height);
    FILE *file = fopen(path, "w+b");
    assert(file && frame);
    fprintf(file, "YUV4MPEG2 W%u H%u F10:1 Ip A1:1 Cmono\n", width, height);
    long start = ftell(file);
    feed(terminal, "\033[?25l\033[2J\033[H\033[38;2;255;255;255;5mBlink\033[0m 日本語");
    for (unsigned n = 0; n < 44; n++) {
        unsigned columns = n < 32 ? 24 : 24 - (n % 6);
        if (n == 0 || n >= 32) {
            boxrig_ui_allocation_input input = {
                .allocation_width = columns * w * BOXRIG_UI_FIXED_ONE,
                .allocation_height = height * BOXRIG_UI_FIXED_ONE,
                .cell_width = w * BOXRIG_UI_FIXED_ONE, .cell_height = h * BOXRIG_UI_FIXED_ONE,
                .cell_metrics_revision = metrics.layout_revision
            };
            boxrig_ui_layout_result layout;
            assert(boxrig_ui_view_accept_allocation(view, &input, &layout) == BOXRIG_UI_OK);
            assert(boxrig_terminal_resize(terminal, 6, columns) == BOXRIG_STATUS_OK);
        }
        /* Restore default colors before LF. Styled erase cells at the end
         * of the row are content and legitimately wrap on narrower grids. */
        if (n == 12) feed(terminal, "\033[6;1H");
        if (n >= 12) {
            unsigned gray = 40 + (n - 12) * 6;
            char line[128];
            snprintf(line, sizeof(line), "\r\n\033[48;2;%u;%u;%um  \033[0m frame %02u",
                gray, gray, gray, n);
            feed(terminal, line);
        }
        assert(boxrig_ui_model_synchronize(model) == BOXRIG_UI_OK);
        assert(boxrig_ui_view_update_monotonic_time(view, n * 100) == BOXRIG_UI_OK);
        CFDataRef pixels = render(renderer, view, false);
        CFDataRef full = render(renderer, view, true);
        assert(CFEqual(pixels, full));
        CFRelease(full);
        assert(CFDataGetLength(pixels) == (CFIndex)(columns * w * height * 4));
        const uint32_t *data = (const uint32_t *)CFDataGetBytePtr(pixels);
        memset(frame, 16, width * height);
        for (unsigned y = 0; y < height; y++) {
            for (unsigned x = 0; x < columns * w; x++) {
                uint32_t p = data[y * columns * w + x];
                unsigned luma = 66 * ((p >> 16) & 255) + 129 * ((p >> 8) & 255) + 25 * (p & 255);
                frame[y * width + x] = 16 + ((luma + 128) >> 8);
            }
        }
        CFRelease(pixels);
        fputs("FRAME\n", file);
        assert(fwrite(frame, 1, width * height, file) == width * height);
    }
    /* Replay independently of the renderer. Each new row must advance
     * the preceding markers up by exactly one line, even while resizing. */
    assert(fseek(file, start, SEEK_SET) == 0);
    for (unsigned n = 0; n < 44; n++) {
        char tag[7];
        assert(fgets(tag, sizeof(tag), file) && !strcmp(tag, "FRAME\n"));
        assert(fread(frame, 1, width * height, file) == width * height);
        if (n < 12) {
            bool ink = false;
            for (unsigned y = 0; y < h; y++)
                for (unsigned x = 0; x < 5 * w; x++) ink |= frame[y * width + x] > 32;
            assert(ink == (n < 5 || n >= 10));
        } else {
            for (unsigned i = 0; i < 6 && i <= n - 12; i++) {
                unsigned gray = 40 + (n - 12 - i) * 6;
                assert(frame[(5 - i) * h * width] == 16 + ((220 * gray + 128) >> 8));
            }
        }
    }
    assert(fgetc(file) == EOF && !ferror(file));
    assert(fclose(file) == 0);
    free(frame);
    boxrig_coregraphics_destroy(renderer);
    boxrig_ui_view_destroy(view);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
    puts("PASS recorded blink, scroll, continuous output and resize frames");
}

int main(int argc, char **argv)
{
    assert(argc == 2);
    test_video(argv[1]);
    test_grid(1);
    test_grid(2);
    puts("PASS Core Text UTF-16 clusters, bidi hits, colors, Kitty and incremental frames");
    return 0;
}
