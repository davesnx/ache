module E = Tls.Engine
open Pair

let suites =
  [ "TLS 1.3 AES-128-GCM", `TLS_1_3, `AES_128_GCM_SHA256
  ; "TLS 1.3 AES-256-GCM", `TLS_1_3, `AES_256_GCM_SHA384
  ; "TLS 1.3 CHACHA20-POLY1305", `TLS_1_3, `CHACHA20_POLY1305_SHA256
  ; "TLS 1.2 ECDHE-AES-128-GCM", `TLS_1_2, `ECDHE_RSA_WITH_AES_128_GCM_SHA256
  ; "TLS 1.2 ECDHE-AES-256-GCM", `TLS_1_2, `ECDHE_RSA_WITH_AES_256_GCM_SHA384
  ; ( "TLS 1.2 ECDHE-CHACHA20-POLY1305"
    , `TLS_1_2
    , `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 )
  ; "TLS 1.2 ECDHE-AES-128-CBC", `TLS_1_2, `ECDHE_RSA_WITH_AES_128_CBC_SHA
  ; ( "TLS 1.2 ECDHE-AES-256-CBC-SHA384"
    , `TLS_1_2
    , `ECDHE_RSA_WITH_AES_256_CBC_SHA384 )
  ; "TLS 1.1 DHE-AES-256-CBC", `TLS_1_1, `DHE_RSA_WITH_AES_256_CBC_SHA
  ]

(* Random IVs make CBC records of TLS 1.1 and 1.2 differ between two calls. *)
let deterministic = function
  | `ECDHE_RSA_WITH_AES_128_CBC_SHA | `ECDHE_RSA_WITH_AES_256_CBC_SHA384
  | `DHE_RSA_WITH_AES_256_CBC_SHA ->
    false
  | _ -> true

let text n = String.init n (fun i -> Char.chr (i * 7 mod 251))
let sizes = [ 0; 1; 100; 0x4000 - 1; 0x4000; 0x4000 + 1; 40000 ]

let send st data =
  match E.send_application_data st [ data ] with
  | Some x -> x
  | None -> Alcotest.fail "send_application_data refused"

let send_into st data ~off ~len out pos =
  match E.send_application_data_into st data ~off ~len out pos with
  | Some x -> x
  | None -> Alcotest.fail "send_application_data_into refused"

let records wire =
  let rec go off acc =
    if off = String.length wire
    then List.rev acc
    else
      let len = 5 + String.get_uint16_be wire (off + 3) in
      go (off + len) ((off, len) :: acc)
  in
  go 0 []

let handle_record st wire (off, len) plain =
  match E.handle_record st wire ~off ~len plain with
  | Ok (st, eof, `Response resp, `Data n) -> st, eof, resp, n
  | Error (f, _) -> Alcotest.failf "handle_record: %s" (E.string_of_failure f)

let receive st wire =
  let plain = Bytes.create 0x4800 in
  let buf = Buffer.create 16 in
  let st =
    List.fold_left
      (fun st r ->
         let st, _, resp, n = handle_record st wire r plain in
         Alcotest.(check (option string)) "no response" None resp;
         Buffer.add_subbytes buf plain 0 n;
         st)
      st
      (records wire)
  in
  st, Buffer.contents buf

let receive_old st wire =
  let st, _, data = handle st wire in
  st, Option.value data ~default:""

let sends v cipher () =
  let server, client = handshake ~version:(v, v) ~cipher in
  List.fold_left
    (fun (server, client) n ->
       let data = text n in
       let padded = "xyz" ^ data ^ "uvw" in
       let out = Bytes.make (n + 2048) '\000' in
       let server', len = send_into server padded ~off:3 ~len:n out 7 in
       let wire = Bytes.sub_string out 7 len in
       (if deterministic cipher
        then
          let _, expected = send server data in
          Alcotest.(check string)
            (Printf.sprintf "%d bytes: the records of send_application_data" n)
            expected
            wire);
       let _, old = receive_old client wire in
       Alcotest.(check string)
         (Printf.sprintf "%d bytes, handle_tls" n)
         data
         old;
       let client, got = receive client wire in
       Alcotest.(check string)
         (Printf.sprintf "%d bytes, handle_record" n)
         data
         got;
       server', client)
    (server, client)
    sizes
  |> ignore

let room v cipher () =
  let server, _ = handshake ~version:(v, v) ~cipher in
  let data = text 0x4000 in
  let out = Bytes.create (0x4000 + 261) in
  let _, len = send_into server data ~off:0 ~len:0x4000 out 0 in
  Alcotest.(check bool) "fits" true (len <= Bytes.length out);
  match
    E.send_application_data_into
      server
      data
      ~off:0
      ~len:0x4000
      (Bytes.create (len - 1))
      0
  with
  | _ -> Alcotest.fail "one byte short: accepted"
  | exception Invalid_argument _ -> ()

let receives v cipher () =
  let server, client = handshake ~version:(v, v) ~cipher in
  let rec go client server_old server_new = function
    | [] -> ()
    | n :: rest ->
      let data = text n in
      let client, wire = send client data in
      let server_old, old = receive_old server_old wire in
      let server_new, got = receive server_new wire in
      Alcotest.(check string) (Printf.sprintf "%d bytes, old" n) data old;
      Alcotest.(check string) (Printf.sprintf "%d bytes, new" n) data got;
      go client server_old server_new rest
  in
  go client server server sizes

let key_update () =
  let server, client =
    handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
  in
  let client, update =
    match E.key_update ~request:true client with
    | Ok x -> x
    | Error f -> Alcotest.failf "key_update: %s" (E.string_of_failure f)
  in
  let plain = Bytes.create 0x4800 in
  let server, _, resp, n =
    handle_record server update (0, String.length update) plain
  in
  Alcotest.(check int) "no data" 0 n;
  let resp = Option.get resp in
  let client, _, _ = handle client resp in
  let client, wire = send client "after" in
  let server, got = receive server wire in
  Alcotest.(check string) "data after the update" "after" got;
  let server, wire = send server "back" in
  let _, back = receive_old client wire in
  Alcotest.(check string) "response after the update" "back" back;
  ignore server

let close_notify () =
  let server, client =
    handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
  in
  let _, wire = E.send_close_notify client in
  let _, eof, _, n =
    handle_record server wire (0, String.length wire) (Bytes.create 0x4800)
  in
  Alcotest.(check int) "no data" 0 n;
  Alcotest.(check bool) "eof" true (eof = Some `Eof)

let bad_mac () =
  let server, client =
    handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
  in
  let _, wire = send client "secret" in
  let wire = Bytes.of_string wire in
  Bytes.set_uint8 wire 6 (Bytes.get_uint8 wire 6 lxor 1);
  match
    E.handle_record
      server
      (Bytes.to_string wire)
      ~off:0
      ~len:(Bytes.length wire)
      (Bytes.create 0x4800)
  with
  | Error (`Fatal `Bad_mac, `Response alert) ->
    Alcotest.(check bool) "alert sent" true (String.length alert > 0)
  | Error (f, _) ->
    Alcotest.failf "unexpected failure %s" (E.string_of_failure f)
  | Ok _ -> Alcotest.fail "a corrupt record was accepted"

let invalid name f =
  match f () with
  | _ -> Alcotest.failf "%s: accepted" name
  | exception Invalid_argument _ -> ()

let refused () =
  let server, client =
    handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
  in
  let _, wire = send client (text 100) in
  let len = String.length wire in
  let plain = Bytes.create 0x4800 in
  invalid "two records" (fun () ->
    E.handle_record server (wire ^ wire) ~off:0 ~len:(2 * len) plain);
  invalid "part of a record" (fun () ->
    E.handle_record server wire ~off:0 ~len:(len - 1) plain);
  invalid "beyond the string" (fun () ->
    E.handle_record server wire ~off:1 ~len plain);
  invalid "a short buffer" (fun () ->
    E.handle_record server wire ~off:0 ~len (Bytes.create (len - 6)));
  let partial, _, _ = handle server (String.sub wire 0 10) in
  invalid "a buffered fragment" (fun () ->
    E.handle_record partial wire ~off:0 ~len plain);
  invalid "send: bad slice" (fun () ->
    E.send_application_data_into server "abc" ~off:2 ~len:2 plain 0)

let () =
  Mirage_crypto_rng_unix.use_default ();
  let per f =
    List.map
      (fun (label, v, cipher) -> Alcotest.test_case label `Quick (f v cipher))
      suites
  in
  Alcotest.run
    "into"
    [ "send_application_data_into", per sends
    ; "record room", per room
    ; "handle_record", per receives
    ; ( "handle_record, TLS 1.3"
      , [ Alcotest.test_case "key update" `Quick key_update
        ; Alcotest.test_case "close_notify" `Quick close_notify
        ; Alcotest.test_case "bad MAC" `Quick bad_mac
        ; Alcotest.test_case "refused" `Quick refused
        ] )
    ]
