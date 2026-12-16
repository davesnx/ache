# Benchmarks

`parse_bench.exe` measures the ache request parser alone.

`dune exec --profile release benchmarks/partial_write_bench.exe` measures
short writes in the HTTP core, without sockets. The handler queues the
whole response in 4 KiB slices. Each write accepts 16 KiB of body, plus
the head on the first write. The benchmark checks the bytes before timing
and reports median CPU time over seven samples and OCaml heap allocation
per response.

`dune exec --profile release benchmarks/core_speedups.exe` reports median
CPU nanoseconds per exchange over seven alternating samples. The client
compares reads ending one byte into the next response with aligned reads.
The batch case reads two responses and one byte of the third, then reads
the rest in one call. It queues one replacement request either before or
after that second read and checks response order in both cases.
The repeated refill case queues a replacement for each reply, reading
one or two replies at a time plus one byte of the next. It waits until
the original pipeline is drained before polling the writer. Timing and
order checks include both the original requests and their replacements.

The server compares ordinary and prepared heads with the same body, and
copied and scheduled payloads. These cases check identical output before
timing. They reuse payloads, accept every write in full and exclude socket
I/O.

`vs/` compares ache with httpaf 0.7.1, httpun 0.2.0 and httpcats 0.3.4. It
has two layers.

- **core**: `core_bench.exe` drives `Server_connection` and
  `Client_connection` of ache, httpun and httpaf in one process, with no
  sockets. It gives the same bytes to each library and reports nanoseconds
  and minor words per message. It isolates the library from the kernel and
  the runtime. httpcats is not in core: it parses and serializes with h1
  1.1.2, robur's fork of httpaf, on Angstrom and Faraday, and core measures
  httpaf.
- **wire**: one server executable per library and runtime: ache-lwt,
  httpun-lwt, httpaf-lwt, ache-eio, httpun-eio, ache-miou and httpcats-miou.
  `wrk` loads each server over loopback. httpcats-miou runs httpcats 0.3.4
  on h1 1.1.2 and Miou 0.10.2, on one domain
  (`Httpcats.Server.clear ~parallel:false` inside
  `Miou_unix.run ~domains:0`).

## What is the same for every server

- The request handler: one functor (`vs/vs.ml`) applied to a small adapter
  per library. Response bodies are made once and kept.
- The response header list. The handler sets `content-length` or
  `transfer-encoding: chunked`. A library can add fields of its own; the
  report shows such differences.
- The accept loop and the socket options of each runtime (`vs/vs_lwt.ml`,
  `vs/vs_eio.ml`, `vs/server_ache_miou.ml`): a listen backlog of 4096,
  `SO_REUSEADDR`, `TCP_NODELAY`, one domain. httpcats-miou uses the accept
  loop of `Httpcats.Server.clear`, with a backlog of 4096; httpcats sets
  `SO_REUSEADDR` and `TCP_NODELAY` itself. An exception that escapes a
  connection is logged to stderr and the server goes on
  (`Lwt.async_exception_hook` for Lwt, `on_error` for Eio, the accept loop
  for ache-miou, `Logs` for httpcats). The report lists every run whose
  server wrote to stderr.
- The buffer sizes of `Config`, given by flags. The read, response and
  response-body buffers matter; `request_body_buffer_size` has no effect in
  the server path of ache, httpun or httpaf. httpcats gets the same four
  sizes in `H1.Config`. ache has more `Config` fields; they keep their
  defaults.
- `OCAMLRUNPARAM`: unset, unless the cell sets it.
- The open file limit: 65536, or the hard limit if it is lower (`prlimit`). Node raises its own limit to the
  hard limit, and a child inherits it; Miou 0.10.2 allocates bytes in
  proportion to that limit when it starts (4 GiB for a limit of 2^31).
- The compiler, the opam switch and the dune profile (release).

## Routes

| Route | Response |
|---|---|
| `GET /fixed/<bytes>` | body with `content-length`, one `respond_with_bigstring` |
| `GET /string/<bytes>` | same bytes copied with `respond_with_string` |
| `GET /close/<bytes>` | same, and the handler sets `connection: close` |
| `GET /stream/<chunk>/<count>` | `transfer-encoding: chunked`, one write and one flush per chunk |
| `GET /schedule/<chunk>/<count>` | same as `/stream`, scheduling the reusable chunk without copying |
| `GET /streamcl/<chunk>/<count>` | same, with `content-length` |
| `POST /sink` | reads the whole body, answers the byte count |
| `POST /echo` | sends the request body back, chunked |
| `GET /gc` | `Gc` counters as JSON, read before and after a run |

## Matrix

One base cell, `GET /fixed/12` on 64 connections with default buffers, and
one sweep per axis from it. `node benchmarks/vs/run.ts list` prints all
cells.

- Load: 1, 16, 64, 256 and 1024 connections; pipelining depth 16;
  `Connection: close` on each request (`GET /close/12`: every server then
  sends `connection: close`, so wrk opens a new connection for each
  request).
- Response size: 0, 1 KiB, 16 KiB, 256 KiB, 4 MiB.
- Streaming: 1 KiB x 16, 16 KiB x 16, 64 KiB x 64 chunked; 16 KiB x 16 with
  `content-length`; `stream-1g`, a 1 GiB chunked response (64 KiB x 16384)
  on 1 connection, for at least 20 s with a wrk timeout of at least 60 s.
  The gate checks the 1 GiB body as it arrives, without keeping it in
  memory.
- Request body: 1 KiB, 64 KiB and 4 MiB to `/sink` with `content-length`;
  64 KiB chunked; `sink-1g-chunked`, a 1 GiB chunked body to `/sink` in
  64 KiB chunks, on 1 connection for at least 20 s; 64 KiB to `/echo`. wrk
  keeps the whole request in memory, so the driver sends the 1 GiB bodies
  itself, as the socket accepts them, and checks that each answer is
  1073741824.
- The two 1 GiB cells check that a server streams a body without keeping it
  in memory: a run fails when the server's peak RSS is more than 64 MiB
  above its RSS after start. The detail tables show the server's RSS after
  start, its peak RSS and its largest major heap for every cell.
- Request head: 8, 32 and 96 header fields; a 4 KiB target, with the default
  read buffer and with a 16 KiB read buffer.
- Buffers: read, response and response-body buffers at 1 KiB, 64 KiB and
  256 KiB, on the base cell, on a 256 KiB response and on a 4 MiB upload.
- GC settings: `OCAMLRUNPARAM=s=4M` (minor heap of 4M words) on the base
  cell, 32 header fields, a 64 KiB upload and a 16 KiB x 16 stream.
- Eio backend: `EIO_BACKEND=posix` on the base cell and on a 256 KiB
  response. The other cells use the default backend (io_uring on Linux).

## How to run

```sh
make bench-deps    # opam install httpaf, httpun, httpcats and their runtimes
make bench-check   # in-process comparison against recorded bounds, about 1 min
make bench-quick   # 1 run per cell and server, 2 s each, about 15 min
make bench         # 5 runs per cell and server, 5 s each, about 3 h
```

`opam exec` selects the switch. Set `OPAMSWITCH` to use another one. Pass
driver flags with `BENCH_FLAGS`, for example
`make bench-quick BENCH_FLAGS='--only ^base$$ --servers lwt'` (make reads
`$$` as `$`; keep the single quotes, or the shell reads `$$` first).
`node benchmarks/vs/run.ts --help` lists the flags. Node 22.18 or later runs
the TypeScript driver directly. `core_bench.exe --help` lists its flags.

The driver writes `benchmarks/vs/results/<profile>-<time>.json` after each
run and a Markdown report next to it at the end.
`node benchmarks/vs/run.ts report <file.json>` writes the report again.

## Quick check

`make bench-check` runs `core_bench.exe --check benchmarks/vs/expectations.txt`
in about one minute. Use it between changes; use the full matrix before a
release. For each in-process scenario it runs ache, httpun and httpaf in the
same repetition and takes, per repetition, ache ns divided by the ns of each
library. The median over the repetitions is the ratio against that library.
The ratio that counts is the larger one: ache against the faster baseline.

| Column | Meaning |
|---|---|
| ache ns | ache ns per message, median |
| vs httpun, vs httpaf | ratio: below 1.00, ache is faster |
| bound | the largest ratio allowed, from `expectations.txt` |
| verdict | `faster` (ratio below 1.00), `slower, known` (1.00 or more, within the bound), `FAIL` (above the bound) |

The last line counts each verdict. `core_bench.exe` exits 1 when a scenario
fails, and 2 when a scenario has no bound or a bound has no scenario; make
shows that code as `Error 1` or `Error 2` and exits 2 for both. A
library that cannot run a scenario shows `failed`, with the reason below the
table.

`expectations.txt` has one `scenario max_ratio` per line. A bound of 1.00
or less means ache must stay faster. A bound above 1.00 is a known loss: the
list of work to do. The bounds are a ratchet: after an improvement, run the
check 3 times and set the bound to the largest ratio plus 5 % (at least
0.03), rounded up to 0.01. Raise a bound only for a loss that you accept,
and say why in the commit. The bounds come from one machine; another CPU
can give other ratios. Two byte-identical copies of `core_bench.exe` can
differ by up to 0.05 in the 64 KiB ratios, so each rebuild moves them: take
the 3 runs from different builds or copies of the binary.

On a shared machine, pin the run to one idle CPU:
`make bench-check CHECK_CPU=200`. Set repetitions and time with
`CHECK_FLAGS`, for example `CHECK_FLAGS="--reps 21 --time 0.2"`; add
`--only REGEX` there to run some scenarios. Make prints the command.

The check covers the connection state machines only: no sockets, no Lwt,
Eio or Miou runtime, no kernel. Use `make bench` for those.

## How a run works

1. Before the first run of a cell, the driver picks the most idle cores of
   one L3 cache group from `/proc/stat`: one for the server, one per wrk
   thread. All servers and repetitions of that cell use these CPUs.
2. It starts a new server process on its core (`taskset`).
3. Gate before the run: it sends the cell's request twice on one
   connection, checks the status and the body bytes, and keeps the response
   bytes. In the `Connection: close` cell it checks for exactly one
   `connection: close` field and the close, and records whether the server
   adds that field by itself. In the pipelining cell it sends 2 and 16
   requests in one socket write, 3 times each, and counts the replies.
4. Optional warm-up with wrk; the result is dropped.
5. It reads `/gc` and the server's CPU time, runs wrk, reads them again,
   and reads the peak RSS and the number of open file descriptors.
6. It stops the server and waits until the port is free.
7. Gate after the run: a run with any wrk socket error or non-2xx response
   fails and stays out of the medians.

Repetitions go over all cells, with the servers in a new random order for
each cell. In the full profile a run is done again, at most 3 times, when
the SMT sibling of the server core was more than 20 % busy. A run kept
above that limit is flagged in the report. The driver never builds: it
records the commit and warns when the binaries are older than the newest
source file.

## CI

**Cost history.** `.github/workflows/bench-history.yml` runs on pushes to
`main`, on pull requests and by hand. It measures instructions, minor words
and promoted words per request for five workloads on each ache runtime.
Pull requests show the results in the job summary. Only pushes to `main` and
manual runs on `main` publish them to GitHub Pages.

**Full comparison.** `.github/workflows/bench.yml` runs only by hand
(`workflow_dispatch`). A new run cancels the one in progress. It installs
the baselines and wrk, builds, runs `make bench-check`, then runs the full
profile with five repetitions and no retries: server on CPU 1, wrk on CPUs
2 and 3 with 2 threads. A failed quick check shows a warning without
stopping the full run or failing the job, because the bounds were set on
a different CPU.

The 1 GiB upload and download (`sink-1g-chunked` and `stream-1g`) run in
the full comparison, not in the automatic cost history.

The runner is a shared virtual machine with 4 vCPUs: other tenants, no
stable CPU topology, and a CPU other than the one that set the bounds. Read
the ratios between servers of one run, not requests/s across runs or
against a local run.

The artifact `bench-<commit>` of each run holds the results JSON, the
Markdown report and the quick check output. The summary page of the run
shows the quick check and the report up to its detail tables.

## How to read the report

- Ratio, in every table: the speed of that server or library divided by
  the speed of ache on the same runtime: httpun-lwt and httpaf-lwt against
  ache-lwt, httpun-eio against ache-eio, httpcats-miou against ache-miou.
  Above 1.00 means faster than ache.
- One summary table per axis: one row per cell, one column per server, the
  median requests/s and the ratio. `[3/5, 1 flagged]` shows passed runs and
  flagged runs when not all runs are clean.
- † marks a cell where the server used less than 90 % of one core. There
  the client, the network or a wait was the limit, not the server.
- Detail tables: req/s with min and max, response and request MB/s,
  latency p50 and p90, server CPU, CPU µs and minor words per request, major
  collections, peak RSS, open file descriptors, preemptions, and the load of
  other tenants on the server core's sibling and L3 cache.
- Minor words do not count Bigstrings (malloc) or fiber and effect stacks.
  Peak RSS and major collections show part of that cost.
- Failed and skipped runs, with the reason.
- Wire differences: cells where the servers sent different response bytes.
- The core table: ns per message (median and min), the ratio (ache ns over
  library ns) and minor words per message.

## Cost per request

`vs/cost.sh` measures one ache server in CPU instructions and GC words per
request, which vary much less than req/s on a shared host.

```sh
SERVER_CPU=386 WRK_CPUS=404,407,431,496 \
  opam exec -- benchmarks/vs/cost.sh lwt --timeouts off /fixed/5 keep-alive
```

- `SERVER` is `lwt`, `eio` or `miou`; `--timeouts off` turns every server
  timeout off (`None`), `on` (the default) keeps the defaults.
- `PATH` is a route above; `CONN` is `keep-alive` or `close` (each request
  sends `Connection: close`).
- `--tls` serves HTTPS with ocaml-tls (`server_ache_SERVER_tls.exe`, for
  `lwt`, `eio` and `miou`).
- It builds the server with `--profile=release`, pins it to `SERVER_CPU`,
  warms up with wrk for 2 s, then runs `wrk -t4 -c64` for `DURATION` (10 s)
  pinned to `WRK_CPUS`. Over `DURATION - 2` seconds of that run it reads
  `perf stat -e instructions:u,instructions:k -p` and two `SIGUSR1`
  snapshots: on `SIGUSR1` every server prints its request count and GC
  counters to stderr (`vs.ml`).
- It prints one line: `req_s`, `user_instr` and `kernel_instr` per request,
  `minor_words` and `promoted_words` per request, and the requests and
  collections in the window.
- `PORT` (18300), `NO_BUILD=1`, `DUNE` and `DUNE_BUILD_DIR` are optional.
  To compare two release builds on the same cores, alternate their
  `DUNE_BUILD_DIR` values with `NO_BUILD=1`. Use `vs/pipeline.sh` to count
  socket sends: `write_calls` excludes `sendmsg` and io_uring.
  `benchmarks/vs/cost.sh idle 384-511 5` prints the 5 idlest CPUs of a
  range, sampled over 5 s.
- `COUNTER=callgrind` counts instructions with Valgrind instead of perf (see
  below); `kernel_instr` is then 0.

## History

`vs/history.sh` runs `cost.sh` with `COUNTER=callgrind` on lwt, eio and
miou, with the default timeouts, for five cases: `GET /fixed/5` keep-alive,
`GET /fixed/5` with `Connection: close`, `GET /fixed/5` with a browser head
(`--profile browser`), `POST /sink` with a 64 KiB body, and a 64 KiB
WebSocket echo (`--ws 65536`). It prints instructions, minor words and
promoted words per request as JSON for
[github-action-benchmark](https://github.com/benchmark-action/github-action-benchmark)
(`customSmallerIsBetter`); `--markdown FILE` also writes a table.

```sh
SERVER_CPU=386 WRK_CPUS=404,407 \
  opam exec -- benchmarks/vs/history.sh --markdown /tmp/history.md > /tmp/history.json
```

- GitHub-hosted runners have no hardware performance counters, so the
  server runs under `valgrind --tool=callgrind`. Callgrind dumps its counts
  when the server enters its `SIGUSR1` handler, so the instructions cover
  the same window as the GC snapshots.
- Callgrind counts the user-space instructions of the program, like perf's
  `instructions:u`, and no kernel instructions. The server runs about 50
  times slower, so each event loop turn can find more ready work, and the
  numbers can differ from those of `cost.sh` with perf (eio `/fixed/5`
  keep-alive: 15,760 against 15,680). Compare history points with each
  other.
- After a 2 s warm-up, each case loads the server for 20 s and measures
  18 s of it.
  Three local runs of each case agree within 1% on instructions and minor
  words. Promoted words depend on what is live at each minor collection,
  so they vary more: up to 3%, and 5% for the lwt WebSocket echo. All 15
  cases take about 7 min.
- Eio runs on its default io_uring backend; the CI runner (Ubuntu 26.04)
  has Valgrind 3.26. `history.sh` sets `EIO_BACKEND=linux`: with the
  variable unset, Eio falls back to its posix backend without an error
  when io_uring does not start, and the eio numbers would jump (`/fixed/5`
  keep-alive: about 21,300 instructions on posix against 15,700 on
  io_uring). Valgrind 3.22 (Ubuntu 24.04) holds signals while the server
  waits in `io_uring_enter`, so there the eio cases fail.
- `.github/workflows/bench-history.yml` runs it on every push to `main` and
  appends the results to the `gh-pages` branch, under `bench/`. The charts
  are at <https://davesnx.github.io/ache/bench/>: one per case and metric
  with a line for each adapter, and `eio.html`, `miou.html` and `lwt.html`
  with one adapter each. A commit under the x axis, or a point, opens the
  commit. The pages are `vs/pages/`; the workflow copies them to
  `gh-pages` after each publish.
  Pull requests show the table in the job summary and publish nothing.
  GitHub Pages deploys from the `gh-pages` branch.
- Older commits: a manual run of the workflow on `main` with `commits`
  (hashes separated by spaces) measures each of them and adds it to the
  charts, then sorts the history by commit time. A commit measured again
  keeps one point, merged case by case with the newest value winning, so a
  commit whose run missed a case can be run again. `vs/backfill.sh COMMIT DIR`
  builds this tree's bench servers against COMMIT: it drops the WebSocket
  echo when the commit has no WebSocket API (before PR #2; those cases are
  missing from its point) and the `?X_timeout:off` arguments its servers do
  not take (unused with the default timeouts). It builds back to 5e47041.

```sh
gh workflow run bench-history.yml --ref main -f commits='5e47041 b15b57e'
```

## Limits

- Only p50 and p90 latency are reported. wrk 4.1 adds synthetic samples
  after a slow response, so one stall can move p99 from microseconds to tens
  of milliseconds, and in pipelined runs it returns 0 for high percentiles.
  The JSON keeps those values under `latency_unreliable_us`.
- Latency is closed loop: wrk sends the next request after the response.
  It is not the latency of an open system under a fixed rate (that needs
  wrk2, which is not used).
- Loopback only. There is no network latency, loss or bandwidth limit.
- One server core, one domain. No multi-core scaling.
- A shared machine adds noise. The report shows the load next to the server
  core. Compare servers within one result file, not across files.
- Lwt here has no libev, so it uses its `select` engine. That engine fails
  above 1024 file descriptors, so Lwt servers skip cells above 512
  connections (`--lwt-max-connections`). It also costs time per call that
  grows with the number of connections, for all three Lwt servers.
- ache limits the request head to 16 KiB (`max_header_size`), separate from
  the read buffer. httpaf and httpun need the whole head inside the read
  buffer, so they close the connection on a head larger than
  `read_buffer_size`: the 4 KiB target fails for them with the default
  4096-byte buffer, and passes with a 16 KiB buffer.
- Out of scope: TLS (its cost is ocaml-tls), a wire-level client benchmark
  (the client is measured in core only), HTTP/2.
