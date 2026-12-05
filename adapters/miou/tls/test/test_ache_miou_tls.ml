open Ache
open Ache_test_tls_suite

let stream_closed = ref false
let paused = ref None

let request_handler (addr : Unix.sockaddr) reqd =
  let body = Request_descriptor.request_body reqd in
  match (Request_descriptor.request reqd).target with
  | "/ws-echo" ->
    let rec echo ws =
      match Ache_miou.Websocket.receive ws with
      | Some (Text message) ->
        Ache_miou.Websocket.send_text ws message;
        echo ws
      | Some (Binary _) | None -> ()
    in
    (match Ache_miou.Websocket.upgrade reqd echo with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | "/stream-forever" ->
    Body.Reader.close body;
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create
           ~headers:(Headers.of_list [ "transfer-encoding", "chunked" ])
           `OK)
    in
    let chunk = String.make 0x10000 'x' in
    let rec write n =
      if n = 0
      then Body.Writer.close response_body
      else (
        Body.Writer.write_string response_body chunk;
        Body.Writer.flush response_body (function
          | `Written -> write (n - 1)
          | `Closed -> stream_closed := true))
    in
    write 1024
  | "/pause-then-close" ->
    Body.Reader.close body;
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create
           ~headers:
             (Headers.of_list
                [ "content-length", string_of_int (2 * 0x10000)
                ; "connection", "close"
                ])
           `OK)
    in
    let chunk = String.make 0x10000 'x' in
    Body.Writer.write_string response_body chunk;
    Body.Writer.flush response_body (function
      | `Written ->
        paused :=
          Some
            (fun () ->
              Body.Writer.write_string response_body chunk;
              Body.Writer.close response_body)
      | `Closed -> ())
  | _ -> request_handler addr reqd

let resolve computation value =
  ignore (Miou.Computation.try_return computation value : bool)

let await computation =
  match Miou.Computation.await computation with
  | Ok value -> value
  | Error (exn, bt) -> Printexc.raise_with_backtrace exn bt

let with_timeout seconds f =
  let body = Miou.async f
  and timer =
    Miou.async (fun () ->
      Miou_unix.sleep seconds;
      Alcotest.fail "test timed out")
  in
  match Miou.await_first [ body; timer ] with
  | Ok value -> value
  | Error exn -> raise exn

let handlers_returned = ref 0

type socket =
  { fd : Miou_unix.file_descr
  ; mutable closed : bool
  }

let close socket =
  if not socket.closed
  then (
    socket.closed <- true;
    Miou_unix.close socket.fd)

let with_listener ?(listening = ignore) ?(connecting = ignore) handler f =
  handler_errors := [];
  handlers_returned := 0;
  let fds = open_fds () in
  Miou_unix.run ~domains:0 (fun () ->
    let setup = listening in
    let listening = Miou_unix.tcpv4 () in
    Miou_unix.bind_and_listen
      ~backlog:16
      listening
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    setup (Miou_unix.to_file_descr listening);
    let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
    let connected = ref 0
    and handlers_done = ref 0 in
    let server =
      Miou.async (fun () ->
        let orphans = Miou.orphans () in
        let rec accept () =
          let socket, peer = Miou_unix.accept listening in
          ignore
            (Miou.async ~orphans (fun () ->
               (try handler socket peer with
               | Miou.Cancelled as exn -> raise exn
               | exn -> handler_errors := exn :: !handler_errors);
               Miou_unix.close socket;
               incr handlers_done;
               incr handlers_returned)
             : unit Miou.t);
          accept ()
        in
        accept ())
    in
    let clients = ref [] in
    let connect () =
      incr connected;
      let socket = { fd = Miou_unix.tcpv4 (); closed = false } in
      clients := socket :: !clients;
      connecting (Miou_unix.to_file_descr socket.fd);
      Miou_unix.connect socket.fd addr;
      socket
    in
    Fun.protect
      ~finally:(fun () ->
        Miou.cancel server;
        Miou_unix.close listening)
      (fun () ->
         with_timeout 10.0 (fun () ->
           Fun.protect
             ~finally:(fun () -> List.iter close !clients)
             (fun () -> f connect);
           let rec wait n =
             if !handlers_done < !connected && n > 0
             then (
               Miou_unix.sleep 0.01;
               wait (n - 1))
           in
           wait 500;
           Alcotest.(check int)
             "connection handlers returned"
             !connected
             !handlers_done)));
  Alcotest.(check int) "no file descriptor leaked" fds (open_fds ())

(* Timeouts that a test does not give are off, not at their defaults. *)
let with_server
      ?idle_timeout
      ?head_timeout
      ?body_timeout
      ?write_timeout
      ?stop
      ?grace
      ?(wrap = Fun.id)
      ?listening
      ?connecting
      f
  =
  reset ();
  let handler =
    Ache_miou_tls.Server.create_connection_handler_with_fd
      ~on_handshake_error
      ~date:false
      ~idle_timeout
      ~head_timeout
      ~body_timeout
      ~write_timeout
      ?stop
      ?grace
      ~tls:server_config
      ~request_handler
      ~error_handler
  in
  with_listener ?listening ?connecting (wrap (fun fd addr -> handler fd addr)) f

type raw =
  { fd : Miou_unix.file_descr
  ; mutable state : Tls.Engine.state
  ; mutable received : string
  ; mutable ending : [ `Tcp_eof | `Close_notify ] option
  }

let raw_pull raw =
  let buf = Bytes.create 0x4000 in
  match Miou_unix.read raw.fd buf with
  | 0 | (exception Unix.Unix_error (ECONNRESET, _, _)) ->
    raw.ending <- Some `Tcp_eof
  | n ->
    (match Tls.Engine.handle_tls raw.state (Bytes.sub_string buf 0 n) with
    | Ok (state, eof, `Response response, `Data data) ->
      raw.state <- state;
      Option.iter (fun data -> raw.received <- raw.received ^ data) data;
      Option.iter (Miou_unix.write raw.fd) response;
      if Option.is_some eof then raw.ending <- Some `Close_notify
    | Error (failure, _) ->
      Alcotest.failf "raw TLS peer: %s" (Tls.Engine.string_of_failure failure))

let raw_handshake fd state =
  let raw = { fd; state; received = ""; ending = None } in
  while Tls.Engine.handshake_in_progress raw.state do
    if Option.is_some raw.ending then Alcotest.fail "raw handshake cut";
    raw_pull raw
  done;
  raw

let raw_client fd =
  let state, init =
    Tls.Engine.client (Tls.Config.peer client_config localhost)
  in
  Miou_unix.write fd init;
  raw_handshake fd state

let raw_write raw s =
  match Tls.Engine.send_application_data raw.state [ s ] with
  | Some (state, data) ->
    raw.state <- state;
    Miou_unix.write raw.fd data
  | None -> Alcotest.fail "raw TLS peer not ready"

let raw_close_notify raw =
  let state, data = Tls.Engine.send_close_notify raw.state in
  raw.state <- state;
  Miou_unix.write raw.fd data

let raw_take raw n =
  while String.length raw.received < n && Option.is_none raw.ending do
    raw_pull raw
  done;
  let n = min n (String.length raw.received) in
  let taken = String.sub raw.received 0 n in
  raw.received <- String.sub raw.received n (String.length raw.received - n);
  taken

let raw_read_until_eof raw =
  while Option.is_none raw.ending do
    raw_pull raw
  done;
  raw_take raw (String.length raw.received), Option.get raw.ending

let head_end s =
  let rec go i =
    if i + 4 > String.length s
    then None
    else if String.sub s i 4 = "\r\n\r\n"
    then Some (i + 4)
    else go (i + 1)
  in
  go 0

let raw_read_head raw =
  let rec find () =
    match head_end raw.received with
    | Some n -> n
    | None ->
      if Option.is_some raw.ending then Alcotest.fail "no request head";
      raw_pull raw;
      find ()
  in
  ignore (raw_take raw (find ()) : string)

let drain fd =
  let chunk = Bytes.create 4096 in
  let rec go () =
    match Miou_unix.read fd chunk with
    | 0 | (exception Unix.Unix_error _) -> ()
    | _ -> go ()
  in
  go ()

let shutdown_send (socket : socket) =
  Unix.shutdown (Miou_unix.to_file_descr socket.fd) SHUTDOWN_SEND

module R = struct
  include Direct

  let both f g =
    let a = Miou.async f in
    let b = Miou.async g in
    Miou.await_exn a, Miou.await_exn b

  let first f g =
    match Miou.await_first [ Miou.async f; Miou.async g ] with
    | Ok x -> x
    | Error exn -> raise exn

  let sleep = Miou_unix.sleep

  type 'a promise = 'a Miou.Computation.t

  let promise () =
    let c = Miou.Computation.create () in
    c, resolve c

  let await = await

  type nonrec socket = socket

  let with_server ?idle_timeout ?head_timeout ?body_timeout ?write_timeout f =
    with_server ?idle_timeout ?head_timeout ?body_timeout ?write_timeout f

  let with_listener handler f =
    with_listener (fun fd _ -> handler { fd; closed = false }) f

  let serve_epoch ~tls handler (s : socket) =
    let socket = Ache_miou_tls.server_of_fd tls s.fd in
    Ache_miou_tls.Server.create_connection_handler
      ~request_handler:(fun _ reqd ->
        match Ache_miou_tls.epoch socket with
        | Ok epoch -> handler epoch reqd
        | Error () -> failwith "no epoch")
      ~error_handler
      socket
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))

  let run ?rcvbuf port f =
    Miou_unix.run ~domains:0 (fun () ->
      let socket = { fd = Miou_unix.tcpv4 (); closed = false } in
      Option.iter
        (Unix.setsockopt_int (Miou_unix.to_file_descr socket.fd) Unix.SO_RCVBUF)
        rcvbuf;
      Miou_unix.connect
        socket.fd
        (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
      f socket;
      close socket)

  let write (socket : socket) s = Miou_unix.write socket.fd s
  let read (socket : socket) buf = Miou_unix.read socket.fd buf
  let hang_up = shutdown_send
  let close = close

  let reset (socket : socket) =
    Unix.setsockopt_optint
      (Miou_unix.to_file_descr socket.fd)
      SO_LINGER
      (Some 0);
    close socket

  let await_record (_ : socket) = Unix.sleepf 0.2

  let await_bytes (socket : socket) n =
    await_waiting_bytes (Miou_unix.to_file_descr socket.fd) n

  let check_client_closed (_ : socket) = ()
  let ports (socket : socket) = ports (Miou_unix.to_file_descr socket.fd)

  type nonrec raw = raw

  let raw_client (socket : socket) = raw_client socket.fd

  let raw_server (socket : socket) =
    raw_handshake socket.fd (Tls.Engine.server server_config)

  let raw_write raw s = if s <> "" then raw_write raw s
  let raw_take = raw_take
  let raw_read_head = raw_read_head
  let raw_read_until_eof = raw_read_until_eof
  let raw_close = raw_close_notify
  let raw_drop (_ : raw) = ()
  let raw_end (_ : raw) = ()

  type client = Ache_miou_tls.Client.t

  let client ~tls ~peer (socket : socket) =
    Ache_miou_tls.Client.create_connection_with_fd ~tls ~peer socket.fd

  let request client request = Ache_miou_tls.Client.request client request
  let upgrade = Ache_miou_tls.Client.upgrade
  let shutdown = Ache_miou_tls.Client.shutdown
  let truncated = Ache_miou_tls.Truncated

  let is_auth_failure = function
    | Tls_miou_unix.Tls_failure (`Error (`AuthenticationFailure _)) -> true
    | _ -> false

  let is_reset = function
    | Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> true
    | _ -> false
end

include Make (R)

let response_then_close ~response ~close_notify () =
  let errors = ref [] in
  let result = ref (Error "no response") in
  with_raw_server
    ~response
    (fun raw -> if close_notify then raw_close_notify raw)
    (fun connect ->
       let client = client (connect ()) in
       let finished = Miou.Computation.create () in
       let request_body =
         Ache_miou_tls.Client.request
           client
           (get "/")
           ~error_handler:(fun error ->
             errors := error :: !errors;
             resolve finished ())
           ~response_handler:(fun _ body ->
             let rec on_read bs ~off ~len =
               (result :=
                  match !result with
                  | Ok s | Error s ->
                    Error (s ^ Ache.Bigstring.substring bs ~off ~len));
               Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
             and on_eof () =
               (result := match !result with Ok s | Error s -> Ok s);
               resolve finished ()
             and on_error () = resolve finished () in
             result := Error "";
             Body.Reader.schedule_read body ~on_eof ~on_error ~on_read)
       in
       Body.Writer.close request_body;
       await finished;
       Ache_miou_tls.Client.shutdown client);
  !result, !errors

let test_plain_text_client_waits () =
  with_server ~idle_timeout:0.2 (fun connect ->
    let socket = send_plain_request connect in
    let since = Unix.gettimeofday () in
    drain socket.fd;
    check_bounded "plain text" ~max:2.0 since)

let stalled_handshake name ?idle_timeout ?head_timeout () =
  with_server ?idle_timeout ?head_timeout (fun connect ->
    let socket = connect () in
    let since = Unix.gettimeofday () in
    Alcotest.(check int)
      "server closed"
      0
      (Miou_unix.read socket.fd (Bytes.create 16));
    check_bounded name ~max:1.0 since)

let test_handshake_timeout_reported () =
  stalled_handshake "idle_timeout" ~idle_timeout:0.2 ();
  match !handshake_errors with
  | [ Failure _ ] -> ()
  | errors ->
    Alcotest.failf
      "handshake errors: [%s]"
      (String.concat "; " (List.map Printexc.to_string errors))

let test_handshake_timeout () =
  stalled_handshake "idle_timeout" ~idle_timeout:0.2 ()

let test_handshake_head_timeout () =
  stalled_handshake "head_timeout" ~head_timeout:0.2 ()

let test_handshake_smaller_timeout () =
  stalled_handshake
    "head_timeout smaller"
    ~idle_timeout:5.0
    ~head_timeout:0.2
    ();
  stalled_handshake
    "idle_timeout smaller"
    ~idle_timeout:0.2
    ~head_timeout:5.0
    ()

let test_head_timeout_then_data () =
  with_server ~head_timeout:0.2 (fun connect ->
    let raw = raw_client (connect () : socket).fd in
    raw_write raw "GET /a HTTP/1.1\r\n";
    let status = "HTTP/1.1 408 Request Timeout\r\n" in
    Alcotest.(check string)
      "status line"
      status
      (raw_take raw (String.length status));
    raw_write raw "host: localhost\r\n\r\n";
    raw_close_notify raw;
    let _, ending = raw_read_until_eof raw in
    Alcotest.(check bool) "close_notify" true (ending = `Close_notify));
  Alcotest.(check int) "one error" 1 (List.length !server_errors);
  check_no_handler_error ()

let test_epoch () =
  with_server (fun connect ->
    let socket = connect () in
    let tls =
      Ache_miou_tls.client_of_fd client_config ~peer:(`Host localhost) socket.fd
    in
    (match Ache_miou_tls.epoch tls with
    | Ok epoch ->
      Alcotest.(check bool)
        "server certificate"
        true
        (Option.is_some epoch.peer_certificate)
    | Error () -> Alcotest.fail "no epoch");
    let client = Ache_miou_tls.Client.create_connection tls in
    let _, body = request client (get "/epoch") in
    Alcotest.check body_result "body" (Ok "/epoch") body;
    Ache_miou_tls.Client.shutdown client);
  check_no_handler_error ()

let test_timeout_check_timing () =
  let raises f =
    match f () with () -> false | exception Invalid_argument _ -> true
  in
  Miou_unix.run ~domains:0 (fun () ->
    let fd = Miou_unix.tcpv4 () in
    let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, 0) in
    let bound =
      Ache_miou_tls.Server.create_connection_handler_with_fd
        ~date:false
        ~head_timeout:(Some (-1.))
        ~tls:server_config
        ~request_handler
        ~error_handler
    in
    Alcotest.(check bool)
      "bound: raises on a file descriptor"
      true
      (raises (fun () -> bound fd addr));
    Alcotest.(check bool)
      "every optional argument given: raises at once"
      true
      (raises (fun () ->
         ignore
           (Ache_miou_tls.Server.create_connection_handler_with_fd
              ~on_handshake_error:(fun _ _ -> ())
              ~date:false
              ~config:Ache.Config.default
              ~idle_timeout:(Some 1.)
              ~head_timeout:(Some (-1.))
              ~close_timeout:(Some 1.)
              ~body_timeout:(Some 1.)
              ~write_timeout:(Some 1.)
              ~stop:(Miou.Computation.create ())
              ~grace:1.
              ~tls:server_config
              ~request_handler
              ~error_handler
            : _ -> _ -> unit)));
    Miou_unix.close fd)

let test_zero_rtt_rejected () =
  Miou_unix.run ~domains:0 (fun () ->
    let fd = Miou_unix.tcpv4 () in
    check_zero_rtt_rejected "create_connection_handler_with_fd" (fun () ->
      Ache_miou_tls.Server.create_connection_handler_with_fd
        ~date:false
        ~tls:zero_rtt_server_config
        ~request_handler
        ~error_handler
        fd
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)));
    check_zero_rtt_rejected "server_of_fd" (fun () ->
      ignore (Ache_miou_tls.server_of_fd zero_rtt_server_config fd));
    Miou_unix.close fd)

let test_plain_text_handshake_error () =
  with_server (fun connect ->
    let socket = send_plain_request connect in
    shutdown_send socket;
    drain socket.fd);
  check_no_handler_error ();
  check_handshake_errors 1

let respond_while_body_read_waits ?idle_timeout () =
  pending_body := None;
  pending_body_failed := false;
  with_server ?idle_timeout ~body_timeout:0.2 (fun connect ->
    let raw = raw_client (connect () : socket).fd in
    raw_write
      raw
      "POST /respond-later HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 100000\r\n\
       \r\n\
       abc";
    let rec respond () =
      match !pending_body with
      | Some reqd ->
        Miou_unix.sleep 0.05;
        Request_descriptor.respond_with_string reqd (Response.create `OK) "late"
      | None ->
        Miou_unix.sleep 0.001;
        respond ()
    in
    respond ();
    let output, ending = raw_read_until_eof raw in
    Alcotest.(check string)
      "response"
      "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nlate"
      output;
    Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
    let rec wait n =
      if !handlers_returned = 0 && n > 0
      then (
        Miou_unix.sleep 0.01;
        wait (n - 1))
    in
    wait 200;
    Alcotest.(check int)
      "handler returns before the client closes"
      1
      !handlers_returned);
  Alcotest.(check bool) "request body failed" true !pending_body_failed;
  check_no_handler_error ()

let check_handshake_timers_bounded ~connections exchange =
  let growth = ref 0 in
  Miou_unix.run ~domains:0 (fun () ->
    let listening = Miou_unix.tcpv4 () in
    Miou_unix.bind_and_listen
      ~backlog:16
      listening
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
    let closed = ref 0 in
    let handler =
      Ache_miou_tls.Server.create_connection_handler_with_fd
        ~date:false
        ~idle_timeout:(Some 30.)
        ~head_timeout:(Some 30.)
        ~body_timeout:None
        ~write_timeout:None
        ~tls:server_config
        ~request_handler
        ~error_handler
    in
    let server =
      Miou.async (fun () ->
        let orphans = Miou.orphans () in
        let rec reap () =
          match Miou.care orphans with
          | Some (Some task) ->
            let (_ : (unit, exn) result) = Miou.await task in
            reap ()
          | Some None | None -> ()
        in
        let rec accept () =
          reap ();
          let socket, peer = Miou_unix.accept listening in
          ignore
            (Miou.async ~orphans (fun () ->
               Fun.protect
                 ~finally:(fun () ->
                   Miou_unix.close socket;
                   incr closed)
                 (fun () -> handler socket peer))
             : unit Miou.t);
          accept ()
        in
        accept ())
    in
    Fun.protect
      ~finally:(fun () ->
        Miou.cancel server;
        Miou_unix.close listening)
      (fun () ->
         with_timeout 10.0 (fun () ->
           let rec short_live_sleepers () =
             Miou_unix.sleep 0.01;
             short_live_sleepers ()
           in
           let live = Miou.async short_live_sleepers in
           let opened = ref 0 in
           let rec all_closed () =
             if !closed < !opened
             then (
               Miou_unix.sleep 0.001;
               all_closed ())
           in
           let exchanges n =
             for _ = 1 to n do
               let fd = Miou_unix.tcpv4 () in
               Miou_unix.connect fd addr;
               incr opened;
               Fun.protect
                 ~finally:(fun () -> Miou_unix.close fd)
                 (fun () -> exchange { fd; closed = false })
             done;
             all_closed ()
           in
           exchanges (connections / 10);
           let before = live_words () in
           exchanges connections;
           Miou_unix.sleep 0.6;
           growth := live_words () - before;
           Miou.cancel live)));
  if !growth > connections
  then
    Alcotest.failf
      "heap grew by %d words over %d connections"
      !growth
      connections

let test_handshake_timers_bounded () =
  check_handshake_timers_bounded ~connections:300 (fun socket ->
    raw_close_notify (raw_client socket.fd))

let test_cut_handshake_timers_bounded () =
  check_handshake_timers_bounded ~connections:1000 (fun (_ : socket) ->
    Miou_unix.sleep 0.001)

let test_websocket_echo () =
  with_server (fun connect ->
    let raw = raw_client (connect () : socket).fd in
    raw_write
      raw
      "GET /ws-echo HTTP/1.1\r\n\
       host: localhost\r\n\
       upgrade: websocket\r\n\
       connection: Upgrade\r\n\
       sec-websocket-key: dGhlIHNhbXBsZSBub25jZQ==\r\n\
       sec-websocket-version: 13\r\n\
       \r\n";
    raw_read_head raw;
    raw_write raw "\x81\x82\x00\x00\x00\x00hi";
    Alcotest.(check string) "echo" "\x81\x02hi" (raw_take raw 4);
    raw_write raw "\x88\x82\x00\x00\x00\x00\x03\xe8";
    Alcotest.(check string) "close echoed" "\x88\x02\x03\xe8" (raw_take raw 4);
    let rest, (_ : [ `Tcp_eof | `Close_notify ]) = raw_read_until_eof raw in
    Alcotest.(check string) "then the end" "" rest);
  check_no_handler_error ()

let hello_response = "HTTP/1.1 200 OK\r\ncontent-length: 6\r\n\r\n/hello"

let test_stop_idle_connection () =
  let stop = Miou.Computation.create () in
  with_server ~stop ~grace:2.0 (fun connect ->
    let raw = raw_client (connect () : socket).fd in
    raw_write raw "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n";
    Alcotest.(check string)
      "response"
      hello_response
      (raw_take raw (String.length hello_response));
    let since = Unix.gettimeofday () in
    resolve stop ();
    let rest, ending = raw_read_until_eof raw in
    Alcotest.(check string) "nothing more" "" rest;
    Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
    check_bounded "idle TLS connection" ~max:0.5 since);
  check_no_handler_error ()

let test_stop_during_handshake () =
  let stop = Miou.Computation.create () in
  with_server ~stop (fun connect ->
    let socket = connect () in
    Miou_unix.sleep 0.1;
    let since = Unix.gettimeofday () in
    resolve stop ();
    Alcotest.(check int)
      "server closed"
      0
      (Miou_unix.read socket.fd (Bytes.create 16));
    check_bounded "handshake" ~max:0.5 since);
  check_no_handler_error ();
  check_handshake_errors 0

let test_write_timeout () =
  stream_closed := false;
  with_server ~write_timeout:0.3 (fun connect ->
    let socket = connect () in
    let raw = raw_client socket.fd in
    raw_write raw "GET /stream-forever HTTP/1.1\r\nhost: localhost\r\n\r\n";
    let from = Unix.gettimeofday () in
    while (not !stream_closed) && Unix.gettimeofday () -. from < 3. do
      Miou_unix.sleep 0.01
    done;
    check_bounded "write timeout" ~max:1.5 from;
    Alcotest.(check bool) "the handler's flush got `Closed" true !stream_closed;
    let rec at_end () =
      match Miou_unix.read socket.fd (Bytes.create 0x10000) with
      | 0 -> ()
      | _ -> at_end ()
      | exception Unix.Unix_error (ECONNRESET, _, _) -> ()
    in
    at_end ());
  check_no_handler_error ()

let with_raw_client connect f = f (connect () : socket).fd

let test_key_update_answers_not_read () =
  skip_on_macos ();
  let write_timeout = 0.3 in
  let run = key_updates_run () in
  let server = ref None in
  let wrap handler fd addr =
    let unix_fd = Miou_unix.to_file_descr fd in
    Unix.setsockopt unix_fd TCP_NODELAY true;
    run.server_buffers <- buffer_sizes unix_fd;
    server := Some unix_fd;
    Fun.protect
      ~finally:(fun () -> run.closed_at <- Some (Unix.gettimeofday ()))
      (fun () -> handler fd addr)
  in
  report run (fun () ->
    with_server
      ~write_timeout
      ~wrap
      ~listening:(set_buffers ~send:32768 ~receive:(1 lsl 20))
      ~connecting:(set_buffers ~send:(1 lsl 20) ~receive:32768)
      (fun connect ->
         with_raw_client connect (fun fd ->
           let unix_fd = Miou_unix.to_file_descr fd in
           run.phase <- "connected";
           run.client_buffers <- buffer_sizes unix_fd;
           let raw = raw_client fd in
           run.phase <- "handshake done";
           let server = Option.get !server in
           let key_updates () =
             let buffer = Buffer.create 32768 in
             for _ = 1 to 1000 do
               match Tls.Engine.key_update ~request:true raw.state with
               | Ok (next, data) ->
                 raw.state <- next;
                 Buffer.add_string buffer data
               | Error failure ->
                 Alcotest.failf "key update: %a" Tls.Engine.pp_failure failure
             done;
             Buffer.contents buffer
           in
           let rec write data off =
             if off < String.length data
             then (
               run.writing <- true;
               match
                 Unix.single_write_substring
                   unix_fd
                   data
                   off
                   (String.length data - off)
               with
               | n ->
                 run.writing <- false;
                 wrote run n;
                 write data (off + n)
               | exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _)
                 ->
                 Miou_unix.blocking_write unix_fd;
                 write data off)
           in
           let rec send () =
             match write (key_updates ()) 0 with
             | () ->
               Miou.yield ();
               send ()
             | exception Unix.Unix_error ((EPIPE | ECONNRESET), _, _) ->
               run.writing <- false
           in
           let rec watch () =
             if Option.is_none run.closed_at
             then (
               observe run server;
               Miou_unix.sleep 0.01;
               watch ())
           in
           run.phase <- "sending";
           let sender = Miou.async send in
           let deadline =
             Miou.async (fun () ->
               Miou_unix.sleep 8.0;
               run.timed_out <- true)
           in
           let outcome = Miou.await_first [ Miou.async watch; deadline ] in
           Miou.cancel sender;
           run.phase <- "closing";
           match outcome with Ok () -> () | Error exn -> raise exn));
    check_closed run ~write_timeout;
    check_no_handler_error ())

let test_key_update_answers_read_slowly () =
  skip_on_macos ();
  let run = key_updates_run () in
  let server = ref None in
  let wrap handler fd addr =
    let unix_fd = Miou_unix.to_file_descr fd in
    set_buffers ~send:32768 ~receive:32768 unix_fd;
    run.server_buffers <- buffer_sizes unix_fd;
    server := Some unix_fd;
    Fun.protect
      ~finally:(fun () -> run.closed_at <- Some (Unix.gettimeofday ()))
      (fun () -> handler fd addr)
  in
  report run (fun () ->
    with_server ~write_timeout:1.0 ~wrap (fun connect ->
      with_raw_client connect (fun fd ->
        run.phase <- "connected";
        let unix_fd = Miou_unix.to_file_descr fd in
        set_buffers ~send:32768 ~receive:32768 unix_fd;
        run.client_buffers <- buffer_sizes unix_fd;
        let raw = raw_client fd in
        run.phase <- "handshake done";
        let key_updates () =
          let buffer = Buffer.create 32768 in
          for _ = 1 to 1000 do
            match Tls.Engine.key_update ~request:true raw.state with
            | Ok (next, data) ->
              raw.state <- next;
              Buffer.add_string buffer data
            | Error failure ->
              Alcotest.failf "key update: %a" Tls.Engine.pp_failure failure
          done;
          Buffer.contents buffer
        in
        let closed () = Alcotest.fail "closed while the client read" in
        let rec send () =
          let data = key_updates () in
          match Miou_unix.write fd data with
          | () ->
            wrote run (String.length data);
            Miou.yield ();
            send ()
          | exception Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> closed ()
        in
        let buf = Bytes.create 16384 in
        let rec read () =
          Miou_unix.sleep 0.01;
          match Miou_unix.read fd buf with
          | 0 | (exception Unix.Unix_error (ECONNRESET, _, _)) -> closed ()
          | n ->
            run.received <- run.received + n;
            read ()
        in
        let live_words () =
          Gc.full_major ();
          (Gc.stat ()).live_words
        in
        let growth () =
          Miou_unix.sleep 0.5;
          run.phase <- "measuring";
          let before = live_words () in
          Miou_unix.sleep 2.0;
          live_words () - before
        in
        run.phase <- "sending";
        let outcome =
          Miou.await_first
            [ Miou.async send; Miou.async read; Miou.async growth ]
        in
        (* TCP can hold the client's end back behind key updates that the server
           has not received, and no timeout of this server ends a read that
           waits: end the server's reads, so that the test ends. *)
        if Option.is_none run.closed_at
        then
          Option.iter
            (fun fd ->
               try Unix.shutdown fd SHUTDOWN_ALL with Unix.Unix_error _ -> ())
            !server;
        match outcome with
        | Error exn -> raise exn
        | Ok words ->
          if words > 65536
          then Alcotest.failf "the live heap grew by %d words in 2 s" words));
    check_no_handler_error ())

let test_key_update_answers_before_response_end () =
  skip_on_macos ();
  paused := None;
  let wrap handler fd addr =
    set_buffers ~send:32768 ~receive:32768 (Miou_unix.to_file_descr fd);
    handler fd addr
  in
  with_server ~wrap (fun connect ->
    with_raw_client connect (fun fd ->
      set_buffers ~send:32768 ~receive:32768 (Miou_unix.to_file_descr fd);
      let raw = raw_client fd in
      raw_write raw "GET /pause-then-close HTTP/1.1\r\nhost: localhost\r\n\r\n";
      let rec resume () =
        match !paused with
        | Some resume -> resume
        | None ->
          Miou_unix.sleep 0.01;
          resume ()
      in
      let resume = resume () in
      let key_updates = Buffer.create 0x40000 in
      for _ = 1 to 5000 do
        match Tls.Engine.key_update ~request:true raw.state with
        | Ok (next, data) ->
          raw.state <- next;
          Buffer.add_string key_updates data
        | Error failure ->
          Alcotest.failf "key update: %a" Tls.Engine.pp_failure failure
      done;
      let sender =
        Miou.async (fun () ->
          try Miou_unix.write fd (Buffer.contents key_updates) with
          | Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> ())
      in
      Miou_unix.sleep 0.3;
      resume ();
      let received = ref 0 in
      while Option.is_none raw.ending do
        raw_pull raw;
        received := !received + String.length raw.received;
        raw.received <- ""
      done;
      Miou.cancel sender;
      let head =
        "HTTP/1.1 200 OK\r\ncontent-length: 131072\r\nconnection: close\r\n\r\n"
      in
      Alcotest.(check int)
        "every response byte"
        (String.length head + (2 * 0x10000))
        !received;
      Alcotest.(check bool)
        "then close_notify"
        true
        (raw.ending = Some `Close_notify)));
  check_no_handler_error ()

let test_keep_alive_hint () =
  with_server ~idle_timeout:3.5 (fun connect ->
    let raw = raw_client (connect () : socket).fd in
    raw_write raw "GET /hint HTTP/1.1\r\nhost: localhost\r\n\r\n";
    let expected =
      "HTTP/1.1 200 OK\r\n\
       content-length: 5\r\n\
       Keep-Alive: timeout=3\r\n\
       \r\n\
       /hint"
    in
    Alcotest.(check string)
      "hint"
      expected
      (raw_take raw (String.length expected)));
  check_no_handler_error ()

let with_no_handler_error test () =
  test ();
  check_no_handler_error ()

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Alcotest.run
    "ache-miou-tls"
    [ ( "tls"
      , [ case "GET" test_get
        ; case
            "client: TLS records on an idle connection"
            test_stray_records_on_idle_connection
        ; case
            "client: an idle connection flooded with data is dropped at the \
             first byte"
            test_idle_flood
        ; case "Keep-Alive hint" test_keep_alive_hint
        ; case "write timeout: a client that stops reading" test_write_timeout
        ; Alcotest.test_case
            "a client that sends key updates and stops reading is closed after \
             write_timeout"
            `Quick
            test_key_update_answers_not_read
        ; Alcotest.test_case
            "a client that sends key updates and reads slowly does not grow \
             the heap"
            `Quick
            test_key_update_answers_read_slowly
        ; Alcotest.test_case
            "key update answers that wait on a full socket: the response that \
             ends after them is whole, then close_notify"
            `Quick
            test_key_update_answers_before_response_end
        ; case "stop closes an idle connection" test_stop_idle_connection
        ; case "stop ends a handshake in progress" test_stop_during_handshake
        ; case "WebSocket echo" test_websocket_echo
        ; case
            "a streamed response: one TLS record for each 16 KiB"
            test_stream_records
        ; case "one request record in two TCP reads" test_record_in_two_reads
        ; case "client_of_fd, epoch and create_connection" test_epoch
        ; case "POST echo of 200 kB" test_post_echo
        ; case "client pipelines" test_client_pipelined
        ; case
            "pipelined requests and connection: close"
            test_pipelined_connection_close
        ; case "client sends close_notify" test_client_sends_close_notify
        ; case "a handler reads ALPN and SNI" test_handler_reads_alpn_and_sni
        ; case "one write over 5 records" test_write_over_5_records
        ; case "no record after a fatal alert" test_no_record_after_fatal_alert
        ; case
            "no record after a fatal alert in a request head"
            test_no_record_after_fatal_alert_in_head
        ; case
            "client: no record after a fatal alert"
            test_client_no_record_after_fatal_alert
        ; case
            "client: 1,000 key updates in one write"
            test_client_many_key_updates
        ; case "request body cut without close_notify" test_cut_request_body
        ; case
            "close-delimited response cut without close_notify"
            (test_truncated_response response_then_close)
        ; case
            "close-delimited response ended by close_notify"
            (test_close_notify_response response_then_close)
        ; case
            "Content-Length response, no close_notify"
            (test_fixed_length_without_close_notify response_then_close)
        ; case
            "chunked response, no close_notify"
            (test_chunked_without_close_notify response_then_close)
        ; case
            "no response and no close_notify is Connection_closed"
            (test_no_response_without_close_notify response_then_close)
        ; case
            "when the timeout arguments are checked"
            test_timeout_check_timing
        ; case
            "a server config with a non-zero zero_rtt is rejected"
            test_zero_rtt_rejected
        ; case
            "untrusted certificate"
            (with_no_handler_error test_untrusted_certificate)
        ; case
            "plain-text client that closes"
            (with_no_handler_error test_plain_text_client_closes)
        ; case "plain-text client that waits" test_plain_text_client_waits
        ; case "handshake bounded by idle_timeout" test_handshake_timeout
        ; case
            "plain-text client reported to on_handshake_error"
            test_plain_text_handshake_error
        ; case
            "handshake timeout reported to on_handshake_error"
            test_handshake_timeout_reported
        ; case "handshake bounded by head_timeout" test_handshake_head_timeout
        ; case
            "handshake bounded by the smaller timeout"
            test_handshake_smaller_timeout
        ; case
            "handshake without a timeout waits for the client"
            test_handshake_no_timeout
        ; case "peer `Host" test_peer_host
        ; case "peer `Ip" test_peer_ip
        ; case "peer `Insecure_no_name_check" test_peer_insecure
        ; case "idle timeout" test_idle_timeout
        ; case
            "response while a body read waits: body_timeout"
            (respond_while_body_read_waits ?idle_timeout:None)
        ; case
            "response while a body read waits: body_timeout, idle_timeout"
            (respond_while_body_read_waits ~idle_timeout:0.2)
        ; case "head timeout" test_head_timeout
        ; case "input after a head timeout" test_head_timeout_then_data
        ; case "handler exception" test_handler_exception
        ; case "peer reset mid-head" test_reset_mid_head
        ; case "client upgrade" test_upgrade
        ; case
            "server upgrade with bytes after the head"
            (with_no_handler_error test_upgrade_bytes_after_head)
        ; case
            "server upgrade with bytes sent before the 101"
            test_upgrade_with_read_pending
        ; case "request after the idle timeout" test_idle_timeout_then_request
        ; case
            "Client.shutdown with a read pending"
            test_client_shutdown_with_pending_read
        ; case
            "completed handshakes do not pile up timers"
            test_handshake_timers_bounded
        ; case
            "handshakes cut by the client do not pile up timers"
            test_cut_handshake_timers_bounded
        ] )
    ]
