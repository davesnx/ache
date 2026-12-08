open Ache_tls_engine
open Pair

let v12 = `TLS_1_2, `TLS_1_2
let v12_13 = `TLS_1_2, `TLS_1_3
let protocol_version = 70
let handshake_failure = 40
let illegal_parameter = 47
let decode_error = 50
let missing_extension = 109
let inappropriate_fallback = 86
let unexpected_message = 10

let record ty payload =
  let b = Bytes.of_string ("\000\003\003\000\000" ^ payload) in
  Bytes.set_uint8 b 0 ty;
  Bytes.set_uint16_be b 3 (String.length payload);
  Bytes.unsafe_to_string b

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

let server ?zero_rtt ?groups ?reneg version =
  E.server
    (ok
       (Tls.Config.server
          ?zero_rtt
          ?groups
          ?reneg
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
      alert handshake_failure (client v12_13) (received sentinel12))
  ; case "a TLS 1.3 client refuses the TLS 1.1 mark" (fun () ->
      alert handshake_failure (client v12_13) (received sentinel11))
  ; case "a TLS 1.3 client accepts TLS 1.2 without a mark" (fun () ->
      ignore (handle (client v12_13) (server_hello [])))
  ; case "TLS_FALLBACK_SCSV below the server's maximum" (fun () ->
      alert inappropriate_fallback (server v12_13) fallback)
  ; accepted
      "TLS_FALLBACK_SCSV at the server's maximum"
      (fun () -> server v12)
      fallback
  ]

let pair ~server_reneg ~client_reneg =
  connect
    (Tls.Config.server
       ~version:v12
       ~reneg:server_reneg
       ~certificates:(`Single (Lazy.force certificate))
       ())
    (Tls.Config.client ~version:v12 ~reneg:client_reneg ~authenticator ())

let renegotiation_refused from towards =
  let from, request = Option.get (E.reneg from) in
  let towards, warning = response towards request in
  (match E.handle_tls from warning with
  | Error (`Alert Packet.NO_RENEGOTIATION, _) -> ()
  | Error (f, _) -> Alcotest.fail (E.string_of_failure f)
  | Ok _ -> Alcotest.fail "no alert");
  Alcotest.(check bool)
    "the connection stays up"
    false
    (E.handshake_in_progress towards)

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
      let server, client = pair ~server_reneg:false ~client_reneg:true in
      renegotiation_refused client server)
  ; case "the client refuses a HelloRequest" (fun () ->
      let server, client = pair ~server_reneg:true ~client_reneg:false in
      renegotiation_refused server client)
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

let early_data =
  let offer = hello13 ~more:[ `EarlyDataIndication ] share in
  let early n = record 23 (String.make (n + 17) 'e') in
  let skipped st n =
    match handle st (early n) with
    | st, None, None -> st
    | _ -> Alcotest.fail "early data was not skipped"
  in
  [ case "a server skips early data up to its limit" (fun () ->
      let st, _ = response (server ~zero_rtt:1000l v12_13) offer in
      let st = skipped st 600 in
      (match E.handle_tls st (early 401) with
      | Error (`Fatal (`Unexpected _), _) -> ()
      | _ -> Alcotest.fail "a record over the limit was skipped");
      match E.handle_tls (skipped st 400) (early 1) with
      | Error (`Fatal `Bad_mac, _) -> ()
      | _ -> Alcotest.fail "a record after the limit was skipped")
  ; case "a server skips early data after HelloRetryRequest" (fun () ->
      let st = server ~zero_rtt:1000l ~groups:[ `P256 ] v12_13 in
      let hello =
        hello
          ~ciphersuites:[ `AES_128_GCM_SHA256 ]
          [ signatures
          ; `SupportedGroups [ `X25519; `P256 ]
          ; share
          ; versions
          ; `EarlyDataIndication
          ]
      in
      let st, _ = response st hello in
      ignore (skipped st 600))
  ; case "a record that does not decrypt, without early data" (fun () ->
      let st, _ = response (server ~zero_rtt:1000l v12_13) (hello13 share) in
      match E.handle_tls st (early 1) with
      | Error (`Fatal `Bad_mac, _) -> ()
      | _ -> Alcotest.fail "the record was not refused")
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

let rec records s =
  if String.equal s ""
  then []
  else
    let n = 5 + String.get_uint16_be s 3 in
    String.sub s 0 n :: records (String.sub s n (String.length s - n))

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
      else E.rewrite_next st (fun c -> String.concat "" (messages c 0)) r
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
      handshake_failure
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
      handshake_failure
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
      handshake_failure
  ; row
      "TLS 1.3 client CertificateVerify signature"
      `Full13
      CERTIFICATE_VERIFY
      last_byte
      `Server
      handshake_failure
  ; row
      "TLS 1.2 server Finished"
      `Full12
      FINISHED
      last_byte
      `Client
      handshake_failure
  ; row
      "TLS 1.2 client Finished"
      `Full12
      FINISHED
      last_byte
      `Server
      handshake_failure
  ; row
      "TLS 1.2 resumption, server Finished"
      `Resumed12
      FINISHED
      last_byte
      `Client
      handshake_failure
  ; row
      "TLS 1.2 resumption, client Finished"
      `Resumed12
      FINISHED
      last_byte
      `Server
      handshake_failure
  ; row
      "TLS 1.3 server Finished"
      `Full13
      FINISHED
      last_byte
      `Client
      handshake_failure
  ; row
      "TLS 1.3 client Finished"
      `Full13
      FINISHED
      last_byte
      `Server
      handshake_failure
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
      "TLS 1.2 GCM record without a whole nonce"
      `Full12
      FINISHED
      (Cut_record 7)
      `Server
      decode_error
  ]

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
    ]
