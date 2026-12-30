open Ache

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Miou_unix.run ~domains:0 @@ fun () ->
  let client_end, server_end = Unix.socketpair Unix.PF_UNIX Unix.SOCK_STREAM 0 in
  let client_end = Miou_unix.of_file_descr client_end in
  let server_end = Miou_unix.of_file_descr server_end in
  let main =
    Miou.async (fun () ->
      let client = Ache_miou.Client.create_connection client_end in
      let body =
        Ache_miou.Client.request client
          (Request.create
             ~headers:(Headers.of_list [ "host", "x"; "content-length", Sys.argv.(1) ])
             `POST "/")
          ~error_handler:(fun _ -> ())
          ~response_handler:(fun _ _ -> ())
      in
      Body.Writer.write_string body (String.make (int_of_string Sys.argv.(1)) 'a');
      Body.Writer.flush body ignore;
      Miou_unix.sleep 0.5;
      let from = Unix.gettimeofday () in
      print_endline "calling Client.shutdown";
      Ache_miou.Client.shutdown client;
      Printf.printf "Client.shutdown returned after %.2f s\n%!" (Unix.gettimeofday () -. from))
  in
  let timer = Miou.async (fun () -> Miou_unix.sleep 5.0) in
  (match Miou.await_first [ main; timer ] with
   | Ok () -> ()
   | Error exn -> print_endline (Printexc.to_string exn));
  print_endline "end of test (5 s limit reached if no 'returned' line above)";
  Miou_unix.close client_end;
  Miou_unix.close server_end
