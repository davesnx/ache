
let request_handler _ _reqd = failwith "request_handler failed"
let error_handler _ ?request:_ _ _start_response = failwith "error_handler failed"

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let port = int_of_string Sys.argv.(1) in
  let calls = ref 0 in
  Miou_unix.run ~domains:0 @@ fun () ->
  let server =
    Miou.async (fun () ->
      Ache_miou.Server.run
        ~on_error:(fun exn ->
          incr calls;
          Printf.printf "on_error: %s\n%!" (Printexc.to_string exn))
        ~request_handler ~error_handler
        Unix.(ADDR_INET (inet_addr_loopback, port)))
  in
  Miou_unix.sleep 0.3;
  let client = Miou_unix.tcpv4 () in
  Miou_unix.connect client Unix.(ADDR_INET (inet_addr_loopback, port));
  Miou_unix.write client "GET / HTTP/1.1\r\nhost: x\r\n\r\n";
  let buf = Bytes.create 4096 in
  let n = try Miou_unix.read client buf with Unix.Unix_error _ -> 0 in
  Printf.printf "client read %d bytes: %S\n%!" n (Bytes.sub_string buf 0 n);
  Miou_unix.sleep 0.5;
  Printf.printf "on_error calls: %d\n%!" !calls;
  Miou_unix.close client;
  Miou.cancel server
