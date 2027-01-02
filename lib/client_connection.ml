(*----------------------------------------------------------------------------
  Copyright (c) 2017-2019 Inhabited Type LLC. Copyright (c) 2019 Antonio Nuno
  Monteiro.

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

type error =
  [ `Malformed_response of string
  | `Invalid_response_body_length of Response.t
  | `Connection_closed
  | `Exn of exn
  ]

type response_handler = Response.t -> Body.Reader.t -> unit
type error_handler = error -> unit

(* [unsent] is the suffix of [request_queue] immediately after [previous]. Its
   length excludes requests already waiting for a response. *)
type pipeline =
  { mutable previous : Response_descriptor.t
  ; unsent : Response_descriptor.t Queue.t
  }

type t =
  { config : Config.t
  ; reader : Reader.response
  ; writer : Writer.t
  ; request_queue : Response_descriptor.t Queue.t
    (* invariant: If [request_queue] is not empty, then the head of the queue
       has already written the request headers to the wire. *)
  ; mutable pipeline : pipeline option
  ; mutable last_headers : Headers.t
    (* The head of the last complete response that kept the connection open,
       parsed for its Keep-Alive hint only when asked. *)
  ; mutable reuse_parsed : bool
  ; mutable reuse_timeout : float option
  ; mutable released : bool
  }

let is_closed t = Reader.is_closed t.reader && Writer.is_closed t.writer
let is_waiting t = (not (is_closed t)) && Queue.is_empty t.request_queue
let is_active t = not (Queue.is_empty t.request_queue)
let current_respd_exn t = Queue.peek t.request_queue

let yield_reader t k =
  if Reader.is_closed t.reader then k () else Reader.on_wakeup t.reader k

let wakeup_reader t = Reader.wakeup t.reader

let yield_writer t k =
  if Writer.is_closed t.writer then k () else Writer.on_wakeup t.writer k

let wakeup_writer t = Writer.wakeup t.writer

let create ?(config = Config.default) () =
  Config.validate ~caller:"Client_connection" config;
  let request_queue = Queue.create () in
  { config
  ; reader =
      Reader.client_response
        ~max_header_size:config.max_header_size
        request_queue
  ; writer = Writer.of_bigstring (Buffer_pool.take 0x800)
  ; request_queue
  ; pipeline = None
  ; last_headers = Headers.empty
  ; reuse_parsed = true
  ; reuse_timeout = None
  ; released = false
  }

let create_request_body t = function
  | `Fixed 0L -> Body.Writer.create_empty ~writer:t.writer
  | (`Fixed _ | `Chunked) as encoding ->
    Body.Writer.create
      ~send_trailers:true
      (Bigstring.create t.config.request_body_buffer_size)
      ~encoding
      ~writer:t.writer

let queue_for_pipeline t respd =
  let pipeline =
    match t.pipeline with
    | Some pipeline -> pipeline
    | None ->
      let pipeline =
        { previous = current_respd_exn t; unsent = Queue.create () }
      in
      t.pipeline <- Some pipeline;
      pipeline
  in
  Queue.push respd pipeline.unsent

let has_sent_all t =
  Writer.pending_bytes t.writer = 0
  &&
  match t.pipeline with
  | Some { previous; unsent } ->
    Queue.is_empty unsent
    && Response_descriptor.output_state previous = Complete
  | None ->
    (match Queue.length t.request_queue with
    | 0 -> true
    | 1 -> Response_descriptor.output_state (current_respd_exn t) = Complete
    | _ -> false)

let request
      t
      ?(flush_headers_immediately = false)
      request
      ~error_handler
      ~response_handler
  =
  let fields_length = Serialize.checked_request_fields_length request in
  let encoding = Serialize.checked_request_encoding request in
  let request_body = create_request_body t encoding in
  let respd =
    Response_descriptor.create
      ~error_handler
      ~writer:t.writer
      ~response_handler
      ~fields_length
      request
      request_body
  in
  (if is_closed t
   then Response_descriptor.report_error respd `Connection_closed
   else
     let handle_now = Queue.is_empty t.request_queue in
     let sent_all = has_sent_all t in
     Queue.push respd t.request_queue;
     if handle_now
     then Response_descriptor.write_request respd
     else if t.config.max_pipelined_requests > 1
     then queue_for_pipeline t respd;

     if sent_all && not flush_headers_immediately then Writer.yield t.writer;
     wakeup_writer t);
  request_body

let run first_error f x =
  try f x with
  | exn ->
    if Option.is_none !first_error
    then first_error := Some (exn, Printexc.get_raw_backtrace ())

let reraise first_error =
  match !first_error with
  | None -> ()
  | Some (exn, backtrace) -> Printexc.raise_with_backtrace exn backtrace

let drain_bodies t first_error =
  Queue.iter
    (run first_error Response_descriptor.flush_request_body)
    t.request_queue

let discard_output t =
  let first_error = ref None in
  run first_error Writer.close_and_drain t.writer;
  drain_bodies t first_error;
  reraise first_error

let finish_writer t first_error =
  if is_active t
  then
    run first_error Response_descriptor.close_request_body (current_respd_exn t);
  if not (Writer.stop_requested t.writer && Writer.pending_bytes t.writer > 0)
  then drain_bodies t first_error;
  run first_error wakeup_writer t

let shutdown_writer t =
  let first_error = ref None in
  Writer.close t.writer;
  finish_writer t first_error;
  reraise first_error

let shutdown_with_error t error =
  let first_error = ref None in
  Reader.force_close t.reader;
  Writer.close t.writer;
  Writer.hold t.writer;
  (match error with
  | Some (respd, error) ->
    run first_error (Response_descriptor.report_error respd) error
  | None -> ());
  Queue.iter
    (run first_error Response_descriptor.shutdown_reader)
    t.request_queue;
  run first_error wakeup_reader t;
  finish_writer t first_error;
  run first_error Writer.release t.writer;
  reraise first_error

let shutdown t = shutdown_with_error t None

exception Reading of Response_descriptor.t option

(* The request whose response the reader is in. Bytes after a complete response
   belong to the next request, or to none after a response that closes the
   connection or with no request waiting: they are unsolicited. *)
let reading t =
  match
    Queue.iter
      (fun respd ->
         match
           ( respd.Response_descriptor.state
           , Response_descriptor.input_state respd )
         with
         | Awaiting_response, _ | Received_response _, (Wait | Ready) ->
           raise (Reading (Some respd))
         | Received_response (_, body), Complete ->
           (* The application may close a body that the reader still reads. *)
           if Reader.in_body t.reader body
           then raise (Reading (Some respd))
           else if not (Response_descriptor.persistent_connection respd)
           then raise (Reading None)
         | (Uninitialized | Upgraded _ | Closed), _ -> ())
      t.request_queue
  with
  | () -> None
  | exception Reading respd -> respd

let set_error_and_handle t error =
  shutdown_with_error t (Option.map (fun respd -> respd, error) (reading t))

let report_exn t exn = set_error_and_handle t (`Exn exn)

let pipelinable respd =
  let request = Response_descriptor.request respd in
  (not (Reader.may_switch_protocols request))
  &&
  match request.meth with
  | #Method.standard as meth -> Method.is_idempotent meth
  | `Other _ -> false

(* RFC 9112 §9.3.2: a request is written while an earlier response is pending
   only when it and every request before it are idempotent and cannot switch
   protocols, and fewer than [max_pipelined_requests] responses are pending. A
   request that cannot be written stops the ones behind it. *)
let rec maybe_pipeline_queued_requests t =
  match t.pipeline with
  | Some pipeline when not (Queue.is_empty pipeline.unsent) ->
    let pending = Queue.length t.request_queue - Queue.length pipeline.unsent in
    let respd = Queue.peek pipeline.unsent in
    let write = respd.state = Uninitialized in
    if
      (not write)
      || (pending < t.config.max_pipelined_requests
         && (Response_descriptor.persistent_connection pipeline.previous
            || Writer.is_closed t.writer)
         && pipelinable pipeline.previous
         && pipelinable respd
         && Response_descriptor.output_state pipeline.previous = Complete)
    then (
      (* A closed writer can call the error handler, which can poll again. *)
      pipeline.previous <- Queue.take pipeline.unsent;
      let more = not (Queue.is_empty pipeline.unsent) in
      if write
      then (
        Response_descriptor.write_request respd;
        Response_descriptor.flush_request_body respd);
      if more then (maybe_pipeline_queued_requests [@tailcall]) t)
  | _ -> ()

let max_keep_alive_timeout = 600
let keep_alive_margin = 2.
let is_digits s = s <> "" && String.for_all (fun c -> c >= '0' && c <= '9') s

let keep_alive_timeout headers =
  Headers.get_multi headers "keep-alive"
  |> List.concat_map (String.split_on_char ',')
  |> List.find_map (fun param ->
    match String.index_opt param '=' with
    | None -> None
    | Some i ->
      let name = String.trim (String.sub param 0 i)
      and value =
        String.trim (String.sub param (i + 1) (String.length param - i - 1))
      in
      if
        String.lowercase_ascii name = "timeout"
        && is_digits value
        && String.length value <= 9
      then Some (Int.min (int_of_string value) max_keep_alive_timeout)
      else None)

let remember_response t respd =
  t.last_headers <-
    (match respd.Response_descriptor.state with
    | Received_response (response, _)
      when Response_descriptor.persistent_connection respd ->
      response.Response.headers
    | _ -> Headers.empty);
  t.reuse_parsed <- false

let release_request_body (respd : Response_descriptor.t) =
  match respd.request_body with
  | Stream { encoder; _ } -> Encoder.release encoder
  | Empty _ -> ()

let advance_request_queue t =
  let finished = Queue.take t.request_queue in
  release_request_body finished;
  Reader.reset_response_cursor t.reader;
  remember_response t finished;
  (match t.pipeline with
  | Some pipeline when pipeline.previous == finished ->
    if Queue.is_empty pipeline.unsent
    then t.pipeline <- None
    else pipeline.previous <- Queue.take pipeline.unsent
  | _ -> ());
  if not (Queue.is_empty t.request_queue)
  then
    (* write request to the wire *)
    let respd = current_respd_exn t in
    match respd.state with
    | Uninitialized ->
      (* Only write request if it hasn't been written to the wire yet (e.g. via
       * pipelining). *)
      Response_descriptor.write_request respd;
      wakeup_writer t
    | _ -> ()

let rec wakeup_writer_times t n =
  if n > 0
  then (
    wakeup_writer t;
    (wakeup_writer_times [@tailcall]) t (n - 1))

let with_wakeups t wakeups operation =
  wakeup_writer_times t wakeups;
  operation

let rec _next_read_operation t ~wakeups =
  if not (is_active t)
  then (
    if Reader.is_closed t.reader then shutdown t;
    with_wakeups t wakeups (Reader.next t.reader))
  else
    let respd = current_respd_exn t in
    match Response_descriptor.input_state respd with
    | Wait -> with_wakeups t wakeups `Yield
    | Ready -> with_wakeups t wakeups (Reader.next t.reader)
    | Complete ->
      (_final_read_operation_for [@tailcall]) t respd ~wakeups:(wakeups + 1)

and _final_read_operation_for t respd ~wakeups =
  if not (Response_descriptor.persistent_connection respd)
  then (
    shutdown t;
    with_wakeups t wakeups (Reader.next t.reader))
  else
    match Response_descriptor.output_state respd with
    | Wait | Ready -> with_wakeups t wakeups `Yield
    | Complete ->
      (match Reader.next t.reader with
      | (`Error _ | `Read) as operation ->
        (* Keep reading when in a "partial" state (`Read). * Don't advance the
           request queue if in an error state. *)
        with_wakeups t wakeups operation
      | _ ->
        advance_request_queue t;
        (_next_read_operation [@tailcall]) t ~wakeups)

let report_reader_error t = function
  | `Parse message -> set_error_and_handle t (`Malformed_response message)
  | `Header_too_large ->
    set_error_and_handle t (`Malformed_response "header fields too large")
  | `Invalid_response_body_length _ as error -> set_error_and_handle t error
  | `Unsolicited_response -> shutdown t

let next_read_operation t =
  match _next_read_operation t ~wakeups:0 with
  | `Error error ->
    report_reader_error t error;
    `Close
  | `Start -> `Read
  | (`Read | `Yield | `Close) as operation -> operation

let rec has_response_byte bs i stop =
  i < stop
  &&
  match Bigstring.unsafe_get bs i with
  | '\r' | '\n' -> (has_response_byte [@tailcall]) bs (i + 1) stop
  | _ -> true

let read_with_more t bs ~off ~len more =
  let idle = not (is_active t) in
  let consumed = Reader.read_with_more t.reader bs ~off ~len more in
  if (not idle) && Reader.in_head t.reader && Option.is_none (reading t)
  then
    (* The next request must not get the rest of this response. *)
    Reader.reject_unsolicited t.reader;
  (if
     Writer.stop_requested t.writer
     && is_active t
     && Response_descriptor.persistent_connection (current_respd_exn t)
   then
     match reading t with
     | None -> ()
     | Some respd ->
       while current_respd_exn t != respd do
         advance_request_queue t
       done);
  if is_active t
  then Response_descriptor.flush_response_body (current_respd_exn t)
  else if idle && has_response_byte bs off (off + consumed)
  then
    (* A response that starts when no request waits for one is unsolicited, also
       before its head is complete. *)
    shutdown t;
  consumed

let read t bs ~off ~len =
  if Body.Reader.borrowable bs ~off ~len && is_active t
  then
    let respd = current_respd_exn t in
    match respd.state with
    | Received_response (_, body) when Reader.take_body_input t.reader body ~len
      ->
      (try Body.Reader.deliver_input body bs ~off ~len with
      | exn -> Response_descriptor.report_error respd (`Exn exn));
      len
    | _ -> read_with_more t bs ~off ~len Incomplete
  else read_with_more t bs ~off ~len Incomplete

let read_eof t bs ~off ~len =
  let bytes_read = read_with_more t bs ~off ~len Complete in
  (match Reader.next t.reader with
  | `Error error -> report_reader_error t error
  | _ -> if is_active t then shutdown t);
  bytes_read

let rec _next_write_operation t =
  if not (is_active t)
  then (
    if Reader.is_closed t.reader then shutdown t;
    Writer.next t.writer)
  else
    let respd = current_respd_exn t in
    match Response_descriptor.output_state respd with
    | Wait -> `Yield
    | Ready ->
      Response_descriptor.flush_request_body respd;
      Writer.next t.writer
    | Complete -> (_final_write_operation_for [@tailcall]) t respd

and _final_write_operation_for t respd =
  if not (Response_descriptor.persistent_connection respd)
  then (
    shutdown_writer t;
    Writer.next t.writer)
  else (
    (* From RFC7230§6.3.2: * A client that supports persistent connections MAY
       "pipeline" its * requests (i.e., send multiple requests without waiting
       for each * response). *)
    maybe_pipeline_queued_requests t;
    match Response_descriptor.input_state respd with
    | Wait | Ready ->
      wakeup_reader t;
      Writer.next t.writer
    | Complete ->
      (match Reader.next t.reader with
      | `Error _ ->
        wakeup_reader t;
        Writer.next t.writer
      | _ ->
        advance_request_queue t;
        wakeup_reader t;
        (_next_write_operation [@tailcall]) t))

let next_write_operation t =
  if Writer.stop_requested t.writer
  then (
    discard_output t;
    Writer.next t.writer)
  else _next_write_operation t

let report_write_result t result =
  match result with
  | `Ok _ when Writer.stop_requested t.writer ->
    let first_error = ref None in
    run first_error (Writer.report_result t.writer) result;
    run first_error discard_output t;
    reraise first_error
  | `Ok _ -> Writer.report_result t.writer result
  | `Closed -> discard_output t

(* A write step calls the application back when it answers a flush: of the
   connection's writer, or of a request body whose bytes it has not taken yet
   (taking them from a closed writer answers it). It also calls the error
   handler of a request that it writes to a closed writer. *)
let write_calls_back t =
  Encoder.has_pending_flushes (Writer.encoder t.writer)
  || (is_active t && Writer.is_closed t.writer)
  || Writer.has_pending_body_flushes t.writer

let reuse_timeout t =
  if is_active t
  then None
  else (
    if not t.reuse_parsed
    then (
      t.reuse_parsed <- true;
      t.reuse_timeout <-
        Option.map
          (fun seconds ->
             Float.max 0. (float_of_int seconds -. keep_alive_margin))
          (keep_alive_timeout t.last_headers);
      t.last_headers <- Headers.empty);
    t.reuse_timeout)

let expected_body_bytes t = Reader.expected_body_bytes t.reader

let release t =
  if (not t.released) && Writer.is_closed t.writer
  then (
    t.released <- true;
    Buffer_pool.give (Writer.buffer t.writer);
    Encoder.release (Writer.encoder t.writer);
    Queue.iter release_request_body t.request_queue)
