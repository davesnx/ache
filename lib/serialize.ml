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

let is_token s =
  let len = String.length s in
  len > 0 && all_in tchars s 0 len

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

let write_field t (name, value) =
  write_string t name;
  LE.write_uint16 t 0x203a;
  write_string t value;
  write_crlf t

let rec write_fields t = function
  | [] -> ()
  | field :: rest ->
    write_field t field;
    (write_fields [@tailcall]) t rest

let write_headers t headers =
  write_fields t (Headers.to_list headers);
  write_crlf t

let checked_request_fields_length { Request.meth; target; headers; _ } =
  let meth = Method.to_string meth in
  if not (is_token meth) then invalid_argf "ache: invalid method %S" meth;
  if has_non_target_char target 0
  then invalid_argf "ache: invalid request target %S" target;
  check_fields 0 (Headers.to_rev_list headers)

(* RFC 9112 §3.2: a target that fits the method, and one Host field in an
   HTTP/1.1 request (RFC 9110 §7.2). RFC 9112 §6.1-6.3: a body length the
   recipient can read. *)
let checked_request_encoding
      ({ Request.meth; target; version; headers } as request)
  =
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
  | (`Fixed _ | `Chunked) as encoding -> encoding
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

let write_checked_request
      t
      ~fields_length
      { Request.meth; target; version; headers }
  =
  let meth = Method.to_string meth in
  let version = Version.to_string version in
  let len =
    String.length meth
    + String.length target
    + String.length version
    + fields_length
    + 6
  in
  let pos = reserve t len in
  if pos < 0
  then (
    write_string t meth;
    write_space t;
    write_string t target;
    write_space t;
    write_string t version;
    write_crlf t;
    write_headers t headers)
  else
    let buf = buffer t in
    let p = put buf pos meth in
    Bigstring.unsafe_set buf p ' ';
    let p = put buf (p + 1) target in
    Bigstring.unsafe_set buf p ' ';
    let p = put_crlf buf (put buf (p + 1) version) + fields_length in
    put_fields_before buf p (Headers.to_rev_list headers);
    let stop = put_crlf buf p in
    assert (stop - pos = len);
    advance t len

let write_request t request =
  let fields_length = checked_request_fields_length request in
  write_checked_request t ~fields_length request

let version_and_space : Version.t -> string = function
  | { major = 1; minor = 1 } -> "HTTP/1.1 "
  | { major = 1; minor = 0 } -> "HTTP/1.0 "
  | _ -> ""

let write_head_prefix t { Response.version; status; reason; headers } =
  write_version t version;
  write_space t;
  write_status t status;
  write_space t;
  write_string t reason;
  write_crlf t;
  write_fields t (Headers.to_list headers)

let finish_head t ~date ~keep_alive =
  write_string t date;
  write_string t keep_alive;
  write_crlf t

type prepared =
  { response : Response.t
  ; prefix : string
  }

let prepare response =
  let fields_length = checked_fields_length response in
  let t = create (64 + fields_length + String.length response.reason) in
  write_head_prefix t response;
  { response; prefix = serialize_to_string t }

(* Fixed-length framing only appends Content-Length and Connection. The original
   reversed list is the shared tail of the framed fields. *)
let rec write_framed_prefix t prepared original fields =
  if fields == original
  then write_string t prepared.prefix
  else
    match fields with
    | [] -> assert false
    | field :: rest ->
      write_framed_prefix t prepared original rest;
      write_field t field

let write_prepared t prepared headers ~date ~keep_alive =
  write_framed_prefix
    t
    prepared
    (Headers.to_rev_list prepared.response.headers)
    (Headers.to_rev_list headers);
  finish_head t ~date ~keep_alive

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
  else (
    write_head_prefix t response;
    finish_head t ~date ~keep_alive)

let write_response t response =
  write_response_with t response ~date:"" ~keep_alive:""

let write_chunk_length t len =
  write_hex t len;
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
    ; mutable pending_body_flushes : int
    ; mutable stop_requested : bool
    }

  let of_bigstring buffer =
    let encoder = Encoder.of_bigstring buffer in
    { buffer
    ; encoder
    ; drained_bytes = 0
    ; wakeup = Optional_thunk.none
    ; held = false
    ; woken_while_held = false
    ; pending_body_flushes = 0
    ; stop_requested = false
    }

  let create ?(buffer_size = 0x800) () =
    of_bigstring (Bigstring.create buffer_size)

  let buffer t = t.buffer
  let encoder t = t.encoder

  let write_checked_request t ~fields_length request =
    write_checked_request t.encoder ~fields_length request

  let write_response t response = write_response t.encoder response

  let write_response_with t response ~date ~keep_alive =
    write_response_with t.encoder response ~date ~keep_alive

  let write_string t ?off ?len string = write_string t.encoder ?off ?len string

  let write_bigstring t ?off ?len bigstring =
    write_bigstring t.encoder ?off ?len bigstring

  let schedule_bigstring t ?off ?len bigstring =
    schedule_bigstring t.encoder ?off ?len bigstring

  let schedule_body t ~chunked ~src ~len on_flush =
    if chunked then write_chunk_length t.encoder len;
    Encoder.forward ~src ~dst:t.encoder ~len on_flush;
    if chunked then write_crlf t.encoder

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

  let has_pending_body_flushes t = t.pending_body_flushes <> 0

  let flush_body t body ~discard f =
    t.pending_body_flushes <- t.pending_body_flushes + 1;
    flush_with_reason body (fun reason ->
      (* Both the body and connection flush can call back synchronously. *)
      t.pending_body_flushes <- t.pending_body_flushes - 1;
      match reason with
      | Drain -> f `Closed
      | Shift when not discard -> f `Written
      | Nothing_pending | Shift -> flush t f)

  let unyield t = Encoder.unyield t.encoder
  let yield t = Encoder.yield t.encoder
  let close t = Encoder.close t.encoder

  let stop t =
    t.stop_requested <- true;
    close t

  let stop_requested t = t.stop_requested

  let close_and_drain t =
    Encoder.close t.encoder;
    t.drained_bytes <- t.drained_bytes + Encoder.pending_bytes t.encoder;
    ignore (Encoder.drain t.encoder : int);
    wakeup t

  let is_closed t = Encoder.is_closed t.encoder
  let pending_bytes t = Encoder.pending_bytes t.encoder
  let drained_bytes t = t.drained_bytes

  let report_result t result =
    match result with
    | `Closed -> close_and_drain t
    (* The output was dropped while this write ran. *)
    | `Ok _ when is_closed t && pending_bytes t = 0 -> ()
    | `Ok len -> shift t.encoder len

  let next t =
    match Encoder.write_operation t.encoder with
    | `Close -> `Close (drained_bytes t)
    | `Yield -> `Yield
    | `Writev iovecs -> `Write iovecs
end
