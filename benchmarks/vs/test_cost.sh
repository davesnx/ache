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
  "$here/cost.sh" lwt "$@" keep-alive >"$tmp/out" 2>"$tmp/err"
}

sample /fixed/5 || fail "valid workload failed"
[ "$(grep -c '^server=' "$tmp/out")" = 1 ] || fail "expected one sample"

if sample /missing; then
  fail "accepted a missing route"
fi
grep -q 'Non-2xx' "$tmp/err" || fail "missing HTTP error diagnostic"
[ ! -s "$tmp/out" ] || fail "emitted a sample for a failed workload"

sample --ws 65536 /ws || fail "valid WebSocket workload failed"
[ "$(grep -c '^server=' "$tmp/out")" = 1 ] || fail "expected one WebSocket sample"

# cost.sh raises the server's limit, but only some of the 64 clients can open sockets.
if (ulimit -Sn 48 && NO_BUILD=1 sample --ws 65536 /ws); then
  fail "accepted a partial WebSocket workload"
fi
grep -q 'ws_load: worker failed' "$tmp/err" || fail "missing WebSocket worker diagnostic"
if grep -q '^Requests/sec:' "$tmp/err"; then
  fail "reported a rate for a partial WebSocket workload"
fi
[ ! -s "$tmp/out" ] || fail "emitted a sample for a partial WebSocket workload"
