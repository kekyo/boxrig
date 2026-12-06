/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "boxrig/ui/image.h"
#include "boxrig/ui/pixel.h"
#include "../src/ui/pixel_rows.h"

#include <stdbool.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>

static size_t blend_calls;
static bool refuse_allocations;

void *__real_malloc(size_t size);
void *__wrap_malloc(size_t size)
{
    return refuse_allocations ? NULL : __real_malloc(size);
}

uint32_t __real_boxrig_ui_argb32_source_over(uint32_t source, uint32_t target);

/* Count general alpha blends independently of the machine's clock. */
uint32_t __wrap_boxrig_ui_argb32_source_over(uint32_t source, uint32_t target)
{
    blend_calls++;
    return __real_boxrig_ui_argb32_source_over(source, target);
}

#define CHECK(condition)                                                        \
    do {                                                                        \
        if (!(condition)) {                                                      \
            fprintf(stderr, "FAIL %s:%d: %s\n", __FILE__, __LINE__, #condition); \
            return false;                                                       \
        }                                                                       \
    } while (0)

static bool premultiply_and_source_over_are_exact(void)
{
    static const uint8_t rgba[] = {200, 100, 50, 128};
    boxrig_image_view view;
    boxrig_premultiplied_image image;
    boxrig_image_composite_operation operation;
    uint32_t destination[] = {UINT32_C(0xff000000), UINT32_C(0xffffffff)};
    size_t pixel_count = 0;

    memset(&view, 0, sizeof(view));
    view.width = 1;
    view.height = 1;
    view.stride = sizeof(rgba);
    view.rgba = rgba;
    view.rgba_length = sizeof(rgba);
    memset(&image, 0, sizeof(image));
    CHECK(boxrig_premultiplied_image_create(&view, &image));
    CHECK(image.width == 1 && image.height == 1 && image.stride == 1);
    CHECK(image.pixels[0] == UINT32_C(0x80643219));

    memset(&operation, 0, sizeof(operation));
    operation.source_width = 1;
    operation.source_height = 1;
    operation.destination_width = 1;
    operation.destination_height = 1;
    operation.destination_clip_width = 1;
    operation.destination_clip_height = 1;
    operation.target_x = 0;
    operation.target_y = 0;
    operation.dirty.width = 2;
    operation.dirty.height = 1;
    CHECK(boxrig_composite_premultiplied_image(
        destination,
        2,
        1,
        2,
        &image,
        &operation,
        &pixel_count));
    CHECK(pixel_count == 1);
    CHECK(destination[0] == UINT32_C(0xff643219));

    operation.target_x = 1;
    CHECK(boxrig_composite_premultiplied_image(
        destination,
        2,
        1,
        2,
        &image,
        &operation,
        &pixel_count));
    CHECK(pixel_count == 1);
    CHECK(destination[1] == UINT32_C(0xffe3b198));
    boxrig_premultiplied_image_destroy(&image);
    return true;
}

static bool bilinear_scale_and_dirty_clip_are_exact(void)
{
    static const uint8_t rgba[] = {
        255, 0, 0, 255,
        0, 0, 255, 255
    };
    boxrig_image_view view;
    boxrig_premultiplied_image image;
    boxrig_image_composite_operation operation;
    uint32_t destination[] = {
        UINT32_C(0xff000000),
        UINT32_C(0xff000000),
        UINT32_C(0xff000000),
        UINT32_C(0xff000000)
    };
    size_t pixel_count = 0;

    memset(&view, 0, sizeof(view));
    view.width = 2;
    view.height = 1;
    view.stride = sizeof(rgba);
    view.rgba = rgba;
    view.rgba_length = sizeof(rgba);
    memset(&image, 0, sizeof(image));
    CHECK(boxrig_premultiplied_image_create(&view, &image));

    memset(&operation, 0, sizeof(operation));
    operation.source_width = 2;
    operation.source_height = 1;
    operation.destination_width = 4;
    operation.destination_height = 1;
    operation.destination_clip_width = 4;
    operation.destination_clip_height = 1;
    operation.dirty.width = 4;
    operation.dirty.height = 1;
    CHECK(boxrig_composite_premultiplied_image(
        destination,
        4,
        1,
        4,
        &image,
        &operation,
        &pixel_count));
    CHECK(pixel_count == 4);
    CHECK(destination[0] == UINT32_C(0xffff0000));
    CHECK(destination[1] == UINT32_C(0xffbf0040));
    CHECK(destination[2] == UINT32_C(0xff4000bf));
    CHECK(destination[3] == UINT32_C(0xff0000ff));

    memset(destination, 0, sizeof(destination));
    operation.destination_clip_x = 1;
    operation.destination_clip_width = 2;
    operation.target_x = 1;
    operation.dirty.x = 2;
    operation.dirty.width = 1;
    CHECK(boxrig_composite_premultiplied_image(
        destination,
        4,
        1,
        4,
        &image,
        &operation,
        &pixel_count));
    CHECK(pixel_count == 1);
    CHECK(destination[0] == 0 && destination[1] == 0 &&
          destination[2] == UINT32_C(0xff4000bf) && destination[3] == 0);
    boxrig_premultiplied_image_destroy(&image);
    return true;
}

static bool unscaled_crop_blends_only_visible_translucent_pixels(void)
{
    enum { source_stride = 8, target_stride = 7 };
    uint32_t source[6 * source_stride] = {0};
    boxrig_premultiplied_image image = {7, 6, source_stride, source};
    boxrig_image_composite_operation operation = {
        .source_x = 1, .source_y = 1, .source_width = 5, .source_height = 4,
        .destination_width = 5, .destination_height = 4,
        .destination_clip_x = 1, .destination_clip_y = 1,
        .destination_clip_width = 4, .destination_clip_height = 3,
        .target_x = -1, .target_y = -1, .dirty = {1, 0, 2, 2}
    };
    source[3 * source_stride + 5] = UINT32_C(0xff123456);
    source[4 * source_stride + 4] = UINT32_C(0x80402010);
    source[4 * source_stride + 5] = UINT32_C(0xff102030);
    blend_calls = 0;
    for (unsigned int behind = 0; behind <= 1; behind++) {
        uint32_t target[3 * target_stride], expected[3 * target_stride];
        for (size_t i = 0; i < 3 * target_stride; i++) target[i] = UINT32_C(0xff765432);
        target[2] = UINT32_C(0x80402010);
        target[target_stride + 1] = UINT32_C(0x60402008);
        target[target_stride + 2] = 0;
        memcpy(expected, target, sizeof(expected));
        expected[2] = behind ? UINT32_C(0xff493a3b) : UINT32_C(0xff123456);
        expected[target_stride + 1] = behind ? UINT32_C(0xb0683412) : UINT32_C(0xb0603014);
        expected[target_stride + 2] = UINT32_C(0xff102030);

        size_t count;
        bool ok = behind
            ? boxrig_composite_premultiplied_image_behind(target, 5, 3, target_stride, &image, &operation, &count)
            : boxrig_composite_premultiplied_image(target, 5, 3, target_stride, &image, &operation, &count);
        CHECK(ok && count == 4);
        CHECK(memcmp(target, expected, sizeof(target)) == 0);
    }
    printf("General alpha blends for two unscaled crops: %zu\n", blend_calls);
    CHECK(blend_calls <= 3);
    return true;
}

static bool row_formats_match_with_opacity_and_padding(void)
{
    uint8_t source[1 + 4 * 65];
    const uint8_t alpha[] = {0, 1, 127, 254, 255};
    for (size_t i = 0; i < 65; i++) {
        uint8_t *p = source + 1 + 4 * i;
        p[0] = (uint8_t)(71 * i + 19);
        p[1] = (uint8_t)(83 * i + 17);
        p[2] = (uint8_t)(97 * i + 3);
        p[3] = alpha[i % sizeof(alpha)];
    }
    for (size_t width = 0; width <= 65; width++) {
        for (size_t op = 0; op < sizeof(alpha); op++) {
            uint32_t argb[66];
            uint8_t rgba[2 + 4 * 65];
            memset(argb, 0xab, sizeof(argb));
            memset(rgba, 0xab, sizeof(rgba));
            boxrig_ui_premultiply_row(source + 1, argb, width, alpha[op], BOXRIG_ROW_ARGB32);
            boxrig_ui_premultiply_row(source + 1, rgba + 1, width, alpha[op], BOXRIG_ROW_RGBA8);
            for (size_t i = 0; i < width; i++) {
                const uint8_t *p = source + 1 + i * 4;
                unsigned a = (p[3] * alpha[op] + 127u) / 255u;
                uint32_t packed = (uint32_t)a << 24;
                for (size_t c = 0; c < 3; c++) {
                    unsigned v = (p[c] * a + 127u) / 255u;
                    CHECK(rgba[1 + i * 4 + c] == v);
                    packed |= (uint32_t)v << (16 - 8 * c);
                }
                CHECK(rgba[1 + i * 4 + 3] == a && argb[i] == packed);
            }
            CHECK(argb[width] == UINT32_C(0xabababab));
            CHECK(rgba[0] == 0xab && rgba[1 + width * 4] == 0xab);
        }
    }
    return true;
}

static bool composite_rows_keep_order_and_bounds(void)
{
    uint32_t source[67], original[67], out[67], expected[67];
    for (size_t i = 0; i < 67; i++) {
        uint8_t a = i < 16 ? 0 : i < 32 ? 255 : (uint8_t)(67 * i);
        source[i] = boxrig_ui_argb32_premultiply(32, (uint8_t)i, 217, a);
        original[i] = boxrig_ui_argb32_premultiply(151, 201, 7, (uint8_t)(255 - a));
    }
    for (size_t width = 0; width <= 65; width++) {
        for (unsigned behind = 0; behind <= 1; behind++) {
            memcpy(out, original, sizeof(out));
            memcpy(expected, original, sizeof(expected));
            for (size_t i = 1; i <= width; i++) {
                expected[i] = behind ? __real_boxrig_ui_argb32_source_over(out[i], source[i]) :
                    __real_boxrig_ui_argb32_source_over(source[i], out[i]);
            }
            boxrig_ui_composite_row(out + 1, source + 1, width, behind);
            CHECK(memcmp(out, expected, sizeof(out)) == 0);
        }
    }
    /* The public image and destination can refer to overlapping storage. */
    memcpy(out, source, sizeof(out));
    memcpy(expected, source, sizeof(expected));
    for (size_t i = 1; i < 67; i++) {
        expected[i] = __real_boxrig_ui_argb32_source_over(expected[i - 1], expected[i]);
    }
    boxrig_ui_composite_row(out + 1, out, 66, false);
    CHECK(memcmp(out, expected, sizeof(out)) == 0);
    return true;
}

static bool scaled_clip_matches_sampling_each_pixel(void)
{
    uint32_t source[3][5];
    for (size_t y = 0; y < 3; y++) for (size_t x = 0; x < 5; x++) {
        source[y][x] = boxrig_ui_argb32_premultiply(37 * x, 99 * y, 21 * (x + y), 35 * (1 + x + y));
    }
    boxrig_premultiplied_image image = {5, 3, 5, &source[0][0]};
    uint32_t whole[11][99], clipped[11][99];
    boxrig_image_composite_operation op = {.source_x = 1, .source_width = 4, .source_height = 3,
        .destination_width = 97, .destination_height = 11, .destination_clip_width = 97,
        .destination_clip_height = 11, .dirty = {3, 1, 92, 9}};
    memset(whole, 0x30, sizeof(whole));
    memcpy(clipped, whole, sizeof(whole));
    size_t count;
    CHECK(boxrig_composite_premultiplied_image(&whole[0][0], 97, 11, 99, &image, &op, &count));
    CHECK(count == 92 * 9);
    for (size_t y = 1; y < 10; y++) for (size_t x = 3; x < 95; x++) {
        op.dirty = (boxrig_pixel_rectangle){x, y, 1, 1};
        CHECK(boxrig_composite_premultiplied_image(&clipped[0][0], 97, 11, 99, &image, &op, &count));
        CHECK(count == 1);
    }
    CHECK(memcmp(clipped, whole, sizeof(whole)) == 0);

    /* The clipped image is also drawable when the column cache cannot be allocated. */
    op.dirty = (boxrig_pixel_rectangle){3, 1, 92, 9};
    memset(clipped, 0x30, sizeof(clipped));
    refuse_allocations = true;
    bool ok = boxrig_composite_premultiplied_image(&clipped[0][0], 97, 11, 99, &image, &op, &count);
    refuse_allocations = false;
    CHECK(ok && count == 92 * 9 && memcmp(clipped, whole, sizeof(whole)) == 0);
    return true;
}

static bool downscale_rounds_all_four_channels_once(void)
{
    uint32_t source[] = {
        0xffaa1180, 0x80402010, 0x00000000,
        0x40203010, 0x90506070, 0xf0700dd0,
        0x100c0705, 0xfe9047b6, 0x70501112
    };
    boxrig_premultiplied_image image = {3, 3, 3, source};
    boxrig_image_composite_operation op = {
        .source_width = 3, .source_height = 3, .destination_width = 2, .destination_height = 2,
        .destination_clip_width = 2, .destination_clip_height = 2, .dirty = {0, 0, 2, 2}
    };
    /* The four centers sample at 1/4 and 1+3/4 on each axis. */
    const uint32_t expected[] = {0xbc771f55, 0x4e260e31, 0x4e2d202f, 0xa5621f5a};
    uint32_t result[4] = {0};
    size_t count;
    CHECK(boxrig_composite_premultiplied_image(result, 2, 2, 2, &image, &op, &count));
    CHECK(count == 4 && memcmp(result, expected, sizeof(result)) == 0);
    return true;
}

int main(void)
{
    if (!downscale_rounds_all_four_channels_once() ||
        !scaled_clip_matches_sampling_each_pixel() ||
        !composite_rows_keep_order_and_bounds() ||
        !row_formats_match_with_opacity_and_padding() ||
        !premultiply_and_source_over_are_exact() ||
        !bilinear_scale_and_dirty_clip_are_exact() ||
        !unscaled_crop_blends_only_visible_translucent_pixels()) return 1;
    printf("PASS portable image compositor premultiplies scales and blends\n");
    return 0;
}
