let certs = Ache_test_certs.generate ()
let localhost = Domain_name.(host_exn (of_string_exn "localhost"))

let ok = function
  | Ok reply -> reply
  | Error ((_ : Tls.Engine.failure), (_ : string)) ->
    Alcotest.fail "TLS failure"

let rec deliver ~into ~back data =
  match ok (Tls_session.feed into data) with
  | Some reply -> deliver ~into:back ~back:into reply
  | None -> ()

let connected () =
  let state, hello =
    Tls.Engine.client
      (Tls.Config.peer (Ache_test_certs.client_config certs) localhost)
  in
  let client = Tls_session.create state
  and server =
    Tls_session.create (Tls.Engine.server (Ache_test_certs.server_config certs))
  in
  deliver ~into:server ~back:client hello;
  List.iter
    (fun session ->
       Alcotest.(check bool)
         "handshake complete"
         false
         (Tls.Engine.handshake_in_progress (Tls_session.state session)))
    [ client; server ];
  client, server

let iovec s =
  { Ache.IOVec.buffer = Ache.Bigstring.of_string ~off:0 ~len:(String.length s) s
  ; off = 0
  ; len = String.length s
  }

let records = function
  | `Records (length, data) -> length, data
  | `Closed -> Alcotest.fail "`Closed"
  | `Not_ready -> Alcotest.fail "`Not_ready"

let transfer ~from ~into strings =
  let length, data = records (Tls_session.send from (List.map iovec strings)) in
  Alcotest.(check int)
    "length sent"
    (List.fold_left (fun n s -> n + String.length s) 0 strings)
    length;
  Alcotest.(check (option string))
    "no reply"
    None
    (ok (Tls_session.feed into data))

let read_all ?(close_delimited = false) session ~chunk =
  let buffer = Ache.Bigstring.create chunk in
  let output = Buffer.create 16 in
  let rec loop reads =
    match Tls_session.status session ~close_delimited with
    | `Data ->
      let n = Tls_session.read session buffer ~off:0 ~len:chunk in
      Buffer.add_string output (Ache.Bigstring.substring buffer ~off:0 ~len:n);
      loop (reads + 1)
    | (`Eof | `Truncated | `Need_input) as outcome ->
      Buffer.contents output, reads, outcome
  in
  loop 0

let outcome =
  Alcotest.testable
    (fun fmt outcome ->
       Format.pp_print_string
         fmt
         (match outcome with
         | `Eof -> "`Eof"
         | `Truncated -> "`Truncated"
         | `Need_input -> "`Need_input"))
    ( = )

let test_short_reads () =
  let client, server = connected () in
  transfer ~from:server ~into:client [ "hello" ];
  transfer ~from:server ~into:client [ "world" ];
  let data, reads, ending = read_all client ~chunk:3 in
  Alcotest.(check string) "bytes in order" "helloworld" data;
  Alcotest.(check int) "reads of at most 3 bytes" 4 reads;
  Alcotest.check outcome "then more input is needed" `Need_input ending

let test_record_after_partial_read () =
  let client, server = connected () in
  transfer ~from:server ~into:client [ "hello" ];
  let buffer = Ache.Bigstring.create 2 in
  Alcotest.(check int)
    "partial read"
    2
    (Tls_session.read client buffer ~off:0 ~len:2);
  transfer ~from:server ~into:client [ "world" ];
  let data, _, ending = read_all client ~chunk:16 in
  Alcotest.(check string) "the rest in order" "lloworld" data;
  Alcotest.check outcome "then more input is needed" `Need_input ending

let test_large_write () =
  let client, server = connected () in
  let parts =
    [ String.make 20000 'a'; String.make 5 'b'; String.make 20000 'c' ]
  in
  transfer ~from:server ~into:client parts;
  let data, _, _ = read_all client ~chunk:0x10000 in
  Alcotest.(check string) "bytes" (String.concat "" parts) data

let test_writes_one_after_another () =
  let a_client, a_server = connected ()
  and b_client, b_server = connected ()
  and _, c_server = connected () in
  let text seed n = String.init n (fun i -> Char.chr ((seed + i) mod 251)) in
  let send from strings =
    let length, data =
      records (Tls_session.send from (List.map iovec strings))
    in
    let total = List.fold_left (fun n s -> n + String.length s) 0 strings in
    Alcotest.(check int) "length sent" total length;
    let rec count off n =
      if off = String.length data
      then n
      else count (off + 5 + String.get_uint16_be data (off + 3)) (n + 1)
    in
    Alcotest.(check int)
      "one record for each 16 KiB"
      ((total + 0x3fff) / 0x4000)
      (count 0 0);
    data
  in
  let first =
    [ text 1 0x4000; text 2 1; text 3 0x8000; text 4 0x10000; text 5 7 ]
  and second = [ text 6 0x14000 ]
  and third = [ text 7 3; text 8 0x4000 ] in
  let overwrite () =
    ignore (send c_server [ String.make 0x10000 'X'; "X" ] : string)
  in
  let a1 = send a_server first in
  overwrite ();
  let b = send b_server second in
  overwrite ();
  let a2 = send a_server third in
  overwrite ();
  List.iter
    (fun (into, data) ->
       Alcotest.(check (option string))
         "no reply"
         None
         (ok (Tls_session.feed into data)))
    [ a_client, a1; b_client, b; a_client, a2 ];
  let read session =
    let data, _, _ = read_all session ~chunk:0x10000 in
    data
  in
  Alcotest.(check string)
    "first connection"
    (String.concat "" (first @ third))
    (read a_client);
  Alcotest.(check string)
    "second connection"
    (String.concat "" second)
    (read b_client)

let test_response_byte () =
  let client, server = connected () in
  Alcotest.(check bool) "nothing" false (Tls_session.has_response_byte client);
  transfer ~from:server ~into:client [ "\r\n" ];
  transfer ~from:server ~into:client [ "\n\r" ];
  Alcotest.(check bool) "CR and LF" false (Tls_session.has_response_byte client);
  transfer ~from:server ~into:client [ "H" ];
  Alcotest.(check bool) "H" true (Tls_session.has_response_byte client);
  let buffer = Ache.Bigstring.create 3 in
  ignore (Tls_session.read client buffer ~off:0 ~len:3 : int);
  Alcotest.(check bool)
    "H after a partial read"
    true
    (Tls_session.has_response_byte client);
  let _ = read_all client ~chunk:16 in
  Alcotest.(check bool) "all read" false (Tls_session.has_response_byte client)

let test_close_notify () =
  let client, server = connected () in
  transfer ~from:server ~into:client [ "body" ];
  let data = Option.get (Tls_session.close_notify server) in
  Alcotest.(check (option string))
    "close_notify once"
    None
    (Tls_session.close_notify server);
  Alcotest.(check bool)
    "no write after close_notify"
    true
    (Tls_session.send server [ iovec "x" ] = `Closed);
  ignore (ok (Tls_session.feed client data) : string option);
  Alcotest.(check bool) "ended" true (Tls_session.ended client);
  let body, _, ending = read_all ~close_delimited:true client ~chunk:16 in
  Alcotest.(check string) "bytes before close_notify" "body" body;
  Alcotest.check outcome "end of a close-delimited body" `Eof ending

let test_tcp_eof () =
  let check close_delimited expected =
    let client, server = connected () in
    transfer ~from:server ~into:client [ "body" ];
    Tls_session.set_tcp_eof client;
    Alcotest.(check bool) "ended" true (Tls_session.ended client);
    let body, _, ending = read_all ~close_delimited client ~chunk:16 in
    Alcotest.(check string) "bytes before the end" "body" body;
    Alcotest.check outcome "ending" expected ending
  in
  check true `Truncated;
  check false `Eof

let test_abort () =
  let check ~unread close_delimited expected =
    let client, server = connected () in
    if unread then transfer ~from:server ~into:client [ "body" ];
    Tls_session.abort client;
    Alcotest.(check bool)
      "no write after abort"
      true
      (Tls_session.send client [ iovec "x" ] = `Closed);
    Alcotest.(check (option string))
      "no close_notify after abort"
      None
      (Tls_session.close_notify client);
    Alcotest.(check bool) "ended" true (Tls_session.ended client);
    let body, _, ending = read_all ~close_delimited client ~chunk:16 in
    Alcotest.(check string)
      "bytes before the abort"
      (if unread then "body" else "")
      body;
    Alcotest.check outcome "ending" expected ending
  in
  List.iter
    (fun unread ->
       check ~unread true `Truncated;
       check ~unread false `Eof)
    [ false; true ]

let test_fatal_alert () =
  let client, _ = connected () in
  (match
     Tls_session.feed client ("\x17\x03\x03\x00\x20" ^ String.make 32 '\000')
   with
  | Ok _ -> Alcotest.fail "bad record accepted"
  | Error _ -> ());
  Alcotest.(check bool)
    "no write after a fatal alert"
    true
    (Tls_session.send client [ iovec "x" ] = `Closed);
  Alcotest.(check (option string))
    "no close_notify after a fatal alert"
    None
    (Tls_session.close_notify client)

let test_not_tls () =
  let server =
    Tls_session.create (Tls.Engine.server (Ache_test_certs.server_config certs))
  in
  Alcotest.(check bool)
    "send before the handshake"
    true
    (Tls_session.send server [ iovec "x" ] = `Not_ready);
  match Tls_session.feed server "\xff\x03\x03\x00\x01\x00" with
  | Ok _ -> Alcotest.fail "unknown record accepted"
  | Error _ -> ()

let room = 0x4000 + 261
let text n = String.init n (fun i -> Char.chr (i * 13 mod 251))

let send_all session data =
  let buffer = Ache.Bigstring.create room in
  let wire = Buffer.create 16 in
  let rec go iovecs =
    match Tls_session.send_into session iovecs buffer ~off:0 ~len:room with
    | `Records (length, n) ->
      Buffer.add_string wire (Ache.Bigstring.substring buffer ~off:0 ~len:n);
      let rest = Ache.IOVec.shiftv iovecs length in
      if Ache.IOVec.lengthv rest > 0 then go rest
    | `Closed | `Not_ready -> Alcotest.fail "send_into refused"
  in
  go (List.map iovec data);
  Buffer.contents wire

let wire_records wire =
  let rec go off acc =
    if off = String.length wire
    then List.rev acc
    else
      let len = 5 + String.get_uint16_be wire (off + 3) in
      go (off + len) ((off, len) :: acc)
  in
  go 0 []

let test_send_into_feed_record () =
  let client, server = connected () in
  let data = [ text 100; text 30000; text 20000 ] in
  let wire = send_all server data in
  Alcotest.(check int) "records" 4 (List.length (wire_records wire));
  let output = Buffer.create 16 in
  List.iter
    (fun (off, len) ->
       Alcotest.(check (option string))
         "no reply"
         None
         (ok (Tls_session.feed_record client wire ~off ~len));
       let got, _, _ = read_all client ~chunk:1000 in
       Buffer.add_string output got)
    (wire_records wire);
  Alcotest.(check string)
    "data"
    (String.concat "" data)
    (Buffer.contents output)

let test_feed_while_buffered () =
  let client, server = connected () in
  let first = send_all server [ "first " ]
  and second = send_all server [ "second" ] in
  ignore
    (ok
       (Tls_session.feed_record client first ~off:0 ~len:(String.length first)));
  (match
     Tls_session.feed_record client second ~off:0 ~len:(String.length second)
   with
  | _ -> Alcotest.fail "feed_record over unread data"
  | exception Invalid_argument _ -> ());
  ignore (ok (Tls_session.feed client second));
  Alcotest.(check bool)
    "response byte"
    true
    (Tls_session.has_response_byte client);
  let got, _, _ = read_all client ~chunk:4 in
  Alcotest.(check string) "in order" "first second" got

let test_send_into_refused () =
  let client, server = connected () in
  let buffer = Ache.Bigstring.create room in
  (match
     Tls_session.send_into server [ iovec "x" ] buffer ~off:0 ~len:(room - 1)
   with
  | _ -> Alcotest.fail "a short buffer accepted"
  | exception Invalid_argument _ -> ());
  ignore (Tls_session.close_notify server);
  Alcotest.(check bool)
    "no write after close_notify"
    true
    (Tls_session.send_into server [ iovec "x" ] buffer ~off:0 ~len:room
    = `Closed);
  ignore client;
  let fresh =
    Tls_session.create (Tls.Engine.server (Ache_test_certs.server_config certs))
  in
  Alcotest.(check bool)
    "send before the handshake"
    true
    (Tls_session.send_into fresh [ iovec "x" ] buffer ~off:0 ~len:room
    = `Not_ready)

let test_send_into_empty () =
  let client, server = connected () in
  let buffer = Ache.Bigstring.create room in
  List.iter
    (fun iovecs ->
       Alcotest.(check bool)
         "nothing sent"
         true
         (Tls_session.send_into server iovecs buffer ~off:0 ~len:room
         = `Records (0, 0)))
    [ []; [ iovec "" ] ];
  let wire = send_all server [ "after" ] in
  ignore
    (ok (Tls_session.feed_record client wire ~off:0 ~len:(String.length wire)));
  let got, _, _ = read_all client ~chunk:16 in
  Alcotest.(check string) "the next record decrypts" "after" got

let test_refused_after_failure () =
  let client, server = connected () in
  let good = send_all server [ "good" ] in
  let bad = Bytes.of_string good in
  let last = Bytes.length bad - 1 in
  Bytes.set_uint8 bad last (Bytes.get_uint8 bad last lxor 1);
  let bad = Bytes.to_string bad in
  (match Tls_session.feed_record client bad ~off:0 ~len:(String.length bad) with
  | Ok _ -> Alcotest.fail "a corrupt record was accepted"
  | Error _ -> ());
  (match
     Tls_session.feed_record client good ~off:0 ~len:(String.length good)
   with
  | Ok _ -> Alcotest.fail "feed_record after a failure"
  | Error _ -> ());
  (match Tls_session.feed client good with
  | Ok _ -> Alcotest.fail "feed after a failure"
  | Error _ -> ());
  Alcotest.(check bool) "no data" false (Tls_session.buffered client)

let test_check_server_config () =
  let config zero_rtt =
    match
      Tls.Config.server
        ~certificates:
          (`Single ([ certs.Ache_test_certs.certificate ], certs.key))
        ~zero_rtt
        ()
    with
    | Ok config -> config
    | Error (`Msg m) -> failwith m
  in
  Tls_session.check_server_config ~caller:"test" (config 0l);
  List.iter
    (fun zero_rtt ->
       match
         Tls_session.check_server_config ~caller:"test" (config zero_rtt)
       with
       | () -> Alcotest.failf "zero_rtt = %ld is accepted" zero_rtt
       | exception Invalid_argument _ -> ())
    [ 0x4000l; -1l; Int32.min_int ]

let () =
  Alcotest.run
    "tls_session"
    [ ( "session"
      , [ Alcotest.test_case
            "short reads across records"
            `Quick
            test_short_reads
        ; Alcotest.test_case
            "a record after a partial read"
            `Quick
            test_record_after_partial_read
        ; Alcotest.test_case "a write over 16 KiB" `Quick test_large_write
        ; Alcotest.test_case
            "sent records decrypt after later sends reuse the chunks"
            `Quick
            test_writes_one_after_another
        ; Alcotest.test_case "response bytes" `Quick test_response_byte
        ; Alcotest.test_case "close_notify" `Quick test_close_notify
        ; Alcotest.test_case "end of TCP" `Quick test_tcp_eof
        ; Alcotest.test_case "abort" `Quick test_abort
        ; Alcotest.test_case "fatal alert" `Quick test_fatal_alert
        ; Alcotest.test_case "unknown record type" `Quick test_not_tls
        ; Alcotest.test_case
            "send_into and feed_record"
            `Quick
            test_send_into_feed_record
        ; Alcotest.test_case
            "a record while data is unread"
            `Quick
            test_feed_while_buffered
        ; Alcotest.test_case "send_into refused" `Quick test_send_into_refused
        ; Alcotest.test_case "send_into of 0 bytes" `Quick test_send_into_empty
        ; Alcotest.test_case
            "records refused after a failure"
            `Quick
            test_refused_after_failure
        ; Alcotest.test_case
            "check_server_config refuses a non-zero zero_rtt"
            `Quick
            test_check_server_config
        ] )
    ]
