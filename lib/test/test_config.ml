open Ache

let invalid =
  let d = Config.default in
  [ "read_buffer_size", "positive", { d with read_buffer_size = 0 }
  ; "read_buffer_size", "positive", { d with read_buffer_size = -1 }
  ; "max_header_size", "at least 18", { d with max_header_size = 17 }
  ; "max_header_size", "at least 18", { d with max_header_size = -1 }
  ; "max_header_fields", "positive", { d with max_header_fields = 0 }
  ; "max_pipelined_requests", "positive", { d with max_pipelined_requests = 0 }
  ; ( "max_requests_per_connection"
    , "positive"
    , { d with max_requests_per_connection = Some 0 } )
  ; ( "request_body_buffer_size"
    , "non-negative"
    , { d with request_body_buffer_size = -1 } )
  ; "response_buffer_size", "non-negative", { d with response_buffer_size = -1 }
  ; ( "response_body_buffer_size"
    , "non-negative"
    , { d with response_body_buffer_size = -1 } )
  ; "max_pending_output", "non-negative", { d with max_pending_output = -1 }
  ; "max_discard_body", "non-negative", { d with max_discard_body = -1 }
  ]

let invalid_tests =
  List.concat_map
    (fun (field, bound, config) ->
       let expect caller =
         Invalid_argument
           (Printf.sprintf "ache.%s.create: %s must be %s" caller field bound)
       in
       let name side = Printf.sprintf "%s: invalid %s" side field in
       [ ( name "server"
         , `Quick
         , fun () ->
             Alcotest.check_raises field (expect "Server_connection") (fun () ->
               ignore
                 (Server_connection.create ~config ignore : Server_connection.t))
         )
       ; ( name "client"
         , `Quick
         , fun () ->
             Alcotest.check_raises field (expect "Client_connection") (fun () ->
               ignore
                 (Client_connection.create ~config () : Client_connection.t)) )
       ])
    invalid

let lowest =
  { Config.default with
    read_buffer_size = 1
  ; request_body_buffer_size = 0
  ; response_buffer_size = 0
  ; response_body_buffer_size = 0
  ; max_pending_output = 0
  ; max_discard_body = 0
  ; max_pipelined_requests = 1
  ; max_requests_per_connection = Some 1
  }

let test_lowest_server () =
  let out =
    Testing.serve
      ~config:lowest
      (fun reqd ->
         Body.Reader.close (Request_descriptor.request_body reqd);
         let body =
           Request_descriptor.respond_with_streaming
             reqd
             (Response.create
                ~headers:(Headers.of_list [ "content-length", "5" ])
                `OK)
         in
         Body.Writer.write_string body "hello";
         Body.Writer.close body)
      "POST / HTTP/1.1\r\nHost: x\r\nContent-Length: 3\r\n\r\nabc"
  in
  Alcotest.(check string)
    "response"
    "HTTP/1.1 200 OK\r\ncontent-length: 5\r\nconnection: close\r\n\r\nhello"
    out;
  let out =
    Testing.serve
      ~config:{ Config.default with max_header_size = 18 }
      (fun reqd ->
         Request_descriptor.respond_with_string reqd (Response.create `OK) "")
      "GET / HTTP/1.0\r\n\r\n"
  in
  Alcotest.(check string)
    "max_header_size = 18"
    "HTTP/1.1 200"
    (String.sub out 0 12)

let test_lowest_client () =
  let client = Client_connection.create ~config:lowest () in
  let body =
    Client_connection.request
      client
      (Request.create
         ~headers:(Headers.of_list [ "host", "x"; "content-length", "5" ])
         `POST
         "/")
      ~error_handler:ignore
      ~response_handler:(fun _ _ -> ())
  in
  Body.Writer.write_string body "hello";
  Body.Writer.close body;
  let written = Stdlib.Buffer.create 64 in
  let rec write () =
    match Client_connection.next_write_operation client with
    | `Write iovecs ->
      let s = Helpers.Write_operation.iovecs_to_string iovecs in
      Stdlib.Buffer.add_string written s;
      Client_connection.report_write_result client (`Ok (String.length s));
      write ()
    | `Yield | `Close _ -> ()
  in
  write ();
  Alcotest.(check string)
    "request"
    "POST / HTTP/1.1\r\nhost: x\r\ncontent-length: 5\r\n\r\nhello"
    (Stdlib.Buffer.contents written)

let tests =
  invalid_tests
  @ [ "lowest valid values serve", `Quick, test_lowest_server
    ; "lowest valid values send", `Quick, test_lowest_client
    ]
