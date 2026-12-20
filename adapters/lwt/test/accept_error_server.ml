open Ache

let request_handler _ reqd =
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
    "ok"

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let () =
  Lwt_main.run
    (Ache_lwt.Server.run
       ~date:false
       ~idle_timeout:None
       ~on_listen:(function
         | ADDR_INET (_, port) -> Printf.printf "listening %d\n%!" port
         | ADDR_UNIX _ -> assert false)
       ~on_error:(fun exn ->
         Printf.printf "on_error %s\n%!" (Printexc.to_string exn))
       ~request_handler
       ~error_handler
       (ADDR_INET (Unix.inet_addr_loopback, 0)))
