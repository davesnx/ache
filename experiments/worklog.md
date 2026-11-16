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

## Batch 2 (after the user asked to continue, 2026-11-16)

Bounds on v1 lowered by the README rule from 7 bench-check rounds (v1 93216dc, pushed).

### Run 6, batch 2: serialize-const-writes - 0.5875 (RUNNER_UP)
- Base dbc635d; 5040b8b8; lib/serialize.ml. Best 0.5945 / cand 0.5875, better in 3 of 3 rounds (CPU 174).
- Next: combine with run 7.

### Run 7, batch 2: per-request-overhead - 0.5814 (KEEP)
- Base dbc635d; 6a8e7d46; server_connection.ml, respd.ml, parse.ml. Best 0.5926 / cand 0.5814, 3 of 3.
  Commit 45e79a2. Lazy and per-request closures removed; queues unchanged (client queue type is in a .mli).

### Run 8, batch 2: small-body-alloc - 0.5927 (DISCARD)
- Base dbc635d; e230222f; body.ml, parse.ml. Best 0.5921 / cand 0.5927; client_fixed_12 0.74-0.84 mixed.
- Insight: malloc for the 4 KiB body buffer is not the client_fixed_12 cost that shows in time.

### Run 9, batch 2: combo const-writes on 45e79a2 - 0.5668 (KEEP)
- Best 0.5817 / combo 0.5668, 3 of 3 rounds (CPU 160); worst 0.83-0.85. Checks pass. Commit 5f04ccb.

## Batch 3

### Run 10: skip-unchanged-modify - 0.5637 (KEEP)
- Base 5f04ccb; 342dbec3; body.ml, serialize.ml, parse.ml. Best 0.5711 / cand 0.5637, 3 of 3 (CPU 168). Commit 43c2778.

### Run 11: content-length-and-version - 0.5665 (RUNNER_UP)
- Base 5f04ccb; 2692b9f3; message.ml, request.ml, response.ml, respd.ml, reqd.ml. Best 0.5736 / cand 0.5665, 3 of 3.
  1.42 M-case differential, 0 differences. Next: combine on 43c2778.

### Run 12: request-header-scan - 0.5788 (DISCARD)
- Base 5f04ccb; f7ca6a14; request.ml. Best 0.5724 / cand 0.5788; worst ratio 0.85 -> 0.89-0.91.
- Insight: second time a single-pass request header rewrite loses; the separate scans stop early on name
  length and are cheap. Do not retry.

### Run 13, batch 3: combo content-length on 43c2778 - 0.5497 (KEEP)
- Best 0.5625 / combo 0.5549-0.5433 (median 0.5497), 2 clear rounds, 1 close (CPU 207). Commit 5ce64da.
- Final run on 5ce64da: 0.5558, worst 0.8310 (split head), losing 0; bench-check 14 faster.
- Stop: the user asked for "a few more iterations"; three batches done; remaining ideas are each ~1 % or less.
