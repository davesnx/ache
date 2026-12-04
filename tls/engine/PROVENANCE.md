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
  `ache-tls` holds the module `Tls` (`tls.ml`), which re-exports only
  `Ciphersuite`, `Config`, `Core`, `Engine` and `Packet`, so the module stays
  `Tls`.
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
- TLS 1.3 hashes the transcript once (task 134): `State.transcript` is a
  running SHA-256 or SHA-384 context, fed once per handshake message
  (`Handshake_crypto13.Transcript`); the TLS 1.3 server and client states
  carry it in place of the log string (the client keeps the string until
  ServerHello, which fixes the hash). `derive_secret`, `finished`, `hs_ctx`,
  `app_ctx`, `exporter`, `resumption` and `early_traffic` take a transcript;
  `hs_ctx` and `app_ctx` finalize it once for both secrets. The server
  derives the client early-traffic context only when it accepts 0-RTT data.
  For SHA-256 suites, HKDF and HMAC use `Tls_crypto.SHA256` in place of
  `kdf.hkdf` and Digestif. Test: `test/handshake13.ml`, whose expected
  output comes from the engine before this change, run with both SHA-256
  paths.
- Records into the caller's buffers (task 138): `Engine.handle_record`
  decrypts one complete record into a buffer the caller gives, and
  `Engine.send_application_data_into` encrypts into the caller's output
  buffer; `handle_tls` and `send_application_data` are unchanged. Test:
  `test/into.ml`.
- Fixed the TLS 1.0 client handshake: a client whose highest version is
  TLS 1.0 sends `TLS_EMPTY_RENEGOTIATION_INFO_SCSV` in place of the
  `renegotiation_info` extension, and refused the server's
  `renegotiation_info` answer with `Unsupported_extension`
  (`handshake_client.ml`, `common_server_hello_validation`). RFC 5746
  section 3.4 gives the SCSV the meaning of an empty extension, so the
  answer is now accepted. The bug is in upstream 2.1.5. Test: the TLS 1.0
  suite of `test/into.ml`.
