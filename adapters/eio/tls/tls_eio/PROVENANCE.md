# Provenance

Source: https://github.com/davesnx/ocaml-tls at commit
538317676b40052e0044a2fc8d60602d2b7ad7b5: ocaml-tls 2.1.5
(https://github.com/mirleft/ocaml-tls) with the eight patches that remove
record copies, open upstream as mirleft/ocaml-tls#542 to #549.

Files: eio/tls_eio.ml, eio/tls_eio.mli, eio/x509_eio.ml, eio/x509_eio.mli.
License: BSD-2-Clause (LICENSE.md).

Changes made in ache:

- The library is installed as `ache-eio-tls.tls-eio` and uses `Tls` from
  `ache-tls`; the module names (Tls_eio, X509_eio) stay the same.
- Formatted with ache's `.ocamlformat`.
