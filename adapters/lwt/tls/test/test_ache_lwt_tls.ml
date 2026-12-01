open Ache
open Lwt.Infix
open Ache_test_tls_suite

let slow_reqd : Request_descriptor.t option ref = ref None
let stream_closed : unit Lwt.u option ref = ref None

let request_handler (addr : Unix.sockaddr) reqd =
  let body = Request_descriptor.request_body reqd in
  match (Request_descriptor.request reqd).target with
  | "/slow" ->
    Body.Reader.close body;
    slow_reqd := Some reqd
  | "/stream-forever" ->
    Body.Reader.close body;
    let response_body =
      Request_descriptor.respond_with_streaming reqd (Response.create `OK)
    in
    let chunk = String.make 65536 'x' in
    let rec loop () =
      Body.Writer.write_string response_body chunk;
      Body.Writer.flush response_body (function
        | `Written -> loop ()
        | `Closed -> Option.iter (fun u -> Lwt.wakeup_later u ()) !stream_closed)
    in
    loop ()
  | _ -> request_handler addr reqd

let run f = Lwt_main.run (Lwt_unix.with_timeout 10.0 f)

let close_if_open fd =
  if Lwt_unix.state fd = Lwt_unix.Closed
  then Lwt.return_unit
  else Lwt_unix.close fd

let with_listener handler f =
  let listening = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Lwt_unix.setsockopt listening Unix.SO_REUSEADDR true;
  Lwt_unix.bind listening Unix.(ADDR_INET (inet_addr_loopback, 0)) >>= fun () ->
  Lwt_unix.listen listening 16;
  let addr = Lwt_unix.getsockname listening in
  let accepted = ref [] in
  let clients = ref [] in
  let rec accept () =
    Lwt_unix.accept listening >>= fun (fd, client_addr) ->
    accepted := (fd, handler fd client_addr) :: !accepted;
    accept ()
  in
  let acceptor = accept () in
  let connect () =
    let fd = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    clients := fd :: !clients;
    Lwt_unix.connect fd addr >|= fun () -> fd
  in
  f connect >>= fun () ->
  Lwt_list.iter_s close_if_open !clients >>= fun () ->
  Lwt.cancel acceptor;
  Lwt_unix.close listening >>= fun () ->
  Lwt.join (List.map snd !accepted) >|= fun () ->
  List.iter
    (fun (fd, _) ->
       Alcotest.(check bool)
         "server file descriptor closed"
         true
         (Lwt_unix.state fd = Lwt_unix.Closed))
    !accepted

let with_server
      ?clock
      ?idle_timeout
      ?head_timeout
      ?body_timeout
      ?write_timeout
      ?stop
      ?grace
      f
  =
  reset ();
  run (fun () ->
    with_listener
      (Ache_lwt_tls.Server.create_connection_handler_with_fd
         ~on_handshake_error
         ~date:false
         ?clock
         ~idle_timeout
         ~head_timeout
         ~body_timeout
         ~write_timeout
         ?stop
         ?grace
         ~tls:server_config
         ~request_handler
         ~error_handler)
      f)

type raw =
  { tls : Tls_lwt.Unix.t
  ; output : Lwt_io.output_channel
  ; tcp_eof : bool ref
  ; fd : Lwt_unix.file_descr
  }

let raw_channels fd =
  let tcp_eof = ref false in
  let input =
    Lwt_io.make ~mode:Lwt_io.Input (fun buf off len ->
      Lwt_bytes.read fd buf off len >|= fun n ->
      if n = 0 then tcp_eof := true;
      n)
  in
  let output = Lwt_io.make ~mode:Lwt_io.Output (Lwt_bytes.write fd) in
  (input, output), tcp_eof

let raw_client fd =
  let ((_, output) as channels), tcp_eof = raw_channels fd in
  Tls_lwt.Unix.client_of_channels client_config ~host:localhost channels
  >|= fun tls -> { tls; output; tcp_eof; fd }

let raw_write raw s =
  Tls_lwt.Unix.write raw.tls s >>= fun () -> Lwt_io.flush raw.output

let raw_read_until_eof raw =
  let buf = Stdlib.Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    Tls_lwt.Unix.read raw.tls chunk >>= function
    | 0 ->
      Lwt.return
        ( Stdlib.Buffer.contents buf
        , if !(raw.tcp_eof) then `Tcp_eof else `Close_notify )
    | n ->
      Stdlib.Buffer.add_subbytes buf chunk 0 n;
      go ()
  in
  go ()

let raw_close raw =
  Tls_lwt.Unix.close raw.tls >>= fun () -> Lwt_unix.close raw.fd

module R = struct
  type 'a io = 'a Lwt.t

  let return = Lwt.return
  let bind = Lwt.bind
  let try_bind = Lwt.try_bind
  let both f g = Lwt.both (f ()) (g ())
  let first f g = Lwt.pick [ f (); g () ]
  let sleep = Lwt_unix.sleep

  type 'a promise = 'a Lwt.t

  let promise () =
    let p, u = Lwt.wait () in
    p, fun v -> if Lwt.is_sleeping p then Lwt.wakeup_later u v

  let await p = p

  type socket = Lwt_unix.file_descr

  let with_server ?idle_timeout ?head_timeout ?body_timeout ?write_timeout f =
    with_server ?idle_timeout ?head_timeout ?body_timeout ?write_timeout f

  let with_listener handler f =
    reset ();
    run (fun () -> with_listener (fun fd _ -> handler fd) f)

  let run ?rcvbuf port f =
    run (fun () ->
      let fd = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      Option.iter (Lwt_unix.setsockopt_int fd Unix.SO_RCVBUF) rcvbuf;
      Lwt_unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port))
      >>= fun () ->
      f fd >>= fun () -> close_if_open fd)

  let rec write fd s =
    if s = ""
    then Lwt.return_unit
    else
      Lwt_unix.write_string fd s 0 (String.length s) >>= fun n ->
      write fd (String.sub s n (String.length s - n))

  let read fd buf = Lwt_unix.read fd buf 0 (Bytes.length buf)

  let drain fd =
    let chunk = Bytes.create 4096 in
    let rec go () =
      read fd chunk >>= function 0 -> Lwt.return_unit | _ -> go ()
    in
    Lwt.catch go (fun (_ : exn) -> Lwt.return_unit)

  let hang_up = Lwt_unix.close

  let reset fd =
    Lwt_unix.setsockopt_optint fd Unix.SO_LINGER (Some 0);
    Lwt_unix.close fd

  let await_record fd = await_record (Lwt_unix.unix_file_descr fd)
  let await_bytes fd n = await_waiting_bytes (Lwt_unix.unix_file_descr fd) n

  let check_client_closed fd =
    Alcotest.(check bool)
      "client file descriptor closed"
      true
      (Lwt_unix.state fd = Lwt_unix.Closed)

  type nonrec raw = raw

  let raw_client = raw_client

  let raw_server fd =
    let ((_, output) as channels), tcp_eof = raw_channels fd in
    Tls_lwt.Unix.server_of_channels server_config channels >|= fun tls ->
    { tls; output; tcp_eof; fd }

  let raw_write = raw_write

  let raw_take raw n =
    let buf = Bytes.create n in
    let rec go off =
      if off = n
      then Lwt.return (Bytes.to_string buf)
      else
        Tls_lwt.Unix.read raw.tls ~off buf >>= function
        | 0 -> Lwt.return (Bytes.sub_string buf 0 off)
        | k -> go (off + k)
    in
    go 0

  let raw_read_head raw =
    let buf = Stdlib.Buffer.create 256 in
    let chunk = Bytes.create 1 in
    let rec go () =
      if String.ends_with ~suffix:"\r\n\r\n" (Stdlib.Buffer.contents buf)
      then Lwt.return_unit
      else
        Tls_lwt.Unix.read raw.tls chunk >>= function
        | 0 -> Lwt.return_unit
        | _ ->
          Stdlib.Buffer.add_char buf (Bytes.get chunk 0);
          go ()
    in
    go ()

  let raw_read_until_eof = raw_read_until_eof
  let raw_close = raw_close
  let raw_drop raw = close_if_open raw.fd
  let raw_end = raw_close

  type client = Ache_lwt_tls.Client.t

  let client ~tls ~peer fd =
    Ache_lwt_tls.Client.create_connection_with_fd ~tls ~peer fd

  let request client request = Ache_lwt_tls.Client.request client request
  let upgrade = Ache_lwt_tls.Client.upgrade
  let shutdown = Ache_lwt_tls.Client.shutdown
  let truncated = Ache_lwt_tls.Truncated

  let is_auth_failure = function
    | Tls_lwt.Tls_failure (`Error (`AuthenticationFailure _)) -> true
    | _ -> false

  let is_reset = function
    | Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> true
    | _ -> false
end

include Make (R)

let check_closed_within_2s since =
  let elapsed = Unix.gettimeofday () -. since in
  if elapsed > 2.0 then Alcotest.failf "closed after %.3f s" elapsed

let test_plain_text_client_waits () =
  let since = Unix.gettimeofday () in
  with_server ~idle_timeout:0.2 (fun connect ->
    send_plain_request connect >>= fun fd ->
    R.drain fd >>= fun () -> Lwt_unix.close fd);
  check_closed_within_2s since

let stalled_handshake ?idle_timeout ?head_timeout () =
  let since = Unix.gettimeofday () in
  with_server ?idle_timeout ?head_timeout (fun connect ->
    connect () >>= fun fd ->
    Lwt_unix.read fd (Bytes.create 16) 0 16 >>= fun n ->
    Alcotest.(check int) "server closed" 0 n;
    Lwt_unix.close fd);
  since

let test_handshake_timeout () =
  check_closed_within_2s (stalled_handshake ~idle_timeout:0.2 ())

let manual_clock () =
  let now = ref 0.
  and sleepers = ref [] in
  let sleep seconds =
    let p, u = Lwt.wait () in
    sleepers := (!now +. seconds, u) :: !sleepers;
    p
  in
  let advance seconds =
    now := !now +. seconds;
    let due, later = List.partition (fun (at, _) -> at <= !now) !sleepers in
    sleepers := later;
    List.iter (fun (_, u) -> Lwt.wakeup u ()) due
  in
  { Ache_lwt.Clock.now = (fun () -> !now); sleep }, advance

let test_handshake_timeout_reported () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:60. (fun connect ->
    connect () >>= fun fd ->
    Lwt.pause () >>= Lwt.pause >>= Lwt.pause >>= Lwt.pause >>= fun () ->
    advance 60.;
    Lwt_unix.read fd (Bytes.create 16) 0 16 >>= fun (_ : int) ->
    Lwt_unix.close fd);
  match !handshake_errors with
  | [ Lwt_unix.Timeout ] -> ()
  | errors ->
    Alcotest.failf
      "handshake errors: [%s]"
      (String.concat "; " (List.map Printexc.to_string errors))

let test_head_timeout () =
  with_server ~head_timeout:0.2 (fun connect ->
    connect () >>= raw_client >>= fun raw ->
    raw_write raw "GET /a HTTP/1.1\r\n" >>= fun () ->
    raw_read_until_eof raw >>= fun (output, ending) ->
    Alcotest.(check bool)
      "408"
      true
      (String.starts_with ~prefix:"HTTP/1.1 408 Request Timeout\r\n" output);
    Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
    raw_close raw)

let test_no_response_without_close_notify () =
  let errors = ref [] in
  with_raw_server ~response:"" R.raw_drop (fun connect ->
    connect () >>= fun fd ->
    client fd >>= fun client ->
    let failed, notify_failed = Lwt.wait () in
    let request_body =
      Ache_lwt_tls.Client.request
        client
        (get "/")
        ~error_handler:(fun error ->
          errors := error :: !errors;
          Lwt.wakeup_later notify_failed ())
        ~response_handler:(fun _ _ -> Alcotest.fail "unexpected response")
    in
    Body.Writer.close request_body;
    failed >>= fun () -> Ache_lwt_tls.Client.shutdown client);
  Alcotest.(check bool)
    "Connection_closed"
    true
    (match !errors with [ `Connection_closed ] -> true | _ -> false)

let test_handshake_head_timeout () =
  check_bounded "head_timeout" ~max:1.0 (stalled_handshake ~head_timeout:0.2 ())

let test_handshake_smaller_timeout () =
  check_bounded
    "head_timeout smaller"
    ~max:1.0
    (stalled_handshake ~idle_timeout:5.0 ~head_timeout:0.2 ());
  check_bounded
    "idle_timeout smaller"
    ~max:1.0
    (stalled_handshake ~idle_timeout:0.2 ~head_timeout:5.0 ())

let test_timeout_check_timing () =
  let fd = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, 0) in
  let bound =
    Ache_lwt_tls.Server.create_connection_handler_with_fd
      ~date:false
      ~config:Ache.Config.default
      ~idle_timeout:(Some 0.)
      ~head_timeout:(Some 1.)
      ~tls:server_config
      ~request_handler
      ~error_handler
  in
  (match bound fd addr with
  | (_ : unit Lwt.t) -> Alcotest.fail "expected Invalid_argument"
  | exception Invalid_argument _ -> ());
  Lwt_main.run (Lwt_unix.close fd)

let test_plain_text_handshake_error () =
  with_server (fun connect ->
    send_plain_request connect >>= fun fd ->
    Lwt_unix.shutdown fd Unix.SHUTDOWN_SEND;
    Lwt_unix.read fd (Bytes.create 4096) 0 4096 >>= fun n ->
    Alcotest.(check int) "server closed" 0 n;
    Lwt_unix.close fd);
  check_handshake_errors 1

let test_closed_before_handshake () =
  handshake_errors := [];
  let async_errors = ref [] in
  let hook = !Lwt.async_exception_hook in
  let async_method = Lwt_unix.default_async_method () in
  (Lwt.async_exception_hook := fun exn -> async_errors := exn :: !async_errors);
  (* With [Async_none] the close of the socket ends at once, so the handshake
     fails before the handler returns. *)
  Lwt_unix.set_default_async_method Lwt_unix.Async_none;
  Fun.protect
    ~finally:(fun () ->
      Lwt.async_exception_hook := hook;
      Lwt_unix.set_default_async_method async_method)
    (fun () ->
       run (fun () ->
         let fd, client = Lwt_unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
         Lwt_unix.close client >>= fun () ->
         let finished, finish = Lwt.wait () in
         Lwt.async (fun () ->
           Ache_lwt_tls.Server.create_connection_handler_with_fd
             ~on_handshake_error
             ~date:false
             ~tls:server_config
             ~request_handler
             ~error_handler
             fd
             (Unix.ADDR_UNIX "")
           >|= Lwt.wakeup_later finish);
         Lwt.pick [ finished; Lwt_unix.sleep 1. ] >|= fun () ->
         Alcotest.(check bool)
           "server file descriptor closed"
           true
           (Lwt_unix.state fd = Lwt_unix.Closed)));
  let names errors = String.concat "; " (List.map Printexc.to_string errors) in
  (match !async_errors with
  | [] -> ()
  | errors -> Alcotest.failf "async exceptions: [%s]" (names errors));
  match !handshake_errors with
  | [ End_of_file ] -> ()
  | errors -> Alcotest.failf "handshake errors: [%s]" (names errors)

let check_handshake_timers_bounded ~connections exchange =
  let previous = Lwt_engine.get () in
  Lwt_engine.set ~destroy:false (new Lwt_engine.select);
  let growth = ref 0 in
  Fun.protect
    ~finally:(fun () -> Lwt_engine.set previous)
    (fun () ->
       Lwt_main.run
       @@ Lwt_unix.with_timeout 60.0
       @@ fun () ->
       let listening = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
       Lwt_unix.setsockopt listening Unix.SO_REUSEADDR true;
       Lwt_unix.bind listening Unix.(ADDR_INET (inet_addr_loopback, 0))
       >>= fun () ->
       Lwt_unix.listen listening 16;
       let addr = Lwt_unix.getsockname listening in
       let open_connections = ref 0 in
       let rec accept () =
         Lwt_unix.accept listening >>= fun (fd, client_addr) ->
         incr open_connections;
         Lwt.async (fun () ->
           Ache_lwt_tls.Server.create_connection_handler_with_fd
             ~date:false
             ~idle_timeout:(Some 30.)
             ~head_timeout:(Some 30.)
             ~tls:server_config
             ~request_handler
             ~error_handler
             fd
             client_addr
           >|= fun () -> decr open_connections);
         accept ()
       in
       let acceptor = accept () in
       let earlier_live_sleeper = Lwt_unix.sleep 20. in
       let rec all_closed () =
         if !open_connections = 0
         then Lwt.return_unit
         else Lwt_unix.sleep 0.001 >>= all_closed
       in
       let rec exchanges n =
         if n = 0
         then all_closed ()
         else
           let fd = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
           Lwt_unix.connect fd addr >>= fun () ->
           exchange fd >>= fun () -> exchanges (n - 1)
       in
       exchanges (connections / 10) >>= fun () ->
       (* On OCaml 5.3 the live heap keeps settling for a few full major cycles
          after the first exchanges, by a constant that does not grow with the
          number of connections. *)
       let rec measure windows =
         let before = live_words () in
         exchanges connections >>= fun () ->
         growth := live_words () - before;
         if !growth > connections && windows > 1
         then measure (windows - 1)
         else Lwt.return_unit
       in
       measure 5 >>= fun () ->
       Lwt.cancel earlier_live_sleeper;
       Lwt.cancel acceptor;
       Lwt_unix.close listening);
  if !growth > connections
  then
    Alcotest.failf
      "heap grew by %d words over %d connections"
      !growth
      connections

let test_handshake_timers_bounded () =
  check_handshake_timers_bounded ~connections:300 (fun fd ->
    raw_client fd >>= fun raw ->
    raw_write
      raw
      "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
    >>= fun () ->
    raw_read_until_eof raw >>= fun (output, _) ->
    if not (String.ends_with ~suffix:"/hello" output)
    then Alcotest.failf "unexpected response %S" output;
    raw_close raw)

let test_cut_handshake_timers_bounded () =
  check_handshake_timers_bounded ~connections:1000 (fun fd ->
    Lwt_unix.sleep 0.001 >>= fun () -> Lwt_unix.close fd)

let test_stop_drains () =
  slow_reqd := None;
  let stop, stop_now = Lwt.wait () in
  with_server ~stop ~grace:5. (fun connect ->
    connect () >>= fun stalled ->
    connect () >>= raw_client >>= fun raw ->
    raw_write raw "GET /slow HTTP/1.1\r\nhost: localhost\r\n\r\n" >>= fun () ->
    let rec until_slow () =
      match !slow_reqd with
      | Some reqd -> Lwt.return reqd
      | None -> Lwt_unix.sleep 0.005 >>= until_slow
    in
    until_slow () >>= fun reqd ->
    let since = Unix.gettimeofday () in
    Lwt.wakeup_later stop_now ();
    let chunk = Bytes.create 16 in
    Lwt_unix.read stalled chunk 0 16 >>= fun n ->
    Alcotest.(check int) "handshake in progress closed" 0 n;
    check_bounded "handshake closed" ~max:1.0 since;
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers:(Headers.of_list [ "content-length", "4" ]) `OK)
      "done";
    raw_read_until_eof raw >>= fun (output, ending) ->
    Alcotest.(check string)
      "response with connection: close"
      "HTTP/1.1 200 OK\r\ncontent-length: 4\r\nconnection: close\r\n\r\ndone"
      output;
    Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
    Lwt_unix.close stalled >>= fun () -> raw_close raw);
  check_handshake_errors 0

let test_write_timeout () =
  let closed, notify_closed = Lwt.wait () in
  stream_closed := Some notify_closed;
  with_server ~write_timeout:0.3 (fun connect ->
    connect () >>= fun fd ->
    Lwt_unix.setsockopt_int fd Unix.SO_RCVBUF 4096;
    raw_client fd >>= fun raw ->
    raw_write raw "GET /stream-forever HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    let since = Unix.gettimeofday () in
    closed >>= fun () ->
    let elapsed = Unix.gettimeofday () -. since in
    if elapsed < 0.3 || elapsed > 1.5
    then Alcotest.failf "flush got `Closed after %.3f s" elapsed;
    Lwt_unix.close fd)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Alcotest.run
    "ache-lwt-tls"
    [ ( "tls"
      , [ case "GET" test_get
        ; case
            "client: TLS records on an idle connection"
            test_stray_records_on_idle_connection
        ; case
            "client: an idle connection flooded with data is dropped at the \
             first byte"
            test_idle_flood
        ; case
            "a streamed response: one TLS record for each 16 KiB"
            test_stream_records
        ; case "POST echo of 200 kB" test_post_echo
        ; case "client pipelines" test_client_pipelined
        ; case
            "pipelined requests and connection: close"
            test_pipelined_connection_close
        ; case "client sends close_notify" test_client_sends_close_notify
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
            test_no_response_without_close_notify
        ; case
            "when the timeout arguments are checked"
            test_timeout_check_timing
        ; case "untrusted certificate" test_untrusted_certificate
        ; case "plain-text client that closes" test_plain_text_client_closes
        ; case "plain-text client that waits" test_plain_text_client_waits
        ; case "handshake bounded by idle_timeout" test_handshake_timeout
        ; case
            "plain-text client reported to on_handshake_error"
            test_plain_text_handshake_error
        ; case
            "client closed before the handshake reported to on_handshake_error"
            test_closed_before_handshake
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
        ; case "stop closes a handshake and drains a request" test_stop_drains
        ; case
            "a client that stops reading is closed at write_timeout"
            test_write_timeout
        ; case "idle timeout" test_idle_timeout
        ; case "head timeout" test_head_timeout
        ; case
            "completed handshakes do not pile up timers"
            test_handshake_timers_bounded
        ; case
            "handshakes cut by the client do not pile up timers"
            test_cut_handshake_timers_bounded
        ] )
    ]
