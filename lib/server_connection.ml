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

module Reader = Parse.Reader
module Writer = Serialize.Writer

type request_handler = Request_descriptor.t -> unit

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

type error_code =
  | No_error
  | Error of
      { request : Request.t option
      ; mutable response_state : Response_state.t
      }

type read_timeout = ([ `Idle | `Head | `Body | `Close ] * (unit -> unit)) option

type t =
  { config : Config.t
  ; reader : Reader.request
  ; writer : Writer.t
  ; response_body_buffer : Body.Writer.buffer
  ; request_handler : request_handler
  ; error_handler : error_handler
  ; mutable current : Request_descriptor.t option
    (* The head of the request queue, which has already had [request_handler]
       called on it. *)
  ; pipelined : Request_descriptor.t Queue.t
    (* The requests after [current]; empty when [current] is [None]. *)
  ; mutable error_code : error_code
    (* Represents an unrecoverable error that will cause the connection to *
       shutdown. Holds on to the response body created by the error handler *
       that might be streaming to the client. *)
  ; mutable upgraded : Runtime.impl option
  ; mutable reader_waits_for_output : bool
  ; date : (unit -> string) option
  ; mutable requests : int
  ; mutable draining : bool
  ; mutable unread_input : bool
    (* The last read left bytes that the connection did not take. *)
  ; mutable input_ended : bool (* A linger would read nothing. *)
  ; mutable released : bool
  ; mutable idle_timeout : read_timeout
  ; mutable head_timeout : read_timeout
  ; mutable body_timeout : read_timeout
  }

let is_closed t = Reader.is_closed t.reader && Writer.is_closed t.writer
let is_active t = Option.is_some t.current

let current_reqd_exn t =
  match t.current with Some reqd -> reqd | None -> raise Queue.Empty

let yield_reader t k =
  if Reader.is_closed t.reader then k () else Reader.on_wakeup t.reader k

let wakeup_reader t =
  (if is_active t
   then
     let reqd = current_reqd_exn t in
     (* Before going through another read loop, give the body a chance to flush
        its buffered bytes to the application. This fixes a pathological case
        where the body could buffer too much without a chance of executing
        scheduled reads. *)
     Request_descriptor.flush_request_body reqd);
  Reader.wakeup t.reader

let yield_writer t k =
  if Writer.is_closed t.writer then k () else Writer.on_wakeup t.writer k

let wakeup_writer t = Writer.wakeup t.writer
let error_status = Request_descriptor.error_status

let default_error_handler ?request:_ error handle =
  let body = handle Headers.empty in
  Body.Writer.write_string body (Status.to_string (error_status error));
  Body.Writer.close body

let shutdown_reader t =
  Fun.protect
    ~finally:(fun () ->
      Reader.force_close t.reader;
      wakeup_reader t)
    (fun () ->
       if is_active t
       then Request_descriptor.fail_request_body (current_reqd_exn t))

let shutdown_writer t =
  if is_active t
  then Request_descriptor.flush_response_body (current_reqd_exn t);
  (match t.error_code with
  | Error { response_state; _ } ->
    Response_state.flush_response_body response_state
  | No_error -> ());
  Writer.close t.writer;
  Reader.pause t.reader;
  wakeup_writer t

let shutdown t =
  Fun.protect
    ~finally:(fun () -> shutdown_writer t)
    (fun () -> shutdown_reader t)

let upgrade t (Runtime.Impl ((module Engine), engine, _) as impl) =
  let eof = Reader.is_closed t.reader in
  t.upgraded <- Some impl;
  shutdown t;
  if t.draining then Runtime.drain impl;
  if eof
  then ignore (Engine.read_eof engine Bigstring.empty ~off:0 ~len:0 : int)

let create
      ?(config = Config.default)
      ?(error_handler = default_error_handler)
      ?date
      ?keep_alive_timeout
      request_handler
  =
  let { Config.response_buffer_size
      ; response_body_buffer_size
      ; max_requests_per_connection
      ; _
      }
    =
    config
  in
  Config.validate ~caller:"Server_connection" config;
  let keep_alive =
    match keep_alive_timeout with
    | None -> ""
    | Some s when s < 1 ->
      invalid_arg
        "ache.Server_connection.create: keep_alive_timeout must be positive"
    | Some s -> Serialize.keep_alive_line s
  in
  let writer = Writer.of_bigstring (Buffer_pool.take response_buffer_size) in
  let response_body_buffer = Body.Writer.buffer response_body_buffer_size in
  let self = ref None in
  let handler request request_body =
    match !self with
    | None -> assert false
    | Some (t, upgrade) ->
      t.requests <- t.requests + 1;
      let keep_alive =
        match max_requests_per_connection, keep_alive_timeout with
        | Some n, Some timeout when n > t.requests ->
          String.concat
            ""
            [ "Keep-Alive: timeout="
            ; string_of_int timeout
            ; ", max="
            ; string_of_int (n - t.requests)
            ; "\r\n"
            ]
        | _ -> keep_alive
      in
      let reqd =
        Request_descriptor.create
          ~error_handler
          ~upgrade
          ~reader:t.reader
          ~writer
          ~response_body_buffer
          ~max_discard_body:config.max_discard_body
          ~date
          ~keep_alive
          ~auto_continue:config.auto_continue
          request
          request_body
      in
      if
        t.draining
        ||
        match max_requests_per_connection with
        | Some n -> t.requests >= n
        | None -> false
      then Request_descriptor.close_after reqd;
      (match t.current with
      | None ->
        t.current <- Some reqd;
        request_handler reqd
      | Some _ -> Queue.push reqd t.pipelined)
  in
  let t =
    { reader =
        Reader.request
          ~max_header_size:config.max_header_size
          ~max_header_fields:config.max_header_fields
          handler
    ; writer
    ; response_body_buffer
    ; request_handler
    ; error_handler
    ; current = None
    ; pipelined = Queue.create ()
    ; error_code = No_error
    ; config
    ; upgraded = None
    ; reader_waits_for_output = false
    ; date
    ; requests = 0
    ; draining = false
    ; unread_input = false
    ; input_ended = false
    ; released = false
    ; idle_timeout = None
    ; head_timeout = None
    ; body_timeout = None
    }
  in
  self := Some (t, upgrade t);
  t

let set_error_and_handle ?request t error =
  if is_active t
  then (
    assert (request = None);
    let reqd = current_reqd_exn t in
    Request_descriptor.report_error reqd error;
    wakeup_writer t)
  else
    let status = error_status error in
    shutdown_reader t;
    let writer = t.writer in
    match t.error_code with
    | No_error ->
      t.error_code <- Error { request; response_state = Waiting };
      (match
         t.error_handler ?request error (fun headers ->
           (match t.error_code with
           | Error { response_state = Waiting; _ } -> ()
           | Error _ | No_error ->
             failwith
               "ache.Server_connection.error_handler: response already started");
           let response, encoding =
             (* If we haven't parsed the request method, just use GET as a
                standard placeholder. The method is only used for edge cases,
                like HEAD or CONNECT. *)
             let request_method, request_version =
               match request with
               | None -> `GET, Version.v1_1
               | Some (request : Request.t) -> request.meth, request.version
             in
             Response.frame
               ~fn:"ache.Server_connection.error_handler"
               ~request_method
               ~request_version
               ~persistent:false
               ~length:None
               (Response.create ~headers status)
           in
           let response_body =
             (* The (shared) response body buffer can be used in this case *
                because in this conditional branch we're not sending a response
                * (is_active t == false), and are therefore not making use of
                that * buffer. *)
             Body.Writer.of_buffer
               ~send_trailers:
                 (match encoding, request with
                 | `Chunked, Some (request : Request.t) ->
                   Message.accepts_trailers request.headers
                 | _ -> false)
               t.response_body_buffer
               ~encoding
               ~writer:t.writer
           in
           (match t.date with
           | Some date when Request_descriptor.needs_date response ->
             Writer.write_response_with
               writer
               response
               ~date:(Serialize.date_line (date ()))
               ~keep_alive:""
           | _ -> Writer.write_response writer response);
           t.error_code <-
             Error
               { request; response_state = Streaming (response, response_body) };
           wakeup_writer t;
           response_body)
       with
      | () -> ()
      | exception _ ->
        Writer.close_and_drain t.writer;
        shutdown t)
    | Error _ ->
      (* When reading, this should be impossible: even if we try to read more, *
         the parser does not ingest it, and even if someone attempts to feed *
         more bytes to the parser when we already told them to [`Close], that's
         * really their own fault. * * We do, however, need to handle this case
         if any other exception is * reported (we're already handling an error
         and e.g. the writing channel * is closed). Just shut down the
         connection in that case. *)
      Writer.close_and_drain t.writer;
      shutdown t

let report_exn t exn = set_error_and_handle t (`Exn exn)

let advance_request_queue t =
  match Queue.take_opt t.pipelined with
  | None ->
    t.current <- None;
    if not (Writer.is_closed t.writer) then Reader.resume t.reader
  | Some reqd ->
    t.current <- Some reqd;
    (match t.request_handler reqd with
    | () -> ()
    | exception exn -> Request_descriptor.report_exn reqd exn)

let at_request_start t =
  match Reader.next t.reader with
  | `Start -> true
  | `Read | `Close | `Error _ -> false

let output_full t = Writer.pending_bytes t.writer > t.config.max_pending_output

let wait_for_output t =
  t.reader_waits_for_output <- true;
  `Yield

let rec _next_read_operation t =
  if not (is_active t)
  then (
    match t.error_code with
    | Error _ -> `Close
    | No_error when Writer.is_closed t.writer ->
      shutdown t;
      `Close
    | No_error when t.draining && at_request_start t ->
      shutdown t;
      `Close
    | No_error when output_full t && not (Reader.is_closed t.reader) ->
      wait_for_output t
    | No_error ->
      let next = Reader.next t.reader in
      (match next with
      | `Error _ -> shutdown_reader t
      | `Close -> shutdown t
      | _ -> ());
      next)
  else
    let reqd = current_reqd_exn t in
    match Request_descriptor.input_state reqd with
    | Wait ->
      (match Request_descriptor.output_state reqd with
      | Complete ->
        if Option.is_some (Request_descriptor.response reqd)
        then Body.Reader.discard (Request_descriptor.request_body reqd);
        if Request_descriptor.discard_budget_spent reqd
        then (
          shutdown t;
          `Close)
        else Reader.next t.reader
      | Wait | Ready ->
        (* `Wait` signals that we should add backpressure to the read channel, *
           meaning the reader should tell the runtime to yield. * * The
           exception here is if there has been an error in the parser; in * that
           case, we need to return that exception and signal the runtime to *
           close. *)
        (match Reader.next t.reader with
        | `Error _ as operation
          when not
                 (Body.Reader.is_closed (Request_descriptor.request_body reqd))
          ->
          operation
        | _ -> `Yield))
    | Ready -> Reader.next t.reader
    | Complete -> (_final_read_operation_for [@tailcall]) t reqd

and _final_read_operation_for t reqd =
  if not (Request_descriptor.persistent_connection reqd)
  then (
    shutdown_reader t;
    match Reader.next t.reader with
    | `Error _ -> `Close
    | operation -> operation)
  else
    match Reader.next t.reader, Request_descriptor.output_state reqd with
    | `Close, _ ->
      shutdown_reader t;
      `Close
    | _, (Wait | Ready) -> `Yield
    | (`Read | `Start | `Error _), Complete
      when output_full t && not (Reader.is_closed t.reader) ->
      wait_for_output t
    | `Read, Complete ->
      advance_request_queue t;
      `Read
    | (`Start | `Error _), Complete ->
      advance_request_queue t;
      (_next_read_operation [@tailcall]) t

let next_read_operation t =
  match _next_read_operation t with
  | `Error (`Parse message) ->
    set_error_and_handle t (`Bad_request message);
    `Close
  | `Error `Header_too_large ->
    set_error_and_handle t `Request_header_fields_too_large;
    `Close
  | `Error `Method_too_long ->
    set_error_and_handle t `Not_implemented;
    `Close
  | `Error `Target_too_long ->
    set_error_and_handle t `Uri_too_long;
    `Close
  | `Error (`Invalid_request (request, error)) ->
    set_error_and_handle ~request t (error :> error);
    `Close
  | `Start | `Read -> `Read
  | (`Yield | `Close) as operation -> operation

let read_input t bs ~off ~len more =
  match t.current with
  | Some reqd
    when Body.Reader.borrowable bs ~off ~len
         && more = Parse.Incomplete
         && Reader.take_body_input
              t.reader
              (Request_descriptor.request_body reqd)
              ~len ->
    t.unread_input <- false;
    let body = Request_descriptor.request_body reqd in
    (try Body.Reader.deliver_input body bs ~off ~len with
    | exn -> Request_descriptor.report_exn reqd exn);
    len
  | _ ->
    let discarding =
      if is_active t
      then
        let reqd = current_reqd_exn t in
        Option.map
          (fun budget -> reqd, budget)
          (Request_descriptor.discard_budget reqd)
      else None
    in
    let offered = len in
    let len, more =
      match discarding with
      | Some (_, budget) when budget < len ->
        (* Bytes past the budget are not offered, so the input has not ended
           yet: the runtime offers them again. *)
        budget, Parse.Incomplete
      | Some _ | None -> len, more
    in
    let consumed = Reader.read_with_more t.reader bs ~off ~len more in
    t.unread_input <- consumed < offered;
    (match discarding with
    | Some (reqd, _) -> Request_descriptor.add_discarded reqd consumed
    | None -> ());
    (if is_active t
     then
       let reqd = current_reqd_exn t in
       Request_descriptor.flush_request_body reqd);
    consumed

let read_with_more t bs ~off ~len more =
  Writer.hold t.writer;
  match read_input t bs ~off ~len more with
  | consumed ->
    Writer.release t.writer;
    consumed
  | exception exn ->
    let backtrace = Printexc.get_raw_backtrace () in
    Writer.release t.writer;
    Printexc.raise_with_backtrace exn backtrace

let read t bs ~off ~len = read_with_more t bs ~off ~len Incomplete
let read_eof t bs ~off ~len = read_with_more t bs ~off ~len Complete

let rec _next_write_operation t =
  if not (is_active t)
  then
    match t.error_code with
    | No_error when Reader.is_closed t.reader ->
      ignore (next_read_operation t : [ `Read | `Yield | `Close ]);
      (match t.error_code with
      | No_error -> Writer.next t.writer
      | Error _ -> _next_write_operation t)
    | No_error -> Writer.next t.writer
    | Error { response_state; _ } ->
      (match Response_state.output_state response_state ~writer:t.writer with
      | Wait -> `Yield
      | Ready ->
        Response_state.flush_response_body response_state;
        Writer.next t.writer
      | Complete ->
        shutdown_writer t;
        Writer.next t.writer)
  else
    let reqd = current_reqd_exn t in
    match Request_descriptor.output_state reqd with
    | Wait -> Writer.next t.writer
    | Ready ->
      Request_descriptor.flush_response_body reqd;
      Writer.next t.writer
    | Complete -> (_final_write_operation_for [@tailcall]) t reqd

and _final_write_operation_for t reqd =
  if not (Request_descriptor.persistent_connection reqd)
  then (
    shutdown_writer t;
    wakeup_reader t;
    Writer.next t.writer)
  else
    match Request_descriptor.input_state reqd with
    | Wait ->
      wakeup_reader t;
      Writer.next t.writer
    | Ready ->
      (* we can't close the request body here, otherwise the reader loop is
         going to think that its "input state" is complete, and remove the
         request descriptor from the request queue, when in fact it needs to
         read the remainder of the request body. It needs to hang around because
         there could be a sudden EOF while discarding the request body, which we
         need to handle. *)
      wakeup_reader t;
      Writer.next t.writer
    | Complete when output_full t -> Writer.next t.writer
    | Complete ->
      advance_request_queue t;
      wakeup_reader t;
      (_next_write_operation [@tailcall]) t

let next_write_operation t = _next_write_operation t

let report_write_result t result =
  Writer.report_result t.writer result;
  (match result with
  | `Ok _ -> ()
  | `Closed ->
    Reader.pause t.reader;
    if is_active t
    then Request_descriptor.flush_response_body (current_reqd_exn t);
    (match t.error_code with
    | Error { response_state; _ } ->
      Response_state.flush_response_body response_state
    | No_error -> ()));
  if t.reader_waits_for_output && not (output_full t)
  then (
    t.reader_waits_for_output <- false;
    wakeup_reader t)

(* [next_write_operation] or the [report_write_result] after it may call code of
   the application: a flush callback (an upgrade's runs at the end of its
   response), a callback of the request body, the request handler of a pipelined
   request, the error handler, or a protocol that took over. *)
let write_calls_back t =
  Option.is_some t.upgraded
  || (match t.error_code with Error _ -> true | No_error -> false)
  || (not (Queue.is_empty t.pipelined))
  || Encoder.has_pending_flushes (Writer.encoder t.writer)
  ||
  match t.current with
  | Some reqd -> Request_descriptor.write_calls_back reqd
  | None -> Reader.has_failed t.reader

let next_read_operation t =
  match t.upgraded with
  | None -> next_read_operation t
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.next_read_operation engine

let read t bs ~off ~len =
  match t.upgraded with
  | None -> read t bs ~off ~len
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.read engine bs ~off ~len

let read_eof t bs ~off ~len =
  t.input_ended <- true;
  match t.upgraded with
  | None -> read_eof t bs ~off ~len
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.read_eof engine bs ~off ~len

let yield_reader t k =
  match t.upgraded with
  | None -> yield_reader t k
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.yield_reader engine k

let next_write_operation t =
  match t.upgraded with
  | None -> next_write_operation t
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.next_write_operation engine

let report_write_result t result =
  match t.upgraded with
  | None -> report_write_result t result
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.report_write_result engine result

let yield_writer t k =
  match t.upgraded with
  | None -> yield_writer t k
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.yield_writer engine k

let report_exn t exn =
  match t.upgraded with
  | None -> report_exn t exn
  | Some (Runtime.Impl ((module Engine), engine, _)) ->
    Engine.report_exn engine exn

let is_closed t =
  match t.upgraded with
  | None -> is_closed t
  | Some (Runtime.Impl ((module Engine), engine, _)) -> Engine.is_closed engine

let shutdown t =
  match t.upgraded with
  | None -> shutdown t
  | Some (Runtime.Impl ((module Engine), engine, _)) -> Engine.shutdown engine

let body_timed_out t =
  if is_active t
  then
    let reqd = current_reqd_exn t in
    match
      Request_descriptor.response reqd, Request_descriptor.error_code reqd
    with
    | None, None -> Request_descriptor.report_error reqd `Request_timeout
    | _ -> shutdown t

let idle_timeout t =
  match t.idle_timeout with
  | Some _ as timeout -> timeout
  | None ->
    let timeout = Some (`Idle, fun () -> shutdown t) in
    t.idle_timeout <- timeout;
    timeout

let head_timeout t =
  match t.head_timeout with
  | Some _ as timeout -> timeout
  | None ->
    let timeout =
      Some (`Head, fun () -> set_error_and_handle t `Request_timeout)
    in
    t.head_timeout <- timeout;
    timeout

let body_timeout t =
  match t.body_timeout with
  | Some _ as timeout -> timeout
  | None ->
    let timeout = Some (`Body, fun () -> body_timed_out t) in
    t.body_timeout <- timeout;
    timeout

let read_timeout t : read_timeout =
  match t.upgraded, t.error_code with
  | None, No_error when not (is_active t) ->
    (match Reader.next t.reader with
    | `Start -> idle_timeout t
    | `Read -> head_timeout t
    | `Close | `Error _ -> None)
  | None, No_error ->
    let reqd = current_reqd_exn t in
    (match
       Request_descriptor.output_state reqd, Request_descriptor.input_state reqd
     with
    | ((Wait | Ready | Complete), Ready | Complete, Wait)
      when not (Reader.is_closed t.reader) ->
      body_timeout t
    | _ -> None)
  | Some impl, _ -> (Runtime.read_timeout impl :> read_timeout)
  | None, Error _ -> None

(* Decision 0023: the client may still be sending when a message is partly read
   (an unread or dropped body, a parse error, an error response before the
   request ended), when input is left after the last request, when it pipelined
   requests past the one that closes the connection, or when the server closes a
   connection that the client kept open: a request the client pipelined may
   still be unread. *)
let closes_kept_connection t =
  match t.current with
  | Some reqd -> Request.persistent_connection (Request_descriptor.request reqd)
  | None -> false

let lingers t =
  (not t.input_ended)
  &&
  match t.upgraded with
  | Some impl -> Runtime.lingers impl
  | None ->
    t.unread_input
    || (not (Queue.is_empty t.pipelined))
    || (not (Reader.between_messages t.reader))
    || closes_kept_connection t

let upgrade_state t =
  match t.upgraded with
  | None -> `None
  | Some impl -> (Runtime.protocol impl :> [ `None | `Websocket | `Other ])

let drain t =
  if not t.draining
  then (
    t.draining <- true;
    match t.upgraded with
    | Some impl -> Runtime.drain impl
    | None ->
      (match t.error_code with
      | Error _ -> ()
      | No_error ->
        if is_active t
        then (
          Request_descriptor.close_after (current_reqd_exn t);
          wakeup_writer t)
        else if at_request_start t
        then shutdown t);
      wakeup_reader t)

(* Every write into the encoder of a closed writer raises
   ([Encoder.writable_exn]), so after the runtime's loops end nothing reads or
   writes the write buffer: it goes back to the pool. A grown encoder (decision
   0022) no longer uses it either, and gives back the pooled buffer that
   replaced it, as does the last response body, when their output was all
   written. An open writer could still take a response from the application: its
   buffer stays with it. *)
let release t =
  if (not t.released) && Writer.is_closed t.writer
  then (
    t.released <- true;
    Buffer_pool.give (Writer.buffer t.writer);
    Encoder.release (Writer.encoder t.writer);
    Body.Writer.release_buffer t.response_body_buffer)

let expected_body_bytes t =
  match t.upgraded with
  | None -> Reader.expected_body_bytes t.reader
  | Some _ -> -1
