open Lwt.Infix

exception Truncated
exception Tls_failure = Tls_session.Tls_failure

let () = Mirage_crypto_rng_unix.use_default ()

(* A TLS session driven by [Tls.Engine] on the file descriptor, so that an idle
   client can read the records that wait without blocking (see
   [input_waiting]). *)
type socket =
  { fd : Lwt_unix.file_descr
  ; session : Tls_session.t
  ; input : Tls_input.t
  ; output : Tls_output.t
  ; answers_out : string Queue.t
  ; writing : Lwt_mutex.t
  ; mutable close_delimited : bool
  ; mutable broken : bool
  ; mutable answers : int
  ; mutable written : int
  ; mutable answering : unit Lwt.t
  ; mutable answer_timeout : Ache_lwt.Timeout.t option
  ; mutable start_answer_timeout : unit -> unit
  }

let create fd state =
  { fd
  ; session = Tls_session.create state
  ; input = Tls_input.create ()
  ; output = Tls_output.create ()
  ; answers_out = Queue.create ()
  ; writing = Lwt_mutex.create ()
  ; close_delimited = false
  ; broken = false
  ; answers = 0
  ; written = 0
  ; answering = Lwt.return_unit
  ; answer_timeout = None
  ; start_answer_timeout = ignore
  }

let close_fd fd =
  match Lwt_unix.state fd with
  | Closed -> Lwt.return_unit
  | _ ->
    (try Lwt_unix.shutdown fd SHUTDOWN_ALL with Unix.Unix_error _ -> ());
    Lwt.catch (fun () -> Lwt_unix.close fd) (fun _ -> Lwt.return_unit)

let progress t n =
  match t.answer_timeout with
  | Some timeout when t.answers > 0 && not t.broken ->
    t.written <- t.written + n;
    if t.written >= Ache.Ache_private.Server_timeouts.progress_bytes
    then (
      t.written <- 0;
      Ache_lwt.Timeout.set timeout)
  | Some _ | None -> ()

let write_string t data =
  let rec write off =
    if off = String.length data
    then Lwt.return_unit
    else
      Lwt_unix.write_string t.fd data off (String.length data - off)
      >>= fun n ->
      progress t n;
      write (off + n)
  in
  write 0

let write_output t len =
  let buffer = Tls_output.buffer t.output in
  let rec write off =
    if off = len
    then Lwt.return_unit
    else
      Lwt_bytes.write t.fd buffer off (len - off) >>= fun n ->
      progress t n;
      write (off + n)
  in
  write 0

let rec drain t =
  match Queue.take_opt t.answers_out with
  | None -> Lwt.return_unit
  | Some data -> write_string t data >>= fun () -> drain t

(* Records go out in the order the engine made them: an answer of the engine
   goes into [answers_out] in the same step as the engine call that made it, and
   the holder of [writing] writes those answers before it encrypts. *)
let exclusive t f =
  Lwt_mutex.with_lock t.writing (fun () ->
    if t.broken
    then (
      Queue.clear t.answers_out;
      Lwt.fail End_of_file)
    else drain t >>= f)

let send t data =
  Queue.push data t.answers_out;
  exclusive t Lwt.return

let break t =
  if not t.broken
  then (
    t.broken <- true;
    Queue.clear t.answers_out;
    Tls_session.abort t.session;
    if Lwt_unix.state t.fd = Lwt_unix.Opened
    then try Lwt_unix.shutdown t.fd SHUTDOWN_ALL with Unix.Unix_error _ -> ())

let answer t data =
  if t.broken
  then Lwt.return_unit
  else
    let sent = send t data in
    match Lwt.state sent with
    | Lwt.Return () | Lwt.Fail _ -> sent
    | Lwt.Sleep ->
      if Option.is_none t.answer_timeout then t.start_answer_timeout ();
      (match t.answer_timeout with
      | Some timeout when t.answers = 0 ->
        t.written <- 0;
        Ache_lwt.Timeout.set timeout
      | Some _ | None -> ());
      t.answers <- t.answers + 1;
      Lwt.finalize
        (fun () -> sent)
        (fun () ->
           t.answers <- t.answers - 1;
           if t.answers = 0
           then Option.iter Ache_lwt.Timeout.stop t.answer_timeout;
           Lwt.return_unit)

(* The reader waits for [answering] before it reads more, so that answers cannot
   pile up behind a client that does not read them. *)
let send_ignoring_errors t data =
  let sent = answer t data in
  if Lwt.is_sleeping sent
  then t.answering <- Lwt.catch (fun () -> sent) (fun _ -> Lwt.return_unit)

let bound_answers ?clock t seconds =
  t.start_answer_timeout <-
    (fun () ->
      let timeout = Ache_lwt.Timeout.create ?clock seconds in
      t.answer_timeout <- Some timeout;
      Lwt.async (fun () ->
        Ache_lwt.Timeout.expired timeout >|= fun () -> break t))

let feed t = function
  | Ok response -> Option.iter (send_ignoring_errors t) response
  | Error (failure, response) ->
    send_ignoring_errors t response;
    raise (Tls_failure failure)

let read_tcp t buffer off len =
  t.answering >>= fun () ->
  Lwt.catch
    (fun () -> Lwt_bytes.read t.fd buffer off len)
    (function
      | Unix.Unix_error ((EBADF | ECONNRESET | ENOTCONN | EPIPE), _, _) ->
        Lwt.return 0
      | exn -> Lwt.fail exn)

let pull t =
  read_tcp t (Tls_input.read_buffer t.input) 0 Tls_input.read_size >|= function
  | 0 -> Tls_session.set_tcp_eof t.session
  | n -> feed t (Tls_input.received t.input t.session n)

let ended t = Tls_session.ended t.session

let handshake fd state ~init =
  let t = create fd state in
  Lwt.catch
    (fun () ->
       Option.iter (send_ignoring_errors t) init;
       let rec loop () =
         if not (Tls.Engine.handshake_in_progress (Tls_session.state t.session))
         then Lwt.return t
         else if ended t
         then Lwt.fail End_of_file
         else pull t >>= loop
       in
       loop ())
    (fun exn -> close_fd fd >>= fun () -> Lwt.fail exn)

let server_of_fd config fd =
  Lwt.wrap (fun () ->
    Tls_session.check_server_config ~caller:"Ache_lwt_tls.server_of_fd" config;
    Tls.Engine.server config)
  >>= fun state -> handshake fd state ~init:None

type peer = Tls_session.peer

let client_of_fd config ~(peer : peer) fd =
  let state, init = Tls.Engine.client (Tls_session.client_config config peer) in
  handshake fd state ~init:(Some init)

(* An idle client connection: without blocking, read the TCP bytes that wait and
   give them to the TLS engine. Response bytes other than CR and LF, a
   close_notify or the end of TCP mean that the connection must not be reused
   (undici GHSA-35p6-xmwp-9g52). Decrypted bytes stay for the next read; a
   session ticket or a key update is not input. Reading stops at the first
   response byte. A blocking descriptor may be read by a Lwt thread at the same
   time: only the bytes that reads returned are looked at then. *)
let input_waiting t =
  let fd = Lwt_unix.unix_file_descr t.fd in
  let ready () = not (Lwt.is_sleeping t.answering) in
  match
    if
      Lwt_unix.state t.fd = Lwt_unix.Opened
      &&
      match Lwt.state (Lwt_unix.blocking t.fd) with
      | Lwt.Return false -> true
      | Lwt.Return true | Lwt.Fail _ | Lwt.Sleep -> false
    then Tls_input.poll t.input t.session ~ready ~feed:(feed t) fd
  with
  | () | (exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _)) ->
    Tls_session.waiting t.session
  | exception (Unix.Unix_error _ | Tls_failure _) -> true

let epoch t = Tls.Engine.epoch (Tls_session.state t.session)

module Io = struct
  type nonrec socket = socket
  type addr = Unix.sockaddr

  let rec read t buffer ~off ~len =
    match Tls_session.status t.session ~close_delimited:t.close_delimited with
    | `Data -> Lwt.return (Tls_session.read t.session buffer ~off ~len)
    | `Eof -> Lwt.fail End_of_file
    | `Truncated -> Lwt.fail Truncated
    | `Need_input ->
      (match Tls_input.in_place t.input ~len with
      | None -> pull t >>= fun () -> read t buffer ~off ~len
      | Some skip ->
        read_tcp t buffer (off + skip) (len - skip) >>= fun n ->
        if n = 0 then Tls_session.set_tcp_eof t.session;
        let length, result =
          Tls_input.decrypt t.input t.session buffer ~off ~skip n
        in
        feed t result;
        if length > 0 then Lwt.return length else read t buffer ~off ~len)

  let writev t iovecs =
    Lwt.catch
      (fun () ->
         exclusive t (fun () ->
           match Tls_output.encrypt t.output t.session iovecs with
           | `Closed -> Lwt.return `Closed
           | `Not_ready ->
             Lwt.fail_invalid_arg "Ache_lwt_tls: the TLS session is not ready"
           | `Records (length, n) -> write_output t n >|= fun () -> `Ok length))
      (function
        | End_of_file
        | Unix.Unix_error ((EBADF | EPIPE | ECONNRESET | ENOTCONN), _, _) ->
          Lwt.return `Closed
        | exn -> Lwt.fail exn)

  let shutdown_receive t =
    if Lwt_unix.state t.fd <> Lwt_unix.Closed
    then
      try Lwt_unix.shutdown t.fd Unix.SHUTDOWN_RECEIVE with
      | Unix.Unix_error _ -> ()

  (* close_notify, then the end of the TCP output, after the writes in
     progress. *)
  let shutdown_send t =
    if Lwt_unix.state t.fd = Lwt_unix.Opened
    then
      Option.iter
        (fun data ->
           Lwt.async (fun () ->
             Lwt.catch
               (fun () ->
                  answer t data >|= fun () ->
                  if Lwt_unix.state t.fd = Lwt_unix.Opened
                  then Lwt_unix.shutdown t.fd Unix.SHUTDOWN_SEND)
               (fun (_ : exn) -> Lwt.return_unit)))
        (Tls_session.close_notify t.session)

  (* close_notify goes out only if it does not wait: not behind a write in
     progress, and in one write that does not block. *)
  let close t =
    Option.iter Ache_lwt.Timeout.stop t.answer_timeout;
    let writable =
      (not t.broken)
      && (not (Lwt_mutex.is_locked t.writing))
      && Lwt_unix.state t.fd = Lwt_unix.Opened
    in
    t.broken <- true;
    (match Tls_session.close_notify t.session with
    | Some data when writable ->
      (try
         ignore
           (Unix.single_write_substring
              (Lwt_unix.unix_file_descr t.fd)
              data
              0
              (String.length data)
            : int)
       with
      | Unix.Unix_error _ -> ())
    | Some _ | None -> ());
    close_fd t.fd
end

include
  Ache_lwt.Make_with_idle_check
    (Io)
    (struct
      let input_waiting = input_waiting
    end)

module Server = struct
  include Server

  let create_connection_handler_with_fd
        ?(on_handshake_error = fun (_ : Unix.sockaddr) (_ : exn) -> ())
        ?config
        ?clock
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
        fd
        client_addr
    =
    List.iter
      (Option.iter (fun seconds ->
         if not (seconds > 0.)
         then
           invalid_arg
             "Ache_lwt_tls.Server.create_connection_handler_with_fd: a timeout \
              must be positive"))
      [ idle_timeout; head_timeout; grace ];
    List.iter
      (Option.iter
         (Option.iter (fun seconds ->
            if not (seconds > 0.)
            then
              invalid_arg
                "Ache_lwt_tls.Server.create_connection_handler_with_fd: a \
                 timeout must be positive")))
      [ body_timeout; write_timeout; close_timeout ];
    Tls_session.check_server_config
      ~caller:"Ache_lwt_tls.Server.create_connection_handler_with_fd"
      tls;
    match stop with
    | Some stop when not (Lwt.is_sleeping stop) -> close_fd fd
    | _ ->
      let handshake = server_of_fd tls fd in
      let handshake =
        match
          Ache.Ache_private.Server_timeouts.handshake_limit
            idle_timeout
            head_timeout
        with
        | None -> handshake
        | Some seconds ->
          let timer = Ache_lwt.Timeout.create ?clock seconds in
          Ache_lwt.Timeout.set timer;
          Lwt.finalize
            (fun () ->
               Lwt.pick
                 [ handshake
                 ; ( Ache_lwt.Timeout.expired timer >>= fun () ->
                     Lwt.fail Lwt_unix.Timeout )
                 ])
            (fun () ->
               Ache_lwt.Timeout.stop timer;
               Lwt.return_unit)
      in
      (* A handshake in progress at [stop] is closed, as an idle connection. *)
      Option.iter
        (fun stop ->
           Lwt.on_termination
             (Lwt.choose [ stop; Lwt.map ignore handshake ])
             (fun () ->
                if Lwt.is_sleeping handshake
                then Lwt.async (fun () -> close_fd fd)))
        stop;
      Lwt.try_bind
        (fun () -> handshake)
        (fun socket ->
           Option.iter
             (bound_answers ?clock socket)
             (Option.value
                write_timeout
                ~default:Ache.Ache_private.Server_timeouts.default_write);
           create_connection_handler
             ?config
             ?clock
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
             socket
             client_addr)
        (fun exn ->
           close_fd fd >|= fun () ->
           match stop with
           | Some stop when not (Lwt.is_sleeping stop) -> ()
           | _ -> on_handshake_error client_addr exn)
end

module Client = struct
  type socket = Io.socket

  type t =
    { client : Client.t
    ; socket : socket
    }

  let create_connection ?config socket =
    Client.create_connection ?config socket >|= fun client -> { client; socket }

  let create_connection_with_fd ?config ~tls ~peer fd =
    client_of_fd tls ~peer fd >>= create_connection ?config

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
