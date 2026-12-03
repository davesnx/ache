(* server_ache_eio.ml over TLS (ocaml-tls), with a certificate made at start.
   With [--domains N], each of N domains listens on the port with SO_REUSEPORT,
   as Ache_eio.Server.run does. *)
let () =
  let s = Vs.settings () in
  let tls = Ache_test_certs.server_config (Ache_test_certs.generate ()) in
  (* [--timeouts off]: every server timeout [None]. *)
  let off = if s.timeouts then None else Some None in
  let handler () =
    Ache_eio_tls.Server.create_connection_handler
      ~config:(Vs_ache.config s)
      ?idle_timeout:off
      ?head_timeout:off
      ?close_timeout:off
      ?body_timeout:off
      ?write_timeout:off
      ~ktls:(Sys.getenv_opt "ACHE_KTLS" = Some "1")
      ~tls
      ~request_handler:(fun _ reqd -> Vs_ache.Handler.handle reqd)
      ~error_handler:(fun _ -> Vs_ache.error_handler)
  in
  match s.domains with
  | None ->
    let handler = handler () in
    Vs_eio.run ~port:s.port (fun ~sw:_ flow addr -> handler flow addr)
  | Some domains ->
    Eio_main.run @@ fun env ->
    let net = Eio.Stdenv.net env in
    let serve () =
      Option.iter
        (fun n -> Gc.set { (Gc.get ()) with minor_heap_size = n })
        s.minor_heap_words;
      let handler = handler () in
      Eio.Switch.run @@ fun sw ->
      let socket =
        Eio.Net.listen
          ~sw
          ~reuse_addr:true
          ~reuse_port:true
          ~backlog:4096
          net
          (`Tcp (Eio.Net.Ipaddr.V4.loopback, s.port))
      in
      Eio.Net.run_server
        socket
        ~on_error:(fun exn -> prerr_endline (Printexc.to_string exn))
        (fun flow addr ->
           Eio.Net.setsockopt flow Eio.Net.Sockopt.TCP_NODELAY true;
           handler flow addr)
    in
    Eio.Fiber.all
      (serve
      :: List.init (domains - 1) (fun _ () ->
        Eio.Domain_manager.run (Eio.Stdenv.domain_mgr env) serve))
