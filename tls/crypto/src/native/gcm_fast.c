/* AES-GCM in one call: CTR, GHASH and the tag, for AES-NI with PCLMULQDQ,
 * for VAES with VPCLMULQDQ on AVX-512, and for AES with PMULL on arm64.
 *
 * GHASH works on byte-reversed blocks. The key table holds
 * K_i = H^i * x^-1 mod P, so that the carry-less product of a block and K_i,
 * reduced with the 0xc2 polynomial, is the block times H^i with no extra
 * shift. Table entry j is K_(16 - j) for j < 16; entries 16 to 18 are zero,
 * so that a load of the k last powers may run over the end.
 *
 * References:
 * - NIST SP 800-38D, Galois/Counter Mode.
 * - Intel Carry-Less Multiplication Instruction and its Usage for Computing
 *   the GCM Mode. Shay Gueron and Michael E. Kounavis.
 */

#include "mirage_crypto.h"
#include "arm64_crypto.h"

#define GCM_TAB_ENTRIES 19

#if (defined (__mc_ACCELERATE__) && defined (__x86_64__)) || defined (ARM64_CRYPTO)
#define GCM_ENABLED

#define xor(a, b) _mm_xor_si128 (a, b)

static inline void wipe (void *p, size_t n) {
  memset (p, 0, n);
  __asm__ __volatile__ ("" : : "r" (p) : "memory");
}

static inline __m128i bswap128 (__m128i x) {
#if defined (ARM64_CRYPTO)
  x = vrev64q_u8 (x);
  return vextq_u8 (x, x, 8);
#else
  return _mm_shuffle_epi8 (x, _mm_set_epi8 (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15));
#endif
}

static inline void clmul_acc (__m128i a, __m128i k, __m128i *lo, __m128i *mid, __m128i *hi) {
#if defined (ARM64_CRYPTO)
  __m128i swapped = vextq_u8 (a, a, 8);
  *lo  = xor (*lo, arm64_clmul_0x00 (a, k));
  *hi  = xor (*hi, arm64_clmul_0x11 (a, k));
  *mid = xor (*mid, xor (arm64_clmul_0x00 (swapped, k), arm64_clmul_0x11 (swapped, k)));
#else
  *lo  = xor (*lo, _mm_clmulepi64_si128 (a, k, 0x00));
  *hi  = xor (*hi, _mm_clmulepi64_si128 (a, k, 0x11));
  *mid = xor (*mid, xor (_mm_clmulepi64_si128 (a, k, 0x01),
                         _mm_clmulepi64_si128 (a, k, 0x10)));
#endif
}

static inline __m128i reduce128 (__m128i lo, __m128i mid, __m128i hi) {
  __m128i p = _mm_set_epi64x (0, (long long) 0xc200000000000000ULL);
  lo = xor (lo, _mm_slli_si128 (mid, 8));
  hi = xor (hi, _mm_srli_si128 (mid, 8));
  lo = xor (_mm_shuffle_epi32 (lo, 0x4e), _mm_clmulepi64_si128 (lo, p, 0x00));
  lo = xor (_mm_shuffle_epi32 (lo, 0x4e), _mm_clmulepi64_si128 (lo, p, 0x00));
  return xor (hi, lo);
}

static inline __m128i gfmul (__m128i a, __m128i k) {
  __m128i lo = _mm_setzero_si128 (), mid = lo, hi = lo;
  clmul_acc (a, k, &lo, &mid, &hi);
  return reduce128 (lo, mid, hi);
}

static inline __m128i load_partial (const uint8_t *src, size_t n) {
  __m128i b = _mm_setzero_si128 ();
  memcpy (&b, src, n);
  return b;
}

static inline void store_partial (uint8_t *dst, __m128i x, size_t n) {
  memcpy (dst, &x, n);
}

static void gcm_init (const uint8_t h[16], uint8_t *tab) {
  __m128i x = bswap128 (_mm_loadu_si128 ((const __m128i *) h));
  __m128i carry = _mm_srai_epi32 (_mm_shuffle_epi32 (x, 0xff), 31);
  __m128i shl = _mm_or_si128 (_mm_slli_epi64 (x, 1),
                              _mm_slli_si128 (_mm_srli_epi64 (x, 63), 8));
  __m128i k1 = xor (shl, _mm_and_si128 (carry,
                    _mm_set_epi64x ((long long) 0xc200000000000000ULL, 1)));
  __m128i k = k1;
  __m128i *t = (__m128i *) tab;
  for (int i = 1; i <= 16; i++) {
    _mm_storeu_si128 (t + 16 - i, k);
    k = gfmul (k, k1);
  }
  for (int i = 16; i < GCM_TAB_ENTRIES; i++)
    _mm_storeu_si128 (t + i, _mm_setzero_si128 ());
}

/* x: hash state, byte-reversed. Hashes n bytes, the last block padded with
 * zeros. */
static inline void ghash128 (const __m128i *tab, __m128i *x, const uint8_t *src, size_t n) {
  __m128i acc = *x;
  for (; n >= 128; n -= 128, src += 128) {
    __m128i lo = _mm_setzero_si128 (), mid = lo, hi = lo;
    clmul_acc (xor (acc, bswap128 (_mm_loadu_si128 ((const __m128i *) src))),
               _mm_loadu_si128 (tab + 8), &lo, &mid, &hi);
    for (int i = 1; i < 8; i++)
      clmul_acc (bswap128 (_mm_loadu_si128 ((const __m128i *) src + i)),
                 _mm_loadu_si128 (tab + 8 + i), &lo, &mid, &hi);
    acc = reduce128 (lo, mid, hi);
  }
  if (n > 0) {
    size_t blocks = (n + 15) / 16;
    const __m128i *k = tab + 16 - blocks;
    __m128i lo = _mm_setzero_si128 (), mid = lo, hi = lo;
    for (size_t i = 0; i < blocks; i++, src += 16, n -= 16) {
      __m128i b = n >= 16 ? _mm_loadu_si128 ((const __m128i *) src)
                          : load_partial (src, n);
      b = bswap128 (b);
      if (i == 0) b = xor (b, acc);
      clmul_acc (b, _mm_loadu_si128 (k + i), &lo, &mid, &hi);
      if (n < 16) break;
    }
    acc = reduce128 (lo, mid, hi);
  }
  *x = acc;
}

static inline __m128i ghash_lengths (const __m128i *tab, __m128i x, size_t alen, size_t clen) {
  __m128i l = _mm_set_epi64x ((long long) ((uint64_t) alen * 8), (long long) ((uint64_t) clen * 8));
  return gfmul (xor (x, l), _mm_loadu_si128 (tab + 15));
}

typedef struct { __m128i k[15]; } aes_keys;

static inline void load_keys (aes_keys *ks, const uint8_t *rk, int rounds) {
  for (int i = 0; i <= rounds; i++)
    ks->k[i] = _mm_loadu_si128 ((const __m128i *) rk + i);
}

static inline __m128i aes1 (const aes_keys *ks, int rounds, __m128i b) {
  b = xor (b, ks->k[0]);
  for (int i = 1; i < rounds; i++)
    b = _mm_aesenc_si128 (b, ks->k[i]);
  return _mm_aesenclast_si128 (b, ks->k[rounds]);
}

static inline __m128i ctr_block (__m128i ctr) {
  return bswap128 (ctr);
}

static inline __m128i ctr_add (__m128i ctr, int n) {
  return _mm_add_epi32 (ctr, _mm_set_epi32 (0, 0, 0, n));
}

static inline void load_j0 (uint8_t j0[16], const uint8_t *iv, size_t ivlen) {
  memcpy (j0, iv, ivlen);
  if (ivlen == 12) {
    j0[12] = 0; j0[13] = 0; j0[14] = 0; j0[15] = 1;
  }
}

/* CTR over n bytes from ctr (byte-reversed counter); returns the next one. */
static inline __m128i ctr128 (const aes_keys *ks, int rounds, __m128i ctr,
                              const uint8_t *src, uint8_t *dst, size_t n) {
  for (; n >= 128; n -= 128, src += 128, dst += 128) {
    __m128i b[8];
    for (int i = 0; i < 8; i++)
      b[i] = xor (ctr_block (ctr_add (ctr, i)), ks->k[0]);
    for (int r = 1; r < rounds; r++)
      for (int i = 0; i < 8; i++)
        b[i] = _mm_aesenc_si128 (b[i], ks->k[r]);
    for (int i = 0; i < 8; i++)
      _mm_storeu_si128 ((__m128i *) dst + i,
        xor (_mm_aesenclast_si128 (b[i], ks->k[rounds]),
             _mm_loadu_si128 ((const __m128i *) src + i)));
    ctr = ctr_add (ctr, 8);
  }
  for (; n > 0; src += 16, dst += 16) {
    __m128i s = aes1 (ks, rounds, ctr_block (ctr));
    ctr = ctr_add (ctr, 1);
    if (n >= 16) {
      _mm_storeu_si128 ((__m128i *) dst,
        xor (s, _mm_loadu_si128 ((const __m128i *) src)));
      n -= 16;
    } else {
      store_partial (dst, xor (s, load_partial (src, n)), n);
      n = 0;
    }
  }
  return ctr;
}

/* Encrypts and hashes in one pass. */
static inline __m128i ctr_ghash128 (const aes_keys *ks, int rounds, const __m128i *tab,
                                    __m128i x, __m128i ctr,
                                    const uint8_t *src, uint8_t *dst, size_t n) {
  for (; n >= 128; n -= 128, src += 128, dst += 128) {
    __m128i b[8];
    for (int i = 0; i < 8; i++)
      b[i] = xor (ctr_block (ctr_add (ctr, i)), ks->k[0]);
    for (int r = 1; r < rounds; r++)
      for (int i = 0; i < 8; i++)
        b[i] = _mm_aesenc_si128 (b[i], ks->k[r]);
    __m128i lo = _mm_setzero_si128 (), mid = lo, hi = lo;
    for (int i = 0; i < 8; i++) {
      __m128i c = xor (_mm_aesenclast_si128 (b[i], ks->k[rounds]),
                       _mm_loadu_si128 ((const __m128i *) src + i));
      _mm_storeu_si128 ((__m128i *) dst + i, c);
      c = bswap128 (c);
      if (i == 0) c = xor (c, x);
      clmul_acc (c, _mm_loadu_si128 (tab + 8 + i), &lo, &mid, &hi);
    }
    x = reduce128 (lo, mid, hi);
    ctr = ctr_add (ctr, 8);
  }
  if (n > 0) {
    ctr128 (ks, rounds, ctr, src, dst, n);
    ghash128 (tab, &x, dst, n);
  }
  return x;
}

static inline int tag_differs (__m128i a, __m128i b) {
#if defined (ARM64_CRYPTO)
  return vmaxvq_u8 (veorq_u8 (a, b)) != 0;
#else
  return _mm_movemask_epi8 (_mm_cmpeq_epi8 (a, b)) != 0xffff;
#endif
}

static inline void __attribute__ ((always_inline))
gcm_enc128_r (const uint8_t *rk, int rounds, const uint8_t *tab8, const uint8_t *iv, size_t ivlen,
              const uint8_t *ad, size_t alen, const uint8_t *src, uint8_t *dst, uint8_t *tag, size_t n,
              int trailer) {
  const __m128i *tab = (const __m128i *) tab8;
  aes_keys ks;
  uint8_t j0b[16];
  load_keys (&ks, rk, rounds);
  load_j0 (j0b, iv, ivlen);
  __m128i j0 = _mm_loadu_si128 ((const __m128i *) j0b);
  __m128i ctr = ctr_add (bswap128 (j0), 1);
  __m128i x = _mm_setzero_si128 ();
  ghash128 (tab, &x, ad, alen);
  if (trailer < 0)
    x = ctr_ghash128 (&ks, rounds, tab, x, ctr, src, dst, n);
  else {
    size_t m = n & ~(size_t) 15, t = n - m;
    uint8_t b[16];
    x = ctr_ghash128 (&ks, rounds, tab, x, ctr, src, dst, m);
    memcpy (b, src + m, t);
    b[t] = (uint8_t) trailer;
    x = ctr_ghash128 (&ks, rounds, tab, x, ctr_add (ctr, (int) (m / 16)), b, dst + m, t + 1);
    wipe (b, sizeof b);
    n++;
  }
  x = ghash_lengths (tab, x, alen, n);
  _mm_storeu_si128 ((__m128i *) tag, xor (aes1 (&ks, rounds, j0), bswap128 (x)));
  wipe (&ks, sizeof ks);
}

static inline int __attribute__ ((always_inline))
gcm_dec128_r (const uint8_t *rk, int rounds, const uint8_t *tab8, const uint8_t *iv, size_t ivlen,
              const uint8_t *ad, size_t alen, const uint8_t *src, const uint8_t *tag, uint8_t *dst, size_t n) {
  const __m128i *tab = (const __m128i *) tab8;
  aes_keys ks;
  uint8_t j0b[16];
  load_keys (&ks, rk, rounds);
  load_j0 (j0b, iv, ivlen);
  __m128i j0 = _mm_loadu_si128 ((const __m128i *) j0b);
  __m128i x = _mm_setzero_si128 ();
  ghash128 (tab, &x, ad, alen);
  ghash128 (tab, &x, src, n);
  x = ghash_lengths (tab, x, alen, n);
  __m128i t = xor (aes1 (&ks, rounds, j0), bswap128 (x));
  int ok = !tag_differs (t, _mm_loadu_si128 ((const __m128i *) tag));
  if (ok) ctr128 (&ks, rounds, ctr_add (bswap128 (j0), 1), src, dst, n);
  wipe (&ks, sizeof ks);
  return ok;
}

#define GCM_ROUNDS_SWITCH(f, rounds, ...) \
  switch (rounds) {                       \
    case 10: f (__VA_ARGS__, 10); break;  \
    case 12: f (__VA_ARGS__, 12); break;  \
    default: f (__VA_ARGS__, 14); break;  \
  }

#define ENC128(rk, tab, iv, ivlen, ad, alen, src, dst, tag, n, trailer, rounds) \
  gcm_enc128_r (rk, rounds, tab, iv, ivlen, ad, alen, src, dst, tag, n, trailer)
#define DEC128(r, rk, tab, iv, ivlen, ad, alen, src, tag, dst, n, rounds) \
  r = gcm_dec128_r (rk, rounds, tab, iv, ivlen, ad, alen, src, tag, dst, n)

static void gcm_enc128 (const uint8_t *rk, int rounds, const uint8_t *tab, const uint8_t *iv, size_t ivlen,
                        const uint8_t *ad, size_t alen, const uint8_t *src, uint8_t *dst, uint8_t *tag, size_t n,
                        int trailer) {
  GCM_ROUNDS_SWITCH (ENC128, rounds, rk, tab, iv, ivlen, ad, alen, src, dst, tag, n, trailer)
}

static int gcm_dec128 (const uint8_t *rk, int rounds, const uint8_t *tab, const uint8_t *iv, size_t ivlen,
                       const uint8_t *ad, size_t alen, const uint8_t *src, const uint8_t *tag, uint8_t *dst, size_t n) {
  int r;
  GCM_ROUNDS_SWITCH (DEC128, rounds, r, rk, tab, iv, ivlen, ad, alen, src, tag, dst, n)
  return r;
}

#if defined (__x86_64__) && defined (__GNUC__)
#define GCM_AVX512_ENABLED
#define AVX512 __attribute__ ((target ("avx512f,avx512bw,avx512vl,vaes,vpclmulqdq")))

static inline AVX512 __m512i bswap512 (__m512i x) {
  return _mm512_shuffle_epi8 (x, _mm512_broadcast_i32x4 (
    _mm_set_epi8 (0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15)));
}

static inline AVX512 __m512i xor3 (__m512i a, __m512i b, __m512i c) {
  return _mm512_ternarylogic_epi64 (a, b, c, 0x96);
}

static inline AVX512 void clmul_acc512 (__m512i a, __m512i k, __m512i *lo, __m512i *mid, __m512i *hi) {
  *lo  = _mm512_xor_si512 (*lo, _mm512_clmulepi64_epi128 (a, k, 0x00));
  *hi  = _mm512_xor_si512 (*hi, _mm512_clmulepi64_epi128 (a, k, 0x11));
  *mid = xor3 (*mid, _mm512_clmulepi64_epi128 (a, k, 0x01),
                     _mm512_clmulepi64_epi128 (a, k, 0x10));
}

static inline AVX512 __m128i reduce512 (__m512i lo, __m512i mid, __m512i hi) {
  __m512i p = _mm512_broadcast_i32x4 (_mm_set_epi64x (0, (long long) 0xc200000000000000ULL));
  lo = _mm512_xor_si512 (lo, _mm512_bslli_epi128 (mid, 8));
  hi = _mm512_xor_si512 (hi, _mm512_bsrli_epi128 (mid, 8));
  lo = _mm512_xor_si512 (_mm512_shuffle_epi32 (lo, 0x4e), _mm512_clmulepi64_epi128 (lo, p, 0x00));
  lo = xor3 (hi, _mm512_shuffle_epi32 (lo, 0x4e), _mm512_clmulepi64_epi128 (lo, p, 0x00));
  __m256i y = _mm256_xor_si256 (_mm512_castsi512_si256 (lo), _mm512_extracti64x4_epi64 (lo, 1));
  return xor (_mm256_castsi256_si128 (y), _mm256_extracti128_si256 (y, 1));
}

static inline AVX512 __mmask64 mask_bytes (size_t n) {
  return n >= 64 ? ~(__mmask64) 0 : (((__mmask64) 1) << n) - 1;
}

/* Hashes n <= 256 bytes with one reduction. */
static inline AVX512 __m128i ghash_upto16 (const __m128i *tab, __m128i x, const uint8_t *src, size_t n) {
  size_t blocks = (n + 15) / 16;
  const __m128i *k = tab + 16 - blocks;
  __m512i lo = _mm512_setzero_si512 (), mid = lo, hi = lo;
  __m512i xz = _mm512_zextsi128_si512 (x);
  for (size_t i = 0; i < blocks; i += 4, src += 64, n -= 64) {
    __m512i d = bswap512 (_mm512_maskz_loadu_epi8 (mask_bytes (n), src));
    if (i == 0) d = _mm512_xor_si512 (d, xz);
    clmul_acc512 (d, _mm512_loadu_si512 (k + i), &lo, &mid, &hi);
    if (n <= 64) break;
  }
  return reduce512 (lo, mid, hi);
}

static inline AVX512 __m128i ghash512 (const __m128i *tab, __m128i x, const uint8_t *src, size_t n) {
  if (n == 0) return x;
  __m512i k0 = _mm512_loadu_si512 (tab), k1 = _mm512_loadu_si512 (tab + 4),
          k2 = _mm512_loadu_si512 (tab + 8), k3 = _mm512_loadu_si512 (tab + 12);
  for (; n > 256; n -= 256, src += 256) {
    __m512i lo = _mm512_setzero_si512 (), mid = lo, hi = lo;
    __m512i d0 = _mm512_xor_si512 (bswap512 (_mm512_loadu_si512 (src)), _mm512_zextsi128_si512 (x));
    clmul_acc512 (d0, k0, &lo, &mid, &hi);
    clmul_acc512 (bswap512 (_mm512_loadu_si512 (src + 64)), k1, &lo, &mid, &hi);
    clmul_acc512 (bswap512 (_mm512_loadu_si512 (src + 128)), k2, &lo, &mid, &hi);
    clmul_acc512 (bswap512 (_mm512_loadu_si512 (src + 192)), k3, &lo, &mid, &hi);
    x = reduce512 (lo, mid, hi);
  }
  return ghash_upto16 (tab, x, src, n);
}

typedef struct { __m512i k[15]; } aes_keys512;

static inline AVX512 __m512i aes_rounds512 (const aes_keys512 *ks, int rounds, __m512i b) {
  b = _mm512_xor_si512 (b, ks->k[0]);
  for (int i = 1; i < rounds; i++)
    b = _mm512_aesenc_epi128 (b, ks->k[i]);
  return _mm512_aesenclast_epi128 (b, ks->k[rounds]);
}

/* ctr: byte-reversed counters of the four lanes. */
static inline AVX512 __m512i ctr_add512 (__m512i ctr, int n) {
  return _mm512_add_epi32 (ctr, _mm512_broadcast_i32x4 (_mm_set_epi32 (0, 0, 0, n)));
}

static inline AVX512 __m512i ctr_init512 (__m128i ctr) {
  return _mm512_add_epi32 (_mm512_broadcast_i32x4 (ctr),
                           _mm512_set_epi32 (0, 0, 0, 3, 0, 0, 0, 2, 0, 0, 0, 1, 0, 0, 0, 0));
}

/* CTR over n <= 256 bytes. */
static inline AVX512 void ctr_upto16 (const aes_keys512 *ks, int rounds, __m512i ctr,
                                      const uint8_t *src, uint8_t *dst, size_t n) {
  for (; n > 0; src += 64, dst += 64) {
    __mmask64 m = mask_bytes (n);
    __m512i s = aes_rounds512 (ks, rounds, bswap512 (ctr));
    _mm512_mask_storeu_epi8 (dst, m, _mm512_xor_si512 (s, _mm512_maskz_loadu_epi8 (m, src)));
    ctr = ctr_add512 (ctr, 4);
    n = n > 64 ? n - 64 : 0;
  }
}

#define AES4(b0, b1, b2, b3, op, k) \
  b0 = op (b0, k); b1 = op (b1, k); b2 = op (b2, k); b3 = op (b3, k);

static inline AVX512 void aes16 (const aes_keys512 *ks, int rounds, __m512i ctr,
                                  __m512i *b0, __m512i *b1, __m512i *b2, __m512i *b3) {
  __m512i c0 = bswap512 (ctr), c1 = bswap512 (ctr_add512 (ctr, 4)),
          c2 = bswap512 (ctr_add512 (ctr, 8)), c3 = bswap512 (ctr_add512 (ctr, 12));
  AES4 (c0, c1, c2, c3, _mm512_xor_si512, ks->k[0])
  for (int r = 1; r < rounds; r++) {
    AES4 (c0, c1, c2, c3, _mm512_aesenc_epi128, ks->k[r])
  }
  AES4 (c0, c1, c2, c3, _mm512_aesenclast_epi128, ks->k[rounds])
  *b0 = c0; *b1 = c1; *b2 = c2; *b3 = c3;
}

static inline AVX512 void ctr512 (const aes_keys512 *ks, int rounds, __m512i ctr,
                                  const uint8_t *src, uint8_t *dst, size_t n) {
  for (; n >= 256; n -= 256, src += 256, dst += 256) {
    __m512i s0, s1, s2, s3;
    aes16 (ks, rounds, ctr, &s0, &s1, &s2, &s3);
    _mm512_storeu_si512 (dst,       _mm512_xor_si512 (s0, _mm512_loadu_si512 (src)));
    _mm512_storeu_si512 (dst + 64,  _mm512_xor_si512 (s1, _mm512_loadu_si512 (src + 64)));
    _mm512_storeu_si512 (dst + 128, _mm512_xor_si512 (s2, _mm512_loadu_si512 (src + 128)));
    _mm512_storeu_si512 (dst + 192, _mm512_xor_si512 (s3, _mm512_loadu_si512 (src + 192)));
    ctr = ctr_add512 (ctr, 16);
  }
  ctr_upto16 (ks, rounds, ctr, src, dst, n);
}

static inline AVX512 __m128i ghash16_vec (__m512i k0, __m512i k1, __m512i k2, __m512i k3, __m128i x,
                                          __m512i c0, __m512i c1, __m512i c2, __m512i c3) {
  __m512i lo = _mm512_setzero_si512 (), mid = lo, hi = lo;
  clmul_acc512 (_mm512_xor_si512 (bswap512 (c0), _mm512_zextsi128_si512 (x)), k0, &lo, &mid, &hi);
  clmul_acc512 (bswap512 (c1), k1, &lo, &mid, &hi);
  clmul_acc512 (bswap512 (c2), k2, &lo, &mid, &hi);
  clmul_acc512 (bswap512 (c3), k3, &lo, &mid, &hi);
  return reduce512 (lo, mid, hi);
}

/* Encrypts and hashes in one pass; the hash of each 256 bytes runs
 * while the next 256 bytes are encrypted. */
static inline AVX512 __m128i ctr_ghash512 (const aes_keys512 *ks, int rounds, const __m128i *tab,
                                           __m128i x, __m512i ctr,
                                           const uint8_t *src, uint8_t *dst, size_t n) {
  __m512i k0 = _mm512_loadu_si512 (tab), k1 = _mm512_loadu_si512 (tab + 4),
          k2 = _mm512_loadu_si512 (tab + 8), k3 = _mm512_loadu_si512 (tab + 12);
  if (n >= 256) {
    __m512i p0, p1, p2, p3;
    aes16 (ks, rounds, ctr, &p0, &p1, &p2, &p3);
    p0 = _mm512_xor_si512 (p0, _mm512_loadu_si512 (src));
    p1 = _mm512_xor_si512 (p1, _mm512_loadu_si512 (src + 64));
    p2 = _mm512_xor_si512 (p2, _mm512_loadu_si512 (src + 128));
    p3 = _mm512_xor_si512 (p3, _mm512_loadu_si512 (src + 192));
    _mm512_storeu_si512 (dst, p0);
    _mm512_storeu_si512 (dst + 64, p1);
    _mm512_storeu_si512 (dst + 128, p2);
    _mm512_storeu_si512 (dst + 192, p3);
    ctr = ctr_add512 (ctr, 16);
    n -= 256; src += 256; dst += 256;
    for (; n >= 256; n -= 256, src += 256, dst += 256) {
      __m512i s0, s1, s2, s3;
      x = ghash16_vec (k0, k1, k2, k3, x, p0, p1, p2, p3);
      aes16 (ks, rounds, ctr, &s0, &s1, &s2, &s3);
      p0 = _mm512_xor_si512 (s0, _mm512_loadu_si512 (src));
      p1 = _mm512_xor_si512 (s1, _mm512_loadu_si512 (src + 64));
      p2 = _mm512_xor_si512 (s2, _mm512_loadu_si512 (src + 128));
      p3 = _mm512_xor_si512 (s3, _mm512_loadu_si512 (src + 192));
      _mm512_storeu_si512 (dst, p0);
      _mm512_storeu_si512 (dst + 64, p1);
      _mm512_storeu_si512 (dst + 128, p2);
      _mm512_storeu_si512 (dst + 192, p3);
      ctr = ctr_add512 (ctr, 16);
    }
    x = ghash16_vec (k0, k1, k2, k3, x, p0, p1, p2, p3);
  }
  if (n > 0) {
    ctr_upto16 (ks, rounds, ctr, src, dst, n);
    x = ghash_upto16 (tab, x, dst, n);
  }
  return x;
}

static inline AVX512 void load_keys512 (aes_keys512 *ks, const uint8_t *rk, int rounds) {
  for (int i = 0; i <= rounds; i++)
    ks->k[i] = _mm512_broadcast_i32x4 (_mm_loadu_si128 ((const __m128i *) rk + i));
}

static inline AVX512 __m128i aes1_512 (const aes_keys512 *ks, int rounds, __m128i b) {
  b = xor (b, _mm512_castsi512_si128 (ks->k[0]));
  for (int i = 1; i < rounds; i++)
    b = _mm_aesenc_si128 (b, _mm512_castsi512_si128 (ks->k[i]));
  return _mm_aesenclast_si128 (b, _mm512_castsi512_si128 (ks->k[rounds]));
}

static inline AVX512 __attribute__ ((always_inline)) void
gcm_enc512_r (const uint8_t *rk, int rounds, const uint8_t *tab8, const uint8_t *iv, size_t ivlen,
              const uint8_t *ad, size_t alen, const uint8_t *src, uint8_t *dst, uint8_t *tag, size_t n,
              int trailer) {
  const __m128i *tab = (const __m128i *) tab8;
  aes_keys512 ks;
  uint8_t j0b[16];
  load_keys512 (&ks, rk, rounds);
  load_j0 (j0b, iv, ivlen);
  __m128i j0 = _mm_loadu_si128 ((const __m128i *) j0b);
  __m128i ctr = ctr_add (bswap128 (j0), 1);
  __m128i x = ghash512 (tab, _mm_setzero_si128 (), ad, alen);
  if (trailer < 0)
    x = ctr_ghash512 (&ks, rounds, tab, x, ctr_init512 (ctr), src, dst, n);
  else {
    size_t m = n & ~(size_t) 15, t = n - m;
    uint8_t b[16];
    x = ctr_ghash512 (&ks, rounds, tab, x, ctr_init512 (ctr), src, dst, m);
    memcpy (b, src + m, t);
    b[t] = (uint8_t) trailer;
    ctr_upto16 (&ks, rounds, ctr_init512 (ctr_add (ctr, (int) (m / 16))), b, dst + m, t + 1);
    x = ghash_upto16 (tab, x, dst + m, t + 1);
    wipe (b, sizeof b);
    n++;
  }
  x = ghash_lengths (tab, x, alen, n);
  _mm_storeu_si128 ((__m128i *) tag, xor (aes1_512 (&ks, rounds, j0), bswap128 (x)));
  wipe (&ks, sizeof ks);
}

static inline AVX512 __attribute__ ((always_inline)) int
gcm_dec512_r (const uint8_t *rk, int rounds, const uint8_t *tab8, const uint8_t *iv, size_t ivlen,
              const uint8_t *ad, size_t alen, const uint8_t *src, const uint8_t *tag, uint8_t *dst, size_t n) {
  const __m128i *tab = (const __m128i *) tab8;
  aes_keys512 ks;
  uint8_t j0b[16];
  load_keys512 (&ks, rk, rounds);
  load_j0 (j0b, iv, ivlen);
  __m128i j0 = _mm_loadu_si128 ((const __m128i *) j0b);
  __m128i x = ghash512 (tab, _mm_setzero_si128 (), ad, alen);
  x = ghash512 (tab, x, src, n);
  x = ghash_lengths (tab, x, alen, n);
  __m128i t = xor (aes1_512 (&ks, rounds, j0), bswap128 (x));
  int ok = !tag_differs (t, _mm_loadu_si128 ((const __m128i *) tag));
  if (ok) ctr512 (&ks, rounds, ctr_init512 (ctr_add (bswap128 (j0), 1)), src, dst, n);
  wipe (&ks, sizeof ks);
  return ok;
}

#define ENC512(rk, tab, iv, ivlen, ad, alen, src, dst, tag, n, trailer, rounds) \
  gcm_enc512_r (rk, rounds, tab, iv, ivlen, ad, alen, src, dst, tag, n, trailer)
#define DEC512(r, rk, tab, iv, ivlen, ad, alen, src, tag, dst, n, rounds) \
  r = gcm_dec512_r (rk, rounds, tab, iv, ivlen, ad, alen, src, tag, dst, n)

static AVX512 void gcm_enc512 (const uint8_t *rk, int rounds, const uint8_t *tab, const uint8_t *iv, size_t ivlen,
                               const uint8_t *ad, size_t alen, const uint8_t *src, uint8_t *dst, uint8_t *tag, size_t n,
                               int trailer) {
  GCM_ROUNDS_SWITCH (ENC512, rounds, rk, tab, iv, ivlen, ad, alen, src, dst, tag, n, trailer)
}

static AVX512 int gcm_dec512 (const uint8_t *rk, int rounds, const uint8_t *tab, const uint8_t *iv, size_t ivlen,
                              const uint8_t *ad, size_t alen, const uint8_t *src, const uint8_t *tag, uint8_t *dst, size_t n) {
  int r;
  GCM_ROUNDS_SWITCH (DEC512, rounds, r, rk, tab, iv, ivlen, ad, alen, src, tag, dst, n)
  return r;
}
#endif /* __x86_64__ && __GNUC__ */

static int gcm_impl (void) {
#if defined (ARM64_CRYPTO)
  return arm64_crypto;
#else
  int impl = ache_mc_detected_cpu_features.gcm;
#if !defined (GCM_AVX512_ENABLED)
  if (impl > 1) impl = 1;
#endif
  return impl;
#endif
}

#else /* GCM_ENABLED */

static int gcm_impl (void) { return 0; }

#endif

CAMLprim value ache_mc_gcm_impl (__unit ()) {
  return Val_int (gcm_impl ());
}

CAMLprim value ache_mc_gcm_tab_size (__unit ()) {
  return Val_int (GCM_TAB_ENTRIES * 16);
}

CAMLprim value ache_mc_gcm_init (value h, value tab) {
#if defined (GCM_ENABLED)
  if (gcm_impl () > 0) gcm_init (_st_uint8 (h), _bp_uint8 (tab));
#else
  (void) h; (void) tab;
#endif
  return Val_unit;
}

CAMLprim value
ache_mc_gcm_enc (value rk, value rounds, value tab, value iv, value ad,
                 value src, value src_off, value dst, value dst_off, value tag_off, value len,
                 value trailer) {
#if defined (GCM_ENABLED)
#if defined (GCM_AVX512_ENABLED)
  if (gcm_impl () == 2) {
    gcm_enc512 (_st_uint8 (rk), Int_val (rounds), _st_uint8 (tab),
                _st_uint8 (iv), caml_string_length (iv),
                _st_uint8 (ad), caml_string_length (ad),
                _st_uint8_off (src, src_off), _bp_uint8_off (dst, dst_off),
                _bp_uint8_off (dst, tag_off), Long_val (len), Int_val (trailer));
    return Val_unit;
  }
#endif
  gcm_enc128 (_st_uint8 (rk), Int_val (rounds), _st_uint8 (tab),
              _st_uint8 (iv), caml_string_length (iv),
              _st_uint8 (ad), caml_string_length (ad),
              _st_uint8_off (src, src_off), _bp_uint8_off (dst, dst_off),
              _bp_uint8_off (dst, tag_off), Long_val (len), Int_val (trailer));
#else
  (void) rk; (void) rounds; (void) tab; (void) iv; (void) ad; (void) src;
  (void) src_off; (void) dst; (void) dst_off; (void) tag_off; (void) len; (void) trailer;
#endif
  return Val_unit;
}

CAMLprim value
ache_mc_gcm_dec (value rk, value rounds, value tab, value iv, value ad,
                 value src, value src_off, value tag_off, value dst, value dst_off, value len) {
  int ok = 0;
#if defined (GCM_ENABLED)
#if defined (GCM_AVX512_ENABLED)
  if (gcm_impl () == 2) {
    ok = gcm_dec512 (_st_uint8 (rk), Int_val (rounds), _st_uint8 (tab),
                     _st_uint8 (iv), caml_string_length (iv),
                     _st_uint8 (ad), caml_string_length (ad),
                     _st_uint8_off (src, src_off), _st_uint8_off (src, tag_off),
                     _bp_uint8_off (dst, dst_off), Long_val (len));
    return Val_bool (ok);
  }
#endif
  ok = gcm_dec128 (_st_uint8 (rk), Int_val (rounds), _st_uint8 (tab),
                   _st_uint8 (iv), caml_string_length (iv),
                   _st_uint8 (ad), caml_string_length (ad),
                   _st_uint8_off (src, src_off), _st_uint8_off (src, tag_off),
                   _bp_uint8_off (dst, dst_off), Long_val (len));
#else
  (void) rk; (void) rounds; (void) tab; (void) iv; (void) ad; (void) src;
  (void) src_off; (void) tag_off; (void) dst; (void) dst_off; (void) len;
#endif
  return Val_bool (ok);
}

CAMLprim value ache_mc_gcm_enc_bc (value *v, int __unused (c)) {
  return ache_mc_gcm_enc (v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10], v[11]);
}

CAMLprim value ache_mc_gcm_dec_bc (value *v, int __unused (c)) {
  return ache_mc_gcm_dec (v[0], v[1], v[2], v[3], v[4], v[5], v[6], v[7], v[8], v[9], v[10]);
}
