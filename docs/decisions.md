# Decisions

Design decisions of ache, in the order they were made. Code and tests cite
them by number. An entry that amends an earlier one says so. References to
plans, tasks and worktrees name working notes that are not in this
repository.

## 0001 — WebSocket close reports the client's reason (2026-11-25)

`on_close` reports the client's close code and reason, not only the code, so
an application can log or show why the client left (as the browser
CloseEvent does). The argument becomes `{ code : int; reason : string }
option`: `None` when no valid close frame came, code 1005 with reason `""`
for a close frame without a payload. A record, not a tuple, so fields are
named.

## 0002 — WebSocket pongs reach the handler through `on_pong` (2026-11-25)

Pongs are reported by a new `on_pong : string -> unit` field in
`Ache.Websocket.handler`, next to `on_message` and `on_close`, so a server
can time out a peer that stops answering `ping`. Not a separate setter:
every callback is given at `upgrade`, and nothing can arrive before then.

## 0003 — Reject non-minimal WebSocket payload lengths (2026-11-25)

A frame whose 16-bit length is below 126 or whose 64-bit length is below
65536 closes with 1002. RFC 6455 §5.2 requires senders to use the minimal
encoding but does not require receivers to reject; ache rejects anyway,
like its strict HTTP parsing, because no conforming client sends one.

## 0004 — WebSocket binary messages (2026-11-25)

ache supports binary messages: `on_message` and the runtime `receive`
carry `Text of string | Binary of string`, and `send_binary` sends one. The
text-only choice (plans/ache-websocket_PLAN.md, made for yuka) saved little
code and failed every binary client, for example Yjs; this goes into the
same API break as the close reason (0001). Only text is checked as UTF-8.
A plain variant, not polymorphic: extensions such as permessage-deflate
change payload encoding (RSV bits), not message kinds.

## 0005 — WebSocket `upgrade` takes the session function on every runtime (2026-11-25)

`upgrade reqd (fun ws -> ...)` on Lwt, Eio and Miou: the adapter runs the
session next to the connection loops. ache-eio and ache-miou call the
request handler inside the read loop, so a session that blocks there would
deadlock, and `Server.run` gives the caller no switch or task to start one.
Eio finds the connection through a fiber-local key, Miou through an effect
handler around the request handler (a domain-local value mixed connections
when two handlers waited before `upgrade`). The connection waits for the
session and cancels it only on server shutdown; `Closed` from a session is
ignored, another exception closes with 1011.

Amended 2026-12-04: ache-lwt ran the session with `Lwt.async` and did not
follow this entry. It now does: Lwt finds the connection through an
implicit callback key (`Lwt.with_value`), so `upgrade` works after the
handler waited. A session that ignores `Lwt.cancel` is no longer waited for
after the grace. `Ache_lwt.Websocket` also works on a connection that no
ache-lwt server runs (its own tests drive one by hand); there the session
runs like `Lwt.async`.

## 0006 — Server timeouts are on by default (2026-11-25)

The runtimes turn on `?head_timeout` (30 s) and `?idle_timeout` (60 s) by
default, and the new in-progress timeouts (body-read progress and write
progress, 60 s each; plans/operations_PLAN.md). Passing `None` turns one
off. Node, Cowboy, hyper and Go all ship timeouts on; with them off, a slow
client holds a connection and its handler forever. The core stays I/O-free:
it only reports which timeout applies, the runtime keeps the clock.

## 0007 — Reject request targets that RFC 9112 and RFC 3986 do not allow (2026-11-25)

The server answers 400 to a target with `#`, a raw byte above 0x7F, other
bytes outside RFC 3986 (`"`, `<`, `>`, `{`, `}`, `|`, `^`, `` ` ``, `\`),
userinfo in an absolute-form target (`http://u:p@host/`), an absolute-form
target with an empty host, and a `Host` with an empty host (`:80`).
Before, `target_char` accepted every byte above space but DEL and the
target stayed opaque. Cowboy and llhttp reject these; RFC 9110 §4.2.1 says
a recipient MUST reject an empty host and §4.2.4 that userinfo SHOULD be
treated as an error. Strict, as the rest of ache's request parsing.

## 0008 — Client pipelining is limited and never carries a non-idempotent request (2026-11-25)

`Config.max_pipelined_requests` (default 1: a request is written only
after the previous response is complete) limits how many requests wait
for a response on one connection. A request with a non-idempotent method is
never written while another response is pending, whatever the limit.
Before, a POST went out behind a pending GET, and if the connection
dropped ache told the application it could retry the POST. The default
follows undici: servers that close after promising keep-alive make
pipelining unsafe by default. Benchmarks that pipeline set the limit.

## 0009 — Keep-Alive timeout hints (2026-11-25)

With `?idle_timeout` set, the server sends `Keep-Alive: timeout=<s>` on
persistent responses (plus `max=` when `max_requests_per_connection` is
set) and keeps its own timer 1 s longer, so a client that trusts the hint
never writes into a closing socket (Node `keepAliveTimeoutBuffer`). The
client reads the hint and treats the connection as not reusable 2 s before
it expires (undici). Not on HTTP/1.0 responses that close.

## 0010 — Bounded drain of an unread request body (2026-11-25)

After the response is complete the server drains at most
`Config.max_discard_body` (256 KiB, Go's value) of an unread body. A
`Content-Length` remainder above it, or a chunked body that passes it while
being discarded, makes the response `connection: close` (or closes after
it). Before, a 413 to a 10 GB upload read the 10 GB.

## 0011 — Total budget for chunked-encoding overhead (2026-11-25)

A chunked body fails with a parse error when its non-data bytes (chunk
lines and extensions) exceed the data by more than 16 KiB, with Go's
formula (`internal/chunked.go`: add line bytes + 2 per chunk, subtract
16 + 2 × data, clamp at 0). The per-line `max_header_size` bound alone let
a client send 16 KiB of extension per body byte (CVE-2023-39326 class).

## 0012 — The server's 400 error carries its reason (2026-11-25)

`Server_connection.error` (and `Request_descriptor.error`) has
`` `Bad_request of string `` instead of `` `Bad_request ``: the string says
why the request was rejected (a bare LF, an obs-fold, a bad
Content-Length, a target that does not fit the method), for logs. Not an
accessor on the connection: the error handler is not given the connection,
so it could not call one. The default error handler does not put the
reason in the response, so nothing the client sent is echoed back. The
reason only names bytes escaped with `%C` or `%S`. h11 carries a message
on every protocol error in the same way.

## 0013 — Automatic 100 Continue is opt-in (2026-11-25)

`Config.auto_continue` defaults to `false`. With it on, the first
`schedule_read` on the body of an HTTP/1.1 request with
`Expect: 100-continue` sends `100 Continue` if no response has started and
no 100 was sent; it is sent even when body bytes already arrived (RFC 9110
§10.1.1 allows either; Go does the same). Off by default so that existing
servers keep deciding with `respond_with_informational` and a handler that
rejects without reading never sends 100.

## 0014 — HTTP/1.1 trailers: received framing fields are dropped (2026-11-25)

Received trailer fields that Go's `badTrailer` list names (framing,
routing, authentication, content processing: `content-length`,
`transfer-encoding`, `host`, `trailer`, `te`, `connection`, `keep-alive`,
`authorization`, `content-type`, ...) are dropped, not an error: the body
is already whole, and dropping means such a field can never override the
head. Sending one with `Body.Writer.close ~trailers` raises
`Invalid_argument`, as does a trailer on a body with `Content-Length`. A
`Trailer` declaration is ignored. The server sends trailers only when the
request had `TE: trailers` and drops them otherwise; the client always
sends them on a chunked request. The writer is `close ?trailers` (task 25),
not `close_with_trailers` (http2_PLAN.md decision 7).

## 0015 — An idle or drained WebSocket closes with 1001 (2026-11-25)

When a WebSocket connection receives nothing for the runtime's idle timeout
(`Websocket.read_timeout`), or the server drains it at a graceful stop
(`Server_connection.drain`), ache sends a close frame with code 1001 (going
away), not 1011 (internal error). RFC 6455 §7.4.1 gives 1001 for "a server
going down", and an idle timeout is the server leaving the connection on
purpose, not a failure: a client that sees 1011 may report a server error or
back off as after a crash. 1011 stays the code for a session that raises.
The connection closes when the frame is written; it does not wait for the
client's close frame.

## 0016 — A CONNECT request has no body; its framing fields are ignored (2026-11-25)

The server reads no body after a `CONNECT` request head, even with
`Content-Length` or `Transfer-Encoding`: the bytes after the head belong to
the tunnel (after a 2xx) or are dropped with the connection (decision 0007
closes after a CONNECT that is not tunnelled). RFC 9110 §9.3.6 says a
CONNECT request has no content; llhttp ends the message at the head
(`request/method.md:99`). Not a 400: some clients send `Content-Length: 0`
on CONNECT, and ignoring the fields is what llhttp does. Documented in
docs/ache.md "Protocol behavior".

## 0017 — Several empty lines before a request are skipped (2026-11-25)

The server skips any number of empty lines (CRLF) before a request line, as
llhttp does, counted against `max_header_size` with the head. Before, ache
skipped one and answered 400 to a second; legacy clients add a CRLF after
a POST body, which then meets the next request's leading CRLF. RFC 9112
§2.2 asks to ignore at least one.

## 0018 — `Server_connection.error_status` maps an error to its status (2026-11-25)

`error_status : error -> Status.t` gives the status ache sends for each
server error (`` `Bad_request _ `` → 400, `` `Exn _ `` → 500, ...), so an
error handler that only needs the status writes
`Status.to_code (error_status e)` instead of listing the cases. Added
because `` `Bad_request of string `` (0012) broke handlers that matched
`#Status.standard`.

## 0019 — The server's WebSocket close waits for the client's close frame (2026-11-25)

`Ache.Websocket.close` keeps reading after its close frame: it drops data
messages, and ends the connection at the client's close
frame (given to `on_close`) or the end of input (RFC 6455 §7.1.1). Before,
it stopped parsing at once, so `client_close` never saw the client's answer
and a paused reader could miss it. Protocol errors (1002, 1007, 1009) still
stop reading at once. No timeout: a caller wraps `close` in its own.
Raised by the CodeRabbit review of PR #2.
Amended 2026-11-25 (t-pr2-review 6a6f42b): a ping that arrives after our
close frame still gets a pong. RFC 6455 §5.5.2 exempts only an endpoint
that has received a Close; §5.5.1 forbids only data frames after ours.
The "No timeout" sentence is superseded by 0021.

## 0020 — A WebSocket session that returns closes the connection with 1000 (2026-11-25)

On Lwt, Eio and Miou, when the session returns (or raises `Closed`), the
adapter calls `close` with 1000; it does nothing when the connection has
already ended. Before, the connection stayed open with nobody reading: at 8
queued messages reading paused, and the end of input was never seen. The
session is the lifetime of the connection; code that keeps a `t` past its
session must keep the session running.

## 0021 — A WebSocket close waits at most `close_timeout`, 10 s by default (2026-11-25)

After the server's close frame (0019), `Websocket.read_timeout` reports a
`Close` phase, and every runtime takes `?close_timeout` (default
`Some 10.`, `None` waits forever). It is a deadline from the moment the
close frame is queued, not an idle timer: messages that the client
keeps sending are dropped and do not restart it, so a peer cannot hold the
connection by talking. At the deadline the connection closes without the
answer (`on_close None`) and the socket closes without lingering. A
close after a protocol error, an idle timeout or a drain stops reading at
once and does not use it. The idle timeout (60 s, per read) was not reused
for that reason, and because a close handshake is one round trip: Python
`websockets` waits 10 s, Node `ws` 30 s, coder/websocket 5 s.

## 0022 — The encoder keeps a grown write buffer up to 64 KiB (2026-11-26)

A full write buffer is replaced by one of min(64 KiB, max(2 x size, size + len)) bytes and kept, so same-shaped responses reuse it; a write over 64 KiB and the current buffer gets a buffer of its own. Before, each large response allocated a new bigarray, which paced the major GC (devkit 12 KiB keep-alive: 20.7 major cycles per 1k requests -> 0.6). The cap is a constant, not a Config field: it bounds memory per connection (up to 64 KiB, before: the largest write, unbounded) and matches max_pending_output's default. Task 54.

Amended 2026-11-27: WebSocket frame and message buffers follow the same
rule (kept up to 64 KiB plus the 14-byte frame header; larger ones are
dropped after use). Before, a message buffer stayed at its largest size, up
to `max_message_size`. Task 67.

Amended 2026-11-30: the server connection also keeps the response body
buffer and the request body buffer. A streamed response starts with the
buffer that the previous response body ended with, and a request body
starts with the buffer of the previous request body once that body has
delivered its end with no bytes left (decision 0025), up to 64 KiB. A client
connection hands on its response body buffers by the same rule. Before,
each streamed response started again from `response_body_buffer_size` and
grew (4 KiB to 64 KiB is four new bigarrays), and each request body
allocated its first buffer. These bigarrays lived as long as the request,
so they were promoted, and their external memory paced the major GC. On
`POST /echo` with 64 KiB (64 connections), user instructions per request
went from 220k to 148k on ache-lwt, 241k to 119k on ache-eio and 173k to
86k on ache-miou, and ache-lwt ran 4.9 major collections per 1k requests,
not 30. The buffers stay with the connection until it closes, and the GC
frees them then; they do not go to the buffer pool. Cost: 1,000 idle
connections that each echoed 64 KiB, 50 at a time, held 22-23 MB more RSS
on ache-lwt and ache-eio (about 22 KiB each) and 4 MB more on ache-miou;
the bound is 64 KiB for the request body buffer and max(64 KiB,
`response_body_buffer_size`) for the response body buffer, which starts at
`response_body_buffer_size` as before. A request body buffer that grew past
64 KiB, because bytes waited unread, is dropped when its body delivers its
end. In the worst case, with the default `response_body_buffer_size`, an
idle connection holds 124 KiB more than before (a 64 KiB request body
buffer, and a 64 KiB response body buffer in place of a 4 KiB one, next to
the 64 KiB write buffer): about 1.2 GB for 10,000 idle connections.
Giving the buffers to the pool at close would not lower the memory of idle
connections, and shrinking them after idle requests would add state for a
cost that the write buffer already has.

## 0023 — The server lingers only when the client may still be sending (2026-11-26)

A server connection that closes shuts down its send side and then reads to
end of input (the linger, RFC 9112 §9.6) only when input may still arrive:
the request body was not read to its end, the connection closes on a
request it could not parse or an error response sent before the request
ended, or bytes are already buffered after the last request. A request
that was read whole and answered with `Connection: close` closes at once.
Same rule on every runtime, whatever the timeouts (ache-miou skipped the
linger when untimed, ache-eio and ache-lwt always lingered). The core
answers it (`Server_connection.lingers`), so the runtimes do not
re-derive it. Reason: the linger exists to keep a reset from destroying
the response when the client is still writing; when the request ended,
nothing is in flight. It cost about 60k instructions and most of the
promoted words of a closed eio connection (runtime-cost F3, F8). Go's
net/http lingers on the same condition (`closeWriteAndWait` only when the
request body was not consumed); nginx's `lingering_close on` is the same
heuristic. Risk accepted: a client that pipelines after a
`Connection: close` request it sent itself may see a reset.

## 0024 — After a completed WebSocket close handshake the socket closes at once (2026-11-26)

When both close frames have been exchanged, nothing may follow on the
connection (RFC 6455 §5.5.1), so the server closes the TCP connection
without lingering, on every runtime. Before, all three runtimes sent FIN
at once but kept reading until the client's FIN or the idle timeout
(task 48), which holds a socket for up to 60 s against a client that never
closes. A close after a protocol error, an idle timeout or a drain still
lingers under 0023 (the client may still be sending). This is the
WebSocket answer of `Server_connection.lingers` (0023). Amends 0019.

## 0025 — Body bytes passed to `on_read` are valid only until it returns (2026-11-27)

`Body.Reader.schedule_read`'s `on_read` gets bytes that the library may
reuse once `on_read` returns; an application that keeps them must copy
them (`Bigstring.substring` or `Bigstring.blit`). This is httpun's and httpaf's rule.
Before, ache promised that it never reused them, so each 4 KiB read of a
request body allocated a new bigarray, whose external memory paced the
major GC: reusing the buffer saves 41% of an eio POST with a 64 KiB body
and 23-29% on miou (runtime-cost-2 G2). ache has no release yet, and the
known users (devkit's Httpev, yuka) copy inside `on_read`, so no published
contract breaks; CHANGES.md marks it as a breaking change for anyone who
kept the bigstring. Client response bodies follow the same rule.

## 0026 — Each domain keeps a bounded pool of connection buffers (2026-11-27)

ache-eio and ache-miou servers take a connection's read and write buffers
from a per-domain pool (`Ache_private.Buffer_pool`) and give them back when
the connection ends: at most 4 sizes of up to 64 KiB, 64 buffers and 256 KiB
per size, so a domain holds at most 1 MiB after a burst. The default
`Config` uses two sizes, 64 read buffers of 4 KiB and 64 write buffers of
1 KiB, so 320 KiB. The limits
are constants, like 0022. Per-connection bigarrays paced major collections,
which are stop-the-world with several domains: at 8 domains a closed
connection cost 32% less on eio and 48% less on miou (runtime-cost-2 task
65). The pool stays in `Ache_private` (ache-lwt can use it there); the
buffers are not cleared, because the core reads only bytes it wrote.

## 0027 — ache-lwt is 64-bit only (2026-11-28)

`Ache_lwt.Timeout` keeps deadlines as `int` microseconds since the epoch
(about 1.8e15), which needs a 63-bit `int`; `ache-lwt.opam` says
`available: arch != "x86_32" & arch != "arm32"`. Reason: float deadlines
allocate and call `caml_modify` on every `set` (lwt-connection-cost task
36), and a 31-bit count from process start wraps after 18 minutes in
microseconds or 12 days in milliseconds. OCaml 5 has no 32-bit native
backend, so 32-bit means bytecode only, which ache does not test.

## 0028 — The server also lingers when it closes a connection the client kept open (2026-11-28)

Amends 0023. `Server_connection.lingers` is also true when the request
whose response ends the connection was persistent from the client's side
(no `Connection: close`, not HTTP/1.0 without keep-alive): the handler's
response says `connection: close`, `max_requests` is reached, or a 500
follows a handler exception. The client may have pipelined a request that
is still unread in the kernel, and `close()` with unread input sends a
reset that destroys the unreceived part of the response (PR #7 review: an
8 MiB response arrived cut to 0.5-0.9 MiB). A client that sent
`Connection: close` itself, and an idle-timeout close between requests,
still close at once, so the measured close path is unchanged (eio close
51.6k vs 51.2k user instructions per request). Same rule on every runtime.

## 0029 — ache-miou's main task never runs application code (2026-11-28)

The connection's main task writes a plain response itself (runtime-cost-2
task 72), but before any step of the write loop that may call the
application (a flush callback, a request body callback, a pipelined
request's handler, the error handler, an upgraded protocol;
`Ache_private.Server_connection.write_calls_back`) it hands the loop to the
write task. Reason: blocking in those callbacks is supported on miou, and
the main task runs the connection's timeout actions and sessions and may
lead the domain's timers; a leader blocked in a flush callback delayed
another connection's 0.5 s head timeout to 5.4 s (PR #8 review). The plain
path keeps task 72's saving (miou close +0.05%, keep-alive +0.4%). The
predicate must follow any new callback path in the core write path. The
client does the same with `Ache_private.Client_connection.write_calls_back`
(a flush callback, the error handler, an upgraded protocol): a connection
per request costs 14% fewer client instructions (127.0k to 109.1k), and
keep-alive is unchanged (+0.2%). The main task still answers the flushes
of a write that an abort cancelled (`report_write_result t `Closed`); it
leaves the timers and stops its ticker before that, so a callback that
waits there does not hold them (it delayed a 0.3 s head timeout to 2.8 s
when the aborted connection was elected leader).

## 0030 — The TLS packages pin tls to a fork that copies records fewer times (2026-12-02)

ache-eio-tls, ache-lwt-tls and ache-miou-tls pin `tls` and its runtime
package to davesnx/ocaml-tls 538317676b (version `2.1.5+copies`): ocaml-tls
2.1.5 plus the series open upstream as mirleft/ocaml-tls#542 to #549, which
removes copies of each TLS record. Reason: 64 KiB TLS echo costs 36 to 42 %
fewer user instructions per request, and 64 KiB TLS responses 34 to 36 %
fewer, with 2.3 to 3 times fewer major collections (PR #66).

Rules that follow from it:
- The fork keeps a reference to the string given to `Tls.Engine.handle_tls`
  for a partial record (`lib/engine.ml`, `handle_tls`). Every caller passes
  a string that it never writes again: a fresh copy of the bytes read, not a
  reused read buffer. The TLS suites check this on every runtime ("one
  request record in two TCP reads"; empty records across two 16 KiB reads).
- The pin is temporary and stays in the published `.opam` files as it is.
  opam-repository does not accept `pin-depends`, so no ache release is
  published while it is there: first upstream ocaml-tls releases the series
  and the packages depend on that release, or ache vendors the changes.

Amended 2026-12-02: the vendored engine of 0031 keeps a reference to the
string given to `Tls.Engine.handle_tls` only when that string ends inside a
record (`tls/engine/engine.ml`, `handle_tls`: `fragment` is the input when
bytes are left over, `""` otherwise). Every record it handles is copied out:
decrypt reads it into a scratch buffer and returns a new string, and the
other paths use `String.sub`. So a caller may give `handle_tls` a reused
buffer when the string holds only complete records. ache-eio-tls's server
does this (`Server_flow.pull`): it keeps a partial record in its own input
buffer and passes one complete record at a time, through one reused buffer
for records over 2 KiB; any other input is still a fresh string. Reason: a
fresh 16 KiB string per read went to the major heap and drove a major cycle
about every 20 requests on 64 KiB TLS echo; the reused buffer gives −28 %
user instructions there, for +127 minor words per request (accepted by the
user). If the engine starts keeping a reference to a complete record's
string, the reused buffer is overwritten under it and the Eio TLS test
"POST echo of 200 kB" fails with a corrupt body.

Amended 2026-12-03: `Server_flow.pull` reads at most 2^14 + 261 bytes at a
time (the largest TLS 1.3 record, tls-eio's read size); the rest of its
input buffer, up to 2^14 + 2053 bytes, only completes a larger TLS 1.2
record. Reason: "a write cancelled behind a key update" failed 11 of 30
isolated macOS runs with reads of up to 2^14 + 2053 bytes, and 0 of 30 with
this limit (main before the record framing: 1 of 60). On macOS a key update
costs the engine about 2 ms, against about 4 µs on Linux, so the test's
timing depends on how many key updates one read holds; the exact mechanism
is not proven.

Amended 2026-12-03 (task 139): ache-lwt-tls and ache-miou-tls, server and
client, and the ache-eio-tls client do the same through
`adapters/common/tls_input.ml`. Each TCP read goes into its own buffer of
2^14 + 261 bytes and is then added to the input buffer, because a client's
read can wait while its idle check (`input_waiting`) reads the bytes that
came before (test "an empty line, then one in two TCP writes"). A read that
is exactly one record, with nothing buffered, goes to the engine from the
read buffer. Reason: 64 KiB TLS echo −26 % (Lwt) and −29 % (Miou) user
instructions, major cycles halved; cost +40 to +60 user instructions per
request on Lwt TLS requests that fit one read (0.27 % on /fixed/5).

Amended 2026-12-03: the ache-eio-tls server gives each complete record to
`Tls.Engine.handle_record` with its own plaintext buffer, `Tls_session`'s
`decrypted`. The engine decrypts application data of AEAD suites into that
buffer and keeps no reference to the input string or to the buffer after it
returns; other records and other suites are copied into the buffer. The
session reads the buffer before it hands out another record, and uses the
old `feed` with a fresh string when data is still unread. On send, the
server encrypts with `Tls.Engine.send_application_data_into` into its own
output buffer, up to 4 records of 16 KiB per TCP write, while it holds the
writer slot. Reason: the 16 KiB plaintext string of each received record
and the output string of each sent record went to the major heap; without
them a 64 KiB TLS echo costs about half the user instructions per request
and a 64 KiB TLS response 55 % fewer. One TCP write per record cost 13 %
more kernel instructions than 4 records per write.

Amended 2026-12-03 (task 143): ache-lwt-tls and ache-miou-tls, server and
client, and the ache-eio-tls client do the same through
`adapters/common/tls_input.ml` and `tls_output.ml`. A complete record goes
to `Tls_session.feed_record` straight from the input buffer, since the engine
keeps no reference to it; while decrypted data is unread, it goes to `feed`
as before. Writes are encrypted with `send_application_data_into` into a
buffer of the connection, sized for the records of the write, at most 5
(about 83 KB), while the writer slot is held and after the engine's queued
answers are written. Reason: Lwt and Miou TLS 64 KiB echo −47 % and 64 KiB
response −52 % user instructions per request, every TLS row with fewer minor
words. With at most 4 records, the last bytes of a 64 KiB response and its
head went in a second TCP write: 2 writes per response, +30 % kernel
instructions and +17 % minor words on Lwt.

## 0031 — ache keeps ocaml-tls and mirage-crypto's ciphers as its own code (2026-12-02)

Supersedes the pin of decision 0030. The new package `ache-tls` holds
ocaml-tls from davesnx/ocaml-tls 538317676b (2.1.5 and the copy patches of
0030) as the library `ache-tls` (module `Tls`), and the symmetric ciphers of
mirage-crypto 2.4.1 as `ache-tls.crypto` (module `Tls_crypto`). The runtime
glue of ocaml-tls moves into the runtime packages with its module names:
`Tls_eio` and `X509_eio` in ache-eio-tls, `Tls_lwt` and `X509_lwt` in
ache-lwt-tls, `Tls_miou_unix` in ache-miou-tls. The packages no longer
depend on `tls`, `tls-eio`, `tls-lwt`, `tls-miou-unix` or `mirage-crypto`,
and have no `pin-depends`. Reason: ache can change the TLS code it runs
(fewer copies, faster record ciphers, key export for kernel TLS) and still
publish to opam-repository, which does not accept `pin-depends`.

Rules that follow from it:
- The code is ordinary ache code: built with ache's flags, formatted with
  its `.ocamlformat`, tested by ache's suites. It is not a dune vendored
  directory. Each copied directory keeps the upstream LICENSE.md and a
  PROVENANCE.md (source, commit, changes made in ache); the packages
  install both, and their `license` fields name every license.
- The module stays `Tls`, so a program cannot link `ache-tls` with the `tls`
  package of opam.
- `Tls_crypto` must link into one program with the mirage-crypto of opam,
  which x509, mirage-crypto-rng, -pk and -ec use: every C symbol is
  `ache_mc_*`, not `mc_*`. Certificates, public keys and random numbers stay
  with those opam packages.
- The fresh-string rule of 0030 for `Tls.Engine.handle_tls` holds.

## 0032 — No ache library has the dune name `tls` (2026-12-02)

The ocaml-tls engine of 0031 is the library `ache_tls_engine` (installed as
`ache-tls.engine`). `ache-tls` is the one-module library `ache_tls`, whose
module `Tls` re-exports `Ciphersuite`, `Config`, `Core`, `Engine` and
`Packet` of `Ache_tls_engine`, so programs still write `Tls.Config.server`.
The other engine modules, and `Tls_crypto`, are internal to ache-tls. Their
libraries stay public: dune installs a package-private library's `.cmi` files
where ocamlfind does not look, so `Tls.Config` would not compile with
ocamlfind or `#require`. Reason: dune 3.25 resolves the `tls` that an
installed library requires (tls-lwt, httpcats) to any library of the
project whose dune name is `tls`, private or public, and then stops with
"Conflict between the following libraries". This broke the comparison
servers of benchmarks/vs that run httpun-lwt-unix and httpcats. A separate
dune project for tls/ or benchmarks/vs also avoids the conflict, but tls/
tests and benchmarks/vs use the private library `ache_test_certs`, and a
nested project does not read the root `.ocamlformat`.

## 0033 — Server.run grows the minor heap with several domains (2026-12-02, amended 2026-12-03)

Superseded by 0039.

With more than one domain and no `?minor_heap_words`, `Ache_eio.Server.run`
and `Ache_miou.Server.run` set each serving domain's minor heap to the
larger of `clamp(256k * domains, 1M, 2M)` words and the calling domain's
size. They never shrink a minor
heap set with `OCAMLRUNPARAM` or `Gc.set`. With one domain the GC settings
are unchanged, and an explicit `?minor_heap_words` still sets that size.

Reason: in OCaml 5 every minor collection stops all domains. With the
runtime's 256k words, user instructions per keep-alive request grow with
the domain count: eio +23 % at 8 domains and +141 % at 64, miou +15 % and
+457 %, TLS +439 % (eio) and +579 % (miou) at 64. With 4M words they stay
within 2 % from 1 to 64 domains, and no measured row costs more (task 116,
.workplace/docs/scaling-64 and minor-heap). Cost: about 31 MiB more
resident memory per domain under load (245 MiB at 8 domains, 1.9 GiB at
64). One domain stays unchanged: the gain there is 2 to 17 % for the same
memory. `?domains` defaults to `Domain.recommended_domain_count ()`, so
without options this applies on every multi-core host (about 2 GiB more on
64 cores); the user chose this over growing the heap only for an explicit
`?domains`, or under a cap on the total.

Amendment (2026-12-03): the size depends on the domain count instead of a
fixed 4M words, which the user chose over 4M, opt-in only, and one smaller
fixed size. Measured with 256k to 4M words at 2 to 64 domains, eio and
miou, plain and TLS, keep-alive `/fixed/5`, median of 3
(.workplace/docs/minor-heap-by-domains): 1M words costs within 3 % of 4M
up to 4 domains and up to 8 % more from 8; 2M words costs within 1.3 % of
4M at every count. The rule gives 1M at 2 to 4 domains and 2M from 8, at
most 2.9 % above 4M, and halves the extra memory: about 15 MiB more
resident memory per domain under load (0.9 GiB at 64 domains, against
1.9 GiB with 4M words). Not measured: 1 domain, `Connection: close`, and
5 to 7 domains (1.25M to 1.75M words).

## 0034 — ache-tls is 64-bit only and does not build with MSVC (2026-12-03)

The elliptic-curve C code in `tls/ec/src/native/` keeps only the 64-bit
fiat-crypto field code and tables; the `*_32.h` files (about 144k lines)
are deleted, and each stub stops with `#error` on a 32-bit or MSVC
compiler. `ache-tls.opam` says
`available: arch != "x86_32" & arch != "arm32" & os != "win32"`.
Reason: as in 0027, OCaml 5 has no 32-bit native backend, ache tests only
64-bit macOS and Linux, and the 32-bit path (also the MSVC path, which has
no 128-bit integers) was never built or tested here.

## 0035 — The default error handler sends the status only, also for an exception (2026-11-30)

`Server_connection.default_error_handler` writes the status code as the body
for every error. For `` `Exn `` it no longer writes `Printexc.to_string exn`:
exception text can name files, hosts, users or queries, and any client could
read it. An application that wants the text logs it in its own error handler.
Same reason as 0012 for the 400 reason. The examples follow. Accepted by the
maintainer on 2026-11-30 (audit finding F08).

## 0036 — Server and client timeouts read CLOCK_MONOTONIC from a core C stub (2026-11-30)

`Ache.Ache_private.Clock.monotonic` calls `clock_gettime(CLOCK_MONOTONIC)`
in `lib/ache_clock_stubs.c` (unboxed, noalloc). ache-lwt, ache-miou and
ache-eio's system default read it for every deadline. The `Date` header
keeps the wall clock. `Ache_lwt.Timeout.create`,
`Ache_lwt.Server.create_connection_handler`, `Ache_lwt.Server.run`,
`Ache_miou.Server.create_connection_handler` and `Ache_miou.Server.run`
take `?clock` (`Ache_lwt.Clock`, `Ache_miou.Clock`, default `monotonic`),
and the timer tests use a manual clock. Reason: a wall-clock step made every
deadline late or early (NTP, a resumed VM), and the timer tests asserted
elapsed windows that failed on slow CI. The stub adds no dependency, where
`mtime` would be a new one for ache-lwt and ache-miou. It costs 42 ns against
46 ns for `Unix.gettimeofday`. Limit: `Miou_unix.sleep` and Lwt's select and
poll engines sleep in wall-clock time, so a backward step can still delay a
timeout on those until the sleep ends. It needs a Windows path if Windows is
ever supported. Accepted by the maintainer on 2026-11-30 (audit finding F15).
Since 2026-12-06 the timeouts of ache-miou wait on a `CLOCK_MONOTONIC` timerfd
on Linux, so there the limit holds only for `grace`.

## 0037 — A request head has at most `Config.max_header_fields` field lines (2026-12-04)

`Config.max_header_fields` (default 100, as hyper; ax uses 128) limits the
field lines of a request head. A request with more gets 431. Folded lines,
response heads and trailer sections are not counted; `max_header_size`
still limits their bytes. The count adds no allocation per field. Values
below 1 are rejected at create.

This reverses a working decision of 2026-12-02 that kept only
`max_header_size` (16 KiB caps a head at about 4,000 fields), because the
parse costs about 30 ns and 10 minor words per field, in a straight line, so
the worst head costs less per byte than a stream of minimal requests. That
holds for the parser, but each field stays in `Headers.t` for the life of
the request, and a handler lookup is linear in the fields: 12 lookups that
miss on 2,328 fields of the same name length cost about 65 µs more. The limit
bounds what one request makes every handler pay, as hyper and ax do.

## 0038 — ache, ache-eio and ache-miou are not available on Windows (2026-12-04)

`ache.opam`, `ache-eio.opam` and `ache-miou.opam` say
`available: os != "win32"`. Reason: the core's C stub reads
`clock_gettime(CLOCK_MONOTONIC)`, which MSVC does not have, and the stub of
ache-miou includes `sys/socket.h` and `sys/uio.h` for `sendmsg`, which
Windows does not have. ache-eio runs on any Eio flow but needs the core.
ache tests only macOS and Linux. Unlike ache-lwt (0027) and ache-tls (0034),
these three packages keep 32-bit: the core reads integers wider than 31 bits
through `Int64` and limits decimal digits by `Sys.int_size`.

## 0039 — Server.run does not change the minor heap (2026-12-06)

Amended by 0041 for 8 or more domains.

This supersedes 0033. `Ache_eio.Server.run` and `Ache_miou.Server.run`
no longer grow the minor heap of their domains. Without
`?minor_heap_words` they do not change the GC settings at any domain
count; with it, each serving domain sets that size, as before.

Reason: with 4 domains, the 1M-word default raised peak resident memory
from 22 to 48 MB (eio) and from 44 to 69 MB (miou) in the bser hello-world
benchmark (wrk, 64 connections, 30 s, median of 3), and requests per
second did not rise: 560.6k with 1M words against 575.6k with the
runtime's 256k words on eio, 500.3k against 502.9k on miou, within the
noise of about 4 %. The user chose to drop the default and keep the
option for workloads that gain from a larger heap
(.workplace/docs/perf-1.0/154-multicore-memory-p99).

## 0040 — Eio timeout actions run in a fiber of the domain's timer (2026-12-06)

On ache-eio the server timeouts of all connections of a domain share one
timer: one fiber per domain keeps the deadlines in a heap and, on Linux
with the system clock, waits on a timerfd. When a deadline passes it forks
the action (for example `error_handler` with `` `Request_timeout ``) into
the connection's switch. That fiber does not see the `Eio.Fiber` bindings
of the code that applied the connection handler; before, a fiber per
connection ran the actions and saw them. Reason: the per-connection fiber
and its two sleeps cost about 15,000 user instructions per connection;
with the shared timer, a request on its own connection with timeouts on
costs 51,429 in place of 63,991 (defaults off: 48,727). Eio has no public
API to copy fiber bindings to another fiber, and forking one per connection
to keep them costs most of the gain. A sleeper in Eio 1.3's timer queue
also costs each event-loop round a polymorphic compare of two `Mtime.t`,
which the timerfd avoids. The user accepted the change (2026-12-06).

Limit: the timer belongs to the domain. If an exception that escapes the
scheduler, such as `Sys.Break` from a signal handler, ends an event loop while
a connection is open, a later `Eio_main.run` in the same domain starts no
timer fiber and its server timeouts do not fire. Eio has no public name for an
event loop to tie the timer to, so this is not fixed.

## 0041 — Server.run grows the minor heap from 8 domains (2026-12-06)

This amends 0039. Without `?minor_heap_words`, `Ache_eio.Server.run` and
`Ache_miou.Server.run` with 8 or more domains set each serving domain's
minor heap to 2M words, or to the calling domain's size when that is
larger; they never shrink a minor heap. With 1 to 7 domains they do not
change the GC settings, as 0039 says. An explicit `?minor_heap_words` sets
that size at any domain count.

Reason: the user asked for a default again, but only with many domains, so
that 1 to 7 domains keep a low resident memory. Measured on the branch of
task 161 against 1ea6941, keep-alive `/fixed/12`, wrk with 64 connections
per domain, median of 3, interleaved (.workplace/docs/perf-1.0/161): at 64
domains 2M words cost 6 % (eio) and 66 % (miou) fewer user instructions
and 20 % and 35 % fewer user cycles per request, p99 2.5 -> 2.9 ms (eio)
and 9.0 -> 3.1 ms (miou), peak resident memory 360 -> 1207 MiB and 367 ->
1247 MiB. At 8 domains: -8 % and -14 % user instructions, +4 % and +3 %
requests per second, 51 -> 166 MiB and 50 -> 162 MiB. At 4 domains the
branch matches the base (29 and 28 MiB). Size: 4M words cost at most
0.5 % fewer user instructions and 5 % fewer user cycles than 2M, for
twice the memory (2.2 GiB at 64 domains). Threshold: at 6 domains 2M
words gave +3 % (eio) and +4 % (miou) requests per second, within the
noise of about 4 %, for 3.2 times the resident memory; at 4 domains eio's
user cycles rose 9 %.

## 0042 — Eio socket writes are sent directly, and write loops yield (2026-12-07)

ache-eio first sends with `sendmsg(MSG_DONTWAIT)` and uses Eio's write only
when the socket is full or fails. Reason: Eio returns to the fiber after the
client can have the response, so the client closes before the FIN and keeps
its port in `TIME_WAIT` (docs/ache-eio.md, "Socket writes").

A direct send does not let another fiber run. A handler that streamed from
flush callbacks to a fast client kept its domain: a second client waited 4.7 s
of a 5 s stream, and `stop` with `grace` did not end the server. So the write
loop yields after 256 KiB without a wait, where a write counts as 4 KiB at
least. The yield comes before a write, never between the last write and the
FIN. ache-miou and ache-lwt had the same fault before this change: ache-miou
now yields after 16 writes in a row, and ache-lwt pauses with the 500 us limit
that its body reads already had.
