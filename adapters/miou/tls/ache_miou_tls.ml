exception Truncated
exception Write_timeout

type socket =
  { fd : Miou_unix.file_descr
  ; mutable state : Tls.Engine.state
  ; input : bytes
  ; mutable plain : string
  ; mutable plain_off : int
  ; mutable close_notify_received : bool
  ; mutable tcp_eof : bool
  ; mutable close_notify_sent : bool
  ; output : string Queue.t
  ; mutable writing : bool
  ; mutable close_delimited : bool
  ; mutable bound : (unit -> unit) -> unit
  }

let create fd state =
  { fd
  ; state
  ; input = Bytes.create 0x4000
  ; plain = ""
  ; plain_off = 0
  ; close_notify_received = false
  ; tcp_eof = false
  ; close_notify_sent = false
  ; output = Queue.create ()
  ; writing = false
  ; close_delimited = false
  ; bound = (fun f -> f ())
  }

let rec drain t =
  if (not t.writing) && not (Queue.is_empty t.output)
  then (
    t.writing <- true;
    match Miou_unix.write t.fd (Queue.pop t.output) with
    | () ->
      t.writing <- false;
      drain t
    | exception exn ->
      t.writing <- false;
      raise exn)

let send t data =
  Queue.push data t.output;
  drain t

(* The record goes into [output] before any wait, so that records go out in the
   order the engine made them. *)
let send_bounded t data =
  let queue data =
    Queue.push data t.output;
    match t.bound (fun () -> try drain t with Unix.Unix_error _ -> ()) with
    | () -> ()
    | exception Write_timeout ->
      t.close_notify_sent <- true;
      Queue.clear t.output;
      t.tcp_eof <- true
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

let feed t raw =
  match Tls.Engine.handle_tls t.state raw with
  | Ok (state, eof, `Response response, `Data data) ->
    t.state <- state;
    if Option.is_some eof then t.close_notify_received <- true;
    Option.iter
      (fun data ->
         t.plain <-
           String.sub t.plain t.plain_off (String.length t.plain - t.plain_off)
           ^ data;
         t.plain_off <- 0)
      data;
    Option.iter (send_bounded t) response
  | Error (failure, `Response response) ->
    send_bounded t response;
    raise
      (match failure with
      | `Alert alert -> Tls_miou_unix.Tls_alert alert
      | failure -> Tls_miou_unix.Tls_failure failure)

let pull t =
  match Miou_unix.read t.fd t.input with
  | 0 | (exception Unix.Unix_error ((ECONNRESET | ENOTCONN), _, _)) ->
    t.tcp_eof <- true
  | n -> feed t (Bytes.sub_string t.input 0 n)

let ended t = t.close_notify_received || t.tcp_eof

let handshake fd state ~init =
  let t = create fd state in
  Option.iter (send t) init;
  while Tls.Engine.handshake_in_progress t.state do
    if ended t then raise End_of_file;
    pull t
  done;
  t

let server_of_fd config fd = handshake fd (Tls.Engine.server config) ~init:None

type peer =
  [ `Host of [ `host ] Domain_name.t
  | `Ip of Ipaddr.t
  | `Insecure_no_name_check
  ]

let client_of_fd config ~(peer : peer) fd =
  let config =
    match peer with
    | `Host host -> Tls.Config.peer config host
    | `Ip ip -> Tls.Config.ip config ip
    | `Insecure_no_name_check -> config
  in
  let state, init = Tls.Engine.client config in
  handshake fd state ~init:(Some init)

let epoch t = Tls.Engine.epoch t.state

(* ocaml-tls makes one record for each string it is given, so the iovecs are
   joined into strings of up to 16 KiB, the largest record. *)
let record_size = 0x4000

let coalesce iovecs =
  let rec fill chunk pos iovecs src_off =
    let size = Bytes.length chunk in
    match iovecs with
    | [] -> [], 0
    | _ when pos = size -> iovecs, src_off
    | { Ache.IOVec.buffer; off; len } :: rest ->
      let n = min (len - src_off) (size - pos) in
      Ache.Bigstring.unsafe_blit_to_bytes
        buffer
        ~src_off:(off + src_off)
        chunk
        ~dst_off:pos
        ~len:n;
      if src_off + n = len
      then fill chunk (pos + n) rest 0
      else iovecs, src_off + n
  in
  let rec chunks acc remaining iovecs src_off =
    if remaining = 0
    then List.rev acc
    else
      let chunk = Bytes.create (min record_size remaining) in
      let iovecs, src_off = fill chunk 0 iovecs src_off in
      chunks
        (Bytes.unsafe_to_string chunk :: acc)
        (remaining - Bytes.length chunk)
        iovecs
        src_off
  in
  let length = Ache.IOVec.lengthv iovecs in
  length, chunks [] length iovecs 0

(* An idle client connection: without blocking, read the TCP bytes that wait and
   give them to the TLS engine. Response bytes other than CR and LF, a
   close_notify or the end of TCP mean that the connection must not be reused
   (undici GHSA-35p6-xmwp-9g52). Decrypted bytes stay for the next read; a
   session ticket or a key update is not input. Reading stops at the first
   response byte. *)
let input_waiting t =
  let rec response_byte i =
    i < String.length t.plain
    && match t.plain.[i] with '\r' | '\n' -> response_byte (i + 1) | _ -> true
  in
  let fd = Miou_unix.to_file_descr t.fd in
  let buf = Bytes.create 0x4000 in
  let rec poll () =
    if not (ended t || response_byte t.plain_off)
    then
      match Unix.select [ fd ] [] [] 0. with
      | [], _, _ -> ()
      | _ :: _, _, _ ->
        (match Unix.read fd buf 0 (Bytes.length buf) with
        | 0 -> t.tcp_eof <- true
        | n ->
          feed t (Bytes.sub_string buf 0 n);
          poll ())
  in
  match poll () with
  | () -> ended t || response_byte t.plain_off
  | exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _) ->
    ended t || response_byte t.plain_off
  | exception
      ( Unix.Unix_error _ | Tls_miou_unix.Tls_alert _
      | Tls_miou_unix.Tls_failure _ ) ->
    true

module Io = struct
  type nonrec socket = socket

  let rec read t buffer ~off ~len =
    let available = String.length t.plain - t.plain_off in
    if available > 0
    then (
      let n = min len available in
      Ache.Bigstring.blit_from_string
        t.plain
        ~src_off:t.plain_off
        buffer
        ~dst_off:off
        ~len:n;
      t.plain_off <- t.plain_off + n;
      n)
    else if t.close_notify_received
    then raise End_of_file
    else if t.tcp_eof
    then raise (if t.close_delimited then Truncated else End_of_file)
    else (
      pull t;
      read t buffer ~off ~len)

  let writev t iovecs =
    if t.close_notify_sent
    then `Closed
    else
      let length, strings = coalesce iovecs in
      match Tls.Engine.send_application_data t.state strings with
      | None -> invalid_arg "Ache_miou_tls: the TLS session is not ready"
      | Some (state, data) ->
        t.state <- state;
        (match send t data with
        | () -> `Ok length
        | exception Unix.Unix_error ((EPIPE | ECONNRESET | ENOTCONN), _, _) ->
          `Closed)

  let shutdown_tcp t command =
    try Unix.shutdown (Miou_unix.to_file_descr t.fd) command with
    | Unix.Unix_error _ -> ()

  let shutdown t command =
    (match command with
    | Unix.SHUTDOWN_SEND ->
      if not t.close_notify_sent
      then (
        t.close_notify_sent <- true;
        let state, data = Tls.Engine.send_close_notify t.state in
        t.state <- state;
        send_bounded t data)
    | SHUTDOWN_ALL ->
      (* The connection is stopped at once, maybe because a write is stuck: send
         close_notify only if it does not wait. *)
      if not t.close_notify_sent
      then (
        t.close_notify_sent <- true;
        if (not t.writing) && Queue.is_empty t.output
        then (
          let state, data = Tls.Engine.send_close_notify t.state in
          t.state <- state;
          try
            ignore
              (Unix.single_write_substring
                 (Miou_unix.to_file_descr t.fd)
                 data
                 0
                 (String.length data)
               : int)
          with
          | Unix.Unix_error _ -> ()))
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

let close_delimited (request : Ache.Request.t) (response : Ache.Response.t) =
  let request_method =
    match request.meth with
    | #Ache.Method.standard as meth -> meth
    | `Other _ -> `GET
  in
  match response.status, request_method with
  | `Switching_protocols, _ -> false
  | status, `CONNECT when Ache.Status.is_successful status -> false
  | _ -> Ache.Response.body_length ~request_method response = `Close_delimited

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
        if close_delimited request response
        then t.socket.close_delimited <- true;
        response_handler response body)

  let shutdown t = Client.shutdown t.client
  let is_closed t = Client.is_closed t.client
  let upgrade t impl = Client.upgrade t.client impl
end
