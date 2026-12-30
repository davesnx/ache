open Ache

let ok_response = Response.create `OK

let get = "GET / HTTP/1.1\r\nHost: a\r\n\r\n"

(* S1: the handler of a pipelined second request raises. *)
let s1 mode =
  let n = ref 0 in
  let t =
    Sim.create ~mode (fun reqd ->
      incr n;
      if !n = 2 then failwith "boom in handler 2";
      Reqd.respond_with_string reqd ok_response "one")
  in
  Sim.start t;
  Sim.push t [ get ^ get ];
  Sim.report
    (Printf.sprintf "S1 pipelined handler 2 raises (%s)"
       (match mode with Sim.Sync -> "sync" | Deferred -> "deferred"))
    t

(* S1b: control: the handler of the first request raises. *)
let s1b () =
  let t = Sim.create (fun _ -> failwith "boom in handler 1") in
  Sim.start t;
  Sim.push t [ get ];
  Sim.report "S1b handler 1 raises (control)" t

(* S2: closing response, then the handler reads the body. *)
let s2 () =
  let got = Stdlib.Buffer.create 16 in
  let result = ref "none" in
  let t =
    Sim.create (fun reqd ->
      Reqd.respond_with_string
        reqd
        (Response.create ~headers:(Headers.of_list [ "connection", "close" ]) `OK)
        "bye";
      let body = Reqd.request_body reqd in
      let rec go () =
        Body.Reader.schedule_read
          body
          ~on_eof:(fun () -> result := "eof")
          ~on_error:(fun () -> result := "error")
          ~on_read:(fun bs ~off ~len ->
            Stdlib.Buffer.add_string got (Bigstring.substring bs ~off ~len);
            go ())
      in
      go ())
  in
  Sim.start t;
  Sim.push t [ "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 10\r\n\r\n01234" ];
  Sim.push t [ "56789" ];
  Sim.report "S2 closing response, body read after respond" t;
  Printf.printf "  body received: %S, ended with: %s\n" (Stdlib.Buffer.contents got) !result

(* S3: closing response, body never read: does the server keep reading? *)
let s3 () =
  let t =
    Sim.create (fun reqd ->
      Reqd.respond_with_string
        reqd
        (Response.create ~headers:(Headers.of_list [ "connection", "close" ]) `OK)
        "bye")
  in
  Sim.start t;
  Sim.push t [ "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n" ];
  for _ = 1 to 1000 do
    Sim.push t [ "5\r\nhello\r\n" ]
  done;
  Sim.report "S3 closing response, unread chunked body, 1000 more chunks" t

(* S4: writes for 3 pipelined requests in one read. *)
let s4 mode =
  let t = Sim.create ~mode (fun reqd -> Reqd.respond_with_string reqd ok_response "x") in
  Sim.start t;
  Sim.push t [ get ^ get ^ get ];
  Sim.report
    (Printf.sprintf "S4 3 pipelined GETs in one read (%s)"
       (match mode with Sim.Sync -> "sync" | Deferred -> "deferred"))
    t

let () =
  let only = if Array.length Sys.argv > 1 then Some Sys.argv.(1) else None in
  let run name f = match only with None -> f () | Some o when o = name -> f () | Some _ -> () in
  run "s1" (fun () -> s1 Sim.Deferred; s1 Sim.Sync);
  run "s1b" s1b;
  run "s2" s2;
  run "s3" s3;
  run "s4" (fun () -> s4 Sim.Deferred; s4 Sim.Sync)

let s5 name input =
  let t = Sim.create Diff_echo.echo in
  Sim.start t;
  Sim.push t [ input ];
  Sim.report name t;
  Printf.printf "  error_code: %s\n"
    (match Server_connection.error_code t.Sim.conn with None -> "none" | Some (`Exn e) -> Printexc.to_string e | Some _ -> "some")

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s5" then (
    s5 "S5 bad chunk data" "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhelloXX0\r\n\r\n";
    s5 "S5 bad chunk size" "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\nzz\r\n";
    s5 "S5 bad chunk, handler does not read" "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\nzz\r\n")

let s6 name handler input =
  let t = Sim.create handler in
  Sim.start t;
  Sim.push t [ input ];
  Sim.report name t

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s6" then (
    let bad = "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\nzz\r\n" in
    s6 "S6 bad chunk, handler waits" (fun _ -> ()) bad;
    s6 "S6 bad chunk, on_error ignores" (fun reqd ->
      Body.Reader.schedule_read (Reqd.request_body reqd) ~on_eof:ignore ~on_error:ignore
        ~on_read:(fun _ ~off:_ ~len:_ -> ())) bad;
    s6 "S6 bad chunk, on_error responds" (fun reqd ->
      Body.Reader.schedule_read (Reqd.request_body reqd) ~on_eof:ignore
        ~on_error:(fun () -> Reqd.respond_with_string reqd (Response.create `Bad_request) "x")
        ~on_read:(fun _ ~off:_ ~len:_ -> ())) bad)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s1r" then (
    Sim.resume_after_exn := true;
    s1 Sim.Deferred)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s7" then (
    Sim.stall_writes := true;
    let body = String.make 65536 'x' in
    let handled = ref 0 in
    let t = Sim.create (fun reqd -> incr handled; Reqd.respond_with_string reqd ok_response body) in
    Sim.start t;
    let batch = String.concat "" (List.init 100 (fun _ -> get)) in
    for _ = 1 to 100 do Sim.push t [ batch ] done;
    Gc.full_major ();
    let st = Gc.stat () in
    Printf.printf "S7 client pipelines 10000 GETs (270 KB) and never reads\n  handled: %d  bytes in first stalled write: %d  reader: %s\n  writer bytes pending now: %d  heap words: %d\n"
      !handled !Sim.stalled (Sim.st_r t.Sim.read_state)
      (match Server_connection.next_write_operation t.Sim.conn with `Write io -> IOVec.lengthv io | _ -> 0)
      st.Gc.heap_words)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s8" then (
    let t = Sim.create (fun reqd -> Reqd.respond_with_string reqd ok_response "hello") in
    Sim.start t;
    Sim.push ~eof:true t [ "CONNECT a:1 HTTP/1.1\r\nHost: a:1\r\n\r\n" ];
    Sim.report "S8 CONNECT answered by a plain 200 handler, then client EOF" t;
    Printf.printf "  eof still undelivered: %b  read_timeout: %s\n" t.Sim.eof_after_input
      (match Server_connection.read_timeout t.Sim.conn with None -> "None" | Some (`Idle, _) -> "Idle" | Some (`Head, _) -> "Head"))

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s9" then (
    let t = Sim.create (fun reqd ->
      let b = Reqd.respond_with_streaming reqd ok_response in
      Body.Writer.write_string b "tunnel data";
      Body.Writer.close b) in
    Sim.start t;
    Sim.push ~eof:true t [ "CONNECT a:1 HTTP/1.1\r\nHost: a:1\r\n\r\n" ];
    Sim.report "S9 CONNECT 200 streaming body closed by app, then client EOF" t)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "ci" then (
    Random.init 7;
    let bad = ref 0 in
    for _ = 1 to 2_000_000 do
      let len = Random.int 20 in
      let a = String.init len (fun _ -> Char.chr (Random.int 256)) in
      let b =
        String.map
          (fun c ->
            match Random.int 4 with
            | 0 -> Char.uppercase_ascii c
            | 1 -> Char.lowercase_ascii c
            | 2 -> Char.chr (Random.int 256)
            | _ -> c)
          a
      in
      let expected = String.lowercase_ascii a = String.lowercase_ascii b in
      if Headers.ci_equal a b <> expected then (
        incr bad;
        if !bad < 5 then Printf.printf "ci_equal %S %S = %b\n" a b (not expected))
    done;
    Printf.printf "ci_equal mismatches: %d\n" !bad)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "perf" then (
    List.iter
      (fun n ->
        let t = Sim.create (fun reqd -> Reqd.respond_with_string reqd ok_response "x") in
        Sim.start t;
        let batch = String.concat "" (List.init n (fun _ -> get)) in
        let w0 = Gc.minor_words () in
        let t0 = Unix.gettimeofday () in
        Sim.push t [ batch ];
        let dt = Unix.gettimeofday () -. t0 in
        Printf.printf "pipelined %6d in one read: %.2f us/req, %.0f minor words/req, writes %d\n"
          n (dt *. 1e6 /. float n) ((Gc.minor_words () -. w0) /. float n) t.Sim.writes)
      [ 10; 100; 1000; 10000; 50000 ];
    List.iter
      (fun size ->
        let t = Sim.create (fun reqd ->
          let body = Reqd.request_body reqd in
          let rec go () = Body.Reader.schedule_read body ~on_eof:(fun () -> Reqd.respond_with_string reqd ok_response "x") ~on_error:ignore ~on_read:(fun _ ~off:_ ~len:_ -> go ()) in go ()) in
        Sim.start t;
        let head = Printf.sprintf "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n" in
        let chunk = "1\r\nx\r\n" in
        let body = String.concat "" (List.init size (fun _ -> chunk)) ^ "0\r\n\r\n" in
        let w0 = Gc.minor_words () in
        let t0 = Unix.gettimeofday () in
        Sim.push t [ head ^ body ];
        let dt = Unix.gettimeofday () -. t0 in
        Printf.printf "chunked body of %6d one-byte chunks in one read: %.3f us/chunk %.1f words/chunk, out=%d bytes\n"
          size (dt *. 1e6 /. float size) ((Gc.minor_words () -. w0) /. float size) (Stdlib.Buffer.length t.Sim.out))
      [ 1000; 10000; 100000 ])

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s10" then (
    let recorder = { Recorder.got = ""; eof = false } in
    let got = Stdlib.Buffer.create 16 in
    let ended = ref "none" in
    let t = Sim.create (fun reqd ->
      let body = Reqd.request_body reqd in
      let rec go () =
        Body.Reader.schedule_read body
          ~on_eof:(fun () -> ended := "eof")
          ~on_error:(fun () -> ended := "error")
          ~on_read:(fun bs ~off ~len -> Stdlib.Buffer.add_string got (Bigstring.substring bs ~off ~len); go ())
      in
      go ();
      Reqd.respond_with_upgrade reqd Headers.empty (Runtime.make (module Recorder) recorder)) in
    Sim.start t;
    Sim.push t [ "POST / HTTP/1.1\r\nHost: a\r\nConnection: upgrade\r\nUpgrade: x\r\nContent-Length: 10\r\n\r\n01234" ];
    Sim.push t [ "56789PROTO" ];
    Sim.report "S10 upgrade request with a body, 101 sent before the body is read" t;
    Printf.printf "  request body got %S, ended with %s\n  new protocol got %S\n"
      (Stdlib.Buffer.contents got) !ended recorder.got)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s11" then (
    let seen = ref [] in
    let t = Sim.create (fun reqd ->
      seen := (Reqd.request reqd).target :: !seen;
      Reqd.respond_with_string reqd (Response.create `Unauthorized) "no") in
    Sim.start t;
    Sim.push t [ "POST /upload HTTP/1.1\r\nHost: a\r\nExpect: 100-continue\r\nContent-Length: 20\r\n\r\n" ];
    Sim.push t [ "GET /next HTTP/1.1\r\nHost: a\r\n\r\n" ];
    Sim.report "S11 Expect: 100-continue answered 401 without reading; client skips the body and reuses the connection" t;
    Printf.printf "  requests dispatched: %s\n" (String.concat ", " (List.rev !seen)))

let rt t =
  match Server_connection.read_timeout t.Sim.conn with
  | None -> "None" | Some (`Idle, _) -> "Idle" | Some (`Head, _) -> "Head"

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s12" then
    List.iter
      (fun (label, response) ->
        let t = Sim.create (fun reqd -> Reqd.respond_with_string reqd response "no") in
        Sim.start t;
        Sim.push t [ "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 100000\r\n\r\nabc" ];
        Sim.report label t;
        Printf.printf "  runtime is blocked in a read; asked again: next_read_operation=%s read_timeout=%s\n"
          (Sim.st_r (Server_connection.next_read_operation t.Sim.conn :> [ `Read | `Yield | `Close | `Idle ]))
          (rt t))
      [ "S12 close response, body unread, client stalls", Response.create ~headers:(Headers.of_list [ "connection", "close" ]) `OK
      ; "S12 413 (keep-alive), body unread, client stalls", Response.create `Content_too_large ]

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s13" then (
    let pending = ref None in
    let t = Sim.create (fun reqd -> pending := Some reqd) in
    Sim.start t;
    Sim.push t [ "GET / HTTP/1.1\r\nHost: a\r\nConnection: close\r\n\r\n" ];
    Printf.printf "S13 connection: close request, response not sent yet: reader=%s\n" (Sim.st_r t.Sim.read_state);
    Server_connection.report_exn t.Sim.conn End_of_file;
    Sim.run_queue t;
    (match !pending with
     | Some reqd -> (try Reqd.respond_with_string reqd ok_response "late" with e -> Printf.printf "  respond raised %s\n" (Printexc.to_string e))
     | None -> ());
    Sim.run_queue t;
    Sim.report "S13 then the adapter reports End_of_file (linger), then the handler responds" t;
    let t = Sim.create (fun reqd ->
      let b = Reqd.respond_with_streaming ~flush_headers_immediately:true reqd ok_response in
      Body.Writer.write_string b "part1";
      Body.Writer.flush b ignore;
      pending := None;
      ignore b) in
    Sim.start t;
    Sim.push t [ "GET / HTTP/1.1\r\nHost: a\r\nConnection: close\r\n\r\n" ];
    Server_connection.report_exn t.Sim.conn End_of_file;
    Sim.run_queue t;
    Sim.report "S13b streaming response in progress, adapter reports End_of_file" t)

let () =
  if Array.length Sys.argv > 1 && Sys.argv.(1) = "s14" then (
    let conn = Server_connection.create (fun reqd ->
      Reqd.respond_with_string reqd
        (Response.create ~headers:(Headers.of_list [ "connection", "close" ]) `OK) "no") in
    let op () = match Server_connection.next_read_operation conn with `Read -> "Read" | `Yield -> "Yield" | `Close -> "Close" in
    let rt () = match Server_connection.read_timeout conn with None -> "None" | Some (`Idle, _) -> "Idle" | Some (`Head, _) -> "Head" in
    let woken = ref false in
    Printf.printf "S14 eio order: reader asks first, then writer runs\n  start: %s\n" (op ());
    let s = "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 100000\r\n\r\nabc" in
    let n = Server_connection.read conn (Bigstring.of_string s ~off:0 ~len:(String.length s)) ~off:0 ~len:(String.length s) in
    Printf.printf "  read consumed %d/%d; next_read_operation=%s read_timeout=%s  (runtime now blocks in read)\n" n (String.length s) (op ()) (rt ());
    let rec drain () =
      match Server_connection.next_write_operation conn with
      | `Write io -> Server_connection.report_write_result conn (`Ok (IOVec.lengthv io)); drain ()
      | `Yield -> Server_connection.yield_writer conn (fun () -> ignore (drain ())); "Yield"
      | `Close _ -> "Close"
    in
    Printf.printf "  writer ends with %s; a reader wakeup could not be delivered (no yield_reader callback): woken=%b\n" (drain ()) !woken;
    Printf.printf "  asked now: next_read_operation=%s read_timeout=%s\n" (op ()) (rt ()))
