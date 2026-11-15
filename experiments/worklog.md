# Worklog: ache-parser-2026-11-15

Session start: 2026-11-15 22:15 UTC. Base: v1 @ 3177a07 (hand-written parser).
Branch: autoresearch/ache-parser-2026-11-15, worktree .workplace/worktrees/ar2.

## Data summary

14 in-process scenarios against httpun and httpaf (benchmarks/vs/core_bench).

### Run 1, batch 0: baseline - core_geomean_ratio=0.6543 (KEEP)
- Timestamp: 2026-11-15 22:21
- Base: 3177a07
- Result: 0.6535, 0.6601, 0.6543 (CPU 154, 174, 167); worst 1.03-1.05; losing 2:
  get_small_split_head ~1.01, get_stream_chunked_16x4k 1.02-1.05.
  get_small 0.92, get_fixed_64k 0.94.
- Next: profile split head and streamed chunked response; batch 1.

## Key Insights

## Next Ideas

See autoresearch.ideas.md.

### Run 2, batch 1: chunk-hex-no-printf - core_geomean_ratio=0.6434 (RUNNER_UP)
- Base: a5540c0. Candidate: 5b32049d. Files: lib/serialize.ml
- Result: best 0.6502 / cand 0.6434 (median of 3 alternating, CPU 132); chunked 1.04 -> 0.76, words 2064 -> 1435.
- Insight: Printf "%x" per chunk was the chunked loss. Next: combine.

### Run 3, batch 1: host-one-pass - core_geomean_ratio=0.6335 (RUNNER_UP)
- Base: a5540c0. Candidate: c49fd822. Files: lib/request.ml
- Result: best 0.6457 / cand 0.6335 (CPU 138); 1.2 M-input differential 0 differences.
- Insight: host validation closures were ~2 % of the geomean. Next: combine.

### Run 4, batch 1: parser-unsafe-get - core_geomean_ratio=0.6216 (KEEP)
- Base: a5540c0. Candidate: d583f4ec. Files: lib/parse.ml. Commit 1e055d9.
- Result: best 0.6490 / cand 0.6216 (CPU 140); split head ~1.00 -> 0.94. Full checks pass.
- Insight: bounds checks in the line parsers were ~4 %. Adds a range check per read
  (invalid off/len now raises invalid_arg with another message).
- Next: combination c1 + c2 on 1e055d9 (disjoint files).

### Run 5, batch 1: combo chunk-hex + host-one-pass - core_geomean_ratio=0.5875 (KEEP)
- Base: 1e055d9. Candidates: 5b32049d + c49fd822. Files: lib/serialize.ml, lib/request.ml. Commit dbc635d.
- Result: best 0.6215 / combo 0.5875 (median of 3 alternating, CPU 141); worst 0.88-0.91;
  losing_scenarios 0 in every round. Full checks pass.
- Final run on dbc635d: 0.5961, worst 0.9162 (split head), losing 0; make bench-check 14 faster, 0 slower.
- Stop: target reached (worst_ratio < 1.00, confirmed in 3 alternating rounds and the final run).

## Key Insights

- The two losing scenarios had separate causes: Printf "%x" per chunk (chunked) and
  checked byte reads in the line parsers (split head).
- Host validation closures cost about 2 % of the geomean on every server scenario.
