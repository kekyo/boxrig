/* Retained backing store, Core Text cluster boundaries and visual order. */
#include <boxrig/coregraphics.h>
#include <assert.h>
#include <stdio.h>
#include <string.h>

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
    boxrig_coregraphics_destroy(renderer);
    boxrig_ui_view_destroy(view);
    boxrig_ui_model_destroy(model);
    boxrig_terminal_destroy(terminal);
}

int main(void)
{
    test_grid(1);
    test_grid(2);
    puts("PASS Core Text UTF-16 clusters, bidi hits, colors, Kitty and incremental frames");
    return 0;
}
