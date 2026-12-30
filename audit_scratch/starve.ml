open Ache

let request_handler _ reqd =
  Reqd.respond_with_string reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
    "ok"

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let flood port =
  let s = Unix.socket PF_INET SOCK_STREAM 0 in
  Unix.connect s (ADDR_INET (Unix.inet_addr_loopback, port));
  let req = String.concat "" (List.init 200 (fun _ -> "GET / HTTP/1.1\r\nHost: a\r\n\r\n")) in
  let req = Bytes.of_string req in
  if Unix.fork () = 0
  then (
    let buf = Bytes.create 65536 in
    let rec go () = if Unix.read s buf 0 65536 > 0 then go () in
    (try go () with _ -> ());
    exit 0)
  else (
    let t0 = Unix.gettimeofday () in
    (try
       while Unix.gettimeofday () -. t0 < float_of_string Sys.argv.(1) do
         ignore (Unix.write s req 0 (Bytes.length req))
       done
     with _ -> ());
    exit 0)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let listening = Unix.socket PF_INET SOCK_STREAM 0 in
  Unix.setsockopt listening SO_REUSEADDR true;
  Unix.bind listening (ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listening 16;
  let port = match Unix.getsockname listening with ADDR_INET (_, p) -> p | _ -> 0 in
  if Unix.fork () = 0 then (Unix.close listening; Unix.sleepf 0.3; flood port);
  if Unix.fork () = 0
  then (
    Unix.close listening;
    Unix.sleepf 1.0;
    let t0 = Unix.gettimeofday () in
    let s = Unix.socket PF_INET SOCK_STREAM 0 in
    Unix.connect s (ADDR_INET (Unix.inet_addr_loopback, port));
    let req = "GET / HTTP/1.1\r\nHost: a\r\nconnection: close\r\n\r\n" in
    ignore (Unix.write_substring s req 0 (String.length req));
    let buf = Bytes.create 4096 in
    let n = Unix.read s buf 0 4096 in
    Printf.printf "second client: %d bytes after %.3fs\n%!" n (Unix.gettimeofday () -. t0);
    exit 0);
  let listening = Lwt_unix.of_unix_file_descr listening in
  let max_gap = ref 0. in
  let rec ticker last =
    Lwt.bind (Lwt_unix.sleep 0.01) (fun () ->
      let now = Unix.gettimeofday () in
      if now -. last > !max_gap then max_gap := now -. last;
      ticker now)
  in
  Lwt.async (fun () -> ticker (Unix.gettimeofday ()));
  Lwt_main.run
    (let open Lwt.Syntax in
     let rec accept () =
       let* fd, addr = Lwt_unix.accept listening in
       Lwt.async (fun () ->
         Ache_lwt.Server.create_connection_handler ~request_handler ~error_handler addr fd);
       accept ()
     in
     Lwt.async accept;
     let conn = Lwt.return_unit in
     let* () = Lwt_unix.sleep 0.1 in
     let* () = Lwt.join [ conn; Lwt_unix.sleep (float_of_string Sys.argv.(1) +. 3.) ] in
     Printf.printf "max event-loop gap: %.3fs\n%!" !max_gap;
     Lwt.return_unit)
