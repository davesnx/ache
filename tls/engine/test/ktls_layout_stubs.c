#include <string.h>
#include <linux/tls.h>
#include <caml/mlvalues.h>
#include <caml/alloc.h>
#include <caml/memory.h>
#include <caml/fail.h>

value ache_ktls_constants(value unit)
{
  CAMLparam1(unit);
  CAMLlocal1(r);
  r = caml_alloc_tuple(5);
  Store_field(r, 0, Val_int(TLS_1_2_VERSION));
  Store_field(r, 1, Val_int(TLS_1_3_VERSION));
  Store_field(r, 2, Val_int(TLS_CIPHER_AES_GCM_128));
  Store_field(r, 3, Val_int(TLS_CIPHER_AES_GCM_256));
  Store_field(r, 4, Val_int(TLS_CIPHER_CHACHA20_POLY1305));
  CAMLreturn(r);
}

#define DECODE(T)                                                     \
  do {                                                                \
    struct T c;                                                       \
    if (len != sizeof c)                                              \
      caml_failwith("crypto_info size differs from struct " #T);      \
    memcpy(&c, buf, sizeof c);                                        \
    version = c.info.version;                                         \
    cipher = c.info.cipher_type;                                      \
    iv = caml_alloc_initialized_string(sizeof c.iv, (char *)c.iv);    \
    key = caml_alloc_initialized_string(sizeof c.key, (char *)c.key); \
    salt = caml_alloc_initialized_string(sizeof c.salt,               \
                                         (char *)c.salt);             \
    rec_seq = caml_alloc_initialized_string(sizeof c.rec_seq,         \
                                            (char *)c.rec_seq);       \
  } while (0)

value ache_ktls_decode(value v_info)
{
  CAMLparam1(v_info);
  CAMLlocal5(r, iv, key, salt, rec_seq);
  const char *buf = String_val(v_info);
  size_t len = caml_string_length(v_info);
  struct tls_crypto_info info;
  int version, cipher;
  if (len < sizeof info)
    caml_failwith("crypto_info shorter than struct tls_crypto_info");
  memcpy(&info, buf, sizeof info);
  switch (info.cipher_type) {
  case TLS_CIPHER_AES_GCM_128:
    DECODE(tls12_crypto_info_aes_gcm_128);
    break;
  case TLS_CIPHER_AES_GCM_256:
    DECODE(tls12_crypto_info_aes_gcm_256);
    break;
  case TLS_CIPHER_CHACHA20_POLY1305:
    DECODE(tls12_crypto_info_chacha20_poly1305);
    break;
  default:
    caml_failwith("unknown cipher_type");
  }
  r = caml_alloc_tuple(6);
  Store_field(r, 0, Val_int(version));
  Store_field(r, 1, Val_int(cipher));
  Store_field(r, 2, iv);
  Store_field(r, 3, key);
  Store_field(r, 4, salt);
  Store_field(r, 5, rec_seq);
  CAMLreturn(r);
}
