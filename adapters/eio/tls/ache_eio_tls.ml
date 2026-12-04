exception Truncated

type flow = [ Eio.Flow.two_way_ty | Eio.Resource.close_ty ] Eio.Resource.t

(* The client side: a TLS session driven by [Tls.Engine] on the TCP flow, so
   that an idle connection can read the records that wait without blocking (see
   [input_waiting]). *)
module Client_flow = struct
  type t =
    { tcp : flow
    ; fd : Eio_unix.Fd.t option (* non-blocking *)
    ; session : Tls_session.t
    ; read : Cstruct.t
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
      exclusive t f)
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
      raise
        (match failure with
        | `Alert alert -> Tls_eio.Tls_alert alert
        | failure -> Tls_eio.Tls_failure failure)

  let pull t =
    match Eio.Flow.single_read t.tcp t.read with
    | n -> feed t (Tls_input.received t.input t.session n)
    | exception (End_of_file | Eio.Io (Eio.Net.E (Connection_reset _), _)) ->
      Tls_session.set_tcp_eof t.session

  let ended t = Tls_session.ended t.session

  let handshake ~fd tcp state ~init =
    let input = Tls_input.create () in
    let t =
      { tcp
      ; fd
      ; session = Tls_session.create state
      ; read = Cstruct.of_bigarray (Tls_input.read_buffer input)
      ; input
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
      pull t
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
      pull t;
      single_read t buf

  let single_write t bufs =
    exclusive t (fun () ->
      match
        Tls_output.encrypt
          t.records
          t.session
          (List.map
             (fun ({ buffer; off; len } : Cstruct.t) ->
                { Ache.IOVec.buffer; off; len })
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

(* The server side: a TLS session driven by [Tls.Engine] on the TCP flow.
   tls-eio 2.1.5 reads TCP 4 KiB at a time and writes through
   [Eio.Flow.copy_string], which eio 1.7 splits into 4 KiB writes. *)
module Server_flow = struct
  (* The largest TLS 1.2 record: a 5-byte header and up to 2^14 + 2048 bytes
     (RFC 5246 §6.2.3). *)
  let input_size = 5 + 0x4000 + 0x800

  (* A TLS 1.3 record: a 5-byte header and up to 2^14 + 256 bytes (RFC 8446
     §5.2). *)
  let buffer_size = 5 + 0x4000 + 0x100

  type t =
    { tcp : flow
    ; mutable bound : (unit -> unit) -> unit
    ; session : Tls_session.t
    ; input : Cstruct.t
    ; window : Cstruct.t
    ; mutable filled : int
    ; mutable spare : Bytes.t
    ; mutable output : Cstruct.t
    ; records : string Queue.t
    ; mutable ktls : Eio_unix.Fd.t option
    ; mutable writing : bool
    ; written : Eio.Condition.t
    ; mutable broken : bool
    }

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
        write (off + n))
    in
    try write 0 with exn -> break t exn

  external ktls_set :
     Unix.file_descr
    -> ulp:bool
    -> rx:bool
    -> string
    -> unit
    = "ache_eio_tls_ktls_set"

  external ktls_send :
     Unix.file_descr
    -> int
    -> string
    -> int
    -> int
    -> int
    = "ache_eio_tls_ktls_send"

  let offload_tx session fd =
    match Tls.Engine.Ktls.offload Tx (Tls_session.state session) with
    | Error _ -> false
    | Ok (state, keys) ->
      (match
         Eio_unix.Fd.use_exn "setsockopt" fd (fun fd ->
           ktls_set fd ~ulp:true ~rx:false (Tls.Engine.Ktls.crypto_info keys))
       with
      | () ->
        session.Tls_session.state <- state;
        true
      | exception Unix.Unix_error _ -> false)

  let send_record fd typ data off len =
    Eio_unix.Fd.use_exn "sendmsg" fd (fun fd ->
      let rec send off len =
        if len > 0
        then
          match ktls_send fd typ data off len with
          | -1 ->
            Eio_unix.await_writable fd;
            send off len
          | n when n = len -> ()
          | n when typ = 23 -> send (off + n) (len - n)
          | _ -> raise End_of_file
      in
      send off len)

  (* Linux 6.12 cannot change the keys of a kTLS socket: a second setsockopt
     TLS_TX fails with EBUSY. *)
  let write_ktls_records t fd data =
    let close () =
      (try Eio.Flow.shutdown t.tcp `All with _ -> ());
      raise End_of_file
    in
    let rec write off =
      if off < String.length data
      then (
        let typ = Char.code data.[off] in
        let len = String.get_uint16_be data (off + 3) in
        if typ = 20 || (typ = 22 && len > 0 && Char.code data.[off + 5] = 24)
        then close ();
        send_record fd typ data (off + 5) len;
        write (off + 5 + len))
    in
    write 0;
    if Tls.Engine.Ktls.rekey_needed Tx (Tls_session.state t.session)
    then close ()

  let write_output t data =
    match t.ktls with
    | None -> write_records t data
    | Some fd -> (try write_ktls_records t fd data with exn -> break t exn)

  let drain t =
    while not (Queue.is_empty t.records) do
      write_output t (Queue.pop t.records)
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
        if t.broken then raise End_of_file else flush t)
      else exclusive t (fun () -> drain t)

  let rec send_plain t bufs =
    if t.broken then raise End_of_file;
    if t.writing
    then (
      await_writer t;
      send_plain t bufs)
    else
      exclusive t (fun () ->
        drain t;
        (try Eio.Flow.write t.tcp bufs with exn -> break t exn);
        drain t)

  external cork : Unix.file_descr -> bool -> unit = "ache_eio_tls_cork"

  let cork_on fd = try cork fd true with Unix.Unix_error _ -> ()
  let cork_off fd = try cork fd false with Unix.Unix_error _ -> ()

  (* kTLS hands each 16 KiB record to TCP on its own, so with TCP_NODELAY a
     large write leaves as one segment per record. *)
  let send_corked t fd bufs =
    Eio_unix.Fd.use fd ~if_closed:ignore cork_on;
    match send_plain t bufs with
    | () -> Eio_unix.Fd.use fd ~if_closed:ignore cork_off
    | exception exn ->
      Eio_unix.Fd.use fd ~if_closed:ignore cork_off;
      raise exn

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
      match t.ktls, Eio_unix.Resource.fd_opt t.tcp with
      | _, None -> data
      | Some _, Some fd ->
        let len = String.get_uint16_be data 3 in
        (match
           Eio_unix.Fd.use
             fd
             ~if_closed:(fun () -> -1)
             (fun fd -> ktls_send fd (Char.code data.[0]) data 5 len)
         with
        | -1 -> data
        | n when n = len -> ""
        | _ ->
          mark_broken t;
          ""
        | exception Unix.Unix_error _ -> data)
      | None, Some fd ->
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

  let concat = function
    | [ data ] -> data
    | rev -> String.concat "" (List.rev rev)

  let respond t = function
    | [] -> ()
    | rev ->
      ignoring_errors (fun () -> bounded t (fun () -> send t (concat rev)))

  let fail t responses (failure, alert) =
    if not t.broken
    then (
      Queue.push (concat (alert :: responses)) t.records;
      t.broken <- true;
      ignoring_errors (fun () -> bounded t (fun () -> flush t)));
    raise
      (match failure with
      | `Alert alert -> Tls_eio.Tls_alert alert
      | failure -> Tls_eio.Tls_failure failure)

  let feed t responses raw =
    match Tls_session.feed t.session raw with
    | Ok None -> responses
    | Ok (Some data) -> data :: responses
    | Error e -> fail t responses e

  (* Decision 0030: [Tls.Engine.handle_record] keeps no reference to the record
     and decrypts its data into the session's buffer, so one buffer serves all
     records. While that data is not read, a further record of the same read
     goes through [Tls_session.feed] as a fresh string. *)
  let feed_record t responses off len =
    if Tls_session.buffered t.session
    then feed t responses (Cstruct.to_string t.input ~off ~len)
    else (
      if Bytes.length t.spare < len
      then t.spare <- Bytes.create (if len > 0x800 then input_size else len);
      Cstruct.blit_to_bytes t.input off t.spare 0 len;
      match
        Tls_session.feed_record
          t.session
          (Bytes.unsafe_to_string t.spare)
          ~off:0
          ~len
      with
      | Ok None -> responses
      | Ok (Some data) -> data :: responses
      | Error e -> fail t responses e)

  let rec feed_records t responses off =
    let left = t.filled - off in
    if left < 5
    then (
      respond t responses;
      off)
    else
      let len = 5 + Cstruct.BE.get_uint16 t.input (off + 3) in
      if len > Cstruct.length t.input
      then (
        respond t (feed t responses (Cstruct.to_string t.input ~off ~len:left));
        t.filled)
      else if left < len
      then (
        respond t responses;
        off)
      else feed_records t (feed_record t responses off len) (off + len)

  (* At most [buffer_size] bytes per read (decision 0030); the rest of [input]
     holds a TLS 1.2 record larger than that. *)
  let pull t =
    match
      Eio.Flow.single_read
        t.tcp
        (if t.filled = 0
         then t.window
         else if t.filled < buffer_size
         then Cstruct.sub t.input t.filled (buffer_size - t.filled)
         else Cstruct.sub t.input t.filled (Cstruct.length t.input - t.filled))
    with
    | n ->
      t.filled <- t.filled + n;
      let off = feed_records t [] 0 in
      let rest = t.filled - off in
      if rest > 0 && off > 0 then Cstruct.blit t.input off t.input 0 rest;
      t.filled <- rest
    | exception (End_of_file | Eio.Io (Eio.Net.E (Connection_reset _), _)) ->
      Tls_session.set_tcp_eof t.session

  let handshake ~bound ~ktls tcp config =
    let input = Cstruct.create input_size in
    let t =
      { tcp
      ; bound = (fun f -> f ())
      ; session = Tls_session.create (Tls.Engine.server config)
      ; input
      ; window = Cstruct.sub input 0 buffer_size
      ; filled = 0
      ; spare = Bytes.empty
      ; output = Cstruct.create buffer_size
      ; records = Queue.create ()
      ; ktls = None
      ; writing = false
      ; written = Eio.Condition.create ()
      ; broken = false
      }
    in
    while Tls.Engine.handshake_in_progress (Tls_session.state t.session) do
      if Tls_session.ended t.session then raise End_of_file;
      pull t
    done;
    if ktls && Queue.is_empty t.records && not t.writing
    then
      Option.iter
        (fun fd -> if offload_tx t.session fd then t.ktls <- Some fd)
        (Eio_unix.Resource.fd_opt tcp);
    t.bound <- bound;
    t

  let read_methods = []

  let rec single_read t (buf : Cstruct.t) =
    match Tls_session.status t.session ~close_delimited:false with
    | `Data -> Tls_session.read t.session buf.buffer ~off:buf.off ~len:buf.len
    | `Eof | `Truncated -> raise End_of_file
    | `Need_input ->
      pull t;
      single_read t buf

  let rec take n = function
    | [] -> []
    | buf :: rest ->
      let len = Cstruct.length buf in
      if len >= n then [ Cstruct.sub buf 0 n ] else buf :: take (n - len) rest

  (* Records are encrypted while this fiber holds the writer slot, so the
     records the engine made before go out first. One TCP write per record cost
     13 % more kernel instructions than this on 64 KiB responses. *)
  let max_records = 4

  let rec send_data t bufs =
    if t.broken then raise End_of_file;
    if Cstruct.lenv bufs = 0
    then 0
    else if t.writing
    then (
      await_writer t;
      send_data t bufs)
    else
      exclusive t (fun () ->
        drain t;
        if
          Cstruct.length t.output < max_records * buffer_size
          && Cstruct.lenv bufs > 0x4000
        then t.output <- Cstruct.create (max_records * buffer_size);
        let rec fill bufs pos taken =
          match
            Tls_session.send_into
              t.session
              (List.map
                 (fun ({ buffer; off; len } : Cstruct.t) ->
                    { Ache.IOVec.buffer; off; len })
                 (take 0x4000 bufs))
              t.output.buffer
              ~off:(t.output.off + pos)
              ~len:(Cstruct.length t.output - pos)
          with
          | `Closed -> raise End_of_file
          | `Not_ready ->
            invalid_arg "Ache_eio_tls: the TLS session is not ready"
          | `Records (length, n) ->
            let bufs = Cstruct.shiftv bufs length
            and pos = pos + n
            and taken = taken + length in
            if
              Cstruct.lenv bufs > 0
              && Cstruct.length t.output - pos >= buffer_size
            then fill bufs pos taken
            else pos, taken
        in
        let n, length = fill bufs 0 0 in
        (try Eio.Flow.write t.tcp [ Cstruct.sub t.output 0 n ] with
        | exn -> break t exn);
        drain t;
        length)

  let single_write t bufs =
    match t.ktls with
    | Some fd ->
      if t.session.close_notify_sent then raise End_of_file;
      if Cstruct.lenv bufs > 16384
      then send_corked t fd bufs
      else send_plain t bufs;
      Cstruct.lenv bufs
    | None -> send_data t bufs

  let copy t ~src = Eio.Flow.Pi.simple_copy ~single_write t ~src

  let shutdown t = function
    | `Receive -> Eio.Flow.shutdown t.tcp `Receive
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
  let t =
    Server_flow.handshake ~bound:(fun f -> f ()) ~ktls:false (tcp :> flow) tls
  in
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
        ?(ktls = false)
        ?(on_handshake_error =
          fun (_ : Eio.Net.Sockaddr.stream) (_ : exn) -> ())
        ~tls
        ~request_handler
        ~error_handler
    =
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
        within limit (fun () ->
          Server_flow.handshake ~bound ~ktls (tcp :> flow) tls)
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
