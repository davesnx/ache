open Ache
open Ache_test_helpers

let server_errors : Server_connection.error list ref = ref []
let partial_body_cut = ref false
let stream_flush_closed : unit Lwt.u option ref = ref None
let stream_start : unit Lwt.t ref = ref Lwt.return_unit

let stream response_body =
  let chunk = String.make 65536 'x' in
  let rec loop () =
    Body.Writer.write_string response_body chunk;
    Body.Writer.flush response_body (function
      | `Written -> loop ()
      | `Closed ->
        Option.iter (fun u -> Lwt.wakeup_later u ()) !stream_flush_closed)
  in
  loop ()

let requests_seen = ref 0
let ws_ended : (string, exn) result Lwt.u option ref = ref None
let ws_flood_sends = ref 0

let end_ws result =
  Option.iter (fun u -> Lwt.wakeup_later u result) !ws_ended;
  ws_ended := None

let text_of = function Ache.Websocket.Text s -> s | Binary s -> "binary:" ^ s

let receive_text ws =
  Lwt.map (Option.map text_of) (Ache_lwt.Websocket.receive ws)

exception Ws_session_failed

let ws_hold = ref Lwt.return_unit

let ws_echo ws =
  let rec loop () =
    Lwt.bind (Ache_lwt.Websocket.receive ws) (function
      | Some (Text "close-me") ->
        Lwt.bind (Ache_lwt.Websocket.close ws ~code:1001) (fun () ->
          Lwt.map
            (fun next ->
               end_ws
                 (Ok
                    (match next, Ache_lwt.Websocket.client_close ws with
                    | None, None -> "closed, no client close"
                    | None, Some { code; reason } ->
                      Printf.sprintf "closed, client close %d %S" code reason
                    | Some m, _ -> "received " ^ text_of m)))
            (Ache_lwt.Websocket.receive ws))
      | Some (Text "ping-me") ->
        Lwt.bind (Ache_lwt.Websocket.ping ws "are you there") (fun () ->
          Lwt.bind (Ache_lwt.Websocket.send_text ws "pong seen") loop)
      | Some (Text "bye-reason") ->
        Lwt.bind
          (Ache_lwt.Websocket.close ~reason:"done here" ws ~code:4000)
          (fun () ->
             end_ws (Ok "closed with a reason");
             Lwt.return_unit)
      | Some (Text message) ->
        Lwt.bind (Ache_lwt.Websocket.send_text ws message) loop
      | Some (Binary message) ->
        Lwt.bind (Ache_lwt.Websocket.send_binary ws message) loop
      | None ->
        end_ws
          (Ok
             (match Ache_lwt.Websocket.client_close ws with
             | None -> "receive None"
             | Some { code; reason } ->
               Printf.sprintf "receive None, client close %d %S" code reason));
        Lwt.return_unit)
  in
  loop ()

let ws_flood ws =
  let chunk = String.make 4096 'x' in
  let rec loop () =
    incr ws_flood_sends;
    Lwt.bind (Ache_lwt.Websocket.send_text ws chunk) loop
  in
  Lwt.catch loop (fun exn ->
    Lwt.map
      (fun next ->
         end_ws
           (match next with
           | None -> Error exn
           | Some _ -> Ok "receive returned a message after the reset"))
      (Ache_lwt.Websocket.receive ws))

(* The size of the message that [ws_blocked] sends: far more than the kernel
   buffers of a loopback connection hold (the send buffer grows to a few MiB,
   the receive buffer of a client that does not read stays small), so that more
   than the 64 KiB of unwritten output at which a WebSocket stops reading stays
   unwritten until the client reads. The socket buffers keep their default
   sizes: with small ones, each write waits for a delayed acknowledgement and
   the message takes minutes. *)
let ws_blocked_size = 0x1000000

(* [ws_blocked]'s message is being sent, and then written. *)
let ws_blocked_sending = ref false
let ws_blocked_written = ref false

(* On "block", waits for its read to start again, then queues [ws_blocked_size]
   bytes, so that its reads stop until the client reads them; echoes every other
   message. *)
let ws_blocked ws =
  let rec loop () =
    Lwt.bind (Ache_lwt.Websocket.receive ws) (function
      | Some (Text "block") ->
        Lwt.bind (Lwt_unix.sleep 0.05) (fun () ->
          ws_blocked_written := false;
          ws_blocked_sending := true;
          Lwt.bind
            (Ache_lwt.Websocket.send_text ws (String.make ws_blocked_size 'x'))
            (fun () ->
               ws_blocked_written := true;
               loop ()))
      | Some (Text message) ->
        Lwt.bind (Ache_lwt.Websocket.send_text ws message) loop
      | Some (Binary _) -> loop ()
      | None -> Lwt.return_unit)
  in
  loop ()

let late_error_response : (unit -> unit) option ref = ref None
let pending_response : Request_descriptor.t option ref = ref None
let pending_body_failed = ref false
let slow_reqd : Request_descriptor.t option ref = ref None
let body_cut = ref false
let count_received = ref 0

let request_handler (_ : Unix.sockaddr) reqd =
  incr requests_seen;
  let request = Request_descriptor.request reqd in
  let body = Request_descriptor.request_body reqd in
  match request.meth, request.target with
  | `GET, "/short-write" -> Short_write.respond reqd
  | `GET, "/hello" ->
    Body.Reader.close body;
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:(Headers.of_list [ "content-length", "11" ])
         `OK)
      "hello world"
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
  | `GET, "/big" ->
    Body.Reader.close body;
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create
           ~headers:
             (Headers.of_list [ "content-length", string_of_int big_size ])
           `OK)
    in
    let chunk = String.make (1024 * 1024) 'x' in
    let rec loop n =
      if n = 0
      then Body.Writer.close response_body
      else (
        Body.Writer.write_string response_body chunk;
        Body.Writer.flush response_body (function
          | `Written -> loop (n - 1)
          | `Closed -> ()))
    in
    loop (big_size / String.length chunk)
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
  | `GET, "/ws-return" ->
    (match
       Ache_lwt.Websocket.upgrade reqd (fun ws ->
         Ache_lwt.Websocket.send_text ws "hi")
     with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, "/ws-hold" ->
    (match Ache_lwt.Websocket.upgrade reqd (fun _ -> !ws_hold) with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, "/ws-raise" ->
    (match
       Ache_lwt.Websocket.upgrade reqd (fun _ -> Lwt.fail Ws_session_failed)
     with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, "/ws-cancel" ->
    (match Ache_lwt.Websocket.upgrade reqd (fun _ -> Lwt.fail Lwt.Canceled) with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, "/ws-callback-close" ->
    (* The callback API: the first message closes the connection with 1000. *)
    (match
       Ache.Websocket.upgrade reqd (fun ws ->
         { Ache.Websocket.on_message =
             (fun _ -> Ache.Websocket.close ws ~code:1000)
         ; on_pong = ignore
         ; on_close =
             (function
               | None -> end_ws (Ok "on_close None")
               | Some { code; _ } ->
                 end_ws (Ok (Printf.sprintf "on_close %d" code)))
         })
     with
    | Ok () -> ()
    | Error _ -> Alcotest.fail "handshake rejected")
  | `GET, ("/ws-echo" | "/ws-flood" | "/ws-blocked") ->
    (match
       Ache_lwt.Websocket.upgrade
         reqd
         (match request.target with
         | "/ws-echo" -> ws_echo
         | "/ws-blocked" -> ws_blocked
         | _ -> ws_flood)
     with
    | Ok () -> ()
    | Error _ ->
      Request_descriptor.respond_with_string
        reqd
        (Response.create
           ~headers:(Headers.of_list [ "content-length", "0" ])
           `Bad_request)
        "")
  | `GET, "/stream" ->
    Body.Reader.close body;
    stream
      (Request_descriptor.respond_with_streaming reqd (Response.create `OK))
  | `GET, "/flush-raises-twice" ->
    Body.Reader.close body;
    Lwt.async (fun () ->
      Lwt.map
        (fun () ->
           let w =
             Request_descriptor.respond_with_streaming
               reqd
               (Response.create `OK)
           in
           Body.Writer.write_string w "a";
           Body.Writer.flush w (fun (_ : [ `Written | `Closed ]) ->
             Body.Writer.write_string w "b";
             Body.Writer.flush w (fun (_ : [ `Written | `Closed ]) ->
               failwith "second flush");
             failwith "first flush"))
        (Lwt.pause ()))
  | `GET, "/stream-late" ->
    Body.Reader.close body;
    Lwt.async (fun () ->
      Lwt.map
        (fun () ->
           stream
             (Request_descriptor.respond_with_streaming
                reqd
                (Response.create `OK)))
        !stream_start)
  | `GET, "/slow" ->
    Body.Reader.close body;
    slow_reqd := Some reqd
  | `POST, "/slow-noread" -> slow_reqd := Some reqd
  | `POST, ("/count" | "/count-started") ->
    let response_body =
      if request.target = "/count-started"
      then (
        let w =
          Request_descriptor.respond_with_streaming reqd (Response.create `OK)
        in
        Body.Writer.flush w ignore;
        Some w)
      else None
    in
    let total = ref 0 in
    count_received := 0;
    let rec on_read _ ~off:_ ~len =
      total := !total + len;
      count_received := !total;
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () =
      let text = string_of_int !total in
      match response_body with
      | Some w ->
        Body.Writer.write_string w text;
        Body.Writer.close w
      | None ->
        Request_descriptor.respond_with_string
          reqd
          (Response.create
             ~headers:
               (Headers.of_list
                  [ "content-length", string_of_int (String.length text) ])
             `OK)
          text
    and on_error () = body_cut := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | `GET, "/raise" -> failwith "handler failed"
  | `GET, "/raise-later" -> raise Respond_later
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
  | `POST, "/respond-later" ->
    let rec on_read _ ~off:_ ~len:_ =
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = Alcotest.fail "a cut body completed"
    and on_error () = pending_body_failed := true in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
    pending_response := Some reqd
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

open Lwt.Infix

let run ?(seconds = 10.0) f = Lwt_main.run (Lwt_unix.with_timeout seconds f)
let server_sockets : Lwt_unix.file_descr list ref = ref []
let client_connects = ref 0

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
      ?(connection_handler =
        fun ~request_handler ~error_handler socket addr ->
          Ache_lwt.Server.create_connection_handler
            ?config
            ?clock
            ~date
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
            addr)
      f
  =
  server_errors := [];
  requests_seen := 0;
  client_connects := 0;
  run (fun () ->
    let listening = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Lwt_unix.setsockopt listening Unix.SO_REUSEADDR true;
    Lwt_unix.bind listening Unix.(ADDR_INET (inet_addr_loopback, 0))
    >>= fun () ->
    Lwt_unix.listen listening 16;
    let addr = Lwt_unix.getsockname listening in
    let connections = ref [] in
    server_sockets := [];
    let rec accept () =
      Lwt_unix.accept listening >>= fun (socket, client_addr) ->
      server_sockets := socket :: !server_sockets;
      connections :=
        connection_handler ~request_handler ~error_handler socket client_addr
        :: !connections;
      accept ()
    in
    let acceptor = accept () in
    let connect () =
      let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      incr client_connects;
      Lwt_unix.connect socket addr >|= fun () -> socket
    in
    f connect >>= fun () ->
    Lwt.cancel acceptor;
    Lwt_unix.close listening >>= fun () -> Lwt.join !connections)

let read_body body =
  let buf = Stdlib.Buffer.create 1024 in
  let p, u = Lwt.wait () in
  let rec on_read bs ~off ~len =
    Stdlib.Buffer.add_string buf (Ache.Bigstring.substring bs ~off ~len);
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  and on_eof () = Lwt.wakeup_later u (Stdlib.Buffer.contents buf)
  and on_error () = Lwt.wakeup_later u "<response body cut short>" in
  Body.Reader.schedule_read body ~on_eof ~on_error ~on_read;
  p

let request client ?(body = "") request =
  let p, u = Lwt.wait () in
  let request_body =
    Ache_lwt.Client.request
      client
      request
      ~error_handler:client_error_handler
      ~response_handler:(fun response response_body ->
        Lwt.wakeup_later u (response, read_body response_body))
  in
  Body.Writer.write_string request_body body;
  Body.Writer.close request_body;
  p >>= fun (response, body) ->
  body >|= fun body -> response, body

let write_all socket s =
  let rec go off =
    if off = String.length s
    then Lwt.return_unit
    else
      Lwt_unix.write_string socket s off (String.length s - off) >>= fun n ->
      go (off + n)
  in
  go 0

let read_all socket =
  let buf = Stdlib.Buffer.create 1024 in
  let chunk = Bytes.create 4096 in
  let rec go () =
    Lwt_unix.read socket chunk 0 (Bytes.length chunk) >>= function
    | 0 -> Lwt.return (Stdlib.Buffer.contents buf)
    | n ->
      Stdlib.Buffer.add_subbytes buf chunk 0 n;
      go ()
  in
  go ()

let test_get () =
  with_server (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    request
      client
      (Request.create
         ~headers:(Headers.of_list [ "host", "localhost" ])
         `GET
         "/hello")
    >>= fun (response, body) ->
    Alcotest.(check int) "status" 200 (Status.to_code response.status);
    Alcotest.(check string) "body" "hello world" body;
    Ache_lwt.Client.shutdown client)

let test_date_header () =
  List.iter
    (fun date ->
       with_server ~date (fun connect ->
         connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
         request
           client
           (Request.create
              ~headers:(Headers.of_list [ "host", "localhost" ])
              `GET
              "/hello")
         >>= fun (response, _) ->
         (match date, Headers.get_multi response.headers "date" with
         | true, [ value ] -> check_date_value value
         | false, [] -> ()
         | _, values ->
           Alcotest.failf
             "date:%b: Date fields %s"
             date
             (String.concat ", " values));
         Ache_lwt.Client.shutdown client))
    [ true; false ]

let test_post_echo () =
  with_server (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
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
    request client ~body:payload (Request.create ~headers `POST "/echo")
    >>= fun (response, body) ->
    Alcotest.(check int) "status" 200 (Status.to_code response.status);
    Alcotest.(check int) "length" (String.length payload) (String.length body);
    Alcotest.(check bool) "body" true (String.equal payload body);
    Ache_lwt.Client.shutdown client)

let test_echo_keeps_connection () =
  with_server (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    let n = 1024 * 1024 in
    let payload = Forward.payload n in
    request
      client
      ~body:payload
      (Request.create ~headers:(Forward.headers n) `POST "/echo")
    >>= fun (response, body) ->
    Alcotest.(check (option string))
      "connection"
      None
      (Headers.get response.headers "connection");
    Alcotest.(check bool) "echo" true (String.equal payload body);
    request
      client
      (Request.create
         ~headers:(Headers.of_list [ "host", "localhost" ])
         `GET
         "/hello")
    >>= fun (response, body) ->
    Alcotest.(check int) "second status" 200 (Status.to_code response.status);
    Alcotest.(check string) "second body" "hello world" body;
    Ache_lwt.Client.shutdown client)

let test_request_after_close () =
  with_server (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    request
      client
      (Request.create ~headers:(Forward.headers 0) `POST "/early-close")
    >>= fun (response, _) ->
    Alcotest.(check (option string))
      "connection"
      (Some "close")
      (Headers.get response.headers "connection");
    let error, resolve_error = Lwt.wait () in
    let request_body =
      Ache_lwt.Client.request
        client
        (Request.create
           ~headers:(Headers.of_list [ "host", "localhost" ])
           `GET
           "/hello")
        ~error_handler:(Lwt.wakeup_later resolve_error)
        ~response_handler:(fun _ _ -> Alcotest.fail "response to /hello")
    in
    Body.Writer.close request_body;
    error >>= function
    | `Connection_closed -> Lwt.return_unit
    | _ -> Alcotest.fail "expected Connection_closed")

let test_pipelined () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "GET /a HTTP/1.1\r\n\
       host: localhost\r\n\
       \r\n\
       GET /b HTTP/1.1\r\n\
       host: localhost\r\n\
       connection: close\r\n\
       \r\n"
    >>= fun () ->
    read_all socket >>= fun output ->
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
    Lwt_unix.close socket)

let test_forward () =
  with_server (fun connect ->
    Lwt_list.iter_s
      (fun target ->
         Lwt_list.iter_s
           (fun n ->
              connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
              let payload = Forward.payload n in
              request
                client
                ~body:payload
                (Request.create ~headers:(Forward.headers n) `POST target)
              >>= fun (response, body) ->
              Alcotest.(check int) "status" 200 (Status.to_code response.status);
              Alcotest.(check bool)
                (Printf.sprintf "%s: %d bytes" target n)
                true
                (String.equal payload body);
              Forward.check `Ok;
              Ache_lwt.Client.shutdown client)
           Forward.sizes)
      [ "/forward"; "/forward-chunked" ])

let test_forward_large () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    Lwt.both
      (write_all socket (Forward.post ~close:true Forward.large))
      (read_all socket)
    >>= fun ((), output) ->
    Alcotest.(check bool)
      "echo"
      true
      (String.equal (Forward.response ~close:true Forward.large) output);
    Forward.check `Ok;
    Lwt_unix.close socket)

let test_forward_pipelined () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket Forward.pipelined >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check bool)
      "responses"
      true
      (String.equal Forward.pipelined_response output);
    Lwt_unix.close socket)

let test_forward_reader_failed () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket Forward.cut >>= fun () ->
    Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
    read_all socket >>= fun (_ : string) -> Lwt_unix.close socket);
  Forward.check `Reader_failed

let test_forward_reset () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      ("POST /forward HTTP/1.1\r\n\
        host: localhost\r\n\
        content-length: 8388608\r\n\
        \r\n"
      ^ Forward.payload 0x40000)
    >>= fun () ->
    let head = Bytes.create 100 in
    Lwt_unix.read socket head 0 100 >>= fun (_ : int) -> Lwt_unix.close socket);
  (match !Forward.result with
  | Some (`Writer_closed | `Reader_failed) -> ()
  | r -> Alcotest.failf "forward result %s" (Forward.name r));
  with_server (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    let n = 0x100000 in
    request
      client
      ~body:(Forward.payload n)
      (Request.create ~headers:(Forward.headers n) `POST "/forward")
    >>= fun (_, echoed) ->
    Alcotest.(check bool) "echo" true (String.equal (Forward.payload n) echoed);
    Ache_lwt.Client.shutdown client)

let upgrade_echo client =
  let upgraded, resolve_upgraded = Lwt.wait () in
  let request_body =
    Ache_lwt.Client.request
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
      ~response_handler:(fun response _body ->
        Lwt.wakeup_later resolve_upgraded response)
  in
  Body.Writer.close request_body;
  upgraded >>= fun response ->
  Alcotest.(check int) "status" 101 (Status.to_code response.status);
  let message = "hello over echo" in
  let echoed, resolve_echoed = Lwt.wait () in
  let received = Stdlib.Buffer.create 16 in
  let echo_client =
    Echo.create ~pending:message (fun t s ->
      Stdlib.Buffer.add_string received s;
      if Stdlib.Buffer.length received >= String.length message
      then (
        Echo.shutdown t;
        Lwt.wakeup_later resolve_echoed (Stdlib.Buffer.contents received)))
  in
  Ache_lwt.Client.upgrade client (Runtime.make (module Echo) echo_client);
  echoed >>= fun echoed ->
  Alcotest.(check string) "echoed" message echoed;
  Ache_lwt.Client.shutdown client

let test_upgrade () =
  with_server (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= upgrade_echo)

let client_config = { Config.default with read_buffer_size = 0x800 }
let client_pooled () = Ache_private.Buffer_pool.pooled 0x800

let rec client_pooled_reaches ?(tries = 1000) expected =
  if tries = 0 || client_pooled () = expected
  then Lwt.return (client_pooled ())
  else
    Lwt_unix.sleep 0.001 >>= fun () ->
    client_pooled_reaches ~tries:(tries - 1) expected

let test_client_buffer_pool () =
  with_server (fun connect ->
    let connect () =
      connect () >>= Ache_lwt.Client.create_connection ~config:client_config
    in
    let exchange () =
      connect () >>= fun client ->
      request
        client
        (Request.create
           ~headers:(Headers.of_list [ "host", "localhost" ])
           `GET
           "/hello")
      >>= fun (response, body) ->
      Alcotest.(check int) "status" 200 (Status.to_code response.status);
      Alcotest.(check string) "body" "hello world" body;
      Ache_lwt.Client.shutdown client
    in
    let before = client_pooled () in
    exchange () >>= fun () ->
    client_pooled_reaches (Int.max before 2) >>= fun after ->
    Alcotest.(check int)
      "read and write buffers given back"
      (Int.max before 2)
      after;
    exchange () >>= fun () ->
    client_pooled_reaches after >>= fun again ->
    Alcotest.(check int) "given back again" after again;
    connect () >>= upgrade_echo >>= fun () ->
    client_pooled_reaches (after - 1) >>= fun upgraded ->
    Alcotest.(check int)
      "an upgraded client keeps its read buffer"
      (after - 1)
      upgraded;
    Lwt.return_unit)

let read_exactly socket n =
  let buf = Bytes.create n in
  let rec go off =
    if off = n
    then Lwt.return (Bytes.to_string buf)
    else
      Lwt_unix.read socket buf off (n - off) >>= function
      | 0 -> Lwt.return (Bytes.sub_string buf 0 off)
      | k -> go (off + k)
  in
  go 0

let test_short_write_handoff () =
  with_server ~write_timeout:5. (fun connect ->
    connect () >>= fun socket ->
    let hello () =
      write_all socket get_hello >>= fun () ->
      read_exactly socket (String.length hello_response)
    in
    hello () >>= fun first ->
    Alcotest.(check string) "before" hello_response first;
    Lwt_unix.setsockopt_int (List.hd !server_sockets) Unix.SO_SNDBUF 4096;
    write_all socket Short_write.request >>= fun () ->
    read_exactly socket (String.length Short_write.head + Short_write.length)
    >>= fun response ->
    Short_write.check response;
    hello () >>= fun last ->
    Alcotest.(check string) "after" hello_response last;
    Lwt_unix.close socket)

let test_many_requests_bounded_stack () =
  let requests = 2_000 in
  let response = "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\n/a" in
  let received = ref 0 in
  let old = Gc.get () in
  Fun.protect
    ~finally:(fun () -> Gc.set old)
    (fun () ->
       Gc.set { old with stack_limit = 2_048 };
       with_server (fun connect ->
         connect () >>= fun socket ->
         let rec loop i =
           if i = requests
           then Lwt.return_unit
           else
             write_all socket "GET /a HTTP/1.1\r\nhost: localhost\r\n\r\n"
             >>= fun () ->
             read_exactly socket (String.length response) >>= fun output ->
             if output = response
             then (
               incr received;
               loop (i + 1))
             else Lwt.return_unit
         in
         loop 0 >>= fun () -> Lwt_unix.close socket));
  Alcotest.(check int) "responses" requests !received;
  Alcotest.(check int) "server errors" 0 (List.length !server_errors)

let test_connect_tunnel_bytes_after_head () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nping"
    >>= fun () ->
    let expected = "HTTP/1.1 200 OK\r\n\r\nping" in
    read_exactly socket (String.length expected) >>= fun first ->
    Alcotest.(check string)
      "200, then the bytes sent with the head come back"
      expected
      first;
    write_all socket "pong" >>= fun () ->
    read_exactly socket 4 >>= fun second ->
    Alcotest.(check string) "later bytes" "pong" second;
    Lwt_unix.close socket)

let test_upgrade_incomplete_token_reaches_new_protocol () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "GET /upgrade HTTP/1.1\r\n\
       host: localhost\r\n\
       connection: upgrade\r\n\
       upgrade: echo\r\n\
       \r\n\
       ping"
    >>= fun () ->
    let expected =
      "HTTP/1.1 101 Switching Protocols\r\n\
       connection: upgrade\r\n\
       upgrade: echo\r\n\
       \r\n\
       ping"
    in
    read_exactly socket (String.length expected) >>= fun output ->
    Alcotest.(check string) "101 then echoed bytes" expected output;
    Lwt_unix.close socket)

let fail_read = ref false
let fail_write = ref false
let fail_shutdown = ref false

(* Writes wait for it. *)
let write_gate : (unit -> unit Lwt.t) ref = ref Lwt.return

(* Writes to this socket are dropped and complete at once, as those to a client
   that reads faster than the server writes. *)
let instant_socket : Lwt_unix.file_descr option ref = ref None
let closes = ref 0

module Test_io = struct
  type socket = Lwt_unix.file_descr
  type addr = Unix.sockaddr

  let read socket bigstring ~off ~len =
    if !fail_read
    then Lwt.fail (Failure "read failed")
    else
      Lwt_bytes.read socket bigstring off len >>= function
      | 0 -> Lwt.fail End_of_file
      | n -> Lwt.return n

  let writev socket iovecs =
    if !fail_write
    then Lwt.fail (Failure "writev failed")
    else if Option.fold ~none:false ~some:(( == ) socket) !instant_socket
    then Lwt.return (`Ok (Iovec.lengthv iovecs))
    else
      !write_gate () >>= fun () ->
      let vectors = Lwt_unix.IO_vectors.create () in
      List.iter
        (fun { Iovec.buffer; off; len } ->
           Lwt_unix.IO_vectors.append_bigarray vectors buffer off len)
        iovecs;
      Lwt_unix.writev socket vectors >|= fun n -> `Ok n

  let shutdown_send socket =
    try Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND with
    | Unix.Unix_error _ -> ()

  let shutdown_receive socket =
    if !fail_shutdown
    then failwith "shutdown failed"
    else
      try Lwt_unix.shutdown socket Unix.SHUTDOWN_RECEIVE with
      | Unix.Unix_error _ -> ()

  let close socket =
    incr closes;
    Lwt_unix.close socket >>= fun () ->
    if !fail_shutdown
    then Lwt.fail (Failure "close failed")
    else Lwt.return_unit
end

module Test_runtime = Ache_lwt.Make (Test_io)
module Test_server = Test_runtime.Server

let with_failing_io ~read ~write =
  fail_read := read;
  fail_write := write;
  closes := 0;
  with_server
    ~connection_handler:(fun ~request_handler ~error_handler addr socket ->
      Test_server.create_connection_handler
        ~date:false
        ~request_handler
        ~error_handler
        addr
        socket)
    (fun connect ->
       connect () >>= fun socket ->
       write_all socket "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n"
       >>= fun () ->
       Lwt.catch
         (fun () -> read_all socket >|= ignore)
         (function
           | Unix.Unix_error (Unix.ECONNRESET, _, _) -> Lwt.return_unit
           | exn -> Lwt.fail exn)
       >>= fun () -> Lwt_unix.close socket);
  Alcotest.(check int) "close called once" 1 !closes

let test_client_shutdown_closes_once () =
  fail_read := false;
  fail_write := false;
  closes := 0;
  with_server (fun connect ->
    connect () >>= Test_runtime.Client.create_connection >>= fun client ->
    let p, u = Lwt.wait () in
    let request_body =
      Test_runtime.Client.request
        client
        (Request.create
           ~headers:(Headers.of_list [ "host", "localhost" ])
           `GET
           "/hello")
        ~error_handler:client_error_handler
        ~response_handler:(fun response body ->
          Lwt.wakeup_later u (response, read_body body))
    in
    Body.Writer.close request_body;
    p >>= fun (_, body) ->
    body >>= fun body ->
    Alcotest.(check string) "body" "hello world" body;
    Test_runtime.Client.shutdown client >>= fun () -> Lwt_unix.sleep 0.05);
  Alcotest.(check int) "close called once" 1 !closes

let test_handler_exception () =
  fail_read := false;
  fail_write := false;
  closes := 0;
  with_server
    ~connection_handler:(fun ~request_handler ~error_handler addr socket ->
      Test_server.create_connection_handler
        ~date:false
        ~request_handler
        ~error_handler
        addr
        socket)
    (fun connect ->
       connect () >>= fun socket ->
       write_all socket "GET /raise HTTP/1.1\r\nhost: localhost\r\n\r\n"
       >>= fun () ->
       read_all socket >>= fun output ->
       Alcotest.(check string)
         "status line"
         "HTTP/1.1 500 Internal Server Error"
         (String.sub output 0 (String.index output '\r'));
       Lwt_unix.close socket);
  Alcotest.(check int) "close called once" 1 !closes

let test_read_failure () = with_failing_io ~read:true ~write:false
let test_write_failure () = with_failing_io ~read:false ~write:true

let test_eof_mid_body () =
  partial_body_cut := false;
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "POST /partial HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 100\r\n\
       \r\n\
       only ten b"
    >>= fun () ->
    Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
    read_all socket >>= fun (_ : string) -> Lwt_unix.close socket);
  Alcotest.(check bool) "request body cut" true !partial_body_cut;
  match !server_errors with
  | [ `Bad_request _ ] -> ()
  | _ ->
    Alcotest.failf
      "expected one Bad_request, got %d errors"
      (List.length !server_errors)

let test_half_close_large_response () =
  with_server ~idle_timeout:5. (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "GET /big HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
    >>= fun () ->
    Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
    Lwt_unix.sleep 0.2 >>= fun () ->
    let buf = Bytes.create 65536 in
    let rec drain n =
      Lwt_unix.read socket buf 0 (Bytes.length buf) >>= function
      | 0 -> Lwt.return n
      | k -> drain (n + k)
    in
    drain 0 >>= fun received ->
    let head =
      Printf.sprintf
        "HTTP/1.1 200 OK\r\ncontent-length: %d\r\nconnection: close\r\n\r\n"
        big_size
    in
    Alcotest.(check int)
      "bytes received"
      (String.length head + big_size)
      received;
    Lwt_unix.close socket);
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let check_server_sockets_closed () =
  Alcotest.(check bool)
    "server socket closed"
    true
    (List.for_all (fun s -> Lwt_unix.state s = Lwt_unix.Closed) !server_sockets)

let read_head socket =
  let buf = Stdlib.Buffer.create 1024 in
  let byte = Bytes.create 1 in
  let rec go () =
    let n = Stdlib.Buffer.length buf in
    if n >= 4 && Stdlib.Buffer.sub buf (n - 4) 4 = "\r\n\r\n"
    then Lwt.return (Stdlib.Buffer.contents buf)
    else
      Lwt_unix.read socket byte 0 1 >>= function
      | 0 -> Lwt.return (Stdlib.Buffer.contents buf)
      | _ ->
        Stdlib.Buffer.add_bytes buf byte;
        go ()
  in
  go ()

let test_client_shutdown_raising_handler () =
  fail_read := false;
  fail_write := false;
  closes := 0;
  run (fun () ->
    let server, socket = Lwt_unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    Test_runtime.Client.create_connection socket >>= fun client ->
    let headers = Headers.of_list [ "host", "localhost" ] in
    Test_runtime.Client.request
      client
      (Request.create ~headers `GET "/")
      ~error_handler:(fun _ -> raise Exit)
      ~response_handler:(fun _ _ -> Alcotest.fail "unexpected response")
    |> Body.Writer.close;
    read_head server >>= fun _ ->
    Alcotest.check_raises "handler exception" Exit (fun () ->
      ignore (Test_runtime.Client.shutdown client : unit Lwt.t));
    Alcotest.(check int) "close started" 1 !closes;
    read_all server >>= fun rest ->
    Alcotest.(check string) "peer sees end of input" "" rest;
    Test_runtime.Client.shutdown client >>= fun () -> Lwt_unix.close server);
  Alcotest.(check int) "close called once" 1 !closes

let test_client_failed_upload_flush () =
  fail_read := false;
  fail_write := false;
  let results = ref [] in
  Fun.protect ~finally:(fun () -> write_gate := Lwt.return) @@ fun () ->
  run (fun () ->
    let server, socket = Lwt_unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
    Test_runtime.Client.create_connection socket >>= fun client ->
    let received, signal = Lwt.wait () in
    let body =
      Test_runtime.Client.request
        client
        ~flush_headers_immediately:true
        upload_request
        ~error_handler:ignore
        ~response_handler:(fun _ _ -> Lwt.wakeup_later signal ())
    in
    read_head server >>= fun _ ->
    let writing, started = Lwt.wait () in
    let gate, fail = Lwt.wait () in
    (write_gate :=
       fun () ->
         Lwt.wakeup_later started ();
         gate);
    Body.Writer.write_string body "abc";
    Body.Writer.flush body (fun r -> results := r :: !results);
    writing >>= fun () ->
    write_all server partial_413 >>= fun () ->
    received >>= fun () ->
    Alcotest.(check int) "write still outstanding" 0 (List.length !results);
    Lwt.wakeup_later_exn fail (Failure "writev failed");
    read_all server >>= fun _ ->
    Test_runtime.Client.shutdown client >>= fun () -> Lwt_unix.close server);
  Alcotest.(check bool) "flush closed once" true (!results = [ `Closed ])

let test_flush_after_peer_closed () =
  let flushed, resolve_flushed = Lwt.wait () in
  stream_flush_closed := Some resolve_flushed;
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /stream HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 200 OK\r\n"
      (String.sub head 0 17);
    Lwt_unix.setsockopt_optint socket Unix.SO_LINGER (Some 0);
    Lwt_unix.close socket >>= fun () -> flushed);
  stream_flush_closed := None;
  check_server_sockets_closed ()

let test_flush_after_peer_closed_epipe () =
  let flushed, resolve_flushed = Lwt.wait () in
  let start, resolve_start = Lwt.wait () in
  stream_flush_closed := Some resolve_flushed;
  stream_start := start;
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /stream-late HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    Lwt_unix.close socket >>= fun () ->
    Lwt_unix.sleep 0.05 >>= fun () ->
    Lwt.wakeup_later resolve_start ();
    flushed);
  stream_flush_closed := None;
  stream_start := Lwt.return_unit;
  check_server_sockets_closed ()

let read_ws_frame socket =
  read_exactly socket 2 >>= fun head ->
  let len = Char.code head.[1] in
  assert (len < 126);
  read_exactly socket len >|= fun payload -> Char.code head.[0], payload

let wait_ws_end () =
  let ended, u = Lwt.wait () in
  ws_ended := Some u;
  ended

let pooled () =
  ( Ache_private.Buffer_pool.pooled Config.default.read_buffer_size
  , Ache_private.Buffer_pool.pooled Config.default.response_buffer_size
  , Ache_private.Buffer_pool.pooled 0x10000 )

let pooled_triple = Alcotest.(triple int int int)

(* A closed connection gives its read and write buffers, and the 64 KiB buffers
   of its encoder and of its large reads, to the pool of the domain, and the
   next connections take them from there. A CONNECT tunnel's protocol received
   slices of the read buffer: that buffer stays out of the pool. *)
let test_buffer_pool () =
  let exchange request =
    let received = ref 0 in
    with_server (fun connect ->
      connect () >>= fun socket ->
      Lwt.both (write_all socket request) (read_all socket)
      >>= fun ((), response) ->
      received := String.length response;
      Lwt_unix.close socket);
    !received
  in
  let big =
    "GET /big HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
  in
  let body = String.make (1024 * 1024) 'e' in
  let echo =
    Printf.sprintf
      "POST /echo HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: %d\r\n\
       connection: close\r\n\
       \r\n\
       %s"
      (String.length body)
      body
  in
  let exchanges () =
    Alcotest.(check bool) "a 16 MiB response" true (exchange big > big_size);
    Alcotest.(check bool)
      "a 1 MiB echo"
      true
      (exchange echo > String.length body)
  in
  exchanges ();
  let ((read, write, large) as before) = pooled () in
  Alcotest.(check bool) "read buffer given back" true (read >= 1);
  Alcotest.(check bool) "write buffer given back" true (write >= 1);
  Alcotest.(check bool) "64 KiB buffers given back" true (large >= 1);
  for _ = 1 to 3 do
    exchanges ()
  done;
  Alcotest.check
    pooled_triple
    "the next connections give them back"
    before
    (pooled ());
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nping"
    >>= fun () ->
    let expected = "HTTP/1.1 200 OK\r\n\r\nping" in
    read_exactly socket (String.length expected) >>= fun tunneled ->
    Alcotest.(check string) "tunnel" expected tunneled;
    Lwt_unix.close socket);
  Alcotest.check
    pooled_triple
    "a tunnel keeps its read buffer"
    (read - 1, write, large)
    (pooled ())

(* A connection whose peer resets it in the middle of a response gives its read
   and write buffers back, but not the 64 KiB buffers that a write may still
   read. *)
let test_buffer_pool_reset_mid_write () =
  let flushed, resolve_flushed = Lwt.wait () in
  stream_flush_closed := Some resolve_flushed;
  let read, write, large = pooled () in
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /stream HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    read_head socket >>= fun (_ : string) ->
    Lwt_unix.setsockopt_optint socket Unix.SO_LINGER (Some 0);
    Lwt_unix.close socket >>= fun () -> flushed);
  stream_flush_closed := None;
  let read', write', large' = pooled () in
  Alcotest.(check (pair int int))
    "read and write buffers given back"
    (Int.max read 1, Int.max write 1)
    (read', write');
  Alcotest.(check bool) "no 64 KiB buffer given back" true (large' <= large)

let test_buffer_pool_report_exn_raises () =
  let read, write, (_ : int) = pooled () in
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "GET /flush-raises-twice HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    read_all socket >>= fun (_ : string) -> Lwt_unix.close socket);
  let read', write', (_ : int) = pooled () in
  Alcotest.(check (pair int int))
    "read and write buffers given back"
    (Int.max read 1, Int.max write 1)
    (read', write')

let test_websocket_echo () =
  let ended = wait_ws_end () in
  let read, write, (_ : int) = pooled () in
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "hello") >>= fun () ->
    read_ws_frame socket >>= fun first ->
    write_all
      socket
      (ws_frame ~fin:false 0x1 "w\xc3"
      ^ ws_frame 0x9 "ping"
      ^ ws_frame 0x0 "\xb6rld")
    >>= fun () ->
    read_ws_frame socket >>= fun second ->
    read_ws_frame socket >>= fun third ->
    write_all socket (ws_frame 0x2 "\x00\xff") >>= fun () ->
    read_ws_frame socket >>= fun fourth ->
    Alcotest.(check (list (pair int string)))
      "echo, pong, echo of the fragmented message, binary echo"
      [ 0x81, "hello"; 0x8a, "ping"; 0x81, "w\xc3\xb6rld"; 0x82, "\x00\xff" ]
      [ first; second; third; fourth ];
    write_all socket (ws_frame 0x8 "\x03\xe8bye") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close echoed" (0x88, "\x03\xe8") close;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "server loop"
      (Ok "receive None, client close 1000 \"bye\"")
      result;
    Lwt_unix.close socket);
  check_server_sockets_closed ();
  let read', write', (_ : int) = pooled () in
  Alcotest.(check (pair int int))
    "read and write buffers given back"
    (Int.max read 1, Int.max write 1)
    (read', write')

let test_websocket_server_close () =
  let ended = wait_ws_end () in
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "close-me") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
    (* The server waits for the client's close frame and drops the message
       before it. *)
    write_all socket (ws_frame 0x1 "dropped" ^ ws_frame 0x8 "\x0f\xa0done")
    >>= fun () ->
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "close resolved with the client's close frame"
      (Ok "closed, client close 4000 \"done\"")
      result;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* Times and lengths are multiples of 1/8 s, so that seconds and microseconds
   convert exactly. *)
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

(* The client never answers the server's close frame, and sends a message before
   the close deadline: the message is dropped and does not extend the close
   timeout. The pong shows that the server read the message. *)
let test_websocket_close_timeout () =
  let ended = wait_ws_end () in
  let clock, advance = manual_clock () in
  with_server ~clock ~close_timeout:0.25 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "close-me") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
    advance 0.125;
    write_all socket (ws_frame 0x1 "dropped" ^ ws_frame 0x9 "p") >>= fun () ->
    read_ws_frame socket >>= fun pong ->
    Alcotest.(check (pair int string)) "pong" (0x8a, "p") pong;
    advance 0.125;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "close resolved without the client's close frame"
      (Ok "closed, no client close")
      result;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* The read that waits when the session closes has no idle limit: the close
   timeout must still apply to a client that then sends nothing. *)
let test_websocket_close_timeout_silent_client ?idle_timeout () =
  let ended = wait_ws_end () in
  with_server ?idle_timeout ~close_timeout:0.2 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "close-me") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
    let started = Unix.gettimeofday () in
    Lwt.pick
      [ (read_all socket >|= fun rest -> Some rest)
      ; (Lwt_unix.sleep 2.5 >|= fun () -> None)
      ]
    >>= fun rest ->
    Alcotest.(check (option string))
      (Printf.sprintf
         "end of input within 2.5 s (after %.2f s)"
         (Unix.gettimeofday () -. started))
      (Some "")
      rest;
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "close resolved without the client's close frame"
      (Ok "closed, no client close")
      result;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* After the server's close frame, a ping from the client still gets a pong; the
   client then sends nothing and keeps its socket open, and the close timeout
   ends the connection. *)
let test_websocket_close_timeout_pong_then_silent () =
  let ended = wait_ws_end () in
  with_server ~idle_timeout:30. ~close_timeout:0.2 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "close-me") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
    let started = Unix.gettimeofday () in
    write_all socket (ws_frame 0x9 "p") >>= fun () ->
    read_ws_frame socket >>= fun pong ->
    Alcotest.(check (pair int string)) "pong after close" (0x8a, "p") pong;
    Lwt.pick
      [ (read_all socket >|= fun rest -> Some rest)
      ; (Lwt_unix.sleep 2.5 >|= fun () -> None)
      ]
    >>= fun rest ->
    Alcotest.(check (option string))
      (Printf.sprintf
         "end of input within 2.5 s (after %.2f s)"
         (Unix.gettimeofday () -. started))
      (Some "")
      rest;
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "close resolved without the client's close frame"
      (Ok "closed, no client close")
      result;
    check_server_sockets_closed ();
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* A client that never answers, keeps sending and never closes its socket: after
   the close timeout the server closes its socket and the connection promise
   resolves. *)
let test_websocket_close_timeout_server_closes () =
  let ended = wait_ws_end () in
  let served = ref [] in
  let connection_handler ~request_handler ~error_handler addr socket =
    let p =
      Ache_lwt.Server.create_connection_handler
        ~idle_timeout:None
        ~close_timeout:(Some 0.2)
        ~request_handler
        ~error_handler
        addr
        socket
    in
    served := p :: !served;
    p
  in
  with_server ~connection_handler (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "close-me") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
    let started = Unix.gettimeofday () in
    let sending = ref true in
    let rec send () =
      if !sending
      then
        Lwt.catch
          (fun () ->
             write_all socket (ws_frame 0x1 "dropped") >>= fun () ->
             Lwt_unix.sleep 0.05 >>= send)
          (function
            | Unix.Unix_error ((ECONNRESET | EPIPE), _, _) -> Lwt.return_unit
            | exn -> Lwt.fail exn)
      else Lwt.return_unit
    in
    let sender = send () in
    Lwt.pick
      [ (Lwt.join !served >|= fun () -> true)
      ; (Lwt_unix.sleep 2.5 >|= fun () -> false)
      ]
    >>= fun resolved ->
    let elapsed = Unix.gettimeofday () -. started in
    Alcotest.(check bool)
      (Printf.sprintf
         "connection promise resolved within 2.5 s (%.2f s)"
         elapsed)
      true
      resolved;
    check_server_sockets_closed ();
    sending := false;
    sender >>= fun () ->
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "close resolved without the client's close frame"
      (Ok "closed, no client close")
      result;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* As above, with the callback API of the core: the close frame of
   [Ache.Websocket.close] starts the close timeout. *)
let test_websocket_close_timeout_callback_api () =
  let ended = wait_ws_end () in
  with_server ~close_timeout:0.2 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-callback-close") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "close") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1000" (0x88, "\x03\xe8") close;
    let started = Unix.gettimeofday () in
    Lwt.pick
      [ (read_all socket >|= fun rest -> Some rest)
      ; (Lwt_unix.sleep 2.5 >|= fun () -> None)
      ]
    >>= fun rest ->
    Alcotest.(check (option string))
      (Printf.sprintf
         "end of input within 2.5 s (after %.2f s)"
         (Unix.gettimeofday () -. started))
      (Some "")
      rest;
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "on_close without the client's close frame"
      (Ok "on_close None")
      result;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* After a completed close handshake the server ends the TCP connection first
   (RFC 6455 7.1.1, decision 0019): the client, which keeps its socket open
   without sending FIN, sees the end of input. [~server_first]: the server sends
   the first close frame; otherwise the client does. *)
let test_websocket_close_handshake_fin ~server_first () =
  let ended = wait_ws_end () in
  let served = ref [] in
  let connection_handler ~request_handler ~error_handler addr socket =
    let p =
      Ache_lwt.Server.create_connection_handler
        ~clock:(fst (manual_clock ()))
        ~idle_timeout:(Some 30.)
        ~close_timeout:(Some 30.)
        ~request_handler
        ~error_handler
        addr
        socket
    in
    served := p :: !served;
    p
  in
  with_server ~connection_handler (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    (if server_first
     then (
       write_all socket (ws_frame 0x1 "close-me") >>= fun () ->
       read_ws_frame socket >>= fun close ->
       Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
       write_all socket (ws_frame 0x8 "\x03\xe8"))
     else
       write_all socket (ws_frame 0x8 "\x03\xe8bye") >>= fun () ->
       read_ws_frame socket >|= fun close ->
       Alcotest.(check (pair int string))
         "close echoed"
         (0x88, "\x03\xe8")
         close)
    >>= fun () ->
    read_all socket >>= fun rest ->
    Alcotest.(check string) "end of input" "" rest;
    (* Nothing may follow the client's close frame: the server does not linger
       (decision 0024), and the connection ends without the client's FIN. The
       clock never moves, so no timeout ends it. *)
    Lwt.join !served >>= fun () ->
    Lwt_unix.close socket >>= fun () ->
    ended >|= fun result ->
    Alcotest.(check (result string reject))
      "session"
      (Ok
         (if server_first
          then "closed, client close 1000 \"\""
          else "receive None, client close 1000 \"bye\""))
      result);
  check_server_sockets_closed ()

let test_websocket_ping () =
  let ended = wait_ws_end () in
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "ping-me") >>= fun () ->
    read_ws_frame socket >>= fun ping ->
    Alcotest.(check (pair int string))
      "server ping"
      (0x89, "are you there")
      ping;
    write_all socket (ws_frame 0xA "are you there") >>= fun () ->
    read_ws_frame socket >>= fun after ->
    Alcotest.(check (pair int string))
      "ping resolved by the pong"
      (0x81, "pong seen")
      after;
    write_all socket (ws_frame 0x1 "bye-reason") >>= fun () ->
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string))
      "close with a reason"
      (0x88, "\x0f\xa0done here")
      close;
    write_all socket (ws_frame 0x8 "\x0f\xa0") >>= fun () ->
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "close resolved"
      (Ok "closed with a reason")
      result;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

let test_websocket_session_exception () =
  let hooked = ref [] in
  let previous = !Lwt.async_exception_hook in
  (Lwt.async_exception_hook := fun exn -> hooked := exn :: !hooked);
  Fun.protect
    ~finally:(fun () -> Lwt.async_exception_hook := previous)
    (fun () ->
       with_server (fun connect ->
         connect () >>= fun socket ->
         write_all socket (ws_handshake "/ws-raise") >>= fun () ->
         read_head socket >>= fun head ->
         Alcotest.(check string) "101" ws_101 head;
         read_ws_frame socket >>= fun close ->
         Alcotest.(check (pair int string))
           "close 1011"
           (0x88, "\x03\xf3")
           close;
         write_all socket (ws_frame 0x8 "\x03\xf3") >>= fun () ->
         read_all socket >>= fun rest ->
         Alcotest.(check string) "then end of input" "" rest;
         Lwt_unix.close socket);
       Alcotest.(check bool)
         "the connection reports it, not the hook"
         true
         (!hooked = []));
  check_server_sockets_closed ()

let test_websocket_session_cancelled () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-cancel") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1011" (0x88, "\x03\xf3") close;
    write_all socket (ws_frame 0x8 "\x03\xf3") >>= fun () ->
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

let test_websocket_connection_waits_for_session () =
  let release, released = Lwt.wait () in
  ws_hold := release;
  let served = ref [] in
  let connection_handler ~request_handler ~error_handler socket addr =
    let p =
      Ache_lwt.Server.create_connection_handler
        ~date:false
        ~request_handler
        ~error_handler
        socket
        addr
    in
    served := p :: !served;
    p
  in
  Fun.protect
    ~finally:(fun () -> ws_hold := Lwt.return_unit)
    (fun () ->
       with_server ~connection_handler (fun connect ->
         connect () >>= fun socket ->
         write_all socket (ws_handshake "/ws-hold") >>= fun () ->
         read_head socket >>= fun head ->
         Alcotest.(check string) "101" ws_101 head;
         Lwt_unix.close socket >>= fun () ->
         let rec until_closed () =
           if
             List.for_all
               (fun s -> Lwt_unix.state s = Lwt_unix.Closed)
               !server_sockets
           then Lwt.return_unit
           else Lwt_unix.sleep 0.01 >>= until_closed
         in
         until_closed () >>= fun () ->
         Lwt_unix.sleep 0.05 >>= fun () ->
         Alcotest.(check bool)
           "the socket closed, the session runs: the handler waits"
           true
           (List.for_all Lwt.is_sleeping !served);
         Lwt.wakeup_later released ();
         Lwt.join !served));
  check_server_sockets_closed ()

let test_websocket_session_return_closes () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-return") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    read_ws_frame socket >>= fun hi ->
    Alcotest.(check (pair int string)) "hi" (0x81, "hi") hi;
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string))
      "close 1000 when the session returns"
      (0x88, "\x03\xe8")
      close;
    write_all socket (ws_frame 0x1 "unread" ^ ws_frame 0x8 "\x03\xe8")
    >>= fun () ->
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

let test_websocket_receive_backpressure () =
  let ws = ref None in
  let server =
    Server_connection.create (fun reqd ->
      match
        Ache_lwt.Websocket.upgrade reqd (fun t ->
          ws := Some t;
          fst (Lwt.wait ()))
      with
      | Ok () -> ()
      | Error _ -> Alcotest.fail "handshake rejected")
  in
  let feed s =
    let len = String.length s in
    let n =
      Server_connection.read
        server
        (Ache.Bigstring.of_string ~off:0 ~len s)
        ~off:0
        ~len
    in
    Alcotest.(check int) "all consumed" len n
  in
  let rec drain () =
    match Server_connection.next_write_operation server with
    | `Write iovecs ->
      Server_connection.report_write_result
        server
        (`Ok (List.fold_left (fun acc iov -> acc + iov.Iovec.len) 0 iovecs));
      drain ()
    | `Yield | `Close _ -> ()
  in
  let read_operation () =
    match Server_connection.next_read_operation server with
    | `Read -> "`Read"
    | `Yield -> "`Yield"
    | `Close -> "`Close"
  in
  feed (ws_handshake "/ws");
  drain ();
  let ws = Option.get !ws in
  let fed = ref 0 in
  while read_operation () = "`Read" && !fed < 100 do
    feed (ws_frame 0x1 (string_of_int !fed));
    incr fed
  done;
  Alcotest.(check string)
    (Printf.sprintf "reader yields (after %d messages)" !fed)
    "`Yield"
    (read_operation ());
  Alcotest.(check int) "after 8 unconsumed messages" 8 !fed;
  let woken = ref false in
  Server_connection.yield_reader server (fun () -> woken := true);
  let first = Lwt_main.run (receive_text ws) in
  Alcotest.(check (option string)) "first message" (Some "0") first;
  Alcotest.(check bool) "receive wakes the reader" true !woken;
  Alcotest.(check string) "reads again" "`Read" (read_operation ());
  feed (ws_frame 0x1 "8");
  Alcotest.(check (list (option string)))
    "the rest, in order"
    (List.init 8 (fun i -> Some (string_of_int (i + 1))))
    (Lwt_main.run
       (Lwt_list.map_s (fun () -> receive_text ws) (List.init 8 ignore)))

let ws_sans_io () =
  let ws = ref None in
  let server =
    Server_connection.create (fun reqd ->
      match
        Ache_lwt.Websocket.upgrade reqd (fun t ->
          ws := Some t;
          fst (Lwt.wait ()))
      with
      | Ok () -> ()
      | Error _ -> Alcotest.fail "handshake rejected")
  in
  let feed s =
    let len = String.length s in
    let (_ : int) =
      Server_connection.read
        server
        (Ache.Bigstring.of_string ~off:0 ~len s)
        ~off:0
        ~len
    in
    ()
  in
  let rec drain () =
    match Server_connection.next_write_operation server with
    | `Write iovecs ->
      Server_connection.report_write_result
        server
        (`Ok (List.fold_left (fun acc iov -> acc + iov.Iovec.len) 0 iovecs));
      drain ()
    | `Yield | `Close _ -> ()
  in
  feed (ws_handshake "/ws");
  drain ();
  Option.get !ws, feed, drain

let receive_within seconds ws =
  Lwt.pick
    [ receive_text ws; (Lwt_unix.sleep seconds >|= fun () -> Some "<timeout>") ]

let test_websocket_cancelled_receive () =
  let ws, feed, (_ : unit -> unit) = ws_sans_io () in
  Alcotest.(check (option string))
    "first receive times out"
    (Some "<timeout>")
    (Lwt_main.run (receive_within 0.01 ws));
  feed (ws_frame 0x1 "hello");
  Alcotest.(check (option string))
    "the next receive gets the message"
    (Some "hello")
    (Lwt_main.run (receive_within 0.5 ws));
  let cancelled = Ache_lwt.Websocket.receive ws in
  Lwt.cancel cancelled;
  Alcotest.(check bool)
    "Lwt.cancel cancels receive"
    true
    (Lwt.state cancelled = Lwt.Fail Lwt.Canceled);
  feed (ws_frame 0x1 "again");
  Alcotest.(check (option string))
    "the receive after Lwt.cancel gets the message"
    (Some "again")
    (Lwt_main.run (receive_within 0.5 ws))

let test_websocket_cancelled_receive_then_close () =
  let ws, feed, drain = ws_sans_io () in
  Lwt.cancel (Ache_lwt.Websocket.receive ws);
  Alcotest.(check (option string))
    "receive times out"
    (Some "<timeout>")
    (Lwt_main.run (receive_within 0.01 ws));
  feed (ws_frame 0x8 "\x03\xe8");
  drain ();
  Alcotest.(check (option string))
    "a later receive gives None"
    None
    (Lwt_main.run (receive_within 0.5 ws))

let test_websocket_cancelled_receives_bounded () =
  let ws, feed, (_ : unit -> unit) = ws_sans_io () in
  let cancel_many n =
    for _ = 1 to n do
      Lwt.cancel (Ache_lwt.Websocket.receive ws)
    done
  in
  let live_words () =
    Gc.full_major ();
    (Gc.stat ()).live_words
  in
  cancel_many 1_000;
  let before = live_words () in
  cancel_many 100_000;
  let grown = live_words () - before in
  Alcotest.(check bool)
    (Printf.sprintf
       "100000 cancelled receives keep %d more live words (< 10000)"
       grown)
    true
    (grown < 10_000);
  feed (ws_frame 0x1 "after");
  Alcotest.(check (option string))
    "a receive still gets the next message"
    (Some "after")
    (Lwt_main.run (receive_within 0.5 ws))

let test_websocket_ping_timeout () =
  let ws, feed, drain = ws_sans_io () in
  let timed_out =
    Lwt_main.run
      (Lwt.catch
         (fun () ->
            Lwt_unix.with_timeout 0.01 (fun () -> Ache_lwt.Websocket.ping ws "")
            >|= fun () -> false)
         (function Lwt_unix.Timeout -> Lwt.return true | exn -> Lwt.fail exn))
  in
  Alcotest.(check bool) "no pong: with_timeout fires" true timed_out;
  let answered = Ache_lwt.Websocket.ping ws "x" in
  feed (ws_frame 0xA "x");
  Alcotest.(check bool)
    "a pong resolves the ping"
    true
    (Lwt.state answered = Lwt.Return ());
  let pending = Ache_lwt.Websocket.ping ws "y" in
  feed (ws_frame 0x8 "\x03\xe8");
  drain ();
  Alcotest.(check bool)
    "close fails the ping with Closed"
    true
    (Lwt.state pending = Lwt.Fail Ache_lwt.Websocket.Closed);
  Alcotest.(check bool)
    "client_close"
    true
    (Ache_lwt.Websocket.client_close ws
    = Some { Ache.Websocket.code = 1000; reason = "" });
  Alcotest.(check bool)
    "ping after close fails"
    true
    (Lwt.state (Ache_lwt.Websocket.ping ws "")
    = Lwt.Fail Ache_lwt.Websocket.Closed)

let test_websocket_peer_reset () =
  let ended = wait_ws_end () in
  ws_flood_sends := 0;
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-flood") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    read_exactly socket 4 >>= fun first ->
    Alcotest.(check string) "server is sending" "\x81\x7e\x10\x00" first;
    Lwt_unix.setsockopt_optint socket Unix.SO_LINGER (Some 0);
    let reset_at = Unix.gettimeofday () in
    Lwt_unix.close socket >>= fun () ->
    Lwt.pick
      [ ended
      ; (Lwt_unix.sleep 2.0 >|= fun () -> Ok "still running 2 s after the reset")
      ]
    >|= fun result ->
    let elapsed = Unix.gettimeofday () -. reset_at in
    Alcotest.(check bool)
      "send failed with Closed, receive is None"
      true
      (result = Error Ache_lwt.Websocket.Closed);
    Alcotest.(check bool)
      (Printf.sprintf "ended within 1 s (%.3f s)" elapsed)
      true
      (elapsed < 1.0));
  check_server_sockets_closed ()

(* [hello_response] with the [Keep-Alive] hint of an idle timeout of
   [seconds]. *)
let hello_with_hint seconds =
  Printf.sprintf
    "HTTP/1.1 200 OK\r\n\
     content-length: 11\r\n\
     Keep-Alive: timeout=%d\r\n\
     \r\n\
     hello world"
    seconds

(* Waits until the server has accepted every connection the test made and has
   read what the test sent, then turns the event loop for it to act on it. The
   10 ms sleep is a margin for bytes still on their way to the server socket: on
   macOS CI the server socket had nothing to read yet after the write returned,
   and the Unix module cannot see bytes in flight (SIOCOUTQ, SO_NWRITE). Some
   tests leave bytes unread on purpose, so the wait for the read gives up after
   50 ms of real time. *)
let settle () =
  let unread () =
    List.exists
      (fun socket ->
         Lwt_unix.state socket = Lwt_unix.Opened
         &&
         match Unix.select [ Lwt_unix.unix_file_descr socket ] [] [] 0. with
         | [], _, _ -> false
         | _ -> true)
      !server_sockets
  in
  let accepted () = List.length !server_sockets >= !client_connects in
  let rec wait_accepted until =
    if accepted ()
    then Lwt.return_unit
    else if Unix.gettimeofday () > until
    then
      Alcotest.failf
        "settle: %d of %d connections accepted after 5 s"
        (List.length !server_sockets)
        !client_connects
    else Lwt_unix.sleep 0.001 >>= Lwt.pause >>= fun () -> wait_accepted until
  in
  let rec wait_read until =
    if (not (unread ())) || Unix.gettimeofday () > until
    then Lwt.return_unit
    else Lwt_unix.sleep 0.001 >>= Lwt.pause >>= fun () -> wait_read until
  in
  wait_accepted (Unix.gettimeofday () +. 5.) >>= fun () ->
  Lwt_unix.sleep 0.01 >>= fun () ->
  wait_read (Unix.gettimeofday () +. 0.05) >>= fun () ->
  Lwt.pause () >>= Lwt.pause >>= Lwt.pause >>= Lwt.pause

let readable socket =
  match Unix.select [ Lwt_unix.unix_file_descr socket ] [] [] 0. with
  | [], _, _ -> false
  | _ :: _, _, _ -> true

(* The body clock arms its next tick when one ends, so it moves one tick for
   each [advance]. *)
let advance_ticks advance ~ticks ~tick =
  let rec go n =
    if n = 0
    then Lwt.return_unit
    else (
      advance tick;
      settle () >>= fun () -> go (n - 1))
  in
  go ticks

let test_idle_timeout () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:0.25 (fun connect ->
    connect () >>= fun socket ->
    settle () >>= fun () ->
    advance 0.125;
    settle () >>= fun () ->
    Alcotest.(check bool) "open at 0.125" false (readable socket);
    advance 0.125;
    read_all socket >>= fun output ->
    Alcotest.(check string) "closed at 0.25, nothing written" "" output;
    Lwt_unix.close socket);
  Alcotest.(check int) "no error" 0 (List.length !server_errors);
  check_server_sockets_closed ()

let test_idle_timeout_between_requests () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:0.5 (fun connect ->
    connect () >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun first ->
    Alcotest.(check string) "first response" hello_response first;
    settle () >>= fun () ->
    advance 0.25;
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun second ->
    Alcotest.(check string) "second response" hello_response second;
    settle () >>= fun () ->
    advance 0.375;
    settle () >>= fun () ->
    Alcotest.(check bool) "open at 0.625" false (readable socket);
    advance 0.125;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "closed at 0.75" "" rest;
    Lwt_unix.close socket);
  Alcotest.(check int) "two requests" 2 !requests_seen

let head_timeout () =
  let output = ref "" in
  let clock, advance = manual_clock () in
  with_server ~clock ~head_timeout:0.25 (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /hello HTTP/1.1\r\nHo" >>= fun () ->
    settle () >>= fun () ->
    advance 0.125;
    settle () >>= fun () ->
    Alcotest.(check bool) "open at 0.125" false (readable socket);
    advance 0.125;
    read_all socket >>= fun s ->
    output := s;
    Lwt_unix.close socket);
  Alcotest.(check int) "request handler not called" 0 !requests_seen;
  check_server_sockets_closed ();
  !output

let test_head_timeout () =
  let output = head_timeout () in
  Alcotest.(check int) "one error" 1 (List.length !server_errors);
  Alcotest.(check bool)
    "4xx status line"
    true
    (String.starts_with ~prefix:"HTTP/1.1 4" output)

let test_head_timeout_408 () =
  Alcotest.(check string)
    "status line"
    "HTTP/1.1 408 Request Timeout"
    (status_line (head_timeout ()))

let rec respond_late () =
  match !late_error_response with
  | Some respond ->
    late_error_response := None;
    respond ();
    Lwt.return_unit
  | None -> Lwt_unix.sleep 0.01 >>= respond_late

let test_late_error_response () =
  late_error_response := None;
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /raise-later HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    Lwt_unix.sleep 0.05 >>= respond_late >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check string)
      "status line"
      "HTTP/1.1 500 Internal Server Error"
      (status_line output);
    Lwt_unix.close socket)

let test_head_deadline () =
  let clock, advance = manual_clock () in
  with_server ~clock ~head_timeout:60. (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /hello HTTP/1.1\r\n" >>= fun () ->
    settle () >>= fun () ->
    advance 30.;
    write_all socket "a: b\r\n" >>= fun () ->
    settle () >>= fun () ->
    advance 15.;
    settle () >>= fun () ->
    Alcotest.(check bool) "open at 45" false (readable socket);
    advance 15.;
    read_all socket >>= fun output ->
    Alcotest.(check string)
      "answered at 60, the head timeout after the first bytes"
      "HTTP/1.1 408 Request Timeout"
      (status_line output);
    Lwt_unix.close socket)

let test_slow_body_not_cut () =
  with_server ~idle_timeout:0.1 ~head_timeout:0.1 (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "POST /echo HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 10\r\n\
       \r\n\
       hello"
    >>= fun () ->
    let head = "HTTP/1.1 200 OK\r\ncontent-length: 10\r\n\r\nhello" in
    read_exactly socket (String.length head) >>= fun first ->
    Alcotest.(check string) "first half echoed" head first;
    Lwt_unix.sleep 0.3 >>= fun () ->
    write_all socket "world" >>= fun () ->
    read_exactly socket 5 >>= fun second ->
    Alcotest.(check string) "second half" "world" second;
    Lwt_unix.close socket);
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

(* A 413 keeps the connection: the body is read until [body_timeout], then the
   connection closes. A [Connection: close] response ends the output at once
   (the server still reads the body, which the close does not reset): the clock
   does not move for it, so the body timeout cannot end the connection. *)
let test_unread_body_body_timeout () =
  List.iter
    (fun (target, response, closes_at_timeout) ->
       let clock, advance = manual_clock () in
       with_server ~clock ?idle_timeout:None ~body_timeout:1.25 (fun connect ->
         connect () >>= fun socket ->
         write_all socket (unread_body_request target) >>= fun () ->
         read_exactly socket (String.length response) >>= fun first ->
         Alcotest.(check string) (target ^ ": response") response first;
         (if closes_at_timeout
          then (
            settle () >>= fun () ->
            advance_ticks advance ~ticks:9 ~tick:0.125 >|= fun () ->
            Alcotest.(check bool)
              (target ^ ": open after 9 ticks")
              false
              (readable socket);
            advance 0.125)
          else Lwt.return_unit)
         >>= fun () ->
         read_all socket >>= fun rest ->
         Alcotest.(check string) (target ^ ": then closed") "" rest;
         Lwt_unix.close socket))
    [ "/early-close", early_close_response, false
    ; "/early-413", early_413_response, true
    ]

let test_unread_body_large_413 () =
  with_server ~idle_timeout:5.0 (fun connect ->
    connect () >>= fun socket ->
    write_all socket large_413_head >>= fun () ->
    read_exactly socket (String.length large_413_response) >>= fun response ->
    Alcotest.(check string) "413 closes" large_413_response response;
    let since = Unix.gettimeofday () in
    Lwt.catch
      (fun () -> write_all socket (String.make 0x50000 'x'))
      (fun _ -> Lwt.return_unit)
    >>= fun () ->
    Lwt.catch
      (fun () -> read_all socket)
      (function
        | Unix.Unix_error (Unix.ECONNRESET, _, _) -> Lwt.return ""
        | exn -> Lwt.fail exn)
    >>= fun rest ->
    Alcotest.(check string) "then closed" "" rest;
    if Unix.gettimeofday () -. since > 2.0
    then Alcotest.fail "closed by the idle timeout";
    Lwt_unix.close socket)

(* [read_all], with a reset or a refused write read as the end of input. *)
let read_all_or_reset socket =
  Lwt.catch
    (fun () -> read_all socket)
    (function
      | Unix.Unix_error ((ECONNRESET | EPIPE), _, _) -> Lwt.return ""
      | exn -> Lwt.fail exn)

let test_unread_body_drain_limit () =
  List.iter
    (fun (label, head, body, served) ->
       with_server (fun connect ->
         connect () >>= fun socket ->
         write_all socket head >>= fun () ->
         read_exactly socket (String.length early_413_response)
         >>= fun response ->
         Alcotest.(check string)
           (label ^ ": response keeps the connection")
           early_413_response
           response;
         Lwt.catch
           (fun () -> write_all socket (body ^ get_hello))
           (fun _ -> Lwt.return_unit)
         >>= fun () ->
         (if served
          then
            read_exactly socket (String.length hello_response) >|= fun rest ->
            Alcotest.(check string)
              (label ^ ": body drained, next request served")
              hello_response
              rest
          else
            Lwt.catch
              (fun () -> read_exactly socket 1)
              (function
                | Unix.Unix_error (Unix.ECONNRESET, _, _) -> Lwt.return ""
                | exn -> Lwt.fail exn)
            >|= fun rest ->
            Alcotest.(check string)
              (label ^ ": closed, next request not read")
              ""
              rest)
         >>= fun () -> Lwt_unix.close socket))
    drain_limit_cases

(* [true] when [socket] is still open, with nothing to read, after [seconds]. *)
let still_open socket seconds =
  let chunk = Bytes.create 16 in
  Lwt.pick
    [ (Lwt_unix.read socket chunk 0 16 >|= fun _ -> false)
    ; (Lwt_unix.sleep seconds >|= fun () -> true)
    ]

let test_unread_body_without_body_timeout () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:0.25 (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "POST /early-413 HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 10\r\n\
       \r\n\
       abc"
    >>= fun () ->
    read_exactly socket (String.length early_413_response) >>= fun first ->
    Alcotest.(check string) "response" early_413_response first;
    settle () >>= fun () ->
    advance 0.5;
    settle () >>= fun () ->
    Alcotest.(check bool)
      "idle_timeout does not apply to a body"
      false
      (readable socket);
    (* The rest of the body ends the request; then the idle timeout closes the
       connection. *)
    write_all socket "defghij" >>= fun () ->
    settle () >>= fun () ->
    advance 0.125;
    settle () >>= fun () ->
    Alcotest.(check bool) "open 0.125 after the body" false (readable socket);
    advance 0.125;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then closed at the idle timeout" "" rest;
    Lwt_unix.close socket)

let respond_while_body_read_pending ?clock () =
  pending_response := None;
  pending_body_failed := false;
  let stop, stop_now = Lwt.wait () in
  with_server
    ?clock:(Option.map fst clock)
    ?body_timeout:(Option.map (fun _ -> 1.25) clock)
    ~stop
    ~grace:0.1
    (fun connect ->
       connect () >>= fun socket ->
       write_all socket (unread_body_request "/respond-later") >>= fun () ->
       let rec respond () =
         match !pending_response with
         | Some reqd ->
           Request_descriptor.respond_with_string
             reqd
             (Response.create `OK)
             "late";
           Lwt.return_unit
         | None -> Lwt_unix.sleep 0.001 >>= respond
       in
       respond () >>= fun () ->
       let response = "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nlate" in
       read_exactly socket (String.length response) >>= fun first ->
       Alcotest.(check string) "response" response first;
       (match clock with
         | Some (_, advance) ->
           advance_ticks advance ~ticks:9 ~tick:0.125 >>= fun () ->
           Alcotest.(check bool) "open after 9 ticks" false (readable socket);
           advance 0.125;
           read_all socket >|= fun rest ->
           Alcotest.(check string) "closed at the 10th tick" "" rest
         | None ->
           still_open socket 0.5 >>= fun still ->
           Alcotest.(check bool) "body not timed" true still;
           Alcotest.(check bool) "body still pending" false !pending_body_failed;
           (* A graceful stop ends the connection. *)
           Lwt.wakeup_later stop_now ();
           read_all_or_reset socket >|= fun rest ->
           Alcotest.(check string) "closed by the stop" "" rest)
       >>= fun () -> Lwt_unix.close socket);
  if Option.is_some clock
  then Alcotest.(check bool) "request body failed" true !pending_body_failed

let test_respond_while_body_read_pending () =
  respond_while_body_read_pending ~clock:(manual_clock ()) ()

let test_respond_while_body_read_pending_untimed () =
  respond_while_body_read_pending ()

let test_body_timeout_after_streamed_response () =
  pending_response := None;
  pending_body_failed := false;
  let clock, advance = manual_clock () in
  with_server ~clock ~body_timeout:1.25 (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      ("POST /respond-later HTTP/1.1\r\n\
        host: localhost\r\n\
        content-length: 100\r\n\
        \r\n"
      ^ String.make 10 'x')
    >>= fun () ->
    let rec pending () =
      match !pending_response with
      | Some reqd -> Lwt.return reqd
      | None -> Lwt_unix.sleep 0.001 >>= pending
    in
    pending () >>= fun reqd ->
    let response_body =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create
           ~headers:(Headers.of_list [ "content-length", "4" ])
           `OK)
    in
    Body.Writer.write_string response_body "la";
    Body.Writer.flush response_body ignore;
    let head = "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nla" in
    read_exactly socket (String.length head) >>= fun first ->
    Alcotest.(check string) "first part" head first;
    Body.Writer.write_string response_body "te";
    Body.Writer.close response_body;
    read_exactly socket 2 >>= fun rest ->
    Alcotest.(check string) "rest" "te" rest;
    advance_ticks advance ~ticks:9 ~tick:0.125 >>= fun () ->
    Alcotest.(check bool) "open after 9 ticks" false (readable socket);
    advance 0.125;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "closed at the 10th tick" "" rest;
    Lwt_unix.close socket);
  Alcotest.(check bool) "request body failed" true !pending_body_failed

let test_no_timeout_configured () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun first ->
    Alcotest.(check string) "first response" hello_response first;
    Lwt_unix.sleep 0.2 >>= fun () ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun second ->
    Alcotest.(check string) "second response" hello_response second;
    Lwt_unix.close socket)

let test_timeout_must_be_positive () =
  let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  (match
     Ache_lwt.Server.create_connection_handler
       ~date:false
       ~idle_timeout:(Some 0.)
       ~request_handler
       ~error_handler
       socket
       (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
   with
  | (_ : unit Lwt.t) -> Alcotest.fail "expected Invalid_argument"
  | exception Invalid_argument _ -> ());
  Lwt_main.run (Lwt_unix.close socket)

let test_timeout_check_timing () =
  let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, 0) in
  let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  let raises f =
    match f () with
    | (_ : unit Lwt.t) -> false
    | exception Invalid_argument _ -> true
  in
  let bound =
    Ache_lwt.Server.create_connection_handler
      ~date:false
      ~config:Ache.Config.default
      ~idle_timeout:(Some 0.)
      ~head_timeout:(Some 1.)
      ~request_handler
      ~error_handler
  in
  Alcotest.(check bool)
    "bound, every option given: raises on a socket"
    true
    (raises (fun () -> bound socket addr));
  let take (h : Lwt_unix.file_descr -> Unix.sockaddr -> unit Lwt.t) = h in
  let inline =
    take
      (Ache_lwt.Server.create_connection_handler
         ~date:false
         ~idle_timeout:(Some 0.)
         ~request_handler
         ~error_handler)
  in
  Alcotest.(check bool)
    "inline: raises on a socket"
    true
    (raises (fun () -> inline socket addr));
  Lwt_main.run (Lwt_unix.close socket)

let contains s sub =
  let n = String.length sub in
  let rec go i =
    i + n <= String.length s && (String.sub s i n = sub || go (i + 1))
  in
  go 0

let test_pipelined_head_deadline () =
  with_server ~head_timeout:1.0 (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /a HTTP/1.1\r\n" >>= fun () ->
    Lwt_unix.sleep 0.7 >>= fun () ->
    write_all socket "host: x\r\n\r\nGET /b HTTP/1.1\r\n" >>= fun () ->
    Lwt_unix.sleep 0.6 >>= fun () ->
    write_all socket "host: x\r\nconnection: close\r\n\r\n" >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check bool)
      "second response is not 408"
      false
      (contains output "408");
    Lwt_unix.close socket);
  Alcotest.(check int) "no error" 0 (List.length !server_errors);
  Alcotest.(check int) "both requests served" 2 !requests_seen

let test_head_timer_cancelled () =
  let before = Lwt_engine.timer_count () in
  with_server ~head_timeout:30. (fun connect ->
    List.init 5 Fun.id
    |> Lwt_list.iter_s (fun (_ : int) ->
      connect () >>= fun socket ->
      write_all socket "GET /hello HTTP/1.1\r\nHo" >>= fun () ->
      Lwt_unix.sleep 0.05 >>= fun () ->
      Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
      read_all socket >>= fun (_ : string) -> Lwt_unix.close socket));
  let left = Lwt_engine.timer_count () - before in
  if left > 1 then Alcotest.failf "%d timers left after 5 connections" left

let check_timers_bounded
      ?idle_timeout
      ?head_timeout
      ?body_timeout
      ?write_timeout
      ?stop
      ?(response = hello_response)
      ~requests
      send
  =
  let previous = Lwt_engine.get () in
  Lwt_engine.set ~destroy:false (new Lwt_engine.select);
  let growth = ref 0 in
  Fun.protect
    ~finally:(fun () -> Lwt_engine.set previous)
    (fun () ->
       with_server
         ?idle_timeout
         ?head_timeout
         ?body_timeout
         ?write_timeout
         ?stop
         (fun connect ->
            let earlier_live_sleeper = Lwt_unix.sleep 20. in
            connect () >>= fun socket ->
            Lwt_unix.setsockopt socket Unix.TCP_NODELAY true;
            let rec get_hellos n =
              if n = 0
              then Lwt.return_unit
              else
                send socket >>= fun () ->
                read_exactly socket (String.length response) >>= fun got ->
                if got <> response
                then Alcotest.failf "unexpected response %S" got;
                get_hellos (n - 1)
            in
            get_hellos (requests / 10) >>= fun () ->
            let before = live_words () in
            get_hellos requests >>= fun () ->
            growth := live_words () - before;
            Lwt.cancel earlier_live_sleeper;
            Lwt_unix.close socket));
  if !growth > requests
  then Alcotest.failf "heap grew by %d words over %d requests" !growth requests

let test_idle_timer_bounded () =
  check_timers_bounded
    ~idle_timeout:30.
    ~response:(hello_with_hint 30)
    ~requests:10_000
    (fun socket -> write_all socket get_hello)

let test_head_timer_bounded () =
  check_timers_bounded ~head_timeout:30. ~requests:500 (fun socket ->
    write_all socket "GET /hello HTTP/1.1\r\n" >>= fun () ->
    Lwt_unix.sleep 0.001 >>= fun () ->
    write_all socket "host: localhost\r\n\r\n")

let test_body_write_timers_bounded () =
  check_timers_bounded
    ~body_timeout:30.
    ~write_timeout:30.
    ~response:"HTTP/1.1 200 OK\r\ncontent-length: 1\r\n\r\n5"
    ~requests:500
    (fun socket ->
       write_all
         socket
         "POST /count HTTP/1.1\r\nhost: localhost\r\ncontent-length: 5\r\n\r\n"
       >>= fun () ->
       Lwt_unix.sleep 0.001 >>= fun () -> write_all socket "hello")

let check_connection_timers_bounded ?stop ~connections exchange =
  let previous = Lwt_engine.get () in
  Lwt_engine.set ~destroy:false (new Lwt_engine.select);
  let growth = ref 0 in
  Fun.protect
    ~finally:(fun () -> Lwt_engine.set previous)
    (fun () ->
       (* 1100 connections one after the other: slow CI runners need more than
          the 10 s of the other tests. The test measures the heap. *)
       run ~seconds:60.0 (fun () ->
         let listening = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
         Lwt_unix.setsockopt listening Unix.SO_REUSEADDR true;
         Lwt_unix.bind listening Unix.(ADDR_INET (inet_addr_loopback, 0))
         >>= fun () ->
         Lwt_unix.listen listening 16;
         let addr = Lwt_unix.getsockname listening in
         let open_connections = ref 0 in
         let rec accept () =
           Lwt_unix.accept listening >>= fun (socket, client_addr) ->
           incr open_connections;
           Lwt.async (fun () ->
             Ache_lwt.Server.create_connection_handler
               ~date:false
               ~idle_timeout:(Some 30.)
               ~head_timeout:(Some 30.)
               ?stop
               ~request_handler
               ~error_handler
               socket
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
             let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
             Lwt_unix.connect socket addr >>= fun () ->
             Lwt_unix.sleep 0.001 >>= fun () ->
             exchange socket >>= fun () ->
             Lwt_unix.close socket >>= fun () -> exchanges (n - 1)
         in
         exchanges (connections / 10) >>= fun () ->
         let before = live_words () in
         exchanges connections >>= fun () ->
         growth := live_words () - before;
         Lwt.cancel earlier_live_sleeper;
         Lwt.cancel acceptor;
         Lwt_unix.close listening));
  if !growth > connections
  then
    Alcotest.failf
      "heap grew by %d words over %d connections"
      !growth
      connections

let test_closed_connection_timers_bounded () =
  check_connection_timers_bounded ~connections:1000 (fun socket ->
    write_all socket "GET /hello HTTP/1.1\r\n" >>= fun () ->
    Lwt_unix.sleep 0.001 >>= fun () ->
    write_all socket "host: localhost\r\nconnection: close\r\n\r\n"
    >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check string)
      "response"
      "HTTP/1.1 200 OK\r\n\
       content-length: 11\r\n\
       connection: close\r\n\
       \r\n\
       hello world"
      output;
    Lwt.return_unit)

let test_idle_connection_timers_bounded () =
  check_connection_timers_bounded ~connections:1000 (fun socket ->
    write_all socket get_hello >>= fun () ->
    let expected = hello_with_hint 30 in
    read_exactly socket (String.length expected) >|= fun response ->
    Alcotest.(check string) "response" expected response)

let test_pending_stop_bounded () =
  let stop, (_ : unit Lwt.u) = Lwt.wait () in
  check_connection_timers_bounded ~stop ~connections:1000 (fun socket ->
    write_all socket get_hello >>= fun () ->
    let expected = hello_with_hint 30 in
    read_exactly socket (String.length expected) >|= fun response ->
    Alcotest.(check string) "response" expected response);
  check_timers_bounded ~stop ~requests:10_000 (fun socket ->
    write_all socket get_hello)

let test_failing_shutdown_and_close () =
  fail_read := false;
  fail_write := false;
  fail_shutdown := true;
  closes := 0;
  Fun.protect
    ~finally:(fun () -> fail_shutdown := false)
    (fun () ->
       with_server
         ~connection_handler:(fun ~request_handler ~error_handler addr socket ->
           Test_server.create_connection_handler
             ~date:false
             ~request_handler
             ~error_handler
             addr
             socket)
         (fun connect ->
            connect () >>= fun socket ->
            write_all
              socket
              "GET /hello HTTP/1.1\r\n\
               host: localhost\r\n\
               connection: close\r\n\
               \r\n"
            >>= fun () ->
            read_all socket >>= fun output ->
            Alcotest.(check string)
              "status line"
              "HTTP/1.1 200 OK"
              (status_line output);
            Lwt_unix.close socket));
  Alcotest.(check int) "close called once" 1 !closes

let test_report_exn_raises () =
  fail_read := false;
  fail_write := false;
  closes := 0;
  with_server (fun connect ->
    connect () >>= Test_runtime.Client.create_connection >>= fun client ->
    let upgraded, resolve_upgraded = Lwt.wait () in
    let request_body =
      Test_runtime.Client.request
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
        ~response_handler:(fun response _body ->
          Lwt.wakeup_later resolve_upgraded response)
    in
    Body.Writer.close request_body;
    upgraded >>= fun (_ : Response.t) ->
    Test_runtime.Client.upgrade
      client
      (Runtime.make (module Raising) { Raising.sent = false });
    let rec until_closed () =
      if !closes > 0
      then Lwt.return_unit
      else Lwt_unix.sleep 0.01 >>= until_closed
    in
    until_closed ());
  Alcotest.(check int) "close called once" 1 !closes

let check_expired name expected promise =
  Alcotest.(check bool) name expected (not (Lwt.is_sleeping promise))

let test_timeout_expires () =
  let clock, advance = manual_clock () in
  let timer = Ache_lwt.Timeout.create ~clock 0.25 in
  Ache_lwt.Timeout.set timer;
  let expired = Ache_lwt.Timeout.expired timer in
  advance 0.125;
  check_expired "at 0.125" false expired;
  advance 0.125;
  check_expired "at 0.25" true expired

let test_timeout_set_moves_deadline () =
  let clock, advance = manual_clock () in
  let timer = Ache_lwt.Timeout.create ~clock 0.5 in
  Ache_lwt.Timeout.set timer;
  let expired = Ache_lwt.Timeout.expired timer in
  advance 0.25;
  Ache_lwt.Timeout.set timer;
  advance 0.375;
  check_expired "at 0.625" false expired;
  advance 0.125;
  check_expired "at 0.75" true expired;
  Ache_lwt.Timeout.set timer;
  let expired = Ache_lwt.Timeout.expired timer in
  advance 0.375;
  check_expired "set again, at 1.125" false expired;
  advance 0.125;
  check_expired "set again, at 1.25" true expired

let test_timeout_stop () =
  let clock, advance = manual_clock () in
  let timer = Ache_lwt.Timeout.create ~clock 0.25 in
  Ache_lwt.Timeout.set timer;
  let expired = Ache_lwt.Timeout.expired timer in
  Ache_lwt.Timeout.stop timer;
  Ache_lwt.Timeout.stop timer;
  advance 1.;
  check_expired "pending after stop" false expired;
  Ache_lwt.Timeout.set timer;
  advance 0.125;
  check_expired "set after stop, at 1.125" false expired;
  advance 0.125;
  check_expired "set after stop, at 1.25" true expired

let test_timeout_lengths () =
  let clock, advance = manual_clock () in
  let short = Ache_lwt.Timeout.create ~clock 0.125
  and long = Ache_lwt.Timeout.create ~clock 0.5 in
  Ache_lwt.Timeout.set long;
  Ache_lwt.Timeout.set short;
  let short_expired = Ache_lwt.Timeout.expired short
  and long_expired = Ache_lwt.Timeout.expired long in
  advance 0.125;
  check_expired "short at 0.125" true short_expired;
  check_expired "long at 0.125" false long_expired;
  advance 0.25;
  check_expired "long at 0.375" false long_expired;
  advance 0.125;
  check_expired "long at 0.5" true long_expired

let test_timeout_cancelled_expired () =
  let clock, advance = manual_clock () in
  let timer = Ache_lwt.Timeout.create ~clock 0.25 in
  Ache_lwt.Timeout.set timer;
  Lwt.cancel (Ache_lwt.Timeout.expired timer);
  let expired = Ache_lwt.Timeout.expired timer in
  advance 0.125;
  check_expired "after cancel, at 0.125" false expired;
  advance 0.125;
  check_expired "after cancel, at 0.25" true expired

(* A [set] of a queued timeout moves it behind the timeouts set after it was
   queued: they expire first. *)
let test_timeout_set_reorders () =
  let clock, advance = manual_clock () in
  let first = Ache_lwt.Timeout.create ~clock 0.5
  and second = Ache_lwt.Timeout.create ~clock 0.5 in
  let order = ref [] in
  let record name timer =
    Lwt.on_success (Ache_lwt.Timeout.expired timer) (fun () ->
      order := (name, clock.now ()) :: !order)
  in
  Ache_lwt.Timeout.set first;
  advance 0.125;
  Ache_lwt.Timeout.set second;
  record "second" second;
  advance 0.125;
  Ache_lwt.Timeout.set first;
  record "first" first;
  let expiries = Alcotest.(list (pair string (float 0.))) in
  advance 0.25;
  Alcotest.check expiries "at 0.5" [] (List.rev !order);
  advance 0.125;
  Alcotest.check expiries "at 0.625" [ "second", 0.625 ] (List.rev !order);
  advance 0.125;
  Alcotest.check
    expiries
    "at 0.75"
    [ "second", 0.625; "first", 0.75 ]
    (List.rev !order)

(* A timeout set over and over expires its length after the last [set]. *)
let test_timeout_set_repeatedly () =
  let clock, advance = manual_clock () in
  let timer = Ache_lwt.Timeout.create ~clock 1. in
  Ache_lwt.Timeout.set timer;
  let expired = Ache_lwt.Timeout.expired timer in
  for _ = 1 to 4 do
    advance 0.25;
    check_expired "pending while set" false expired;
    Ache_lwt.Timeout.set timer
  done;
  advance 0.875;
  check_expired "at 1.875" false expired;
  advance 0.125;
  check_expired "at 2" true expired

let test_flood_does_not_block_event_loop () =
  let flood_seconds = 2.0 in
  let batch = String.concat "" (List.init 200 (fun _ -> get_hello)) in
  let max_gap = ref 0. in
  with_server (fun connect ->
    connect () >>= fun socket ->
    let fd = Lwt_unix.unix_file_descr socket in
    Unix.clear_nonblock fd;
    let received = Atomic.make (-1) in
    let writer =
      Domain.spawn (fun () ->
        let until = Unix.gettimeofday () +. flood_seconds in
        (try
           while Unix.gettimeofday () < until do
             ignore (Unix.write_substring fd batch 0 (String.length batch))
           done
         with
        | Unix.Unix_error _ -> ());
        try Unix.shutdown fd Unix.SHUTDOWN_SEND with Unix.Unix_error _ -> ())
    in
    let (_ : unit Domain.t) =
      Domain.spawn (fun () ->
        let chunk = Bytes.create 65536 in
        let rec go total =
          match Unix.read fd chunk 0 (Bytes.length chunk) with
          | 0 -> total
          | n -> go (total + n)
          | exception Unix.Unix_error _ -> total
        in
        Atomic.set received (go 0))
    in
    let flooding = ref true in
    let rec ticker last =
      Lwt_unix.sleep 0.01 >>= fun () ->
      let now = Unix.gettimeofday () in
      max_gap := Float.max !max_gap (now -. last);
      if !flooding then ticker now else Lwt.return_unit
    in
    let ticking = ticker (Unix.gettimeofday ()) in
    Lwt_unix.sleep flood_seconds >>= fun () ->
    flooding := false;
    ticking >>= fun () ->
    let rec drained () =
      if Atomic.get received >= 0
      then Lwt.return_unit
      else Lwt_unix.sleep 0.01 >>= drained
    in
    drained () >>= fun () ->
    Domain.join writer;
    if Atomic.get received = 0 then Alcotest.fail "no response";
    Lwt_unix.close socket);
  if !requests_seen = 0 then Alcotest.fail "no request served";
  if !max_gap > 1.0 then Alcotest.failf "event loop blocked for %.3f s" !max_gap

(* The first connection streams until the second one is served. *)
let test_stream_does_not_block_event_loop () =
  fail_read := false;
  fail_write := false;
  let served = ref false
  and starved = ref false in
  let streaming, start_streaming = Lwt.wait () in
  let request_handler addr reqd =
    if (Request_descriptor.request reqd).target <> "/stream"
    then request_handler addr reqd
    else
      let body =
        Request_descriptor.respond_with_streaming reqd (Response.create `OK)
      in
      let until = Unix.gettimeofday () +. 3. in
      let rec loop () =
        starved := Unix.gettimeofday () > until;
        if !served || !starved
        then Body.Writer.close body
        else (
          Body.Writer.write_string body "x";
          Body.Writer.flush body (function
            | `Written -> loop ()
            | `Closed -> ()))
      in
      Lwt.wakeup_later start_streaming ();
      loop ()
  in
  Fun.protect
    ~finally:(fun () -> instant_socket := None)
    (fun () ->
       with_server
         ~connection_handler:
           (fun
             ~request_handler:_ ~error_handler socket addr ->
           if Option.is_none !instant_socket then instant_socket := Some socket;
           Test_server.create_connection_handler
             ~date:false
             ~idle_timeout:None
             ~request_handler
             ~error_handler
             socket
             addr)
         (fun connect ->
            connect () >>= fun first ->
            settle () >>= fun () ->
            connect () >>= fun second ->
            write_all
              first
              "GET /stream HTTP/1.1\r\n\
               host: localhost\r\n\
               connection: close\r\n\
               \r\n"
            >>= fun () ->
            streaming >>= fun () ->
            write_all second get_hello >>= fun () ->
            read_exactly second (String.length hello_response)
            >>= fun response ->
            served := true;
            Alcotest.(check string) "second connection" hello_response response;
            Alcotest.(check bool) "served after the stream" false !starved;
            read_all first >>= fun (_ : string) ->
            Lwt_unix.close first >>= fun () -> Lwt_unix.close second))

let test_timeout_create_must_be_positive () =
  List.iter
    (fun seconds ->
       match Ache_lwt.Timeout.create seconds with
       | (_ : Ache_lwt.Timeout.t) -> Alcotest.failf "accepted %g" seconds
       | exception Invalid_argument _ -> ())
    [ 0.; -1.; Float.nan ]

let stray_outcome client =
  let result, resolve = Lwt.wait () in
  let finish r = if Lwt.is_sleeping result then Lwt.wakeup_later resolve r in
  let writer =
    Ache_lwt.Client.request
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
  result

let test_stray_bytes_on_idle_connection () =
  let port, server = stray_server (List.map snd stray_cases) in
  List.iter
    (fun (name, _) ->
       Lwt_main.run
         (Lwt_unix.with_timeout 10.0 (fun () ->
            let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
            Lwt.bind
              (Lwt_unix.connect
                 socket
                 (Unix.ADDR_INET (Unix.inet_addr_loopback, port)))
              (fun () ->
                 Lwt.bind (Ache_lwt.Client.create_connection socket)
                 @@ fun client ->
                 Lwt.bind (stray_outcome client) @@ fun first ->
                 Alcotest.(check string) (name ^ ": first") "200 ok" first;
                 (* The stray bytes arrive while this thread does not run the
                    read loop. *)
                 Unix.sleepf 0.2;
                 Lwt.bind (stray_outcome client) @@ fun second ->
                 Alcotest.(check string)
                   (name ^ ": second")
                   "Connection_closed"
                   second;
                 Ache_lwt.Client.shutdown client)));
       ())
    stray_cases;
  Alcotest.(check (list string))
    "second requests not sent"
    (List.map (fun _ -> "") stray_cases)
    (Domain.join server)

let slow_request = "GET /slow HTTP/1.1\r\nhost: localhost\r\n\r\n"

let rec until_slow () =
  match !slow_reqd with
  | Some reqd -> Lwt.return reqd
  | None -> Lwt_unix.sleep 0.005 >>= until_slow

let respond_done reqd =
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "4" ]) `OK)
    "done"

let test_drain_finishes_request () =
  slow_reqd := None;
  let stop, stop_now = Lwt.wait () in
  with_server ~stop ~grace:5. (fun connect ->
    connect () >>= fun socket ->
    write_all socket (slow_request ^ get_hello) >>= until_slow >>= fun reqd ->
    Lwt.wakeup_later stop_now ();
    Lwt_unix.sleep 0.1 >>= fun () ->
    respond_done reqd;
    read_all socket >>= fun output ->
    Alcotest.(check bool)
      "connection: close"
      true
      (contains output "\r\nconnection: close\r\n");
    Alcotest.(check bool)
      "200 with its body, then end of input"
      true
      (String.starts_with ~prefix:"HTTP/1.1 200 OK\r\n" output
      && String.ends_with ~suffix:"\r\n\r\ndone" output);
    Lwt_unix.close socket);
  Alcotest.(check int) "pipelined request not served" 1 !requests_seen;
  check_server_sockets_closed ()

let test_drain_idle () =
  let stop, stop_now = Lwt.wait () in
  with_server
    ~clock:(fst (manual_clock ()))
    ~stop
    (fun connect ->
       connect () >>= fun fresh ->
       connect () >>= fun used ->
       write_all used get_hello >>= fun () ->
       read_exactly used (String.length hello_response) >>= fun first ->
       Alcotest.(check string) "keep-alive response" hello_response first;
       Lwt_unix.sleep 0.05 >>= fun () ->
       Lwt.wakeup_later stop_now ();
       read_all fresh >>= fun fresh_output ->
       read_all used >>= fun used_output ->
       Alcotest.(check string) "new connection: nothing written" "" fresh_output;
       Alcotest.(check string) "keep-alive: nothing more" "" used_output;
       Lwt_unix.close fresh >>= fun () -> Lwt_unix.close used);
  Alcotest.(check int) "no error" 0 (List.length !server_errors);
  check_server_sockets_closed ()

let test_drain_grace_cancels () =
  slow_reqd := None;
  let stop, stop_now = Lwt.wait () in
  let clock, advance = manual_clock () in
  let served = ref [] in
  let connection_handler ~request_handler ~error_handler addr socket =
    let p =
      Ache_lwt.Server.create_connection_handler
        ~clock
        ~stop
        ~grace:0.25
        ~request_handler
        ~error_handler
        addr
        socket
    in
    served := p :: !served;
    p
  in
  with_server ~connection_handler (fun connect ->
    connect () >>= fun socket ->
    write_all socket slow_request >>= until_slow
    >>= fun (_ : Request_descriptor.t) ->
    Lwt.wakeup_later stop_now ();
    settle () >>= fun () ->
    advance (0.25 -. step);
    settle () >>= fun () ->
    Alcotest.(check bool) "open 1/64 s before the grace" false (readable socket);
    advance step;
    read_all_or_reset socket >>= fun output ->
    Alcotest.(check string) "closed at the grace, no response" "" output;
    Lwt.pick
      [ (Lwt.join !served >|= fun () -> true)
      ; (Lwt_unix.sleep 2.0 >|= fun () -> false)
      ]
    >>= fun ended ->
    Alcotest.(check bool) "server ended within 2 s" true ended;
    Lwt_unix.close socket);
  check_server_sockets_closed ();
  (* The handler responds after the connection was cancelled. *)
  respond_done (Option.get !slow_reqd)

let test_handler_after_stop () =
  with_server ~stop:Lwt.return_unit (fun connect ->
    connect () >>= fun socket ->
    Lwt.catch
      (fun () -> write_all socket get_hello)
      (fun (_ : exn) -> Lwt.return_unit)
    >>= fun () ->
    read_all_or_reset socket >>= fun output ->
    Alcotest.(check string) "no response" "" output;
    Lwt_unix.close socket);
  Alcotest.(check int) "request handler not called" 0 !requests_seen;
  check_server_sockets_closed ()

let drain_grace_session hold ~after_grace =
  ws_hold := hold;
  let stop, stop_now = Lwt.wait () in
  let served = ref [] in
  let connection_handler ~request_handler ~error_handler socket addr =
    let p =
      Ache_lwt.Server.create_connection_handler
        ~date:false
        ~stop
        ~grace:0.2
        ~request_handler
        ~error_handler
        socket
        addr
    in
    served := p :: !served;
    p
  in
  Fun.protect
    ~finally:(fun () -> ws_hold := Lwt.return_unit)
    (fun () ->
       with_server ~connection_handler (fun connect ->
         connect () >>= fun socket ->
         write_all socket (ws_handshake "/ws-hold") >>= fun () ->
         read_head socket >>= fun head ->
         Alcotest.(check string) "101" ws_101 head;
         Lwt.wakeup_later stop_now ();
         read_ws_frame socket >>= fun close ->
         Alcotest.(check (pair int string))
           "close 1001"
           (0x88, "\x03\xe9")
           close;
         Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
         read_all socket >>= fun rest ->
         Alcotest.(check string) "then end of input" "" rest;
         Alcotest.(check bool)
           "the session runs until the grace"
           true
           (Lwt.is_sleeping hold);
         Lwt.pick
           [ (Lwt.join !served >|= fun () -> true)
           ; (Lwt_unix.sleep 2.0 >|= fun () -> false)
           ]
         >>= fun ended ->
         Alcotest.(check bool) "the connection ended" true ended;
         after_grace ();
         Lwt_unix.close socket));
  check_server_sockets_closed ()

let test_drain_grace_cancels_session () =
  let hold = fst (Lwt.task ()) in
  drain_grace_session hold ~after_grace:(fun () ->
    Alcotest.(check bool)
      "the grace cancelled the session"
      true
      (Lwt.state hold = Lwt.Fail Lwt.Canceled))

let test_drain_grace_leaves_session () =
  let hold = fst (Lwt.wait ()) in
  drain_grace_session hold ~after_grace:(fun () ->
    Alcotest.(check bool) "the session still waits" true (Lwt.is_sleeping hold))

let test_drain_websocket () =
  let ended = wait_ws_end () in
  let stop, stop_now = Lwt.wait () in
  with_server ~stop ~grace:5. (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    Lwt.wakeup_later stop_now ();
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1001" (0x88, "\x03\xe9") close;
    (* A drain closes at once, without waiting for the client's close frame:
       sending one could meet a closed socket and a reset. *)
    Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    ended >>= fun (_ : (string, exn) result) -> Lwt_unix.close socket);
  check_server_sockets_closed ()

let free_port () =
  let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Fun.protect
    ~finally:(fun () -> Unix.close socket)
    (fun () ->
       Unix.bind socket Unix.(ADDR_INET (inet_addr_loopback, 0));
       match Unix.getsockname socket with
       | ADDR_INET (_, port) -> port
       | ADDR_UNIX _ -> assert false)

let connect_to addr =
  let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Lwt_unix.connect socket addr >|= fun () -> socket

let test_server_run_websocket_session_exception () =
  let errors = ref [] in
  let stop, stop_now = Lwt.wait () in
  let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, free_port ()) in
  run (fun () ->
    let server =
      Ache_lwt.Server.run
        ~date:false
        ~stop
        ~on_error:(fun exn -> errors := exn :: !errors)
        ~request_handler
        ~error_handler
        addr
    in
    connect_to addr >>= fun socket ->
    write_all socket (ws_handshake "/ws-raise") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    read_ws_frame socket >>= fun close ->
    Alcotest.(check (pair int string)) "close 1011" (0x88, "\x03\xf3") close;
    write_all socket (ws_frame 0x8 "\x03\xf3") >>= fun () ->
    read_all socket >>= fun (_ : string) ->
    Lwt_unix.close socket >>= fun () ->
    Lwt.wakeup_later stop_now ();
    server);
  Alcotest.(check bool)
    "on_error gets the session's exception"
    true
    (!errors = [ Ws_session_failed ])

let test_server_run_stop () =
  slow_reqd := None;
  requests_seen := 0;
  let on_error_called = ref [] in
  let stop, stop_now = Lwt.wait () in
  let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, free_port ()) in
  run (fun () ->
    let server =
      Ache_lwt.Server.run
        ~clock:(fst (manual_clock ()))
        ~date:false
        ~idle_timeout:None
        ~stop
        ~grace:2.0
        ~on_error:(fun exn -> on_error_called := exn :: !on_error_called)
        ~request_handler
        ~error_handler
        addr
    in
    connect_to addr >>= fun idle ->
    write_all idle get_hello >>= fun () ->
    read_exactly idle (String.length hello_response) >>= fun first ->
    Alcotest.(check string) "idle: response" hello_response first;
    connect_to addr >>= fun busy ->
    write_all busy slow_request >>= until_slow >>= fun reqd ->
    Lwt.wakeup_later stop_now ();
    read_all idle >>= fun rest ->
    Alcotest.(check string) "idle: end of input" "" rest;
    Alcotest.(check bool)
      "run waits for the busy connection"
      true
      (Lwt.is_sleeping server);
    respond_done reqd;
    read_all busy >>= fun output ->
    Alcotest.(check bool)
      "busy: response with connection: close"
      true
      (contains output "\r\nconnection: close\r\n"
      && String.ends_with ~suffix:"\r\n\r\ndone" output);
    Lwt_unix.close idle >>= fun () ->
    Lwt_unix.close busy >>= fun () ->
    server >>= fun () ->
    Lwt.catch
      (fun () ->
         connect_to addr >>= fun socket ->
         Lwt_unix.close socket >>= fun () ->
         Alcotest.fail "a connection was accepted after stop")
      (function
        | Unix.Unix_error (Unix.ECONNREFUSED, _, _) -> Lwt.return_unit
        | exn -> Lwt.fail exn));
  Alcotest.(check int) "on_error not called" 0 (List.length !on_error_called);
  Alcotest.(check int) "requests served" 2 !requests_seen

let test_server_run_stop_while_connecting () =
  let stop, stop_now = Lwt.wait () in
  let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, free_port ()) in
  let finished = Atomic.make false in
  let connector () =
    Domain.spawn (fun () ->
      while not (Atomic.get finished) do
        let socket = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
        (try Unix.connect socket addr with Unix.Unix_error _ -> ());
        Unix.close socket
      done)
  in
  let returned =
    run (fun () ->
      let server =
        Ache_lwt.Server.run
          ~date:false
          ~stop
          ~grace:2.0
          ~on_error:ignore
          ~request_handler
          ~error_handler
          addr
      in
      let connectors = List.init 4 (fun _ -> connector ()) in
      Lwt_unix.sleep 0.2 >>= fun () ->
      Lwt.wakeup stop_now ();
      Lwt.pick
        [ (server >|= fun () -> true)
        ; (Lwt_unix.sleep 3.0 >|= fun () -> false)
        ]
      >|= fun returned ->
      Atomic.set finished true;
      List.iter Domain.join connectors;
      returned)
  in
  Alcotest.(check bool) "run returned" true returned

let test_server_run_timeout_must_be_positive () =
  match
    Ache_lwt.Server.run
      ~grace:0.
      ~on_error:ignore
      ~request_handler
      ~error_handler
      (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
  with
  | (_ : unit Lwt.t) -> Alcotest.fail "expected Invalid_argument"
  | exception Invalid_argument _ -> ()

let test_server_run_error_handler_exception () =
  let stop, stop_now = Lwt.wait () in
  let listening, listen = Lwt.wait () in
  let failed, fail = Lwt.wait () in
  let error_handler (_ : Unix.sockaddr) ?request:_ _ _ = failwith "boom" in
  run (fun () ->
    let server =
      Ache_lwt.Server.run
        ~date:false
        ~stop
        ~on_listen:(Lwt.wakeup listen)
        ~on_error:(fun exn -> Lwt.wakeup_later fail exn)
        ~request_handler
        ~error_handler
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    in
    listening >>= connect_to >>= fun socket ->
    write_all socket "BAD\r\n\r\n" >>= fun () ->
    Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
    failed >>= fun exn ->
    Alcotest.(check string)
      "on_error gets the error_handler exception"
      (Printexc.to_string (Failure "boom"))
      (Printexc.to_string exn);
    Lwt_unix.close socket >>= fun () ->
    Lwt.wakeup stop_now ();
    server)

module Read_raises = struct
  include Echo

  let read _ _ ~off:_ ~len:_ = failwith "read"
  let report_exn _ _ = failwith "boom"
end

module Write_raises = struct
  include Echo

  let report_write_result _ _ = failwith "write"
  let report_exn _ _ = failwith "boom"
end

let test_server_run_upgraded_report_exn_exception engine () =
  let stop, stop_now = Lwt.wait () in
  let listening, listen = Lwt.wait () in
  let failed, fail = Lwt.wait () in
  let request_handler (_ : Unix.sockaddr) reqd =
    Request_descriptor.respond_with_upgrade reqd Headers.empty (engine ())
  in
  run (fun () ->
    let server =
      Ache_lwt.Server.run
        ~date:false
        ~stop
        ~on_listen:(Lwt.wakeup listen)
        ~on_error:(fun exn -> Lwt.wakeup_later fail exn)
        ~request_handler
        ~error_handler
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    in
    listening >>= connect_to >>= fun socket ->
    write_all
      socket
      "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nx"
    >>= fun () ->
    failed >>= fun exn ->
    Alcotest.(check string)
      "on_error gets the report_exn exception"
      (Printexc.to_string (Failure "boom"))
      (Printexc.to_string exn);
    Lwt_unix.close socket >>= fun () ->
    Lwt.wakeup stop_now ();
    server)

let test_connection_handler_resolves_after_error_handler_exception () =
  let server, client = Lwt_unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let error_handler (_ : Unix.sockaddr) ?request:_ _ _ = failwith "boom" in
  run (fun () ->
    let handler =
      Ache_lwt.Server.create_connection_handler
        ~date:false
        ~request_handler
        ~error_handler
        server
        (Unix.ADDR_UNIX "")
    in
    write_all client "BAD\r\n\r\n" >>= fun () ->
    Lwt_unix.shutdown client Unix.SHUTDOWN_SEND;
    handler >>= fun () -> Lwt_unix.close client)

let inet_port = function
  | Unix.ADDR_INET (_, port) -> port
  | ADDR_UNIX _ -> Alcotest.fail "not an Internet address"

let test_server_run_on_listen () =
  let stop, stop_now = Lwt.wait () in
  let listening, listen = Lwt.wait () in
  run (fun () ->
    let server =
      Ache_lwt.Server.run
        ~date:false
        ~idle_timeout:None
        ~stop
        ~on_listen:(Lwt.wakeup listen)
        ~on_error:raise
        ~request_handler
        ~error_handler
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    in
    listening >>= fun addr ->
    Alcotest.(check bool) "port picked" true (inet_port addr <> 0);
    connect_to addr >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun response ->
    Alcotest.(check string) "response" hello_response response;
    Lwt_unix.close socket >>= fun () ->
    Lwt.wakeup stop_now ();
    server)

let test_server_run_reuse_port () =
  let stop, stop_now = Lwt.wait () in
  let first, listen_first = Lwt.wait () in
  let second, listen_second = Lwt.wait () in
  let start on_listen addr =
    Ache_lwt.Server.run
      ~date:false
      ~idle_timeout:None
      ~reuse_port:true
      ~stop
      ~on_listen
      ~on_error:raise
      ~request_handler
      ~error_handler
      addr
  in
  run (fun () ->
    let server_a =
      start
        (Lwt.wakeup listen_first)
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    in
    first >>= fun addr ->
    let server_b = start (Lwt.wakeup listen_second) addr in
    Lwt.choose
      [ second; (server_b >>= fun () -> Alcotest.fail "the second run ended") ]
    >>= fun addr_b ->
    Alcotest.(check int) "same port" (inet_port addr) (inet_port addr_b);
    connect_to addr >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun response ->
    Alcotest.(check string) "response" hello_response response;
    Lwt_unix.close socket >>= fun () ->
    Lwt.wakeup stop_now ();
    server_a >>= fun () -> server_b)

let test_server_run_tcp_nodelay ?tcp_nodelay expected () =
  let stop, stop_now = Lwt.wait () in
  let listening, listen = Lwt.wait () in
  let server_port = ref 0 in
  let request_handler client reqd =
    let body =
      string_of_bool
        (accepted_socket_nodelay
           ~server_port:!server_port
           ~client_port:(inet_port client))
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
  let expected =
    let body = string_of_bool expected in
    Printf.sprintf
      "HTTP/1.1 200 OK\r\ncontent-length: %d\r\nconnection: close\r\n\r\n%s"
      (String.length body)
      body
  in
  run (fun () ->
    let server =
      Ache_lwt.Server.run
        ~date:false
        ?tcp_nodelay
        ~stop
        ~on_listen:(Lwt.wakeup listen)
        ~on_error:raise
        ~request_handler
        ~error_handler
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    in
    listening >>= fun addr ->
    server_port := inet_port addr;
    connect_to addr >>= fun socket ->
    write_all
      socket
      "GET / HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
    >>= fun () ->
    read_all socket >>= fun response ->
    Alcotest.(check string) "response" expected response;
    Lwt_unix.close socket >>= fun () ->
    Lwt.wakeup stop_now ();
    server)

let test_grace_must_be_positive () =
  let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  (match
     Ache_lwt.Server.create_connection_handler
       ~grace:0.
       ~request_handler
       ~error_handler
       socket
       (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
   with
  | (_ : unit Lwt.t) -> Alcotest.fail "expected Invalid_argument"
  | exception Invalid_argument _ -> ());
  Lwt_main.run (Lwt_unix.close socket)

let count_request ?(target = "/count") length =
  Printf.sprintf
    "POST %s HTTP/1.1\r\n\
     host: localhost\r\n\
     connection: close\r\n\
     content-length: %d\r\n\
     \r\n"
    target
    length

(* The server lingers after its response (RFC 9112 9.6): the trickle does not
   make it reset the connection, so the response always arrives. *)
let test_body_trickle_times_out () =
  List.iter
    (fun (target, expected) ->
       body_cut := false;
       let clock, advance = manual_clock () in
       with_server ~clock ~body_timeout:1.25 (fun connect ->
         connect () >>= fun socket ->
         write_all socket (count_request ~target 100) >>= fun () ->
         let rec trickle n =
           if n = 0
           then Lwt.return_unit
           else
             write_all socket "b" >>= fun () ->
             settle () >>= fun () ->
             advance 0.125;
             settle () >>= fun () -> trickle (n - 1)
         in
         trickle 9 >>= fun () ->
         Alcotest.(check bool)
           (target ^ ": body read after 9 ticks")
           false
           !body_cut;
         let rec drip () =
           write_all socket "b" >>= fun () -> Lwt_unix.sleep 0.05 >>= drip
         in
         let writer = Lwt.catch drip (fun (_ : exn) -> Lwt.return_unit) in
         settle () >>= fun () ->
         advance 0.125;
         read_all socket >>= fun output ->
         Alcotest.(check bool)
           (target ^ ": " ^ expected)
           true
           (String.starts_with ~prefix:expected output);
         Lwt.cancel writer;
         Lwt_unix.close socket);
       Alcotest.(check bool) (target ^ ": on_error") true !body_cut)
    [ "/count", "HTTP/1.1 408 Request Timeout\r\n"
    ; "/count-started", "HTTP/1.1 200 OK\r\n"
    ]

(* Each tick of the body clock wakes up half a tick late: the 1.25 s
   [body_timeout] still runs out by 1.375 s, a tenth late. *)
let test_body_timeout_late_ticks () =
  let clock, advance = manual_clock () in
  with_server ~clock ~body_timeout:1.25 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (count_request 100) >>= fun () ->
    settle () >>= fun () ->
    advance_ticks advance ~ticks:6 ~tick:0.1875 >>= fun () ->
    Alcotest.(check bool) "open at 1.125 s" false (readable socket);
    advance 0.1875;
    settle () >>= fun () ->
    Alcotest.(check bool) "answered at 1.3125 s" true (readable socket);
    read_all socket >>= fun output ->
    Alcotest.(check bool)
      "408 at 1.3125 s"
      true
      (String.starts_with ~prefix:"HTTP/1.1 408 Request Timeout\r\n" output);
    Lwt_unix.close socket)

let response_408 = "HTTP/1.1 408 Request Timeout\r\nconnection: close\r\n\r\n"

let server_open () =
  List.exists (fun s -> Lwt_unix.state s <> Lwt_unix.Closed) !server_sockets

(* 1 KiB every 10 ms of real time, from after the 408, until a write fails. *)
let send_after_408 socket =
  let chunk = String.make 1024 'b' in
  let rec send () =
    Lwt_unix.sleep 0.01 >>= fun () -> write_all socket chunk >>= send
  in
  Lwt.catch send (fun (_ : exn) -> Lwt.return_unit)

(* A client that keeps sending after the 408 reads all of it, then the end of
   input. Without [idle_timeout] the server lingers 2 s after its output ends,
   then closes, though the client still sends. *)
let test_body_timeout_linger () =
  body_cut := false;
  let clock, advance = manual_clock () in
  with_server ~clock ~body_timeout:1.25 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (count_request 100_000_000) >>= fun () ->
    settle () >>= fun () ->
    advance_ticks advance ~ticks:10 ~tick:0.125 >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check string) "408, then the end of input" response_408 output;
    let writer = send_after_408 socket in
    settle () >>= fun () ->
    advance 1.875;
    settle () >>= fun () ->
    Alcotest.(check bool) "open at 1.875" true (server_open ());
    Alcotest.(check bool) "client still sends" true (Lwt.is_sleeping writer);
    advance 0.125;
    writer >>= fun () ->
    check_server_sockets_closed ();
    Lwt_unix.close socket);
  Alcotest.(check bool) "on_error" true !body_cut

(* With [idle_timeout], the linger ends [idle_timeout] after the server's output
   ends, though the client still sends. *)
let test_linger_ends_at_idle_timeout () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:0.5 ~body_timeout:1.25 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (count_request 100_000_000) >>= fun () ->
    settle () >>= fun () ->
    advance_ticks advance ~ticks:10 ~tick:0.125 >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check string) "408, then the end of input" response_408 output;
    let writer = send_after_408 socket in
    settle () >>= fun () ->
    advance (0.5 -. step);
    settle () >>= fun () ->
    Alcotest.(check bool) "open 1/64 s before 0.5" true (server_open ());
    Alcotest.(check bool) "client still sends" true (Lwt.is_sleeping writer);
    advance step;
    writer >>= fun () ->
    check_server_sockets_closed ();
    Lwt_unix.close socket)

(* The server closes a connection the client kept open, while a request the
   client pipelined is unread: the server lingers, so the client gets the whole
   response and the end of input, not a reset (decision 0023). The small receive
   buffer keeps the response in flight when the server closes. *)
let test_server_close_lingers () =
  with_server (fun connect ->
    (* The receive buffer is set before connecting: set after, it stalls the
       transfer. *)
    connect () >>= fun probe ->
    let addr = Lwt_unix.getpeername probe in
    Lwt_unix.close probe >>= fun () ->
    let socket = Lwt_unix.socket PF_INET SOCK_STREAM 0 in
    Lwt_unix.setsockopt_int socket SO_RCVBUF 4096;
    Lwt_unix.connect socket addr >>= fun () ->
    write_all socket "GET /big-close HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    Lwt_unix.sleep 0.2 >>= fun () ->
    write_all socket "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    Lwt_unix.sleep 0.1 >>= fun () ->
    let buf = Bytes.create 65536 in
    let rec loop n =
      Lwt.catch
        (fun () ->
           Lwt_unix.read socket buf 0 65536 >>= function
           | 0 -> Lwt.return (n, "end of input")
           | k -> loop (n + k))
        (function
          | Unix.Unix_error (e, _, _) -> Lwt.return (n, Unix.error_message e)
          | exn -> Lwt.reraise exn)
    in
    loop 0 >>= fun (received, ending) ->
    Alcotest.(check string) "ending" "end of input" ending;
    Alcotest.(check bool) "whole body" true (received > big_close_size);
    Lwt_unix.close socket)

(* A [Connection: close] request read whole leaves nothing the client may still
   send: the server does not linger (decision 0023). The connection ends though
   the client keeps its socket open, long before [idle_timeout]. *)
let test_no_linger_after_whole_request () =
  let served = ref [] in
  let connection_handler ~request_handler ~error_handler addr socket =
    let p =
      Ache_lwt.Server.create_connection_handler
        ~idle_timeout:(Some 30.)
        ~request_handler
        ~error_handler
        addr
        socket
    in
    served := p :: !served;
    p
  in
  with_server ~connection_handler (fun connect ->
    connect () >>= fun socket ->
    write_all
      socket
      "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
    >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check bool)
      "200, then the end of input"
      true
      (String.starts_with ~prefix:"HTTP/1.1 200 OK\r\n" output);
    Lwt.pick
      [ (Lwt.join !served >|= fun () -> true)
      ; (Lwt_unix.sleep 1.0 >|= fun () -> false)
      ]
    >>= fun resolved ->
    Alcotest.(check bool)
      "the connection ends without the client's FIN"
      true
      resolved;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

(* A client that reads a closing response and then ends its output ends the
   linger at once, long before [idle_timeout]. *)
let test_linger_ends_at_end_of_input () =
  with_server
    ~clock:(fst (manual_clock ()))
    ~idle_timeout:30.
    (fun connect ->
       connect () >>= fun socket ->
       write_all
         socket
         "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
       >>= fun () ->
       read_all socket >>= fun output ->
       Alcotest.(check bool)
         "200"
         true
         (String.starts_with ~prefix:"HTTP/1.1 200 OK\r\n" output);
       Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND;
       Lwt_unix.close socket);
  check_server_sockets_closed ()

(* 2100 bytes every 8 ticks of 0.125 s, 6 times: 6 s in all, more than the 1.25
   s [body_timeout]. *)
let test_body_progress_not_timed_out () =
  body_cut := false;
  let clock, advance = manual_clock () in
  with_server ~clock ~body_timeout:1.25 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (count_request 12_600) >>= fun () ->
    let chunk = String.make 2_100 'b' in
    let rec until_received bytes =
      if !count_received >= bytes
      then Lwt.return_unit
      else Lwt_unix.sleep 0.001 >>= fun () -> until_received bytes
    in
    let rec send n =
      if n = 0
      then Lwt.return_unit
      else
        settle () >>= fun () ->
        advance_ticks advance ~ticks:8 ~tick:0.125 >>= fun () ->
        write_all socket chunk >>= fun () ->
        until_received ((7 - n) * 2_100) >>= fun () -> send (n - 1)
    in
    send 6 >>= fun () ->
    read_all_or_reset socket >>= fun output ->
    Alcotest.(check bool)
      "200 with the byte count"
      true
      (String.starts_with ~prefix:"HTTP/1.1 200 OK\r\n" output
      && String.ends_with ~suffix:"\r\n\r\n12600" output);
    Lwt_unix.close socket);
  Alcotest.(check bool) "no on_error" false !body_cut

(* The server's socket stays unwritable: its write waits for the client. *)
let until_server_blocked () =
  let writable () =
    List.exists
      (fun socket ->
         match Unix.select [] [ Lwt_unix.unix_file_descr socket ] [] 0. with
         | _, [], _ -> false
         | _ -> true)
      !server_sockets
  in
  let rec poll unwritable =
    if unwritable >= 5
    then Lwt.return_unit
    else
      Lwt_unix.sleep 0.01 >>= fun () ->
      poll (if !server_sockets = [] || writable () then 0 else unwritable + 1)
  in
  poll 0

let test_write_timeout () =
  let flushed, resolve_flushed = Lwt.wait () in
  stream_flush_closed := Some resolve_flushed;
  let manual, advance = manual_clock () in
  let wakes = ref [] in
  let clock =
    { manual with
      Ache_lwt.Clock.sleep =
        (fun seconds ->
          wakes := (manual.now () +. seconds) :: !wakes;
          manual.sleep seconds)
    }
  in
  with_server ~clock ~write_timeout:0.25 (fun connect ->
    connect () >>= fun socket ->
    Lwt_unix.setsockopt_int socket Unix.SO_RCVBUF 4096;
    write_all socket "GET /stream HTTP/1.1\r\nhost: localhost\r\n\r\n"
    >>= fun () ->
    until_server_blocked () >>= fun () ->
    Alcotest.(check (list (float 0.)))
      "the write clock wakes at write_timeout"
      [ 0.25 ]
      (List.sort_uniq compare !wakes);
    advance (0.25 -. step);
    settle () >>= fun () ->
    Alcotest.(check bool)
      "flush waits 1/64 s before write_timeout"
      true
      (Lwt.is_sleeping flushed);
    (* Bytes that the kernel moves after the probe restart the write clock. *)
    let rec until_flushed () =
      if not (Lwt.is_sleeping flushed)
      then Lwt.return_unit
      else if manual.now () > 1.5
      then Alcotest.failf "flush still waits at %.3f s" (manual.now ())
      else (
        advance step;
        settle () >>= until_flushed)
    in
    until_flushed () >>= fun () -> Lwt_unix.close socket);
  check_server_sockets_closed ()

let reset socket =
  Lwt_unix.setsockopt_optint socket Unix.SO_LINGER (Some 0);
  Lwt_unix.close socket

let check_no_exn () =
  List.iter
    (function
      | `Exn exn ->
        Alcotest.failf "error_handler got %s" (Printexc.to_string exn)
      | _ -> ())
    !server_errors;
  check_server_sockets_closed ()

let test_reset_while_read_waits () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    settle () >>= fun () -> reset socket);
  check_no_exn ()

(* The connection handler starts when [before] resolves. *)
let with_late_handler before f =
  with_server
    ~connection_handler:(fun ~request_handler ~error_handler socket addr ->
      before socket >>= fun () ->
      Ache_lwt.Server.create_connection_handler
        ~date:false
        ~request_handler
        ~error_handler
        socket
        addr)
    f;
  check_no_exn ()

let test_reset_before_read () =
  with_late_handler Lwt_unix.wait_read (fun connect ->
    connect () >>= fun socket ->
    settle () >>= fun () -> reset socket)

let test_read_closed_descriptor () =
  with_late_handler Lwt_unix.close (fun connect ->
    connect () >>= fun socket ->
    read_all socket >>= fun (_ : string) -> Lwt_unix.close socket)

(* An interim response: the request still waits for its response, so an
   exception from the write would reach [error_handler]. *)
let with_interim_write ~size before after =
  slow_reqd := None;
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket slow_request >>= until_slow >>= fun reqd ->
    before socket >>= fun () ->
    Request_descriptor.respond_with_informational
      reqd
      (Response.create
         ~headers:(Headers.of_list [ "x-fill", String.make size 'x' ])
         (`Code 103));
    after socket);
  check_no_exn ()

let test_reset_before_write () =
  with_interim_write
    ~size:1
    (fun socket -> reset socket >>= settle)
    (fun _ -> Lwt.return_unit)

let test_reset_while_write_waits () =
  with_interim_write
    ~size:ws_blocked_size
    (fun socket ->
       Lwt_unix.setsockopt_int socket SO_RCVBUF 4096;
       List.iter
         (fun socket -> Lwt_unix.setsockopt_int socket SO_SNDBUF 4096)
         !server_sockets;
       Lwt.return_unit)
    (fun socket -> until_server_blocked () >>= fun () -> reset socket)

let test_write_closed_descriptor () =
  with_interim_write
    ~size:1
    (fun _ -> Lwt_list.iter_s Lwt_unix.close !server_sockets)
    Lwt_unix.close

(* The write clock stops when the output is written: the time until the next
   write that blocks does not count. *)
let test_write_timeout_restarts_after_drain () =
  slow_reqd := None;
  fail_read := false;
  fail_write := false;
  let write_timeout = 0.25 in
  let clock, advance = manual_clock () in
  Fun.protect
    ~finally:(fun () -> write_gate := Lwt.return)
    (fun () ->
       with_server
         ~connection_handler:(fun ~request_handler ~error_handler socket addr ->
           Test_server.create_connection_handler
             ~clock
             ~date:false
             ~idle_timeout:None
             ~write_timeout:(Some write_timeout)
             ~request_handler
             ~error_handler
             socket
             addr)
         (fun connect ->
            connect () >>= fun socket ->
            write_all socket slow_request >>= until_slow >>= fun reqd ->
            let body =
              Request_descriptor.respond_with_streaming
                reqd
                (Response.create
                   ~headers:(Headers.of_list [ "content-length", "2" ])
                   `OK)
            in
            settle () >>= fun () ->
            let write_blocked s =
              let gate, open_gate = Lwt.wait () in
              (write_gate := fun () -> gate);
              let flushed, resolve = Lwt.wait () in
              Body.Writer.write_string body s;
              Body.Writer.flush body (Lwt.wakeup_later resolve);
              settle () >>= fun () ->
              Alcotest.(check bool) "blocked" true (Lwt.is_sleeping flushed);
              Alcotest.(check bool) "open" true (server_open ());
              Lwt.wakeup_later open_gate ();
              flushed >|= fun result ->
              Alcotest.(check bool) "written" true (result = `Written)
            in
            write_blocked "a" >>= fun () ->
            settle () >>= fun () ->
            advance (2. *. write_timeout);
            settle () >>= fun () ->
            write_blocked "b" >>= fun () ->
            Body.Writer.close body;
            let expected = "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nab" in
            read_exactly socket (String.length expected) >>= fun output ->
            Alcotest.(check string) "response" expected output;
            Lwt_unix.close socket));
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let test_slow_handler_not_timed_out () =
  slow_reqd := None;
  with_server
    ~idle_timeout:0.3
    ~head_timeout:0.3
    ~body_timeout:0.3
    ~write_timeout:0.3
    (fun connect ->
       connect () >>= fun socket ->
       write_all socket (count_request ~target:"/slow-noread" 5 ^ "hello")
       >>= until_slow
       >>= fun reqd ->
       Lwt_unix.sleep 1.0 >>= fun () ->
       Body.Reader.close (Request_descriptor.request_body reqd);
       respond_done reqd;
       read_all socket >>= fun output ->
       Alcotest.(check string)
         "response after 1 s"
         "HTTP/1.1 200 OK\r\ncontent-length: 4\r\nconnection: close\r\n\r\ndone"
         output;
       Lwt_unix.close socket);
  Alcotest.(check int) "no error" 0 (List.length !server_errors)

let websocket_idle_timeout ~idle_timeout () =
  let ended = wait_ws_end () in
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-echo") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    settle () >>= fun () ->
    advance (idle_timeout -. step);
    settle () >>= fun () ->
    Alcotest.(check bool)
      "open 1/64 s before idle_timeout"
      false
      (readable socket);
    advance step;
    read_exactly socket 4 >>= fun close ->
    Alcotest.(check string)
      "close 1001 at idle_timeout"
      "\x88\x02\x03\xe9"
      close;
    ended >>= fun result ->
    Alcotest.(check (result string reject))
      "session sees the end"
      (Ok "receive None")
      result;
    read_all_or_reset socket >>= fun rest ->
    Alcotest.(check string) "then end of input" "" rest;
    Lwt_unix.close socket);
  check_server_sockets_closed ()

let test_websocket_idle_timeout = websocket_idle_timeout ~idle_timeout:0.25
let blocked_idle_timeout = 0.5

(* A WebSocket on [/ws-blocked]: its read waits, then the session queues more
   output than the kernel buffers hold, so that the connection stops reading.
   The idle deadline ([blocked_idle_timeout]) passes while the output waits for
   the client: the read in progress ends and the read loop yields. The client
   reads nothing until well after that deadline, checks that the output is still
   unwritten, then runs [f], which reads the output so that the reads start
   again. A 1001 sent while the output was blocked would arrive right behind it,
   so [f] checks when the close comes. *)
let with_blocked_websocket f =
  let clock, advance = manual_clock () in
  let connection_handler ~request_handler ~error_handler addr socket =
    Ache_lwt.Server.create_connection_handler
      ~clock
      ~date:false
      ~idle_timeout:(Some blocked_idle_timeout)
      ~request_handler
      ~error_handler
      addr
      socket
  in
  ws_blocked_sending := false;
  ws_blocked_written := false;
  with_server ~connection_handler (fun connect ->
    connect () >>= fun socket ->
    write_all socket (ws_handshake "/ws-blocked") >>= fun () ->
    read_head socket >>= fun head ->
    Alcotest.(check string) "101" ws_101 head;
    write_all socket (ws_frame 0x1 "block") >>= fun () ->
    (* The idle deadline is measured from the start of the send, not from the
       request: a server that runs late would otherwise send after it. *)
    let rec sending deadline =
      if !ws_blocked_sending
      then Lwt.return_unit
      else if Unix.gettimeofday () > deadline
      then Alcotest.fail "the session did not start sending within 5 s"
      else Lwt_unix.sleep 0.01 >>= fun () -> sending deadline
    in
    sending (Unix.gettimeofday () +. 5.0) >>= fun () ->
    settle () >>= fun () ->
    advance blocked_idle_timeout;
    settle () >>= fun () ->
    Alcotest.(check bool)
      "the output is still unwritten past the idle deadline"
      false
      !ws_blocked_written;
    let read_blocked_output () =
      let expected = Bytes.make 10 '\x00' in
      Bytes.set expected 0 '\x81';
      Bytes.set expected 1 '\x7f';
      Bytes.set_int64_be expected 2 (Int64.of_int ws_blocked_size);
      let received = ref 0 in
      let chunk = Bytes.create 0x10000 in
      let rec skip remaining =
        if remaining = 0
        then Lwt.return_unit
        else
          Lwt_unix.read socket chunk 0 (min remaining (Bytes.length chunk))
          >>= function
          | 0 -> Alcotest.failf "end of input, %d bytes missing" remaining
          | n ->
            received := !received + n;
            skip (remaining - n)
      in
      Lwt.pick
        [ ( read_exactly socket 10 >>= fun head ->
            Alcotest.(check string)
              "text frame header"
              (Bytes.to_string expected)
              head;
            skip ws_blocked_size )
        ; ( Lwt_unix.sleep 5.0 >>= fun () ->
            Alcotest.failf
              "the output: %d of %d bytes after 5 s"
              !received
              ws_blocked_size )
        ]
    in
    let within seconds what p =
      Lwt.pick
        [ p
        ; ( Lwt_unix.sleep seconds >>= fun () ->
            Alcotest.failf "%s: nothing after %.1f s" what seconds )
        ]
    in
    f socket ~advance ~read_blocked_output ~within >>= fun () ->
    Lwt_unix.close socket)

(* The read that resumes after the output is read gets the idle timeout again: a
   silent client gets 1001 then, not while the output was blocked. *)
let test_websocket_idle_after_blocked_output () =
  with_blocked_websocket (fun socket ~advance ~read_blocked_output ~within:_ ->
    read_blocked_output () >>= fun () ->
    settle () >>= fun () ->
    advance (blocked_idle_timeout -. step);
    settle () >>= fun () ->
    Alcotest.(check bool)
      "open 1/64 s before idle_timeout after the output"
      false
      (readable socket);
    advance step;
    read_ws_frame socket >|= fun close ->
    Alcotest.(check (pair int string))
      "close 1001 at idle_timeout after the output"
      (0x88, "\x03\xe9")
      close)

(* Input that arrives while the reads wait for the output is read when they
   start again, without more input: the next frame is its echo, not the 1001 of
   the idle timeout. *)
let test_websocket_input_while_blocked () =
  with_blocked_websocket (fun socket ~advance:_ ~read_blocked_output ~within ->
    write_all socket (ws_frame 0x1 "while blocked") >>= fun () ->
    Lwt_unix.sleep 0.05 >>= fun () ->
    read_blocked_output () >>= fun () ->
    within 3.0 "echo" (read_ws_frame socket) >|= fun echo ->
    Alcotest.(check (pair int string)) "echo" (0x81, "while blocked") echo)

(* With a [Keep-Alive] hint, the timer between requests runs 1 s longer, but a
   WebSocket keeps [idle_timeout], and the 101 gets no hint. *)
let test_websocket_idle_with_hint = websocket_idle_timeout ~idle_timeout:1.0

let test_timeouts_off () =
  with_server (fun connect ->
    connect () >>= fun socket ->
    write_all socket "GET /hello HTTP/1.1\r\n" >>= fun () ->
    still_open socket 0.5 >>= fun still ->
    Alcotest.(check bool) "partial head, every timeout None" true still;
    Lwt_unix.close socket)

let hello_head ?(extra = "") () =
  "HTTP/1.1 200 OK\r\ncontent-length: 11\r\n" ^ extra ^ "\r\nhello world"

let test_keep_alive_hint () =
  with_server ~idle_timeout:3.5 (fun connect ->
    connect () >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    let expected = hello_with_hint 3 in
    read_exactly socket (String.length expected) >>= fun output ->
    Alcotest.(check string) "timeout=3 for 3.5 s" expected output;
    Lwt_unix.close socket);
  with_server ?idle_timeout:None (fun connect ->
    connect () >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun output ->
    Alcotest.(check string) "no hint without idle_timeout" hello_response output;
    Lwt_unix.close socket);
  with_server ~idle_timeout:0.5 (fun connect ->
    connect () >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    read_exactly socket (String.length hello_response) >>= fun output ->
    Alcotest.(check string) "no hint under 1 s" hello_response output;
    Lwt_unix.close socket)

let test_keep_alive_hint_max () =
  let config =
    { Ache.Config.default with max_requests_per_connection = Some 3 }
  in
  with_server ~config ~idle_timeout:3.5 (fun connect ->
    connect () >>= fun socket ->
    write_all socket (get_hello ^ get_hello ^ get_hello) >>= fun () ->
    read_all socket >>= fun output ->
    Alcotest.(check string)
      "max counts down, then connection: close without a hint"
      (hello_head ~extra:"Keep-Alive: timeout=3, max=2\r\n" ()
      ^ hello_head ~extra:"Keep-Alive: timeout=3, max=1\r\n" ()
      ^ hello_head ~extra:"connection: close\r\n" ())
      output;
    Lwt_unix.close socket)

let test_keep_alive_idle_timer_longer () =
  let clock, advance = manual_clock () in
  with_server ~clock ~idle_timeout:1. (fun connect ->
    connect () >>= fun socket ->
    write_all socket get_hello >>= fun () ->
    let expected = hello_with_hint 1 in
    read_exactly socket (String.length expected) >>= fun output ->
    Alcotest.(check string) "timeout=1" expected output;
    settle () >>= fun () ->
    advance 1.875;
    settle () >>= fun () ->
    Alcotest.(check bool) "open at 1.875" false (readable socket);
    advance 0.125;
    read_all socket >>= fun rest ->
    Alcotest.(check string) "closed at 2, nothing more" "" rest;
    Lwt_unix.close socket)

(* [Ok body] or the client error of a request. *)
let request_result client target =
  let p, u = Lwt.wait () in
  let body =
    Ache_lwt.Client.request
      client
      (Request.create
         ~headers:(Headers.of_list [ "host", "localhost" ])
         `GET
         target)
      ~error_handler:(fun error ->
        if Lwt.is_sleeping p then Lwt.wakeup_later u (Error error))
      ~response_handler:(fun _ response_body ->
        Lwt.async (fun () ->
          read_body response_body >|= fun body ->
          if Lwt.is_sleeping p then Lwt.wakeup_later u (Ok body)))
  in
  Body.Writer.close body;
  p

let check_hello name = function
  | Ok body -> Alcotest.(check string) name "hello world" body
  | Error _ -> Alcotest.failf "%s: request failed" name

let test_client_reuse_deadline () =
  with_server ~idle_timeout:3.5 (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    request_result client "/hello" >>= fun first ->
    check_hello "first" first;
    Lwt_unix.sleep 0.3 >>= fun () ->
    request_result client "/hello" >>= fun second ->
    check_hello "reused within the deadline" second;
    Alcotest.(check int) "one connection" 1 (List.length !server_sockets);
    Alcotest.(check bool) "open" false (Ache_lwt.Client.is_closed client);
    Lwt_unix.sleep 1.2 >>= fun () ->
    Alcotest.(check bool)
      "closed 1 s (3 - 2) after the response"
      true
      (Ache_lwt.Client.is_closed client);
    request_result client "/hello" >>= fun third ->
    (match third with
    | Error `Connection_closed -> ()
    | Ok _ -> Alcotest.fail "request after the deadline served"
    | Error _ -> Alcotest.fail "unexpected error");
    Lwt_unix.sleep 0.05);
  Alcotest.(check int)
    "the late request never reached the server"
    2
    !requests_seen

let test_client_deadline_before_timer () =
  with_server ~idle_timeout:2.5 (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    request_result client "/hello" >>= fun first ->
    check_hello "first" first;
    (* timeout=2: s = 0, the connection is not reusable at once. *)
    request_result client "/hello" >>= fun second ->
    (match second with
    | Error `Connection_closed -> ()
    | Ok _ -> Alcotest.fail "reused with timeout=2"
    | Error _ -> Alcotest.fail "unexpected error");
    Ache_lwt.Client.shutdown client);
  Alcotest.(check int) "one request served" 1 !requests_seen

let test_client_deadline_timer_late () =
  with_server ~idle_timeout:3.5 (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    request_result client "/hello" >>= fun first ->
    check_hello "first" first;
    Lwt_unix.sleep 0.05 >>= fun () ->
    (* Block the event loop past the deadline, so its timer has not run. *)
    Unix.sleepf 1.1;
    request_result client "/hello" >>= fun second ->
    (match second with
    | Error `Connection_closed -> ()
    | Ok _ -> Alcotest.fail "reused past the deadline"
    | Error _ -> Alcotest.fail "unexpected error");
    Ache_lwt.Client.shutdown client);
  Alcotest.(check int) "one request served" 1 !requests_seen

let test_client_without_hint () =
  with_server ?idle_timeout:None (fun connect ->
    connect () >>= Ache_lwt.Client.create_connection >>= fun client ->
    request_result client "/hello" >>= fun first ->
    check_hello "first" first;
    Lwt_unix.sleep 1.2 >>= fun () ->
    Alcotest.(check bool) "open" false (Ache_lwt.Client.is_closed client);
    request_result client "/hello" >>= fun second ->
    check_hello "reused after 1.2 s" second;
    Ache_lwt.Client.shutdown client)

let test_auto_continue_upload () =
  with_server
    ~connection_handler:(fun ~request_handler:_ ~error_handler addr socket ->
      Ache_lwt.Server.create_connection_handler
        ~config:auto_continue
        ~date:false
        ~idle_timeout:None
        ~request_handler:continue_handler
        ~error_handler
        addr
        socket)
    (fun connect ->
       connect () >>= fun socket ->
       write_all socket continue_request >>= fun () ->
       Lwt_unix.with_timeout 0.5 (fun () ->
         read_exactly socket (String.length continue_100))
       >>= fun interim ->
       Alcotest.(check string) "100 Continue within 0.5 s" continue_100 interim;
       write_all socket (String.make continue_size 'x') >>= fun () ->
       read_exactly socket (String.length continue_final) >>= fun final ->
       Alcotest.(check string) "the whole body was read" continue_final final;
       Lwt_unix.close socket)

let rec wait_child pid =
  match Unix.waitpid [] pid with
  | _, status -> status
  | exception Unix.Unix_error (Unix.EINTR, _, _) -> wait_child pid

let test_server_run_keeps_sigpipe () =
  let previous = Sys.signal Sys.sigpipe Sys.Signal_default in
  Fun.protect
    ~finally:(fun () -> Sys.set_signal Sys.sigpipe previous)
    (fun () ->
       let seen = ref None in
       let on_listen (_ : Unix.sockaddr) =
         seen := Some (Sys.signal Sys.sigpipe Sys.Signal_default)
       in
       run (fun () ->
         Ache_lwt.Server.run
           ~stop:Lwt.return_unit
           ~on_listen
           ~on_error:ignore
           ~request_handler
           ~error_handler
           (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)));
       Alcotest.(check bool)
         "SIGPIPE is still at its default"
         true
         (!seen = Some Sys.Signal_default))

let runtime_exn_env = "ACHE_LWT_TEST_RUNTIME_EXN"

module Overflow = struct
  type t =
    { echo : Echo.t
    ; at : string
    }

  let overflow t at = if t.at = at then raise Stack_overflow

  let next_read_operation t =
    overflow t "next_read_operation";
    if t.at = "yield_reader" then `Yield else Echo.next_read_operation t.echo

  let read t bs ~off ~len =
    overflow t "read";
    Echo.read t.echo bs ~off ~len

  let read_eof t bs ~off ~len =
    overflow t "read_eof";
    Echo.read_eof t.echo bs ~off ~len

  let yield_reader t k =
    overflow t "yield_reader";
    Echo.yield_reader t.echo k

  let next_write_operation t =
    overflow t "next_write_operation";
    Echo.next_write_operation t.echo

  let report_write_result t result =
    overflow t "report_write_result";
    Echo.report_write_result t.echo result

  let yield_writer t k =
    overflow t "yield_writer";
    Echo.yield_writer t.echo k

  let report_exn t exn = Echo.report_exn t.echo exn
  let is_closed t = Echo.is_closed t.echo
  let shutdown t = Echo.shutdown t.echo
end

let runtime_exn_places =
  [ "request_handler"
  ; "next_read_operation"
  ; "read"
  ; "read_eof"
  ; "yield_reader"
  ; "next_write_operation"
  ; "report_write_result"
  ; "yield_writer"
  ]

(* Exits with 0 when the exception leaves [Lwt_main.run], and with 3 when the
   connection handles it. *)
let runtime_exn_server at =
  Lwt.Exception_filter.(set handle_all_except_runtime);
  let server, client = Lwt_unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let request_handler (_ : Unix.sockaddr) reqd =
    if at = "request_handler"
    then raise Stack_overflow
    else
      Request_descriptor.respond_with_upgrade
        reqd
        Headers.empty
        (Runtime.make
           (module Overflow)
           { Overflow.echo = Echo.create Echo.send; at })
  in
  match
    run (fun () ->
      let connection =
        Ache_lwt.Server.create_connection_handler
          ~request_handler
          ~error_handler
          server
          (Unix.ADDR_UNIX "")
      in
      write_all
        client
        "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nx"
      >>= fun () ->
      Lwt_unix.shutdown client Unix.SHUTDOWN_SEND;
      connection)
  with
  | () -> exit 3
  | exception Stack_overflow -> exit 0

(* In a child process: [Lwt_main.run] cannot run again after the exception left
   it. *)
let test_runtime_exn at () =
  let child =
    Unix.create_process_env
      Sys.executable_name
      [| Sys.executable_name |]
      (Array.append (Unix.environment ()) [| runtime_exn_env ^ "=" ^ at |])
      Unix.stdin
      Unix.stdout
      Unix.stderr
  in
  match wait_child child with
  | WEXITED 0 -> ()
  | WEXITED 3 -> Alcotest.fail "the connection handled Stack_overflow"
  | WEXITED n -> Alcotest.failf "exit %d" n
  | WSIGNALED n | WSTOPPED n -> Alcotest.failf "signal %d" n

let () =
  Option.iter runtime_exn_server (Sys.getenv_opt runtime_exn_env);
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Alcotest.run
    "ache-lwt loopback"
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
        ; ( "many keep-alive requests on one connection keep the stack bounded"
          , `Quick
          , test_many_requests_bounded_stack )
        ; ( "a flooding client does not block the event loop"
          , `Quick
          , test_flood_does_not_block_event_loop )
        ; ( "a stream to a fast client lets other connections run"
          , `Quick
          , test_stream_does_not_block_event_loop )
        ; "101 upgrade to an echo protocol", `Quick, test_upgrade
        ; ( "a closed client gives its buffers to the pool"
          , `Quick
          , test_client_buffer_pool )
        ; ( "CONNECT tunnel gets the bytes sent with the head"
          , `Quick
          , test_connect_tunnel_bytes_after_head )
        ; ( "an incomplete token sent with the upgrade request reaches the new \
             protocol"
          , `Quick
          , test_upgrade_incomplete_token_reaches_new_protocol )
        ; ( "a closed connection gives its buffers to the pool"
          , `Quick
          , test_buffer_pool )
        ; ( "a reset mid-write gives back only the buffers no write reads"
          , `Quick
          , test_buffer_pool_reset_mid_write )
        ; ( "a failed write whose report raises gives the buffers back"
          , `Quick
          , test_buffer_pool_report_exn_raises )
        ; "WebSocket echo and close", `Quick, test_websocket_echo
        ; "WebSocket server close", `Quick, test_websocket_server_close
        ; ( "WebSocket close timeout for a client that does not answer"
          , `Quick
          , test_websocket_close_timeout )
        ; ( "WebSocket close timeout for a silent client and no idle timeout"
          , `Quick
          , test_websocket_close_timeout_silent_client ?idle_timeout:None )
        ; ( "WebSocket close timeout for a silent client and an idle timeout"
          , `Quick
          , test_websocket_close_timeout_silent_client ~idle_timeout:30. )
        ; ( "WebSocket close timeout after a pong to a client that then stays \
             silent"
          , `Quick
          , test_websocket_close_timeout_pong_then_silent )
        ; ( "WebSocket close timeout closes the server socket of a client that \
             keeps sending"
          , `Quick
          , test_websocket_close_timeout_server_closes )
        ; ( "WebSocket close handshake from the client: FIN at once"
          , `Quick
          , test_websocket_close_handshake_fin ~server_first:false )
        ; ( "WebSocket close handshake from the server: FIN at once"
          , `Quick
          , test_websocket_close_handshake_fin ~server_first:true )
        ; ( "WebSocket close timeout with the callback API"
          , `Quick
          , test_websocket_close_timeout_callback_api )
        ; "WebSocket ping, pong and close reason", `Quick, test_websocket_ping
        ; ( "WebSocket session that returns closes 1000"
          , `Quick
          , test_websocket_session_return_closes )
        ; ( "WebSocket session exception closes 1011"
          , `Quick
          , test_websocket_session_exception )
        ; ( "WebSocket session that fails with Lwt.Canceled closes 1011"
          , `Quick
          , test_websocket_session_cancelled )
        ; ( "WebSocket session exception goes to Server.run on_error"
          , `Quick
          , test_server_run_websocket_session_exception )
        ; ( "WebSocket connection waits for its session"
          , `Quick
          , test_websocket_connection_waits_for_session )
        ; ( "WebSocket ping timeout and Closed"
          , `Quick
          , test_websocket_ping_timeout )
        ; ( "WebSocket receive queue pauses reading"
          , `Quick
          , test_websocket_receive_backpressure )
        ; ( "WebSocket cancelled receive loses no message"
          , `Quick
          , test_websocket_cancelled_receive )
        ; ( "WebSocket cancelled receive, then close"
          , `Quick
          , test_websocket_cancelled_receive_then_close )
        ; ( "WebSocket cancelled receives do not pile up"
          , `Quick
          , test_websocket_cancelled_receives_bounded )
        ; ( "WebSocket server sending to a reset peer ends the connection"
          , `Quick
          , test_websocket_peer_reset )
        ; "read failure ends the connection", `Quick, test_read_failure
        ; "write failure ends the connection", `Quick, test_write_failure
        ; ( "a reset before a read is the end of input"
          , `Quick
          , test_reset_before_read )
        ; ( "a reset while a read waits is the end of input"
          , `Quick
          , test_reset_while_read_waits )
        ; ( "a read of a closed descriptor is the end of input"
          , `Quick
          , test_read_closed_descriptor )
        ; ( "a write after a reset is not an exception"
          , `Quick
          , test_reset_before_write )
        ; ( "a reset while a write waits is not an exception"
          , `Quick
          , test_reset_while_write_waits )
        ; ( "a write to a closed descriptor is not an exception"
          , `Quick
          , test_write_closed_descriptor )
        ; "request handler exception", `Quick, test_handler_exception
        ; "late error response", `Quick, test_late_error_response
        ; ( "client shutdown closes the socket once"
          , `Quick
          , test_client_shutdown_closes_once )
        ; ( "Client.shutdown when an error handler raises"
          , `Quick
          , test_client_shutdown_raising_handler )
        ; ( "client flush after a closing response and a failed write"
          , `Quick
          , test_client_failed_upload_flush )
        ; "peer closes mid-body", `Quick, test_eof_mid_body
        ; ( "a half-closed request gets all of a 16 MiB streamed response"
          , `Quick
          , test_half_close_large_response )
        ; ( "flush calls back with `Closed after the peer closes"
          , `Quick
          , test_flush_after_peer_closed )
        ; ( "flush calls back with `Closed after writing to a closed peer \
             (EPIPE)"
          , `Quick
          , test_flush_after_peer_closed_epipe )
        ; ( "failing shutdown_receive and close end the connection"
          , `Quick
          , test_failing_shutdown_and_close )
        ; ( "an exception from report_exn ends the connection"
          , `Quick
          , test_report_exn_raises )
        ] )
    ; ( "timeouts"
      , [ "idle connection is closed", `Quick, test_idle_timeout
        ; ( "connection idle between requests is closed"
          , `Quick
          , test_idle_timeout_between_requests )
        ; "incomplete head is rejected", `Quick, test_head_timeout
        ; ( "incomplete head gets 408 Request Timeout"
          , `Quick
          , test_head_timeout_408 )
        ; ( "head timeout counts from the first byte of the head"
          , `Quick
          , test_head_deadline )
        ; "slow request body is not cut", `Quick, test_slow_body_not_cut
        ; "no timeout configured", `Quick, test_no_timeout_configured
        ; ( "unread body after the response: body_timeout"
          , `Quick
          , test_unread_body_body_timeout )
        ; ( "unread body after the response, no body_timeout: stays open"
          , `Quick
          , test_unread_body_without_body_timeout )
        ; ( "413 to a 10 MB body: connection: close, then closed"
          , `Quick
          , test_unread_body_large_413 )
        ; ( "unread body: drained up to 256 KiB, closed past it"
          , `Quick
          , test_unread_body_drain_limit )
        ; ( "response while a body read waits: body_timeout"
          , `Quick
          , test_respond_while_body_read_pending )
        ; ( "response while a body read waits, no body_timeout: stays open"
          , `Quick
          , test_respond_while_body_read_pending_untimed )
        ; ( "a streamed response while a body read waits: body_timeout"
          , `Quick
          , test_body_timeout_after_streamed_response )
        ; ( "body_timeout with late ticks: a tenth late at most"
          , `Quick
          , test_body_timeout_late_ticks )
        ; "a timeout must be positive", `Quick, test_timeout_must_be_positive
        ; ( "when the timeout arguments are checked"
          , `Quick
          , test_timeout_check_timing )
        ; ( "a pipelined head gets its own deadline"
          , `Quick
          , test_pipelined_head_deadline )
        ; ( "the head timer ends with the connection"
          , `Quick
          , test_head_timer_cancelled )
        ; ( "keep-alive requests do not pile up idle timers"
          , `Quick
          , test_idle_timer_bounded )
        ; ( "requests with split heads do not pile up head timers"
          , `Quick
          , test_head_timer_bounded )
        ; ( "requests with body and write clocks do not pile up timers"
          , `Quick
          , test_body_write_timers_bounded )
        ; ( "closed connections do not pile up timers"
          , `Quick
          , test_closed_connection_timers_bounded )
        ; ( "keep-alive connections closed while idle do not pile up timers"
          , `Quick
          , test_idle_connection_timers_bounded )
        ] )
    ; ( "drain"
      , [ ( "a request in flight finishes with connection: close"
          , `Quick
          , test_drain_finishes_request )
        ; "idle connections close at once", `Quick, test_drain_idle
        ; ( "a request still running at the grace is cancelled"
          , `Quick
          , test_drain_grace_cancels )
        ; ( "a connection handled after stop is closed unread"
          , `Quick
          , test_handler_after_stop )
        ; "WebSocket gets close 1001", `Quick, test_drain_websocket
        ; ( "a WebSocket session is cancelled after grace"
          , `Quick
          , test_drain_grace_cancels_session )
        ; ( "a WebSocket session that cannot be cancelled is left at the grace"
          , `Quick
          , test_drain_grace_leaves_session )
        ; "grace must be positive", `Quick, test_grace_must_be_positive
        ; "Server.run stops and drains", `Quick, test_server_run_stop
        ; ( "Server.run does not change SIGPIPE"
          , `Quick
          , test_server_run_keeps_sigpipe )
        ; ( "Server.run stops while clients connect"
          , `Quick
          , test_server_run_stop_while_connecting )
        ; ( "Server.run: grace must be positive"
          , `Quick
          , test_server_run_timeout_must_be_positive )
        ; ( "Server.run gives an error_handler exception to on_error"
          , `Quick
          , test_server_run_error_handler_exception )
        ; ( "Server.run gives on_error what report_exn raises after a read fails"
          , `Quick
          , test_server_run_upgraded_report_exn_exception (fun () ->
              Runtime.make (module Read_raises) (Echo.create (fun _ _ -> ()))) )
        ; ( "Server.run gives on_error what report_exn raises after a write \
             fails"
          , `Quick
          , test_server_run_upgraded_report_exn_exception (fun () ->
              Runtime.make (module Write_raises) (Echo.create Echo.send)) )
        ; ( "the connection handler resolves when error_handler raises"
          , `Quick
          , test_connection_handler_resolves_after_error_handler_exception )
        ; ( "Server.run on_listen gives the port that port 0 got"
          , `Quick
          , test_server_run_on_listen )
        ; ( "Server.run ~reuse_port:true: two runs serve one port"
          , `Quick
          , test_server_run_reuse_port )
        ; ( "Server.run: TCP_NODELAY off by default"
          , `Quick
          , test_server_run_tcp_nodelay false )
        ; ( "Server.run ~tcp_nodelay:true"
          , `Quick
          , test_server_run_tcp_nodelay ~tcp_nodelay:true true )
        ; ( "a pending stop does not grow with connections or requests"
          , `Quick
          , test_pending_stop_bounded )
        ] )
    ; ( "in-progress timeouts"
      , [ ( "a body trickle times out though each gap is shorter"
          , `Quick
          , test_body_trickle_times_out )
        ; ( "a client that sends after a 408 reads it, then the end of input"
          , `Quick
          , test_body_timeout_linger )
        ; ( "the linger ends at idle_timeout though the client sends"
          , `Quick
          , test_linger_ends_at_idle_timeout )
        ; ( "the linger ends at the client's end of input"
          , `Quick
          , test_linger_ends_at_end_of_input )
        ; ( "a Connection: close request read whole closes at once"
          , `Quick
          , test_no_linger_after_whole_request )
        ; ( "a server close with a pipelined request unread lingers"
          , `Quick
          , test_server_close_lingers )
        ; ( "a body that makes progress is not timed out"
          , `Quick
          , test_body_progress_not_timed_out )
        ; ( "a client that stops reading is closed at write_timeout"
          , `Quick
          , test_write_timeout )
        ; ( "write_timeout starts again after the output drains"
          , `Quick
          , test_write_timeout_restarts_after_drain )
        ; ( "a slow handler that reads no body is not timed out"
          , `Quick
          , test_slow_handler_not_timed_out )
        ; ( "an idle WebSocket closes with 1001"
          , `Quick
          , test_websocket_idle_timeout )
        ; ( "a WebSocket idle after blocked output closes with 1001"
          , `Quick
          , test_websocket_idle_after_blocked_output )
        ; ( "a WebSocket reads input that came while output blocked it"
          , `Quick
          , test_websocket_input_while_blocked )
        ; "None turns every timeout off", `Quick, test_timeouts_off
        ] )
    ; ( "keep-alive hints"
      , [ ( "the server sends timeout= with an idle timeout of 1 s or more"
          , `Quick
          , test_keep_alive_hint )
        ; ( "max= counts down, no hint on the closing response"
          , `Quick
          , test_keep_alive_hint_max )
        ; ( "the idle timer runs 1 s longer than the hint"
          , `Quick
          , test_keep_alive_idle_timer_longer )
        ; ( "a WebSocket keeps idle_timeout and the 101 has no hint"
          , `Quick
          , test_websocket_idle_with_hint )
        ; ( "the client closes a connection past its reuse deadline"
          , `Quick
          , test_client_reuse_deadline )
        ; ( "timeout=2 makes a connection not reusable at once"
          , `Quick
          , test_client_deadline_before_timer )
        ; ( "a request past the deadline fails before its timer runs"
          , `Quick
          , test_client_deadline_timer_late )
        ; ( "without a hint the client keeps the connection"
          , `Quick
          , test_client_without_hint )
        ] )
    ; ( "Timeout"
      , [ "expires after its deadline", `Quick, test_timeout_expires
        ; "set moves the deadline", `Quick, test_timeout_set_moves_deadline
        ; "stop keeps it from expiring", `Quick, test_timeout_stop
        ; "two lengths expire in order", `Quick, test_timeout_lengths
        ; ( "set orders a timeout behind later ones"
          , `Quick
          , test_timeout_set_reorders )
        ; ( "set over and over expires after the last"
          , `Quick
          , test_timeout_set_repeatedly )
        ; ( "cancelling expired does not change it"
          , `Quick
          , test_timeout_cancelled_expired )
        ; ( "create rejects a length that is not positive"
          , `Quick
          , test_timeout_create_must_be_positive )
        ] )
    ; ( "Stack_overflow leaves Lwt_main.run"
      , List.map
          (fun at -> "raised in " ^ at, `Quick, test_runtime_exn at)
          runtime_exn_places )
    ]
