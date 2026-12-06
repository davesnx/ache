#include <errno.h>
#include <limits.h>
#include <sys/socket.h>
#include <sys/uio.h>

#include <caml/bigarray.h>
#include <caml/mlvalues.h>
#include <caml/unixsupport.h>

#include <math.h>
#include <stdint.h>
#include <unistd.h>

#ifdef __linux__
#include <sys/timerfd.h>
#endif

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

value ache_miou_sendmsg(value fd, value iovecs) {
  struct iovec iov[ACHE_IOV_MAX];
  int count = 0;
  for (value cell = iovecs; cell != Val_emptylist && count < ACHE_IOV_MAX;
       cell = Field(cell, 1)) {
    value iovec = Field(cell, 0);
    iov[count].iov_base =
        (char *)Caml_ba_data_val(Field(iovec, 0)) + Long_val(Field(iovec, 1));
    iov[count].iov_len = Long_val(Field(iovec, 2));
    count++;
  }
  struct msghdr msg = {0};
  msg.msg_iov = iov;
  msg.msg_iovlen = count;
  ssize_t written;
  do {
    written = sendmsg(Int_val(fd), &msg, ACHE_SEND_FLAGS);
  } while (written < 0 && errno == EINTR);
  if (written >= 0) return Val_long(written);
  if (errno == EAGAIN || errno == EWOULDBLOCK) return Val_long(-1);
  caml_uerror("sendmsg", Nothing);
}

value ache_miou_timerfd_create(value unit)
{
  (void)unit;
#ifdef __linux__
  int fd = timerfd_create(CLOCK_MONOTONIC, TFD_NONBLOCK | TFD_CLOEXEC);
  if (fd < 0) caml_uerror("timerfd_create", Nothing);
  return Val_int(fd);
#else
  caml_unix_error(ENOSYS, "timerfd_create", Nothing);
  return Val_unit;
#endif
}

value ache_miou_timerfd_set(value fd, double seconds)
{
#ifdef __linux__
  struct itimerspec its = { 0 };
  /* (time_t)seconds is undefined past the range of time_t. A deadline that
     far never comes, so it disarms the timer. */
  if (!(seconds >= (sizeof(time_t) >= 8 ? 1e18 : 2e9))) {
    if (!(seconds >= 1e-9)) seconds = 1e-9;
    its.it_value.tv_sec = (time_t)seconds;
    its.it_value.tv_nsec =
        (long)((seconds - (double)its.it_value.tv_sec) * 1e9);
    if (its.it_value.tv_sec == 0 && its.it_value.tv_nsec == 0)
      its.it_value.tv_nsec = 1;
  }
  if (timerfd_settime(Int_val(fd), TFD_TIMER_ABSTIME, &its, NULL) < 0)
    caml_uerror("timerfd_settime", Nothing);
#else
  (void)fd;
  (void)seconds;
#endif
  return Val_unit;
}

value ache_miou_timerfd_set_byte(value fd, value seconds)
{
  return ache_miou_timerfd_set(fd, Double_val(seconds));
}

value ache_miou_timerfd_clear(value fd)
{
  uint64_t expirations;
  ssize_t n = read(Int_val(fd), &expirations, sizeof expirations);
  (void)n;
  return Val_unit;
}
