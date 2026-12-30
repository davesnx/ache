open Ache

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let request_handler _ reqd =
  Reqd.respond_with_string reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
    "ok"

let () =
  let port = int_of_string Sys.argv.(1)
  and domains = int_of_string Sys.argv.(2) in
  Eio_main.run @@ fun env ->
  match
    Ache_eio.Server.run ~domains
      ~on_error:(fun exn -> Printf.printf "on_error: %s\n%!" (Printexc.to_string exn))
      ~net:(Eio.Stdenv.net env) ~domain_mgr:(Eio.Stdenv.domain_mgr env)
      ~request_handler ~error_handler
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
  with
  | (_ : unit) -> print_endline "Server.run returned"
  | exception exn ->
    Printf.printf "Server.run raised: %s\n%!" (Printexc.to_string exn)
