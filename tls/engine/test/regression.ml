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

let tls13 = `TLS_1_3, `TLS_1_3

let ticket_cache ~lookup ~granted =
  { Tls.Config.lookup
  ; ticket_granted = granted
  ; lifetime = 300l
  ; timestamp = (fun () -> Ptime.epoch)
  }

let rec pump server client to_server to_client n =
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
  match to_server', to_client' with
  | None, None -> server, client
  | _ -> pump server client to_server' to_client' (n - 1)

let resumed_handshake ~server_groups =
  let certificates = load_server_certificate () in
  let server_tickets = Hashtbl.create 1 in
  let server_cache =
    ticket_cache
      ~lookup:(Hashtbl.find_opt server_tickets)
      ~granted:(fun psk epoch ->
        Hashtbl.replace server_tickets psk.Tls.Core.identifier (psk, epoch))
  in
  let client_ticket = ref None in
  let client_cache =
    ticket_cache
      ~lookup:(fun _ -> None)
      ~granted:(fun psk epoch -> client_ticket := Some (psk, epoch))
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
              ?cached_ticket
              ()))
    in
    let _, client = pump server client (Some hello) None 10 in
    match Tls.Engine.epoch client with
    | Ok epoch -> epoch
    | Error () -> Alcotest.fail "client has no epoch"
  in
  let full = connect () in
  Alcotest.(check bool)
    "full handshake receives the certificate"
    true
    (full.Tls.Core.received_certificates <> []);
  let cached_ticket =
    match !client_ticket with
    | Some t -> t
    | None -> Alcotest.fail "no ticket issued"
  in
  let resumed = connect ~cached_ticket ?groups:server_groups () in
  Alcotest.(check int)
    "resumed handshake receives no certificate"
    0
    (List.length resumed.Tls.Core.received_certificates)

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
      "TLS 1.3 resumption without HelloRetryRequest"
      `Quick
      (fun () -> resumed_handshake ~server_groups:None)
  ; Alcotest.test_case
      "TLS 1.3 resumption after HelloRetryRequest puts the PSK last with a \
       fresh binder"
      `Quick
      (fun () -> resumed_handshake ~server_groups:(Some [ `P256 ]))
  ]
