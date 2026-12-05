/* boxrig - Under MIT. */
#include "pixel_rows.h"
#include "../simd.h"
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
    source += i * 4;
    out += i * 4;
    for (; i < width; i++, source += 4, out += 4) {
        uint8_t alpha = boxrig_scale_channel(source[3], opacity);
        uint8_t red = boxrig_scale_channel(source[0], alpha);
        uint8_t green = boxrig_scale_channel(source[1], alpha);
        uint8_t blue = boxrig_scale_channel(source[2], alpha);
        if (format == BOXRIG_ROW_RGBA8) {
            out[0] = red;
            out[1] = green;
            out[2] = blue;
            out[3] = alpha;
        } else {
            uint32_t pixel = (uint32_t)alpha << 24 | (uint32_t)red << 16 |
                (uint32_t)green << 8 | blue;
            memcpy(out, &pixel, sizeof(pixel));
        }
    }
}
