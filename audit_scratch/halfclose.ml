open Ache

let size = 16 * 1024 * 1024
let big = String.make size 'x'
let chunk = String.make 65536 'x'

let stream reqd headers =
  let body = Reqd.respond_with_streaming reqd (Response.create ~headers `OK) in
  let rec loop sent =
    if sent >= size
    then Body.Writer.close body
    else (
      Body.Writer.write_string body chunk;
      Body.Writer.flush body (fun _ -> loop (sent + 65536)))
  in
  loop 0

let request_handler _ reqd =
  let cl = Headers.of_list [ "content-length", string_of_int size ] in
  match (Reqd.request reqd).target with
  | "/string" -> Reqd.respond_with_string reqd (Response.create ~headers:cl `OK) big
  | "/stream" -> stream reqd cl
  | _ -> stream reqd Headers.empty

let error_handler _ ?request:_ error start_response =
  prerr_endline
    ("error_handler: "
     ^ match error with `Exn e -> Printexc.to_string e | #Status.standard as s -> Status.to_string s);
  Body.Writer.close (start_response Headers.empty)

let () =
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  let idle_timeout = Option.map float_of_string (Sys.getenv_opt "IDLE") in
  let head_timeout = Option.map float_of_string (Sys.getenv_opt "HEAD") in
  Lwt_main.run
    (let open Lwt.Syntax in
     let listening = Lwt_unix.socket PF_INET SOCK_STREAM 0 in
     Lwt_unix.setsockopt listening SO_REUSEADDR true;
     let* () = Lwt_unix.bind listening (ADDR_INET (Unix.inet_addr_loopback, int_of_string Sys.argv.(1))) in
     Lwt_unix.listen listening 64;
     let rec accept () =
       let* fd, addr = Lwt_unix.accept listening in
       Lwt.async (fun () ->
         Ache_lwt.Server.create_connection_handler ?idle_timeout ?head_timeout ~request_handler ~error_handler addr fd);
       accept ()
     in
     accept ())
