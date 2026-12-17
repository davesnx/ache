/* ACHE_TLS_CRYPTO_CHACHA=generic|avx2, read at start-up, lowers the path.
 *
 * References:
 * - RFC 8439, ChaCha20 and Poly1305 for IETF Protocols.
 * - Shay Gueron and Martin Goll, Vectorization on ChaCha Stream Cipher, and
 *   Vectorization of Poly1305 Message Authentication Code (ITNG 2014/2015).
 */

#include "mirage_crypto.h"
#include <stdlib.h>

typedef struct poly1305_context {
  size_t aligner;
  unsigned char opaque[136];
} poly1305_context;

#include "poly1305-donna-64.h"

extern void ache_mc_chacha_core_generic(int count, const uint32_t *src, uint8_t *dst);

typedef union {
  uint32_t w[16];
  uint8_t b[64];
} chacha_state;

static void *(*const volatile memset_v) (void *, int, size_t) = memset;

static inline void wipe (void *p, size_t n) { memset_v (p, 0, n); }

static inline void put_le32 (uint8_t *p, uint32_t v) {
  p[0] = v; p[1] = v >> 8; p[2] = v >> 16; p[3] = v >> 24;
}

static inline void put_le64 (uint8_t *p, uint64_t v) {
  put_le32 (p, (uint32_t) v);
  put_le32 (p + 4, (uint32_t) (v >> 32));
}

static void chacha_init (chacha_state *s, const uint8_t *key, const uint8_t *nonce) {
  memcpy (s->b, "expand 32-byte k", 16);
  memcpy (s->b + 16, key, 32);
  memset (s->b + 48, 0, 4);
  memcpy (s->b + 52, nonce, 12);
}

static void chacha_xor_generic (chacha_state *s, uint32_t ctr, const uint8_t *src, uint8_t *dst, size_t n) {
  uint8_t ks[64];
  while (n > 0) {
    size_t k = n < 64 ? n : 64;
    put_le32 (s->b + 48, ctr++);
    ache_mc_chacha_core_generic (10, s->w, ks);
    for (size_t i = 0; i < k; i++) dst[i] = src[i] ^ ks[i];
    src += k; dst += k; n -= k;
  }
  wipe (ks, sizeof ks);
}

static void poly_blocks_padded (poly1305_state_internal_t *st, const uint8_t *m, size_t n) {
  size_t full = n & ~(size_t) 15;
  if (full) poly1305_blocks (st, m, full);
  if (n & 15) {
    uint8_t b[16] = { 0 };
    memcpy (b, m + full, n & 15);
    poly1305_blocks (st, b, 16);
  }
}

#if defined (__mc_ACCELERATE__) && defined (__x86_64__) && defined (__GNUC__)
#define CHACHA_VECTOR

#define AVX2 __attribute__ ((target ("avx2")))
#define AVX512 __attribute__ ((target ("avx512f,avx2")))

static int chacha_level = -1;

__attribute__ ((constructor)) static void chacha_detect (void) {
  int level = 0;
  __builtin_cpu_init ();
  if (__builtin_cpu_supports ("avx2")) level = 1;
  if (level && __builtin_cpu_supports ("avx512f")) level = 2;
  const char *force = getenv ("ACHE_TLS_CRYPTO_CHACHA");
  if (force != NULL) {
    if (strcmp (force, "generic") == 0) level = 0;
    else if (strcmp (force, "avx2") == 0 && level > 1) level = 1;
  }
  chacha_level = level;
}

#define QR(A, B, C, D, ADD, XOR, ROL)            \
  A = ADD (A, B); D = ROL (XOR (D, A), 16);       \
  C = ADD (C, D); B = ROL (XOR (B, C), 12);       \
  A = ADD (A, B); D = ROL (XOR (D, A), 8);        \
  C = ADD (C, D); B = ROL (XOR (B, C), 7);

#define ROUNDS(x, ADD, XOR, ROL)                                   \
  for (int i = 0; i < 10; i++) {                                    \
    QR (x[0], x[4], x[8],  x[12], ADD, XOR, ROL)                    \
    QR (x[1], x[5], x[9],  x[13], ADD, XOR, ROL)                    \
    QR (x[2], x[6], x[10], x[14], ADD, XOR, ROL)                    \
    QR (x[3], x[7], x[11], x[15], ADD, XOR, ROL)                    \
    QR (x[0], x[5], x[10], x[15], ADD, XOR, ROL)                    \
    QR (x[1], x[6], x[11], x[12], ADD, XOR, ROL)                    \
    QR (x[2], x[7], x[8],  x[13], ADD, XOR, ROL)                    \
    QR (x[3], x[4], x[9],  x[14], ADD, XOR, ROL)                    \
  }

static inline AVX2 __m256i rol256 (__m256i v, int n) {
  if (n == 16)
    return _mm256_shuffle_epi8 (v, _mm256_set_epi8 (13, 12, 15, 14, 9, 8, 11, 10, 5, 4, 7, 6, 1, 0, 3, 2,
                                                    13, 12, 15, 14, 9, 8, 11, 10, 5, 4, 7, 6, 1, 0, 3, 2));
  if (n == 8)
    return _mm256_shuffle_epi8 (v, _mm256_set_epi8 (14, 13, 12, 15, 10, 9, 8, 11, 6, 5, 4, 7, 2, 1, 0, 3,
                                                    14, 13, 12, 15, 10, 9, 8, 11, 6, 5, 4, 7, 2, 1, 0, 3));
  return _mm256_or_si256 (_mm256_slli_epi32 (v, n), _mm256_srli_epi32 (v, 32 - n));
}

static AVX2 void chacha8 (const chacha_state *s, uint32_t ctr, const uint8_t *src, uint8_t *dst) {
  __m256i x[16], o[16];
  for (int i = 0; i < 16; i++) o[i] = _mm256_set1_epi32 ((int) s->w[i]);
  o[12] = _mm256_add_epi32 (_mm256_set1_epi32 ((int) ctr), _mm256_setr_epi32 (0, 1, 2, 3, 4, 5, 6, 7));
  for (int i = 0; i < 16; i++) x[i] = o[i];
  ROUNDS (x, _mm256_add_epi32, _mm256_xor_si256, rol256)
  for (int i = 0; i < 16; i++) x[i] = _mm256_add_epi32 (x[i], o[i]);
  for (int g = 0; g < 4; g++) {
    __m256i *a = x + 4 * g;
    __m256i t0 = _mm256_unpacklo_epi32 (a[0], a[1]), t1 = _mm256_unpackhi_epi32 (a[0], a[1]);
    __m256i t2 = _mm256_unpacklo_epi32 (a[2], a[3]), t3 = _mm256_unpackhi_epi32 (a[2], a[3]);
    a[0] = _mm256_unpacklo_epi64 (t0, t2);
    a[1] = _mm256_unpackhi_epi64 (t0, t2);
    a[2] = _mm256_unpacklo_epi64 (t1, t3);
    a[3] = _mm256_unpackhi_epi64 (t1, t3);
  }
  for (int j = 0; j < 4; j++) {
    __m256i k[4] = {
      _mm256_permute2x128_si256 (x[j], x[4 + j], 0x20),
      _mm256_permute2x128_si256 (x[8 + j], x[12 + j], 0x20),
      _mm256_permute2x128_si256 (x[j], x[4 + j], 0x31),
      _mm256_permute2x128_si256 (x[8 + j], x[12 + j], 0x31),
    };
    for (int h = 0; h < 2; h++)
      for (int q = 0; q < 2; q++) {
        size_t off = (size_t) (64 * (j + 4 * h) + 32 * q);
        __m256i m = _mm256_loadu_si256 ((const __m256i *) (src + off));
        _mm256_storeu_si256 ((__m256i *) (dst + off), _mm256_xor_si256 (m, k[2 * h + q]));
      }
  }
}

static inline AVX512 __m512i rol512 (__m512i v, int n) {
  switch (n) {
    case 16: return _mm512_rol_epi32 (v, 16);
    case 12: return _mm512_rol_epi32 (v, 12);
    case 8: return _mm512_rol_epi32 (v, 8);
    default: return _mm512_rol_epi32 (v, 7);
  }
}

static AVX512 void chacha16 (const chacha_state *s, uint32_t ctr, const uint8_t *src, uint8_t *dst) {
  __m512i x[16], o[16];
  for (int i = 0; i < 16; i++) o[i] = _mm512_set1_epi32 ((int) s->w[i]);
  o[12] = _mm512_add_epi32 (_mm512_set1_epi32 ((int) ctr),
                            _mm512_setr_epi32 (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15));
  for (int i = 0; i < 16; i++) x[i] = o[i];
  ROUNDS (x, _mm512_add_epi32, _mm512_xor_si512, rol512)
  for (int i = 0; i < 16; i++) x[i] = _mm512_add_epi32 (x[i], o[i]);
  for (int g = 0; g < 4; g++) {
    __m512i *a = x + 4 * g;
    __m512i t0 = _mm512_unpacklo_epi32 (a[0], a[1]), t1 = _mm512_unpackhi_epi32 (a[0], a[1]);
    __m512i t2 = _mm512_unpacklo_epi32 (a[2], a[3]), t3 = _mm512_unpackhi_epi32 (a[2], a[3]);
    a[0] = _mm512_unpacklo_epi64 (t0, t2);
    a[1] = _mm512_unpackhi_epi64 (t0, t2);
    a[2] = _mm512_unpacklo_epi64 (t1, t3);
    a[3] = _mm512_unpackhi_epi64 (t1, t3);
  }
  for (int j = 0; j < 4; j++) {
    __m512i u0 = _mm512_shuffle_i32x4 (x[j], x[4 + j], 0x44);
    __m512i u1 = _mm512_shuffle_i32x4 (x[8 + j], x[12 + j], 0x44);
    __m512i u2 = _mm512_shuffle_i32x4 (x[j], x[4 + j], 0xee);
    __m512i u3 = _mm512_shuffle_i32x4 (x[8 + j], x[12 + j], 0xee);
    __m512i k[4] = {
      _mm512_shuffle_i32x4 (u0, u1, 0x88),
      _mm512_shuffle_i32x4 (u0, u1, 0xdd),
      _mm512_shuffle_i32x4 (u2, u3, 0x88),
      _mm512_shuffle_i32x4 (u2, u3, 0xdd),
    };
    for (int h = 0; h < 4; h++) {
      size_t off = (size_t) (64 * (j + 4 * h));
      __m512i m = _mm512_loadu_si512 ((const void *) (src + off));
      _mm512_storeu_si512 ((void *) (dst + off), _mm512_xor_si512 (m, k[h]));
    }
  }
}

static void chacha_xor_vector (int level, const chacha_state *s, uint32_t ctr,
                               const uint8_t *src, uint8_t *dst, size_t n) {
  if (level > 1)
    for (; n >= 1024; n -= 1024, ctr += 16, src += 1024, dst += 1024)
      chacha16 (s, ctr, src, dst);
  for (; n >= 512; n -= 512, ctr += 8, src += 512, dst += 512)
    chacha8 (s, ctr, src, dst);
  if (n > 0) {
    uint8_t buf[512];
    memcpy (buf, src, n);
    chacha8 (s, ctr, buf, buf);
    memcpy (dst, buf, n);
    wipe (buf, sizeof buf);
  }
}

#define M26 0x3ffffff

static void mul26 (uint64_t o[5], const uint64_t a[5], const uint64_t b[5]) {
  uint64_t s1 = b[1] * 5, s2 = b[2] * 5, s3 = b[3] * 5, s4 = b[4] * 5;
  uint64_t d[5] = {
    a[0] * b[0] + a[1] * s4 + a[2] * s3 + a[3] * s2 + a[4] * s1,
    a[0] * b[1] + a[1] * b[0] + a[2] * s4 + a[3] * s3 + a[4] * s2,
    a[0] * b[2] + a[1] * b[1] + a[2] * b[0] + a[3] * s4 + a[4] * s3,
    a[0] * b[3] + a[1] * b[2] + a[2] * b[1] + a[3] * b[0] + a[4] * s4,
    a[0] * b[4] + a[1] * b[3] + a[2] * b[2] + a[3] * b[1] + a[4] * b[0],
  };
  for (int i = 0; i < 4; i++) { d[i + 1] += d[i] >> 26; d[i] &= M26; }
  d[0] += (d[4] >> 26) * 5; d[4] &= M26;
  d[1] += d[0] >> 26; d[0] &= M26;
  for (int i = 0; i < 5; i++) o[i] = d[i];
}

/* h = h * r, lane by lane, with s = 5 * r. Limbs of h below 2^28 and of r
 * below 2^27 keep each sum of five products below 2^62. */
#define POLY_MUL(T, MUL, ADD, SRL, SLL, AND, SET1, h, r, s) do {                                      \
  T m_ = SET1 (M26);                                                                                    \
  T d0 = ADD (ADD (ADD (MUL (h[0], r[0]), MUL (h[1], s[4])), ADD (MUL (h[2], s[3]), MUL (h[3], s[2]))), MUL (h[4], s[1])); \
  T d1 = ADD (ADD (ADD (MUL (h[0], r[1]), MUL (h[1], r[0])), ADD (MUL (h[2], s[4]), MUL (h[3], s[3]))), MUL (h[4], s[2])); \
  T d2 = ADD (ADD (ADD (MUL (h[0], r[2]), MUL (h[1], r[1])), ADD (MUL (h[2], r[0]), MUL (h[3], s[4]))), MUL (h[4], s[3])); \
  T d3 = ADD (ADD (ADD (MUL (h[0], r[3]), MUL (h[1], r[2])), ADD (MUL (h[2], r[1]), MUL (h[3], r[0]))), MUL (h[4], s[4])); \
  T d4 = ADD (ADD (ADD (MUL (h[0], r[4]), MUL (h[1], r[3])), ADD (MUL (h[2], r[2]), MUL (h[3], r[1]))), MUL (h[4], r[0])); \
  d1 = ADD (d1, SRL (d0, 26)); d0 = AND (d0, m_);                                                       \
  d4 = ADD (d4, SRL (d3, 26)); d3 = AND (d3, m_);                                                       \
  d2 = ADD (d2, SRL (d1, 26)); d1 = AND (d1, m_);                                                       \
  T c_ = SRL (d4, 26); d4 = AND (d4, m_);                                                               \
  d0 = ADD (d0, ADD (c_, SLL (c_, 2)));                                                                 \
  d3 = ADD (d3, SRL (d2, 26)); d2 = AND (d2, m_);                                                       \
  d1 = ADD (d1, SRL (d0, 26)); d0 = AND (d0, m_);                                                       \
  d4 = ADD (d4, SRL (d3, 26)); d3 = AND (d3, m_);                                                       \
  h[0] = d0; h[1] = d1; h[2] = d2; h[3] = d3; h[4] = d4;                                                \
} while (0)

#define POLY_LIMBS(T, SRL, SLL, AND, OR, SET1, t, lo, hi) do {                \
  T m_ = SET1 (M26);                                                          \
  t[0] = AND (lo, m_);                                                        \
  t[1] = AND (SRL (lo, 26), m_);                                              \
  t[2] = AND (OR (SRL (lo, 52), SLL (hi, 12)), m_);                           \
  t[3] = AND (SRL (hi, 14), m_);                                              \
  t[4] = OR (SRL (hi, 40), SET1 (1 << 24));                                   \
} while (0)

#define MUL4(h, r, s) POLY_MUL (__m256i, _mm256_mul_epu32, _mm256_add_epi64, _mm256_srli_epi64, \
  _mm256_slli_epi64, _mm256_and_si256, _mm256_set1_epi64x, h, r, s)
#define MUL8(h, r, s) POLY_MUL (__m512i, _mm512_mul_epu32, _mm512_add_epi64, _mm512_srli_epi64, \
  _mm512_slli_epi64, _mm512_and_si512, _mm512_set1_epi64, h, r, s)

static inline AVX2 void load4 (__m256i t[5], const uint8_t *p) {
  __m256i a = _mm256_loadu_si256 ((const __m256i *) p), b = _mm256_loadu_si256 ((const __m256i *) (p + 32));
  __m256i lo = _mm256_permute4x64_epi64 (_mm256_unpacklo_epi64 (a, b), 0xd8);
  __m256i hi = _mm256_permute4x64_epi64 (_mm256_unpackhi_epi64 (a, b), 0xd8);
  POLY_LIMBS (__m256i, _mm256_srli_epi64, _mm256_slli_epi64, _mm256_and_si256, _mm256_or_si256,
              _mm256_set1_epi64x, t, lo, hi);
}

static inline AVX512 void load8 (__m512i t[5], const uint8_t *p) {
  __m512i a = _mm512_loadu_si512 ((const void *) p), b = _mm512_loadu_si512 ((const void *) (p + 64));
  __m512i lo = _mm512_permutex2var_epi64 (a, _mm512_setr_epi64 (0, 2, 4, 6, 8, 10, 12, 14), b);
  __m512i hi = _mm512_permutex2var_epi64 (a, _mm512_setr_epi64 (1, 3, 5, 7, 9, 11, 13, 15), b);
  POLY_LIMBS (__m512i, _mm512_srli_epi64, _mm512_slli_epi64, _mm512_and_si512, _mm512_or_si512,
              _mm512_set1_epi64, t, lo, hi);
}

/* p[i] = r^(i + 1); lane j takes blocks j, j + L, ... and is multiplied by
 * r^L per step, then by r^(L - j) at the end; d is the sum of the lanes. */
static AVX2 void poly_core4 (uint64_t d[5], uint64_t p[8][5], const uint64_t h0[5], const uint8_t *m, size_t n) {
  __m256i rl[5], sl[5], rf[5], sf[5], h[5], t[5];
  for (int i = 0; i < 5; i++) {
    rl[i] = _mm256_set1_epi64x ((long long) p[3][i]);
    sl[i] = _mm256_set1_epi64x ((long long) (p[3][i] * 5));
    rf[i] = _mm256_setr_epi64x ((long long) p[3][i], (long long) p[2][i], (long long) p[1][i], (long long) p[0][i]);
    sf[i] = _mm256_mullo_epi32 (rf[i], _mm256_set1_epi64x (5));
  }
  load4 (h, m);
  for (int i = 0; i < 5; i++) h[i] = _mm256_add_epi64 (h[i], _mm256_setr_epi64x ((long long) h0[i], 0, 0, 0));
  for (m += 64, n -= 64; n > 0; m += 64, n -= 64) {
    MUL4 (h, rl, sl);
    load4 (t, m);
    for (int i = 0; i < 5; i++) h[i] = _mm256_add_epi64 (h[i], t[i]);
  }
  MUL4 (h, rf, sf);
  for (int i = 0; i < 5; i++) {
    __m128i v = _mm_add_epi64 (_mm256_castsi256_si128 (h[i]), _mm256_extracti128_si256 (h[i], 1));
    d[i] = (uint64_t) _mm_cvtsi128_si64 (v) + (uint64_t) _mm_extract_epi64 (v, 1);
  }
}

static AVX512 void poly_core8 (uint64_t d[5], uint64_t p[8][5], const uint64_t h0[5], const uint8_t *m, size_t n) {
  __m512i rl[5], sl[5], rf[5], sf[5], h[5], t[5];
  for (int i = 0; i < 5; i++) {
    rl[i] = _mm512_set1_epi64 ((long long) p[7][i]);
    sl[i] = _mm512_set1_epi64 ((long long) (p[7][i] * 5));
    rf[i] = _mm512_setr_epi64 ((long long) p[7][i], (long long) p[6][i], (long long) p[5][i], (long long) p[4][i],
                               (long long) p[3][i], (long long) p[2][i], (long long) p[1][i], (long long) p[0][i]);
    sf[i] = _mm512_mullo_epi32 (rf[i], _mm512_set1_epi64 (5));
  }
  load8 (h, m);
  for (int i = 0; i < 5; i++) h[i] = _mm512_add_epi64 (h[i], _mm512_setr_epi64 ((long long) h0[i], 0, 0, 0, 0, 0, 0, 0));
  for (m += 128, n -= 128; n > 0; m += 128, n -= 128) {
    MUL8 (h, rl, sl);
    load8 (t, m);
    for (int i = 0; i < 5; i++) h[i] = _mm512_add_epi64 (h[i], t[i]);
  }
  MUL8 (h, rf, sf);
  for (int i = 0; i < 5; i++) d[i] = (uint64_t) _mm512_reduce_add_epi64 (h[i]);
}

static size_t poly_blocks_vector (int level, poly1305_state_internal_t *st, const uint8_t *m, size_t n) {
  const uint64_t M44 = 0xfffffffffff;
  size_t lanes = level > 1 && n >= 512 ? 8 : 4, v = n & ~(16 * lanes - 1);
  uint64_t r0 = st->r[0], r1 = st->r[1], r2 = st->r[2];
  uint64_t h0 = st->h[0], h1 = st->h[1], h2 = st->h[2];
  uint64_t p[8][5], d[5];
  p[0][0] = r0 & M26;
  p[0][1] = ((r0 >> 26) | (r1 << 18)) & M26;
  p[0][2] = (r1 >> 8) & M26;
  p[0][3] = ((r1 >> 34) | (r2 << 10)) & M26;
  p[0][4] = r2 >> 16;
  for (size_t i = 1; i < lanes; i++) mul26 (p[i], p[i - 1], p[0]);
  uint64_t h26[5] = {
    h0 & M26,
    (h0 >> 26) | ((h1 & 0xff) << 18),
    (h1 >> 8) & M26,
    (h1 >> 34) + ((h2 & 0xffff) << 10),
    h2 >> 16,
  };
  if (lanes == 8) poly_core8 (d, p, h26, m, v);
  else poly_core4 (d, p, h26, m, v);
  for (int i = 0; i < 4; i++) { d[i + 1] += d[i] >> 26; d[i] &= M26; }
  d[0] += (d[4] >> 26) * 5; d[4] &= M26;
  for (int i = 0; i < 4; i++) { d[i + 1] += d[i] >> 26; d[i] &= M26; }
  st->h[0] = (d[0] | (d[1] << 26)) & M44;
  st->h[1] = ((d[1] >> 18) | (d[2] << 8) | (d[3] << 34)) & M44;
  st->h[2] = (d[3] >> 10) + (d[4] << 16);
  wipe (p, sizeof p);
  return v;
}

static int chacha_impl (void) { return chacha_level; }

/* vzeroall clears zmm0-15 whole but not zmm16-31, which only AVX-512 code
 * can use. */
static __attribute__ ((noinline)) AVX2 void clear_vector_avx2 (void) { _mm256_zeroall (); }

static __attribute__ ((noinline)) AVX512 void clear_vector_avx512 (void) {
  _mm256_zeroall ();
  __asm__ __volatile__ (
    "vpxord %%zmm16, %%zmm16, %%zmm16\n\tvpxord %%zmm17, %%zmm17, %%zmm17\n\t"
    "vpxord %%zmm18, %%zmm18, %%zmm18\n\tvpxord %%zmm19, %%zmm19, %%zmm19\n\t"
    "vpxord %%zmm20, %%zmm20, %%zmm20\n\tvpxord %%zmm21, %%zmm21, %%zmm21\n\t"
    "vpxord %%zmm22, %%zmm22, %%zmm22\n\tvpxord %%zmm23, %%zmm23, %%zmm23\n\t"
    "vpxord %%zmm24, %%zmm24, %%zmm24\n\tvpxord %%zmm25, %%zmm25, %%zmm25\n\t"
    "vpxord %%zmm26, %%zmm26, %%zmm26\n\tvpxord %%zmm27, %%zmm27, %%zmm27\n\t"
    "vpxord %%zmm28, %%zmm28, %%zmm28\n\tvpxord %%zmm29, %%zmm29, %%zmm29\n\t"
    "vpxord %%zmm30, %%zmm30, %%zmm30\n\tvpxord %%zmm31, %%zmm31, %%zmm31"
    : : : "xmm16", "xmm17", "xmm18", "xmm19", "xmm20", "xmm21", "xmm22", "xmm23",
          "xmm24", "xmm25", "xmm26", "xmm27", "xmm28", "xmm29", "xmm30", "xmm31");
}

static void clear_vector (int level) {
  if (level > 1) clear_vector_avx512 ();
  else if (level > 0) clear_vector_avx2 ();
}

#else

static int chacha_impl (void) { return 0; }

static void clear_vector (int level) { (void) level; }

#endif

static void chacha_xor (int level, chacha_state *s, uint32_t ctr, const uint8_t *src, uint8_t *dst, size_t n) {
#ifdef CHACHA_VECTOR
  if (level > 0 && n > 128) { chacha_xor_vector (level, s, ctr, src, dst, n); return; }
#endif
  (void) level;
  chacha_xor_generic (s, ctr, src, dst, n);
}

static void aead_tag (int level, chacha_state *s, const uint8_t *ad, size_t alen,
                      const uint8_t *ct, size_t n, uint8_t tag[16]) {
  uint8_t pkey[32] = { 0 }, lens[16];
  poly1305_context ctx;
  poly1305_state_internal_t *st = (poly1305_state_internal_t *) &ctx;
  chacha_xor_generic (s, 0, pkey, pkey, 32);
  poly1305_init (&ctx, pkey);
  wipe (pkey, sizeof pkey);
  poly_blocks_padded (st, ad, alen);
  size_t v = 0;
#ifdef CHACHA_VECTOR
  if (level > 0 && n >= 256) v = poly_blocks_vector (level, st, ct, n);
#endif
  (void) level;
  poly_blocks_padded (st, ct + v, n - v);
  put_le64 (lens, alen);
  put_le64 (lens + 8, n);
  poly1305_blocks (st, lens, 16);
  poly1305_finish (&ctx, tag);
  wipe (&ctx, sizeof ctx);
}

/* The vector code spills key stream, state and Poly1305 powers to stack
 * slots the compiler picks, which a wipe of the C variables does not reach.
 * Callee frames under the entry points take about 1.6 KiB on x86_64 with
 * gcc 14; this clears 4 KiB below the caller's frame. */
__attribute__ ((noinline))
static void burn_stack (void) {
  uint8_t b[4096];
  wipe (b, sizeof b);
}

CAMLprim value
ache_mc_chacha20_poly1305_enc (value key, value nonce, value ad, value src, value src_off,
                               value dst, value dst_off, value tag_off, value len, value trailer) {
  int level = chacha_impl ();
  size_t n = Long_val (len);
  chacha_state s;
  const uint8_t *in = _st_uint8_off (src, src_off);
  uint8_t *out = _bp_uint8_off (dst, dst_off);
  chacha_init (&s, _st_uint8 (key), _st_uint8 (nonce));
  if (Int_val (trailer) < 0)
    chacha_xor (level, &s, 1, in, out, n);
  else {
    size_t m = n & ~(size_t) 63, t = n - m;
    uint8_t b[64];
    chacha_xor (level, &s, 1, in, out, m);
    memcpy (b, in + m, t);
    b[t] = (uint8_t) Int_val (trailer);
    chacha_xor (level, &s, 1 + (uint32_t) (m / 64), b, out + m, t + 1);
    wipe (b, sizeof b);
    n++;
  }
  aead_tag (level, &s, _st_uint8 (ad), caml_string_length (ad), out, n, _bp_uint8_off (dst, tag_off));
  wipe (&s, sizeof s);
  burn_stack ();
  clear_vector (level);
  return Val_unit;
}

CAMLprim value
ache_mc_chacha20_poly1305_dec (value key, value nonce, value ad, value src, value src_off,
                               value tag_off, value dst, value dst_off, value len) {
  int level = chacha_impl ();
  size_t n = Long_val (len);
  chacha_state s;
  uint8_t tag[16];
  const uint8_t *in = _st_uint8_off (src, src_off), *want = _st_uint8_off (src, tag_off);
  chacha_init (&s, _st_uint8 (key), _st_uint8 (nonce));
  aead_tag (level, &s, _st_uint8 (ad), caml_string_length (ad), in, n, tag);
  uint8_t diff = 0;
  for (int i = 0; i < 16; i++) diff |= tag[i] ^ want[i];
  if (diff == 0) chacha_xor (level, &s, 1, in, _bp_uint8_off (dst, dst_off), n);
  wipe (&s, sizeof s);
  wipe (tag, sizeof tag);
  burn_stack ();
  clear_vector (level);
  return Val_bool (diff == 0);
}

CAMLprim value ache_mc_chacha20_poly1305_enc_bc (value *v, int __unused (c)) {
  return ache_mc_chacha20_poly1305_enc (v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9]);
}

CAMLprim value ache_mc_chacha20_poly1305_dec_bc (value *v, int __unused (c)) {
  return ache_mc_chacha20_poly1305_dec (v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8]);
}

CAMLprim value ache_mc_chacha20_poly1305_impl (__unit ()) {
  return Val_int (chacha_impl ());
}
