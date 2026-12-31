# ache-miou

`ache-miou` runs [ache](ache.md) HTTP/1.1 servers and clients on
[Miou](https://github.com/robur-coop/miou). See [ache.md](ache.md) for core
HTTP/1.1 features, request/response handling, configuration, and handler testing.

## Installation

Requires OCaml 5.3+, Miou 0.10.3+, and a 64-bit Linux or macOS platform.

```sh
opam pin add ache https://github.com/davesnx/ache.git
opam pin add ache-miou https://github.com/davesnx/ache.git
```

For TLS, also pin `ache-tls` and `ache-miou-tls`:

```sh
opam pin add ache-tls https://github.com/davesnx/ache.git
opam pin add ache-miou-tls https://github.com/davesnx/ache.git
```

In your `dune` file:

```lisp
; Plain HTTP
(libraries ache ache-miou miou miou.unix unix)

; With TLS
(libraries ache ache-miou-tls ache-tls domain-name
           mirage-crypto-rng.unix miou miou.unix ptime.clock.os unix x509)
```

## Features

- Multicore server via `Ache_miou.Server.run` across Miou domains using
  `SO_REUSEPORT`.
- Low-level `create_connection_handler` and `Client` on `Miou_unix.file_descr`,
  plus `Ache_miou.Make` for custom `Ache_miou.IO` transports.
- Direct-style WebSocket sessions via `Ache_miou.Websocket`.
- Five server timeouts on by default, plus `Keep-Alive` timeout hints on both
  server and client.
- Graceful shutdown with connection draining (`~stop` and `~grace`).
- Pure-OCaml TLS server and client via `ache-miou-tls`.

Important runtime notes:

- **SIGPIPE.** Ignore `SIGPIPE` at startup
  (`Sys.set_signal Sys.sigpipe Sys.Signal_ignore`) before serving connections
  or running a client. ache does not install signal handlers, so without this a
  write to a closed peer can terminate your process.
- **Socket ownership.** With `create_connection_handler` and `Client`
  (including `ache-miou-tls`), your code owns the socket and closes it after
  the handler returns or after `Client.shutdown`.
- **Structured concurrency.** Call `Client.shutdown` from the task that called
  `Client.create_connection`. Request and body callbacks must not leave
  unawaited child tasks behind.

## Examples

### HTTP server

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

### HTTP client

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

Run both examples:

```sh
dune exec examples/miou/miou_hello_server.exe -- 8080 &
dune exec examples/miou/miou_hello_client.exe -- 8080
```

## Multicore

Call `Ache_miou.Server.run` inside `Miou_unix.run ~domains:(n - 1)` to run one
accept loop on each of `n` domains. Each domain listens on its own socket with
`SO_REUSEPORT` and serves its accepted connections locally without sharing
state.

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

Notes for multicore deployments:

- **Platform behavior.** Linux distributes incoming TCP connections across
  `SO_REUSEPORT` sockets. On macOS and FreeBSD, one socket receives connections,
  so only one domain accepts.
- **Options.** Pass `~domains` to limit serving domains (default: all domains
  started by `Miou_unix.run`), `~tcp_nodelay:true`, `~backlog` (default `128`),
  and `~on_listen` (useful with port `0`).
- **Minor heap tuning.** With 8 or more domains, `Server.run` raises each
  serving domain's minor heap to 2M words unless it is already larger. Pass
  `~minor_heap_words` to set a specific size at any domain count, or set
  `OCAMLRUNPARAM=s=...` for the whole process. `Ache_miou_tls` has no
  `Server.run`: with your own accept loop on 8 or more domains, start the
  process with `OCAMLRUNPARAM=s=2M`. With a new TLS connection for each request
  on 64 domains, this cut server cycles per request by half or more.
- **Open file limit.** In containers with a very large `RLIMIT_NOFILE`, lower
  the limit before starting (for example `ulimit -n 65536`) so Miou does not
  allocate oversized per-domain tables at startup.
- **Polling under load.** By default Miou polls for I/O after each task.
  `Miou_unix.run ~poll:16` (or `MIOU_POLL=16`) lets a busy domain run 16 tasks
  between polls: small keep-alive responses gained 11–20% requests per second
  on one domain with Miou 0.10.2. A busy domain notices new input later; an idle
  one still polls at once.
- **Many cores on Linux.** One single-domain process per core
  (`Miou_unix.run ~domains:0` with `Server.run` on the same port) avoids
  cross-domain GC pauses. With a new TLS connection for each request on 64
  cores and a 2M-word minor heap, one process with 64 domains costs about the
  same cycles per request. Processes do not share in-memory state or TLS
  session caches.

## Timeouts and graceful stop

`Server.run`, `Server.create_connection_handler`, and
`Ache_miou_tls.Server.create_connection_handler_with_fd` enable five timeouts
by default (`float option` in seconds; pass `None` to disable one, or `?clock`
to supply a custom clock):

| Argument | Default | Applies to |
|---|---|---|
| `?idle_timeout` | `Some 60.` | Idle keep-alive connections and idle WebSockets |
| `?head_timeout` | `Some 30.` | Receiving a complete request head (answers `408`) |
| `?body_timeout` | `Some 60.` | Request body progress while waiting for bytes |
| `?write_timeout` | `Some 60.` | Outgoing write progress |
| `?close_timeout` | `Some 10.` | Waiting for a client's WebSocket close frame |

Pass `?stop:unit Miou.Computation.t` and `?grace:float` for graceful shutdown.
Resolve `stop` with `Miou.Computation.try_return` from any task or domain.
`Server.run` stops accepting, closes idle connections, lets in-flight requests
finish with `Connection: close`, sends close code `1001` to WebSockets, and
cancels remaining connections after `grace` seconds:

```ocaml
let stop = Miou.Computation.create () in
Ache_miou.Server.run
  ~stop
  ~grace:10.
  ~on_error:(fun exn -> prerr_endline (Printexc.to_string exn))
  ~request_handler
  ~error_handler
  Unix.(ADDR_INET (inet_addr_loopback, 8080))
```

## WebSocket

`Ache_miou.Websocket` provides a direct-style session API that works with
`Ache_miou.Server`, `Ache_miou.Make`, and `ache-miou-tls`.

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

- Call `upgrade` directly inside the request handler. Call session functions
  (`receive`, `send_text`, `send_binary`, `ping`, `close`) from the session
  task or child tasks started with `Miou.async` on the same domain, not from
  `Miou.call`.
- `receive` returns `None` once the connection ends and queued messages are
  drained. Check `client_close ws` for the client's close code and reason.
- `send_text`, `send_binary`, and `ping` raise `Ache_miou.Websocket.Closed` if
  the connection closes first.
- Returning from the session (or raising `Closed`) closes with code `1000`.
  Other exceptions close with code `1011` and are raised when the connection
  ends (forwarded to `on_error` under `Server.run`).
- Incoming messages apply backpressure automatically once 8 messages wait to be
  received.

## TLS

Use `ache-miou-tls` for HTTPS servers and clients. Initialize the RNG once with
`Mirage_crypto_rng_unix.use_default ()` and ignore `SIGPIPE`. As with
`ache-miou`, your code owns the file descriptor and closes it after the server
handler returns or after `Client.shutdown`, including when a handshake fails.
See [TLS in ache.md](ache.md#tls) for package compatibility notes and how to
generate local test certificates.

On the server, `Ache_miou_tls.Server.create_connection_handler_with_fd` runs
the TLS handshake within the smaller of `idle_timeout` and `head_timeout` (30 s
by default), and reports handshake failures to `?on_handshake_error`.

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

On the client, `Ache_miou_tls.Client.create_connection_with_fd` requires
`~peer` (`` `Host host `` or `` `Ip ip ``) to verify the server certificate,
and reports cut close-delimited responses as `` `Exn Ache_miou_tls.Truncated ``.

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

Run the TLS examples after generating test certificates:

```sh
dune exec examples/certs/gen_test_certs.exe -- /tmp
dune exec examples/miou/miou_tls_hello_server.exe -- 8443 /tmp/server.pem /tmp/server.key &
dune exec examples/miou/miou_tls_hello_client.exe -- 8443 /tmp/ca.pem
```
