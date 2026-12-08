open Ache

type cause =
  | Bytes of string
  | Head_timeout
  | Report_exn

let next_request = "GET /next HTTP/1.1\r\nhost: a\r\n\r\n"

let next_request_in_parts =
  let half = String.length next_request / 2 in
  [ String.sub next_request 0 half
  ; String.sub next_request half (String.length next_request - half)
  ]

let read t s =
  let len = String.length s in
  Server_connection.read t (Bigstring.of_string s ~off:0 ~len) ~off:0 ~len

let rec write t out =
  match Server_connection.next_write_operation t with
  | `Write iovecs ->
    List.iter
      (fun { Iovec.buffer; off; len } ->
         Buffer.add_string out (Bigstring.substring buffer ~off ~len))
      iovecs;
    Server_connection.report_write_result t (`Ok (Iovec.lengthv iovecs));
    write t out
  | (`Yield | `Close _) as operation -> operation

let check_reader_closed t =
  Alcotest.(check bool)
    "reader closed"
    true
    (Server_connection.next_read_operation t = `Close)

let rejects ~cause ~status ~same_read ~late parts () =
  let errors = ref 0 in
  let answer = ref ignore in
  let error_handler ?request:_ _ start_response =
    incr errors;
    let respond () =
      let body = start_response (Headers.of_list [ "content-length", "5" ]) in
      Body.Writer.write_string body "error";
      Body.Writer.close body
    in
    if late then answer := respond else respond ()
  in
  let t =
    Server_connection.create ~error_handler (fun _ ->
      Alcotest.fail "a request was handled after the rejection")
  in
  let parts =
    match cause, parts with
    | Bytes bad, first :: rest when same_read ->
      ignore (read t (bad ^ first) : int);
      rest
    | Bytes bad, _ ->
      ignore (read t bad : int);
      parts
    | Head_timeout, _ ->
      ignore (read t "GET /" : int);
      (match Server_connection.read_timeout t with
      | Some (`Head, expire) -> expire ()
      | Some ((`Idle | `Body | `Close), _) | None ->
        Alcotest.fail "no head timeout");
      parts
    | Report_exn, _ ->
      Server_connection.report_exn t Exit;
      parts
  in
  check_reader_closed t;
  List.iter
    (fun part ->
       let consumed = read t part in
       match cause with
       | Bytes _ | Report_exn ->
         Alcotest.(check int) "nothing taken after the rejection" 0 consumed
       | Head_timeout -> ())
    parts;
  check_reader_closed t;
  let out = Buffer.create 100 in
  if late
  then (
    Alcotest.(check bool) "waits for the answer" true (write t out = `Yield);
    Alcotest.(check string) "nothing written yet" "" (Buffer.contents out));
  !answer ();
  (match write t out with
  | `Close _ -> ()
  | `Yield -> Alcotest.fail "the writer waits after the error response");
  Alcotest.(check string)
    "only the error response"
    ("HTTP/1.1 "
    ^ status
    ^ "\r\ncontent-length: 5\r\nconnection: close\r\n\r\nerror")
    (Buffer.contents out);
  check_reader_closed t;
  Alcotest.(check int) "error handler calls" 1 !errors;
  Alcotest.(check bool) "closed" true (Server_connection.is_closed t)

let causes =
  [ ( "bad field line"
    , Bytes "GET / HTTP/1.1\r\nbad line\r\n\r\n"
    , "400 Bad Request" )
  ; "missing Host", Bytes "GET / HTTP/1.1\r\n\r\n", "400 Bad Request"
  ; "head timeout", Head_timeout, "408 Request Timeout"
  ; "report_exn", Report_exn, "500 Internal Server Error"
  ]

let tests =
  List.concat_map
    (fun (cause_name, cause, status) ->
       let reads =
         match cause with
         | Bytes _ -> [ "same read", true; "later read", false ]
         | Head_timeout | Report_exn -> [ "later read", false ]
       in
       List.concat_map
         (fun (read_name, same_read) ->
            List.concat_map
              (fun (parts_name, parts) ->
                 List.map
                   (fun (answer_name, late) ->
                      ( String.concat
                          ", "
                          [ cause_name; read_name; parts_name; answer_name ]
                      , `Quick
                      , rejects ~cause ~status ~same_read ~late parts ))
                   [ "answer now", false; "answer late", true ])
              [ "whole", [ next_request ]; "in parts", next_request_in_parts ])
         reads)
    causes
