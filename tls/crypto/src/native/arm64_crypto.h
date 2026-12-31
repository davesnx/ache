/* The SSE, AES-NI and PCLMULQDQ intrinsics that the 128-bit code of gcm_fast.c
 * and aes_aesni.c use, on the AES and PMULL instructions of ARMv8. The names
 * and the results are Intel's. Only for little-endian arm64.
 *
 * AESE is AddRoundKey, ShiftRows, SubBytes, where AESENC ends with
 * AddRoundKey: with a zero key and an xor after AESMC the two agree.
 *
 * References:
 * - Arm Architecture Reference Manual for A-profile, AESE, AESMC and PMULL.
 */

#if defined (__aarch64__) && defined (__ARM_FEATURE_CRYPTO) && defined (__ARM_NEON) \
  && __BYTE_ORDER__ == __ORDER_LITTLE_ENDIAN__
#define ARM64_CRYPTO

#include <arm_neon.h>
#include <stdlib.h>
#if defined (__linux__)
#include <sys/auxv.h>
#endif

typedef uint8x16_t __m128i;

#define _mm_loadu_si128(p) vld1q_u8 ((const uint8_t *) (p))
#define _mm_storeu_si128(p, x) vst1q_u8 ((uint8_t *) (p), x)
#define _mm_setzero_si128() vdupq_n_u8 (0)
#define _mm_xor_si128(a, b) veorq_u8 (a, b)
#define _mm_and_si128(a, b) vandq_u8 (a, b)
#define _mm_or_si128(a, b) vorrq_u8 (a, b)
#define _mm_slli_si128(x, n) vextq_u8 (vdupq_n_u8 (0), x, 16 - (n))
#define _mm_srli_si128(x, n) vextq_u8 (x, vdupq_n_u8 (0), n)
#define _mm_slli_epi64(x, n) vreinterpretq_u8_u64 (vshlq_n_u64 (vreinterpretq_u64_u8 (x), n))
#define _mm_srli_epi64(x, n) vreinterpretq_u8_u64 (vshrq_n_u64 (vreinterpretq_u64_u8 (x), n))
#define _mm_srai_epi32(x, n) vreinterpretq_u8_s32 (vshrq_n_s32 (vreinterpretq_s32_u8 (x), n))
#define _mm_add_epi32(a, b) \
  vreinterpretq_u8_u32 (vaddq_u32 (vreinterpretq_u32_u8 (a), vreinterpretq_u32_u8 (b)))

static inline __m128i _mm_set_epi64x (long long hi, long long lo) {
  return vreinterpretq_u8_u64 (vcombine_u64 (vcreate_u64 ((uint64_t) lo), vcreate_u64 ((uint64_t) hi)));
}

static inline __m128i _mm_set_epi32 (int d, int c, int b, int a) {
  return _mm_set_epi64x ((long long) (((uint64_t) (uint32_t) d << 32) | (uint32_t) c),
                         (long long) (((uint64_t) (uint32_t) b << 32) | (uint32_t) a));
}


/* 0x4e swaps the two halves and 0xff repeats the last word. */
#define _mm_shuffle_epi32(x, imm) \
  ((imm) == 0x4e ? vextq_u8 (x, x, 8) \
                 : vreinterpretq_u8_u32 (vdupq_laneq_u32 (vreinterpretq_u32_u8 (x), 3)))

static inline __m128i arm64_clmul_0x00 (__m128i a, __m128i b) {
  return vreinterpretq_u8_p128 (
    vmull_p64 (vgetq_lane_p64 (vreinterpretq_p64_u8 (a), 0),
               vgetq_lane_p64 (vreinterpretq_p64_u8 (b), 0)));
}

static inline __m128i arm64_clmul_0x11 (__m128i a, __m128i b) {
  return vreinterpretq_u8_p128 (
    vmull_high_p64 (vreinterpretq_p64_u8 (a), vreinterpretq_p64_u8 (b)));
}

/* 0x01 and 0x10 do not compile: clmul_acc in gcm_fast.c swaps the halves of a. */
#define _mm_clmulepi64_si128(a, b, imm) arm64_clmul_##imm (a, b)

static inline __m128i _mm_aesenc_si128 (__m128i b, __m128i k) {
  return veorq_u8 (vaesmcq_u8 (vaeseq_u8 (b, vdupq_n_u8 (0))), k);
}

static inline __m128i _mm_aesenclast_si128 (__m128i b, __m128i k) {
  return veorq_u8 (vaeseq_u8 (b, vdupq_n_u8 (0)), k);
}

static int arm64_crypto;

/* HWCAP_AES is bit 3 and HWCAP_PMULL bit 4 (Linux, uapi/asm/hwcap.h). Every
   arm64 Mac has both. ACHE_TLS_CRYPTO_GCM=generic selects the portable code, and
   so does aesni, since there is no path with AES but without PMULL. */
__attribute__ ((constructor)) static void arm64_crypto_detect (void) {
#if defined (__APPLE__)
  arm64_crypto = 1;
#elif defined (__linux__)
  arm64_crypto = (getauxval (AT_HWCAP) & 0x18) == 0x18;
#endif
  const char *force = getenv ("ACHE_TLS_CRYPTO_GCM");
  if (force != NULL && (strcmp (force, "generic") == 0 || strcmp (force, "aesni") == 0))
    arm64_crypto = 0;
}

#endif
