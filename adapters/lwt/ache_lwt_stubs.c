#include "ache_sendmsg.h"
#include <caml/unixsupport.h>

value ache_lwt_send_dontwait(value fd, value iovecs) {
  ssize_t written = ache_sendmsg(fd, iovecs);
  if (written >= 0) return Val_long(written);
  if (errno == EAGAIN || errno == EWOULDBLOCK || errno == ENOTSOCK)
    return Val_long(-1);
  caml_uerror("sendmsg", Nothing);
}
