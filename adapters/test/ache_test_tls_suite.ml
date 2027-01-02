open Ache
open Ache_test_helpers

let certs = Ache_test_certs.generate ()
let server_config = Ache_test_certs.server_config certs
let client_config = Ache_test_certs.client_config certs
let localhost = Domain_name.(host_exn (of_string_exn "localhost"))
let server_errors : Server_connection.error list ref = ref []
let handshake_errors : exn list ref = ref []
let partial_body_cut = ref false
let pending_upgrade : Request_descriptor.t option ref = ref None
let pending_body : Request_descriptor.t option ref = ref None
let pending_body_failed = ref false

let reset () =
  server_errors := [];
  handshake_errors := [];
  partial_body_cut := false

let on_handshake_error _ exn = handshake_errors := exn :: !handshake_errors
let handler_errors : exn list ref = ref []

let check_no_handler_error () =
  Alcotest.(check (list string))
    "no exception from the connection handler"
    []
    (List.map Printexc.to_string !handler_errors)

let open_fds () = Array.length (Sys.readdir "/dev/fd")

let echo_upgrade () =
  Runtime.make (module Echo) (Echo.create (fun t s -> Echo.send t s))

let big_body = String.init 300_000 (fun i -> Char.chr (i mod 251))

(* A chunked response of many small buffers, each its own iovec. *)
let stream_piece = String.make 64 'x'
let stream_pieces = 1024

let request_handler _ reqd =
  let request = Request_descriptor.request reqd in
  let body = Request_descriptor.request_body reqd in
  match request.meth, request.target with
  | `POST, ("/forward" | "/forward-chunked") -> Forward.respond reqd
  | `POST, "/echo" ->
    let headers =
      Headers.of_list
        [ ( "content-length"
          , Option.get (Headers.get request.headers "content-length") )
        ]
    in
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create ~headers `OK)
    in
    let rec on_read buffer ~off ~len =
      Body.Writer.write_string
        response_body
        (Ache.Bigstring.substring buffer ~off ~len);
      Body.Writer.flush response_body (fun _ ->
        Body.Reader.schedule_read body ~on_eof ~on_error ~on_read)
    and on_eof () = Body.Writer.close response_body
    and on_error () = Body.Writer.close response_body in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | `POST, "/partial" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = Alcotest.fail "a cut body completed"
    and on_error () = partial_body_cut := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | `GET, "/upgrade" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_upgrade
      reqd
      (Headers.of_list [ "connection", "upgrade"; "upgrade", "echo" ])
      (echo_upgrade ())
  | `GET, "/upgrade-later" -> pending_upgrade := Some reqd
  | `POST, "/respond-later" ->
    pending_body := Some reqd;
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = ()
    and on_error () = pending_body_failed := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | `GET, "/over-5-records" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:
           (Headers.of_list
              [ "content-length", string_of_int (String.length big_body) ])
         `OK)
      big_body
  | `GET, "/raise" -> failwith "handler failed"
  | `GET, "/stream" ->
    Body.Reader.close body;
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create
           ~headers:(Headers.of_list [ "transfer-encoding", "chunked" ])
           `OK)
    in
    let piece =
      Ache.Bigstring.of_string
        ~off:0
        ~len:(String.length stream_piece)
        stream_piece
    in
    for _ = 1 to stream_pieces do
      Body.Writer.schedule_bigstring response_body piece
    done;
    Body.Writer.close response_body
  | _, target ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string reqd (Response.create `OK) target

let error_handler _ ?request:_ error start_response =
  server_errors := error :: !server_errors;
  Body.Writer.close (start_response Headers.empty)

(* A TLS client that decrypts the bytes from the server one record at a time, to
   count the records that carry response bytes. *)
module Records = struct
  type t =
    { mutable state : Tls.Engine.state
    ; mutable pending : string
    ; plain : Stdlib.Buffer.t
    ; mutable data_records : int
    ; mutable closed : bool
    }

  let create state =
    { state
    ; pending = ""
    ; plain = Stdlib.Buffer.create 4096
    ; data_records = 0
    ; closed = false
    }

  let rec take t replies =
    let available = String.length t.pending in
    let size =
      if available < 5
      then max_int
      else 5 + ((Char.code t.pending.[3] lsl 8) lor Char.code t.pending.[4])
    in
    if available < size
    then List.rev replies
    else
      let record = String.sub t.pending 0 size in
      t.pending <- String.sub t.pending size (available - size);
      match Tls.Engine.handle_tls t.state record with
      | Ok (state, eof, `Response reply, `Data data) ->
        t.state <- state;
        if Option.is_some eof then t.closed <- true;
        (match data with
        | Some data when data <> "" ->
          t.data_records <- t.data_records + 1;
          Stdlib.Buffer.add_string t.plain data
        | _ -> ());
        take t (Option.fold ~none:replies ~some:(fun r -> r :: replies) reply)
      | Error (failure, _) ->
        Alcotest.failf "TLS client: %s" (Tls.Engine.string_of_failure failure)

  (* The replies to send back. *)
  let feed t bytes =
    t.pending <- t.pending ^ bytes;
    take t []

  let send t s =
    match Tls.Engine.send_application_data t.state [ s ] with
    | Some (state, data) ->
      t.state <- state;
      data
    | None -> Alcotest.fail "TLS client not ready"
end

let records data =
  let rec split off acc =
    if off + 5 > String.length data
    then List.rev acc
    else
      let len = 5 + String.get_uint16_be data (off + 3) in
      if off + len > String.length data
      then List.rev acc
      else split (off + len) (String.sub data off len :: acc)
  in
  split 0 []

let bad_record = "\x17\x03\x03\x00\x20" ^ String.make 32 '\000'

(* A record after the alert that decrypts in the state before the alert reuses
   the alert's sequence number. *)
let describe_reuse state record =
  match Tls.Engine.handle_tls state record with
  | Ok (_, Some `Eof, _, _) -> "close_notify"
  | Ok (_, None, _, `Data (Some data)) ->
    Printf.sprintf "%d bytes of data" (String.length data)
  | Ok (_, None, _, `Data None) -> "a record without data"
  | Error (failure, _) -> Tls.Engine.string_of_failure failure

let split_at_alert state received =
  let rec split state data = function
    | [] -> Alcotest.fail "no fatal alert"
    | record :: rest ->
      (match Tls.Engine.handle_tls state record with
      | Ok (state, _, _, `Data (Some _)) -> split state (data + 1) rest
      | Ok (state, _, _, `Data None) -> split state data rest
      | Error (`Alert _, _) -> data, List.map (describe_reuse state) rest
      | Error (failure, _) ->
        Alcotest.failf "record: %s" (Tls.Engine.string_of_failure failure))
  in
  split state 0 (records received)

let check_nothing_after_alert after =
  Alcotest.(check (list string)) "records after the fatal alert" [] after

let stream_request =
  "GET /stream HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"

let check_stream_records (records : Records.t) =
  let plain = Stdlib.Buffer.contents records.plain in
  let body =
    String.concat "" (List.init stream_pieces (fun _ -> stream_piece))
  in
  Alcotest.(check bool)
    "chunked body"
    true
    (String.ends_with
       ~suffix:
         (Printf.sprintf "%x\r\n%s\r\n0\r\n\r\n" (String.length body) body)
       plain);
  (* One record for each 16 KiB, and one more in case the head goes in a write
     of its own. Without coalescing it is one for each iovec. *)
  let limit = ((String.length plain + 0x3fff) / 0x4000) + 1 in
  if records.data_records > limit
  then
    Alcotest.failf
      "%d application-data records for %d bytes, expected at most %d"
      records.data_records
      (String.length plain)
      limit

let body_result = Alcotest.(result string string)

let get target =
  Request.create ~headers:(Headers.of_list [ "host", "localhost" ]) `GET target

let upgrade_headers =
  Headers.of_list
    [ "host", "localhost"
    ; "connection", "upgrade"
    ; "upgrade", "echo"
    ; "content-length", "0"
    ]

let upgrade_response =
  "HTTP/1.1 101 Switching Protocols\r\n\
   connection: upgrade\r\n\
   upgrade: echo\r\n\
   \r\n\
   ping"

let close_delimited = "HTTP/1.1 200 OK\r\nconnection: close\r\n\r\npartial"

let check_bounded name ~max since =
  let elapsed = Unix.gettimeofday () -. since in
  if elapsed > max then Alcotest.failf "%s: closed after %.3f s" name elapsed

let check_handshake_errors expected =
  Alcotest.(check int)
    "handshake errors reported"
    expected
    (List.length !handshake_errors)

let live_words () =
  Gc.full_major ();
  (Gc.stat ()).live_words

let case name f = Alcotest.test_case name `Quick f

(* Waits until [n] bytes wait on [fd], without reading them. *)
let await_waiting_bytes fd n =
  let buf = Bytes.create n in
  let deadline = Unix.gettimeofday () +. 10. in
  let rec loop () =
    let waiting =
      match Unix.select [ fd ] [] [] 0.05 with
      | [], _, _ -> 0
      | _ :: _, _, _ -> Unix.recv fd buf 0 n [ Unix.MSG_PEEK ]
    in
    if waiting < n
    then
      if Unix.gettimeofday () > deadline
      then Alcotest.failf "%d of %d bytes arrived" waiting n
      else (
        Unix.sleepf 0.001;
        loop ())
  in
  loop ()

(* Waits until a whole TLS record waits on [fd], without reading it. *)
let await_record fd =
  let header = Bytes.create 5 in
  await_waiting_bytes fd 5;
  let (_ : int) = Unix.recv fd header 0 5 [ Unix.MSG_PEEK ] in
  await_waiting_bytes fd (5 + Bytes.get_uint16_be header 3)

let ports fd =
  match Unix.getsockname fd, Unix.getpeername fd with
  | Unix.ADDR_INET (_, local), Unix.ADDR_INET (_, peer) -> local, peer
  | _ -> invalid_arg "ports: not a TCP socket"

(* From one read of /proc/net/tcp (proc_net_tcp(5), Linux only): the bytes that
   the [local] socket sent and its peer did not acknowledge, and the bytes that
   its [peer] socket did not read. *)
let unread_bytes ~local ~peer =
  match In_channel.with_open_text "/proc/net/tcp" In_channel.input_all with
  | exception Sys_error _ -> `No_proc
  | table ->
    let row line =
      Scanf.sscanf line " %d: %x:%x %x:%x %x %x:%x" (fun _ _ l _ p _ tx rx ->
        l, p, tx, rx)
    in
    let rows =
      List.filter_map
        (fun line ->
           try Some (row line) with
           | Scanf.Scan_failure _ | End_of_file | Failure _ -> None)
        (String.split_on_char '\n' table)
    in
    (match
       ( List.find_map
           (fun (l, p, tx, _) ->
              if l = local && p = peer then Some tx else None)
           rows
       , List.find_map
           (fun (l, p, _, rx) ->
              if l = peer && p = local then Some rx else None)
           rows )
     with
    | Some sent, Some unread -> `Sample (sent, unread)
    | _ -> `No_rows)

let flood_size = 4 * 1024 * 1024

(* Small socket buffers keep the kernel from taking the flood for the client. *)
let start_flood_server () =
  let listening = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt_int listening Unix.SO_SNDBUF 0x10000;
  Unix.bind listening (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listening 1;
  let port =
    match Unix.getsockname listening with
    | Unix.ADDR_INET (_, port) -> port
    | Unix.ADDR_UNIX _ -> assert false
  in
  ( port
  , Domain.spawn (fun () ->
      let socket, _ = Unix.accept listening in
      Unix.close listening;
      Fun.protect
        ~finally:(fun () -> Unix.close socket)
        (fun () ->
           let state, _ =
             Ache_test_tls_stray.read_head
               socket
               (Tls.Engine.server server_config)
           in
           let state =
             Ache_test_tls_stray.send
               socket
               state
               "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok"
           in
           let records =
             match
               Tls.Engine.send_application_data
                 state
                 (List.init (flood_size / 0x4000) (fun _ ->
                    String.make 0x4000 'x'))
             with
             | Some (_, records) -> records
             | None -> failwith "the session is not ready"
           in
           Unix.sleepf 0.05;
           Unix.setsockopt_float socket Unix.SO_SNDTIMEO 2.0;
           let rec write off =
             if off = String.length records
             then off
             else
               match
                 Unix.write_substring
                   socket
                   records
                   off
                   (min 0x10000 (String.length records - off))
               with
               | n -> write (off + n)
               | exception Unix.Unix_error _ -> off
           in
           write 0, String.length records)) )

type peer =
  [ `Host of [ `host ] Domain_name.t
  | `Ip of Ipaddr.t
  | `Insecure_no_name_check
  ]

(* On the macOS CI runner the client's key updates go out at about 370 per
   second and the kernel raises the socket buffers (a 32 KiB SO_RCVBUF reads
   back as 326640), so filling them takes longer than the test's limit. *)
let skip_on_macos () =
  let uname = Unix.open_process_in "uname -s" in
  let system = try input_line uname with End_of_file -> "" in
  ignore (Unix.close_process_in uname : Unix.process_status);
  if system = "Darwin" then Alcotest.skip ()

let set_buffers ~send ~receive fd =
  Unix.setsockopt fd TCP_NODELAY true;
  Unix.setsockopt_int fd SO_SNDBUF send;
  Unix.setsockopt_int fd SO_RCVBUF receive

let buffer_sizes fd =
  Unix.getsockopt_int fd SO_SNDBUF, Unix.getsockopt_int fd SO_RCVBUF

type key_updates_run =
  { start : float
  ; mutable phase : string
  ; mutable sent : int
  ; mutable received : int
  ; mutable writing : bool
  ; mutable last_progress : float
  ; mutable longest_stall : float
  ; mutable client_stalled_since : float option
  ; mutable server_writable : bool
  ; mutable server_blocked_since : float option
  ; mutable server_writable_again : float option
  ; mutable closed_at : float option
  ; mutable timed_out : bool
  ; mutable server_buffers : int * int
  ; mutable client_buffers : int * int
  }

let key_updates_run () =
  let now = Unix.gettimeofday () in
  { start = now
  ; phase = "connecting"
  ; sent = 0
  ; received = 0
  ; writing = false
  ; last_progress = now
  ; longest_stall = 0.
  ; client_stalled_since = None
  ; server_writable = true
  ; server_blocked_since = None
  ; server_writable_again = None
  ; closed_at = None
  ; timed_out = false
  ; server_buffers = 0, 0
  ; client_buffers = 0, 0
  }

let wrote run n =
  run.sent <- run.sent + n;
  run.last_progress <- Unix.gettimeofday ()

let observe run server =
  let now = Unix.gettimeofday () in
  if run.writing
  then (
    let stall = now -. run.last_progress in
    if stall > run.longest_stall then run.longest_stall <- stall;
    if stall >= 0.5 && Option.is_none run.client_stalled_since
    then run.client_stalled_since <- Some run.last_progress);
  match Unix.select [] [ server ] [] 0.0 with
  | _, [], _ ->
    if run.server_writable
    then (
      run.server_writable <- false;
      run.server_blocked_since <- Some now)
  | _, _ :: _, _ ->
    if not run.server_writable
    then (
      run.server_writable <- true;
      run.server_writable_again <- Some now)

let diagnosis run =
  let at = function
    | None -> "never"
    | Some time -> Printf.sprintf "at %.3f s" (time -. run.start)
  in
  Printf.sprintf
    "phase %s at %.3f s; server socket blocked %s, writable again %s; server \
     handler returned %s; client sent %d bytes of key updates and read %d \
     bytes, last progress at %.3f s, longest write stall %.3f s, stalled for \
     0.5 s %s; SO_SNDBUF/SO_RCVBUF server %d/%d, client %d/%d"
    run.phase
    (Unix.gettimeofday () -. run.start)
    (at run.server_blocked_since)
    (at run.server_writable_again)
    (at run.closed_at)
    run.sent
    run.received
    (run.last_progress -. run.start)
    run.longest_stall
    (at run.client_stalled_since)
    (fst run.server_buffers)
    (snd run.server_buffers)
    (fst run.client_buffers)
    (snd run.client_buffers)

let report run f =
  match f () with
  | () -> ()
  | exception exn ->
    Printf.eprintf "%s\n%!" (diagnosis run);
    raise exn

let check_closed run ~write_timeout =
  match run.closed_at with
  | None -> Alcotest.failf "still open after 8 s: %s" (diagnosis run)
  | Some _ when run.timed_out ->
    Alcotest.failf "still open after 8 s: %s" (diagnosis run)
  | Some closed ->
    let blocked =
      match run.server_blocked_since, run.client_stalled_since with
      | Some time, _ | None, Some time -> time
      | None, None ->
        Alcotest.failf "closed but the writes never blocked: %s" (diagnosis run)
    in
    if closed -. blocked > write_timeout +. 0.5
    then
      Alcotest.failf
        "closed %.3f s after the writes blocked: %s"
        (closed -. blocked)
        (diagnosis run)

module Direct = struct
  type 'a io = 'a

  let return x = x
  let bind x f = f x
  let try_bind f ok error = match f () with x -> ok x | exception e -> error e
end

module type RAW_IO = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io

  type socket

  val read : socket -> bytes -> int io
  val write : socket -> string -> unit io
end

module Raw (Io : RAW_IO) = struct
  open Io

  let ( let* ) = bind

  type raw =
    { socket : socket
    ; mutable state : Tls.Engine.state
    ; mutable received : string
    ; mutable ending : [ `Tcp_eof | `Close_notify ] option
    }

  let raw_pull raw =
    let buf = Bytes.create 0x4000 in
    let* n = read raw.socket buf in
    if n = 0
    then (
      raw.ending <- Some `Tcp_eof;
      return ())
    else
      match Tls.Engine.handle_tls raw.state (Bytes.sub_string buf 0 n) with
      | Ok (state, eof, `Response response, `Data data) ->
        raw.state <- state;
        Option.iter (fun data -> raw.received <- raw.received ^ data) data;
        if Option.is_some eof then raw.ending <- Some `Close_notify;
        Option.fold ~none:(return ()) ~some:(write raw.socket) response
      | Error (failure, _) ->
        Alcotest.failf "raw TLS peer: %s" (Tls.Engine.string_of_failure failure)

  let rec raw_pull_until raw ready =
    if ready () || Option.is_some raw.ending
    then return ()
    else
      let* () = raw_pull raw in
      raw_pull_until raw ready

  let raw_handshake socket state =
    let raw = { socket; state; received = ""; ending = None } in
    let ready () = not (Tls.Engine.handshake_in_progress raw.state) in
    let* () = raw_pull_until raw ready in
    if ready () then return raw else Alcotest.fail "raw handshake cut"

  let raw_client socket =
    let state, init =
      Tls.Engine.client (Tls.Config.peer client_config localhost)
    in
    let* () = write socket init in
    raw_handshake socket state

  let raw_server socket = raw_handshake socket (Tls.Engine.server server_config)

  let raw_write raw s =
    match Tls.Engine.send_application_data raw.state [ s ] with
    | Some (state, data) ->
      raw.state <- state;
      write raw.socket data
    | None -> Alcotest.fail "raw TLS peer not ready"

  let raw_key_update raw =
    match Tls.Engine.key_update ~request:true raw.state with
    | Ok (state, data) ->
      raw.state <- state;
      write raw.socket data
    | Error failure -> Alcotest.fail (Tls.Engine.string_of_failure failure)

  let raw_close_notify raw =
    let state, data = Tls.Engine.send_close_notify raw.state in
    raw.state <- state;
    write raw.socket data

  let raw_take raw n =
    let* () = raw_pull_until raw (fun () -> String.length raw.received >= n) in
    let n = min n (String.length raw.received) in
    let taken = String.sub raw.received 0 n in
    raw.received <- String.sub raw.received n (String.length raw.received - n);
    return taken

  let raw_read_until_eof raw =
    let* () = raw_pull_until raw (fun () -> false) in
    let* output = raw_take raw (String.length raw.received) in
    return (output, Option.get raw.ending)

  let raw_read_head raw =
    let rec go last =
      if last = "\r\n\r\n"
      then return ()
      else
        let* next = raw_take raw 1 in
        if next = "" then Alcotest.fail "no request head";
        go (String.sub last 1 3 ^ next)
    in
    go "    "
end

module type RUNTIME = sig
  type 'a io

  val return : 'a -> 'a io
  val bind : 'a io -> ('a -> 'b io) -> 'b io
  val try_bind : (unit -> 'a io) -> ('a -> 'b io) -> (exn -> 'b io) -> 'b io
  val both : (unit -> 'a io) -> (unit -> 'b io) -> ('a * 'b) io
  val first : (unit -> 'a io) -> (unit -> 'a io) -> 'a io
  val sleep : float -> unit io

  type 'a promise

  val promise : unit -> 'a promise * ('a -> unit)
  val await : 'a promise -> 'a io

  type socket

  val with_server :
     ?idle_timeout:float
    -> ?head_timeout:float
    -> ?body_timeout:float
    -> ?write_timeout:float
    -> ((unit -> socket io) -> unit io)
    -> unit

  val serve_epoch :
     tls:Tls.Config.server
    -> (Tls.Core.epoch_data -> Request_descriptor.t -> unit)
    -> socket
    -> unit io
  (** Does the TLS handshake on [socket] with the runtime's [epoch] API and
      serves HTTP/1.1 on it; the request handler gets the epoch. *)

  val with_listener :
     (socket -> unit io)
    -> ((unit -> socket io) -> unit io)
    -> unit

  val run : ?rcvbuf:int -> int -> (socket -> unit io) -> unit
  val write : socket -> string -> unit io
  val read : socket -> bytes -> int io
  val hang_up : socket -> unit io
  val close : socket -> unit io
  val reset : socket -> unit io
  val await_record : socket -> unit
  val await_bytes : socket -> int -> unit
  val check_client_closed : socket -> unit
  val ports : socket -> int * int

  type raw

  val raw_client : socket -> raw io
  val raw_server : socket -> raw io
  val raw_write : raw -> string -> unit io
  val raw_take : raw -> int -> string io
  val raw_read_head : raw -> unit io
  val raw_read_until_eof : raw -> (string * [ `Tcp_eof | `Close_notify ]) io
  val raw_close : raw -> unit io
  val raw_drop : raw -> unit io
  val raw_end : raw -> unit io

  type client

  val client : tls:Tls.Config.client -> peer:peer -> socket -> client io

  val request :
     client
    -> Request.t
    -> error_handler:Client_connection.error_handler
    -> response_handler:Client_connection.response_handler
    -> Body.Writer.t

  val upgrade : client -> Runtime.impl -> unit
  val shutdown : client -> unit io
  val is_idle : client -> bool
  val is_closed : client -> bool
  val truncated : exn
  val is_auth_failure : exn -> bool
  val is_reset : exn -> bool
end

module Make (R : RUNTIME) = struct
  open R

  let ( let* ) = bind

  let rec iter_s f = function
    | [] -> return ()
    | x :: rest ->
      let* () = f x in
      iter_s f rest

  let client ?(tls = client_config) ?(peer = `Host localhost) socket =
    R.client ~tls ~peer socket

  let with_client f =
    with_server (fun connect ->
      let* socket = connect () in
      let* client = client socket in
      let* () = f client in
      shutdown client)

  let read_body body =
    let buf = Stdlib.Buffer.create 1024 in
    let result, resolve = promise () in
    let rec on_read bs ~off ~len =
      Stdlib.Buffer.add_string buf (Ache.Bigstring.substring bs ~off ~len);
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = resolve (Ok (Stdlib.Buffer.contents buf))
    and on_error () = resolve (Error (Stdlib.Buffer.contents buf)) in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
    result

  let request ?(errors = ref []) client ?(body = "") request =
    let result, resolve = promise () in
    let request_body =
      R.request
        client
        request
        ~error_handler:(fun error -> errors := error :: !errors)
        ~response_handler:(fun response response_body ->
          resolve (response, read_body response_body))
    in
    Body.Writer.write_string request_body body;
    Body.Writer.close request_body;
    let* response, body = await result in
    let* body = await body in
    return (response, body)

  let pump socket (records : Records.t) ~reply until =
    let buf = Bytes.create 0x4000 in
    let rec pump () =
      if until ()
      then return ()
      else
        let* n = read socket buf in
        if n = 0
        then return ()
        else
          let replies = Records.feed records (Bytes.sub_string buf 0 n) in
          let* () =
            if reply then iter_s (write socket) replies else return ()
          in
          pump ()
    in
    pump ()

  let raw_tls_client socket =
    let state, init =
      Tls.Engine.client (Tls.Config.peer client_config localhost)
    in
    let records = Records.create state in
    let* () = write socket init in
    let* () =
      pump socket records ~reply:true (fun () ->
        not (Tls.Engine.handshake_in_progress records.state))
    in
    return records

  let test_stream_records () =
    with_server (fun connect ->
      let* socket = connect () in
      let* records = raw_tls_client socket in
      let* () = write socket (Records.send records stream_request) in
      let* () = pump socket records ~reply:false (fun () -> records.closed) in
      check_stream_records records;
      close socket);
    check_no_handler_error ()

  let await_peer_read socket =
    let local, peer = ports socket in
    let deadline = Unix.gettimeofday () +. 10. in
    (* The rows of one read are not taken at one instant. A sample whose
       unacknowledged bytes are 0 is complete before the next read starts, so a
       later 0 unread bytes counts every byte sent. *)
    let rec loop ~acknowledged =
      match unread_bytes ~local ~peer with
      | `No_proc -> sleep 0.05
      | `Sample (_, 0) when acknowledged -> return ()
      | (`Sample _ | `No_rows) as sample ->
        if Unix.gettimeofday () > deadline
        then
          match sample with
          | `Sample (sent, unread) ->
            Alcotest.failf "the server did not read %d bytes" (sent + unread)
          | `No_rows ->
            Alcotest.failf
              "no /proc/net/tcp rows for ports %d and %d"
              local
              peer
        else
          let* () = sleep 0.001 in
          loop
            ~acknowledged:
              (match sample with
              | `Sample (0, _) -> true
              | `Sample _ | `No_rows -> false)
    in
    loop ~acknowledged:false

  (* One request record in two TCP reads of the same length: the TLS engine
     keeps the first part while the server reads the second. *)
  let test_record_in_two_reads () =
    with_server (fun connect ->
      let* socket = connect () in
      let* records = raw_tls_client socket in
      let request target =
        Printf.sprintf
          "GET /%s HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
          target
      in
      let record_length plain =
        match Tls.Engine.send_application_data records.state [ plain ] with
        | Some (_, record) -> String.length record
        | None -> Alcotest.fail "TLS client not ready"
      in
      let target =
        if record_length (request "split") mod 2 = 0 then "split" else "split_"
      in
      let record = Records.send records (request target) in
      let half = String.length record / 2 in
      Alcotest.(check int) "even record" (2 * half) (String.length record);
      let* () = await_peer_read socket in
      let* () = write socket (String.sub record 0 half) in
      let* () = await_peer_read socket in
      let* () = write socket (String.sub record half half) in
      let* () = pump socket records ~reply:false (fun () -> records.closed) in
      let response = Stdlib.Buffer.contents records.plain in
      Alcotest.(check bool)
        ("200 with body /" ^ target ^ ": " ^ String.escaped response)
        true
        (String.starts_with ~prefix:"HTTP/1.1 200" response
        && String.ends_with ~suffix:("\r\n\r\n/" ^ target) response);
      close socket);
    check_no_handler_error ()

  let test_get () =
    with_client (fun client ->
      let* response, body = request client (get "/hello") in
      Alcotest.(check int) "status" 200 (Status.to_code response.status);
      Alcotest.check body_result "body" (Ok "/hello") body;
      return ());
    check_no_handler_error ()

  let test_post_echo () =
    with_client (fun client ->
      let payload = String.init 200_000 (fun i -> Char.chr (97 + (i mod 26))) in
      let headers =
        Headers.of_list
          [ "host", "localhost"
          ; "content-length", string_of_int (String.length payload)
          ]
      in
      let* response, body =
        request client ~body:payload (Request.create ~headers `POST "/echo")
      in
      Alcotest.(check int) "status" 200 (Status.to_code response.status);
      Alcotest.check body_result "body" (Ok payload) body;
      return ())

  let test_forward () =
    List.iter
      (fun target ->
         List.iter
           (fun n ->
              with_client (fun client ->
                let payload = Forward.payload n in
                let* response, body =
                  request
                    client
                    ~body:payload
                    (Request.create ~headers:(Forward.headers n) `POST target)
                in
                Alcotest.(check int)
                  "status"
                  200
                  (Status.to_code response.status);
                Alcotest.check
                  body_result
                  (Printf.sprintf "%s: %d bytes" target n)
                  (Ok payload)
                  body;
                Forward.check `Ok;
                return ()))
           Forward.sizes)
      [ "/forward"; "/forward-chunked" ];
    check_no_handler_error ()

  let test_client_pipelined () =
    with_client (fun client ->
      let* (_, a), (_, b) =
        both
          (fun () -> request client (get "/a"))
          (fun () -> request client (get "/b"))
      in
      Alcotest.check body_result "first" (Ok "/a") a;
      Alcotest.check body_result "second" (Ok "/b") b;
      return ())

  (* A pool gives an idle connection again, never one that has a request, and
     closes and forgets the closed ones. *)
  let test_client_pool () =
    with_server (fun connect ->
      let connections = ref 0 in
      let dropped = ref [] in
      let pool =
        Client_pool.create ~is_idle ~is_closed ~close:(fun connection ->
          dropped := connection :: !dropped)
      in
      let take () =
        match Client_pool.take pool with
        | Some connection -> return connection
        | None ->
          incr connections;
          let* socket = connect () in
          client socket
      in
      let send connection target =
        let* _, body = request connection (get target) in
        Alcotest.check body_result target (Ok target) body;
        return ()
      in
      let* a = take () in
      let* b = take () in
      Alcotest.(check int) "both busy" 2 !connections;
      let* (), () =
        both
          (fun () ->
             let sent = send a "/a" in
             Client_pool.add pool a;
             sent)
          (fun () ->
             let sent = send b "/b" in
             Client_pool.add pool b;
             sent)
      in
      let rec again n =
        if n = 0
        then return ()
        else
          let* connection = take () in
          let* () = send connection "/again" in
          Client_pool.add pool connection;
          again (n - 1)
      in
      let* () = again 20 in
      Alcotest.(check int) "reused" 2 !connections;
      let* waiting = take () in
      let answered, answer = promise () in
      let body =
        R.request
          waiting
          (get "/waiting")
          ~error_handler:(fun _ -> answer (Error "error"))
          ~response_handler:(fun _ body ->
            Body.Reader.close body;
            answer (Ok "response"))
      in
      Body.Writer.close body;
      Client_pool.add pool waiting;
      let* other = take () in
      Alcotest.(check bool) "a busy one stays" false (other == waiting);
      let* result = await answered in
      Alcotest.check body_result "its response" (Ok "response") result;
      let all = other :: Client_pool.remove_all pool in
      Alcotest.(check bool) "all" true (List.memq waiting all);
      let* () = iter_s shutdown all in
      List.iter (Client_pool.add pool) all;
      Alcotest.(check bool)
        "no closed one"
        true
        (Option.is_none (Client_pool.take pool));
      Alcotest.(check int)
        "closed ones are dropped"
        0
        (List.length (Client_pool.remove_all pool));
      Alcotest.(check bool)
        "each is closed once"
        true
        (List.length !dropped = List.length all
        && List.for_all (fun c -> List.memq c !dropped) all);
      return ())

  let test_handler_exception () =
    with_client (fun client ->
      let* response, _ = request client (get "/raise") in
      Alcotest.(check int) "status" 500 (Status.to_code response.status);
      return ());
    check_no_handler_error ()

  let with_raw ?idle_timeout ?head_timeout f =
    with_server ?idle_timeout ?head_timeout (fun connect ->
      let* socket = connect () in
      let* raw = raw_client socket in
      f socket raw)

  let test_forward_pipelined () =
    with_raw (fun _ raw ->
      let* () = raw_write raw Forward.pipelined in
      let* output, _ = raw_read_until_eof raw in
      Alcotest.(check bool)
        "responses"
        true
        (String.equal Forward.pipelined_response output);
      raw_close raw);
    check_no_handler_error ()

  let test_pipelined_connection_close () =
    with_raw (fun _ raw ->
      let* () =
        raw_write
          raw
          "GET /a HTTP/1.1\r\n\
           host: localhost\r\n\
           \r\n\
           GET /b HTTP/1.1\r\n\
           host: localhost\r\n\
           connection: close\r\n\
           \r\n"
      in
      let* output, ending = raw_read_until_eof raw in
      Alcotest.(check string)
        "responses"
        "HTTP/1.1 200 OK\r\n\
         content-length: 2\r\n\
         \r\n\
         /aHTTP/1.1 200 OK\r\n\
         content-length: 2\r\n\
         connection: close\r\n\
         \r\n\
         /b"
        output;
      Alcotest.(check bool)
        "server sent close_notify"
        true
        (ending = `Close_notify);
      raw_close raw);
    check_no_handler_error ()

  let with_raw_server ~response f client_side =
    with_listener
      (fun socket ->
         let* raw = raw_server socket in
         let* () = raw_read_head raw in
         let* () = raw_write raw response in
         f raw)
      client_side

  let test_write_over_5_records () =
    with_client (fun client ->
      let* _, body = request client (get "/over-5-records") in
      Alcotest.check body_result "response of 300 kB" (Ok big_body) body;
      let* _, body =
        request
          client
          ~body:big_body
          (Request.create
             ~headers:
               (Headers.of_list
                  [ "host", "localhost"
                  ; "content-length", string_of_int (String.length big_body)
                  ])
             `POST
             "/echo")
      in
      Alcotest.check body_result "request body of 300 kB" (Ok big_body) body;
      return ());
    check_no_handler_error ()

  let test_handler_reads_alpn_and_sni () =
    let ok = function Ok x -> x | Error (`Msg m) -> failwith m in
    let tls =
      ok
        (Tls.Config.server
           ~certificates:(`Single ([ certs.certificate ], certs.key))
           ~alpn_protocols:[ "h2"; "http/1.1" ]
           ())
    and client_tls =
      ok
        (Tls.Config.client
           ~authenticator:(Ache_test_certs.authenticator certs.ca)
           ~alpn_protocols:[ "http/1.1" ]
           ())
    in
    let handler (epoch : Tls.Core.epoch_data) reqd =
      let body =
        Printf.sprintf
          "alpn=%s sni=%s"
          (Option.value epoch.alpn_protocol ~default:"-")
          (Option.fold ~none:"-" ~some:Domain_name.to_string epoch.own_name)
      in
      Request_descriptor.respond_with_string
        reqd
        (Response.create
           ~headers:
             (Headers.of_list
                [ "content-length", string_of_int (String.length body) ])
           `OK)
        body
    in
    with_listener (serve_epoch ~tls handler) (fun connect ->
      let* socket = connect () in
      let* client = client ~tls:client_tls socket in
      let* _, body = request client (get "/") in
      Alcotest.check
        body_result
        "the handler reads the epoch"
        (Ok "alpn=http/1.1 sni=localhost")
        body;
      shutdown client)

  let test_client_sends_close_notify () =
    let server_saw = ref None in
    with_raw_server
      ~response:"HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nok"
      (fun raw ->
         let* saw = raw_read_until_eof raw in
         server_saw := Some saw;
         raw_end raw)
      (fun connect ->
         let* socket = connect () in
         let* client = client socket in
         let* _, body = request client (get "/") in
         Alcotest.check body_result "body" (Ok "ok") body;
         shutdown client);
    Alcotest.(check bool)
      "client sent close_notify and nothing else"
      true
      (!server_saw = Some ("", `Close_notify))

  let test_client_shutdown_with_pending_read () =
    let server_saw = ref None in
    let errors = ref [] in
    with_raw_server
      ~response:"HTTP/1.1 200 OK\r\ncontent-le"
      (fun raw ->
         let* saw = raw_read_until_eof raw in
         server_saw := Some saw;
         raw_end raw)
      (fun connect ->
         let* socket = connect () in
         let* client = client socket in
         let request_body =
           R.request
             client
             (get "/")
             ~error_handler:(fun error -> errors := error :: !errors)
             ~response_handler:(fun _ _ -> Alcotest.fail "unexpected response")
         in
         Body.Writer.close request_body;
         let* () = sleep 0.1 in
         shutdown client);
    Alcotest.(check bool)
      "client sent close_notify"
      true
      (!server_saw = Some ("", `Close_notify));
    Alcotest.(check int) "one error" 1 (List.length !errors);
    check_no_handler_error ()

  let test_cut_request_body () =
    with_raw (fun socket raw ->
      let* () =
        raw_write
          raw
          "POST /partial HTTP/1.1\r\n\
           host: localhost\r\n\
           content-length: 1000\r\n\
           \r\n\
           0123456789"
      in
      let* () = sleep 0.05 in
      hang_up socket);
    Alcotest.(check bool) "body reported cut" true !partial_body_cut;
    check_no_handler_error ()

  let response_then_close ~response ~close_notify () =
    let errors = ref [] in
    let result = ref (Error "no response") in
    with_raw_server
      ~response
      (fun raw ->
         let* () = if close_notify then raw_close raw else return () in
         raw_drop raw)
      (fun connect ->
         let* socket = connect () in
         let* client = client socket in
         let responded = ref false in
         let outcome, finish = promise () in
         let request_body =
           R.request
             client
             (get "/")
             ~error_handler:(fun error ->
               errors := error :: !errors;
               if not !responded then finish None)
             ~response_handler:(fun _ body ->
               responded := true;
               finish (Some (read_body body)))
         in
         Body.Writer.close request_body;
         let* outcome = await outcome in
         let* () =
           match outcome with
           | None -> return ()
           | Some body ->
             let* body = await body in
             result := body;
             return ()
         in
         shutdown client);
    !result, !errors

  let test_truncated_response via () =
    let body, errors = via ~response:close_delimited ~close_notify:false () in
    Alcotest.check body_result "body cut" (Error "partial") body;
    Alcotest.(check bool)
      "error handler got Truncated"
      true
      (match errors with [ `Exn exn ] -> exn == truncated | _ -> false)

  let test_close_notify_response via () =
    let body, errors = via ~response:close_delimited ~close_notify:true () in
    Alcotest.check body_result "body complete" (Ok "partial") body;
    Alcotest.(check int) "no error" 0 (List.length errors)

  let test_fixed_length_without_close_notify via () =
    let body, errors =
      via
        ~response:"HTTP/1.1 200 OK\r\ncontent-length: 8\r\n\r\ncomplete"
        ~close_notify:false
        ()
    in
    Alcotest.check body_result "body complete" (Ok "complete") body;
    Alcotest.(check int) "no error" 0 (List.length errors)

  let test_chunked_without_close_notify via () =
    let body, errors =
      via
        ~response:
          "HTTP/1.1 200 OK\r\n\
           transfer-encoding: chunked\r\n\
           \r\n\
           8\r\n\
           complete\r\n\
           0\r\n\
           \r\n"
        ~close_notify:false
        ()
    in
    Alcotest.check body_result "body complete" (Ok "complete") body;
    Alcotest.(check int) "no error" 0 (List.length errors)

  let test_no_response_without_close_notify via () =
    let body, errors = via ~response:"" ~close_notify:false () in
    Alcotest.check body_result "no response" (Error "no response") body;
    Alcotest.(check bool)
      "Connection_closed"
      true
      (match errors with [ `Connection_closed ] -> true | _ -> false)

  let test_untrusted_certificate () =
    let other_ca = Ache_test_certs.generate () in
    with_server (fun connect ->
      let* socket = connect () in
      try_bind
        (fun () -> client ~tls:(Ache_test_certs.client_config other_ca) socket)
        (fun _ -> Alcotest.fail "handshake succeeded")
        (fun exn ->
           if not (is_auth_failure exn)
           then Alcotest.failf "unexpected %s" (Printexc.to_string exn);
           check_client_closed socket;
           return ()))

  let send_plain_request connect =
    let* socket = connect () in
    let* () = write socket "GET / HTTP/1.1\r\nhost: localhost\r\n\r\n" in
    return socket

  let test_plain_text_client_closes () =
    with_server (fun connect ->
      let* socket = send_plain_request connect in
      hang_up socket)

  let test_handshake_no_timeout () =
    with_server (fun connect ->
      let* socket = connect () in
      let* state =
        first
          (fun () ->
             let* (_ : int) = read socket (Bytes.create 16) in
             return `Closed)
          (fun () ->
             let* () = sleep 0.5 in
             return `Open)
      in
      Alcotest.(check bool) "still open after 0.5 s" true (state = `Open);
      hang_up socket)

  let handshake_with peer =
    let result = ref None in
    with_server (fun connect ->
      let* socket = connect () in
      try_bind
        (fun () -> client ~peer socket)
        (fun client ->
           result := Some (Ok ());
           shutdown client)
        (fun exn ->
           result := Some (Error exn);
           check_client_closed socket;
           return ()));
    Option.get !result

  let check_accepted name peer =
    match handshake_with peer with
    | Ok () -> ()
    | Error exn ->
      Alcotest.failf "%s: rejected with %s" name (Printexc.to_string exn)

  let check_rejected name peer =
    match handshake_with peer with
    | Error exn when is_auth_failure exn -> ()
    | Error exn ->
      Alcotest.failf "%s: unexpected %s" name (Printexc.to_string exn)
    | Ok () -> Alcotest.failf "%s: handshake accepted" name

  let test_peer_host () =
    check_accepted "localhost" (`Host localhost);
    check_rejected
      "example.com"
      (`Host Domain_name.(host_exn (of_string_exn "example.com")))

  let test_peer_ip () =
    check_accepted "127.0.0.1" (`Ip (Ipaddr.of_string_exn "127.0.0.1"));
    check_rejected "127.0.0.2" (`Ip (Ipaddr.of_string_exn "127.0.0.2"))

  let test_peer_insecure () = check_accepted "no name" `Insecure_no_name_check

  let test_idle_timeout () =
    with_raw ~idle_timeout:0.2 (fun _ raw ->
      let* output, ending = raw_read_until_eof raw in
      Alcotest.(check string) "no response" "" output;
      Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
      raw_close raw);
    check_no_handler_error ()

  let test_head_timeout () =
    with_raw ~head_timeout:0.2 (fun _ raw ->
      let* () = raw_write raw "GET /a HTTP/1.1\r\n" in
      let* output, ending = raw_read_until_eof raw in
      Alcotest.(check bool)
        "408"
        true
        (String.starts_with ~prefix:"HTTP/1.1 408 Request Timeout\r\n" output);
      Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
      raw_close raw);
    Alcotest.(check int) "one error" 1 (List.length !server_errors);
    check_no_handler_error ()

  let test_idle_timeout_then_request () =
    with_raw ~idle_timeout:0.2 (fun _ raw ->
      let* () = sleep 0.3 in
      let* () = raw_write raw "GET /a HTTP/1.1\r\nhost: localhost\r\n\r\n" in
      let* output, ending = raw_read_until_eof raw in
      Alcotest.(check string) "no response" "" output;
      Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
      (* The idle close does not linger (decision 0023): the socket may be
         closed, and our request reset it. *)
      try_bind
        (fun () -> raw_close raw)
        return
        (fun exn -> if is_reset exn then return () else raise exn));
    Alcotest.(check int) "no error" 0 (List.length !server_errors);
    check_no_handler_error ()

  let test_reset_mid_head () =
    with_raw (fun socket raw ->
      let* () = raw_write raw "GET /a HTTP/1.1\r\nHo" in
      reset socket);
    check_no_handler_error ()

  let test_upgrade () =
    with_client (fun client ->
      let upgraded, resolve_upgraded = promise () in
      let request_body =
        R.request
          client
          (Request.create ~headers:upgrade_headers `GET "/upgrade")
          ~error_handler:(fun _ -> Alcotest.fail "request failed")
          ~response_handler:(fun response _body -> resolve_upgraded response)
      in
      Body.Writer.close request_body;
      let* response = await upgraded in
      Alcotest.(check int) "status" 101 (Status.to_code response.status);
      let message = "hello over echo" in
      let echoed, resolve_echoed = promise () in
      let received = Stdlib.Buffer.create 16 in
      let echo_client =
        Echo.create ~pending:message (fun t s ->
          Stdlib.Buffer.add_string received s;
          if Stdlib.Buffer.length received >= String.length message
          then (
            Echo.shutdown t;
            resolve_echoed (Stdlib.Buffer.contents received)))
      in
      upgrade client (Runtime.make (module Echo) echo_client);
      let* echoed = await echoed in
      Alcotest.(check string) "echoed" message echoed;
      return ());
    check_no_handler_error ()

  let test_upgrade_bytes_after_head () =
    with_raw (fun _ raw ->
      let* () =
        raw_write
          raw
          "GET /upgrade HTTP/1.1\r\n\
           host: localhost\r\n\
           connection: upgrade\r\n\
           upgrade: echo\r\n\
           \r\n\
           ping"
      in
      let* head = raw_take raw (String.length upgrade_response) in
      Alcotest.(check string) "101 then echoed bytes" upgrade_response head;
      let* () = raw_write raw "pong" in
      let* later = raw_take raw 4 in
      Alcotest.(check string) "later bytes echoed" "pong" later;
      raw_close raw)

  let test_upgrade_with_read_pending () =
    with_raw (fun _ raw ->
      let* () =
        raw_write
          raw
          "GET /upgrade-later HTTP/1.1\r\n\
           host: localhost\r\n\
           connection: upgrade\r\n\
           upgrade: echo\r\n\
           \r\n"
      in
      let* () = sleep 0.05 in
      let* () = raw_write raw "ping" in
      let* () = sleep 0.05 in
      Request_descriptor.respond_with_upgrade
        (Option.get !pending_upgrade)
        (Headers.of_list [ "connection", "upgrade"; "upgrade", "echo" ])
        (echo_upgrade ());
      let* head = raw_take raw (String.length upgrade_response) in
      Alcotest.(check string)
        "101 then the bytes sent before it"
        upgrade_response
        head;
      raw_close raw);
    check_no_handler_error ()

  let stray_outcome client =
    let result, resolve = promise () in
    let finished = ref false in
    let finish r =
      if not !finished
      then (
        finished := true;
        resolve r)
    in
    let writer =
      R.request
        client
        (get "/")
        ~error_handler:(function
          | `Connection_closed -> finish "Connection_closed"
          | `Malformed_response _ -> finish "Malformed_response"
          | `Invalid_response_body_length _ ->
            finish "Invalid_response_body_length"
          | `Exn exn -> finish (Printexc.to_string exn))
        ~response_handler:(fun response reader ->
          let body = Stdlib.Buffer.create 16 in
          let rec loop () =
            Body.Reader.schedule_read
              reader
              ~on_error:(fun () -> finish "body error")
              ~on_eof:(fun () ->
                finish
                  (Printf.sprintf
                     "%d %s"
                     (Status.to_code response.status)
                     (Stdlib.Buffer.contents body)))
              ~on_read:(fun bs ~off ~len ->
                Stdlib.Buffer.add_string
                  body
                  (Ache.Bigstring.substring bs ~off ~len);
                loop ())
          in
          loop ())
    in
    Body.Writer.close writer;
    await result

  let read_all socket =
    let buf = Bytes.create 0x4000 in
    let received = Stdlib.Buffer.create 0x4000 in
    let rec loop () =
      let* n = read socket buf in
      if n = 0
      then return (Stdlib.Buffer.contents received)
      else (
        Stdlib.Buffer.add_subbytes received buf 0 n;
        loop ())
    in
    loop ()

  let rec pump socket buf state data until =
    if until state data
    then return (state, data)
    else
      let* n = read socket buf in
      if n = 0 then Alcotest.fail "end of input";
      match Tls.Engine.handle_tls state (Bytes.sub_string buf 0 n) with
      | Ok (state, _, `Response response, `Data more) ->
        let* () = Option.fold ~none:(return ()) ~some:(write socket) response in
        pump socket buf state (data ^ Option.value more ~default:"") until
      | Error (failure, _) ->
        Alcotest.failf "TLS: %s" (Tls.Engine.string_of_failure failure)

  let handshake_done state _ = not (Tls.Engine.handshake_in_progress state)

  let test_no_record_after_fatal_alert () =
    with_server (fun connect ->
      let* socket = connect () in
      let buf = Bytes.create 0x4000 in
      let state, init =
        Tls.Engine.client (Tls.Config.peer client_config localhost)
      in
      let* () = write socket init in
      let* state, _ = pump socket buf state "" handshake_done in
      let state, request =
        Option.get
          (Tls.Engine.send_application_data
             state
             [ "POST /echo HTTP/1.1\r\n\
                host: localhost\r\n\
                content-length: 65536\r\n\
                \r\n"
             ; String.make 4096 'y'
             ])
      in
      let* () = write socket request in
      (* The server reads the request body while it responds: the bad record
         comes in the body, after the response starts. *)
      let rec has_data state = function
        | [] -> false
        | record :: rest ->
          (match Tls.Engine.handle_tls state record with
          | Ok (_, _, _, `Data (Some _)) -> true
          | Ok (state, _, _, `Data None) -> has_data state rest
          | Error (failure, _) ->
            Alcotest.failf
              "response record: %s"
              (Tls.Engine.string_of_failure failure))
      in
      let rec response_start prefix =
        if has_data state (records prefix)
        then return prefix
        else
          let* n = read socket buf in
          if n = 0 then Alcotest.fail "no response";
          response_start (prefix ^ Bytes.sub_string buf 0 n)
      in
      let* prefix = response_start "" in
      let* () = write socket bad_record in
      let* rest = read_all socket in
      let before, after = split_at_alert state (prefix ^ rest) in
      Alcotest.(check bool) "response records before the alert" true (before > 0);
      check_nothing_after_alert after;
      close socket)

  let test_client_no_record_after_fatal_alert () =
    let after = ref None in
    with_listener
      (fun socket ->
         let buf = Bytes.create 0x4000 in
         let* state, _ =
           pump
             socket
             buf
             (Tls.Engine.server server_config)
             ""
             (fun state data ->
                handshake_done state data
                && String.ends_with ~suffix:"\r\n\r\n" data)
         in
         let* () = write socket bad_record in
         let* rest = read_all socket in
         after := Some (snd (split_at_alert state rest));
         hang_up socket)
      (fun connect ->
         let* socket = connect () in
         let* client = client socket in
         let failed, fail = promise () in
         let reported = ref false in
         let request_body =
           R.request
             client
             (get "/")
             ~error_handler:(fun (_ : Client_connection.error) ->
               if not !reported
               then (
                 reported := true;
                 fail ()))
             ~response_handler:(fun _ _ -> Alcotest.fail "unexpected response")
         in
         Body.Writer.close request_body;
         let* () = await failed in
         shutdown client);
    check_nothing_after_alert (Option.get !after)

  let test_no_record_after_fatal_alert_in_head () =
    with_server (fun connect ->
      let* socket = connect () in
      let buf = Bytes.create 0x4000 in
      let state, init =
        Tls.Engine.client (Tls.Config.peer client_config localhost)
      in
      let* () = write socket init in
      let* state, _ = pump socket buf state "" handshake_done in
      (* The response to /a shows that the server decrypted the record, so the
         bad record comes in a later read, while the server reads a head. *)
      let state, request =
        Option.get
          (Tls.Engine.send_application_data
             state
             [ "GET /a HTTP/1.1\r\nhost: localhost\r\n\r\nGET / HTTP/1.1\r\n" ])
      in
      let* () = write socket request in
      let* state, _ =
        pump socket buf state "" (fun _ data ->
          String.ends_with ~suffix:"\r\n\r\n/a" data)
      in
      let* () = write socket bad_record in
      let* rest = read_all socket in
      check_nothing_after_alert (snd (split_at_alert state rest));
      close socket)

  (* Client: the answers to the records of one read are joined once. Joined
     record by record, 1,000 KeyUpdates in one write cost the client 4 to 7 MB
     in the major heap; joined once, about 300 KB. *)
  let test_client_many_key_updates () =
    let major_words = ref 0. in
    with_listener
      (fun socket ->
         let buf = Bytes.create 0x4000 in
         let* state, _ =
           pump
             socket
             buf
             (Tls.Engine.server server_config)
             ""
             (fun state data ->
                handshake_done state data
                && String.ends_with ~suffix:"\r\n\r\n" data)
         in
         let rec key_updates state acc = function
           | 0 -> state, String.concat "" (List.rev acc)
           | n ->
             (match Tls.Engine.key_update ~request:true state with
             | Ok (state, data) -> key_updates state (data :: acc) (n - 1)
             | Error _ -> Alcotest.fail "key update needs TLS 1.3")
         in
         let state, updates = key_updates state [] 1000 in
         let _, response =
           Option.get
             (Tls.Engine.send_application_data
                state
                [ "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nok" ])
         in
         let* () = write socket (updates ^ response) in
         let* (_ : string) = read_all socket in
         hang_up socket)
      (fun connect ->
         let* socket = connect () in
         let* client = client socket in
         let before = (Gc.quick_stat ()).major_words in
         let* outcome = stray_outcome client in
         major_words := (Gc.quick_stat ()).major_words -. before;
         Alcotest.(check string) "response" "200 ok" outcome;
         shutdown client);
    if !major_words > 250_000.
    then
      Alcotest.failf
        "%.0f words allocated in the major heap for 1,000 key updates"
        !major_words

  (* Client: TLS records that arrive on an idle connection (undici
     GHSA-35p6-xmwp-9g52). Application data or a close_notify closes the
     connection; a key update or an empty line does not. *)
  let test_stray_records_on_idle_connection () =
    let port, server =
      Ache_test_tls_stray.start server_config Ache_test_tls_stray.strays
    in
    List.iter
      (fun (name, _, expected) ->
         run port (fun socket ->
           let* client = client socket in
           let* first = stray_outcome client in
           Alcotest.(check string) (name ^ ": first") "200 ok" first;
           (* The stray records arrive while this thread does not run the read
              loop. *)
           await_record socket;
           let* second = stray_outcome client in
           Alcotest.(check string) (name ^ ": second") expected second;
           shutdown client))
      Ache_test_tls_stray.cases;
    Alcotest.(check (list bool))
      "second requests sent"
      Ache_test_tls_stray.second_requests_sent
      (List.map (fun second -> second <> "") (Domain.join server))

  let test_idle_flood () =
    let port, server = start_flood_server () in
    run ~rcvbuf:0x10000 port (fun socket ->
      let* client = client socket in
      let* first = stray_outcome client in
      Alcotest.(check string) "first" "200 ok" first;
      await_bytes socket (2 * 0x4020);
      let* second = stray_outcome client in
      Alcotest.(check string) "second" "Connection_closed" second;
      shutdown client);
    let written, total = Domain.join server in
    Alcotest.(check bool)
      (Printf.sprintf
         "%d of %d bytes written, 1 MiB or more unread"
         written
         total)
      true
      (written <= total - (1024 * 1024))
end
