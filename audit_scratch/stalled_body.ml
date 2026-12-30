open Ache

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let run ~close_body =
  Eio_main.run @@ fun env ->
  let clock = Eio.Stdenv.clock env in
  Eio.Switch.run @@ fun sw ->
  let net = Eio.Stdenv.net env in
  let listening =
    Eio.Net.listen ~sw ~backlog:16 ~reuse_addr:true net
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  in
  let request_handler _ reqd =
    if close_body then Body.Reader.close (Reqd.request_body reqd);
    Reqd.respond_with_string reqd
      (Response.create
         ~headers:(Headers.of_list [ "content-length", "2"; "connection", "close" ])
         `Bad_request)
      "no"
  in
  let t0 = Eio.Time.now clock in
  let handler_done, set_done = Eio.Promise.create () in
  Eio.Fiber.fork_daemon ~sw (fun () ->
    Eio.Net.run_server listening ~on_error:raise (fun flow addr ->
      Ache_eio.Server.create_connection_handler ~clock ~idle_timeout:0.5
        ~head_timeout:0.5 ~request_handler ~error_handler flow addr;
      Eio.Promise.resolve set_done (Eio.Time.now clock -. t0)));
  let socket = Eio.Net.connect ~sw net (Eio.Net.listening_addr listening) in
  Eio.Flow.copy_string
    "POST / HTTP/1.1\r\nhost: x\r\ncontent-length: 100000\r\n\r\nabc" socket;
  let resp =
    Eio.Buf_read.(parse_exn take_all) socket ~max_size:65536
  in
  Printf.printf "close_body=%b client got %S (server sent EOF at %.2fs)\n%!"
    close_body (String.sub resp 0 (min 40 (String.length resp)))
    (Eio.Time.now clock -. t0);
  match
    Eio.Time.with_timeout clock 6. (fun () -> Ok (Eio.Promise.await handler_done))
  with
  | Ok dt -> Printf.printf "  handler returned after %.2fs\n%!" dt
  | Error `Timeout ->
    Printf.printf "  handler still running after %.2fs (idle/head timeout 0.5)\n%!"
      (Eio.Time.now clock -. t0)

let () = run ~close_body:false; run ~close_body:true
