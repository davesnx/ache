open Ache

let request_handler _ reqd =
  Reqd.respond_with_string reqd
    (Response.create
       ~headers:(Headers.of_list [ "content-length", "2"; "connection", "close" ])
       `OK)
    "ok"

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let idle_timeout = 0.5 and trickle_for = 6.0 in
  Miou_unix.run ~domains:0 @@ fun () ->
  let listening = Miou_unix.tcpv4 () in
  Miou_unix.bind_and_listen listening Unix.(ADDR_INET (inet_addr_loopback, 0));
  let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
  let handler_done = Miou.Computation.create () in
  let server =
    Miou.async (fun () ->
      let socket, peer = Miou_unix.accept listening in
      Ache_miou.Server.create_connection_handler ~idle_timeout ~request_handler
        ~error_handler socket peer;
      ignore (Miou.Computation.try_return handler_done (Unix.gettimeofday ()) : bool);
      Miou_unix.close socket)
  in
  let client = Miou_unix.tcpv4 () in
  Miou_unix.connect client addr;
  Miou_unix.write client "GET / HTTP/1.1\r\nhost: x\r\n\r\n";
  let buf = Bytes.create 4096 in
  let n = Miou_unix.read client buf in
  let responded = Unix.gettimeofday () in
  Printf.printf "response: %S\n%!" (Bytes.sub_string buf 0 n);
  let rec trickle () =
    if Unix.gettimeofday () -. responded < trickle_for
       && Option.is_none (Miou.Computation.peek handler_done)
    then (
      (try Miou_unix.write client "x" with Unix.Unix_error _ -> ());
      Miou_unix.sleep 0.2;
      trickle ())
  in
  trickle ();
  (match Miou.Computation.peek handler_done with
   | Some (Ok at) ->
     Printf.printf "handler returned %.2f s after the response (idle_timeout %.1f)\n" (at -. responded) idle_timeout
   | _ ->
     Printf.printf "handler still lingering %.2f s after the response (idle_timeout %.1f)\n"
       (Unix.gettimeofday () -. responded) idle_timeout);
  Miou_unix.close client;
  let (_ : (unit, exn) result) = Miou.await server in
  Miou_unix.close listening
