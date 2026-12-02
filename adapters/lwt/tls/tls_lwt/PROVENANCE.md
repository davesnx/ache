# Provenance

Source: https://github.com/davesnx/ocaml-tls at commit
538317676b40052e0044a2fc8d60602d2b7ad7b5: ocaml-tls 2.1.5
(https://github.com/mirleft/ocaml-tls) with the eight patches that remove
record copies, open upstream as mirleft/ocaml-tls#542 to #549.

Files: lwt/tls_lwt.ml, lwt/tls_lwt.mli, lwt/x509_lwt.ml, lwt/x509_lwt.mli.
License: BSD-2-Clause (LICENSE.md).

Changes made in ache:

- The library is installed as `ache-lwt-tls.tls-lwt` and uses `Tls` from
  `ache-tls`; the module names (Tls_lwt, X509_lwt) stay the same.
- Formatted with ache's `.ocamlformat`.
