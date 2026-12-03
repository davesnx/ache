#include <sys/socket.h>

#include <caml/alloc.h>
#include <caml/mlvalues.h>

#ifdef __linux__
#include <string.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <linux/tls.h>
#ifndef SOL_TLS
#define SOL_TLS 282
#endif
#endif

value ache_eio_tls_test_tcp_ulp(value fd) {
#ifdef __linux__
  char name[16] = {0};
  socklen_t len = sizeof name - 1;
  if (getsockopt(Int_val(fd), SOL_TCP, TCP_ULP, name, &len) == 0)
    return caml_copy_string(name);
#else
  (void)fd;
#endif
  return caml_copy_string("");
}

/* Linux returns only the version and cipher when the length is that of the
   header (net/tls/tls_main.c, do_tls_getsockopt_conf), and EBUSY before
   TLS_TX is set. */
value ache_eio_tls_test_tls_tx(value fd) {
#ifdef __linux__
  struct tls_crypto_info info;
  socklen_t len = sizeof info;
  return Val_bool(getsockopt(Int_val(fd), SOL_TLS, TLS_TX, &info, &len) == 0);
#else
  (void)fd;
  return Val_false;
#endif
}

value ache_eio_tls_test_set_tls_tx(value fd) {
#ifdef __linux__
  struct tls12_crypto_info_aes_gcm_128 info;
  memset(&info, 0, sizeof info);
  info.info.version = TLS_1_3_VERSION;
  info.info.cipher_type = TLS_CIPHER_AES_GCM_128;
  return Val_bool(
      setsockopt(Int_val(fd), SOL_TCP, TCP_ULP, "tls", 3) == 0 &&
      setsockopt(Int_val(fd), SOL_TLS, TLS_TX, &info, sizeof info) == 0);
#else
  (void)fd;
  return Val_false;
#endif
}

value ache_eio_tls_test_tcp_cork(value fd) {
#ifdef __linux__
  int on = 0;
  socklen_t len = sizeof on;
  if (getsockopt(Int_val(fd), SOL_TCP, TCP_CORK, &on, &len) == 0)
    return Val_bool(on);
#else
  (void)fd;
#endif
  return Val_false;
}
