#include "mirage_crypto.h"

/* Microsoft compiler does not support 128-bit integers. Drop down to
 * 32-bit for MSVC.
 */
#if defined(ARCH_64BIT) && !defined(_MSC_VER)
#include "np256_64.h"
#define LIMBS 4
#define WORD uint64_t
#define WORDSIZE 64
#else
#include "np256_32.h"
#define LIMBS 8
#define WORD uint32_t
#define WORDSIZE 32
#endif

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

/* x^-1 * R mod n by Fermat, x^(n-2) in the Montgomery domain. The top 128
   bits of n-2 are ffffffff00000000ffffffffffffffff and use runs of ones; the
   low 128 bits use fixed 4-bit windows over the public constant low_hex. The
   sequence of squarings and multiplications, and the table index, depend
   only on n: no branch or memory index depends on x. */
static const char low_hex[] = "bce6faada7179e84f3b9cac2fc63254f";

static void sc_sqr_n(WORD out[LIMBS], const WORD in[LIMBS], int n)
{
	fiat_np256_mul(out, in, in);
	for (int i = 1; i < n; i++)
		fiat_np256_mul(out, out, out);
}

static int hex_digit(char c)
{
	return c <= '9' ? c - '0' : c - 'a' + 10;
}

static void fermat_inv(WORD out[LIMBS], const WORD in[LIMBS])
{
	WORD tab[16][LIMBS], x8[LIMBS], x16[LIMBS], x32[LIMBS], t[LIMBS];
	fiat_np256_to_montgomery(tab[1], in);
	fiat_np256_mul(tab[2], tab[1], tab[1]);
	for (int i = 3; i < 16; i++)
		fiat_np256_mul(tab[i], tab[i - 1], tab[1]);
	sc_sqr_n(t, tab[15], 4);
	fiat_np256_mul(x8, t, tab[15]);
	sc_sqr_n(t, x8, 8);
	fiat_np256_mul(x16, t, x8);
	sc_sqr_n(t, x16, 16);
	fiat_np256_mul(x32, t, x16);
	sc_sqr_n(t, x32, 64);
	fiat_np256_mul(t, t, x32);
	sc_sqr_n(t, t, 32);
	fiat_np256_mul(t, t, x32);
	for (int i = 0; i < 32; i++) {
		int d = hex_digit(low_hex[i]);
		sc_sqr_n(t, t, 4);
		if (d != 0)
			fiat_np256_mul(t, t, tab[d]);
	}
	for (int i = 0; i < LIMBS; i++)
		out[i] = t[i];
}

#include <caml/memory.h>

CAMLprim value ache_mc_np256_inv(value out, value in)
{
	CAMLparam2(out, in);
	fermat_inv((WORD*)Bytes_val(out), (const WORD*)String_val(in));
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
