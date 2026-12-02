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
