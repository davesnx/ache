#include <sys/socket.h>

#include <caml/alloc.h>
#include <caml/mlvalues.h>

#ifdef __linux__
#include <netinet/in.h>
#include <netinet/tcp.h>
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

value ache_eio_tls_test_set_tls_ulp(value fd) {
#ifdef __linux__
  return Val_bool(setsockopt(Int_val(fd), SOL_TCP, TCP_ULP, "tls", 3) == 0);
#else
  (void)fd;
  return Val_false;
#endif
}
