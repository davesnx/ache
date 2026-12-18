open Soak_handler

let () =
  let port = int_of_string Sys.argv.(1) in
  let domains = try int_of_string Sys.argv.(2) with _ -> 1 in
  Miou_unix.run
    ~domains:(Int.max 0 (domains - 1))
    (fun () ->
       Ache_miou.Server.run
         ~domains
         ~backlog:512
         ~on_listen:(fun _ -> print_endline "ready")
         ~on_error:(fun e ->
           prerr_endline ("server error: " ^ Printexc.to_string e))
         ~request_handler:(request_handler ?proxy:None)
         ~error_handler
         Unix.(ADDR_INET (inet_addr_loopback, port)))
