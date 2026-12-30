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

type error =
  [ `Bad_request of string
  | `Not_implemented
  | `Http_version_not_supported
  | `Uri_too_long
  | `Internal_server_error
  | `Request_header_fields_too_large
  | `Request_timeout
  | `Exn of exn
  ]

type error_handler =
  ?request:Request.t -> error -> (Headers.t -> Body.Writer.t) -> unit

let error_status : error -> Status.t = function
  | `Exn _ -> `Internal_server_error
  | `Bad_request _ -> `Bad_request
  | ( `Not_implemented | `Http_version_not_supported | `Uri_too_long
    | `Internal_server_error | `Request_header_fields_too_large
    | `Request_timeout ) as status ->
    (status :> Status.t)

module Reader = Parse.Reader
module Writer = Serialize.Writer

type t =
  { connection : connection
  ; request : Request.t
  ; request_body : Body.Reader.t
  ; mutable discarded : int
  ; mutable persistent : bool
  ; mutable awaits_continue : bool
  ; mutable response_state : Response_state.t
  ; mutable error_code : [ `Ok | error ]
  ; keep_alive : string
  ; may_switch_protocols : bool
  }

(* The fields that are the same for every request of a connection. *)
and connection =
  { reader : Reader.request
  ; writer : Writer.t
  ; response_body_buffer : Body.Writer.buffer
  ; error_handler : error_handler
  ; upgrade : t -> Runtime.impl -> unit
  ; max_discard_body : int
  ; date : (unit -> string) option
  }

let continue_response = Response.create `Continue

let expects_continue (request : Request.t) =
  Message.at_least_v1_1 request.version
  && Message.has_member
       (Headers.get_multi request.headers "expect")
       "100-continue"

let send_continue t =
  match t.response_state, t.error_code with
  | Waiting, `Ok when not (Writer.is_closed t.connection.writer) ->
    t.awaits_continue <- false;
    Writer.write_response t.connection.writer continue_response;
    Writer.wakeup t.connection.writer
  | _ -> ()

let create connection ~keep_alive ~auto_continue request request_body =
  let t =
    { connection
    ; request
    ; request_body
    ; discarded = 0
    ; persistent =
        Message.persistent request.version (Reader.connection connection.reader)
    ; awaits_continue = expects_continue request
    ; response_state = Waiting
    ; error_code = `Ok
    ; keep_alive
    ; may_switch_protocols = Reader.is_paused connection.reader
    }
  in
  if
    auto_continue
    && (not (Body.Reader.is_closed request_body))
    && expects_continue request
  then
    Body.Reader.set_on_first_read
      request_body
      (Optional_thunk.some (fun () -> send_continue t));
  t

let request { request; _ } = request
let request_body { request_body; _ } = request_body

let response { response_state; _ } =
  match response_state with
  | Waiting -> None
  | Streaming (response, _) | Fixed response | Upgrade response -> Some response

let response_exn { response_state; _ } =
  match response_state with
  | Waiting ->
    invalid_arg "Ache.Request_descriptor.response_exn: no response has started"
  | Streaming (response, _) | Fixed response | Upgrade response -> response

(* Decision 0010: the connection drains at most [max_discard_body] bytes of an
   unread body after the response, so a longer known remainder closes it. While
   a streaming response is incomplete the application may still read the body,
   so only a body it closed, or one the client holds back for a 100 (Continue)
   that was not sent, counts. *)
let unread_body_too_large ~complete t =
  (complete || t.awaits_continue || Body.Reader.is_closed t.request_body)
  && Reader.fixed_body_exceeds
       t.connection.reader
       t.request_body
       t.connection.max_discard_body

(* After a CONNECT the next bytes may be tunnel data, so a response that does
   not start the tunnel closes the connection. *)
let keeps_connection ~complete t =
  t.persistent
  && t.request.meth <> `CONNECT
  && not (unread_body_too_large ~complete t)

let frame ~fn ~length ~complete t (response : Response.t) =
  if Status.is_informational response.status
  then
    invalid_arg
      (fn
      ^ ": a 1xx response is not final; use respond_with_informational, or \
         respond_with_upgrade for 101");
  Response.frame
    ~fn
    ~request_method:t.request.meth
    ~request_version:t.request.version
    ~persistent:(keeps_connection ~complete t)
    ~length
    response

let needs_date (response : Response.t) =
  (not (Status.is_informational response.status))
  && not (Headers.mem response.headers "date")

let persists_after ~complete t (response : Response.t) =
  keeps_connection ~complete t && Response.persistent_connection response

let needs_keep_alive t (response : Response.t) ~persists =
  persists
  && String.length t.keep_alive > 0
  && (not (Status.is_informational response.status))
  && not (Headers.mem response.headers "keep-alive")

let write_response ?prepared ~complete t response =
  let persists = persists_after ~complete t response in
  (if Writer.is_closed t.connection.writer
   then (if Option.is_none prepared then Serialize.check_response response)
   else
     let date =
       match t.connection.date with
       | Some date when needs_date response -> Serialize.date_line (date ())
       | _ -> ""
     in
     let keep_alive =
       if needs_keep_alive t response ~persists then t.keep_alive else ""
     in
     match prepared with
     | None ->
       Writer.write_response_with t.connection.writer response ~date ~keep_alive
     | Some head ->
       Serialize.write_prepared
         (Writer.encoder t.connection.writer)
         head
         response.headers
         ~date
         ~keep_alive);
  persists

let commit_persistence t ~persists =
  t.persistent <- persists;
  if not persists then Reader.pause t.connection.reader

let close_after t =
  match t.response_state with
  | Upgrade _ -> ()
  | Waiting | Fixed _ | Streaming _ ->
    t.persistent <- false;
    Reader.pause t.connection.reader

let has_body t encoding =
  encoding <> `No_body && not (Writer.is_closed t.connection.writer)

let respond_with_string t response str =
  if t.error_code <> `Ok
  then
    failwith
      "ache.Request_descriptor.respond_with_string: invalid state, currently \
       handling error";
  match t.response_state with
  | Waiting ->
    let response, encoding =
      frame
        ~fn:"ache.Request_descriptor.respond_with_string"
        ~length:(Some (String.length str))
        ~complete:true
        t
        response
    in
    let persists = write_response ~complete:true t response in
    if has_body t encoding then Writer.write_string t.connection.writer str;
    commit_persistence t ~persists;
    t.response_state <- Fixed response;
    Writer.wakeup t.connection.writer
  | Streaming _ | Upgrade _ ->
    failwith
      "ache.Request_descriptor.respond_with_string: response already started"
  | Fixed _ ->
    failwith
      "ache.Request_descriptor.respond_with_string: response already complete"

let respond_with_buffer ~fn ?prepared t response bstr =
  if t.error_code <> `Ok
  then failwith (fn ^ ": invalid state, currently handling error");
  match t.response_state with
  | Waiting ->
    let response, encoding =
      frame ~fn ~length:(Some (Bigstring.length bstr)) ~complete:true t response
    in
    let persists = write_response ?prepared ~complete:true t response in
    if has_body t encoding
    then Writer.schedule_bigstring t.connection.writer bstr;
    commit_persistence t ~persists;
    t.response_state <- Fixed response;
    Writer.wakeup t.connection.writer
  | Streaming _ | Upgrade _ -> failwith (fn ^ ": response already started")
  | Fixed _ -> failwith (fn ^ ": response already complete")

let respond_with_bigstring t response body =
  respond_with_buffer
    ~fn:"ache.Request_descriptor.respond_with_bigstring"
    t
    response
    body

let respond_with_prepared t (prepared : Serialize.prepared) body =
  respond_with_buffer
    ~fn:"ache.Request_descriptor.respond_with_prepared"
    ~prepared
    t
    prepared.response
    body

let respond_with_informational t (response : Response.t) =
  if t.error_code <> `Ok
  then
    failwith
      "ache.Request_descriptor.respond_with_informational: invalid state, \
       currently handling error";
  if
    (not (Status.is_informational response.status))
    || Status.to_code response.status = 101
  then
    invalid_arg
      "ache.Request_descriptor.respond_with_informational: the status must be \
       1xx and not 101";
  if
    Headers.mem response.headers "content-length"
    || Headers.mem response.headers "transfer-encoding"
  then
    invalid_arg
      "ache.Request_descriptor.respond_with_informational: content-length or \
       transfer-encoding in a 1xx";
  match t.response_state with
  | Waiting ->
    if Status.to_code response.status = 100
    then (
      t.awaits_continue <- false;
      Body.Reader.set_on_first_read t.request_body Optional_thunk.none);
    if Message.at_least_v1_1 t.request.version
    then (
      ignore (write_response ~complete:false t response : bool);
      Writer.wakeup t.connection.writer)
  | Streaming _ | Upgrade _ ->
    failwith
      "ache.Request_descriptor.respond_with_informational: response already \
       started"
  | Fixed _ ->
    failwith
      "ache.Request_descriptor.respond_with_informational: response already \
       complete"

let unsafe_respond_with_streaming ~fn ~flush_headers_immediately t response =
  match t.response_state with
  | Waiting ->
    let response, encoding =
      frame ~fn ~length:None ~complete:false t response
    in
    let send_trailers =
      match encoding with
      | `Chunked -> Message.accepts_trailers t.request.headers
      | `Fixed _ | `Close_delimited | `No_body -> false
    in
    let response_body =
      Body.Writer.of_buffer
        ~send_trailers
        t.connection.response_body_buffer
        ~encoding
        ~writer:t.connection.writer
    in
    let persists = write_response ~complete:false t response in
    if Writer.is_closed t.connection.writer
    then Body.Writer.close_and_drain response_body;
    commit_persistence t ~persists;
    t.response_state <- Streaming (response, response_body);
    if flush_headers_immediately then Writer.wakeup t.connection.writer;
    response_body
  | Streaming _ | Upgrade _ -> failwith (fn ^ ": response already started")
  | Fixed _ -> failwith (fn ^ ": response already complete")

let respond_with_streaming ?(flush_headers_immediately = false) t response =
  if t.error_code <> `Ok
  then
    failwith
      "ache.Request_descriptor.respond_with_streaming: invalid state, \
       currently handling error";
  unsafe_respond_with_streaming
    ~fn:"ache.Request_descriptor.respond_with_streaming"
    ~flush_headers_immediately
    t
    response

let unsafe_respond_with_upgrade ?status t headers impl =
  let fn = "ache.Request_descriptor.respond_with_upgrade" in
  match t.response_state with
  | Waiting ->
    let response =
      match t.request.meth, status with
      | `CONNECT, status ->
        let status = Option.value status ~default:`OK in
        fst
          (frame
             ~fn
             ~length:None
             ~complete:true
             t
             (Response.create ~headers (status :> Status.t)))
      | _, None ->
        (* RFC 9110 §15.2, §7.8. *)
        if not (Message.at_least_v1_1 t.request.version)
        then invalid_arg (fn ^ ": 101 to an HTTP/1.0 request");
        if not (Reader.may_switch_protocols t.request)
        then
          invalid_arg
            (fn ^ ": the request has no Upgrade field and upgrade option");
        Response.create ~headers `Switching_protocols
      | _, Some _ -> invalid_arg (fn ^ ": ~status is for a CONNECT request")
    in
    let closed = Writer.is_closed t.connection.writer in
    let persists = write_response ~complete:true t response in
    commit_persistence t ~persists;
    t.response_state <- Upgrade response;
    Writer.flush t.connection.writer (function
      | `Written when not closed -> t.connection.upgrade t impl
      | `Written | `Closed ->
        let (Runtime.Impl ((module Engine), engine, _)) = impl in
        Engine.shutdown engine;
        Reader.force_close t.connection.reader;
        Reader.wakeup t.connection.reader);
    Body.Reader.close t.request_body;
    Writer.wakeup t.connection.writer
  | Streaming _ | Upgrade _ ->
    failwith
      "ache.Request_descriptor.respond_with_upgrade: response already started"
  | Fixed _ ->
    failwith
      "ache.Request_descriptor.respond_with_upgrade: response already complete"

let respond_with_upgrade ?status t headers impl =
  if t.error_code <> `Ok
  then
    failwith
      "ache.Request_descriptor.respond_with_upgrade: invalid state, currently \
       handling error";
  unsafe_respond_with_upgrade ?status t headers impl

let report_error t error =
  t.persistent <- false;
  match t.response_state, t.error_code with
  | Waiting, `Ok ->
    t.error_code <- (error :> [ `Ok | error ]);
    let status = error_status error in
    (match
       t.connection.error_handler ~request:t.request error (fun headers ->
         let response_body =
           unsafe_respond_with_streaming
             ~fn:"ache.Server_connection.error_handler"
             t
             ~flush_headers_immediately:true
             (Response.create ~headers status)
         in
         (* NOTE(anmonteiro): When reporting an error that calls the error
            handler, we can only deliver an EOF to the request body once the
            error response has started. Otherwise, the request body `on_eof`
            handler could erroneously send a successful response instead of
            letting us handle the error. *)
         Body.Reader.fail t.request_body;
         response_body)
     with
    | () -> ()
    | exception _ ->
      Body.Reader.fail t.request_body;
      Writer.close_and_drain t.connection.writer;
      Response_state.flush_response_body t.response_state;
      Reader.force_close t.connection.reader;
      Reader.wakeup t.connection.reader)
  | other ->
    Body.Reader.fail t.request_body;
    (match other with
    | Waiting, _ ->
      Writer.close_and_drain t.connection.writer;
      Reader.force_close t.connection.reader;
      Reader.wakeup t.connection.reader
    | Streaming (_response, response_body), `Ok ->
      Body.Writer.force_close response_body;
      Body.Writer.close_and_drain response_body;
      Reader.wakeup t.connection.reader
    | Streaming (_response, response_body), `Exn _ ->
      Writer.close_and_drain t.connection.writer;
      Body.Writer.close_and_drain response_body;
      Reader.wakeup t.connection.reader
    | (Fixed _ | Streaming _ | Upgrade _), _ ->
      (* XXX(seliopou): Once additional logging support is added, log the error
       * in case it is not spurious. *)
      ())

let report_exn t exn = report_error t (`Exn exn)

(* Private API, not exposed to the user through ache.mli *)

let fail_request_body { request_body; _ } = Body.Reader.fail request_body

let error_code t =
  match t.error_code with #error as error -> Some error | `Ok -> None

let persistent_connection t =
  t.persistent
  && (not (Writer.is_closed t.connection.writer))
  &&
  match t.response_state with
  | Streaming (_, response_body) ->
    not (Body.Writer.is_incomplete response_body)
  | Waiting | Fixed _ | Upgrade _ -> true

(* The application closed the body while the parser is still inside it: on a
   persistent connection its rest is dropped, within the discard budget, before
   the next request. *)
let drops_closed_body t =
  t.persistent
  && Body.Reader.is_closed t.request_body
  && (not (Reader.is_closed t.connection.reader))
  && Reader.in_body t.connection.reader t.request_body

let input_state t : Io_state.t =
  match t.response_state, t.request.meth with
  | Upgrade _, _ when Reader.is_closed t.connection.reader -> Complete
  | Upgrade _, _ -> Wait
  | Waiting, _
    when Body.Reader.is_closed t.request_body
         && (not (Reader.is_closed t.connection.reader))
         && t.may_switch_protocols ->
    Wait
  | _ ->
    if Body.Reader.is_closed t.request_body
    then if drops_closed_body t then Wait else Complete
    else if Body.Reader.is_read_scheduled t.request_body
    then Ready
    else Wait

let output_state { response_state; connection = { writer; _ }; _ } =
  Response_state.output_state response_state ~writer

(* The parser is still inside the request body, and its bytes are dropped: the
   connection discards it, or the application closed it. *)
let drops_body t =
  Reader.in_body t.connection.reader t.request_body
  && (Body.Reader.is_discarding t.request_body
     || Body.Reader.is_closed t.request_body)

(* The bytes the connection may still read to drop the unread body, while it
   drops it. *)
let discard_budget t =
  if drops_body t
  then Some (Int.max 0 (t.connection.max_discard_body - t.discarded))
  else None

let add_discarded t n = t.discarded <- t.discarded + n

let discard_budget_spent t =
  match discard_budget t with Some 0 -> true | Some _ | None -> false

let flush_request_body t =
  if Body.Reader.has_pending_output t.request_body
  then
    try Body.Reader.execute_read t.request_body with exn -> report_exn t exn

let flush_response_body t = Response_state.flush_response_body t.response_state

(* A write of the connection calls the application back: a scheduled read of the
   request body gets its bytes or end, or a flush of the response body gets its
   result. *)
let write_calls_back t =
  Body.Reader.is_read_scheduled t.request_body
  ||
  match t.response_state with
  | Streaming (_, response_body) ->
    Body.Writer.has_pending_flushes response_body
  | Waiting | Fixed _ | Upgrade _ -> false
