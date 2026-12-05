/* boxrig - Under MIT. Arm NEON and RISC-V V row kernels. */
#include "../simd.h"
#include "pixel_rows.h"

#if __BYTE_ORDER__ == __ORDER_BIG_ENDIAN__
#define ALPHA_BYTE 0
#else
#define ALPHA_BYTE 3
#endif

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

size_t boxrig_ui_composite_vector(uint32_t *out, const uint32_t *source, size_t width, bool behind)
{
    size_t i = 0;
    for (; width - i >= 8; i += 8) {
        uint8_t *dest = (uint8_t *)(out + i);
        const uint8_t *src = (const uint8_t *)(source + i);
        uint8x8x4_t front = vld4_u8(behind ? dest : src);
        uint8x8_t inv = vmvn_u8(front.val[ALPHA_BYTE]);
        if (vget_lane_u64(vreinterpret_u64_u8(inv), 0) == 0) {
            if (!behind) vst4_u8(dest, front);
            continue;
        }
        if (!behind && vget_lane_u64(vreinterpret_u64_u8(vorr_u8(
            vorr_u8(front.val[0], front.val[1]), vorr_u8(front.val[2], front.val[3]))), 0) == 0) continue;
        uint8x8x4_t back = vld4_u8(behind ? src : dest);
        for (size_t c = 0; c < 4; c++) {
            front.val[c] = vqadd_u8(front.val[c], scale_lanes(back.val[c], inv));
        }
        vst4_u8(dest, front);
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

/* All four channels share the foreground alpha. With 32-bit packed pixels,
 * pairs of byte products fit into the low and high 16-bit halves. */
static inline vuint32m4_t scale_channel_pair(vuint32m4_t pixels, vuint32m4_t inv, size_t vl)
{
    pixels = __riscv_vand_vx_u32m4(pixels, 0x00ff00ffu, vl);
    vuint32m4_t t = __riscv_vmul_vv_u32m4(pixels, inv, vl);
    t = __riscv_vadd_vx_u32m4(t, 0x00800080u, vl);
    vuint32m4_t high = __riscv_vand_vx_u32m4(__riscv_vsrl_vx_u32m4(t, 8, vl), 0x00ff00ffu, vl);
    t = __riscv_vadd_vv_u32m4(t, high, vl);
    return __riscv_vand_vx_u32m4(__riscv_vsrl_vx_u32m4(t, 8, vl), 0x00ff00ffu, vl);
}

size_t boxrig_ui_composite_vector(uint32_t *out, const uint32_t *source, size_t width, bool behind)
{
    for (size_t i = 0; i < width;) {
        size_t vl = __riscv_vsetvl_e32m4(width - i);
        vuint32m4_t front = __riscv_vle32_v_u32m4((behind ? out : source) + i, vl);
        vuint32m4_t inv = __riscv_vsrl_vx_u32m4(__riscv_vnot_v_u32m4(front, vl), 24, vl);
        if (__riscv_vfirst_m_b8(__riscv_vmsne_vx_u32m4_b8(inv, 0, vl), vl) < 0) {
            if (!behind) __riscv_vse32_v_u32m4(out + i, front, vl);
        } else if (behind || __riscv_vfirst_m_b8(__riscv_vmsne_vx_u32m4_b8(front, 0, vl), vl) >= 0) {
            vuint32m4_t back = __riscv_vle32_v_u32m4((behind ? source : out) + i, vl);
            vuint32m4_t rb = scale_channel_pair(back, inv, vl);
            vuint32m4_t ga = scale_channel_pair(__riscv_vsrl_vx_u32m4(back, 8, vl), inv, vl);
            vuint32m4_t scaled = __riscv_vor_vv_u32m4(rb, __riscv_vsll_vx_u32m4(ga, 8, vl), vl);
            vuint8m4_t sum = __riscv_vsaddu_vv_u8m4(__riscv_vreinterpret_v_u32m4_u8m4(front),
                __riscv_vreinterpret_v_u32m4_u8m4(scaled), vl * 4);
            __riscv_vse32_v_u32m4(out + i, __riscv_vreinterpret_v_u8m4_u32m4(sum), vl);
        }
        i += vl;
    }
    return width;
}
#endif
