open Ache
module Parse = Ache_private.Parse
module Encoder = Ache_private.Encoder

let runs = 1000

let bracket ~reset f =
  let total = ref 0. in
  for _ = 1 to runs do
    let before = Gc.minor_words () in
    ignore (Sys.opaque_identity (f ()));
    let after = Gc.minor_words () in
    total := !total +. (after -. before);
    reset ()
  done;
  !total

let words ?(reset = ignore) f =
  for _ = 1 to 10 do
    ignore (Sys.opaque_identity (f ()));
    reset ()
  done;
  let empty = bracket ~reset:ignore (fun () -> ()) in
  let measured = bracket ~reset f in
  let total = int_of_float (measured -. empty) in
  if total mod runs <> 0
  then Alcotest.failf "%d words over %d calls is not a whole count" total runs;
  total / runs

let check ?reset name expected f =
  Alcotest.(check int) name expected (words ?reset f)

let get =
  "GET /index.html HTTP/1.1\r\n\
   Host: example.com\r\n\
   User-Agent: curl/8.5.0\r\n\
   Accept: */*\r\n\
   \r\n"

let test_parse_get () =
  let heads = ref 0 in
  let reader =
    Parse.Reader.request
      ~max_header_size:0x4000
      ~max_header_fields:100
      (fun _ _ -> incr heads)
  in
  let len = String.length get in
  let input = Bigstring.of_string get ~off:0 ~len in
  let consumed = ref 0 in
  check "words to parse a GET with three fields" 48 (fun () ->
    consumed :=
      Parse.Reader.read_with_more reader input ~off:0 ~len Parse.Incomplete);
  Alcotest.(check int) "whole request read" len !consumed;
  Alcotest.(check int) "every request parsed" (10 + runs) !heads

let framing_words ~window header payload =
  let head = "POST / HTTP/1.1\r\nHost: a\r\n" ^ header ^ "\r\n\r\n" in
  let input = head ^ payload in
  let len = String.length input in
  let bs = Bigstring.of_string input ~off:0 ~len in
  let received = ref 0 in
  let reader =
    Parse.Reader.request
      ~max_header_size:4096
      ~max_header_fields:10
      (fun _ body ->
         Body.Reader.schedule_read
           body
           ~on_eof:ignore
           ~on_error:(fun () -> Alcotest.fail "incomplete request")
           ~on_read:(fun _ ~off:_ ~len -> received := !received + len))
  in
  let rec read off size =
    let n =
      Parse.Reader.read_with_more reader bs ~off ~len:size Parse.Incomplete
    in
    if n <> size then Alcotest.fail "short read";
    let off = off + n in
    if off < len then read off (min window (len - off))
  in
  let count = words (fun () -> read 0 (String.length head)) in
  Alcotest.(check int) "all bytes delivered" (32 * (runs + 10)) !received;
  count

let test_chunk_framing () =
  let measure chunks =
    framing_words
      ~window:max_int
      "Transfer-Encoding: chunked"
      (chunks ^ "0\r\n\r\n")
  in
  let single = measure ("20\r\n" ^ String.make 32 'x' ^ "\r\n") in
  let many =
    measure (String.concat "" (List.init 32 (fun _ -> "1\r\nx\r\n")))
  in
  Alcotest.(check int) "no extra words per chunk" single many

let test_fixed_framing () =
  let measure window =
    framing_words ~window "Content-Length: 32" (String.make 32 'x')
  in
  Alcotest.(check int) "no extra words per read" (measure 32) (measure 1)

let headers =
  Headers.of_list
    [ "Host", "example.com"
    ; "User-Agent", "curl/8.5.0"
    ; "Accept", "*/*"
    ; "Content-Length", "0"
    ]

let test_get_hit () =
  check "words of Headers.get on a present field" 2 (fun () ->
    Headers.get headers "host")

let test_get_miss () =
  check "words of Headers.get on an absent field" 0 (fun () ->
    Headers.get headers "connection")

let test_mem_hit () =
  check "words of Headers.mem on a present field" 0 (fun () ->
    Headers.mem headers "content-length")

let test_mem_miss () =
  check "words of Headers.mem on an absent field" 0 (fun () ->
    Headers.mem headers "transfer-encoding")

let test_transfer_codings () =
  let headers =
    Headers.of_list
      [ "Transfer-Encoding", "gzip, deflate"
      ; "transfer-encoding", " , ChUnKeD\t,"
      ]
  in
  let request = Request.create ~headers `POST "/" in
  Alcotest.(check bool)
    "final coding"
    true
    (Request.body_length request = `Chunked);
  check "words to scan transfer codings" 0 (fun () ->
    Request.body_length request)

let second = 1_700_000_000

let test_date_hit () =
  check "words of a Date cache hit" 0 (fun () ->
    Ache_private.Http_date.cached second)

let test_schedule_iovec () =
  let encoder = Encoder.create 16 in
  let buffer = Bigstring.of_string "abcd" ~off:0 ~len:4 in
  let slice = { Encoder.buffer; off = 1; len = 2 } in
  let reset () = ignore (Encoder.drain encoder : int) in
  check ~reset "words to forward a slice" 0 (fun () ->
    Encoder.schedule_iovec encoder slice);
  Encoder.write_char encoder 'a';
  Encoder.schedule_iovec encoder slice;
  Encoder.write_char encoder 'd';
  Alcotest.(check string)
    "slice order"
    "abcd"
    (Encoder.serialize_to_string encoder)

let test_short_writes () =
  let module Server = Server_connection in
  let input = Bigstring.of_string get ~off:0 ~len:(String.length get) in
  let slice = Bigstring.create 4096 in
  let measure count =
    let headers =
      Headers.of_list [ "content-length", string_of_int (count * 4096) ]
    in
    let response = Response.create ~headers `OK in
    let conn =
      Server.create (fun reqd ->
        let body = Request_descriptor.respond_with_streaming reqd response in
        for _ = 1 to count do
          Body.Writer.schedule_bigstring body slice
        done;
        Body.Writer.close body)
    in
    let len = Bigstring.length input in
    Alcotest.(check int) "request" len (Server.read conn input ~off:0 ~len);
    (match Server.next_write_operation conn with
    | `Write (head :: _) -> Server.report_write_result conn (`Ok head.len)
    | _ -> Alcotest.fail "expected response head");
    words (fun () ->
      match Server.next_write_operation conn with
      | `Write (_ :: _) -> Server.report_write_result conn (`Ok 1)
      | _ -> Alcotest.fail "expected pending output")
  in
  Alcotest.(check int)
    "retry cost is independent of the queue beyond the write window"
    (measure 128)
    (measure 1024)

let test_retry_slices () =
  let measure count =
    let encoder = Encoder.create 16 in
    let slice = Bigstring.create 64 in
    for _ = 1 to count do
      Encoder.schedule_bigstring encoder slice
    done;
    let before = Gc.allocated_bytes () in
    for _ = 1 to count do
      match Encoder.write_operation encoder with
      | `Writev (v :: _) -> Encoder.shift encoder v.len
      | _ -> Alcotest.fail "missing slice"
    done;
    Gc.allocated_bytes () -. before
  in
  let small = measure 512 in
  let large = measure 1024 in
  if large > 3. *. small
  then Alcotest.failf "doubling the slices allocated %.0f -> %.0f" small large

let test_streamed_refills () =
  let module Server = Server_connection in
  let chunks = 16 in
  let size = 0x10000 in
  let chunk i = String.make size (Char.chr (Char.code 'a' + i)) in
  let headers =
    Headers.of_list [ "content-length", string_of_int (chunks * size) ]
  in
  let conn =
    Server.create (fun reqd ->
      let body =
        Request_descriptor.respond_with_streaming
          reqd
          (Response.create ~headers `OK)
      in
      for i = 0 to chunks - 1 do
        Body.Writer.write_string body (chunk i)
      done;
      Body.Writer.close body)
  in
  let input = Bigstring.of_string get ~off:0 ~len:(String.length get) in
  let respond () =
    let len = Bigstring.length input in
    Alcotest.(check int) "request" len (Server.read conn input ~off:0 ~len);
    let out = Buffer.create (chunks * size) in
    let buffers = ref [] in
    let rec write () =
      match Server.next_write_operation conn with
      | `Write vs ->
        List.iter
          (fun { Iovec.buffer; off; len } ->
             if len = size then buffers := buffer :: !buffers;
             Buffer.add_string out (Bigstring.substring buffer ~off ~len))
          vs;
        Server.report_write_result conn (`Ok (Iovec.lengthv vs));
        write ()
      | `Yield -> ()
      | `Close _ -> Alcotest.fail "connection closed"
    in
    write ();
    let s = Buffer.contents out in
    let body =
      String.sub s (String.length s - (chunks * size)) (chunks * size)
    in
    Alcotest.(check bool)
      "body"
      true
      (String.equal body (String.concat "" (List.init chunks chunk)));
    !buffers
  in
  let first = respond () in
  for i = 2 to 4 do
    List.iter
      (fun buffer ->
         if not (List.memq buffer first)
         then Alcotest.failf "response %d took a buffer outside the pool" i)
      (respond ())
  done

let test_chunked_uploads () =
  let module Server = Server_connection in
  let chunk = String.make 0x1000 'x' in
  let chunks = 16 in
  let input =
    "POST / HTTP/1.1\r\nhost: a\r\ntransfer-encoding: chunked\r\n\r\n"
    ^ String.concat "" (List.init chunks (fun _ -> "1000\r\n" ^ chunk ^ "\r\n"))
    ^ "0\r\n\r\n"
  in
  let input = Bigstring.of_string input ~off:0 ~len:(String.length input) in
  let buffers = ref []
  and received = ref 0 in
  let conn =
    Server.create (fun reqd ->
      let body = Request_descriptor.request_body reqd in
      let rec read () =
        Body.Reader.schedule_read
          body
          ~on_eof:(fun () ->
            Request_descriptor.respond_with_string
              reqd
              (Response.create
                 ~headers:(Headers.of_list [ "content-length", "0" ])
                 `OK)
              "")
          ~on_error:ignore
          ~on_read:(fun buffer ~off:_ ~len ->
            buffers := buffer :: !buffers;
            received := !received + len;
            read ())
      in
      read ())
  in
  let rec write () =
    match Server.next_write_operation conn with
    | `Write vs ->
      Server.report_write_result conn (`Ok (Iovec.lengthv vs));
      write ()
    | `Yield -> ()
    | `Close _ -> Alcotest.fail "connection closed"
  in
  let upload () =
    buffers := [];
    received := 0;
    let len = Bigstring.length input in
    Alcotest.(check int) "request" len (Server.read conn input ~off:0 ~len);
    write ();
    Alcotest.(check int) "body" (chunks * 0x1000) !received;
    !buffers
  in
  let first = upload () in
  for i = 2 to 4 do
    List.iter
      (fun buffer ->
         if not (List.memq buffer first)
         then Alcotest.failf "upload %d allocated a body buffer" i)
      (upload ())
  done

let test_released_connections () =
  let module Server = Server_connection in
  let size = 0x10000 in
  let pooled () = Ache_private.Buffer_pool.pooled size in
  let input = Bigstring.of_string get ~off:0 ~len:(String.length get) in
  let serve ~pad ~abort =
    let headers =
      Headers.of_list
        (("content-length", string_of_int (3 * size))
        :: (if pad then [ "x-pad", String.make (size - 0x200) 'p' ] else []))
    in
    let conn =
      Server.create (fun reqd ->
        let body =
          Request_descriptor.respond_with_streaming
            reqd
            (Response.create ~headers `OK)
        in
        for _ = 1 to 3 do
          Body.Writer.write_string body (String.make size 'x')
        done;
        Body.Writer.close body)
    in
    let len = Bigstring.length input in
    Alcotest.(check int) "request" len (Server.read conn input ~off:0 ~len);
    let rec write () =
      match Server.next_write_operation conn with
      | `Write vs ->
        Server.report_write_result
          conn
          (if abort then `Closed else `Ok (Iovec.lengthv vs));
        write ()
      | `Yield ->
        Server.shutdown conn;
        write ()
      | `Close _ -> ()
    in
    write ();
    Ache_private.Server_connection.release conn
  in
  List.iter
    (fun pad ->
       serve ~pad ~abort:false;
       let before = pooled () in
       for _ = 1 to 5 do
         serve ~pad ~abort:false
       done;
       Alcotest.(check int)
         (Printf.sprintf
            "pad=%b: closed connections give every buffer back"
            pad)
         before
         (pooled ());
       serve ~pad ~abort:true;
       Alcotest.(check int)
         (Printf.sprintf "pad=%b: an interrupted write gives none back" pad)
         (before - if pad then 4 else 3)
         (pooled ()))
    [ false; true ]

let test_empty_request () =
  let client = Client_connection.create () in
  let request = Request.create ~headers `GET "/" in
  let queue () =
    Client_connection.request
      client
      request
      ~response_handler:(fun _ _ -> ())
      ~error_handler:ignore
  in
  check "words to queue a GET with Content-Length: 0" 33 queue

let test_fragmented_responses ~refill ~batch () =
  let module Client = Client_connection in
  let reply = "HTTP/1.1 204 No Content\r\n\r\n" in
  let size = String.length reply in
  let measure depth =
    let config = { Config.default with max_pipelined_requests = depth } in
    let t = Client.create ~config () in
    let request = Request.create ~headers `GET "/" in
    let received = ref 0 in
    let send i =
      Body.Writer.close
        (Client.request
           t
           request
           ~response_handler:(fun _ _ ->
             if i <> !received then Alcotest.fail "response out of order";
             incr received)
           ~error_handler:(fun _ -> Alcotest.fail "client error"))
    in
    for i = 0 to depth - 1 do
      send i
    done;
    let rec write () =
      match Client.next_write_operation t with
      | `Write vs ->
        Client.report_write_result t (`Ok (Iovec.lengthv vs));
        write ()
      | `Yield -> ()
      | `Close _ -> Alcotest.fail "client closed"
    in
    write ();
    let input = String.concat "" (List.init depth (fun _ -> reply)) in
    let buf = Bigstring.of_string input ~off:0 ~len:(String.length input) in
    let read off len =
      if
        Client.next_read_operation t <> `Read
        || Client.read t buf ~off ~len <> len
      then Alcotest.fail "short read"
    in
    (* Keep the completed prefix queued by starting the next head in each
       read. *)
    let split i = if i = 0 || i = depth then i * size else (i * size) + 1 in
    let before = Gc.allocated_bytes () in
    for i = 0 to (depth / batch) - 1 do
      let first = i * batch in
      let off = split first in
      read off (split (first + batch) - off);
      if refill
      then
        for j = first to first + batch - 1 do
          send (depth + j)
        done
    done;
    let allocated = Gc.allocated_bytes () -. before in
    Alcotest.(check int) "all responses" depth !received;
    if refill
    then (
      write ();
      read 0 (Bigstring.length buf);
      Alcotest.(check int) "all replacements" (2 * depth) !received);
    allocated
  in
  let small = measure 128 in
  let large = measure 256 in
  if large > 3. *. small
  then
    Alcotest.failf
      "doubling the pipeline allocated %.0f -> %.0f bytes"
      small
      large

let test_write_request () =
  let request = Request.create ~headers `GET "/index.html" in
  let write encoder = Ache_private.Serialize.write_request encoder request in
  let expected =
    "GET /index.html HTTP/1.1\r\n\
     Host: example.com\r\n\
     User-Agent: curl/8.5.0\r\n\
     Accept: */*\r\n\
     Content-Length: 0\r\n\
     \r\n"
  in
  let encoder = Encoder.create (String.length expected) in
  let reset () = ignore (Encoder.drain encoder : int) in
  check ~reset "words to write a request head" 0 (fun () -> write encoder);
  List.iter
    (fun size ->
       let encoder = Encoder.create size in
       Encoder.write_char encoder '!';
       write encoder;
       Alcotest.(check string)
         "request at nonzero offset"
         ("!" ^ expected)
         (Encoder.serialize_to_string encoder))
    [ String.length expected; String.length expected + 1 ]

let test_write_response () =
  let encoder = Encoder.create 0x400 in
  let response =
    Response.create
      ~headers:
        (Headers.of_list
           [ "Content-Type", "text/plain"; "Content-Length", "5" ])
      `OK
  in
  let reset () = ignore (Encoder.drain encoder : int) in
  check ~reset "words to write a response head" 0 (fun () ->
    Ache_private.Serialize.write_response encoder response);
  Ache_private.Serialize.write_response encoder response;
  Alcotest.(check string)
    "head written"
    "HTTP/1.1 200 OK\r\nContent-Type: text/plain\r\nContent-Length: 5\r\n\r\n"
    (Encoder.serialize_to_string encoder)

let tests =
  [ "parse a GET", `Quick, test_parse_get
  ; "chunk framing", `Quick, test_chunk_framing
  ; "fixed framing", `Quick, test_fixed_framing
  ; "Headers.get hit", `Quick, test_get_hit
  ; "Headers.get miss", `Quick, test_get_miss
  ; "Headers.mem hit", `Quick, test_mem_hit
  ; "Headers.mem miss", `Quick, test_mem_miss
  ; "transfer codings", `Quick, test_transfer_codings
  ; "Date cache hit", `Quick, test_date_hit
  ; "forward a slice", `Quick, test_schedule_iovec
  ; "short writes on a long queue", `Quick, test_short_writes
  ; "one slice per write allocates linearly", `Quick, test_retry_slices
  ; "streamed responses refill from the pool", `Quick, test_streamed_refills
  ; "chunked uploads reuse the body buffer", `Quick, test_chunked_uploads
  ; ( "closed connections give their pooled buffers back"
    , `Quick
    , test_released_connections )
  ; "queued GET without a body encoder", `Quick, test_empty_request
  ; ( "fragmented pipeline reads allocate linearly"
    , `Quick
    , test_fragmented_responses ~refill:false ~batch:1 )
  ; ( "refilling a fragmented pipeline allocates linearly"
    , `Quick
    , test_fragmented_responses ~refill:true ~batch:1 )
  ; ( "refilling after pairs of responses allocates linearly"
    , `Quick
    , test_fragmented_responses ~refill:true ~batch:2 )
  ; "write a request head", `Quick, test_write_request
  ; "write a response head", `Quick, test_write_response
  ]
