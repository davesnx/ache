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

wait_ready() {
  local i line
  for ((i = 0; i < 100; i++)); do
    kill -0 "$server_pid" 2>/dev/null || return 1
    if line=$(grep -m1 '^ready ' "$log"); then
      port=${line#ready }
      [[ $port =~ ^[1-9][0-9]{0,4}$ && $port -le 65535 ]] || return 1
      return 0
    fi
    sleep 0.1
  done
  return 1
}

cleanup() {
  local pid
  for pid in "${client_pid:-}" "${server_pid:-}"; do
    [ -n "$pid" ] || continue
    kill -s "$1" "$pid" 2>/dev/null || true
    wait "$pid" 2>/dev/null || true
  done
  if [ -n "${log:-}" ]; then
    grep -vE '^(ready [0-9]+$|proxy: upstream error)' "$log" | sort | uniq -c | sort -rn | head -10 >&2 || true
    rm -f "$log"
  fi
  unset client_pid server_pid log
}

unset client_pid server_pid log
trap 'cleanup KILL' EXIT
trap 'exit 129' HUP
trap 'exit 130' INT
trap 'exit 143' TERM

failed=0
for run in "${runs[@]}"; do
  paths=echo,forward,fixed
  server="soak_$run.exe"
  arg=$domains
  tls=0
  case $run in
    eio | lwt) paths=$paths,proxy ;;
    miou) ;;
    eio-tls | lwt-tls | miou-tls) server=soak_tls.exe; arg=${run%-tls}; tls=1 ;;
    *) usage ;;
  esac
  log=$(mktemp)
  "$bin/$server" 0 "$arg" >"$log" 2>&1 &
  server_pid=$!
  if wait_ready; then
    echo "== $run (seed $seed, ${seconds}s, $conns connections, poison $ACHE_POOL_POISON)"
    SOAK_TLS=$tls "$bin/soak_client.exe" "$port" "$seed" "$seconds" "$conns" "$paths" 2> >(sort | uniq -c | sort -rn | head -20 >&2) &
    client_pid=$!
    wait "$client_pid" || failed=1
    client_pid=
    if ! kill -0 "$server_pid" 2>/dev/null; then
      echo "$run: server exited early" >&2
      failed=1
    fi
  else
    echo "$run: server did not report a listening port" >&2
    failed=1
  fi
  cleanup TERM
  seed=$((seed + 1))
done
exit $failed
