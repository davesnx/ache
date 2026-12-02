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
  ]
