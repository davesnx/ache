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
