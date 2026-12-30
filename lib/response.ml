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

type t =
  { version : Version.t
  ; status : Status.t
  ; reason : string
  ; headers : Headers.t
  }

let create ?reason ?(version = Version.v1_1) ?(headers = Headers.empty) status =
  let reason =
    match reason with
    | Some reason -> reason
    | None ->
      (match status with
      | #Status.standard as status -> Status.default_reason_phrase status
      | `Code _ -> "Non-standard status code")
  in
  { version; status; reason; headers }

let persistent_connection { version; headers; _ } =
  Message.persistent_connection version headers

let proxy_error = `Error `Bad_gateway
let server_error = `Error `Internal_server_error

module Body_length = struct
  type t =
    [ `No_body
    | `Fixed of Int64.t
    | `Chunked
    | `Close_delimited
    | `Error of [ `Bad_gateway | `Internal_server_error ]
    ]

  let pp_hum fmt (len : t) =
    match len with
    | `No_body -> Format.pp_print_string fmt "No body"
    | `Fixed n -> Format.fprintf fmt "Fixed %Li" n
    | `Chunked -> Format.pp_print_string fmt "Chunked"
    | `Close_delimited -> Format.pp_print_string fmt "Close delimited"
    | `Error `Bad_gateway -> Format.pp_print_string fmt "Error: Bad gateway"
    | `Error `Internal_server_error ->
      Format.pp_print_string fmt "Error: Internal server error"
end

type fields =
  { lengths : string list
  ; coding : Message.Transfer_encoding.t
  ; options : string list
  }

let rec collect_fields lengths coding options = function
  | [] -> { lengths; coding; options }
  | (name, value) :: rest ->
    (match String.length name with
    | 14 when Headers.ci_equal name "content-length" ->
      collect_fields (value :: lengths) coding options rest
    | 17 when Headers.ci_equal name "transfer-encoding" ->
      collect_fields
        lengths
        (Message.Transfer_encoding.prepend value coding)
        options
        rest
    | 10 when Headers.ci_equal name "connection" ->
      collect_fields lengths coding (value :: options) rest
    | _ -> collect_fields lengths coding options rest)

let fields headers =
  match Headers.to_rev_list headers with
  | [] -> { lengths = []; coding = Absent; options = [] }
  | fields -> collect_fields [] Absent [] fields

(* RFC 9112 §6.1: a Transfer-Encoding field that lists no coding. *)
let has_empty_transfer_encoding { headers; _ } =
  Message.Transfer_encoding.of_headers headers = Empty

let length_of_fields ~proxy f : Body_length.t =
  match f.coding with
  | Chunked | Other_then_chunked | Repeated_chunked -> `Chunked
  | Empty | Not_chunked -> `Close_delimited
  | Absent ->
    (match f.lengths with
    | [] -> `Close_delimited
    | value :: values ->
      let len = Message.content_length value values in
      if len >= 0L
      then `Fixed len
      else if proxy
      then proxy_error
      else server_error)

let persistent_of_options version options =
  match options with
  | [] -> Message.at_least_v1_1 version
  | options ->
    if Message.has_member options "close"
    then false
    else
      Message.at_least_v1_1 version || Message.has_member options "keep-alive"

let length_without_fields ~request_method status : Body_length.t option =
  match status, request_method with
  | _, `HEAD -> Some `No_body
  | s, _ when Status.is_informational s -> Some `No_body
  | s, _ when Status.to_code s = 204 || Status.to_code s = 304 -> Some `No_body
  | s, `CONNECT when Status.is_successful s -> Some `Close_delimited
  | _, _ -> None

let body_length ?(proxy = false) ~request_method { status; headers; _ } :
  Body_length.t
  =
  match length_without_fields ~request_method status with
  | Some length -> length
  | None -> length_of_fields ~proxy (fields headers)

let reject fn reason = invalid_arg (Printf.sprintf "%s: %s" fn reason)
let zero_length = Headers.singleton ("content-length", "0")

let frame ~fn ~request_method ~request_version ~persistent ~length t =
  let add name value t =
    { t with headers = Headers.add t.headers name value }
  in
  let f = fields t.headers in
  let has_length = f.lengths <> [] in
  let has_coding = f.coding <> Absent in
  let http_1_1 = Message.at_least_v1_1 request_version in
  let tunnel = request_method = `CONNECT && Status.is_successful t.status in
  let persists = persistent && persistent_of_options t.version f.options in
  (* RFC 9112 §6.2 *)
  if has_length && has_coding
  then reject fn "content-length and transfer-encoding are both set";
  (* RFC 9110 §8.6, RFC 9112 §6.1 *)
  if
    (has_length || has_coding)
    && (tunnel
       || Status.is_informational t.status
       || Status.to_code t.status = 204)
  then
    reject
      fn
      "content-length or transfer-encoding in a 1xx, a 204, or a 2xx to CONNECT";
  let close t = t, `Close_delimited in
  let body_length =
    match length_of_fields ~proxy:false f with
    | `Error _ as error -> error
    | default ->
      Option.value (length_without_fields ~request_method t.status) ~default
  in
  let ((t, encoding) as framed) =
    match body_length with
    | `Error (`Bad_gateway | `Internal_server_error) ->
      reject
        fn
        (Printf.sprintf
           "invalid content-length %S"
           (String.concat ", " (Headers.get_multi t.headers "content-length")))
    | `No_body -> t, `No_body
    | `Fixed n as encoding ->
      (match length with
      | Some length when Int64.of_int length <> n ->
        reject
          fn
          (Printf.sprintf
             "content-length is %Ld but the body has %d bytes"
             n
             length)
      | _ -> t, encoding)
    | `Close_delimited when tunnel -> t, `Close_delimited
    | (`Chunked | `Close_delimited) when length <> None && has_coding ->
      reject fn "transfer-encoding is set on a body of known length"
    | (`Chunked | `Close_delimited) when has_coding && not http_1_1 ->
      close { t with headers = Headers.remove t.headers "transfer-encoding" }
    | `Chunked -> t, `Chunked
    | `Close_delimited when has_coding -> close t
    | `Close_delimited ->
      (match length with
      | Some 0 when Headers.to_rev_list t.headers = [] ->
        { t with headers = zero_length }, `Fixed 0L
      | Some length ->
        ( add "content-length" (string_of_int length) t
        , `Fixed (Int64.of_int length) )
      | None when http_1_1 && persists ->
        add "transfer-encoding" "chunked" t, `Chunked
      | None -> close t)
  in
  let closes = (not tunnel) && (encoding = `Close_delimited || not persists) in
  (* RFC 9112 §9.6 *)
  if closes && not (Message.has_member f.options "close")
  then add "connection" "close" t, encoding
  else if (not http_1_1) && persists && f.options = []
  then add "connection" "keep-alive" t, encoding
  else framed

let pp_hum fmt { version; status; reason; headers } =
  Format.fprintf
    fmt
    "((version \"%a\") (status %a) (reason %S) (headers %a))"
    Version.pp_hum
    version
    Status.pp_hum
    status
    reason
    Headers.pp_hum
    headers
