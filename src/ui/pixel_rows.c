/* boxrig - Under MIT. */
#include "pixel_rows.h"
#include "../simd.h"
#include "boxrig/ui/pixel.h"
#include <string.h>

#ifdef BOXRIG_SIMD_SSSE3
#include <tmmintrin.h>

/* For a byte product p, (p + 127) / 255 equals ((p + 128) * 257) >> 16. */
BOXRIG_TARGET_SSSE3
static inline __m128i scale_words(__m128i x, __m128i y)
{
    __m128i product = _mm_mullo_epi16(x, y);
    return _mm_mulhi_epu16(_mm_add_epi16(product, _mm_set1_epi16(128)), _mm_set1_epi16(257));
}

BOXRIG_TARGET_SSSE3
static size_t premultiply_ssse3(const uint8_t *source, uint8_t *out,
    size_t width, uint8_t opacity, boxrig_row_format format)
{
    const __m128i alpha_order = _mm_setr_epi8(3,3,3,3,7,7,7,7,11,11,11,11,15,15,15,15);
    const __m128i bgra_order = _mm_setr_epi8(2,1,0,3,6,5,4,7,10,9,8,11,14,13,12,15);
    const __m128i zero = _mm_setzero_si128();
    size_t i = 0;
    for (; width - i >= 4; i += 4) {
        __m128i pixels;
        memcpy(&pixels, source + i * 4, sizeof(pixels));
        __m128i alpha = _mm_shuffle_epi8(pixels, alpha_order);
        __m128i lo = _mm_unpacklo_epi8(alpha, zero);
        __m128i hi = _mm_unpackhi_epi8(alpha, zero);
        if (opacity != 255) {
            lo = scale_words(lo, _mm_set1_epi16(opacity));
            hi = scale_words(hi, _mm_set1_epi16(opacity));
        }
        if (format == BOXRIG_ROW_ARGB32) pixels = _mm_shuffle_epi8(pixels, bgra_order);
        /* Multiplying an opaque alpha channel preserves the adjusted alpha. */
        pixels = _mm_or_si128(pixels, _mm_set1_epi32(-16777216));
        pixels = _mm_packus_epi16(scale_words(_mm_unpacklo_epi8(pixels, zero), lo),
            scale_words(_mm_unpackhi_epi8(pixels, zero), hi));
        memcpy(out + i * 4, &pixels, sizeof(pixels));
    }
    return i;
}

BOXRIG_TARGET_SSSE3
static size_t composite_ssse3(uint32_t *out, const uint32_t *source, size_t width, bool behind)
{
    const __m128i order = _mm_setr_epi8(3,3,3,3,7,7,7,7,11,11,11,11,15,15,15,15);
    const __m128i zero = _mm_setzero_si128();
    size_t i = 0;
    for (; width - i >= 4; i += 4) {
        __m128i front;
        memcpy(&front, (behind ? out : source) + i, sizeof(front));
        __m128i inverse = _mm_xor_si128(_mm_shuffle_epi8(front, order), _mm_set1_epi8(-1));
        if (_mm_movemask_epi8(_mm_cmpeq_epi8(inverse, zero)) == 0xffff) {
            if (!behind) memcpy(out + i, &front, sizeof(front));
            continue;
        }
        if (!behind && _mm_movemask_epi8(_mm_cmpeq_epi8(front, zero)) == 0xffff) continue;
        __m128i back;
        memcpy(&back, (behind ? source : out) + i, sizeof(back));
        if (behind && _mm_movemask_epi8(_mm_cmpeq_epi8(back, zero)) == 0xffff) continue;
        __m128i scaled = _mm_packus_epi16(
            scale_words(_mm_unpacklo_epi8(back, zero), _mm_unpacklo_epi8(inverse, zero)),
            scale_words(_mm_unpackhi_epi8(back, zero), _mm_unpackhi_epi8(inverse, zero)));
        front = _mm_adds_epu8(front, scaled);
        memcpy(out + i, &front, sizeof(front));
    }
    return i;
}
#endif

void boxrig_ui_premultiply_row(const uint8_t *source, void *destination,
    size_t width, uint8_t opacity, boxrig_row_format format)
{
    uint8_t *out = destination;
    size_t i = 0;
#ifdef BOXRIG_SIMD_SSSE3
    if (width >= 4 && boxrig_has_ssse3()) i = premultiply_ssse3(source, out, width, opacity, format);
#elif defined(BOXRIG_SIMD_NEON) || defined(BOXRIG_SIMD_RVV) || defined(BOXRIG_SIMD_MULTIVERSION)
    if (width >= 8 && boxrig_has_vector()) i = boxrig_ui_premultiply_vector(source, out, width, opacity, format);
#endif
    if (i == width) return;
    const uint8_t *restrict p = source + i * 4;
    uint8_t *restrict d = out + i * 4;
    if (format == BOXRIG_ROW_RGBA8) {
        for (; i < width; i++, p += 4, d += 4) {
            uint8_t alpha = opacity == 255 ? p[3] : boxrig_scale_channel(p[3], opacity);
            d[0] = boxrig_scale_channel(p[0], alpha);
            d[1] = boxrig_scale_channel(p[1], alpha);
            d[2] = boxrig_scale_channel(p[2], alpha);
            d[3] = alpha;
        }
    } else if (opacity == 255) {
        for (; i < width; i++, p += 4, d += 4) {
            uint32_t pixel = boxrig_premultiply_argb(p[0], p[1], p[2], p[3]);
            memcpy(d, &pixel, sizeof(pixel));
        }
    } else {
        for (; i < width; i++, p += 4, d += 4) {
            uint8_t alpha = boxrig_scale_channel(p[3], opacity);
            uint32_t pixel = boxrig_premultiply_argb(p[0], p[1], p[2], alpha);
            memcpy(d, &pixel, sizeof(pixel));
        }
    }
}

void boxrig_ui_composite_row(uint32_t *out, const uint32_t *source, size_t width, bool behind)
{
    size_t x = 0;
    /* A store into a later source pixel must be visible to the next iteration. */
    if (width >= 4 && ((uintptr_t)out <= (uintptr_t)source ||
        ((uintptr_t)out - (uintptr_t)source) / sizeof(*source) >= width)) {
#ifdef BOXRIG_SIMD_SSSE3
        if (boxrig_has_ssse3()) x = composite_ssse3(out, source, width, behind);
#elif defined(BOXRIG_SIMD_NEON) || defined(BOXRIG_SIMD_RVV) || defined(BOXRIG_SIMD_MULTIVERSION)
        if (boxrig_has_vector()) x = boxrig_ui_composite_vector(out, source, width, behind);
#endif
    }
    for (; x < width; x++) {
        uint32_t pixel = source[x];
        if (pixel == 0) continue;
        if (behind) {
            uint32_t foreground = out[x];
            if ((foreground >> 24) == 255) continue;
            if (foreground != 0) pixel = boxrig_ui_argb32_source_over(foreground, pixel);
        } else if ((pixel >> 24) != 255) {
            pixel = boxrig_ui_argb32_source_over(pixel, out[x]);
        }
        out[x] = pixel;
    }
}
