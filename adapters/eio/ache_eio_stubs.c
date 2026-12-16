#include "ache_sendmsg.h"

value ache_eio_send_dontwait(value fd, value slices) {
  ssize_t written = ache_sendmsg(fd, slices);
  return Val_long(written < 0 ? -1 : written);
}
