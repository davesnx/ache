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

License: MIT for mirage-crypto-ec and for the fiat-crypto files `*_32.h` and
`*_64.h`; ISC for the BoringSSL code in `curve25519_stubs.c`,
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
- The precomputed tables `p*_tables_{32,64}.h` stay checked in, as upstream;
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
  X25519 shared secrets, and Ed25519 public keys and signatures.
