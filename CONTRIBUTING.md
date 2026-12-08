# Contributing to ache

## Setup

```sh
make init
```

This creates a local opam switch with OCaml 5.4.0 and installs the
dependencies, the test dependencies and the dev setup, which includes
ocamlformat 0.29.0. CI tests OCaml 5.3.0 and 5.5.2 on macOS and Ubuntu.

## Before you send a change

These commands must pass. CI runs them in this order:

```sh
make build-ci
make format-check
make test
make docs
```

`make build-ci` builds everything except `benchmarks/vs`, whose comparison
libraries CI does not install. `make build` also builds `benchmarks/vs` and
needs `make bench-deps` first.

## Tests

Tests are in `lib/test`, `adapters/<runtime>/test` and
`adapters/<runtime>/tls/test`, where `<runtime>` is `eio`, `lwt` or `miou`.

Eio, Lwt and Miou have equal standing. A change to runtime behavior has tests
on all three.

The fuzz tests read `ACHE_FUZZ_SEED` (default 1) and `ACHE_FUZZ_SCALE`
(default 1, multiplies every case count). A long run:

```sh
dune build lib/test/oracle/oracle.data lib/test/fuzz/fuzz.exe
ACHE_FUZZ_SEED=7 ACHE_FUZZ_SCALE=20 dune exec lib/test/fuzz/fuzz.exe
```

## Conformance

The h1spec suite runs against one runtime:

```sh
H1SPEC=/path/to/http_test.ts RUNTIME=eio sh conformance/run.sh REPORT_FILE
```

`RUNTIME` is `eio`, `lwt` or `miou`. It needs Node 22.18 or later, or set
`DENO`. CI uses `uNetworking/h1spec` at commit
`f0a5650a20c575fbea0f7179a3a9cfa50f20ba6e`.

Autobahn (WebSocket, Linux with Docker and Node):

```sh
RUNTIME=lwt sh conformance/autobahn.sh   # RUNTIME=eio (default), lwt or miou
```

WPT (needs a checkout of [web-platform-tests](https://github.com/web-platform-tests/wpt)
and matching ChromeDriver):

```sh
WPT_ROOT=/tmp/wpt RUNTIME=eio sh conformance/wpt.sh \
  --webdriver-binary /path/to/chromedriver --headless
```

## Benchmarks

```sh
make bench-deps
make bench-check
```

`make bench-check` takes about 1 minute and compares ache with the numbers in
`benchmarks/vs/expectations.txt`. Change that file only together with a
measured reason.

## Documentation

A code block in `docs/ache*.md` that follows an `<!-- example: path -->`
marker comes from that file under `examples/`. `make test` fails when they
differ. `make test-promote` updates them.
