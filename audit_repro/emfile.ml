open Ache

let request_handler _ reqd =
  Reqd.respond_with_string reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK) "ok"

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  Miou_unix.run ~domains:0 @@ fun () ->
  (try
     Ache_miou.Server.run ~on_error:(fun exn -> prerr_endline ("on_error: " ^ Printexc.to_string exn))
       ~request_handler ~error_handler Unix.(ADDR_INET (inet_addr_loopback, port))
   with exn -> Printf.printf "Server.run raised: %s\n%!" (Printexc.to_string exn))
