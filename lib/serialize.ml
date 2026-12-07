(*----------------------------------------------------------------------------
  Copyright (c) 2017 Inhabited Type LLC.

  All rights reserved.

  Redistribution and use in source and binary forms, with or without
  modification, are permitted provided that the following conditions are met:

  1. Redistributions of source code must retain the above copyright notice, this
  list of conditions and the following disclaimer.

  2. Redistributions in binary form must reproduce the above copyright notice,
  this list of conditions and the following disclaimer in the documentation
  and/or other materials provided with the distribution.

  3. Neither the name of the author nor the names of his contributors may be
  used to endorse or promote products derived from this software without
  specific prior written permission.

  THIS SOFTWARE IS PROVIDED BY THE CONTRIBUTORS ``AS IS'' AND ANY EXPRESS OR
  IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF
  MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO
  EVENT SHALL THE AUTHORS OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
  INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
  PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
  LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
  NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
  EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
  ----------------------------------------------------------------------------*)

open Encoder

let write_space t = write_char t ' '
let write_crlf t = LE.write_uint16 t 0x0a0d

let write_version t (version : Version.t) =
  match version with
  | { major = 1; minor = 1 } -> LE.write_uint64 t 0x312e312f50545448L
  | { major = 1; minor = 0 } -> LE.write_uint64 t 0x302e312f50545448L
  | _ -> write_string t (Version.to_string version)

let write_status t status =
  let s = Status.to_string status in
  if String.length s = 3
  then (
    LE.write_uint16
      t
      (Char.code (String.unsafe_get s 0)
      lor (Char.code (String.unsafe_get s 1) lsl 8));
    write_char t (String.unsafe_get s 2))
  else write_string t s

(* RFC 9110 §5.6.2 tchar *)
let is_tchar = function
  | '0' .. '9'
  | 'a' .. 'z'
  | 'A' .. 'Z'
  | '!' | '#' | '$' | '%' | '&' | '\'' | '*' | '+' | '-' | '.' | '^' | '_' | '`'
  | '|' | '~' ->
    true
  | _ -> false

let table f =
  String.init 256 (fun i -> if f (Char.chr i) then '\001' else '\000')

let rec all_in table s i len =
  i = len
  || (String.unsafe_get table (Char.code (String.unsafe_get s i)) = '\001'
     && (all_in [@tailcall]) table s (i + 1) len)

let tchars = table is_tchar

external string_get64 : string -> int -> int64 = "%caml_string_get64u"

let[@inline] bytes_in w lo hi =
  Int64.logand
    (Int64.logand (Int64.add w lo) (Int64.lognot (Int64.add w hi)))
    0x8080808080808080L

(* Whether each byte of [w] is an ASCII letter, a digit or '-': a byte below
   0x80 gets its high bit from [x + (0x80 - lo)] when [x >= lo], without a carry
   into the next byte. *)
let[@inline] alnum_dash_word w =
  Int64.equal (Int64.logand w 0x8080808080808080L) 0L
  &&
  let letter =
    bytes_in
      (Int64.logor w 0x2020202020202020L)
      0x1f1f1f1f1f1f1f1fL
      0x0505050505050505L
  and digit = bytes_in w 0x5050505050505050L 0x4646464646464646L
  and dash =
    Int64.logand
      (Int64.lognot
         (Int64.add (Int64.logxor w 0x2d2d2d2d2d2d2d2dL) 0x7f7f7f7f7f7f7f7fL))
      0x8080808080808080L
  in
  Int64.equal (Int64.logor letter (Int64.logor digit dash)) 0x8080808080808080L

(* Called with [len = String.length s >= 8]: each load reads the 8 bytes at an
   offset from 0 to [len - 8]. *)
let rec alnum_dash_words s i len =
  if i + 8 <= len
  then
    alnum_dash_word (string_get64 s i)
    && (alnum_dash_words [@tailcall]) s (i + 8) len
  else alnum_dash_word (string_get64 s (len - 8))

let is_token s =
  let len = String.length s in
  len > 0 && ((len >= 8 && alnum_dash_words s 0 len) || all_in tchars s 0 len)

let field_chars = table Char_class.is_field_char
let has_non_field_char s i = not (all_in field_chars s i (String.length s))
let target_chars = table Char_class.is_target_char
let has_non_target_char s i = not (all_in target_chars s i (String.length s))
let invalid_argf fmt = Printf.ksprintf invalid_arg fmt

let rec check_fields len = function
  | [] -> len
  | (name, value) :: rest ->
    if not (is_token name) then invalid_argf "ache: invalid field name %S" name;
    if has_non_field_char value 0
    then invalid_argf "ache: invalid value for field %S" name;
    let next = len + String.length name + String.length value + 4 in
    (check_fields [@tailcall])
      (if len < 0 || next < 0 then min_int else next)
      rest

let check_headers headers =
  ignore (check_fields 0 (Headers.to_rev_list headers) : int)

let rec write_fields t = function
  | [] -> ()
  | (name, value) :: rest ->
    write_string t name;
    LE.write_uint16 t 0x203a;
    write_string t value;
    write_crlf t;
    (write_fields [@tailcall]) t rest

let write_headers t headers =
  write_fields t (Headers.to_list headers);
  write_crlf t

let check_request_head { Request.meth; target; headers; _ } =
  let meth = Method.to_string meth in
  if not (is_token meth) then invalid_argf "ache: invalid method %S" meth;
  if has_non_target_char target 0
  then invalid_argf "ache: invalid request target %S" target;
  check_headers headers

(* RFC 9112 §3.2: a target that fits the method, and one Host field in an
   HTTP/1.1 request (RFC 9110 §7.2). RFC 9112 §6.1-6.3: a body length the
   recipient can read. *)
let check_request ({ Request.meth; target; version; headers } as request) =
  check_request_head request;
  if not (Request.target_fits_method meth target)
  then
    invalid_argf
      "ache: request target %S does not fit %s"
      target
      (Method.to_string meth);
  let http_1_1 = Message.at_least_v1_1 version in
  (match Headers.get_multi headers "host" with
  | _ :: _ :: _ -> invalid_arg "ache: more than one host field"
  | [] when http_1_1 -> invalid_arg "ache: no host field in an HTTP/1.1 request"
  | [] | [ _ ] -> ());
  if (not http_1_1) && Headers.mem headers "transfer-encoding"
  then invalid_arg "ache: transfer-encoding in an HTTP/1.0 request";
  match Request.body_length request with
  | `Fixed _ | `Chunked -> ()
  | `Error `Bad_request ->
    if Headers.mem headers "content-length"
    then
      if Headers.mem headers "transfer-encoding"
      then invalid_arg "ache: content-length and transfer-encoding are both set"
      else
        invalid_argf
          "ache: invalid content-length %S"
          (String.concat ", " (Headers.get_multi headers "content-length"))
    else invalid_arg "ache: transfer-encoding does not end with chunked"

let write_request t ({ Request.meth; target; version; headers } as request) =
  check_request_head request;
  write_string t (Method.to_string meth);
  write_space t;
  write_string t target;
  write_space t;
  write_version t version;
  write_crlf t;
  write_headers t headers

let checked_fields_length { Response.status; reason; headers; _ } =
  (match status with
  | `Code code when code < 100 || code > 999 ->
    invalid_argf "ache: invalid status code %d" code
  | _ -> ());
  if has_non_field_char reason 0
  then invalid_argf "ache: invalid reason phrase %S" reason;
  check_fields 0 (Headers.to_rev_list headers)

let check_response response = ignore (checked_fields_length response : int)

let check_date date =
  if has_non_field_char date 0 then invalid_argf "ache: invalid date %S" date

type date_line =
  { date : string
  ; line : string
  }

(* The runtimes' date function returns one string for a whole second. One write
   replaces both, so that threads of a domain see a matching pair. *)
let date_lines = Domain.DLS.new_key (fun () -> ref { date = ""; line = "" })

let date_line date =
  let last = Domain.DLS.get date_lines in
  let { date = last_date; line } = !last in
  if date == last_date
  then line
  else (
    check_date date;
    let line = "Date: " ^ date ^ "\r\n" in
    last := { date; line };
    line)

let keep_alive_lines = Atomic.make (0, "")

let keep_alive_line timeout =
  let last, line = Atomic.get keep_alive_lines in
  if timeout = last
  then line
  else
    let line = "Keep-Alive: timeout=" ^ string_of_int timeout ^ "\r\n" in
    Atomic.set keep_alive_lines (timeout, line);
    line

let crlf_ne = if Sys.big_endian then 0x0d0a else 0x0a0d
let colon_space_ne = if Sys.big_endian then 0x3a20 else 0x203a

let put buf p s =
  let len = String.length s in
  Bigstring.unsafe_blit_from_string s ~src_off:0 buf ~dst_off:p ~len;
  p + len

let put_line buf p line = if String.length line = 0 then p else put buf p line

let put_crlf buf p =
  Bigstring.unsafe_set_int16_ne buf p crlf_ne;
  p + 2

let rec put_fields_before buf stop = function
  | [] -> ()
  | (name, value) :: rest ->
    let start = stop - String.length name - String.length value - 4 in
    let p = put buf start name in
    Bigstring.unsafe_set_int16_ne buf p colon_space_ne;
    ignore (put_crlf buf (put buf (p + 2) value) : int);
    (put_fields_before [@tailcall]) buf start rest

let version_and_space : Version.t -> string = function
  | { major = 1; minor = 1 } -> "HTTP/1.1 "
  | { major = 1; minor = 0 } -> "HTTP/1.0 "
  | _ -> ""

let write_head_slowly
      t
      { Response.version; status; reason; headers }
      ~date
      ~keep_alive
  =
  write_version t version;
  write_space t;
  write_status t status;
  write_space t;
  write_string t reason;
  write_crlf t;
  write_fields t (Headers.to_list headers);
  write_string t date;
  write_string t keep_alive;
  write_crlf t

let write_response_with
      t
      ({ Response.version; status; reason; headers } as response)
      ~date
      ~keep_alive
  =
  let fields_length = checked_fields_length response in
  let version_s = version_and_space version in
  let status_s = Status.to_string status in
  let len =
    String.length version_s
    + String.length status_s
    + String.length reason
    + 3
    + fields_length
    + String.length date
    + String.length keep_alive
    + 2
  in
  let pos = if String.length version_s = 0 then -1 else reserve t len in
  if pos >= 0
  then (
    (* [reserve] gave [len] free bytes from [pos], and [len] is the sum of the
       lengths of the writes below, so they all stay inside the buffer. *)
    let buf = buffer t in
    let p = put buf (put buf pos version_s) status_s in
    Bigstring.unsafe_set buf p ' ';
    let p = put_crlf buf (put buf (p + 1) reason) in
    let p = p + fields_length in
    put_fields_before buf p (Headers.to_rev_list headers);
    let stop = put_crlf buf (put_line buf (put_line buf p date) keep_alive) in
    assert (stop - pos = len);
    advance t len)
  else write_head_slowly t response ~date ~keep_alive

let write_response t response =
  write_response_with t response ~date:"" ~keep_alive:""

let rec write_hex_digits t len shift =
  if shift >= 0
  then (
    String.unsafe_get "0123456789abcdef" ((len lsr shift) land 0xf)
    |> write_char t;
    write_hex_digits t len (shift - 4))

let rec hex_top_shift len shift =
  if shift < 60 && len lsr (shift + 4) <> 0
  then hex_top_shift len (shift + 4)
  else shift

let write_chunk_length t len =
  write_hex_digits t len (hex_top_shift len 0);
  write_crlf t

let write_string_chunk t chunk =
  write_chunk_length t (String.length chunk);
  write_string t chunk;
  write_crlf t

let write_bigstring_chunk t chunk =
  write_chunk_length t (Bigstring.length chunk);
  write_bigstring t chunk;
  write_crlf t

let schedule_bigstring_chunk t chunk =
  write_chunk_length t (Bigstring.length chunk);
  schedule_bigstring t chunk;
  write_crlf t

module Writer = struct
  type t =
    { buffer : Bigstring.t
      (* The buffer that the encoder uses for buffered writes. Managed by the *
         control module for the encoder. *)
    ; encoder : Encoder.t
      (* The encoder that handles encoding for writes. Uses the [buffer] *
         referenced above internally. *)
    ; mutable drained_bytes : int
      (* The number of bytes that were not written due to the output stream *
         being closed before all buffered output could be written. Useful for *
         detecting error cases. *)
    ; mutable wakeup : Optional_thunk.t
      (* The callback from the runtime to be invoked when output is ready to be
       * flushed. *)
    ; mutable held : bool
    ; mutable woken_while_held : bool
    }

  let of_bigstring buffer =
    let encoder = Encoder.of_bigstring buffer in
    { buffer
    ; encoder
    ; drained_bytes = 0
    ; wakeup = Optional_thunk.none
    ; held = false
    ; woken_while_held = false
    }

  let create ?(buffer_size = 0x800) () =
    of_bigstring (Bigstring.create buffer_size)

  let buffer t = t.buffer
  let encoder t = t.encoder
  let write_request t request = write_request t.encoder request
  let write_response t response = write_response t.encoder response

  let write_response_with t response ~date ~keep_alive =
    write_response_with t.encoder response ~date ~keep_alive

  let write_string t ?off ?len string = write_string t.encoder ?off ?len string

  let write_bigstring t ?off ?len bigstring =
    write_bigstring t.encoder ?off ?len bigstring

  let schedule_bigstring t ?off ?len bigstring =
    schedule_bigstring t.encoder ?off ?len bigstring

  let rec schedule_fixed t = function
    | [] -> ()
    | { Iovec.buffer; off; len } :: iovecs ->
      schedule_bigstring t ~off ~len buffer;
      (schedule_fixed [@tailcall]) t iovecs

  let schedule_chunk t iovecs =
    let length = Iovec.lengthv iovecs in
    write_chunk_length t.encoder length;
    schedule_fixed t iovecs;
    write_crlf t.encoder

  let write_last_chunk t trailers =
    write_chunk_length t.encoder 0;
    write_headers t.encoder trailers

  let on_wakeup t k =
    if Encoder.is_closed t.encoder
    then failwith "on_wakeup on closed writer"
    else if Optional_thunk.is_some t.wakeup
    then failwith "on_wakeup: only one callback can be registered at a time"
    else t.wakeup <- Optional_thunk.some k

  let wakeup t =
    if t.held
    then t.woken_while_held <- true
    else
      let f = t.wakeup in
      if Optional_thunk.is_some f
      then (
        t.wakeup <- Optional_thunk.none;
        Optional_thunk.call_if_some f)

  let hold t = t.held <- true

  let release t =
    t.held <- false;
    if t.woken_while_held
    then (
      t.woken_while_held <- false;
      wakeup t)

  let flush t f =
    flush_with_reason t.encoder (fun reason ->
      let result =
        match reason with
        | Nothing_pending | Shift -> `Written
        | Drain -> `Closed
      in
      f result)

  let unyield t = Encoder.unyield t.encoder
  let yield t = Encoder.yield t.encoder
  let close t = Encoder.close t.encoder

  let close_and_drain t =
    Encoder.close t.encoder;
    let drained = Encoder.drain t.encoder in
    t.drained_bytes <- t.drained_bytes + drained;
    wakeup t

  let is_closed t = Encoder.is_closed t.encoder
  let pending_bytes t = Encoder.pending_bytes t.encoder
  let drained_bytes t = t.drained_bytes

  let report_result t result =
    match result with
    | `Closed -> close_and_drain t
    | `Ok len -> shift t.encoder len

  let next t =
    (* assert (Optional_thunk.is_none t.wakeup); *)
    match Encoder.operation t.encoder with
    | `Close -> `Close (drained_bytes t)
    | `Yield -> `Yield
    | `Writev iovecs -> `Write iovecs
end
