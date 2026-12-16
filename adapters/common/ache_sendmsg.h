#include <errno.h>
#include <limits.h>
#include <sys/socket.h>
#include <sys/uio.h>

#include <caml/bigarray.h>
#include <caml/fail.h>
#include <caml/mlvalues.h>

#if !defined(IOV_MAX) || IOV_MAX > 1024
#define ACHE_IOV_MAX 1024
#else
#define ACHE_IOV_MAX IOV_MAX
#endif

#ifdef MSG_NOSIGNAL
#define ACHE_SEND_FLAGS (MSG_DONTWAIT | MSG_NOSIGNAL)
#else
#define ACHE_SEND_FLAGS MSG_DONTWAIT
#endif

/* Both Ache.Iovec and Cstruct store a bigarray, offset and length, in order.
   An upgraded protocol may supply its own slices. */
static ssize_t ache_sendmsg(value fd, value iovecs) {
  struct iovec iov[ACHE_IOV_MAX];
  int count = 0;
  for (value cell = iovecs; cell != Val_emptylist && count < ACHE_IOV_MAX;
       cell = Field(cell, 1)) {
    value slice = Field(cell, 0);
    struct caml_ba_array *buffer = Caml_ba_array_val(Field(slice, 0));
    intnat off = Long_val(Field(slice, 1));
    intnat len = Long_val(Field(slice, 2));
    if (off < 0 || len < 0 || off > buffer->dim[0] - len)
      caml_invalid_argument("ache: invalid write slice");
    iov[count].iov_base = (char *)buffer->data + off;
    iov[count].iov_len = len;
    count++;
  }
  struct msghdr msg = {0};
  msg.msg_iov = iov;
  msg.msg_iovlen = count;
  ssize_t written;
  do {
    written = sendmsg(Int_val(fd), &msg, ACHE_SEND_FLAGS);
  } while (written < 0 && errno == EINTR);
  return written;
}
