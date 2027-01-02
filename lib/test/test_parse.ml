open Ache

let iovecs_to_string = Helpers.Write_operation.iovecs_to_string

let error_to_string = function
  | `Bad_request _ -> "Bad_request"
  | `Not_implemented -> "Not_implemented"
  | `Http_version_not_supported -> "Http_version_not_supported"
  | `Uri_too_long -> "Uri_too_long"
  | `Internal_server_error -> "Internal_server_error"
  | `Request_header_fields_too_large -> "Request_header_fields_too_large"
  | `Request_timeout -> "Request_timeout"
  | `Exn exn -> Printexc.to_string exn

let request_summary (r : Request.t) = Grammar_corpus.request_to_string r
let response_summary (r : Response.t) = Grammar_corpus.response_to_string r

let read_body body ~on_done =
  let buf = Buffer.create 64 in
  let rec on_read bs ~off ~len =
    Buffer.add_string buf (Ache.Bigstring.substring bs ~off ~len);
    Body.Reader.schedule_read body ~on_error ~on_read ~on_eof
  and on_eof () = on_done (Buffer.contents buf)
  and on_error () = on_done ("incomplete: " ^ Buffer.contents buf) in
  Body.Reader.schedule_read body ~on_error ~on_read ~on_eof

module Feeder = struct
  type t =
    { mutable pending : string
    ; mutable consumed : int
    ; next_read_operation : unit -> [ `Read | `Yield | `Close ]
    ; read : Ache.Bigstring.t -> off:int -> len:int -> int
    ; read_eof : Ache.Bigstring.t -> off:int -> len:int -> int
    ; drain : unit -> unit
    }

  let offer t f =
    let len = String.length t.pending in
    let bs = Ache.Bigstring.of_string t.pending ~off:0 ~len in
    let n = f bs ~off:0 ~len in
    if n < 0 || n > len then Alcotest.failf "read consumed %d of %d bytes" n len;
    t.consumed <- t.consumed + n;
    t.pending <- String.sub t.pending n (len - n);
    n

  let rec pump t =
    match t.next_read_operation () with
    | `Read when t.pending <> "" ->
      if offer t t.read > 0 then pump t else t.drain ()
    | `Yield ->
      t.drain ();
      if t.next_read_operation () = `Read && t.pending <> "" then pump t
    | `Read | `Close -> t.drain ()

  let feed t chunk =
    t.pending <- t.pending ^ chunk;
    pump t

  let eof t =
    pump t;
    match t.next_read_operation () with
    | `Read ->
      ignore (offer t t.read_eof : int);
      pump t
    | `Yield | `Close -> ()
end

let server_feeder output conn =
  let rec drain () =
    match Server_connection.next_write_operation conn with
    | `Write iovecs ->
      let out = iovecs_to_string iovecs in
      Buffer.add_string output out;
      Server_connection.report_write_result conn (`Ok (String.length out));
      drain ()
    | `Yield | `Close _ -> ()
  in
  { Feeder.pending = ""
  ; consumed = 0
  ; next_read_operation = (fun () -> Server_connection.next_read_operation conn)
  ; read = Server_connection.read conn
  ; read_eof = Server_connection.read_eof conn
  ; drain
  }

type server =
  { conn : Server_connection.t
  ; feeder : Feeder.t
  ; output : Buffer.t
  ; mutable requests : (string * string) list
  ; mutable errors : string list
  }

let server ?config () =
  let output = Buffer.create 64 in
  let rec s =
    lazy
      (let request_handler reqd =
         read_body (Request_descriptor.request_body reqd) ~on_done:(fun body ->
           let s = Lazy.force s in
           s.requests <-
             (request_summary (Request_descriptor.request reqd), body)
             :: s.requests;
           match
             ( Request_descriptor.error_code reqd
             , Request_descriptor.response reqd )
           with
           | None, None ->
             Request_descriptor.respond_with_string
               reqd
               (Response.create `OK)
               ""
           | _ -> ())
       in
       let error_handler ?request:_ error start_response =
         let s = Lazy.force s in
         s.errors <- error_to_string error :: s.errors;
         Body.Writer.close (start_response Headers.empty)
       in
       let conn =
         Server_connection.create ?config ~error_handler request_handler
       in
       let feeder = server_feeder output conn in
       { conn; feeder; output; requests = []; errors = [] })
  in
  Lazy.force s

type client =
  { cconn : Client_connection.t
  ; cfeeder : Feeder.t
  ; mutable responses : (string * string) list
  ; mutable cerrors : string list
  }

let client ?config ?(meth = `GET) () =
  let cconn = Client_connection.create ?config () in
  let rec drain () =
    match Client_connection.next_write_operation cconn with
    | `Write iovecs ->
      Client_connection.report_write_result cconn (`Ok (Iovec.lengthv iovecs));
      drain ()
    | `Yield | `Close _ -> ()
  in
  let cfeeder =
    { Feeder.pending = ""
    ; consumed = 0
    ; next_read_operation =
        (fun () -> Client_connection.next_read_operation cconn)
    ; read = Client_connection.read cconn
    ; read_eof = Client_connection.read_eof cconn
    ; drain
    }
  in
  let c = { cconn; cfeeder; responses = []; cerrors = [] } in
  let body =
    Client_connection.request
      cconn
      (Request.create ~headers:(Headers.of_list [ "host", "a" ]) meth "/")
      ~error_handler:(fun error ->
        let e =
          match error with
          | `Malformed_response msg -> "Malformed_response " ^ msg
          | `Invalid_response_body_length _ -> "Invalid_response_body_length"
          | `Connection_closed -> "Connection_closed"
          | `Exn exn -> Printexc.to_string exn
        in
        c.cerrors <- e :: c.cerrors)
      ~response_handler:(fun response body ->
        read_body body ~on_done:(fun data ->
          c.responses <- (response_summary response, data) :: c.responses))
  in
  Body.Writer.close body;
  drain ();
  c

let every_byte s = List.init (String.length s) (fun i -> String.make 1 s.[i])

let two_way s =
  List.init
    (String.length s + 1)
    (fun i -> [ String.sub s 0 i; String.sub s i (String.length s - i) ])

let sized n s =
  let rec go i acc =
    if i >= String.length s
    then List.rev acc
    else
      let len = min n (String.length s - i) in
      go (i + len) (String.sub s i len :: acc)
  in
  go 0 []

let all_splits s = ([ s ] :: every_byte s :: two_way s : string list list)
let request_body = Alcotest.(pair string string)

let run_server ?config ?(eof = false) chunks =
  let s = server ?config () in
  List.iter (Feeder.feed s.feeder) chunks;
  if eof then Feeder.eof s.feeder;
  s

let check_server ?config ?eof ~expect input =
  List.iteri
    (fun i chunks ->
       let s = run_server ?config ?eof chunks in
       let msg = Printf.sprintf "split %d of %S" i input in
       Alcotest.(check (list request_body)) msg expect (List.rev s.requests);
       Alcotest.(check (list string)) (msg ^ ": errors") [] s.errors;
       Alcotest.(check int)
         (msg ^ ": consumed")
         (String.length input)
         s.feeder.consumed)
    (all_splits input)

let run_client ?config ?meth ?(eof = false) chunks =
  let c = client ?config ?meth () in
  List.iter (Feeder.feed c.cfeeder) chunks;
  if eof then Feeder.eof c.cfeeder;
  c

let check_client ?eof ~expect input =
  List.iteri
    (fun i chunks ->
       let c = run_client ?eof chunks in
       let msg = Printf.sprintf "split %d of %S" i input in
       Alcotest.(check (list request_body)) msg expect (List.rev c.responses);
       Alcotest.(check (list string)) (msg ^ ": errors") [] c.cerrors;
       Alcotest.(check int)
         (msg ^ ": consumed")
         (String.length input)
         c.cfeeder.consumed)
    (all_splits input)

let get = "GET /a HTTP/1.1\r\nHost: example.com\r\nAccept: */*\r\n\r\n"
let get_summary = {|"GET" "/a" HTTP/1.1 ["Host":"example.com";"Accept":"*/*"]|}
let test_get () = check_server ~expect:[ get_summary, "" ] get

let test_post_fixed () =
  check_server
    ~expect:
      [ ( {|"POST" "/p" HTTP/1.1 ["Host":"a";"Content-Length":"11"]|}
        , "hello world" )
      ]
    "POST /p HTTP/1.1\r\nHost: a\r\nContent-Length: 11\r\n\r\nhello world"

let chunked_post =
  "POST /c HTTP/1.1\r\n\
   Host: a\r\n\
   Transfer-Encoding: chunked\r\n\
   \r\n\
   5;name=value;flag\r\n\
   hello\r\n\
   6 ; q=\"a \\\"b\\\" c\"\r\n\
  \ world\r\n\
   0;last\r\n\
   Expires: never\r\n\
   X-Checksum: abc\r\n\
   \r\n"

let test_post_chunked () =
  check_server
    ~expect:
      [ ( {|"POST" "/c" HTTP/1.1 ["Host":"a";"Transfer-Encoding":"chunked"]|}
        , "hello world" )
      ]
    chunked_post

let test_pipelined () =
  check_server
    ~expect:
      [ get_summary, ""
      ; {|"POST" "/p" HTTP/1.1 ["Host":"a";"Content-Length":"3"]|}, "abc"
      ]
    (get ^ "POST /p HTTP/1.1\r\nHost: a\r\nContent-Length: 3\r\n\r\nabc")

let test_pipelined_incomplete_head_consumed () =
  let s = server () in
  let input = get ^ "GET /b" in
  let len = String.length input in
  let consumed =
    Server_connection.read
      s.conn
      (Ache.Bigstring.of_string input ~off:0 ~len)
      ~off:0
      ~len
  in
  Alcotest.(check int) "consumed" len consumed;
  Feeder.feed s.feeder " HTTP/1.1\r\nHost: a\r\n\r\n";
  Alcotest.(check (list request_body))
    "both requests"
    [ get_summary, ""; {|"GET" "/b" HTTP/1.1 ["Host":"a"]|}, "" ]
    (List.rev s.requests)

let test_response_fixed () =
  check_client
    ~expect:[ {|HTTP/1.1 200 "OK" ["Content-Length":"5"]|}, "hello" ]
    "HTTP/1.1 200 OK\r\nContent-Length: 5\r\n\r\nhello"

let test_response_chunked () =
  check_client
    ~expect:
      [ {|HTTP/1.1 200 "OK" ["Transfer-Encoding":"chunked"]|}, "hello world" ]
    "HTTP/1.1 200 OK\r\n\
     Transfer-Encoding: chunked\r\n\
     \r\n\
     5;a=b\r\n\
     hello\r\n\
     6\r\n\
    \ world\r\n\
     0\r\n\
     X-Trailer: 1\r\n\
     \r\n"

let test_response_close_delimited () =
  check_client
    ~eof:true
    ~expect:[ {|HTTP/1.1 200 "OK" []|}, "until the end" ]
    "HTTP/1.1 200 OK\r\n\r\nuntil the end"

let head_of_size n =
  let base = "GET / HTTP/1.1\r\nHost: a\r\nX: \r\n\r\n" in
  let pad = n - String.length base in
  "GET / HTTP/1.1\r\nHost: a\r\nX: " ^ String.make pad 'v' ^ "\r\n\r\n"

let test_head_limit () =
  let config = { Config.default with max_header_size = 100 } in
  let at = head_of_size 100 in
  Alcotest.(check int) "head size" 100 (String.length at);
  let s = run_server ~config [ at ] in
  Alcotest.(check int)
    "head at the limit is accepted"
    1
    (List.length s.requests);
  Alcotest.(check (list string)) "no error" [] s.errors;
  List.iter
    (fun chunks ->
       let s = run_server ~config chunks in
       Alcotest.(check (list request_body)) "no request" [] s.requests;
       Alcotest.(check (list string))
         "431"
         [ "Request_header_fields_too_large" ]
         s.errors;
       Alcotest.(check string)
         "status line"
         "HTTP/1.1 431"
         (String.sub (Buffer.contents s.output) 0 12))
    (all_splits (head_of_size 101))

let head_with_fields n =
  "GET / HTTP/1.1\r\nHost: a\r\n"
  ^ String.concat "" (List.init (n - 1) (Printf.sprintf "X%d: v\r\n"))
  ^ "\r\n"

let test_field_count_limit () =
  let check ?config ~ok input =
    List.iter
      (fun chunks ->
         let s = run_server ?config chunks in
         let status = String.sub (Buffer.contents s.output) 0 12 in
         if ok
         then (
           Alcotest.(check int) "one request" 1 (List.length s.requests);
           Alcotest.(check (list string)) "no error" [] s.errors;
           Alcotest.(check string) "status" "HTTP/1.1 200" status)
         else (
           Alcotest.(check (list request_body)) "no request" [] s.requests;
           Alcotest.(check (list string))
             "431"
             [ "Request_header_fields_too_large" ]
             s.errors;
           Alcotest.(check string) "status" "HTTP/1.1 431" status))
      [ [ input ]; every_byte input; sized 7 input ]
  in
  check ~ok:true (head_with_fields 100);
  check ~ok:false (head_with_fields 101);
  let config = { Config.default with max_header_fields = 3 } in
  check ~config ~ok:true (head_with_fields 3);
  check ~config ~ok:false (head_with_fields 4);
  let config = { Config.default with max_header_fields = 1 } in
  check ~config ~ok:true (head_with_fields 1);
  check ~config ~ok:false (head_with_fields 2);
  let s =
    run_server (every_byte (head_with_fields 100 ^ head_with_fields 100))
  in
  Alcotest.(check int) "each head has its own count" 2 (List.length s.requests);
  Alcotest.(check (list string)) "pipelined: no error" [] s.errors;
  let trailers =
    String.concat "" (List.init 10 (Printf.sprintf "T%d: v\r\n"))
  in
  check
    ~config:{ Config.default with max_header_fields = 2 }
    ~ok:true
    ("POST / HTTP/1.1\r\n\
      Host: a\r\n\
      Transfer-Encoding: chunked\r\n\
      \r\n\
      1\r\n\
      x\r\n\
      0\r\n"
    ^ trailers
    ^ "\r\n")

let test_head_limit_client () =
  let config = { Config.default with max_header_size = 64 } in
  let c =
    run_client
      ~config
      [ "HTTP/1.1 200 OK\r\nX: " ^ String.make 64 'v' ^ "\r\n\r\n" ]
  in
  Alcotest.(check (list string))
    "client error"
    [ "Malformed_response header fields too large" ]
    c.cerrors

let test_chunk_line_limit () =
  let config = { Config.default with max_header_size = 64 } in
  let head =
    "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
  in
  let request line_size =
    head ^ "5;" ^ String.make (line_size - 4) 'x' ^ "\r\nhello\r\n0\r\n\r\n"
  in
  List.iter
    (fun chunks ->
       let s = run_server ~config chunks in
       Alcotest.(check (list string)) "line at the limit" [] s.errors;
       Alcotest.(check (list request_body))
         "body"
         [ ( {|"POST" "/" HTTP/1.1 ["Host":"a";"Transfer-Encoding":"chunked"]|}
           , "hello" )
         ]
         s.requests)
    (all_splits (request 64));
  List.iter
    (fun chunks ->
       let s = run_server ~config chunks in
       Alcotest.(check (list string))
         "line over the limit"
         [ "Request_header_fields_too_large" ]
         s.errors)
    (all_splits (request 65))

let test_large_header_small_reads () =
  let value = String.make (6 * 1024) 'v' in
  let input = "GET / HTTP/1.1\r\nHost: a\r\nX-Big: " ^ value ^ "\r\n\r\n" in
  let s = server () in
  List.iter
    (fun chunk ->
       Feeder.feed s.feeder chunk;
       Alcotest.(check string) "each read is consumed" "" s.feeder.pending)
    (sized 4096 input);
  Alcotest.(check (list request_body))
    "6 KiB header through 4096-byte reads"
    [ Printf.sprintf {|"GET" "/" HTTP/1.1 ["Host":"a";"X-Big":%S]|} value, "" ]
    s.requests;
  Alcotest.(check int) "consumed" (String.length input) s.feeder.consumed

let test_chunk_size_overflow () =
  let module Grammar = Ache_private.Parse.Grammar in
  Alcotest.(check (result int64 string))
    "15 hex digits"
    (Ok 0xfffffffffffffffL)
    (Grammar.chunk_size "fffffffffffffff\r\n");
  Alcotest.(check (result int64 string))
    "16 hex digits"
    (Error {|chunk-size too long: "ffffffffffffffff"|})
    (Grammar.chunk_size "ffffffffffffffff\r\n")

let chunked_head =
  "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"

let chunked_summary =
  {|"POST" "/" HTTP/1.1 ["Host":"a";"Transfer-Encoding":"chunked"]|}

let test_chunk_size_leading_zeros () =
  check_server
    ~expect:[ chunked_summary, "hello" ]
    (chunked_head
    ^ "0000000000000005\r\nhello\r\n"
    ^ String.make 20 '0'
    ^ "\r\n\r\n");
  check_server
    ~expect:[ chunked_summary, String.make 16 'x' ]
    (chunked_head
    ^ "0000000000000000010\r\n"
    ^ String.make 16 'x'
    ^ "\r\n0\r\n\r\n");
  List.iter
    (fun size ->
       List.iter
         (fun chunks ->
            let s = run_server chunks in
            Alcotest.(check (list string)) size [ "Bad_request" ] s.errors;
            Alcotest.(check (list request_body))
              (size ^ ": no body bytes")
              [ chunked_summary, "incomplete: " ]
              s.requests)
         (all_splits (chunked_head ^ size ^ "\r\nhello\r\n0\r\n\r\n")))
    [ "10000000000000000"; "7fffffffffffffff"; "ffffffffffffffff" ]

let test_eof_states () =
  let chunked =
    "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n"
  in
  List.iter
    (fun (name, input) ->
       List.iter
         (fun chunks ->
            let s = run_server ~eof:true chunks in
            Alcotest.(check (list string)) name [ "Bad_request" ] s.errors)
         (all_splits input))
    [ "mid-head", "GET / HTTP/1.1\r\nHost: a\r\n"
    ; ( "mid-fixed-body"
      , "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 10\r\n\r\nhello" )
    ; "mid-chunk-size", chunked ^ "5;ext"
    ; "mid-chunk-data", chunked ^ "5\r\nhel"
    ; "mid-chunk-crlf", chunked ^ "5\r\nhello\r"
    ; "mid-trailers", chunked ^ "5\r\nhello\r\n0\r\nX-T: 1\r\n"
    ]

let test_eof_client () =
  List.iter
    (fun (name, input) ->
       let c = run_client ~eof:true [ input ] in
       Alcotest.(check bool) name true (c.cerrors <> []))
    [ "mid-head", "HTTP/1.1 200 OK\r\nX: 1\r\n"
    ; "mid-fixed-body", "HTTP/1.1 200 OK\r\nContent-Length: 10\r\n\r\nhello"
    ; ( "mid-chunk-data"
      , "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhe" )
    ]

let test_invalid_status_then_valid () =
  let c = run_client [ "HTTP/1.1 99 x\r\n\r\n" ] in
  Alcotest.(check (list string))
    "invalid status code"
    [ {|Malformed_response invalid status-code: "99"|} ]
    c.cerrors;
  Alcotest.(check (result string string))
    "grammar"
    (Error {|invalid status-code: "99"|})
    (Result.map
       response_summary
       (Ache_private.Parse.Grammar.response "HTTP/1.1 99 x\r\n\r\n"));
  check_client
    ~expect:[ {|HTTP/1.1 200 "OK" ["Content-Length":"2"]|}, "ok" ]
    "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok";
  check_server ~expect:[ get_summary, "" ] get

let test_interleaved_connections () =
  let a = server ()
  and b = server () in
  let ra = chunked_post
  and rb = get ^ get in
  for i = 0 to max (String.length ra) (String.length rb) - 1 do
    if i < String.length ra then Feeder.feed a.feeder (String.make 1 ra.[i]);
    Alcotest.(check bool)
      "string parse while another parse is suspended"
      true
      (Result.is_ok (Ache_private.Parse.Grammar.request get));
    if i < String.length rb then Feeder.feed b.feeder (String.make 1 rb.[i])
  done;
  Alcotest.(check (list request_body))
    "a"
    [ ( {|"POST" "/c" HTTP/1.1 ["Host":"a";"Transfer-Encoding":"chunked"]|}
      , "hello world" )
    ]
    a.requests;
  Alcotest.(check (list request_body))
    "b"
    [ get_summary, ""; get_summary, "" ]
    b.requests

let test_shutdown_suspended () =
  let a = server () in
  Feeder.feed a.feeder "GET / HTTP/1.1\r\nHo";
  Server_connection.shutdown a.conn;
  Alcotest.(check bool)
    "reader closed"
    true
    (Server_connection.next_read_operation a.conn = `Close);
  let b = server () in
  Feeder.feed
    b.feeder
    "POST / HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n5;e";
  Server_connection.shutdown b.conn;
  Alcotest.(check (list string)) "no error" [] (a.errors @ b.errors);
  check_server ~expect:[ get_summary, "" ] get

let body_bytes n =
  String.init n (fun i -> Char.chr (Char.code 'a' + (i * 7 mod 26)))

let chunked_of_sizes body sizes =
  let b = Buffer.create (String.length body * 2) in
  let rec go off = function
    | [] -> ()
    | size :: rest ->
      let size = min size (String.length body - off) in
      if size > 0
      then (
        Buffer.add_string b (Printf.sprintf "%x\r\n" size);
        Buffer.add_string b (String.sub body off size);
        Buffer.add_string b "\r\n";
        go (off + size) (if rest = [] then [ size ] else rest))
  in
  go 0 sizes;
  Buffer.add_string b "0\r\n\r\n";
  Buffer.contents b

let check_body_splits ~summary ~body input =
  List.iter
    (fun chunks ->
       let s = run_server chunks in
       Alcotest.(check (list string)) "errors" [] s.errors;
       Alcotest.(check (list request_body))
         (Printf.sprintf "%d reads" (List.length chunks))
         [ summary, body ]
         s.requests)
    [ [ input ]
    ; every_byte input
    ; sized 7 input
    ; sized 4096 input
    ; sized 4097 input
    ]

(* A chunk that is complete in one read takes a shorter path. *)
let test_complete_and_split_chunks () =
  let bytes n = String.make n 'x' in
  List.iter
    (fun (body, errors, received) ->
       List.iter
         (fun chunks ->
            let s = run_server ~eof:true chunks in
            let msg = Printf.sprintf "%S" body in
            Alcotest.(check (list string)) msg errors s.errors;
            Alcotest.(check (list request_body))
              msg
              [ chunked_summary, received ]
              s.requests)
         (all_splits (chunked_head ^ body)))
    [ ( "5\r\nhello\r\nA\r\n0123456789\r\n0a\r\n0123456789\r\n0\r\n\r\n"
      , []
      , "hello01234567890123456789" )
    ; ( "0005\r\nhello\r\n00005\r\nhello\r\n5;a=b\r\nhello\r\n0\r\nT: v\r\n\r\n"
      , []
      , "hellohellohello" )
    ; ( "5\r\nhello\r\n5\r\nhelloX\n0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: hellohello" )
    ; ( "5\r\nhello\r\n5\r\nhello\rX0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: hellohello" )
    ; ( "5\r\nhello\r\n5\rXhello\r\n0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: hello" )
    ; ( "5\r\nhello\r\n\r\nhello\r\n0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: hello" )
    ; "1\r\na\r\n1\r\na\r\n7\r\nb\r\n1\r\nc\r\n0\r\n\r\n", [], "aab\r\n1\r\nc"
    ; ( "5\r\nhello\r\n5\r\nhello\r\n;\r\nhello\r\n0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: hellohello" )
    ; ( "00a\r\n0123456789\r\n00a\r\n0123456789\r\n00a\rX0123456789\r\n0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: 01234567890123456789" )
    ; ( "1\r\na\r\n1\r\nb\r\n1\r\nc\rX0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: abc" )
    ; ( "00a\r\n\
         0123456789\r\n\
         00b\r\n\
         0123456789a\r\n\
         00B\r\n\
         0123456789a\r\n\
         0\r\n\
         \r\n"
      , []
      , "01234567890123456789a0123456789a" )
    ; ( "5\r\nhello\r\n5\r\nhello\r\n5 \r\nhello\r\n0\r\n\r\n"
      , [ "Bad_request" ]
      , "incomplete: hellohello" )
    ];
  (* A complete chunk gives back to the overhead budget as a split one does. *)
  let padded = "1;" ^ String.make 1000 'e' ^ "\r\nx\r\n" in
  let repeat n s = String.concat "" (List.init n (fun _ -> s)) in
  let input =
    chunked_head
    ^ repeat 16 padded
    ^ "200\r\n"
    ^ bytes 512
    ^ "\r\n"
    ^ padded
    ^ "0\r\n\r\n"
  in
  List.iter
    (fun chunks ->
       let s = run_server chunks in
       Alcotest.(check (list string)) "budget" [] s.errors;
       Alcotest.(check (list request_body))
         "budget"
         [ chunked_summary, bytes 529 ]
         s.requests)
    [ [ input ]; every_byte input; sized 7 input; sized 600 input ]

(* Chunks of the same size and of other sizes, past the room of the buffer. *)
let test_chunk_runs () =
  let body = body_bytes 200_000 in
  let input sizes = chunked_head ^ chunked_of_sizes body sizes in
  List.iter
    (fun sizes ->
       let input = input sizes in
       List.iter
         (fun chunks ->
            let s = run_server chunks in
            Alcotest.(check (list string)) "errors" [] s.errors;
            Alcotest.(check (list request_body))
              "body"
              [ chunked_summary, body ]
              s.requests)
         [ [ input ]; sized 1000 input; sized 65536 input ])
    [ [ 256 ]; [ 1; 1; 1; 16; 16; 15 ]; [ 4096; 4096; 4095 ]; [ 65535; 65535 ] ]

let test_large_body_every_split () =
  let body = body_bytes 10_000 in
  check_body_splits
    ~summary:{|"POST" "/" HTTP/1.1 ["Host":"a";"Content-Length":"10000"]|}
    ~body
    ("POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 10000\r\n\r\n" ^ body);
  check_body_splits
    ~summary:chunked_summary
    ~body
    (chunked_head ^ chunked_of_sizes body [ 1; 2; 3; 1000; 5000; 17 ]);
  let body = body_bytes 300 in
  List.iter
    (fun (summary, input) ->
       List.iter
         (fun chunks ->
            let s = run_server chunks in
            Alcotest.(check (list request_body))
              "two reads"
              [ summary, body ]
              s.requests)
         (two_way input))
    [ ( {|"POST" "/" HTTP/1.1 ["Host":"a";"Content-Length":"300"]|}
      , "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 300\r\n\r\n" ^ body )
    ; chunked_summary, chunked_head ^ chunked_of_sizes body [ 1; 2; 3; 50 ]
    ]

let test_ready_body_input () =
  let size = 0x4000 in
  let a = body_bytes size
  and b = String.make size 'b' in
  let block = Bigstring.of_string a ~off:0 ~len:size in
  let seen = ref 0
  and eof = ref false in
  let conn =
    Server_connection.create (fun reqd ->
      let body = Request_descriptor.request_body reqd in
      let rec schedule () =
        Body.Reader.schedule_read
          body
          ~on_read
          ~on_eof
          ~on_error:(Helpers.body_must_complete __LOC__)
      and on_read bs ~off ~len =
        incr seen;
        Alcotest.(check bool) "borrowed input" true (bs == block);
        Alcotest.(check string)
          "payload"
          (if !seen = 1 then a else b)
          (Bigstring.substring bs ~off ~len);
        Alcotest.(check bool)
          "closed at final bytes"
          (!seen = 2)
          (Body.Reader.is_closed body);
        schedule ()
      and on_eof () = eof := true in
      schedule ())
  in
  let feed bs =
    let len = Bigstring.length bs in
    Alcotest.(check int)
      "consumed"
      len
      (Server_connection.read conn bs ~off:0 ~len)
  in
  let head =
    Printf.sprintf
      "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: %d\r\n\r\n"
      (2 * size)
  in
  feed (Bigstring.of_string head ~off:0 ~len:(String.length head));
  feed block;
  Bigstring.blit_from_string b ~src_off:0 block ~dst_off:0 ~len:size;
  feed block;
  Alcotest.(check int) "two reads" 2 !seen;
  Alcotest.(check bool) "body complete" true !eof

let test_response_body_input () =
  let block = body_bytes 0x4000 in
  List.iter
    (fun (head, tail, eof) ->
       let c = run_client ~eof [ "HTTP/1.1 200 OK\r\n" ^ head; block; tail ] in
       Alcotest.(check (list string)) "no errors" [] c.cerrors;
       Alcotest.(check (list string))
         "complete response"
         [ block ^ "!" ]
         (List.map snd c.responses))
    [ "Content-Length: 16385\r\n\r\n", "!", false
    ; "Transfer-Encoding: chunked\r\n\r\n4001\r\n", "!\r\n0\r\n\r\n", false
    ; "Connection: close\r\n\r\n", "!", true
    ]

let test_body_input_view () =
  let payload = body_bytes 0x4000 in
  let head = "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 16384\r\n\r\n" in
  let input = "prefix" ^ head ^ payload ^ get in
  let bs = Bigstring.of_string input ~off:0 ~len:(String.length input) in
  let len = String.length input - 6 in
  let view = ref None in
  let conn =
    Server_connection.create (fun reqd ->
      Body.Reader.schedule_read
        (Request_descriptor.request_body reqd)
        ~on_eof:ignore
        ~on_error:(Helpers.body_must_complete __LOC__)
        ~on_read:(fun data ~off ~len ->
          view :=
            Some (Bigstring.length data, Bigstring.substring data ~off ~len)))
  in
  Alcotest.(check int)
    "consumed pipeline"
    len
    (Server_connection.read conn bs ~off:6 ~len);
  Alcotest.(check (option (pair int string)))
    "only the body is visible"
    (Some (String.length payload, payload))
    !view

let test_late_body_input () =
  let size = 0x4000 in
  let payload = body_bytes size in
  let body = ref None in
  let conn =
    Server_connection.create (fun reqd ->
      body := Some (Request_descriptor.request_body reqd))
  in
  let input =
    Printf.sprintf
      "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: %d\r\n\r\n%s"
      size
      payload
  in
  let len = String.length input in
  let bs = Bigstring.of_string input ~off:0 ~len in
  Alcotest.(check int)
    "consumed"
    len
    (Server_connection.read conn bs ~off:0 ~len);
  Bigarray.Array1.fill bs 'z';
  let received = ref None in
  read_body (Option.get !body) ~on_done:(fun s -> received := Some s);
  Alcotest.(check (option string)) "owned bytes" (Some payload) !received

let test_many_small_chunks () =
  let n = 100_000 in
  let input =
    chunked_head
    ^ String.concat "" (List.init n (fun _ -> "1\r\nx\r\n"))
    ^ "0\r\n\r\n"
  in
  let on_read_calls = ref 0 in
  let received = Buffer.create n in
  let eof = ref false in
  let handler reqd =
    let body = Request_descriptor.request_body reqd in
    let rec on_read bs ~off ~len =
      incr on_read_calls;
      Buffer.add_string received (Ache.Bigstring.substring bs ~off ~len);
      Body.Reader.schedule_read
        ~on_error:(Helpers.body_must_complete __LOC__)
        body
        ~on_read
        ~on_eof
    and on_eof () =
      eof := true;
      Request_descriptor.respond_with_string reqd (Response.create `OK) ""
    in
    Body.Reader.schedule_read
      ~on_error:(Helpers.body_must_complete __LOC__)
      body
      ~on_read
      ~on_eof
  in
  let conn = Server_connection.create handler in
  let bs = Ache.Bigstring.of_string input ~off:0 ~len:(String.length input) in
  let consumed =
    Server_connection.read conn bs ~off:0 ~len:(String.length input)
  in
  Alcotest.(check int) "consumed" (String.length input) consumed;
  Alcotest.(check bool) "eof" true !eof;
  Alcotest.(check string) "bytes" (String.make n 'x') (Buffer.contents received);
  Alcotest.(check int) "on_read calls" 1 !on_read_calls

let collect_body body =
  let buf = Buffer.create 16 in
  let done_ = ref false in
  let rec on_read bs ~off ~len =
    Buffer.add_string buf (Ache.Bigstring.substring bs ~off ~len);
    Body.Reader.schedule_read
      ~on_error:(Helpers.body_must_complete __LOC__)
      body
      ~on_read
      ~on_eof
  and on_eof () = done_ := true in
  Body.Reader.schedule_read
    ~on_error:(Helpers.body_must_complete __LOC__)
    body
    ~on_read
    ~on_eof;
  buf, done_

let test_pipelined_body_read_late () =
  let bodies = ref [] in
  let handler reqd =
    bodies := Request_descriptor.request_body reqd :: !bodies;
    Request_descriptor.respond_with_string reqd (Response.create `OK) ""
  in
  let conn = Server_connection.create handler in
  let input =
    "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 4\r\n\r\naaaa"
    ^ "POST / HTTP/1.1\r\n\
       Host: a\r\n\
       Transfer-Encoding: chunked\r\n\
       \r\n\
       4\r\n\
       bbbb\r\n\
       0\r\n\
       \r\n"
    ^ "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 4\r\n\r\ncccc"
  in
  let rec drain () =
    match Server_connection.next_write_operation conn with
    | `Write iovecs ->
      Server_connection.report_write_result conn (`Ok (Iovec.lengthv iovecs));
      drain ()
    | `Yield | `Close _ -> ()
  in
  let feeder =
    { Feeder.pending = ""
    ; consumed = 0
    ; next_read_operation =
        (fun () -> Server_connection.next_read_operation conn)
    ; read = Server_connection.read conn
    ; read_eof = Server_connection.read_eof conn
    ; drain
    }
  in
  Feeder.feed feeder input;
  Alcotest.(check int) "consumed" (String.length input) feeder.consumed;
  Alcotest.(check int) "three requests" 3 (List.length !bodies);
  let read = List.rev_map collect_body !bodies in
  List.iter2
    (fun expected (buf, done_) ->
       Alcotest.(check string) "body" expected (Buffer.contents buf);
       Alcotest.(check bool) "eof" true !done_)
    [ "aaaa"; "bbbb"; "cccc" ]
    read

let test_unread_body_backpressure () =
  let body = body_bytes 20_000 in
  let input =
    "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 20000\r\n\r\n" ^ body
  in
  let request_body = ref None in
  let conn =
    Server_connection.create (fun reqd ->
      request_body := Some (Request_descriptor.request_body reqd))
  in
  let bs = Ache.Bigstring.of_string input ~off:0 ~len:(String.length input) in
  let fed = ref 0 in
  let read_some () =
    let len = min 4096 (String.length input - !fed) in
    fed := !fed + Server_connection.read conn bs ~off:!fed ~len
  in
  read_some ();
  Alcotest.(check bool)
    "reader yields while the body is unread"
    true
    (Server_connection.next_read_operation conn = `Yield);
  let received = Buffer.create 16 in
  let eof = ref false in
  let body_reader = Option.get !request_body in
  let on_read bs ~off ~len =
    Buffer.add_string received (Ache.Bigstring.substring bs ~off ~len)
  and on_eof () = eof := true in
  let rec loop rounds =
    if rounds > 100 then Alcotest.fail "body not read to the end";
    if not !eof
    then (
      Body.Reader.schedule_read
        ~on_error:(Helpers.body_must_complete __LOC__)
        body_reader
        ~on_read
        ~on_eof;
      (match Server_connection.next_read_operation conn with
      | `Read when !fed < String.length input -> read_some ()
      | _ -> ());
      loop (rounds + 1))
  in
  loop 0;
  Alcotest.(check string) "bytes" body (Buffer.contents received)

module Reader = Ache_private.Parse.Reader

let reader ?(limit = 0x4000) () =
  let heads = ref [] in
  let bodies = ref [] in
  let r =
    Reader.request
      ~max_header_size:limit
      ~max_header_fields:Config.default.max_header_fields
      (fun request body ->
         heads := request_summary request :: !heads;
         bodies := body :: !bodies)
  in
  r, heads, bodies

let response_reader ?(limit = 0x4000) () =
  let heads = ref [] in
  let queue = Queue.create () in
  Queue.push
    (Ache_private.Response_descriptor.awaiting
       (Request.create `GET "/")
       (fun response _ -> heads := response_summary response :: !heads))
    queue;
  Reader.response ~max_header_size:limit queue, heads

let read_more more r s =
  let len = String.length s in
  Reader.read_with_more
    r
    (Ache.Bigstring.of_string s ~off:0 ~len)
    ~off:0
    ~len
    more

let read r s = read_more Ache_private.Parse.Incomplete r s
let read_eof r s = read_more Ache_private.Parse.Complete r s

let next r =
  match Reader.next r with
  | `Read -> "read"
  | `Start -> "start"
  | `Close -> "close"
  | `Error (`Parse message) -> "parse: " ^ message
  | `Error `Method_too_long -> "method too long"
  | `Error `Target_too_long -> "target too long"
  | `Error `Header_too_large -> "header too large"
  | `Error
      ( `Invalid_request _ | `Invalid_response_body_length _
      | `Unsolicited_response ) ->
    "other error"

let read_all r chunks = List.fold_left (fun n c -> n + read r c) 0 chunks

let response_queue () =
  let queue = Queue.create () in
  let seen = ref [] in
  let add ?(after = ignore) id request =
    Queue.push
      (Ache_private.Response_descriptor.awaiting request (fun response _ ->
         seen := (id, Status.to_code response.status) :: !seen;
         after ()))
      queue
  in
  Reader.response ~max_header_size:0x4000 queue, queue, add, seen

let no_content = "HTTP/1.1 204 No Content\r\n\r\n"

let test_reader_pipelined_responses () =
  let input =
    no_content
    ^ "HTTP/1.1 103 Early Hints\r\n\
       \r\n\
       HTTP/1.1 100 Continue\r\n\
       \r\n\
       HTTP/1.1 200 OK\r\n\
       Content-Length: 42\r\n\
       \r\n\
       HTTP/1.1 200 OK\r\n\
       Content-Length: 2\r\n\
       \r\n\
       ok"
    ^ no_content
  in
  List.iter
    (fun chunks ->
       let r, _, add, seen = response_queue () in
       List.iteri
         (fun i meth -> add i (Request.create meth "/"))
         [ `GET; `HEAD; `GET; `GET ];
       Alcotest.(check int) "consumed" (String.length input) (read_all r chunks);
       Alcotest.(check (list (pair int int)))
         "one final response per request"
         [ 0, 204; 1, 200; 2, 200; 3, 204 ]
         (List.rev !seen);
       Alcotest.(check string) "between responses" "start" (next r))
    (all_splits input)

let test_reader_response_queue_changes () =
  let r, queue, add, seen = response_queue () in
  let request = Request.create `GET "/" in
  add 1 request;
  add 2 request ~after:(fun () ->
    Queue.clear queue;
    add 3 request;
    add 4 request;
    add 5 request ~after:(fun () -> add 6 request));
  add 99 request;
  let input = String.concat "" (List.init 6 (fun _ -> no_content)) in
  Alcotest.(check int) "consumed" (String.length input) (read r input);
  Alcotest.(check (list int))
    "replacement of equal length, then append at the tail"
    [ 1; 2; 3; 4; 5; 6 ]
    (List.rev_map fst !seen);
  Alcotest.(check string) "between responses" "start" (next r)

let test_reader_replaced_tail () =
  let r, queue, add, seen = response_queue () in
  let request = Request.create `GET "/" in
  add 1 request;
  add 2 request ~after:(fun () ->
    let first = Queue.take queue in
    let second = Queue.take queue in
    Queue.clear queue;
    Queue.push first queue;
    Queue.push second queue;
    add 3 request);
  add 99 request;
  let input = no_content ^ no_content ^ no_content in
  Alcotest.(check int) "consumed" (String.length input) (read r input);
  Alcotest.(check (list int)) "new tail" [ 1; 2; 3 ] (List.rev_map fst !seen)

let test_reader_terminal_responses () =
  let get = Request.create `GET "/" in
  let upgrade =
    Request.create
      ~headers:(Headers.of_list [ "Connection", "upgrade"; "Upgrade", "x" ])
      `GET
      "/"
  in
  let check request head ~consumed ~unsolicited =
    let r, _, add, seen = response_queue () in
    add 1 get;
    add 2 request;
    if not unsolicited then add 3 get;
    let input = no_content ^ head ^ no_content in
    Alcotest.(check int)
      "consumed"
      (String.length no_content + String.length head + consumed)
      (read r input);
    Alcotest.(check (list int)) "handlers" [ 1; 2 ] (List.rev_map fst !seen);
    Alcotest.(check bool)
      "unsolicited response"
      unsolicited
      (Reader.next r = `Error `Unsolicited_response)
  in
  let consumed = String.length no_content in
  check get no_content ~consumed ~unsolicited:true;
  check
    get
    "HTTP/1.1 204 No Content\r\nConnection: close\r\n\r\n"
    ~consumed
    ~unsolicited:false;
  check
    upgrade
    "HTTP/1.1 101 Switching Protocols\r\nUpgrade: x\r\n\r\n"
    ~consumed:0
    ~unsolicited:false;
  check
    (Request.create `CONNECT "a:443")
    "HTTP/1.1 200 OK\r\n\r\n"
    ~consumed:0
    ~unsolicited:false

let test_reader_every_split () =
  let len = String.length get in
  let r, heads, _ = reader () in
  String.iteri
    (fun i c ->
       Alcotest.(check int) "byte consumed" 1 (read r (String.make 1 c));
       Alcotest.(check int)
         "head after its last byte"
         (if i = len - 1 then 1 else 0)
         (List.length !heads))
    get;
  for k = 1 to len - 1 do
    let r, heads, _ = reader () in
    Alcotest.(check int) "first read" k (read r (String.sub get 0 k));
    Alcotest.(check (list string)) "no head yet" [] !heads;
    Alcotest.(check int)
      "second read"
      (len - k)
      (read r (String.sub get k (len - k)));
    Alcotest.(check (list string)) "head" [ get_summary ] !heads
  done

let tchar = function
  | '0' .. '9'
  | 'a' .. 'z'
  | 'A' .. 'Z'
  | '!' | '#' | '$' | '%' | '&' | '\'' | '*' | '+' | '-' | '.' | '^' | '_' | '`'
  | '|' | '~' ->
    true
  | _ -> false

let read_part r bs ~off ~len =
  Reader.read_with_more r bs ~off ~len Ache_private.Parse.Incomplete

(* Each head cut at each byte into two reads of one buffer that holds the whole
   head, so a load past the end of the first read would see the bytes that
   follow. *)
let test_reader_split_head_methods () =
  let targets =
    [ "/"
    ; "/fixed/5"
    ; "/wp-content/uploads/2010/03/hello-kitty-darth-vader.jpg"
    ]
  in
  let methods =
    [ "GET"
    ; "PUT"
    ; "POST"
    ; "HEAD"
    ; "DELETE"
    ; "CONNECT"
    ; "OPTIONS"
    ; "TRACE"
    ; "GETS"
    ; "GE"
    ; "POS"
    ; "get"
    ; "PATCH"
    ; "G(T"
    ; "GE\001T"
    ; "OPTIONSX"
    ]
  in
  List.iter
    (fun m ->
       let bad =
         snd
           (String.fold_left
              (fun (i, b) c -> i + 1, if b < 0 && not (tchar c) then i else b)
              (0, -1)
              m)
       in
       List.iter
         (fun t ->
            let head = m ^ " " ^ t ^ " HTTP/1.1\r\nHost: a\r\n\r\n" in
            let len = String.length head in
            let bs = Ache.Bigstring.of_string head ~off:0 ~len in
            let whole, whole_heads, _ = reader () in
            let n = read_part whole bs ~off:0 ~len in
            let expected = n, next whole, !whole_heads in
            for k = 1 to len - 1 do
              let r, heads, _ = reader () in
              let first = read_part r bs ~off:0 ~len:k in
              let name = Printf.sprintf "%S cut at %d" head k in
              let failed_early = bad >= 0 && k > bad in
              Alcotest.(check (pair string (list string)))
                (name ^ ", after the first read")
                (if failed_early then next whole, [] else "read", [])
                (next r, !heads);
              if not failed_early
              then Alcotest.(check int) (name ^ ", first read") k first;
              let second =
                if failed_early then 0 else read_part r bs ~off:k ~len:(len - k)
              in
              let consumed = if bad >= 0 then n else first + second in
              Alcotest.(check (triple int string (list string)))
                name
                expected
                (consumed, next r, !heads)
            done)
         targets)
    methods

let test_reader_limit_per_stage () =
  let limit = 64 in
  let check_stage stage prefix error make_reader =
    List.iter
      (fun (n, expect, consumed) ->
         List.iter
           (fun chunks ->
              let r = make_reader () in
              let total = read_all r chunks in
              let msg = Printf.sprintf "%s, %d bytes" stage n in
              Alcotest.(check string) msg expect (next r);
              Alcotest.(check int) (msg ^ ": consumed") consumed total)
           [ [ prefix n ]; every_byte (prefix n) ])
      [ limit - 1, "read", limit - 1
      ; limit, error, limit
      ; limit + 1, error, limit
      ]
  in
  let request () =
    let r, _, _ = reader ~limit () in
    r
  in
  check_stage "method" (fun n -> String.make n 'G') "method too long" request;
  check_stage
    "target"
    (fun n -> "GET /" ^ String.make (n - 5) 'a')
    "target too long"
    request;
  check_stage
    "fields"
    (fun n -> "GET / HTTP/1.1\r\nX: " ^ String.make (n - 19) 'v')
    "header too large"
    request;
  check_stage
    "response"
    (fun n -> "HTTP/1.1 200 OK\r\nX: " ^ String.make (n - 20) 'v')
    "header too large"
    (fun () -> fst (response_reader ~limit ()))

let test_reader_resume_after_upgrade () =
  let upgrade =
    "GET /chat HTTP/1.1\r\n\
     Host: a\r\n\
     Upgrade: websocket\r\n\
     Connection: upgrade\r\n\
     \r\n"
  in
  let input = upgrade ^ get in
  let len = String.length upgrade in
  for k = 1 to String.length input - 1 do
    let r, heads, _ = reader () in
    let a = read r (String.sub input 0 k) in
    let b = read r (String.sub input a (String.length input - a)) in
    let msg = Printf.sprintf "split at %d" k in
    Alcotest.(check int) (msg ^ ": head only") len (a + b);
    Alcotest.(check int) (msg ^ ": paused") 0 (read r get);
    Reader.resume r;
    Alcotest.(check int)
      (msg ^ ": next request")
      (String.length get)
      (read r get);
    Alcotest.(check (list string))
      (msg ^ ": both requests")
      [ get_summary
      ; {|"GET" "/chat" HTTP/1.1 ["Host":"a";"Upgrade":"websocket";"Connection":"upgrade"]|}
      ]
      !heads
  done

let test_reader_bad_byte_when_it_arrives () =
  List.iter
    (fun (first, second, error) ->
       let r, heads, _ = reader () in
       Alcotest.(check int)
         (first ^ ": consumed")
         (String.length first)
         (read r first);
       Alcotest.(check string) (first ^ ": valid so far") "read" (next r);
       Alcotest.(check int)
         (second ^ ": consumed")
         (String.length second)
         (read r second);
       Alcotest.(check string) (second ^ ": rejected") error (next r);
       Alcotest.(check int)
         "heads"
         (if String.starts_with ~prefix:chunked_head first then 1 else 0)
         (List.length !heads))
    [ ( "GET / HTTP/1.1\r\nHo"
      , "st: \001b"
      , "parse: unexpected '\\001' in field line" )
    ; ( "GET / HTTP/1.1\r\nHost: a"
      , "\001"
      , "parse: unexpected '\\001' in field line" )
    ; ( "GET /" ^ String.make 100 'a'
      , "\001"
      , "parse: unexpected '\\001' in request-line" )
    ; "g", "/", "parse: unexpected '/' in request-line"
    ; "\r", ".", "parse: unexpected '.' in request-line"
    ; ( chunked_head ^ "5;a=\"x\\"
      , "\001"
      , "parse: unexpected '\\001' in chunk-size line" )
    ; ( chunked_head ^ "5;a=\"x\\\"y"
      , "\\\"\"\001"
      , "parse: unexpected '\\001' in chunk-size line" )
    ; ( chunked_head ^ "5 ;a=b;c"
      , " d"
      , "parse: unexpected 'd' in chunk-size line" )
    ]

(* A bad byte in a line split over reads gets a 400 in the read that brings it,
   without waiting for the end of the line or of the input. *)
let test_bad_byte_in_split_line () =
  List.iter
    (fun input ->
       List.iter
         (fun chunks ->
            let s = run_server chunks in
            let msg =
              Printf.sprintf
                "%S in reads [%s]"
                input
                (String.concat "," (List.map String.escaped chunks))
            in
            Alcotest.(check (list string)) msg [ "Bad_request" ] s.errors;
            Alcotest.(check string)
              (msg ^ ": status line")
              "HTTP/1.1 400"
              (String.sub (Buffer.contents s.output) 0 12))
         (all_splits input))
    [ "\r."; "g/"; "GET / HTTP/1.1\r\nHost: a\001"; "GET /a\001b" ]

let test_reader_force_close () =
  let r, heads, _ = reader () in
  ignore (read r "GET / HTTP/1.1\r\nHo" : int);
  Reader.force_close r;
  Alcotest.(check int) "rest dropped" 9 (read r "st: a\r\n\r\n");
  Alcotest.(check (list string)) "no request" [] !heads;
  Alcotest.(check string) "closed" "close" (next r);
  List.iter
    (fun (first, rest) ->
       let r, _, bodies = reader () in
       ignore (read r (chunked_head ^ first) : int);
       let body = ref "open" in
       read_body (List.hd !bodies) ~on_done:(fun b -> body := b);
       Reader.force_close r;
       Alcotest.(check int)
         (first ^ ": rest dropped")
         (String.length rest)
         (read r rest);
       Alcotest.(check string) (first ^ ": body not finished") "open" !body)
    [ "5;e", "xt\r\nhello\r\n0\r\n\r\n"
    ; "5\r\nhello\r\n0\r\nX-T", ": 1\r\n\r\n"
    ]

let test_reader_switch_protocols_split () =
  let tunnel = "\022\003\001tunnel bytes" in
  List.iter
    (fun head ->
       let len = String.length head in
       let input = head ^ tunnel in
       let check name chunks =
         let r, heads, _ = reader () in
         let consumed = read_all r chunks in
         Alcotest.(check int) (name ^ ": head only") len consumed;
         Alcotest.(check int) (name ^ ": one request") 1 (List.length !heads);
         Alcotest.(check int) (name ^ ": paused") 0 (read r tunnel)
       in
       for k = 0 to len do
         check
           (Printf.sprintf "split at %d" k)
           [ String.sub input 0 k
           ; String.sub input k (String.length input - k)
           ]
       done;
       check "one byte per read" (every_byte input))
    [ "GET /chat HTTP/1.1\r\n\
       Host: a\r\n\
       Upgrade: websocket\r\n\
       Connection: upgrade\r\n\
       \r\n"
    ; "CONNECT a:443 HTTP/1.1\r\nHost: a:443\r\n\r\n"
    ]

let test_reader_continue_then_ok () =
  check_client
    ~expect:[ {|HTTP/1.1 200 "OK" ["Content-Length":"2"]|}, "ok" ]
    "HTTP/1.1 100 Continue\r\n\
     \r\n\
     HTTP/1.1 200 OK\r\n\
     Content-Length: 2\r\n\
     \r\n\
     ok"

let test_reader_many_empty_lines () =
  let input =
    String.concat "" (List.init 8000 (fun _ -> "\r\n"))
    ^ "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok"
  in
  let c = run_client (every_byte input) in
  Alcotest.(check (list request_body))
    "response"
    [ {|HTTP/1.1 200 "OK" ["Content-Length":"2"]|}, "ok" ]
    c.responses;
  Alcotest.(check (list string)) "errors" [] c.cerrors;
  Alcotest.(check int) "consumed" (String.length input) c.cfeeder.consumed

(* Decision 0017: any number of empty lines before a request line, counted
   against max_header_size. *)
let test_empty_lines_before_request () =
  let get = "GET / HTTP/1.1\r\nHost: a\r\n\r\n" in
  let summary = {|"GET" "/" HTTP/1.1 ["Host":"a"]|} in
  check_server ~expect:[ summary, "" ] ("\r\n\r\n\r\n" ^ get);
  check_server
    ~expect:
      [ {|"POST" "/" HTTP/1.1 ["Host":"a";"Content-Length":"2"]|}, "ok"
      ; summary, ""
      ]
    ("POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 2\r\n\r\nok\r\n\r\n" ^ get);
  let config = { Config.default with max_header_size = 100 } in
  let at = head_of_size 90 in
  let s =
    run_server ~config [ String.concat "" (List.init 5 (fun _ -> "\r\n")) ^ at ]
  in
  Alcotest.(check int)
    "10 bytes of empty lines and a 90-byte head"
    1
    (List.length s.requests);
  Alcotest.(check (list string)) "no error" [] s.errors;
  List.iter
    (fun input ->
       List.iter
         (fun chunks ->
            let s = run_server ~config chunks in
            Alcotest.(check (list request_body)) "no request" [] s.requests;
            Alcotest.(check (list string))
              (Printf.sprintf "%S: 431" input)
              [ "Request_header_fields_too_large" ]
              s.errors)
         (all_splits input))
    [ String.concat "" (List.init 6 (fun _ -> "\r\n")) ^ at
    ; String.concat "" (List.init 50 (fun _ -> "\r\n"))
    ]

let test_reader_empty_trailer_split () =
  let s = server () in
  Feeder.feed s.feeder (chunked_head ^ "5\r\nhello\r\n0\r\n");
  Feeder.feed s.feeder "\r";
  Alcotest.(check string) "CR consumed" "" s.feeder.pending;
  Alcotest.(check (list request_body)) "not finished" [] s.requests;
  Feeder.feed s.feeder "\n";
  Alcotest.(check (list request_body))
    "finished"
    [ chunked_summary, "hello" ]
    s.requests;
  Alcotest.(check (list string)) "errors" [] s.errors

let test_reader_end_past_len () =
  let head = "GET / HTTP/1.1\r\nHost: a\r\n\r\n" in
  let input = "xx" ^ head in
  let bs = Ache.Bigstring.of_string input ~off:0 ~len:(String.length input) in
  let r, heads, _ = reader () in
  let len = String.length head - 1 in
  Alcotest.(check int)
    "consumed"
    len
    (Reader.read_with_more r bs ~off:2 ~len Ache_private.Parse.Incomplete);
  Alcotest.(check (list string)) "incomplete" [] !heads;
  Alcotest.(check string) "reading" "read" (next r);
  Alcotest.(check int)
    "last byte"
    1
    (Reader.read_with_more
       r
       bs
       ~off:(2 + len)
       ~len:1
       Ache_private.Parse.Incomplete);
  Alcotest.(check int) "complete" 1 (List.length !heads)

let test_reader_handler_raises () =
  let exception Handler in
  let heads = ref [] in
  let r =
    Reader.request
      ~max_header_size:0x4000
      ~max_header_fields:Config.default.max_header_fields
      (fun request _ ->
         heads := request_summary request :: !heads;
         if request.target = "/one" then raise Handler)
  in
  Alcotest.check_raises "handler raises" Handler (fun () ->
    ignore
      (read r "POST /one HTTP/1.1\r\nHost: a\r\nContent-Length: 1\r\n\r\n"
       : int));
  ignore (read r "xGET /two HTTP/1.1\r\nHost: b\r\n\r\n" : int);
  Alcotest.(check string) "no error" "start" (next r);
  Alcotest.(check (list string))
    "next head has only its own fields"
    [ {|"GET" "/two" HTTP/1.1 ["Host":"b"]|}
    ; {|"POST" "/one" HTTP/1.1 ["Host":"a";"Content-Length":"1"]|}
    ]
    !heads

let overhead_message = "chunked encoding contains too much non-data"

(* One chunk of one byte whose line carries [line - 6] bytes of extension. *)
let chunk_with_line line = "1;x=" ^ String.make (line - 6) 'v' ^ "\r\na\r\n"

let check_overhead_rejected ?config input ~body =
  List.iter
    (fun chunks ->
       let s = run_server ?config chunks in
       Alcotest.(check (list string)) "400" [ "Bad_request" ] s.errors;
       Alcotest.(check (list request_body))
         "body cut short"
         [ chunked_summary, "incomplete: " ^ body ]
         s.requests;
       Alcotest.(check string)
         "status line"
         "HTTP/1.1 400"
         (String.sub (Buffer.contents s.output) 0 12);
       Alcotest.(check bool)
         "connection closes"
         true
         (Server_connection.next_read_operation s.conn = `Close))
    (all_splits input)

let test_chunk_overhead_budget () =
  let line = chunk_with_line 1006 in
  (* Each chunk adds 1006 - 18 = 988 bytes of overhead: 16 chunks stay below 16
     KiB, the 17th passes it. *)
  check_server
    ~expect:[ chunked_summary, String.make 16 'a' ]
    (chunked_head
    ^ String.concat "" (List.init 16 (fun _ -> line))
    ^ "0\r\n\r\n");
  (* A chunk without overhead first does not raise the budget. *)
  let plain = String.make 512 'x' in
  check_overhead_rejected
    (chunked_head
    ^ "5\r\nxxxxx\r\n200\r\n"
    ^ plain
    ^ "\r\n"
    ^ String.concat "" (List.init 20 (fun _ -> line))
    ^ "0\r\n\r\n")
    ~body:("xxxxx" ^ plain ^ String.make 16 'a')

let test_chunk_overhead_boundary () =
  let config = { Config.default with max_header_size = 0x8000 } in
  (* A line of 16402 bytes leaves 16402 - 18 = 16384 bytes of overhead. *)
  check_server
    ~config
    ~expect:[ chunked_summary, "a" ]
    (chunked_head ^ chunk_with_line 16402 ^ "0\r\n\r\n");
  check_overhead_rejected
    ~config
    (chunked_head ^ chunk_with_line 16403 ^ "0\r\n\r\n")
    ~body:""

let test_chunk_overhead_small_chunks () =
  let n = 100_000 in
  let body = String.make n 'a' in
  let input =
    chunked_head
    ^ String.concat "" (List.init n (fun _ -> "1\r\na\r\n"))
    ^ "0\r\n\r\n"
  in
  List.iter
    (fun chunks ->
       let s = run_server chunks in
       Alcotest.(check (list string)) "errors" [] s.errors;
       Alcotest.(check (list request_body))
         (Printf.sprintf "%d reads" (List.length chunks))
         [ chunked_summary, body ]
         s.requests)
    [ [ input ]; sized 1 input; sized 7 input; sized 4096 input ]

let test_chunk_overhead_client () =
  let head = "HTTP/1.1 200 OK\r\nTransfer-Encoding: chunked\r\n\r\n" in
  let line = chunk_with_line 1006 in
  let chunks n = String.concat "" (List.init n (fun _ -> line)) ^ "0\r\n\r\n" in
  check_client
    ~expect:
      [ ( {|HTTP/1.1 200 "OK" ["Transfer-Encoding":"chunked"]|}
        , String.make 16 'a' )
      ]
    (head ^ chunks 16);
  List.iter
    (fun split ->
       let c = run_client split in
       Alcotest.(check (list string))
         "client error"
         [ "Malformed_response " ^ overhead_message ]
         c.cerrors;
       Alcotest.(check (list request_body))
         "body cut short"
         [ ( {|HTTP/1.1 200 "OK" ["Transfer-Encoding":"chunked"]|}
           , "incomplete: " ^ String.make 16 'a' )
         ]
         c.responses)
    (all_splits (head ^ chunks 20))

let check_rejected_400 input =
  List.iter
    (fun chunks ->
       let s = run_server chunks in
       let msg = Printf.sprintf "%S" input in
       Alcotest.(check (list string)) (msg ^ ": 400") [ "Bad_request" ] s.errors;
       Alcotest.(check (list request_body))
         (msg ^ ": not handled")
         []
         s.requests;
       Alcotest.(check string)
         (msg ^ ": status line")
         "HTTP/1.1 400"
         (String.sub (Buffer.contents s.output) 0 12))
    (all_splits input)

(* Decision 0007. *)
let test_target_rfc3986 () =
  List.iter
    (fun target ->
       check_rejected_400 ("GET " ^ target ^ " HTTP/1.1\r\nHost: a\r\n\r\n"))
    ([ "/a#b"; "/#"; "/\xc3\xa9"; "/a\x80"; "/a\xff" ]
    @ List.map
        (fun c -> "/a" ^ String.make 1 c ^ "b")
        [ '"'; '<'; '>'; '{'; '}'; '|'; '^'; '`'; '\\' ]);
  let target = "/az-AZ_09.~:/?[]@!$&'()*+,;=%41" in
  check_server
    ~expect:[ Printf.sprintf {|"GET" %S HTTP/1.1 ["Host":"a"]|} target, "" ]
    ("GET " ^ target ^ " HTTP/1.1\r\nHost: a\r\n\r\n")

let test_absolute_form_authority () =
  List.iter
    (fun target ->
       check_rejected_400 ("GET " ^ target ^ " HTTP/1.1\r\nHost: a\r\n\r\n"))
    [ "http://u:p@a/"
    ; "http://u@a/"
    ; "http://@a/"
    ; "http://a@/"
    ; "http:///x"
    ; "http://"
    ; "http://?x"
    ; "http://:80/"
    ; "https://u@a:443"
    ];
  List.iter
    (fun target ->
       check_server
         ~expect:
           [ Printf.sprintf {|"GET" %S HTTP/1.1 ["Host":"a"]|} target, "" ]
         ("GET " ^ target ^ " HTTP/1.1\r\nHost: a\r\n\r\n"))
    [ "http://a"
    ; "http://a/"
    ; "http://a:80/x?u@v"
    ; "http://a?u@v"
    ; "http://[::1]:80/"
    ; "urn:u@a"
    ; "a:80"
    ]

let test_host_empty_host () =
  List.iter
    (fun host ->
       check_rejected_400 ("GET / HTTP/1.1\r\nHost: " ^ host ^ "\r\n\r\n"))
    [ ":80"; ":" ];
  check_server
    ~expect:[ {|"GET" "/" HTTP/1.1 ["Host":""]|}, "" ]
    "GET / HTTP/1.1\r\nHost: \r\n\r\n"

(* A CONNECT that is not tunnelled closes the connection: the bytes after it may
   be tunnel data, never a request (Go c8ef343b2b). *)
let test_connect_refused_closes () =
  let input =
    "CONNECT a:443 HTTP/1.1\r\n\
     Host: a:443\r\n\
     \r\n\
     GET / HTTP/1.1\r\n\
     Host: a\r\n\
     \r\n"
  in
  List.iter
    (fun chunks ->
       let handled = ref [] in
       let output = Buffer.create 64 in
       let conn =
         Server_connection.create (fun reqd ->
           let request = Request_descriptor.request reqd in
           handled := request.target :: !handled;
           Request_descriptor.respond_with_string
             reqd
             (Response.create `Proxy_authentication_required)
             "")
       in
       let feeder = server_feeder output conn in
       List.iter (Feeder.feed feeder) chunks;
       let msg = Printf.sprintf "%d reads" (List.length chunks) in
       Alcotest.(check (list string)) (msg ^ ": handled") [ "a:443" ] !handled;
       Alcotest.(check string)
         (msg ^ ": 407, then close")
         "HTTP/1.1 407 Proxy Authentication Required\r\n\
          content-length: 0\r\n\
          connection: close\r\n\
          \r\n"
         (Buffer.contents output);
       Alcotest.(check bool)
         (msg ^ ": closed")
         true
         (Server_connection.next_read_operation conn = `Close
         && Server_connection.is_closed conn))
    (all_splits input)

(* Decision 0016: a CONNECT request has no body; its framing fields are
   ignored. *)
let test_connect_no_body () =
  List.iter
    (fun field ->
       check_server
         ~expect:
           [ ( Printf.sprintf
                 {|"CONNECT" "a:443" HTTP/1.1 ["Host":"a:443";%s]|}
                 (match String.split_on_char ':' field with
                 | [ name; value ] ->
                   Printf.sprintf "%S:%S" name (String.trim value)
                 | _ -> assert false)
             , "" )
           ]
         ("CONNECT a:443 HTTP/1.1\r\nHost: a:443\r\n" ^ field ^ "\r\n\r\n"))
    [ "Content-Length: 5"
    ; "Content-Length: x"
    ; "Transfer-Encoding: chunked"
    ; "Transfer-Encoding: gzip"
    ]

let test_status_line_without_reason () =
  check_client
    ~expect:[ {|HTTP/1.1 301 "" ["Content-Length":"2"]|}, "ok" ]
    "HTTP/1.1 301\r\nContent-Length: 2\r\n\r\nok";
  check_client
    ~eof:true
    ~expect:[ {|HTTP/1.1 200 "" []|}, "rest" ]
    "HTTP/1.1 200\r\n\r\nrest";
  List.iter
    (fun chunks ->
       let c = run_client chunks in
       Alcotest.(check (list string))
         "CR without LF"
         [ {|Malformed_response unexpected '\r' in status-line|} ]
         c.cerrors)
    (all_splits "HTTP/1.1 200\rOK\r\n\r\n")

let test_empty_transfer_encoding_client () =
  List.iter
    (fun input ->
       List.iter
         (fun chunks ->
            let c = run_client chunks in
            Alcotest.(check (list string))
              (Printf.sprintf "%S" input)
              [ "Malformed_response empty transfer-encoding" ]
              c.cerrors;
            Alcotest.(check (list request_body))
              (Printf.sprintf "%S: no response" input)
              []
              c.responses)
         (all_splits input))
    [ "HTTP/1.1 200 OK\r\nTransfer-Encoding:\r\n\r\nhello"
    ; "HTTP/1.1 200 OK\r\nTransfer-Encoding: ,\r\n\r\nhello"
    ];
  check_client
    ~expect:[ {|HTTP/1.1 200 "OK" ["Transfer-Encoding":", chunked"]|}, "hello" ]
    "HTTP/1.1 200 OK\r\n\
     Transfer-Encoding: , chunked\r\n\
     \r\n\
     5\r\n\
     hello\r\n\
     0\r\n\
     \r\n"

(* Common names are matched exactly and keep their spelling; any other name,
   including a common name with other bytes around it, is scanned. *)
let test_field_names () =
  let names =
    [ "Host"
    ; "host"
    ; "HOST"
    ; "User-Agent"
    ; "user-agent"
    ; "uSER-aGENT"
    ; "TE"
    ; "te"
    ; "Accept"
    ; "Accept-Foo"
    ; "Acceptx"
    ; "X-Accept"
    ; "sec-ch-ua"
    ; "Sec-WebSocket-Extensions"
    ; String.make 40 'a'
    ; "A"
    ]
  in
  List.iter
    (fun name ->
       let input =
         Printf.sprintf "GET / HTTP/1.1\r\nHost: a\r\n%s: v\r\n\r\n" name
       in
       match Ache_private.Parse.Grammar.request input with
       | Ok r ->
         Alcotest.(check (list (pair string string)))
           name
           [ "Host", "a"; name, "v" ]
           (Headers.to_list r.headers)
       | Error e -> Alcotest.failf "%s: %s" name e)
    names;
  List.iter
    (fun line ->
       let input = "GET / HTTP/1.1\r\nHost: a\r\n" ^ line ^ "\r\n\r\n" in
       Alcotest.(check bool)
         line
         true
         (Result.is_error (Ache_private.Parse.Grammar.request input)))
    [ "Host : a"; " Host: a"; "Ho st: a"; "Host\x00: a"; ": a" ]

(* RFC 9110 §5.5: a field value is HTAB, SP to 0x7e and 0x80 to 0xff. Each byte
   at each offset of values long and short enough for every scan path. *)
let test_field_value_bytes () =
  for len = 1 to 40 do
    for at = 0 to len - 1 do
      List.iter
        (fun byte ->
           let value =
             String.init len (fun i -> if i = at then byte else 'v')
           in
           let input =
             "GET / HTTP/1.1\r\nHost: a\r\nX: v" ^ value ^ "v\r\n\r\n"
           in
           let valid = byte = '\t' || (byte >= ' ' && byte <> '\x7f') in
           match Ache_private.Parse.Grammar.request input, valid with
           | Ok r, true ->
             Alcotest.(check (option string))
               (Printf.sprintf "%d %d %C" len at byte)
               (Some ("v" ^ value ^ "v"))
               (Headers.get r.headers "x")
           | Error _, false -> ()
           | Ok _, false | Error _, true ->
             Alcotest.failf "%d %d %C: valid is %b" len at byte valid)
        [ '\x00'; '\t'; '\n'; '\r'; '\x1f'; ' '; '~'; '\x7f'; '\x80'; '\xff' ]
    done
  done

let tests =
  [ "GET at every split", `Quick, test_get
  ; "POST fixed body at every split", `Quick, test_post_fixed
  ; "ready reader borrows body input", `Quick, test_ready_body_input
  ; "response input across framing boundaries", `Quick, test_response_body_input
  ; "body view excludes pipelined input", `Quick, test_body_input_view
  ; "late reader owns body input", `Quick, test_late_body_input
  ; "POST chunked with extensions and trailers", `Quick, test_post_chunked
  ; "pipelined requests at every split", `Quick, test_pipelined
  ; ( "incomplete head after a message is consumed"
    , `Quick
    , test_pipelined_incomplete_head_consumed )
  ; "response with fixed body", `Quick, test_response_fixed
  ; "response with chunked body", `Quick, test_response_chunked
  ; "response with close-delimited body", `Quick, test_response_close_delimited
  ; "head size limit", `Quick, test_head_limit
  ; "header field count limit", `Quick, test_field_count_limit
  ; "head size limit (client)", `Quick, test_head_limit_client
  ; "chunk-size line size limit", `Quick, test_chunk_line_limit
  ; "6 KiB header in 4096-byte reads", `Quick, test_large_header_small_reads
  ; "chunk-size overflow", `Quick, test_chunk_size_overflow
  ; "chunk-size with leading zeros", `Quick, test_chunk_size_leading_zeros
  ; "EOF in each state", `Quick, test_eof_states
  ; "EOF in each state (client)", `Quick, test_eof_client
  ; ( "invalid status code, then valid parses"
    , `Quick
    , test_invalid_status_then_valid )
  ; "interleaved connections", `Quick, test_interleaved_connections
  ; "shutdown with a suspended parse", `Quick, test_shutdown_suspended
  ; "10 KB bodies in many splits", `Quick, test_large_body_every_split
  ; ( "complete and split chunks read the same"
    , `Quick
    , test_complete_and_split_chunks )
  ; "100,000 one-byte chunks in one read", `Quick, test_many_small_chunks
  ; "runs of chunks", `Quick, test_chunk_runs
  ; "chunk overhead budget at every split", `Quick, test_chunk_overhead_budget
  ; ( "chunk overhead budget: 16 KiB, then one byte more"
    , `Quick
    , test_chunk_overhead_boundary )
  ; ( "chunk overhead budget: 100,000 one-byte chunks"
    , `Quick
    , test_chunk_overhead_small_chunks )
  ; "chunk overhead budget (client)", `Quick, test_chunk_overhead_client
  ; "target bytes outside RFC 3986: 400", `Quick, test_target_rfc3986
  ; ( "absolute-form userinfo or empty host: 400"
    , `Quick
    , test_absolute_form_authority )
  ; "Host with an empty host: 400", `Quick, test_host_empty_host
  ; ( "CONNECT refused: closes, next bytes not served"
    , `Quick
    , test_connect_refused_closes )
  ; "CONNECT: framing fields ignored, no body", `Quick, test_connect_no_body
  ; ( "status-line without reason (client)"
    , `Quick
    , test_status_line_without_reason )
  ; ( "empty Transfer-Encoding (client)"
    , `Quick
    , test_empty_transfer_encoding_client )
  ; "pipelined bodies read late", `Quick, test_pipelined_body_read_late
  ; "unread body: backpressure", `Quick, test_unread_body_backpressure
  ; "reader: head at every split and byte", `Quick, test_reader_every_split
  ; ( "reader: method and target cut at every byte"
    , `Quick
    , test_reader_split_head_methods )
  ; ( "reader: limit -1, at, +1 in each stage"
    , `Quick
    , test_reader_limit_per_stage )
  ; ( "reader: bad byte in a split line found when it arrives"
    , `Quick
    , test_reader_bad_byte_when_it_arrives )
  ; ( "bad byte in a split line: 400 at every split"
    , `Quick
    , test_bad_byte_in_split_line )
  ; "reader: force_close with a partial line", `Quick, test_reader_force_close
  ; ( "reader: resume after a split Upgrade head"
    , `Quick
    , test_reader_resume_after_upgrade )
  ; ( "reader: split Upgrade and CONNECT heads with tunnel bytes"
    , `Quick
    , test_reader_switch_protocols_split )
  ; ( "reader: 100 Continue then 200 at every split"
    , `Quick
    , test_reader_continue_then_ok )
  ; ( "reader: pipelined responses at every split"
    , `Quick
    , test_reader_pipelined_responses )
  ; ( "reader: response callbacks change the queue"
    , `Quick
    , test_reader_response_queue_changes )
  ; ( "reader: a callback replaces the queue tail"
    , `Quick
    , test_reader_replaced_tail )
  ; ( "reader: unsolicited, close, Upgrade and CONNECT after a response"
    , `Quick
    , test_reader_terminal_responses )
  ; ( "reader: 8,000 empty lines then a response, one byte per read"
    , `Quick
    , test_reader_many_empty_lines )
  ; ( "empty lines before a request: skipped, counted in the head limit"
    , `Quick
    , test_empty_lines_before_request )
  ; ( "reader: empty trailer split as CR, LF"
    , `Quick
    , test_reader_empty_trailer_split )
  ; "reader: final LF one byte past len", `Quick, test_reader_end_past_len
  ; ( "reader: a raising handler leaves no fields behind"
    , `Quick
    , test_reader_handler_raises )
  ; "field names: common names keep their spelling", `Quick, test_field_names
  ; "field values: each byte at each offset", `Quick, test_field_value_bytes
  ]
