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

From the 2026-11-15 profile (`scratchpad/ar2-profile/`), untested:

- Small constant strings ("\r\n", ": ", status line) without `write_gen`
  (write_gen + apply5 + blit about 10 % of a small GET).
- Body buffer below the glibc tcache limit for small writes (malloc about
  12 % of client_fixed_12).
- Skip `caml_modify` when the value is unchanged (`Body.reset_callbacks`,
  `Serialize.Writer.wakeup`, `Parse.Reader.wakeup`).
- No `Lazy` and partial application per request in `Server_connection`
  and `Respd`.
- One-pass content-length in `response.ml` (about 2.9 %); `IOVec.lengthv`
  as a direct loop; version checks inline; `is_token` with
  `String.length s > 0`.

Done in this session: chunk hex without Printf; Host one pass; parser
unsafe reads; constant writes; no Lazy per request; skip unchanged
`caml_modify`; one-pass content-length; version field tests.
Tried, no gain: body buffer sized to the body; one-pass request header
scan with a bitmask (lost twice, do not retry).
Still open: `IOVec.lengthv` loop; `is_token` length check; split head
(unfinished line copied and parsed from the reader buffer, worst ratio
0.83); request queue as field + queue (client queue type is in a .mli).

New after the rewrite:

- Split head (ratio 0.99, +105 ns over get_small with the same words): the
  unfinished line is copied into the reader buffer and parsed there with
  checked `get`; a second read call.
- Line parsers use checked `Bigstringaf.get`; `unsafe_get` after one bounds
  check per line (plan allowed it if measured).
