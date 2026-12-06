/* boxrig - Under MIT. Private compile-time and run-time SIMD selection. */
#ifndef BOXRIG_SIMD_H
#define BOXRIG_SIMD_H

#include <stdbool.h>

#ifndef BOXRIG_ENABLE_SIMD
#define BOXRIG_ENABLE_SIMD 1
#endif

#if BOXRIG_ENABLE_SIMD != 0 && BOXRIG_ENABLE_SIMD != 1
#error "BOXRIG_ENABLE_SIMD must be 0 or 1"
#endif

#if BOXRIG_ENABLE_SIMD
#if (defined(__i386__) || defined(__x86_64__)) && (defined(__GNUC__) || defined(__clang__))
#define BOXRIG_SIMD_SSE2 1
#define BOXRIG_TARGET_SSE2 __attribute__((target("sse2")))
static inline bool boxrig_has_sse2(void)
{
#ifdef __SSE2__
    return true;
#else
    return __builtin_cpu_supports("sse2");
#endif
}
#define BOXRIG_SIMD_SSSE3 1
#define BOXRIG_TARGET_SSSE3 __attribute__((target("ssse3")))
static inline bool boxrig_has_ssse3(void)
{
#ifdef __SSSE3__
    return true;
#else
    return __builtin_cpu_supports("ssse3");
#endif
}
#elif defined(__ARM_NEON)
#define BOXRIG_SIMD_NEON 1
#elif defined(__riscv_v) && defined(__riscv_v_intrinsic) && __riscv_v_intrinsic >= 12000
/* The tuple load/store intrinsics are present from API v0.12. */
#define BOXRIG_SIMD_RVV 1
/* Clang 17 supports segment loads and stores, but not vcreate for tuples. */
#if __riscv_v_intrinsic >= 1000000 || (defined(__clang__) && __clang_major__ >= 18) || \
    (!defined(__clang__) && defined(__GNUC__) && __GNUC__ >= 14)
#define BOXRIG_RVV_TUPLE_CREATE 1
#endif
#endif

#if defined(BOXRIG_SIMD_NEON) || defined(BOXRIG_SIMD_RVV)
static inline bool boxrig_has_vector(void) { return true; }
#elif defined(BOXRIG_SIMD_MULTIVERSION)
#include <sys/auxv.h>
#include <asm/hwcap.h>
static inline bool boxrig_has_vector(void)
{
#if defined(__arm__)
    return (getauxval(AT_HWCAP) & HWCAP_NEON) != 0;
#elif defined(__riscv)
    return (getauxval(AT_HWCAP) & COMPAT_HWCAP_ISA_V) != 0;
#endif
}
#endif
#endif
#endif
