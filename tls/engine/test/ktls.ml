module E = Tls.Engine
module K = Tls.Engine.Ktls
open Pair

let ktls_ok = function
  | Ok x -> x
  | Error e -> Alcotest.failf "Ktls.offload: %a" K.pp_error e

let send st data =
  match E.send_application_data st [ data ] with
  | Some x -> x
  | None -> Alcotest.fail "send_application_data refused"

let records wire =
  let rec go off acc =
    if off = String.length wire
    then List.rev acc
    else
      let ty = String.get_uint8 wire off
      and len = String.get_uint16_be wire (off + 3) in
      go (off + 5 + len) ((ty, String.sub wire (off + 5) len) :: acc)
  in
  go 0 []

let frame ty payload =
  let b = Bytes.create (5 + String.length payload) in
  Bytes.set_uint8 b 0 ty;
  Bytes.set_uint16_be b 1 0x0303;
  Bytes.set_uint16_be b 3 (String.length payload);
  Bytes.blit_string payload 0 b 5 (String.length payload);
  Bytes.unsafe_to_string b

let be64 n =
  let b = Bytes.create 8 in
  Bytes.set_int64_be b 0 n;
  Bytes.unsafe_to_string b

let xor a b =
  String.init (String.length a) (fun i ->
    Char.chr (Char.code a.[i] lxor Char.code b.[i]))

let per_record_nonce iv seq =
  xor iv (String.make (String.length iv - 8) '\000' ^ be64 seq)

let tls12_adata seq ty len =
  let b = Bytes.create 13 in
  Bytes.set_int64_be b 0 seq;
  Bytes.set_uint8 b 8 ty;
  Bytes.set_uint16_be b 9 0x0303;
  Bytes.set_uint16_be b 11 len;
  Bytes.unsafe_to_string b

let tls13_adata len =
  let b = Bytes.create 5 in
  Bytes.set_uint8 b 0 23;
  Bytes.set_uint16_be b 1 0x0303;
  Bytes.set_uint16_be b 3 len;
  Bytes.unsafe_to_string b

module type AEAD = sig
  type key

  val authenticate_encrypt :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> string

  val authenticate_decrypt :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> string option
end

type aead = Aead : (module AEAD with type key = 'k) * 'k -> aead

let aead (keys : K.keys) =
  match keys.cipher with
  | AES_128_GCM { key; _ } | AES_256_GCM { key; _ } ->
    let module G = Mirage_crypto.AES.GCM in
    Aead ((module G), G.of_secret key)
  | CHACHA20_POLY1305 { key; _ } ->
    let module C = Mirage_crypto.Chacha20 in
    Aead ((module C), C.of_secret key)

let nonce (keys : K.keys) seq =
  match keys.version, keys.cipher with
  | TLS_1_3, (AES_128_GCM { salt; iv; _ } | AES_256_GCM { salt; iv; _ }) ->
    per_record_nonce (salt ^ iv) seq
  | _, CHACHA20_POLY1305 { iv; _ } -> per_record_nonce iv seq
  | TLS_1_2, (AES_128_GCM { salt; _ } | AES_256_GCM { salt; _ }) ->
    salt ^ be64 seq

let explicit (keys : K.keys) =
  match keys.version, keys.cipher with
  | TLS_1_2, (AES_128_GCM _ | AES_256_GCM _) -> true
  | _ -> false

let open_record (keys : K.keys) seq (ty, payload) =
  let (Aead ((module C), key)) = aead keys in
  match keys.version with
  | TLS_1_3 ->
    assert (ty = 23);
    Option.map
      (fun inner ->
         let rec last i = if inner.[i] = '\000' then last (i - 1) else i in
         let i = last (String.length inner - 1) in
         Char.code inner.[i], String.sub inner 0 i)
      (C.authenticate_decrypt
         ~key
         ~nonce:(nonce keys seq)
         ~adata:(tls13_adata (String.length payload))
         payload)
  | TLS_1_2 ->
    let payload, nonce =
      if explicit keys
      then
        ( String.sub payload 8 (String.length payload - 8)
        , match keys.cipher with
          | AES_128_GCM { salt; _ } | AES_256_GCM { salt; _ } ->
            salt ^ String.sub payload 0 8
          | CHACHA20_POLY1305 _ -> assert false )
      else payload, nonce keys seq
    in
    Option.map
      (fun p -> ty, p)
      (C.authenticate_decrypt
         ~key
         ~nonce
         ~adata:(tls12_adata seq ty (String.length payload - 16))
         payload)

let seal_record (keys : K.keys) seq ty data =
  let (Aead ((module C), key)) = aead keys in
  match keys.version with
  | TLS_1_3 ->
    let inner = data ^ String.make 1 (Char.chr ty) in
    frame
      23
      (C.authenticate_encrypt
         ~key
         ~nonce:(nonce keys seq)
         ~adata:(tls13_adata (String.length inner + 16))
         inner)
  | TLS_1_2 ->
    let ct =
      C.authenticate_encrypt
        ~key
        ~nonce:(nonce keys seq)
        ~adata:(tls12_adata seq ty (String.length data))
        data
    in
    frame ty (if explicit keys then be64 seq ^ ct else ct)

let one_record wire =
  match records wire with
  | [ r ] -> r
  | rs -> Alcotest.failf "expected one record, got %d" (List.length rs)

let opt_string = Alcotest.(option string)

let expect_data st wire expected =
  let st, _, data = handle st wire in
  Alcotest.check opt_string "data" (Some expected) data;
  st

let suites =
  [ "TLS 1.3 AES-128-GCM", `TLS_1_3, `AES_128_GCM_SHA256
  ; "TLS 1.3 AES-256-GCM", `TLS_1_3, `AES_256_GCM_SHA384
  ; "TLS 1.3 CHACHA20-POLY1305", `TLS_1_3, `CHACHA20_POLY1305_SHA256
  ; "TLS 1.2 ECDHE-AES-128-GCM", `TLS_1_2, `ECDHE_RSA_WITH_AES_128_GCM_SHA256
  ; "TLS 1.2 ECDHE-AES-256-GCM", `TLS_1_2, `ECDHE_RSA_WITH_AES_256_GCM_SHA384
  ; ( "TLS 1.2 ECDHE-CHACHA20-POLY1305"
    , `TLS_1_2
    , `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 )
  ]

let established v cipher = handshake ~version:(v, v) ~cipher

(* Records under the application keys before any data: TLS 1.2 sends its
   Finished under them, TLS 1.3 does not. *)
let first_sequence = function `TLS_1_3 -> 0L | _ -> 1L

let check_kind v (keys : K.keys) cipher =
  let version, kind =
    match keys.version, keys.cipher with
    | TLS_1_3, c -> `TLS_1_3, c
    | TLS_1_2, c -> `TLS_1_2, c
  in
  Alcotest.(check bool) "version" true ((version :> Tls.Core.tls_version) = v);
  let expected =
    match cipher with
    | `AES_128_GCM_SHA256 | `ECDHE_RSA_WITH_AES_128_GCM_SHA256 -> `A128
    | `AES_256_GCM_SHA384 | `ECDHE_RSA_WITH_AES_256_GCM_SHA384 -> `A256
    | _ -> `C
  in
  match kind, expected with
  | AES_128_GCM { key; salt; iv }, `A128 ->
    Alcotest.(check (list int))
      "sizes"
      [ 16; 4; 8 ]
      (List.map String.length [ key; salt; iv ])
  | AES_256_GCM { key; salt; iv }, `A256 ->
    Alcotest.(check (list int))
      "sizes"
      [ 32; 4; 8 ]
      (List.map String.length [ key; salt; iv ])
  | CHACHA20_POLY1305 { key; iv }, `C ->
    Alcotest.(check (list int))
      "sizes"
      [ 32; 12 ]
      (List.map String.length [ key; iv ])
  | _ -> Alcotest.fail "wrong cipher"

let roles v cipher role =
  let server, client = established v cipher in
  match role with `Client -> server, client | `Server -> client, server

let rx_test role v cipher () =
  let server, client = roles v cipher role in
  let rec chat server client n =
    if n = 0
    then server, client
    else
      let server, wire = send server (Printf.sprintf "before %d" n) in
      let client = expect_data client wire (Printf.sprintf "before %d" n) in
      chat server client (n - 1)
  in
  let server, client = chat server client 3 in
  let client, keys = ktls_ok (K.offload Rx client) in
  check_kind v keys cipher;
  Alcotest.(check int64)
    "sequence"
    (Int64.add (first_sequence v) 3L)
    keys.sequence;
  (match keys.version, keys.cipher with
  | TLS_1_2, (AES_128_GCM { iv; _ } | AES_256_GCM { iv; _ }) ->
    Alcotest.(check string) "explicit nonce" (be64 keys.sequence) iv
  | _ -> ());
  let server, wire = send server "after 1" in
  let record = one_record wire in
  Alcotest.(check bool)
    "wrong sequence fails"
    true
    (open_record keys (Int64.pred keys.sequence) record = None
    && open_record keys (Int64.succ keys.sequence) record = None);
  let plain = open_record keys keys.sequence record in
  Alcotest.(check (option (pair int string)))
    "decrypted"
    (Some (23, "after 1"))
    plain;
  let client = expect_data client (frame 23 "after 1") "after 1" in
  let _server, wire = send server "after 2" in
  Alcotest.(check (option (pair int string)))
    "next record"
    (Some (23, "after 2"))
    (open_record keys (Int64.succ keys.sequence) (one_record wire));
  ignore client

let tx_test role v cipher () =
  let server, client = roles v cipher role in
  let client, wire = send client "before 1" in
  let server = expect_data server wire "before 1" in
  let client, wire = send client "before 2" in
  let server = expect_data server wire "before 2" in
  let client, keys = ktls_ok (K.offload Tx client) in
  check_kind v keys cipher;
  Alcotest.(check int64)
    "sequence"
    (Int64.add (first_sequence v) 2L)
    keys.sequence;
  let server =
    expect_data server (seal_record keys keys.sequence 23 "after 1") "after 1"
  in
  let server =
    expect_data
      server
      (seal_record keys (Int64.succ keys.sequence) 23 "after 2")
      "after 2"
  in
  let _client, wire = send client "plain" in
  Alcotest.(check string) "plaintext record" (frame 23 "plain") wire;
  let _client, wire = E.send_close_notify client in
  Alcotest.(check string) "plaintext close_notify" (frame 21 "\001\000") wire;
  ignore server

let refused_mid_handshake () =
  let client, _ =
    let authenticator ?ip:_ ~host:_ _ = Ok None in
    E.client (ok (Tls.Config.client ~authenticator ()))
  in
  List.iter
    (fun dir ->
       match K.offload dir client with
       | Error `Handshake_in_progress -> ()
       | _ -> Alcotest.fail "offload during the handshake")
    [ K.Tx; K.Rx ]

let refused_partial_record () =
  let server, client = established `TLS_1_3 `AES_128_GCM_SHA256 in
  let _server, wire = send server "split" in
  let client, _, data = handle client (String.sub wire 0 10) in
  Alcotest.check opt_string "no data yet" None data;
  (match K.offload Rx client with
  | Error `Buffered_input -> ()
  | _ -> Alcotest.fail "offload Rx with a partial record");
  let _ = ktls_ok (K.offload Tx client) in
  let client =
    expect_data client (String.sub wire 10 (String.length wire - 10)) "split"
  in
  let client, keys = ktls_ok (K.offload Rx client) in
  Alcotest.(check int64) "sequence" 1L keys.sequence;
  match K.offload Rx client with
  | Error `Already_offloaded -> ()
  | _ -> Alcotest.fail "offload twice"

let refused_cipher v cipher () =
  let _server, client = established v cipher in
  match K.offload Tx client with
  | Error (`Unsupported_cipher c) ->
    Alcotest.(check bool)
      "cipher"
      true
      (c = (cipher :> Tls.Ciphersuite.ciphersuite))
  | _ -> Alcotest.fail "offload of an unsupported cipher"

let expect_already_offloaded dir st =
  match K.offload dir st with
  | Error `Already_offloaded -> ()
  | _ -> Alcotest.fail "offload must refuse while the kernel has the keys"

let key_update_rx role cipher () =
  let server, client = roles `TLS_1_3 cipher role in
  let client, rx = ktls_ok (K.offload Rx client) in
  let server, wire =
    match E.key_update ~request:false server with
    | Ok x -> x
    | Error f -> Alcotest.failf "key_update: %s" (E.string_of_failure f)
  in
  let ty, msg =
    match open_record rx rx.sequence (one_record wire) with
    | Some r -> r
    | None -> Alcotest.fail "KeyUpdate does not decrypt with the old rx keys"
  in
  let client, response, _ = handle client (frame ty msg) in
  Alcotest.(check (option string)) "no response" None response;
  Alcotest.(check bool) "rx rekey" true (K.rekey_needed Rx client);
  Alcotest.(check bool) "tx unchanged" false (K.rekey_needed Tx client);
  let client, rx' = ktls_ok (K.offload Rx client) in
  Alcotest.(check bool) "rekeyed" false (K.rekey_needed Rx client);
  expect_already_offloaded Rx client;
  Alcotest.(check int64) "rx sequence" 0L rx'.sequence;
  let server, wire = send server "after update" in
  Alcotest.(check (option (pair int string)))
    "new rx keys"
    (Some (23, "after update"))
    (open_record rx' 0L (one_record wire));
  Alcotest.(check bool)
    "old rx keys fail"
    true
    (open_record rx 1L (one_record wire) = None);
  let client, wire = send client "engine tx" in
  ignore (expect_data server wire "engine tx");
  ignore client

let rejects name st wire check =
  match E.handle_tls st wire with
  | Ok _ -> Alcotest.failf "%s accepted" name
  | Error (f, _) ->
    if not (check f) then Alcotest.failf "%s: %s" name (E.string_of_failure f)

let invalid_plaintext () =
  let _server, client = established `TLS_1_3 `AES_128_GCM_SHA256 in
  let client, _ = ktls_ok (K.offload Rx client) in
  rejects "content type 99" client (frame 99 "x") (function
    | `Fatal (`Unexpected (`Content_type 99)) -> true
    | _ -> false);
  rejects
    "2^14 + 1 bytes"
    client
    (frame 23 (String.make ((1 lsl 14) + 1) 'a'))
    (function `Fatal (`Record_overflow n) -> n = (1 lsl 14) + 1 | _ -> false);
  rejects
    "2^14 + 2049 bytes"
    client
    (frame 23 (String.make ((1 lsl 14) + 2049) 'a'))
    (function `Fatal (`Record_overflow _) -> true | _ -> false);
  ignore
    (expect_data
       client
       (frame 23 (String.make (1 lsl 14) 'a'))
       (String.make (1 lsl 14) 'a'))

let cbc_large_write v cipher n () =
  let server, client = handshake ~version:(v, v) ~cipher in
  let data = String.init n (fun i -> Char.chr (i land 0xff)) in
  let client, wire = send client data in
  let server, wire' = send server data in
  ignore (expect_data server wire data);
  ignore (expect_data client wire' data)

let key_update_tx role cipher () =
  let server, client = roles `TLS_1_3 cipher role in
  let client, old_keys = ktls_ok (K.offload Tx client) in
  Alcotest.(check bool) "no rekey yet" false (K.rekey_needed Tx client);
  expect_already_offloaded Tx client;
  let client, wire =
    match E.key_update ~request:false client with
    | Ok x -> x
    | Error f -> Alcotest.failf "key_update: %s" (E.string_of_failure f)
  in
  Alcotest.(check bool) "rekey needed" true (K.rekey_needed Tx client);
  let ty, msg = one_record wire in
  Alcotest.(check int) "handshake record" 22 ty;
  Alcotest.(check string) "KeyUpdate" "\024\000\000\001\000" msg;
  let server, _, _ =
    handle server (seal_record old_keys old_keys.sequence ty msg)
  in
  let client, new_keys = ktls_ok (K.offload Tx client) in
  Alcotest.(check bool) "rekeyed" false (K.rekey_needed Tx client);
  expect_already_offloaded Tx client;
  Alcotest.(check int64) "sequence" 0L new_keys.sequence;
  Alcotest.(check bool)
    "new keys"
    false
    (K.crypto_info old_keys = K.crypto_info new_keys);
  let _server =
    expect_data server (seal_record new_keys 0L 23 "rekeyed") "rekeyed"
  in
  ignore client

let key_update_rx_requested role cipher () =
  let server, client = roles `TLS_1_3 cipher role in
  let client, rx = ktls_ok (K.offload Rx client) in
  let client, tx = ktls_ok (K.offload Tx client) in
  let server, wire =
    match E.key_update ~request:true server with
    | Ok x -> x
    | Error f -> Alcotest.failf "key_update: %s" (E.string_of_failure f)
  in
  let ty, msg =
    match open_record rx rx.sequence (one_record wire) with
    | Some r -> r
    | None -> Alcotest.fail "KeyUpdate does not decrypt with the old rx keys"
  in
  Alcotest.(check int) "handshake record" 22 ty;
  let client, response, _ = handle client (frame ty msg) in
  Alcotest.(check bool) "rx rekey" true (K.rekey_needed Rx client);
  Alcotest.(check bool) "tx rekey" true (K.rekey_needed Tx client);
  let response =
    match response with
    | Some r -> one_record r
    | None -> Alcotest.fail "no KeyUpdate response"
  in
  Alcotest.(check (pair int string))
    "plaintext KeyUpdate response"
    (22, "\024\000\000\001\000")
    response;
  let client, rx' = ktls_ok (K.offload Rx client) in
  Alcotest.(check int64) "rx sequence" 0L rx'.sequence;
  let server, wire = send server "after update" in
  Alcotest.(check (option (pair int string)))
    "new rx keys"
    (Some (23, "after update"))
    (open_record rx' 0L (one_record wire));
  let server, _, _ =
    handle server (seal_record tx tx.sequence (fst response) (snd response))
  in
  let _client, tx' = ktls_ok (K.offload Tx client) in
  Alcotest.(check int64) "tx sequence" 0L tx'.sequence;
  ignore
    (expect_data server (seal_record tx' 0L 23 "client after") "client after")

let crypto_info_layout () =
  let _server, client = established `TLS_1_3 `AES_128_GCM_SHA256 in
  let _, keys = ktls_ok (K.offload Tx client) in
  let info = K.crypto_info keys in
  Alcotest.(check int)
    "size of tls12_crypto_info_aes_gcm_128"
    40
    (String.length info);
  Alcotest.(check int) "version" 0x0304 (String.get_uint16_ne info 0);
  Alcotest.(check int) "cipher_type" 51 (String.get_uint16_ne info 2);
  (match keys.cipher with
  | AES_128_GCM { key; salt; iv } ->
    Alcotest.(check string) "iv" iv (String.sub info 4 8);
    Alcotest.(check string) "key" key (String.sub info 12 16);
    Alcotest.(check string) "salt" salt (String.sub info 28 4)
  | _ -> Alcotest.fail "cipher");
  Alcotest.(check string) "rec_seq" (be64 keys.sequence) (String.sub info 32 8);
  let _server, client =
    established `TLS_1_2 `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256
  in
  let _, keys = ktls_ok (K.offload Rx client) in
  let info = K.crypto_info keys in
  Alcotest.(check int)
    "size of tls12_crypto_info_chacha20_poly1305"
    56
    (String.length info);
  Alcotest.(check int) "version" 0x0303 (String.get_uint16_ne info 0);
  Alcotest.(check int) "cipher_type" 54 (String.get_uint16_ne info 2);
  Alcotest.(check string) "rec_seq" (be64 1L) (String.sub info 48 8);
  let _server, client = established `TLS_1_3 `AES_256_GCM_SHA384 in
  let _, keys = ktls_ok (K.offload Rx client) in
  let info = K.crypto_info keys in
  Alcotest.(check int)
    "size of tls12_crypto_info_aes_gcm_256"
    56
    (String.length info);
  Alcotest.(check int) "cipher_type" 52 (String.get_uint16_ne info 2)

let () =
  Mirage_crypto_rng_unix.use_default ();
  let per_suite name f =
    ( name
    , List.concat_map
        (fun (role, who) ->
           List.map
             (fun (label, v, cipher) ->
                Alcotest.test_case
                  (who ^ ", " ^ label)
                  `Quick
                  (f role v (cipher :> Tls.Ciphersuite.ciphersuite)))
             suites)
        [ `Client, "client"; `Server, "server" ] )
  in
  let tls13 =
    [ `AES_128_GCM_SHA256; `AES_256_GCM_SHA384; `CHACHA20_POLY1305_SHA256 ]
  in
  let per13 f =
    List.concat_map
      (fun (role, who) ->
         List.map
           (fun c ->
              let c = (c :> Tls.Ciphersuite.ciphersuite) in
              Alcotest.test_case
                (Fmt.str "%s, %a" who Tls.Ciphersuite.pp_ciphersuite c)
                `Quick
                (f role c))
           tls13)
      [ `Client, "client"; `Server, "server" ]
  in
  Alcotest.run
    "ktls"
    [ per_suite "rx keys decrypt the peer's records" rx_test
    ; per_suite "tx keys encrypt records the peer reads" tx_test
    ; ( "CBC writes over 16384 bytes"
      , List.concat_map
          (fun (label, v, cipher) ->
             List.map
               (fun n ->
                  Alcotest.test_case
                    (Printf.sprintf "%s, %d bytes" label n)
                    `Quick
                    (cbc_large_write v cipher n))
               [ 16385; 40000 ])
          [ ( "TLS 1.2 ECDHE-AES-128-CBC"
            , `TLS_1_2
            , `ECDHE_RSA_WITH_AES_128_CBC_SHA )
          ; "TLS 1.1 DHE-AES-256-CBC", `TLS_1_1, `DHE_RSA_WITH_AES_256_CBC_SHA
          ] )
    ; ( "refused"
      , [ Alcotest.test_case "mid-handshake" `Quick refused_mid_handshake
        ; Alcotest.test_case "invalid TLSPlaintext" `Quick invalid_plaintext
        ; Alcotest.test_case
            "partial record buffered"
            `Quick
            refused_partial_record
        ; Alcotest.test_case
            "TLS 1.2 CBC"
            `Quick
            (refused_cipher `TLS_1_2 `ECDHE_RSA_WITH_AES_128_CBC_SHA)
        ; Alcotest.test_case
            "TLS 1.3 CCM"
            `Quick
            (refused_cipher `TLS_1_3 `AES_128_CCM_SHA256)
        ] )
    ; "KeyUpdate sent", per13 key_update_tx
    ; "KeyUpdate received", per13 key_update_rx
    ; "KeyUpdate received, update requested", per13 key_update_rx_requested
    ; "crypto_info", [ Alcotest.test_case "layout" `Quick crypto_info_layout ]
    ]
