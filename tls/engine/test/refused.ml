open Ache_tls_engine
open Pair

let v12 = `TLS_1_2, `TLS_1_2
let v12_13 = `TLS_1_2, `TLS_1_3
let protocol_version = 70
let handshake_failure = 40
let bad_record_mac = 20
let bad_certificate = 42
let illegal_parameter = 47
let decode_error = 50
let decrypt_error = 51
let missing_extension = 109
let inappropriate_fallback = 86
let unexpected_message = 10

let record ty payload =
  let b = Bytes.of_string ("\000\003\003\000\000" ^ payload) in
  Bytes.set_uint8 b 0 ty;
  Bytes.set_uint16_be b 3 (String.length payload);
  Bytes.unsafe_to_string b

let rec records s =
  if String.equal s ""
  then []
  else
    let n = 5 + String.get_uint16_be s 3 in
    String.sub s 0 n :: records (String.sub s n (String.length s - n))

let message m = record 22 (Writer.assemble_handshake m)

let replace ~by part s =
  let n = String.length part in
  assert (String.length by = n);
  let at =
    List.filter
      (fun i -> String.equal (String.sub s i n) part)
      (List.init (String.length s - n + 1) Fun.id)
  in
  match at with
  | [ i ] ->
    String.sub s 0 i ^ by ^ String.sub s (i + n) (String.length s - i - n)
  | _ -> Alcotest.failf "%d places to replace" (List.length at)

let alert code st input =
  match E.handle_tls st input with
  | Ok _ -> Alcotest.fail "accepted"
  | Error (_, `Response response) ->
    Alcotest.(check string)
      "alert"
      (Ohex.encode (record 21 (Printf.sprintf "\002%c" (Char.chr code))))
      (Ohex.encode response)

let response st input =
  match handle st input with
  | st, Some response, _ -> st, response
  | _, None, _ -> Alcotest.fail "no response"

let server ?ciphers ?groups version =
  E.server
    (ok
       (Tls.Config.server
          ?ciphers
          ?groups
          ~version
          ~certificates:(`Single (Lazy.force certificate))
          ()))

let client version =
  fst (E.client (ok (Tls.Config.client ~version ~authenticator ())))

let random = String.make 32 'r'
let x25519_share = "\009" ^ String.make 31 '\000'
let signatures = `SignatureAlgorithms [ `RSA_PSS_RSAENC_SHA256 ]
let groups = `SupportedGroups [ `X25519 ]
let share = `KeyShare [ `X25519, x25519_share ]
let versions = `SupportedVersions [ `TLS_1_3 ]

let hello
      ?(client_version = `TLS_1_2)
      ?(ciphersuites =
        [ `ECDHE_RSA_WITH_AES_128_GCM_SHA256; `EMPTY_RENEGOTIATION_INFO_SCSV ])
      extensions
  =
  message
    (Core.ClientHello
       { client_version
       ; client_random = random
       ; sessionid = None
       ; ciphersuites
       ; extensions
       })

let hello12 = hello [ signatures; groups ]

let hello13 ?(more = []) share =
  hello
    ~ciphersuites:[ `AES_128_GCM_SHA256 ]
    ([ signatures; groups; share; versions ] @ more)

let server_hello
      ?(version = `TLS_1_2)
      ?(suite = `ECDHE_RSA_WITH_AES_128_GCM_SHA256)
      ?(server_random = random)
      extensions
  =
  message
    (Core.ServerHello
       { server_version = version
       ; server_random
       ; sessionid = None
       ; ciphersuite = suite
       ; extensions
       })

let server_hello13 ?(suite = `AES_128_GCM_SHA256) share =
  server_hello ~version:`TLS_1_3 ~suite [ `KeyShare (`X25519, share) ]

let case name f = Alcotest.test_case name `Quick f

let accepted name st input =
  case name (fun () -> ignore (response (st ()) input))

let removed_in_server =
  let refused name code input =
    case name (fun () -> alert code (server v12_13) input)
  in
  let suite name id =
    refused
      name
      handshake_failure
      (replace "\xc0\x2f\x00\xff" ~by:(id ^ "\x00\xff") hello12)
  in
  [ accepted
      "the TLS 1.2 hello of these tests"
      (fun () -> server v12_13)
      hello12
  ; accepted
      "the TLS 1.3 hello of these tests"
      (fun () -> server v12_13)
      (hello13 share)
  ; refused
      "TLS 1.1"
      protocol_version
      (hello ~client_version:(`Unsupported 2) [ signatures; groups ])
  ; refused
      "TLS 1.0"
      protocol_version
      (hello ~client_version:(`Unsupported 1) [])
  ; refused
      "TLS 1.1 and 1.0 in supported_versions"
      protocol_version
      (hello
         [ signatures
         ; groups
         ; `SupportedVersions [ `Unsupported 2; `Unsupported 1 ]
         ])
  ; suite "ECDHE-RSA AES-128-CBC-SHA" "\xc0\x13"
  ; suite "ECDHE-RSA AES-256-CBC-SHA384" "\xc0\x28"
  ; suite "ECDHE-RSA 3DES" "\xc0\x12"
  ; suite "DHE-RSA AES-128-GCM" "\x00\x9e"
  ; suite "DHE-RSA AES-128-CCM" "\xc0\x9e"
  ; suite "static RSA AES-128-GCM" "\x00\x9c"
  ; refused
      "TLS 1.3 AES-128-CCM"
      handshake_failure
      (replace "\x00\x02\x13\x01" ~by:"\x00\x02\x13\x04" (hello13 share))
  ; refused
      "only an FFDHE group"
      handshake_failure
      (replace
         "\x00\x0a\x00\x04\x00\x02\x00\x1d"
         ~by:"\x00\x0a\x00\x04\x00\x02\x01\x00"
         hello12)
  ; refused
      "only SHA-1 signatures"
      handshake_failure
      (replace
         "\x00\x0d\x00\x04\x00\x02\x08\x04"
         ~by:"\x00\x0d\x00\x04\x00\x02\x02\x01"
         hello12)
  ; refused
      "no signature_algorithms, TLS 1.2"
      handshake_failure
      (hello [ groups ])
  ; refused
      "no signature_algorithms, TLS 1.3"
      missing_extension
      (hello ~ciphersuites:[ `AES_128_GCM_SHA256 ] [ groups; share; versions ])
  ; refused
      "no supported_groups, TLS 1.2"
      handshake_failure
      (hello [ signatures ])
  ]

let removed_in_client =
  let refused ?(version = v12_13) name code input =
    case name (fun () -> alert code (client version) input)
  in
  let hello12 = server_hello []
  and hello13 = server_hello13 x25519_share in
  let version by = replace "\x02\x00\x00\x26\x03\x03" ~by hello12
  and suite by = replace "\xc0\x2f" ~by hello12 in
  [ case "the ServerHello of these tests" (fun () ->
      ignore (handle (client v12) hello12);
      ignore (handle (client v12_13) hello13))
  ; refused "TLS 1.1" protocol_version (version "\x02\x00\x00\x26\x03\x02")
  ; refused "TLS 1.0" protocol_version (version "\x02\x00\x00\x26\x03\x01")
  ; refused
      "TLS 1.3 in legacy_version"
      protocol_version
      (version "\x02\x00\x00\x26\x03\x04")
  ; refused
      "TLS 1.3 in legacy_version and in supported_versions"
      protocol_version
      (replace ("\x03\x03" ^ random) ~by:("\x03\x04" ^ random) hello13)
  ; refused
      "TLS 1.1 with a removed suite"
      protocol_version
      (replace "\xc0\x2f" ~by:"\xc0\x13" (version "\x02\x00\x00\x26\x03\x02"))
  ; refused
      "TLS 1.1 in supported_versions"
      illegal_parameter
      (replace
         "\x00\x2b\x00\x02\x03\x04"
         ~by:"\x00\x2b\x00\x02\x03\x02"
         hello13)
  ; refused
      ~version:v12
      "ECDHE-RSA AES-128-CBC-SHA"
      illegal_parameter
      (suite "\xc0\x13")
  ; refused
      ~version:v12
      "DHE-RSA AES-128-GCM"
      illegal_parameter
      (suite "\x00\x9e")
  ; refused
      ~version:v12
      "static RSA AES-128-GCM"
      illegal_parameter
      (suite "\x00\x9c")
  ; refused
      "a TLS 1.3 suite in TLS 1.2"
      illegal_parameter
      (server_hello ~suite:`AES_128_GCM_SHA256 [])
  ; refused
      "TLS 1.3 AES-128-CCM"
      illegal_parameter
      (replace "\x13\x01\x00" ~by:"\x13\x04\x00" hello13)
  ]

let sentinel12 = "DOWNGRD\001"
let sentinel11 = "DOWNGRD\000"

let server_random response =
  let body = String.sub response 5 (String.get_uint16_be response 3) in
  match
    Option.map
      Reader.parse_handshake
      (fst (Reader.parse_handshake_frame body 0))
  with
  | Some (Ok (Core.ServerHello sh)) -> sh.server_random
  | _ -> Alcotest.fail "no ServerHello"

let downgrade =
  let sent version expected () =
    let _, r = response (server version) hello12 in
    Alcotest.(check bool)
      "sentinel"
      expected
      (String.ends_with ~suffix:sentinel12 (server_random r))
  and received sentinel =
    server_hello ~server_random:(String.make 24 'r' ^ sentinel) []
  and fallback =
    hello
      ~ciphersuites:
        [ `ECDHE_RSA_WITH_AES_128_GCM_SHA256
        ; `EMPTY_RENEGOTIATION_INFO_SCSV
        ; `FALLBACK_SCSV
        ]
      [ signatures; groups ]
  in
  [ case "a TLS 1.3 server marks TLS 1.2" (sent v12_13 true)
  ; case "a TLS 1.2 server does not" (sent v12 false)
  ; case "a TLS 1.3 client refuses the TLS 1.2 mark" (fun () ->
      alert illegal_parameter (client v12_13) (received sentinel12))
  ; case "a TLS 1.3 client refuses the TLS 1.1 mark" (fun () ->
      alert illegal_parameter (client v12_13) (received sentinel11))
  ; case "a TLS 1.3 client accepts TLS 1.2 without a mark" (fun () ->
      ignore (handle (client v12_13) (server_hello [])))
  ; case "TLS_FALLBACK_SCSV below the server's maximum" (fun () ->
      alert inappropriate_fallback (server v12_13) fallback)
  ; accepted
      "TLS_FALLBACK_SCSV at the server's maximum"
      (fun () -> server v12)
      fallback
  ]

let renegotiation_refused from towards message =
  let first = towards in
  let _, record = Option.get (E.send_application_data from [ "x" ]) in
  let request =
    E.rewrite_next
      towards
      (fun _ -> Packet.HANDSHAKE, Writer.assemble_handshake message)
      record
  in
  let towards, warning = response towards request in
  let sent = ref None in
  let (_ : string) =
    E.rewrite_next
      from
      (fun content ->
         sent := Some content;
         content)
      warning
  in
  Alcotest.(check bool)
    "a no_renegotiation warning"
    true
    (!sent = Some (Packet.ALERT, "\001\100"));
  Alcotest.(check bool)
    "the connection stays up"
    false
    (E.handshake_in_progress towards);
  let next = fst (Option.get (E.send_application_data from [ "x" ])) in
  let silent name towards request =
    match handle towards request with
    | _, None, None -> ()
    | _ -> Alcotest.fail name
  in
  let again =
    E.rewrite_next
      towards
      (fun _ -> Packet.HANDSHAKE, Writer.assemble_handshake message)
      (snd (Option.get (E.send_application_data next [ "x" ])))
  in
  silent "an answer to the second request" towards again;
  silent
    "an answer after close_notify"
    (fst (E.send_close_notify first))
    request

let established12 () =
  handshake ~version:v12 ~cipher:`ECDHE_RSA_WITH_AES_128_GCM_SHA256

let renegotiation =
  let suites = [ `ECDHE_RSA_WITH_AES_128_GCM_SHA256 ] in
  let info = `SecureRenegotiation "" in
  [ case "server: neither the extension nor the SCSV" (fun () ->
      alert
        handshake_failure
        (server v12)
        (hello ~ciphersuites:suites [ signatures; groups ]))
  ; case "server: a value in the first handshake" (fun () ->
      alert
        handshake_failure
        (server v12)
        (hello [ signatures; groups; `SecureRenegotiation "x" ]))
  ; accepted
      "server: an empty extension"
      (fun () -> server v12)
      (hello ~ciphersuites:suites [ signatures; groups; info ])
  ; case "client: a value in the first handshake" (fun () ->
      alert
        handshake_failure
        (client v12)
        (server_hello [ `SecureRenegotiation "x" ]))
  ; case "the server refuses a second ClientHello" (fun () ->
      let server, client = established12 () in
      renegotiation_refused
        client
        server
        (Core.ClientHello
           { client_version = `TLS_1_2
           ; client_random = random
           ; sessionid = None
           ; ciphersuites = (suites :> Ciphersuite.offered list)
           ; extensions = [ signatures; groups; info ]
           }))
  ; case "the client refuses a HelloRequest" (fun () ->
      let server, client = established12 () in
      renegotiation_refused server client Core.HelloRequest)
  ; case "nothing is sent after close_notify" (fun () ->
      let server, client =
        handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
      in
      let closed = fst (E.send_close_notify server) in
      let _, update = Result.get_ok (E.key_update ~request:true client) in
      ignore (response server update);
      (match handle closed update with
      | _, None, None -> ()
      | _ -> Alcotest.fail "an answer to KeyUpdate");
      match E.handle_tls closed (record 23 (String.make 40 'x')) with
      | Error (`Fatal `Bad_mac, `Response r) ->
        Alcotest.(check string) "alert" "" r
      | Error (f, _) -> Alcotest.fail (E.string_of_failure f)
      | Ok _ -> Alcotest.fail "accepted")
  ; case "a ClientHello after a TLS 1.3 handshake" (fun () ->
      let server, client =
        handshake ~version:(`TLS_1_3, `TLS_1_3) ~cipher:`AES_128_GCM_SHA256
      in
      let body = String.sub hello12 5 (String.length hello12 - 5) in
      match
        E.handle_tls server (record 23 (E.seal_inner_13 client (body ^ "\022")))
      with
      | Error (`Fatal (`Unexpected _ as f), _) ->
        Alcotest.(check int)
          "alert"
          unexpected_message
          (Packet.alert_type_to_int (snd (E.alert_of_failure (`Fatal f))))
      | Error (f, _) -> Alcotest.fail (E.string_of_failure f)
      | Ok _ -> Alcotest.fail "accepted")
  ]

(* A TLS 1.3 client that offers early data: [E.client] does not. *)
let early_client ~groups share_group =
  let module H = Handshake_crypto13 in
  let suite = `AES_128_GCM_SHA256 in
  let content r = String.sub r 5 (String.length r - 5) in
  let seal { State.cipher_st = AEAD c; sequence } inner =
    let nonce = Crypto.aead_nonce c.nonce sequence
    and adata = Crypto.adata_1_3 (String.length inner + 16) in
    record
      23
      (Crypto.encrypt_aead
         ~cipher:c.cipher
         ~key:c.cipher_secret
         ~nonce
         ~adata
         inner)
  and opened { State.cipher_st = AEAD c; _ } i r =
    let r = content r in
    let len = String.length r in
    let nonce = Crypto.aead_nonce c.nonce (Int64.of_int i)
    and adata = Crypto.adata_1_3 len in
    match
      Crypto.decrypt_aead_off
        ~cipher:c.cipher
        ~key:c.cipher_secret
        ~nonce
        ~adata
        r
        0
        len
    with
    | Some inner -> String.sub inner 0 (String.length inner - 1)
    | None -> Alcotest.fail "can't open the server's record"
  in
  let secret, public = H.dh_gen_key share_group in
  let hello more share =
    hello
      ~ciphersuites:[ suite ]
      ([ signatures; `SupportedGroups groups; `KeyShare [ share ]; versions ]
      @ more)
  in
  let start ~prefix ch flight =
    let sh, flight =
      match records flight with
      | sh :: flight -> content sh, flight
      | [] -> Alcotest.fail "no ServerHello"
    in
    let share =
      match Reader.parse_handshake sh with
      | Ok (Core.ServerHello { extensions; _ }) ->
        List.find_map
          (function `KeyShare (_, s) -> Some s | _ -> None)
          extensions
      | _ -> None
    in
    let shared = Result.get_ok (H.dh_shared secret (Option.get share)) in
    let early = H.derive (H.empty suite) (String.make 32 '\000') in
    let transcript =
      H.Transcript.of_string `SHA256 (prefix ^ content ch ^ sh)
    in
    let _, server_ctx, client_secret, client_ctx =
      H.hs_ctx (H.derive early shared) transcript
    in
    let transcript =
      List.fold_left
        H.Transcript.feed
        transcript
        (List.mapi (opened server_ctx) flight)
    in
    let finished =
      Writer.assemble_handshake
        (Finished (H.finished `SHA256 client_secret transcript))
    in
    finished, seal client_ctx
  in
  hello, public, start

let early n = record 23 (String.make (n + 17) 'e')

let skipped st n =
  match handle st (early n) with
  | st, None, None -> st
  | _ -> Alcotest.fail "early data was not skipped"

let ccs = record 20 "\001"

let dropped st input =
  match handle st input with
  | st, None, None -> st
  | _ -> Alcotest.fail "an answer to change_cipher_spec"

let unexpected st input =
  match E.handle_tls st input with
  | Error (`Fatal (`Unexpected _), _) -> ()
  | Error (f, _) -> Alcotest.fail (E.string_of_failure f)
  | Ok _ -> Alcotest.fail "accepted"

let bad_mac st input =
  match E.handle_tls st input with
  | Error (`Fatal `Bad_mac, _) -> ()
  | Error (f, _) -> Alcotest.fail (E.string_of_failure f)
  | Ok _ -> Alcotest.fail "accepted"

let finishes st input =
  let st, _, _ = handle st input in
  Alcotest.(check bool) "established" false (E.handshake_in_progress st)

let early_data =
  let offered () =
    let hello, public, start = early_client ~groups:[ `X25519 ] `X25519 in
    let ch = hello [ `EarlyDataIndication ] (`X25519, public) in
    let st, flight = response (server v12_13) ch in
    let finished, seal = start ~prefix:"" ch flight in
    st, finished, seal
  and retried () =
    let groups = [ `X25519; `P256 ] in
    let hello, public, start = early_client ~groups `P256 in
    let ch1 = hello [ `EarlyDataIndication ] (`X25519, x25519_share) in
    let st, hrr = response (server ~groups:[ `P256 ] v12_13) ch1 in
    let hrr = String.sub hrr 5 (String.length hrr - 5) in
    let ch2 = hello [] (`P256, public) in
    let hash =
      Digestif.SHA256.(
        to_raw_string (digest_string (String.sub ch1 5 (String.length ch1 - 5))))
    in
    let offered_again = hello [ `EarlyDataIndication ] (`P256, public) in
    ( st
    , ch2
    , offered_again
    , start ~prefix:(Writer.assemble_message_hash 32 ^ hash ^ hrr) ch2 )
  in
  let limit = 16384 in
  [ case "the handshake ends after skipped early data" (fun () ->
      let st, finished, seal = offered () in
      finishes
        (skipped (skipped st 1000) (limit - 1000))
        (seal (finished ^ "\022")))
  ; case "the handshake ends after HelloRetryRequest" (fun () ->
      let st, ch2, _, start = retried () in
      let st, flight = response (skipped st limit) ch2 in
      let finished, seal = start flight in
      finishes st (seal (finished ^ "\022")))
  ; case "change_cipher_spec does not end the skipping" (fun () ->
      let st, finished, seal = offered () in
      finishes
        (skipped (dropped (skipped st 1) ccs) 1)
        (seal (finished ^ "\022"));
      let st, ch2, _, start = retried () in
      let st = skipped (dropped (skipped st 1) ccs) 1 in
      let st, flight = response st ch2 in
      let finished, seal = start flight in
      finishes st (seal (finished ^ "\022")))
  ; case "no application data is sent after HelloRetryRequest" (fun () ->
      let st, _, _, _ = retried () in
      Alcotest.(check bool)
        "send_application_data"
        true
        (E.send_application_data st [ "data" ] = None);
      Alcotest.(check bool)
        "send_application_data_into"
        true
        (E.send_application_data_into
           st
           "data"
           ~off:0
           ~len:4
           (Bytes.create 300)
           0
        = None))
  ; case "early data over the limit" (fun () ->
      let st, _, _ = offered () in
      unexpected (skipped st 1000) (early (limit - 999));
      unexpected (skipped st limit) (early 0))
  ; case "early data over the limit after HelloRetryRequest" (fun () ->
      let st, _, _, _ = retried () in
      unexpected (skipped st limit) (early 0))
  ; case "an offer in the second ClientHello" (fun () ->
      let st, _, offered_again, _ = retried () in
      alert illegal_parameter st offered_again)
  ; case "no early data after the second ClientHello" (fun () ->
      let st, ch2, _, _ = retried () in
      let st, _ = response st ch2 in
      bad_mac st (early 1))
  ; case "no early data after a record of the second flight" (fun () ->
      let st, finished, seal = offered () in
      let st, _, _ = handle st (seal (String.sub finished 0 10 ^ "\022")) in
      bad_mac st (early 1))
  ; case "a record that does not decrypt, without early data" (fun () ->
      let st, _ = response (server v12_13) (hello13 share) in
      bad_mac st (early 1))
  ; case "application data before ClientHello" (fun () ->
      unexpected (server v12_13) (early 1))
  ; case "application data under the handshake keys" (fun () ->
      let st, _, seal = offered () in
      let r = seal "GET /\023" in
      unexpected st r;
      let len = String.length r in
      match E.handle_record st r ~off:0 ~len (Bytes.create len) with
      | Error (`Fatal (`Unexpected _), _) -> ()
      | Error (f, _) -> Alcotest.fail (E.string_of_failure f)
      | Ok _ -> Alcotest.fail "accepted")
  ]

let zeros = String.make 32 '\000'
let off_curve = "\004" ^ String.make 64 '\001'

let bad_shares =
  let p256 = [ signatures; `SupportedGroups [ `P256 ] ] in
  let client_key_exchange groups point () =
    let st, _ =
      response
        (server ~groups v12)
        (hello [ signatures; `SupportedGroups groups ])
    in
    let n = String.make 1 (Char.chr (String.length point)) in
    alert handshake_failure st (message (Core.ClientKeyExchange (n ^ point)))
  in
  [ case "TLS 1.3 server: the shared secret is zero" (fun () ->
      alert
        handshake_failure
        (server v12_13)
        (hello13 (`KeyShare [ `X25519, zeros ])))
  ; case "TLS 1.3 server: a point that is not on P-256" (fun () ->
      alert
        handshake_failure
        (server v12_13)
        (hello
           ~ciphersuites:[ `AES_128_GCM_SHA256 ]
           (p256 @ [ `KeyShare [ `P256, off_curve ]; versions ])))
  ; case "TLS 1.3 client: the shared secret is zero" (fun () ->
      alert handshake_failure (client v12_13) (server_hello13 zeros))
  ; case
      "TLS 1.2 server: the shared secret is zero"
      (client_key_exchange [ `X25519 ] zeros)
  ; case
      "TLS 1.2 server: a point that is not on P-256"
      (client_key_exchange [ `P256 ] off_curve)
  ]

type change =
  | Message of (string -> string)
  | Cut_record of int

type row =
  { kind : [ `Full12 | `Resumed12 | `Full13 ]
  ; message : Packet.handshake_type
  ; change : change
  ; role : [ `Client | `Server ]
  ; refused : Packet.handshake_type
  ; code : int
  }

let without_ems =
  Message
    (fun m ->
      let other = function `ExtendedMasterSecret -> false | _ -> true in
      match Reader.parse_handshake m with
      | Ok (Core.ClientHello ch) ->
        let extensions = List.filter other ch.extensions in
        Writer.assemble_handshake (ClientHello { ch with extensions })
      | Ok (Core.ServerHello sh) ->
        let extensions = List.filter other sh.extensions in
        Writer.assemble_handshake (ServerHello { sh with extensions })
      | Ok _ | Error _ -> Alcotest.fail "not a hello")

let last_byte =
  Message
    (fun m ->
      let i = String.length m - 1 in
      String.mapi
        (fun j c -> if i = j then Char.chr (Char.code c lxor 1) else c)
        m)

let bytes part by = Message (replace part ~by)

let at off by =
  Message
    (fun m ->
      let n = off + String.length by in
      String.sub m 0 off ^ by ^ String.sub m n (String.length m - n))

let start ?cache ?cached_session version =
  let own = `Single (Lazy.force certificate) in
  let ciphers =
    match version with
    | `TLS_1_2 -> [ `ECDHE_RSA_WITH_AES_128_GCM_SHA256 ]
    | `TLS_1_3 -> [ `AES_128_GCM_SHA256 ]
  and version = version, version in
  let session_cache id =
    Option.bind cache (fun (e : Core.epoch_data) ->
      if String.equal e.session_id id then Some e else None)
  in
  ( E.server
      (ok
         (Tls.Config.server
            ~version
            ~certificates:own
            ~authenticator
            ~session_cache
            ()))
  , E.client
      (ok
         (Tls.Config.client
            ~version
            ~ciphers
            ~groups:[ `X25519 ]
            ~signature_algorithms:[ `RSA_PSS_RSAENC_SHA256 ]
            ~certificates:own
            ~authenticator
            ?cached_session
            ())) )

let exchange (server, (client, hello)) deliver =
  let rec go server client = function
    | [] -> server, client
    | (role, r) :: rest ->
      let st = match role with `Server -> server | `Client -> client in
      let st, out, _ = handle st (deliver role st r) in
      let out = records (Option.value ~default:"" out) in
      (match role with
      | `Server -> go st client (rest @ List.map (fun r -> `Client, r) out)
      | `Client -> go server st (rest @ List.map (fun r -> `Server, r) out))
  in
  go server client (List.map (fun r -> `Server, r) (records hello))

exception Refused

let run row () =
  let version =
    match row.kind with `Full12 | `Resumed12 -> `TLS_1_2 | `Full13 -> `TLS_1_3
  in
  let engines =
    match row.kind with
    | `Full12 | `Full13 -> start version
    | `Resumed12 ->
      let server, client = exchange (start version) (fun _ _ r -> r) in
      let epoch st = Result.get_ok (E.epoch st) in
      start ~cache:(epoch server) ~cached_session:(epoch client) version
  in
  let is ty m = String.get_uint8 m 0 = Packet.handshake_type_to_int ty in
  let deliver role st r =
    let refused = ref false in
    let rec messages content off =
      match Reader.parse_handshake_frame content off with
      | None, _ -> []
      | Some m, off ->
        let changed =
          is row.message m && (row.message <> row.refused || role = row.role)
        in
        let m' =
          match row.change with
          | Message f when changed -> f m
          | Message _ | Cut_record _ -> m
        in
        if role = row.role && is row.refused m
        then (
          refused := true;
          [ m' ])
        else m' :: messages content off
    in
    let r' =
      if String.get_uint8 r 0 = 20
      then r
      else
        E.rewrite_next st (fun (ty, c) -> ty, String.concat "" (messages c 0)) r
    in
    if !refused
    then (
      let r' =
        match row.change with
        | Message _ -> r'
        | Cut_record n -> record 22 (String.sub r' 5 n)
      in
      match E.handle_tls st r' with
      | Ok _ -> Alcotest.fail "accepted"
      | Error (f, _) ->
        Alcotest.(check int)
          (E.string_of_failure f)
          row.code
          (Packet.alert_type_to_int (snd (E.alert_of_failure f)));
        raise Refused)
    else r'
  in
  match exchange engines deliver with
  | _ -> Alcotest.fail "the message was not sent"
  | exception Refused -> ()

let changed =
  let row ?refused name kind message change role code =
    let refused = Option.value ~default:message refused in
    let r = { kind; message; change; role; refused; code } in
    case name (run r)
  in
  let open Packet in
  let sha1 = "\x02\x01"
  and ske_scheme = 4 + 4 + 32 in
  [ row
      "ServerKeyExchange signature"
      `Full12
      SERVER_KEY_EXCHANGE
      last_byte
      `Client
      decrypt_error
  ; row
      "ServerKeyExchange with SHA-1"
      `Full12
      SERVER_KEY_EXCHANGE
      (at ske_scheme sha1)
      `Client
      illegal_parameter
  ; row
      "TLS 1.2 CertificateVerify signature"
      `Full12
      CERTIFICATE_VERIFY
      last_byte
      `Server
      decrypt_error
  ; row
      "TLS 1.2 CertificateVerify with SHA-1"
      `Full12
      CERTIFICATE_VERIFY
      (at 4 sha1)
      `Server
      illegal_parameter
  ; row
      "TLS 1.3 server CertificateVerify signature"
      `Full13
      CERTIFICATE_VERIFY
      last_byte
      `Client
      decrypt_error
  ; row
      "TLS 1.3 client CertificateVerify signature"
      `Full13
      CERTIFICATE_VERIFY
      last_byte
      `Server
      decrypt_error
  ; row
      "TLS 1.2 server Finished"
      `Full12
      FINISHED
      last_byte
      `Client
      decrypt_error
  ; row
      "TLS 1.2 client Finished"
      `Full12
      FINISHED
      last_byte
      `Server
      decrypt_error
  ; row
      "TLS 1.2 resumption, server Finished"
      `Resumed12
      FINISHED
      last_byte
      `Client
      decrypt_error
  ; row
      "TLS 1.2 resumption, client Finished"
      `Resumed12
      FINISHED
      last_byte
      `Server
      decrypt_error
  ; row
      "TLS 1.3 server Finished"
      `Full13
      FINISHED
      last_byte
      `Client
      decrypt_error
  ; row
      "TLS 1.3 client Finished"
      `Full13
      FINISHED
      last_byte
      `Server
      decrypt_error
  ; row
      ~refused:SERVER_KEY_EXCHANGE
      "signature algorithm that was not offered"
      `Full12
      CLIENT_HELLO
      (bytes
         "\x00\x0d\x00\x04\x00\x02\x08\x04"
         "\x00\x0d\x00\x04\x00\x02\x04\x01")
      `Client
      handshake_failure
  ; row
      ~refused:SERVER_HELLO
      "resumed suite that is not in the ClientHello"
      `Resumed12
      CLIENT_HELLO
      (bytes "\xc0\x2f\x01\x00" "\xc0\x30\x01\x00")
      `Client
      illegal_parameter
  ; row
      "ServerHello suite that was not offered"
      `Full12
      SERVER_HELLO
      (bytes "\xc0\x2f\x00\x00" "\xc0\x30\x00\x00")
      `Client
      illegal_parameter
  ; row
      "resumption, ClientHello without extended master secret"
      `Resumed12
      CLIENT_HELLO
      without_ems
      `Server
      handshake_failure
  ; row
      "resumption, ServerHello without extended master secret"
      `Resumed12
      SERVER_HELLO
      without_ems
      `Client
      handshake_failure
  ; row
      "TLS 1.2 GCM record without a whole nonce"
      `Full12
      FINISHED
      (Cut_record 7)
      `Server
      decode_error
  ]

let retry ?(server_groups = [ `P256 ]) ?ch ?hrr expected suites () =
  let version = `TLS_1_3, `TLS_1_3 in
  let client =
    E.client
      (ok
         (Tls.Config.client
            ~version
            ~ciphers:[ `AES_128_GCM_SHA256; `CHACHA20_POLY1305_SHA256 ]
            ~groups:[ `X25519; `P521; `P256; `P384 ]
            ~authenticator
            ()))
  in
  let first = ref ""
  and retries = ref 0 in
  let rewrite r rebuild change =
    Alcotest.(check string)
      "rebuilt"
      (Ohex.encode r)
      (Ohex.encode (rebuild Fun.id));
    let changed = rebuild change in
    Alcotest.(check bool) "changed" false (String.equal r changed);
    changed
  in
  let deliver role st r =
    let parsed =
      if String.get_uint8 r 0 = 22
      then
        Result.to_option
          (Reader.parse_handshake (String.sub r 5 (String.length r - 5)))
      else None
    in
    let r =
      match parsed, ch, hrr with
      | Some (Core.ClientHello c), Some change, _ when !retries = 0 ->
        first := String.sub r 5 (String.length r - 5);
        let extensions =
          List.filter (function `Padding _ -> false | _ -> true) c.extensions
        in
        rewrite
          r
          (fun f -> message (Core.ClientHello (f { c with extensions })))
          change
      | Some (Core.HelloRetryRequest h), _, change ->
        incr retries;
        Alcotest.(check bool)
          "the first suite of the server"
          true
          (h.ciphersuite = List.hd suites);
        let extensions =
          List.filter
            (function
              | `SelectedGroup _ | `SelectedVersion _ -> false
              | `Cookie _ | `UnknownExtension _ -> true)
            h.extensions
        in
        Option.fold
          ~none:r
          ~some:(fun change ->
            rewrite
              r
              (fun f ->
                 message (Core.HelloRetryRequest (f { h with extensions })))
              (change !first))
          change
      | _ -> r
    in
    match E.handle_tls st r with
    | Ok _ -> r
    | Error (f, _) ->
      Alcotest.(check int) "one HelloRetryRequest" 1 !retries;
      Alcotest.(check (option (pair bool int)))
        (E.string_of_failure f)
        (Option.map (fun (role, code) -> role = `Server, code) expected)
        (Some
           ( role = `Server
           , Packet.alert_type_to_int (snd (E.alert_of_failure f)) ));
      raise Refused
  in
  let ciphers =
    (suites : Ciphersuite.ciphersuite13 list :> Ciphersuite.ciphersuite list)
  in
  let server = server ~ciphers ~groups:server_groups version in
  match exchange (server, client) deliver with
  | server, client ->
    Alcotest.(check bool) "accepted" true (expected = None);
    Alcotest.(check int) "one HelloRetryRequest" 1 !retries;
    let _, r = Option.get (E.send_application_data client [ "data" ]) in
    let _, _, data = handle server r in
    Alcotest.(check (option string)) "data" (Some "data") data
  | exception Refused -> ()

let changed_on_the_way =
  let no_shares (ch : Core.client_hello) =
    let extensions =
      List.map (function `KeyShare _ -> `KeyShare [] | e -> e) ch.extensions
    in
    { ch with extensions }
  and one_signature (ch : Core.client_hello) =
    let extensions =
      List.map
        (function `SignatureAlgorithms _ -> signatures | e -> e)
        ch.extensions
    in
    { ch with extensions }
  in
  let rows order suites =
    let case name f = case (name ^ ", " ^ order) (f suites) in
    [ case "nothing" (retry None)
    ; case
        "a forged cookie hides a changed ClientHello"
        (retry
           ~server_groups:[ `X25519; `P256; `P384 ]
           ~ch:no_shares
           ~hrr:(fun first hrr ->
             let cookie =
               Digestif.SHA256.(to_raw_string (digest_string first))
             in
             { hrr with
               selected_group = `P384
             ; extensions = [ `Cookie cookie ]
             })
           (Some (`Server, illegal_parameter)))
    ; case
        "the key shares of the first ClientHello"
        (retry ~ch:no_shares (Some (`Client, bad_record_mac)))
    ; case
        "the signature algorithms of the first ClientHello"
        (retry ~ch:one_signature (Some (`Server, illegal_parameter)))
    ; case
        "the group of the HelloRetryRequest"
        (retry
           ~hrr:(fun _ hrr -> { hrr with selected_group = `P384 })
           (Some (`Server, illegal_parameter)))
    ; case
        "the suite of the HelloRetryRequest"
        (retry
           ~hrr:(fun _ hrr ->
             { hrr with
               ciphersuite = List.find (( <> ) hrr.ciphersuite) suites
             })
           (Some (`Client, illegal_parameter)))
    ]
  in
  rows "AES first" [ `AES_128_GCM_SHA256; `CHACHA20_POLY1305_SHA256 ]
  @ rows "ChaCha20 first" [ `CHACHA20_POLY1305_SHA256; `AES_128_GCM_SHA256 ]

let second_client_hello =
  let p256_generator =
    Ohex.decode
      "04 6b17d1f2e12c4247f8bce6e563a440f277037d812deb33a0f4a13945d898c296 \
       4fe342e2fe1a7f9b8ee7eb4a7c0f9e162bce33576b315ececbb6406837bf51f5"
  in
  let p256 = `P256, p256_generator in
  let x25519 = `X25519, x25519_share in
  let psk id = `PreSharedKeys [ (id, 0l), String.make 32 'b' ] in
  let hello
        ?(client_random = random)
        ?(sessionid = None)
        ?(ciphersuites = [ `AES_128_GCM_SHA256; `AES_256_GCM_SHA384 ])
        ?(groups = [ `X25519; `P256 ])
        ?(versions = versions)
        ?(more = [])
        shares
    =
    message
      (Core.ClientHello
         { client_version = `TLS_1_2
         ; client_random
         ; sessionid
         ; ciphersuites
         ; extensions =
             [ signatures; `SupportedGroups groups; `KeyShare shares; versions ]
             @ more
         })
  in
  let retried () =
    fst
      (response
         (server ~groups:[ `P256 ] v12_13)
         (hello ~more:[ psk "first" ] [ x25519 ]))
  in
  let refused name ch =
    case name (fun () -> alert illegal_parameter (retried ()) ch)
  in
  let client_returns_cookie () =
    let st =
      fst
        (E.client
           (ok
              (Tls.Config.client
                 ~version:(`TLS_1_3, `TLS_1_3)
                 ~groups:[ `X25519; `P256; `P384 ]
                 ~authenticator
                 ())))
    in
    let _, out =
      response
        st
        (message
           (Core.HelloRetryRequest
              { retry_version = `TLS_1_3
              ; ciphersuite = `AES_128_GCM_SHA256
              ; sessionid = None
              ; selected_group = `P384
              ; extensions = [ `Cookie "from another server" ]
              }))
    in
    let hello = List.find (fun r -> String.get_uint8 r 0 = 22) (records out) in
    match
      Reader.parse_handshake (String.sub hello 5 (String.length hello - 5))
    with
    | Ok (Core.ClientHello ch) ->
      Alcotest.(check (list string))
        "cookie"
        [ "from another server" ]
        (List.filter_map
           (function `Cookie c -> Some c | _ -> None)
           ch.extensions)
    | Ok _ | Error _ -> Alcotest.fail "no ClientHello"
  in
  [ accepted "the requested share" retried (hello [ p256 ])
  ; accepted
      "the requested share and the same PSK"
      retried
      (hello ~more:[ psk "first" ] [ p256 ])
  ; accepted "padding" retried (hello ~more:[ `Padding 7 ] [ p256 ])
  ; refused "a cookie" (hello ~more:[ `Cookie "cookie" ] [ p256 ])
  ; refused "another group" (hello [ x25519 ])
  ; refused "no share" (hello [])
  ; refused "two shares" (hello [ p256; x25519 ])
  ; refused
      "another suite"
      (hello ~ciphersuites:[ `AES_256_GCM_SHA384 ] [ p256 ])
  ; refused "another random" (hello ~client_random:zeros [ p256 ])
  ; refused "another session id" (hello ~sessionid:(Some random) [ p256 ])
  ; refused "other groups" (hello ~groups:[ `P256 ] [ p256 ])
  ; refused "a new extension" (hello ~more:[ `ALPN [ "h2" ] ] [ p256 ])
  ; refused
      "another host name"
      (hello
         ~more:
           [ `Hostname (Domain_name.host_exn (Domain_name.of_string_exn "a.b"))
           ]
         [ p256 ])
  ; refused
      "other versions"
      (hello ~versions:(`SupportedVersions [ `TLS_1_3; `TLS_1_2 ]) [ p256 ])
  ; refused
      "other PSK key exchange modes"
      (hello ~more:[ `PskKeyExchangeModes [ Packet.PSK_KE_DHE ] ] [ p256 ])
  ; refused "a new PSK" (hello ~more:[ psk "second" ] [ p256 ])
  ; case "the client returns a cookie" client_returns_cookie
  ]

let extended_master_secret =
  let sessions () =
    let server, client = exchange (start `TLS_1_2) (fun _ _ r -> r) in
    Result.get_ok (E.epoch server), Result.get_ok (E.epoch client)
  in
  let old (e : Core.epoch_data) = { e with extended_ms = false } in
  let first_hello (_, (_, hello)) =
    match
      Reader.parse_handshake (String.sub hello 5 (String.length hello - 5))
    with
    | Ok (Core.ClientHello ch) -> ch
    | Ok _ | Error _ -> Alcotest.fail "no ClientHello"
  in
  [ case "server: an old session gets a full handshake" (fun () ->
      let cache, cached_session = sessions () in
      let engines = start ~cache:(old cache) ~cached_session `TLS_1_2 in
      Alcotest.(check (option string))
        "offered"
        (Some cache.session_id)
        (first_hello engines).sessionid;
      let server, _ = exchange engines (fun _ _ r -> r) in
      let epoch = Result.get_ok (E.epoch server) in
      Alcotest.(check bool) "extended" true epoch.extended_ms;
      Alcotest.(check bool)
        "new master secret"
        false
        (String.equal cache.master_secret epoch.master_secret))
  ; case "server: a client without it gets no session to resume" (fun () ->
      let st, flight = response (server v12) hello12 in
      ignore (st : E.state);
      let sessionid =
        let r = List.hd (records flight) in
        match
          Reader.parse_handshake_frame (String.sub r 5 (String.length r - 5)) 0
        with
        | Some m, _ ->
          (match Reader.parse_handshake m with
          | Ok (Core.ServerHello sh) -> sh.sessionid
          | Ok _ | Error _ -> Alcotest.fail "no ServerHello")
        | None, _ -> Alcotest.fail "no message"
      in
      Alcotest.(check (option string)) "session id" None sessionid)
  ; case "server: an old session and an old ClientHello" (fun () ->
      let cache, cached_session = sessions () in
      let engines = start ~cache:(old cache) ~cached_session `TLS_1_2 in
      let ch = first_hello engines in
      let extensions =
        List.filter
          (function `ExtendedMasterSecret -> false | _ -> true)
          ch.extensions
      in
      let _, flight =
        response
          (fst engines)
          (message (Core.ClientHello { ch with extensions }))
      in
      Alcotest.(check bool) "a full handshake" true (String.length flight > 500))
  ; case "client: an old session is not offered" (fun () ->
      let _, cached_session = sessions () in
      Alcotest.(check (option string))
        "offered"
        None
        (first_hello (start ~cached_session:(old cached_session) `TLS_1_2))
          .sessionid)
  ]

let change_cipher_spec =
  let v13 = `TLS_1_3, `TLS_1_3 in
  let refused name st input = case name (fun () -> unexpected (st ()) input) in
  let hello_received () = fst (response (server v12_13) (hello13 share))
  and hello_sent () = client v12_13
  and finished () = handshake ~version:v13 ~cipher:`AES_128_GCM_SHA256 in
  let rec drop n st = if n = 0 then st else drop (n - 1) (dropped st ccs) in
  let completes name ?(groups = [ `X25519 ]) ~hellos before =
    case name (fun () ->
      let client =
        E.client
          (ok
             (Tls.Config.client
                ~version:v13
                ~groups:[ `X25519; `P521; `P256 ]
                ~authenticator
                ()))
      and to_server = ref 0
      and to_client = ref 0 in
      let deliver role _ r =
        let seen =
          match role with `Server -> to_server | `Client -> to_client
        in
        incr seen;
        String.concat "" (List.init (before role !seen) (fun _ -> ccs)) ^ r
      in
      let server, client = exchange (server ~groups v13, client) deliver in
      Alcotest.(check int) "records to the server" (hellos + 1) !to_server;
      let _, r = Option.get (E.send_application_data client [ "data" ]) in
      let _, _, data = handle server r in
      Alcotest.(check (option string)) "data" (Some "data") data)
  in
  [ completes "16, server" ~hellos:1 (fun role n ->
      if role = `Server && n = 2 then 16 else 0)
  ; completes "16, client" ~hellos:1 (fun role n ->
      if role = `Client && n = 1 then 16 else 0)
  ; completes
      "before and after HelloRetryRequest, server"
      ~groups:[ `P256 ]
      ~hellos:2
      (fun role n -> if role = `Server && n > 1 then 1 else 0)
  ; completes
      "before and after HelloRetryRequest, client"
      ~groups:[ `P256 ]
      ~hellos:2
      (fun role n -> if role = `Client && n <= 2 then 1 else 0)
  ; refused "the 17th, server" (fun () -> drop 16 (hello_received ())) ccs
  ; refused "the 17th, client" (fun () -> drop 16 (hello_sent ())) ccs
  ; refused "before ClientHello" (fun () -> server v12_13) ccs
  ; refused "TLS 1.2 client, before ServerHello" (fun () -> client v12) ccs
  ; refused "after Finished, server" (fun () -> fst (finished ())) ccs
  ; refused "after Finished, client" (fun () -> snd (finished ())) ccs
  ; refused "another value, server" hello_received (record 20 "\002")
  ; refused "another value, client" hello_sent (record 20 "\002")
  ; refused "two bytes, server" hello_received (record 20 "\001\001")
  ; refused "two bytes, client" hello_sent (record 20 "\001\001")
  ; case "encrypted" (fun () ->
      let hello, public, start = early_client ~groups:[ `X25519 ] `X25519 in
      let ch = hello [] (`X25519, public) in
      let st, flight = response (server v12_13) ch in
      let _, seal = start ~prefix:"" ch flight in
      unexpected st (seal "\001\020"))
  ]

let tickets =
  let resumed
        ?(first_suite = `AES_128_GCM_SHA256)
        ?(client_clock = 0.)
        ?(server_clock = 0.)
        ?(change = Fun.id)
        ()
    =
    let cache ?(clock = 0.) ?(change = Fun.id) tickets =
      { Tls.Config.lookup =
          (fun id ->
            Option.map (fun (p, e) -> p, change e) (List.assoc_opt id !tickets))
      ; ticket_granted =
          (fun psk e -> tickets := (psk.Core.identifier, (psk, e)) :: !tickets)
      ; lifetime = 300l
      ; timestamp = (fun () -> Option.get (Ptime.of_float_s clock))
      }
    in
    let ours = ref []
    and theirs = ref [] in
    let version = `TLS_1_3, `TLS_1_3 in
    let server suite ticket_cache =
      Tls.Config.server
        ~version
        ~ciphers:[ suite ]
        ~certificates:(`Single (Lazy.force certificate))
        ~ticket_cache
        ()
    and client ?cached_ticket ticket_cache =
      Tls.Config.client ~version ~authenticator ~ticket_cache ?cached_ticket ()
    in
    let _ = connect (server first_suite (cache ours)) (client (cache theirs)) in
    let cached_ticket = snd (List.hd !theirs) in
    let _, client =
      connect
        (server `AES_128_GCM_SHA256 (cache ~clock:server_clock ~change ours))
        (client ~cached_ticket (cache ~clock:client_clock theirs))
    in
    (Result.get_ok (E.epoch client)).received_certificates = []
  in
  let row name expected resumed =
    case name (fun () -> Alcotest.(check bool) "resumed" expected (resumed ()))
  in
  let other =
    Domain_name.host_exn (Domain_name.of_string_exn "other.example")
  in
  [ row
      "before the end of its lifetime"
      true
      (resumed ~client_clock:299. ~server_clock:299.)
  ; row
      "after its lifetime"
      false
      (resumed ~client_clock:301. ~server_clock:301.)
  ; row "a wrong age" false (resumed ~server_clock:60.)
  ; row
      "SHA-384 ticket, SHA-256 suite"
      false
      (resumed ~first_suite:`AES_256_GCM_SHA384)
  ; row
      "another host name"
      false
      (resumed ~change:(fun e -> { e with own_name = Some other }))
  ]

let fragments =
  [ case "a message that spans the key change" (fun () ->
      let ch = hello13 share in
      let ch = String.sub ch 5 (String.length ch - 5) in
      alert handshake_failure (server v12_13) (record 22 (ch ^ "\020\000")))
  ]

let logged_data = "application data that the log must not have"

let send from into =
  let len = String.length logged_data in
  let _, r = Option.get (E.send_application_data from [ logged_data ]) in
  let _, _, data = handle into r in
  Alcotest.(check (option string)) "data" (Some logged_data) data;
  let out = Bytes.create (len + 261) in
  let _, n =
    Option.get (E.send_application_data_into from logged_data ~off:0 ~len out 0)
  in
  let r = Bytes.sub_string out 0 n in
  match E.handle_record into r ~off:0 ~len:n (Bytes.create n) with
  | Ok (_, _, _, `Data n) -> Alcotest.(check int) "length" len n
  | Error (f, _) -> Alcotest.fail (E.string_of_failure f)

let logged level f =
  let messages = ref [] in
  let report src _ ~over k msgf =
    msgf (fun ?header:_ ?tags:_ fmt ->
      Format.kasprintf
        (fun s ->
           messages := (src, s) :: !messages;
           over ();
           k ())
        fmt)
  in
  let reporter = Logs.reporter ()
  and old = Logs.level () in
  Logs.set_reporter { Logs.report };
  Logs.set_level ~all:true (Some level);
  let r =
    Fun.protect
      ~finally:(fun () ->
        Logs.set_level ~all:true old;
        Logs.set_reporter reporter)
      f
  in
  r, !messages

let bad_certificate_in_log () =
  let st =
    E.server
      (ok
         (Tls.Config.server
            ~version:v12
            ~certificates:(`Single (Lazy.force certificate))
            ~authenticator
            ()))
  in
  let st, _ = response st hello12 in
  let certificates =
    Writer.assemble_handshake
      (Certificate
         (Writer.assemble_certificates
            (List.init 60 (fun _ -> String.make 200 'x'))))
  in
  let (), messages =
    logged Logs.Warning (fun () ->
      alert bad_certificate st (record 22 certificates))
  in
  Alcotest.(check (list string))
    "log"
    [ "cannot decode certificate (200 bytes)" ]
    (List.map snd messages)

let refused_certificate_in_log () =
  let certificate = List.hd (fst (Lazy.force certificate)) in
  let authenticator ?ip:_ ~host:_ _ =
    Error (`LeafCertificateExpired (certificate, None))
  in
  let version = `TLS_1_3, `TLS_1_3 in
  let client, hello =
    E.client (ok (Tls.Config.client ~version ~authenticator ()))
  in
  let _, flight = response (server version) hello in
  let failure, messages =
    logged Logs.Debug (fun () ->
      match E.handle_tls client flight with
      | Ok _ -> Alcotest.fail "accepted"
      | Error (f, _) -> f)
  in
  (match failure with
  | `Error (`AuthenticationFailure (`LeafCertificateExpired (c, None))) ->
    Alcotest.(check bool)
      "the application gets the certificate"
      true
      (c == certificate)
  | f -> Alcotest.fail (E.string_of_failure f));
  Alcotest.(check (list string))
    "log"
    [ "failure authentication failure" ]
    (List.filter (String.starts_with ~prefix:"failure") (List.map snd messages));
  let details = E.string_of_failure failure in
  List.iter
    (fun (_, s) ->
       if String.ends_with ~suffix:details s
       then Alcotest.fail "details in the log")
    messages

let no_secret_in_log () =
  let epochs, messages =
    logged Logs.Debug (fun () ->
      let plain _ _ r = r in
      let epochs (server, client) =
        send server client;
        send client server;
        [ Result.get_ok (E.epoch server); Result.get_ok (E.epoch client) ]
      in
      let first = epochs (exchange (start `TLS_1_2) plain) in
      let cache = List.nth first 0
      and cached_session = List.nth first 1 in
      first
      @ epochs (exchange (start ~cache ~cached_session `TLS_1_2) plain)
      @ epochs (exchange (start `TLS_1_3) plain))
  in
  let dumps =
    [ "wire-in"; "wire-out"; "change-cipher-spec-in"; "change-cipher-spec-out" ]
  in
  let seen = ref [] in
  List.iter
    (fun (src, s) ->
       match String.index_opt s '\n' with
       | Some i when Logs.Src.equal src Core.src ->
         let tag = String.sub s 0 i in
         if not (List.mem tag dumps) then Alcotest.failf "bytes of %S" tag;
         seen := tag :: !seen
       | Some _ | None -> ())
    messages;
  Alcotest.(check (list string))
    "the log has the other dumps"
    (List.sort compare dumps)
    (List.sort_uniq compare !seen);
  let contains s part =
    let n = String.length part in
    let rec go i =
      i + n <= String.length s && (String.sub s i n = part || go (i + 1))
    in
    go 0
  in
  List.iter
    (fun (e : Core.epoch_data) ->
       List.iter
         (fun secret ->
            if secret <> ""
            then
              let row =
                Format.asprintf
                  "%a"
                  (Ohex.pp_hexdump ())
                  (String.sub secret 0 16)
              in
              List.iter
                (fun (_, s) ->
                   if
                     contains s (String.trim row)
                     || contains s (Ohex.encode secret)
                     || contains s secret
                   then Alcotest.failf "a secret in %S" s)
                messages)
         [ e.master_secret; e.exporter_master_secret; logged_data ])
    epochs

let () =
  Mirage_crypto_rng_unix.use_default ();
  Alcotest.run
    "refused"
    [ "removed, server", removed_in_server
    ; "removed, client", removed_in_client
    ; "downgrade", downgrade
    ; "renegotiation", renegotiation
    ; "early data", early_data
    ; "key exchange", bad_shares
    ; "changed message", changed
    ; "HelloRetryRequest, changed on the way", changed_on_the_way
    ; "second ClientHello", second_client_hello
    ; "extended master secret", extended_master_secret
    ; "change_cipher_spec", change_cipher_spec
    ; "tickets", tickets
    ; "key change", fragments
    ; ( "log"
      , [ case "no secret and no data in the debug log" no_secret_in_log
        ; case "a certificate that does not decode" bad_certificate_in_log
        ; case "a certificate that is refused" refused_certificate_in_log
        ] )
    ]
