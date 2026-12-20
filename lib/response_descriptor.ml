module Writer = Serialize.Writer

type error =
  [ `Malformed_response of string
  | `Invalid_response_body_length of Response.t
  | `Connection_closed
  | `Exn of exn
  ]

module Request_state = struct
  type t =
    | Uninitialized
    | Awaiting_response
    | Received_response of Response.t * Body.Reader.t
    | Upgraded of Response.t
    | Closed
end

type t =
  { request : Request.t
  ; fields_length : int
  ; request_body : Body.Writer.t
  ; response_handler : Response.t -> Body.Reader.t -> unit
  ; error_handler : error -> unit
  ; mutable error_code : [ `Ok | error ]
  ; writer : Writer.t
  ; mutable state : Request_state.t
  ; mutable persistent : bool
  }

let create
      ~error_handler
      ~writer
      ~response_handler
      ~fields_length
      request
      request_body
  =
  { request
  ; fields_length
  ; request_body
  ; response_handler
  ; error_handler
  ; error_code = `Ok
  ; writer
  ; state = Uninitialized
  ; persistent = Request.persistent_connection request
  }

(* A 204 or 304 has no body (RFC 9110 §15.3.5, §15.4.5), so a length or a coding
   in it leaves the end of the response unclear. *)
let no_content_with_framing (request : Request.t) (response : Response.t) =
  match response.status with
  | (`No_content | `Not_modified) when request.meth <> `HEAD ->
    Headers.mem response.headers "transfer-encoding"
    ||
      (match Headers.get_multi response.headers "content-length" with
      | [] -> false
      | value :: values -> Message.content_length value values <> 0L)
  | _ -> false

let handle_response t response body =
  let request = t.request in
  let persistent =
    Response.persistent_connection response
    && (not
          (Headers.mem response.headers "transfer-encoding"
          && (Headers.mem response.headers "content-length"
             || not (Message.at_least_v1_1 response.version))
          && Response.body_length ~request_method:request.Request.meth response
             <> `No_body))
    && not (no_content_with_framing request response)
  in
  t.persistent <- t.persistent && persistent;
  let next_request_state =
    match request.Request.meth, response.status with
    (* From RFC9110§6.4.1: * 2xx (Successful) responses to a CONNECT request
       method (Section * 9.3.6) switch the connection to tunnel mode instead of
       having * content. *)
    | `CONNECT, #Status.successful | _, `Switching_protocols ->
      Request_state.Upgraded response
    | _ -> Received_response (response, body)
  in
  t.state <- next_request_state;
  (* From RFC7230§6.5: * A client sending a message body SHOULD monitor the
     network connection * for an error response while it is transmitting the
     request. If the * client sees a response that indicates the server does not
     wish to * receive the message body and is closing the connection, the
     client * SHOULD immediately cease transmitting the body and close its side
     of the * connection. *)
  (match next_request_state with
  | Received_response _ when not persistent ->
    Writer.stop t.writer;
    Body.Writer.force_close t.request_body
  | _ -> ());
  t.response_handler response body

let request { request; _ } = request

let report_error t error =
  t.persistent <- false;
  Body.Writer.force_close t.request_body;
  match t.state, t.error_code with
  | (Uninitialized | Awaiting_response), `Ok ->
    t.state <- Closed;
    t.error_code <- (error :> [ `Ok | error ]);
    t.error_handler error
  | Received_response (_, response_body), `Ok ->
    t.error_code <- (error :> [ `Ok | error ]);
    t.error_handler error;
    Body.Reader.fail response_body
  | ( ( Uninitialized | Awaiting_response | Received_response _ | Closed
      | Upgraded _ )
    , _ ) ->
    (* XXX(seliopou): Once additional logging support is added, log the error *
       in case it is not spurious. *)
    ()

let write_request t =
  if Writer.is_closed t.writer
  then report_error t `Connection_closed
  else (
    Writer.write_checked_request
      t.writer
      ~fields_length:t.fields_length
      t.request;
    t.state <- Awaiting_response)

let persistent_connection t =
  t.persistent && not (Body.Writer.is_incomplete t.request_body)

let close_request_body t = Body.Writer.close t.request_body

let shutdown_reader t =
  match t.state with
  | Uninitialized | Awaiting_response -> report_error t `Connection_closed
  | Received_response (_, response_body) -> Body.Reader.fail response_body
  | Upgraded _ -> t.state <- Closed
  | Closed -> ()

let input_state t : Io_state.t =
  match t.state with
  | Uninitialized | Awaiting_response -> Ready
  | Received_response (_, response_body) ->
    if Body.Reader.is_closed response_body
    then Complete
    else if Body.Reader.is_read_scheduled response_body
    then Ready
    else Wait
  | Upgraded _ -> Wait
  | Closed -> Complete

let output_state { request_body; state; writer; _ } : Io_state.t =
  match state with
  | Upgraded _ ->
    (* XXX(anmonteiro): Connections that have been upgraded "require output" *
       forever, but outside the HTTP layer, meaning they're permanently *
       "yielding". For now they need to be explicitly shutdown in order to *
       transition the response descriptor to the `Closed` state. *)
    Wait
  | state ->
    if Writer.is_closed writer
    then Complete
    else if state = Uninitialized || Body.Writer.requires_output request_body
    then Ready
    else Complete

let flush_request_body { request_body; _ } =
  if Body.Writer.has_pending_output request_body
  then Body.Writer.transfer_to_writer request_body

let flush_response_body t =
  match t.state with
  | Uninitialized | Awaiting_response | Closed | Upgraded _ -> ()
  | Received_response (_, response_body) ->
    if Body.Reader.has_pending_output response_body
    then (
      try Body.Reader.execute_read response_body with
      | exn -> report_error t (`Exn exn))
