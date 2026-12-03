module E = Tls.Engine

let string_of_file path = In_channel.with_open_bin path In_channel.input_all

let certificate () =
  match
    ( X509.Certificate.decode_pem_multiple (string_of_file "server.pem")
    , X509.Private_key.decode_pem (string_of_file "server.key") )
  with
  | Ok certs, Ok key -> certs, key
  | _ -> failwith "can't read the test certificate"

let ok = function Ok x -> x | Error (`Msg m) -> failwith m
let hex s = Ohex.encode s
let signature_algorithms = [ `RSA_PSS_RSAENC_SHA256 ]
let authenticator ?ip:_ ~host:_ _ = Ok None

let cache granted =
  { Tls.Config.lookup = (fun _ -> None)
  ; ticket_granted = (fun psk epoch -> granted := Some (psk, epoch))
  ; lifetime = 300l
  ; timestamp = (fun () -> Ptime.epoch)
  }

let server_cache tickets =
  { Tls.Config.lookup = (fun id -> Hashtbl.find_opt tickets id)
  ; ticket_granted =
      (fun psk epoch ->
        Hashtbl.replace tickets psk.Tls.Core.identifier (psk, epoch))
  ; lifetime = 300l
  ; timestamp = (fun () -> Ptime.epoch)
  }

type scenario =
  { tickets : bool
  ; resume : bool
  ; hrr : bool
  ; client_auth : bool
  ; client_cert : bool
  }

let run out cipher s =
  Mirage_crypto_rng.set_default_generator
    (Mirage_crypto_rng.create
       ~seed:"ache handshake13"
       (module Mirage_crypto_rng.Fortuna));
  let wire = Buffer.create 16384 in
  let server_tickets = Hashtbl.create 4 in
  let client_ticket = ref None in
  let certs = certificate () in
  let server_config () =
    ok
      (Tls.Config.server
         ~version:(`TLS_1_3, `TLS_1_3)
         ~ciphers:[ cipher ]
         ~signature_algorithms
         ~certificates:(`Single certs)
         ?groups:(if s.hrr then Some [ `P256 ] else None)
         ?ticket_cache:
           (if s.tickets then Some (server_cache server_tickets) else None)
         ?authenticator:(if s.client_auth then Some authenticator else None)
         ())
  in
  let client_config ?cached_ticket () =
    ok
      (Tls.Config.client
         ~version:(`TLS_1_3, `TLS_1_3)
         ~ciphers:[ cipher ]
         ~signature_algorithms
         ~authenticator
         ?certificates:(if s.client_cert then Some (`Single certs) else None)
         ?cached_ticket
         ?ticket_cache:(if s.tickets then Some (cache client_ticket) else None)
         ())
  in
  let handle st input =
    Buffer.add_string wire input;
    match E.handle_tls st input with
    | Ok (st, _, `Response resp, _) -> st, resp
    | Error (f, _) -> failwith (E.string_of_failure f)
  in
  let handshake ?cached_ticket () =
    let start = Buffer.length wire in
    let client, hello = E.client (client_config ?cached_ticket ()) in
    let server = E.server (server_config ()) in
    let rec go server client to_server =
      let server, to_client =
        match to_server with None -> server, None | Some m -> handle server m
      in
      let client, to_server =
        match to_client with None -> client, None | Some m -> handle client m
      in
      if to_server = None && to_client = None
      then server, client
      else go server client to_server
    in
    let server, client = go server client (Some hello) in
    if E.handshake_in_progress server || E.handshake_in_progress client
    then failwith "handshake did not finish";
    let send from towards data =
      match E.send_application_data from [ data ] with
      | None -> failwith "send refused"
      | Some (from, w) ->
        let towards, _ = handle towards w in
        from, towards
    in
    let client, server = send client server "ping" in
    let server, client = send server client "pong" in
    let client, server =
      match E.key_update ~request:true client with
      | Error f -> failwith (E.string_of_failure f)
      | Ok (client, w) ->
        let server, resp = handle server w in
        let client =
          match resp with Some r -> fst (handle client r) | None -> client
        in
        let client, server = send client server "after update" in
        let server, client = send server client "after update" in
        client, server
    in
    let side name st =
      let e = Result.get_ok (E.epoch st) in
      Printf.fprintf out "  %s master %s\n" name (hex e.master_secret);
      Printf.fprintf
        out
        "  %s exporter %s\n"
        name
        (hex e.exporter_master_secret);
      Printf.fprintf
        out
        "  %s export %s\n"
        name
        (hex (E.export_key_material e ~context:"ctx" "ache test" 32));
      Printf.fprintf
        out
        "  %s export 8161 %s\n"
        name
        (match E.export_key_material e "ache test" 8161 with
        | s -> "returned " ^ string_of_int (String.length s)
        | exception Failure m -> "Failure " ^ m
        | exception Invalid_argument m -> "Invalid_argument " ^ m)
    in
    Printf.fprintf out "  bytes %d\n" (Buffer.length wire - start);
    side "client" client;
    side "server" server
  in
  handshake ();
  let ticket name = function
    | None -> Printf.fprintf out "  %s ticket none\n" name
    | Some (psk, _) ->
      Printf.fprintf out "  %s ticket %s\n" name (hex psk.Tls.Core.secret)
  in
  ticket "client" !client_ticket;
  ticket "server" (Hashtbl.fold (fun _ v _ -> Some v) server_tickets None);
  if s.resume
  then
    begin match !client_ticket with
    | None -> failwith "no ticket to resume"
    | Some cached_ticket ->
      Printf.fprintf out "  resumed:\n";
      handshake ~cached_ticket ()
    end;
  Printf.fprintf
    out
    "  wire %s\n"
    Digestif.SHA256.(to_hex (digest_string (Buffer.contents wire)))

let ciphers =
  [ "AES-128-GCM-SHA256", `AES_128_GCM_SHA256
  ; "AES-256-GCM-SHA384", `AES_256_GCM_SHA384
  ; "CHACHA20-POLY1305-SHA256", `CHACHA20_POLY1305_SHA256
  ]

let scenarios =
  let base =
    { tickets = false
    ; resume = false
    ; hrr = false
    ; client_auth = false
    ; client_cert = false
    }
  in
  let auth = { base with client_auth = true; client_cert = true } in
  [ "full", base
  ; "tickets", { base with tickets = true }
  ; "resumed", { base with tickets = true; resume = true }
  ; "hrr", { base with hrr = true }
  ; "client auth", { auth with tickets = true }
  ; "client auth resumed", { auth with tickets = true; resume = true }
  ; "client auth empty certificate", { base with client_auth = true }
  ]

let () =
  List.iter
    (fun (cname, cipher) ->
       List.iter
         (fun (sname, s) ->
            Printf.printf "%s %s\n" cname sname;
            run stdout cipher s)
         scenarios)
    ciphers
