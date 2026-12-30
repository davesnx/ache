open Ache

let size = 16 * 1024 * 1024
let stream = ref false

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let run ~req ~with_clock =
  Eio_main.run @@ fun env ->
  let clock = Eio.Stdenv.clock env in
  Eio.Switch.run @@ fun sw ->
  let net = Eio.Stdenv.net env in
  let listening =
    Eio.Net.listen ~sw ~backlog:16 ~reuse_addr:true net
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  in
  let body = String.make size 'a' in
  let request_handler _ reqd =
    Body.Reader.close (Reqd.request_body reqd);
    if not !stream then
      Reqd.respond_with_string reqd
        (Response.create
           ~headers:(Headers.of_list [ "content-length", string_of_int size ])
           `OK)
        body
    else
      let w =
        Reqd.respond_with_streaming reqd
          (Response.create
             ~headers:(Headers.of_list [ "content-length", string_of_int size ])
             `OK)
      in
      let chunk = String.sub body 0 (1024 * 1024) in
      Eio.Fiber.fork ~sw (fun () ->
        try
          for _ = 1 to 16 do
            Body.Writer.write_string w chunk;
            let p, u = Eio.Promise.create () in
            Body.Writer.flush w (fun _ -> Eio.Promise.resolve u ());
            Eio.Promise.await p
          done;
          Body.Writer.close w
        with exn -> Printf.printf "  handler: %s\n%!" (Printexc.to_string exn))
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
  Eio.Time.sleep clock 0.5;
  let buf = Cstruct.create 65536 in
  let rec drain n =
    match Eio.Flow.single_read socket buf with
    | k -> drain (n + k)
    | exception End_of_file -> n
    | exception exn ->
      Printf.printf "  read error: %s\n" (Printexc.to_string exn);
      n
  in
  let n = Eio.Time.with_timeout_exn clock 30. (fun () -> drain 0) in
  Printf.printf "%S clock=%b received %d bytes (body %d + head)\n%!" req with_clock n size

let () =
  stream := Array.length Sys.argv > 1;
  List.iter
    (fun req -> run ~req ~with_clock:false; run ~req ~with_clock:true)
    [ "GET / HTTP/1.1\r\nhost: x\r\n\r\n"
    ; "GET / HTTP/1.1\r\nhost: x\r\nconnection: close\r\n\r\n"
    ; "GET / HTTP/1.0\r\n\r\n" ]
