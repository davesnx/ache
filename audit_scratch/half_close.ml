open Ache

let respond reqd =
  Reqd.respond_with_string
    reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
    "ok"

let error_handler _ ?request:_ error start_response =
  let body = start_response Headers.empty in
  (match error with
   | `Exn exn -> Body.Writer.write_string body ("exn: " ^ Printexc.to_string exn)
   | #Status.standard as s -> Body.Writer.write_string body (Status.to_string s));
  Body.Writer.close body

let run ?(req = "GET / HTTP/1.1\r\nhost: x\r\nconnection: close\r\n\r\n") ~with_clock ~delay () =
  Eio_main.run @@ fun env ->
  let clock = Eio.Stdenv.clock env in
  Eio.Switch.run @@ fun sw ->
  let net = Eio.Stdenv.net env in
  let listening =
    Eio.Net.listen ~sw ~backlog:16 ~reuse_addr:true net
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  in
  let request_handler _ reqd =
    Body.Reader.close (Reqd.request_body reqd);
    if delay then Eio.Fiber.fork ~sw (fun () -> Eio.Time.sleep clock 0.2; try respond reqd with exn -> Printf.printf "  handler: %s\n%!" (Printexc.to_string exn))
    else respond reqd
  in
  Eio.Fiber.fork_daemon ~sw (fun () ->
    Eio.Net.run_server listening ~on_error:raise
      (Ache_eio.Server.create_connection_handler
         ?clock:(if with_clock then Some clock else None)
         ?idle_timeout:(if with_clock then Some 5. else None)
         ~request_handler ~error_handler));
  let socket = Eio.Net.connect ~sw net (Eio.Net.listening_addr listening) in
  Eio.Flow.copy_string req socket;
  Eio.Flow.shutdown socket `Send;
  let out =
    Eio.Time.with_timeout_exn clock 10. (fun () ->
      Eio.Buf_read.(parse_exn take_all) socket ~max_size:65536)
  in
  Printf.printf "clock=%b delay=%b -> %S\n%!" with_clock delay out

let () =
  run ~with_clock:false ~delay:true ();
  run ~with_clock:true ~delay:true ();
  run ~with_clock:true ~delay:false ();
  run ~req:"GET / HTTP/1.0\r\n\r\n" ~with_clock:true ~delay:true ();
  run ~req:"GET / HTTP/1.1\r\nhost: x\r\n\r\n" ~with_clock:true ~delay:true ()
