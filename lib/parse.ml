(*----------------------------------------------------------------------------
  Copyright (c) 2016 Inhabited Type LLC.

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

type more =
  | Complete
  | Incomplete

let partial = -1
let invalid = -2

type out =
  { mutable meth : Method.t
  ; mutable text : string
  ; mutable version : Version.t
  ; mutable status : Status.t
  ; mutable fields : (string * string) list
  ; mutable folds : string list
  ; mutable remaining : int
  ; mutable error : string
  ; mutable run : int
  ; mutable resume : int
  }

let out () =
  { meth = `GET
  ; text = ""
  ; version = Version.v1_1
  ; status = `OK
  ; fields = []
  ; folds = []
  ; remaining = 0
  ; error = ""
  ; run = 0
  ; resume = 0
  }

let join_folds o =
  match o.fields with
  | (name, first) :: rest ->
    let parts = List.filter (fun s -> s <> "") (first :: List.rev o.folds) in
    o.fields <- (name, String.concat " " parts) :: rest;
    o.folds <- []
  | [] -> o.folds <- []

let[@inline] close_fold o =
  match o.folds with [] -> () | _ :: _ -> join_folds o

let request_of o =
  close_fold o;
  { Request.meth = o.meth
  ; target = o.text
  ; version = o.version
  ; headers = Headers.of_rev_list o.fields
  }

let response_of o =
  close_fold o;
  { Response.version = o.version
  ; status = o.status
  ; reason = o.text
  ; headers = Headers.of_rev_list o.fields
  }

let table f =
  String.init 256 (fun i -> if f (Char.chr i) then '\001' else '\000')

let is table c = String.unsafe_get table (Char.code c) = '\001'

(* RFC 9110 §5.6.2 tchar *)
let tchar =
  table (function
    | '0' .. '9'
    | 'a' .. 'z'
    | 'A' .. 'Z'
    | '!' | '#' | '$' | '%' | '&' | '\'' | '*' | '+' | '-' | '.' | '^' | '_'
    | '`' | '|' | '~' ->
      true
    | _ -> false)

(* RFC 9110 §5.6.4 qdtext *)
let qdtext =
  table (function
    | '\t' | ' ' | '!' | '\x23' .. '\x5b' | '\x5d' .. '\x7e' | '\x80' .. '\xff'
      ->
      true
    | _ -> false)

let quoted_pair_char =
  table (function
    | '\t' | ' ' | '\x21' .. '\x7e' | '\x80' .. '\xff' -> true
    | _ -> false)

let target_char = table Char_class.is_target_char
let field_char = table Char_class.is_field_char
let space = table (function ' ' | '\t' -> true | _ -> false)
let digit = table (function '0' .. '9' -> true | _ -> false)

let hex =
  table (function '0' .. '9' | 'a' .. 'f' | 'A' .. 'F' -> true | _ -> false)

external bytes_set64 : bytes -> int -> int64 -> unit = "%caml_bytes_set64u"
external bytes_set32 : bytes -> int -> int32 -> unit = "%caml_bytes_set32u"

(* Each load and store below stays inside [off, off + len) of [bs] and [0, len)
   of [b]: the words that end the copy overlap the ones before them. *)
let[@inline] substring bs ~off ~len =
  if len < 0 || off < 0 || Bigstring.length bs - off < len
  then invalid_arg "Parse.substring";
  let b = Bytes.create len in
  if len >= 8 && len <= 64
  then (
    let i = ref 0 in
    while !i + 8 < len do
      bytes_set64 b !i (Bigstring.unsafe_get_int64_ne bs (off + !i));
      i := !i + 8
    done;
    bytes_set64 b (len - 8) (Bigstring.unsafe_get_int64_ne bs (off + len - 8)))
  else if len >= 4 && len < 8
  then (
    bytes_set32 b 0 (Bigstring.unsafe_get_int32_ne bs off);
    bytes_set32 b (len - 4) (Bigstring.unsafe_get_int32_ne bs (off + len - 4)))
  else if len > 64
  then Bigstring.unsafe_blit_to_bytes bs ~src_off:off b ~dst_off:0 ~len
  else
    for i = 0 to len - 1 do
      Bytes.unsafe_set b i (Bigstring.unsafe_get bs (off + i))
    done;
  Bytes.unsafe_to_string b

(* Past [stop] every byte reads as NUL, which no rule accepts. *)
let[@inline] get bs stop i =
  if i < stop then Bigstring.unsafe_get bs i else '\000'

let rec skip_tail table bs stop i =
  if i < stop && is table (Bigstring.unsafe_get bs i)
  then (skip_tail [@tailcall]) table bs stop (i + 1)
  else i

let rec skip table bs stop i =
  if i + 4 > stop
  then skip_tail table bs stop i
  else if not (is table (Bigstring.unsafe_get bs i))
  then i
  else if not (is table (Bigstring.unsafe_get bs (i + 1)))
  then i + 1
  else if not (is table (Bigstring.unsafe_get bs (i + 2)))
  then i + 2
  else if not (is table (Bigstring.unsafe_get bs (i + 3)))
  then i + 3
  else (skip [@tailcall]) table bs stop (i + 4)

let[@inline] zero_bytes x =
  Int64.logand
    (Int64.logand (Int64.sub x 0x0101010101010101L) (Int64.lognot x))
    0x8080808080808080L

(* Index of the lowest byte whose high bit is set in [m]. *)
let[@inline] first_mark m =
  let low = Int64.shift_right_logical (Int64.logand m (Int64.neg m)) 7 in
  Int64.to_int
    (Int64.shift_right_logical (Int64.mul low 0x0001020304050607L) 56)

(* field-char: HTAB, SP to 0x7e, 0x80 to 0xff. *)
external skip_field :
   Bigstring.t
  -> (int[@untagged])
  -> (int[@untagged])
  -> (int[@untagged])
  = "ache_field_end_byte" "ache_field_end"
[@@noalloc]

(* A line that stops inside a run of one class of bytes stays an unfinished
   valid line when more bytes of that class follow. [o.run] names that class (an
   index into [runs]), or is 0 when the line did not stop inside a run.
   [run_escape] is a quoted-string that stops after its backslash. *)
let runs =
  [| ""; tchar; target_char; field_char; space; digit; hex; qdtext; "" |]

let run_tchar = 1
let run_target = 2
let run_field = 3
let run_space = 4
let run_digit = 5
let run_hex = 6
let run_qdtext = 7
let run_escape = 8

let[@inline] skip_run o run bs stop i =
  let j = skip (Array.unsafe_get runs run) bs stop i in
  if j >= stop then o.run <- run;
  j

let[@inline] skip_field_run o bs stop i =
  let j = skip_field bs i stop in
  if j >= stop then o.run <- run_field;
  j

let rec skip_zeros bs stop i =
  if i < stop && Bigstring.unsafe_get bs i = '0'
  then (skip_zeros [@tailcall]) bs stop (i + 1)
  else i

let fail o message =
  o.error <- message;
  invalid

let fail_at ~eof o (stop : int) p message =
  if p >= stop && not eof then partial else fail o message

let unexpected ~eof o bs stop p where =
  if p < stop
  then fail o (Printf.sprintf "unexpected %C in %s" (Bigstring.get bs p) where)
  else if eof
  then fail o "unexpected end of input"
  else partial

let[@inline] end_line ~eof o bs stop p where =
  if get bs stop p <> '\r'
  then unexpected ~eof o bs stop p where
  else if get bs stop (p + 1) <> '\n'
  then unexpected ~eof o bs stop (p + 1) where
  else p + 2

let rec http_slash ~eof o bs stop p i where =
  if i = 5
  then p + 5
  else if get bs stop (p + i) <> String.unsafe_get "HTTP/" i
  then unexpected ~eof o bs stop (p + i) where
  else http_slash ~eof o bs stop p (i + 1) where

let http = if Sys.big_endian then 0x48545450l else 0x50545448l
let http_1_1 = Bytes.get_int64_ne (Bytes.of_string "HTTP/1.1") 0

let version ~eof o bs stop p where =
  if p + 8 <= stop && Int64.equal (Bigstring.unsafe_get_int64_ne bs p) http_1_1
  then (
    if o.version != Version.v1_1 then o.version <- Version.v1_1;
    p + 8)
  else
    let p =
      if
        p + 5 <= stop
        && Int32.equal (Bigstring.unsafe_get_int32_ne bs p) http
        && Bigstring.unsafe_get bs (p + 4) = '/'
      then p + 5
      else http_slash ~eof o bs stop p 0 where
    in
    if p < 0
    then p
    else
      let major = get bs stop p
      and minor = get bs stop (p + 2) in
      if not (is digit major)
      then unexpected ~eof o bs stop p where
      else if get bs stop (p + 1) <> '.'
      then unexpected ~eof o bs stop (p + 1) where
      else if not (is digit minor)
      then unexpected ~eof o bs stop (p + 2) where
      else
        let v =
          match major, minor with
          | '1', '1' -> Version.v1_1
          | '1', '0' -> Version.v1_0
          | _ ->
            { Version.major = Char.code major - 48
            ; minor = Char.code minor - 48
            }
        in
        if o.version != v then o.version <- v;
        p + 3

let rec same bs off s i =
  i = String.length s
  || (Bigstring.unsafe_get bs (off + i) = String.unsafe_get s i
     && (same [@tailcall]) bs off s (i + 1))

external string_get64 : string -> int -> int64 = "%caml_string_get64u"
external string_get32 : string -> int -> int32 = "%caml_string_get32u"

let rec same_words bs off s i last =
  if i >= last
  then
    Int64.equal
      (Bigstring.unsafe_get_int64_ne bs (off + last))
      (string_get64 s last)
  else
    Int64.equal (Bigstring.unsafe_get_int64_ne bs (off + i)) (string_get64 s i)
    && (same_words [@tailcall]) bs off s (i + 8) last

(* Whether the bytes at [off] are [s], exactly. *)
let same_at bs off s =
  let len = String.length s in
  if len >= 8
  then same_words bs off s 0 (len - 8)
  else if len >= 4
  then
    Int32.equal (Bigstring.unsafe_get_int32_ne bs off) (string_get32 s 0)
    && Int32.equal
         (Bigstring.unsafe_get_int32_ne bs (off + len - 4))
         (string_get32 s (len - 4))
  else same bs off s 0

(* The bytes at [off] are a method of [len] bytes followed by SP, so the
   compared strings, SP included, stay inside the request-line. *)
let meth bs off len =
  if len = 3 && same_at bs off "GET "
  then `GET
  else if len = 4 && same_at bs off "POST "
  then `POST
  else if len = 4 && same_at bs off "HEAD "
  then `HEAD
  else if len = 3 && same_at bs off "PUT "
  then `PUT
  else if len = 6 && same_at bs off "DELETE "
  then `DELETE
  else if len = 7 && same_at bs off "CONNECT "
  then `CONNECT
  else if len = 7 && same_at bs off "OPTIONS "
  then `OPTIONS
  else if len = 5 && same_at bs off "TRACE "
  then `TRACE
  else Method.of_string (substring bs ~off ~len)

let request_line ~eof o bs off stop =
  let where = "request-line" in
  let meth_end = skip_run o run_tchar bs stop off in
  if meth_end = off || get bs stop meth_end <> ' '
  then unexpected ~eof o bs stop meth_end where
  else
    let target_end = skip_run o run_target bs stop (meth_end + 1) in
    if target_end = meth_end + 1 || get bs stop target_end <> ' '
    then unexpected ~eof o bs stop target_end where
    else
      let p = version ~eof o bs stop (target_end + 1) where in
      let p = if p < 0 then p else end_line ~eof o bs stop p where in
      if p >= 0
      then (
        (let m = meth bs off (meth_end - off) in
         if o.meth != m then o.meth <- m);
        o.text <-
          substring bs ~off:(meth_end + 1) ~len:(target_end - meth_end - 1));
      p

let digit_at bs i = Char.code (Bigstring.unsafe_get bs i) - 48

let status_line ~eof o bs off stop =
  let where = "status-line" in
  let p = version ~eof o bs stop off where in
  if p < 0
  then p
  else if o.version.major <> 1
  then
    fail
      o
      (Printf.sprintf
         "unsupported HTTP-version: %d.%d"
         o.version.major
         o.version.minor)
  else if get bs stop p <> ' '
  then unexpected ~eof o bs stop p where
  else
    let code_end = skip_run o run_digit bs stop (p + 1) in
    let n = code_end - p - 1 in
    if n = 0
    then fail_at ~eof o stop code_end "status-code empty"
    else if n <> 3 || Bigstring.unsafe_get bs (p + 1) = '0'
    then
      fail_at
        ~eof
        o
        stop
        code_end
        (Printf.sprintf
           (if n > 3
            then "status-code too long: %S"
            else "invalid status-code: %S")
           (substring bs ~off:(p + 1) ~len:n))
    else if get bs stop code_end = '\r' && code_end + 1 >= stop && not eof
    then partial
    else if
      get bs stop code_end <> ' '
      && not (get bs stop code_end = '\r' && get bs stop (code_end + 1) = '\n')
    then unexpected ~eof o bs stop code_end where
    else
      (* A status-line without the SP before an empty reason, as llhttp
         accepts. *)
      let reason_start =
        if get bs stop code_end = ' ' then code_end + 1 else code_end
      in
      let reason_end = skip_field_run o bs stop reason_start in
      let q = end_line ~eof o bs stop reason_end where in
      if q >= 0
      then (
        o.status <-
          Status.of_code
            ((100 * digit_at bs (p + 1))
            + (10 * digit_at bs (p + 2))
            + digit_at bs (p + 3));
        o.text <- substring bs ~off:reason_start ~len:(reason_end - reason_start));
      q

let rec trim_end bs off i =
  if i > off && is space (Bigstring.unsafe_get bs (i - 1))
  then (trim_end [@tailcall]) bs off (i - 1)
  else i

(* Field names that most requests and responses carry, as clients spell them. A
   name received in exactly this spelling is this shared string, so parsing it
   neither scans it byte by byte nor allocates. *)
let common_names =
  [ "Accept"
  ; "Accept-Charset"
  ; "Accept-Encoding"
  ; "Accept-Language"
  ; "Accept-Ranges"
  ; "Access-Control-Request-Headers"
  ; "Access-Control-Request-Method"
  ; "Age"
  ; "Authorization"
  ; "Cache-Control"
  ; "Connection"
  ; "Content-Encoding"
  ; "Content-Length"
  ; "Content-Type"
  ; "Cookie"
  ; "Date"
  ; "DNT"
  ; "ETag"
  ; "Expect"
  ; "Expires"
  ; "Forwarded"
  ; "Host"
  ; "If-Match"
  ; "If-Modified-Since"
  ; "If-None-Match"
  ; "If-Range"
  ; "Keep-Alive"
  ; "Last-Modified"
  ; "Location"
  ; "Origin"
  ; "Pragma"
  ; "Priority"
  ; "Range"
  ; "Referer"
  ; "Sec-Ch-Ua"
  ; "Sec-Ch-Ua-Mobile"
  ; "Sec-Ch-Ua-Platform"
  ; "Sec-Fetch-Dest"
  ; "Sec-Fetch-Mode"
  ; "Sec-Fetch-Site"
  ; "Sec-Fetch-User"
  ; "Sec-WebSocket-Extensions"
  ; "Sec-WebSocket-Key"
  ; "Sec-WebSocket-Protocol"
  ; "Sec-WebSocket-Version"
  ; "Server"
  ; "Set-Cookie"
  ; "TE"
  ; "Trailer"
  ; "Transfer-Encoding"
  ; "Upgrade"
  ; "Upgrade-Insecure-Requests"
  ; "User-Agent"
  ; "Vary"
  ; "Via"
  ; "X-Forwarded-For"
  ; "X-Forwarded-Host"
  ; "X-Forwarded-Proto"
  ; "X-Real-IP"
  ; "X-Request-ID"
  ; "X-Requested-With"
  ]

let[@inline] name_key len first middle last =
  ((len * 31) + (first * 7) + (middle * 3) + last) land 511

(* The common names by [name_key]. *)
let common_table =
  let table = Array.make 512 [||] in
  let add name =
    let len = String.length name in
    let code i = Char.code name.[i] in
    let key = name_key len (code 0) (code (len / 2)) (code (len - 1)) in
    table.(key) <- Array.append table.(key) [| name |]
  in
  List.iter
    (fun name ->
       add name;
       add (String.lowercase_ascii name))
    common_names;
  table

let colons = 0x3a3a3a3a3a3a3a3aL

(* The offset of the first ':' in the 32 bytes from [off], or -1 when there is
   none or the words to load reach past [stop]. *)
let rec colon_from bs off stop i =
  if Sys.big_endian || i >= 32 || off + i + 8 > stop
  then -1
  else
    let m =
      zero_bytes
        (Int64.logxor (Bigstring.unsafe_get_int64_ne bs (off + i)) colons)
    in
    if Int64.equal m 0L
    then colon_from bs off stop (i + 8)
    else i + first_mark m

let rec find_name bs off len names i =
  if i = Array.length names
  then ""
  else
    let name = Array.unsafe_get names i in
    if String.length name = len && same_at bs off name
    then name
    else find_name bs off len names (i + 1)

(* The common name that is followed by ':' at [off], or "". *)
let common_name bs off stop =
  let len = colon_from bs off stop 0 in
  if len <= 0
  then ""
  else
    let key =
      name_key
        len
        (Char.code (Bigstring.unsafe_get bs off))
        (Char.code (Bigstring.unsafe_get bs (off + (len / 2))))
        (Char.code (Bigstring.unsafe_get bs (off + len - 1)))
    in
    find_name bs off len (Array.unsafe_get common_table key) 0

(* RFC 9112 §5.2: a recipient of a response replaces each obs-fold with SP. *)
let field_line ~eof ~obs_fold o bs off stop =
  let where = "field line" in
  let fold =
    obs_fold
    && (match o.fields with [] -> false | _ :: _ -> true)
    && is space (get bs stop off)
  in
  let common = if fold then "" else common_name bs off stop in
  let name_end =
    if fold
    then off
    else if String.length common > 0
    then off + String.length common
    else skip_run o run_tchar bs stop off
  in
  if (not fold) && (name_end = off || get bs stop name_end <> ':')
  then unexpected ~eof o bs stop name_end where
  else
    let start =
      skip_run o run_space bs stop (if fold then off else name_end + 1)
    in
    let value_end = skip_field_run o bs stop start in
    let p = end_line ~eof o bs stop value_end where in
    (if p >= 0
     then
       let value =
         substring bs ~off:start ~len:(trim_end bs start value_end - start)
       in
       if fold
       then o.folds <- value :: o.folds
       else (
         close_fold o;
         let name =
           if String.length common > 0
           then common
           else substring bs ~off ~len:(name_end - off)
         in
         o.fields <- (name, value) :: o.fields));
    p

let rec fields ~eof ~obs_fold o bs p stop where =
  if get bs stop p = '\r'
  then end_line ~eof o bs stop p where
  else
    let p = field_line ~eof ~obs_fold o bs p stop in
    if p < 0 then p else (fields [@tailcall]) ~eof ~obs_fold o bs p stop where

let rec quoted_string ~eof o bs stop p where =
  let p = skip_run o run_qdtext bs stop p in
  match get bs stop p with
  | '"' -> p + 1
  | '\\' ->
    if is quoted_pair_char (get bs stop (p + 1))
    then (quoted_string [@tailcall]) ~eof o bs stop (p + 2) where
    else (
      if p + 1 >= stop then o.run <- run_escape;
      unexpected ~eof o bs stop (p + 1) where)
  | _ -> unexpected ~eof o bs stop p where

(* The run that [run] becomes after the bytes from [i] to [stop], or 0 when one
   of them ends it. *)
let rec continue_run run bs i stop =
  if run = 0 || i >= stop
  then run
  else if run = run_escape
  then
    if is quoted_pair_char (Bigstring.unsafe_get bs i)
    then (continue_run [@tailcall]) run_qdtext bs (i + 1) stop
    else 0
  else
    let j = skip (Array.unsafe_get runs run) bs stop i in
    if j >= stop
    then run
    else if run = run_qdtext && Bigstring.unsafe_get bs j = '\\'
    then (continue_run [@tailcall]) run_escape bs (j + 1) stop
    else 0

(* RFC 9112 §7.1.1 chunk-ext *)
let rec chunk_ext ~eof o bs stop p where =
  (* More bytes leave the line before [p] as it is: parsing may resume here. *)
  if p < stop then o.resume <- p;
  match get bs stop p with
  | ' ' | '\t' | ';' ->
    let p = skip_run o run_space bs stop p in
    if get bs stop p <> ';'
    then unexpected ~eof o bs stop p where
    else
      let name = skip_run o run_space bs stop (p + 1) in
      let name_end = skip_run o run_tchar bs stop name in
      if name_end = name
      then unexpected ~eof o bs stop name where
      else (
        match get bs stop name_end with
        | ' ' | '\t' | '=' ->
          let p = skip_run o run_space bs stop name_end in
          if get bs stop p <> '='
          then unexpected ~eof o bs stop p where
          else
            let value = skip_run o run_space bs stop (p + 1) in
            if get bs stop value = '"'
            then
              let p = quoted_string ~eof o bs stop (value + 1) where in
              if p < 0
              then p
              else (chunk_ext [@tailcall]) ~eof o bs stop p where
            else
              let value_end = skip_run o run_tchar bs stop value in
              if value_end = value
              then unexpected ~eof o bs stop value where
              else (chunk_ext [@tailcall]) ~eof o bs stop value_end where
        | _ -> (chunk_ext [@tailcall]) ~eof o bs stop name_end where)
  | _ -> p

(* 15 hex digits keep the size below 2^60, so it fits an Int64 and an int. *)
let max_chunk_size_digits = 15

let hex_value c =
  match c with
  | '0' .. '9' -> Char.code c - 48
  | 'a' .. 'f' -> Char.code c - 87
  | _ -> Char.code c - 55

let rec hex_number bs acc i stop =
  if i = stop
  then acc
  else
    hex_number
      bs
      ((acc * 16) + hex_value (Bigstring.unsafe_get bs i))
      (i + 1)
      stop

let chunk_size_line ~eof o bs off stop =
  let where = "chunk-size line" in
  let digits = skip_zeros bs stop off in
  let digits_end = skip_run o run_hex bs stop digits in
  if digits_end = off
  then unexpected ~eof o bs stop off where
  else if digits_end - digits > max_chunk_size_digits
  then
    fail_at
      ~eof
      o
      stop
      digits_end
      (Printf.sprintf
         "chunk-size too long: %S"
         (substring bs ~off:digits ~len:(digits_end - digits)))
  else
    let p = chunk_ext ~eof o bs stop digits_end where in
    let p = if p < 0 then p else end_line ~eof o bs stop p where in
    if p >= 0 then o.remaining <- hex_number bs 0 digits digits_end;
    p

module Grammar = struct
  let run parse value where input =
    let len = String.length input in
    let bs = Bigstring.of_string input ~off:0 ~len in
    let o = out () in
    let p = parse o bs len in
    if p = len
    then Ok (value o)
    else if p >= 0
    then Error (Printf.sprintf "unexpected %C after %s" input.[p] where)
    else Error o.error

  let empty_line o bs stop p where =
    if get bs stop p = '\r' then end_line ~eof:true o bs stop p where else p

  (* RFC 9112 §2.2: ignore one empty line before the request-line. *)
  let request =
    run
      (fun o bs stop ->
         let p = empty_line o bs stop 0 "request-line" in
         let p = if p < 0 then p else request_line ~eof:true o bs p stop in
         if p < 0
         then p
         else fields ~eof:true ~obs_fold:false o bs p stop "header section")
      request_of
      "header section"

  (* RFC 9112 §2.2: empty lines before a response are discarded. *)
  let rec empty_lines o bs stop p =
    let q = empty_line o bs stop p "status-line" in
    if q > p then (empty_lines [@tailcall]) o bs stop q else q

  let response =
    run
      (fun o bs stop ->
         let p = empty_lines o bs stop 0 in
         let p = if p < 0 then p else status_line ~eof:true o bs p stop in
         if p < 0
         then p
         else fields ~eof:true ~obs_fold:true o bs p stop "header section")
      response_of
      "header section"

  let chunk_size =
    run
      (fun o bs stop -> chunk_size_line ~eof:true o bs 0 stop)
      (fun o -> Int64.of_int o.remaining)
      "chunk-size line"

  let trailers =
    run
      (fun o bs stop ->
         fields ~eof:true ~obs_fold:false o bs 0 stop "trailer section")
      (fun o -> Headers.of_rev_list o.fields)
      "trailer section"
end

module Reader = struct
  type request_error =
    [ `Invalid_request of Request.t * Request.error
    | `Parse of string
    | `Method_too_long
    | `Target_too_long
    | `Header_too_large
    ]

  type response_error =
    [ `Invalid_response_body_length of Response.t
    | `Parse of string
    | `Header_too_large
    | `Unsolicited_response
    ]

  type framing =
    | Fixed
    | Chunk_line
    | Chunk_data
    | Chunk_cr
    | Chunk_lf
    | Trailers
    | Close_delimited

  type ('head, 'error) state =
    | Done
    | Head
    | Head_done
    | Body of
        { reader : Body.Reader.t
        ; mutable framing : framing
        }
    | Fail of 'error
    | Cancelled_parse

  type stage =
    | Leading
    | Fields
    | Trailer
    | Chunk_size
    | Ended

  type response_cursor =
    { first : Response_descriptor.t
    ; length : int
    ; mutable pending : Response_descriptor.t Seq.node
    }

  type response_position =
    | Start
    | Matched
    | Traversing of response_cursor
    | Scanned
    | Snapshot of Response_descriptor.t Queue.t

  type ('head, 'error) t =
    { limit : int
    ; max_fields : int
    ; request : bool
    ; out : out
    ; on_head : ('head, 'error) t -> unit
    ; fail :
        [ `Parse of string
        | `Header_too_large
        | `Method_too_long
        | `Target_too_long
        ]
        -> 'error
    ; mutable state : ('head, 'error) state
    ; mutable response_cursor : response_position
    ; mutable failed_in : Body.Reader.t option
    ; mutable stage : stage
    ; mutable fed : int
    ; mutable fields : int
    ; mutable excess : int
    ; mutable buffer : Bigstring.t
    ; mutable buffered : int
    ; mutable window : bytes
    ; mutable paused : bool
    ; mutable closed : bool
    ; mutable wakeup : Optional_thunk.t
    ; mutable spare_body_buffer : Bigstring.t
    }

  type request = (Request.t, request_error) t
  type response = (Response.t, response_error) t

  let create ~max_header_size ~max_fields ~request ~on_head ~fail =
    { limit = max_header_size
    ; max_fields
    ; request
    ; out = out ()
    ; on_head
    ; fail
    ; state = Done
    ; response_cursor = Start
    ; failed_in = None
    ; stage = Ended
    ; fed = 0
    ; fields = 0
    ; excess = 0
    ; buffer = Bigstring.empty
    ; buffered = 0
    ; window = Bytes.empty
    ; paused = false
    ; closed = false
    ; wakeup = Optional_thunk.none
    ; spare_body_buffer = Bigstring.empty
    }

  let is_paused t = t.paused
  let is_closed t = t.closed
  let resume t = t.paused <- false
  let pause t = t.paused <- true

  let on_wakeup t k =
    if is_closed t
    then failwith "on_wakeup on closed reader"
    else if Optional_thunk.is_some t.wakeup
    then failwith "on_wakeup: only one callback can be registered at a time"
    else t.wakeup <- Optional_thunk.some k

  let wakeup t =
    let f = t.wakeup in
    if Optional_thunk.is_some f
    then (
      t.wakeup <- Optional_thunk.none;
      Optional_thunk.call_if_some f)

  let create_body t =
    let buffer = t.spare_body_buffer in
    t.spare_body_buffer <- Bigstring.empty;
    Body.Reader.create
      ~buffer
      ~release:(fun buffer -> t.spare_body_buffer <- buffer)
      ~when_ready_to_read:(Optional_thunk.some (fun () -> wakeup t))

  let chunk_line t =
    t.stage <- Chunk_size;
    Chunk_line

  (* On 64-bit OCaml a nonnegative int64 fits exactly in an unsigned int. A
     negative representation exceeds any buffer size or discard limit. *)
  let exceeds remaining limit = remaining < 0 || remaining > limit

  let fixed t n =
    t.out.remaining <- Int64.to_int n;
    Fixed

  (* RFC 9110 §7.8, §9.3.6: the connection may stop carrying HTTP/1.1 after the
     response to this request. *)
  let asks_to_upgrade (request : Request.t) =
    Headers.mem request.headers "upgrade"
    && Message.has_member
         (Headers.get_multi request.headers "connection")
         "upgrade"

  let may_switch_protocols (request : Request.t) =
    request.meth = `CONNECT || asks_to_upgrade request

  let request ~max_header_size ~max_header_fields handler =
    let on_head t =
      let o = t.out in
      let request = request_of o in
      o.fields <- [];
      t.paused <- may_switch_protocols request;
      match Request.received_body_length request with
      | Error error -> t.state <- Fail (`Invalid_request (request, error))
      | Ok (`Fixed 0L) ->
        handler request (Body.Reader.create_empty ());
        t.state <- Done
      | Ok ((`Fixed _ | `Chunked) as encoding) ->
        let body = create_body t in
        let framing =
          match encoding with `Fixed n -> fixed t n | `Chunked -> chunk_line t
        in
        t.state <- Body { reader = body; framing };
        handler request body
    in
    create
      ~max_header_size
      ~max_fields:max_header_fields
      ~request:true
      ~on_head
      ~fail:(fun e -> (e :> request_error))

  (* Recheck the last match: an interim response leaves it awaiting, and a final
     response may have made the connection non-persistent. *)
  let response_step (respd : Response_descriptor.t) =
    if respd.state = Awaiting_response
    then `Awaiting respd
    else if Response_descriptor.persistent_connection respd
    then `Skip
    else `Cancelled

  exception Found of [ `Awaiting of Response_descriptor.t | `Cancelled ]

  let check_response respd =
    match response_step respd with
    | `Skip -> ()
    | (`Awaiting _ | `Cancelled) as result -> raise_notrace (Found result)

  let scan_response queue =
    match Queue.iter check_response queue with
    | () -> `Unsolicited
    | exception Found result ->
      (result
        :> [ `Awaiting of Response_descriptor.t | `Cancelled | `Unsolicited ])

  let rec awaiting cursor =
    match cursor.pending with
    | Seq.Nil -> `Unsolicited
    | Seq.Cons (respd, rest) ->
      (match response_step respd with
      | `Skip ->
        cursor.pending <- rest ();
        awaiting cursor
      | (`Awaiting _ | `Cancelled) as result -> result)

  (* A refill invalidates Queue.to_seq. Save only the written prefix so
     subsequent appends cannot invalidate the replacement traversal. *)
  let written_prefix queue =
    let written = Queue.create () in
    let save (respd : Response_descriptor.t) =
      if respd.state = Uninitialized then raise_notrace Exit;
      Queue.push respd written
    in
    (try Queue.iter save queue with Exit -> ());
    written

  let rec awaiting_snapshot queue written =
    if Queue.is_empty written
    then scan_response queue
    else
      match response_step (Queue.peek written) with
      | `Skip ->
        Queue.drop written;
        (awaiting_snapshot [@tailcall]) queue written
      | (`Awaiting _ | `Cancelled) as result -> result

  let next_response t ~fifo queue =
    if Queue.is_empty queue
    then `Unsolicited
    else
      let first = Queue.peek queue in
      let length = Queue.length queue in
      match t.response_cursor with
      | Traversing c when c.first == first && c.length = length -> awaiting c
      | Snapshot written -> awaiting_snapshot queue written
      | _ when first.state = Awaiting_response ->
        if fifo then t.response_cursor <- Matched;
        `Awaiting first
      | Matched ->
        let c = { first; length; pending = Queue.to_seq queue () } in
        t.response_cursor <- Traversing c;
        awaiting c
      | Scanned ->
        let written = written_prefix queue in
        t.response_cursor <- Snapshot written;
        awaiting_snapshot queue written
      | _ ->
        if fifo then t.response_cursor <- Scanned;
        scan_response queue

  let make_response ~fifo ~max_header_size request_queue =
    let on_head t =
      let response = response_of t.out in
      t.out.fields <- [];
      match next_response t ~fifo request_queue with
      | `Unsolicited -> t.state <- Fail `Unsolicited_response
      | `Cancelled -> t.state <- Cancelled_parse
      | `Awaiting respd ->
        let request = Response_descriptor.request respd in
        if response.Response.status = `Switching_protocols
        then
          if asks_to_upgrade request
          then
            Response_descriptor.handle_response
              respd
              response
              (Body.Reader.create_empty ())
          else
            t.state <-
              Fail
                (`Parse "101 to a request without Upgrade and upgrade option")
        else if request.meth = `CONNECT && Status.is_successful response.status
        then Response_descriptor.handle_response respd response (create_body t)
        else (
          match Response.body_length ~request_method:request.meth response with
          | `No_body when Status.is_informational response.status ->
            t.state <- Done
          | `Error `Bad_gateway -> assert false
          | `Error `Internal_server_error ->
            t.state <- Fail (`Invalid_response_body_length response)
          | `Close_delimited when Response.has_empty_transfer_encoding response
            ->
            t.state <- Fail (`Parse "empty transfer-encoding")
          | `No_body | `Fixed 0L ->
            Response_descriptor.handle_response
              respd
              response
              (Body.Reader.create_empty ());
            t.state <- Done
          | (`Fixed _ | `Chunked | `Close_delimited) as encoding ->
            let body = create_body t in
            let framing =
              match encoding with
              | `Fixed n -> fixed t n
              | `Chunked -> chunk_line t
              | `Close_delimited -> Close_delimited
            in
            t.state <- Body { reader = body; framing };
            Response_descriptor.handle_response respd response body)
    in
    create
      ~max_header_size
      ~max_fields:max_int
      ~request:false
      ~on_head
      ~fail:(function
      | (`Parse _ | `Header_too_large) as e -> e
      | `Method_too_long | `Target_too_long -> `Header_too_large)

  (* Only the client owns its queue exclusively. A caller of the standalone
     reader can replace the tail while preserving the head and length. *)
  let response = make_response ~fifo:false
  let client_response = make_response ~fifo:true
  let too_many_fields = -3

  let error t q =
    if q = too_many_fields then `Header_too_large else `Parse t.out.error

  let line t bs p stop =
    let o = t.out in
    o.run <- 0;
    o.resume <- p;
    match t.stage with
    (* RFC 9112 §2.2: empty lines before the start line are skipped, any number
       of them, counted against the head limit (decision 0017). *)
    | Leading when get bs stop p = '\r' ->
      let where = if t.request then "request-line" else "status-line" in
      end_line ~eof:false o bs stop p where
    | Leading ->
      let q =
        if t.request
        then request_line ~eof:false o bs p stop
        else status_line ~eof:false o bs p stop
      in
      if q >= 0
      then (
        t.stage <- Fields;
        t.fields <- 0);
      q
    | (Fields | Trailer) when get bs stop p = '\r' ->
      let where =
        if t.stage = Fields then "header section" else "trailer section"
      in
      let q = end_line ~eof:false o bs stop p where in
      if q >= 0 then t.stage <- Ended;
      q
    | Fields ->
      let q = field_line ~eof:false ~obs_fold:(not t.request) o bs p stop in
      if q >= 0
      then (
        t.fields <- t.fields + 1;
        if t.fields > t.max_fields then too_many_fields else q)
      else q
    | Trailer -> field_line ~eof:false ~obs_fold:false o bs p stop
    | Chunk_size ->
      let q = chunk_size_line ~eof:false o bs p stop in
      if q >= 0 then t.stage <- Ended;
      q
    | Ended -> p

  let rec lines t bs p stop =
    match t.stage with
    | Ended -> p
    | _ ->
      let q = line t bs p stop in
      if q = partial
      then p
      else if q < 0
      then q
      else (lines [@tailcall]) t bs q stop

  module Batch = struct
    let token = Parseff.Charset.of_predicate (is tchar)
    let target = Parseff.Charset.of_predicate Char_class.is_target_char
    let value = Parseff.Charset.of_predicate Char_class.is_field_char
    let single = Array.init 256 (fun i -> String.make 1 (Char.chr i))
    let suffix = " HTTP/1.1\r\n"

    let field bs name first len =
      if len = 10 && name = "Connection" && same_at bs first "keep-alive"
      then "Connection", "keep-alive"
      else if len = 5 && name = "Connection" && same_at bs first "close"
      then "Connection", "close"
      else
        let text =
          match len with
          | 0 -> ""
          | 1 -> single.(Char.code (Bigstring.unsafe_get bs first))
          | _ -> substring bs ~off:first ~len
        in
        name, text

    (* Commit only complete lines. The incremental reader owns the unfinished
       line, including errors, so a split never changes where we reject it. *)
    let rec fields t bs off stop p =
      let s = t.window in
      if p + 2 > stop
      then p
      else if Bytes.get_uint16_le s p = 0x0a0d
      then (
        t.stage <- Ended;
        p + 2)
      else if t.fields >= t.max_fields
      then p
      else
        let start = off + p in
        let common = common_name bs start (off + stop) in
        let colon =
          if common <> ""
          then p + String.length common
          else skip tchar bs (off + stop) start - off
        in
        if colon = p || Bytes.get s colon <> ':'
        then p
        else
          let first = skip space bs (off + stop) (off + colon + 1) in
          Parseff.advance_to (first - off);
          Parseff.skip_while_in value;
          let last = Parseff.position () in
          if last + 2 > stop || Bytes.get_uint16_le s last <> 0x0a0d
          then p
          else
            let key =
              if common <> ""
              then common
              else if colon = p + 1
              then single.(Bytes.get_uint8 s p)
              else substring bs ~off:start ~len:(colon - p)
            in
            let len = trim_end bs first (off + last) - first in
            t.out.fields <- field bs key first len :: t.out.fields;
            t.fields <- t.fields + 1;
            fields t bs off stop (last + 2)

    let head t bs off stop () =
      if t.stage = Fields
      then fields t bs off stop 0
      else (
        Parseff.skip_while_in token;
        let n = Parseff.position () in
        if n = 0 || Bytes.get t.window n <> ' '
        then 0
        else (
          Parseff.advance_to (n + 1);
          Parseff.skip_while_in target;
          let p = Parseff.position () in
          if
            p = n + 1
            || p + String.length suffix > stop
            || not (same_at bs (off + p) suffix)
          then 0
          else (
            t.out.meth <- meth bs off n;
            t.out.text <- substring bs ~off:(off + n + 1) ~len:(p - n - 1);
            t.out.version <- Version.v1_1;
            t.stage <- Fields;
            t.fields <- 0;
            fields t bs off stop (p + String.length suffix))))

    (* Avoid copying the body or repeatedly copying a pipeline suffix. *)
    let rec boundary bs p stop =
      let nl = Bigstring.memchr bs ~off:p ~len:(stop - p) '\n' in
      if nl < 0 || nl + 3 >= stop
      then stop
      else if same_at bs (nl + 1) "\r\n"
      then nl + 3
      else boundary bs (nl + 1) stop

    let read t bs off len =
      let n =
        if len <= 512 && same_at bs (off + len - 4) "\r\n\r\n"
        then len
        else boundary bs off (off + min len 8192) - off
      in
      if n < 128
      then 0
      else (
        if Bytes.length t.window <= n
        then
          t.window <-
            Bytes.create (min 8193 (max (n + 1) (2 * Bytes.length t.window)));
        let s = t.window in
        Bigstring.unsafe_blit_to_bytes bs ~src_off:off s ~dst_off:0 ~len:n;
        (* NUL ends every scan, even when the preceding read was longer. *)
        Bytes.set s n '\000';
        let result =
          Parseff.parse
            ~consume:`Partial
            (Bytes.unsafe_to_string s)
            (head t bs off n)
        in
        Bytes.fill s 0 n '\000';
        match result with Ok consumed -> consumed | Error _ -> assert false)
  end

  let save t bs off len =
    let size = t.buffered + len in
    if size > Bigstring.length t.buffer
    then (
      let buffer =
        Bigstring.create (Int.max 256 (Int.max size (2 * t.buffered)))
      in
      Bigstring.blit t.buffer ~src_off:0 buffer ~dst_off:0 ~len:t.buffered;
      t.buffer <- buffer);
    Bigstring.blit bs ~src_off:off t.buffer ~dst_off:t.buffered ~len;
    t.buffered <- size

  let drop t =
    t.fed <- 0;
    t.buffered <- 0;
    if Bigstring.length t.buffer > 4096 then t.buffer <- Bigstring.empty

  let finish t body =
    Body.Reader.close body;
    t.state <- Done

  let failed t error =
    t.buffer <- Bigstring.empty;
    (match t.state with Body b -> t.failed_in <- Some b.reader | _ -> ());
    t.state <- Fail (t.fail error)

  (* Go's budget (net/http/internal/chunked.go): each chunk line adds its bytes,
     and takes back 16 plus twice the chunk's data. *)
  let max_chunk_overhead = 16 * 1024

  let ended t ~line =
    drop t;
    match t.state with
    | Head ->
      t.state <- Head_done;
      t.on_head t
    | Body ({ framing = Chunk_line; _ } as b) ->
      let size = t.out.remaining in
      t.excess <- Int.max 0 (t.excess + line - 16 - (2 * size));
      if t.excess > max_chunk_overhead
      then failed t (`Parse "chunked encoding contains too much non-data")
      else if size = 0
      then (
        t.stage <- Trailer;
        b.framing <- Trailers)
      else b.framing <- Chunk_data
    | Body { reader = body; framing = Trailers } ->
      (match t.out.fields with
      | [] -> ()
      | fields ->
        t.out.fields <- [];
        Body.Reader.set_trailers
          body
          (Headers.of_rev_list
             (List.filter
                (fun (name, _) -> not (Message.is_forbidden_trailer name))
                fields)));
      finish t body
    | Done | Head_done | Body _ | Fail _ | Cancelled_parse -> ()

  let too_large t =
    match t.stage with
    | Leading when t.request ->
      let meth_end = skip tchar t.buffer t.buffered 0 in
      if meth_end = 0 && t.fed > 0
      then (* Empty lines filled the head (decision 0017). *)
        `Header_too_large
      else if get t.buffer t.buffered meth_end = ' '
      then `Target_too_long
      else `Method_too_long
    | _ -> `Header_too_large

  let pending t ~take more =
    t.fed <- t.fed + take;
    if t.fed < t.limit && more = Incomplete
    then take
    else
      let q = line t t.buffer 0 t.buffered in
      failed
        t
        (if q <> partial
         then error t q
         else if t.fed >= t.limit
         then too_large t
         else `Parse "unexpected end of input");
      take

  let unfinished t bs ~off ~take more p =
    save t bs p (off + take - p);
    t.out.resume <- t.out.resume - p;
    pending t ~take more

  (* Parses the buffered line again, from the last point where its parse can
     resume, so that a line split over many reads is parsed in linear time. *)
  let reparse t =
    let o = t.out in
    match t.stage with
    | Chunk_size when o.resume > 0 ->
      let where = "chunk-size line" in
      o.run <- 0;
      let p = chunk_ext ~eof:false o t.buffer t.buffered o.resume where in
      if p < 0 then p else end_line ~eof:false o t.buffer t.buffered p where
    | _ -> line t t.buffer 0 t.buffered

  let parse_lines t bs ~off ~take more p =
    let p =
      if
        t.request
        && (t.stage = Leading || t.stage = Fields)
        && off + take - p >= 128
      then p + Batch.read t bs p (off + take - p)
      else p
    in
    let q = lines t bs p (off + take) in
    if q < 0
    then (
      let n =
        match t.stage with
        | Chunk_size when t.fed = 0 ->
          let nl = Bigstring.memchr bs ~off ~len:take '\n' in
          if nl < 0 then take else nl + 1 - off
        | _ -> take
      in
      failed t (error t q);
      n)
    else
      match t.stage with
      | Ended ->
        ended t ~line:(t.fed + q - off);
        q - off
      | _ -> unfinished t bs ~off ~take more q

  let section t bs ~off ~len more =
    if off < 0 || len < 0 || off > Bigstring.length bs - len
    then invalid_arg "Ache: read range outside the buffer";
    let take = Int.min len (t.limit - t.fed) in
    if t.buffered = 0
    then parse_lines t bs ~off ~take more off
    else
      let nl = Bigstring.memchr bs ~off ~len:take '\n' in
      if nl < 0
      then (
        (* The buffered line is valid so far. Bytes that continue the run it
           stopped in keep it so; other bytes are checked with the whole line,
           so that a bad byte is found when it arrives. *)
        let run = continue_run t.out.run bs off (off + take) in
        save t bs off take;
        let q =
          if take = 0
          then partial
          else if run > 0
          then (
            t.out.run <- run;
            partial)
          else reparse t
        in
        if q <> partial
        then (
          failed t (error t q);
          take)
        else pending t ~take more)
      else (
        save t bs off (nl + 1 - off);
        let q = line t t.buffer 0 t.buffered in
        if q < 0
        then (
          failed t (error t q);
          take)
        else (
          t.buffered <- 0;
          parse_lines t bs ~off ~take more (nl + 1)))

  let take_body_input t body ~len =
    match t.state with
    | Body { reader; framing }
      when reader == body && Body.Reader.can_deliver body ->
      (match framing with
      | Close_delimited -> true
      | (Fixed | Chunk_data) when exceeds t.out.remaining len ->
        t.out.remaining <- t.out.remaining - len;
        true
      | Fixed | Chunk_data | Chunk_cr | Chunk_lf | Chunk_line | Trailers ->
        false)
    | _ -> false

  let step t bs ~off ~len more =
    match t.state with
    | Fail _ | Head_done -> 0
    | Cancelled_parse -> len
    | Done when len = 0 || t.paused -> 0
    | Done ->
      t.state <- Head;
      t.stage <- Leading;
      t.excess <- 0;
      section t bs ~off ~len more
    | (Head | Body _) when len = 0 && more = Incomplete -> 0
    | Head | Body { framing = Chunk_line | Trailers; _ } ->
      section t bs ~off ~len more
    | Body { reader; framing = Close_delimited } ->
      if len > 0 then Body.Reader.write reader bs ~off ~len;
      (match more with Complete -> finish t reader | Incomplete -> ());
      len
    | Body { framing; _ } when len = 0 ->
      failed
        t
        (`Parse
            (match framing with
            | Fixed -> "expected more from fixed body"
            | _ -> "expected more from body chunk"));
      0
    | Body ({ framing = Fixed | Chunk_data; _ } as b) ->
      let remaining = t.out.remaining in
      let n = if exceeds remaining len then len else remaining in
      if b.framing = Fixed && n = remaining
      then (
        t.out.remaining <- 0;
        Body.Reader.close_with_input b.reader bs ~off ~len:n;
        t.state <- Done)
      else (
        Body.Reader.write b.reader bs ~off ~len:n;
        t.out.remaining <- remaining - n;
        if t.out.remaining = 0 then b.framing <- Chunk_cr);
      n
    | Body ({ framing = Chunk_cr | Chunk_lf; _ } as b) ->
      let cr = b.framing = Chunk_cr in
      if Bigstring.get bs off <> if cr then '\r' else '\n'
      then (
        failed t (`Parse "expected CRLF after chunk data");
        0)
      else (
        b.framing <- (if cr then Chunk_lf else chunk_line t);
        1)

  let in_message = function
    | Head | Body _ -> true
    | Done | Head_done | Fail _ | Cancelled_parse -> false

  let rec read_loop t bs ~off ~len more consumed =
    let previous = t.state in
    let n = step t bs ~off ~len more in
    let consumed = consumed + n in
    let len = len - n in
    if
      (n > 0 || t.state != previous)
      && (len > 0 || (more = Complete && in_message t.state))
    then (read_loop [@tailcall]) t bs ~off:(off + n) ~len more consumed
    else consumed

  let reset_response_cursor t = t.response_cursor <- Start

  let read_with_more t bs ~off ~len more =
    let consumed =
      try read_loop t bs ~off ~len more 0 with
      | exn ->
        reset_response_cursor t;
        raise exn
    in
    (* A partial read keeps completed requests queued. Preserve Scanned too, so
       a refill after each head cannot force a fresh scan of that prefix. *)
    (match t.state with
    | (Head | Body _) when more = Incomplete -> ()
    | _ -> reset_response_cursor t);
    (match more with Complete -> t.closed <- true | Incomplete -> ());
    consumed

  let force_close t =
    t.closed <- true;
    reset_response_cursor t;
    match t.state with
    | (Head | Body { framing = Chunk_line | Trailers; _ }) when t.fed > 0 ->
      t.state <- Cancelled_parse;
      t.buffer <- Bigstring.empty
    | Done | Head | Head_done | Body _ | Fail _ | Cancelled_parse -> ()

  let fixed_body_exceeds t body limit =
    match t.state with
    | Body { reader; framing = Fixed } when reader == body ->
      exceeds t.out.remaining limit
    | Done | Head | Head_done | Body _ | Fail _ | Cancelled_parse -> false

  let expected_body_bytes t =
    match t.state with
    | Body { framing = Fixed | Chunk_data; _ } ->
      let remaining = t.out.remaining in
      if remaining < 0 then max_int else remaining
    | Body { framing = Close_delimited; _ } -> max_int
    | Body { framing = Chunk_line | Chunk_cr | Chunk_lf | Trailers; _ }
    | Done | Head | Head_done | Fail _ | Cancelled_parse ->
      0

  let in_body t body =
    match t.state with
    | Body b -> b.reader == body
    | Fail _ -> (match t.failed_in with Some b -> b == body | None -> false)
    | Done | Head | Head_done | Cancelled_parse -> false

  let between_messages t =
    match t.state with
    | Done -> true
    | Head | Head_done | Body _ | Fail _ | Cancelled_parse -> false

  let has_failed t =
    match t.state with
    | Fail _ -> true
    | Done | Head | Head_done | Body _ | Cancelled_parse -> false

  let next t =
    match t.state with
    | Fail failure -> `Error failure
    | _ when t.closed -> `Close
    | Done -> `Start
    | Head | Head_done | Body _ | Cancelled_parse -> `Read
end
