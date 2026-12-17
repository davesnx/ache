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
  ; "TLS 1.0 DHE-AES-256-CBC", `TLS_1_0, `DHE_RSA_WITH_AES_256_CBC_SHA
  ; "TLS 1.3 AES-128-CCM", `TLS_1_3, `AES_128_CCM_SHA256
  ; "TLS 1.2 DHE-AES-128-CCM", `TLS_1_2, `DHE_RSA_WITH_AES_128_CCM
  ]

(* CBC records of TLS 1.1 and 1.2 take a random IV: the same generator state
   gives the same IV. *)
let seeded f =
  Mirage_crypto_rng.set_default_generator
    (Mirage_crypto_rng.create ~seed:"138" (module Mirage_crypto_rng.Fortuna));
  f ()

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
       let server', len =
         seeded (fun () -> send_into server padded ~off:3 ~len:n out 7)
       in
       let wire = Bytes.sub_string out 7 len in
       let _, expected = seeded (fun () -> send server data) in
       Alcotest.(check string)
         (Printf.sprintf "%d bytes: the records of send_application_data" n)
         expected
         wire;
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
    E.send_application_data_into server "abc" ~off:2 ~len:2 plain 0);
  invalid "send: [buf] is [out]" (fun () ->
    E.send_application_data_into
      server
      (Bytes.unsafe_to_string plain)
      ~off:0
      ~len:100
      plain
      200)

let secret n = String.make n 'S'
let fresh_plain ?(n = 0x4800) () = Bytes.make n 'z'

let frame ty payload =
  let b = Bytes.create (5 + String.length payload) in
  Bytes.set_uint8 b 0 ty;
  Bytes.set_uint16_be b 1 0x0303;
  Bytes.set_uint16_be b 3 (String.length payload);
  Bytes.blit_string payload 0 b 5 (String.length payload);
  Bytes.unsafe_to_string b

let rejected st wire plain =
  match E.handle_record st wire ~off:0 ~len:(String.length wire) plain with
  | Ok _ -> Alcotest.fail "the record was accepted"
  | Error (f, _) ->
    Alcotest.(check bool)
      "no plaintext in the buffer"
      false
      (Bytes.contains plain 'S');
    f

let bad_tag v cipher () =
  let server, client = handshake ~version:(v, v) ~cipher in
  let _, wire = send client (secret 100) in
  let rs = records wire in
  let last = List.nth rs (List.length rs - 1) in
  let server =
    List.fold_left
      (fun st r ->
         if r = last
         then st
         else
           let st, _, _, _ = handle_record st wire r (fresh_plain ()) in
           st)
      server
      rs
  in
  let off, len = last in
  let bad = Bytes.of_string (String.sub wire off len) in
  let i = Bytes.length bad - 1 in
  Bytes.set_uint8 bad i (Bytes.get_uint8 bad i lxor 1);
  ignore (rejected server (Bytes.to_string bad) (fresh_plain ()) : E.failure)

let oversize () =
  let server, _ =
    handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
  in
  let n = 0x4000 + 0x800 + 1 in
  let wire = frame 23 (String.make n '\000') in
  match rejected server wire (fresh_plain ~n ()) with
  | `Fatal (`Record_overflow _) -> ()
  | f -> Alcotest.failf "unexpected failure %s" (E.string_of_failure f)

let before_handshake () =
  let server =
    E.server
      (ok
         (Tls.Config.server ~certificates:(`Single (Lazy.force certificate)) ()))
  in
  ignore (rejected server (frame 23 (secret 40)) (fresh_plain ()) : E.failure)

let replay () =
  let server, client =
    handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
  in
  let _, wire = send client (secret 30) in
  let server, _, _, n =
    handle_record server wire (0, String.length wire) (fresh_plain ())
  in
  Alcotest.(check int) "first time" 30 n;
  match rejected server wire (fresh_plain ()) with
  | `Fatal `Bad_mac -> ()
  | f -> Alcotest.failf "unexpected failure %s" (E.string_of_failure f)

let inner_types () =
  let sealed inner =
    let server, client =
      handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
    in
    server, frame 23 (E.seal_inner_13 client inner)
  in
  let server, wire = sealed (secret 20 ^ "\x17") in
  let _, _, _, n =
    handle_record server wire (0, String.length wire) (fresh_plain ())
  in
  Alcotest.(check int) "a sealed record decrypts" 20 n;
  List.iter
    (fun (name, inner) ->
       let server, wire = sealed inner in
       match rejected server wire (fresh_plain ()) with
       | `Fatal (`Unexpected _) -> ()
       | f -> Alcotest.failf "%s: %s" name (E.string_of_failure f))
    [ "all zero", String.make 20 '\000'; "unknown", secret 20 ^ "\x63" ]

let sealed_records () =
  let rnd = Random.State.make [| 13 |] in
  List.iter
    (fun (label, v, cipher) ->
       if v = `TLS_1_3
       then
         List.iter
           (fun n ->
              let server, _ = handshake ~version:(v, v) ~cipher in
              let server =
                List.fold_left
                  (fun st () -> fst (send st ""))
                  server
                  (List.init (Random.State.int rnd 5) (fun _ -> ()))
              in
              let data =
                String.init n (fun _ -> Char.chr (Random.State.int rnd 256))
              in
              let off = Random.State.int rnd 8
              and pos = Random.State.int rnd 8 in
              let padded = String.make off 'p' ^ data ^ "tail" in
              let out = Bytes.make (pos + n + 2048) '\000' in
              let _, len = send_into server padded ~off ~len:n out pos in
              let rec expected st off acc =
                let k = Int.min 0x4000 (n - off) in
                let frag = String.sub data off k in
                let acc =
                  frame 23 (E.seal_inner_13 st (frag ^ "\x17")) :: acc
                in
                if off + k < n
                then expected (fst (send st frag)) (off + k) acc
                else String.concat "" (List.rev acc)
              in
              Alcotest.(check string)
                (Printf.sprintf "%s, %d bytes" label n)
                (expected server 0 [])
                (Bytes.sub_string out pos len))
           [ 0; 1; 15; 16; 17; 0x4000 - 1; 0x4000; 0x4000 + 1; 40000 ])
    suites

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
    ; "handle_record, bad tag", per bad_tag
    ; ( "handle_record, TLS 1.3"
      , [ Alcotest.test_case "key update" `Quick key_update
        ; Alcotest.test_case "close_notify" `Quick close_notify
        ; Alcotest.test_case "bad MAC" `Quick bad_mac
        ; Alcotest.test_case "refused" `Quick refused
        ; Alcotest.test_case "record overflow" `Quick oversize
        ; Alcotest.test_case
            "application data before the handshake"
            `Quick
            before_handshake
        ; Alcotest.test_case "replayed record" `Quick replay
        ; Alcotest.test_case "inner content types" `Quick inner_types
        ; Alcotest.test_case "records equal sealed inner" `Quick sealed_records
        ] )
    ]
