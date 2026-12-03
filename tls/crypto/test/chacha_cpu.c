#include <caml/mlvalues.h>

value ache_test_chacha_cpu (value unit) {
  (void) unit;
#if defined (__x86_64__) && defined (__GNUC__)
  __builtin_cpu_init ();
  if (__builtin_cpu_supports ("avx512f")) return Val_int (2);
  if (__builtin_cpu_supports ("avx2")) return Val_int (1);
#endif
  return Val_int (0);
}
