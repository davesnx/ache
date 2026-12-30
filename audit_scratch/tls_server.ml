open Ache

let big = String.make (1 lsl 20) 'x'

let request_handler _ reqd =
  Reqd.respond_with_string reqd
    (Response.create
       ~headers:(Headers.of_list [ "content-length", string_of_int (String.length big) ])
       `OK)
    big

let error_handler _ ?request:_ error start_response =
  prerr_endline
    ("error_handler: "
     ^ match error with `Exn e -> Printexc.to_string e | #Status.standard as s -> Status.to_string s);
  Body.Writer.close (start_response Headers.empty)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let certs = Ache_test_certs.generate () in
  let tls = Ache_test_certs.server_config certs in
  let head_timeout = Option.map float_of_string (Sys.getenv_opt "HEAD") in
  let idle_timeout = Option.map float_of_string (Sys.getenv_opt "IDLE") in
  Lwt_main.run
    (let open Lwt.Syntax in
     let listening = Lwt_unix.socket PF_INET SOCK_STREAM 0 in
     Lwt_unix.setsockopt listening SO_REUSEADDR true;
     let* () = Lwt_unix.bind listening (ADDR_INET (Unix.inet_addr_loopback, int_of_string Sys.argv.(1))) in
     Lwt_unix.listen listening 16;
     prerr_endline "listening";
     let rec accept () =
       let* fd, addr = Lwt_unix.accept listening in
       let t0 = Unix.gettimeofday () in
       Lwt.async (fun () ->
         let+ () =
           Ache_lwt_tls.Server.create_connection_handler_with_fd
             ?idle_timeout ?head_timeout ~tls ~request_handler ~error_handler addr fd
         in
         Printf.eprintf "connection done after %.2fs\n%!" (Unix.gettimeofday () -. t0));
       accept ()
     in
     accept ())
