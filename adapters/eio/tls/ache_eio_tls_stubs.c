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

#ifdef __linux__
#include <string.h>
#include <netinet/in.h>
#include <netinet/tcp.h>
#include <linux/tls.h>
#ifndef SOL_TLS
#define SOL_TLS 282
#endif
#endif

value ache_eio_tls_ktls_set(value fd, value ulp, value rx, value info) {
#ifdef __linux__
  if (Bool_val(ulp) &&
      setsockopt(Int_val(fd), SOL_TCP, TCP_ULP, "tls", sizeof "tls") < 0)
    caml_uerror("setsockopt TCP_ULP", Nothing);
  if (setsockopt(Int_val(fd), SOL_TLS, Bool_val(rx) ? TLS_RX : TLS_TX,
                 String_val(info), caml_string_length(info)) < 0)
    caml_uerror("setsockopt SOL_TLS", Nothing);
  return Val_unit;
#else
  (void)fd; (void)ulp; (void)rx; (void)info;
  caml_unix_error(ENOSYS, "setsockopt SOL_TLS", Nothing);
#endif
}

value ache_eio_tls_ktls_send(value fd, value type, value data, value off,
                             value len) {
#ifdef __linux__
  char control[CMSG_SPACE(1)];
  struct iovec iov;
  struct msghdr msg;
  struct cmsghdr *cmsg;
  ssize_t written;
  memset(control, 0, sizeof control);
  memset(&msg, 0, sizeof msg);
  iov.iov_base = (char *)String_val(data) + Long_val(off);
  iov.iov_len = Long_val(len);
  msg.msg_iov = &iov;
  msg.msg_iovlen = 1;
  msg.msg_control = control;
  msg.msg_controllen = sizeof control;
  cmsg = CMSG_FIRSTHDR(&msg);
  cmsg->cmsg_level = SOL_TLS;
  cmsg->cmsg_type = TLS_SET_RECORD_TYPE;
  cmsg->cmsg_len = CMSG_LEN(1);
  *CMSG_DATA(cmsg) = (unsigned char)Int_val(type);
  do {
    written = sendmsg(Int_val(fd), &msg, ACHE_SEND_FLAGS);
  } while (written < 0 && errno == EINTR);
  if (written >= 0) return Val_long(written);
  if (errno == EAGAIN || errno == EWOULDBLOCK) return Val_long(-1);
  caml_uerror("sendmsg", Nothing);
#else
  (void)fd; (void)type; (void)data; (void)off; (void)len;
  caml_unix_error(ENOSYS, "sendmsg", Nothing);
#endif
}

value ache_eio_tls_cork(value fd, value on) {
#ifdef __linux__
  int v = Bool_val(on);
  if (setsockopt(Int_val(fd), SOL_TCP, TCP_CORK, &v, sizeof v) < 0)
    caml_uerror("setsockopt TCP_CORK", Nothing);
#else
  (void)fd; (void)on;
#endif
  return Val_unit;
}
