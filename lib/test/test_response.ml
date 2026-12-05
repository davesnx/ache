open Ache
open Response
open Helpers

let body_length = Alcotest.of_pp Response.Body_length.pp_hum

let check =
  let alco = Alcotest.result (Alcotest.of_pp pp_hum) Alcotest.string in
  fun message ~expect input ->
    let actual = Ache_private.Parse.Grammar.response input in
    Alcotest.check alco message expect actual

let test_parse_valid () =
  check
    "OK response without headers"
    ~expect:(Ok (Response.create `OK))
    "HTTP/1.1 200 OK\r\n\r\n";
  check
    "CRLF right after the status code"
    ~expect:(Ok (Response.create ~reason:"" `Moved_permanently))
    "HTTP/1.1 301\r\n\r\n"

let test_parse_invalid_error () =
  check
    "CR without LF after the status code"
    ~expect:(Error "unexpected '\\r' in status-line")
    "HTTP/1.1 200\rOK\r\n\r\n";
  check
    "OK response without a status message"
    ~expect:(Error "status-code empty")
    "HTTP/1.1 OK\r\n\r\n";
  check
    "OK response without a status message"
    ~expect:(Error "status-code too long: \"999999937377999999999200\"")
    "HTTP/1.1 999999937377999999999200\r\n\r\n"

let test_body_length () =
  let check message request_method response ~expect =
    let actual = Response.body_length response ~request_method in
    Alcotest.check body_length message expect actual
  in
  let res status headers = Response.create status ~headers in
  check "requested HEAD" ~expect:`No_body `HEAD (res `OK Headers.empty);
  check
    "requested HEAD, with content-length"
    ~expect:`No_body
    `HEAD
    (res `OK Headers.(encoding_fixed 10));
  check
    "requested CONNECT"
    ~expect:`Close_delimited
    `CONNECT
    (res `OK Headers.empty);
  check
    "status: informational"
    ~expect:`No_body
    `GET
    (res `Continue Headers.empty);
  check
    "status: no content"
    ~expect:`No_body
    `GET
    (res `No_content Headers.empty);
  check
    "status: not modified"
    ~expect:`No_body
    `GET
    (res `Not_modified Headers.empty);
  check "no header" ~expect:`Close_delimited `GET (res `OK Headers.empty);
  check
    "single fixed"
    ~expect:(`Fixed 10L)
    `GET
    (res `OK Headers.(encoding_fixed 10));
  check
    "negative fixed"
    ~expect:(`Error `Internal_server_error)
    `GET
    (res `OK Headers.(encoding_fixed (-10)));
  check
    "multiple fixed"
    ~expect:(`Error `Internal_server_error)
    `GET
    (res `OK Headers.(encoding_fixed 10 @ encoding_fixed 20));
  check "chunked" ~expect:`Chunked `GET (res `OK Headers.encoding_chunked);
  check
    "chunked multiple times"
    ~expect:`Chunked
    `GET
    (res `OK Headers.(encoding_chunked @ encoding_chunked));
  let encoding_gzip = Headers.of_list [ "transfer-encoding", "gzip" ] in
  check
    "non-chunked transfer-encoding"
    ~expect:`Close_delimited
    `GET
    (res `OK encoding_gzip);
  check
    "chunked after non-chunked"
    ~expect:`Chunked
    `GET
    (res `OK Headers.(encoding_gzip @ encoding_chunked));
  check
    "chunked before non-chunked"
    ~expect:`Close_delimited
    `GET
    (res `OK Headers.(encoding_chunked @ encoding_gzip));
  check
    "chunked case-insensitive"
    ~expect:`Chunked
    `GET
    (res `OK Headers.(of_list [ "transfer-encoding", "CHUNKED" ]))

let test_serialize_rejects_invalid_head () =
  let check_rejected name ~expect response =
    let f = Encoder.create 0x100 in
    Alcotest.check_raises name (Invalid_argument expect) (fun () ->
      Ache_private.Serialize.write_response f response);
    Alcotest.(check int)
      (name ^ ": nothing written")
      0
      (Encoder.pending_bytes f)
  in
  List.iter
    (fun reason ->
       check_rejected
         (Printf.sprintf "reason %S" reason)
         ~expect:(Printf.sprintf "ache: invalid reason phrase %S" reason)
         (Response.create ~reason `OK))
    [ "OK\r\nInjected: 1"
    ; "OK\n"
    ; "OK\r"
    ; "OK\000"
    ; "OK\x0b"
    ; "OK\x7f"
    ; "OK\x01"
    ];
  List.iter
    (fun name ->
       check_rejected
         (Printf.sprintf "field name %S" name)
         ~expect:(Printf.sprintf "ache: invalid field name %S" name)
         (Response.create ~headers:(Headers.of_list [ name, "v" ]) `OK))
    [ "Bad Name"; ""; ":Bad"; "Bad:"; "Bad\x80"; "("; "Long-Name-Ending-In\r" ];
  List.iter
    (fun value ->
       check_rejected
         (Printf.sprintf "field value %S" value)
         ~expect:{|ache: invalid value for field "X-A"|}
         (Response.create ~headers:(Headers.of_list [ "X-A", value ]) `OK))
    [ "a\000b"; "\nab"; "ab\r"; "\001"; "a-long-value-that-ends-in-nul\000" ];
  List.iter
    (fun code ->
       check_rejected
         (Printf.sprintf "status %d" code)
         ~expect:(Printf.sprintf "ache: invalid status code %d" code)
         (Response.create (`Code code)))
    [ -1; 0; 99; 1000; max_int ];
  Alcotest.(check string)
    "valid head is written"
    "HTTP/1.1 200 All good\tthanks\r\nX-A: a, \"b\"\r\n\r\n"
    (response_to_string
       (Response.create
          ~reason:"All good\tthanks"
          ~headers:(Headers.of_list [ "X-A", "a, \"b\"" ])
          `OK))

let test_serialize_field_name_bytes () =
  let tchar = function
    | '0' .. '9'
    | 'a' .. 'z'
    | 'A' .. 'Z'
    | '!' | '#' | '$' | '%' | '&' | '\'' | '*' | '+' | '-' | '.' | '^' | '_'
    | '`' | '|' | '~' ->
      true
    | _ -> false
  in
  let accepted name =
    match
      Ache_private.Serialize.write_response
        (Encoder.create 0x100)
        (Response.create ~headers:(Headers.of_list [ name, "v" ]) `OK)
    with
    | () -> true
    | exception Invalid_argument _ -> false
  in
  List.iter
    (fun template ->
       for i = 0 to String.length template - 1 do
         for b = 0 to 255 do
           let name =
             String.mapi (fun j c -> if j = i then Char.chr b else c) template
           in
           Alcotest.(check bool)
             (Printf.sprintf "field name %S" name)
             (tchar (Char.chr b))
             (accepted name)
         done
       done)
    [ "Ab"; "Content-Type"; "x-0123456789-abcdefghijklmnop-z" ];
  Alcotest.(check bool) "every tchar" true (accepted "!#$%&'*+-.^_`|~09azAZ")

let test_serialize_head_at_any_room () =
  let fields = [ "Content-Length", "12"; "X-Long", String.make 300 'v' ] in
  let fields_text =
    "Content-Length: 12\r\nX-Long: " ^ String.make 300 'v' ^ "\r\n"
  in
  let cases =
    [ ( "1.1"
      , Response.create ~headers:(Headers.of_list fields) `OK
      , "HTTP/1.1 200 OK\r\n" ^ fields_text ^ "\r\n" )
    ; ( "1.0, no fields"
      , Response.create ~version:Version.v1_0 `Not_found
      , "HTTP/1.0 404 Not Found\r\n\r\n" )
    ; ( "2.0, code 599, empty reason"
      , Response.create
          ~version:{ Version.major = 2; minor = 0 }
          ~reason:""
          (`Code 599)
      , "HTTP/2.0 599 \r\n\r\n" )
    ]
  in
  List.iter
    (fun (name, response, expect) ->
       List.iter
         (fun (size, used) ->
            let f = Encoder.create size in
            Encoder.write_string f (String.make used '.');
            Ache_private.Serialize.write_response f response;
            Alcotest.(check string)
              (Printf.sprintf "%s, buffer %d, %d used" name size used)
              (String.make used '.' ^ expect)
              (Encoder.serialize_to_string f))
         [ 1, 0
         ; 16, 0
         ; 0x100, 0
         ; 0x400, 0
         ; 0x400, 0x3f0
         ; 0x1000, 0x10
         ; 0x400, 0x400 - String.length expect
         ; 0x400, 0x401 - String.length expect
         ])
    cases;
  let f = Encoder.create 0x1000 in
  Encoder.close f;
  Alcotest.check_raises
    "closed"
    (Failure "cannot write to closed writer")
    (fun () -> Ache_private.Serialize.write_response f (Response.create `OK))

let test_reserve_rejects_negative_length () =
  let f = Encoder.create 0x100 in
  List.iter
    (fun len ->
       Alcotest.(check int)
         (Printf.sprintf "reserve %d" len)
         (-1)
         (Encoder.reserve f len))
    [ -1; min_int; 0x101 ];
  Alcotest.(check int) "reserve 0x100" 0 (Encoder.reserve f 0x100)

let tests =
  [ "parse valid", `Quick, test_parse_valid
  ; "parse invalid error", `Quick, test_parse_invalid_error
  ; "body length", `Quick, test_body_length
  ; ( "serialize rejects an invalid head"
    , `Quick
    , test_serialize_rejects_invalid_head )
  ; ( "serialize checks each byte of a field name"
    , `Quick
    , test_serialize_field_name_bytes )
  ; ( "serialize writes a head at any buffer room"
    , `Quick
    , test_serialize_head_at_any_room )
  ; ( "reserve gives no space for a negative length"
    , `Quick
    , test_reserve_rejects_negative_length )
  ]
