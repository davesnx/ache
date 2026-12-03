/* SHA-256 block function: portable C, and the x86-64 SHA extensions.
 *
 * The state is eight native-endian 32-bit words (a, ..., h). Each call
 * processes [blocks] whole 64-byte blocks; padding is done by the caller.
 *
 * References:
 * - FIPS 180-4, Secure Hash Standard, section 6.2.
 * - Intel SHA Extensions, New Instructions Supporting the Secure Hash
 *   Algorithm on Intel Architecture Processors (2013).
 */

#include "mirage_crypto.h"

static const uint32_t K256[64] = {
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2
};

static inline uint32_t load_be32 (const uint8_t *p) {
  return ((uint32_t) p[0] << 24) | ((uint32_t) p[1] << 16)
    | ((uint32_t) p[2] << 8) | (uint32_t) p[3];
}

#define CH(x, y, z) (((x) & ((y) ^ (z))) ^ (z))
#define MAJ(x, y, z) (((x) & (y)) | ((z) & ((x) | (y))))
#define SIG0(x) (ror32 (x, 2) ^ ror32 (x, 13) ^ ror32 (x, 22))
#define SIG1(x) (ror32 (x, 6) ^ ror32 (x, 11) ^ ror32 (x, 25))
#define sig0(x) (ror32 (x, 7) ^ ror32 (x, 18) ^ ((x) >> 3))
#define sig1(x) (ror32 (x, 17) ^ ror32 (x, 19) ^ ((x) >> 10))

#define ROUND(a, b, c, d, e, f, g, h, i) do { \
    uint32_t t1 = h + SIG1 (e) + CH (e, f, g) + K256[i] + w[i]; \
    d += t1; \
    h = t1 + SIG0 (a) + MAJ (a, b, c); \
  } while (0)

static void sha256_generic (uint32_t *st, const uint8_t *p, size_t blocks) {
  uint32_t w[64];
  for (; blocks --; p += 64) {
    for (int i = 0; i < 16; i ++) w[i] = load_be32 (p + 4 * i);
    for (int i = 16; i < 64; i ++)
      w[i] = sig1 (w[i - 2]) + w[i - 7] + sig0 (w[i - 15]) + w[i - 16];
    uint32_t a = st[0], b = st[1], c = st[2], d = st[3],
             e = st[4], f = st[5], g = st[6], h = st[7];
    for (int i = 0; i < 64; i += 8) {
      ROUND (a, b, c, d, e, f, g, h, i);
      ROUND (h, a, b, c, d, e, f, g, i + 1);
      ROUND (g, h, a, b, c, d, e, f, i + 2);
      ROUND (f, g, h, a, b, c, d, e, i + 3);
      ROUND (e, f, g, h, a, b, c, d, i + 4);
      ROUND (d, e, f, g, h, a, b, c, i + 5);
      ROUND (c, d, e, f, g, h, a, b, i + 6);
      ROUND (b, c, d, e, f, g, h, a, i + 7);
    }
    st[0] += a; st[1] += b; st[2] += c; st[3] += d;
    st[4] += e; st[5] += f; st[6] += g; st[7] += h;
  }
}

#if defined (__mc_ACCELERATE__) && defined (__x86_64__)

#define SHANI __attribute__ ((target ("sha,sse4.1,ssse3")))

static SHANI void sha256_shani (uint32_t *st, const uint8_t *p, size_t blocks) {
  const __m128i bswap = _mm_set_epi64x (0x0c0d0e0f08090a0bULL, 0x0405060700010203ULL);
  __m128i tmp = _mm_loadu_si128 ((const __m128i *) st);
  __m128i s1 = _mm_loadu_si128 ((const __m128i *) (st + 4));
  tmp = _mm_shuffle_epi32 (tmp, 0xb1);
  s1 = _mm_shuffle_epi32 (s1, 0x1b);
  __m128i s0 = _mm_alignr_epi8 (tmp, s1, 8);
  s1 = _mm_blend_epi16 (s1, tmp, 0xf0);

  for (; blocks --; p += 64) {
    __m128i abef = s0, cdgh = s1, w[4], m;
    for (int g = 0; g < 16; g ++) {
      if (g < 4)
        w[g] = _mm_shuffle_epi8 (_mm_loadu_si128 ((const __m128i *) (p + 16 * g)), bswap);
      m = _mm_add_epi32 (w[g & 3], _mm_loadu_si128 ((const __m128i *) (K256 + 4 * g)));
      s1 = _mm_sha256rnds2_epu32 (s1, s0, m);
      if (g >= 3 && g < 15) {
        __m128i n = _mm_add_epi32 (w[(g + 1) & 3], _mm_alignr_epi8 (w[g & 3], w[(g + 3) & 3], 4));
        w[(g + 1) & 3] = _mm_sha256msg2_epu32 (n, w[g & 3]);
      }
      m = _mm_shuffle_epi32 (m, 0x0e);
      s0 = _mm_sha256rnds2_epu32 (s0, s1, m);
      if (g >= 1 && g < 13)
        w[(g + 3) & 3] = _mm_sha256msg1_epu32 (w[(g + 3) & 3], w[g & 3]);
    }
    s0 = _mm_add_epi32 (s0, abef);
    s1 = _mm_add_epi32 (s1, cdgh);
  }

  tmp = _mm_shuffle_epi32 (s0, 0x1b);
  s1 = _mm_shuffle_epi32 (s1, 0xb1);
  s0 = _mm_blend_epi16 (tmp, s1, 0xf0);
  s1 = _mm_alignr_epi8 (s1, tmp, 8);
  _mm_storeu_si128 ((__m128i *) st, s0);
  _mm_storeu_si128 ((__m128i *) (st + 4), s1);
}

static int sha256_impl (void) { return ache_mc_detected_cpu_features.sha; }

#else

static int sha256_impl (void) { return 0; }

#endif

CAMLprim value ache_mc_sha256_impl (__unit ()) {
  return Val_int (sha256_impl ());
}

CAMLprim value
ache_mc_sha256_compress (value st, value src, value off, value blocks) {
  uint32_t *s = (uint32_t *) Bytes_val (st);
#if defined (__mc_ACCELERATE__) && defined (__x86_64__)
  if (sha256_impl ()) {
    sha256_shani (s, _st_uint8_off (src, off), Long_val (blocks));
    return Val_unit;
  }
#endif
  sha256_generic (s, _st_uint8_off (src, off), Long_val (blocks));
  return Val_unit;
}
