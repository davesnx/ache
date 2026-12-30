open Ache
open Lwt.Infix

let count = ref 0

let request_handler _ reqd =
  incr count;
  if !count = 2 then failwith "boom in handler 2";
  Reqd.respond_with_string reqd (Response.create `OK) "one"

let error_handler _ ?request:_ _ start = Body.Writer.close (start Headers.empty)

let () =
  Lwt_main.run
    (Lwt_unix.with_timeout 10.0 (fun () ->
       let listening = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
       Lwt_unix.setsockopt listening Unix.SO_REUSEADDR true;
       Lwt_unix.bind listening Unix.(ADDR_INET (inet_addr_loopback, 0)) >>= fun () ->
       Lwt_unix.listen listening 16;
       let addr = Lwt_unix.getsockname listening in
       Lwt.async (fun () ->
         Lwt_unix.accept listening >>= fun (socket, client_addr) ->
         Ache_lwt.Server.create_connection_handler ~request_handler ~error_handler client_addr socket);
       let socket = Lwt_unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
       Lwt_unix.connect socket addr >>= fun () ->
       let req = "GET / HTTP/1.1\r\nHost: a\r\n\r\n" in
       let s = req ^ req in
       Lwt_unix.write_string socket s 0 (String.length s) >>= fun _ ->
       let buf = Bytes.create 4096 in
       let acc = Buffer.create 64 in
       let rec loop () =
         Lwt_unix.read socket buf 0 4096 >>= function
         | 0 -> Lwt.return_unit
         | n -> Buffer.add_subbytes acc buf 0 n; loop ()
       in
       Lwt.catch loop (fun e -> Buffer.add_string acc ("<" ^ Printexc.to_string e ^ ">"); Lwt.return_unit) >|= fun () ->
       Printf.printf "lwt, pipelined, handler 2 raises: client got %S\n" (Buffer.contents acc)))
