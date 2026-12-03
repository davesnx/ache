#ifndef ACHE_EC_CPU_H
#define ACHE_EC_CPU_H

#if defined(__x86_64__) && defined(__GNUC__) && !defined(_MSC_VER)
#define HAVE_EC_CPU 1
#if defined(__ELF__) || defined(__APPLE__)
#define HAVE_CURVE25519_ADX 1
#endif

#include <cpuid.h>
#include <stdlib.h>
#include <string.h>

#define EC_CPU_MULX 1
#define EC_CPU_ADX 2

static int ec_cpu;

/* CPUID leaf 7, subleaf 0, EBX: bit 8 is BMI2 (MULX), bit 19 is ADX (ADCX,
   ADOX) (Intel SDM vol. 2A, CPUID). EC_CPU_ADX needs both.
   ACHE_TLS_CRYPTO_EC=generic selects the portable code; other values are
   ignored. */
__attribute__((constructor)) static void ec_cpu_detect(void)
{
	unsigned int a, b, c, d;
	if (__get_cpuid_count(7, 0, &a, &b, &c, &d)) {
		if ((b >> 8) & 1)
			ec_cpu |= EC_CPU_MULX;
		if (((b >> 8) & 1) && ((b >> 19) & 1))
			ec_cpu |= EC_CPU_ADX;
	}
	const char *force = getenv("ACHE_TLS_CRYPTO_EC");
	if (force != NULL && strcmp(force, "generic") == 0)
		ec_cpu = 0;
}
#endif

#endif
