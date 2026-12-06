/* boxrig - A highly independent, general-purpose terminal emulator parser library
 * Copyright (c) Kouji Matsui. (@kekyo/mi.kekyo.net)
 * Under MIT.
 * https://github.com/kekyo/boxrig/
 */

#include "parser.h"
#include "../simd.h"

#ifdef BOXRIG_SIMD_NEON
#include <arm_neon.h>

size_t boxrig_parser_vector_prefix(const uint8_t *bytes, size_t limit)
{
    size_t offset = 0;
    while (limit - offset >= 16) {
        uint8x16_t chars = vld1q_u8(bytes + offset);
        uint8x16_t biased = vsubq_u8(chars, vdupq_n_u8(0x20));
        uint8x16_t invalid = vcgtq_u8(biased, vdupq_n_u8(0x7e - 0x20));
        uint8x8_t any = vorr_u8(vget_low_u8(invalid), vget_high_u8(invalid));
        if (vget_lane_u64(vreinterpret_u64_u8(any), 0) != 0) break;
        offset += 16;
    }
    while (offset < limit && bytes[offset] >= 0x20 && bytes[offset] <= 0x7e) offset++;
    return offset;
}

#elif defined(BOXRIG_SIMD_RVV)
#include <riscv_vector.h>

size_t boxrig_parser_vector_prefix(const uint8_t *bytes, size_t limit)
{
    size_t offset = 0;
    while (offset < limit) {
        size_t vl = __riscv_vsetvl_e8m1(limit - offset);
        vuint8m1_t chars = __riscv_vle8_v_u8m1(bytes + offset, vl);
        vuint8m1_t biased = __riscv_vsub_vx_u8m1(chars, 0x20, vl);
        vbool8_t invalid = __riscv_vmsgtu_vx_u8m1_b8(biased, 0x7e - 0x20, vl);
        long index = __riscv_vfirst_m_b8(invalid, vl);
        if (index >= 0) return offset + (size_t)index;
        offset += vl;
    }
    return offset;
}
#endif
