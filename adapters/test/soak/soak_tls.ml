open Soak_handler

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let addr = Unix.(ADDR_INET (inet_addr_loopback, port)) in
  let tls = Ache_test_certs.(server_config (generate ())) in
  let on_error e = prerr_endline ("server error: " ^ Printexc.to_string e) in
  let on_handshake_error _ e =
    prerr_endline ("handshake: " ^ Printexc.to_string e)
  in
  match Sys.argv.(2) with
  | "eio" ->
    Eio_main.run (fun env ->
      Eio.Switch.run (fun sw ->
        let socket =
          Eio.Net.listen
            ~reuse_addr:true
            ~backlog:512
            ~sw
            (Eio.Stdenv.net env)
            (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
        in
        ready_eio (Eio.Net.listening_addr socket);
        Eio.Net.run_server
          socket
          ~on_error
          (Ache_eio_tls.Server.create_connection_handler
             ~tls
             ~on_handshake_error
             ~request_handler:(request_handler ?proxy:None)
             ~error_handler)))
  | "lwt" ->
    let handler =
      Ache_lwt_tls.Server.create_connection_handler_with_fd
        ~tls
        ~on_handshake_error
        ~request_handler:(request_handler ?proxy:None)
        ~error_handler
    in
    Lwt_main.run
      (let open Lwt.Syntax in
       let fd = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
       Lwt_unix.setsockopt fd Unix.SO_REUSEADDR true;
       let* () = Lwt_unix.bind fd addr in
       Lwt_unix.listen fd 512;
       ready_unix (Lwt_unix.getsockname fd);
       let rec loop () =
         let* client, a = Lwt_unix.accept fd in
         Lwt.async (fun () -> handler client a);
         loop ()
       in
       loop ())
  | _ ->
    Miou_unix.run ~domains:0 (fun () ->
      let socket = Miou_unix.tcpv4 () in
      Miou_unix.bind_and_listen ~backlog:512 socket addr;
      ready_unix (Unix.getsockname (Miou_unix.to_file_descr socket));
      let orphans = Miou.orphans () in
      let rec clean () =
        match Miou.care orphans with
        | None | Some None -> ()
        | Some (Some p) ->
          (match Miou.await p with Ok () -> () | Error e -> on_error e);
          clean ()
      in
      let rec accept () =
        clean ();
        let client, a = Miou_unix.accept socket in
        ignore
          (Miou.async ~orphans (fun () ->
             Fun.protect
               ~finally:(fun () -> Miou_unix.close client)
               (fun () ->
                  Ache_miou_tls.Server.create_connection_handler_with_fd
                    ~tls
                    ~on_handshake_error
                    ~request_handler:(request_handler ?proxy:None)
                    ~error_handler
                    client
                    a)));
        accept ()
      in
      accept ())
