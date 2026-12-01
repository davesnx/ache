let rec fill_descriptors fds =
  match Unix.openfile "/dev/null" [ O_RDONLY; O_CLOEXEC ] 0 with
  | fd -> fill_descriptors (fd :: fds)
  | exception Unix.Unix_error (EMFILE, _, _) -> fds

let () =
  Eio_main.run @@ fun env ->
  (match fill_descriptors [] with fd :: _ -> Unix.close fd | [] -> ());
  match
    Ache_eio.Server.run
      ~domains:2
      ~on_listen:(fun _ -> print_endline "on_listen")
      ~on_error:raise
      ~net:(Eio.Stdenv.net env)
      ~domain_mgr:(Eio.Stdenv.domain_mgr env)
      ~request_handler:(fun _ _ -> assert false)
      ~error_handler:(fun _ ?request:_ _ _ -> assert false)
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  with
  | () -> print_endline "returned"
  | exception Unix.Unix_error (EMFILE, _, _) -> print_endline "raised EMFILE"
  | exception exn -> Printf.printf "raised %s\n" (Printexc.to_string exn)
