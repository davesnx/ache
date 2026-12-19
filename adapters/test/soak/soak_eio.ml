open Soak_handler

let () =
  let port = int_of_string Sys.argv.(1) in
  let domains = try int_of_string Sys.argv.(2) with _ -> 1 in
  Eio_main.run (fun env ->
    let net = Eio.Stdenv.net env in
    let proxy addr sw : proxy =
     fun ~on_response k ->
      Eio.Fiber.fork ~sw (fun () ->
        Eio.Switch.run (fun sw ->
          let flow = Eio.Net.connect ~sw net addr in
          let client = Ache_eio.Client.create_connection ~sw flow in
          let finished, resolve = Eio.Promise.create () in
          let finish () = ignore (Eio.Promise.try_resolve resolve ()) in
          k
            (Ache_eio.Client.request
               client
               upstream_request
               ~error_handler:(fun _ ->
                 prerr_endline "proxy: upstream error";
                 finish ())
               ~response_handler:(fun r b -> on_response r b ~finish));
          Eio.Promise.await finished;
          Eio.Promise.await (Ache_eio.Client.shutdown client)))
    in
    Eio.Switch.run (fun sw ->
      let socket =
        Eio.Net.listen
          ~reuse_addr:true
          ~backlog:512
          ~sw
          net
          (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
      in
      let upstream = Eio.Net.listening_addr socket in
      ready_eio upstream;
      Eio.Net.run_server
        socket
        ~additional_domains:(Eio.Stdenv.domain_mgr env, domains - 1)
        ~on_error:(fun e ->
          prerr_endline ("server error: " ^ Printexc.to_string e))
        (fun flow addr ->
           Eio.Switch.run (fun sw ->
             Ache_eio.Server.create_connection_handler
               ~request_handler:(request_handler ~proxy:(proxy upstream sw))
               ~error_handler
               flow
               addr))))
