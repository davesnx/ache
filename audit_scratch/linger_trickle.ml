open Ache

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let () =
  Eio_main.run @@ fun env ->
  let clock = Eio.Stdenv.clock env in
  Eio.Switch.run @@ fun sw ->
  let net = Eio.Stdenv.net env in
  let listening =
    Eio.Net.listen ~sw ~backlog:16 ~reuse_addr:true net
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  in
  let request_handler _ reqd =
    Reqd.respond_with_string reqd
      (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
      "ok"
  in
  let t0 = Eio.Time.now clock in
  let handler_done, set_done = Eio.Promise.create () in
  Eio.Fiber.fork_daemon ~sw (fun () ->
    Eio.Net.run_server listening ~on_error:raise (fun flow addr ->
      Ache_eio.Server.create_connection_handler ~clock ~idle_timeout:0.5
        ~request_handler ~error_handler flow addr;
      Eio.Promise.resolve set_done (Eio.Time.now clock -. t0)));
  let socket = Eio.Net.connect ~sw net (Eio.Net.listening_addr listening) in
  Eio.Flow.copy_string
    "GET / HTTP/1.1\r\nhost: x\r\nconnection: close\r\n\r\n" socket;
  let rec trickle i =
    if Eio.Promise.is_resolved handler_done || i >= 40 then i
    else (
      (try Eio.Flow.copy_string "x" socket with _ -> ());
      Eio.Time.sleep clock 0.2;
      trickle (i + 1))
  in
  let sent = trickle 0 in
  match Eio.Promise.peek handler_done with
  | Some dt ->
    Printf.printf "handler returned after %.2fs (%d bytes trickled)\n" dt sent
  | None ->
    Printf.printf
      "handler still running after %.2fs and %d trickled bytes (idle_timeout 0.5)\n"
      (Eio.Time.now clock -. t0) sent
