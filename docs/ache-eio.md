# ache-eio

`ache-eio` runs [ache](ache.md) HTTP/1.1 servers and clients on
[Eio](https://github.com/ocaml-multicore/eio). See [ache.md](ache.md) for core
HTTP/1.1 features, request/response handling, configuration, and handler testing.

## Installation

Requires OCaml 5.3+, Eio 1.4+, and a 64-bit Linux or macOS platform.

```sh
opam pin add ache https://github.com/davesnx/ache.git
opam pin add ache-eio https://github.com/davesnx/ache.git
```

The examples use `Eio_main.run`. Install its backend separately:

```sh
opam install eio_main
```

For TLS, also pin `ache-tls` and `ache-eio-tls`:

```sh
opam pin add ache-tls https://github.com/davesnx/ache.git
opam pin add ache-eio-tls https://github.com/davesnx/ache.git
```

In your `dune` file:

```lisp
; Plain HTTP
(libraries ache ache-eio eio_main)

; With TLS
(libraries ache ache-eio ache-eio-tls ache-tls domain-name eio_main
           mirage-crypto-rng.unix ptime.clock.os x509)
```

## Features

- Runs on any `_ Eio.Flow.two_way`, including TCP sockets and custom flows.
- Multicore server via `Ache_eio.Server.run` across OCaml 5 domains using
  `SO_REUSEPORT`.
- Direct-style WebSocket sessions via `Ache_eio.Websocket`.
- Five server timeouts on by default, plus `Keep-Alive` timeout hints on both
  server and client.
- Graceful shutdown with connection draining (`~stop` and `~grace`).
- Pure-OCaml TLS server and client via `ache-eio-tls`.

Write response bodies (`Request_descriptor`, `Body.Writer`) from the domain
that owns the connection. From another domain, hand work back through an
`Eio.Stream` or fiber on that domain.

## Examples

### HTTP server

`Ache_eio.Server.create_connection_handler` plugs directly into
`Eio.Net.run_server`. ache sets `Content-Length` automatically for string
responses.

<!-- example: examples/eio/eio_hello_server.ml -->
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
  let port = int_of_string Sys.argv.(1) in
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let socket =
    Eio.Net.listen
      ~sw
      ~backlog:128
      ~reuse_addr:true
      (Eio.Stdenv.net env)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
  in
  Printf.printf "Listening on 127.0.0.1:%d\n%!" port;
  Eio.Net.run_server
    socket
    ~on_error:(Eio.traceln "connection error: %a" Fmt.exn)
    (Ache_eio.Server.create_connection_handler ~request_handler ~error_handler)
```

### HTTP client

HTTP/1.1 requests require a `Host` header.

<!-- example: examples/eio/eio_hello_client.ml -->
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
  Eio_main.run @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let flow =
    Eio.Net.connect
      ~sw
      (Eio.Stdenv.net env)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
  in
  let client = Ache_eio.Client.create_connection ~sw flow in
  let finished, resolve_finished = Eio.Promise.create () in
  let on_error () =
    Eio.Promise.resolve_error
      resolve_finished
      (Failure "response body cut short")
  in
  let response_handler response body =
    Format.printf "%a@." Response.pp_hum response;
    let rec on_read buffer ~off ~len =
      print_string (Ache.Bigstring.substring buffer ~off ~len);
      Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
    and on_eof () = Eio.Promise.resolve_ok resolve_finished () in
    Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
  in
  let headers =
    Headers.of_list [ "host", Printf.sprintf "127.0.0.1:%d" port ]
  in
  let request_body =
    Ache_eio.Client.request
      client
      (Request.create ~headers `GET "/")
      ~error_handler
      ~response_handler
  in
  Body.Writer.close request_body;
  Eio.Promise.await_exn finished;
  Eio.Promise.await (Ache_eio.Client.shutdown client)
```

Run both examples:

```console
$ dune exec examples/eio/eio_hello_server.exe -- 8080 &
Listening on 127.0.0.1:8080
$ dune exec examples/eio/eio_hello_client.exe -- 8080
((version "HTTP/1.1") (status 200) (reason "OK") (headers (("content-type" "text/plain")
                                                          ("content-length" "14"))))
Hello, world!
```

More examples live in `examples/eio/` (streaming POST echo, GET client, and
`CONNECT` tunnel).

## Multicore

`Ache_eio.Server.run` runs one accept loop per domain across `~domains` OCaml 5
domains (default `Domain.recommended_domain_count ()`). Each domain opens its
own listening socket with `SO_REUSEPORT` and shares no state with other
domains.

<!-- example: examples/eio/eio_multicore_server.ml -->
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
  let port = int_of_string Sys.argv.(1) in
  let domains = int_of_string Sys.argv.(2) in
  Eio_main.run @@ fun env ->
  Printf.printf "Listening on 127.0.0.1:%d with %d domains\n%!" port domains;
  Ache_eio.Server.run
    ~domains
    ~on_error:(Eio.traceln "connection error: %a" Fmt.exn)
    ~net:(Eio.Stdenv.net env)
    ~domain_mgr:(Eio.Stdenv.domain_mgr env)
    ~request_handler
    ~error_handler
    (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
```

Notes for multicore deployments:

- **Platform behavior.** Linux distributes incoming TCP connections across
  `SO_REUSEPORT` sockets. On macOS and FreeBSD, one socket receives connections,
  so only one domain accepts.
- **Options.** Pass `~tcp_nodelay:true` to disable Nagle's algorithm,
  `~backlog` to change the listen backlog (default `128`), and `~on_listen` to
  receive the bound address (useful with port `0`).
- **Minor heap tuning.** With 8 or more domains, `Server.run` raises each
  serving domain's minor heap to 2M words unless it is already larger. Pass
  `~minor_heap_words` to set a specific size at any domain count, or set
  `OCAMLRUNPARAM=s=...` for the whole process.
- **Many cores on Linux.** Above roughly 8 cores with short-lived connections
  or TLS, running one single-domain process per core (`Server.run ~domains:1`
  on the same port) avoids cross-domain GC pauses and shared file-descriptor
  table contention. Processes do not share in-memory state or TLS session
  caches.

## Timeouts and graceful stop

`Server.create_connection_handler`, `Server.run`, and `Ache_eio_tls.Server`
enable five timeouts by default (`float option` in seconds; pass `None` to
disable one, or `?clock` to supply a custom clock):

| Argument | Default | Applies to |
|---|---|---|
| `?idle_timeout` | `Some 60.` | Idle keep-alive connections and idle WebSockets |
| `?head_timeout` | `Some 30.` | Receiving a complete request head (answers `408`) |
| `?body_timeout` | `Some 60.` | Request body progress while waiting for bytes |
| `?write_timeout` | `Some 60.` | Outgoing write progress |
| `?close_timeout` | `Some 10.` | Waiting for a client's WebSocket close frame |

Pass `?stop:unit Eio.Promise.t` and `?grace:float` for graceful shutdown. When
`stop` resolves, `Server.run` stops accepting, closes idle connections, lets
in-flight requests finish with `Connection: close`, sends close code `1001` to
WebSockets, and cancels anything still open after `grace` seconds:

```ocaml
let () =
  Eio_main.run @@ fun env ->
  let stop, resolve_stop = Eio.Promise.create () in
  let terminated = Eio.Condition.create () in
  Sys.set_signal
    Sys.sigterm
    (Signal_handle (fun _ -> Eio.Condition.broadcast terminated));
  Eio.Fiber.both
    (fun () ->
      Eio.Condition.await_no_mutex terminated;
      Eio.Promise.resolve resolve_stop ())
    (fun () ->
      Ache_eio.Server.run
        ~stop
        ~grace:10.
        ~on_error:(Eio.traceln "connection error: %a" Fmt.exn)
        ~net:(Eio.Stdenv.net env)
        ~domain_mgr:(Eio.Stdenv.domain_mgr env)
        ~request_handler
        ~error_handler
        (`Tcp (Eio.Net.Ipaddr.V4.loopback, 8080)))
```

`Eio.Condition.broadcast` is safe in a signal handler, while
`Eio.Promise.resolve` is not.

## WebSocket

`Ache_eio.Websocket` gives you a direct-style session API on top of
`Ache.Websocket`. It works with both `Ache_eio.Server` and
`Ache_eio_tls.Server`.

```ocaml
open Ache

let rec echo ws =
  match Ache_eio.Websocket.receive ws with
  | None -> ()
  | Some (Text "bye") -> Ache_eio.Websocket.close ~reason:"bye" ws ~code:1000
  | Some (Text message) ->
    Ache_eio.Websocket.send_text ws message;
    echo ws
  | Some (Binary message) ->
    Ache_eio.Websocket.send_binary ws message;
    echo ws

let request_handler _client_address reqd =
  match Ache_eio.Websocket.upgrade reqd echo with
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

- `receive` returns `None` once the connection ends and queued messages are
  drained. Check `client_close ws` for the client's close code and reason.
- `send_text`, `send_binary`, and `ping` raise `Ache_eio.Websocket.Closed` if
  the connection closes first.
- Returning from the session (or raising `Closed`) closes the connection with
  code `1000`. Unhandled exceptions close with code `1011` and are forwarded to
  `on_error`.
- Incoming messages apply backpressure automatically once 8 messages wait to be
  received.

## TLS

Use `ache-eio-tls` for HTTPS servers and clients. Initialize the RNG once with
`Mirage_crypto_rng_unix.use_default ()`. See [TLS in ache.md](ache.md#tls) for
package compatibility notes and how to generate local test certificates.

On the server, `Ache_eio_tls.Server.create_connection_handler` runs the TLS
handshake inside each connection fiber within the smaller of `idle_timeout` and
`head_timeout` (30 s by default), reports handshake failures to
`?on_handshake_error`, and rejects configs with non-zero `zero_rtt`.
By default, `on_handshake_error` does nothing. Handshake failures and timeouts
do not reach `Eio.Net.run_server`'s `on_error`.

<!-- example: examples/eio/eio_tls_hello_server.ml -->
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

let () =
  let port = int_of_string Sys.argv.(1) in
  let cert = Sys.argv.(2)
  and key = Sys.argv.(3) in
  Mirage_crypto_rng_unix.use_default ();
  Eio_main.run @@ fun env ->
  let fs = Eio.Stdenv.fs env in
  let certificates =
    get_ok (X509.Certificate.decode_pem_multiple Eio.Path.(load (fs / cert)))
  and private_key =
    get_ok (X509.Private_key.decode_pem Eio.Path.(load (fs / key)))
  in
  let tls =
    get_ok
      (Tls.Config.server ~certificates:(`Single (certificates, private_key)) ())
  in
  Eio.Switch.run @@ fun sw ->
  let socket =
    Eio.Net.listen
      ~sw
      ~backlog:128
      ~reuse_addr:true
      (Eio.Stdenv.net env)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
  in
  Printf.printf "Listening on https://127.0.0.1:%d\n%!" port;
  Eio.Net.run_server
    socket
    ~on_error:(Eio.traceln "connection error: %a" Fmt.exn)
    (Ache_eio_tls.Server.create_connection_handler
       ~tls
       ~on_handshake_error:(fun _ _ -> Eio.traceln "TLS handshake failed")
       ~request_handler
       ~error_handler)
```

On the client, `Ache_eio_tls.Client.create_connection` requires `~peer`
(`` `Host host `` or `` `Ip ip ``) to verify the server's certificate, and
reports cut close-delimited responses as `` `Exn Ache_eio_tls.Truncated ``. For
public servers, build an authenticator with `Ca_certs.authenticator ()`.

<!-- example: examples/eio/eio_tls_hello_client.ml -->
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
  Mirage_crypto_rng_unix.use_default ();
  Eio_main.run @@ fun env ->
  let authenticator =
    let cas =
      get_ok
        (X509.Certificate.decode_pem_multiple
           Eio.Path.(load (Eio.Stdenv.fs env / ca)))
    in
    X509.Authenticator.chain_of_trust
      ~time:(fun () -> Some (Ptime_clock.now ()))
      cas
  in
  let tls = get_ok (Tls.Config.client ~authenticator ()) in
  Eio.Switch.run @@ fun sw ->
  let socket =
    Eio.Net.connect
      ~sw
      (Eio.Stdenv.net env)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
  in
  let host = Domain_name.(host_exn (of_string_exn "localhost")) in
  let client =
    Ache_eio_tls.Client.create_connection ~sw ~tls ~peer:(`Host host) socket
  in
  let finished, resolve_finished = Eio.Promise.create () in
  let on_error () =
    Eio.Promise.resolve_error
      resolve_finished
      (Failure "response body cut short")
  in
  let response_handler response body =
    Format.printf "%a@." Response.pp_hum response;
    let rec on_read buffer ~off ~len =
      print_string (Ache.Bigstring.substring buffer ~off ~len);
      Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
    and on_eof () = Eio.Promise.resolve_ok resolve_finished () in
    Body.Reader.schedule_read body ~on_read ~on_eof ~on_error
  in
  let headers =
    Headers.of_list [ "host", Printf.sprintf "localhost:%d" port ]
  in
  let request_body =
    Ache_eio_tls.Client.request
      client
      (Request.create ~headers `GET "/")
      ~error_handler
      ~response_handler
  in
  Body.Writer.close request_body;
  Eio.Promise.await_exn finished;
  Eio.Promise.await (Ache_eio_tls.Client.shutdown client)
```

Run the TLS examples after generating test certificates:

```console
$ dune exec examples/certs/gen_test_certs.exe -- /tmp
$ dune exec examples/eio/eio_tls_hello_server.exe -- 8443 /tmp/server.pem /tmp/server.key &
Listening on https://127.0.0.1:8443
$ dune exec examples/eio/eio_tls_hello_client.exe -- 8443 /tmp/ca.pem
((version "HTTP/1.1") (status 200) (reason "OK") (headers (("content-type" "text/plain")
                                                          ("content-length" "12"))))
Hello, TLS!
$ curl --cacert /tmp/ca.pem https://127.0.0.1:8443/
Hello, TLS!
```
