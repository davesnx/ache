#!/usr/bin/env bash
# Per-request cost of the ache servers, for the benchmark history.
#
#   benchmarks/vs/history.sh [--markdown FILE] [PATTERN]
#
# Runs each case below with `COUNTER=callgrind cost.sh` (instructions counted
# by Valgrind, GC words from the server's SIGUSR1 snapshots) and prints a JSON
# array for github-action-benchmark (tool customSmallerIsBetter): for each
# case, instructions per request (instr/req), and minor and promoted words per
# request (words/req). --markdown also writes the numbers as a Markdown table
# to FILE. PATTERN, an extended regular expression, keeps the cases whose
# name matches it, such as 'eio' or 'close'.
#
# Cases, on lwt, eio and miou, with the default timeouts:
#   /fixed/5 keep-alive       GET /fixed/5, wrk's request (Host only)
#   /fixed/5 close            same with Connection: close on each request
#   browser head keep-alive   GET /fixed/5 with 11 fields (--profile browser)
#   POST 64 KiB /sink         a 65536-byte body with content-length
#   WebSocket 64 KiB echo     65536-byte binary messages (--ws 65536)
#
# A case that fails is run once more; if it fails again the script goes on
# with the others and exits with 1. cost.sh writes to this script's stderr,
# so a failed case shows why: when the server gives no counters, its exit
# status and the last lines of its stderr.
#
# Environment: SERVER_CPU and WRK_CPUS (required), PORT, NO_BUILD and DUNE,
# as for cost.sh. EIO_BACKEND is linux (io_uring) here. DURATION is 20 here:
# with a window of 18 s, three runs of a case agree within 1% on instructions
# and minor words, and within a few percent on promoted words (up to 14% with
# 8 s). A run takes about 7 min.
# Needs valgrind, wrk, taskset and curl.

set -u

usage() {
  sed -n '2,/^$/s/^# \{0,1\}//p' "$0" >&2
  exit 2
}

markdown=
pattern=
while [ $# -gt 0 ]; do
  case $1 in
    --markdown)
      [ $# -ge 2 ] || usage
      markdown=$2
      shift 2
      ;;
    -*) usage ;;
    *)
      [ -z "$pattern" ] || usage
      pattern=$1
      shift
      ;;
  esac
done

: "${SERVER_CPU:?SERVER_CPU is required (one CPU)}"
: "${WRK_CPUS:?WRK_CPUS is required (a CPU list)}"

export DURATION=${DURATION:-20}
# Without EIO_BACKEND, Eio falls back to its posix backend when io_uring does
# not start, without an error, and the eio numbers would jump (about +35%
# instructions on /fixed/5). linux makes the eio cases fail instead.
export EIO_BACKEND=${EIO_BACKEND:-linux}

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)

if [ "${NO_BUILD:-}" != 1 ]; then
  (cd "$root" && ${DUNE:-dune} build --root . --profile release \
    benchmarks/vs/server_ache_lwt.exe benchmarks/vs/server_ache_eio.exe \
    benchmarks/vs/server_ache_miou.exe benchmarks/vs/ws_load.exe) || exit 1
fi

# name|cost.sh arguments after SERVER
cases=(
  "/fixed/5 keep-alive|/fixed/5 keep-alive"
  "/fixed/5 close|/fixed/5 close"
  "browser head keep-alive|--profile browser /fixed/5 keep-alive"
  "POST 64 KiB /sink|--body 65536 /sink keep-alive"
  "WebSocket 64 KiB echo|--ws 65536 /ws keep-alive"
)

field() { echo "$1" | tr ' ' '\n' | sed -n "s/^$2=//p"; }

json=()
rows=()
failed=0
for server in lwt eio miou; do
  for case in "${cases[@]}"; do
    name="$server ${case%%|*}"
    read -r -a args <<<"${case#*|}"
    if [ -n "$pattern" ] && ! [[ $name =~ $pattern ]]; then continue; fi
    line=
    for attempt in 1 2; do
      echo "history.sh: $name (attempt $attempt)" >&2
      if line=$(COUNTER=callgrind NO_BUILD=1 "$here/cost.sh" "$server" "${args[@]}") &&
          [[ $line == server=* && $line != *$'\n'* ]]; then
        break
      fi
      line=
    done
    if [ -z "$line" ]; then
      echo "history.sh: $name failed" >&2
      failed=1
      continue
    fi
    echo "$line" >&2
    instr=$(field "$line" user_instr)
    minor=$(field "$line" minor_words)
    promoted=$(field "$line" promoted_words)
    extra="requests=$(field "$line" requests)"
    extra+=" minor_gcs=$(field "$line" minor_gcs)"
    extra+=" major_gcs=$(field "$line" major_gcs)"
    for metric in "instructions|instr/req|$instr" \
      "minor words|words/req|$minor" "promoted words|words/req|$promoted"; do
      IFS='|' read -r label unit value <<<"$metric"
      json+=("$(printf '{"name": "%s - %s", "unit": "%s", "value": %s, "extra": "%s"}' \
        "$name" "$label" "$unit" "$value" "$extra")")
    done
    rows+=("| $name | $instr | $minor | $promoted | $(field "$line" requests) |")
  done
done

{
  echo "["
  for i in "${!json[@]}"; do
    sep=,
    [ "$i" -eq $((${#json[@]} - 1)) ] && sep=
    echo "  ${json[$i]}$sep"
  done
  echo "]"
}

if [ -n "$markdown" ]; then
  {
    echo "| Case | Instructions/req | Minor words/req | Promoted words/req | Requests |"
    echo "|---|---:|---:|---:|---:|"
    for row in "${rows[@]}"; do echo "$row"; done
  } >"$markdown"
fi

exit "$failed"
