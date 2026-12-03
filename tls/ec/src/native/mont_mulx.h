#if defined(__x86_64__) && defined(__GNUC__) && !defined(_MSC_VER)
#define HAVE_MONT_MULX 1

#include "ec_cpu.h"

#include <immintrin.h>

/* Montgomery multiplication r = a * b / 2^256 mod m for a 4-limb odd modulus
   m < 2^256 with m_inv = -m^-1 mod 2^64, for a, b < m. Interleaved
   word-by-word reduction; the result is below 2m before the last step, which
   subtracts m and keeps the difference by a mask, so r < m, the same value as
   fiat-crypto's mul. Constant time: fixed loop counts and no branch or memory
   index depends on a or b. */
__attribute__((target("bmi2"), always_inline)) static inline void
mont_mul_mulx(uint64_t r[4], const uint64_t a[4], const uint64_t b[4],
             const uint64_t m[4], uint64_t m_inv)
{
	unsigned long long t0 = 0, t1 = 0, t2 = 0, t3 = 0, t4 = 0, t5;
	unsigned long long l0, l1, l2, l3, h0, h1, h2, h3, q;
	unsigned char c;
	for (int i = 0; i < 4; i++) {
		l0 = _mulx_u64(a[0], b[i], &h0);
		l1 = _mulx_u64(a[1], b[i], &h1);
		l2 = _mulx_u64(a[2], b[i], &h2);
		l3 = _mulx_u64(a[3], b[i], &h3);
		c = _addcarry_u64(0, t0, l0, &t0);
		c = _addcarry_u64(c, t1, l1, &t1);
		c = _addcarry_u64(c, t2, l2, &t2);
		c = _addcarry_u64(c, t3, l3, &t3);
		c = _addcarry_u64(c, t4, 0, &t4);
		t5 = c;
		c = _addcarry_u64(0, t1, h0, &t1);
		c = _addcarry_u64(c, t2, h1, &t2);
		c = _addcarry_u64(c, t3, h2, &t3);
		c = _addcarry_u64(c, t4, h3, &t4);
		t5 += c;

		q = t0 * m_inv;
		l0 = _mulx_u64(q, m[0], &h0);
		l1 = _mulx_u64(q, m[1], &h1);
		l2 = _mulx_u64(q, m[2], &h2);
		l3 = _mulx_u64(q, m[3], &h3);
		c = _addcarry_u64(0, t0, l0, &t0);
		c = _addcarry_u64(c, t1, l1, &t1);
		c = _addcarry_u64(c, t2, l2, &t2);
		c = _addcarry_u64(c, t3, l3, &t3);
		c = _addcarry_u64(c, t4, 0, &t4);
		t5 += c;
		c = _addcarry_u64(0, t1, h0, &t1);
		c = _addcarry_u64(c, t2, h1, &t2);
		c = _addcarry_u64(c, t3, h2, &t3);
		c = _addcarry_u64(c, t4, h3, &t4);
		t5 += c;

		t0 = t1;
		t1 = t2;
		t2 = t3;
		t3 = t4;
		t4 = t5;
	}
	unsigned long long s0, s1, s2, s3, s4;
	c = _subborrow_u64(0, t0, m[0], &s0);
	c = _subborrow_u64(c, t1, m[1], &s1);
	c = _subborrow_u64(c, t2, m[2], &s2);
	c = _subborrow_u64(c, t3, m[3], &s3);
	c = _subborrow_u64(c, t4, 0, &s4);
	unsigned long long keep = 0 - (unsigned long long)c;
	r[0] = (t0 & keep) | (s0 & ~keep);
	r[1] = (t1 & keep) | (s1 & ~keep);
	r[2] = (t2 & keep) | (s2 & ~keep);
	r[3] = (t3 & keep) | (s3 & ~keep);
}
#endif
