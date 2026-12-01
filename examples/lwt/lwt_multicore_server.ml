open Ache

let request_handler _client_address reqd =
  let body = "Hello, world!\n" in
  let headers = Headers.of_list [ "content-type", "text/plain" ] in
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers `OK)
    body

let error_handler _client_address ?request:_ error start_response =
  let body = start_response Headers.empty in
  (match error with
  | `Exn exn -> prerr_endline (Printexc.to_string exn)
  | _ -> ());
  Body.Writer.write_string
    body
    (Status.to_string (Server_connection.error_status error));
  Body.Writer.close body

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let processes = int_of_string Sys.argv.(2) in
  let rec fork n = if n > 1 && Lwt_unix.fork () <> 0 then fork (n - 1) in
  fork processes;
  Lwt_main.run
    (Ache_lwt.Server.run
       ~reuse_port:true
       ~on_listen:(function
         | Unix.ADDR_INET (_, port) ->
           Printf.printf
             "Listening on 127.0.0.1:%d in process %d\n%!"
             port
             (Unix.getpid ())
         | ADDR_UNIX _ -> ())
       ~on_error:(fun exn ->
         prerr_endline ("connection error: " ^ Printexc.to_string exn))
       ~request_handler
       ~error_handler
       Unix.(ADDR_INET (inet_addr_loopback, port)))
