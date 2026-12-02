#include "mirage_crypto.h"

/* Microsoft compiler does not support 128-bit integers. Drop down to
 * 32-bit for MSVC.
 */
#if defined(ARCH_64BIT) && !defined(_MSC_VER)
#include "p256_64.h"
#define LIMBS 4
#define WORD uint64_t
#define WORDSIZE 64
#include "p256_tables_64.h"
#else
#include "p256_32.h"
#define LIMBS 8
#define WORD uint32_t
#define WORDSIZE 32
#include "p256_tables_32.h"
#endif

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

static void p256_mul(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	if (ec_cpu & EC_CPU_MULX)
		p256_mul_mulx(out, a, b);
	else
		fiat_p256_mul(out, a, b);
}

static void p256_square(uint64_t out[4], const uint64_t a[4])
{
	if (ec_cpu & EC_CPU_MULX)
		p256_mul_mulx(out, a, a);
	else
		fiat_p256_square(out, a);
}

#define fiat_p256_mul p256_mul
#define fiat_p256_square p256_square
#endif

#define CURVE_DESCRIPTION fiat_p256

#include "point_operations.h"

/* x^-1 * R mod p by Fermat, x^(p-2) in the Montgomery domain, where
   p-2 = 2^256 - 2^224 + 2^192 + 2^96 - 3. The sequence of squarings and
   multiplications is fixed: no branch or memory index depends on x. */
static void fe_sqr_n(WORD out[LIMBS], const WORD in[LIMBS], int n)
{
	fiat_p256_square(out, in);
	for (int i = 1; i < n; i++)
		fiat_p256_square(out, out);
}

static void fermat_inv(WORD out[LIMBS], const WORD in[LIMBS])
{
	WORD x[LIMBS], x2[LIMBS], x3[LIMBS], x6[LIMBS], x12[LIMBS], x15[LIMBS],
		x30[LIMBS], x32[LIMBS], t[LIMBS];
	fiat_p256_to_montgomery(x, in);
	fiat_p256_square(t, x);
	fiat_p256_mul(x2, t, x);
	fiat_p256_square(t, x2);
	fiat_p256_mul(x3, t, x);
	fe_sqr_n(t, x3, 3);
	fiat_p256_mul(x6, t, x3);
	fe_sqr_n(t, x6, 6);
	fiat_p256_mul(x12, t, x6);
	fe_sqr_n(t, x12, 3);
	fiat_p256_mul(x15, t, x3);
	fe_sqr_n(t, x15, 15);
	fiat_p256_mul(x30, t, x15);
	fe_sqr_n(t, x30, 2);
	fiat_p256_mul(x32, t, x2);
	fe_sqr_n(t, x32, 32);
	fiat_p256_mul(t, t, x);
	fe_sqr_n(t, t, 128);
	fiat_p256_mul(t, t, x32);
	fe_sqr_n(t, t, 32);
	fiat_p256_mul(t, t, x32);
	fe_sqr_n(t, t, 30);
	fiat_p256_mul(t, t, x30);
	fe_sqr_n(t, t, 2);
	fiat_p256_mul(out, t, x);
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
	fermat_inv((WORD*)Bytes_val(out), (const WORD*)String_val(in));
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
    scalar_mult_base(
		(WORD *) Bytes_val(Field(out, 0)),
		(WORD *) Bytes_val(Field(out, 1)),
		(WORD *) Bytes_val(Field(out, 2)),
		_st_uint8(s),
		caml_string_length(s)
    );
    CAMLreturn(Val_unit);
}
