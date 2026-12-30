open Ache

let request_handler _ reqd =
  Body.Reader.close (Request_descriptor.request_body reqd);
  Request_descriptor.respond_with_string
    reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
    "ok"

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let () =
  Printexc.record_backtrace true;
  at_exit (fun () -> Printf.eprintf "SRV %.6f exit\n%!" (Unix.gettimeofday ()));
  Eio_main.run @@ fun env ->
  match
    Ache_eio.Server.run
      ~date:false
      ~domains:2
      ~backlog:256
      ~on_listen:(fun (`Tcp (_, port)) -> Printf.printf "listening %d\n%!" port)
      ~on_error:(fun exn ->
        Printf.eprintf "SRV %.6f on_error %s\n%!" (Unix.gettimeofday ()) (Printexc.to_string exn);
        Printf.printf "on_error %s\n%!" (Printexc.to_string exn))
      ~net:(Eio.Stdenv.net env)
      ~domain_mgr:(Eio.Stdenv.domain_mgr env)
      ~request_handler
      ~error_handler
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  with
  | () -> prerr_endline "SRV returned"; print_endline "returned"
  | exception exn ->
    Printf.eprintf "SRV %.6f raised %s\n%s%!" (Unix.gettimeofday ()) (Printexc.to_string exn) (Printexc.get_backtrace ());
    Printf.printf "raised %s\n%!" (Printexc.to_string exn)
