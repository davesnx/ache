#include "mirage_crypto.h"

static inline void xor_into (const uint8_t *src, uint8_t *dst, size_t n) {
/* see issue #70 #81 for alignment considerations (memcpy used below) */
  uint64_t s, d;
  for (; n >= 8; n -= 8, src += 8, dst += 8) {
    memcpy(&s, src, 8);
    memcpy(&d, dst, 8);
    d ^= s;
    memcpy(dst, &d, 8);
  }

  uint32_t t, u;
  for (; n >= 4; n -= 4, src += 4, dst += 4) {
    memcpy(&t, src, 4);
    memcpy(&u, dst, 4);
    u ^= t;
    memcpy(dst, &u, 4);
  }

  for (; n --; ++ src, ++ dst) *dst = *src ^ *dst;
}

/* The GCM counter. Counts on the last 32 bits, ignoring carry. */
static inline void _mc_count_16_be_4 (uint64_t *init, uint8_t *dst, size_t blocks) {

  uint64_t qw1;
  memcpy(&qw1, init, 8);
  uint32_t dw3 = ((uint32_t*) init)[2],
           dw4 = be32_to_cpu (((uint32_t*) init)[3]);
  for (; blocks --; dst += 16) {
    uint32_t v = cpu_to_be32 (dw4 ++);
    memcpy(dst, &qw1, 8);
    memcpy(dst + 8, &dw3, 4);
    memcpy(dst + 12, &v, 4);
  }
}

CAMLprim value
ache_mc_xor_into_bytes_generic (value b1, value off1, value b2, value off2, value n) {
  xor_into (_st_uint8_off (b1, off1), _bp_uint8_off (b2, off2), Int_val (n));
  return Val_unit;
}

#define __export_counter(name, f)                                        \
  CAMLprim value name (value ctr, value dst, value off, value blocks) {  \
    f ( (uint64_t*) Bp_val (ctr),                                        \
        _bp_uint8_off (dst, off), Long_val (blocks) );                   \
    return Val_unit;                                                     \
  }

__export_counter (ache_mc_count_16_be_4_generic, _mc_count_16_be_4)
