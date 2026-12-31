# ache

ache is an HTTP/1.1 client and server library for OCaml 5. The core package,
`ache`, does no I/O. It parses and serializes messages and tracks connection
state. Three runtime packages drive it on sockets:

- `ache-eio` for [Eio](https://github.com/ocaml-multicore/eio)
- `ache-lwt` for [Lwt](https://github.com/ocsigen/lwt)
- `ache-miou` for [Miou](https://github.com/robur-coop/miou)

Status: experimental. The API may change before 1.0.

## Features

- **HTTP/1.0 and HTTP/1.1 client and server.** Supports persistent connections
  (keep-alive), streaming bodies, pipelining, chunked transfer encoding,
  trailers, interim `1xx` responses, `CONNECT` tunnels, and protocol upgrades.
- **Strict RFC 9110 and RFC 9112 handling.** Rejects malformed and ambiguous
  requests before they reach your handler, validates outgoing headers, and
  manages `Content-Length`, `Transfer-Encoding`, `Connection`, and `Date`
  framing automatically.
- **Zero core dependencies.** The `ache` package depends only on OCaml 5.3+.
- **Three OCaml 5 runtimes with TLS.** Eio, Lwt, and Miou adapters each include
  default server timeouts, graceful shutdown with connection draining,
  multicore recipes, and pure-OCaml TLS through `ache-tls`.
- **Built-in WebSocket server (RFC 6455).** Supports text and binary messages,
  fragmentation, ping/pong, subprotocol selection, backpressure, and close
  handshakes on every runtime.
- **Runtime-free handler testing.** Drive request handlers directly on strings
  with `Ache.Testing`, without sockets or an event loop.

## Packages

| Package | Purpose | Guide |
|---|---|---|
| `ache` | Core HTTP/1.1 engine, WebSocket server, and `Ache.Testing` | This page |
| `ache-eio`, `ache-eio-tls` | Eio runtime and TLS | [ache-eio.md](ache-eio.md) |
| `ache-lwt`, `ache-lwt-tls` | Lwt runtime and TLS | [ache-lwt.md](ache-lwt.md) |
| `ache-miou`, `ache-miou-tls` | Miou runtime and TLS | [ache-miou.md](ache-miou.md) |
| `ache-tls` | Pure-OCaml TLS (`Tls` module) shared by the `ache-*-tls` packages | [TLS](#tls) |

## Installation

ache requires OCaml 5.3 or later on 64-bit Linux or macOS. Windows is not
supported.

ache is not published to opam yet. Pin the packages you need from GitHub:

```sh
opam pin add ache https://github.com/davesnx/ache.git
opam pin add ache-eio https://github.com/davesnx/ache.git      # or ache-lwt, ache-miou
```

For Eio programs that use `Eio_main.run`, install the backend too:

```sh
opam install eio_main
```

Add TLS support by also pinning `ache-tls` and the matching runtime TLS package:

```sh
opam pin add ache-tls https://github.com/davesnx/ache.git
opam pin add ache-eio-tls https://github.com/davesnx/ache.git  # or ache-lwt-tls, ache-miou-tls
```

Then list the libraries in your `dune` file, for example:

```lisp
(executable
 (name server)
 (libraries ache ache-eio eio_main))
```

## Core concepts

The same request handlers, response builders, and body APIs work across Eio,
Lwt, and Miou.

### Responding to requests

Your `request_handler` receives a `Request_descriptor.t`. Read the request with
`Request_descriptor.request reqd` and its body with
`Request_descriptor.request_body reqd`, then answer with one of:

- `Request_descriptor.respond_with_string` for a `string` body (ache sets
  `Content-Length` automatically)
- `Request_descriptor.respond_with_bigstring` for a zero-copy `Bigstring.t` body
- `Request_descriptor.respond_with_prepared` to reuse the same status line and
  fields with a zero-copy `Bigstring.t` body
- `Request_descriptor.respond_with_streaming` for a streaming `Body.Writer.t`
  (ache adds `Transfer-Encoding: chunked` on persistent HTTP/1.1 connections
  when you do not set `Content-Length`)
- `Request_descriptor.respond_with_informational` for interim `1xx` responses
  such as `100 Continue` or `103 Early Hints`
- `Request_descriptor.respond_with_upgrade` for `101 Switching Protocols` or
  `CONNECT` tunnels

Your `error_handler` receives errors such as `` `Bad_request reason ``,
`` `Request_timeout ``, or `` `Exn exn ``. Use
`Server_connection.error_status error` to map any error to its HTTP status.

### Reusing a response

For a static resource, prepare the head and convert the payload once, outside
the handler. `Response.prepare` validates and serializes the status line and
fields. Each send still checks framing against the request and body, and
adds `Date` and `Keep-Alive` when needed.

```ocaml
open Ache

let serve_asset contents =
  let len = String.length contents in
  let body = Bigstring.of_string contents ~off:0 ~len in
  let headers =
    Headers.of_list
      [ "content-type", "application/octet-stream"
      ; "content-length", string_of_int len
      ]
  in
  let head = Response.prepare (Response.create ~headers `OK) in
  fun reqd -> Request_descriptor.respond_with_prepared reqd head body
```

Treat the shared body as read-only. Converting a fresh string inside the
handler would copy its bytes on every request.

### Streaming bodies

Read request or response bodies incrementally with `Body.Reader.schedule_read`:

```ocaml
open Ache

let rec read_all buf body ~on_done ~on_error =
  Body.Reader.schedule_read
    body
    ~on_read:(fun bs ~off ~len ->
      Buffer.add_string buf (Bigstring.substring bs ~off ~len);
      read_all buf body ~on_done ~on_error)
    ~on_eof:(fun () -> on_done (Buffer.contents buf))
    ~on_error
```

Exactly one of `on_eof` or `on_error` ends a body. The bytes passed to `on_read`
are valid only until `on_read` returns, so copy any bytes you keep with
`Bigstring.substring` or `Bigstring.blit`.

Write streaming bodies with `Body.Writer.write_string`,
`Body.Writer.write_bigstring`, `Body.Writer.schedule_bigstring`, and
`Body.Writer.flush`, then finish with `Body.Writer.close`.

Use `schedule_bigstring` for a chunk you can leave unchanged until a flush
reports `` `Written ``. Use `write_bigstring` to copy a borrowed `on_read`
buffer: the reader can overwrite it before the writer flushes.

### Trailers

Chunked request and response bodies support HTTP trailer fields. Pass
`~trailers` to `Body.Writer.close` to send them, and read them with
`Body.Reader.trailers` inside `on_eof`. A server sends trailers only when the
request contains `TE: trailers`.

<!-- example: examples/readme/trailers_example.ml -->
```ocaml
open Ache

(* The server streams a gRPC response and sends its status in trailers. *)
let request_handler reqd =
  let body =
    Request_descriptor.respond_with_streaming
      reqd
      (Response.create
         ~headers:(Headers.of_list [ "content-type", "application/grpc" ])
         `OK)
  in
  Body.Writer.write_string body "\000\000\000\000\002hi";
  Body.Writer.close
    ~trailers:(Headers.of_list [ "grpc-status", "0"; "grpc-message", "OK" ])
    body

(* The client reads grpc-status when the response body ends. *)
let response_handler status _response body =
  let rec read () =
    Body.Reader.schedule_read
      body
      ~on_read:(fun _ ~off:_ ~len:_ -> read ())
      ~on_error:ignore
      ~on_eof:(fun () ->
        status := Headers.get (Body.Reader.trailers body) "grpc-status")
  in
  read ()

let () =
  let request =
    Request.create
      ~headers:
        (Headers.of_list
           [ "host", "a"; "te", "trailers"; "content-length", "0" ])
      `POST
      "/helloworld.Greeter/SayHello"
  in
  let client = Client_connection.create () in
  let status = ref None in
  let _ : Body.Writer.t =
    Client_connection.request
      client
      request
      ~error_handler:ignore
      ~response_handler:(response_handler status)
  in
  let output =
    Testing.serve
      request_handler
      "POST /helloworld.Greeter/SayHello HTTP/1.1\r\n\
       Host: a\r\n\
       TE: trailers\r\n\
       Content-Length: 0\r\n\
       \r\n"
  in
  let len = String.length output in
  let read =
    Client_connection.read
      client
      (Bigstring.of_string output ~off:0 ~len)
      ~off:0
      ~len
  in
  assert (read = len);
  assert (!status = Some "0")
```

### Configuration and defaults

Pass `?config` to any server or client to adjust limits from `Config.default`:

| Field | Default | Meaning |
|---|---|---|
| `read_buffer_size` | `4096` | Per-connection read buffer size in bytes; up to 64 KiB while it reads a large body |
| `request_body_buffer_size` | `4096` | Client request body writer buffer size |
| `response_buffer_size` | `1024` | Initial server response head buffer size |
| `response_body_buffer_size` | `4096` | Server response body writer buffer size |
| `max_header_size` | `16384` | Maximum head, chunk line, or trailer section size in bytes |
| `max_header_fields` | `100` | Maximum header fields in a request head |
| `max_pending_output` | `65536` | Server backpressure limit for queued response bytes |
| `max_discard_body` | `262144` | Maximum unread request body bytes discarded after responding |
| `max_pipelined_requests` | `1` | Maximum in-flight requests on one client connection |
| `max_requests_per_connection` | `None` | Optional server limit on requests per connection |
| `auto_continue` | `false` | Send `100 Continue` automatically on first request body read |

Every runtime also turns on five server timeouts by default: `idle_timeout`
(60 s), `head_timeout` (30 s), `body_timeout` (60 s), `write_timeout` (60 s),
and WebSocket `close_timeout` (10 s). Pass `None` to turn any timeout off.
Servers also add a `Date` header by default (`~date:false` disables it).

## WebSocket

`Ache.Websocket` provides an RFC 6455 WebSocket server for text and binary
messages. It works on every runtime with or without TLS.

Each runtime also exposes a higher-level session API on top of it:
`Ache_eio.Websocket`, `Ache_lwt.Websocket`, and `Ache_miou.Websocket`. Use the
runtime module when you want direct-style or promise-based `receive` and `send`
loops, or call `Ache.Websocket.upgrade` directly for callbacks:

```ocaml
open Ache

let respond_empty reqd ?(headers = []) status =
  let headers = Headers.of_list (("content-length", "0") :: headers) in
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers status)
    ""

let request_handler _client_address reqd =
  match
    Websocket.upgrade reqd (fun ws ->
      { on_message =
          (function
            | Text "bye" -> Websocket.close ~reason:"bye" ws ~code:1000
            | Text message -> Websocket.send_text ws message
            | Binary message -> Websocket.send_binary ws message)
      ; on_pong = ignore
      ; on_close = (fun _close -> ())
      })
  with
  | Ok () -> ()
  | Error `Unsupported_version ->
    respond_empty
      reqd
      ~headers:
        [ "sec-websocket-version", "13"
        ; "upgrade", "websocket"
        ; "connection", "upgrade"
        ]
      `Upgrade_required
  | Error (`Not_get | `Not_websocket | `Invalid_key) ->
    respond_empty reqd `Bad_request
```

Check `Origin` headers or authentication before calling `upgrade`. To negotiate
a subprotocol, inspect `Websocket.requested_protocols request` and pass
`~headers:(Headers.of_list [ "sec-websocket-protocol", proto ])` to `upgrade`.
The default maximum message size is 1 MiB (`?max_message_size` overrides it).

## TLS

TLS is provided by `ache-tls` together with one runtime package:
`ache-eio-tls`, `ache-lwt-tls`, or `ache-miou-tls`. OpenSSL is not supported.

Key points when using TLS with ache:

- **Module compatibility.** `ache-tls` defines the `Tls` module. Do not link it
  together with opam's `tls`, `tls-eio`, `tls-lwt`, or `tls-miou-unix` packages.
  Certificates still come from `x509` and random numbers from
  `mirage-crypto-rng`.
- **Versions and ciphers.** TLS 1.3, and TLS 1.2 with ECDHE key exchange and
  AES-GCM or ChaCha20-Poly1305. Older versions and other suites are refused.
- **Peer verification.** Clients require `~peer` (`` `Host host `` or
  `` `Ip ip ``) so the server certificate is verified against the expected
  identity.
- **Truncation protection.** If a close-delimited response ends without a TLS
  `close_notify` alert, TLS clients report an error (`Truncated`) instead of
  treating the cut response as complete.
- **Reuse client connections.** A TLS handshake costs far more CPU than a small
  request. `Client_pool` keeps the open connections to one server: `take` gives
  an idle one, and `add` puts a connection back right after its request is made.
  It works with the `Client` of every runtime. With Miou, one long-lived task
  must create, take and shut down the pooled connections.
- **No early data and no renegotiation.** A server skips up to 16384 bytes of
  TLS 1.3 early data and does not give them to the handler: the client must
  send its request after the handshake. Both sides refuse TLS 1.2
  renegotiation.

To generate a local test CA and certificate for `localhost` and `127.0.0.1` for
the runtime TLS examples:

```sh
dune exec examples/certs/gen_test_certs.exe -- /tmp
```

See the TLS section in [ache-eio.md](ache-eio.md#tls),
[ache-lwt.md](ache-lwt.md#tls), or [ache-miou.md](ache-miou.md#tls) for full
server and client examples.

## Testing handlers

`Ache.Testing` runs a request handler in memory without sockets or a runtime:

- `Testing.serve handler input` feeds raw HTTP bytes and returns all bytes
  written by the server.
- `Testing.serve_request ?body handler request` sends a `Request.t` and returns
  the parsed `Response.t` and decoded body string.
- `Testing.create`, `Testing.feed`, `Testing.output`, and `Testing.feed_eof`
  drive a connection step by step for asynchronous handlers.

<!-- example: examples/readme/testing_example.ml -->
```ocaml
open Ache

let request_handler reqd =
  let request = Request_descriptor.request reqd in
  Request_descriptor.respond_with_string
    reqd
    (Response.create `OK)
    ("Hello, " ^ request.target)

let () =
  let output =
    Testing.serve request_handler "GET /a HTTP/1.1\r\nHost: a\r\n\r\n"
  in
  assert (output = "HTTP/1.1 200 OK\r\ncontent-length: 9\r\n\r\nHello, /a");
  let response, body =
    Testing.serve_request
      request_handler
      (Request.create ~headers:(Headers.of_list [ "host", "a" ]) `GET "/b")
  in
  assert (response.status = `OK);
  assert (body = "Hello, /b")
```

## License

BSD-3-Clause, with copyright notices from httpaf and httpun. `ache-tls` also
includes BSD-2-Clause, ISC, and MIT notices for its TLS and cipher code. See
[LICENSE](../LICENSE).
