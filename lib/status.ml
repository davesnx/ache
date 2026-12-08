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

type informational =
  [ `Continue
  | `Switching_protocols
  | `Processing
  | `Early_hints
  ]

type successful =
  [ `OK
  | `Created
  | `Accepted
  | `Non_authoritative_information
  | `No_content
  | `Reset_content
  | `Partial_content
  | `Multi_status
  | `Already_reported
  | `Im_used
  ]

type redirection =
  [ `Multiple_choices
  | `Moved_permanently
  | `Found
  | `See_other
  | `Not_modified
  | `Use_proxy
  | `Temporary_redirect
  | `Permanent_redirect
  ]

type client_error =
  [ `Bad_request
  | `Unauthorized
  | `Payment_required
  | `Forbidden
  | `Not_found
  | `Method_not_allowed
  | `Not_acceptable
  | `Proxy_authentication_required
  | `Request_timeout
  | `Conflict
  | `Gone
  | `Length_required
  | `Precondition_failed
  | `Content_too_large
  | `Uri_too_long
  | `Unsupported_media_type
  | `Range_not_satisfiable
  | `Expectation_failed
  | `I_m_a_teapot
  | `Enhance_your_calm
  | `Misdirected_request
  | `Unprocessable_content
  | `Locked
  | `Failed_dependency
  | `Too_early
  | `Upgrade_required
  | `Precondition_required
  | `Too_many_requests
  | `Request_header_fields_too_large
  | `Unavailable_for_legal_reasons
  ]

type server_error =
  [ `Internal_server_error
  | `Not_implemented
  | `Bad_gateway
  | `Service_unavailable
  | `Gateway_timeout
  | `Http_version_not_supported
  | `Variant_also_negotiates
  | `Insufficient_storage
  | `Loop_detected
  | `Network_authentication_required
  ]

type standard =
  [ informational
  | successful
  | redirection
  | client_error
  | server_error
  ]

type t =
  [ standard
  | `Code of int
  ]

type info =
  { code : int
  ; text : string
  ; reason : string
  }

let info : standard -> info = function
  | `Continue -> { code = 100; text = "100"; reason = "Continue" }
  | `Switching_protocols ->
    { code = 101; text = "101"; reason = "Switching Protocols" }
  | `Processing -> { code = 102; text = "102"; reason = "Processing" }
  | `Early_hints -> { code = 103; text = "103"; reason = "Early Hints" }
  | `OK -> { code = 200; text = "200"; reason = "OK" }
  | `Created -> { code = 201; text = "201"; reason = "Created" }
  | `Accepted -> { code = 202; text = "202"; reason = "Accepted" }
  | `Non_authoritative_information ->
    { code = 203; text = "203"; reason = "Non-Authoritative Information" }
  | `No_content -> { code = 204; text = "204"; reason = "No Content" }
  | `Reset_content -> { code = 205; text = "205"; reason = "Reset Content" }
  | `Partial_content -> { code = 206; text = "206"; reason = "Partial Content" }
  | `Multi_status -> { code = 207; text = "207"; reason = "Multi-Status" }
  | `Already_reported ->
    { code = 208; text = "208"; reason = "Already Reported" }
  | `Im_used -> { code = 226; text = "226"; reason = "IM Used" }
  | `Multiple_choices ->
    { code = 300; text = "300"; reason = "Multiple Choices" }
  | `Moved_permanently ->
    { code = 301; text = "301"; reason = "Moved Permanently" }
  | `Found -> { code = 302; text = "302"; reason = "Found" }
  | `See_other -> { code = 303; text = "303"; reason = "See Other" }
  | `Not_modified -> { code = 304; text = "304"; reason = "Not Modified" }
  | `Use_proxy -> { code = 305; text = "305"; reason = "Use Proxy" }
  | `Temporary_redirect ->
    { code = 307; text = "307"; reason = "Temporary Redirect" }
  | `Permanent_redirect ->
    { code = 308; text = "308"; reason = "Permanent Redirect" }
  | `Bad_request -> { code = 400; text = "400"; reason = "Bad Request" }
  | `Unauthorized -> { code = 401; text = "401"; reason = "Unauthorized" }
  | `Payment_required ->
    { code = 402; text = "402"; reason = "Payment Required" }
  | `Forbidden -> { code = 403; text = "403"; reason = "Forbidden" }
  | `Not_found -> { code = 404; text = "404"; reason = "Not Found" }
  | `Method_not_allowed ->
    { code = 405; text = "405"; reason = "Method Not Allowed" }
  | `Not_acceptable -> { code = 406; text = "406"; reason = "Not Acceptable" }
  | `Proxy_authentication_required ->
    { code = 407; text = "407"; reason = "Proxy Authentication Required" }
  | `Request_timeout -> { code = 408; text = "408"; reason = "Request Timeout" }
  | `Conflict -> { code = 409; text = "409"; reason = "Conflict" }
  | `Gone -> { code = 410; text = "410"; reason = "Gone" }
  | `Length_required -> { code = 411; text = "411"; reason = "Length Required" }
  | `Precondition_failed ->
    { code = 412; text = "412"; reason = "Precondition Failed" }
  | `Content_too_large ->
    { code = 413; text = "413"; reason = "Content Too Large" }
  | `Uri_too_long -> { code = 414; text = "414"; reason = "URI Too Long" }
  | `Unsupported_media_type ->
    { code = 415; text = "415"; reason = "Unsupported Media Type" }
  | `Range_not_satisfiable ->
    { code = 416; text = "416"; reason = "Range Not Satisfiable" }
  | `Expectation_failed ->
    { code = 417; text = "417"; reason = "Expectation Failed" }
  | `I_m_a_teapot -> { code = 418; text = "418"; reason = "I'm a teapot" }
  | `Enhance_your_calm ->
    { code = 420; text = "420"; reason = "Enhance Your Calm" }
  | `Misdirected_request ->
    { code = 421; text = "421"; reason = "Misdirected Request" }
  | `Unprocessable_content ->
    { code = 422; text = "422"; reason = "Unprocessable Content" }
  | `Locked -> { code = 423; text = "423"; reason = "Locked" }
  | `Failed_dependency ->
    { code = 424; text = "424"; reason = "Failed Dependency" }
  | `Too_early -> { code = 425; text = "425"; reason = "Too Early" }
  | `Upgrade_required ->
    { code = 426; text = "426"; reason = "Upgrade Required" }
  | `Precondition_required ->
    { code = 428; text = "428"; reason = "Precondition Required" }
  | `Too_many_requests ->
    { code = 429; text = "429"; reason = "Too Many Requests" }
  | `Request_header_fields_too_large ->
    { code = 431; text = "431"; reason = "Request Header Fields Too Large" }
  | `Unavailable_for_legal_reasons ->
    { code = 451; text = "451"; reason = "Unavailable For Legal Reasons" }
  | `Internal_server_error ->
    { code = 500; text = "500"; reason = "Internal Server Error" }
  | `Not_implemented -> { code = 501; text = "501"; reason = "Not Implemented" }
  | `Bad_gateway -> { code = 502; text = "502"; reason = "Bad Gateway" }
  | `Service_unavailable ->
    { code = 503; text = "503"; reason = "Service Unavailable" }
  | `Gateway_timeout -> { code = 504; text = "504"; reason = "Gateway Timeout" }
  | `Http_version_not_supported ->
    { code = 505; text = "505"; reason = "HTTP Version Not Supported" }
  | `Variant_also_negotiates ->
    { code = 506; text = "506"; reason = "Variant Also Negotiates" }
  | `Insufficient_storage ->
    { code = 507; text = "507"; reason = "Insufficient Storage" }
  | `Loop_detected -> { code = 508; text = "508"; reason = "Loop Detected" }
  | `Network_authentication_required ->
    { code = 511; text = "511"; reason = "Network Authentication Required" }

let default_reason_phrase s = (info s).reason
let to_code = function #standard as s -> (info s).code | `Code c -> c

let to_string = function
  | #standard as s -> (info s).text
  | `Code c -> string_of_int c

let really_unsafe_of_code = function
  | 100 -> `Continue
  | 101 -> `Switching_protocols
  | 102 -> `Processing
  | 103 -> `Early_hints
  | 200 -> `OK
  | 201 -> `Created
  | 202 -> `Accepted
  | 203 -> `Non_authoritative_information
  | 204 -> `No_content
  | 205 -> `Reset_content
  | 206 -> `Partial_content
  | 207 -> `Multi_status
  | 208 -> `Already_reported
  | 226 -> `Im_used
  | 300 -> `Multiple_choices
  | 301 -> `Moved_permanently
  | 302 -> `Found
  | 303 -> `See_other
  | 304 -> `Not_modified
  | 305 -> `Use_proxy
  | 307 -> `Temporary_redirect
  | 308 -> `Permanent_redirect
  | 400 -> `Bad_request
  | 401 -> `Unauthorized
  | 402 -> `Payment_required
  | 403 -> `Forbidden
  | 404 -> `Not_found
  | 405 -> `Method_not_allowed
  | 406 -> `Not_acceptable
  | 407 -> `Proxy_authentication_required
  | 408 -> `Request_timeout
  | 409 -> `Conflict
  | 410 -> `Gone
  | 411 -> `Length_required
  | 412 -> `Precondition_failed
  | 413 -> `Content_too_large
  | 414 -> `Uri_too_long
  | 415 -> `Unsupported_media_type
  | 416 -> `Range_not_satisfiable
  | 417 -> `Expectation_failed
  | 418 -> `I_m_a_teapot
  | 420 -> `Enhance_your_calm
  | 421 -> `Misdirected_request
  | 422 -> `Unprocessable_content
  | 423 -> `Locked
  | 424 -> `Failed_dependency
  | 425 -> `Too_early
  | 426 -> `Upgrade_required
  | 428 -> `Precondition_required
  | 429 -> `Too_many_requests
  | 431 -> `Request_header_fields_too_large
  | 451 -> `Unavailable_for_legal_reasons
  | 500 -> `Internal_server_error
  | 501 -> `Not_implemented
  | 502 -> `Bad_gateway
  | 503 -> `Service_unavailable
  | 504 -> `Gateway_timeout
  | 505 -> `Http_version_not_supported
  | 506 -> `Variant_also_negotiates
  | 507 -> `Insufficient_storage
  | 508 -> `Loop_detected
  | 511 -> `Network_authentication_required
  | c -> `Code c

let unsafe_of_code c =
  match really_unsafe_of_code c with
  | `Code c ->
    if c < 0
    then invalid_arg (Printf.sprintf "Status.unsafe_of_code: %d is negative" c)
    else `Code c
  | s -> s

let of_code c =
  match really_unsafe_of_code c with
  | `Code c ->
    if c < 100 || c > 999
    then
      invalid_arg
        (Printf.sprintf "Status.of_code: %d is not a three-digit number" c)
    else `Code c
  | s -> s

let is_informational t =
  match t with
  | #informational -> true
  | `Code n -> n >= 100 && n <= 199
  | _ -> false

let is_successful t =
  match t with
  | #successful -> true
  | `Code n -> n >= 200 && n <= 299
  | _ -> false

let is_redirection t =
  match t with
  | #redirection -> true
  | `Code n -> n >= 300 && n <= 399
  | _ -> false

let is_client_error t =
  match t with
  | #client_error -> true
  | `Code n -> n >= 400 && n <= 499
  | _ -> false

let is_server_error t =
  match t with
  | #server_error -> true
  | `Code n -> n < 100 || n >= 500
  | _ -> false

let is_error t = is_client_error t || is_server_error t

let of_string s =
  if
    String.length s = 3
    && String.for_all (function '0' .. '9' -> true | _ -> false) s
  then of_code (int_of_string s)
  else
    invalid_arg
      (Printf.sprintf "Status.of_string: %S is not a three-digit number" s)

let pp_hum fmt t = Format.fprintf fmt "%u" (to_code t)
