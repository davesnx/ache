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

let handle st input =
  match Tls.Engine.handle_tls st input with
  | Ok (st, _, `Response resp, `Data _) -> st, resp
  | Error (f, _) ->
    Alcotest.failf "handle_tls: %s" (Tls.Engine.string_of_failure f)

let handshake server (client, hello) =
  let rec go server client to_server n =
    if n = 0 then Alcotest.fail "handshake does not finish";
    let server, to_client =
      match to_server with None -> server, None | Some m -> handle server m
    in
    let client, to_server =
      match to_client with None -> client, None | Some m -> handle client m
    in
    if
      Tls.Engine.handshake_in_progress client
      || Tls.Engine.handshake_in_progress server
      || to_server <> None
    then go server client to_server (n - 1)
    else server, client
  in
  go server client (Some hello) 10

let epoch st =
  match Tls.Engine.epoch st with
  | Ok e -> e
  | Error () -> Alcotest.fail "no epoch after handshake"

let resumes_tls12 ~first_name ~second_name =
  let version = `TLS_1_2, `TLS_1_2 in
  let cache = ref [] in
  let server () =
    Tls.Engine.server
      (Result.get_ok
         (Tls.Config.server
            ~version
            ~certificates:(load_server_certificate ())
            ~session_cache:(fun id -> List.assoc_opt id !cache)
            ()))
  and client ?cached_session name =
    let authenticator ?ip:_ ~host:_ _ = Ok None in
    Tls.Engine.client
      (Result.get_ok
         (Tls.Config.client
            ~version
            ~authenticator
            ~peer_name:(Domain_name.host_exn (Domain_name.of_string_exn name))
            ?cached_session
            ()))
  in
  let server1, client1 = handshake (server ()) (client first_name) in
  let server_epoch = epoch server1 in
  cache := [ server_epoch.session_id, server_epoch ];
  let server2, _ =
    handshake (server ()) (client ~cached_session:(epoch client1) second_name)
  in
  String.equal (epoch server2).session_id server_epoch.session_id

let tests =
  [ Alcotest.test_case
      "TLS 1.2 server resumes a cached session for the same server name"
      `Quick
      (fun () ->
         Alcotest.(check bool)
           "resumed"
           true
           (resumes_tls12 ~first_name:"a.example" ~second_name:"a.example"))
  ; Alcotest.test_case
      "TLS 1.2 server does not resume a cached session for another server name \
       (RFC 6066 3)"
      `Quick
      (fun () ->
         Alcotest.(check bool)
           "resumed"
           false
           (resumes_tls12 ~first_name:"a.example" ~second_name:"b.example"))
  ; Alcotest.test_case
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
  ]
