#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

SWITCH=${AR_SWITCH:-/home/me/workplace/davesnx/ache/.workplace/worktrees/v1}
DUNE="opam exec --switch=$SWITCH -- dune"

$DUNE build --root . @all
$DUNE build --root . --profile=release @all
$DUNE test --root . --force
$DUNE build --root . @fmt

if ! git diff --quiet HEAD -- '*.mli' vendor benchmarks lib_test rfc_test eio_test lwt_test eio_tls_test lwt_tls_test conformance; then
  echo "checks: a file outside the experiment scope changed:" >&2
  git diff --stat HEAD -- '*.mli' vendor benchmarks lib_test rfc_test eio_test lwt_test eio_tls_test lwt_tls_test conformance >&2
  exit 1
fi
