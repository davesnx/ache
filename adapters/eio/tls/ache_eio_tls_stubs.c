#include <errno.h>
#include <sys/socket.h>

#include <caml/mlvalues.h>
#include <caml/unixsupport.h>

#ifdef MSG_NOSIGNAL
#define ACHE_SEND_FLAGS (MSG_DONTWAIT | MSG_NOSIGNAL)
#else
#define ACHE_SEND_FLAGS MSG_DONTWAIT
#endif

value ache_eio_tls_send_dontwait(value fd, value data, value off, value len) {
  ssize_t written;
  do {
    written = send(Int_val(fd), String_val(data) + Long_val(off),
                   Long_val(len), ACHE_SEND_FLAGS);
  } while (written < 0 && errno == EINTR);
  if (written >= 0) return Val_long(written);
  if (errno == EAGAIN || errno == EWOULDBLOCK) return Val_long(-1);
  caml_uerror("send", Nothing);
}

#include <string.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <linux/tls.h>
#include <caml/memory.h>

#ifndef SOL_TLS
#define SOL_TLS 282
#endif

/* x10 prototype: TLS 1.3 AES-GCM TX offload. nonce is the 12-byte write IV. */
value ache_x10_ktls_tx(value vfd, value vkey, value vnonce, value vseq) {
  int fd = Int_val(vfd);
  int64_t seq = Int64_val(vseq);
  const unsigned char *nonce = (const unsigned char *)String_val(vnonce);
  unsigned char rec_seq[8];
  for (int i = 0; i < 8; i++) rec_seq[i] = (unsigned char)(seq >> (56 - 8 * i));
  if (setsockopt(fd, SOL_TCP, TCP_ULP, "tls", sizeof("tls")) < 0)
    return Val_int(-errno);
  int r;
  if (caml_string_length(vkey) == 16) {
    struct tls12_crypto_info_aes_gcm_128 ci;
    memset(&ci, 0, sizeof ci);
    ci.info.version = TLS_1_3_VERSION;
    ci.info.cipher_type = TLS_CIPHER_AES_GCM_128;
    memcpy(ci.key, String_val(vkey), 16);
    memcpy(ci.salt, nonce, 4);
    memcpy(ci.iv, nonce + 4, 8);
    memcpy(ci.rec_seq, rec_seq, 8);
    r = setsockopt(fd, SOL_TLS, TLS_TX, &ci, sizeof ci);
  } else {
    struct tls12_crypto_info_aes_gcm_256 ci;
    memset(&ci, 0, sizeof ci);
    ci.info.version = TLS_1_3_VERSION;
    ci.info.cipher_type = TLS_CIPHER_AES_GCM_256;
    memcpy(ci.key, String_val(vkey), 32);
    memcpy(ci.salt, nonce, 4);
    memcpy(ci.iv, nonce + 4, 8);
    memcpy(ci.rec_seq, rec_seq, 8);
    r = setsockopt(fd, SOL_TLS, TLS_TX, &ci, sizeof ci);
  }
  if (r < 0) return Val_int(-errno);
  return Val_int(0);
}

value ache_x10_cork(value vfd, value von) {
  int on = Bool_val(von);
  setsockopt(Int_val(vfd), SOL_TCP, TCP_CORK, &on, sizeof on);
  return Val_unit;
}
