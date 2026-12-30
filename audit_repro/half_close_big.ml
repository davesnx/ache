open Ache

let size = 16 * 1024 * 1024
let errors = ref []

let request_handler _ reqd =
  Reqd.respond_with_string reqd
    (Response.create ~headers:(Headers.of_list [ "content-length", string_of_int size ]) `OK)
    (String.make size 'a')

let error_handler _ ?request:_ error start_response =
  errors := error :: !errors;
  Body.Writer.close (start_response Headers.empty)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let idle_timeout = match Sys.argv.(1) with "none" -> None | s -> Some (float_of_string s) in
  Miou_unix.run ~domains:0 @@ fun () ->
  let listening = Miou_unix.tcpv4 () in
  Miou_unix.bind_and_listen listening Unix.(ADDR_INET (inet_addr_loopback, 0));
  let addr = Unix.getsockname (Miou_unix.to_file_descr listening) in
  let server =
    Miou.async (fun () ->
      let socket, peer = Miou_unix.accept listening in
      Ache_miou.Server.create_connection_handler ?idle_timeout ~request_handler
        ~error_handler socket peer;
      Miou_unix.close socket)
  in
  let client = Miou_unix.tcpv4 () in
  Miou_unix.connect client addr;
  Miou_unix.write client "GET / HTTP/1.1\r\nhost: x\r\n\r\n";
  Unix.shutdown (Miou_unix.to_file_descr client) Unix.SHUTDOWN_SEND;
  Miou_unix.sleep 0.5;
  let buf = Bytes.create 65536 in
  let rec read_all total =
    match Miou_unix.read client buf with
    | 0 -> total
    | n -> read_all (total + n)
    | exception Unix.Unix_error (e, _, _) ->
      Printf.printf "read error %s\n" (Unix.error_message e); total
  in
  let total = read_all 0 in
  Printf.printf "idle_timeout=%s: received %d bytes (body %d + head), server errors: %d\n%!"
    Sys.argv.(1) total size (List.length !errors);
  Miou_unix.close client;
  let (_ : (unit, exn) result) = Miou.await server in
  Miou_unix.close listening
