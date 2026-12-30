ache Unreleased
--------------

Fork of httpun at 37fdcd8 (httpun 0.2.0 and 10 commits).

### Breaking

- TLS: the new package `ache-tls` holds ocaml-tls (module `Tls`) and the
  symmetric ciphers of mirage-crypto (module `Tls_crypto`) as ache code.
  `ache-eio-tls`, `ache-lwt-tls` and `ache-miou-tls` depend on it, no longer
  on `tls`, `tls-eio`, `tls-lwt` or `tls-miou-unix`. Replace `tls` in dune
  `libraries` with `ache-tls`, and remove the other three. A program cannot
  link `ache-tls` with the `tls` packages of opam.
- TLS: `Tls_eio`, `X509_eio`, `Tls_lwt`, `X509_lwt` and `Tls_miou_unix` have no
  replacement in ache. Read certificates and keys with `X509`, as the TLS
  examples do.
- TLS: a failed session raises `Ache_eio_tls.Tls_failure`,
  `Ache_lwt_tls.Tls_failure` or `Ache_miou_tls.Tls_failure`, which are one
  exception. An alert from the peer is ``Tls_failure (`Alert alert)``; it was
  `Tls_alert alert`.
- TLS: only TLS 1.3, and TLS 1.2 with ECDHE key exchange and AES-GCM or
  ChaCha20-Poly1305. TLS 1.0 and 1.1, CBC, 3DES, CCM, finite-field DHE, static
  RSA key exchange, and MD5, SHA-1 and SHA-224 signatures are removed. A TLS
  1.2 client must send `signature_algorithms` and `supported_groups`.
  `Tls.Config.Ciphers`, `Tls.Config.min_dh_size`, `Tls.Config.supported_groups`
  and `Tls.Config.supported_signature_algorithms` are removed: use
  `Tls.Ciphersuite.all`, `Tls.Config.default_ciphers`,
  `Tls.Core.supported_groups` and `Tls.Core.signature_algorithms`.
- TLS: early data (0-RTT) and renegotiation are removed, with `?zero_rtt` and
  `?reneg` of `Tls.Config`, `Tls.Engine.reneg`, and the fields
  `psk13.early_data` and `epoch_data.state` of `Tls.Core`. A server skips up to
  16384 bytes of early data, and the handshake goes on.
- TLS: a bad signature, Finished or PSK binder gives a `decrypt_error` alert
  (`` `Decrypt_error ``), and a downgrade mark gives `illegal_parameter`. Both
  were `handshake_failure`.
- TLS: master secrets, traffic secrets, keys and application data no longer go
  to the `tls.tracing` debug log.
- TLS 1.3: the server keeps the hash of the first ClientHello and its
  HelloRetryRequest, and sends no cookie. Before, a change of these messages on
  the network was not detected. The server refuses a second ClientHello with a
  cookie, another key share, or a change that RFC 9846 4.2.2 does not permit.
  The client refuses a ServerHello with another suite than the
  HelloRetryRequest.
- TLS 1.2: the server gives no session id to a client without the extended
  master secret, a session without it is not resumed, and a resumption without
  the extension is refused (RFC 7627 5.3).
- TLS 1.3: each side drops at most 16 `change_cipher_spec` messages, not
  encrypted and before the Finished of the peer. All others get
  `unexpected_message`.
- TLS: only the first renegotiation request gets a `no_renegotiation` warning,
  and the engine sends nothing after its own `close_notify`.
- TLS: a certificate that does not decode, or that the authenticator refuses, is
  no longer written to the log.
- `ache-lwt` and `ache-lwt-tls`: the connection handler takes the socket,
  then the client address, as on Eio and Miou. Pass it to
  `Lwt_io.establish_server_with_client_socket` as
  `(fun addr fd -> handler fd addr)`.
- `Ache_eio.Websocket.Closed`, `Ache_lwt.Websocket.Closed` and
  `Ache_miou.Websocket.Closed` are one exception.
- `Ache_lwt.Websocket.upgrade`: the connection waits for the session, as on
  Eio and Miou (decision 0005). The promise of the connection handler
  resolves when the socket is closed and the session has ended; a stop with
  `grace` cancels the session when the grace ends. A session exception
  fails the connection (`Server.run` gives it to `on_error`), no longer
  `Lwt.async_exception_hook`.
- `Ache_eio_tls.Server.create_connection_handler` takes
  `?on_handshake_error`, as on Lwt and Miou: a failed handshake calls it and
  the handler returns, where it raised to `run_server`'s `on_error` before.
  The default does nothing.
- `Websocket.close` on `ache-eio`, `ache-lwt` and `ache-miou` takes the code
  as `~code`, as `Ache.Websocket.close` does.
- `ache-eio`, `ache-lwt` and `ache-miou`, and their TLS packages: the server
  timeouts, the lingering close and the graceful stop follow one set of rules.
  - Input that comes after the deadline of a read is dropped, also when the
    timer has not run yet (Eio, Miou).
  - The time limit of a lingering close counts from the end of the output,
    and the idle time of a WebSocket from the end of the output that held up
    its reads (Eio, Miou).
  - `body_timeout` is exact; it could run out a tenth late (Lwt).
  - `write_timeout` adds up the time in which writes wait for the peer, until
    2048 bytes or all output is written; each write had its own clock (Eio).
    It does not count the time of flush callbacks and request handlers, nor
    the yields of the writer (Lwt, Miou).
  - A body timeout calls `error_handler` once, and the client gets the 408 when
    `error_handler` waits while more of the body arrives (Eio, Miou).
  - A peer that sends without a pause does not extend a lingering close, nor
    hold up the other connections and the timeouts at any time (Miou).
  - A handler applied after `stop` shuts down its socket (Miou).
  - `Server.run` stops when the listening socket is not usable, and tries
    again after any other accept error: at once after an error about one
    connection, else after 0.1 s. On Lwt, an accept that failed at once, as
    with `EMFILE`, ended it.
- `Ache_lwt.IO` needs `shutdown_send`. The Lwt server now lingers before it
  closes, as ache-eio does: it shuts down its send side, reads and drops
  input until the client's end of input or `idle_timeout` (2 s without it),
  then closes, so a client that is still sending does not lose the response
  to a reset (RFC 9112 §9.6).

- `httpun` and `httpun-types` become `ache`, `httpun-eio` becomes `ache-eio`,
  and `httpun-lwt` and `httpun-lwt-unix` become `ache-lwt`. The async and
  mirage runtimes are removed.
- No gluten, Angstrom, Faraday or bigstringaf dependency. `Ache.Runtime`
  replaces gluten, and `Ache.Bigstring.t` replaces `Bigstringaf.t` (the same
  type).
- `Body.Reader.schedule_read` takes a required `~on_error`.
- The bytes given to `Body.Reader.schedule_read`'s `on_read` are valid only
  until it returns, on request and response bodies: the reader writes later
  input over them. Copy bytes to keep them. This is httpun's rule; earlier
  ache never reused them and allocated a buffer per read of a body.
- `Reqd` is `Request_descriptor`.
- `Config.proxy` and the `?proxy` argument of `Request.persistent_connection`
  and `Response.persistent_connection` are removed: they changed nothing.
  `Response.body_length ?proxy` stays.
- `` `Bad_gateway `` is removed from `Request_descriptor.error` and
  `Server_connection.error`: the server never reported it.
- `Status.of_code`, `Status.unsafe_of_code`, `Status.of_string` and
  `Version.of_string` raise `Invalid_argument`, not `Failure`.
  `Status.of_string` accepts exactly three ASCII digits: it read
  `"0x12c"` as 300 and `"+200"` as 200.
  `Version.of_string` accepts only `HTTP/` with one digit, a dot and one
  digit (RFC 9112 §2.3): it read `"HTTP/1.1junk"` as HTTP/1.1.
- `Bigstring.memchr t ~off ~len c` takes labelled arguments, as
  `Bigstring.substring` does. It was `memchr t off c len`.
- `Ache.IOVec` is `Ache.Iovec`.
- `Headers.iter` and `Headers.fold` visit the fields in order, first to last,
  as `Headers.to_list` does. They went from the last field to the first.
- `Iovec.shift`, `Iovec.shiftv` and `Request_descriptor.response_exn` raise
  `Invalid_argument`, not `Assert_failure` or `Failure`. `Iovec.shift` also
  rejects a negative count.
- The default server error handler sends `500` as the body of the response
  to a request handler exception, not the exception text. To send or log the
  text, give an `error_handler`.
- `Server_connection.error_code` and `Request_descriptor.try_with` are
  removed (no known user). `Request_descriptor.error_code` stays.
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
- Writing a head raises `Invalid_argument` for a control byte or DEL in a
  field value, reason phrase or date (HTAB and bytes from 0x80 stay legal),
  and for a request target byte outside RFC 3986: control bytes, space,
  DEL, `"`, `<`, `>`, `{`, `}`, `|`, `^`, `` ` ``, `\`, `#` and bytes above
  0x7F. Percent-encode them. ache's own parser rejects these bytes too.
- The client pipelines only up to `Config.max_pipelined_requests`, default
  1: a request is written after the previous response is complete. A
  non-idempotent request, or one that may switch protocols, is never
  written while another response is pending. Set the limit to pipeline.
- `Server_connection.create` and `Client_connection.create` raise
  `Invalid_argument` for a `Config.t` that cannot work: `max_header_size`
  below 18 (`GET / HTTP/1.0` and its empty line), `read_buffer_size`,
  `max_header_fields`, `max_pipelined_requests` or
  `max_requests_per_connection` below 1, or another size or limit below 0.
  A `max_header_size` below 18 answered every request with 501, 414 or 431, and a negative
  `max_pending_output` stopped all responses.
- `ache-miou`, `ache-miou-tls`: the server timeouts are on by default and
  take a `float option`: `?idle_timeout` (60 s), `?head_timeout` (30 s),
  and the new `?body_timeout` (60 s, request body progress) and
  `?write_timeout` (60 s, write progress); `None` turns one off. An idle
  WebSocket is closed with code 1001 after `idle_timeout`. A request body
  left unread after its response is no longer dropped at once without
  `idle_timeout`: `body_timeout` bounds it.
- `ache-lwt`, `ache-lwt-tls`: the server timeouts are on by default and
  take a `float option`: `?idle_timeout` (60 s), `?head_timeout` (30 s),
  and the new `?body_timeout` (60 s, request body progress) and
  `?write_timeout` (60 s, write progress);
  `None` turns one off. An idle WebSocket is closed with code 1001 after
  `idle_timeout`. A request body left unread after its response is bounded
  by `body_timeout`, no longer by `idle_timeout` (or dropped at once).
- `ache-eio`, `ache-eio-tls`: the server timeouts are on by default and
  take a `float option`: `?idle_timeout` (60 s), `?head_timeout` (30 s),
  and the new `?body_timeout` (60 s, request body progress) and
  `?write_timeout` (60 s, write progress); `None` turns one off. They no
  longer need `?clock`: without it the server uses the system clock, and
  it lingers after a closing response while the client may still be
  sending. An idle WebSocket is closed
  with code 1001 after `idle_timeout`. A request body left unread after its
  response is bounded by `body_timeout`, no longer by `idle_timeout` (or
  dropped at once).
- `Server_connection.read_timeout` answers `` `Body `` whenever a read
  waits for request body bytes, also before the response is complete, and
  its action sends 408 when no response has started (otherwise it closes).
  On a connection upgraded with `Websocket.upgrade` it answers `` `Idle ``,
  whose action closes with code 1001 (new `Websocket.read_timeout`), or
  `` `Close `` while the server waits for the client's close frame. It
  answers `None` only while no read waits for the peer.
- `Websocket.close` waits for the client's close frame and drops the
  messages that arrive meanwhile. Every runtime takes `?close_timeout`
  (default 10 s) to bound that wait. A WebSocket session that returns
  closes the connection with 1000.
- `Server_connection.error` has `` `Bad_request of string `` instead of
  `` `Bad_request ``: the reason the request was rejected, for logs. The
  default error handler does not send it. An error handler that matches
  `#Status.standard` must match `` `Bad_request _ `` first, or get the
  status with `Server_connection.error_status error`.
- `Body.Writer.close` has the type `?trailers:Headers.t -> t -> unit`. A call
  compiles as before; a module that gives it where a `t -> unit` value is
  expected must apply it (`fun w -> Body.Writer.close w`).
- Client: `Client_connection.request` raises `Invalid_argument` for a
  request target that does not fit the method (an empty target, `GET a`,
  `CONNECT /`; RFC 9112 §3.2), an HTTP/1.1 request without `Host`
  (RFC 9110 §7.2), and an HTTP/1.0 request with `Transfer-Encoding`. They
  were written, and a server answers them with 400. Add `Host` to each
  HTTP/1.1 request.
- A response with a status code outside 100..999 (`` `Code 1000 ``,
  `` `Code (-1) ``) raises `Invalid_argument` before anything is written.
  It was written as `HTTP/1.1 1000`. Send only codes in 100..999.
- `Headers.add_list` adds the fields in the order of the list, as
  `Headers.add_multi` does. It reversed them. A caller that reversed the list
  to get the old order must stop doing so.
- Server: `respond_with_upgrade` raises `Invalid_argument`, and sends
  nothing, for an HTTP/1.0 request or a request without `Upgrade` and
  `Connection: upgrade` (RFC 9110 §15.2, §7.8). It sent
  `101 Switching Protocols`. Check the request first, and answer other
  requests with a normal response.
- Client: a `101 Switching Protocols` to a request without `Upgrade` and
  `Connection: upgrade` gets `` `Malformed_response `` and closes the
  connection (RFC 9110 §7.8). It was taken as an upgrade. Send both fields
  in a request that asks to upgrade.

### New

- Packages `ache-miou`, `ache-eio-tls`, `ache-lwt-tls` and `ache-miou-tls`.
- `Ache_eio_tls.server_of_flow` and `Ache_eio_tls.epoch`, as `server_of_fd`
  and `epoch` of `Ache_lwt_tls` and `Ache_miou_tls`: a request handler can
  read the ALPN protocol and the server name of the TLS session.
- `Server_connection.error_status` gives the status of the error response
  for each `Server_connection.error`.
- `Ache_lwt.Make_with_idle_check`, `Ache_miou.Make_with_idle_check` and
  `Ache_eio.Client.create_connection ?input_waiting`: a runtime on another
  socket type can give `Client.request` its look at an idle connection.
- `Ache.Testing` runs a request handler on bytes or on a `Request.t` and a
  body, with no sockets and no runtime.
- `Request_descriptor.respond_with_informational`, for `100 Continue` and
  `103 Early Hints`.
- `Config.auto_continue` (default `false`): the first read of the body of a
  request with `Expect: 100-continue` sends `100 Continue`, unless a
  response has started.
- Server timeouts `?idle_timeout` and `?head_timeout`, and
  `Config.max_header_size`.
- `Server_connection.create ?date` adds a `Date` field to each final
  response that has none. The servers of `ache-eio`, `ache-lwt` and
  `ache-miou` now send `Date` by default (RFC 9110 §6.6.1); `~date:false`
  turns it off.
- `Config.max_pending_output` (64 KiB): while more response bytes wait to
  be written, the server reads no new request.
- `Config.max_header_fields` (100): a request head with more field lines
  gets a 431 response.
- `Server.run` in `ache-eio` and `ache-miou`: one accept loop for each
  domain, each on its own `SO_REUSEPORT` socket, with no state shared
  between domains.
  `?tcp_nodelay:true` sets `TCP_NODELAY` on each accepted socket.
  `?on_listen` gets the bound address; with port 0, every domain listens
  on the port that the system picked. It is called after every domain
  listens and before any domain accepts, so a domain that cannot start or
  listen (for example at the file descriptor limit) makes `run` raise
  without calling `on_listen`, and an exception from `on_listen` makes
  `run` raise it before any connection is accepted.
  `Ache_miou.Server.run` takes `?clock`, as `create_connection_handler`
  does.
- `Ache_lwt.Server.run`: one accept loop on a `Unix.sockaddr`, with `stop`
  and `grace`; the promise resolves when every connection has ended.
  `?tcp_nodelay` and `?on_listen` work as on `ache-eio` and `ache-miou`.
  `Ache_lwt.Server.linger_without_idle_timeout` (2 s), as on `ache-eio` and
  `ache-miou`. `?reuse_port:true` sets `SO_REUSEPORT`, so that several
  processes, forked with `Lwt_unix.fork`, serve one port.
- `Ache_lwt.Timeout`: timeouts that share one Lwt timer for each length, so
  that cancelled timers do not pile up with the `select` and `poll` engines.
- `Ache.Websocket`: a WebSocket server (RFC 6455) for text and binary
  messages, which runs after `Request_descriptor.respond_with_upgrade` on
  every runtime. It checks text as UTF-8 while it arrives, sends and reports
  close reasons, and sends pings (`on_pong` gets the answers).
  `Ache_lwt.Websocket` gives it a promise API: `upgrade`, `send_text`,
  `send_binary`, `receive`, `ping`, `client_close` and `close`.
  `Ache_eio.Websocket` and `Ache_miou.Websocket` give the same in direct
  style, with the session in a fiber (Eio) or task (Miou) of the connection.
  A write to a client that reset the connection ends the connection
  (camlworks/dream#467).
- `Server_connection.drain` makes the request in progress the last one on
  a connection (an idle connection closes at once, a WebSocket sends close
  1001), and `Config.max_requests_per_connection` (default `None`) makes
  the n-th request the last one.
- `ache-lwt`, `ache-lwt-tls`: graceful stop with `?stop:unit Lwt.t` and
  `?grace:float` on `create_connection_handler` (and
  `create_connection_handler_with_fd`). When `stop` resolves, each
  connection drains; `grace` seconds later the ones still open are closed.
- `ache-eio`, `ache-eio-tls`: graceful stop with `?stop:unit Eio.Promise.t`
  and `?grace:float` on `Server.create_connection_handler` and
  `Server.run`. When `stop` is resolved, `run` stops accepting, each
  connection drains, `grace` seconds later the ones still open are
  cancelled, and `run` returns when every connection has ended.
- `ache-miou`, `ache-miou-tls`: graceful stop with
  `?stop:unit Miou.Computation.t` and `?grace:float` on
  `Server.create_connection_handler`, `Server.run` and
  `create_connection_handler_with_fd`. When `stop` is resolved, from any
  domain, `run` stops accepting, each connection drains in its own domain,
  `grace` seconds later the ones still open are cancelled with their
  WebSocket sessions, and `run` returns when every connection has ended.
- `ache-lwt-tls`, `ache-miou-tls`: `?on_handshake_error` on
  `Server.create_connection_handler_with_fd` gets the client address and the
  exception of a failed or timed-out TLS handshake, as `on_error` does on
  `ache-eio-tls`. The default does nothing.
- `ache-lwt-tls`: `Server.create_connection_handler_with_fd` takes `?clock`
  (`Ache_lwt.Clock`), for the TLS handshake timeout and the HTTP timeouts,
  as `Ache_lwt.Server.create_connection_handler` does.
- `Server_connection.create ?keep_alive_timeout` adds `Keep-Alive:
  timeout=n` (and `max=m` with `Config.max_requests_per_connection`) to
  persistent responses, and `Client_connection.reuse_timeout` reads the
  hint of the last response (at most 600 s, minus 2 s).
- `ache-eio`, `ache-eio-tls`: with `idle_timeout` of 1 s or more the server
  sends `Keep-Alive: timeout=n` on persistent responses and waits 1 s
  longer than it announced; `Client` closes a connection `n - 2` seconds
  after such a response, and a request after that gets
  `` `Connection_closed `` without writing anything.
- `ache-lwt`, `ache-lwt-tls`: with `?idle_timeout` of 1 s or more, the
  server sends `Keep-Alive: timeout=n` and keeps its idle timer 1 s longer;
  the client closes an idle connection `n - 2` s after a response with that
  hint, and a request on it after that gets `` `Connection_closed ``.
- `ache-miou`, `ache-miou-tls`: with `idle_timeout` of at least 1 s (the
  default 60 s), the server sends `Keep-Alive: timeout=n` on persistent
  responses and waits 1 s longer than it announces. The client closes an
  idle connection `n - 2` seconds after a response with that hint, and a
  request on it after then gets `` `Connection_closed `` before anything is
  written.
- `Websocket.upgrade ?headers` (core, Eio, Lwt and Miou) adds fields to the
  `101`, for example `Sec-WebSocket-Protocol`; `Websocket.requested_protocols`
  reads the subprotocols that the client offers.
- HTTP/1.1 trailers. `Body.Reader.trailers` gives the trailer fields of a
  chunked body in `on_eof`, and `Body.Writer.close ~trailers` sends them
  after the last chunk; a server sends them only when the request has
  `TE: trailers`. Framing, routing and authentication fields (Go's
  `badTrailer` list) are dropped when received and raise `Invalid_argument`
  when sent. Trailers were read and discarded.
- `ache-eio`, `ache-miou`: `Server.run ?minor_heap_words` sets the minor
  heap of each domain that it serves on, the calling domain too. Every
  minor collection stops all domains: with the runtime's 256k words, a
  keep-alive request cost 141% (eio) to 457% (miou) more user instructions
  at 64 domains than at 1, and with 4M words at most 2% more. A size
  outside 1 to 2^28 words (OCaml 4.14's `Minor_heap_max`) raises
  `Invalid_argument`. Without `?minor_heap_words`, `run` with 8 or more
  domains grows the minor heap of each serving domain to 2M words (16 MiB
  on 64-bit), or to the calling domain's size when that is larger; it
  never shrinks a minor heap. At 64 domains, keep-alive, 2M words cost 6%
  (eio) and 66% (miou) fewer user instructions per request than 256k
  words, and about 13 MiB more resident memory per domain. With fewer than
  8 domains, `run` does not change the GC settings: there 2M words gave at
  most 4% more requests per second for about three times the resident
  memory. A size within the bound can still fail: the runtime reserves
  `minor_heap_words * 8` bytes of address space for each of its max
  domains (128 by default) and aborts the process if it cannot.

### Changed

- `ache-eio`: the server timeouts of all connections of a domain share one
  timer, in place of a fiber and two sleeps per connection (about -20 %
  user instructions per request for a request on its own connection). The
  action of a timeout, for example `error_handler` with `` `Request_timeout ``,
  runs in a fiber of that timer: it no longer sees the `Eio.Fiber` bindings
  of the code that applied the connection handler.
- `ache-eio`: a write to a socket first tries `sendmsg(MSG_DONTWAIT)`, so the
  FIN of a closing response follows its last bytes (decision 0042).
- `ache-eio`, `ache-lwt`, `ache-miou`: a connection that writes without a wait, such as a
  stream from flush callbacks to a client that reads fast, lets the other
  connections of its domain, `stop` and `grace` run (decision 0042).
- `ache-tls`: on a CPU without AES instructions that ache uses (arm64), the
  default cipher lists put ChaCha20-Poly1305 first. The portable AES uses
  lookup tables and is not constant-time. The server's order decides the
  cipher, so an ache client without AES instructions still uses the portable
  AES-GCM with a server that prefers AES.
- `Server_connection.report_exn` on a connection without a current request:
  a request that arrives before the error response ends is not read. Before,
  `request_handler` ran on it and its response went out next to the error
  response.
- A server `error_handler` that answers a rejected request after the
  connection closed no longer gets `Failure "cannot write to closed writer"`:
  its response is dropped, as for an error in a request that was handled.
- After a request handler, an `on_eof` or a response handler raised at the end
  of a message and the caller goes on, the connection reads the next message.
  Before, it took no more bytes when the message had no body, and it took the
  first bytes of the next message as body after a `Content-Length` body.
- The exceptions for a bad error response name
  `ache.Server_connection.error_handler`, also when the error is in a request
  that was handled. Before, those named
  `ache.Request_descriptor.respond_with_streaming`.
- `Ache.Ache_private` is documented as outside the public API: semantic
  versioning does not cover it.
- `Ache.Ache_private.Parse.Reader.t` has one type parameter, the error, no
  longer an unused one for the head.
- Server and client timeouts use a monotonic clock (`CLOCK_MONOTONIC`), not
  the wall clock, on every runtime, so a step of the wall clock no longer
  ends connections early. On ache-miou outside Linux, and on ache-lwt without
  the libev engine, the runtime's sleep still counts in wall-clock time, so a
  backward step can still delay a timeout until that sleep ends. The `grace`
  of ache-miou sleeps that way on Linux too. `Ache_lwt.Timeout.create`,
  `Ache_lwt.Server.create_connection_handler`, `Ache_lwt.Server.run` and
  `Ache_miou.Server.create_connection_handler` take `?clock`
  (`Ache_lwt.Clock`, `Ache_miou.Clock`) for tests. The `Date` header keeps
  the wall clock.
- The client does not reuse a connection after a request body that ended
  before its `Content-Length`. It shuts down its send side after the
  response, as the server does after a short response body.
- `Server_connection.lingers` tells a runtime whether the client may still
  be sending when the connection closes: a request partly read (an unread
  or dropped body, a parse error), input left after the last request, or a
  WebSocket closed without the client's close frame. ache-eio and ache-miou
  linger only then: a request read whole and answered with
  `Connection: close` closes the socket at once. ache-miou no longer skips
  the linger without timeouts. ache-lwt still lingers after every close, except after the end of input
  and when a WebSocket closes at `close_timeout`.
- ache-eio and ache-miou close the socket at once after a completed
  WebSocket close handshake. They kept reading until the client's end of
  input or `idle_timeout`.
- ache-eio and ache-miou cost less per request. User-space instructions per
  request on `/fixed/5` (`benchmarks/vs/cost.sh`, one core): ache-eio with
  timeouts, keep-alive 20.2k to 16.1k, `Connection: close` 155.9k to
  72.4k; ache-miou with timeouts, keep-alive 90.0k to 23.0k,
  `Connection: close` 220.1k to 70.4k. ache-eio forks its watchdog fiber
  with the first deadline and runs the write loop in the connection's
  fiber, and the ache-miou server reads without a reader task.
- `Body.Writer.write_string`, `write_bigstring` and `schedule_bigstring`
  raise `Invalid_argument` when `off` and `len` name a range outside the
  source, and write nothing. They read outside it: a `len` past the end sent
  other memory in the body, and an `off` past the end could crash the
  process.
- A streaming response whose body ends before the writer runs goes out in
  one write with its final chunk. A connection that shut down right after
  the body was closed could send it without the terminating `0\r\n\r\n`.
- Less work on realistic requests, bodies, WebSocket messages and large
  responses: common field names are shared strings and field values are
  scanned 8 or 16 bytes at a time; body buffers are reused (see
  Breaking); WebSocket payloads are unmasked a word at a time with one copy
  per frame; ache-eio and ache-miou servers keep connection buffers in a
  bounded per-domain pool; ache-eio shuts sockets down with the system call
  and does not split timed writes to a socket into 64 KiB pieces.
- Strict parsing and framing after RFC 9110 and RFC 9112. `docs/ache.md` lists
  what the server rejects.
- Bodies are delivered in linear time.
- An obs-folded response field is joined once, in linear time.
- `ache-lwt` shares one timer for each timeout value among all connections.
  `ache-miou` keeps the deadlines of the connections of a domain in one
  heap, with one task that sleeps until the earliest, at most 0.5 s at a
  time, so cancelled timers do not pile up in Miou's heap. Each connection
  runs its own timeout actions, so an `error_handler` that waits delays
  only its connection. The TLS handshake timeout does the same: `ache-lwt-tls` uses
  `Ache_lwt.Timeout`, and `ache-miou-tls` puts the handshake and write
  timeouts in the heap of the domain. On HTTPS with `Connection: close`
  (`benchmarks/vs/scale.sh`), that cuts ache-miou-tls cycles per request
  by 9 % on one core and by 28 % with 64 processes.
- The responses to all pipelined requests in one read go out in one write.
  `ache-miou` sends all buffers with one `sendmsg`, not one write per buffer.
- A full write buffer is replaced by one that also holds the next write and
  is at least twice as large, up to 64 KiB, and the connection keeps it, so
  a keep-alive connection answering with `respond_with_string` no longer
  allocates a buffer for each response larger than
  `Config.response_buffer_size`, as long as the response fits the kept
  buffer and the previous output was written. A write that does not fit and
  is larger than 64 KiB gets a buffer of its own, which is not kept, so a
  128 KiB `respond_with_string` body still allocates on every response.
  The buffer was replaced by one sized for that write alone and was kept
  whatever its size.
- A server connection keeps its response body buffer and its request body
  buffer from one request to the next, up to 64 KiB each, as it keeps its
  write buffer; a client connection keeps its response body buffer the same
  way. Each streamed response started again from
  `Config.response_body_buffer_size` and grew, and each request body
  allocated a new buffer; on a 64 KiB echo this cost 33-51 % of the
  server's instructions. Bytes that an application keeps from `on_read`
  after it returns, against its contract, can now be overwritten by the next
  body on the same connection, even within one `read`.
- The TLS runtimes join the buffers of a write into TLS records of up to
  16 KiB. ocaml-tls made one record for each buffer, so a chunked response
  of many small writes sent a record, with its overhead, for each one.
- The `ache-eio-tls` server drives `Tls.Engine` itself, as the client does,
  instead of tls-eio, which reads and writes TCP 4 KiB at a time. A 64 KiB
  POST echo costs about 30 % fewer user instructions and 70 % fewer kernel
  instructions per request. Its answer to a client's TLS key update no longer
  goes out in the middle of a response write, which broke the TLS stream.
- The `ache-eio-tls` server gives the TLS engine one whole record at a time
  from its own input buffer, instead of a new 16 KiB string per read. A
  64 KiB POST echo costs 28 % fewer user instructions per request.
- The `ache-lwt-tls` and `ache-miou-tls` servers and clients, and the
  `ache-eio-tls` client, do the same, and read at most 2^14 + 261 bytes at
  a time. A 64 KiB POST echo costs 26 % (Lwt) and 29 % (Miou) fewer user
  instructions per request.
- The `ache-eio-tls` server decrypts each TLS record into a buffer of the
  connection and encrypts responses into its output buffer, up to 4 records
  per TCP write, instead of a new string per record. A 64 KiB POST echo
  costs about 50 % fewer user and 36 % fewer kernel instructions per
  request, a 64 KiB response 55 % and 48 % fewer. `Tls.Engine` adds
  `handle_record` and `send_application_data_into` for this.
- The `ache-lwt-tls` and `ache-miou-tls` servers and clients, and the
  `ache-eio-tls` client, do the same, with up to 5 records per TCP write. A
  64 KiB POST echo costs 47 % fewer user instructions per request, a 64 KiB
  response 52 % (Lwt and Miou).
- The servers of `ache-eio-tls`, `ache-lwt-tls` and `ache-miou-tls` bound
  with `?write_timeout` their answers to a client's TLS key updates, and
  also their alerts and close_notify. A client that sent key updates and
  did not read the answers kept the connection open with no end; now it is
  closed. On `ache-lwt-tls` and `ache-miou-tls`, this applies to servers
  made with `Server.create_connection_handler_with_fd`, not to
  `server_of_fd` followed by `Server.create_connection_handler`. On
  `ache-lwt-tls`, the answers that waited also took more and more memory,
  even when the client read them slowly: now the connection reads nothing
  more until an answer is written. This holds also for `ache-lwt-tls`
  clients and `server_of_fd` servers, without a time limit.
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
- A bad byte in a head line split over reads gets the 400 in the read that
  brings it. It came when the line ended, at the head limit or at end of
  input.
- Client: bytes that do not start a valid response, read with the end of a
  response, give the error to the next request, or close the connection when
  no request waits or the response closes it. They gave the error to the
  request whose response was complete.
- Fixes httpun #95, #143, #150, #151, #154 to #165, and httpaf #18, #38,
  #86, #191, #192.
- When `Request_descriptor.respond_with_upgrade` cannot write the 101, it
  shuts the new protocol down.
- `Config.max_discard_body` (256 KiB): after the response, the server reads
  at most this much of a request body the application did not read. A
  `Content-Length` remainder above it gets `connection: close`; a chunked
  body that passes it closes the connection.
- The server answers 400 to a target byte outside RFC 3986 (`#`, a byte
  above 0x7F, `"`, `<`, `>`, `{`, `}`, `|`, `^`, `` ` ``, `\`), to userinfo
  or an empty host in an absolute-form target, and to a `Host` with an
  empty host (`:80`). Bytes above 0x7F were accepted.
- Every response to `CONNECT` other than `respond_with_upgrade` closes the
  connection, and the bytes after the request are not read. A non-2xx
  response let the connection read them as the next request.
- A `CONNECT` request has no body: the server ignores its `Content-Length`
  and `Transfer-Encoding` (RFC 9110 §9.3.6). It read a body framed by them.
- The server skips any number of empty lines before a request line,
  counted against `Config.max_header_size`. It answered 400 to a second one.
- The client accepts a status-line with CRLF right after the status code
  (`HTTP/1.1 301\r\n`) and gives `` `Malformed_response `` for a response
  whose `Transfer-Encoding` lists no coding.
- A chunked body fails when its chunk lines and extensions exceed its data
  by more than 16 KiB (Go's budget, CVE-2023-39326): the server answers 400,
  the client gets `` `Malformed_response ``.
- Client: a 204 or 304 (not to `HEAD`) with `Transfer-Encoding` or a
  nonzero `Content-Length` closes the connection after it.
- Client: `Client_connection.request` raises `Invalid_argument` for two
  `Host` fields and for conflicting or invalid `Content-Length` and
  `Transfer-Encoding`. It raised `Failure` for the latter.
- Client: response bytes on an idle connection close it also before their
  head is complete, and `Client.request` checks an idle socket for such
  bytes before it writes (undici GHSA-35p6-xmwp-9g52). The TLS clients
  decrypt the records that wait, so a session ticket or a key update does
  not close the connection.
- `ache-lwt-tls` and the client of `ache-eio-tls` drive `Tls.Engine`
  themselves, as `ache-miou-tls` does, instead of `Tls_lwt.Unix` and
  `Tls_eio`.
- Server: a response with `` `Code 204 `` or `` `Code 304 `` has no body, as
  `` `No_content `` and `` `Not_modified `` do (RFC 9110 §15.3.5, §15.4.5).
  It was sent with its body and a `Content-Length`.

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
