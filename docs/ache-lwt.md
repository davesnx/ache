# ache-lwt

`ache-lwt` runs [ache](ache.md) HTTP/1.1 servers and clients on
[Lwt](https://github.com/ocsigen/lwt). See [ache.md](ache.md) for core HTTP/1.1
features, request/response handling, configuration, and handler testing.

## Installation

Requires OCaml 5.3+, Lwt 5.7+, and a 64-bit Linux or macOS platform.

```sh
opam pin add ache https://github.com/davesnx/ache.git
opam pin add ache-lwt https://github.com/davesnx/ache.git
```

For TLS, also pin `ache-tls` and `ache-lwt-tls`:

```sh
opam pin add ache-tls https://github.com/davesnx/ache.git
opam pin add ache-lwt-tls https://github.com/davesnx/ache.git
```

In your `dune` file:

```lisp
; Plain HTTP
(libraries ache ache-lwt lwt lwt.unix)

; With TLS
(libraries ache ache-lwt-tls ache-tls domain-name lwt lwt.unix
           ptime.clock.os x509)
```

## Features

- `Ache_lwt.Server.run` manages the listening socket, `SO_REUSEPORT`,
  timeouts, and graceful shutdown.
- `Ache_lwt.Server.create_connection_handler` and `Ache_lwt.Client` work on
  `Lwt_unix.file_descr`, and `Ache_lwt.Make` adapts custom `Ache_lwt.IO`
  transports.
- Promise-based WebSocket sessions via `Ache_lwt.Websocket`.
- Five server timeouts on by default, backed by `Ache_lwt.Timeout`, plus
  `Keep-Alive` timeout hints on both server and client.
- Multi-process scaling across cores with `Lwt_unix.fork` and
  `~reuse_port:true`.
- Pure-OCaml TLS server and client via `ache-lwt-tls`.

Important runtime notes:

- **SIGPIPE.** Ignore `SIGPIPE` at startup
  (`Sys.set_signal Sys.sigpipe Sys.Signal_ignore`) before serving connections
  or running a client. ache does not install signal handlers, so without this a
  write to a closed peer terminates your process.
- **Argument order.** `create_connection_handler` takes the socket first and
  the client address second. Wrap `Lwt_io.establish_server_with_client_socket`
  as `(fun addr fd -> handler fd addr)`.

## Examples

### HTTP server

<!-- example: examples/lwt/lwt_hello_server.ml -->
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
  let listen_address = Unix.(ADDR_INET (inet_addr_loopback, port)) in
  Lwt_main.run
    (let open Lwt.Syntax in
     let* _server =
       Lwt_io.establish_server_with_client_socket listen_address (fun addr fd ->
         Ache_lwt.Server.create_connection_handler
           ~request_handler
           ~error_handler
           fd
           addr)
     in
     Printf.printf "Listening on 127.0.0.1:%d\n%!" port;
     fst (Lwt.wait ()))
```

### HTTP client

<!-- example: examples/lwt/lwt_hello_client.ml -->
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
  let port = int_of_string Sys.argv.(1) in
  Lwt_main.run
    (let open Lwt.Syntax in
     let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     let* () =
       Lwt_unix.connect socket Unix.(ADDR_INET (inet_addr_loopback, port))
     in
     let* client = Ache_lwt.Client.create_connection socket in
     let finished, notify_finished = Lwt.wait () in
     let response_handler response body =
       Format.printf "%a@." Response.pp_hum response;
       let rec on_read buffer ~off ~len =
         print_string (Ache.Bigstring.substring buffer ~off ~len);
         Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
       and on_eof () = Lwt.wakeup_later notify_finished ()
       and on_error () =
         Lwt.wakeup_later_exn
           notify_finished
           (Failure "response body cut short")
       in
       Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
     in
     let headers =
       Headers.of_list [ "host", Printf.sprintf "127.0.0.1:%d" port ]
     in
     let request_body =
       Ache_lwt.Client.request
         client
         (Request.create ~headers `GET "/")
         ~error_handler
         ~response_handler
     in
     Body.Writer.close request_body;
     let* () = finished in
     Ache_lwt.Client.shutdown client)
```

Run both examples:

```sh
dune exec examples/lwt/lwt_hello_server.exe -- 8080 &
dune exec examples/lwt/lwt_hello_client.exe -- 8080
```

More examples live in `examples/lwt/` (GET, POST, streaming POST echo, and
pipelined requests).

## Multicore

Lwt runs on one core per process. To use multiple cores, fork worker processes
with `Lwt_unix.fork` and pass `~reuse_port:true` to `Ache_lwt.Server.run`. Use
`Lwt_unix.fork`, not `Unix.fork`, so worker processes do not share Lwt's
notification file descriptor.

On Linux, the kernel distributes incoming connections across the worker
sockets. On macOS and FreeBSD, one socket receives connections.

<!-- example: examples/lwt/lwt_multicore_server.ml -->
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
  let processes = int_of_string Sys.argv.(2) in
  let rec fork n = if n > 1 && Lwt_unix.fork () <> 0 then fork (n - 1) in
  fork processes;
  Lwt_main.run
    (Ache_lwt.Server.run
       ~reuse_port:true
       ~on_listen:(function
         | Unix.ADDR_INET (_, port) ->
           Printf.printf
             "Listening on 127.0.0.1:%d in process %d\n%!"
             port
             (Unix.getpid ())
         | ADDR_UNIX _ -> ())
       ~on_error:(fun exn ->
         prerr_endline ("connection error: " ^ Printexc.to_string exn))
       ~request_handler
       ~error_handler
       Unix.(ADDR_INET (inet_addr_loopback, port)))
```

```sh
dune exec examples/lwt/lwt_multicore_server.exe -- 8080 8
```

## Timeouts and graceful stop

`Server.run`, `Server.create_connection_handler`, and
`Ache_lwt_tls.Server.create_connection_handler_with_fd` enable five timeouts by
default (`float option` in seconds; pass `None` to disable one, or `?clock` to
supply a custom clock):

| Argument | Default | Applies to |
|---|---|---|
| `?idle_timeout` | `Some 60.` | Idle keep-alive connections and idle WebSockets |
| `?head_timeout` | `Some 30.` | Receiving a complete request head (answers `408`) |
| `?body_timeout` | `Some 60.` | Request body progress while waiting for bytes |
| `?write_timeout` | `Some 60.` | Outgoing write progress |
| `?close_timeout` | `Some 10.` | Waiting for a client's WebSocket close frame |

`Ache_lwt.Timeout` is also available for your own Lwt timeouts when you want to
avoid allocating a separate `Lwt_unix.sleep` per operation.

Pass `?stop:unit Lwt.t` and `?grace:float` to `Ache_lwt.Server.run` for
graceful shutdown. When `stop` resolves, `run` stops accepting, closes idle
connections, lets in-flight requests finish with `Connection: close`, closes
WebSockets with code `1001`, and cancels remaining connections after `grace`
seconds:

```ocaml
let serve listen_address =
  let stop, stop_now = Lwt.wait () in
  let (_ : Lwt_unix.signal_handler_id) =
    Lwt_unix.on_signal Sys.sigterm (fun _ ->
      if Lwt.is_sleeping stop then Lwt.wakeup_later stop_now ())
  in
  Ache_lwt.Server.run
    ~stop
    ~grace:10.
    ~on_error:(fun exn -> prerr_endline (Printexc.to_string exn))
    ~request_handler
    ~error_handler
    listen_address
```

`Server.run` also accepts `~tcp_nodelay:true`, `~backlog` (default `128`),
`~on_listen`, and `~date:false`.

## WebSocket

`Ache_lwt.Websocket` provides a promise-based session API that works with
`Ache_lwt.Server`, `Ache_lwt.Make`, and `ache-lwt-tls`.

```ocaml
open Ache

let rec echo ws =
  let open Lwt.Syntax in
  let* message = Ache_lwt.Websocket.receive ws in
  match message with
  | None -> Lwt.return_unit
  | Some (Text "bye") -> Ache_lwt.Websocket.close ~reason:"bye" ws ~code:1000
  | Some (Text message) ->
    let* () = Ache_lwt.Websocket.send_text ws message in
    echo ws
  | Some (Binary message) ->
    let* () = Ache_lwt.Websocket.send_binary ws message in
    echo ws

let request_handler _client_address reqd =
  match Ache_lwt.Websocket.upgrade reqd echo with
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

- `receive` resolves to `None` after the connection ends and queued messages
  are drained. Check `client_close ws` for the client's close code and reason.
- `send_text`, `send_binary`, and `ping` fail with `Ache_lwt.Websocket.Closed`
  if the connection closes first.
- The connection waits for the session to finish and cancels it if `grace`
  expires during shutdown. Resolving or failing with `Closed` closes with code
  `1000`. Other exceptions close with code `1011` and fail the connection.
- Incoming messages apply backpressure automatically once 8 messages wait to be
  received.

## TLS

Use `ache-lwt-tls` for HTTPS servers and clients. It seeds the RNG when
linked. See [TLS in ache.md](ache.md#tls) for package compatibility notes and
how to generate local test certificates.

On the server, `Ache_lwt_tls.Server.create_connection_handler_with_fd` performs
the TLS handshake within the smaller of `idle_timeout` and `head_timeout` (30 s
by default), closes the socket on failure, reports handshake errors to
`?on_handshake_error`, and rejects configs with non-zero `zero_rtt`.

<!-- example: examples/lwt/lwt_tls_hello_server.ml -->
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

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let cert = Sys.argv.(2)
  and key = Sys.argv.(3) in
  let listen_address = Unix.(ADDR_INET (inet_addr_loopback, port)) in
  let certificates =
    get_ok (X509.Certificate.decode_pem_multiple (read_file cert))
  and private_key = get_ok (X509.Private_key.decode_pem (read_file key)) in
  let tls =
    get_ok
      (Tls.Config.server ~certificates:(`Single (certificates, private_key)) ())
  in
  Lwt_main.run
    (let open Lwt.Syntax in
     let* _server =
       Lwt_io.establish_server_with_client_socket listen_address (fun addr fd ->
         Ache_lwt_tls.Server.create_connection_handler_with_fd
           ~tls
           ~request_handler
           ~error_handler
           fd
           addr)
     in
     Printf.printf "Listening on https://127.0.0.1:%d\n%!" port;
     fst (Lwt.wait ()))
```

On the client, `Ache_lwt_tls.Client.create_connection_with_fd` requires `~peer`
(`` `Host host `` or `` `Ip ip ``) to verify the server certificate, and
reports cut close-delimited responses as `` `Exn Ache_lwt_tls.Truncated ``.

<!-- example: examples/lwt/lwt_tls_hello_client.ml -->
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
  let port = int_of_string Sys.argv.(1) in
  let ca = Sys.argv.(2) in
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
  Lwt_main.run
    (let open Lwt.Syntax in
     let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
     let* () =
       Lwt_unix.connect socket Unix.(ADDR_INET (inet_addr_loopback, port))
     in
     let host = Domain_name.(host_exn (of_string_exn "localhost")) in
     let* client =
       Ache_lwt_tls.Client.create_connection_with_fd
         ~tls
         ~peer:(`Host host)
         socket
     in
     let finished, notify_finished = Lwt.wait () in
     let response_handler response body =
       Format.printf "%a@." Response.pp_hum response;
       let rec on_read buffer ~off ~len =
         print_string (Ache.Bigstring.substring buffer ~off ~len);
         Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
       and on_eof () = Lwt.wakeup_later notify_finished ()
       and on_error () =
         Lwt.wakeup_later_exn
           notify_finished
           (Failure "response body cut short")
       in
       Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
     in
     let headers =
       Headers.of_list [ "host", Printf.sprintf "localhost:%d" port ]
     in
     let request_body =
       Ache_lwt_tls.Client.request
         client
         (Request.create ~headers `GET "/")
         ~error_handler
         ~response_handler
     in
     Body.Writer.close request_body;
     let* () = finished in
     Ache_lwt_tls.Client.shutdown client)
```

Run the TLS examples after generating test certificates:

```sh
dune exec examples/certs/gen_test_certs.exe -- /tmp
dune exec examples/lwt/lwt_tls_hello_server.exe -- 8443 /tmp/server.pem /tmp/server.key &
dune exec examples/lwt/lwt_tls_hello_client.exe -- 8443 /tmp/ca.pem
```
