open Ache

let ok = Response.create ~headers:(Headers.of_list [ "content-length", "2" ])
let respond reqd = Request_descriptor.respond_with_string reqd (ok `OK) "ok"
let ok_response = "HTTP/1.1 200 OK\r\ncontent-length: 2\r\n\r\nok"

let error_response =
  "HTTP/1.1 400 Bad Request\r\n\
   content-length: 5\r\n\
   connection: close\r\n\
   \r\n\
   error"

let get = "GET /next HTTP/1.1\r\nhost: a\r\n\r\n"

let read t s =
  let len = String.length s in
  Server_connection.read t (Bigstring.of_string s ~off:0 ~len) ~off:0 ~len

let feed t s =
  Alcotest.(check int) "all bytes taken" (String.length s) (read t s)

let check_read_operation t expected =
  Alcotest.(check bool)
    "read operation"
    true
    (Server_connection.next_read_operation t = expected)

let output t =
  let out = Buffer.create 100 in
  let rec go () =
    match Server_connection.next_write_operation t with
    | `Write iovecs ->
      List.iter
        (fun { Iovec.buffer; off; len } ->
           Buffer.add_string out (Bigstring.substring buffer ~off ~len))
        iovecs;
      Server_connection.report_write_result t (`Ok (Iovec.lengthv iovecs));
      go ()
    | `Yield | `Close _ -> Buffer.contents out
  in
  go ()

let rec read_all ?(on_eof = ignore) body =
  Body.Reader.schedule_read
    body
    ~on_eof
    ~on_error:ignore
    ~on_read:(fun _ ~off:_ ~len:_ -> read_all ~on_eof body)

(* The connection, and the function that answers its late error response. *)
let late_errors handler =
  let start = ref None in
  let t =
    Server_connection.create
      ~error_handler:(fun ?request:_ _ start_response ->
        start := Some start_response)
      handler
  in
  let answer () =
    let body = Option.get !start (Headers.of_list [ "content-length", "5" ]) in
    Body.Writer.write_string body "error";
    Body.Writer.close body
  in
  t, answer

let test_old_body_timeout () =
  let t, answer =
    late_errors (fun reqd ->
      read_all (Request_descriptor.request_body reqd) ~on_eof:(fun () ->
        respond reqd))
  in
  feed t "POST / HTTP/1.1\r\nhost: a\r\ncontent-length: 2\r\n\r\na";
  let expire =
    match Server_connection.read_timeout t with
    | Some (`Body, expire) -> expire
    | Some ((`Idle | `Head | `Close), _) | None ->
      Alcotest.fail "no body timeout"
  in
  feed t "b";
  Alcotest.(check string) "first response" ok_response (output t);
  check_read_operation t `Read;
  ignore (read t "bad\001\r\n\r\n" : int);
  check_read_operation t `Close;
  expire ();
  answer ();
  Alcotest.(check string) "error response" error_response (output t)

let test_rejection_holds_output () =
  let t, answer = late_errors respond in
  feed t get;
  check_read_operation t `Read;
  ignore (read t "bad\001\r\n\r\n" : int);
  check_read_operation t `Close;
  Alcotest.(check bool)
    "a write may call the application"
    true
    (Ache_private.Server_connection.write_calls_back t);
  Alcotest.(check string) "nothing before the answer" "" (output t);
  answer ();
  Alcotest.(check string)
    "both responses"
    (ok_response ^ error_response)
    (output t)

let test_error_response_head_text () =
  let text = ref "" in
  let t =
    Server_connection.create
      ~error_handler:(fun ?request:_ _ start_response ->
        match
          start_response
            (Headers.of_list
               [ "content-length", "1"; "transfer-encoding", "chunked" ])
        with
        | (_ : Body.Writer.t) -> ()
        | exception Invalid_argument message -> text := message)
      ignore
  in
  ignore (read t "bad\001\r\n\r\n" : int);
  check_read_operation t `Close;
  Alcotest.(check string)
    "names the error handler"
    "ache.Server_connection.error_handler: content-length and \
     transfer-encoding are both set"
    !text

let test_server_callback_raises ~head ~body () =
  let requests = ref [] in
  let t =
    Server_connection.create (fun reqd ->
      let { Request.meth; target; _ } = Request_descriptor.request reqd in
      requests := (Method.to_string meth ^ " " ^ target) :: !requests;
      let finish () =
        respond reqd;
        if target = "/first" then raise Exit
      in
      if body = ""
      then finish ()
      else read_all (Request_descriptor.request_body reqd) ~on_eof:finish)
  in
  Alcotest.check_raises "the callback raises" Exit (fun () ->
    ignore
      (read t ("POST /first HTTP/1.1\r\nhost: a\r\n" ^ head ^ "\r\n" ^ body)
       : int));
  Alcotest.(check string) "first response" ok_response (output t);
  check_read_operation t `Read;
  feed t get;
  check_read_operation t `Read;
  Alcotest.(check string) "second response" ok_response (output t);
  Alcotest.(check (list string))
    "requests"
    [ "GET /next"; "POST /first" ]
    !requests

(* A client with two pipelined requests, and the errors that each one gets. *)
let client ~on_response =
  let t =
    Client_connection.create
      ~config:{ Config.default with max_pipelined_requests = 2 }
      ()
  in
  let request target =
    let errors = ref [] in
    let body =
      Client_connection.request
        t
        (Request.create ~headers:(Headers.of_list [ "host", "a" ]) `GET target)
        ~error_handler:(fun error ->
          let name =
            match error with
            | `Exn _ -> "exn"
            | `Malformed_response _ -> "malformed"
            | `Connection_closed -> "closed"
            | `Invalid_response_body_length _ -> "length"
          in
          errors := name :: !errors)
        ~response_handler:(fun _ body -> on_response body)
    in
    Body.Writer.close body;
    errors
  in
  let first = request "/first" in
  let second = request "/second" in
  let rec write () =
    match Client_connection.next_write_operation t with
    | `Write iovecs ->
      Client_connection.report_write_result t (`Ok (Iovec.lengthv iovecs));
      write ()
    | `Yield | `Close _ -> ()
  in
  write ();
  t, first, second

let client_read t s =
  let len = String.length s in
  Client_connection.read t (Bigstring.of_string s ~off:0 ~len) ~off:0 ~len

let client_errors ~on_response input =
  let t, first, second = client ~on_response in
  (match client_read t input with
  | (_ : int) ->
    ignore
      (Client_connection.next_read_operation t : [ `Read | `Yield | `Close ])
  | exception exn -> Client_connection.report_exn t exn);
  !first, !second

let check_client_errors expected actual =
  Alcotest.(check (pair (list string) (list string)))
    "errors of the first and the second request"
    expected
    actual

let test_client_on_eof_raises ~head ~body () =
  check_client_errors
    ([ "exn" ], [ "closed" ])
    (client_errors
       ~on_response:(read_all ~on_eof:(fun () -> raise Exit))
       ("HTTP/1.1 200 OK\r\n" ^ head ^ "\r\n" ^ body))

let test_client_handler_raises () =
  let responses = ref 0 in
  let t, _, _ =
    client ~on_response:(fun _ ->
      incr responses;
      if !responses = 1 then raise Exit)
  in
  let response = "HTTP/1.1 200 OK\r\ncontent-length: 0\r\n\r\n" in
  Alcotest.check_raises "the handler raises" Exit (fun () ->
    ignore (client_read t response : int));
  Alcotest.(check int)
    "second response taken"
    (String.length response)
    (client_read t response);
  Alcotest.(check int) "responses" 2 !responses

let test_client_error_in_closed_body () =
  check_client_errors
    ([ "malformed" ], [ "closed" ])
    (client_errors
       ~on_response:Body.Reader.close
       "HTTP/1.1 200 OK\r\ntransfer-encoding: chunked\r\n\r\nbad\001\r\n")

let test_discard_of_closed_body () =
  let body = ref None in
  let t =
    Server_connection.create (fun reqd ->
      let request_body = Request_descriptor.request_body reqd in
      body := Some request_body;
      Body.Reader.close request_body;
      respond reqd)
  in
  let body () = Option.get !body in
  feed t "POST / HTTP/1.1\r\nhost: a\r\ncontent-length: 4\r\n\r\nab";
  Alcotest.(check string) "response" ok_response (output t);
  check_read_operation t `Read;
  Alcotest.(check bool) "still closed" true (Body.Reader.is_closed (body ()));
  let ended = ref false in
  read_all (body ()) ~on_eof:(fun () -> ended := true);
  Alcotest.(check bool) "a read gets the end at once" true !ended

let test_shutdown_between_chunks () =
  let t = Server_connection.create respond in
  feed
    t
    "POST / HTTP/1.1\r\n\
     host: a\r\n\
     connection: close\r\n\
     transfer-encoding: chunked\r\n\
     \r\n\
     1\r\n\
     a\r\n";
  Server_connection.shutdown t;
  Alcotest.(check bool)
    "lingers inside the body"
    true
    (Server_connection.lingers t);
  feed t "0\r\n\r\n";
  Alcotest.(check bool)
    "the request is complete"
    false
    (Server_connection.lingers t)

let chunked = "transfer-encoding: chunked\r\n", "0\r\n\r\n"
let fixed = "content-length: 1\r\n", "a"
let empty = "content-length: 0\r\n", ""

let tests =
  [ "old body timeout during a rejection", `Quick, test_old_body_timeout
  ; "a rejection holds the output", `Quick, test_rejection_holds_output
  ; "text of a bad error response head", `Quick, test_error_response_head_text
  ; "client response handler raises", `Quick, test_client_handler_raises
  ; "client error in a closed body", `Quick, test_client_error_in_closed_body
  ; "discard of a closed body", `Quick, test_discard_of_closed_body
  ; "shutdown between two chunks", `Quick, test_shutdown_between_chunks
  ]
  @ List.map
      (fun (name, (head, body)) ->
         ( "server callback raises at the end, " ^ name
         , `Quick
         , test_server_callback_raises ~head ~body ))
      [ "chunked", chunked; "fixed", fixed; "empty", empty ]
  @ List.map
      (fun (name, (head, body)) ->
         ( "client on_eof raises, " ^ name
         , `Quick
         , test_client_on_eof_raises ~head ~body ))
      [ "chunked", chunked; "fixed", fixed ]
