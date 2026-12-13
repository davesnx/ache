#!/usr/bin/env bash
set -eu

here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export COUNTER=callgrind DURATION=4

fail() {
  echo "test_cost.sh: $1" >&2
  cat "$tmp/out" "$tmp/err" >&2
  exit 1
}

sample() {
  "$here/cost.sh" lwt "$1" keep-alive >"$tmp/out" 2>"$tmp/err"
}

sample /fixed/5 || fail "valid workload failed"
[ "$(grep -c '^server=' "$tmp/out")" = 1 ] || fail "expected one sample"

if sample /missing; then
  fail "accepted a missing route"
fi
grep -q 'Non-2xx' "$tmp/err" || fail "missing HTTP error diagnostic"
[ ! -s "$tmp/out" ] || fail "emitted a sample for a failed workload"
