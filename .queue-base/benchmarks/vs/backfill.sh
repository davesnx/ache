#!/usr/bin/env bash
# Builds the ache bench servers of this tree's benchmarks/vs against an older
# commit, so history.sh can measure it.
#
#   benchmarks/vs/backfill.sh COMMIT DIR
#
# Writes the files of COMMIT to DIR, replaces DIR/benchmarks/vs with this
# tree's, and builds server_ache_{lwt,eio,miou}.exe and ws_load.exe in the
# release profile. Older ache trees lack some API the servers use; the build
# is retried after each of these changes, only as needed:
# - no WebSocket (before PR #2), or one without on_pong: the WebSocket echo is
#   dropped (/ws answers 404 and the WebSocket cases fail);
# - a server without some ?X_timeout argument: the "?X_timeout:off" argument
#   is dropped. history.sh keeps the default timeouts, so those arguments are
#   None there and dropping them changes nothing.
# Run it from the repository, under `opam exec --` or an opam env.

set -uo pipefail

[ $# -eq 2 ] || { sed -n '2,/^$/s/^# \{0,1\}//p' "$0" >&2; exit 2; }
commit=$1
dir=$2
here=$(cd "$(dirname "$0")" && pwd)

rm -rf "$dir"
mkdir -p "$dir"
git archive "$commit" | tar -x -C "$dir"
rm -rf "$dir/benchmarks/vs"
cp -R "$here" "$dir/benchmarks/vs"
rm -rf "$dir/benchmarks/vs/_build"

targets="benchmarks/vs/server_ache_lwt.exe benchmarks/vs/server_ache_eio.exe
  benchmarks/vs/server_ache_miou.exe benchmarks/vs/ws_load.exe"

build() {
  # shellcheck disable=SC2086
  (cd "$dir" && ${DUNE:-dune} build --root . --profile release $targets 2>&1)
}

drop_websocket() {
  python3 - "$dir/benchmarks/vs/vs_ache.ml" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
i = s.index('  let echo ws =')
j = s.index('end\n\nmodule Handler')
open(p, 'w').write(s[:i] + '  let websocket_echo = None\n' + s[j:])
PY
}

# Drops the last "?X_timeout:off" line of each file the errors name.
drop_timeout_argument() {
  local dropped=1 f line
  while read -r f; do
    line=$(grep -nE '\?[a-z_]+_timeout:off' "$dir/$f" | tail -1 | cut -d: -f1)
    if [ -n "$line" ]; then
      sed -i "${line}d" "$dir/$f"
      dropped=0
    fi
  done < <(grep -oE 'File "[^"]+"' <<<"$1" | sed -E 's/File "(.*)"/\1/' | sort -u)
  return $dropped
}

for _ in $(seq 1 20); do
  out=$(build) && exit 0
  if grep -q 'vs_ache.ml' <<<"$out" && grep -q 'Websocket' <<<"$out"; then
    drop_websocket
  elif ! drop_timeout_argument "$out"; then
    echo "$out" >&2
    exit 1
  fi
done
echo "backfill.sh: $commit does not build" >&2
exit 1
