exception Truncated
exception Tls_failure = Tls_session.Tls_failure

type flow = [ Eio.Flow.two_way_ty | Eio.Resource.close_ty ] Eio.Resource.t

(* [0] at the end of the TCP input. *)
let read_tcp tcp session buffer =
  match Eio.Flow.single_read tcp buffer with
  | n -> n
  | exception (End_of_file | Eio.Io (Eio.Net.E (Connection_reset _), _)) ->
    Tls_session.set_tcp_eof session;
    0

let pull tcp input session ~feed =
  match
    read_tcp tcp session (Cstruct.of_bigarray (Tls_input.read_buffer input))
  with
  | 0 -> ()
  | n -> feed (Tls_input.received input session n)

(* The session needs input: reads the TCP flow once, and returns the length of
   the data that went to [buf]. *)
let read_input tcp input session ~feed (buf : Cstruct.t) =
  match Tls_input.in_place input ~len:buf.len with
  | None ->
    pull tcp input session ~feed;
    0
  | Some skip ->
    let n = read_tcp tcp session (Cstruct.shift buf skip) in
    let length, result =
      Tls_input.decrypt input session buf.buffer ~off:buf.off ~skip n
    in
    feed result;
    length

(* The client side: a TLS session driven by [Tls.Engine] on the TCP flow, so
   that an idle connection can read the records that wait without blocking (see
   [input_waiting]). *)
module Client_flow = struct
  type t =
    { tcp : flow
    ; fd : Eio_unix.Fd.t option (* non-blocking *)
    ; session : Tls_session.t
    ; input : Tls_input.t
    ; records : Tls_output.t
    ; output : string Queue.t
    ; mutable writing : bool
    ; written : Eio.Condition.t
    ; mutable close_delimited : bool
    }

  (* Records go out in the order the engine made them, from one fiber at a time:
     the fiber that holds the writer slot writes the engine's answers before [f]
     encrypts. A fiber whose records another fiber is writing waits for it. *)
  let rec exclusive t f =
    if t.writing
    then (
      Eio.Condition.await_no_mutex t.written;
      (exclusive [@tailcall]) t f)
    else (
      t.writing <- true;
      Fun.protect
        ~finally:(fun () ->
          t.writing <- false;
          Eio.Condition.broadcast t.written)
        (fun () ->
           while not (Queue.is_empty t.output) do
             Eio.Flow.copy_string (Queue.pop t.output) t.tcp
           done;
           f ()))

  let flush t = if not (Queue.is_empty t.output) then exclusive t ignore

  let send t data =
    Queue.push data t.output;
    flush t

  let send_ignoring_errors t data =
    try send t data with Eio.Cancel.Cancelled _ as exn -> raise exn | _ -> ()

  let feed t = function
    | Ok response -> Option.iter (send_ignoring_errors t) response
    | Error (failure, response) ->
      send_ignoring_errors t response;
      raise (Tls_failure failure)

  let ended t = Tls_session.ended t.session

  let handshake ~fd tcp state ~init =
    let t =
      { tcp
      ; fd
      ; session = Tls_session.create state
      ; input = Tls_input.create ()
      ; records = Tls_output.create ()
      ; output = Queue.create ()
      ; writing = false
      ; written = Eio.Condition.create ()
      ; close_delimited = false
      }
    in
    send t init;
    while Tls.Engine.handshake_in_progress (Tls_session.state t.session) do
      if ended t then raise End_of_file;
      pull t.tcp t.input t.session ~feed:(feed t)
    done;
    t

  (* An idle connection: without blocking, read the TCP bytes that wait and give
     them to the TLS engine. Response bytes other than CR and LF, a close_notify
     or the end of TCP mean that the connection must not be reused (undici
     GHSA-35p6-xmwp-9g52). Decrypted bytes stay for the next read; a session
     ticket or a key update is not input. Reading stops at the first response
     byte. Without a non-blocking descriptor ([eio_linux]) only the records that
     reads returned are looked at. *)
  let input_waiting t () =
    let poll =
      Tls_input.poll t.input t.session ~ready:(fun () -> true) ~feed:(feed t)
    in
    match
      Option.iter (fun fd -> Eio_unix.Fd.use fd ~if_closed:ignore poll) t.fd
    with
    | () | (exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _)) ->
      Tls_session.waiting t.session
    | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
    | exception _ -> true

  let read_methods = []

  let rec single_read t (buf : Cstruct.t) =
    match Tls_session.status t.session ~close_delimited:t.close_delimited with
    | `Data -> Tls_session.read t.session buf.buffer ~off:buf.off ~len:buf.len
    | `Eof -> raise End_of_file
    | `Truncated -> raise Truncated
    | `Need_input ->
      (match read_input t.tcp t.input t.session ~feed:(feed t) buf with
      | 0 -> (single_read [@tailcall]) t buf
      | n -> n)

  let single_write t bufs =
    exclusive t (fun () ->
      match
        Tls_output.encrypt
          t.records
          t.session
          (List.map
             (fun ({ buffer; off; len } : Cstruct.t) ->
                { Ache.Iovec.buffer; off; len })
             bufs)
      with
      | `Closed -> raise End_of_file
      | `Not_ready -> invalid_arg "Ache_eio_tls: the TLS session is not ready"
      | `Records (length, 0) -> length
      | `Records (length, n) ->
        Eio.Flow.write
          t.tcp
          [ Cstruct.of_bigarray (Tls_output.buffer t.records) ~off:0 ~len:n ];
        length)

  let copy t ~src = Eio.Flow.Pi.simple_copy ~single_write t ~src

  (* [`All] stops the connection at once, maybe because a write is stuck: it
     sends close_notify only if no write is in progress. *)
  let shutdown t command =
    match command with
    | `Receive -> ()
    | `Send -> Option.iter (send t) (Tls_session.close_notify t.session)
    | `All ->
      (match Tls_session.close_notify t.session with
      | Some data when (not t.writing) && Queue.is_empty t.output -> send t data
      | Some _ | None -> ())

  let close t = Eio.Resource.close t.tcp
end

(* The server side: a TLS session driven by [Tls.Engine] on the TCP flow. *)
module Server_flow = struct
  let buffer_size = Tls_input.read_size

  type t =
    { tcp : flow
    ; mutable bound : (unit -> unit) -> unit
    ; session : Tls_session.t
    ; input : Tls_input.t
    ; mutable output : Cstruct.t
    ; records : string Queue.t
    ; mutable writing : bool
    ; written : Eio.Condition.t
    ; mutable broken : bool
    ; mutable ktls : int (* x10: fd with kernel TX, or -1 *)
    }

  external ktls_tx : int -> string -> string -> int64 -> int
    = "ache_x10_ktls_tx"

  external cork : int -> bool -> unit = "ache_x10_cork"

  let ktls_on = Sys.getenv_opt "ACHE_KTLS" = Some "1"
  let cork_on = Sys.getenv_opt "ACHE_KTLS_CORK" = Some "1"

  let mark_broken t =
    t.broken <- true;
    Queue.clear t.records

  let break t exn =
    mark_broken t;
    raise exn

  let write_records t data =
    let rec write off =
      let n = Int.min (Cstruct.length t.output) (String.length data - off) in
      if n > 0
      then (
        Cstruct.blit_from_string data off t.output 0 n;
        Eio.Flow.write t.tcp [ Cstruct.sub t.output 0 n ];
        (write [@tailcall]) (off + n))
    in
    try write 0 with exn -> break t exn

  let drain t =
    while not (Queue.is_empty t.records) do
      write_records t (Queue.pop t.records)
    done

  let exclusive t f =
    t.writing <- true;
    Fun.protect
      ~finally:(fun () ->
        t.writing <- false;
        Eio.Condition.broadcast t.written)
      f

  let await_writer t =
    try Eio.Condition.await_no_mutex t.written with exn -> break t exn

  let rec flush t =
    if not (Queue.is_empty t.records)
    then
      if t.writing
      then (
        await_writer t;
        if t.broken then raise End_of_file else (flush [@tailcall]) t)
      else exclusive t (fun () -> drain t)

  let ignoring_errors f =
    try f () with Eio.Cancel.Cancelled _ as exn -> raise exn | _ -> ()

  let send t data =
    if t.broken then raise End_of_file;
    Queue.push data t.records;
    flush t

  external send_dontwait :
     Unix.file_descr
    -> string
    -> int
    -> int
    -> int
    = "ache_eio_tls_send_dontwait"

  (* A socket of eio_linux is in blocking mode: MSG_DONTWAIT keeps this write
     from waiting. *)
  let write_at_once t data =
    if t.writing || not (Queue.is_empty t.records)
    then data
    else
      match Eio_unix.Resource.fd_opt t.tcp with
      | None -> data
      | Some fd ->
        let len = String.length data in
        (match
           Eio_unix.Fd.use
             fd
             ~if_closed:(fun () -> -1)
             (fun fd -> send_dontwait fd data 0 len)
         with
        | -1 -> data
        | n -> String.sub data n (len - n)
        | exception Unix.Unix_error _ -> data)

  let bounded t f =
    try t.bound f with
    | Eio.Time.Timeout ->
      mark_broken t;
      Tls_session.abort t.session

  let feed t = function
    | Ok response ->
      Option.iter
        (fun data ->
           ignoring_errors (fun () -> bounded t (fun () -> send t data)))
        response
    | Error (failure, alert) ->
      if not t.broken
      then (
        Queue.push alert t.records;
        t.broken <- true;
        ignoring_errors (fun () -> bounded t (fun () -> flush t)));
      raise (Tls_failure failure)

  let handshake ~bound tcp config =
    let t =
      { tcp
      ; bound = (fun f -> f ())
      ; session = Tls_session.create (Tls.Engine.server config)
      ; input = Tls_input.create ()
      ; output = Cstruct.create buffer_size
      ; records = Queue.create ()
      ; writing = false
      ; written = Eio.Condition.create ()
      ; broken = false
      ; ktls = -1
      }
    in
    while Tls.Engine.handshake_in_progress (Tls_session.state t.session) do
      if Tls_session.ended t.session then raise End_of_file;
      pull t.tcp t.input t.session ~feed:(feed t)
    done;
    (if ktls_on && Queue.is_empty t.records
     then
       match
         ( Tls.Engine.ktls_tx_13 (Tls_session.state t.session)
         , Eio_unix.Resource.fd_opt t.tcp )
       with
       | Some (key, nonce, seq), Some fd ->
         let ufd : int = Eio_unix.Fd.use_exn "ktls" fd (fun u -> (Obj.magic (u : Unix.file_descr) : int)) in
         (match ktls_tx ufd key nonce seq with
          | 0 -> t.ktls <- ufd
          | e -> Printf.eprintf "ktls_tx failed: %d\n%!" e)
       | _ -> prerr_endline "ktls: no keys or fd");
    t.bound <- bound;
    t

  let read_methods = []

  let rec single_read t (buf : Cstruct.t) =
    match Tls_session.status t.session ~close_delimited:false with
    | `Data -> Tls_session.read t.session buf.buffer ~off:buf.off ~len:buf.len
    | `Eof | `Truncated -> raise End_of_file
    | `Need_input ->
      (match read_input t.tcp t.input t.session ~feed:(feed t) buf with
      | 0 -> (single_read [@tailcall]) t buf
      | n -> n)

  (* Records are encrypted while this fiber holds the writer slot, so the
     records the engine made before go out first. One TCP write per record cost
     13 % more kernel instructions than this on 64 KiB responses. *)
  let max_records = 4

  let rec send_data t bufs =
    if t.broken then raise End_of_file;
    let length = Cstruct.lenv bufs in
    if length = 0
    then 0
    else if t.ktls >= 0
    then (
      let c = cork_on && length > 0x4000 in
      if c then cork t.ktls true;
      (try Eio.Flow.write t.tcp bufs with
       | exn ->
         if c then cork t.ktls false;
         break t exn);
      if c then cork t.ktls false;
      length)
    else if t.writing
    then (
      await_writer t;
      (send_data [@tailcall]) t bufs)
    else
      exclusive t (fun () ->
        drain t;
        if
          Cstruct.length t.output < max_records * buffer_size && length > 0x4000
        then t.output <- Cstruct.create (max_records * buffer_size);
        let rec fill iovecs pos taken =
          match
            Tls_session.send_into
              t.session
              iovecs
              t.output.buffer
              ~off:(t.output.off + pos)
              ~len:(Cstruct.length t.output - pos)
          with
          | `Closed -> raise End_of_file
          | `Not_ready ->
            invalid_arg "Ache_eio_tls: the TLS session is not ready"
          | `Records (n, written) ->
            let pos = pos + written
            and taken = taken + n in
            if taken < length && Cstruct.length t.output - pos >= buffer_size
            then fill (Ache.Iovec.shiftv iovecs n) pos taken
            else pos, taken
        in
        let n, taken =
          fill
            (List.map
               (fun ({ buffer; off; len } : Cstruct.t) ->
                  { Ache.Iovec.buffer; off; len })
               bufs)
            0
            0
        in
        (try Eio.Flow.write t.tcp [ Cstruct.sub t.output 0 n ] with
        | exn -> break t exn);
        drain t;
        taken)

  let single_write = send_data
  let copy t ~src = Eio.Flow.Pi.simple_copy ~single_write t ~src

  let shutdown t = function
    | `Receive -> Eio.Flow.shutdown t.tcp `Receive
    | `Send | `All when t.ktls >= 0 -> ()
    | `Send when t.broken -> ()
    | `Send ->
      Option.iter
        (fun data ->
           match write_at_once t data with
           | "" -> ()
           | rest -> bounded t (fun () -> send t rest))
        (Tls_session.close_notify t.session)
    | `All ->
      (match Tls_session.close_notify t.session with
      | Some data when not t.broken -> ignore (write_at_once t data : string)
      | Some _ | None -> ())

  let close t = Eio.Resource.close t.tcp
end

type (_, _, _) Eio.Resource.pi +=
  | Epoch :
      ( 't
        , 't -> (Tls.Core.epoch_data, unit) result
        , [> `Ache_tls ] )
        Eio.Resource.pi

let two_way
      (type t)
      (module Tls_flow : Eio.Flow.Pi.TWO_WAY with type t = t)
      close
  =
  Eio.Resource.handler
    (Eio.Resource.bindings (Eio.Flow.Pi.two_way (module Tls_flow))
    @ [ H (Eio.Resource.Close, close) ])

let client_handler = two_way (module Client_flow) Client_flow.close

let server_handler =
  Eio.Resource.handler
    (Eio.Resource.bindings (Eio.Flow.Pi.two_way (module Server_flow))
    @ [ H (Eio.Resource.Close, Server_flow.close)
      ; H
          ( Epoch
          , fun (t : Server_flow.t) ->
              Tls.Engine.epoch (Tls_session.state t.session) )
      ])

type socket =
  [ `Ache_tls | Eio.Flow.two_way_ty | Eio.Resource.close_ty ] Eio.Resource.t

let server_of_flow tls tcp : socket =
  let t = Server_flow.handshake ~bound:(fun f -> f ()) (tcp :> flow) tls in
  Eio.Resource.T (t, server_handler)

let epoch (Eio.Resource.T (t, ops) : socket) = Eio.Resource.get ops Epoch t

type peer = Tls_session.peer

module Client = struct
  type t =
    { client : Ache_eio.Client.t
    ; flow : Client_flow.t
    }

  let non_blocking fd =
    match Eio_unix.Fd.is_blocking fd with
    | blocking -> not blocking
    | exception _ -> false

  let create_connection ?config ~sw ~tls ~(peer : peer) flow =
    let config_tls = Tls_session.client_config tls peer in
    let fd =
      match Eio_unix.Resource.fd_opt flow with
      | Some fd when non_blocking fd -> Some fd
      | Some _ | None -> None
    in
    let state, init = Tls.Engine.client config_tls in
    let tls_flow = Client_flow.handshake ~fd (flow :> flow) state ~init in
    let resource : flow = Eio.Resource.T (tls_flow, client_handler) in
    { client =
        Ache_eio.Client.create_connection
          ?config
          ~input_waiting:(Client_flow.input_waiting tls_flow)
          ~sw
          resource
    ; flow = tls_flow
    }

  let request
        t
        ?flush_headers_immediately
        request
        ~error_handler
        ~response_handler
    =
    Ache_eio.Client.request
      t.client
      ?flush_headers_immediately
      request
      ~error_handler
      ~response_handler:(fun response body ->
        if Tls_session.close_delimited request response
        then t.flow.close_delimited <- true;
        response_handler response body)

  let shutdown t = Ache_eio.Client.shutdown t.client
  let is_closed t = Ache_eio.Client.is_closed t.client
  let upgrade t impl = Ache_eio.Client.upgrade t.client impl
end

module Server = struct
  let create_connection_handler
        ?config
        ?clock
        ?(idle_timeout = Ache.Ache_private.Server_timeouts.default_idle)
        ?(head_timeout = Ache.Ache_private.Server_timeouts.default_head)
        ?close_timeout
        ?body_timeout
        ?write_timeout
        ?date
        ?stop
        ?grace
        ?(on_handshake_error =
          fun (_ : Eio.Net.Sockaddr.stream) (_ : exn) -> ())
        ~tls
        ~request_handler
        ~error_handler
    =
    Tls_session.check_server_config
      ~caller:"Ache_eio_tls.Server.create_connection_handler"
      tls;
    let handler =
      Ache_eio.Server.create_connection_handler
        ?config
        ?clock
        ~idle_timeout
        ~head_timeout
        ?close_timeout
        ?body_timeout
        ?write_timeout
        ?date
        ?stop
        ?grace
        ~request_handler
        ~error_handler
    in
    let limit =
      Ache.Ache_private.Server_timeouts.handshake_limit
        idle_timeout
        head_timeout
    in
    let within limit f =
      match clock, limit with
      | Some clock, Some seconds -> Eio.Time.with_timeout_exn clock seconds f
      | None, Some seconds ->
        Eio.Fiber.first
          (fun () ->
             Eio_unix.sleep seconds;
             raise Eio.Time.Timeout)
          f
      | _, None -> f ()
    in
    let bound =
      within
        (Option.value
           write_timeout
           ~default:Ache.Ache_private.Server_timeouts.default_write)
    in
    fun tcp client_addr ->
      let handshake () =
        within limit (fun () -> Server_flow.handshake ~bound (tcp :> flow) tls)
      in
      let flow =
        match
          match stop with
          | None -> Some (handshake ())
          | Some stop when Eio.Promise.is_resolved stop -> None
          | Some stop ->
            Eio.Fiber.first
              (fun () -> Some (handshake ()))
              (fun () ->
                 Eio.Promise.await stop;
                 None)
        with
        | flow -> flow
        | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
        | exception exn ->
          on_handshake_error client_addr exn;
          None
      in
      Option.iter
        (fun flow ->
           handler
             (Eio.Resource.T (flow, server_handler) : socket :> flow)
             client_addr)
        flow
end
