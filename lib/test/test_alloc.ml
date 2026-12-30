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
  check "words to parse a GET with three fields" 36 (fun () ->
    consumed :=
      Parse.Reader.read_with_more reader input ~off:0 ~len Parse.Incomplete);
  Alcotest.(check int) "whole request read" len !consumed;
  Alcotest.(check int) "every request parsed" (10 + runs) !heads

let test_repeated_get () =
  let module Server = Server_connection in
  let response = Response.create `OK in
  let conn =
    Server.create (fun reqd ->
      Request_descriptor.respond_with_string reqd response "")
  in
  let len = String.length get in
  let input = Bigstring.of_string get ~off:0 ~len in
  let reset () =
    match Server.next_write_operation conn with
    | `Write vs ->
      Server.report_write_result conn (`Ok (Iovec.lengthv vs));
      if Server.next_read_operation conn <> `Read
      then Alcotest.fail "connection not reusable"
    | _ -> Alcotest.fail "missing response"
  in
  check ~reset "words to read a GET and respond on keep-alive" 58 (fun () ->
    if Server.read conn input ~off:0 ~len <> len then Alcotest.fail "short read")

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

let test_persistence () =
  let case version values expected =
    let headers = Headers.add_multi headers [ "CoNnEcTiOn", values ] in
    let request = Request.create ~version ~headers `GET "/" in
    let persistent () = Request.persistent_connection request in
    Alcotest.(check bool) "connection persistence" expected (persistent ());
    check "words to check persistence" 0 persistent
  in
  case Version.v1_1 [ "keep-alive" ] true;
  case Version.v1_1 [ "CLOSE"; "keep-alive" ] false;
  case Version.v1_0 [ "upgrade, \tKeep-Alive " ] true;
  case Version.v1_0 [ "upgrade, close"; "Keep-Alive" ] false;
  case Version.v1_0 [ "x-keep-alive" ] false

let test_unframed_response () =
  let response = Response.create `OK in
  let length () = Response.body_length ~request_method:`GET response in
  Alcotest.(check bool) "close delimited" true (length () = `Close_delimited);
  check "words to check an empty response head" 0 length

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
  ; "respond to a GET on keep-alive", `Quick, test_repeated_get
  ; "chunk framing", `Quick, test_chunk_framing
  ; "fixed framing", `Quick, test_fixed_framing
  ; "Headers.get hit", `Quick, test_get_hit
  ; "Headers.get miss", `Quick, test_get_miss
  ; "Headers.mem hit", `Quick, test_mem_hit
  ; "Headers.mem miss", `Quick, test_mem_miss
  ; "connection persistence", `Quick, test_persistence
  ; "unframed response", `Quick, test_unframed_response
  ; "transfer codings", `Quick, test_transfer_codings
  ; "Date cache hit", `Quick, test_date_hit
  ; "forward a slice", `Quick, test_schedule_iovec
  ; "short writes on a long queue", `Quick, test_short_writes
  ; "one slice per write allocates linearly", `Quick, test_retry_slices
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
