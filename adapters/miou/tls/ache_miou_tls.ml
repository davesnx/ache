exception Truncated
exception Write_timeout

type socket =
  { fd : Miou_unix.file_descr
  ; session : Tls_session.t
  ; input : Tls_input.t
  ; records : Tls_output.t
  ; output : string Queue.t
  ; mutable writing : bool
  ; mutable released : unit Miou.Computation.t option
  ; mutable close_delimited : bool
  ; mutable bound : (unit -> unit) -> unit
  }

let create fd state =
  { fd
  ; session = Tls_session.create state
  ; input = Tls_input.create ()
  ; records = Tls_output.create ()
  ; output = Queue.create ()
  ; writing = false
  ; released = None
  ; close_delimited = false
  ; bound = (fun f -> f ())
  }

let release t =
  t.writing <- false;
  Option.iter
    (fun released -> ignore (Miou.Computation.try_return released () : bool))
    t.released;
  t.released <- None

let rec drain t =
  if (not t.writing) && not (Queue.is_empty t.output)
  then (
    t.writing <- true;
    match Miou_unix.write t.fd (Queue.pop t.output) with
    | () ->
      release t;
      drain t
    | exception exn ->
      release t;
      raise exn)

let rec flush t =
  drain t;
  if t.writing
  then (
    let released =
      match t.released with
      | Some released -> released
      | None ->
        let released = Miou.Computation.create () in
        t.released <- Some released;
        released
    in
    ignore
      (Miou.Computation.await released
       : (unit, exn * Printexc.raw_backtrace) result);
    flush t)

let send t data =
  Queue.push data t.output;
  flush t

(* The record goes into [output] before any wait, so that records go out in the
   order the engine made them. *)
let send_bounded t data =
  let queue data =
    Queue.push data t.output;
    match t.bound (fun () -> try drain t with Unix.Unix_error _ -> ()) with
    | () -> ()
    | exception Write_timeout ->
      Tls_session.abort t.session;
      Queue.clear t.output
  in
  if t.writing || not (Queue.is_empty t.output)
  then queue data
  else
    let len = String.length data in
    (* [fd] is non-blocking, as the [single_write] of close_notify in
       [Io.shutdown] already needs. *)
    match
      Unix.single_write_substring (Miou_unix.to_file_descr t.fd) data 0 len
    with
    | n when n = len -> ()
    | n -> queue (String.sub data n (len - n))
    | exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _) ->
      queue data
    | exception Unix.Unix_error _ -> ()

let feed t = function
  | Ok response -> Option.iter (send_bounded t) response
  | Error (failure, response) ->
    send_bounded t response;
    raise
      (match failure with
      | `Alert alert -> Tls_miou_unix.Tls_alert alert
      | failure -> Tls_miou_unix.Tls_failure failure)

let pull t =
  match
    Miou_unix.read_bigstring
      t.fd
      (Tls_input.read_buffer t.input)
      ~off:0
      ~len:Tls_input.read_size
  with
  | 0 | (exception Unix.Unix_error ((ECONNRESET | ENOTCONN), _, _)) ->
    Tls_session.set_tcp_eof t.session
  | n -> feed t (Tls_input.received t.input t.session n)

let ended t = Tls_session.ended t.session

let handshake fd state ~init =
  let t = create fd state in
  Option.iter (send t) init;
  while Tls.Engine.handshake_in_progress (Tls_session.state t.session) do
    if ended t then raise End_of_file;
    pull t
  done;
  t

let server_of_fd config fd = handshake fd (Tls.Engine.server config) ~init:None

type peer = Tls_session.peer

let client_of_fd config ~(peer : peer) fd =
  let state, init = Tls.Engine.client (Tls_session.client_config config peer) in
  handshake fd state ~init:(Some init)

let epoch t = Tls.Engine.epoch (Tls_session.state t.session)

(* An idle client connection: without blocking, read the TCP bytes that wait and
   give them to the TLS engine. Response bytes other than CR and LF, a
   close_notify or the end of TCP mean that the connection must not be reused
   (undici GHSA-35p6-xmwp-9g52). Decrypted bytes stay for the next read; a
   session ticket or a key update is not input. Reading stops at the first
   response byte. *)
let input_waiting t =
  let fd = Miou_unix.to_file_descr t.fd in
  let ready () =
    match Unix.select [ fd ] [] [] 0. with
    | [], _, _ -> false
    | _ :: _, _, _ -> true
  in
  match Tls_input.poll t.input t.session ~ready ~feed:(feed t) fd with
  | () | (exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _)) ->
    Tls_session.waiting t.session
  | exception
      ( Unix.Unix_error _ | Tls_miou_unix.Tls_alert _
      | Tls_miou_unix.Tls_failure _ ) ->
    true

module Io = struct
  type nonrec socket = socket

  let rec read t buffer ~off ~len =
    match Tls_session.status t.session ~close_delimited:t.close_delimited with
    | `Data -> Tls_session.read t.session buffer ~off ~len
    | `Eof -> raise End_of_file
    | `Truncated -> raise Truncated
    | `Need_input ->
      pull t;
      read t buffer ~off ~len

  (* [flush] returns with [output] empty and no write in progress, so the
     records are encrypted after the engine's answers are written, in the same
     step as they go out. *)
  let write t iovecs =
    flush t;
    match Tls_output.encrypt t.records t.session iovecs with
    | `Closed -> `Closed
    | `Not_ready -> invalid_arg "Ache_miou_tls: the TLS session is not ready"
    | `Records (length, 0) -> `Ok length
    | `Records (length, n) ->
      t.writing <- true;
      (match
         Miou_unix.write_bigstring
           t.fd
           ~off:0
           ~len:n
           (Tls_output.buffer t.records)
       with
      | () ->
        release t;
        drain t;
        `Ok length
      | exception exn ->
        release t;
        raise exn)

  let writev t iovecs =
    match write t iovecs with
    | result -> result
    | exception Unix.Unix_error ((EPIPE | ECONNRESET | ENOTCONN), _, _) ->
      `Closed

  let shutdown_tcp t command =
    try Unix.shutdown (Miou_unix.to_file_descr t.fd) command with
    | Unix.Unix_error _ -> ()

  let shutdown t command =
    (match command with
    | Unix.SHUTDOWN_SEND ->
      Option.iter
        (fun data -> Queue.push data t.output)
        (Tls_session.close_notify t.session);
      (match t.bound (fun () -> try flush t with Unix.Unix_error _ -> ()) with
      | () -> ()
      | exception Write_timeout ->
        Tls_session.abort t.session;
        Queue.clear t.output)
    | SHUTDOWN_ALL ->
      (* The connection is stopped at once, maybe because a write is stuck: send
         close_notify only if it does not wait. *)
      (match Tls_session.close_notify t.session with
      | Some data when (not t.writing) && Queue.is_empty t.output ->
        (try
           ignore
             (Unix.single_write_substring
                (Miou_unix.to_file_descr t.fd)
                data
                0
                (String.length data)
              : int)
         with
        | Unix.Unix_error _ -> ())
      | Some _ | None -> ())
    | SHUTDOWN_RECEIVE -> ());
    shutdown_tcp t command
end

include
  Ache_miou.Make_with_idle_check
    (Io)
    (struct
      let input_waiting = input_waiting
    end)

let longest_sleep = 0.5

let sleep_until at =
  let rec loop () =
    let left = at -. Ache.Ache_private.Clock.monotonic () in
    if left > 0.
    then (
      Miou_unix.sleep (Float.min longest_sleep left);
      loop ())
  in
  loop ()

let within seconds f =
  let write = Miou.async f
  and timer =
    Miou.async (fun () ->
      sleep_until (Ache.Ache_private.Clock.monotonic () +. seconds);
      raise Write_timeout)
  in
  match Miou.await_first [ write; timer ] with
  | Ok () -> ()
  | Error exn -> raise exn

module Server = struct
  include Server

  let create_connection_handler_with_fd
        ?(on_handshake_error = fun (_ : Unix.sockaddr) (_ : exn) -> ())
        ?config
        ?(idle_timeout = Ache.Ache_private.Server_timeouts.default_idle)
        ?(head_timeout = Ache.Ache_private.Server_timeouts.default_head)
        ?body_timeout
        ?write_timeout
        ?close_timeout
        ?date
        ?stop
        ?grace
        ~tls
        ~request_handler
        ~error_handler
    =
    let handler =
      create_connection_handler
        ?config
        ~clock:Ache_miou.Clock.monotonic
        ~idle_timeout
        ~head_timeout
        ?body_timeout
        ?write_timeout
        ?close_timeout
        ?date
        ?stop
        ?grace
        ~request_handler
        ~error_handler
    in
    fun fd client_addr ->
      let stopped =
        match stop with
        | None -> []
        | Some stop ->
          [ Miou.async (fun () ->
              (match Miou.Computation.await stop with
              | Error (exn, bt) when Miou.Computation.is_running stop ->
                Printexc.raise_with_backtrace exn bt
              | Ok () | Error _ -> ());
              `Stopped)
          ]
      in
      let timer =
        match
          Ache.Ache_private.Server_timeouts.handshake_limit
            idle_timeout
            head_timeout
        with
        | None -> []
        | Some seconds ->
          let at = Ache.Ache_private.Clock.monotonic () +. seconds in
          [ Miou.async (fun () ->
              sleep_until at;
              `Timeout)
          ]
      in
      match
        Miou.await_first
          ((Miou.async (fun () -> `Socket (server_of_fd tls fd)) :: timer)
          @ stopped)
      with
      | Ok (`Socket socket) ->
        Option.iter
          (fun seconds -> socket.bound <- within seconds)
          (Option.value
             write_timeout
             ~default:Ache.Ache_private.Server_timeouts.default_write);
        handler socket client_addr
      | Ok `Stopped -> ()
      | Ok `Timeout ->
        on_handshake_error client_addr (Failure "TLS handshake timeout")
      | Error exn -> on_handshake_error client_addr exn
end

module Client = struct
  type socket = Io.socket

  type t =
    { client : Client.t
    ; socket : socket
    }

  let create_connection ?config socket =
    { client = Client.create_connection ?config socket; socket }

  let create_connection_with_fd ?config ~tls ~peer fd =
    create_connection ?config (client_of_fd tls ~peer fd)

  let request
        t
        ?flush_headers_immediately
        request
        ~error_handler
        ~response_handler
    =
    Client.request
      t.client
      ?flush_headers_immediately
      request
      ~error_handler
      ~response_handler:(fun response body ->
        if Tls_session.close_delimited request response
        then t.socket.close_delimited <- true;
        response_handler response body)

  let shutdown t = Client.shutdown t.client
  let is_closed t = Client.is_closed t.client
  let upgrade t impl = Client.upgrade t.client impl
end
