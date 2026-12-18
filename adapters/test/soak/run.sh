#!/usr/bin/env bash
set -euo pipefail

usage() {
  echo "usage: $0 [RUN...]   RUN is eio, lwt, miou, eio-tls, lwt-tls or miou-tls (default: all)" >&2
  echo "  SOAK_SECONDS  seconds per run (default 20)" >&2
  echo "  SOAK_CONNS    concurrent client connections (default 16)" >&2
  echo "  SOAK_DOMAINS  server domains for eio and miou (default 2)" >&2
  echo "  SOAK_SEED     first seed (default random)" >&2
  echo "  SOAK_POISON   1 fills buffers given back to the pool with 0xa5 (default 1)" >&2
  exit 2
}

case ${1:-} in -h | --help) usage ;; esac

bin=${SOAK_BIN:-_build/default/adapters/test/soak}
seconds=${SOAK_SECONDS:-20}
conns=${SOAK_CONNS:-16}
domains=${SOAK_DOMAINS:-2}
seed=${SOAK_SEED:-$RANDOM}
export ACHE_POOL_POISON=${SOAK_POISON:-1}
runs=("$@")
[ ${#runs[@]} -gt 0 ] || runs=(eio lwt miou eio-tls lwt-tls miou-tls)

port() {
  python3 -c 'import socket; s=socket.socket(); s.bind(("127.0.0.1",0)); print(s.getsockname()[1])'
}

failed=0
for run in "${runs[@]}"; do
  paths=echo,forward,fixed
  case $run in
    eio | lwt) server=(soak_$run.exe); paths=$paths,proxy; tls=0 ;;
    miou) server=(soak_miou.exe); tls=0 ;;
    eio-tls | lwt-tls | miou-tls) server=(soak_tls.exe); tls=1 ;;
    *) usage ;;
  esac
  p=$(port)
  log=$(mktemp)
  if [ $tls = 1 ]; then
    "$bin/${server[0]}" "$p" "${run%-tls}" >"$log" 2>&1 &
  else
    "$bin/${server[0]}" "$p" "$domains" >"$log" 2>&1 &
  fi
  pid=$!
  for _ in $(seq 100); do grep -q ready "$log" && break; sleep 0.1; done
  echo "== $run (seed $seed, ${seconds}s, $conns connections, poison $ACHE_POOL_POISON)"
  if ! SOAK_TLS=$tls "$bin/soak_client.exe" "$p" "$seed" "$seconds" "$conns" "$paths" 2> >(sort | uniq -c | sort -rn | head -20 >&2); then
    failed=1
  fi
  if ! kill -0 $pid 2>/dev/null; then
    echo "server exited early" >&2
    failed=1
  fi
  kill $pid 2>/dev/null || true
  wait $pid 2>/dev/null || true
  grep -v '^ready$' "$log" | grep -v 'proxy: upstream error' | sort | uniq -c | sort -rn | head -10 >&2 || true
  rm -f "$log"
  seed=$((seed + 1))
done
exit $failed
