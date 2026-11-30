#include <time.h>
#include <caml/mlvalues.h>
#include <caml/alloc.h>

double ache_clock_monotonic(value unit)
{
  struct timespec ts;
  (void)unit;
  clock_gettime(CLOCK_MONOTONIC, &ts);
  return (double)ts.tv_sec + (double)ts.tv_nsec * 1e-9;
}

value ache_clock_monotonic_byte(value unit)
{
  return caml_copy_double(ache_clock_monotonic(unit));
}
