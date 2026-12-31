#include "mirage_crypto.h"

#if !defined(ARCH_64BIT) || defined(_MSC_VER)
#error "ache-tls needs a 64-bit, non-MSVC C compiler"
#endif

#include "np256_64.h"
#define LIMBS 4
#define WORD uint64_t
#define WORDSIZE 64

#include "mont_mulx.h"
#if defined(HAVE_MONT_MULX) && LIMBS == 4
static const uint64_t np256_modulus[4] = {
	UINT64_C(0xf3b9cac2fc632551), UINT64_C(0xbce6faada7179e84),
	UINT64_C(0xffffffffffffffff), UINT64_C(0xffffffff00000000)};

__attribute__((target("bmi2"))) static void
np256_mul_mulx(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	mont_mul_mulx(out, a, b, np256_modulus, UINT64_C(0xccd1c8aaee00bc4f));
}

static void np256_mul(uint64_t out[4], const uint64_t a[4], const uint64_t b[4])
{
	if (ec_cpu & EC_CPU_MULX)
		np256_mul_mulx(out, a, b);
	else
		fiat_np256_mul(out, a, b);
}

#define fiat_np256_mul np256_mul
#endif

#include "modinv64.h"

static const modinv_modulus np256_modinv = {{{
	INT64_C(0x33b9cac2fc632551),
	INT64_C(0x339beab69c5e7a13),
	INT64_C(0x3ffffffffffffffb),
	INT64_C(0x3fffffc00000003f),
	INT64_C(0xff)}},
	UINT64_C(0x332e375511ff43b1)};

/* x^-1 * R mod n. */
static void inversion(WORD out[LIMBS], const WORD in[LIMBS])
{
	modinv(out, in, &np256_modinv);
	fiat_np256_to_montgomery(out, out);
}

#include <caml/memory.h>

CAMLprim value ache_mc_np256_inv(value out, value in)
{
	CAMLparam2(out, in);
	inversion((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_mul(value out, value a, value b)
{
	CAMLparam3(out, a, b);
	fiat_np256_mul((WORD*)Bytes_val(out), (const WORD*)String_val(a), (const WORD*)String_val(b));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_add(value out, value a, value b)
{
	CAMLparam3(out, a, b);
	fiat_np256_add((WORD*)Bytes_val(out), (const WORD*)String_val(a), (const WORD*)String_val(b));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_one(value out)
{
	CAMLparam1(out);
	fiat_np256_set_one((WORD*)Bytes_val(out));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_from_bytes(value out, value in)
{
	CAMLparam2(out, in);
	fiat_np256_from_bytes((WORD*)Bytes_val(out), _st_uint8(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_to_bytes(value out, value in)
{
	CAMLparam2(out, in);
	fiat_np256_to_bytes(Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_from_montgomery(value out, value in)
{
	CAMLparam2(out, in);
	fiat_np256_from_montgomery((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}

CAMLprim value ache_mc_np256_to_montgomery(value out, value in)
{
	CAMLparam2(out, in);
	fiat_np256_to_montgomery((WORD*)Bytes_val(out), (const WORD*)String_val(in));
	CAMLreturn(Val_unit);
}
