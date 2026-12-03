(* server_ache_miou.ml over TLS (ocaml-tls), with a certificate made at start.
   With [--domains N], each of N domains listens on the port with SO_REUSEPORT,
   as Ache_miou.Server.run does. *)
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
  let handler () =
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
  let rec accept handler listening orphans =
    clean_up orphans;
    match Miou_unix.accept listening with
    | exception Unix.Unix_error ((EMFILE | ENFILE), _, _) ->
      Miou.yield ();
      accept handler listening orphans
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
      accept handler listening orphans
  in
  let addr = Unix.ADDR_INET (Unix.inet_addr_loopback, s.port) in
  match s.domains with
  | None ->
    Miou_unix.run ~domains:0 @@ fun () ->
    let listening = Miou_unix.tcpv4 () in
    Miou_unix.bind_and_listen ~backlog:4096 listening addr;
    accept (handler ()) listening (Miou.orphans ())
  | Some domains ->
    Miou_unix.run ~domains:(domains - 1) @@ fun () ->
    let serve () =
      Option.iter
        (fun n -> Gc.set { (Gc.get ()) with minor_heap_size = n })
        s.minor_heap_words;
      let listening = Miou_unix.tcpv4 () in
      Miou_unix.bind_and_listen
        ~backlog:4096
        ~reuseaddr:true
        ~reuseport:true
        listening
        addr;
      accept (handler ()) listening (Miou.orphans ())
    in
    let self = Miou.Domain.self () in
    let others =
      List.filter
        (fun domain -> not (Miou.Domain.Uid.equal domain self))
        (Miou.Domain.all ())
    in
    (match
       Miou.await_first
         (Miou.async serve :: List.map (fun pin -> Miou.call ~pin serve) others)
     with
    | Ok () -> ()
    | Error exn -> raise exn)
