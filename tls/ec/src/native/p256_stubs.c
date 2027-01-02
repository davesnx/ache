#include "mirage_crypto.h"

#if !defined(ARCH_64BIT) || defined(_MSC_VER)
#error "ache-tls needs a 64-bit, non-MSVC C compiler"
#endif

#include "p256_64.h"
#define LIMBS 4
#define WORD uint64_t
#define WORDSIZE 64
#include "p256_tables_64.h"
#define HAVE_SIGNED_WINDOWS 1

#include "mont_mulx.h"
#if defined(HAVE_MONT_MULX) && LIMBS == 4
static const uint64_t p256_modulus[4] = {
	UINT64_C(0xffffffffffffffff), UINT64_C(0x00000000ffffffff),
	UINT64_C(0x0000000000000000), UINT64_C(0xffffffff00000001)};

__attribute__((target("bmi2"))) static void
p256_mul_mulx(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	mont_mul_mulx(out, a, b, p256_modulus, 1);
}

/* The functions below take a, b < p and return the same values as fiat's,
   below p. They are constant time: no branch or memory index depends on a or
   b.

   REDUCE is one step of the Montgomery reduction, (t + t0 * p) / 2^64, for
   -p^-1 mod 2^64 = 1. As p = 2^256 - 2^224 + 2^192 + 2^96 - 1, it drops t0 and
   adds t0 * 2^32 at limb 1 and t0 * p[3] at limb 3. It leaves a carry, and
   the high half of t0 * p[3] in hi. */
#define REDUCE(t0, t1, t2, t3, lo, hi) \
	"movq " t0 ", %%rdx\n\t" \
	"movq " t0 ", " lo "\n\t" \
	"shlq $32, " lo "\n\t" \
	"shrq $32, " t0 "\n\t" \
	"addq " lo ", " t1 "\n\t" \
	"adcq " t0 ", " t2 "\n\t" \
	"mulxq %[p3], " lo ", " hi "\n\t" \
	"adcq " lo ", " t3 "\n\t"

/* out = t mod p for t = (t3, t2, t1, t0) + t4 * 2^256 < 2p. Uses rax, rcx, rdx
   and rsi. */
#define FINAL(t0, t1, t2, t3, t4) \
	"movq " t0 ", %%rax\n\t" \
	"movq " t1 ", %%rcx\n\t" \
	"movq " t2 ", %%rdx\n\t" \
	"movq " t3 ", %%rsi\n\t" \
	"subq $-1, " t0 "\n\t" \
	"sbbq %[p1], " t1 "\n\t" \
	"sbbq $0, " t2 "\n\t" \
	"sbbq %[p3], " t3 "\n\t" \
	"sbbq $0, " t4 "\n\t" \
	"cmovcq %%rax, " t0 "\n\t" \
	"cmovcq %%rcx, " t1 "\n\t" \
	"cmovcq %%rdx, " t2 "\n\t" \
	"cmovcq %%rsi, " t3 "\n\t" \
	"movq " t0 ", (%[out])\n\t" \
	"movq " t1 ", 8(%[out])\n\t" \
	"movq " t2 ", 16(%[out])\n\t" \
	"movq " t3 ", 24(%[out])\n\t"

#define MODULUS [p1] "m" (p256_modulus[1]), [p3] "m" (p256_modulus[3])

/* (t5, ..., t0) = (t4, ..., t0) + a * b[i / 8], then a REDUCE step. */
#define MUL_ROW(i, t0, t1, t2, t3, t4, t5) \
	"movq " i "(%[b]), %%rdx\n\t" \
	"xorl %k[z], %k[z]\n\t" \
	"movq %[z], " t5 "\n\t" \
	"mulxq (%%rsi), %%rax, %%rcx\n\t" \
	"adcxq %%rax, " t0 "\n\t" \
	"adoxq %%rcx, " t1 "\n\t" \
	"mulxq 8(%%rsi), %%rax, %%rcx\n\t" \
	"adcxq %%rax, " t1 "\n\t" \
	"adoxq %%rcx, " t2 "\n\t" \
	"mulxq 16(%%rsi), %%rax, %%rcx\n\t" \
	"adcxq %%rax, " t2 "\n\t" \
	"adoxq %%rcx, " t3 "\n\t" \
	"mulxq 24(%%rsi), %%rax, %%rcx\n\t" \
	"adcxq %%rax, " t3 "\n\t" \
	"adoxq %%rcx, " t4 "\n\t" \
	"adcxq %[z], " t4 "\n\t" \
	"adoxq %[z], " t5 "\n\t" \
	"adcxq %[z], " t5 "\n\t" \
	REDUCE(t0, t1, t2, t3, "%%rax", "%%rcx") \
	"adcq %%rcx, " t4 "\n\t" \
	"adcq $0, " t5 "\n\t"

static void p256_mul_adx(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	uint64_t z;
	__asm__ __volatile__ (
		"xorl %%r8d, %%r8d\n\t"
		"xorl %%r9d, %%r9d\n\t"
		"xorl %%r10d, %%r10d\n\t"
		"xorl %%r11d, %%r11d\n\t"
		"xorl %%r12d, %%r12d\n\t"
		MUL_ROW("0", "%%r8", "%%r9", "%%r10", "%%r11", "%%r12", "%%r13")
		MUL_ROW("8", "%%r9", "%%r10", "%%r11", "%%r12", "%%r13", "%%r8")
		MUL_ROW("16", "%%r10", "%%r11", "%%r12", "%%r13", "%%r8", "%%r9")
		MUL_ROW("24", "%%r11", "%%r12", "%%r13", "%%r8", "%%r9", "%%r10")
		FINAL("%%r12", "%%r13", "%%r8", "%%r9", "%%r10")
		: [z] "=&r" (z), "+&S" (a)
		: [out] "r" (out), [b] "r" (b), MODULUS
		: "rax", "rcx", "rdx", "r8", "r9", "r10", "r11", "r12", "r13", "cc",
		  "memory");
}

static void p256_square_adx(uint64_t out[4], const uint64_t a[4])
{
	__asm__ __volatile__ (
		/* (r14, ..., r9): the products of different limbs, once. */
		"movq (%%rsi), %%rdx\n\t"
		"xorl %%r13d, %%r13d\n\t"
		"mulxq 8(%%rsi), %%r9, %%r10\n\t"
		"mulxq 16(%%rsi), %%rax, %%r11\n\t"
		"adcxq %%rax, %%r10\n\t"
		"mulxq 24(%%rsi), %%rax, %%r12\n\t"
		"adcxq %%rax, %%r11\n\t"
		"adcxq %%r13, %%r12\n\t"
		"movq 8(%%rsi), %%rdx\n\t"
		"mulxq 16(%%rsi), %%rax, %%rcx\n\t"
		"adcxq %%rax, %%r11\n\t"
		"adoxq %%rcx, %%r12\n\t"
		"mulxq 24(%%rsi), %%rax, %%rcx\n\t"
		"adcxq %%rax, %%r12\n\t"
		"adoxq %%rcx, %%r13\n\t"
		"movq 16(%%rsi), %%rdx\n\t"
		"mulxq 24(%%rsi), %%rax, %%r14\n\t"
		"adcxq %%rax, %%r13\n\t"
		"movl $0, %%eax\n\t"
		"adoxq %%rax, %%r14\n\t"
		"adcxq %%rax, %%r14\n\t"
		/* (r15, ..., r8): twice, plus the squares. */
		"xorl %%r15d, %%r15d\n\t"
		"movq (%%rsi), %%rdx\n\t"
		"mulxq %%rdx, %%r8, %%rcx\n\t"
		"adcxq %%r9, %%r9\n\t"
		"adoxq %%rcx, %%r9\n\t"
		"movq 8(%%rsi), %%rdx\n\t"
		"mulxq %%rdx, %%rax, %%rcx\n\t"
		"adcxq %%r10, %%r10\n\t"
		"adoxq %%rax, %%r10\n\t"
		"adcxq %%r11, %%r11\n\t"
		"adoxq %%rcx, %%r11\n\t"
		"movq 16(%%rsi), %%rdx\n\t"
		"mulxq %%rdx, %%rax, %%rcx\n\t"
		"adcxq %%r12, %%r12\n\t"
		"adoxq %%rax, %%r12\n\t"
		"adcxq %%r13, %%r13\n\t"
		"adoxq %%rcx, %%r13\n\t"
		"movq 24(%%rsi), %%rdx\n\t"
		"mulxq %%rdx, %%rax, %%rcx\n\t"
		"adcxq %%r14, %%r14\n\t"
		"adoxq %%rax, %%r14\n\t"
		"adcxq %%r15, %%r15\n\t"
		"adoxq %%rcx, %%r15\n\t"
		/* Reduces the low half to at most p, then adds the high half. */
		REDUCE("%%r8", "%%r9", "%%r10", "%%r11", "%%rax", "%%r8")
		"adcq $0, %%r8\n\t"
		REDUCE("%%r9", "%%r10", "%%r11", "%%r8", "%%rax", "%%r9")
		"adcq $0, %%r9\n\t"
		REDUCE("%%r10", "%%r11", "%%r8", "%%r9", "%%rax", "%%r10")
		"adcq $0, %%r10\n\t"
		REDUCE("%%r11", "%%r8", "%%r9", "%%r10", "%%rax", "%%r11")
		"adcq $0, %%r11\n\t"
		"xorl %%eax, %%eax\n\t"
		"addq %%r12, %%r8\n\t"
		"adcq %%r13, %%r9\n\t"
		"adcq %%r14, %%r10\n\t"
		"adcq %%r15, %%r11\n\t"
		"adcq $0, %%rax\n\t"
		"movq %%rax, %%r12\n\t"
		FINAL("%%r8", "%%r9", "%%r10", "%%r11", "%%r12")
		: "+&S" (a)
		: [out] "r" (out), MODULUS
		: "rax", "rcx", "rdx", "r8", "r9", "r10", "r11", "r12", "r13", "r14",
		  "r15", "cc", "memory");
}

static inline void p256_add_x86(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	uint64_t t0 = a[0], t1 = a[1], t2 = a[2], t3 = a[3], t4 = 0;
	uint64_t s0, s1, s2, s3;
	__asm__ (
		"addq (%[b]), %[t0]\n\t"
		"adcq 8(%[b]), %[t1]\n\t"
		"adcq 16(%[b]), %[t2]\n\t"
		"adcq 24(%[b]), %[t3]\n\t"
		"adcq $0, %[t4]\n\t"
		"movq %[t0], %[s0]\n\t"
		"movq %[t1], %[s1]\n\t"
		"movq %[t2], %[s2]\n\t"
		"movq %[t3], %[s3]\n\t"
		"subq $-1, %[t0]\n\t"
		"sbbq %[p1], %[t1]\n\t"
		"sbbq $0, %[t2]\n\t"
		"sbbq %[p3], %[t3]\n\t"
		"sbbq $0, %[t4]\n\t"
		"cmovcq %[s0], %[t0]\n\t"
		"cmovcq %[s1], %[t1]\n\t"
		"cmovcq %[s2], %[t2]\n\t"
		"cmovcq %[s3], %[t3]\n\t"
		: [t0] "+&r" (t0), [t1] "+&r" (t1), [t2] "+&r" (t2), [t3] "+&r" (t3),
		  [t4] "+&r" (t4), [s0] "=&r" (s0), [s1] "=&r" (s1), [s2] "=&r" (s2),
		  [s3] "=&r" (s3)
		: [b] "r" (b), "m" (*(const uint64_t (*)[4])b), MODULUS
		: "cc");
	out[0] = t0;
	out[1] = t1;
	out[2] = t2;
	out[3] = t3;
}

static inline void p256_sub_x86(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	uint64_t t0 = a[0], t1 = a[1], t2 = a[2], t3 = a[3], mask, m1, m3;
	__asm__ (
		"subq (%[b]), %[t0]\n\t"
		"sbbq 8(%[b]), %[t1]\n\t"
		"sbbq 16(%[b]), %[t2]\n\t"
		"sbbq 24(%[b]), %[t3]\n\t"
		"sbbq %[mask], %[mask]\n\t"
		"movq %[p1], %[m1]\n\t"
		"movq %[p3], %[m3]\n\t"
		"andq %[mask], %[m1]\n\t"
		"andq %[mask], %[m3]\n\t"
		"addq %[mask], %[t0]\n\t"
		"adcq %[m1], %[t1]\n\t"
		"adcq $0, %[t2]\n\t"
		"adcq %[m3], %[t3]\n\t"
		: [t0] "+&r" (t0), [t1] "+&r" (t1), [t2] "+&r" (t2), [t3] "+&r" (t3),
		  [mask] "=&r" (mask), [m1] "=&r" (m1), [m3] "=&r" (m3)
		: [b] "r" (b), "m" (*(const uint64_t (*)[4])b), MODULUS
		: "cc");
	out[0] = t0;
	out[1] = t1;
	out[2] = t2;
	out[3] = t3;
}

static void p256_mul(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	if (ec_cpu & EC_CPU_ADX)
		p256_mul_adx(out, a, b);
	else if (ec_cpu & EC_CPU_MULX)
		p256_mul_mulx(out, a, b);
	else
		fiat_p256_mul(out, a, b);
}

static void p256_square(uint64_t out[4], const uint64_t a[4])
{
	if (ec_cpu & EC_CPU_ADX)
		p256_square_adx(out, a);
	else if (ec_cpu & EC_CPU_MULX)
		p256_mul_mulx(out, a, a);
	else
		fiat_p256_square(out, a);
}

static inline void p256_add(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	if (ec_cpu)
		p256_add_x86(out, a, b);
	else
		fiat_p256_add(out, a, b);
}

static inline void p256_sub(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	if (ec_cpu)
		p256_sub_x86(out, a, b);
	else
		fiat_p256_sub(out, a, b);
}

#define fiat_p256_mul p256_mul
#define fiat_p256_add p256_add
#define fiat_p256_sub p256_sub
#define fiat_p256_square p256_square
#endif

#define CURVE_DESCRIPTION fiat_p256

#include "point_operations.h"
#include "modinv64.h"

/* [kG] for a 32-byte little-endian k below the order, in constant time: k is the
   sum of d_i * 2^(6i) with d_i from -31 to 32, and the table has the affine
   points d * 2^(6i) * G. The sum of the first i terms is below 2^(6i) in
   absolute value, so |point_add| does not meet two equal points. */
static void scalar_mult_base_signed(fe x, fe y, fe z, const uint8_t *k)
{
	fe p[3] = {{0}}, one, zero = {0};
	WORD carry = 0;
	fe_one(one);
	fe_copy(p[0], one);
	fe_copy(p[1], one);
	for (int i = 0; i < 43; i++) {
		const int bit = 6 * i, byte = bit >> 3;
		WORD w = k[byte] | (WORD)(byte < 31 ? k[byte + 1] : 0) << 8;
		w = ((w >> (bit & 7)) & 63) + carry;
		/* All ones for w > 32, where the digit is w - 64. */
		const WORD negative = modinv_barrier(-((32 - w) >> 63));
		carry = negative & 1;
		w = (w & ~negative) | ((64 - w) & negative);
		fe q[2] = {{0}}, minus;
		for (WORD j = 1; j <= 32; j++) {
			const WORD mask = modinv_barrier(-(((j ^ w) - 1) >> 63));
			for (int l = 0; l < LIMBS; l++) {
				q[0][l] |= mask & generator_signed_windows[i][j - 1][0][l];
				q[1][l] |= mask & generator_signed_windows[i][j - 1][1][l];
			}
		}
		fe_sub(minus, zero, q[1]);
		fe_cmovznz(q[1], negative, q[1], minus);
		/* The point at infinity, z = 0, for the digit 0. */
		fe q_z;
		fe_cmovznz(q_z, w, zero, one);
		point_add(p[0], p[1], p[2], p[0], p[1], p[2], 1, q[0], q[1], q_z);
	}
	fe_copy(x, p[0]);
	fe_copy(y, p[1]);
	fe_copy(z, p[2]);
}


static const modinv_modulus p256_modinv = {{{
	INT64_C(0x3fffffffffffffff),
	INT64_C(0x3ffffffff),
	INT64_C(0x0),
	INT64_C(0x3fffffc000000040),
	INT64_C(0xff)}},
	UINT64_C(0x3fffffffffffffff)};

/* x^-1 * R mod p. */
static void inversion(WORD out[LIMBS], const WORD in[LIMBS])
{
	modinv(out, in, &p256_modinv);
	fiat_p256_to_montgomery(out, out);
}

#include <caml/memory.h>

CAMLprim value ache_mc_ec_impl(value unit)
{
	(void)unit;
#if defined(HAVE_MONT_MULX) && defined(HAVE_CURVE25519_ADX)
	return Val_int(ec_cpu);
#elif defined(HAVE_MONT_MULX)
	return Val_int(ec_cpu & EC_CPU_MULX);
#else
	return Val_int(0);
#endif
}

CAMLprim value ache_mc_p256_sub(value out, value a, value b)
{
	CAMLparam3(out, a, b);
	fiat_p256_sub((WORD*)Bytes_val(out), (const WORD*)String_val(a), (const WORD*)String_val(b));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_add(value out, value a, value b)
{
	CAMLparam3(out, a, b);
	fiat_p256_add((WORD*)Bytes_val(out), (const WORD*)String_val(a), (const WORD*)String_val(b));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_mul(value out, value a, value b)
{
	CAMLparam3(out, a, b);
	fiat_p256_mul((WORD*)Bytes_val(out), (const WORD*)String_val(a), (const WORD*)String_val(b));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_from_bytes(value out, value in)
{
	CAMLparam2(out, in);
	fiat_p256_from_bytes((WORD*)Bytes_val(out), _st_uint8(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_to_bytes(value out, value in)
{
	CAMLparam2(out, in);
	fiat_p256_to_bytes(Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_sqr(value out, value in)
{
	CAMLparam2(out, in);
	fiat_p256_square((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_from_montgomery(value out, value in)
{
	CAMLparam2(out, in);
	fiat_p256_from_montgomery((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_to_montgomery(value out, value in)
{
	CAMLparam2(out, in);
	fiat_p256_to_montgomery((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_nz(value x)
{
	CAMLparam1(x);
	CAMLreturn(Val_bool(fe_nz((const WORD*)String_val(x))));
}

CAMLprim value ache_mc_p256_set_one(value x)
{
	CAMLparam1(x);
        fiat_p256_set_one((WORD*)Bytes_val(x));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_inv(value out, value in)
{
	CAMLparam2(out, in);
	inversion((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_point_double(value out, value in)
{
	CAMLparam2(out, in);
	point_double(
		(WORD*)Bytes_val(Field(out, 0)),
		(WORD*)Bytes_val(Field(out, 1)),
		(WORD*)Bytes_val(Field(out, 2)),
		(const WORD*)String_val(Field(in, 0)),
		(const WORD*)String_val(Field(in, 1)),
		(const WORD*)String_val(Field(in, 2))
	);
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_point_add(value out, value p, value q)
{
	CAMLparam3(out, p, q);
	point_add(
		(WORD*)Bytes_val(Field(out, 0)),
		(WORD*)Bytes_val(Field(out, 1)),
		(WORD*)Bytes_val(Field(out, 2)),
		(const WORD*)String_val(Field(p, 0)),
		(const WORD*)String_val(Field(p, 1)),
		(const WORD*)String_val(Field(p, 2)),
		0,
		(const WORD*)String_val(Field(q, 0)),
		(const WORD*)String_val(Field(q, 1)),
		(const WORD*)String_val(Field(q, 2))
	);
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_select(value out, value bit, value t, value f)
{
	CAMLparam4(out, bit, t, f);
	fe_cmovznz(
		(WORD*)Bytes_val(out),
		Bool_val(bit),
		(const WORD*)String_val(f),
		(const WORD*)String_val(t)
	);
	CAMLreturn(Val_unit);
}


CAMLprim value ache_mc_p256_scalar_mult_base(value out, value s)
{
	CAMLparam2(out, s);
	scalar_mult_base_signed(
		(WORD*)Bytes_val(Field(out, 0)),
		(WORD*)Bytes_val(Field(out, 1)),
		(WORD*)Bytes_val(Field(out, 2)),
		_st_uint8(s)
	);
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_p256_double_scalar_mult_vartime(value out, value a, value q, value b)
{
	CAMLparam4(out, a, q, b);
	double_scalar_mult_vartime(
		(WORD*)Bytes_val(Field(out, 0)),
		(WORD*)Bytes_val(Field(out, 1)),
		(WORD*)Bytes_val(Field(out, 2)),
		_st_uint8(a),
		(const WORD*)String_val(Field(q, 0)),
		(const WORD*)String_val(Field(q, 1)),
		(const WORD*)String_val(Field(q, 2)),
		_st_uint8(b),
		caml_string_length(b)
	);
	CAMLreturn(Val_unit);
}
