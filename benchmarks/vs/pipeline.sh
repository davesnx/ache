#!/usr/bin/env bash
# The pipelined row: cost per request of GET /fixed/5 on keep-alive
# connections that pipeline DEPTH requests, for each server and depth.
#
#   benchmarks/vs/pipeline.sh OUT
#
# Runs cost.sh --pipeline DEPTH for every server and depth, ROUNDS times,
# interleaved (a round runs every cell once), and writes each output line to
# OUT/raw/SERVER-DEPTH-ROUND.txt. Then a count round runs the servers whose
# writes bypass write/writev (ache: sendmsg; httpun_eio: io_uring)
# once more with BREAK_AT on their write function, into
# OUT/raw/SERVER-DEPTH-count.txt: the debug exceptions of the breakpoint add
# kernel instructions, so these runs count writes only. At the end it prints a
# table of medians, with the range of the rounds in parentheses, to stdout and
# OUT/table.md.
#
# writes/req is cost.sh's write_calls (httpun_lwt, httpaf_lwt) or the
# break_count of the count round. The request is wrk's GET with only Host, sent DEPTH
# times in one write by wrk.lua.
#
# Environment: as for cost.sh (SERVER_CPU, WRK_CPUS, PORT, NO_BUILD, DURATION,
# OCAMLRUNPARAM, EIO_BACKEND), and
#   SERVERS  servers (eio miou lwt httpun_eio httpun_lwt httpaf_lwt)
#   DEPTHS   pipeline depths (1 4 16)
#   ROUNDS   rounds (3)

set -u
[ $# -eq 1 ] || {
  sed -n '2,/^$/s/^# \{0,1\}//p' "$0" >&2
  exit 2
}
out=$1
here=$(cd "$(dirname "$0")" && pwd)
servers=${SERVERS:-eio miou lwt httpun_eio httpun_lwt httpaf_lwt}
depths=${DEPTHS:-1 4 16}
rounds=${ROUNDS:-3}
mkdir -p "$out/raw" || exit 1

write_function() {
  case $1 in
    eio) echo ache_eio_send_dontwait ;;
    lwt) echo ache_lwt_send_dontwait ;;
    miou) echo ache_miou_sendmsg ;;
    httpun_eio) echo ocaml_uring_submit_writev_native ;;
  esac
}

cell() {
  local server=$1 depth=$2 file=$3
  BREAK_AT=${4:-} "$here/cost.sh" "$server" --pipeline "$depth" /fixed/5 \
    keep-alive >"$file" 2>&1
  echo "$(basename "$file" .txt): $(grep -o 'user_instr=[0-9]*' "$file" ||
    echo failed)" >&2
}

for round in $(seq "$rounds"); do
  for depth in $depths; do
    for server in $servers; do
      cell "$server" "$depth" "$out/raw/$server-$depth-$round.txt"
    done
  done
done
for depth in $depths; do
  for server in $servers; do
    f=$(write_function "$server")
    [ -n "$f" ] && cell "$server" "$depth" "$out/raw/$server-$depth-count.txt" "$f"
  done
done

# Prints "median (min-max)" of field $1 in the files $2...
stat() {
  local key=$1
  shift
  sed -n "s/.* $key=\([0-9.]*\).*/\1/p" "$@" | sort -g | awk '
    { v[NR] = $1 }
    END {
      if (NR == 0) { printf "failed"; exit }
      m = NR % 2 ? v[(NR + 1) / 2] : (v[NR / 2] + v[NR / 2 + 1]) / 2
      if (v[1] == v[NR]) printf "%g", m
      else printf "%g (%g-%g)", m, v[1], v[NR]
    }'
}

{
  echo "| server | depth | user instr | kernel instr | user cycles | kernel cycles | minor words | writes/req |"
  echo "|---|---|---|---|---|---|---|---|"
  for server in $servers; do
    for depth in $depths; do
      files=()
      for round in $(seq "$rounds"); do
        f=$out/raw/$server-$depth-$round.txt
        grep -q user_instr= "$f" && files+=("$f")
      done
      if [ ${#files[@]} -eq 0 ]; then
        echo "| $server | $depth | failed | | | | | |"
        continue
      fi
      if [ -n "$(write_function "$server")" ]; then
        writes=$(stat break_count "$out/raw/$server-$depth-count.txt")
      else
        writes=$(stat write_calls "${files[@]}")
      fi
      echo "| $server | $depth | $(stat user_instr "${files[@]}") | $(stat kernel_instr "${files[@]}") | $(stat user_cycles "${files[@]}") | $(stat kernel_cycles "${files[@]}") | $(stat minor_words "${files[@]}") | $writes |"
    done
  done
} | tee "$out/table.md"
