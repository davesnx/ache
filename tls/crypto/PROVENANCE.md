# Provenance

Source: https://github.com/mirage/mirage-crypto at tag v2.4.1 (commit
1712bcb7b0b42ec3b67b3948d0e34b20beaf349b).

Files: `src/` (the `mirage-crypto` library and its C files in
`src/native/`), `config/cfg.ml`, and in `test/` the symmetric cipher tests
of `tests/` (test_base, test_cipher, test_common, test_symmetric_runner).
License: ISC (LICENSE.md); the notices of some C files are in LICENSE-C.md.

Changes made in ache, so that this copy links into one program with the
mirage-crypto of opam (used by x509, mirage-crypto-rng, -pk and -ec):

- Module `Mirage_crypto` is `Tls_crypto` (`src/tls_crypto.ml`,
  `src/tls_crypto.mli`); the library is `tls_crypto`, installed as
  `ache-tls.crypto`.
- Every C global symbol and OCaml external name `mc_*` is `ache_mc_*`.
- `src/native/entropy_cpu_stubs.c` and its call at start-up are removed:
  random numbers come from the mirage-crypto-rng of opam.
- `Uncommon.invalid_arg` messages start with `Tls_crypto:`.
- `c_flags` in the dev profile add `cflags_warn.sexp` to `:standard`
  instead of replacing it (the flags lost `-fPIC`).
- The tests use `Tls_crypto` and Alcotest in place of `Mirage_crypto` and
  OUnit2: `assert_oct_equal` and `assert_equal` are `Alcotest.check`,
  `assert_raises` is `Alcotest.check_raises`, `assert_bool` is
  `Alcotest.(check bool)`, each list of cases is numbered by
  `Test_common.numbered`, a test function takes `()`, and the expected
  messages start with `Tls_crypto:`.
- Formatted with ache's `.ocamlformat`.
- AES-GCM has a faster path, written for ache (not from mirage-crypto):
  `src/native/gcm_fast.c` computes the counter blocks, the keystream, GHASH
  and the tag in one call, with AES-NI and PCLMULQDQ (8 blocks at a time) or
  with VAES and VPCLMULQDQ on AVX-512 (16 blocks at a time).
  `detect_cpu_features.c` sets `gcm` (0, 1 or 2) from CPUID and XGETBV.
  On arm64 with the AES and PMULL instructions (HWCAP on Linux, always on
  macOS), the 8-block code runs through `src/native/arm64_crypto.h`, which
  defines the SSE and AES-NI intrinsics that it uses with NEON ones, and
  `aes_aesni.c` makes the key schedule and encrypts single blocks the same way.
  `Modes.GCM_of` takes a second argument, `Block.GCM_accel`, and uses it when
  the key was made with a fast path; `AES.Core` shows its key types inside
  `cipher_block.ml`. The other paths stay as fallbacks. On other
  architectures, and without `-DACCELERATE`, `gcm_fast.c` compiles to stubs
  that report path 0. The environment variable `ACHE_TLS_CRYPTO_GCM` is read
  once, by `ache_mc_detect_cpu_features` at start-up, and can only lower the
  path: `avx512` (the best path the CPU has), `clmul` (AES-NI with
  PCLMULQDQ), `aesni` (mirage-crypto's AES-NI and PCLMULQDQ code) or
  `generic` (no CPU extension, for every cipher of this library; SHA-256 has
  its own switch, `ACHE_TLS_CRYPTO_SHA256`). On arm64, `aesni` is the same as
  `generic`. Other values are ignored. The C function `ache_mc_gcm_impl` returns the active GCM path
  (0, 1 or 2); it is not in `tls_crypto.mli`, and only the tests use it.
- `test/test_gcm_diff.ml` compares AES-GCM with opam's mirage-crypto on
  random input, once for each path, and prints the speed of both on 16 KiB;
  `bench/bench_gcm.ml` runs AES-GCM in a
  loop for `perf stat`.
- ChaCha20-Poly1305 is written for ache (not from mirage-crypto):
  `src/native/chacha20_poly1305.c` seals or opens one record in one C call,
  on the block function of `chacha_generic.c` and the Poly1305 code of
  `poly1305-donna-64.h`, with AVX2 or AVX-512 on x86_64
  (`__builtin_cpu_supports`) and generic C elsewhere. The environment
  variable `ACHE_TLS_CRYPTO_CHACHA` (`generic` or `avx2`), read at start-up,
  lowers the path. `test/test_chacha_diff.ml` compares it with opam's
  mirage-crypto, once for each path.
- The ChaCha20 block function (`chacha_generic.c`) and `xor_into`
  (`misc.c`, `misc_sse.c`) write to `dst` through `memcpy`, not
  through a `uint32_t *` or `uint64_t *` cast: TLS records are encrypted at
  an odd offset, and an unaligned store is undefined behavior in C.
- The GCM counter functions (`misc.c`, `misc_sse.c`) write each counter
  block through `memcpy`.
- The generic GHASH on 64-bit CPUs (`ghash_generic.c`, used without
  PCLMULQDQ, such as on aarch64) is `br_ghash_ctmul64` of BearSSL
  (https://www.bearssl.org/git/BearSSL, `src/hash/ghash_ctmul64.c` at commit
  7bea48e5e850ab4cafbe68d3765cdaba13a86d6f, MIT license, LICENSE-C.md), not
  mirage-crypto's table code. Its key is the 16 bytes of H, where the table
  was 64 KiB in the OCaml heap for each key: TLS 1.3 key updates filled the
  major heap (1,000 key updates allocated 24.6 million words). It runs in
  constant time, with no table lookups that depend on secret data. On
  x86-64, AES-GCM on the generic path is about 24% slower (AES-128, 16 KiB
  records: 378 to 287 MB/s), and making a key costs 0.09 µs instead of
  5 µs. `test/test_gcm_diff.ml` fails when making a key costs more than
  100 µs.
- SHA-256, written for ache (not from mirage-crypto, task 134):
  `src/sha256.ml` (`Tls_crypto.SHA256`: a persistent running hash, HMAC,
  HKDF) on the block function of `src/native/sha256.c`, portable C or the
  x86-64 SHA extensions. `detect_cpu_features.c` sets `sha` when CPUID leaf 7
  reports SHA and leaf 1 SSSE3 and SSE4.1; the environment variable
  `ACHE_TLS_CRYPTO_SHA256=generic`, read at start-up, selects the portable
  code (other values are ignored). On other architectures, and without
  `-DACCELERATE`, only the portable code is compiled. `test/test_sha256.ml`
  checks FIPS 180-4, RFC 4231 and RFC 5869 vectors and compares with
  Digestif on random input of 0 to 10000 bytes, once for each path.
- `Uncommon.invalid_arg` formats with `Format.kasprintf`, not the shared
  `Format.str_formatter`, so a message raised on any domain but the first
  keeps its text.
- Code that the TLS engine does not use is removed: ECB, the public CTR mode
  (GCM keeps its own counter mode), ARC4, the `Poly1305` module,
  `Chacha20.crypt`, ChaCha20 with an 8-byte nonce or a 16-byte key, and the
  `authenticate_encrypt_tag` and `authenticate_decrypt_tag` functions, with
  `chacha.c`, `poly1305-donna.c` and their tests. `Chacha20` takes only
  32-byte keys and 12-byte nonces, and raises `Invalid_argument` for others.
- The C code for 32-bit platforms and MSVC is removed (`ghash_ctmul.c`,
  `poly1305-donna-32.h` and branches of the other files), and so is the code
  of `aes_generic.c` for builds without `FULL_UNROLL`, which was always
  defined. `mirage_crypto.h` stops with `#error` on these platforms.
- CBC, CCM, 3DES and AES decryption are removed (`ccm.ml`, `des_generic.c`,
  and parts of `cipher_block.ml`, `aes_generic.c` and `aes_aesni.c`) with
  their tests: the engine uses only AES-GCM and ChaCha20-Poly1305, and GCM
  needs only the encryption direction of AES.
