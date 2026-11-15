# Autoresearch: make ache faster after the hand-written parser

## Objective

ache is an HTTP/1.1 library (fork of httpun and httpaf). `benchmarks/vs/`
compares the three in process. On v1 @ 3177a07 (hand-written line parser,
parseff removed) ache is faster than the faster of httpun and httpaf in
every quick-check scenario, but small messages are close: get_small 0.93,
get_small_split_head 0.99, get_fixed_64k 0.94, get_stream_chunked_16x4k
1.00-1.02. Make ache faster, without changing behaviour or public API.

## Metrics

- **Primary**: `core_geomean_ratio` (ratio, lower is better). Per scenario:
  ache ns / min(httpun ns, httpaf ns), paired per repetition, median over
  repetitions; geometric mean over the 14 scenarios.
- **Secondary**: `worst_ratio`, `losing_scenarios`, `ratio_<scenario>`,
  `ns_<scenario>`, `words_<scenario>`, `words_geomean_ratio`. Minor words
  must not go up in any scenario (constraint).

## How to Run

`./autoresearch.sh` builds `core_bench.exe` (release), picks an idle core,
runs 9 repetitions of 0.25 s per scenario and library, and prints `METRIC`
and `INFO` lines. `AR_CPU`, `AR_REPS`, `AR_TIME`, `AR_OUT` override.
`./autoresearch.checks.sh` builds both profiles, runs every test suite
(including the frozen parser oracle in `lib_test/oracle`) and the format
check, and fails when a file outside the scope changed. Both need the
sandbox off. Switch: `/home/me/workplace/davesnx/ache/.workplace/worktrees/v1/_opam`
(shared; do not install or pin).

Decisions use alternating rounds of best and candidate on one pinned core in
one window, at least 3 rounds, paired medians (shared machine, load about
190 of 512 CPUs).

## Files in Scope

- `lib/*.ml`: parser and reader (`parse.ml`), connection state machines,
  framing, headers, serializer, body reader and writer.
- `eio/ache_eio.ml`, `lwt/ache_lwt.ml`, `miou/ache_miou.ml` (only if a
  change there shows in the in-process metric; it usually does not).

## Off Limits

- Every `.mli` (public API and documented contracts).
- `vendor/` (Faraday is byte-identical to 0.8.2).
- `benchmarks/`, every test directory (`lib_test` incl. `oracle/`,
  `rfc_test`, `*_test`), `conformance/`, opam and dune-project files.

## Constraints

- Same behaviour: every test suite passes unchanged, including the frozen
  oracle of the old parser (21,294 cases, every split). No test edited.
- Minor words must not go up in any scenario.
- Documented contract of `Body.Reader.schedule_read`: the library does not
  reuse bytes it passes to `on_read`.
- No fast path that matches the benchmark's messages. A change must help
  every message of that shape.
- No new dependency. No code comments except facts the code cannot show.
- Workers do not commit and do not edit state files.

## Stop Conditions

- Target: none (report `losing_scenarios` and `worst_ratio`).
- Maximum experiments: 30.
- Plateau: 3 consecutive batches without improvement.
- Time budget: 2 hours from session start (2026-11-15, see worklog).
- Parallel experiments: 3 workers implement; the coordinator measures one at
  a time.

## What's Been Tried

Earlier session (2026-11-14, before the parser rewrite, on the parseff
reader; record in `.workplace/worktrees/autoresearch`):
- Kept: one-pass response framing and closure-free serializer loops;
  8-byte `Headers.CI.equal`; Eio reader fiber (wire only).
- No gain: one pass over request headers into an allocated record (costs
  more than the scans); `frame` returning persistence (allocates more).
- Body slabs up to 64 KiB slow the Eio server (cause not found).

Parser rewrite (2026-11-15, `.workplace/plans/ache-parser_PLAN.md`): line
parsers with int results and an `out` record; a reviewer saw unrelated cuts
in `parse.ml` move timings 4-9 % (code layout), so confirm small gains with
extra rounds.

This session: see `experiments/worklog.md`.
