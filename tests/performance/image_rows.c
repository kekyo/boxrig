/* boxrig - Under MIT. CPU time for public image creation and clipped drawing. */
#define _POSIX_C_SOURCE 200809L
#include "boxrig/ui/image.h"

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

enum { width = 826, height = 464, trials = 7 };
static uint8_t rgba[width * height * 4];
static uint32_t target[width * height];

enum alpha_pattern { mixed, opaque, transparent };
struct workload {
    const char *name;
    enum alpha_pattern alpha;
    bool create, behind, scaled, narrow;
};

static double cpu_ms(void)
{
    struct timespec time;
    if (clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time) != 0) abort();
    return time.tv_sec * 1000.0 + time.tv_nsec / 1000000.0;
}

static int compare_times(const void *left, const void *right)
{
    double a = *(const double *)left, b = *(const double *)right;
    return (a > b) - (a < b);
}

static bool measure(const struct workload *work)
{
    for (size_t i = 0; i < width * height; i++) {
        rgba[4 * i] = (uint8_t)i;
        rgba[4 * i + 1] = (uint8_t)(73 * i + 23);
        rgba[4 * i + 2] = (uint8_t)(31 * i + 81);
        rgba[4 * i + 3] = work->alpha == mixed ? (uint8_t)((i >> 8) ^ (i * 11)) :
            work->alpha == opaque ? 255 : 0;
    }
    boxrig_image_view view = {
        .width = width, .height = height, .stride = width * 4, .rgba = rgba, .rgba_length = sizeof(rgba)
    };
    boxrig_premultiplied_image image;
    if (!boxrig_premultiplied_image_create(&view, &image)) return false;
    boxrig_image_composite_operation op = {
        .source_width = work->scaled ? width / 2 : width, .source_height = height,
        .destination_width = width, .destination_height = height,
        .destination_clip_width = width, .destination_clip_height = height,
        .dirty = {0, 0, work->narrow ? 3 : width, height}
    };
    const unsigned repeats = work->scaled && !work->narrow ? 2 : 12;
    double elapsed[trials];
    for (size_t trial = 0; trial < trials; trial++) {
        double total = 0;
        for (unsigned repeat = 0; repeat < repeats; repeat++) {
            memset(target, work->behind && work->alpha == opaque ? 255 : 64, sizeof(target));
            double start = cpu_ms();
            if (work->create) {
                boxrig_premultiplied_image copy;
                if (!boxrig_premultiplied_image_create(&view, &copy)) goto failed;
                boxrig_premultiplied_image_destroy(&copy);
            } else {
                size_t count;
                bool ok = work->behind ?
                    boxrig_composite_premultiplied_image_behind(target, width, height, width, &image, &op, &count) :
                    boxrig_composite_premultiplied_image(target, width, height, width, &image, &op, &count);
                if (!ok || count != op.dirty.width * height) goto failed;
            }
            total += cpu_ms() - start;
        }
        elapsed[trial] = total / repeats;
    }
    qsort(elapsed, trials, sizeof(*elapsed), compare_times);
    printf("%s\t%.5f\n", work->name, elapsed[trials / 2]);
    boxrig_premultiplied_image_destroy(&image);
    return true;
failed:
    boxrig_premultiplied_image_destroy(&image);
    return false;
}

int main(void)
{
    const struct workload cases[] = {
        {.name = "create", .create = true},
        {.name = "front mixed"},
        {.name = "front opaque", .alpha = opaque},
        {.name = "behind opaque target", .behind = true, .alpha = opaque},
        {.name = "front transparent", .alpha = transparent},
        {.name = "behind transparent source", .behind = true, .alpha = transparent},
        {.name = "behind mixed", .behind = true},
        {.name = "scaled", .scaled = true},
        {.name = "scaled 3px", .scaled = true, .narrow = true},
        {.name = "front 3px", .narrow = true},
        {.name = "behind mixed 3px", .behind = true, .narrow = true},
        {.name = "front opaque 3px", .alpha = opaque, .narrow = true},
        {.name = "behind opaque target 3px", .behind = true, .alpha = opaque, .narrow = true},
        {.name = "front transparent 3px", .alpha = transparent, .narrow = true},
        {.name = "behind transparent source 3px", .behind = true, .alpha = transparent, .narrow = true}
    };
    puts("operation\tmedian CPU ms/frame");
    for (size_t i = 0; i < sizeof(cases) / sizeof(*cases); i++) {
        if (!measure(&cases[i])) return EXIT_FAILURE;
    }
    return EXIT_SUCCESS;
}
