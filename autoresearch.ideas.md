# Ideas backlog

Carried from the 2026-11-14 session, still open after the parser rewrite:

- Request framing scans: about seven list scans of the request headers
  (host, upgrade, connection, transfer-encoding, content-length) in
  `lib/request.ml` and `may_switch_protocols`; only an allocation-free
  variant can help (an allocated record lost).
- Polymorphic compares on variants with arguments (`meth = \`CONNECT`,
  `status = \`Switching_protocols`); `compare_val` was about 2.5 %.
- Chunked streaming response path (`get_stream_chunked_16x4k`, ratio about
  1.00): `Body.Writer`, chunk framing, flush wake-ups.
- Client small response path: `Client_connection`, `Respd`.
- Per-request allocation in `Server_connection` and `Reqd`; `caml_modify`
  about 4 %. `request_queue`: a field for the current request and a queue
  only for pipelined ones.
- Word-at-a-time scans for `Serialize.is_token_from` and
  `Request.index_from` / `is_reg_name_char`.
- Needs the user: `Body.Reader` bytes valid only during `on_read`.

New after the rewrite:

- Split head (ratio 0.99, +105 ns over get_small with the same words): the
  unfinished line is copied into the reader buffer and parsed there with
  checked `get`; a second read call.
- Line parsers use checked `Bigstringaf.get`; `unsafe_get` after one bounds
  check per line (plan allowed it if measured).
