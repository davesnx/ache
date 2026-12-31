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

type state =
  | Idle
  | Serving of Request_descriptor.t
    (* [request_handler] has been called on this request. *)
  | Rejecting of Request_descriptor.t
    (* The error response to input that is not a request: the last one. *)
  | Upgraded of Request_descriptor.t * Runtime.impl

type read_timeout = ([ `Idle | `Head | `Body | `Close ] * (unit -> unit)) option

type t =
  { config : Config.t
  ; reader : Reader.request
  ; writer : Writer.t
  ; response_body_buffer : Body.Writer.buffer
  ; request_handler : request_handler
  ; error_handler : error_handler
  ; mutable state : state
  ; pipelined : Request_descriptor.t Queue.t
    (* The requests after the one in [state]. *)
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

let current t f =
  match t.state with
  | Serving reqd | Rejecting reqd | Upgraded (reqd, _) -> f reqd
  | Idle -> ()

(* After the end of input, the error of a request that the input cut waits for
   the responses before it. *)
let error_waits_for_response t =
  match t.state with
  | Serving reqd ->
    Reader.has_failed t.reader
    && Request_descriptor.output_state reqd <> Complete
  | Idle | Rejecting _ | Upgraded _ -> false

let yield_reader t k =
  if Reader.is_closed t.reader && not (error_waits_for_response t)
  then k ()
  else Reader.on_wakeup t.reader k

let wakeup_reader t =
  (* Before going through another read loop, give the body a chance to flush its
     buffered bytes to the application. This fixes a pathological case where the
     body could buffer too much without a chance of executing scheduled
     reads. *)
  current t Request_descriptor.flush_request_body;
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
    (fun () -> current t Request_descriptor.fail_request_body)

let flush_response_body t = current t Request_descriptor.flush_response_body

let shutdown_writer t =
  flush_response_body t;
  Writer.close t.writer;
  Reader.pause t.reader;
  wakeup_writer t

let shutdown t =
  Fun.protect
    ~finally:(fun () -> shutdown_writer t)
    (fun () -> shutdown_reader t)

let drain_upgraded (Runtime.Impl (_, engine, protocol)) =
  match protocol with Websocket { drain; _ } -> drain engine | Other -> ()

let upgrade t reqd (Runtime.Impl ((module Engine), engine, _) as impl) =
  let eof = Reader.is_closed t.reader in
  t.state <- Upgraded (reqd, impl);
  shutdown t;
  if t.draining then drain_upgraded impl;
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
      (match t.state with
      | Idle ->
        t.state <- Serving reqd;
        request_handler reqd
      | Serving _ -> Queue.push reqd t.pipelined
      | Rejecting _ | Upgraded _ -> assert false)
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
    ; state = Idle
    ; pipelined = Queue.create ()
    ; config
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

let reject ?request t error =
  let error_handler ?request:_ error start_response =
    t.error_handler ?request error start_response
  in
  let reqd =
    Request_descriptor.create
      ~error_handler
      ~upgrade:(fun _ _ -> ())
      ~reader:t.reader
      ~writer:t.writer
      ~response_body_buffer:t.response_body_buffer
      ~max_discard_body:0
      ~date:t.date
      ~keep_alive:""
      ~auto_continue:false
      (Option.value request ~default:(Request.create `GET "/"))
      (Body.Reader.create_empty ())
  in
  Reader.pause t.reader;
  t.state <- Rejecting reqd;
  shutdown_reader t;
  Request_descriptor.report_error reqd error

let set_error_and_handle ?request t error =
  match t.state with
  | Serving reqd | Upgraded (reqd, _) ->
    assert (request = None);
    Request_descriptor.report_error reqd error;
    wakeup_writer t
  | Idle -> reject ?request t error
  | Rejecting _ ->
    Writer.close_and_drain t.writer;
    shutdown t

let report_exn t exn = set_error_and_handle t (`Exn exn)

let advance_request_queue t =
  match Queue.take_opt t.pipelined with
  | None ->
    t.state <- Idle;
    if not (Writer.is_closed t.writer) then Reader.resume t.reader
  | Some reqd ->
    t.state <- Serving reqd;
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
  match t.state with
  | Rejecting _ -> `Close
  | Idle when Writer.is_closed t.writer ->
    shutdown t;
    `Close
  | Idle when t.draining && at_request_start t ->
    shutdown t;
    `Close
  | Idle when output_full t && not (Reader.is_closed t.reader) ->
    wait_for_output t
  | Idle ->
    let next = Reader.next t.reader in
    (match next with
    | `Error _ -> shutdown_reader t
    | `Close -> shutdown t
    | _ -> ());
    next
  | Serving reqd | Upgraded (reqd, _) ->
    (match Request_descriptor.input_state reqd with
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
    | Complete -> (_final_read_operation_for [@tailcall]) t reqd)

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
  match t.state with
  | Serving reqd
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
      match t.state with
      | Serving reqd | Upgraded (reqd, _) ->
        Option.map
          (fun budget -> reqd, budget)
          (Request_descriptor.discard_budget reqd)
      | Idle | Rejecting _ -> None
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
    current t Request_descriptor.flush_request_body;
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
  match t.state with
  | Idle when Reader.is_closed t.reader ->
    ignore (next_read_operation t : [ `Read | `Yield | `Close ]);
    (match t.state with
    | Rejecting _ -> _next_write_operation t
    | Idle | Serving _ | Upgraded _ -> Writer.next t.writer)
  | Idle -> Writer.next t.writer
  | Rejecting reqd when Request_descriptor.output_state reqd = Wait -> `Yield
  | Serving reqd | Rejecting reqd | Upgraded (reqd, _) ->
    (match Request_descriptor.output_state reqd with
    | Wait -> Writer.next t.writer
    | Ready ->
      Request_descriptor.flush_response_body reqd;
      (* A response without a body drops its bytes: no write follows. The flush
         can call the application, which can advance the queue. *)
      if
        Writer.pending_bytes t.writer = 0
        && Request_descriptor.output_state reqd = Complete
      then (_next_write_operation [@tailcall]) t
      else Writer.next t.writer
    | Complete -> (_final_write_operation_for [@tailcall]) t reqd)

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
    flush_response_body t);
  if t.reader_waits_for_output && not (output_full t)
  then (
    t.reader_waits_for_output <- false;
    wakeup_reader t)

(* [next_write_operation] or the [report_write_result] after it may call code of
   the application: a flush callback (an upgrade's runs at the end of its
   response), a callback of the request body, the request handler of a pipelined
   request, the error handler, or a protocol that took over. *)
let write_calls_back t =
  (not (Queue.is_empty t.pipelined))
  || Encoder.has_pending_flushes (Writer.encoder t.writer)
  ||
  match t.state with
  | Serving reqd ->
    Reader.has_failed t.reader || Request_descriptor.write_calls_back reqd
  | Idle -> Reader.has_failed t.reader
  | Rejecting _ | Upgraded _ -> true

let next_read_operation t =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> next_read_operation t
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.next_read_operation engine

let read t bs ~off ~len =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> read t bs ~off ~len
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.read engine bs ~off ~len

let read_eof t bs ~off ~len =
  t.input_ended <- true;
  match t.state with
  | Idle | Serving _ | Rejecting _ -> read_eof t bs ~off ~len
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.read_eof engine bs ~off ~len

let yield_reader t k =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> yield_reader t k
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.yield_reader engine k

let next_write_operation t =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> next_write_operation t
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.next_write_operation engine

let report_write_result t result =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> report_write_result t result
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.report_write_result engine result

let yield_writer t k =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> yield_writer t k
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.yield_writer engine k

let report_exn t exn =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> report_exn t exn
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.report_exn engine exn

let is_closed t =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> is_closed t
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.is_closed engine

let shutdown t =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> shutdown t
  | Upgraded (_, Runtime.Impl ((module Engine), engine, _)) ->
    Engine.shutdown engine

let body_timed_out t =
  match t.state with
  | Serving reqd | Upgraded (reqd, _) ->
    (match
       Request_descriptor.response reqd, Request_descriptor.error_code reqd
     with
    | None, None -> Request_descriptor.report_error reqd `Request_timeout
    | _ -> shutdown t)
  | Idle | Rejecting _ -> ()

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
  match t.state with
  | Idle ->
    (match Reader.next t.reader with
    | `Start -> idle_timeout t
    | `Read -> head_timeout t
    | `Close | `Error _ -> None)
  | Serving reqd ->
    (match
       Request_descriptor.output_state reqd, Request_descriptor.input_state reqd
     with
    | ((Wait | Ready | Complete), Ready | Complete, Wait)
      when not (Reader.is_closed t.reader) ->
      body_timeout t
    | _ -> None)
  | Upgraded (_, Impl (_, engine, Websocket { read_timeout; _ })) ->
    (read_timeout engine :> read_timeout)
  | Upgraded (_, Impl (_, _, Other)) | Rejecting _ -> None

(* Decision 0023: the client may still be sending when a message is partly read
   (an unread or dropped body, a parse error, an error response before the
   request ended), when input is left after the last request, when it pipelined
   requests past the one that closes the connection, or when the server closes a
   connection that the client kept open: a request the client pipelined may
   still be unread. *)
let lingers t =
  (not t.input_ended)
  &&
  match t.state with
  | Upgraded (_, Impl (_, engine, Websocket { lingers; _ })) -> lingers engine
  | Upgraded (_, Impl (_, _, Other)) -> true
  | Idle | Rejecting _ ->
    t.unread_input || not (Reader.between_messages t.reader)
  | Serving reqd ->
    t.unread_input
    || (not (Queue.is_empty t.pipelined))
    || (not (Reader.between_messages t.reader))
    || Request.persistent_connection (Request_descriptor.request reqd)

let upgrade_state t =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> `None
  | Upgraded (_, Impl (_, _, Websocket _)) -> `Websocket
  | Upgraded (_, Impl (_, _, Other)) -> `Other

let drain t =
  if not t.draining
  then (
    t.draining <- true;
    match t.state with
    | Upgraded (_, impl) -> drain_upgraded impl
    | Rejecting _ -> wakeup_reader t
    | Serving reqd ->
      Request_descriptor.close_after reqd;
      wakeup_writer t;
      wakeup_reader t
    | Idle ->
      if at_request_start t then shutdown t;
      wakeup_reader t)

(* Every write into the encoder of a closed writer raises
   ([Encoder.writable_exn]), so after the runtime's loops end nothing reads or
   writes the write buffer: it goes back to the pool. A grown encoder (decision
   0022) no longer uses it either. An open writer could still take a response
   from the application: its buffer stays with it. *)
let release t =
  if (not t.released) && Writer.is_closed t.writer
  then (
    t.released <- true;
    Buffer_pool.give (Writer.buffer t.writer);
    Encoder.release (Writer.encoder t.writer);
    Body.Writer.release_buffer t.response_body_buffer)

let expected_body_bytes t =
  match t.state with
  | Idle | Serving _ | Rejecting _ -> Reader.expected_body_bytes t.reader
  | Upgraded _ -> -1
