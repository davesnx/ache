let ballast =
  let mib =
    match Sys.getenv_opt "BALLAST_MB" with
    | Some s -> int_of_string s
    | None -> 0
  in
  let n = mib * 1024 * 1024 / 160 in
  let rec go acc i =
    if i = 0 then acc else go (String.make 128 (Char.chr (i land 255)) :: acc) (i - 1)
  in
  ref (go [] n)

let () =
  let s = Vs.settings () in
  let off = if s.timeouts then None else Some None in
  let tls = Ache_test_certs.server_config (Ache_test_certs.generate ()) in
  let handler =
    Ache_lwt_tls.Server.create_connection_handler_with_fd
      ~tls
      ~config:(Vs_ache.config s)
      ?idle_timeout:off
      ?head_timeout:off
      ?close_timeout:off
      ?body_timeout:off
      ?write_timeout:off
      ~request_handler:(fun _ reqd -> Vs_ache.Handler.handle reqd)
      ~error_handler:(fun _ -> Vs_ache.error_handler)
  in
  Vs_lwt.run ~port:s.port (fun addr fd -> handler fd addr)
