#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

SWITCH=${AR_SWITCH:-/home/me/workplace/davesnx/ache/.workplace/worktrees/v1}
REPS=${AR_REPS:-9}
SECONDS_PER_REP=${AR_TIME:-0.25}
OUT=${AR_OUT:-$(mktemp "${TMPDIR:-/tmp}/autoresearch-core.XXXXXX.json")}

opam exec --switch="$SWITCH" -- dune build --root . --profile=release \
  benchmarks/vs/core_bench.exe 2>&1

pick_cpu() {
  local a b
  a=$(grep -E '^cpu[0-9]+ ' /proc/stat)
  sleep 0.5
  b=$(grep -E '^cpu[0-9]+ ' /proc/stat)
  { echo "$a"; echo "---"; echo "$b"; } | awk '
    /^---/ { second = 1; next }
    {
      n = substr($1, 4) + 0
      busy = $2 + $3 + $4 + $7 + $8 + $9
      if (second) delta[n] = busy - first[n]; else first[n] = busy
    }
    END {
      best = -1
      for (n = 128; n < 256; n++) {
        load = delta[n] + delta[n + 256]
        if (best < 0 || load < bestload) { best = n; bestload = load }
      }
      print best
    }'
}

CPU=${AR_CPU:-$(pick_cpu)}
echo "cpu=$CPU reps=$REPS seconds_per_rep=$SECONDS_PER_REP out=$OUT"

taskset -c "$CPU" ./_build/default/benchmarks/vs/core_bench.exe \
  --json --reps "$REPS" --time "$SECONDS_PER_REP" > "$OUT"

node -e '
const fs = require("fs");
const data = JSON.parse(fs.readFileSync(process.argv[1], "utf8"));
const median = (xs) => {
  const s = [...xs].sort((a, b) => a - b);
  const m = s.length >> 1;
  return s.length % 2 ? s[m] : (s[m - 1] + s[m]) / 2;
};
const geomean = (xs) => Math.exp(xs.reduce((a, x) => a + Math.log(x), 0) / xs.length);
const by = {};
for (const r of data.results) (by[r.scenario] ??= {})[r.lib] = r;
const ratios = [];
const wordRatios = [];
let losing = 0;
let worst = 0;
let worstName = "";
for (const [scenario, libs] of Object.entries(by)) {
  const a = libs.ache;
  const paired = a.ns.map((ns, i) => ns / Math.min(libs.httpun.ns[i], libs.httpaf.ns[i]));
  const ratio = median(paired);
  const spread = Math.max(...paired) - Math.min(...paired);
  const words = a.words_median / Math.min(libs.httpun.words_median, libs.httpaf.words_median);
  ratios.push(ratio);
  wordRatios.push(words);
  if (ratio > 1) losing++;
  if (ratio > worst) { worst = ratio; worstName = scenario; }
  console.log(`METRIC ratio_${scenario}=${ratio.toFixed(4)}`);
  console.log(`METRIC ns_${scenario}=${a.ns_min.toFixed(1)}`);
  console.log(`METRIC words_${scenario}=${a.words_median.toFixed(1)}`);
  console.log(`INFO ${scenario}: ache ${a.ns_median.toFixed(0)} ns, httpun ${libs.httpun.ns_median.toFixed(0)} ns, httpaf ${libs.httpaf.ns_median.toFixed(0)} ns, paired ratio spread ${spread.toFixed(3)}`);
}
console.log(`METRIC core_geomean_ratio=${geomean(ratios).toFixed(4)}`);
console.log(`METRIC worst_ratio=${worst.toFixed(4)}`);
console.log(`METRIC losing_scenarios=${losing}`);
console.log(`METRIC words_geomean_ratio=${geomean(wordRatios).toFixed(4)}`);
console.log(`INFO worst scenario: ${worstName}`);
' "$OUT"
