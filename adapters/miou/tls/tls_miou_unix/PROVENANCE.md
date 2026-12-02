# Provenance

Source: https://github.com/davesnx/ocaml-tls at commit
538317676b40052e0044a2fc8d60602d2b7ad7b5: ocaml-tls 2.1.5
(https://github.com/mirleft/ocaml-tls) with the eight patches that remove
record copies, open upstream as mirleft/ocaml-tls#542 to #549.

Files: miou/tls_miou_unix.ml, miou/tls_miou_unix.mli. License: BSD-2-Clause
(LICENSE.md).

Changes made in ache:

- The library is installed as `ache-miou-tls.tls-miou-unix` and uses `Tls`
  from `ache-tls`; the module names (Tls_miou_unix) stay the same.
- The record fields `role` and `read_buffer_size` of `Tls_miou_unix.t`,
  which were written but never read (warning 69), are removed.
- Formatted with ache's `.ocamlformat`.
