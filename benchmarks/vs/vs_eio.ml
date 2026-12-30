let run ~port handler =
  let int_env v = Option.map int_of_string (Sys.getenv_opt v) in
  (match int_env "X10_QD", int_env "X10_SQPOLL" with
   | None, None -> Eio_main.run
   | queue_depth, polling_timeout -> fun f -> Eio_linux.run ?queue_depth ?polling_timeout f)
  @@ fun env ->
  Eio.Switch.run @@ fun sw ->
  let socket =
    Eio.Net.listen
      ~sw
      ~reuse_addr:true
      ~backlog:4096
      (Eio.Stdenv.net env)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, port))
  in
  Eio.Net.run_server
    socket
    ~on_error:(fun exn -> prerr_endline (Printexc.to_string exn))
    (fun flow addr ->
       Eio.Net.setsockopt flow Eio.Net.Sockopt.TCP_NODELAY true;
       handler ~sw flow addr)
