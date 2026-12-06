/* boxrig - Under MIT. */
#include "compact_vector.h"
#include "../simd.h"

#if defined(BOXRIG_SIMD_SSE2)
#include <emmintrin.h>
#include <string.h>

BOXRIG_TARGET_SSE2
size_t boxrig_compact_store_vector(uint8_t *pairs, const uint8_t *text, size_t count, uint8_t color)
{
    __m128i colors = _mm_set1_epi8((char)color);
    size_t i = 0;
    for (; count - i >= 16; i += 16) {
        __m128i chars;
        memcpy(&chars, text + i, sizeof(chars));
        __m128i lo = _mm_unpacklo_epi8(chars, colors), hi = _mm_unpackhi_epi8(chars, colors);
        memcpy(pairs + i * 2, &lo, sizeof(lo));
        memcpy(pairs + i * 2 + 16, &hi, sizeof(hi));
    }
    return i;
}
#elif defined(BOXRIG_SIMD_NEON)
#include <arm_neon.h>

size_t boxrig_compact_store_vector(uint8_t *pairs, const uint8_t *text, size_t count, uint8_t color)
{
    size_t i = 0;
    for (; count - i >= 16; i += 16) {
        uint8x16x2_t cells = {{vld1q_u8(text + i), vdupq_n_u8(color)}};
        vst2q_u8(pairs + i * 2, cells);
    }
    return i;
}
#elif defined(BOXRIG_SIMD_RVV)
#include <riscv_vector.h>

size_t boxrig_compact_store_vector(uint8_t *pairs, const uint8_t *text, size_t count, uint8_t color)
{
    for (size_t i = 0; i < count;) {
        size_t vl = __riscv_vsetvl_e8m1(count - i);
        vuint8m1_t chars = __riscv_vle8_v_u8m1(text + i, vl);
        vuint8m1_t colors = __riscv_vmv_v_x_u8m1(color, vl);
#ifdef BOXRIG_RVV_TUPLE_CREATE
        vuint8m1x2_t cells = __riscv_vcreate_v_u8m1x2(chars, colors);
        __riscv_vsseg2e8_v_u8m1x2(pairs + i * 2, cells, vl);
#else
        __riscv_vsse8_v_u8m1(pairs + i * 2, 2, chars, vl);
        __riscv_vsse8_v_u8m1(pairs + i * 2 + 1, 2, colors, vl);
#endif
        i += vl;
    }
    return count;
}
#endif
