/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo@mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "graphics.h"
#include "../simd.h"

#ifdef BOXRIG_SIMD_NEON
#include <arm_neon.h>

/* Map an alphabet byte to 0..63, leaving the high bit set on invalid input. */
static inline uint8x8_t decode_sextets(uint8x8_t chars)
{
    uint8x8_t upper = vsub_u8(chars, vdup_n_u8('A'));
    uint8x8_t lower = vsub_u8(chars, vdup_n_u8('a'));
    uint8x8_t digit = vsub_u8(chars, vdup_n_u8('0'));
    uint8x8_t value = vbsl_u8(vceq_u8(chars, vdup_n_u8('/')), vdup_n_u8(63), vdup_n_u8(255));
    value = vbsl_u8(vceq_u8(chars, vdup_n_u8('+')), vdup_n_u8(62), value);
    value = vbsl_u8(vclt_u8(digit, vdup_n_u8(10)), vadd_u8(digit, vdup_n_u8(52)), value);
    value = vbsl_u8(vclt_u8(lower, vdup_n_u8(26)), vadd_u8(lower, vdup_n_u8(26)), value);
    return vbsl_u8(vclt_u8(upper, vdup_n_u8(26)), upper, value);
}

size_t boxrig_graphics_decode_vector(const uint8_t *input, size_t count,
    uint8_t *output, bool expand_rgb, const uint8_t values[256])
{
    (void)values;
    size_t done = 0;
    while (count - done >= 8) {
        /* One lane per quartet, with no intermediate array of sextets. */
        uint8x8x4_t chars = vld4_u8(input + done * 4);
        uint8x8_t a = decode_sextets(chars.val[0]), b = decode_sextets(chars.val[1]);
        uint8x8_t c = decode_sextets(chars.val[2]), d = decode_sextets(chars.val[3]);
        uint8x8_t bits = vorr_u8(vorr_u8(a, b), vorr_u8(c, d));
        if (vget_lane_u64(vreinterpret_u64_u8(bits), 0) & UINT64_C(0x8080808080808080)) break;

        uint8x8_t red = vorr_u8(vshl_n_u8(a, 2), vshr_n_u8(b, 4));
        uint8x8_t green = vorr_u8(vshl_n_u8(b, 4), vshr_n_u8(c, 2));
        uint8x8_t blue = vorr_u8(vshl_n_u8(c, 6), d);
        if (expand_rgb) {
            uint8x8x4_t rgba = {{red, green, blue, vdup_n_u8(255)}};
            vst4_u8(output + done * 4, rgba);
        } else {
            uint8x8x3_t raw = {{red, green, blue}};
            vst3_u8(output + done * 3, raw);
        }
        done += 8;
    }
    return done;
}

#elif defined(BOXRIG_SIMD_RVV)
#include <riscv_vector.h>

size_t boxrig_graphics_decode_vector(const uint8_t *input, size_t count,
    uint8_t *output, bool expand_rgb, const uint8_t values[256])
{
    size_t done = 0;
    while (done < count) {
        size_t vl = __riscv_vsetvl_e8m1(count - done);
        vuint8m1x4_t chars = __riscv_vlseg4e8_v_u8m1x4(input + done * 4, vl);
        /* The shared alphabet table stores sextet + 1, or zero for invalid. */
        vuint8m1_t a = __riscv_vluxei8_v_u8m1(values, __riscv_vget_v_u8m1x4_u8m1(chars, 0), vl);
        vuint8m1_t b = __riscv_vluxei8_v_u8m1(values, __riscv_vget_v_u8m1x4_u8m1(chars, 1), vl);
        vuint8m1_t c = __riscv_vluxei8_v_u8m1(values, __riscv_vget_v_u8m1x4_u8m1(chars, 2), vl);
        vuint8m1_t d = __riscv_vluxei8_v_u8m1(values, __riscv_vget_v_u8m1x4_u8m1(chars, 3), vl);
        vuint8m1_t minimum = __riscv_vminu_vv_u8m1(
            __riscv_vminu_vv_u8m1(a, b, vl), __riscv_vminu_vv_u8m1(c, d, vl), vl);
        if (__riscv_vfirst_m_b8(__riscv_vmseq_vx_u8m1_b8(minimum, 0, vl), vl) >= 0) break;

        a = __riscv_vsub_vx_u8m1(a, 1, vl);
        b = __riscv_vsub_vx_u8m1(b, 1, vl);
        c = __riscv_vsub_vx_u8m1(c, 1, vl);
        d = __riscv_vsub_vx_u8m1(d, 1, vl);
        vuint8m1_t red = __riscv_vor_vv_u8m1(
            __riscv_vsll_vx_u8m1(a, 2, vl), __riscv_vsrl_vx_u8m1(b, 4, vl), vl);
        vuint8m1_t green = __riscv_vor_vv_u8m1(
            __riscv_vsll_vx_u8m1(b, 4, vl), __riscv_vsrl_vx_u8m1(c, 2, vl), vl);
        vuint8m1_t blue = __riscv_vor_vv_u8m1(__riscv_vsll_vx_u8m1(c, 6, vl), d, vl);
        if (expand_rgb) {
            chars = __riscv_vset_v_u8m1_u8m1x4(chars, 0, red);
            chars = __riscv_vset_v_u8m1_u8m1x4(chars, 1, green);
            chars = __riscv_vset_v_u8m1_u8m1x4(chars, 2, blue);
            chars = __riscv_vset_v_u8m1_u8m1x4(chars, 3, __riscv_vmv_v_x_u8m1(255, vl));
            __riscv_vsseg4e8_v_u8m1x4(output + done * 4, chars, vl);
        } else {
#ifdef BOXRIG_RVV_TUPLE_CREATE
            __riscv_vsseg3e8_v_u8m1x3(output + done * 3,
                __riscv_vcreate_v_u8m1x3(red, green, blue), vl);
#else
            uint8_t *raw = output + done * 3;
            __riscv_vsse8_v_u8m1(raw, 3, red, vl);
            __riscv_vsse8_v_u8m1(raw + 1, 3, green, vl);
            __riscv_vsse8_v_u8m1(raw + 2, 3, blue, vl);
#endif
        }
        done += vl;
    }
    return done;
}
#endif
