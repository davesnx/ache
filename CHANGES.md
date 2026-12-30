ache Unreleased
--------------

Fork of httpun at 37fdcd8 (httpun 0.2.0 and 10 commits).

### Breaking

- `httpun` and `httpun-types` become `ache`, `httpun-eio` becomes `ache-eio`,
  and `httpun-lwt` and `httpun-lwt-unix` become `ache-lwt`. The async and
  mirage runtimes are removed.
- No gluten, Angstrom, Faraday or bigstringaf dependency. `Ache.Runtime`
  replaces gluten, and `Ache.Bigstring.t` replaces `Bigstringaf.t` (the same
  type).
- `Body.Reader.schedule_read` takes a required `~on_error`.
- `Reqd` is `Request_descriptor`.
- `Request_descriptor.respond_with_upgrade` and `Client.upgrade` take a
  `Runtime.impl`.
- `Request_descriptor.respond_with_upgrade` on a `CONNECT` request sends a
  2xx (`?status`, default `200`) and starts a tunnel. It sent `101`.
- `ache-eio`: `Server.create_connection_handler` takes no `~sw`, and can be
  given to `Eio.Net.run_server`.
- `ache-lwt`: `Make (Io)` replaces the gluten functors. TLS moves to
  `ache-lwt-tls`. There is no OpenSSL runtime.
- New error cases (408, 414, 431, 501, 505 and `` `Connection_closed ``), and
  `` `No_body `` in `Response.Body_length.t`.
- `Status`: `` `Payload_too_large `` is `` `Content_too_large ``, and more IANA
  codes have constructors.
- The `respond_with_*` functions and `Client_connection.request` raise
  `Invalid_argument` for a head they cannot send correctly.
- `Server_connection.read_timeout` has a kind `` `Body_read ``, and the server
  error type has `` `Content_too_large ``: exhaustive matches need the new
  cases.
- `ache-lwt`, `ache-lwt-tls`: the server request handler returns
  `unit Lwt.t`. A raise or a rejected promise goes to
  `Request_descriptor.report_exn` (500, or a cut response); the connection
  does not wait for the promise. When `report_exn` itself raises, the
  connection closes and the exception goes to `Lwt.async_exception_hook`.

### New

- Packages `ache-miou`, `ache-eio-tls`, `ache-lwt-tls` and `ache-miou-tls`.
- `Request_descriptor.respond_with_informational`, for `100 Continue` and
  `103 Early Hints`.
- Server timeouts `?idle_timeout` and `?head_timeout`, and
  `Config.max_header_size`.
- `Config.max_pending_output` (64 KiB): while more response bytes wait to
  be written, the server reads no new request.
- `Server.run` in `ache-eio` and `ache-miou`: one accept loop for each
  domain, each on its own `SO_REUSEPORT` socket, with no state shared
  between domains.
  `?tcp_nodelay:true` sets `TCP_NODELAY` on each accepted socket.
- `Ache_lwt.Timeout`: timeouts that share one Lwt timer for each length, so
  that cancelled timers do not pile up with the `select` and `poll` engines.
- `Ache.Websocket`: a WebSocket server (RFC 6455) for text messages, which
  runs after `Request_descriptor.respond_with_upgrade` on every runtime.
  `Ache_lwt.Websocket` gives it a promise API: `upgrade`, `send`, `receive`
  and `close`. A write to a client that reset the connection ends the
  connection (camlworks/dream#467).
- `Request_descriptor.drop` closes the connection without a response and
  without calling the error handler. `Server_connection.dropped` tells a
  runtime to close the socket at once.
- `Server_connection.Drop`: raised from the error handler, it closes the
  connection without a reply, also before the request handler runs (for
  example on a head timeout). `ache-eio` and `ache-miou` do not give it to
  `on_error`.
- `Config.max_body_size` (default: no limit): a larger Content-Length gets
  a 413 before the request handler runs; a chunked body that grows past it
  ends with `on_error`, gets `` `Content_too_large `` and closes the
  connection.
- `Body.Reader.read_all` reads a whole body into a string, with an optional
  `?max`. It raises `Invalid_argument` on a negative `max` or on a body that
  has already ended.
  `Ache_lwt.Body.read_all` gives a promise, `Ache_eio.Body.read_all` and
  `Ache_miou.Body.read_all` wait in direct style. `Ache_lwt.Body.Reader` and
  `Writer` are those of `Ache.Body`.
- `Server_connection.read_timeout` answers `` `Body_read `` while a request
  body read waits before the response is complete; its action sends a 408
  when the response has not started, and closes otherwise.
- `?body_timeout` on every server (off by default), on the
  `create_connection_handler` functions, `Server.run` (eio, miou) and
  `create_connection_handler_with_fd` (lwt-tls, miou-tls): a request-body
  read that waits before the response is complete gets a 408 after the
  timeout, or a cut response if the response has started.

### Changed

- Strict parsing and framing after RFC 9110 and RFC 9112. `docs/ache.md` lists
  what the server rejects.
- Bodies are delivered in linear time.
- An obs-folded response field is joined once, in linear time.
- `ache-lwt` shares one timer for each timeout value among all connections,
  and `ache-miou` keeps one timer for each timeout on a connection that
  sleeps at most 0.5 s at a time, so cancelled timers do not pile up in the
  heap. The TLS handshake timeout does the same: `ache-lwt-tls` uses
  `Ache_lwt.Timeout`, and `ache-miou-tls` sleeps at most 0.5 s at a time.
- The responses to all pipelined requests in one read go out in one write.
  `ache-miou` sends all buffers with one `sendmsg`, not one write per buffer.
- The server stops reading new requests once a response will close the
  connection.
- After a response that is sent before the request body has arrived, the
  body is still delivered, within `?idle_timeout`. Without `?idle_timeout`,
  the body gets `on_error` and the connection closes.
- A 2xx response to `CONNECT` sent with `respond_with_string`,
  `respond_with_bigstring` or `respond_with_streaming` closes the
  connection after its body. It kept the connection open with no end. A
  tunnel uses `respond_with_upgrade`.
- An exception from the request handler of a pipelined request gets that
  request an error response. It escaped `next_read_operation` or
  `next_write_operation`.
- Fixes httpun #95, #143, #150, #151, #154 to #165, and httpaf #18, #38,
  #86, #191, #192.
- When `Request_descriptor.respond_with_upgrade` cannot write the 101, it
  shuts the new protocol down.
- An exception from the request handler of the first request on a connection
  gets that request an error response, as for a pipelined request. It
  escaped `Server_connection.read`.
- `ache-eio` runs each request handler in its own fiber on a switch of the
  connection, and `ache-miou` in its own task owned by the connection, so a
  handler may block while the connection reads. An exception, also after
  the handler blocked, gets the error response. The connection handler
  returns after its request handlers end (`ache-miou` cancels them when the
  connection fails).
- A dropped connection (`Request_descriptor.drop`, or an error handler that
  raises) closes its socket at once in every runtime, without lingering,
  also while a read waits.
- `ache-eio-tls`: an `` `All `` shutdown of the server flow also shuts the
  TCP receive side, so that a pending read ends.

httpun history
==============

Unreleased
--------------

- client, server: support tunnels with `` `CONNECT ``
  ([#140](https://github.com/anmonteiro/httpun/pull/140))
- types: add `Headers.singleton`
  ([#146](https://github.com/anmonteiro/httpun/pull/146))

0.2.0 2024-09-04
--------------

- client: report exceptions before closing the response body
  ([#135](https://github.com/anmonteiro/httpun/pull/135))
- server: process requests after EOF
  ([#136](https://github.com/anmonteiro/httpun/pull/136))
- surface (body) write errors through `flush`
  ([#138](https://github.com/anmonteiro/httpun/pull/138))
    - `Body.Writer.flush` now takes a callback of the type
       ``([ `Written | ` Closed] -> unit)``, informing the caller whether the
       previous writes have been written or whether the output channel was
       closed.

0.1.0 2024-06-08
--------------

- Initial public release
