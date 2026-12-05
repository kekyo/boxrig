/* boxrig - Under MIT. Arm NEON and RISC-V V row kernels. */
#include "../simd.h"
#include "pixel_rows.h"

#ifdef BOXRIG_SIMD_NEON
#include <arm_neon.h>

static inline uint8x8_t scale_lanes(uint8x8_t x, uint8x8_t y)
{
    uint16x8_t t = vaddq_u16(vmull_u8(x, y), vdupq_n_u16(128));
    return vshrn_n_u16(vsraq_n_u16(t, t, 8), 8);
}

size_t boxrig_ui_premultiply_vector(const uint8_t *source, uint8_t *out,
    size_t width, uint8_t opacity, boxrig_row_format format)
{
    size_t i = 0;
    for (; width - i >= 8; i += 8) {
        uint8x8x4_t p = vld4_u8(source + i * 4);
        uint8x8_t a = p.val[3];
        if (opacity != 255) a = scale_lanes(a, vdup_n_u8(opacity));
        uint8x8_t r = scale_lanes(p.val[0], a);
        uint8x8_t g = scale_lanes(p.val[1], a);
        uint8x8_t b = scale_lanes(p.val[2], a);
        if (format == BOXRIG_ROW_RGBA8) {
            p = (uint8x8x4_t){{r, g, b, a}};
        } else {
#if __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
            p = (uint8x8x4_t){{a, r, g, b}};
#else
            p = (uint8x8x4_t){{b, g, r, a}};
#endif
        }
        vst4_u8(out + i * 4, p);
    }
    return i;
}
#elif defined(BOXRIG_SIMD_RVV)
#include <riscv_vector.h>

static inline vuint8m1_t scale_lanes(vuint8m1_t x, vuint8m1_t y, size_t vl)
{
    vuint16m2_t t = __riscv_vwmulu_vv_u16m2(x, y, vl);
    t = __riscv_vadd_vx_u16m2(t, 128, vl);
    t = __riscv_vadd_vv_u16m2(t, __riscv_vsrl_vx_u16m2(t, 8, vl), vl);
    return __riscv_vnsrl_wx_u8m1(t, 8, vl);
}

size_t boxrig_ui_premultiply_vector(const uint8_t *source, uint8_t *out,
    size_t width, uint8_t opacity, boxrig_row_format format)
{
    for (size_t i = 0; i < width;) {
        size_t vl = __riscv_vsetvl_e8m1(width - i);
        vuint8m1x4_t p = __riscv_vlseg4e8_v_u8m1x4(source + i * 4, vl);
        vuint8m1_t a = __riscv_vget_v_u8m1x4_u8m1(p, 3);
        if (opacity != 255) a = scale_lanes(a, __riscv_vmv_v_x_u8m1(opacity, vl), vl);
        vuint8m1_t r = scale_lanes(__riscv_vget_v_u8m1x4_u8m1(p, 0), a, vl);
        vuint8m1_t g = scale_lanes(__riscv_vget_v_u8m1x4_u8m1(p, 1), a, vl);
        vuint8m1_t b = scale_lanes(__riscv_vget_v_u8m1x4_u8m1(p, 2), a, vl);
#if __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
        if (format == BOXRIG_ROW_ARGB32) {
            vuint8m1_t last = b;
            b = g; g = r; r = a; a = last;
        }
#else
        if (format == BOXRIG_ROW_ARGB32) {
            vuint8m1_t first = r;
            r = b; b = first;
        }
#endif
        p = __riscv_vset_v_u8m1_u8m1x4(p, 0, r);
        p = __riscv_vset_v_u8m1_u8m1x4(p, 1, g);
        p = __riscv_vset_v_u8m1_u8m1x4(p, 2, b);
        p = __riscv_vset_v_u8m1_u8m1x4(p, 3, a);
        __riscv_vsseg4e8_v_u8m1x4(out + i * 4, p, vl);
        i += vl;
    }
    return width;
}
#endif
