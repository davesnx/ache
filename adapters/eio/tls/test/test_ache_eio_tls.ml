open Ache
open Ache_test_tls_suite

let ktls = Sys.getenv_opt "ACHE_TEST_KTLS" = Some "1"

(* With the send direction in the kernel, Linux 6.12 cannot answer a key update
   request: the connection closes (see test_ktls_key_update_closes). *)
let skip_with_ktls () = if ktls then Alcotest.skip ()

external tcp_ulp : Unix.file_descr -> string = "ache_eio_tls_test_tcp_ulp"
external tls_tx : Unix.file_descr -> bool = "ache_eio_tls_test_tls_tx"
external set_tls_tx : Unix.file_descr -> bool = "ache_eio_tls_test_set_tls_tx"
external tcp_cork : Unix.file_descr -> bool = "ache_eio_tls_test_tcp_cork"

let kernel_tls =
  lazy
    (let listener = Unix.socket PF_INET SOCK_STREAM 0 in
     let client = Unix.socket PF_INET SOCK_STREAM 0 in
     Fun.protect
       ~finally:(fun () ->
         Unix.close listener;
         Unix.close client)
       (fun () ->
          Unix.bind listener (ADDR_INET (Unix.inet_addr_loopback, 0));
          Unix.listen listener 1;
          Unix.connect client (Unix.getsockname listener);
          let server, _ = Unix.accept listener in
          Fun.protect
            ~finally:(fun () -> Unix.close server)
            (fun () -> set_tls_tx server)))

let stream_closed : unit Eio.Promise.u option ref = ref None
let big_chunks = 256
let paused_release : unit Eio.Promise.t option ref = ref None

let request_handler addr reqd =
  let body = Request_descriptor.request_body reqd in
  match (Request_descriptor.request reqd).target with
  | "/ws-echo" ->
    let rec echo ws =
      match Ache_eio.Websocket.receive ws with
      | Some (Text message) ->
        Ache_eio.Websocket.send_text ws message;
        echo ws
      | Some (Binary message) ->
        Ache_eio.Websocket.send_binary ws message;
        echo ws
      | None -> ()
    in
    (match Ache_eio.Websocket.upgrade reqd echo with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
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
        | `Closed ->
          Option.iter (fun u -> Eio.Promise.resolve u ()) !stream_closed)
    in
    loop ()
  | "/big" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof:ignore ~on_error:ignore ~on_read
    in
    Body.Reader.schedule_read body ~on_eof:ignore ~on_error:ignore ~on_read;
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create
           ~headers:
             (Headers.of_list
                [ "content-length", string_of_int (big_chunks * 65536) ])
           `OK)
    in
    let chunk = String.make 65536 'x' in
    let rec loop n =
      if n = 0
      then Body.Writer.close response_body
      else (
        Body.Writer.write_string response_body chunk;
        Body.Writer.flush response_body (function
          | `Written -> loop (n - 1)
          | `Closed -> ()))
    in
    loop big_chunks
  | "/paused" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof:ignore ~on_error:ignore ~on_read
    in
    Body.Reader.schedule_read body ~on_eof:ignore ~on_error:ignore ~on_read;
    let response_body =
      Request_descriptor.respond_with_streaming reqd (Response.create `OK)
    in
    Body.Writer.flush response_body (fun _ ->
      Option.iter Eio.Promise.await !paused_release;
      Body.Writer.write_string response_body (String.make 65536 'z');
      Body.Writer.flush response_body ignore)
  | _ -> request_handler addr reqd

module Eof_flow = struct
  type t =
    { flow : Eio.Flow.two_way_ty Eio.Resource.t
    ; eof : bool ref
    }

  let read_methods = []

  let single_read t buf =
    match Eio.Flow.single_read t.flow buf with
    | n -> n
    | exception End_of_file ->
      t.eof := true;
      raise End_of_file

  let single_write t bufs = Eio.Flow.single_write t.flow bufs
  let copy t ~src = Eio.Flow.Pi.simple_copy ~single_write t ~src
  let shutdown t command = Eio.Flow.shutdown t.flow command
  let close (_ : t) = ()

  let handler =
    Eio.Resource.handler
      [ H
          ( Eio.Flow.Pi.Source
          , (module struct
              type nonrec t = t

              let read_methods = read_methods
              let single_read = single_read
            end) )
      ; H
          ( Eio.Flow.Pi.Sink
          , (module struct
              type nonrec t = t

              let single_write = single_write
              let copy = copy
            end) )
      ; H
          ( Eio.Flow.Pi.Shutdown
          , (module struct
              type nonrec t = t

              let shutdown = shutdown
            end) )
      ; H (Eio.Resource.Close, close)
      ]

  let wrap flow =
    let eof = ref false in
    ( (Eio.Resource.T
         ({ flow :> Eio.Flow.two_way_ty Eio.Resource.t; eof }, handler)
       : [ Eio.Flow.two_way_ty | Eio.Resource.close_ty ] Eio.Resource.t)
    , eof )
end

type flow = [ `Generic | `Unix ] Eio.Net.stream_socket_ty Eio.Resource.t

type raw =
  { tls : Tls_eio.t
  ; tcp_eof : bool ref
  ; reader : Eio.Buf_read.t
  ; socket : flow
  }

let raw_of socket tls_of_flow =
  let flow, tcp_eof = Eof_flow.wrap socket in
  let tls = tls_of_flow flow in
  { tls
  ; tcp_eof
  ; reader = Eio.Buf_read.of_flow tls ~max_size:1_000_000
  ; socket
  }

let raw_client socket =
  raw_of socket (Tls_eio.client_of_flow client_config ~host:localhost)

let raw_server socket = raw_of socket (Tls_eio.server_of_flow server_config)

let raw_read_until_eof raw =
  let output = Eio.Buf_read.take_all raw.reader in
  output, if !(raw.tcp_eof) then `Tcp_eof else `Close_notify

let run ?(posix = false) f =
  (if posix then Eio_posix.run else fun f -> Eio_main.run f) (fun env ->
    Eio.Time.with_timeout_exn (Eio.Stdenv.clock env) 10.0 (fun () ->
      Eio.Switch.run (fun sw -> f env sw)))

let with_unix_fd socket f =
  match Eio_unix.Resource.fd_opt socket with
  | Some fd -> Eio_unix.Fd.use_exn "socket" fd f
  | None -> Alcotest.fail "the socket has no file descriptor"

let with_listener ?(listening = ignore) ?connecting env sw handler f =
  handler_errors := [];
  let setup = listening in
  let listening =
    Eio.Net.listen
      ~sw
      ~backlog:16
      ~reuse_addr:true
      (Eio.Stdenv.net env)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  in
  with_unix_fd listening setup;
  let handlers_done = ref 0 in
  let connected = ref 0 in
  Eio.Fiber.fork_daemon ~sw (fun () ->
    let rec accept () =
      Eio.Net.accept_fork
        ~sw
        listening
        ~on_error:(fun exn -> handler_errors := exn :: !handler_errors)
        (fun socket addr ->
           Fun.protect
             ~finally:(fun () -> incr handlers_done)
             (fun () -> handler socket addr));
      accept ()
    in
    accept ());
  let connect sw =
    incr connected;
    match connecting with
    | None ->
      Eio.Net.connect
        ~sw
        (Eio.Stdenv.net env)
        (Eio.Net.listening_addr listening)
    | Some setup ->
      let fd = Unix.socket ~cloexec:true PF_INET SOCK_STREAM 0 in
      setup fd;
      Unix.connect
        fd
        (Eio_unix.Net.sockaddr_to_unix (Eio.Net.listening_addr listening));
      (Eio_unix.Net.import_socket_stream ~sw ~close_unix:true fd
        :> [ `Generic | `Unix ] Eio.Net.stream_socket_ty Eio.Resource.t)
  in
  f connect;
  let rec wait n =
    if !handlers_done < !connected && n > 0
    then (
      Eio.Time.sleep (Eio.Stdenv.clock env) 0.01;
      wait (n - 1))
  in
  wait 500;
  Alcotest.(check int) "connection handlers returned" !connected !handlers_done

let with_server
      ?posix
      ?(timeouts = false)
      ?idle_timeout
      ?head_timeout
      ?body_timeout
      ?write_timeout
      ?(wrap = Fun.id)
      ?listening
      ?connecting
      ?(ktls = ktls)
      f
  =
  reset ();
  let fds = open_fds () in
  run ?posix (fun env sw ->
    let clock = if timeouts then Some (Eio.Stdenv.clock env) else None in
    let handler =
      Ache_eio_tls.Server.create_connection_handler
        ~date:false
        ~ktls
        ?clock
        ~idle_timeout
        ~head_timeout
        ~body_timeout
        ~write_timeout
        ~on_handshake_error
        ~tls:server_config
        ~request_handler
        ~error_handler
    in
    with_listener
      ?listening
      ?connecting
      env
      sw
      (wrap (fun socket addr -> handler socket addr))
      (f env));
  Alcotest.(check int) "no file descriptor leaked" fds (open_fds ())

let drain socket =
  try
    let (_ : string) =
      Eio.Buf_read.parse_exn Eio.Buf_read.take_all ~max_size:65536 socket
    in
    ()
  with
  | Eio.Io _ -> ()

type socket =
  { sw : Eio.Switch.t
  ; flow : flow
  }

let connected connect f =
  Eio.Switch.run (fun sw -> f (fun () -> { sw; flow = connect sw }))

let use_fd socket f =
  Eio_unix.Fd.use_exn
    "await"
    (Option.get (Eio_unix.Resource.fd_opt socket.flow))
    f

module R = struct
  include Direct

  let both = Eio.Fiber.pair
  let first f g = Eio.Fiber.first f g
  let sleep = Eio_unix.sleep

  type 'a promise = 'a Eio.Promise.t

  let promise () =
    let p, u = Eio.Promise.create () in
    p, Eio.Promise.resolve u

  let await = Eio.Promise.await

  type nonrec socket = socket

  let with_server ?idle_timeout ?head_timeout ?body_timeout ?write_timeout f =
    with_server
      ~timeouts:(Option.is_some idle_timeout || Option.is_some head_timeout)
      ?idle_timeout
      ?head_timeout
      ?body_timeout
      ?write_timeout
      (fun _ connect -> connected connect f)

  let with_listener handler f =
    run (fun env sw ->
      with_listener
        env
        sw
        (fun flow _ -> handler { sw; flow })
        (fun connect -> connected connect f))

  let serve_epoch ~tls handler (s : socket) =
    let socket = Ache_eio_tls.server_of_flow tls s.flow in
    Ache_eio.Server.create_connection_handler
      ~request_handler:(fun _ reqd ->
        match Ache_eio_tls.epoch socket with
        | Ok epoch -> handler epoch reqd
        | Error () -> failwith "no epoch")
      ~error_handler
      socket
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))

  let run ?rcvbuf:_ port f =
    Eio_main.run (fun env ->
      Eio.Switch.run (fun sw ->
        f
          { sw
          ; flow =
              Eio.Net.connect
                ~sw
                (Eio.Stdenv.net env)
                (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
          }))

  let write socket s = Eio.Flow.copy_string s socket.flow

  let read socket buf =
    let cs = Cstruct.create (Bytes.length buf) in
    match Eio.Flow.single_read socket.flow cs with
    | n ->
      Cstruct.blit_to_bytes cs 0 buf 0 n;
      n
    | exception End_of_file -> 0

  let hang_up socket = Eio.Flow.shutdown socket.flow `Send
  let close (_ : socket) = ()

  let reset socket =
    Eio.Net.setsockopt socket.flow Eio.Net.Sockopt.SO_LINGER (Some 0);
    Eio.Flow.close socket.flow

  let await_record socket = use_fd socket await_record
  let await_bytes socket n = use_fd socket (fun fd -> await_waiting_bytes fd n)
  let check_client_closed (_ : socket) = ()
  let ports socket = use_fd socket ports

  type nonrec raw = raw

  let raw_client socket = raw_client socket.flow
  let raw_server socket = raw_server socket.flow
  let raw_write raw s = Eio.Flow.copy_string s raw.tls
  let raw_take raw n = Eio.Buf_read.take n raw.reader

  let raw_read_head raw =
    let rec go () = if Eio.Buf_read.line raw.reader = "" then () else go () in
    go ()

  let raw_read_until_eof = raw_read_until_eof
  let raw_close raw = Eio.Flow.shutdown raw.tls `Send
  let raw_drop raw = Eio.Flow.shutdown raw.socket `All
  let raw_end = raw_close

  type client = Ache_eio_tls.Client.t

  let client ~tls ~peer socket =
    Ache_eio_tls.Client.create_connection ~sw:socket.sw ~tls ~peer socket.flow

  let request client request = Ache_eio_tls.Client.request client request
  let upgrade = Ache_eio_tls.Client.upgrade
  let shutdown client = Eio.Promise.await (Ache_eio_tls.Client.shutdown client)
  let truncated = Ache_eio_tls.Truncated

  let is_auth_failure = function
    | Tls_eio.Tls_failure (`Error (`AuthenticationFailure _)) -> true
    | _ -> false

  let is_reset = function
    | Eio.Io (Eio.Net.E (Connection_reset _), _) -> true
    | _ -> false
end

include Make (R)

(* tls-eio 2.1.5 raises End_of_file at the end of TCP with or without
   close_notify, so a client on a plain Tls_eio flow cannot see the
   truncation. *)
let test_plain_tls_eio_flow_misses_truncation () =
  let errors = ref [] in
  let result = ref (Error "no response") in
  with_raw_server ~response:close_delimited R.raw_drop (fun connect ->
    let socket = connect () in
    let client =
      Ache_eio.Client.create_connection
        ~sw:socket.sw
        (Tls_eio.client_of_flow client_config ~host:localhost socket.flow)
    in
    let response, resolve = Eio.Promise.create () in
    let request_body =
      Ache_eio.Client.request
        client
        (get "/")
        ~error_handler:(fun error -> errors := error :: !errors)
        ~response_handler:(fun _ body ->
          Eio.Promise.resolve resolve (read_body body))
    in
    Body.Writer.close request_body;
    result := Eio.Promise.await (Eio.Promise.await response);
    Eio.Promise.await (Ache_eio.Client.shutdown client));
  Alcotest.check body_result "body reported complete" (Ok "partial") !result;
  Alcotest.(check int) "no error" 0 (List.length !errors)

let test_handshake_no_timeout () =
  with_server (fun env connect ->
    Eio.Switch.run (fun sw ->
      let socket = connect sw in
      let state =
        Eio.Fiber.first
          (fun () ->
             drain socket;
             `Closed)
          (fun () ->
             Eio.Time.sleep (Eio.Stdenv.clock env) 0.5;
             `Open)
      in
      Alcotest.(check bool) "still open after 0.5 s" true (state = `Open);
      Eio.Flow.shutdown socket `Send))

let test_untrusted_certificate () =
  test_untrusted_certificate ();
  Alcotest.(check int)
    "handshake error given to on_handshake_error"
    1
    (List.length !handshake_errors);
  check_no_handler_error ()

let test_timeout_check_timing () =
  let raises f =
    match f () with () -> false | exception Invalid_argument _ -> true
  in
  Eio_main.run (fun env ->
    Eio.Switch.run (fun sw ->
      let flow, _peer = Eio_unix.Net.socketpair_stream ~sw () in
      let bound =
        Ache_eio_tls.Server.create_connection_handler
          ~date:false
          ~head_timeout:(Some (-1.))
          ~tls:server_config
          ~request_handler
          ~error_handler
      in
      Alcotest.(check bool)
        "bound: raises on a flow"
        true
        (raises (fun () -> bound flow (`Unix "socketpair")));
      Alcotest.(check bool)
        "every optional argument given: raises at once"
        true
        (raises (fun () ->
           ignore
             (Ache_eio_tls.Server.create_connection_handler
                ~date:false
                ~config:Ache.Config.default
                ~clock:(Eio.Stdenv.clock env)
                ~idle_timeout:(Some 1.)
                ~head_timeout:(Some (-1.))
                ~close_timeout:(Some 1.)
                ~body_timeout:None
                ~write_timeout:None
                ~stop:(Eio.Promise.create_resolved ())
                ~grace:1.
                ~ktls:false
                ~on_handshake_error
                ~tls:server_config
                ~request_handler
                ~error_handler
              : _ -> _ -> unit)))))

let send_plain_request sw connect =
  let socket = connect sw in
  Eio.Flow.copy_string "GET / HTTP/1.1\r\nhost: localhost\r\n\r\n" socket;
  socket

let test_plain_text_client_waits () =
  with_server ~timeouts:true ~idle_timeout:0.2 (fun env connect ->
    Eio.Switch.run (fun sw ->
      let socket = send_plain_request sw connect in
      let since = Eio.Time.now (Eio.Stdenv.clock env) in
      drain socket;
      let elapsed = Eio.Time.now (Eio.Stdenv.clock env) -. since in
      Alcotest.(check bool) "closed by the handshake limit" true (elapsed < 2.0)));
  Alcotest.(check bool)
    "Timeout given to on_handshake_error"
    true
    (List.mem Eio.Time.Timeout !handshake_errors);
  check_no_handler_error ()

let test_handshake_timeout () =
  with_server ~timeouts:true ~idle_timeout:0.2 (fun env connect ->
    Eio.Switch.run (fun sw ->
      let socket = connect sw in
      let since = Eio.Time.now (Eio.Stdenv.clock env) in
      drain socket;
      let elapsed = Eio.Time.now (Eio.Stdenv.clock env) -. since in
      Alcotest.(check bool) "closed by the handshake limit" true (elapsed < 2.0)))

let test_head_timeout_then_data () =
  with_server ~timeouts:true ~head_timeout:0.2 (fun _ connect ->
    Eio.Switch.run (fun sw ->
      let raw = raw_client (connect sw) in
      let reader = Eio.Buf_read.of_flow raw.tls ~max_size:65536 in
      Eio.Flow.copy_string "GET /a HTTP/1.1\r\n" raw.tls;
      Alcotest.(check string)
        "status line"
        "HTTP/1.1 408 Request Timeout"
        (Eio.Buf_read.line reader);
      Eio.Flow.copy_string "host: localhost\r\n\r\n" raw.tls;
      Eio.Flow.shutdown raw.tls `Send;
      let (_ : string) = Eio.Buf_read.take_all reader in
      Alcotest.(check bool) "close_notify" false !(raw.tcp_eof)));
  Alcotest.(check int) "one error" 1 (List.length !server_errors);
  check_no_handler_error ()

let respond_while_body_read_waits ~timeouts () =
  pending_body := None;
  pending_body_failed := false;
  with_server ~timeouts ~idle_timeout:0.2 ~body_timeout:0.2 (fun env connect ->
    Eio.Switch.run (fun sw ->
      let socket = connect sw in
      let raw = raw_client socket in
      Eio.Flow.copy_string
        "POST /respond-later HTTP/1.1\r\n\
         host: localhost\r\n\
         content-length: 100000\r\n\
         \r\n\
         abc"
        raw.tls;
      let rec respond () =
        match !pending_body with
        | Some reqd ->
          Eio.Time.sleep (Eio.Stdenv.clock env) 0.05;
          Request_descriptor.respond_with_string
            reqd
            (Response.create `OK)
            "late"
        | None ->
          Eio.Time.sleep (Eio.Stdenv.clock env) 0.001;
          respond ()
      in
      respond ();
      let output, ending = raw_read_until_eof raw in
      Alcotest.(check string)
        "response"
        "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nlate"
        output;
      Alcotest.(check bool) "close_notify" true (ending = `Close_notify);
      Alcotest.(check bool)
        "server closes before the client sends close_notify"
        true
        (match
           Eio.Time.with_timeout_exn (Eio.Stdenv.clock env) 2.0 (fun () ->
             Eio.Flow.single_read socket (Cstruct.create 1))
         with
        | (_ : int) -> false
        | exception End_of_file -> true);
      Eio.Flow.shutdown raw.tls `Send));
  Alcotest.(check bool) "request body failed" true !pending_body_failed;
  check_no_handler_error ()

let test_cancel_connection_fiber () =
  server_errors := [];
  run (fun env sw ->
    let cancel, resolve_cancel = Eio.Promise.create () in
    let returned = ref false in
    with_listener
      env
      sw
      (fun socket addr ->
         Eio.Fiber.first
           (fun () ->
              Ache_eio_tls.Server.create_connection_handler
                ~date:false
                ~ktls
                ~tls:server_config
                ~request_handler
                ~error_handler
                socket
                addr)
           (fun () -> Eio.Promise.await cancel);
         returned := true)
      (fun connect ->
         Eio.Switch.run (fun sw ->
           let raw = raw_client (connect sw) in
           Eio.Flow.copy_string "GET /a HTTP/1.1\r\nHo" raw.tls;
           Eio.Time.sleep (Eio.Stdenv.clock env) 0.05;
           Eio.Promise.resolve resolve_cancel ();
           Eio.Time.sleep (Eio.Stdenv.clock env) 0.05;
           Alcotest.(check bool) "handler returned" true !returned)));
  Alcotest.(check int) "no error reported" 0 (List.length !server_errors);
  check_no_handler_error ()

let test_body_between_timed_reads () =
  with_server
    ~timeouts:true
    ~idle_timeout:0.3
    ~head_timeout:0.3
    (fun env connect ->
       Eio.Switch.run (fun sw ->
         let raw = raw_client (connect sw) in
         let reader = Eio.Buf_read.of_flow raw.tls ~max_size:65536 in
         Eio.Flow.copy_string
           "POST /echo HTTP/1.1\r\n\
            host: localhost\r\n\
            content-length: 6\r\n\
            \r\n\
            abc"
           raw.tls;
         Eio.Time.sleep (Eio.Stdenv.clock env) 0.05;
         Eio.Flow.copy_string "def" raw.tls;
         let echoed = "HTTP/1.1 200 OK\r\ncontent-length: 6\r\n\r\nabcdef" in
         Alcotest.(check string)
           "echo response"
           echoed
           (Eio.Buf_read.take (String.length echoed) reader);
         Eio.Flow.copy_string
           "GET /a HTTP/1.1\r\nhost: localhost\r\n\r\n"
           raw.tls;
         let rest = Eio.Buf_read.take_all reader in
         Alcotest.(check bool)
           "second response"
           true
           (String.starts_with ~prefix:"HTTP/1.1 200 OK\r\n" rest
           && String.ends_with ~suffix:"/a" rest);
         Alcotest.(check bool) "close_notify" false !(raw.tcp_eof);
         Eio.Flow.shutdown raw.tls `Send));
  Alcotest.(check int) "no error" 0 (List.length !server_errors);
  check_no_handler_error ()

let stalled_handshake ?idle_timeout ?head_timeout () =
  let elapsed = ref 0. in
  with_server ~timeouts:true ?idle_timeout ?head_timeout (fun env connect ->
    Eio.Switch.run (fun sw ->
      let socket = connect sw in
      let since = Eio.Time.now (Eio.Stdenv.clock env) in
      drain socket;
      elapsed := Eio.Time.now (Eio.Stdenv.clock env) -. since));
  !elapsed

let check_bounded name elapsed =
  if elapsed > 1.0 then Alcotest.failf "%s: closed after %.3f s" name elapsed

let test_handshake_head_timeout () =
  check_bounded "head_timeout" (stalled_handshake ~head_timeout:0.2 ())

let test_handshake_smaller_timeout () =
  check_bounded
    "head_timeout smaller"
    (stalled_handshake ~idle_timeout:5.0 ~head_timeout:0.2 ());
  check_bounded
    "idle_timeout smaller"
    (stalled_handshake ~idle_timeout:0.2 ~head_timeout:5.0 ())

let ws_frame opcode payload =
  let mask = "\x01\x02\x03\x04" in
  let len = String.length payload in
  assert (len < 126);
  String.make 1 (Char.chr (0x80 lor opcode))
  ^ String.make 1 (Char.chr (0x80 lor len))
  ^ mask
  ^ String.mapi
      (fun i c -> Char.chr (Char.code c lxor Char.code mask.[i land 3]))
      payload

let test_websocket_echo () =
  with_server (fun _ connect ->
    Eio.Switch.run (fun sw ->
      let raw = raw_client (connect sw) in
      Eio.Flow.copy_string
        "GET /ws-echo HTTP/1.1\r\n\
         host: localhost\r\n\
         upgrade: websocket\r\n\
         connection: Upgrade\r\n\
         sec-websocket-key: dGhlIHNhbXBsZSBub25jZQ==\r\n\
         sec-websocket-version: 13\r\n\
         \r\n"
        raw.tls;
      let reader = Eio.Buf_read.of_flow raw.tls ~max_size:65536 in
      let rec skip_head () =
        if Eio.Buf_read.line reader <> "" then skip_head ()
      in
      Alcotest.(check string)
        "101"
        "HTTP/1.1 101 Switching Protocols"
        (Eio.Buf_read.line reader);
      skip_head ();
      Eio.Flow.copy_string (ws_frame 0x1 "hello") raw.tls;
      Alcotest.(check string)
        "echo"
        "\x81\x05hello"
        (Eio.Buf_read.take 7 reader);
      Eio.Flow.copy_string (ws_frame 0x8 "\x03\xe8") raw.tls;
      Alcotest.(check string)
        "close echoed"
        "\x88\x02\x03\xe8"
        (Eio.Buf_read.take 4 reader);
      Eio.Flow.close raw.tls));
  check_no_handler_error ()

let with_stop_server f =
  server_errors := [];
  pending_body := None;
  let fds = open_fds () in
  run (fun env sw ->
    let clock = Eio.Stdenv.clock env in
    let stop, resolve_stop = Eio.Promise.create () in
    with_listener
      env
      sw
      (Ache_eio_tls.Server.create_connection_handler
         ~date:false
         ~ktls
         ~clock
         ~stop
         ~grace:1.0
         ~tls:server_config
         ~request_handler
         ~error_handler)
      (f clock (fun () ->
         Eio.Promise.resolve resolve_stop ();
         for _ = 1 to 3 do
           Eio.Fiber.yield ()
         done)));
  Alcotest.(check int) "no file descriptor leaked" fds (open_fds ())

let test_stop_drains () =
  with_stop_server (fun clock stop connect ->
    Eio.Switch.run (fun sw ->
      let raw = raw_client (connect sw) in
      Eio.Flow.copy_string
        "POST /respond-later HTTP/1.1\r\n\
         host: localhost\r\n\
         content-length: 0\r\n\
         \r\n"
        raw.tls;
      let rec reqd () =
        match !pending_body with
        | Some reqd -> reqd
        | None ->
          Eio.Time.sleep clock 0.001;
          reqd ()
      in
      let reqd = reqd () in
      stop ();
      Request_descriptor.respond_with_string
        reqd
        (Response.create
           ~headers:(Headers.of_list [ "content-length", "4" ])
           `OK)
        "done";
      let output, ending = raw_read_until_eof raw in
      Alcotest.(check string)
        "response"
        "HTTP/1.1 200 OK\r\ncontent-length: 4\r\nconnection: close\r\n\r\ndone"
        output;
      Alcotest.(check bool) "close_notify" true (ending = `Close_notify)));
  check_no_handler_error ()

let test_stop_during_handshake () =
  with_stop_server (fun clock stop connect ->
    Eio.Switch.run (fun sw ->
      let tcp = connect sw in
      Eio.Time.sleep clock 0.02;
      stop ();
      let output =
        Eio.Time.with_timeout_exn clock 0.5 (fun () ->
          Eio.Buf_read.parse_exn Eio.Buf_read.take_all ~max_size:65536 tcp)
      in
      Alcotest.(check string) "nothing sent" "" output));
  check_no_handler_error ()

let test_write_timeout () =
  let closed, resolve_closed = Eio.Promise.create () in
  stream_closed := Some resolve_closed;
  with_server ~write_timeout:0.3 (fun env connect ->
    Eio.Switch.run (fun sw ->
      let clock = Eio.Stdenv.clock env in
      let raw = raw_client (connect sw) in
      let start = Eio.Time.now clock in
      Eio.Flow.copy_string
        "GET /stream-forever HTTP/1.1\r\nhost: localhost\r\n\r\n"
        raw.tls;
      Eio.Promise.await closed;
      let elapsed = Eio.Time.now clock -. start in
      if elapsed > 1.5 then Alcotest.failf "closed after %.3f s" elapsed));
  stream_closed := None;
  check_no_handler_error ()

let test_key_update_during_response () =
  skip_with_ktls ();
  with_server (fun env connect ->
    Eio.Switch.run (fun sw ->
      let raw = raw_client (connect sw) in
      let chunk = String.make 65536 'y' in
      let chunks = 64 in
      Eio.Flow.copy_string
        (Printf.sprintf
           "POST /big HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n"
           (chunks * 65536))
        raw.tls;
      let size = big_chunks * 65536 in
      let received = ref 0 in
      Eio.Fiber.both
        (fun () ->
           for i = 1 to chunks do
             if i = chunks / 2 then Tls_eio.key_update ~request:true raw.tls;
             Eio.Flow.copy_string chunk raw.tls
           done)
        (fun () ->
           Eio.Time.sleep (Eio.Stdenv.clock env) 0.3;
           let reader = Eio.Buf_read.of_flow raw.tls ~max_size:65536 in
           let rec head () = if Eio.Buf_read.line reader <> "" then head () in
           head ();
           while !received < size do
             let part =
               Eio.Buf_read.take (min 65536 (size - !received)) reader
             in
             if not (String.for_all (Char.equal 'x') part)
             then Alcotest.fail "body";
             received := !received + String.length part
           done);
      Alcotest.(check int) "body" size !received;
      Eio.Flow.shutdown raw.tls `Send));
  check_no_handler_error ()

let engine_handshake socket =
  let state, init =
    Tls.Engine.client (Tls.Config.peer client_config localhost)
  in
  Eio.Flow.copy_string init socket;
  let buf = Cstruct.create 65536 in
  let rec loop state =
    if not (Tls.Engine.handshake_in_progress state)
    then state
    else
      let n = Eio.Flow.single_read socket buf in
      match
        Tls.Engine.handle_tls state (Cstruct.to_string buf ~off:0 ~len:n)
      with
      | Ok (state, _, `Response response, `Data _) ->
        Option.iter (fun r -> Eio.Flow.copy_string r socket) response;
        loop state
      | Error (failure, _) ->
        Alcotest.failf "handshake: %a" Tls.Engine.pp_failure failure
  in
  loop state

let test_key_update_answers_not_read () =
  skip_on_macos ();
  skip_with_ktls ();
  let write_timeout = 0.3 in
  let run = key_updates_run () in
  let server = ref None in
  let wrap handler socket addr =
    with_unix_fd socket (fun fd ->
      Unix.setsockopt fd TCP_NODELAY true;
      run.server_buffers <- buffer_sizes fd);
    server := Eio_unix.Resource.fd_opt socket;
    Fun.protect
      ~finally:(fun () -> run.closed_at <- Some (Unix.gettimeofday ()))
      (fun () -> handler socket addr)
  in
  report run (fun () ->
    with_server
      ~write_timeout
      ~wrap
      ~listening:(set_buffers ~send:32768 ~receive:(1 lsl 20))
      ~connecting:(set_buffers ~send:(1 lsl 20) ~receive:32768)
      (fun env connect ->
         Eio.Switch.run (fun sw ->
           let clock = Eio.Stdenv.clock env in
           let socket = connect sw in
           run.phase <- "connected";
           run.client_buffers <- with_unix_fd socket buffer_sizes;
           let state = ref (engine_handshake socket) in
           run.phase <- "handshake done";
           let server =
             match !server with
             | Some fd -> fd
             | None -> Alcotest.fail "the server socket has no file descriptor"
           in
           let key_updates () =
             let buffer = Buffer.create 32768 in
             for _ = 1 to 1000 do
               match Tls.Engine.key_update ~request:true !state with
               | Ok (next, data) ->
                 state := next;
                 Buffer.add_string buffer data
               | Error failure ->
                 Alcotest.failf "key update: %a" Tls.Engine.pp_failure failure
             done;
             Cstruct.of_string (Buffer.contents buffer)
           in
           let rec write data =
             if Cstruct.length data > 0
             then (
               run.writing <- true;
               let n = Eio.Flow.single_write socket [ data ] in
               run.writing <- false;
               wrote run n;
               write (Cstruct.shift data n))
           in
           let rec send () =
             match write (key_updates ()) with
             | () ->
               Eio.Fiber.yield ();
               send ()
             | exception (End_of_file | Eio.Io _) ->
               run.writing <- false;
               Eio.Fiber.await_cancel ()
           in
           let rec watch () =
             if Option.is_none run.closed_at
             then (
               Eio_unix.Fd.use_exn "select" server (observe run);
               Eio.Time.sleep clock 0.01;
               watch ())
           in
           run.phase <- "sending";
           (match
              Eio.Time.with_timeout clock 8.0 (fun () ->
                Ok (Eio.Fiber.first send watch))
            with
           | Ok () -> ()
           | Error `Timeout -> run.timed_out <- true);
           run.phase <- "closing"));
    check_closed run ~write_timeout;
    check_no_handler_error ())

let test_close_notify_blocked () =
  let write_timeout = 0.3 in
  let server = ref None in
  let closed_at = ref None in
  let wrap handler socket addr =
    server := Eio_unix.Resource.fd_opt socket;
    Fun.protect
      ~finally:(fun () -> closed_at := Some (Unix.gettimeofday ()))
      (fun () -> handler socket addr)
  in
  with_server
    ~posix:true
    ~write_timeout
    ~wrap
    ~listening:(set_buffers ~send:32768 ~receive:32768)
    ~connecting:(set_buffers ~send:32768 ~receive:32768)
    (fun env connect ->
       Eio.Switch.run (fun sw ->
         let clock = Eio.Stdenv.clock env in
         let socket = connect sw in
         let (_ : Tls.Engine.state) = engine_handshake socket in
         let server =
           match !server with
           | Some fd -> fd
           | None -> Alcotest.fail "the server socket has no file descriptor"
         in
         Eio.Time.sleep clock 0.1;
         let junk = String.make 4096 'x' in
         let filled = ref 0 in
         let rec fill () =
           let before = !filled in
           Eio_unix.Fd.use_exn "fill" server (fun fd ->
             let rec write () =
               match Unix.single_write_substring fd junk 0 4096 with
               | n ->
                 filled := !filled + n;
                 write ()
               | exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK), _, _) -> ()
             in
             write ());
           if !filled > before
           then (
             Eio.Time.sleep clock 0.05;
             fill ())
         in
         fill ();
         let full = Unix.gettimeofday () in
         with_unix_fd socket (fun fd -> Unix.shutdown fd SHUTDOWN_SEND);
         let rec wait () =
           if Option.is_none !closed_at && Unix.gettimeofday () -. full < 5.0
           then (
             Eio.Time.sleep clock 0.01;
             wait ())
         in
         wait ();
         match !closed_at with
         | None ->
           Alcotest.failf
             "still open 5 s after its send buffer filled with %d bytes"
             !filled
         | Some closed ->
           if closed -. full > write_timeout +. 0.5
           then
             Alcotest.failf
               "closed %.3f s after its send buffer filled"
               (closed -. full)));
  check_no_handler_error ()

let test_key_update_answers_read_slowly () =
  skip_on_macos ();
  skip_with_ktls ();
  let run = key_updates_run () in
  let server = ref None in
  let wrap handler socket addr =
    with_unix_fd socket (fun fd ->
      set_buffers ~send:32768 ~receive:32768 fd;
      run.server_buffers <- buffer_sizes fd);
    server := Eio_unix.Resource.fd_opt socket;
    Fun.protect
      ~finally:(fun () -> run.closed_at <- Some (Unix.gettimeofday ()))
      (fun () -> handler socket addr)
  in
  report run (fun () ->
    with_server ~write_timeout:1.0 ~wrap (fun env connect ->
      Eio.Switch.run (fun sw ->
        let clock = Eio.Stdenv.clock env in
        let socket = connect sw in
        run.phase <- "connected";
        with_unix_fd socket (fun fd ->
          set_buffers ~send:32768 ~receive:32768 fd;
          run.client_buffers <- buffer_sizes fd);
        let state = ref (engine_handshake socket) in
        run.phase <- "handshake done";
        let key_updates () =
          let buffer = Buffer.create 32768 in
          for _ = 1 to 1000 do
            match Tls.Engine.key_update ~request:true !state with
            | Ok (next, data) ->
              state := next;
              Buffer.add_string buffer data
            | Error failure ->
              Alcotest.failf "key update: %a" Tls.Engine.pp_failure failure
          done;
          Buffer.contents buffer
        in
        let closed () = Alcotest.fail "closed while the client read" in
        let rec send () =
          let data = key_updates () in
          match Eio.Flow.copy_string data socket with
          | () ->
            wrote run (String.length data);
            Eio.Fiber.yield ();
            send ()
          | exception (End_of_file | Eio.Io _) -> closed ()
        in
        let buf = Cstruct.create 16384 in
        let rec read () =
          Eio.Time.sleep clock 0.01;
          match Eio.Flow.single_read socket buf with
          | n ->
            run.received <- run.received + n;
            read ()
          | exception (End_of_file | Eio.Io _) -> closed ()
        in
        let live_words () =
          Gc.full_major ();
          (Gc.stat ()).live_words
        in
        let growth () =
          Eio.Time.sleep clock 0.5;
          run.phase <- "measuring";
          let before = live_words () in
          Eio.Time.sleep clock 2.0;
          live_words () - before
        in
        run.phase <- "sending";
        let words = Eio.Fiber.any [ send; read; growth ] in
        run.phase <- "closing";
        (* TCP can hold the client's end back behind key updates that the server
           has not received, and no timeout of this server ends a read that
           waits: end the server's reads, so that the test ends. *)
        Option.iter
          (fun fd ->
             Eio_unix.Fd.use fd ~if_closed:ignore (fun fd ->
               try Unix.shutdown fd SHUTDOWN_ALL with Unix.Unix_error _ -> ()))
          !server;
        if words > 65536
        then Alcotest.failf "the live heap grew by %d words in 2 s" words));
    check_no_handler_error ())

let with_fd flow f =
  Option.iter
    (fun fd -> Eio_unix.Fd.use_exn "setsockopt" fd f)
    (Eio_unix.Resource.fd_opt flow)

(* A TCP flow in memory. Writes wait while [blocked] and give their bytes to
   [on_write]; reads return at once what [push] queued, without a yield. So the
   test decides which fiber of the client runs when. *)
module Gated = struct
  type t =
    { mutable input : string
    ; readable : Eio.Condition.t
    ; mutable blocked : bool
    ; opened : Eio.Condition.t
    ; mutable waiting : int
    ; mutable on_write : string -> unit
    }

  let rec single_read t buf =
    if t.input = ""
    then (
      Eio.Condition.await_no_mutex t.readable;
      single_read t buf)
    else
      let n = Int.min (Cstruct.length buf) (String.length t.input) in
      Cstruct.blit_from_string t.input 0 buf 0 n;
      t.input <- String.sub t.input n (String.length t.input - n);
      n

  let rec single_write t bufs =
    if t.blocked
    then (
      t.waiting <- t.waiting + 1;
      Eio.Condition.await_no_mutex t.opened;
      t.waiting <- t.waiting - 1;
      single_write t bufs)
    else (
      t.on_write (Cstruct.copyv bufs);
      Cstruct.lenv bufs)

  let copy t ~src = Eio.Flow.Pi.simple_copy ~single_write t ~src
  let shutdown (_ : t) (_ : Eio.Flow.shutdown_command) = ()
  let read_methods = []
  let close (_ : t) = ()
end

let gated () =
  let t =
    { Gated.input = ""
    ; readable = Eio.Condition.create ()
    ; blocked = false
    ; opened = Eio.Condition.create ()
    ; waiting = 0
    ; on_write = ignore
    }
  in
  let handler =
    Eio.Resource.handler
      (Eio.Resource.bindings (Eio.Flow.Pi.two_way (module Gated))
      @ [ H (Eio.Resource.Close, Gated.close) ])
  in
  t, (Eio.Resource.T (t, handler) : flow)

let push (t : Gated.t) data =
  t.input <- t.input ^ data;
  Eio.Condition.broadcast t.readable

(* The client's reader holds the writer slot to send its answer to a first key
   update, and waits on the socket. A body write comes meanwhile. Then the
   socket takes bytes, and the reader at once reads a second key update and
   sends its answer. The body's records must use the keys that this second
   answer announces: a client that encrypted them before it took the slot sends
   them with the keys of the first update, after the second answer. *)
let test_client_write_order_after_key_updates () =
  let until what f =
    let rec go tries =
      if not (f ())
      then
        if tries = 0
        then Alcotest.failf "the client did not get to: %s" what
        else (
          Eio.Fiber.yield ();
          go (tries - 1))
    in
    go 10_000
  in
  Eio_main.run (fun _ ->
    match
      Eio.Switch.run (fun sw ->
        let gate, flow = gated () in
        let server = Records.create (Tls.Engine.server server_config) in
        let server_failed = ref None in
        gate.on_write <-
          (fun data ->
            match Records.feed server data with
            | replies -> List.iter (push gate) replies
            | exception exn ->
              if Option.is_none !server_failed then server_failed := Some exn);
        let client =
          Ache_eio_tls.Client.create_connection
            ~sw
            ~tls:client_config
            ~peer:(`Host localhost)
            flow
        in
        let body =
          Ache_eio_tls.Client.request
            client
            ~flush_headers_immediately:true
            (Request.create
               ~headers:
                 (Headers.of_list
                    [ "host", "localhost"; "content-length", "4" ])
               `POST
               "/echo")
            ~error_handler:ignore
            ~response_handler:(fun _ _ -> ())
        in
        until "the request head" (fun () ->
          Stdlib.Buffer.length server.plain > 0);
        let key_update () =
          match Tls.Engine.key_update ~request:true server.state with
          | Ok (state, data) ->
            server.state <- state;
            push gate data
          | Error _ -> Alcotest.fail "key update"
        in
        gate.blocked <- true;
        key_update ();
        until "the first answer, waiting" (fun () -> gate.waiting = 1);
        Body.Writer.write_string body "body";
        Body.Writer.flush body ignore;
        for _ = 1 to 20 do
          Eio.Fiber.yield ()
        done;
        key_update ();
        gate.blocked <- false;
        Eio.Condition.broadcast gate.opened;
        until "the body" (fun () ->
          Option.is_some !server_failed
          || String.ends_with
               ~suffix:"body"
               (Stdlib.Buffer.contents server.plain));
        Alcotest.(check (option string))
          "the server decrypts every record"
          None
          (Option.map Printexc.to_string !server_failed);
        (* Ends the client's fibers. *)
        raise Exit)
    with
    | () -> ()
    | exception Exit -> ())

let test_write_cancelled_behind_key_update () =
  let release, resolve_release = Eio.Promise.create () in
  paused_release := Some release;
  run (fun env sw ->
    let clock = Eio.Stdenv.clock env in
    let within seconds what f =
      match Eio.Time.with_timeout_exn clock seconds f with
      | v -> v
      | exception Eio.Time.Timeout ->
        Alcotest.failf "%s after %.1f s" what seconds
    in
    with_listener
      env
      sw
      (fun socket addr ->
         with_fd socket (fun fd ->
           Unix.setsockopt fd TCP_NODELAY true;
           Unix.setsockopt_int fd SO_SNDBUF 32768;
           Unix.setsockopt_int fd SO_RCVBUF 32768);
         Ache_eio_tls.Server.create_connection_handler
           ~date:false
           ~ktls
           ~idle_timeout:None
           ~head_timeout:None
           ~body_timeout:None
           ~write_timeout:(Some 0.3)
           ~tls:server_config
           ~request_handler
           ~error_handler
           socket
           addr)
      (fun connect ->
         let socket = connect sw in
         with_fd socket (fun fd ->
           Unix.setsockopt_int fd SO_SNDBUF 32768;
           Unix.setsockopt_int fd SO_RCVBUF 32768);
         let state = ref (engine_handshake socket) in
         let request =
           let s, request =
             Option.get
               (Tls.Engine.send_application_data
                  !state
                  [ "POST /paused HTTP/1.1\r\n\
                     host: localhost\r\n\
                     content-length: 100000000\r\n\
                     \r\n\
                     a"
                  ])
           in
           state := s;
           request
         in
         Eio.Flow.copy_string request socket;
         let buf = Cstruct.create 65536 in
         let pending = Buffer.create 65536 in
         let data = Buffer.create 1024 in
         let close_notify = ref false in
         let records_after_close_notify = ref 0 in
         let consume () =
           let rs = records (Buffer.contents pending) in
           let used = List.fold_left (fun n r -> n + String.length r) 0 rs in
           let rest = Buffer.sub pending used (Buffer.length pending - used) in
           Buffer.clear pending;
           Buffer.add_string pending rest;
           List.iter
             (fun record ->
                if !close_notify then incr records_after_close_notify;
                match Tls.Engine.handle_tls !state record with
                | Ok (s, eof, _, `Data d) ->
                  state := s;
                  Option.iter (Buffer.add_string data) d;
                  if Option.is_some eof then close_notify := true
                | Error (failure, _) ->
                  Alcotest.failf "record: %a" Tls.Engine.pp_failure failure)
             rs
         in
         let read () =
           match Eio.Flow.single_read socket buf with
           | n ->
             Buffer.add_string pending (Cstruct.to_string buf ~off:0 ~len:n);
             consume ();
             true
           | exception (End_of_file | Eio.Io _) -> false
         in
         within 1.0 "no response head" (fun () ->
           while Buffer.length data = 0 do
             if not (read ()) then Alcotest.fail "closed before the response"
           done);
         let last_write = ref (Eio.Time.now clock) in
         let send_updates () =
           let rec batch st acc n =
             if n = 0
             then st, String.concat "" (List.rev acc)
             else
               match Tls.Engine.key_update ~request:true st with
               | Ok (st, out) -> batch st (out :: acc) (n - 1)
               | Error _ -> Alcotest.fail "key_update"
           in
           let rec loop () =
             let st, out = batch !state [] 256 in
             state := st;
             Eio.Flow.copy_string out socket;
             last_write := Eio.Time.now clock;
             loop ()
           in
           try loop () with Eio.Io _ -> Eio.Fiber.await_cancel ()
         in
         let rec until_blocked () =
           Eio.Time.sleep clock 0.05;
           if Eio.Time.now clock -. !last_write < 0.5 then until_blocked ()
         in
         Eio.Fiber.first send_updates (fun () ->
           within 5.0 "the client's writes never blocked" until_blocked;
           Eio.Promise.resolve resolve_release ();
           Eio.Time.sleep clock 1.0);
         within 2.0 "the server did not close the connection" (fun () ->
           while read () do
             ()
           done);
         let body = Buffer.contents data in
         Alcotest.(check bool)
           "no data of the timed-out write"
           false
           (String.contains body 'z');
         Alcotest.(check bool) "no close_notify" false !close_notify;
         Alcotest.(check int)
           "records after close_notify"
           0
           !records_after_close_notify));
  paused_release := None

let engine_response socket state =
  let buf = Cstruct.create 65536 in
  let data = Buffer.create 256 in
  let rec loop state =
    match Eio.Flow.single_read socket buf with
    | n ->
      (match
         Tls.Engine.handle_tls state (Cstruct.to_string buf ~off:0 ~len:n)
       with
      | Ok (state, eof, _, `Data d) ->
        Option.iter (Buffer.add_string data) d;
        if Option.is_some eof then `Close_notify else loop state
      | Error (failure, _) -> `Failure failure)
    | exception (End_of_file | Eio.Io _) -> `Eof
  in
  let ending = loop state in
  Buffer.contents data, ending

let pp_ending ppf = function
  | `Close_notify -> Fmt.string ppf "close_notify"
  | `Eof -> Fmt.string ppf "end of TCP"
  | `Failure f -> Tls.Engine.pp_failure ppf f

let with_engine_client f =
  with_server (fun env connect ->
    Eio.Switch.run (fun sw ->
      let socket = connect sw in
      with_unix_fd socket (fun fd -> Unix.setsockopt fd TCP_NODELAY true);
      let state = engine_handshake socket in
      let clock = Eio.Stdenv.clock env in
      Eio.Time.with_timeout_exn clock 2.0 (fun () -> f clock socket state)))

let hello_request state =
  Option.get
    (Tls.Engine.send_application_data
       state
       [ "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n" ])

let check_hello (data, ending) =
  if
    not
      (String.ends_with ~suffix:"\r\n\r\n/hello" data && ending = `Close_notify)
  then Alcotest.failf "response %S, then %a" data pp_ending ending

let test_record_length_over_limit () =
  with_engine_client (fun _ socket state ->
    Eio.Flow.copy_string "\x17\x03\x03\xff\xff" socket;
    match engine_response socket state with
    | "", `Failure (`Alert Tls.Packet.RECORD_OVERFLOW) -> ()
    | data, ending ->
      Alcotest.failf "response %S, then %a" data pp_ending ending)

let test_request_one_byte_at_a_time () =
  with_engine_client (fun clock socket state ->
    let state, request = hello_request state in
    String.iter
      (fun c ->
         Eio.Flow.copy_string (String.make 1 c) socket;
         Eio.Time.sleep clock 0.001)
      request;
    check_hello (engine_response socket state));
  check_no_handler_error ()

let test_read_ends_in_record_header () =
  with_engine_client (fun clock socket state ->
    let state, request = hello_request state in
    Eio.Flow.copy_string (String.sub request 0 3) socket;
    Eio.Time.sleep clock 0.05;
    Eio.Flow.copy_string
      (String.sub request 3 (String.length request - 3))
      socket;
    check_hello (engine_response socket state));
  check_no_handler_error ()

let test_eof_inside_record () =
  with_engine_client (fun _ socket state ->
    let state, request = hello_request state in
    Eio.Flow.copy_string
      (String.sub request 0 (String.length request / 2))
      socket;
    Eio.Flow.shutdown socket `Send;
    match engine_response socket state with
    | "", `Close_notify -> ()
    | data, ending ->
      Alcotest.failf "response %S, then %a" data pp_ending ending);
  check_no_handler_error ()

let malformed_records =
  [ "length 0xffff", "\x17\x03\x03\xff\xff", 0
  ; "length 2^14 + 2049", "\x17\x03\x03\x48\x01", 0
  ; "length 2^14 + 2048, garbage", "\x17\x03\x03\x48\x00", 0x4800
  ; "length 1", "\x17\x03\x03\x00\x01", 1
  ; "length 0", "\x17\x03\x03\x00\x00", 0
  ]

let malformed_outcomes () =
  List.map
    (fun (name, header, body) ->
       let outcome = ref "" in
       with_engine_client (fun _ socket state ->
         Eio.Flow.copy_string (header ^ String.make body '\x00') socket;
         let data, ending = engine_response socket state in
         outcome := Fmt.str "%s: %S, then %a" name data pp_ending ending);
       !outcome)
    malformed_records

let test_malformed_records () =
  Alcotest.(check (list string))
    "outcomes"
    [ "length 0xffff: \"\", then alert record overflow"
    ; "length 2^14 + 2049: \"\", then alert record overflow"
    ; "length 2^14 + 2048, garbage: \"\", then alert bad record mac"
    ; "length 1: \"\", then alert bad record mac"
    ; "length 0: \"\", then alert bad record mac"
    ]
    (malformed_outcomes ())

let read_response raw =
  let rec head length =
    match Eio.Buf_read.line raw.reader with
    | "" -> length
    | line ->
      (match String.split_on_char ':' (String.lowercase_ascii line) with
      | [ "content-length"; n ] -> head (int_of_string (String.trim n))
      | _ -> head length)
  in
  let length = head 0 in
  Eio.Buf_read.take length raw.reader

let with_ktls_server f =
  if not (Lazy.force kernel_tls) then Alcotest.skip ();
  let server = ref None in
  let wrap handler socket addr =
    server := Eio_unix.Resource.fd_opt socket;
    handler socket addr
  in
  with_server ~ktls:true ~wrap (fun env connect ->
    Eio.Switch.run (fun sw ->
      let raw = raw_client (connect sw) in
      let server_fd f () =
        match !server with
        | Some fd -> Eio_unix.Fd.use_exn "getsockopt" fd f
        | None -> Alcotest.fail "the server socket has no file descriptor"
      in
      f
        env
        raw
        (server_fd (fun fd -> tcp_ulp fd, tls_tx fd))
        (server_fd tcp_cork)))

let test_ktls_send () =
  with_ktls_server (fun _ raw ulp _ ->
    Eio.Flow.copy_string
      "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n"
      raw.tls;
    Alcotest.(check string) "GET" "/hello" (read_response raw);
    Alcotest.(check (pair string bool))
      "kernel TLS on the server socket"
      ("tls", true)
      (ulp ());
    let payload = String.init 200_000 (fun i -> Char.chr (97 + (i mod 26))) in
    Eio.Flow.copy_string
      (Printf.sprintf
         "POST /echo HTTP/1.1\r\n\
          host: localhost\r\n\
          content-length: %d\r\n\
          connection: close\r\n\
          \r\n\
          %s"
         (String.length payload)
         payload)
      raw.tls;
    Alcotest.(check string) "POST echo" payload (read_response raw);
    let rest, eof = raw_read_until_eof raw in
    Alcotest.(check string) "after the response" "" rest;
    Alcotest.(check bool) "close_notify" true (eof = `Close_notify));
  check_no_handler_error ()

let test_ktls_uncorked () =
  with_ktls_server (fun _ raw _ corked ->
    Eio.Flow.copy_string "GET /big HTTP/1.1\r\nhost: localhost\r\n\r\n" raw.tls;
    let rec head () = if Eio.Buf_read.line raw.reader <> "" then head () in
    head ();
    for _ = 1 to big_chunks do
      ignore (Eio.Buf_read.take 65536 raw.reader : string)
    done;
    Alcotest.(check bool) "TCP_CORK after the response" false (corked ()))

let test_ktls_key_update_closes () =
  with_ktls_server (fun _ raw ulp _ ->
    Eio.Flow.copy_string
      "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n"
      raw.tls;
    Alcotest.(check string) "GET" "/hello" (read_response raw);
    Alcotest.(check (pair string bool))
      "kernel TLS on the server socket"
      ("tls", true)
      (ulp ());
    Tls_eio.key_update ~request:true raw.tls;
    Eio.Flow.copy_string
      "GET /again HTTP/1.1\r\nhost: localhost\r\n\r\n"
      raw.tls;
    let rest, eof = raw_read_until_eof raw in
    Alcotest.(check string) "no response" "" rest;
    Alcotest.(check bool) "no close_notify" true (eof = `Tcp_eof))

let () =
  (* On OCaml 5.5, the first Eio_main.run of a process opens a pipe pair that
     stays open: run it once so the descriptor counts of with_server do not
     include it. *)
  Eio_main.run ignore;
  Alcotest.run
    "ache-eio-tls"
    [ ( "tls"
      , [ Alcotest.test_case "GET" `Quick test_get
        ; Alcotest.test_case
            "client: TLS records on an idle connection"
            `Quick
            test_stray_records_on_idle_connection
        ; Alcotest.test_case
            "a streamed response: one TLS record for each 16 KiB"
            `Quick
            test_stream_records
        ; Alcotest.test_case
            "one request record in two TCP reads"
            `Quick
            test_record_in_two_reads
        ; Alcotest.test_case "POST echo of 200 kB" `Quick test_post_echo
        ; Alcotest.test_case
            "a handler reads ALPN and SNI"
            `Quick
            test_handler_reads_alpn_and_sni
        ; Alcotest.test_case
            "one write over 5 records"
            `Quick
            test_write_over_5_records
        ; Alcotest.test_case "client pipelines" `Quick test_client_pipelined
        ; Alcotest.test_case
            "pipelined requests and connection: close"
            `Quick
            test_pipelined_connection_close
        ; Alcotest.test_case
            "client sends close_notify"
            `Quick
            test_client_sends_close_notify
        ; Alcotest.test_case
            "request body cut without close_notify"
            `Quick
            test_cut_request_body
        ; Alcotest.test_case
            "close-delimited response cut without close_notify"
            `Quick
            (test_truncated_response response_then_close)
        ; Alcotest.test_case
            "close-delimited response ended by close_notify"
            `Quick
            (test_close_notify_response response_then_close)
        ; Alcotest.test_case
            "Content-Length response, no close_notify"
            `Quick
            (test_fixed_length_without_close_notify response_then_close)
        ; Alcotest.test_case
            "chunked response, no close_notify"
            `Quick
            (test_chunked_without_close_notify response_then_close)
        ; Alcotest.test_case
            "no response and no close_notify is Connection_closed"
            `Quick
            (test_no_response_without_close_notify response_then_close)
        ; Alcotest.test_case
            "a plain Tls_eio flow misses the truncation"
            `Quick
            test_plain_tls_eio_flow_misses_truncation
        ; Alcotest.test_case
            "when the timeout arguments are checked"
            `Quick
            test_timeout_check_timing
        ; Alcotest.test_case
            "untrusted certificate"
            `Quick
            test_untrusted_certificate
        ; Alcotest.test_case
            "plain-text client that closes"
            `Quick
            test_plain_text_client_closes
        ; Alcotest.test_case
            "plain-text client that waits"
            `Quick
            test_plain_text_client_waits
        ; Alcotest.test_case
            "handshake bounded by idle_timeout"
            `Quick
            test_handshake_timeout
        ; Alcotest.test_case
            "handshake bounded by head_timeout"
            `Quick
            test_handshake_head_timeout
        ; Alcotest.test_case
            "handshake bounded by the smaller timeout"
            `Quick
            test_handshake_smaller_timeout
        ; Alcotest.test_case
            "handshake without a timeout waits for the client"
            `Quick
            test_handshake_no_timeout
        ; Alcotest.test_case "peer `Host" `Quick test_peer_host
        ; Alcotest.test_case "peer `Ip" `Quick test_peer_ip
        ; Alcotest.test_case
            "peer `Insecure_no_name_check"
            `Quick
            test_peer_insecure
        ; Alcotest.test_case "idle timeout" `Quick test_idle_timeout
        ; Alcotest.test_case "head timeout" `Quick test_head_timeout
        ; Alcotest.test_case
            "input after a head timeout"
            `Quick
            test_head_timeout_then_data
        ; Alcotest.test_case "handler exception" `Quick test_handler_exception
        ; Alcotest.test_case "peer reset mid-head" `Quick test_reset_mid_head
        ; Alcotest.test_case
            "cancelling the connection fiber"
            `Quick
            test_cancel_connection_fiber
        ; Alcotest.test_case "client upgrade" `Quick test_upgrade
        ; Alcotest.test_case
            "Ache_eio.Websocket echo over TLS"
            `Quick
            test_websocket_echo
        ; Alcotest.test_case
            "server upgrade with bytes after the head"
            `Quick
            test_upgrade_bytes_after_head
        ; Alcotest.test_case
            "server upgrade with bytes sent before the 101"
            `Quick
            test_upgrade_with_read_pending
        ; Alcotest.test_case
            "request after the idle timeout"
            `Quick
            test_idle_timeout_then_request
        ; Alcotest.test_case
            "response while a body read waits: body_timeout, system clock"
            `Quick
            (respond_while_body_read_waits ~timeouts:false)
        ; Alcotest.test_case
            "response while a body read waits: body_timeout, clock"
            `Quick
            (respond_while_body_read_waits ~timeouts:true)
        ; Alcotest.test_case
            "a body read between timed reads, then the idle timeout"
            `Quick
            test_body_between_timed_reads
        ; Alcotest.test_case
            "Client.shutdown with a read pending"
            `Quick
            test_client_shutdown_with_pending_read
        ; Alcotest.test_case
            "a key update while the response waits"
            `Quick
            test_key_update_during_response
        ; Alcotest.test_case
            "no record after a fatal alert"
            `Quick
            test_no_record_after_fatal_alert
        ; Alcotest.test_case
            "client: no record after a fatal alert"
            `Quick
            test_client_no_record_after_fatal_alert
        ; Alcotest.test_case
            "client: 1,000 key updates in one write"
            `Quick
            test_client_many_key_updates
        ; Alcotest.test_case
            "no record after a fatal alert in a request head"
            `Quick
            test_no_record_after_fatal_alert_in_head
        ] )
    ; ( "progress"
      , [ Alcotest.test_case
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
            "a close_notify that cannot be written ends after write_timeout"
            `Quick
            test_close_notify_blocked
        ; Alcotest.test_case
            "a client that stops reading is closed after write_timeout"
            `Quick
            test_write_timeout
        ; Alcotest.test_case
            "a write cancelled behind a key update answer"
            `Quick
            test_write_cancelled_behind_key_update
        ; Alcotest.test_case
            "client: body records after two key update answers"
            `Quick
            test_client_write_order_after_key_updates
        ] )
    ; ( "framing"
      , [ Alcotest.test_case
            "a record length over 2^14 + 2048 is a record_overflow"
            `Quick
            test_record_length_over_limit
        ; Alcotest.test_case
            "malformed record lengths: the alerts of ocaml-tls"
            `Quick
            test_malformed_records
        ; Alcotest.test_case
            "a request one byte at a time"
            `Quick
            test_request_one_byte_at_a_time
        ; Alcotest.test_case
            "a read that ends inside a record header"
            `Quick
            test_read_ends_in_record_header
        ; Alcotest.test_case
            "the end of TCP inside a record"
            `Quick
            test_eof_inside_record
        ] )
    ; ( "ktls"
      , [ Alcotest.test_case
            "the kernel encrypts responses and close_notify"
            `Quick
            test_ktls_send
        ; Alcotest.test_case
            "a large response leaves the socket uncorked"
            `Quick
            test_ktls_uncorked
        ; Alcotest.test_case
            "a key update request closes the connection"
            `Quick
            test_ktls_key_update_closes
        ] )
    ; ( "stop"
      , [ Alcotest.test_case
            "a request in flight finishes with connection: close"
            `Quick
            test_stop_drains
        ; Alcotest.test_case
            "a handshake in progress is closed"
            `Quick
            test_stop_during_handshake
        ] )
    ]
