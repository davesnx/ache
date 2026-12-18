open Ache
module Buffer = Ache_private.Runtime.Buffer

let size = 0x9000
let pooled () = Ache_private.Buffer_pool.pooled size
let piece c = String.make size c

type server =
  { conn : Server_connection.t
  ; input : Buffer.t
  ; output : Stdlib.Buffer.t
  }

let server ?(max_pending_output = 0x1000000) ?(input_size = size) handler =
  let config = { Config.default with max_pending_output } in
  { conn = Server_connection.create ~config handler
  ; input = Buffer.create ~expected:(fun () -> 0) input_size
  ; output = Stdlib.Buffer.create 0x10000
  }

let feed ?(chunk = max_int) t s =
  let rec go pos =
    match Server_connection.next_read_operation t.conn with
    | `Read when Buffer.unread t.input ->
      let (_ : int) = Buffer.get t.input ~f:(Server_connection.read t.conn) in
      go pos
    | `Read when pos < String.length s ->
      let n = ref 0 in
      Buffer.put
        t.input
        ~f:(fun buf ~off ~len k ->
          n := Int.min (Int.min chunk len) (String.length s - pos);
          Bigstring.blit_from_string s ~src_off:pos buf ~dst_off:off ~len:!n;
          k !n)
        ignore;
      let (_ : int) = Buffer.get t.input ~f:(Server_connection.read t.conn) in
      go (pos + !n)
    | `Read | `Yield | `Close -> pos
  in
  go 0

let feed_all t s =
  Alcotest.(check int) "input taken" (String.length s) (feed t s)

let feed_eof t =
  let (_ : int) = Buffer.get t.input ~f:(Server_connection.read_eof t.conn) in
  let (_ : [ `Read | `Yield | `Close ]) =
    Server_connection.next_read_operation t.conn
  in
  ()

let rec write_all t =
  match Server_connection.next_write_operation t.conn with
  | `Write iovecs ->
    List.iter
      (fun { Iovec.buffer; off; len } ->
         Stdlib.Buffer.add_string
           t.output
           (Bigstring.substring buffer ~off ~len))
      iovecs;
    Server_connection.report_write_result t.conn (`Ok (Iovec.lengthv iovecs));
    write_all t
  | `Yield | `Close _ -> ()

let output t = Stdlib.Buffer.contents t.output

let check_bytes msg expected received =
  if not (String.equal expected received)
  then
    let n = Int.min (String.length expected) (String.length received) in
    let rec first i =
      if i < n && expected.[i] = received.[i] then first (i + 1) else i
    in
    let i = first 0 in
    let around s =
      String.escaped (String.sub s i (Int.min 40 (String.length s - i)))
    in
    Alcotest.failf
      "%s: %d bytes expected, %d received, first difference at %d: %S \
       expected, %S received"
      msg
      (String.length expected)
      (String.length received)
      i
      (around expected)
      (around received)

let rec dechunk s pos acc =
  let line = String.index_from s pos '\r' in
  let size = int_of_string ("0x" ^ String.sub s pos (line - pos)) in
  if size = 0
  then (
    Alcotest.(check string) "last chunk" "\r\n\r\n" (String.sub s line 4);
    Alcotest.(check int) "ends" (String.length s) (line + 4);
    String.concat "" (List.rev acc))
  else dechunk s (line + 2 + size + 2) (String.sub s (line + 2) size :: acc)

let chunked_head = "HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\n"

let check_chunked msg body output =
  let n = String.length chunked_head in
  Alcotest.(check string) "head" chunked_head (String.sub output 0 n);
  check_bytes msg body (dechunk output n [])

let head ?(target = "/") length =
  Printf.sprintf
    "POST %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n"
    target
    length

let result_t =
  Alcotest.testable
    (fun fmt r ->
       Format.pp_print_string
         fmt
         (match r with
         | None -> "none"
         | Some `Ok -> "Ok"
         | Some `Reader_failed -> "Reader_failed"
         | Some `Writer_closed -> "Writer_closed"))
    ( = )

let forward ?(chunked = false) result reqd =
  let body = Request_descriptor.request_body reqd in
  let headers =
    if chunked
    then [ "transfer-encoding", "chunked" ]
    else
      [ ( "content-length"
        , Option.get
            (Headers.get
               (Request_descriptor.request reqd).headers
               "content-length") )
      ]
  in
  let writer =
    Request_descriptor.respond_with_streaming
      reqd
      (Response.create ~headers:(Headers.of_list headers) `OK)
  in
  Body.Reader.forward body writer (fun r ->
    result := Some r;
    Body.Writer.close writer)

let echo_head length =
  Printf.sprintf "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n" length

let test_lent_buffers_kept () =
  let body = piece 'a' ^ piece 'b' ^ piece 'c' ^ "z" in
  let result = ref None in
  let t = server (forward result) in
  feed_all t (head (String.length body));
  feed_all t (piece 'a');
  feed_all t (piece 'b');
  feed_all t (piece 'c');
  feed_all t "z";
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  let before = pooled () in
  write_all t;
  check_bytes "echo" (echo_head (String.length body) ^ body) (output t);
  Alcotest.(check int) "lent buffers given back" (before + 3) (pooled ())

let test_large_input_copied () =
  let body = piece 'a' ^ piece 'b' in
  let result = ref None in
  let t = server ~input_size:0x20000 (forward result) in
  feed_all t (head (String.length body));
  let read_piece c =
    let seen = ref Bigstring.empty in
    Buffer.put
      t.input
      ~f:(fun buf ~off ~len:_ k ->
        seen := buf;
        Bigstring.blit_from_string
          (piece c)
          ~src_off:0
          buf
          ~dst_off:off
          ~len:size;
        k size)
      ignore;
    let (_ : int) = Buffer.get t.input ~f:(Server_connection.read t.conn) in
    !seen
  in
  let first = read_piece 'a' in
  let second = read_piece 'b' in
  Alcotest.(check bool) "input buffer kept" true (first == second);
  write_all t;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_bytes "echo" (echo_head (String.length body) ^ body) (output t)

let test_backpressure () =
  let body =
    String.concat "" (List.init 6 (fun i -> piece (Char.chr (97 + i)))) ^ "z"
  in
  let result = ref None in
  let t = server (forward result) in
  feed_all t (head (String.length body));
  let fed = feed t body in
  Alcotest.(check int) "four pieces read" (4 * size) fed;
  Alcotest.(check bool)
    "reading stopped"
    true
    (Server_connection.next_read_operation t.conn = `Yield);
  write_all t;
  feed_all t (String.sub body fed (String.length body - fed));
  write_all t;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_bytes "echo" (echo_head (String.length body) ^ body) (output t)

let test_pipelined () =
  let result = ref None in
  let respond reqd s =
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:
           (Headers.of_list
              [ "content-length", string_of_int (String.length s) ])
         `OK)
      s
  in
  let t =
    server (fun reqd ->
      match (Request_descriptor.request reqd).target with
      | "/next" -> respond reqd "next"
      | "/third" -> respond reqd "third"
      | _ -> forward result reqd)
  in
  let body = String.make (size - 0x400) 'a' in
  let input =
    body
    ^ "GET /next HTTP/1.1\r\n\
       host: localhost\r\n\
       connection: upgrade\r\n\
       upgrade: x\r\n\
       \r\n"
    ^ "GET /third HTTP/1.1\r\nhost: localhost\r\n\r\n"
  in
  feed_all t (head (String.length body));
  feed_all t input;
  write_all t;
  let (_ : int) = feed t "" in
  write_all t;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_bytes
    "responses"
    (echo_head (String.length body)
    ^ body
    ^ "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nnext"
    ^ "HTTP/1.1 200 OK\r\ncontent-length: 5\r\n\r\nthird")
    (output t)

let test_unread_after_lent () =
  let result = ref None in
  let t = server (forward result) in
  let body = String.make (size - 0x100) 'a' ^ String.make 0x100 'b' in
  feed_all t (head (String.length body));
  Buffer.put
    t.input
    ~f:(fun buf ~off ~len:_ k ->
      Bigstring.blit_from_string body ~src_off:0 buf ~dst_off:off ~len:size;
      k size)
    ignore;
  let (_ : int) =
    Buffer.get t.input ~f:(fun buf ~off ~len ->
      Server_connection.read t.conn buf ~off ~len:(len - 0x100))
  in
  feed_all t "";
  write_all t;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_bytes "echo" (echo_head (String.length body) ^ body) (output t)

let test_chunked () =
  let result = ref None in
  let t = server (forward ~chunked:true result) in
  feed_all t (head (2 * size));
  feed_all t (piece 'a');
  feed_all t (piece 'b');
  write_all t;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_chunked "chunked echo" (piece 'a' ^ piece 'b') (output t)

let test_small_and_empty () =
  List.iter
    (fun body ->
       let result = ref None in
       let t = server (forward result) in
       feed_all t (head (String.length body) ^ body);
       write_all t;
       Alcotest.check result_t "forward ended" (Some `Ok) !result;
       check_bytes "echo" (echo_head (String.length body) ^ body) (output t))
    [ ""; "x"; String.make 5000 'y' ]

let test_writer_closed () =
  let result = ref None in
  let t = server (forward result) in
  feed_all t (head (4 * size));
  feed_all t (piece 'a');
  feed_all t (piece 'b');
  let before = pooled () in
  (match Server_connection.next_write_operation t.conn with
  | `Write _ -> Server_connection.report_write_result t.conn `Closed
  | `Yield | `Close _ -> Alcotest.fail "no write");
  Alcotest.check result_t "forward ended" (Some `Writer_closed) !result;
  Alcotest.(check int) "lent buffers not given back" before (pooled ());
  let (_ : int) = feed t (piece 'c') in
  Alcotest.(check int) "still not given back" before (pooled ())

let test_reader_failed () =
  let result = ref None in
  let t = server (forward result) in
  feed_all t (head (2 * size));
  feed_all t (piece 'a');
  feed_eof t;
  Alcotest.check result_t "forward ended" (Some `Reader_failed) !result

let proxy () =
  let result = ref None in
  let upstream = ref None in
  let downstream =
    server (fun reqd ->
      Body.Reader.close (Request_descriptor.request_body reqd);
      let writer =
        Request_descriptor.respond_with_streaming
          reqd
          (Response.create
             ~headers:(Headers.of_list [ "transfer-encoding", "chunked" ])
             `OK)
      in
      upstream := Some writer)
  in
  feed_all downstream "GET / HTTP/1.1\r\nhost: localhost\r\n\r\n";
  let writer = Option.get !upstream in
  let source =
    server ~max_pending_output:0x10000 (fun reqd ->
      Body.Reader.forward
        (Request_descriptor.request_body reqd)
        writer
        (fun r ->
           result := Some r;
           Body.Writer.close writer;
           Request_descriptor.respond_with_string
             reqd
             (Response.create
                ~headers:(Headers.of_list [ "content-length", "0" ])
                `OK)
             ""))
  in
  downstream, source, result

let test_proxy () =
  let body =
    String.concat "" (List.init 6 (fun i -> piece (Char.chr (97 + i)))) ^ "z"
  in
  let downstream, source, result = proxy () in
  feed_all source (head (String.length body));
  let fed = feed source body in
  Alcotest.(check int) "four pieces read" (4 * size) fed;
  write_all downstream;
  feed_all source (String.sub body fed (String.length body - fed));
  write_all downstream;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_chunked "proxied" body (output downstream)

let test_proxy_writer_closed () =
  let downstream, source, result = proxy () in
  feed_all source (head 0x10000);
  feed_all source "abc";
  (match Server_connection.next_write_operation downstream.conn with
  | `Write _ -> Server_connection.report_write_result downstream.conn `Closed
  | `Yield | `Close _ -> Alcotest.fail "no write");
  let (_ : int) = feed source "def" in
  Alcotest.check result_t "forward ended" (Some `Writer_closed) !result

let test_copied_bytes_sent () =
  let downstream, source, result = proxy () in
  write_all downstream;
  let woken = ref false in
  Server_connection.yield_writer downstream.conn (fun () -> woken := true);
  feed_all source (head 0x10000);
  feed_all source "event";
  Alcotest.(check bool) "writer woken" true !woken;
  write_all downstream;
  Alcotest.check result_t "forward waits" None !result;
  let output = output downstream in
  let n = String.length chunked_head in
  Alcotest.(check string)
    "piece sent"
    "5\r\nevent\r\n"
    (String.sub output n (String.length output - n));
  woken := false;
  Server_connection.yield_writer downstream.conn (fun () -> woken := true);
  let before = pooled () in
  feed_all source (piece 'a');
  Alcotest.(check bool) "writer woken by a lent piece" true !woken;
  Alcotest.(check int) "piece lent" (before - 1) (pooled ());
  write_all downstream;
  Alcotest.(check int) "lent piece pooled" before (pooled ());
  Alcotest.check result_t "forward still waits" None !result

let test_copies_bounded () =
  let body = String.init 0x40000 (fun i -> Char.chr (97 + (i mod 26))) in
  let downstream, source, result = proxy () in
  feed_all source (head (String.length body));
  let fed = feed ~chunk:0x1000 source body in
  Alcotest.(check int)
    "read until 64 KiB and 4 more reads wait"
    (20 * 0x1000)
    fed;
  let rec drain fed =
    write_all downstream;
    if fed < String.length body
    then
      drain
        (fed
        + feed
            ~chunk:0x1000
            source
            (String.sub body fed (String.length body - fed)))
  in
  drain fed;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_chunked "proxied" body (output downstream)

let test_written_during_read () =
  let downstream, source, result = proxy () in
  feed_all source (head (size + 1));
  let before = pooled () in
  Buffer.put
    source.input
    ~f:(fun buf ~off ~len:_ k ->
      Bigstring.blit_from_string
        (piece 'a')
        ~src_off:0
        buf
        ~dst_off:off
        ~len:size;
      k size)
    ignore;
  let (_ : int) =
    Buffer.get source.input ~f:(fun buf ~off ~len ->
      let n = Server_connection.read source.conn buf ~off ~len in
      write_all downstream;
      Alcotest.(check int) "not given back while read" before (pooled ());
      n)
  in
  Alcotest.(check int) "given back once" (Int.max before 1) (pooled ());
  feed_all source "z";
  write_all downstream;
  Alcotest.check result_t "forward ended" (Some `Ok) !result;
  check_chunked "proxied" (piece 'a' ^ "z") (output downstream)

let tests =
  [ "lent buffers are kept until written", `Quick, test_lent_buffers_kept
  ; ( "input buffers over the pool size are copied"
    , `Quick
    , test_large_input_copied )
  ; "at most 4 writes wait", `Quick, test_backpressure
  ; "pipelined request after a lent body", `Quick, test_pipelined
  ; "unread bytes after a lent slice", `Quick, test_unread_after_lent
  ; "chunked response", `Quick, test_chunked
  ; "small and empty bodies", `Quick, test_small_and_empty
  ; "writer closed", `Quick, test_writer_closed
  ; "reader failed", `Quick, test_reader_failed
  ; "proxy to another connection", `Quick, test_proxy
  ; "written during the read", `Quick, test_written_during_read
  ; "copied bytes are bounded", `Quick, test_copies_bounded
  ; "copied bytes are sent before the body ends", `Quick, test_copied_bytes_sent
  ; "writer of another connection closed", `Quick, test_proxy_writer_closed
  ]
