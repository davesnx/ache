# Provenance

Source: https://github.com/davesnx/ocaml-tls at commit
538317676b40052e0044a2fc8d60602d2b7ad7b5: ocaml-tls 2.1.5
(https://github.com/mirleft/ocaml-tls) with the eight patches that remove
record copies, open upstream as mirleft/ocaml-tls#542 to #549.

Files: `lib/*.ml` and `lib/*.mli` in this directory; in `test/`, the unit
tests of `tests/` (readertests, writertests, readerwritertests, regression,
key_derivation, feedback, testlib and the certificates they read). License:
BSD-2-Clause (LICENSE.md).

Changes made in ache, with the ache commits that made them (merge commits
are left out):

- a20ee8d: the copy. `lib/explorator.ml`, an empty file, is not copied.
- a20ee8d: the record ciphers come from `Tls_crypto` (../crypto) in place of
  `Mirage_crypto`: `crypto.ml`, `state.ml`, `handshake_crypto.ml`.
- 30cbe6a, d952d12: the library is installed as `ache-tls.engine` (module
  `Ache_tls_engine`); `ache-tls` holds the module `Tls` (`tls.ml`), which
  re-exports only `Ciphersuite`, `Config`, `Core`, `Engine` and `Packet`, so
  the module stays `Tls`.
- a20ee8d: the tests use Alcotest in place of OUnit2: `>::` is
  `Alcotest.test_case`, `assert_equal` is `Alcotest.check` (with `Testlib.poly`,
  structural equality, or `Testlib.octets`), `assert_failure` is
  `Alcotest.fail`, and a test function takes `()`. `key_derivation` uses
  `Tls_crypto.AES.GCM`.
- a20ee8d: formatted with ache's `.ocamlformat`.
- 5334f90: fixed the CBC record MAC for writes over 16384 bytes: `encrypt` (engine.ml)
  computed the MAC over the whole write, not over the record. The bug is in
  upstream 2.1.5. Test: "CBC writes over 16384 bytes" in `test/cbc_large_write.ml`.
- `test/transcript.ml` checks that the engine writes the same bytes for 8
  cipher suites as before the changes below; its expected digests come from
  the engine at a20ee8d.
- 76c18d1: fewer instructions per record (task 115): `Tracing` (core.ml) and the
  record path of engine.ml make a debug message only when the `tls.tracing`
  source is at level Debug; `handle_raw_record`, `handle_tls`,
  `separate_records` and the TLS 1.3 `decrypt` match on results instead of
  `let*`; `Crypto.aead_nonce` makes the nonce with one copy, without
  `Uncommon.xor`.
- 985e751: TLS 1.3 hashes the transcript once (task 134): `State.transcript` is a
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
- 3ab127a, 11e8965: records into the caller's buffers (task 138): `Engine.handle_record`
  decrypts one complete record into a buffer the caller gives, and
  `Engine.send_application_data_into` encrypts into the caller's output
  buffer; `handle_tls` and `send_application_data` are unchanged. 11e8965:
  an empty write makes no record, `handle_record` refuses the same buffer
  for input and output, and after a failure clears the buffer and stops.
  Test: `test/into.ml`. `Engine.seal_inner_13`, hidden from the documentation,
  lets `test/into.ml` seal a TLS 1.3 record with any inner plaintext.
- e2cf522: fixed the TLS 1.0 client handshake: a client whose highest version is
  TLS 1.0 sends `TLS_EMPTY_RENEGOTIATION_INFO_SCSV` in place of the
  `renegotiation_info` extension, and refused the server's
  `renegotiation_info` answer with `Unsupported_extension`
  (`handshake_client.ml`, `common_server_hello_validation`). RFC 5746
  section 3.4 gives the SCSV the meaning of an empty extension, so the
  answer is now accepted. The bug is in upstream 2.1.5. Test: the TLS 1.0
  suite of `test/into.ml`.
- 9255658: the engine rejects a handshake message that declares more than
  256 KiB (`engine.ml`), so a peer cannot make it buffer 16 MiB. Test:
  `test/regression.ml`.
- dbe7578: a TLS 1.3 CertificateVerify with an RSA-PKCS1 signature scheme
  is rejected (`handshake_common.ml`, RFC 8446 section 4.4.3). Test:
  `test/key_derivation.ml`.
- e95c520: `Config.server` returns `Error`, not `Invalid_argument`, when
  certificate names overlap (`config.ml`). Test: `test/regression.ml`.
- 0cf1810: the client aborts on a HelloRetryRequest for a group it already
  sent a key share for (`handshake_client13.ml`, RFC 8446 section 4.1.4).
  Test: `test/regression.ml`.
- 7c45fb4: `Config.client` returns `Error` for a cached ticket of a session
  before TLS 1.3, where `Engine.client` hit `assert false` (`config.ml`).
  Test: `test/regression.ml`.
- 796ef1a: a TLS 1.2 server does not resume a session for another server
  name (`handshake_server.ml`, RFC 6066 section 3). Test:
  `test/regression.ml`.
- eec7d51: a TLS 1.3 server looks up a PSK ticket once and aborts on a bad
  binder (`handshake_server13.ml`, RFC 8446 section 4.2.11). Test:
  `test/regression.ml`.
- fb30b2b: after a HelloRetryRequest, the client puts `pre_shared_key`
  last, with a binder over the new transcript (`engine.ml`,
  `handshake_client13.ml`, RFC 8446 section 4.2.11). Test:
  `test/regression.ml`.
- 35b3bf5: the second ClientHello recomputes the obfuscated ticket age
  (`engine.ml`, `handshake_client13.ml`, `handshake_common.ml`, RFC 8446
  section 4.1.2). Test: `test/regression.ml`.
- 2639672, 83ca7a9: the engine keeps later handshake fragments in a list,
  joins them once, and joins every 256 pending fragments into one string
  (`engine.ml`, `state.ml`), so 1-byte records do not copy the partial
  message again and keep memory near the message size. Test:
  `test/regression.ml`.
- fb37b9e: ECDHE (X25519, P-256, P-384, P-521) and the engine's own ECDSA
  and Ed25519 signatures use ache's `Tls_ec` (../ec) in place of
  mirage-crypto-ec (`handshake_common.ml`, `handshake_client.ml`,
  `handshake_server.ml`, `handshake_crypto13.ml`, `state.ml`). RSA signing
  and peer verification stay on x509. Tests: `test/ec_certificates.ml`,
  `test/ec_signature.ml`.
- 46af493: without AES instructions (`Tls_crypto.accelerated`), the
  default cipher lists put ChaCha20-Poly1305 first (`config.ml`): the
  portable AES uses lookup tables. Test: `test/default_ciphers.ml`, run as
  is and with `ACHE_TLS_CRYPTO_GCM=generic`.
- 61c9612, 3d68554: `config.mli` documents the replay risk of `zero_rtt`.
- 52a6bfc, 81b4aa8: the loops over records, handshake messages and peer lists
  are tail-recursive (`engine.ml`, `reader.ml`, `handshake_common.ml`,
  `handshake_crypto.ml`), and `assemble_records` has one path for any number of
  records. Test: three PSKs in `test/readerwritertests.ml`.
- 618f088: `Packet.record_header_size` replaces the literal 5, and
  `decrypt`, `handle_record` and the in-place encrypt loops allocate fewer
  closures and wrappers per record. Test: `test/into.ml`.
