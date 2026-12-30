let () =
  Sys.set_signal Sys.sigusr2
    (Sys.Signal_handle
       (fun _ ->
         Gc.compact ();
         let s = Gc.stat () in
         Printf.eprintf "gcstat live_words=%d heap_words=%d\n%!" s.live_words s.heap_words))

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

(* server_ache_miou.ml over TLS (ocaml-tls), with a certificate made at
   start. *)
let rec clean_up orphans =
  match Miou.care orphans with
  | None | Some None -> ()
  | Some (Some prm) ->
    (match Miou.await prm with
    | Ok () -> ()
    | Error exn -> prerr_endline (Printexc.to_string exn));
    clean_up orphans

let () =
  let s = Vs.settings () in
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  (* [--timeouts off]: every server timeout [None]. *)
  let off = if s.timeouts then None else Some None in
  let tls = Ache_test_certs.server_config (Ache_test_certs.generate ()) in
  let handler =
    Ache_miou_tls.Server.create_connection_handler_with_fd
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
  Miou_unix.run ~domains:0 @@ fun () ->
  let listening = Miou_unix.tcpv4 () in
  Miou_unix.bind_and_listen
    ~backlog:4096
    listening
    (Unix.ADDR_INET (Unix.inet_addr_loopback, s.port));
  let rec accept orphans =
    clean_up orphans;
    match Miou_unix.accept listening with
    | exception Unix.Unix_error ((EMFILE | ENFILE), _, _) ->
      Miou.yield ();
      accept orphans
    | socket, addr ->
      (try
         Unix.setsockopt (Miou_unix.to_file_descr socket) Unix.TCP_NODELAY true
       with
      | Unix.Unix_error _ -> ());
      ignore
        (Miou.async ~orphans (fun () ->
           Fun.protect
             ~finally:(fun () -> Miou_unix.close socket)
             (fun () -> handler socket addr))
         : unit Miou.t);
      accept orphans
  in
  accept (Miou.orphans ())
