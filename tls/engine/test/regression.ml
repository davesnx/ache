let u24 n = String.init 3 (fun i -> Char.chr ((n lsr ((2 - i) * 8)) land 0xff))

let client_hello_record extensions =
  let ch_payload =
    "\x03\x03"
    ^ String.make 32 '\x00'
    ^ "\x00"
    ^ "\x00\x02\x13\x01"
    ^ "\x01\x00"
    ^ "\x00\x0e"
    ^ String.concat "" extensions
  in
  let hs = "\x01" ^ u24 (String.length ch_payload) ^ ch_payload in
  "\x16\x03\x01"
  ^ String.init 2 (fun i ->
    Char.chr ((String.length hs lsr ((1 - i) * 8)) land 0xff))
  ^ hs

let duplicate_supported_versions =
  let ext = "\x00\x2b\x00\x03\x02\x03\x04" in
  client_hello_record [ ext; ext ]

let string_of_file file =
  let ic = open_in_bin file in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let load_server_certificate () =
  let cert = string_of_file "server.pem"
  and key = string_of_file "server.key" in
  match
    X509.Certificate.decode_pem_multiple cert, X509.Private_key.decode_pem key
  with
  | Ok certs, Ok key -> `Single (certs, key)
  | Error (`Msg m), _ -> invalid_arg ("can't parse certificate " ^ m)
  | _, Error (`Msg m) -> invalid_arg ("can't parse private key " ^ m)

let hello_retry_request selected_group =
  let authenticator ?ip:_ ~host:_ _ = Ok None in
  let cfg = Result.get_ok (Tls.Config.client ~authenticator ()) in
  let st, client_hello = Tls.Engine.client cfg in
  let sessionid =
    match
      Tls.Reader.parse_handshake
        (String.sub client_hello 5 (String.length client_hello - 5))
    with
    | Ok (Tls.Core.ClientHello ch) -> ch.sessionid
    | _ -> Alcotest.fail "client did not send a ClientHello"
  in
  let hrr =
    Tls.Writer.assemble_handshake
      (Tls.Core.HelloRetryRequest
         { retry_version = `TLS_1_3
         ; ciphersuite = `AES_128_GCM_SHA256
         ; sessionid
         ; selected_group
         ; extensions = []
         })
  in
  Tls.Engine.handle_tls
    st
    (Tls.Writer.assemble_hdr `TLS_1_2 (Tls.Packet.HANDSHAKE, hrr))

let self_signed_chain key name =
  let dn =
    X509.Distinguished_name.
      [ Relative_distinguished_name.singleton (CN (Common_name.v name)) ]
  in
  let extensions =
    X509.Extension.(
      singleton
        Subject_alt_name
        (false, X509.General_name.(singleton DNS [ name ])))
  in
  let valid_until = Option.get (Ptime.of_float_s 4102444800.) in
  match
    X509.Signing_request.sign
      (Result.get_ok (X509.Signing_request.create dn key))
      ~valid_from:Ptime.epoch
      ~valid_until
      ~extensions
      key
      dn
  with
  | Ok cert -> [ cert ], key
  | Error e ->
    Alcotest.failf
      "can't sign certificate: %a"
      X509.Validation.pp_signature_error
      e

let tests =
  [ Alcotest.test_case
      "client hello with duplicate supported_versions extensions fails, does \
       not raise"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         match Tls.Engine.handle_tls st duplicate_supported_versions with
         | Error (`Fatal (`Handshake (`Message _)), _) -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | Ok _ ->
           Alcotest.fail
             "accepted ClientHello with duplicate supported_versions extensions"
         | exception exn ->
           Alcotest.fail
             ("exception escaped handle_tls: " ^ Printexc.to_string exn))
  ; Alcotest.test_case
      "hello retry request for a group the client sent a key share for fails \
       (RFC 8446 4.1.4)"
      `Quick
      (fun () ->
         match hello_retry_request `X25519 with
         | Error (`Fatal (`Handshake (`Message _)), _) -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | Ok _ ->
           Alcotest.fail
             "accepted HelloRetryRequest for a group with a key share")
  ; Alcotest.test_case
      "hello retry request for an offered group without a key share is accepted"
      `Quick
      (fun () ->
         match hello_retry_request `P256 with
         | Ok _ -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("rejected HelloRetryRequest: " ^ Tls.Engine.string_of_failure f))
  ; Alcotest.test_case
      "server config with overlapping certificate names is an error, does not \
       raise"
      `Quick
      (fun () ->
         let key =
           match X509.Private_key.decode_pem (string_of_file "server.key") with
           | Ok key -> key
           | Error (`Msg m) -> Alcotest.fail ("can't parse private key " ^ m)
         in
         let certificates =
           `Multiple
             [ self_signed_chain key "example.com"
             ; self_signed_chain key "example.com"
             ]
         in
         match Tls.Config.server ~certificates () with
         | Error (`Msg _) -> ()
         | Ok _ -> Alcotest.fail "accepted overlapping certificate names"
         | exception exn ->
           Alcotest.fail
             ("exception escaped Tls.Config.server: " ^ Printexc.to_string exn))
  ]
