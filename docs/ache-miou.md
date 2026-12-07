# ache-miou

ache on Miou. The protocol behavior, the general limits and the TLS notes
are in [ache.md](ache.md).

## Quick start

The same server and client as in [ache-eio](ache-eio.md#quick-start), with
`ache-miou`. As with Lwt, `Ache_miou.Server.run` ignores `SIGPIPE`, and an
application that serves with `create_connection_handler`, as below, must
ignore it itself. The server runs each connection in its own task, made
with `Miou.async ~orphans`, closes the socket when the handler returns, and
collects ended tasks with `Miou.care`. The client calls `Client.shutdown`
from the task that called `Client.create_connection`, because Miou requires
a task to await the tasks it created.

<!-- example: examples/miou/miou_hello_server.ml -->
```ocaml
open Ache

let request_handler _client_address reqd =
  let body = "Hello, world!\n" in
  let headers = Headers.of_list [ "content-type", "text/plain" ] in
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers `OK)
    body

let error_handler _client_address ?request:_ error start_response =
  let body = start_response Headers.empty in
  (match error with
  | `Exn exn -> prerr_endline (Printexc.to_string exn)
  | _ -> ());
  Body.Writer.write_string
    body
    (Status.to_string (Server_connection.error_status error));
  Body.Writer.close body

let rec clean_up orphans =
  match Miou.care orphans with
  | None | Some None -> ()
  | Some (Some connection) ->
    (match Miou.await connection with
    | Ok () -> ()
    | Error exn -> prerr_endline ("connection error: " ^ Printexc.to_string exn));
    clean_up orphans

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let handler =
    Ache_miou.Server.create_connection_handler ~request_handler ~error_handler
  in
  Miou_unix.run @@ fun () ->
  let socket = Miou_unix.tcpv4 () in
  Miou_unix.bind_and_listen
    ~backlog:128
    socket
    Unix.(ADDR_INET (inet_addr_loopback, port));
  Printf.printf "Listening on 127.0.0.1:%d\n%!" port;
  let orphans = Miou.orphans () in
  let rec accept () =
    clean_up orphans;
    let client, client_address = Miou_unix.accept socket in
    ignore
      (Miou.async ~orphans (fun () ->
         Fun.protect
           ~finally:(fun () -> Miou_unix.close client)
           (fun () -> handler client client_address))
       : unit Miou.t);
    accept ()
  in
  accept ()
```

<!-- example: examples/miou/miou_hello_client.ml -->
```ocaml
open Ache

let error_handler error =
  let message =
    match error with
    | `Malformed_response message -> message
    | `Invalid_response_body_length _ -> "invalid response body length"
    | `Connection_closed -> "connection closed before the response"
    | `Exn exn -> Printexc.to_string exn
  in
  prerr_endline ("request failed: " ^ message);
  exit 1

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  Miou_unix.run @@ fun () ->
  let socket = Miou_unix.tcpv4 () in
  Miou_unix.connect socket Unix.(ADDR_INET (inet_addr_loopback, port));
  let client = Ache_miou.Client.create_connection socket in
  let finished = Miou.Computation.create () in
  let on_error () =
    ignore
      (Miou.Computation.try_cancel
         finished
         (Failure "response body cut short", Printexc.get_callstack 0)
       : bool)
  in
  let response_handler response body =
    Format.printf "%a@." Response.pp_hum response;
    let rec on_read buffer ~off ~len =
      print_string (Ache.Bigstring.substring buffer ~off ~len);
      Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
    and on_eof () = ignore (Miou.Computation.try_return finished () : bool) in
    Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
  in
  let headers =
    Headers.of_list [ "host", Printf.sprintf "127.0.0.1:%d" port ]
  in
  let request_body =
    Ache_miou.Client.request
      client
      (Request.create ~headers `GET "/")
      ~error_handler
      ~response_handler
  in
  Body.Writer.close request_body;
  Miou.Computation.await_exn finished;
  Ache_miou.Client.shutdown client;
  Miou_unix.close socket
```

The output is the same as with [Eio](ache-eio.md#quick-start).

## Serving on several cores

`Ache_miou.Server.run`, called inside `Miou_unix.run`, runs one accept loop
in each of `~domains` Miou domains (by default all of them: the calling
domain and the `~domains` of `Miou_unix.run`). Each domain listens on its
own socket with `SO_REUSEPORT`, so the domains share no socket and no
state. On Linux, the kernel spreads connections between these sockets. On
macOS and FreeBSD, `SO_REUSEPORT` does not spread TCP connections: one
socket gets them, so `run` works but only one domain accepts. Each
connection runs in a task of the domain that accepted it. The handlers run
in several domains at the same time. The calling domain listens first and
the others use its port, so port 0 works: `~on_listen` gets the address
with the port that the system picked, once the first socket listens.
With `~tcp_nodelay:true`, `run` sets `TCP_NODELAY` on each accepted
socket, so that small writes are not held back by Nagle's algorithm. It is
off by default.

`~on_error` gets the exception when the handler of a connection raises:
when `error_handler` raises, or when the core cannot handle an exception.
A peer that resets or closes the connection is not an error. When `accept`
fails because the process or the system has no free file descriptors or
memory (`EMFILE`, `ENFILE`, `ENOBUFS`, `ENOMEM`), `on_error` gets the
exception, and the loop waits 0.1 s and accepts again. For accept errors
about one connection, such as `ECONNABORTED`, `EPERM` or a network error,
`on_error` gets the exception, and the loop accepts again at once.

<!-- example: examples/miou/miou_multicore_server.ml -->
```ocaml
open Ache

let request_handler _client_address reqd =
  let body = "Hello, world!\n" in
  let headers = Headers.of_list [ "content-type", "text/plain" ] in
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers `OK)
    body

let error_handler _client_address ?request:_ error start_response =
  let body = start_response Headers.empty in
  (match error with
  | `Exn exn -> prerr_endline (Printexc.to_string exn)
  | _ -> ());
  Body.Writer.write_string
    body
    (Status.to_string (Server_connection.error_status error));
  Body.Writer.close body

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let domains = int_of_string Sys.argv.(2) in
  Miou_unix.run ~domains:(domains - 1) @@ fun () ->
  Printf.printf "Listening on 127.0.0.1:%d with %d domains\n%!" port domains;
  Ache_miou.Server.run
    ~on_error:(fun exn ->
      prerr_endline ("connection error: " ^ Printexc.to_string exn))
    ~request_handler
    ~error_handler
    Unix.(ADDR_INET (inet_addr_loopback, port))
```

### Set the minor heap size

In OCaml 5, a minor collection stops every domain, and it runs when the
first minor heap of any domain fills. The more domains, the more often this
happens with the runtime's default minor heap of 256k words per domain.

With 8 or more domains and no `~minor_heap_words`, `run` grows the minor
heap of each domain that it serves on, the calling domain too, to 2M words
(16 MiB on 64-bit), or to the calling domain's size when that is larger.
It never shrinks a minor heap. In ache's benchmark (keep-alive, 12-byte
responses, median of 3), 2M words against 256k words changed the cost per
request as follows:

| Domains | User instructions | User cycles | Requests/s | p99 | Peak RSS |
| --- | --- | --- | --- | --- | --- |
| 8 | -14% | -1% | +3% | 2.2 to 1.1 ms | 50 to 162 MiB |
| 64 | -66% | -35% | +20% | 9.0 to 3.1 ms | 367 to 1247 MiB |

With 2M words, a request costs as many user instructions at 64 domains as
at 4. 4M words cost at most 0.5% fewer user instructions and 5% fewer
user cycles than 2M, for twice the memory. At 64 domains the client, not
the server, limited requests per second.

With fewer than 8 domains, `run` does not change the GC settings: at 4 and
6 domains, 2M words gave at most 4% more requests per second and about
three times the resident memory. When your workload gains from another size,
`~minor_heap_words` sets that size in each domain that `run` serves on,
the calling domain too, at any domain count, also with one domain:

```ocaml
Ache_miou.Server.run ~domains ~minor_heap_words:(1024 * 1024) (* ... *)
```

The domains keep their sizes after `run` returns. `OCAMLRUNPARAM=s=4M` sets
the same size for every domain of the process, including domains that ache
does not serve on:

```sh
$ OCAMLRUNPARAM=s=4M dune exec examples/miou/miou_multicore_server.exe -- 8080 8
```

`Gc.set` changes the minor heap of the calling domain only. The domains of
`Miou_unix.run` begin with the size from `OCAMLRUNPARAM`.

Each domain keeps the read and write buffers of the connections that ended
and gives them to its next connections. A domain keeps at most 4 buffer
sizes of up to 64 KiB each, and at most 64 buffers and 256 KiB per size,
so at most 1 MiB. The default `Config` uses two sizes, 4 KiB read buffers
and 1 KiB write buffers, so 320 KiB. With these buffers and 4M words, a
connection that closes after one request costs 16-21% more at 8 domains
than at 1, mostly in Miou's scheduler.

### Poll less often under load

By default, Miou checks for I/O events (`epoll_pwait2` on Linux) after
each task it runs. `Miou_unix.run ~poll:n`, or the environment variable
`MIOU_POLL=n`, lets a busy domain run `n` tasks between two checks. A
domain with no task to run still waits for events at once. In ache's
benchmark (keep-alive, Miou 0.10.2), `MIOU_POLL=4` gave about 9% more
requests per second with one domain and 64 connections, from 246k to
269k, and 6% fewer user instructions per request.

With several domains, use Miou 0.10.3 or later. Up to 0.10.2 the value
reaches only the first domain, and the others still check after each task.
ache has no measurement with several domains on 0.10.3:

```ocaml
Miou_unix.run ~poll:4 ~domains:(domains - 1) @@ fun () ->
Ache_miou.Server.run ~domains (* ... *)
```

```sh
$ MIOU_POLL=4 dune exec examples/miou/miou_multicore_server.exe -- 8080 8
```

The cost is latency: a busy domain sees new I/O up to `n` tasks later.
`Server.run` does not set it; the value belongs to your `Miou_unix.run`.

### One process per core

Above about 8 cores, with one connection per request or with TLS, start one
copy of the program per core instead of one process with a domain per
core. Each copy calls `Miou_unix.run ~domains:0`, so it has one domain, and
`Server.run` on the same port. With one domain, `run` still listens with
`SO_REUSEPORT`, so the copies share the port and the kernel spreads the
connections between them. This recipe is for Linux: on macOS and FreeBSD,
one socket gets every connection (see above).

At 8 cores, the two ways are within the measurement spread. At 64 cores,
in ache's benchmark on one host, with a minor heap of 4M words in every
process, cycles (user and kernel) per request were:

| Traffic | 64 domains | 64 processes | Change |
| --- | --- | --- | --- |
| Keep-alive | 45.5k | 37.1k | -18% |
| One request per connection | 495.5k | 129.0k | -74% |
| TLS, keep-alive | 48.3k | 39.5k | -18% |
| TLS, one request per connection | 16.45M | 1.09M | -93% |

With the default minor heap, the gap was the same or larger.

The domains of one process share the kernel's file descriptor table, which
each `accept` and `close` locks, and the mutex of Miou's task pool. With
plain HTTP and one request per connection at 64 domains, 78% of the
server's cycles went to these locks, and 86% with TLS. A process of one
domain stops only itself for a minor collection, so it needs no minor heap tuning.

The processes do not share:

- In-memory state, such as caches and rate limits.
- The TLS session cache and ticket keys. A client that resumes a session
  can reach another process, which then does a full handshake.
- Memory. Each process has its own heap, and its resident memory (RSS)
  counts on its own.
- Signals. To stop the server, signal every process. For a graceful stop,
  each process runs its own (see [Graceful stop](#graceful-stop)).

`SO_REUSEPORT` spreads connections by hash, not by load, so long
keep-alive connections can be uneven between the processes.

`ache-miou-tls` has no `Server.run`. Listen with
`Miou_unix.bind_and_listen ~reuseport:true` and give each accepted socket
to the handler of `Ache_miou_tls.Server.create_connection_handler_with_fd`.
The [TLS example](#tls) does not set `~reuseport`, so its copies cannot
share a port.

With the multicore example above, its second argument set to 1 (it passes
`~domains:0` to `Miou_unix.run`):

```sh
dune build examples/miou/miou_multicore_server.exe
N=$(nproc)
pids=
for i in $(seq 0 $((N - 1))); do
  taskset -c "$i" _build/default/examples/miou/miou_multicore_server.exe 8080 1 &
  pids="$pids $!"
done
curl http://127.0.0.1:8080/
kill $pids
```

`taskset -c "$i"` pins each copy to one CPU; it is optional.
`kill $pids` sends `SIGTERM` to every copy. The example does not
handle `SIGTERM`, so each copy stops at once.

### Lower the open file limit

Miou 0.10.2 allocates two tables of `RLIMIT_NOFILE` bytes for each domain,
and clears them when the domain starts. Where `ulimit -n` is very large
(2^31 in some containers), each domain allocates 4 GiB: a server with 2
domains took 4 s of CPU to start listening, and one with 4 or 8 domains did
not start within 10 s. Lower the limit before you start the server:

```sh
$ ulimit -n 65536
```

## Graceful stop

`Server.run`, `Server.create_connection_handler` and the TLS
`create_connection_handler_with_fd` take `?stop:unit Miou.Computation.t`
and `?grace:float`. Resolve `stop` with `Miou.Computation.try_return`
(or cancel it) from any task of any domain. Then:

1. `run` stops accepting in each domain and closes its listening sockets.
   A connection accepted at the same moment is closed without a response,
   and so is a socket given to a handler after `stop`.
2. Each connection is drained (see [Graceful stop](ache.md#graceful-stop)
   in ache.md). An idle connection closes at once: the runtime shuts down
   reading on the socket to end the read that waits. A request in progress
   finishes and its response gets `Connection: close`. A WebSocket gets a
   close frame with code 1001. A TLS handshake in progress stops.
3. `grace` seconds after `stop`, each connection that is still open is
   cancelled with its tasks, its request handler and its WebSocket
   sessions, and the socket is shut down. Without `grace` there is no
   limit.
4. `run` returns when every connection of every domain has ended.

Each connection waits for `stop` in a task of its own, in the domain that
accepted it, so `Server_connection.drain` runs where the connection runs.
`grace` must be positive, or the handler raises `Invalid_argument`.
Without `stop`, `run` does not return; cancelling its task still stops
everything at once.

## WebSocket

`Ache_miou.Websocket` gives the WebSocket server of
[ache.md](ache.md#websocket) a direct-style API. Call `upgrade` in the
request handler with a session function. The session runs in its own task
and blocks in `receive`, `send_text` and the others:

```ocaml
open Ache

let rec echo ws =
  match Ache_miou.Websocket.receive ws with
  | None -> ()
  | Some (Text "bye") -> Ache_miou.Websocket.close ~reason:"bye" ws ~code:1000
  | Some (Text message) ->
    Ache_miou.Websocket.send_text ws message;
    echo ws
  | Some (Binary message) ->
    Ache_miou.Websocket.send_binary ws message;
    echo ws

let request_handler _client_address reqd =
  match Ache_miou.Websocket.upgrade reqd echo with
  | Ok () -> ()
  | Error `Unsupported_version ->
    (* RFC 6455 §4.4: name the version this server speaks. *)
    let headers =
      Headers.of_list
        [ "sec-websocket-version", "13"
        ; "upgrade", "websocket"
        ; "connection", "upgrade"
        ; "content-length", "0"
        ]
    in
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers `Upgrade_required)
      ""
  | Error (`Not_get | `Not_websocket | `Invalid_key) ->
    let headers = Headers.of_list [ "content-length", "0" ] in
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers `Bad_request)
      ""
```

- `upgrade ?max_message_size ?headers` checks the handshake and responds with
  `101`, as `Ache.Websocket.upgrade` does; `headers` answers a subprotocol
  (see [Choose a subprotocol](ache.md#choose-a-subprotocol)). On `Error _` it responds nothing: send the
  response yourself, for example `426` with `Sec-WebSocket-Version: 13` for
  `` Error `Unsupported_version ``. Call it from the request handler of
  `Server.create_connection_handler`, `Server.run`, `Make` or
  `ache-miou-tls`, while the handler runs. Elsewhere it raises
  `Invalid_argument`.
- The session runs in a task that the connection task starts with
  `Miou.async`, in the domain of the connection. The server handler
  returns when the session returns. The connection does not cancel the
  session when the socket closes: the session sees the end, because
  `receive` returns `None` and the other functions raise `Closed` or
  return. The session is cancelled only when the connection task is.
- When the session returns, or raises `Closed`, the connection closes with
  code 1000, unless it has already ended. Another exception sends a
  close frame with code 1011, and the server handler raises it once the
  connection has ended (see `close`): with `Server.run`, it goes to
  `on_error`.
- `receive` returns the next whole message, `Text s` or `Binary s`. Once
  the connection has ended and no message waits, it returns `None`. The
  connection ends after the client's close frame, the end of the input, a
  reset, a protocol error, or your `close`. `client_close ws` gives the
  client's close code and reason once the connection has ended, if it sent
  a valid close frame; `None` does not tell an end of input, a reset or a
  protocol error apart.
- `send_text` and `send_binary` return when the frame is written. They
  raise `Ache_miou.Websocket.Closed` when the connection is gone, also when
  it was gone before the call, so a send loop ends when the client leaves.
- `ping ws payload` sends a ping and returns when the next pong arrives, or
  raises `Closed` when the connection ends first. To find a client that is
  gone, race it with a task that sleeps, with `Miou.await_first`, and
  `close` when the sleep wins. The connection waits at most
  `close_timeout` (10 s by default) for the client's close frame, then
  closes without it. The pong comes after the messages the
  client sent before it, so keep calling `receive` meanwhile: while 8
  messages wait, reading is paused and the pong is not seen.
- `close ?reason ws code` sends a close frame and returns when the
  connection has ended: the client answered with its close frame (then in
  `client_close`), closed the connection, or the connection failed.
  Messages that arrive meanwhile are dropped and do not extend the wait. A
  client that does neither for `close_timeout` (10 s by default) is cut
  off, and `client_close` is `None`. The clock starts when the close frame
  is queued, by `close` or by the end of the session. The close frame of
  the idle timeout or of a graceful stop stops reading at once, so the
  connection ends without waiting for the client's. It raises
  `Invalid_argument` at once for a code that an endpoint may not send, or a
  reason that is not UTF-8 or longer than 123 bytes.
- A session whose client sends nothing for `idle_timeout` (60 s by
  default) gets a close frame with code 1001, and `receive` returns
  `None`.
- Messages that you have not received wait in a queue. When 8 messages
  wait, the connection stops reading from the client until `receive` takes
  one. Frames that one read already holds still join the queue.
- You can cancel a task that waits in `receive` or `ping`, for example with
  `Miou.cancel` or `Miou.await_first`. A cancelled `receive` loses no
  message: the next `receive` gets it. A `receive` that has returned has
  taken its message: when `Miou.await_first` drops the result of a task
  that finished at the same time as the winner, that message is lost.
- Call these functions from the session task, or from tasks that it starts
  with `Miou.async`. The connection has no lock, so they must run in its
  domain; do not call them from a task of `Miou.call`.

To use the callbacks of `Ache.Websocket` directly, as in [WebSocket in
ache.md](ache.md#websocket): the callbacks run in the read and write loops
of the connection. The connection has no lock: call `send_text`, `flush`,
`close`, `pause_reading` and `resume_reading` from the domain that runs the
connection. `adapters/miou/test/test_ache_miou.ml` has a server that sends in
a loop on `flush` and stops at `` `Closed ``.

## How it works

This continues [How it works](ache.md#how-it-works) in ache.md, which
explains the core and the read and write loops.

### Miou

A Miou program runs in `Miou_unix.run`. Code runs in tasks. `Miou.async`
starts a task on the current domain, and `Miou.call` on another domain.
A task must be awaited or cancelled by the task that started it. A task that
waits, for example in a socket read, is suspended with an effect, and the
scheduler of that domain runs another task. Each domain has its own
scheduler, and a task stays on its domain.

### One connection

The server handler runs in a task for each accepted socket, the
connection task. It creates the core connection, starts the read loop in a
child task and runs the write loop itself while the socket takes each write
at once. The read task runs the write loop too, after input that may have
queued a response:

```
 accept loop ── Miou.async: one task per accepted socket
        │
        ▼
 connection task: starts sessions, runs timeout actions, may lead the ticker
  ├─ read task  ── Miou_unix.read into the read buffer
  │  writes ───── one sendmsg for all buffers, in the connection task
  │                or in the read task after the input of a request
  ├─ write task ── from the first write that would wait or may call the
  │                application (always on Make (Io), such as
  │                ache-miou-tls)
  ├─ timeout action task (while the action of a deadline runs)
  ├─ ticker task (while this connection leads the timers of its domain)
  ├─ stop task (with ?stop)
  ├─ WebSocket session tasks (started on upgrade)
  └─ waits until both loops end, or one fails, then for the sessions
     ─► the handler returns, and the caller closes the socket
```

- **Waiting.** On `Yield`, a loop gives the core a callback that wakes it
  (`yield_reader` or `yield_writer`), and waits on a signal. The core calls
  the callback when it has work.
- **Writes.** The connection task sends all the buffers of one `Write`
  with one `sendmsg` (a C stub in `adapters/miou/ache_miou_stubs.c`) that
  does not wait. After a read gives the core input, the read task does the
  same, so a response that needs no wait goes out without waking the
  connection task. On the server's HTTP/1 read, output that the core queues
  during the read does not wake the connection task either. A task costs a
  `Miou.async`, about a quarter of a closed connection on Miou 0.10.2. When
  the socket buffer is full (or the file descriptor is not a socket), the
  connection task starts the write task (the read task asks it to), which
  runs the write loop from then on: it waits until the socket can be
  written, and on a file descriptor that is not a socket writes each buffer
  in turn. So neither the connection task nor the read task waits in a
  write, and the timers, the sessions and the write timeout of a connection
  whose peer stops reading still run. A server or client of `Make (Io)` has no write that
  does not wait, and starts the write task at once.
- **Reads.** The server's read task reads with `Miou_unix.read` into free
  space in the read buffer, then gives the new bytes to the core. It has
  no reader task: a timeout does not cancel the read that waits. Before
  each read, the read task asks the core which timeout applies
  (`Server_connection.read_timeout`) and sets the read deadline of that
  phase. When the action of a deadline ends reading, the read in progress
  and the reads after it drop their input, and the connection lingers
  (see [Runtime notes](#runtime-notes)). When it does not linger, it shuts
  down the receive side at once, which ends the read.
- **Client reads.** The client reads through a reader task, so that
  `Client.shutdown` can end the wait without cancelling the read. The
  reader task starts with the first read.
- **Close timeout.** With `close_timeout`, the close clock of a WebSocket
  starts when the server's close frame is queued. The write loop sees the
  frame first and sets the close deadline, which the read that waits takes
  at once. When the deadline passes, the connection closes without
  lingering.
- **Body clock.** For `` `Body ``, the read waits at most `body_timeout`
  minus the time already spent in body waits of this request. After the
  read, the time waited and the bytes read are added up; both start again
  from zero at each request and once 2048 bytes have arrived. When the
  deadline passes, the connection task runs the action that the core gives
  then (`on_error`, then 408 or a close), if the phase is still
  `` `Body ``.
- **Write clock.** Before a write, the write task starts the clock if it
  is not running (a write of the connection task or of the read task does
  not wait, so it needs no clock); it stops it when the core has nothing
  more to write, and starts it again after each 2048 bytes written. If the clock is still
  running at its deadline, the connection stops as an error does: it
  cancels the read and write tasks, tells the core that the write was
  `Closed`, and shuts the socket down.
- **Turns.** A write that the socket takes at once does not let another task
  run. After 16 such writes in a row, the write task calls `Miou.yield`, and
  a write loop in the connection task or the read task hands over to the
  write task.
- **Timers.** The read and write deadlines of a connection are two floats.
  Each domain has one heap of the connections that have a deadline, and
  one ticker task that waits until the earliest. With the monotonic clock
  on Linux, the ticker waits on a timerfd set to that deadline, so Miou's
  timer heap holds no sleep for it. Elsewhere it sleeps at most 0.5 s at a
  time, so a domain has one sleep in Miou's timer heap, whatever its
  number of connections. A deadline that moves later does not touch the
  heap. When a connection's time comes, the ticker wakes its connection task, which runs
  the action of the deadlines that passed in a task of its own, one at a
  time, and then takes its place in the heap again at its next deadline.
  The ticker runs no action, so an action that waits, such as an
  `error_handler` that answers 408, delays only its own connection. A task
  must be awaited by the task that started it, so the ticker is a child of
  one connection task, the leader. When the leader ends, it cancels the
  ticker, and another connection that has a deadline starts one. A
  cancelled sleep stays in Miou's timer heap until it ends, which is why
  the ticker without a timerfd never sleeps longer than 0.5 s.
- **Errors.** The core gets an exception from a read, a write or a
  handler, and gives it to `error_handler` as `` `Exn ``. If
  `error_handler` raises, or the core raises when it gets the exception,
  the connection cancels both tasks and closes the socket, and the server
  handler raises that exception when it returns. With `Server.run`, the
  exception goes to `on_error`.
- **Client shutdown.** `Client.shutdown` cancels both tasks at once, so a
  write that waits for a peer that does not read does not hold it. Output
  that is not yet written is dropped.
- **Sessions.** While the request handler runs, the connection sets a
  domain-local value that `Websocket.upgrade` reads. `upgrade` adds the
  session there and wakes the connection task, which starts it with
  `Miou.async`. So the session is a child of the connection task, not of
  the read task, and can wait while the read loop runs. When both loops
  end, the connection shuts the core down, so that a waiting session sees
  the end, and awaits the sessions.
- **WebSocket waits.** Each `receive` or `ping` that waits has its own
  `Miou.Computation`. A message is queued first and then wakes one
  `receive`, which takes it from the queue: a `receive` that is cancelled
  leaves the message for the next one. A cancelled wait completes its
  computation, and the next wait drops the completed ones, so many
  cancelled calls do not pile up.
- **Graceful stop.** With `stop`, the connection task starts one more
  child task that waits for `stop`. It calls `Server_connection.drain`,
  shuts down reading on the socket when the connection is then closed, and
  sleeps `grace`. Then it marks the sessions to be cancelled and stops the
  connection as an error does: the connection task cancels the read and
  write tasks and the sessions. With `stop`, the accept loop of `run`
  waits for the listening socket or `stop`, whichever comes first, and
  accepts with a non-blocking `accept`.

### Several domains

`Server.run` starts one accept loop on each domain. Each loop opens its own
listening socket on the same port with `SO_REUSEPORT`. The first loop
starts with `Miou.async` on the caller's domain; the others start with
`Miou.call ~pin`, one for each other domain. A connection stays on the
domain that accepted it. If `on_error` raises, or an accept error that is
not temporary occurs, all the loops stop.

## Runtime notes

Without `Server.run`, the application must ignore `SIGPIPE`. `Ache_miou.Server` and
`Ache_miou.Client` use `Miou_unix.file_descr`, and `ache-miou-tls` a TLS
socket. For another socket type, implement `Ache_miou.IO` and apply
`Ache_miou.Make`. Run the server handler in
its own task for each accepted socket, and close the socket when it
returns. The server timeouts are on by default (idle 60 s, head 30 s,
body 60 s, write 60 s, WebSocket close 10 s); `~idle_timeout:None` and the others turn one off.
With an idle timeout of at least 1 s, persistent responses carry
`Keep-Alive: timeout=n` (the idle timeout rounded down, with `max=` when
`Config.max_requests_per_connection` is set), and the server waits 1 s
longer than it announces. The client honours the hint: `n - 2` seconds
(at most 598) after a response with `Keep-Alive: timeout=n`, an idle
client connection closes, and `Client.request` on it after that time gets
`` `Connection_closed `` before anything is written.
Timeouts read `CLOCK_MONOTONIC` (`Ache_miou.Clock.monotonic`), so a forward
step of the wall clock does not end connections early. On Linux they wait on
a timerfd with the same clock. Elsewhere, or when the timerfd cannot be
created, they sleep with `Miou_unix.sleep`, which counts in wall-clock time,
so a backward step can delay a timeout until that sleep ends. The `grace` of
a stop sleeps with `Miou_unix.sleep` on every system.
`~clock` on `create_connection_handler` or `Server.run` replaces both,
for tests. When the
server stops reading while the client may still be sending (`Server_connection.lingers`:
a request partly read, input left after the last one, or a close that the
client did not ask for), it reads and
drops input until the peer stops sending. It waits at most
`idle_timeout` (2 s without one) after it stops reading or after its last
write, whichever is later; input that arrives does not extend this limit.
A peer that stops sending still gets the rest of the response. When every
request was read whole and the client asked to close, or after a completed
WebSocket close handshake, it closes at once. Handlers and body
callbacks run in the connection tasks and must not leave a child task that
they do not await. `Client.shutdown` must be called by the task that
created the connection.

The server adds a `Date` field with the current time to each response that
is not 1xx and has none (RFC 9110 §6.6.1). The text is formatted once per
second in each domain. `~date:false` on `create_connection_handler`, `run`
or the TLS handler turns it off.

## TLS

To make the test certificates, and for the TLS notes, see
[TLS in ache.md](ache.md#tls).

The same as the [Eio TLS example](ache-eio.md#tls), with Miou. As with
`ache-miou`, the caller owns the socket and
closes it after the server handler returns, or after `Client.shutdown`; this
is also true when the handshake fails. `create_connection_handler_with_fd`
calls `?on_handshake_error` with the client address and the exception
(`Failure "TLS handshake timeout"` when the handshake takes too long), then
returns when the handshake fails, and `create_connection_with_fd` raises
`` Tls_miou_unix.Tls_failure (`Error (`AuthenticationFailure _)) `` when the
certificate is rejected.

<!-- example: examples/miou/miou_tls_hello_server.ml -->
```ocaml
open Ache

let request_handler _client_address reqd =
  let body = "Hello, TLS!\n" in
  let headers = Headers.of_list [ "content-type", "text/plain" ] in
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers `OK)
    body

let error_handler _client_address ?request:_ error start_response =
  let body = start_response Headers.empty in
  (match error with
  | `Exn exn -> prerr_endline (Printexc.to_string exn)
  | _ -> ());
  Body.Writer.write_string
    body
    (Status.to_string (Server_connection.error_status error));
  Body.Writer.close body

let get_ok = function
  | Ok value -> value
  | Error (`Msg message) -> failwith message

let read_file path = In_channel.with_open_bin path In_channel.input_all

let rec clean_up orphans =
  match Miou.care orphans with
  | None | Some None -> ()
  | Some (Some connection) ->
    (match Miou.await connection with
    | Ok () -> ()
    | Error exn -> prerr_endline ("connection error: " ^ Printexc.to_string exn));
    clean_up orphans

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let cert = Sys.argv.(2)
  and key = Sys.argv.(3) in
  Mirage_crypto_rng_unix.use_default ();
  let certificates =
    get_ok (X509.Certificate.decode_pem_multiple (read_file cert))
  and private_key = get_ok (X509.Private_key.decode_pem (read_file key)) in
  let tls =
    get_ok
      (Tls.Config.server ~certificates:(`Single (certificates, private_key)) ())
  in
  let handler =
    Ache_miou_tls.Server.create_connection_handler_with_fd
      ~tls
      ~request_handler
      ~error_handler
  in
  Miou_unix.run @@ fun () ->
  let socket = Miou_unix.tcpv4 () in
  Miou_unix.bind_and_listen
    ~backlog:128
    socket
    Unix.(ADDR_INET (inet_addr_loopback, port));
  Printf.printf "Listening on https://127.0.0.1:%d\n%!" port;
  let orphans = Miou.orphans () in
  let rec accept () =
    clean_up orphans;
    let client, client_address = Miou_unix.accept socket in
    ignore
      (Miou.async ~orphans (fun () ->
         Fun.protect
           ~finally:(fun () -> Miou_unix.close client)
           (fun () -> handler client client_address))
       : unit Miou.t);
    accept ()
  in
  accept ()
```

<!-- example: examples/miou/miou_tls_hello_client.ml -->
```ocaml
open Ache

let error_handler error =
  let message =
    match error with
    | `Malformed_response message -> message
    | `Invalid_response_body_length _ -> "invalid response body length"
    | `Connection_closed -> "connection closed before the response"
    | `Exn exn -> Printexc.to_string exn
  in
  prerr_endline ("request failed: " ^ message);
  exit 1

let get_ok = function
  | Ok value -> value
  | Error (`Msg message) -> failwith message

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let ca = Sys.argv.(2) in
  Mirage_crypto_rng_unix.use_default ();
  let authenticator =
    let cas =
      get_ok
        (X509.Certificate.decode_pem_multiple
           (In_channel.with_open_bin ca In_channel.input_all))
    in
    X509.Authenticator.chain_of_trust
      ~time:(fun () -> Some (Ptime_clock.now ()))
      cas
  in
  let tls = get_ok (Tls.Config.client ~authenticator ()) in
  Miou_unix.run @@ fun () ->
  let socket = Miou_unix.tcpv4 () in
  Miou_unix.connect socket Unix.(ADDR_INET (inet_addr_loopback, port));
  let host = Domain_name.(host_exn (of_string_exn "localhost")) in
  let client =
    Ache_miou_tls.Client.create_connection_with_fd
      ~tls
      ~peer:(`Host host)
      socket
  in
  let finished = Miou.Computation.create () in
  let on_error () =
    ignore
      (Miou.Computation.try_cancel
         finished
         (Failure "response body cut short", Printexc.get_callstack 0)
       : bool)
  in
  let response_handler response body =
    Format.printf "%a@." Response.pp_hum response;
    let rec on_read buffer ~off ~len =
      print_string (Ache.Bigstring.substring buffer ~off ~len);
      Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
    and on_eof () = ignore (Miou.Computation.try_return finished () : bool) in
    Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
  in
  let headers =
    Headers.of_list [ "host", Printf.sprintf "localhost:%d" port ]
  in
  let request_body =
    Ache_miou_tls.Client.request
      client
      (Request.create ~headers `GET "/")
      ~error_handler
      ~response_handler
  in
  Body.Writer.close request_body;
  Miou.Computation.await_exn finished;
  Ache_miou_tls.Client.shutdown client;
  Miou_unix.close socket
```
