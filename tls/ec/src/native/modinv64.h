/* x^-1 mod m in constant time, for an odd 256-bit m and 0 <= x < m (0 gives 0).

   The safegcd algorithm of Bernstein and Yang (https://gcd.cr.yp.to/papers.html)
   after src/modinv64_impl.h of libsecp256k1, Copyright (c) 2020 Peter Dettman,
   MIT license (LICENSE.md); its doc/safegcd_implementation.md explains it. 590
   divsteps that start with delta = 1/2 are enough for 256 bits, here 10 batches
   of 59. Each batch works on the low 64 bits of f and g and gives a
   2x2 matrix, scaled by 2^62, that is then applied to f, g and to d, e modulo m.
   No branch or memory index depends on x. */

#include <stdint.h>

__extension__ typedef __int128 modinv_int128;

/* v[0] + v[1] * 2^62 + ... + v[4] * 2^248, with v[0..3] in [0, 2^62) and a
   signed v[4] between operations. */
typedef struct { int64_t v[5]; } signed62;

typedef struct {
  signed62 m;
  uint64_t m_inv62; /* m^-1 mod 2^62 */
} modinv_modulus;

typedef struct { int64_t u, v, q, r; } modinv_matrix;

#define M62 (UINT64_MAX >> 2)

static inline uint64_t modinv_barrier(uint64_t x)
{
  __asm__("" : "+r"(x));
  return x;
}

static int64_t modinv_divsteps_59(int64_t zeta, uint64_t f, uint64_t g,
                                  modinv_matrix *t)
{
  /* 59 steps on a matrix that starts at 8 give a matrix scaled by 2^62. */
  uint64_t u = 8, v = 0, q = 0, r = 8;
  for (int i = 0; i < 59; i++) {
    /* c1: zeta < 0. c2: g is odd. */
    uint64_t c1 = modinv_barrier((uint64_t)(zeta >> 63));
    uint64_t c2 = modinv_barrier(-(g & 1));
    uint64_t x = (f ^ c1) - c1, y = (u ^ c1) - c1, z = (v ^ c1) - c1;
    g += x & c2;
    q += y & c2;
    r += z & c2;
    c1 &= c2;
    zeta = (int64_t)((uint64_t)zeta ^ c1) - 1;
    f += g & c1;
    u += q & c1;
    v += r & c1;
    g >>= 1;
    u <<= 1;
    v <<= 1;
  }
  t->u = (int64_t)u;
  t->v = (int64_t)v;
  t->q = (int64_t)q;
  t->r = (int64_t)r;
  return zeta;
}

/* (f, g) = t * (f, g) / 2^62, an exact division. */
static void modinv_update_fg(signed62 *f, signed62 *g, const modinv_matrix *t)
{
  const int64_t u = t->u, v = t->v, q = t->q, r = t->r;
  modinv_int128 cf = (modinv_int128)u * f->v[0] + (modinv_int128)v * g->v[0];
  modinv_int128 cg = (modinv_int128)q * f->v[0] + (modinv_int128)r * g->v[0];
  cf >>= 62;
  cg >>= 62;
  for (int i = 1; i < 5; i++) {
    int64_t fi = f->v[i], gi = g->v[i];
    cf += (modinv_int128)u * fi + (modinv_int128)v * gi;
    cg += (modinv_int128)q * fi + (modinv_int128)r * gi;
    f->v[i - 1] = (int64_t)((uint64_t)cf & M62);
    g->v[i - 1] = (int64_t)((uint64_t)cg & M62);
    cf >>= 62;
    cg >>= 62;
  }
  f->v[4] = (int64_t)cf;
  g->v[4] = (int64_t)cg;
}

/* (d, e) = t * (d, e) / 2^62 mod m, in (-2m, m) as d and e before it. */
static void modinv_update_de(signed62 *d, signed62 *e, const modinv_matrix *t,
                             const modinv_modulus *mod)
{
  const int64_t u = t->u, v = t->v, q = t->q, r = t->r;
  int64_t sd = d->v[4] >> 63, se = e->v[4] >> 63;
  /* Adds m to a negative d or e, then the multiple of m that makes the low 62
     bits 0. */
  int64_t md = (u & sd) + (v & se), me = (q & sd) + (r & se);
  modinv_int128 cd = (modinv_int128)u * d->v[0] + (modinv_int128)v * e->v[0];
  modinv_int128 ce = (modinv_int128)q * d->v[0] + (modinv_int128)r * e->v[0];
  md -= (int64_t)((mod->m_inv62 * (uint64_t)cd + (uint64_t)md) & M62);
  me -= (int64_t)((mod->m_inv62 * (uint64_t)ce + (uint64_t)me) & M62);
  cd += (modinv_int128)mod->m.v[0] * md;
  ce += (modinv_int128)mod->m.v[0] * me;
  cd >>= 62;
  ce >>= 62;
  for (int i = 1; i < 5; i++) {
    int64_t di = d->v[i], ei = e->v[i];
    cd += (modinv_int128)u * di + (modinv_int128)v * ei
          + (modinv_int128)mod->m.v[i] * md;
    ce += (modinv_int128)q * di + (modinv_int128)r * ei
          + (modinv_int128)mod->m.v[i] * me;
    d->v[i - 1] = (int64_t)((uint64_t)cd & M62);
    e->v[i - 1] = (int64_t)((uint64_t)ce & M62);
    cd >>= 62;
    ce >>= 62;
  }
  d->v[4] = (int64_t)cd;
  e->v[4] = (int64_t)ce;
}

static void modinv_carry(signed62 *r)
{
  for (int i = 0; i < 4; i++) {
    r->v[i + 1] += r->v[i] >> 62;
    r->v[i] &= (int64_t)M62;
  }
}

static void modinv_add_masked(signed62 *r, const signed62 *m, int64_t mask)
{
  mask = (int64_t)modinv_barrier((uint64_t)mask);
  for (int i = 0; i < 5; i++)
    r->v[i] += m->v[i] & mask;
}

static void modinv(uint64_t out[4], const uint64_t x[4], const modinv_modulus *mod)
{
  signed62 d = {{0}}, e = {{1}}, f = mod->m;
  signed62 g = {{(int64_t)(x[0] & M62),
                 (int64_t)((x[0] >> 62 | x[1] << 2) & M62),
                 (int64_t)((x[1] >> 60 | x[2] << 4) & M62),
                 (int64_t)((x[2] >> 58 | x[3] << 6) & M62),
                 (int64_t)(x[3] >> 56)}};
  int64_t zeta = -1;
  for (int i = 0; i < 10; i++) {
    modinv_matrix t;
    zeta = modinv_divsteps_59(zeta,
                              (uint64_t)f.v[0] | (uint64_t)f.v[1] << 62,
                              (uint64_t)g.v[0] | (uint64_t)g.v[1] << 62, &t);
    modinv_update_de(&d, &e, &t, mod);
    modinv_update_fg(&f, &g, &t);
  }
  /* g is 0 and f is 1 or -1 (m or -m for x = 0), so x^-1 is d * f. */
  int64_t negate = (int64_t)modinv_barrier((uint64_t)(f.v[4] >> 63));
  modinv_add_masked(&d, &mod->m, d.v[4] >> 63);
  for (int i = 0; i < 5; i++)
    d.v[i] = (d.v[i] ^ negate) - negate;
  modinv_carry(&d);
  modinv_add_masked(&d, &mod->m, d.v[4] >> 63);
  modinv_carry(&d);
  const uint64_t r0 = (uint64_t)d.v[0], r1 = (uint64_t)d.v[1],
                 r2 = (uint64_t)d.v[2], r3 = (uint64_t)d.v[3],
                 r4 = (uint64_t)d.v[4];
  out[0] = r0 | r1 << 62;
  out[1] = r1 >> 2 | r2 << 60;
  out[2] = r2 >> 4 | r3 << 58;
  out[3] = r3 >> 6 | r4 << 56;
}
