# Provenance

Source: https://github.com/mirage/mirage-crypto at tag v2.4.1 (commit
1712bcb7b0b42ec3b67b3948d0e34b20beaf349b).

Files: `ec/` (the `mirage-crypto-ec` library: `src/tls_ec.ml`,
`src/tls_ec.mli`, and the C files of `ec/native/` in `src/native/`),
`ec/gen_tables/gen_tables.ml`, `ec/implementation.mld`, and in `test/` the
elliptic curve tests of `tests/`: `test_ec.ml`, `test_ec_wycheproof.ml`,
`wycheproof/wycheproof.ml` and the Wycheproof vectors that
`test_ec_wycheproof` reads (`ecdh_secp*_test.json`, `ecdsa_secp*_test.json`,
`x25519_test.json`, `eddsa_test.json`). `tests/ecdh_secp224r1_test.json` is
not copied: no upstream test reads it, and the library has no P-224.

License: MIT for mirage-crypto-ec and for the fiat-crypto files `*_64.h`;
ISC for the BoringSSL code in `curve25519_stubs.c`,
`curve25519_tables.h` and `point_operations.h`. Both are in LICENSE.md
(`licenses/LICENSE.md.mirage-crypto-ec` upstream). `src/native/README.md`
names the fiat-crypto commit of `inversion_template.h`.

Changes made in ache, so that this copy links into one program with the
mirage-crypto-ec of opam (used by x509 and ache-tls.engine):

- Module `Mirage_crypto_ec` is `Tls_ec`; the library is `tls_ec`, installed
  as `ache-tls.ec`.
- Every C global symbol and OCaml external name `mc_*` is `ache_mc_*` (75
  functions).
- The C files include `mirage_crypto.h` from `tls/crypto/src/native`, and
  the C flags come from `tls/crypto/config/cfg.exe`. `c_flags` in the dev
  profile add `cflags_warn.sexp` to `:standard` instead of replacing it.
- The unused functor parameter of `K_gen` is `_` (warning 67).
- The precomputed tables `p*_tables_64.h` stay checked in, as upstream;
  `gen_tables/gen_tables.exe` prints them (`gen_tables.exe p256 64`).
- The tests use `Tls_ec` in place of `Mirage_crypto_ec`. `test_ec.ml` has
  its own `of_hex` in place of `Test_common`. `wycheproof.ml` reads the JSON
  files with a small parser and only the fields the tests use, in place of
  yojson and ppx_deriving_yojson; it has no `.mli`.
- Formatted with ache's `.ocamlformat`.
- `test/test_ec_diff.ml` is written for ache (not from mirage-crypto-ec): it
  links `Tls_ec` and opam's `Mirage_crypto_ec` into one program and compares
  them on random keys and messages: public keys, RFC 6979 ECDSA signatures,
  ECDSA signatures with random `k` verified by the other library, ECDH and
  X25519 shared secrets, and Ed25519 public keys and signatures. It also
  calls the C inversion functions of P-256 of both libraries directly, and
  compares X25519 public keys with opam's and with the ladder on the base
  point.
- P-256 field and scalar inversion (`ache_mc_p256_inv`,
  `ache_mc_np256_inv` in `p256_stubs.c` and `np256_stubs.c`) use Fermat's
  little theorem, x^(p-2) and x^(n-2), with a fixed sequence of fiat-crypto
  multiplications and squarings, in place of the divstep inversion of
  `inversion_template.h`. The result is the same (x^-1 * R, and 0 for 0).
  The divstep inversion is replaced by these Fermat chains, so the
  generated functions that only it used are removed by hand (C warnings
  are errors, and these static functions became unused):
  - `p256_64.h`: `fiat_p256_opp`, `fiat_p256_msat`,
    `fiat_p256_divstep_precomp`, `fiat_p256_divstep`.
  - `np256_64.h`: `fiat_np256_opp`, `fiat_np256_msat`,
    `fiat_np256_divstep_precomp`, `fiat_np256_divstep`,
    `fiat_np256_selectznz`.
  The header comments still show the original fiat-crypto command. P-384
  and P-521 still use the divstep code of `inversion_template.h`.
- X25519 public keys (`ache_mc_x25519_public` in `curve25519_stubs.c`) use
  the fixed-base scalar multiplication of Ed25519 (`x25519_ge_scalarmult_base`)
  and the map u = (Z + Y) / (Z - Y), as BoringSSL's
  `X25519_public_from_private` does, in place of the Montgomery ladder on
  the base point.
- `x25519_ge_scalarmult_base` (X25519 public keys, Ed25519 public keys and
  signatures) uses BoringSSL's large base-point table in place of the small
  one (`OPENSSL_SMALL`): the table `k25519Precomp` (`curve25519_tables.h`)
  and the functions `negative`, `table_select`, `x25519_ge_scalarmult_base`
  and `fe_copy_ll` are copied from BoringSSL commit
  c47bfce062cc5a1b462176be626338224ae2a346 (2021-01-20, the commit of the
  other curve25519 code here), ISC license (LICENSE.md), from
  https://raw.githubusercontent.com/google/boringssl/c47bfce062cc5a1b462176be626338224ae2a346/crypto/curve25519/curve25519_tables.h
  (lines 144-7634) and
  https://raw.githubusercontent.com/google/boringssl/c47bfce062cc5a1b462176be626338224ae2a346/crypto/curve25519/curve25519.c
  (lines 786-870, and 320-322 for `fe_copy_ll`), with
  `BORINGSSL_CURVE25519_64BIT` renamed `ARCH_64BIT`, `OPENSSL_memmove`
  replaced by `memmove`, and `x25519_ge_scalarmult_base` made `static`. The small table `k25519SmallPrecomp`,
  `x25519_ge_scalarmult_small_precomp` and `fe_mul_llt` (used only there)
  are removed.
- P-256 field and scalar multiplication on x86-64 with GCC or Clang: when
  CPUID reports BMI2 at program start, `fiat_p256_mul`, `fiat_p256_square`
  and `fiat_np256_mul` are replaced in `p256_stubs.c` and `np256_stubs.c`
  by a Montgomery multiplication written for ache with MULX
  (`mont_mulx.h`), which gives the same results; other CPUs and platforms
  use the fiat-crypto code as before.
- X25519 shared secrets on x86-64 (ELF or Mach-O, GCC or Clang): when CPUID
  reports BMI2 and ADX, `ache_mc_x25519_scalar_mult_generic` runs
  `x25519_scalar_mult_adx` (4 x 64-bit limbs, field multiplication and
  squaring in CryptOpt-generated assembly verified with fiat-crypto) in
  place of `x25519_scalar_mult_generic`; other CPUs and platforms use the C
  code as before. Copied from BoringSSL commit
  164b86dccd40f4a6d6104b21cecc30a4aa9f836a (2023-08-29), where
  `third_party/fiat` is under the MIT license of fiat-crypto (LICENSE.md):
  - https://raw.githubusercontent.com/google/boringssl/164b86dccd40f4a6d6104b21cecc30a4aa9f836a/third_party/fiat/asm/fiat_curve25519_adx_mul.S
    and `.../fiat_curve25519_adx_square.S`, as
    `src/native/fiat_curve25519_adx_{mul,square}.S`: the
    `openssl/asm_base.h` include and its `OPENSSL_X86_64` guard are
    replaced by `__x86_64__`, `_CET_ENDBR` is defined in the file
    (`endbr64` when `__CET__`), the symbols are renamed
    `ache_fiat_curve25519_adx_{mul,square}`, and a `.note.GNU-stack`
    section is added on ELF.
  - https://raw.githubusercontent.com/google/boringssl/164b86dccd40f4a6d6104b21cecc30a4aa9f836a/third_party/fiat/curve25519_64_adx.h,
    lines 1-544 (up to `x25519_scalar_mult_adx`), as
    `src/native/curve25519_64_adx.h`: prototypes for the two assembly
    functions, `OPENSSL_memcpy` replaced by `memcpy`,
    `x25519_scalar_mult_adx` made `static`, and `unsigned __int128`
    written through an `__extension__` typedef (`-Wpedantic`). The
    fixed-base part of that file (lines 545-690) is not copied: it reads a
    byte-encoded `k25519Precomp`, and X25519 public keys use the table
    above.
  `src/dune` assembles the two `.S` files with `%{cc}` and adds them as
  `extra_objects`; on other architectures they assemble to empty objects.
  MSVC is not supported (ache supports Linux and macOS; `cl` cannot assemble
  these files, and the curve25519 constants already assumed a 64-bit GCC or
  Clang build). With `__CET__` they include `<cet.h>`, as
  BoringSSL's `asm_base.h` does, so CET builds keep their property note.
- CPU detection is in `ec_cpu.h`: a constructor reads CPUID leaf 7 (BMI2
  for P-256, BMI2 and ADX for X25519) at program start, once in each C file
  that includes it (all get the same result). The
  environment variable `ACHE_TLS_CRYPTO_EC`, read there, can only lower the
  path: `generic` selects the portable code for both; other values are
  ignored. The C function `ache_mc_ec_impl` returns the active paths (bit 0:
  P-256 MULX, bit 1: X25519 ADX); it is not in `tls_ec.mli`, and only the
  tests use it. `test/ec_path.ml` prints the paths and fails when
  `ACHE_TLS_CRYPTO_EC=generic` did not take effect; `test/dune` runs
  `test_ec`, `test_ec_wycheproof` and `test_ec_diff` a second time with
  `ACHE_TLS_CRYPTO_EC=generic`.
- `bench/bench_ec.ml` is written for ache: it runs one operation N times
  with this library or opam's mirage-crypto-ec, for `perf stat`.
- The 32-bit code is removed: the fiat-crypto files `*_32.h`, the tables
  `p*_tables_32.h`, the 32-bit branches of `curve25519_stubs.c` and
  `curve25519_tables.h`, and the 32-bit output of `gen_tables.ml`. ache
  needs OCaml 5 on a 64-bit platform and does not support MSVC. Each
  `*_stubs.c` includes its `*_64.h` file and fails to compile with
  `#error` when `ARCH_64BIT` is not defined or `_MSC_VER` is defined.
