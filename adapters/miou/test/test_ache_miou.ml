open Ache
open Ache_test_helpers

let resolve computation value =
  ignore (Miou.Computation.try_return computation value : bool)

let await computation =
  match Miou.Computation.await computation with
  | Ok value -> value
  | Error (exn, bt) -> Printexc.raise_with_backtrace exn bt

let server_errors : Server_connection.error list ref = ref []
let partial_body_cut = ref false
let stream_flush_closed : unit Miou.Computation.t option ref = ref None
let requests_seen = ref 0
let on_ws_closed : (int option -> unit) ref = ref ignore
let pending_upgrade : Request_descriptor.t option ref = ref None
let pending_response : Request_descriptor.t option ref = ref None
let pending_body_failed = ref false
let late_error_response : (unit -> unit) option ref = ref None
let big_body = String.make (16 * 1024 * 1024) 'a'

module Ws = Ache_miou.Websocket

let ws_ended : (string, exn) result Miou.Computation.t option ref = ref None
let ws_held : Ws.t Miou.Computation.t option ref = ref None
let ws_release : unit Miou.Computation.t option ref = ref None

let end_ws result =
  Option.iter (fun ended -> resolve ended result) !ws_ended;
  ws_ended := None

let text_of = function Websocket.Text s -> s | Binary s -> "binary:" ^ s

let ws_echo ws =
  let rec loop () =
    match Ws.receive ws with
    | Some (Text "close-me") ->
      Ws.close ws ~code:1001;
      end_ws
        (Ok
           (match Ws.receive ws, Ws.client_close ws with
           | None, None -> "closed, no client close"
           | None, Some { code; reason } ->
             Printf.sprintf "closed, client close %d %S" code reason
           | Some m, _ -> "received " ^ text_of m))
    | Some (Text "ping-me") ->
      Ws.ping ws "are you there";
      Ws.send_text ws "pong seen";
      loop ()
    | Some (Text "bye-reason") ->
      Ws.close ~reason:"done here" ws ~code:4000;
      end_ws (Ok "closed with a reason")
    | Some (Text message) ->
      Ws.send_text ws message;
      loop ()
    | Some (Binary message) ->
      Ws.send_binary ws message;
      loop ()
    | None ->
      end_ws
        (Ok
           (match Ws.client_close ws with
           | None -> "receive None"
           | Some { code; reason } ->
             Printf.sprintf "receive None, client close %d %S" code reason))
  in
  loop ()

let ws_send_loop ws =
  let chunk = String.make 4096 'x' in
  let rec loop () =
    Ws.send_text ws chunk;
    loop ()
  in
  match (loop () : unit) with
  | () -> ()
  | exception exn ->
    end_ws
      (match Ws.receive ws with
      | None -> Error exn
      | Some _ -> Ok "receive returned a message after the reset")

let ws_hold ws =
  Option.iter (fun held -> resolve held ws) !ws_held;
  Option.iter await !ws_release

let ws_backlog_written = ref false
let ws_backlog_sending = ref false

let ws_backlog ws =
  let rec loop () =
    match Ws.receive ws with
    | Some (Text "block") ->
      Miou_unix.sleep 0.05;
      ws_backlog_written := false;
      ws_backlog_sending := true;
      Ws.send_text ws (String.make ws_backlog_size 'x');
      ws_backlog_written := true;
      loop ()
    | Some _ -> loop ()
    | None -> ()
  in
  loop ()

exception Session_failed

let ws_session = function
  | "/ws-echo" -> Some ws_echo
  | "/ws-backlog" -> Some ws_backlog
  | "/ws-send-loop" -> Some ws_send_loop
  | "/ws-hold" -> Some ws_hold
  | "/ws-raise" -> Some (fun (_ : Ws.t) -> raise Session_failed)
  | "/ws-return" -> Some (fun ws -> Ws.send_text ws "hi")
  | _ -> None

let ws_gates : unit Miou.Computation.t list ref = ref []
let body_failed = ref false
let stream_closed : unit Miou.Computation.t option ref = ref None

let request_handler (_ : Unix.sockaddr) reqd =
  incr requests_seen;
  let request = Request_descriptor.request reqd in
  let body = Request_descriptor.request_body reqd in
  match request.meth, request.target with
  | `POST, "/count-body" ->
    let count = ref 0 in
    let rec on_read _ ~off:_ ~len =
      count := !count + len;
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () =
      let text = string_of_int !count in
      Request_descriptor.respond_with_string
        reqd
        (Response.create
           ~headers:
             (Headers.of_list
                [ "content-length", string_of_int (String.length text) ])
           `OK)
        text
    and on_error () = body_failed := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | `GET, "/stream-forever" ->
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
          | `Closed ->
            Option.iter (fun closed -> resolve closed ()) !stream_closed))
    in
    write 1024
  | `GET, "/sleep-1s" ->
    Body.Reader.close body;
    Miou_unix.sleep 1.0;
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers:(Headers.of_list [ "content-length", "4" ]) `OK)
      "done"
  | `GET, "/slow" ->
    Body.Reader.close body;
    Miou_unix.sleep 0.4;
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers:(Headers.of_list [ "content-length", "4" ]) `OK)
      "slow"
  | `GET, "/stuck" ->
    Body.Reader.close body;
    Miou_unix.sleep 5.0;
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers:(Headers.of_list [ "content-length", "5" ]) `OK)
      "stuck"
  | `GET, "/big-close" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:
           (Headers.of_list
              [ "content-length", string_of_int big_close_size
              ; "connection", "close"
              ])
         `OK)
      (String.make big_close_size 'x')
  | `GET, "/short-write" -> Short_write.respond reqd
  | `GET, "/hello" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:(Headers.of_list [ "content-length", "11" ])
         `OK)
      "hello world"
  | `POST, "/echo-streaming" ->
    let response_body =
      Request_descriptor.respond_with_streaming
        ~flush_headers_immediately:true
        reqd
        (Response.create
           ~headers:(Headers.of_list [ "transfer-encoding", "chunked" ])
           `OK)
    in
    let rec on_read buffer ~off ~len =
      Body.Writer.write_string
        response_body
        (Ache.Bigstring.substring buffer ~off ~len);
      Body.Writer.flush response_body ignore;
      Body.Reader.schedule_read body ~on_eof ~on_error:ignore ~on_read
    and on_eof () = Body.Writer.close response_body in
    Body.Reader.schedule_read body ~on_eof ~on_error:ignore ~on_read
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
    and on_error () = failwith "request body cut short" in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | `CONNECT, _ ->
    Request_descriptor.respond_with_upgrade reqd Headers.empty (echo_server ())
  | `GET, "/upgrade" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_upgrade
      reqd
      (Headers.of_list [ "connection", "upgrade"; "upgrade", "echo" ])
      (echo_server ())
  | `GET, "/ws-wait" ->
    let gate = Miou.Computation.create () in
    ws_gates := !ws_gates @ [ gate ];
    await gate;
    (match Ws.upgrade reqd ws_echo with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, target when Option.is_some (ws_session target) ->
    (match Ws.upgrade reqd (Option.get (ws_session target)) with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, "/ws-flood" ->
    (match
       Websocket.upgrade reqd (fun ws ->
         let chunk = String.make 4096 'x' in
         let rec loop () =
           Websocket.send_text ws chunk;
           Websocket.flush ws (function `Written -> loop () | `Closed -> ())
         in
         loop ();
         { on_message = ignore
         ; on_pong = ignore
         ; on_close =
             (fun close ->
               !on_ws_closed
                 (Option.map (fun { Websocket.code; _ } -> code) close))
         })
     with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, "/stream" ->
    Body.Reader.close body;
    let response_body =
      Request_descriptor.respond_with_streaming reqd (Response.create `OK)
    in
    let chunk = String.make 65536 'x' in
    let rec loop () =
      Body.Writer.write_string response_body chunk;
      Body.Writer.flush response_body (function
        | `Written -> loop ()
        | `Closed -> Option.iter (fun c -> resolve c ()) !stream_flush_closed)
    in
    loop ()
  | `GET, "/big" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:
           (Headers.of_list
              [ "content-length", string_of_int (String.length big_body) ])
         `OK)
      big_body
  | `GET, "/upgrade-later" -> pending_upgrade := Some reqd
  | `POST, "/early-close" ->
    Request_descriptor.respond_with_string
      reqd
      (Response.create ~headers:(Headers.of_list [ "connection", "close" ]) `OK)
      "no"
  | `POST, "/early-413" ->
    Request_descriptor.respond_with_string
      reqd
      (Response.create `Content_too_large)
      "no"
  | `POST, "/respond-later-raise" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = Alcotest.fail "a cut body completed"
    and on_error () = failwith "body on_error" in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
    pending_response := Some reqd
  | `POST, "/respond-later-then-body" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = ()
    and on_error () = pending_body_failed := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
    pending_response := Some reqd
  | `POST, "/respond-later" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = Alcotest.fail "a cut body completed"
    and on_error () = pending_body_failed := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
    pending_response := Some reqd
  | `GET, "/raise" -> failwith "handler failed"
  | `GET, "/raise-later" -> raise Respond_later
  | `POST, "/partial" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = Alcotest.fail "a cut body completed"
    and on_error () = partial_body_cut := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | _, target ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:
           (Headers.of_list
              [ "content-length", string_of_int (String.length target) ])
         `OK)
      target

let error_handler (_ : Unix.sockaddr) ?request:_ error start_response =
  server_errors := error :: !server_errors;
  match error with
  | `Exn Respond_later ->
    late_error_response :=
      Some (fun () -> Body.Writer.close (start_response Headers.empty))
  | _ -> Body.Writer.close (start_response Headers.empty)

let connections_done = ref 0
let connections_taken = ref 0
let server_addr = ref None
let client_connects = ref 0
let server_accepts = ref 0
let server_sockets : Miou_unix.file_descr list ref = ref []

let rec wait_connection_done () =
  if !connections_done > !connections_taken
  then incr connections_taken
  else (
    Miou_unix.sleep 0.001;
    wait_connection_done ())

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

(* Timeouts that a test does not give are off, not at their defaults. *)
let with_server
      ?config
      ?clock
      ?idle_timeout
      ?head_timeout
      ?body_timeout
      ?write_timeout
      ?close_timeout
      ?(date = false)
      ?stop
      ?grace
      f
  =
  server_errors := [];
  requests_seen := 0;
  connections_done := 0;
  connections_taken := 0;
  client_connects := 0;
  server_accepts := 0;
  server_sockets := [];
  Miou_unix.run ~domains:0 (fun () ->
    let listening = Miou_unix.tcpv4 () in
    Miou_unix.bind_and_listen
      ~backlog:16
      listening
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
    server_addr := Some addr;
    let server =
      Miou.async (fun () ->
        let orphans = Miou.orphans () in
        let rec accept () =
          let socket, peer = Miou_unix.accept listening in
          incr server_accepts;
          server_sockets := socket :: !server_sockets;
          ignore
            (Miou.async ~orphans (fun () ->
               Fun.protect
                 ~finally:(fun () ->
                   server_sockets := List.filter (( != ) socket) !server_sockets;
                   Miou_unix.close socket)
                 (fun () ->
                    Ache_miou.Server.create_connection_handler
                      ~date
                      ?config
                      ?clock
                      ~idle_timeout
                      ~head_timeout
                      ~body_timeout
                      ~write_timeout
                      ~close_timeout
                      ?stop
                      ?grace
                      ~request_handler
                      ~error_handler
                      socket
                      peer);
               incr connections_done)
             : unit Miou.t);
          accept ()
        in
        accept ())
    in
    Fun.protect
      ~finally:(fun () ->
        server_addr := None;
        Miou.cancel server;
        Miou_unix.close listening;
        client_connects := 0;
        server_accepts := 0;
        server_sockets := [])
      (fun () -> with_timeout 10.0 (fun () -> f addr)))

let connect addr =
  let socket = Miou_unix.tcpv4 () in
  if !server_addr = Some addr then incr client_connects;
  Miou_unix.connect socket addr;
  socket

let send socket s = Miou_unix.write socket s

let shutdown_send socket =
  Unix.shutdown (Miou_unix.to_file_descr socket) Unix.SHUTDOWN_SEND

let read_all socket =
  let out = Stdlib.Buffer.create 1024 in
  let buf = Bytes.create 4096 in
  let rec loop () =
    match Miou_unix.read socket buf with
    | 0 -> ()
    | n ->
      Stdlib.Buffer.add_subbytes out buf 0 n;
      loop ()
    | exception Unix.Unix_error (ECONNRESET, _, _) -> ()
  in
  loop ();
  Stdlib.Buffer.contents out

let take socket n =
  let buf = Bytes.create n in
  Miou_unix.really_read socket buf;
  Bytes.to_string buf

let at_end_of_input socket =
  match Miou_unix.read socket (Bytes.create 1) with
  | 0 -> true
  | _ -> false
  | exception Unix.Unix_error (ECONNRESET, _, _) -> true

let read_line socket =
  let out = Stdlib.Buffer.create 64 in
  let byte = Bytes.create 1 in
  let rec loop () =
    Miou_unix.really_read socket byte;
    match Bytes.get byte 0 with
    | '\n' -> ()
    | '\r' -> loop ()
    | c ->
      Stdlib.Buffer.add_char out c;
      loop ()
  in
  loop ();
  Stdlib.Buffer.contents out

let read_head socket =
  let status = read_line socket in
  let rec skip () = if read_line socket <> "" then skip () in
  skip ();
  status

let read_body body =
  let buf = Stdlib.Buffer.create 1024 in
  let result = Miou.Computation.create () in
  let rec on_read bs ~off ~len =
    Stdlib.Buffer.add_string buf (Ache.Bigstring.substring bs ~off ~len);
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  and on_eof () = resolve result (Stdlib.Buffer.contents buf)
  and on_error () = resolve result "<response body cut short>" in
  Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
  result

let request client ?(body = "") request =
  let result = Miou.Computation.create () in
  let request_body =
    Ache_miou.Client.request
      client
      request
      ~error_handler:client_error_handler
      ~response_handler:(fun response response_body ->
        resolve result (response, read_body response_body))
  in
  Body.Writer.write_string request_body body;
  Body.Writer.close request_body;
  let response, body = await result in
  response, await body

(* [keep_alive ?idle_timeout response] is [response] with the [Keep-Alive:
   timeout=n] field that a server with [idle_timeout] adds. *)
let keep_alive ?idle_timeout response =
  match idle_timeout with
  | Some seconds when seconds >= 1. ->
    let head_end =
      let rec find i =
        if String.sub response i 4 = "\r\n\r\n" then i else find (i + 1)
      in
      find 0
    in
    String.sub response 0 (head_end + 2)
    ^ Printf.sprintf "Keep-Alive: timeout=%d\r\n" (int_of_float seconds)
    ^ String.sub response (head_end + 2) (String.length response - head_end - 2)
  | Some _ | None -> response

let check_elapsed name ~from ~min ~max =
  let elapsed = Unix.gettimeofday () -. from in
  if elapsed < min || elapsed > max
  then Alcotest.failf "%s: %.3f s, expected %.3f to %.3f s" name elapsed min max

(* Times and lengths are multiples of 1/8 s, so that sums are exact. *)
let manual_clock () =
  let now = ref 0.
  and sleepers = ref [] in
  let sleep seconds =
    if seconds <= 0.
    then Miou.yield ()
    else
      let wake = Miou.Computation.create () in
      sleepers := (!now +. seconds, wake) :: !sleepers;
      Miou.Computation.await_exn wake
  in
  let advance seconds =
    now := !now +. seconds;
    let due, later = List.partition (fun (at, _) -> at <= !now) !sleepers in
    sleepers := later;
    List.iter
      (fun (_, wake) -> ignore (Miou.Computation.try_return wake () : bool))
      due
  in
  { Ache_miou.Clock.now = (fun () -> !now); sleep }, advance

(* Rounds, not a wall-clock limit: a stall of the whole process must not use up
   the wait for the server's read. *)
let settle () =
  let unread () =
    List.exists
      (fun socket ->
         match Unix.select [ Miou_unix.to_file_descr socket ] [] [] 0. with
         | [], _, _ -> false
         | _ :: _, _, _ -> true)
      !server_sockets
  in
  let rec wait_accepted until =
    if !server_accepts < !client_connects
    then
      if Unix.gettimeofday () > until
      then
        Alcotest.failf
          "settle: %d of %d connections accepted after 5 s"
          !server_accepts
          !client_connects
      else (
        Miou_unix.sleep 0.001;
        wait_accepted until)
  in
  let rec wait_read rounds =
    if unread () && rounds > 0
    then (
      Miou_unix.sleep 0.001;
      wait_read (rounds - 1))
  in
  wait_accepted (Unix.gettimeofday () +. 5.);
  wait_read 1000;
  Miou_unix.sleep 0.05

(* [seconds] at a time until the connection ends: the server may set its linger
   deadline after the test's last [advance]. *)
let rec advance_until_done advance seconds =
  if !connections_done > !connections_taken
  then incr connections_taken
  else (
    advance seconds;
    settle ();
    advance_until_done advance seconds)

let readable socket =
  match Unix.select [ Miou_unix.to_file_descr socket ] [] [] 0. with
  | [], _, _ -> false
  | _ :: _, _, _ -> true

let test_get () =
  with_server (fun addr ->
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let response, body =
      request
        client
        (Request.create
           ~headers:(Headers.of_list [ "host", "localhost" ])
           `GET
           "/hello")
    in
    Alcotest.(check int) "status" 200 (Status.to_code response.status);
    Alcotest.(check string) "body" "hello world" body;
    Ache_miou.Client.shutdown client;
    Alcotest.(check bool) "closed" true (Ache_miou.Client.is_closed client);
    Miou_unix.close socket)

let test_date_header () =
  List.iter
    (fun date ->
       with_server ~date (fun addr ->
         let socket = connect addr in
         let client = Ache_miou.Client.create_connection socket in
         let response, _ =
           request
             client
             (Request.create
                ~headers:(Headers.of_list [ "host", "localhost" ])
                `GET
                "/hello")
         in
         (match date, Headers.get_multi response.headers "date" with
         | true, [ value ] -> check_date_value value
         | false, [] -> ()
         | _, values ->
           Alcotest.failf
             "date:%b: Date fields %s"
             date
             (String.concat ", " values));
         Ache_miou.Client.shutdown client;
         Miou_unix.close socket))
    [ true; false ]

let test_post_echo () =
  with_server (fun addr ->
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let payload =
      String.init
        ((10 * Config.default.read_buffer_size) + 7)
        (fun i -> Char.chr (97 + (i mod 26)))
    in
    let headers =
      Headers.of_list
        [ "host", "localhost"
        ; "content-length", string_of_int (String.length payload)
        ]
    in
    let response, body =
      request client ~body:payload (Request.create ~headers `POST "/echo")
    in
    Alcotest.(check int) "status" 200 (Status.to_code response.status);
    Alcotest.(check int) "length" (String.length payload) (String.length body);
    Alcotest.(check bool) "body" true (String.equal payload body);
    Ache_miou.Client.shutdown client;
    Miou_unix.close socket)

let test_echo_keeps_connection () =
  with_server (fun addr ->
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let n = 1024 * 1024 in
    let payload = Forward.payload n in
    let response, body =
      request
        client
        ~body:payload
        (Request.create ~headers:(Forward.headers n) `POST "/echo")
    in
    Alcotest.(check (option string))
      "connection"
      None
      (Headers.get response.headers "connection");
    Alcotest.(check bool) "echo" true (String.equal payload body);
    let response, body =
      request
        client
        (Request.create
           ~headers:(Headers.of_list [ "host", "localhost" ])
           `GET
           "/hello")
    in
    Alcotest.(check int) "second status" 200 (Status.to_code response.status);
    Alcotest.(check string) "second body" "hello world" body;
    Ache_miou.Client.shutdown client;
    Miou_unix.close socket)

let test_request_after_close () =
  with_server (fun addr ->
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let response, _ =
      request
        client
        (Request.create ~headers:(Forward.headers 0) `POST "/early-close")
    in
    Alcotest.(check (option string))
      "connection"
      (Some "close")
      (Headers.get response.headers "connection");
    let error = Miou.Computation.create () in
    let request_body =
      Ache_miou.Client.request
        client
        (Request.create
           ~headers:(Headers.of_list [ "host", "localhost" ])
           `GET
           "/hello")
        ~error_handler:(resolve error)
        ~response_handler:(fun _ _ -> Alcotest.fail "response to /hello")
    in
    Body.Writer.close request_body;
    (match await error with
    | `Connection_closed -> ()
    | _ -> Alcotest.fail "expected Connection_closed");
    Ache_miou.Client.shutdown client;
    Miou_unix.close socket)

let test_forward () =
  with_server (fun addr ->
    List.iter
      (fun target ->
         List.iter
           (fun n ->
              let socket = connect addr in
              let client = Ache_miou.Client.create_connection socket in
              let payload = Forward.payload n in
              let response, body =
                request
                  client
                  ~body:payload
                  (Request.create ~headers:(Forward.headers n) `POST target)
              in
              Alcotest.(check int) "status" 200 (Status.to_code response.status);
              Alcotest.(check bool)
                (Printf.sprintf "%s: %d bytes" target n)
                true
                (String.equal payload body);
              Forward.check `Ok;
              Ache_miou.Client.shutdown client;
              Miou_unix.close socket)
           Forward.sizes)
      [ "/forward"; "/forward-chunked" ])

let test_forward_large () =
  with_server (fun addr ->
    let socket = connect addr in
    let writer =
      Miou.async (fun () ->
        send socket (Forward.post ~close:true Forward.large))
    in
    let output = read_all socket in
    Miou.await_exn writer;
    Miou_unix.close socket;
    Alcotest.(check bool)
      "echo"
      true
      (String.equal (Forward.response ~close:true Forward.large) output);
    Forward.check `Ok)

let test_forward_pipelined () =
  with_server (fun addr ->
    let socket = connect addr in
    send socket Forward.pipelined;
    let output = read_all socket in
    Miou_unix.close socket;
    Alcotest.(check bool)
      "responses"
      true
      (String.equal Forward.pipelined_response output))

let test_forward_reader_failed () =
  with_server (fun addr ->
    let socket = connect addr in
    send socket Forward.cut;
    shutdown_send socket;
    let (_ : string) = read_all socket in
    Miou_unix.close socket;
    wait_connection_done ());
  Forward.check `Reader_failed

let test_forward_reset () =
  with_server (fun addr ->
    let socket = connect addr in
    send
      socket
      ("POST /forward HTTP/1.1\r\n\
        host: localhost\r\n\
        content-length: 8388608\r\n\
        \r\n"
      ^ Forward.payload 0x40000);
    let (_ : string) = take socket 100 in
    Miou_unix.close socket;
    wait_connection_done ();
    (match !Forward.result with
    | Some (`Writer_closed | `Reader_failed) -> ()
    | r -> Alcotest.failf "forward result %s" (Forward.name r));
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let n = 0x100000 in
    let _, echoed =
      request
        client
        ~body:(Forward.payload n)
        (Request.create ~headers:(Forward.headers n) `POST "/forward")
    in
    Alcotest.(check bool) "echo" true (String.equal (Forward.payload n) echoed);
    Ache_miou.Client.shutdown client;
    Miou_unix.close socket)

let test_client_flush_in_response_handler () =
  with_server (fun addr ->
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let echoed = Miou.Computation.create () in
    let request_body = ref None in
    let body =
      Ache_miou.Client.request
        client
        ~flush_headers_immediately:true
        (Request.create
           ~headers:
             (Headers.of_list
                [ "host", "localhost"; "transfer-encoding", "chunked" ])
           `POST
           "/echo-streaming")
        ~error_handler:client_error_handler
        ~response_handler:(fun _ response_body ->
          let rec on_read buffer ~off ~len =
            resolve echoed (Ache.Bigstring.substring buffer ~off ~len);
            Body.Reader.schedule_read
              response_body
              ~on_eof:ignore
              ~on_error:ignore
              ~on_read
          in
          Body.Reader.schedule_read
            response_body
            ~on_eof:ignore
            ~on_error:ignore
            ~on_read;
          let body = Option.get !request_body in
          Body.Writer.write_string body "ping";
          let flushed = Miou.Computation.create () in
          Body.Writer.flush body (fun _ -> resolve flushed ());
          await flushed)
    in
    request_body := Some body;
    let from = Unix.gettimeofday () in
    Alcotest.(check string)
      "echo"
      "ping"
      (with_timeout 2. (fun () -> await echoed));
    check_elapsed "echo" ~from ~min:0. ~max:1.;
    Body.Writer.close body;
    Ache_miou.Client.shutdown client;
    Miou_unix.close socket)

let test_pipelined () =
  with_server (fun addr ->
    let socket = connect addr in
    send
      socket
      "GET /a HTTP/1.1\r\n\
       host: localhost\r\n\
       \r\n\
       GET /b HTTP/1.1\r\n\
       host: localhost\r\n\
       connection: close\r\n\
       \r\n";
    let output = read_all socket in
    Miou_unix.close socket;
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
      output)

let test_short_write_handoff () =
  with_server ~write_timeout:5. (fun addr ->
    let socket = connect addr in
    let hello () =
      send socket get_hello;
      take socket (String.length hello_response)
    in
    Alcotest.(check string) "before" hello_response (hello ());
    Unix.setsockopt_int
      (Miou_unix.to_file_descr (List.hd !server_sockets))
      Unix.SO_SNDBUF
      4096;
    send socket Short_write.request;
    Short_write.check
      (take socket (String.length Short_write.head + Short_write.length));
    Alcotest.(check string) "after" hello_response (hello ());
    Miou_unix.close socket)

let test_busy_reader_yields () =
  let request = "GET /a HTTP/1.1\r\nhost: localhost\r\n\r\n" in
  let response = "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\n/a" in
  let config =
    { Config.default with read_buffer_size = String.length request }
  in
  let count = 8 in
  let repeat s = String.concat "" (List.init count (fun _ -> s)) in
  with_server ~config (fun addr ->
    let socket = connect addr in
    send socket (repeat request);
    while !requests_seen = 0 do
      Miou.yield ()
    done;
    let first_turn = !requests_seen in
    let replies = take socket (count * String.length response) in
    Miou_unix.close socket;
    Alcotest.(check bool) "peer ran before all reads" true (first_turn < count);
    Alcotest.(check string) "all replies" (repeat response) replies)

let test_many_requests_bounded_stack () =
  let requests = 2_000 in
  let response = "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\n/a" in
  let old = Gc.get () in
  Fun.protect
    ~finally:(fun () -> Gc.set old)
    (fun () ->
       Gc.set { old with stack_limit = 2_048 };
       with_server (fun addr ->
         let socket = connect addr in
         let received = ref 0 in
         (try
            for _ = 1 to requests do
              send socket "GET /a HTTP/1.1\r\nhost: localhost\r\n\r\n";
              if take socket (String.length response) = response
              then incr received
            done
          with
         | End_of_file -> ());
         Miou_unix.close socket;
         wait_connection_done ();
         Alcotest.(check int) "responses" requests !received;
         Alcotest.(check int) "server errors" 0 (List.length !server_errors)))

let upgrade_echo client =
  let upgraded = Miou.Computation.create () in
  let request_body =
    Ache_miou.Client.request
      client
      (Request.create
         ~headers:
           (Headers.of_list
              [ "host", "localhost"
              ; "connection", "upgrade"
              ; "upgrade", "echo"
              ; "content-length", "0"
              ])
         `GET
         "/upgrade")
      ~error_handler:client_error_handler
      ~response_handler:(fun response _body -> resolve upgraded response)
  in
  Body.Writer.close request_body;
  let response = await upgraded in
  Alcotest.(check int) "status" 101 (Status.to_code response.status);
  let message = "hello over echo" in
  let echoed = Miou.Computation.create () in
  let received = Stdlib.Buffer.create 16 in
  let echo_client =
    Echo.create ~pending:message (fun t s ->
      Stdlib.Buffer.add_string received s;
      if Stdlib.Buffer.length received >= String.length message
      then (
        Echo.shutdown t;
        resolve echoed (Stdlib.Buffer.contents received)))
  in
  Ache_miou.Client.upgrade client (Runtime.make (module Echo) echo_client);
  Alcotest.(check string) "echoed" message (await echoed);
  Ache_miou.Client.shutdown client

let test_upgrade () =
  with_server (fun addr ->
    let socket = connect addr in
    upgrade_echo (Ache_miou.Client.create_connection socket);
    Miou_unix.close socket)

let client_config = { Config.default with read_buffer_size = 0x800 }
let client_pooled () = Ache.Ache_private.Buffer_pool.pooled 0x800

let test_client_buffer_pool () =
  with_server (fun addr ->
    let with_client f =
      let socket = connect addr in
      f (Ache_miou.Client.create_connection ~config:client_config socket);
      Miou_unix.close socket
    in
    let exchange () =
      with_client (fun client ->
        let response, body =
          request
            client
            (Request.create
               ~headers:(Headers.of_list [ "host", "localhost" ])
               `GET
               "/hello")
        in
        Alcotest.(check int) "status" 200 (Status.to_code response.status);
        Alcotest.(check string) "body" "hello world" body;
        Ache_miou.Client.shutdown client)
    in
    let before = client_pooled () in
    exchange ();
    let after = client_pooled () in
    Alcotest.(check int)
      "read and write buffers given back"
      (Int.max before 2)
      after;
    exchange ();
    Alcotest.(check int) "given back again" after (client_pooled ());
    with_client upgrade_echo;
    Alcotest.(check int)
      "an upgraded client keeps its read buffer"
      (after - 1)
      (client_pooled ()))

let test_connect_tunnel_bytes_after_head () =
  with_server (fun addr ->
    let socket = connect addr in
    send
      socket
      "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nping";
    let expected = "HTTP/1.1 200 OK\r\n\r\nping" in
    Alcotest.(check string)
      "200, then the bytes sent with the head come back"
      expected
      (take socket (String.length expected));
    send socket "pong";
    Alcotest.(check string) "later bytes" "pong" (take socket 4);
    Miou_unix.close socket;
    wait_connection_done ())

let pooled () =
  ( Ache.Ache_private.Buffer_pool.pooled Config.default.read_buffer_size
  , Ache.Ache_private.Buffer_pool.pooled Config.default.response_buffer_size )

let check_given_back (read, write) =
  Alcotest.(check (pair int int))
    "read and write buffers given back"
    (Int.max read 1, Int.max write 1)
    (pooled ())

(* A closed connection gives its read and write buffers to the pool of the
   domain, and the next connection, which takes them, answers from its own bytes
   only. A CONNECT tunnel's protocol received slices of the read buffer: that
   buffer stays out of the pool. *)
let test_buffer_pool () =
  with_server (fun addr ->
    let exchange request =
      let socket = connect addr in
      send socket request;
      let response = read_all socket in
      Miou_unix.close socket;
      wait_connection_done ();
      response
    in
    (* Fills most of the read buffer, and outgrows the write buffer: the encoder
       replaces it (decision 0022). *)
    let target = "/" ^ String.make 1500 'Z' in
    let long =
      Printf.sprintf
        "GET %s HTTP/1.1\r\n\
         host: localhost\r\n\
         x: %s\r\n\
         connection: close\r\n\
         \r\n"
        target
        (String.make 2000 'Z')
    in
    Alcotest.(check string)
      "a long exchange"
      (Printf.sprintf
         "HTTP/1.1 200 OK\r\n\
          content-length: 1501\r\n\
          connection: close\r\n\
          \r\n\
          %s"
         target)
      (exchange long);
    let read, write = pooled () in
    Alcotest.(check bool) "read buffer given back" true (read >= 1);
    Alcotest.(check bool) "write buffer given back" true (write >= 1);
    Alcotest.(check string)
      "a connection on the given back buffers"
      "HTTP/1.1 200 OK\r\n\
       content-length: 11\r\n\
       connection: close\r\n\
       \r\n\
       hello world"
      (exchange
         "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n");
    Alcotest.(check (pair int int))
      "buffers given back again"
      (read, write)
      (pooled ());
    let socket = connect addr in
    send
      socket
      "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nping";
    let expected = "HTTP/1.1 200 OK\r\n\r\nping" in
    Alcotest.(check string)
      "tunnel"
      expected
      (take socket (String.length expected));
    Miou_unix.close socket;
    wait_connection_done ();
    Alcotest.(check (pair int int))
      "a tunnel keeps its read buffer"
      (read - 1, write)
      (pooled ()))

let test_upgrade_incomplete_token_reaches_new_protocol () =
  with_server (fun addr ->
    let socket = connect addr in
    send
      socket
      "GET /upgrade HTTP/1.1\r\n\
       host: localhost\r\n\
       connection: upgrade\r\n\
       upgrade: echo\r\n\
       \r\n\
       ping";
    let expected =
      "HTTP/1.1 101 Switching Protocols\r\n\
       connection: upgrade\r\n\
       upgrade: echo\r\n\
       \r\n\
       ping"
    in
    Alcotest.(check string)
      "101 then echoed bytes"
      expected
      (take socket (String.length expected));
    Miou_unix.close socket)

let test_eof_mid_body () =
  partial_body_cut := false;
  with_server (fun addr ->
    let before = pooled () in
    let socket = connect addr in
    send
      socket
      "POST /partial HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 100\r\n\
       \r\n\
       only ten b";
    shutdown_send socket;
    let (_ : string) = read_all socket in
    Miou_unix.close socket;
    wait_connection_done ();
    check_given_back before);
  Alcotest.(check bool) "request body cut" true !partial_body_cut;
  match !server_errors with
  | [ `Bad_request _ ] -> ()
  | _ ->
    Alcotest.failf
      "expected one Bad_request, got %d errors"
      (List.length !server_errors)

let test_half_close_gets_response () =
  with_server (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    shutdown_send socket;
    let output = read_all socket in
    Miou_unix.close socket;
    Alcotest.(check string)
      "response after the peer half-closed"
      hello_response
      output;
    wait_connection_done ());
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_websocket_peer_reset () =
  let closed = Miou.Computation.create () in
  on_ws_closed := resolve closed;
  with_server (fun addr ->
    let before = pooled () in
    let socket = connect addr in
    send socket ws_flood_request;
    Alcotest.(check string) "101" ws_101 (take socket (String.length ws_101));
    Alcotest.(check string)
      "server is sending"
      "\x81\x7e\x10\x00"
      (take socket 4);
    Unix.setsockopt_optint
      (Miou_unix.to_file_descr socket)
      Unix.SO_LINGER
      (Some 0);
    let reset_at = Unix.gettimeofday () in
    Miou_unix.close socket;
    with_timeout 2.0 (fun () ->
      Alcotest.(check (option int))
        "on_close without a close frame"
        None
        (await closed);
      wait_connection_done ());
    let elapsed = Unix.gettimeofday () -. reset_at in
    Alcotest.(check bool)
      (Printf.sprintf "ended within 1 s (%.3f s)" elapsed)
      true
      (elapsed < 1.0);
    check_given_back before);
  on_ws_closed := ignore

let read_ws_frame socket =
  let head = take socket 2 in
  let len = Char.code head.[1] in
  assert (len < 126);
  Char.code head.[0], take socket len

let first_of tasks =
  match Miou.await_first (List.map Miou.async tasks) with
  | Ok value -> value
  | Error exn -> raise exn

let sleep_then seconds value () =
  Miou_unix.sleep seconds;
  value

let wait_ws_end () =
  let ended = Miou.Computation.create () in
  ws_ended := Some ended;
  ended

let ws_connect addr target =
  let socket = connect addr in
  send socket (ws_handshake target);
  Alcotest.(check string) "101" ws_101 (take socket (String.length ws_101));
  socket

let test_websocket_echo () =
  let ended = wait_ws_end () in
  with_server (fun addr ->
    let before = pooled () in
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "hello");
    let first = read_ws_frame socket in
    send
      socket
      (ws_frame ~fin:false 0x1 "w\xc3"
      ^ ws_frame 0x9 "ping"
      ^ ws_frame 0x0 "\xb6rld");
    let second = read_ws_frame socket in
    let third = read_ws_frame socket in
    send socket (ws_frame 0x2 "\x00\xff");
    let fourth = read_ws_frame socket in
    Alcotest.(check (list (pair int string)))
      "echo, pong, echo of the fragmented message, binary echo"
      [ 0x81, "hello"; 0x8a, "ping"; 0x81, "w\xc3\xb6rld"; 0x82, "\x00\xff" ]
      [ first; second; third; fourth ];
    send socket (ws_frame 0x8 "\x03\xe8bye");
    Alcotest.(check (pair int string))
      "close echoed"
      (0x88, "\x03\xe8")
      (read_ws_frame socket);
    Alcotest.(check string) "then end of input" "" (read_all socket);
    Alcotest.(check (result string reject))
      "session"
      (Ok "receive None, client close 1000 \"bye\"")
      (await ended);
    Miou_unix.close socket;
    wait_connection_done ();
    check_given_back before)

let test_websocket_server_close () =
  let ended = wait_ws_end () in
  with_server (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "close-me");
    Alcotest.(check (pair int string))
      "close 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    (* The server waits for the client's close frame and drops the message
       before it. *)
    send socket (ws_frame 0x1 "dropped" ^ ws_frame 0x8 "\x0f\xa0done");
    Alcotest.(check (result string reject))
      "close returned with the client's close frame"
      (Ok "closed, client close 4000 \"done\"")
      (await ended);
    Alcotest.(check string) "then end of input" "" (read_all socket);
    Miou_unix.close socket;
    wait_connection_done ())

(* The client never answers the server's close frame, and sends a message before
   the close deadline: the message is dropped and does not extend the close
   timeout. The pong shows that the server read the message. *)
let test_websocket_close_timeout () =
  let ended = wait_ws_end () in
  let clock, advance = manual_clock () in
  with_server ~clock ~close_timeout:0.25 (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "close-me");
    Alcotest.(check (pair int string))
      "close 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    advance 0.125;
    send socket (ws_frame 0x1 "dropped" ^ ws_frame 0x9 "p");
    Alcotest.(check (pair int string)) "pong" (0x8a, "p") (read_ws_frame socket);
    advance 0.125;
    Alcotest.(check string) "then end of input" "" (read_all socket);
    Alcotest.(check (result string reject))
      "close returned without the client's close frame"
      (Ok "closed, no client close")
      (await ended);
    Miou_unix.close socket;
    wait_connection_done ())

(* The read that waits when the session closes has the idle limit, or none: the
   close frame must give it the close deadline. The client sends nothing after
   the server's close frame. *)
(* After the close timeout, the connection does not linger for [idle_timeout]
   on a client that keeps sending and never closes its socket. *)
let test_websocket_close_timeout_no_linger () =
  let ended = wait_ws_end () in
  with_server ~idle_timeout:30. ~close_timeout:0.2 (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "close-me");
    Alcotest.(check (pair int string))
      "close 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    let from = Unix.gettimeofday () in
    let sender =
      Miou.async (fun () ->
        let rec loop () =
          match send socket (ws_frame 0x1 "dropped") with
          | () ->
            Miou_unix.sleep 0.05;
            loop ()
          | exception Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> ()
        in
        loop ())
    in
    wait_connection_done ();
    check_elapsed "handler returned" ~from ~min:0. ~max:2.5;
    Miou.cancel sender;
    Alcotest.(check (result string reject))
      "close returned without the client's close frame"
      (Ok "closed, no client close")
      (await ended);
    Miou_unix.close socket)

(* After a completed close handshake the server ends the TCP connection first
   (RFC 6455 7.1.1, decision 0019): the client, which keeps its socket open
   without sending FIN, sees the end of input. [~server_first]: the server sends
   the first close frame; otherwise the client does. The clock never moves, so
   no timeout ends the connection. *)
let test_websocket_close_handshake_fin ~server_first () =
  let ended = wait_ws_end () in
  let clock, _ = manual_clock () in
  with_server ~clock ~idle_timeout:30. ~close_timeout:30. (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    if server_first
    then (
      send socket (ws_frame 0x1 "close-me");
      Alcotest.(check (pair int string))
        "close 1001"
        (0x88, "\x03\xe9")
        (read_ws_frame socket);
      send socket (ws_frame 0x8 "\x03\xe8"))
    else (
      send socket (ws_frame 0x8 "\x03\xe8bye");
      Alcotest.(check (pair int string))
        "close echoed"
        (0x88, "\x03\xe8")
        (read_ws_frame socket));
    Alcotest.(check bool) "end of input" true (at_end_of_input socket);
    (* Nothing may follow the client's close frame (decision 0024): the
       connection ends without waiting for the client's FIN. *)
    wait_connection_done ();
    Miou_unix.close socket;
    Alcotest.(check (result string reject))
      "session"
      (Ok
         (if server_first
          then "closed, client close 1000 \"\""
          else "receive None, client close 1000 \"bye\""))
      (await ended))

let test_websocket_close_timeout_silent ?idle_timeout () =
  let ended = wait_ws_end () in
  with_server ?idle_timeout ~close_timeout:0.2 (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "close-me");
    Alcotest.(check (pair int string))
      "close 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    let from = Unix.gettimeofday () in
    Alcotest.(check string) "then end of input" "" (read_all socket);
    check_elapsed "closed" ~from ~min:0. ~max:2.5;
    Alcotest.(check (result string reject))
      "close returned without the client's close frame"
      (Ok "closed, no client close")
      (await ended);
    Miou_unix.close socket;
    wait_connection_done ())

(* After the server's close frame, a ping from the client still gets a pong; the
   client then sends nothing and keeps its socket open, and the close timeout
   ends the connection. *)
let test_websocket_close_timeout_pong_then_silent () =
  let ended = wait_ws_end () in
  with_server ~idle_timeout:30. ~close_timeout:0.2 (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "close-me");
    Alcotest.(check (pair int string))
      "close 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    let from = Unix.gettimeofday () in
    send socket (ws_frame 0x9 "p");
    Alcotest.(check (pair int string))
      "pong after close"
      (0x8a, "p")
      (read_ws_frame socket);
    Alcotest.(check string) "then end of input" "" (read_all socket);
    check_elapsed "closed" ~from ~min:0. ~max:2.5;
    wait_connection_done ();
    Alcotest.(check (result string reject))
      "close returned without the client's close frame"
      (Ok "closed, no client close")
      (await ended);
    Miou_unix.close socket)

let test_websocket_ping () =
  let ended = wait_ws_end () in
  with_server (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    send socket (ws_frame 0x1 "ping-me");
    Alcotest.(check (pair int string))
      "server ping"
      (0x89, "are you there")
      (read_ws_frame socket);
    send socket (ws_frame 0xA "are you there");
    Alcotest.(check (pair int string))
      "ping returned at the pong"
      (0x81, "pong seen")
      (read_ws_frame socket);
    send socket (ws_frame 0x1 "bye-reason");
    Alcotest.(check (pair int string))
      "close with a reason"
      (0x88, "\x0f\xa0done here")
      (read_ws_frame socket);
    send socket (ws_frame 0x8 "\x0f\xa0");
    Alcotest.(check (result string reject))
      "close returned"
      (Ok "closed with a reason")
      (await ended);
    Alcotest.(check string) "then end of input" "" (read_all socket);
    Miou_unix.close socket;
    wait_connection_done ())

let test_websocket_send_loop_peer_reset () =
  let ended = wait_ws_end () in
  with_server (fun addr ->
    let socket = ws_connect addr "/ws-send-loop" in
    Alcotest.(check string)
      "server is sending"
      "\x81\x7e\x10\x00"
      (take socket 4);
    Unix.setsockopt_optint
      (Miou_unix.to_file_descr socket)
      Unix.SO_LINGER
      (Some 0);
    let reset_at = Unix.gettimeofday () in
    Miou_unix.close socket;
    let result =
      first_of
        [ (fun () -> await ended)
        ; sleep_then 2.0 (Ok "still running 2 s after the reset")
        ]
    in
    let elapsed = Unix.gettimeofday () -. reset_at in
    Alcotest.(check bool)
      "send_text raised Closed, receive is None"
      true
      (result = Error Ws.Closed);
    Alcotest.(check bool)
      (Printf.sprintf "ended within 1 s (%.3f s)" elapsed)
      true
      (elapsed < 1.0);
    wait_connection_done ())

let with_held_session f =
  let held = Miou.Computation.create ()
  and release = Miou.Computation.create () in
  ws_held := Some held;
  ws_release := Some release;
  with_server (fun addr ->
    let socket = ws_connect addr "/ws-hold" in
    let ws = await held in
    Fun.protect ~finally:(fun () -> resolve release ()) (fun () -> f socket ws);
    Miou_unix.close socket;
    wait_connection_done ());
  ws_held := None;
  ws_release := None

let receive_text ws = Option.map text_of (Ws.receive ws)

let receive_within seconds ws =
  first_of
    [ (fun () -> receive_text ws); sleep_then seconds (Some "<timeout>") ]

let cancel_receive ws =
  let receiving = Miou.async (fun () -> Ws.receive ws) in
  Miou.yield ();
  Miou.cancel receiving

let test_websocket_receive_backpressure () =
  with_held_session (fun socket ws ->
    send
      socket
      (String.concat "" (List.init 8 (fun i -> ws_frame 0x1 (string_of_int i))));
    Miou_unix.sleep 0.05;
    send socket (ws_frame 0x9 "p");
    Alcotest.(check (option (pair int string)))
      "8 unread messages: reading paused, no pong"
      None
      (first_of
         [ (fun () -> Some (read_ws_frame socket)); sleep_then 0.2 None ]);
    Alcotest.(check (option string))
      "first message"
      (Some "0")
      (receive_text ws);
    Alcotest.(check (pair int string))
      "receive resumes reading: the pong comes"
      (0x8a, "p")
      (read_ws_frame socket);
    Alcotest.(check (list (option string)))
      "the rest, in order"
      (List.init 7 (fun i -> Some (string_of_int (i + 1))))
      (List.init 7 (fun _ -> receive_text ws)))

let test_websocket_cancelled_receive () =
  with_held_session (fun socket ws ->
    Alcotest.(check (option string))
      "first receive times out"
      (Some "<timeout>")
      (receive_within 0.01 ws);
    send socket (ws_frame 0x1 "hello");
    Alcotest.(check (option string))
      "the next receive gets the message"
      (Some "hello")
      (receive_within 1.0 ws);
    cancel_receive ws;
    send socket (ws_frame 0x1 "again");
    Alcotest.(check (option string))
      "the receive after Miou.cancel gets the message"
      (Some "again")
      (receive_within 1.0 ws))

let test_websocket_cancelled_receive_then_close () =
  with_held_session (fun socket ws ->
    cancel_receive ws;
    Alcotest.(check (option string))
      "receive times out"
      (Some "<timeout>")
      (receive_within 0.01 ws);
    send socket (ws_frame 0x8 "\x03\xe8");
    Alcotest.(check (option string))
      "a later receive gives None"
      None
      (receive_within 1.0 ws);
    Alcotest.(check (pair int string))
      "close echoed"
      (0x88, "\x03\xe8")
      (read_ws_frame socket))

let test_websocket_cancelled_receives_bounded () =
  with_held_session (fun socket ws ->
    let cancel_many n =
      for _ = 1 to n do
        cancel_receive ws
      done
    in
    let live_words () =
      Gc.full_major ();
      (Gc.stat ()).live_words
    in
    cancel_many 500;
    let before = live_words () in
    cancel_many 5_000;
    let grown = live_words () - before in
    Alcotest.(check bool)
      (Printf.sprintf
         "5000 cancelled receives keep %d more live words (< 10000)"
         grown)
      true
      (grown < 10_000);
    send socket (ws_frame 0x1 "after");
    Alcotest.(check (option string))
      "a receive still gets the next message"
      (Some "after")
      (receive_within 1.0 ws))

let raises_closed f =
  match f () with () -> false | exception Ws.Closed -> true

let test_websocket_ping_timeout () =
  with_held_session (fun socket ws ->
    Alcotest.(check bool)
      "no pong: the sleep wins"
      true
      (first_of
         [ (fun () ->
             Ws.ping ws "";
             false)
         ; sleep_then 0.05 true
         ]);
    Alcotest.(check (pair int string))
      "first ping"
      (0x89, "")
      (read_ws_frame socket);
    let answered = Miou.async (fun () -> Ws.ping ws "x") in
    Alcotest.(check (pair int string))
      "second ping"
      (0x89, "x")
      (read_ws_frame socket);
    send socket (ws_frame 0xA "x");
    Alcotest.(check (result unit reject))
      "a pong ends the ping"
      (Ok ())
      (Miou.await answered);
    let pending =
      Miou.async (fun () -> raises_closed (fun () -> Ws.ping ws "y"))
    in
    Alcotest.(check (pair int string))
      "third ping"
      (0x89, "y")
      (read_ws_frame socket);
    send socket (ws_frame 0x8 "\x03\xe8");
    Alcotest.(check bool)
      "close ends the ping with Closed"
      true
      (Miou.await_exn pending);
    Alcotest.(check bool)
      "client_close"
      true
      (Ws.client_close ws = Some { Websocket.code = 1000; reason = "" });
    Alcotest.(check bool)
      "ping after close raises Closed"
      true
      (raises_closed (fun () -> Ws.ping ws ""));
    Alcotest.(check bool)
      "send_text after close raises Closed"
      true
      (raises_closed (fun () -> Ws.send_text ws "late"));
    Ws.close ws ~code:1000;
    Alcotest.(check (option string)) "receive is None" None (receive_text ws);
    Alcotest.(check (pair int string))
      "close echoed"
      (0x88, "\x03\xe8")
      (read_ws_frame socket))

let on_socketpair ?(cancel = false) client_side =
  Miou_unix.run ~domains:0 (fun () ->
    let server, client = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    let server = Miou_unix.of_file_descr server
    and client = Miou_unix.of_file_descr client in
    Fun.protect
      ~finally:(fun () ->
        Miou_unix.close server;
        Miou_unix.close client)
      (fun () ->
         (* The timeout also covers the end of the connection. *)
         with_timeout 5.0 (fun () ->
           let handler =
             Miou.async (fun () ->
               Ache_miou.Server.create_connection_handler
                 ~date:false
                 ~idle_timeout:None
                 ~head_timeout:None
                 ~body_timeout:None
                 ~write_timeout:None
                 ~request_handler
                 ~error_handler
                 server
                 (Unix.ADDR_UNIX "socketpair"))
           in
           match client_side client with
           | () ->
             if cancel then Miou.cancel handler;
             Miou.await handler
           | exception exn ->
             Miou.cancel handler;
             raise exn)))

let test_buffer_pool_cancelled () =
  let pooled () =
    Ache.Ache_private.Buffer_pool.pooled Config.default.read_buffer_size
  in
  let before = pooled () in
  let (_ : (unit, exn) result) =
    on_socketpair ~cancel:true (fun _ ->
      for _ = 1 to 10 do
        Miou.yield ()
      done)
  in
  Alcotest.(check int) "read buffer given back" (Int.max before 1) (pooled ())

let test_websocket_session_exception () =
  match
    on_socketpair (fun client ->
      send client (ws_handshake "/ws-raise");
      Alcotest.(check string) "101" ws_101 (take client (String.length ws_101));
      Alcotest.(check (pair int string))
        "close 1011"
        (0x88, "\x03\xf3")
        (read_ws_frame client);
      send client (ws_frame 0x8 "\x03\xf3");
      Alcotest.(check string) "then end of input" "" (read_all client);
      shutdown_send client)
  with
  | Error Session_failed -> ()
  | Ok () -> Alcotest.fail "the handler returned"
  | Error exn -> raise exn

let test_websocket_session_return_closes () =
  match
    on_socketpair (fun client ->
      send client (ws_handshake "/ws-return");
      Alcotest.(check string) "101" ws_101 (take client (String.length ws_101));
      Alcotest.(check (pair int string))
        "hi"
        (0x81, "hi")
        (read_ws_frame client);
      Alcotest.(check (pair int string))
        "close 1000 when the session returns"
        (0x88, "\x03\xe8")
        (read_ws_frame client);
      send client (ws_frame 0x1 "unread" ^ ws_frame 0x8 "\x03\xe8");
      Alcotest.(check string) "then end of input" "" (read_all client);
      shutdown_send client)
  with
  | Ok () -> ()
  | Error exn -> raise exn

let test_websocket_waiting_handlers () =
  ws_gates := [];
  Miou_unix.run ~domains:0 (fun () ->
    let pair () =
      let server, client = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
      let server = Miou_unix.of_file_descr server
      and client = Miou_unix.of_file_descr client in
      let finished = Miou.Computation.create () in
      let handler =
        Miou.async (fun () ->
          Fun.protect
            ~finally:(fun () -> resolve finished ())
            (fun () ->
               Ache_miou.Server.create_connection_handler
                 ~date:false
                 ~idle_timeout:None
                 ~head_timeout:None
                 ~body_timeout:None
                 ~write_timeout:None
                 ~request_handler
                 ~error_handler
                 server
                 (Unix.ADDR_UNIX "socketpair")))
      in
      server, client, handler, finished
    in
    let wait_gates n =
      while List.length !ws_gates < n do
        Miou_unix.sleep 0.001
      done
    in
    let server_a, a, handler_a, finished_a = pair () in
    let server_b, b, handler_b, finished_b = pair () in
    Fun.protect
      ~finally:(fun () ->
        List.iter Miou_unix.close [ server_a; a; server_b; b ];
        List.iter (fun gate -> resolve gate ()) !ws_gates)
      (fun () ->
         with_timeout 5.0 (fun () ->
           send a (ws_handshake "/ws-wait");
           wait_gates 1;
           send b (ws_handshake "/ws-wait");
           wait_gates 2;
           let gate_a = List.nth !ws_gates 0 in
           resolve gate_a ();
           Alcotest.(check string)
             "A: 101"
             ws_101
             (take a (String.length ws_101));
           send a (ws_frame 0x1 "from A");
           Alcotest.(check (pair int string))
             "A: echo"
             (0x81, "from A")
             (read_ws_frame a);
           send a (ws_frame 0x8 "\x03\xe8");
           Alcotest.(check (pair int string))
             "A: close"
             (0x88, "\x03\xe8")
             (read_ws_frame a);
           shutdown_send a;
           await finished_a;
           Alcotest.(check bool)
             "B still waits"
             true
             (Miou.Computation.is_running finished_b);
           resolve (List.nth !ws_gates 1) ();
           Alcotest.(check string)
             "B: 101"
             ws_101
             (take b (String.length ws_101));
           send b (ws_frame 0x8 "\x03\xe8");
           Alcotest.(check (pair int string))
             "B: close"
             (0x88, "\x03\xe8")
             (read_ws_frame b);
           shutdown_send b;
           await finished_b);
         List.iter
           (fun handler ->
              match Miou.await handler with
              | Ok () -> ()
              | Error exn -> raise exn)
           [ handler_a; handler_b ]))

let test_websocket_session_cancelled_with_connection () =
  let held = Miou.Computation.create () in
  ws_held := Some held;
  ws_release := Some (Miou.Computation.create ());
  let result =
    on_socketpair ~cancel:true (fun client ->
      send client (ws_handshake "/ws-hold");
      Alcotest.(check string) "101" ws_101 (take client (String.length ws_101));
      let (_ : Ws.t) = await held in
      ())
  in
  ws_held := None;
  ws_release := None;
  match result with
  | Error Miou.Cancelled -> ()
  | Ok () -> Alcotest.fail "the handler returned"
  | Error exn -> raise exn

let test_websocket_upgrade_outside_server () =
  let raised = ref None in
  let server =
    Server_connection.create (fun reqd ->
      match Ws.upgrade reqd ignore with
      | Ok () | Error _ -> ()
      | exception Invalid_argument message -> raised := Some message)
  in
  let request = ws_handshake "/ws" in
  let len = String.length request in
  let (_ : int) =
    Server_connection.read
      server
      (Ache.Bigstring.of_string ~off:0 ~len request)
      ~off:0
      ~len
  in
  Alcotest.(check (option string))
    "Invalid_argument"
    (Some
       "Ache_miou.Websocket.upgrade: call it from the request handler of an \
        Ache_miou server")
    !raised

let test_flush_after_peer_closed () =
  let flushed = Miou.Computation.create () in
  stream_flush_closed := Some flushed;
  with_server (fun addr ->
    let socket = connect addr in
    send socket "GET /stream HTTP/1.1\r\nhost: localhost\r\n\r\n";
    Alcotest.(check string) "status line" "HTTP/1.1 200 OK" (read_head socket);
    Unix.setsockopt_optint
      (Miou_unix.to_file_descr socket)
      Unix.SO_LINGER
      (Some 0);
    Miou_unix.close socket;
    await flushed;
    wait_connection_done ());
  stream_flush_closed := None

let test_close_with_trailing_bytes () =
  with_server (fun addr ->
    let socket = connect addr in
    send
      socket
      "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n";
    Alcotest.(check string)
      "response"
      hello_response_close
      (take socket (String.length hello_response_close));
    Alcotest.(check bool) "closed" true (at_end_of_input socket);
    send socket "more bytes";
    Miou_unix.close socket;
    wait_connection_done ());
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_handler_exception () =
  with_server (fun addr ->
    let before = pooled () in
    let socket = connect addr in
    send socket "GET /raise HTTP/1.1\r\nhost: localhost\r\n\r\n";
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 500 Internal Server Error"
      (status_line (read_all socket));
    Miou_unix.close socket;
    wait_connection_done ();
    check_given_back before)

(* A connection that ends on a malformed request, or on a peer reset in the
   middle of a request body, gives its read and write buffers to the pool. *)
let test_buffer_pool_failures () =
  with_server (fun addr ->
    let before = pooled () in
    let socket = connect addr in
    send socket "GET / HTTP/1.1\r\nhost localhost\r\n\r\n";
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 400 Bad Request"
      (status_line (read_all socket));
    Miou_unix.close socket;
    wait_connection_done ();
    check_given_back before;
    let before = pooled () in
    let socket = connect addr in
    send
      socket
      "POST /partial HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 100\r\n\
       \r\n\
       only ten b";
    while !requests_seen < 1 do
      Miou_unix.sleep 0.001
    done;
    Unix.setsockopt_optint
      (Miou_unix.to_file_descr socket)
      Unix.SO_LINGER
      (Some 0);
    Miou_unix.close socket;
    wait_connection_done ();
    check_given_back before)

let rec respond_late () =
  match !late_error_response with
  | Some respond ->
    late_error_response := None;
    respond ()
  | None ->
    Miou_unix.sleep 0.01;
    respond_late ()

let test_late_error_response () =
  late_error_response := None;
  with_server (fun addr ->
    let socket = connect addr in
    send socket "GET /raise-later HTTP/1.1\r\nhost: localhost\r\n\r\n";
    Miou_unix.sleep 0.05;
    respond_late ();
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 500 Internal Server Error"
      (status_line (read_all socket));
    Miou_unix.close socket;
    wait_connection_done ())

module Failing_io = struct
  type socket = Miou_unix.file_descr

  let fail_read = ref false
  let fail_write = ref false
  let before_write : (unit -> unit) ref = ref ignore
  let shutdowns : Unix.shutdown_command list ref = ref []

  let read socket buffer ~off ~len =
    if !fail_read then failwith "read failed";
    match Miou_unix.read_bigstring socket buffer ~off ~len with
    | 0 -> raise End_of_file
    | n -> n
    | exception Unix.Unix_error ((ECONNRESET | ENOTCONN), _, _) ->
      raise End_of_file

  let writev socket iovecs =
    !before_write ();
    if !fail_write then failwith "write failed";
    match
      List.iter
        (fun { Iovec.buffer; off; len } ->
           Miou_unix.write_bigstring socket buffer ~off ~len)
        iovecs
    with
    | () -> `Ok (Iovec.lengthv iovecs)
    | exception Unix.Unix_error ((EPIPE | ECONNRESET | ENOTCONN), _, _) ->
      `Closed

  let shutdown socket command =
    shutdowns := command :: !shutdowns;
    try Unix.shutdown (Miou_unix.to_file_descr socket) command with
    | Unix.Unix_error _ -> ()
end

module Failing_runtime = Ache_miou.Make (Failing_io)

let with_failing_io ~read ~write =
  Failing_io.fail_read := read;
  Failing_io.fail_write := write;
  Failing_io.shutdowns := [];
  server_errors := [];
  Miou_unix.run ~domains:0 (fun () ->
    let server, client = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    let server = Miou_unix.of_file_descr server
    and client = Miou_unix.of_file_descr client in
    Fun.protect
      ~finally:(fun () ->
        Miou_unix.close server;
        Miou_unix.close client)
      (fun () ->
         with_timeout 5.0 (fun () ->
           let handler =
             Miou.async (fun () ->
               Failing_runtime.Server.create_connection_handler
                 ~date:false
                 ~idle_timeout:None
                 ~head_timeout:None
                 ~body_timeout:None
                 ~write_timeout:None
                 ~request_handler
                 ~error_handler
                 server
                 (Unix.ADDR_UNIX "socketpair"))
           in
           send client get_hello;
           ignore (read_all client : string);
           match Miou.await handler with Ok () -> () | Error exn -> raise exn)));
  Alcotest.(check (list string))
    "each direction shut down once"
    [ "receive"; "send" ]
    (List.sort
       compare
       (List.concat_map
          (function
            | Unix.SHUTDOWN_RECEIVE -> [ "receive" ]
            | SHUTDOWN_SEND -> [ "send" ]
            | SHUTDOWN_ALL -> [ "receive"; "send" ])
          !Failing_io.shutdowns))

let test_read_failure () = with_failing_io ~read:true ~write:false
let test_write_failure () = with_failing_io ~read:false ~write:true

let test_cancel_is_not_an_error () =
  server_errors := [];
  Miou_unix.run ~domains:0 (fun () ->
    let server, client = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    let server = Miou_unix.of_file_descr server
    and client = Miou_unix.of_file_descr client in
    send client "GET /hello HTTP/1.1\r\nHo";
    let handler =
      Miou.async (fun () ->
        Ache_miou.Server.create_connection_handler
          ~date:false
          ~idle_timeout:None
          ~head_timeout:None
          ~body_timeout:None
          ~write_timeout:None
          ~request_handler
          ~error_handler
          server
          (Unix.ADDR_UNIX "socketpair"))
    in
    Miou.yield ();
    Miou.cancel handler;
    (match Miou.await handler with
    | Error Miou.Cancelled -> ()
    | Ok () -> Alcotest.fail "the handler returned"
    | Error exn -> raise exn);
    Miou_unix.close server;
    Miou_unix.close client);
  Alcotest.(check int) "no error reported" 0 (List.length !server_errors)

(* The client keeps its socket open after a [Connection: close] request.
   [after]: bytes sent after the request, which make the server linger (decision
   0023); without them it closes at once. *)
let close_without_reading_eof
      ?idle_timeout
      ?head_timeout
      ?(after = "")
      ~linger
      ()
  =
  let clock = if linger = 0. then Some (fst (manual_clock ())) else None in
  with_server ?clock ?idle_timeout ?head_timeout (fun addr ->
    let socket = connect addr in
    send
      socket
      ("GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
      ^ after);
    let from = Unix.gettimeofday () in
    Alcotest.(check string)
      "response"
      hello_response_close
      (take socket (String.length hello_response_close));
    Alcotest.(check bool) "end of input" true (at_end_of_input socket);
    wait_connection_done ();
    if linger > 0.
    then check_elapsed "linger" ~from ~min:(linger -. 0.05) ~max:(linger +. 0.5);
    Miou_unix.close socket)

let test_no_linger_without_timeouts () = close_without_reading_eof ~linger:0. ()

let test_no_linger_with_idle_timeout () =
  close_without_reading_eof ~idle_timeout:30. ~linger:0. ()

let test_linger_bounded_by_idle_timeout () =
  close_without_reading_eof ~idle_timeout:0.3 ~after:"GET /next" ~linger:0.3 ()

let test_linger_bounded_without_idle_timeout () =
  close_without_reading_eof
    ~head_timeout:5.
    ~after:"GET /next"
    ~linger:Ache_miou.Server.linger_without_idle_timeout
    ()

let test_linger_bounded_without_timeouts () =
  close_without_reading_eof
    ~after:"GET /next"
    ~linger:Ache_miou.Server.linger_without_idle_timeout
    ()

(* The server closes a connection the client kept open, while a request the
   client pipelined is unread: the server lingers, so the client gets the whole
   response and the end of input, not a reset (decision 0023). The small receive
   buffer keeps the response in flight when the server closes. *)
let test_server_close_lingers () =
  with_server (fun addr ->
    let socket = Miou_unix.tcpv4 () in
    Unix.setsockopt_int (Miou_unix.to_file_descr socket) SO_RCVBUF 4096;
    Miou_unix.connect socket addr;
    send socket "GET /big-close HTTP/1.1\r\nhost: localhost\r\n\r\n";
    Miou_unix.sleep 0.2;
    send socket "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n";
    Miou_unix.sleep 0.1;
    let buf = Bytes.create 65536 in
    let rec loop n =
      match Miou_unix.read socket buf with
      | 0 -> n, "end of input"
      | k -> loop (n + k)
      | exception Unix.Unix_error (e, _, _) -> n, Unix.error_message e
    in
    let received, ending = loop 0 in
    Alcotest.(check string) "ending" "end of input" ending;
    Alcotest.(check bool) "whole body" true (received > big_close_size);
    Miou_unix.close socket;
    wait_connection_done ())

let test_linger_ends_at_peer_close () =
  with_server ~idle_timeout:5. (fun addr ->
    let socket = connect addr in
    send
      socket
      "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\nx";
    Alcotest.(check string)
      "response"
      hello_response_close
      (take socket (String.length hello_response_close));
    let from = Unix.gettimeofday () in
    Miou_unix.close socket;
    wait_connection_done ();
    check_elapsed "returns at the peer close" ~from ~min:0. ~max:1.)

let half_close_during_large_response ?idle_timeout ?head_timeout () =
  with_server ?idle_timeout ?head_timeout (fun addr ->
    let socket = connect addr in
    send socket "GET /big HTTP/1.1\r\nhost: localhost\r\n\r\n";
    shutdown_send socket;
    Miou_unix.sleep 0.2;
    let output = read_all socket in
    Miou_unix.close socket;
    let head =
      keep_alive
        ?idle_timeout
        (Printf.sprintf
           "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n"
           (String.length big_body))
    in
    Alcotest.(check int)
      "bytes received"
      (String.length head + String.length big_body)
      (String.length output);
    Alcotest.(check string)
      "head"
      head
      (String.sub output 0 (String.length head));
    wait_connection_done ());
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_half_close_large_response_idle_timeout () =
  half_close_during_large_response ~idle_timeout:5. ()

let test_half_close_large_response_head_timeout () =
  half_close_during_large_response ~head_timeout:5. ()

let test_linger_not_renewed_by_input () =
  with_server ~idle_timeout:0.3 (fun addr ->
    let socket = connect addr in
    send
      socket
      "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\nx";
    Alcotest.(check string)
      "response"
      hello_response_close
      (take socket (String.length hello_response_close));
    let from = Unix.gettimeofday () in
    let rec trickle () =
      if !connections_done > !connections_taken
      then incr connections_taken
      else if Unix.gettimeofday () -. from > 3.
      then Alcotest.fail "still lingering 3 s after the response"
      else (
        (try send socket "x" with Unix.Unix_error _ -> ());
        Miou_unix.sleep 0.1;
        trickle ())
    in
    trickle ();
    check_elapsed "linger" ~from ~min:0.25 ~max:1.5;
    Miou_unix.close socket)

let check_timers_bounded ?idle_timeout ?head_timeout ~requests send_request =
  let growth = ref 0 in
  with_server ?idle_timeout ?head_timeout (fun addr ->
    let earlier_live_sleeper = Miou.async (fun () -> Miou_unix.sleep 20.) in
    let socket = connect addr in
    Unix.setsockopt (Miou_unix.to_file_descr socket) Unix.TCP_NODELAY true;
    let hello_response = keep_alive ?idle_timeout hello_response in
    let get_hellos n =
      for _ = 1 to n do
        send_request socket;
        let response = take socket (String.length hello_response) in
        if response <> hello_response
        then Alcotest.failf "unexpected response %S" response
      done
    in
    get_hellos (requests / 10);
    let before = live_words () in
    get_hellos requests;
    growth := live_words () - before;
    Miou.cancel earlier_live_sleeper;
    Miou_unix.close socket);
  if !growth > requests
  then Alcotest.failf "heap grew by %d words over %d requests" !growth requests

let test_idle_timer_bounded () =
  check_timers_bounded ~idle_timeout:30. ~requests:10_000 (fun socket ->
    send socket get_hello)

let test_head_timer_bounded () =
  check_timers_bounded ~head_timeout:30. ~requests:500 (fun socket ->
    send socket "GET /hello HTTP/1.1\r\n";
    Miou_unix.sleep 0.001;
    send socket "host: localhost\r\n\r\n")

let check_connection_timers_bounded ~connections exchange =
  let growth = ref 0 in
  Miou_unix.run ~domains:0 (fun () ->
    let listening = Miou_unix.tcpv4 () in
    Miou_unix.bind_and_listen
      ~backlog:16
      listening
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
    let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
    let closed = ref 0 in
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
                 (fun () ->
                    Ache_miou.Server.create_connection_handler
                      ~date:false
                      ~idle_timeout:(Some 30.)
                      ~head_timeout:(Some 30.)
                      ~body_timeout:None
                      ~write_timeout:None
                      ~request_handler
                      ~error_handler
                      socket
                      peer))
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
               let socket = connect addr in
               incr opened;
               Miou_unix.sleep 0.001;
               exchange socket;
               Miou_unix.close socket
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

let test_closed_connection_timers_bounded () =
  check_connection_timers_bounded ~connections:1000 (fun socket ->
    send socket "GET /hello HTTP/1.1\r\n";
    Miou_unix.sleep 0.001;
    send socket "host: localhost\r\nconnection: close\r\n\r\n";
    Alcotest.(check string)
      "response"
      hello_response_close
      (take socket (String.length hello_response_close)))

let test_idle_connection_timers_bounded () =
  let hello_response = keep_alive ~idle_timeout:30. hello_response in
  check_connection_timers_bounded ~connections:1000 (fun socket ->
    send socket get_hello;
    Alcotest.(check string)
      "response"
      hello_response
      (take socket (String.length hello_response)))

let test_report_exn_raises () =
  with_server (fun addr ->
    let socket = connect addr in
    let client = Ache_miou.Client.create_connection socket in
    let upgraded = Miou.Computation.create () in
    let request_body =
      Ache_miou.Client.request
        client
        (Request.create
           ~headers:
             (Headers.of_list
                [ "host", "localhost"
                ; "connection", "upgrade"
                ; "upgrade", "echo"
                ; "content-length", "0"
                ])
           `GET
           "/upgrade")
        ~error_handler:client_error_handler
        ~response_handler:(fun response _body -> resolve upgraded response)
    in
    Body.Writer.close request_body;
    let (_ : Response.t) = await upgraded in
    Ache_miou.Client.upgrade
      client
      (Runtime.make (module Raising) { Raising.sent = false });
    Ache_miou.Client.shutdown client;
    Miou_unix.close socket)

let test_idle_timeout () =
  with_server ~idle_timeout:0.3 (fun addr ->
    let from = Unix.gettimeofday () in
    let socket = connect addr in
    Alcotest.(check string) "nothing written" "" (read_all socket);
    check_elapsed "closed at the idle timeout" ~from ~min:0.25 ~max:infinity;
    wait_connection_done ();
    (* No request is in flight: no linger (decision 0023). *)
    check_elapsed "ends without a linger" ~from ~min:0.25 ~max:infinity;
    Miou_unix.close socket);
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_idle_timeout_after_cancelled_connection () =
  let client = ref None in
  with_server ~idle_timeout:0.3 (fun addr ->
    client := Some (connect addr);
    Miou_unix.sleep 0.05);
  Option.iter
    (fun socket -> Unix.close (Miou_unix.to_file_descr socket))
    !client;
  test_idle_timeout ()

let test_idle_timeout_between_requests () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:0.5 (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    Alcotest.(check string)
      "first response"
      hello_response
      (take socket (String.length hello_response));
    advance 0.25;
    send socket get_hello;
    Alcotest.(check string)
      "second response"
      hello_response
      (take socket (String.length hello_response));
    settle ();
    advance 0.375;
    settle ();
    Alcotest.(check bool) "open at 0.625" false (readable socket);
    advance 0.125;
    settle ();
    Alcotest.(check bool) "closed at 0.75" true (readable socket);
    Alcotest.(check bool) "closed" true (at_end_of_input socket);
    Miou_unix.close socket;
    wait_connection_done ());
  Alcotest.(check int) "two requests" 2 !requests_seen

(* A timeout too long for the kernel's timer (timerfd) still lets the connection
   serve its request, and the timers do not spin. *)
let test_huge_head_timeout () =
  let output = ref "" in
  with_server ~head_timeout:1e30 (fun addr ->
    let socket = connect addr in
    send socket "GET /hello HTTP/1.1\r\n";
    let before = (Unix.times ()).tms_utime in
    Miou_unix.sleep 0.5;
    let spent = (Unix.times ()).tms_utime -. before in
    Alcotest.(check bool)
      (Printf.sprintf "user CPU while waiting %.2f s" spent)
      true
      (spent < 0.2);
    send socket "host: x\r\nconnection: close\r\n\r\n";
    output := read_all socket;
    Miou_unix.close socket;
    wait_connection_done ());
  Alcotest.(check string) "status line" "HTTP/1.1 200 OK" (status_line !output)

let head_timeout () =
  let output = ref "" in
  with_server ~head_timeout:0.3 (fun addr ->
    let socket = connect addr in
    let from = Unix.gettimeofday () in
    send socket "GET /hello HTTP/1.1\r\nHo";
    output := read_all socket;
    check_elapsed "closed at the head timeout" ~from ~min:0.25 ~max:infinity;
    Miou_unix.close socket;
    wait_connection_done ());
  Alcotest.(check int) "request handler not called" 0 !requests_seen;
  !output

let test_head_timeout () =
  let output = head_timeout () in
  Alcotest.(check int) "one error" 1 (List.length !server_errors);
  Alcotest.(check string)
    "status line"
    "HTTP/1.1 408 Request Timeout"
    (status_line output)

(* Two connections of one domain on socket pairs: [idle] first, so that it leads
   the domain's timers, then [slow], which sends a partial head and whose
   [error_handler] runs [wait] before it answers 408. *)
let with_slow_error_handler ?clock ~idle_timeout ~head_timeout ~wait f =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 8.0 (fun () ->
      let pair () =
        let client, server = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
        Miou_unix.of_file_descr client, Miou_unix.of_file_descr server
      in
      let error_handler _ ?request:_ _ start_response =
        wait ();
        Body.Writer.close (start_response Headers.empty)
      in
      let serve socket =
        Miou.async (fun () ->
          Fun.protect
            ~finally:(fun () -> Miou_unix.close socket)
            (fun () ->
               Ache_miou.Server.create_connection_handler
                 ~date:false
                 ?clock
                 ~idle_timeout:(Some idle_timeout)
                 ~head_timeout:(Some head_timeout)
                 ~body_timeout:None
                 ~write_timeout:None
                 ~close_timeout:None
                 ~request_handler
                 ~error_handler
                 socket
                 (Unix.ADDR_UNIX "")))
      in
      let idle_client, idle_server = pair ()
      and slow_client, slow_server = pair () in
      let from = Unix.gettimeofday () in
      let idle = serve idle_server in
      Miou_unix.sleep 0.01;
      let slow = serve slow_server in
      send slow_client "GET /hello HTTP/1.1\r\n";
      f ~from ~idle_client ~slow_client;
      Miou_unix.close idle_client;
      Miou_unix.close slow_client;
      let (_ : (unit, exn) result list) = Miou.await_all [ idle; slow ] in
      ()))

(* The 408 of one connection waits in its [error_handler]: the idle timeout of
   another connection of the domain still fires on time. *)
let test_slow_error_handler_idle_timeout () =
  let clock, advance = manual_clock () in
  let release = Miou.Computation.create () in
  with_slow_error_handler
    ~clock
    ~idle_timeout:0.5
    ~head_timeout:0.25
    ~wait:(fun () -> Miou.Computation.await_exn release)
    (fun ~from:_ ~idle_client ~slow_client ->
       settle ();
       advance 0.25;
       settle ();
       Alcotest.(check bool)
         "no 408 while it waits"
         false
         (readable slow_client);
       advance 0.125;
       settle ();
       Alcotest.(check bool) "open at 0.375" false (readable idle_client);
       advance 0.125;
       settle ();
       Alcotest.(check bool) "closed at 0.5" true (readable idle_client);
       Alcotest.(check bool) "closed" true (at_end_of_input idle_client);
       ignore (Miou.Computation.try_return release () : bool);
       Alcotest.(check string)
         "status line"
         "HTTP/1.1 408 Request Timeout"
         (status_line (read_all slow_client)))

(* The connection that leads the domain's timers ends while another connection's
   [error_handler] waits: its 408 is still sent. *)
let test_leader_ends_during_408 () =
  with_slow_error_handler
    ~idle_timeout:5.0
    ~head_timeout:0.2
    ~wait:(fun () -> Miou_unix.sleep 0.5)
    (fun ~from:_ ~idle_client ~slow_client ->
       Miou_unix.sleep 0.4;
       shutdown_send idle_client;
       Alcotest.(check bool) "closed" true (at_end_of_input idle_client);
       Alcotest.(check string)
         "status line"
         "HTTP/1.1 408 Request Timeout"
         (status_line (read_all slow_client)))

(* Short connections keep ending on the domain, so the timers change leader
   again and again: the head timeout of a slow connection still fires on
   time. *)
let test_head_timeout_among_short_connections () =
  let clock, advance = manual_clock () in
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 8.0 (fun () ->
      let pair () =
        let client, server = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
        Miou_unix.of_file_descr client, Miou_unix.of_file_descr server
      in
      let serve socket =
        Miou.async (fun () ->
          Fun.protect
            ~finally:(fun () -> Miou_unix.close socket)
            (fun () ->
               Ache_miou.Server.create_connection_handler
                 ~date:false
                 ~clock
                 ~idle_timeout:(Some 5.0)
                 ~head_timeout:(Some 0.25)
                 ~body_timeout:None
                 ~write_timeout:None
                 ~close_timeout:None
                 ~request_handler
                 ~error_handler
                 socket
                 (Unix.ADDR_UNIX "")))
      in
      let slow_client, slow_server = pair () in
      let slow = serve slow_server in
      send slow_client "GET /hello HTTP/1.1\r\n";
      settle ();
      let answered = ref false
      and served = ref 0 in
      let short =
        Miou.async (fun () ->
          while not !answered do
            let client, server = pair () in
            let connection = serve server in
            send client "GET /hello HTTP/1.1\r\nconnection: close\r\n\r\n";
            let (_ : string) = read_all client in
            Miou_unix.close client;
            let (_ : (unit, exn) result) = Miou.await connection in
            incr served
          done;
          !served)
      in
      let rec until_served n =
        if !served < n
        then (
          Miou_unix.sleep 0.01;
          until_served n)
      in
      until_served 5;
      advance 0.125;
      until_served 10;
      Alcotest.(check bool) "open at 0.125" false (readable slow_client);
      advance 0.125;
      let output = read_all slow_client in
      answered := true;
      Alcotest.(check string)
        "status line"
        "HTTP/1.1 408 Request Timeout"
        (status_line output);
      Miou_unix.close slow_client;
      let served = Miou.await_exn short in
      if served < 10 then Alcotest.failf "only %d short connections" served;
      let (_ : (unit, exn) result) = Miou.await slow in
      ()))

(* The first connection of the domain leads its timers. It sends [first] at
   once, and the application blocks while it answers: in a flush callback or in
   the handler of a pipelined request (decision 0029). [f] runs while it
   blocks. *)
let blocked_for = 3.0
let application_blocked = ref false

let block () =
  application_blocked := true;
  Miou_unix.sleep blocked_for

let with_blocked_leader
      ?config
      ~request_handler:blocked_handler
      ?(error_handler = error_handler)
      first
      f
  =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 10.0 (fun () ->
      let pair () =
        let client, server = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
        Miou_unix.of_file_descr client, Miou_unix.of_file_descr server
      in
      let serve ?config ~request_handler ~error_handler socket =
        Miou.async (fun () ->
          Fun.protect
            ~finally:(fun () -> Miou_unix.close socket)
            (fun () ->
               Ache_miou.Server.create_connection_handler
                 ?config
                 ~date:false
                 ~idle_timeout:(Some 5.0)
                 ~head_timeout:(Some 0.3)
                 ~body_timeout:(Some 0.3)
                 ~write_timeout:None
                 ~close_timeout:None
                 ~request_handler
                 ~error_handler
                 socket
                 (Unix.ADDR_UNIX "")))
      in
      application_blocked := false;
      let blocked_client, blocked_server = pair () in
      send blocked_client first;
      let from = Unix.gettimeofday () in
      let blocked =
        serve
          ?config
          ~request_handler:blocked_handler
          ~error_handler
          blocked_server
      in
      Miou_unix.sleep 0.1;
      Alcotest.(check bool) "the application blocks" true !application_blocked;
      f ~from (fun () ->
        let client, server = pair () in
        client, serve ~request_handler ~error_handler server);
      Miou_unix.close blocked_client;
      let (_ : (unit, exn) result) = Miou.await blocked in
      ()))

(* Another connection of the domain sends half a head: its head timeout fires on
   time, while the leader's application blocks. *)
let head_timeout_beside ~from:_ connect =
  let client, connection = connect () in
  let from = Unix.gettimeofday () in
  send client "GET /hello HTTP/1.1\r\n";
  let output = read_all client in
  check_elapsed "head timeout" ~from ~min:0.25 ~max:1.5;
  Alcotest.(check string)
    "status line"
    "HTTP/1.1 408 Request Timeout"
    (status_line output);
  Miou_unix.close client;
  let (_ : (unit, exn) result) = Miou.await connection in
  ()

let test_flush_callback_blocks_leader () =
  with_blocked_leader
    ~request_handler:(fun _ reqd ->
      let body =
        Request_descriptor.respond_with_streaming reqd (Response.create `OK)
      in
      Body.Writer.write_string body "first";
      Body.Writer.flush body (fun _ ->
        block ();
        Body.Writer.close body))
    "GET /block HTTP/1.1\r\nhost: localhost\r\n\r\n"
    head_timeout_beside

(* [max_pending_output] stops the reading after the first response, so that the
   writing of that response starts the second request. *)
let pipelined_blocking_handler ?error_handler ~body f =
  with_blocked_leader
    ~config:{ Config.default with max_pending_output = 1 }
    ~request_handler:(fun addr reqd ->
      match (Request_descriptor.request reqd).target with
      | "/block" ->
        let request_body = Request_descriptor.request_body reqd in
        let rec read () =
          Body.Reader.schedule_read
            request_body
            ~on_eof:ignore
            ~on_error:ignore
            ~on_read:(fun _ ~off:_ ~len:_ -> read ())
        in
        read ();
        block ();
        if Option.is_none (Request_descriptor.response reqd)
        then
          Request_descriptor.respond_with_string
            reqd
            (Response.create `OK)
            "late"
      | _ -> request_handler addr reqd)
    ?error_handler
    (Printf.sprintf
       "GET /hello HTTP/1.1\r\n\
        host: localhost\r\n\
        \r\n\
        POST /block HTTP/1.1\r\n\
        host: localhost\r\n\
        %s"
       body)
    f

let test_pipelined_handler_blocks_leader () =
  pipelined_blocking_handler
    ~body:"content-length: 0\r\n\r\n"
    head_timeout_beside

(* The body timeout of the second request fires while its handler blocks. *)
let test_body_timeout_while_handler_blocks () =
  let timed_out = ref None in
  pipelined_blocking_handler
    ~error_handler:(fun _ ?request:_ error start_response ->
      (match error with
      | `Request_timeout -> timed_out := Some (Unix.gettimeofday ())
      | _ -> ());
      Body.Writer.close (start_response Headers.empty))
    ~body:"content-length: 10\r\n\r\nabc"
    (fun ~from _ ->
       Miou_unix.sleep 1.5;
       match !timed_out with
       | None -> Alcotest.fail "no body timeout yet"
       | Some at ->
         let elapsed = at -. from in
         if elapsed < 0.25 || elapsed > 1.5
         then Alcotest.failf "body timeout: %.3f s" elapsed)

let socket_pair () =
  let client, server = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  Miou_unix.of_file_descr client, Miou_unix.of_file_descr server

(* A server connection on [socket] with a 0.3 s head timeout. *)
let serve_beside ?stop ?grace ?(write_timeout = None) ~request_handler socket =
  Miou.async (fun () ->
    Fun.protect
      ~finally:(fun () -> Miou_unix.close socket)
      (fun () ->
         Ache_miou.Server.create_connection_handler
           ~date:false
           ~idle_timeout:(Some 5.0)
           ~head_timeout:(Some 0.3)
           ~body_timeout:None
           ~write_timeout
           ~close_timeout:None
           ?stop
           ?grace
           ~request_handler
           ~error_handler
           socket
           (Unix.ADDR_UNIX "")))

let connect_beside () =
  let client, server = socket_pair () in
  client, serve_beside ~request_handler server

(* A client leads the domain's timers: a response with [Keep-Alive: timeout=60]
   gives its reads a deadline. A flush callback of its next request body blocks;
   a server connection of the domain still gets its head timeout on time. *)
let test_client_flush_callback_blocks_leader () =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 10.0 (fun () ->
      application_blocked := false;
      let socket, peer = socket_pair () in
      let client = Ache_miou.Client.create_connection socket in
      let respond =
        Miou.async (fun () ->
          let (_ : int) = Miou_unix.read peer (Bytes.create 4096) in
          send
            peer
            "HTTP/1.1 200 OK\r\n\
             keep-alive: timeout=60\r\n\
             content-length: 0\r\n\
             \r\n")
      in
      let (_ : Response.t * string) =
        request
          client
          (Request.create
             ~headers:(Headers.of_list [ "host", "localhost" ])
             `GET
             "/hint")
      in
      Miou.await_exn respond;
      let body =
        Ache_miou.Client.request
          client
          (Request.create
             ~headers:
               (Headers.of_list
                  [ "host", "localhost"; "transfer-encoding", "chunked" ])
             `POST
             "/block")
          ~error_handler:ignore
          ~response_handler:(fun _ _ -> ())
      in
      Body.Writer.write_string body "first";
      Body.Writer.flush body (fun _ ->
        block ();
        Body.Writer.close body);
      Miou_unix.sleep 0.1;
      Alcotest.(check bool) "the application blocks" true !application_blocked;
      head_timeout_beside ~from:0. connect_beside;
      Miou_unix.close peer;
      Ache_miou.Client.shutdown client;
      Miou_unix.close socket))

(* [aborted] streams a response that its peer does not read, and its flush
   callback blocks when the write is given up. [stop] and [grace] abort it while
   its write waits and while it still has a deadline in the timers. The leader
   of the timers then ends, which may elect [aborted]: a head timeout of another
   connection still fires on time. *)
let test_aborted_flush_callback_blocks () =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 10.0 (fun () ->
      application_blocked := false;
      let leader_client, leader_server = socket_pair () in
      let leader = serve_beside ~request_handler leader_server in
      settle ();
      let stop = Miou.Computation.create () in
      let aborted_client, aborted_server = socket_pair () in
      let aborted =
        serve_beside
          ~stop
          ~grace:0.1
          ~write_timeout:(Some 60.0)
          ~request_handler:(fun _ reqd ->
            let body =
              Request_descriptor.respond_with_streaming
                reqd
                (Response.create `OK)
            in
            Body.Writer.write_string body (String.make 0x400000 'x');
            Body.Writer.flush body (function
              | `Closed -> block ()
              | `Written -> ()))
          aborted_server
      in
      send aborted_client "GET /big HTTP/1.1\r\nhost: localhost\r\n\r\n";
      settle ();
      ignore (Miou.Computation.try_return stop () : bool);
      Miou_unix.sleep 0.3;
      Alcotest.(check bool) "the application blocks" true !application_blocked;
      Miou_unix.close leader_client;
      let (_ : (unit, exn) result) = Miou.await leader in
      head_timeout_beside ~from:0. connect_beside;
      Miou_unix.close aborted_client;
      let (_ : (unit, exn) result) = Miou.await aborted in
      ()))

(* A handler streams from its flush callbacks to a peer that reads fast: each
   callback takes the output from the socket first, so every write is taken at
   once. [next ()] is called before each chunk; [false] ends the response. The
   result is how the stream ended. *)
let stream_to_fast_peer ?stop ?grace next =
  let client, server = socket_pair () in
  let fd = Miou_unix.to_file_descr client in
  let buffer = Bytes.create 0x10000 in
  let rec take_output () =
    match Unix.read fd buffer 0 (Bytes.length buffer) with
    | 0 -> ()
    | (_ : int) -> take_output ()
    | exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK), _, _) -> ()
  in
  let ended = ref `Streaming in
  let connection =
    serve_beside
      ?stop
      ?grace
      ~request_handler:(fun _ reqd ->
        let body =
          Request_descriptor.respond_with_streaming
            reqd
            (Response.create
               ~headers:(Headers.of_list [ "transfer-encoding", "chunked" ])
               `OK)
        in
        let chunk = String.make 1024 'x' in
        let rec write = function
          | `Closed -> ended := `Closed
          | `Written ->
            take_output ();
            if next ()
            then (
              Body.Writer.write_string body chunk;
              Body.Writer.flush body write)
            else (
              ended := `Finished;
              Body.Writer.close body)
        in
        write `Written)
      server
  in
  send client "GET /stream HTTP/1.1\r\nhost: localhost\r\n\r\n";
  while !ended = `Streaming do
    Miou_unix.sleep 0.001
  done;
  Miou_unix.close client;
  let (_ : (unit, exn) result) = Miou.await connection in
  !ended

(* The other request is sent from the first flush callback, when the write task
   already runs: only a turn that the write task gives up lets it be read. *)
let test_stream_lets_connections_run () =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 10.0 (fun () ->
      let served = ref false
      and writes = ref 0 in
      let client, server = socket_pair () in
      let other =
        serve_beside
          ~request_handler:(fun peer reqd ->
            served := true;
            request_handler peer reqd)
          server
      in
      settle ();
      let ended =
        stream_to_fast_peer (fun () ->
          if !writes = 1
          then
            Alcotest.(check int)
              "request sent"
              (String.length get_hello)
              (Unix.write_substring
                 (Miou_unix.to_file_descr client)
                 get_hello
                 0
                 (String.length get_hello));
          incr writes;
          (not !served) && !writes < 100_000)
      in
      Alcotest.(check bool) "the stream finished" true (ended = `Finished);
      if !writes >= 100_000
      then Alcotest.fail "no other connection ran during 100000 writes";
      Miou_unix.close client;
      let (_ : (unit, exn) result) = Miou.await other in
      ()))

let test_stop_grace_ends_stream () =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 10.0 (fun () ->
      let stop = Miou.Computation.create () in
      let until = Unix.gettimeofday () +. 5.0 in
      let ended =
        stream_to_fast_peer ~stop ~grace:0.1 (fun () ->
          resolve stop ();
          Unix.gettimeofday () < until)
      in
      Alcotest.(check bool)
        "the flush callback gets `Closed after grace"
        true
        (ended = `Closed)))

let test_head_deadline () =
  let clock, advance = manual_clock () in
  with_server ~clock ~head_timeout:0.5 (fun addr ->
    let socket = connect addr in
    send socket "GET /hello HTTP/1.1\r\n";
    settle ();
    advance 0.25;
    send socket "a: b\r\n";
    settle ();
    advance 0.125;
    settle ();
    Alcotest.(check bool) "open at 0.375" false (readable socket);
    advance 0.125;
    settle ();
    Alcotest.(check bool)
      "answered at 0.5, the head timeout after the first bytes"
      true
      (readable socket);
    let output = read_all socket in
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 408 Request Timeout"
      (status_line output);
    Miou_unix.close socket;
    wait_connection_done ())

let test_slow_body_not_cut () =
  with_server ~idle_timeout:0.1 ~head_timeout:0.1 (fun addr ->
    let socket = connect addr in
    send
      socket
      "POST /echo HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 10\r\n\
       \r\n\
       hello";
    let head = "HTTP/1.1 200 OK\r\ncontent-length: 10\r\n\r\nhello" in
    Alcotest.(check string)
      "first half echoed"
      head
      (take socket (String.length head));
    Miou_unix.sleep 0.4;
    send socket "world";
    Alcotest.(check string) "second half" "world" (take socket 5);
    Miou_unix.close socket;
    wait_connection_done ());
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_unread_body_closing_response () =
  with_server (fun addr ->
    let socket = connect addr in
    send socket (unread_body_request "/early-close");
    Alcotest.(check string)
      "response, then the connection closes"
      early_close_response
      (read_all socket);
    Miou_unix.close socket;
    wait_connection_done ())

let test_unread_body_large_413 () =
  with_server ~idle_timeout:5.0 (fun addr ->
    let socket = connect addr in
    send socket large_413_head;
    Alcotest.(check string)
      "413 closes"
      large_413_response
      (take socket (String.length large_413_response));
    let from = Unix.gettimeofday () in
    (try send socket (String.make 0x50000 'x') with Unix.Unix_error _ -> ());
    Alcotest.(check string) "then closed" "" (read_all socket);
    check_elapsed "closed before the idle timeout" ~from ~min:0. ~max:2.0;
    wait_connection_done ();
    Miou_unix.close socket)

let test_unread_body_drain_limit () =
  List.iter
    (fun (label, head, body, served) ->
       with_server (fun addr ->
         let socket = connect addr in
         send socket head;
         Alcotest.(check string)
           (label ^ ": response keeps the connection")
           early_413_response
           (take socket (String.length early_413_response));
         (try send socket (body ^ get_hello) with Unix.Unix_error _ -> ());
         if served
         then
           Alcotest.(check string)
             (label ^ ": body drained, next request served")
             hello_response
             (take socket (String.length hello_response))
         else
           Alcotest.(check bool)
             (label ^ ": closed, next request not read")
             true
             (at_end_of_input socket);
         Miou_unix.close socket;
         wait_connection_done ()))
    drain_limit_cases

let test_unread_body_body_timeout () =
  with_server ~body_timeout:0.3 (fun addr ->
    let socket = connect addr in
    send socket (unread_body_request "/early-413");
    Alcotest.(check string)
      "response"
      early_413_response
      (take socket (String.length early_413_response));
    let from = Unix.gettimeofday () in
    Alcotest.(check bool) "closed" true (at_end_of_input socket);
    check_elapsed "closed at the body timeout" ~from ~min:0.2 ~max:1.0;
    wait_connection_done ();
    Miou_unix.close socket)

let linger_without_idle_timeout =
  Ache.Ache_private.Server_timeouts.linger_without_idle_timeout

let respond_while_body_read_pending ?idle_timeout () =
  pending_response := None;
  pending_body_failed := false;
  let clock, advance = manual_clock () in
  with_server ~clock ?idle_timeout ~body_timeout:0.25 (fun addr ->
    let socket = connect addr in
    send socket (unread_body_request "/respond-later");
    let rec respond () =
      match !pending_response with
      | Some reqd ->
        Request_descriptor.respond_with_string reqd (Response.create `OK) "late"
      | None ->
        Miou_unix.sleep 0.001;
        respond ()
    in
    respond ();
    let response = "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nlate" in
    Alcotest.(check string)
      "response"
      response
      (take socket (String.length response));
    settle ();
    advance (0.25 -. step);
    settle ();
    Alcotest.(check bool)
      "open 1/64 s before body_timeout"
      false
      (readable socket);
    advance step;
    Alcotest.(check bool) "closed at body_timeout" true (at_end_of_input socket);
    advance_until_done
      advance
      (Option.value idle_timeout ~default:linger_without_idle_timeout);
    Miou_unix.close socket);
  Alcotest.(check bool) "request body failed" true !pending_body_failed

let test_respond_while_body_read_pending () = respond_while_body_read_pending ()

let test_respond_while_body_read_pending_idle_timeout () =
  respond_while_body_read_pending ~idle_timeout:0.25 ()

let test_body_timeout_after_streamed_response () =
  pending_response := None;
  pending_body_failed := false;
  let clock, advance = manual_clock () in
  with_server ~clock ~body_timeout:0.25 (fun addr ->
    let socket = connect addr in
    send
      socket
      ("POST /respond-later HTTP/1.1\r\n\
        host: localhost\r\n\
        content-length: 100\r\n\
        \r\n"
      ^ String.make 10 'x');
    let rec pending () =
      match !pending_response with
      | Some reqd -> reqd
      | None ->
        Miou_unix.sleep 0.001;
        pending ()
    in
    let response_body =
      Request_descriptor.respond_with_streaming
        (pending ())
        (Response.create
           ~headers:(Headers.of_list [ "content-length", "4" ])
           `OK)
    in
    Body.Writer.write_string response_body "la";
    Body.Writer.flush response_body ignore;
    let head = "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nla" in
    Alcotest.(check string) "first part" head (take socket (String.length head));
    Body.Writer.write_string response_body "te";
    Body.Writer.close response_body;
    Alcotest.(check string) "rest" "te" (take socket 2);
    settle ();
    advance (0.25 -. step);
    settle ();
    Alcotest.(check bool)
      "open 1/64 s before body_timeout"
      false
      (readable socket);
    advance step;
    Alcotest.(check bool) "closed at body_timeout" true (at_end_of_input socket);
    advance_until_done advance linger_without_idle_timeout;
    Miou_unix.close socket);
  Alcotest.(check bool) "request body failed" true !pending_body_failed

let respond_when_pending () =
  let rec respond () =
    match !pending_response with
    | Some reqd ->
      pending_response := None;
      Miou_unix.sleep 0.001;
      Request_descriptor.respond_with_string reqd (Response.create `OK) "late"
    | None ->
      Miou_unix.sleep 0.001;
      respond ()
  in
  respond ()

let body_on_error_raises ?idle_timeout () =
  pending_response := None;
  with_server ?idle_timeout ~body_timeout:0.3 (fun addr ->
    let socket = connect addr in
    send socket (unread_body_request "/respond-later-raise");
    respond_when_pending ();
    Alcotest.(check string)
      "response"
      late_response
      (take socket (String.length late_response));
    Alcotest.(check bool) "closed" true (at_end_of_input socket);
    wait_connection_done ();
    Miou_unix.close socket)

let test_body_on_error_raises () = body_on_error_raises ()

let test_body_on_error_raises_idle_timeout () =
  body_on_error_raises ~idle_timeout:0.3 ()

let test_body_read_stop_deadlines_independent () =
  pending_response := None;
  pending_body_failed := false;
  let clock, advance = manual_clock () in
  with_server ~clock ~body_timeout:0.25 (fun addr ->
    let socket = connect addr in
    send
      socket
      "POST /respond-later-then-body HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 6\r\n\
       \r\n\
       abc";
    respond_when_pending ();
    Alcotest.(check string)
      "first response"
      late_response
      (take socket (String.length late_response));
    settle ();
    advance (0.25 -. step);
    settle ();
    send socket "def";
    settle ();
    send socket (unread_body_request "/respond-later");
    respond_when_pending ();
    Alcotest.(check string)
      "second response"
      late_response
      (take socket (String.length late_response));
    settle ();
    advance (0.25 -. step);
    settle ();
    Alcotest.(check bool)
      "open 1/64 s before body_timeout"
      false
      (readable socket);
    Alcotest.(check bool) "no body failed yet" false !pending_body_failed;
    advance step;
    Alcotest.(check bool) "closed at body_timeout" true (at_end_of_input socket);
    advance_until_done advance linger_without_idle_timeout;
    Miou_unix.close socket);
  Alcotest.(check bool) "second body failed" true !pending_body_failed

let test_no_timeout_configured () =
  with_server (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    Alcotest.(check string)
      "first response"
      hello_response
      (take socket (String.length hello_response));
    Miou_unix.sleep 0.3;
    send socket get_hello;
    Alcotest.(check string)
      "second response"
      hello_response
      (take socket (String.length hello_response));
    Miou_unix.close socket;
    wait_connection_done ())

let test_timeout_check_timing () =
  let raises f =
    match f () with () -> false | exception Invalid_argument _ -> true
  in
  Miou_unix.run ~domains:0 (fun () ->
    let socket = Miou_unix.tcpv4 () in
    let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, 0) in
    let bound =
      Ache_miou.Server.create_connection_handler
        ~date:false
        ~idle_timeout:(Some (-1.))
        ~request_handler
        ~error_handler
    in
    Alcotest.(check bool)
      "bound: raises on a socket"
      true
      (raises (fun () -> bound socket addr));
    Alcotest.(check bool)
      "zero head_timeout raises"
      true
      (raises (fun () ->
         Ache_miou.Server.create_connection_handler
           ~date:false
           ~head_timeout:(Some 0.)
           ~request_handler
           ~error_handler
           socket
           addr));
    let take (h : Miou_unix.file_descr -> Unix.sockaddr -> unit) = h in
    let inline = ref None in
    Alcotest.(check bool)
      "inline: no raise when passed"
      false
      (raises (fun () ->
         inline :=
           Some
             (take
                (Ache_miou.Server.create_connection_handler
                   ~date:false
                   ~idle_timeout:(Some (-1.))
                   ~request_handler
                   ~error_handler))));
    Alcotest.(check bool)
      "inline: raises on a socket"
      true
      (raises (fun () -> Option.get !inline socket addr));
    Alcotest.(check bool)
      "every optional argument given: raises at once"
      true
      (raises (fun () ->
         ignore
           (Ache_miou.Server.create_connection_handler
              ~date:false
              ~config:Ache.Config.default
              ~clock:Ache_miou.Clock.monotonic
              ~idle_timeout:(Some (-1.))
              ~head_timeout:(Some 1.)
              ~body_timeout:(Some 1.)
              ~write_timeout:(Some 1.)
              ~close_timeout:(Some 1.)
              ~stop:(Miou.Computation.create ())
              ~grace:1.
              ~request_handler
              ~error_handler
            : _ -> _ -> unit)));
    List.iter
      (fun (name, f) -> Alcotest.(check bool) name true (raises f))
      [ ( "zero body_timeout raises"
        , fun () ->
            Ache_miou.Server.create_connection_handler
              ~date:false
              ~body_timeout:(Some 0.)
              ~request_handler
              ~error_handler
              socket
              addr )
      ; ( "negative write_timeout raises"
        , fun () ->
            Ache_miou.Server.create_connection_handler
              ~date:false
              ~write_timeout:(Some (-1.))
              ~request_handler
              ~error_handler
              socket
              addr )
      ; ( "zero close_timeout raises"
        , fun () ->
            Ache_miou.Server.create_connection_handler
              ~date:false
              ~close_timeout:(Some 0.)
              ~request_handler
              ~error_handler
              socket
              addr )
      ];
    Alcotest.(check bool)
      "zero grace raises"
      true
      (raises (fun () ->
         Ache_miou.Server.create_connection_handler
           ~date:false
           ~grace:0.
           ~request_handler
           ~error_handler
           socket
           addr));
    Miou_unix.close socket)

let test_pipelined_head_deadline () =
  let clock, advance = manual_clock () in
  with_server ~clock ~head_timeout:0.5 (fun addr ->
    let socket = connect addr in
    send socket "GET /a HTTP/1.1\r\n";
    settle ();
    advance 0.375;
    send socket "host: x\r\n\r\nGET /b HTTP/1.1\r\n";
    let first = "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\n/a" in
    Alcotest.(check string)
      "first response"
      first
      (take socket (String.length first));
    settle ();
    advance 0.125;
    settle ();
    Alcotest.(check bool)
      "open at 0.5, the first head's deadline"
      false
      (readable socket);
    advance 0.25;
    settle ();
    Alcotest.(check bool) "open at 0.75" false (readable socket);
    advance 0.125;
    settle ();
    Alcotest.(check bool)
      "answered at 0.875, 0.5 s after the second head's first byte"
      true
      (readable socket);
    Alcotest.(check string)
      "second response"
      "HTTP/1.1 408 Request Timeout"
      (status_line (read_all socket));
    Miou_unix.close socket;
    wait_connection_done ())

let test_head_timeout_then_data () =
  let first = "GET /hello HTTP/1.1\r\nHo"
  and late = "st: localhost\r\n\r\nGET /hello HTTP/1.1\r\n\r\n" in
  with_server ~head_timeout:0.1 (fun addr ->
    let socket = connect addr in
    send socket first;
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 408 Request Timeout"
      (read_head socket);
    send socket late;
    shutdown_send socket;
    Alcotest.(check bool) "nothing more" true (at_end_of_input socket);
    wait_connection_done ();
    Miou_unix.close socket);
  Alcotest.(check int) "no request handled" 0 !requests_seen;
  Alcotest.(check int) "one error" 1 (List.length !server_errors)

let test_idle_timeout_then_request () =
  with_server ~idle_timeout:0.1 (fun addr ->
    let socket = connect addr in
    let deadline = Unix.gettimeofday () +. 5.0 in
    let rec wait_closed () =
      if !connections_done > !connections_taken
      then incr connections_taken
      else if Unix.gettimeofday () > deadline
      then Alcotest.fail "the server did not close the connection on idle"
      else (
        Miou_unix.sleep 0.001;
        wait_closed ())
    in
    wait_closed ();
    (* The idle close does not linger (decision 0023): the request may meet a
       closed socket. *)
    (try
       send socket get_hello;
       shutdown_send socket
     with
    | Unix.Unix_error ((EPIPE | ECONNRESET | ENOTCONN), _, _) -> ());
    Alcotest.(check string) "no response" "" (read_all socket);
    Miou_unix.close socket);
  Alcotest.(check int) "no request handled" 0 !requests_seen;
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_client_shutdown_with_pending_read ~raise_error () =
  let errors = ref [] in
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 5.0 (fun () ->
      let client_end, server_end =
        Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
      in
      let client_end = Miou_unix.of_file_descr client_end
      and server_end = Miou_unix.of_file_descr server_end in
      let client = Ache_miou.Client.create_connection client_end in
      let request_body =
        Ache_miou.Client.request
          client
          (Request.create
             ~headers:(Headers.of_list [ "host", "localhost" ])
             `GET
             "/")
          ~error_handler:(fun error ->
            errors := error :: !errors;
            if raise_error then raise Exit)
          ~response_handler:(fun _ _ -> Alcotest.fail "unexpected response")
      in
      Body.Writer.close request_body;
      let (_ : string) = read_head server_end in
      send server_end "HTTP/1.1 200 OK\r\ncontent-le";
      Miou_unix.sleep 0.05;
      if raise_error
      then
        Alcotest.check_raises "handler exception" Exit (fun () ->
          Ache_miou.Client.shutdown client)
      else Ache_miou.Client.shutdown client;
      Alcotest.(check bool)
        "peer sees the end of input"
        true
        (at_end_of_input server_end);
      Miou_unix.close client_end;
      Miou_unix.close server_end));
  Alcotest.(check int) "one error" 1 (List.length !errors)

let test_client_failed_upload_flush () =
  Failing_io.fail_read := false;
  Failing_io.fail_write := false;
  let pending = ref false in
  let results = ref [] in
  Fun.protect ~finally:(fun () -> Failing_io.before_write := ignore)
  @@ fun () ->
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 5.0 (fun () ->
      let socket, server = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
      let socket = Miou_unix.of_file_descr socket
      and server = Miou_unix.of_file_descr server in
      let client = Failing_runtime.Client.create_connection socket in
      let writing = Miou.Computation.create () in
      let received = Miou.Computation.create () in
      let body =
        Failing_runtime.Client.request
          client
          ~flush_headers_immediately:true
          upload_request
          ~error_handler:ignore
          ~response_handler:(fun _ _ -> resolve received ())
      in
      let (_ : string) = read_head server in
      (Failing_io.before_write :=
         fun () ->
           resolve writing ();
           await received;
           pending := !results = [];
           failwith "write failed");
      Body.Writer.write_string body "abc";
      Body.Writer.flush body (fun r -> results := r :: !results);
      await writing;
      send server partial_413;
      Alcotest.(check bool) "peer sees EOF" true (at_end_of_input server);
      Failing_runtime.Client.shutdown client;
      Miou_unix.close socket;
      Miou_unix.close server));
  Alcotest.(check bool) "write still outstanding" true !pending;
  Alcotest.(check bool) "flush closed once" true (!results = [ `Closed ])

let test_upgrade_with_read_pending () =
  with_server (fun addr ->
    let socket = connect addr in
    send
      socket
      "GET /upgrade-later HTTP/1.1\r\n\
       host: localhost\r\n\
       connection: upgrade\r\n\
       upgrade: echo\r\n\
       \r\n";
    Miou_unix.sleep 0.05;
    send socket "ping";
    Miou_unix.sleep 0.05;
    Request_descriptor.respond_with_upgrade
      (Option.get !pending_upgrade)
      (Headers.of_list [ "connection", "upgrade"; "upgrade", "echo" ])
      (echo_server ());
    let expected =
      "HTTP/1.1 101 Switching Protocols\r\n\
       connection: upgrade\r\n\
       upgrade: echo\r\n\
       \r\n\
       ping"
    in
    Alcotest.(check string)
      "101 then the bytes sent before it"
      expected
      (take socket (String.length expected));
    shutdown_send socket;
    wait_connection_done ();
    Miou_unix.close socket)

let test_client_shutdown_with_blocked_write () =
  Miou_unix.run ~domains:0 (fun () ->
    with_timeout 5.0 (fun () ->
      let client_end, server_end =
        Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0
      in
      let client_end = Miou_unix.of_file_descr client_end
      and server_end = Miou_unix.of_file_descr server_end in
      let client = Ache_miou.Client.create_connection client_end in
      let size = 4 * 1024 * 1024 in
      let request_body =
        Ache_miou.Client.request
          client
          (Request.create
             ~headers:
               (Headers.of_list
                  [ "host", "localhost"; "content-length", string_of_int size ])
             `POST
             "/")
          ~error_handler:ignore
          ~response_handler:(fun _ _ -> Alcotest.fail "unexpected response")
      in
      Body.Writer.write_string request_body (String.make size 'a');
      Body.Writer.flush request_body ignore;
      Miou_unix.sleep 0.1;
      let from = Unix.gettimeofday () in
      Ache_miou.Client.shutdown client;
      check_elapsed "Client.shutdown" ~from ~min:0. ~max:1.;
      Alcotest.(check bool) "closed" true (Ache_miou.Client.is_closed client);
      Miou_unix.close client_end;
      Miou_unix.close server_end))

let domain_handler (_ : Unix.sockaddr) reqd =
  let body =
    Printf.sprintf
      "%d %d"
      (Stdlib.Domain.self () :> int)
      (Gc.get ()).minor_heap_size
  in
  Request_descriptor.respond_with_string
    reqd
    (Response.create
       ~headers:
         (Headers.of_list
            [ "content-length", string_of_int (String.length body) ])
       `OK)
    body

let test_server_run_domains
      ~domains
      ?caller_minor_heap
      ?minor_heap_words
      ~minor_heap_size
      ()
  =
  Fun.protect ~finally:(fun () ->
    Gc.set { (Gc.get ()) with minor_heap_size = default_minor_heap_size })
  @@ fun () ->
  Option.iter
    (fun n -> Gc.set { (Gc.get ()) with minor_heap_size = n })
    caller_minor_heap;
  server_errors := [];
  Miou_unix.run
    ~domains:(Int.max 1 (domains - 1))
    (fun () ->
       let listening = Miou.Computation.create () in
       let server =
         Miou.async (fun () ->
           Ache_miou.Server.run
             ~date:false
             ~domains
             ?minor_heap_words
             ~on_listen:(resolve listening)
             ~on_error:raise
             ~request_handler:domain_handler
             ~error_handler
             (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
       in
       Fun.protect
         ~finally:(fun () -> Miou.cancel server)
         (fun () ->
            with_timeout 10.0 (fun () ->
              let addr = await listening in
              let seen = Hashtbl.create 2 in
              let get () =
                let socket = connect addr in
                Fun.protect
                  ~finally:(fun () -> Miou_unix.close socket)
                  (fun () ->
                     send socket get_close;
                     read_all socket)
              in
              let batch () =
                List.iter
                  (fun response ->
                     check_domain_response
                       ~minor_heap_size
                       seen
                       (Result.get_ok response))
                  (Miou.await_all (List.init 16 (fun _ -> Miou.async get)))
              in
              batch ();
              if kernel_spreads_connections
              then (
                while Hashtbl.length seen < domains do
                  batch ()
                done;
                Alcotest.(check int)
                  "domains that served"
                  domains
                  (Hashtbl.length seen)))))

let test_server_run_minor_heap_bounds () =
  let max = 1 lsl 28 in
  List.iter
    (fun minor_heap_words ->
       Alcotest.check_raises
         (string_of_int minor_heap_words)
         (Invalid_argument
            (Printf.sprintf
               "Ache_miou.Server.run: minor_heap_words must be between 1 and %d"
               max))
         (fun () ->
            Miou_unix.run ~domains:0 (fun () ->
              Ache_miou.Server.run
                ~minor_heap_words
                ~on_listen:(fun _ -> failwith "listened")
                ~on_error:raise
                ~request_handler:domain_handler
                ~error_handler
                (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))))
    [ 0; max + 1; max_int ]

let test_server_run_tcp_nodelay ?tcp_nodelay expected () =
  server_errors := [];
  Miou_unix.run ~domains:0 (fun () ->
    let listening = Miou.Computation.create () in
    let request_handler client reqd =
      let client_port =
        match client with
        | Unix.ADDR_INET (_, port) -> port
        | ADDR_UNIX _ -> assert false
      in
      let body =
        let server_port =
          match await listening with
          | Unix.ADDR_INET (_, port) -> port
          | ADDR_UNIX _ -> assert false
        in
        string_of_bool (accepted_socket_nodelay ~server_port ~client_port)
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
    let server =
      Miou.async (fun () ->
        Ache_miou.Server.run
          ~date:false
          ~domains:1
          ?tcp_nodelay
          ~on_listen:(resolve listening)
          ~on_error:raise
          ~request_handler
          ~error_handler
          (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
    in
    Fun.protect
      ~finally:(fun () -> Miou.cancel server)
      (fun () ->
         with_timeout 10.0 (fun () ->
           let socket = connect (await listening) in
           Fun.protect
             ~finally:(fun () -> Miou_unix.close socket)
             (fun () ->
                send socket get_close;
                Alcotest.(check string)
                  "response"
                  (nodelay_response expected)
                  (read_all socket)))))

let test_server_run_clock () =
  server_errors := [];
  Miou_unix.run ~domains:0 (fun () ->
    let clock, advance = manual_clock () in
    (* With the idle timeout off, the server's first sleep on [clock] is for the
       head deadline, set when it has read the first bytes. *)
    let armed = ref false in
    let clock =
      { clock with
        Ache_miou.Clock.sleep =
          (fun seconds ->
            armed := true;
            clock.sleep seconds)
      }
    in
    let rec wait_armed until =
      if not !armed
      then
        if Unix.gettimeofday () > until
        then Alcotest.fail "no deadline on the clock after 5 s"
        else (
          Miou_unix.sleep 0.001;
          wait_armed until)
    in
    let listening = Miou.Computation.create () in
    let server =
      Miou.async (fun () ->
        Ache_miou.Server.run
          ~clock
          ~idle_timeout:None
          ~head_timeout:(Some 30.)
          ~date:false
          ~domains:1
          ~on_listen:(resolve listening)
          ~on_error:raise
          ~request_handler
          ~error_handler
          (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
    in
    Fun.protect
      ~finally:(fun () -> Miou.cancel server)
      (fun () ->
         with_timeout 10.0 (fun () ->
           let socket = connect (await listening) in
           Fun.protect
             ~finally:(fun () -> Miou_unix.close socket)
             (fun () ->
                send socket "GET /hello HTTP/1.1\r\nHo";
                wait_armed (Unix.gettimeofday () +. 5.);
                settle ();
                Alcotest.(check bool) "open before" false (readable socket);
                advance 30.;
                settle ();
                Alcotest.(check bool)
                  "answered at the head timeout of the clock"
                  true
                  (readable socket);
                Alcotest.(check string)
                  "status line"
                  "HTTP/1.1 408 Request Timeout"
                  (status_line (read_all socket))))))

let sigpipe_server_env = "ACHE_MIOU_TEST_SIGPIPE_SERVER"

let sigpipe_server () =
  Sys.set_signal Sys.sigpipe Sys.Signal_default;
  match
    on_socketpair (fun client ->
      send client "GET /hello HTTP/1.1\r\nhost: x\r\n\r\n";
      Unix.shutdown (Miou_unix.to_file_descr client) Unix.SHUTDOWN_ALL)
  with
  | Ok () -> ()
  | Error exn -> raise exn

let rec wait_child pid =
  match Unix.waitpid [] pid with
  | _, status -> status
  | exception Unix.Unix_error (Unix.EINTR, _, _) -> wait_child pid

let test_write_to_closed_peer_without_sigpipe_handler () =
  let child =
    Unix.create_process_env
      Sys.executable_name
      [| Sys.executable_name |]
      (Array.append (Unix.environment ()) [| sigpipe_server_env ^ "=1" |])
      Unix.stdin
      Unix.stdout
      Unix.stderr
  in
  match wait_child child with
  | WEXITED 0 -> ()
  | WSIGNALED n when n = Sys.sigpipe -> Alcotest.fail "killed by SIGPIPE"
  | WEXITED n -> Alcotest.failf "exit %d" n
  | WSIGNALED n | WSTOPPED n -> Alcotest.failf "signal %d" n

let test_server_run_keeps_sigpipe () =
  let previous = Sys.signal Sys.sigpipe Sys.Signal_default in
  Fun.protect
    ~finally:(fun () -> Sys.set_signal Sys.sigpipe previous)
    (fun () ->
       let seen = ref None in
       let on_listen (_ : Unix.sockaddr) =
         seen := Some (Sys.signal Sys.sigpipe Sys.Signal_default)
       in
       Miou_unix.run ~domains:0 (fun () ->
         let stop = Miou.Computation.create () in
         assert (Miou.Computation.try_return stop ());
         Ache_miou.Server.run
           ~domains:1
           ~stop
           ~on_listen
           ~on_error:ignore
           ~request_handler
           ~error_handler
           (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)));
       Alcotest.(check bool)
         "SIGPIPE is still at its default"
         true
         (!seen = Some Sys.Signal_default))

let accept_error_server_env = "ACHE_MIOU_TEST_ACCEPT_ERROR_SERVER"

let accept_error_server () =
  let seen = ref false in
  Miou_unix.run ~domains:0 (fun () ->
    Ache_miou.Server.run
      ~date:false
      ~domains:1
      ~on_listen:(function
        | ADDR_INET (_, port) -> Printf.printf "listening %d\n%!" port
        | ADDR_UNIX _ -> assert false)
      ~on_error:(function
        | Unix.Unix_error ((EMFILE | ENFILE), "accept", _) -> seen := true
        | exn -> raise exn)
      ~request_handler:(fun _ reqd ->
        Request_descriptor.respond_with_string
          reqd
          (Response.create
             ~headers:(Headers.of_list [ "content-length", "1" ])
             `OK)
          (if !seen then "1" else "0"))
      ~error_handler
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))

let test_server_run_accept_error () =
  let out_r, out_w = Unix.pipe ~cloexec:true () in
  let err_r, err_w = Unix.pipe ~cloexec:true () in
  let child =
    Unix.create_process_env
      "/bin/sh"
      [| "/bin/sh"; "-c"; "ulimit -n 64 && exec \"$0\""; Sys.executable_name |]
      (Array.append (Unix.environment ()) [| accept_error_server_env ^ "=1" |])
      Unix.stdin
      out_w
      err_w
  in
  Unix.close out_w;
  Unix.close err_w;
  let errors = Unix.in_channel_of_descr err_r in
  let step = ref "read the listening line" in
  let kill () =
    Unix.kill child Sys.sigkill;
    wait_child child
  in
  let rec exited polls =
    match Unix.waitpid [ WNOHANG ] child with
    | 0, _ when polls > 0 ->
      Unix.sleepf 0.01;
      exited (polls - 1)
    | 0, _ -> None
    | _, status -> Some status
  in
  Fun.protect
    ~finally:(fun () ->
      Unix.close out_r;
      close_in errors)
    (fun () ->
       match
         Miou_unix.run ~domains:0 (fun () ->
           with_timeout 20.0 (fun () ->
             let output = Miou_unix.of_file_descr out_r in
             let rec line acc =
               let byte = Bytes.create 1 in
               match Miou_unix.read output byte with
               | 0 -> raise End_of_file
               | _ when Bytes.get byte 0 = '\n' -> acc
               | _ -> line (acc ^ Bytes.to_string byte)
             in
             let port = Scanf.sscanf (line "") "listening %d" Fun.id in
             let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, port) in
             let response body =
               keep_alive
                 ~idle_timeout:60.
                 ("HTTP/1.1 200 OK\r\ncontent-length: 1\r\n\r\n" ^ body)
             in
             let get socket =
               send socket get_hello;
               take socket (String.length (response "0"))
             in
             step := "first request";
             let first = connect addr in
             Alcotest.(check string) "before" (response "0") (get first);
             step := "flood";
             let held = List.init 100 (fun _ -> connect addr) in
             Miou_unix.sleep 1.0;
             step := "second request on the live connection";
             Alcotest.(check string)
               "a live connection is served after EMFILE"
               (response "1")
               (get first);
             List.iter Miou_unix.close held;
             step := "new connection";
             let fresh = connect addr in
             Alcotest.(check string)
               "accepts again when descriptors are free"
               (response "1")
               (get fresh);
             Miou_unix.close fresh;
             Miou_unix.close first))
       with
       | () -> ignore (kill () : Unix.process_status)
       | exception exn ->
         let bt = Printexc.get_raw_backtrace () in
         let status =
           match exited 100 with
           | Some (WEXITED n) -> Printf.sprintf "exited %d" n
           | Some (WSIGNALED n) -> Printf.sprintf "killed by signal %d" n
           | Some (WSTOPPED n) -> Printf.sprintf "stopped by signal %d" n
           | None ->
             ignore (kill () : Unix.process_status);
             "still running"
         in
         Printf.eprintf
           "failed at %s; child %s; child stderr:\n%s%!"
           !step
           status
           (In_channel.input_all errors);
         Printexc.raise_with_backtrace exn bt)

let domain_start_error_server_env = "ACHE_MIOU_TEST_DOMAIN_START_ERROR_SERVER"

let domain_start_error_server () =
  let rec fill_descriptors fds =
    match Unix.openfile "/dev/null" [ O_RDONLY; O_CLOEXEC ] 0 with
    | fd -> fill_descriptors (fd :: fds)
    | exception Unix.Unix_error (EMFILE, _, _) -> fds
  in
  Miou_unix.run ~domains:1 (fun () ->
    (match fill_descriptors [] with fd :: _ -> Unix.close fd | [] -> ());
    match
      Ache_miou.Server.run
        ~domains:2
        ~on_listen:(fun _ -> print_endline "on_listen")
        ~on_error:raise
        ~request_handler:(fun _ _ -> assert false)
        ~error_handler:(fun _ ?request:_ _ _ -> assert false)
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    with
    | () -> print_endline "returned"
    | exception Unix.Unix_error (EMFILE, _, _) -> print_endline "raised EMFILE"
    | exception exn -> Printf.printf "raised %s\n" (Printexc.to_string exn))

let test_server_run_domain_start_error () =
  let out_r, out_w = Unix.pipe ~cloexec:true () in
  let child =
    Unix.create_process_env
      "/bin/sh"
      [| "/bin/sh"; "-c"; "ulimit -n 64 && exec \"$0\""; Sys.executable_name |]
      (Array.append
         (Unix.environment ())
         [| domain_start_error_server_env ^ "=1" |])
      Unix.stdin
      out_w
      Unix.stderr
  in
  Unix.close out_w;
  let output = Unix.in_channel_of_descr out_r in
  let lines = In_channel.input_all output in
  close_in output;
  ignore (wait_child child : Unix.process_status);
  Alcotest.(check string) "output" "raised EMFILE\n" lines

let test_server_run_accepts_nothing_before_on_listen () =
  let get =
    "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
  in
  Miou_unix.run ~domains:1 (fun () ->
    with_timeout 10.0 (fun () ->
      let clients = ref []
      and answered_early = ref (-1) in
      let listening = Miou.Computation.create ()
      and stop = Miou.Computation.create () in
      let on_listen = function
        | Unix.ADDR_INET (_, port) ->
          clients :=
            List.init 20 (fun _ ->
              let fd = Unix.socket ~cloexec:true PF_INET SOCK_STREAM 0 in
              Unix.connect fd (ADDR_INET (Unix.inet_addr_loopback, port));
              ignore (Unix.write_substring fd get 0 (String.length get) : int);
              fd);
          let answered, _, _ = Unix.select !clients [] [] 0.5 in
          answered_early := List.length answered;
          resolve listening ()
        | ADDR_UNIX _ -> assert false
      in
      let server =
        Miou.async (fun () ->
          Ache_miou.Server.run
            ~date:false
            ~domains:2
            ~stop
            ~on_listen
            ~on_error:raise
            ~request_handler
            ~error_handler
            (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
      in
      await listening;
      Alcotest.(check int)
        "responses before on_listen returned"
        0
        !answered_early;
      List.iter
        (fun fd ->
           let socket = Miou_unix.of_file_descr fd in
           Alcotest.(check string)
             "response"
             hello_response_close
             (read_all socket);
           Miou_unix.close socket)
        !clients;
      resolve stop ();
      Miou.await_exn server))

let test_server_run_on_listen_raises domains () =
  List.iter
    (fun on_listen_exn ->
       Miou_unix.run ~domains:1 (fun () ->
         with_timeout 5.0 (fun () ->
           match
             Ache_miou.Server.run
               ~date:false
               ~domains
               ~on_listen:(fun _ -> raise on_listen_exn)
               ~on_error:raise
               ~request_handler
               ~error_handler
               (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
           with
           | () -> Alcotest.fail "run returned"
           | exception exn when exn == on_listen_exn -> ())))
    [ On_listen_failed; Miou.Cancelled ]

let test_server_run_cancelled_after_listen () =
  Miou_unix.run ~domains:0 (fun () ->
    let listening = Miou.Computation.create () in
    let server =
      Miou.async (fun () ->
        Ache_miou.Server.run
          ~date:false
          ~domains:1
          ~on_listen:(resolve listening)
          ~on_error:raise
          ~request_handler
          ~error_handler
          (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
    in
    let addr = await listening in
    Miou.cancel server;
    match connect addr with
    | socket ->
      Miou_unix.close socket;
      Alcotest.fail "the listening socket is still open"
    | exception Unix.Unix_error (ECONNREFUSED, _, _) -> ())

let test_server_run_on_error () =
  let errors = ref [] in
  Miou_unix.run ~domains:0 (fun () ->
    let listening = Miou.Computation.create () in
    let request_handler (_ : Unix.sockaddr) _reqd = failwith "handler failed" in
    let error_handler (_ : Unix.sockaddr) ?request:_ error start_response =
      match error with
      | `Exn _ -> raise Error_handler_failed
      | _ -> Body.Writer.close (start_response Headers.empty)
    in
    let server =
      Miou.async (fun () ->
        Ache_miou.Server.run
          ~date:false
          ~domains:1
          ~on_listen:(resolve listening)
          ~on_error:(fun exn -> errors := exn :: !errors)
          ~request_handler
          ~error_handler
          (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
    in
    Fun.protect
      ~finally:(fun () -> Miou.cancel server)
      (fun () ->
         with_timeout 10.0 (fun () ->
           let addr = await listening in
           let reset = connect addr in
           send reset "GET /hello HTTP/1.1\r\nHo";
           Unix.setsockopt_optint
             (Miou_unix.to_file_descr reset)
             Unix.SO_LINGER
             (Some 0);
           Miou_unix.close reset;
           let socket = connect addr in
           send socket get_hello;
           Alcotest.(check string) "no response" "" (read_all socket);
           Miou_unix.close socket;
           let from = Unix.gettimeofday () in
           while !errors = [] && Unix.gettimeofday () -. from < 3. do
             Miou_unix.sleep 0.01
           done;
           Miou_unix.sleep 0.3)));
  match !errors with
  | [ Error_handler_failed ] -> ()
  | errors ->
    Alcotest.failf
      "on_error got [%s], expected [Error_handler_failed]"
      (String.concat "; " (List.map Printexc.to_string errors))

let stray_outcome client =
  let result = Miou.Computation.create () in
  let finish r = ignore (Miou.Computation.try_return result r : bool) in
  let writer =
    Ache_miou.Client.request
      client
      (Ache.Request.create
         ~headers:(Ache.Headers.of_list [ "host", "localhost" ])
         `GET
         "/")
      ~error_handler:(function
        | `Connection_closed -> finish "Connection_closed"
        | `Malformed_response _ -> finish "Malformed_response"
        | `Invalid_response_body_length _ ->
          finish "Invalid_response_body_length"
        | `Exn exn -> finish (Printexc.to_string exn))
      ~response_handler:(fun response reader ->
        let body = Stdlib.Buffer.create 16 in
        let rec loop () =
          Ache.Body.Reader.schedule_read
            reader
            ~on_error:(fun () -> finish "body error")
            ~on_eof:(fun () ->
              finish
                (Printf.sprintf
                   "%d %s"
                   (Ache.Status.to_code response.status)
                   (Stdlib.Buffer.contents body)))
            ~on_read:(fun bs ~off ~len ->
              Stdlib.Buffer.add_string
                body
                (Ache.Bigstring.substring bs ~off ~len);
              loop ())
        in
        loop ())
  in
  Ache.Body.Writer.close writer;
  match Miou.Computation.await result with
  | Ok outcome -> outcome
  | Error (exn, bt) -> Printexc.raise_with_backtrace exn bt

let test_stray_bytes_on_idle_connection () =
  let port, server = stray_server (List.map snd stray_cases) in
  List.iter
    (fun (name, _) ->
       Miou_unix.run ~domains:0 (fun () ->
         let socket = Miou_unix.tcpv4 () in
         Miou_unix.connect
           socket
           (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
         let client = Ache_miou.Client.create_connection socket in
         Alcotest.(check string)
           (name ^ ": first")
           "200 ok"
           (stray_outcome client);
         (* The stray bytes arrive while this domain does not run the read
            loop. *)
         Unix.sleepf 0.2;
         Alcotest.(check string)
           (name ^ ": second")
           "Connection_closed"
           (stray_outcome client);
         Ache_miou.Client.shutdown client;
         Miou_unix.close socket);
       ())
    stray_cases;
  Alcotest.(check (list string))
    "second requests not sent"
    (List.map (fun _ -> "") stray_cases)
    (Domain.join server)

let get_target target =
  Printf.sprintf "GET %s HTTP/1.1\r\nhost: localhost\r\n\r\n" target

let slow_response_close =
  "HTTP/1.1 200 OK\r\ncontent-length: 4\r\nconnection: close\r\n\r\nslow"

let send_ignoring_reset socket s =
  try send socket s with Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> ()

let test_stop_finishes_request () =
  let stop = Miou.Computation.create () in
  let clock, _ = manual_clock () in
  with_server ~clock ~stop ~grace:2.0 (fun addr ->
    let socket = connect addr in
    let from = Unix.gettimeofday () in
    send socket (get_target "/slow");
    let deadline = from +. 5.0 in
    let rec wait_handler () =
      if !requests_seen = 0
      then
        if Unix.gettimeofday () > deadline
        then Alcotest.fail "the request handler did not start"
        else (
          Miou_unix.sleep 0.001;
          wait_handler ())
    in
    wait_handler ();
    resolve stop ();
    let output =
      match
        Miou.await_first
          [ Miou.async (fun () -> read_all socket)
          ; Miou.async (fun () ->
              Miou_unix.sleep 5.0;
              Alcotest.fail "the server did not end the connection after stop")
          ]
      with
      | Ok output -> output
      | Error exn -> raise exn
    in
    Alcotest.(check string)
      "response with connection: close, then end of input"
      slow_response_close
      output;
    check_elapsed "response" ~from ~min:0.4 ~max:Float.infinity;
    shutdown_send socket;
    let deadline = Unix.gettimeofday () +. 5.0 in
    let rec wait_done () =
      if !connections_done > !connections_taken
      then incr connections_taken
      else if Unix.gettimeofday () > deadline
      then Alcotest.fail "the connection did not end after the client's EOF"
      else (
        Miou_unix.sleep 0.001;
        wait_done ())
    in
    wait_done ();
    Miou_unix.close socket)

let stop_closes_idle_connection ?idle_timeout () =
  let stop = Miou.Computation.create () in
  let clock, _ = manual_clock () in
  with_server ~clock ?idle_timeout ~stop (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    let hello_response = keep_alive ?idle_timeout hello_response in
    Alcotest.(check string)
      "response"
      hello_response
      (take socket (String.length hello_response));
    resolve stop ();
    Alcotest.(check string) "end of input" "" (read_all socket);
    wait_connection_done ();
    Miou_unix.close socket)

let test_stop_idle_connection () = stop_closes_idle_connection ()

let test_stop_idle_connection_idle_timeout () =
  stop_closes_idle_connection ~idle_timeout:5.0 ()

let test_stop_grace_cancels_request () =
  let stop = Miou.Computation.create () in
  with_server ~stop ~grace:0.3 (fun addr ->
    let socket = connect addr in
    send socket (get_target "/stuck");
    Miou_unix.sleep 0.1;
    let from = Unix.gettimeofday () in
    resolve stop ();
    Alcotest.(check string) "no response" "" (read_all socket);
    wait_connection_done ();
    check_elapsed "cancelled after grace" ~from ~min:0.25 ~max:1.0;
    Miou_unix.close socket)

let test_stop_before_connection () =
  let stop = Miou.Computation.create () in
  resolve stop ();
  with_server ~stop (fun addr ->
    let socket = connect addr in
    send_ignoring_reset socket get_hello;
    Alcotest.(check string) "no response" "" (read_all socket);
    wait_connection_done ();
    Alcotest.(check int) "request handler not called" 0 !requests_seen;
    Miou_unix.close socket)

let test_stop_websocket () =
  let stop = Miou.Computation.create () in
  let ended = wait_ws_end () in
  with_server ~stop ~grace:2.0 (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    resolve stop ();
    Alcotest.(check (pair int string))
      "close frame 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    (* A drain closes at once, without waiting for the client's close frame:
       sending one could meet a closed socket and a reset. *)
    shutdown_send socket;
    Alcotest.(check string) "then end of input" "" (read_all socket);
    Alcotest.(check (result string reject))
      "session"
      (Ok "receive None")
      (await ended);
    wait_connection_done ();
    Miou_unix.close socket)

let test_stop_websocket_silent_client () =
  let stop = Miou.Computation.create () in
  with_server ~stop (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    let from = Unix.gettimeofday () in
    resolve stop ();
    Alcotest.(check (pair int string))
      "close frame 1001"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    Alcotest.(check bool)
      "the connection ends without the client"
      true
      (first_of
         [ (fun () ->
             wait_connection_done ();
             true)
         ; sleep_then 5.0 false
         ]);
    check_elapsed "after the linger limit" ~from ~min:1.5 ~max:4.0;
    Miou_unix.close socket)

let test_stop_grace_cancels_session () =
  let stop = Miou.Computation.create () in
  ws_release := Some (Miou.Computation.create ());
  Fun.protect
    ~finally:(fun () -> ws_release := None)
    (fun () ->
       with_server ~stop ~grace:0.3 (fun addr ->
         let socket = ws_connect addr "/ws-hold" in
         let from = Unix.gettimeofday () in
         resolve stop ();
         Alcotest.(check (pair int string))
           "close frame 1001"
           (0x88, "\x03\xe9")
           (read_ws_frame socket);
         Alcotest.(check string) "then end of input" "" (read_all socket);
         wait_connection_done ();
         check_elapsed "cancelled after grace" ~from ~min:0.25 ~max:1.0;
         Miou_unix.close socket))

let test_server_run_stop () =
  server_errors := [];
  let stop = Miou.Computation.create ()
  and returned = Miou.Computation.create () in
  Miou_unix.run ~domains:1 (fun () ->
    let listening = Miou.Computation.create () in
    let server =
      Miou.async (fun () ->
        resolve
          returned
          (match
             Ache_miou.Server.run
               ~date:false
               ~domains:2
               ~stop
               ~grace:2.0
               ~on_listen:(resolve listening)
               ~on_error:raise
               ~request_handler
               ~error_handler
               (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
           with
          | () -> Ok ()
          | exception exn -> Error exn))
    in
    Fun.protect
      ~finally:(fun () -> Miou.cancel server)
      (fun () ->
         with_timeout 10.0 (fun () ->
           let hello_response = keep_alive ~idle_timeout:60. hello_response in
           let addr = await listening in
           let idle = connect addr in
           send idle get_hello;
           Alcotest.(check string)
             "idle: response"
             hello_response
             (take idle (String.length hello_response));
           let busy = connect addr in
           send busy (get_target "/slow");
           Miou_unix.sleep 0.1;
           let from = Unix.gettimeofday () in
           resolve stop ();
           Alcotest.(check string) "idle: end of input" "" (read_all idle);
           check_elapsed "idle connection closed" ~from ~min:0. ~max:0.3;
           Alcotest.(check string)
             "busy: response with connection: close"
             slow_response_close
             (read_all busy);
           (* With the default timeouts, a closing connection reads until the
              peer closes. *)
           Miou_unix.close idle;
           Miou_unix.close busy;
           Alcotest.(check (result unit reject))
             "run returns"
             (Ok ())
             (await returned);
           check_elapsed "run returned" ~from ~min:0.2 ~max:1.0;
           let socket = Miou_unix.tcpv4 () in
           Fun.protect
             ~finally:(fun () -> Miou_unix.close socket)
             (fun () ->
                match Miou_unix.connect socket addr with
                | () -> Alcotest.fail "a connection was accepted after stop"
                | exception Unix.Unix_error (ECONNREFUSED, _, _) -> ()))))

let count_body_head length =
  Printf.sprintf
    "POST /count-body HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n"
    length

let test_body_trickle_times_out () =
  body_failed := false;
  with_server ~body_timeout:0.3 (fun addr ->
    let socket = connect addr in
    send socket (count_body_head 100);
    let from = Unix.gettimeofday () in
    let sender =
      Miou.async (fun () ->
        try
          for _ = 1 to 20 do
            send socket "x";
            Miou_unix.sleep 0.2
          done
        with
        | Unix.Unix_error ((EPIPE | ECONNRESET), _, _) -> ())
    in
    let output = read_all socket in
    Miou.cancel sender;
    Alcotest.(check string)
      "408"
      "HTTP/1.1 408 Request Timeout"
      (status_line output);
    check_elapsed "timed out" ~from ~min:0.3 ~max:1.5;
    wait_connection_done ();
    Miou_unix.close socket);
  Alcotest.(check bool) "on_error" true !body_failed

let test_body_progress_not_timed_out () =
  body_failed := false;
  let rounds = 6
  and size = 2100 in
  with_server ~body_timeout:0.3 (fun addr ->
    let socket = connect addr in
    send socket (count_body_head (rounds * size));
    for _ = 1 to rounds do
      Miou_unix.sleep 0.2;
      send socket (String.make size 'x')
    done;
    let text = string_of_int (rounds * size) in
    let response =
      Printf.sprintf
        "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n%s"
        (String.length text)
        text
    in
    Alcotest.(check string)
      "whole body"
      response
      (take socket (String.length response));
    Miou_unix.close socket;
    wait_connection_done ());
  Alcotest.(check bool) "no on_error" false !body_failed

let test_write_timeout () =
  let closed = Miou.Computation.create () in
  stream_closed := Some closed;
  Fun.protect
    ~finally:(fun () -> stream_closed := None)
    (fun () ->
       with_server ~write_timeout:0.3 (fun addr ->
         let socket = connect addr in
         send socket (get_target "/stream-forever");
         let from = Unix.gettimeofday () in
         with_timeout 1.5 (fun () -> await closed);
         check_elapsed "flush got `Closed" ~from ~min:0.3 ~max:1.5;
         wait_connection_done ();
         Miou_unix.close socket))

let test_slow_handler_not_timed_out () =
  with_server
    ~idle_timeout:0.3
    ~head_timeout:0.3
    ~body_timeout:0.3
    ~write_timeout:0.3
    (fun addr ->
       let socket = connect addr in
       send socket (get_target "/sleep-1s");
       let response = "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\ndone" in
       Alcotest.(check string)
         "response"
         response
         (take socket (String.length response));
       Miou_unix.close socket;
       wait_connection_done ());
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_websocket_idle_timeout () =
  let ended = wait_ws_end () in
  with_server ~idle_timeout:0.3 (fun addr ->
    let socket = ws_connect addr "/ws-echo" in
    let from = Unix.gettimeofday () in
    Alcotest.(check string)
      "close frame 1001"
      "\x88\x02\x03\xe9"
      (take socket 4);
    check_elapsed "idle" ~from ~min:0.25 ~max:1.0;
    Alcotest.(check string) "then end of input" "" (read_all socket);
    Alcotest.(check (result string reject))
      "session"
      (Ok "receive None")
      (await ended);
    wait_connection_done ();
    Miou_unix.close socket)

let test_websocket_idle_after_backlog () =
  let clock, advance = manual_clock () in
  ws_backlog_sending := false;
  with_server ~clock ~idle_timeout:0.5 (fun addr ->
    let socket = ws_connect addr "/ws-backlog" in
    send socket (ws_frame 0x1 "block");
    let rec until_sending () =
      if not !ws_backlog_sending
      then (
        Miou_unix.sleep 0.01;
        until_sending ())
    in
    until_sending ();
    settle ();
    advance 0.5;
    settle ();
    Alcotest.(check bool)
      "the output is still unwritten past the idle deadline"
      false
      !ws_backlog_written;
    let head = Bytes.make 10 '\x00' in
    Bytes.set head 0 '\x81';
    Bytes.set head 1 '\x7f';
    Bytes.set_int64_be head 2 (Int64.of_int ws_backlog_size);
    Alcotest.(check string)
      "text frame header"
      (Bytes.to_string head)
      (take socket 10);
    Miou_unix.really_read socket (Bytes.create ws_backlog_size);
    settle ();
    advance (0.5 -. step);
    settle ();
    Alcotest.(check bool)
      "open 1/64 s before idle_timeout after the output"
      false
      (readable socket);
    advance (0.5 +. step);
    settle ();
    advance (0.5 -. step);
    settle ();
    Alcotest.(check bool)
      "open 1/64 s before idle_timeout after the next look at the read"
      false
      (readable socket);
    advance step;
    Alcotest.(check (pair int string))
      "close 1001 0.5 after the next look at the read"
      (0x88, "\x03\xe9")
      (read_ws_frame socket);
    Alcotest.(check string) "then end of input" "" (read_all socket);
    advance_until_done advance 0.5;
    Miou_unix.close socket)

let test_idle_timeout_none () =
  with_server
    ~head_timeout:0.1
    ~body_timeout:0.1
    ~write_timeout:0.1
    (fun addr ->
       let socket = connect addr in
       send socket get_hello;
       Alcotest.(check string)
         "first response"
         hello_response
         (take socket (String.length hello_response));
       Miou_unix.sleep 0.4;
       send socket get_hello;
       Alcotest.(check string)
         "second response"
         hello_response
         (take socket (String.length hello_response));
       Miou_unix.close socket;
       wait_connection_done ())

let hello_with_hint hint =
  "HTTP/1.1 200 OK\r\ncontent-length: 11\r\nKeep-Alive: "
  ^ hint
  ^ "\r\n\r\nhello world"

let test_keep_alive_hint () =
  with_server ~idle_timeout:3.5 (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    let expected = hello_with_hint "timeout=3" in
    Alcotest.(check string)
      "hint"
      expected
      (take socket (String.length expected));
    Miou_unix.close socket);
  with_server (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    Alcotest.(check string)
      "no hint without idle_timeout"
      hello_response
      (take socket (String.length hello_response));
    Miou_unix.close socket);
  let config = { Config.default with max_requests_per_connection = Some 3 } in
  with_server ~config ~idle_timeout:3.5 (fun addr ->
    let socket = connect addr in
    send socket (get_hello ^ get_hello ^ get_hello);
    Alcotest.(check string)
      "max counts down, the last response closes"
      (hello_with_hint "timeout=3, max=2"
      ^ hello_with_hint "timeout=3, max=1"
      ^ hello_response_close)
      (read_all socket);
    Miou_unix.close socket)

let test_keep_alive_idle_timer () =
  with_server ~idle_timeout:1. (fun addr ->
    let socket = connect addr in
    send socket get_hello;
    let expected = hello_with_hint "timeout=1" in
    Alcotest.(check string)
      "hint"
      expected
      (take socket (String.length expected));
    let from = Unix.gettimeofday () in
    Alcotest.(check bool) "closed" true (at_end_of_input socket);
    check_elapsed "idle timer is 1 s longer" ~from ~min:1.4 ~max:2.6;
    Miou_unix.close socket)

(* [hint_server listening ~hint] serves the requests of one connection with "ok"
   and [hint] as the Keep-Alive field, and returns how many it served and
   whether any byte came after the last one. *)
let hint_server listening ~hint =
  let socket, _ = Miou_unix.accept listening in
  Fun.protect
    ~finally:(fun () -> Miou_unix.close socket)
    (fun () ->
       let served = ref 0
       and extra = ref false in
       let response =
         "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n"
         ^ (match hint with
           | Some hint -> "Keep-Alive: " ^ hint ^ "\r\n"
           | None -> "")
         ^ "\r\nok"
       in
       let byte = Bytes.create 1 in
       (* [line] holds the bytes of the current line, [pending] whether a byte
          came since the last response. *)
       let rec loop line =
         match Miou_unix.read socket byte with
         | 0 | (exception Unix.Unix_error _) -> ()
         | _ ->
           extra := true;
           (match Bytes.get byte 0 with
           | '\n' when line = "" ->
             incr served;
             extra := false;
             Miou_unix.write socket response;
             loop ""
           | '\n' -> loop ""
           | '\r' -> loop line
           | c -> loop (line ^ String.make 1 c))
       in
       loop "";
       !served, !extra)

let test_client_reuse_deadline () =
  let run ~hint ~closes =
    Miou_unix.run ~domains:0 (fun () ->
      let listening = Miou_unix.tcpv4 () in
      Miou_unix.bind_and_listen
        listening
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
      let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
      let server = Miou.async (fun () -> hint_server listening ~hint) in
      with_timeout 10.0 (fun () ->
        let socket = connect addr in
        let client = Ache_miou.Client.create_connection socket in
        let get () =
          request
            client
            (Request.create
               ~headers:(Headers.of_list [ "host", "localhost" ])
               `GET
               "/")
        in
        Alcotest.(check string) "first" "ok" (snd (get ()));
        Miou_unix.sleep 0.3;
        Alcotest.(check string) "reused" "ok" (snd (get ()));
        Miou_unix.sleep 1.3;
        Alcotest.(check bool)
          "closed after the reuse deadline"
          closes
          (Ache_miou.Client.is_closed client);
        if closes
        then (
          let errors = ref [] in
          let body =
            Ache_miou.Client.request
              client
              (Request.create
                 ~headers:(Headers.of_list [ "host", "localhost" ])
                 `GET
                 "/")
              ~error_handler:(fun error -> errors := error :: !errors)
              ~response_handler:(fun _ _ -> Alcotest.fail "a response")
          in
          Body.Writer.close body;
          Alcotest.(check bool)
            "Connection_closed"
            true
            (match !errors with [ `Connection_closed ] -> true | _ -> false))
        else Alcotest.(check string) "third" "ok" (snd (get ()));
        Ache_miou.Client.shutdown client;
        Miou_unix.close socket);
      let served, extra =
        match Miou.await server with Ok v -> v | Error exn -> raise exn
      in
      Alcotest.(check int) "requests served" (if closes then 2 else 3) served;
      Alcotest.(check bool) "no byte after the last request" false extra;
      Miou_unix.close listening)
  in
  run ~hint:(Some "timeout=3") ~closes:true;
  run ~hint:None ~closes:false

let test_auto_continue_upload () =
  Miou_unix.run ~domains:0 (fun () ->
    let server, client = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    let server = Miou_unix.of_file_descr server
    and client = Miou_unix.of_file_descr client in
    let handler =
      Miou.async (fun () ->
        Ache_miou.Server.create_connection_handler
          ~config:auto_continue
          ~date:false
          ~idle_timeout:None
          ~request_handler:continue_handler
          ~error_handler
          server
          (Unix.ADDR_UNIX "socketpair"))
    in
    Fun.protect
      ~finally:(fun () ->
        Miou_unix.close server;
        Miou_unix.close client)
      (fun () ->
         with_timeout 5.0 (fun () ->
           send client continue_request;
           Alcotest.(check string)
             "100 Continue within 0.5 s"
             continue_100
             (with_timeout 0.5 (fun () ->
                take client (String.length continue_100)));
           send client (String.make continue_size 'x');
           Alcotest.(check string)
             "the whole body was read"
             continue_final
             (take client (String.length continue_final));
           shutdown_send client);
         match Miou.await handler with Ok () -> () | Error exn -> raise exn))

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Option.iter
    (fun _ ->
       sigpipe_server ();
       exit 0)
    (Sys.getenv_opt sigpipe_server_env);
  Option.iter
    (fun _ ->
       accept_error_server ();
       exit 0)
    (Sys.getenv_opt accept_error_server_env);
  Option.iter
    (fun _ ->
       domain_start_error_server ();
       exit 0)
    (Sys.getenv_opt domain_start_error_server_env);
  Alcotest.run
    "ache-miou loopback"
    [ ( "loopback"
      , [ "GET", `Quick, test_get
        ; ( "client: response bytes on an idle connection are not a response"
          , `Quick
          , test_stray_bytes_on_idle_connection )
        ; "Date header from the runtime", `Quick, test_date_header
        ; ( "Expect: 100-continue upload with auto_continue"
          , `Quick
          , test_auto_continue_upload )
        ; "POST echo larger than the read buffer", `Quick, test_post_echo
        ; ( "1 MiB streaming echo keeps the connection"
          , `Quick
          , test_echo_keeps_connection )
        ; ( "request after a response that closes the connection"
          , `Quick
          , test_request_after_close )
        ; "two pipelined requests", `Quick, test_pipelined
        ; "forward: echo", `Quick, test_forward
        ; "forward: 3 MB", `Quick, test_forward_large
        ; "forward: pipelined", `Quick, test_forward_pipelined
        ; "forward: reader failed", `Quick, test_forward_reader_failed
        ; "forward: reset", `Quick, test_forward_reset
        ; "short socket write and reuse", `Quick, test_short_write_handoff
        ; "busy reader yields to another task", `Quick, test_busy_reader_yields
        ; ( "client: a flush in the response handler is written"
          , `Quick
          , test_client_flush_in_response_handler )
        ; ( "many keep-alive requests on one connection keep the stack bounded"
          , `Quick
          , test_many_requests_bounded_stack )
        ; "101 upgrade to an echo protocol", `Quick, test_upgrade
        ; ( "a closed client gives its buffers to the pool"
          , `Quick
          , test_client_buffer_pool )
        ; ( "a closed connection gives its buffers to the pool"
          , `Quick
          , test_buffer_pool )
        ; ( "a cancelled connection gives its read buffer back"
          , `Quick
          , test_buffer_pool_cancelled )
        ; ( "a malformed request or a reset mid-body gives the buffers back"
          , `Quick
          , test_buffer_pool_failures )
        ; ( "CONNECT tunnel gets the bytes sent with the head"
          , `Quick
          , test_connect_tunnel_bytes_after_head )
        ; ( "an incomplete token sent with the upgrade request reaches the new \
             protocol"
          , `Quick
          , test_upgrade_incomplete_token_reaches_new_protocol )
        ; "read failure ends the connection", `Quick, test_read_failure
        ; "write failure ends the connection", `Quick, test_write_failure
        ; "peer closes mid-body", `Quick, test_eof_mid_body
        ; ( "a request followed by a half-close gets its response"
          , `Quick
          , test_half_close_gets_response )
        ; ( "flush calls back with `Closed after the peer closes"
          , `Quick
          , test_flush_after_peer_closed )
        ; ( "WebSocket server sending to a reset peer ends the connection"
          , `Quick
          , test_websocket_peer_reset )
        ; "WebSocket echo", `Quick, test_websocket_echo
        ; "WebSocket server close", `Quick, test_websocket_server_close
        ; ( "WebSocket close timeout: the client never answers"
          , `Quick
          , test_websocket_close_timeout )
        ; ( "WebSocket close timeout: silent client, no idle timeout"
          , `Quick
          , test_websocket_close_timeout_silent ?idle_timeout:None )
        ; ( "WebSocket close timeout: silent client, idle timeout 30 s"
          , `Quick
          , test_websocket_close_timeout_silent ~idle_timeout:30. )
        ; ( "WebSocket close timeout: pong after close, then a silent client"
          , `Quick
          , test_websocket_close_timeout_pong_then_silent )
        ; ( "WebSocket close timeout: no linger after it"
          , `Quick
          , test_websocket_close_timeout_no_linger )
        ; ( "WebSocket close handshake from the client: FIN at once"
          , `Quick
          , test_websocket_close_handshake_fin ~server_first:false )
        ; ( "WebSocket close handshake from the server: FIN at once"
          , `Quick
          , test_websocket_close_handshake_fin ~server_first:true )
        ; "WebSocket ping", `Quick, test_websocket_ping
        ; ( "WebSocket send loop to a reset peer ends"
          , `Quick
          , test_websocket_send_loop_peer_reset )
        ; ( "WebSocket receive backpressure"
          , `Quick
          , test_websocket_receive_backpressure )
        ; ( "WebSocket cancelled receive"
          , `Quick
          , test_websocket_cancelled_receive )
        ; ( "WebSocket cancelled receive then close"
          , `Quick
          , test_websocket_cancelled_receive_then_close )
        ; ( "WebSocket cancelled receives bounded"
          , `Quick
          , test_websocket_cancelled_receives_bounded )
        ; "WebSocket ping timeout", `Quick, test_websocket_ping_timeout
        ; ( "WebSocket session that returns closes 1000"
          , `Quick
          , test_websocket_session_return_closes )
        ; ( "WebSocket session exception"
          , `Quick
          , test_websocket_session_exception )
        ; ( "WebSocket upgrades of two waiting handlers"
          , `Quick
          , test_websocket_waiting_handlers )
        ; ( "WebSocket session cancelled with the connection"
          , `Quick
          , test_websocket_session_cancelled_with_connection )
        ; ( "WebSocket upgrade outside a server"
          , `Quick
          , test_websocket_upgrade_outside_server )
        ; ( "normal close with trailing bytes"
          , `Quick
          , test_close_with_trailing_bytes )
        ; "request handler exception", `Quick, test_handler_exception
        ; "late error response", `Quick, test_late_error_response
        ; ( "cancelling the connection task is not an error"
          , `Quick
          , test_cancel_is_not_an_error )
        ; ( "a Connection: close request read whole closes at once"
          , `Quick
          , test_no_linger_without_timeouts )
        ; ( "a server close with a pipelined request unread lingers"
          , `Quick
          , test_server_close_lingers )
        ; ( "a request read whole closes at once with idle_timeout"
          , `Quick
          , test_no_linger_with_idle_timeout )
        ; ( "without timeouts lingering is bounded"
          , `Quick
          , test_linger_bounded_without_timeouts )
        ; ( "lingering is bounded by idle_timeout"
          , `Quick
          , test_linger_bounded_by_idle_timeout )
        ; ( "without idle_timeout lingering is bounded"
          , `Quick
          , test_linger_bounded_without_idle_timeout )
        ; ( "lingering ends when the peer closes"
          , `Quick
          , test_linger_ends_at_peer_close )
        ; ( "a half-close does not cut a large response (idle_timeout)"
          , `Quick
          , test_half_close_large_response_idle_timeout )
        ; ( "a half-close does not cut a large response (head_timeout)"
          , `Quick
          , test_half_close_large_response_head_timeout )
        ; ( "input during lingering does not extend it"
          , `Quick
          , test_linger_not_renewed_by_input )
        ; ( "an exception from report_exn ends the connection"
          , `Quick
          , test_report_exn_raises )
        ; ( "Server.run with 2 domains serves, from both on Linux"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:2
                ~minor_heap_size:default_minor_heap_size
                () )
        ; ( "Server.run ~minor_heap_words sets it in each domain"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:2
                ~minor_heap_words:(512 * 1024)
                ~minor_heap_size:(512 * 1024)
                () )
        ; ( "Server.run ~minor_heap_words rejects 0 and more than 2^28"
          , `Quick
          , test_server_run_minor_heap_bounds )
        ; ( "Server.run: TCP_NODELAY off by default"
          , `Quick
          , test_server_run_tcp_nodelay false )
        ; ( "Server.run ~tcp_nodelay:true"
          , `Quick
          , test_server_run_tcp_nodelay ~tcp_nodelay:true true )
        ; "Server.run ~clock drives the timeouts", `Quick, test_server_run_clock
        ; ( "Server.run keeps serving after EMFILE on accept"
          , `Quick
          , test_server_run_accept_error )
        ; ( "a write to a closed peer does not raise SIGPIPE"
          , `Quick
          , test_write_to_closed_peer_without_sigpipe_handler )
        ; ( "Server.run does not change SIGPIPE"
          , `Quick
          , test_server_run_keeps_sigpipe )
        ; ( "Server.run raises before on_listen when a domain cannot start"
          , `Quick
          , test_server_run_domain_start_error )
        ; ( "Server.run raises the exception of on_listen: 1 domain"
          , `Quick
          , test_server_run_on_listen_raises 1 )
        ; ( "Server.run raises the exception of on_listen: 2 domains"
          , `Quick
          , test_server_run_on_listen_raises 2 )
        ; ( "Server.run accepts nothing before on_listen returns"
          , `Quick
          , test_server_run_accepts_nothing_before_on_listen )
        ; ( "Server.run gives an error_handler exception to on_error"
          , `Quick
          , test_server_run_on_error )
        ; ( "Server.run cancelled after on_listen closes its socket"
          , `Quick
          , test_server_run_cancelled_after_listen )
        ] )
    ; ( "graceful stop"
      , [ ( "a request in flight finishes with connection: close"
          , `Quick
          , test_stop_finishes_request )
        ; "an idle connection closes at once", `Quick, test_stop_idle_connection
        ; ( "an idle connection closes at once: idle_timeout"
          , `Quick
          , test_stop_idle_connection_idle_timeout )
        ; ( "a request still running after grace is cancelled"
          , `Quick
          , test_stop_grace_cancels_request )
        ; ( "grace ends a stream to a fast client"
          , `Quick
          , test_stop_grace_ends_stream )
        ; ( "a connection after stop is not served"
          , `Quick
          , test_stop_before_connection )
        ; "a WebSocket gets close 1001", `Quick, test_stop_websocket
        ; ( "a drained WebSocket ends without the client's answer"
          , `Quick
          , test_stop_websocket_silent_client )
        ; ( "a WebSocket session is cancelled after grace"
          , `Quick
          , test_stop_grace_cancels_session )
        ; ( "Server.run stops accepting, drains, and returns"
          , `Quick
          , test_server_run_stop )
        ] )
    ; ( "keep-alive"
      , [ "Keep-Alive hint", `Quick, test_keep_alive_hint
        ; ( "the idle timer runs 1 s longer than the hint"
          , `Quick
          , test_keep_alive_idle_timer )
        ; ( "client: not reused after the Keep-Alive deadline"
          , `Quick
          , test_client_reuse_deadline )
        ] )
    ; ( "timeouts"
      , [ "idle connection is closed", `Quick, test_idle_timeout
        ; ( "connection idle between requests is closed"
          , `Quick
          , test_idle_timeout_between_requests )
        ; "incomplete head gets 408 Request Timeout", `Quick, test_head_timeout
        ; "a head timeout of 1e30 s", `Quick, test_huge_head_timeout
        ; ( "head timeout counts from the first byte of the head"
          , `Quick
          , test_head_deadline )
        ; ( "a slow error_handler does not delay another idle timeout"
          , `Quick
          , test_slow_error_handler_idle_timeout )
        ; ( "the timer leader ending does not drop another 408"
          , `Quick
          , test_leader_ends_during_408 )
        ; ( "a head timeout fires while short connections keep ending"
          , `Quick
          , test_head_timeout_among_short_connections )
        ; ( "a head timeout fires while the leader blocks in a flush callback"
          , `Quick
          , test_flush_callback_blocks_leader )
        ; ( "a head timeout fires while the leader blocks in a pipelined handler"
          , `Quick
          , test_pipelined_handler_blocks_leader )
        ; ( "a head timeout fires while a leading client blocks in a flush \
             callback"
          , `Quick
          , test_client_flush_callback_blocks_leader )
        ; ( "a head timeout fires while an aborted connection blocks in a \
             flush callback"
          , `Quick
          , test_aborted_flush_callback_blocks )
        ; ( "a stream to a fast client lets other connections run"
          , `Quick
          , test_stream_lets_connections_run )
        ; ( "a body timeout fires while the request's handler blocks"
          , `Quick
          , test_body_timeout_while_handler_blocks )
        ; "slow request body is not cut", `Quick, test_slow_body_not_cut
        ; "no timeout configured", `Quick, test_no_timeout_configured
        ; ( "unread body after a closing response: response, then the end"
          , `Quick
          , test_unread_body_closing_response )
        ; ( "unread body after the response: body_timeout"
          , `Quick
          , test_unread_body_body_timeout )
        ; ( "413 to a 10 MB body: connection: close, then closed"
          , `Quick
          , test_unread_body_large_413 )
        ; ( "unread body: drained up to 256 KiB, closed past it"
          , `Quick
          , test_unread_body_drain_limit )
        ; ( "response while a body read waits: body_timeout"
          , `Quick
          , test_respond_while_body_read_pending )
        ; ( "response while a body read waits: body_timeout, idle_timeout"
          , `Quick
          , test_respond_while_body_read_pending_idle_timeout )
        ; ( "a streamed response while a body read waits: body_timeout"
          , `Quick
          , test_body_timeout_after_streamed_response )
        ; ( "response while a body read waits, body on_error raises"
          , `Quick
          , test_body_on_error_raises )
        ; ( "response while a body read waits, body on_error raises: \
             idle_timeout"
          , `Quick
          , test_body_on_error_raises_idle_timeout )
        ; ( "the body clock restarts for each request"
          , `Quick
          , test_body_read_stop_deadlines_independent )
        ; ( "a body that trickles 1 byte at a time gets 408"
          , `Quick
          , test_body_trickle_times_out )
        ; ( "a body sent at 2048 bytes per wait is not timed out"
          , `Quick
          , test_body_progress_not_timed_out )
        ; ( "a client that stops reading is closed after write_timeout"
          , `Quick
          , test_write_timeout )
        ; ( "a slow handler that reads no body is not timed out"
          , `Quick
          , test_slow_handler_not_timed_out )
        ; ( "an idle WebSocket gets close 1001 after idle_timeout"
          , `Quick
          , test_websocket_idle_timeout )
        ; ( "a WebSocket read blocked by output gets idle_timeout again"
          , `Quick
          , test_websocket_idle_after_backlog )
        ; ( "~idle_timeout:None turns the idle timeout off"
          , `Quick
          , test_idle_timeout_none )
        ; ( "when the timeout arguments are checked"
          , `Quick
          , test_timeout_check_timing )
        ; ( "a pipelined head gets its own deadline"
          , `Quick
          , test_pipelined_head_deadline )
        ; ( "input after a head timeout is not handled"
          , `Quick
          , test_head_timeout_then_data )
        ; ( "a request after the idle timeout is not handled"
          , `Quick
          , test_idle_timeout_then_request )
        ; ( "Client.shutdown with a read pending"
          , `Quick
          , test_client_shutdown_with_pending_read ~raise_error:false )
        ; ( "Client.shutdown when an error handler raises"
          , `Quick
          , test_client_shutdown_with_pending_read ~raise_error:true )
        ; ( "client flush after a closing response and a failed write"
          , `Quick
          , test_client_failed_upload_flush )
        ; ( "Client.shutdown with a write blocked"
          , `Quick
          , test_client_shutdown_with_blocked_write )
        ; ( "bytes sent before a delayed 101 reach the new protocol"
          , `Quick
          , test_upgrade_with_read_pending )
        ; ( "keep-alive requests do not pile up idle timers"
          , `Quick
          , test_idle_timer_bounded )
        ; ( "requests with split heads do not pile up head timers"
          , `Quick
          , test_head_timer_bounded )
        ; ( "idle timeout fires after a connection was cancelled"
          , `Quick
          , test_idle_timeout_after_cancelled_connection )
        ; ( "closed connections do not pile up timers"
          , `Quick
          , test_closed_connection_timers_bounded )
        ; ( "keep-alive connections closed while idle do not pile up timers"
          , `Quick
          , test_idle_connection_timers_bounded )
        ] )
    ; ( "minor heap"
      , [ ( "Server.run with 7 domains keeps the minor heap"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:7
                ~minor_heap_size:default_minor_heap_size
                () )
        ; ( "Server.run with 8 domains gives each 2M words"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:8
                ~minor_heap_size:
                  (Int.max default_minor_heap_size (2 * 1024 * 1024))
                () )
        ; ( "Server.run ~minor_heap_words wins with 8 domains"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:8
                ~minor_heap_words:(512 * 1024)
                ~minor_heap_size:(512 * 1024)
                () )
        ; ( "Server.run with 8 domains does not shrink the caller's minor heap"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:8
                ~caller_minor_heap:(8 * 1024 * 1024)
                ~minor_heap_size:(8 * 1024 * 1024)
                () )
        ; ( "Server.run with 1 domain keeps the minor heap"
          , `Quick
          , fun () ->
              test_server_run_domains
                ~domains:1
                ~minor_heap_size:default_minor_heap_size
                () )
        ] )
    ]
