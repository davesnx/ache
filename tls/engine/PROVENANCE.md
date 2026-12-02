# Provenance

Source: https://github.com/davesnx/ocaml-tls at commit
538317676b40052e0044a2fc8d60602d2b7ad7b5: ocaml-tls 2.1.5
(https://github.com/mirleft/ocaml-tls) with the eight patches that remove
record copies, open upstream as mirleft/ocaml-tls#542 to #549.

Files: `lib/*.ml` and `lib/*.mli` in this directory; in `test/`, the unit
tests of `tests/` (readertests, writertests, readerwritertests, regression,
key_derivation, feedback, testlib and the certificates they read). License:
BSD-2-Clause (LICENSE.md).

Changes made in ache:

- `lib/explorator.ml`, an empty file, is not copied.
- The record ciphers come from `Tls_crypto` (../crypto) in place of
  `Mirage_crypto`: `crypto.ml`, `state.ml`, `handshake_crypto.ml`.
- The library is installed as `ache-tls.engine` (module `Ache_tls_engine`);
  `ache-tls` holds the module `Tls` (`tls.ml`), which includes it, so the
  module stays `Tls`.
- The tests use Alcotest in place of OUnit2: `>::` is
  `Alcotest.test_case`, `assert_equal` is `Alcotest.check` (with `Testlib.poly`,
  structural equality, or `Testlib.octets`), `assert_failure` is
  `Alcotest.fail`, and a test function takes `()`. `key_derivation` uses
  `Tls_crypto.AES.GCM`.
- Formatted with ache's `.ocamlformat`.
- Fixed the CBC record MAC for writes over 16384 bytes: `encrypt` (engine.ml)
  computed the MAC over the whole write, not over the record. The bug is in
  upstream 2.1.5. Test: "CBC writes over 16384 bytes" in `test/ktls.ml`.
- `Engine.Ktls` (engine.ml, engine.mli) exports the traffic keys of one
  direction for Linux kernel TLS and leaves that direction's records to the
  kernel: the state then exchanges plaintext records in that direction. An
  AEAD state keeps its cipher and raw key (`state.ml`, `crypto.ml`) for
  that export. Tests: `test/ktls.ml`, `test/ktls_layout.ml` (Linux: checks
  the bytes against `linux/tls.h`), and `test/transcript.ml`, whose
  expected digests come from the engine before this change.
- Fewer instructions per record (task 115): `Tracing` (core.ml) and the
  record path of engine.ml make a debug message only when the `tls.tracing`
  source is at level Debug; `handle_raw_record`, `handle_tls`,
  `separate_records` and the TLS 1.3 `decrypt` match on results instead of
  `let*`; `Crypto.aead_nonce` makes the nonce with one copy, without
  `Uncommon.xor`.
