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

- Target (user, 2026-11-15 during batch 1: "until it's the fastest"):
  `worst_ratio` below 1.00, so `losing_scenarios` = 0, confirmed in
  alternating rounds. The primary metric stays `core_geomean_ratio`; a
  candidate that fixes a losing scenario may be kept when the geomean is
  equal within noise.
- Maximum experiments: 30.
- Plateau: 3 consecutive batches without improvement.
- Time budget: lifted by the same request; the target, the experiment
  limit and the plateau stop the session.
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

This session (stopped 2026-11-15 at the target after batch 1; record in
`experiments/worklog.md`):
- KEPT `parser-unsafe-get` (1e055d9): unchecked byte reads in the line
  parsers after one range check per read, `HTTP` as one int32 compare;
  split head 1.00 -> 0.94.
- KEPT combination (dbc635d): chunk-length hex with `write_char` in place of
  `Printf.sprintf "%x"` (streamed chunked 1.04 -> 0.76, words 2,064 ->
  1,435); Host validation in one class-table pass, no closures.
- Result: 0.6543 -> 0.5875 (final run 0.5961); worst 0.91 (split head);
  ache faster than both baselines in all 14 scenarios.
- Continued on the user's request (batches 2-3, 2026-11-16):
  - KEPT `per-request-overhead` (45e79a2): no `Lazy` and no closure per
    request in `Server_connection` and `Respd`; queues unchanged.
  - KEPT `serialize-const-writes` on top (5f04ccb): CRLF, ": ", version and
    3-digit status as fixed-width Faraday writes.
  - KEPT `skip-unchanged-modify` (43c2778) and `content-length-and-version`
    on top (5ce64da).
  - DISCARDED `small-body-alloc` (no gain; malloc of the 4 KiB body buffer
    is not what client_fixed_12 pays for in time) and
    `request-header-scan` (slower, second time; do not retry).
- Final: 0.6543 -> 0.5497 (final run 0.5558), worst 0.83 (split head),
  0 losing scenarios. Untested ideas in `autoresearch.ideas.md`.
