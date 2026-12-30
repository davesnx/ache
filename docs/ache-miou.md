# ache-miou

ache on Miou. The protocol behavior, the general limits and the TLS notes
are in [ache.md](ache.md).

## Quick start

The same server and client as in [ache-eio](ache-eio.md#quick-start), with
`ache-miou`. As with Lwt, the application
must ignore `SIGPIPE`. The server runs each connection in its own task, made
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
  | `Exn exn -> Body.Writer.write_string body (Printexc.to_string exn)
  | #Status.standard as status ->
    Body.Writer.write_string body (Status.default_reason_phrase status));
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
in several domains at the same time. The address must have a fixed port.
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
  | `Exn exn -> Body.Writer.write_string body (Printexc.to_string exn)
  | #Status.standard as status ->
    Body.Writer.write_string body (Status.default_reason_phrase status));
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

## Request handlers and request bodies

Each call of the request handler runs in a task of its own, made with
`Miou.async` in the domain of the connection. The handler may block: the
connection goes on reading and writing while it waits. Handlers are still
called one at a time, in the order of the requests, and pipelined
responses keep that order. An exception from the handler, also after it
has blocked, goes to `Request_descriptor.report_exn`, so the request gets
the error response (500 with the handler of the quick start).

`Ache_miou.Body.read_all` reads a whole request body in direct style. It
blocks the calling task until the body ends and returns `Ok body`,
`` Error `Incomplete `` when the body is cut, or `` Error `Too_large `` as
soon as the body is longer than `~max` bytes:

```ocaml
let request_handler _client_address reqd =
  let body = Request_descriptor.request_body reqd in
  match Ache_miou.Body.read_all ~max:65536 body with
  | Ok body ->
    Request_descriptor.respond_with_string reqd (Response.create `OK) body
  | Error `Too_large ->
    Request_descriptor.respond_with_string
      reqd
      (Response.create `Content_too_large)
      ""
  | Error `Incomplete -> ()
```

Call it in a request handler, or in another task of your own. Body
callbacks, response handlers of the client and the error handler run in the
read and write tasks of the connection: there `read_all` waits forever,
because the connection cannot read while that task waits. To limit every
request body of a connection, set `Config.max_body_size`.

The connection task returns after the handler tasks have ended. When the
connection closes, a handler that waits in `read_all` gets
`` Error `Incomplete ``. When the connection fails or its task is
cancelled, it cancels the handler tasks.

`~body_timeout` limits each read of a request body before the response is
complete, also a read scheduled with `Body.Reader.schedule_read`: when no
byte arrives for `body_timeout` seconds, the error handler gets
`` `Request_timeout `` (408) and the connection closes after the error
response, or the response is cut if it has started. The request body ends
with `on_error`. The time between reads, while the application holds the
body, is not counted. It is off by default: a body read then waits as long
as needed.

To close a connection without a response, call `Request_descriptor.drop`,
or raise `Server_connection.Drop` from the error handler, for example on
`` `Request_timeout ``. An error handler that raises another exception
drops the connection the same way, and that exception goes to `~on_error`. The connection then shuts down both directions of
the socket at once: it does not read and drop the input of the peer first,
as it does after a response (see [Runtime notes](#runtime-notes)). A drop
is not an error: `Server.run` does not give it to `~on_error`.

## WebSocket

`ache-miou` has no promise API for WebSocket. Use the callbacks of
`Ache.Websocket` in the request handler, as in [WebSocket in
ache.md](ache.md#websocket). The callbacks run in the read and write loops of
the connection. The connection has no lock: call `send_text`, `flush`,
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

The server handler runs in a task for each accepted socket. It creates the
core connection and starts the two loops as two child tasks:

```
 accept loop ── Miou.async: one task per accepted socket
        │
        ▼
 connection task
  ├─ read task  ── Miou_unix.read into the read buffer
  │     └─ timed read ─► reader task (started on first use)
  ├─ write task ── one sendmsg for all buffers
  ├─ handler task ── one task per request handler call
  └─ waits until both loops end, or one fails, then until the
     request handler tasks end ─► close the socket
```

- **Waiting.** On `Yield`, a loop gives the core a callback that wakes it
  (`yield_reader` or `yield_writer`), and waits on a signal. The core calls
  the callback when it has work.
- **Writes.** The write task sends all the buffers of one `Write` with one
  `sendmsg` (a C stub in `adapters/miou/ache_miou_stubs.c`). When the socket
  buffer is full, it waits until the socket can be written. On a file
  descriptor that is not a socket, it writes each buffer in turn.
- **Reads.** The read task reads with `Miou_unix.read` into free space in the
  read buffer, then gives the new bytes to the core.
- **The reader task.** As in `ache-eio`, a read with a timeout goes through
  a separate reader task, and only the wait is stopped when the timeout
  fires: the read itself goes on, so a TLS session is never cut in the
  middle of a record. The client always reads through it, so
  `Client.shutdown` can stop the wait. On a server, a read of a request
  body before its response is complete goes through it only with
  `~body_timeout`; without it the read is direct. When the response
  completes while a direct body read waits, the write task stops the read
  with a shutdown of reading on the socket (see
  [Timeouts](ache.md#timeouts)); a read in the reader task asks again
  which timeout applies each time the write task waits. Every other read is
  direct. The reader task starts only on the first read that needs it.
- **Handler tasks.** The connection calls the request handler through a
  supervisor task. It starts a task for each call with `Miou.async ~orphans`
  and collects ended tasks with `Miou.care`, so that a long keep-alive
  connection keeps no ended task. The core calls the handler from the read
  task, the write task or a handler task, and the supervisor makes every
  handler task a child of the connection task.
- **Timers.** A timer sleeps at most 0.5 s at a time and then checks its
  deadline again. A cancelled sleep stays in Miou's timer heap until it
  ends, so a short sleep keeps that heap small.
- **Errors.** The core gets an exception from a read, a write or a
  handler, and gives it to `error_handler` as `` `Exn ``. A drop
  (`Request_descriptor.drop`, `Server_connection.Drop`, or an
  `error_handler` that raises) shuts down both directions of the socket
  at once, which also ends a direct read that waits, and skips lingering. If
  `error_handler` raises, or the core raises when it gets the exception,
  the connection cancels both tasks and closes the socket, and the server
  handler raises that exception when it returns. With `Server.run`, the
  exception goes to `on_error`.
- **Client shutdown.** `Client.shutdown` cancels both tasks at once, so a
  write that waits for a peer that does not read does not hold it. Output
  that is not yet written is dropped.

### Several domains

`Server.run` starts one accept loop on each domain. Each loop opens its own
listening socket on the same port with `SO_REUSEPORT`. The first loop
starts with `Miou.async` on the caller's domain; the others start with
`Miou.call ~pin`, one for each other domain. A connection stays on the
domain that accepted it. If `on_error` raises, or an accept error that is
not temporary occurs, all the loops stop.

## Runtime notes

The application must ignore `SIGPIPE`. `Ache_miou.Server` and
`Ache_miou.Client` use `Miou_unix.file_descr`, and `ache-miou-tls` a TLS
socket. For another socket type, implement `Ache_miou.IO` and apply
`Ache_miou.Make`. Run the server handler in
its own task for each accepted socket, and close the socket when it
returns. Timeouts use `Miou_unix.sleep` and need no clock. With
`?idle_timeout`, `?head_timeout` or `?body_timeout`, when the server
stops reading after a response it reads
and drops input until the peer stops sending. It waits at most
`idle_timeout` (2 s without one) after it stops reading or after its last
write, whichever is later; input that arrives does not extend this limit.
A peer that stops sending still gets the rest of the response. Without a
timeout, and after a drop, it closes at once. A request handler runs in a
task of its own and may block. Body callbacks and the error handler run in
the read and write tasks: they must not wait for input of the connection,
and must not leave a child task that they do not await. `Client.shutdown` must be called by the task that
created the connection.

## TLS

To make the test certificates, and for the TLS notes, see
[TLS in ache.md](ache.md#tls).

The same as the [Eio TLS example](ache-eio.md#tls), with Miou. As with
`ache-miou`, the caller owns the socket and
closes it after the server handler returns, or after `Client.shutdown`; this
is also true when the handshake fails. `create_connection_handler_with_fd`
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
  | `Exn exn -> Body.Writer.write_string body (Printexc.to_string exn)
  | #Status.standard as status ->
    Body.Writer.write_string body (Status.default_reason_phrase status));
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
