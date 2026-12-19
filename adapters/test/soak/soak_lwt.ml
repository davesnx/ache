open Soak_handler

let () =
  let port = int_of_string Sys.argv.(1) in
  let upstream, listening = Lwt.wait () in
  let proxy : proxy =
   fun ~on_response k ->
    Lwt.async (fun () ->
      let open Lwt.Syntax in
      let* addr = upstream in
      let fd = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
      let* () = Lwt_unix.connect fd addr in
      let* client = Ache_lwt.Client.create_connection fd in
      let finished, resolve = Lwt.wait () in
      let finish () = if Lwt.is_sleeping finished then Lwt.wakeup resolve () in
      k
        (Ache_lwt.Client.request
           client
           upstream_request
           ~error_handler:(fun _ ->
             prerr_endline "proxy: upstream error";
             finish ())
           ~response_handler:(fun r b -> on_response r b ~finish));
      let* () = finished in
      Ache_lwt.Client.shutdown client)
  in
  Lwt_main.run
    (Ache_lwt.Server.run
       ~backlog:512
       ~on_listen:(fun addr ->
         Lwt.wakeup listening addr;
         ready_unix addr)
       ~on_error:(fun e ->
         prerr_endline ("server error: " ^ Printexc.to_string e))
       ~request_handler:(request_handler ~proxy)
       ~error_handler
       Unix.(ADDR_INET (inet_addr_loopback, port)))
