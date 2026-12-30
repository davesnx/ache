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

(* This module contains functionality that applies to both requests and
   responses, which are collectively referred to in the HTTP 1.1 specifications
   as 'messages'. *)

let list_members values =
  List.concat_map
    (fun value -> List.map String.trim (String.split_on_char ',' value))
    values

let is_trimmed = function
  | ' ' | '\t' | '\n' | '\r' | '\012' -> true
  | _ -> false

let rec ci_equal_at value off token i =
  i = String.length token
  || (Char.lowercase_ascii value.[off + i] = Char.lowercase_ascii token.[i]
     && (ci_equal_at [@tailcall]) value off token (i + 1))

let rec member_end value i =
  if i < String.length value && value.[i] <> ','
  then (member_end [@tailcall]) value (i + 1)
  else i

let rec skip_forward value i stop =
  if i < stop && is_trimmed value.[i]
  then (skip_forward [@tailcall]) value (i + 1) stop
  else i

let rec skip_backward value start i =
  if i > start && is_trimmed value.[i - 1]
  then (skip_backward [@tailcall]) value start (i - 1)
  else i

let rec has_member_from value token start =
  let stop = member_end value start in
  let first = skip_forward value start stop in
  let last = skip_backward value first stop in
  (last - first = String.length token && ci_equal_at value first token 0)
  || (stop < String.length value
     && (has_member_from [@tailcall]) value token (stop + 1))

let rec has_member values token =
  match values with
  | [] -> false
  | value :: values ->
    has_member_from value token 0 || (has_member [@tailcall]) values token

module Transfer_encoding = struct
  type t =
    | Absent
    | Empty
    | Not_chunked
    | Chunked
    | Other_then_chunked
    | Repeated_chunked

  (* Headers arrive here in reverse wire order. The last nonempty coding
     determines framing; a server also checks what precedes "chunked". *)
  let rec member_start value stop =
    if stop = 0 || value.[stop - 1] = ','
    then stop
    else (member_start [@tailcall]) value (stop - 1)

  let rec scan value stop result =
    match result with
    | Not_chunked | Repeated_chunked -> result
    | Absent | Empty | Chunked | Other_then_chunked ->
      let start = member_start value stop in
      let first = skip_forward value start stop in
      let last = skip_backward value first stop in
      let result =
        if first = last
        then result
        else
          let chunked =
            last - first = 7 && ci_equal_at value first "chunked" 0
          in
          if result = Empty
          then if chunked then Chunked else Not_chunked
          else if chunked
          then Repeated_chunked
          else Other_then_chunked
      in
      if start = 0 then result else (scan [@tailcall]) value (start - 1) result

  let prepend value result =
    scan value (String.length value) (if result = Absent then Empty else result)

  let rec of_fields result = function
    | [] -> result
    | (name, value) :: rest ->
      let result =
        if Headers.ci_equal name "transfer-encoding"
        then prepend value result
        else result
      in
      (of_fields [@tailcall]) result rest

  let of_headers headers = of_fields Absent (Headers.to_rev_list headers)
end

(* Go's net/http badTrailer list. *)
let forbidden_trailers =
  [ "authorization"
  ; "cache-control"
  ; "connection"
  ; "content-encoding"
  ; "content-length"
  ; "content-range"
  ; "content-type"
  ; "expect"
  ; "host"
  ; "keep-alive"
  ; "max-forwards"
  ; "pragma"
  ; "proxy-authenticate"
  ; "proxy-authorization"
  ; "proxy-connection"
  ; "range"
  ; "realm"
  ; "te"
  ; "trailer"
  ; "transfer-encoding"
  ; "www-authenticate"
  ]

let is_forbidden_trailer name =
  List.exists
    (fun forbidden -> Headers.ci_equal name forbidden)
    forbidden_trailers

let accepts_trailers headers =
  has_member (Headers.get_multi headers "te") "trailers"

let at_least_v1_1 ({ major; minor } : Version.t) =
  major > 1 || (major = 1 && minor >= 1)

let rec persistent_fields keep_alive = function
  | [] -> keep_alive
  | (name, value) :: rest ->
    if Headers.ci_equal name "connection"
    then
      (not (has_member_from value "close" 0))
      && persistent_fields
           (keep_alive || has_member_from value "keep-alive" 0)
           rest
    else persistent_fields keep_alive rest

let persistent_connection version headers =
  persistent_fields (at_least_v1_1 version) (Headers.to_rev_list headers)

let is_digit = function '0' .. '9' -> true | _ -> false

let rec same_chars a i stop b j =
  i = stop
  || (String.unsafe_get a i = String.unsafe_get b j
     && (same_chars [@tailcall]) a (i + 1) stop b (j + 1))

let rec members_equal_from value start reference first last =
  let stop = member_end value start in
  let member_first = skip_forward value start stop in
  let member_last = skip_backward value member_first stop in
  member_last - member_first = last - first
  && same_chars value member_first member_last reference first
  && (stop = String.length value
     || (members_equal_from [@tailcall]) value (stop + 1) reference first last)

let rec values_equal values reference first last =
  match values with
  | [] -> true
  | value :: values ->
    members_equal_from value 0 reference first last
    && (values_equal [@tailcall]) values reference first last

let rec digits_value s i stop acc =
  if i = stop
  then acc
  else
    match String.unsafe_get s i with
    | '0' .. '9' as c ->
      digits_value s (i + 1) stop ((acc * 10) + Char.code c - Char.code '0')
    | _ -> -1

let rec all_digits s i stop =
  i = stop || (is_digit s.[i] && (all_digits [@tailcall]) s (i + 1) stop)

let max_int_digits = if Sys.int_size >= 63 then 18 else 9

let content_length_of_span s first last =
  if first = last
  then -1L
  else if last - first <= max_int_digits
  then Int64.of_int (digits_value s first last 0)
  else if all_digits s first last
  then
    Option.value
      (Int64.of_string_opt (String.sub s first (last - first)))
      ~default:(-1L)
  else -1L

(* RFC 9110 §8.6, RFC 9112 §6.3: Content-Length = 1*DIGIT; a list of identical
   values is one value. [-1L] marks an invalid value. *)
let content_length_members value values =
  let stop = member_end value 0 in
  let first = skip_forward value 0 stop in
  let last = skip_backward value first stop in
  if
    (stop = String.length value
    || members_equal_from value (stop + 1) value first last)
    && values_equal values value first last
  then content_length_of_span value first last
  else -1L

let content_length value values =
  let len = String.length value in
  if values = [] && len > 0 && len <= max_int_digits
  then
    let n = digits_value value 0 len 0 in
    if n >= 0 then Int64.of_int n else content_length_members value values
  else content_length_members value values
