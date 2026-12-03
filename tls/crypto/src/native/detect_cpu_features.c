#include "mirage_crypto.h"

#ifdef __mc_detect_features__

#ifndef _MSC_VER
# include <cpuid.h>
#endif
#include <stdlib.h>
#include <string.h>

struct _mc_cpu_features ache_mc_detected_cpu_features = { 0 };

#ifdef _MSC_VER
#define bit_PCLMUL ((int)1 << 1)
#define bit_SSSE3 ((int)1 << 9)
#define bit_AES ((int)1 << 25)
#define bit_RDRND ((int)1 << 30)
#define bit_RDSEED ((int)1 << 18)

CAMLprim value
ache_mc_detect_cpu_features (__unit ()) {
  int cpuInfo[4] = {-1};
  int ebx;
  int ecx;

  __cpuid(cpuInfo, 0x00000000);
  int max = cpuInfo[0];
  if (max < 1) return Val_unit;

  __cpuid(cpuInfo, 0x00000001);
  ecx = cpuInfo[2];

  if (ecx & bit_PCLMUL)
    ache_mc_detected_cpu_features.pclmul = 1;
  if (ecx & bit_SSSE3)
    ache_mc_detected_cpu_features.ssse3 = 1;
  if (ecx & bit_AES)
    ache_mc_detected_cpu_features.aesni = 1;
  if (ecx & bit_RDRND)
    ache_mc_detected_cpu_features.rdrand = 1;

  if (max >= 7) {
    __cpuid(cpuInfo, 0x00000007);
    ebx = cpuInfo[1];
    if (ebx & bit_RDSEED)
      ache_mc_detected_cpu_features.rdseed = 1;
  }

  return Val_unit;
}

#else

CAMLprim value
ache_mc_detect_cpu_features (__unit ()) {
  unsigned int sig = 0, eax = 0, ebx = 0, ecx = 0, edx = 0;

  int max = __get_cpuid_max(0, &sig);

  if (max < 1) return Val_unit;

  __cpuid(1, eax, ebx, ecx, edx);
  if (ecx & bit_PCLMUL)
    ache_mc_detected_cpu_features.pclmul = 1;
  if (ecx & bit_SSSE3)
    ache_mc_detected_cpu_features.ssse3 = 1;
  if (ecx & bit_AES)
    ache_mc_detected_cpu_features.aesni = 1;
  if (ecx & bit_RDRND)
    ache_mc_detected_cpu_features.rdrand = 1;

  int osxsave = (ecx & bit_OSXSAVE) != 0;
  int avx = (ecx & bit_AVX) != 0;
  int sse41 = (ecx & bit_SSE4_1) != 0;

  if (max >= 7) {
    __cpuid_count(7, 0, eax, ebx, ecx, edx);
    if (ebx & bit_RDSEED)
      ache_mc_detected_cpu_features.rdseed = 1;
  }

#if defined (__mc_ACCELERATE__) && defined (__x86_64__)
  struct _mc_cpu_features *f = &ache_mc_detected_cpu_features;
  if (f->aesni && f->pclmul && f->ssse3)
    f->gcm = 1;
  if (f->gcm && osxsave && max >= 7) {
    unsigned int xcr0_lo, xcr0_hi;
    __asm__ volatile ("xgetbv" : "=a" (xcr0_lo), "=d" (xcr0_hi) : "c" (0));
    (void) xcr0_hi;
    if ((xcr0_lo & 0xe6) == 0xe6 && avx && (ebx & bit_AVX2)
        && (ebx & bit_AVX512F) && (ebx & bit_AVX512BW) && (ebx & bit_AVX512VL)
        && (ecx & bit_VAES) && (ecx & bit_VPCLMULQDQ))
      f->gcm = 2;
  }
  if (max >= 7 && (ebx & bit_SHA) && sse41 && f->ssse3)
    f->sha = 1;
  const char *force_sha = getenv ("ACHE_TLS_CRYPTO_SHA256");
  if (force_sha != NULL && strcmp (force_sha, "generic") == 0)
    f->sha = 0;
  const char *force = getenv ("ACHE_TLS_CRYPTO_GCM");
  if (force != NULL) {
    if (strcmp (force, "generic") == 0) {
      f->aesni = 0; f->pclmul = 0; f->ssse3 = 0; f->gcm = 0;
    } else if (strcmp (force, "aesni") == 0) {
      f->gcm = 0;
    } else if (strcmp (force, "clmul") == 0 && f->gcm > 1) {
      f->gcm = 1;
    }
  }
#else
  (void) osxsave;
  (void) avx;
  (void) sse41;
#endif

  return Val_unit;
}
#endif /* _MSC_VER */

#else /* __mc_detect_features__ */

CAMLprim value
ache_mc_detect_cpu_features (__unit ()) {
  return Val_unit;
}

#endif /* __mc_detect_features__ */
