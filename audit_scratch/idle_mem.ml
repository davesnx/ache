open Ache

let count = ref 0

let request_handler _ reqd =
  incr count;
  if !count mod 20000 = 0
  then (
    Gc.full_major ();
    Printf.printf "requests=%d live_words=%d\n%!" !count (Gc.stat ()).live_words);
  Reqd.respond_with_string reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", "2" ]) `OK)
    "ok"

let error_handler _ ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let listening = Unix.socket PF_INET SOCK_STREAM 0 in
  Unix.setsockopt listening SO_REUSEADDR true;
  Unix.bind listening (ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listening 16;
  let port = match Unix.getsockname listening with ADDR_INET (_, p) -> p | _ -> 0 in
  let total = int_of_string Sys.argv.(1) in
  if Unix.fork () = 0
  then (
    Unix.close listening;
    let s = Unix.socket PF_INET SOCK_STREAM 0 in
    Unix.connect s (ADDR_INET (Unix.inet_addr_loopback, port));
    let req = "GET / HTTP/1.1\r\nHost: a\r\n\r\n" in
    let buf = Bytes.create 4096 in
    for _ = 1 to total do
      ignore (Unix.write_substring s req 0 (String.length req));
      ignore (Unix.read s buf 0 4096)
    done;
    exit 0);
  let listening = Lwt_unix.of_unix_file_descr listening in
  Lwt_main.run
    (let open Lwt.Syntax in
     let* fd, addr = Lwt_unix.accept listening in
     let idle_timeout = Option.map float_of_string (Sys.getenv_opt "IDLE") in
     let head_timeout = Option.map float_of_string (Sys.getenv_opt "HEAD") in
     Ache_lwt.Server.create_connection_handler ?idle_timeout ?head_timeout ~request_handler ~error_handler addr fd)
