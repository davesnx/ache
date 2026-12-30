open Ache

let count = ref 0
let raise_on_second = ref false

let handler body (_ : Eio.Net.Sockaddr.stream) reqd =
  incr count;
  if !raise_on_second && !count = 2 then failwith "boom in handler 2";
  Reqd.respond_with_string reqd (Response.create `OK) body

let error_handler (_ : Eio.Net.Sockaddr.stream) ?request:_ _ start =
  Body.Writer.close (start Headers.empty)

let with_server ~body f =
  Eio_main.run @@ fun env ->
  let clock = Eio.Stdenv.clock env in
  Eio.Switch.run @@ fun sw ->
  let net = Eio.Stdenv.net env in
  let listening =
    Eio.Net.listen ~sw ~backlog:16 ~reuse_addr:true net
      (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0))
  in
  let finished = ref 0 in
  Eio.Fiber.fork_daemon ~sw (fun () ->
    let rec accept () =
      Eio.Net.accept_fork ~sw listening ~on_error:raise (fun socket addr ->
        Ache_eio.Server.create_connection_handler
          ~request_handler:(handler body) ~error_handler socket addr;
        incr finished);
      accept ()
    in
    accept ());
  f ~sw ~net ~clock (Eio.Net.listening_addr listening) finished

let connect_hang () =
  with_server ~body:"hello" (fun ~sw ~net ~clock addr finished ->
    let flow = Eio.Net.connect ~sw net addr in
    Eio.Flow.copy_string "CONNECT a:1 HTTP/1.1\r\nHost: a:1\r\n\r\n" flow;
    let buf = Cstruct.create 4096 in
    let n = Eio.Flow.single_read flow buf in
    Printf.printf "CONNECT: client got %S\n%!" (Cstruct.to_string ~len:n buf);
    Eio.Flow.close flow;
    Eio.Time.sleep clock 2.0;
    Printf.printf "CONNECT: 2 s after the client closed, server connections finished: %d\n%!" !finished;
    let flow = Eio.Net.connect ~sw net addr in
    Eio.Flow.copy_string "GET / HTTP/1.1\r\nHost: a\r\nConnection: close\r\n\r\n" flow;
    let n = Eio.Flow.single_read flow buf in
    ignore n;
    Eio.Flow.close flow;
    Eio.Time.sleep clock 0.5;
    Printf.printf "control GET with close: server connections finished: %d\n%!" !finished;
    exit 0)

let flood () =
  let body = String.make 65536 'x' in
  with_server ~body (fun ~sw ~net ~clock addr _ ->
    let flow = Eio.Net.connect ~sw net addr in
    let req = "GET / HTTP/1.1\r\nHost: a\r\n\r\n" in
    let batch = String.concat "" (List.init 1000 (fun _ -> req)) in
    let rss () =
      let ic = open_in "/proc/self/status" in
      let rec go () =
        match input_line ic with
        | l when String.starts_with ~prefix:"VmRSS" l -> close_in ic; l
        | _ -> go ()
        | exception End_of_file -> close_in ic; "?"
      in
      go ()
    in
    Printf.printf "flood: before %s\n%!" (rss ());
    for _ = 1 to 10 do Eio.Flow.copy_string batch flow; Eio.Time.sleep clock 0.05 done;
    Eio.Time.sleep clock 0.5;
    Printf.printf "flood: after sending 10000 GETs (%d KB) and reading nothing: %s\n%!"
      (10 * String.length batch / 1024) (rss ());
    exit 0)

let pipe_raise () =
  raise_on_second := true;
  with_server ~body:"one" (fun ~sw ~net ~clock:_ addr _ ->
    let flow = Eio.Net.connect ~sw net addr in
    let req = "GET / HTTP/1.1\r\nHost: a\r\n\r\n" in
    Eio.Flow.copy_string (req ^ req) flow;
    let got = Eio.Buf_read.(parse_exn take_all) ~max_size:100000 flow in
    Printf.printf "pipelined, handler 2 raises: client got %S\n%!" got;
    exit 0)

let () = match Sys.argv.(1) with "connect" -> connect_hang () | "pipe-raise" -> pipe_raise () | _ -> flood ()
