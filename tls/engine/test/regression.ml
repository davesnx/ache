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

let handshake_record declared_length =
  let hs = "\x01" ^ u24 declared_length ^ String.make 16380 '\x00' in
  "\x16\x03\x01"
  ^ String.init 2 (fun i ->
    Char.chr ((String.length hs lsr ((1 - i) * 8)) land 0xff))
  ^ hs

let record_of_handshake_fragment fragment =
  "\x16\x03\x03"
  ^ String.init 2 (fun i ->
    Char.chr ((String.length fragment lsr ((1 - i) * 8)) land 0xff))
  ^ fragment

let one_byte_records hs =
  String.concat
    ""
    (List.init (String.length hs) (fun i ->
       record_of_handshake_fragment (String.sub hs i 1)))

let rec handshake_bytes records =
  if String.length records = 0
  then ""
  else
    let len = String.get_uint16_be records 3 in
    String.sub records 5 len
    ^ handshake_bytes
        (String.sub records (5 + len) (String.length records - 5 - len))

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

let ticket_cache ~single_use =
  let tickets = ref []
  and granted = ref 0 in
  let lookup id =
    let found = List.assoc_opt id !tickets in
    if single_use then tickets := List.remove_assoc id !tickets;
    found
  and ticket_granted psk epoch =
    incr granted;
    tickets := (psk.Tls.Core.identifier, (psk, epoch)) :: !tickets
  in
  ( { Tls.Config.lookup
    ; ticket_granted
    ; lifetime = 300l
    ; timestamp = (fun () -> Ptime.epoch)
    }
  , tickets
  , granted )

let handle st input =
  match Tls.Engine.handle_tls st input with
  | Ok (st, _, `Response resp, _) -> st, resp
  | Error (f, _) ->
    Alcotest.failf "handle_tls: %s" (Tls.Engine.string_of_failure f)

let rec pump server client to_server n =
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
  then pump server client to_server (n - 1)
  else match to_server with None -> () | Some m -> ignore (handle server m)

let authenticator ?ip:_ ~host:_ _ = Ok None

let resumption_setup ~single_use =
  let server_cache, _, server_granted = ticket_cache ~single_use in
  let server_config =
    Result.get_ok
      (Tls.Config.server
         ~certificates:(load_server_certificate ())
         ~ticket_cache:server_cache
         ())
  in
  let client_cache, client_tickets, _ = ticket_cache ~single_use:false in
  let client, hello =
    Tls.Engine.client
      (Result.get_ok
         (Tls.Config.client ~authenticator ~ticket_cache:client_cache ()))
  in
  pump (Tls.Engine.server server_config) client (Some hello) 10;
  let cached_ticket =
    match !client_tickets with
    | (_, t) :: _ -> t
    | [] -> Alcotest.fail "first handshake granted no ticket"
  in
  let client, hello =
    Tls.Engine.client
      (Result.get_ok
         (Tls.Config.client
            ~authenticator
            ~ticket_cache:client_cache
            ~cached_ticket
            ()))
  in
  server_config, server_granted, client, hello

let resumes ~single_use () =
  let server_config, server_granted, client, hello =
    resumption_setup ~single_use
  in
  let before = !server_granted in
  pump (Tls.Engine.server server_config) client (Some hello) 10;
  Alcotest.(check int)
    "resumed handshake grants no new ticket"
    before
    !server_granted

let flip_last_byte s =
  let b = Bytes.of_string s in
  let i = Bytes.length b - 1 in
  Bytes.set b i (Char.chr (Char.code (Bytes.get b i) lxor 1));
  Bytes.to_string b

let bad_binder_aborts () =
  let server_config, _, _, hello = resumption_setup ~single_use:false in
  match
    Tls.Engine.handle_tls
      (Tls.Engine.server server_config)
      (flip_last_byte hello)
  with
  | Error (`Fatal _, _) -> ()
  | Error (f, _) ->
    Alcotest.fail ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
  | Ok _ -> Alcotest.fail "server continued after a bad PSK binder"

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

let tls12_ticket =
  let psk =
    { Tls.Core.identifier = "ticket"
    ; obfuscation = 0l
    ; secret = String.make 32 '\x00'
    ; lifetime = 300l
    ; early_data = 0l
    ; issued_at = Ptime.epoch
    }
  and epoch =
    { Tls.Core.side = `Client
    ; state = `Established
    ; protocol_version = `TLS_1_2
    ; ciphersuite = `ECDHE_RSA_WITH_AES_128_GCM_SHA256
    ; peer_random = String.make 32 '\x00'
    ; peer_certificate_chain = []
    ; peer_certificate = None
    ; peer_name = None
    ; trust_anchor = None
    ; received_certificates = []
    ; own_random = String.make 32 '\x00'
    ; own_certificate = []
    ; own_private_key = None
    ; own_name = None
    ; master_secret = String.make 48 '\x00'
    ; exporter_master_secret = ""
    ; session_id = ""
    ; extended_ms = true
    ; alpn_protocol = None
    ; tls_unique = None
    }
  in
  psk, epoch

let empty_ticket_cache =
  { Tls.Config.lookup = (fun _ -> None)
  ; ticket_granted = (fun _ _ -> ())
  ; lifetime = 300l
  ; timestamp = (fun () -> Ptime.epoch)
  }

let tls13 = `TLS_1_3, `TLS_1_3

let ticket_cache ?(timestamp = fun () -> Ptime.epoch) ~lookup ~granted () =
  { Tls.Config.lookup; ticket_granted = granted; lifetime = 300l; timestamp }

let rec pump server client to_server to_client sent n =
  if n = 0 then Alcotest.fail "handshake does not finish";
  let step st = function
    | None -> st, None
    | Some m ->
      (match Tls.Engine.handle_tls st m with
      | Ok (st, _, `Response r, _) -> st, r
      | Error (f, _) -> Alcotest.fail (Tls.Engine.string_of_failure f))
  in
  let server, to_client' = step server to_server in
  let client, to_server' = step client to_client in
  let sent = Option.fold ~none:sent ~some:(fun m -> m :: sent) to_server' in
  match to_server', to_client' with
  | None, None -> client, List.rev sent
  | _ -> pump server client to_server' to_client' sent (n - 1)

let client_hello_ticket_ages sent =
  let rec records buf off acc =
    if off >= String.length buf
    then acc
    else
      match Ache_tls_engine.Reader.parse_record buf off with
      | Ok (`Record (({ Tls.Core.content_type = HANDSHAKE; _ }, payload), next))
        ->
        (match Ache_tls_engine.Reader.parse_handshake payload with
        | Ok (ClientHello ch) ->
          (match
             List.find_map
               (function
                 | `PreSharedKeys [ ((_, age), _) ] -> Some age | _ -> None)
               ch.extensions
           with
          | Some age -> records buf next (age :: acc)
          | None -> Alcotest.fail "client hello without one pre_shared_key")
        | _ -> records buf next acc)
      | Ok (`Record (_, next)) -> records buf next acc
      | _ -> Alcotest.fail "client sent a broken record"
  in
  List.rev (List.fold_left (fun acc buf -> records buf 0 acc) [] sent)

let resumed_handshake ~server_groups ~hello_retry () =
  let certificates = load_server_certificate () in
  let server_tickets = Hashtbl.create 1 in
  let server_cache =
    ticket_cache
      ~lookup:(Hashtbl.find_opt server_tickets)
      ~granted:(fun psk epoch ->
        Hashtbl.replace server_tickets psk.Tls.Core.identifier (psk, epoch))
      ()
  in
  let client_now = ref Ptime.epoch in
  let client_ticket = ref None in
  let client_cache =
    ticket_cache
      ~timestamp:(fun () -> !client_now)
      ~lookup:(fun _ -> None)
      ~granted:(fun psk epoch -> client_ticket := Some (psk, epoch))
      ()
  in
  let authenticator ?ip:_ ~host:_ _ = Ok None in
  let connect ?cached_ticket ?groups () =
    let server =
      Tls.Engine.server
        (Result.get_ok
           (Tls.Config.server
              ~version:tls13
              ~certificates
              ~ticket_cache:server_cache
              ?groups
              ()))
    and client, hello =
      Tls.Engine.client
        (Result.get_ok
           (Tls.Config.client
              ~version:tls13
              ~authenticator
              ~ticket_cache:client_cache
              ~groups:[ `X25519; `P384; `P256 ]
              ?cached_ticket
              ()))
    in
    if Option.is_some cached_ticket
    then client_now := Option.get (Ptime.of_float_s 5.);
    let client, sent = pump server client (Some hello) None [ hello ] 10 in
    match Tls.Engine.epoch client with
    | Ok epoch -> epoch, sent
    | Error () -> Alcotest.fail "client has no epoch"
  in
  let full, _ = connect () in
  Alcotest.(check bool)
    "full handshake receives the certificate"
    true
    (full.Tls.Core.received_certificates <> []);
  let cached_ticket =
    match !client_ticket with
    | Some t -> t
    | None -> Alcotest.fail "no ticket issued"
  in
  let resumed, sent = connect ~cached_ticket ?groups:server_groups () in
  Alcotest.(check int)
    "resumed handshake receives no certificate"
    0
    (List.length resumed.Tls.Core.received_certificates);
  let obfuscation = (fst cached_ticket).Tls.Core.obfuscation in
  Alcotest.(check (list int32))
    "each client hello sends the ticket age at its own time"
    (obfuscation
    :: (if hello_retry then [ Int32.add obfuscation 5000l ] else []))
    (client_hello_ticket_ages sent)

let hello_retry_request selected_group =
  let authenticator ?ip:_ ~host:_ _ = Ok None in
  let cfg = Result.get_ok (Tls.Config.client ~authenticator ()) in
  let st, client_hello = Tls.Engine.client cfg in
  let sessionid =
    match
      Ache_tls_engine.Reader.parse_handshake
        (String.sub client_hello 5 (String.length client_hello - 5))
    with
    | Ok (Tls.Core.ClientHello ch) -> ch.sessionid
    | _ -> Alcotest.fail "client did not send a ClientHello"
  in
  let hrr =
    Ache_tls_engine.Writer.assemble_handshake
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
    (Ache_tls_engine.Writer.assemble_hdr `TLS_1_2 (Tls.Packet.HANDSHAKE, hrr))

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
      "client config with a cached ticket from a TLS 1.2 session fails, does \
       not raise"
      `Quick
      (fun () ->
         match
           Tls.Config.client
             ~authenticator:(fun ?ip:_ ~host:_ _ -> Ok None)
             ~cached_ticket:tls12_ticket
             ~ticket_cache:empty_ticket_cache
             ()
         with
         | Error (`Msg _) -> ()
         | Ok cfg ->
           (match Tls.Engine.client cfg with
           | _ ->
             Alcotest.fail "accepted a cached ticket with a TLS 1.2 ciphersuite"
           | exception exn ->
             Alcotest.fail
               ("exception escaped Engine.client: " ^ Printexc.to_string exn)))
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
  ; Alcotest.test_case
      "TLS 1.3 resumption with a valid PSK binder resumes"
      `Quick
      (resumes ~single_use:false)
  ; Alcotest.test_case
      "TLS 1.3 resumption with a single-use ticket cache does not raise"
      `Quick
      (resumes ~single_use:true)
  ; Alcotest.test_case
      "TLS 1.3 ClientHello with a bad PSK binder is a fatal error"
      `Quick
      bad_binder_aborts
  ; Alcotest.test_case
      "client hello declaring a 16 MiB length fails on its first record"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         match Tls.Engine.handle_tls st (handshake_record 0xFFFFFF) with
         | Error (`Fatal (`Handshake (`Message _)), _) -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | Ok _ -> Alcotest.fail "buffered a 16 MiB handshake message"
         | exception exn ->
           Alcotest.fail
             ("exception escaped handle_tls: " ^ Printexc.to_string exn))
  ; Alcotest.test_case
      "client hello declaring a 256 KiB length is buffered"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         match Tls.Engine.handle_tls st (handshake_record 0x40000) with
         | Ok _ -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | exception exn ->
           Alcotest.fail
             ("exception escaped handle_tls: " ^ Printexc.to_string exn))
  ; Alcotest.test_case
      "client hello split into one-byte records is accepted"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let authenticator ?ip:_ ~host:_ _ = Ok None in
         let _, client_hello =
           Tls.Engine.client
             (Result.get_ok (Tls.Config.client ~authenticator ()))
         in
         let response input =
           match Tls.Engine.handle_tls (Tls.Engine.server cfg) input with
           | Ok (_, None, `Response (Some out), `Data None) -> String.length out
           | Ok _ -> Alcotest.fail "no server response"
           | Error (f, _) ->
             Alcotest.fail
               ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         in
         Alcotest.(check int)
           "response length"
           (response client_hello)
           (response (one_byte_records (handshake_bytes client_hello))))
  ; Alcotest.test_case
      "256 KiB handshake message in one-byte records is buffered in linear time"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         let input =
           record_of_handshake_fragment ("\x01" ^ u24 0x40000)
           ^ one_byte_records (String.make (0x40000 - 4) '\x00')
         in
         let start = Sys.time () in
         let st =
           match Tls.Engine.handle_tls st input with
           | Ok (st, _, _, _) -> st
           | Error (f, _) ->
             Alcotest.fail
               ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         in
         let elapsed = Sys.time () -. start in
         Printf.printf "handle_tls CPU time: %.3f s\n" elapsed;
         if elapsed >= 2.0
         then Alcotest.failf "handle_tls took %.3f s of CPU time" elapsed;
         let words = Obj.reachable_words (Obj.repr st) in
         Printf.printf "state reachable words: %d\n" words;
         if words * (Sys.word_size / 8) >= 1 lsl 20
         then Alcotest.failf "state holds %d words for a 256 KiB message" words)
  ; Alcotest.test_case
      "TLS 1.3 resumption without HelloRetryRequest"
      `Quick
      (resumed_handshake ~server_groups:None ~hello_retry:false)
  ; Alcotest.test_case
      "TLS 1.3 resumption after HelloRetryRequest puts the PSK last with a \
       fresh binder and ticket age"
      `Quick
      (resumed_handshake ~server_groups:(Some [ `P256 ]) ~hello_retry:true)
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
