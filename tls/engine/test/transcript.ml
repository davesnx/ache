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
let signature_algorithms = [ `RSA_PSS_RSAENC_SHA256; `RSA_PKCS1_SHA256 ]

let transcript version cipher =
  Mirage_crypto_rng.set_default_generator
    (Mirage_crypto_rng.create
       ~seed:"ache transcript"
       (module Mirage_crypto_rng.Fortuna));
  let log = Buffer.create 65536 in
  let note tag s =
    Buffer.add_string log tag;
    Buffer.add_string log (string_of_int (String.length s));
    Buffer.add_string log s
  in
  let handle st input =
    note "in" input;
    match E.handle_tls st input with
    | Ok (st, eof, `Response resp, `Data data) ->
      Option.iter (note "resp") resp;
      Option.iter (note "data") data;
      if eof <> None then note "eof" "";
      st, resp
    | Error (f, `Response resp) ->
      failwith (E.string_of_failure f ^ " " ^ string_of_int (String.length resp))
  in
  let server =
    E.server
      (ok
         (Tls.Config.server
            ~version
            ~ciphers:[ cipher ]
            ~signature_algorithms
            ~certificates:(`Single (certificate ()))
            ()))
  and client, hello =
    let authenticator ?ip:_ ~host:_ _ = Ok None in
    E.client
      (ok
         (Tls.Config.client
            ~version
            ~ciphers:[ cipher ]
            ~signature_algorithms
            ~authenticator
            ()))
  in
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
  let send from towards data =
    match E.send_application_data from data with
    | None -> failwith "send refused"
    | Some (from, wire) ->
      let towards, resp = handle towards wire in
      assert (resp = None);
      from, towards
  in
  let sizes =
    match cipher with
    | `ECDHE_RSA_WITH_AES_128_CBC_SHA | `DHE_RSA_WITH_AES_256_CBC_SHA ->
      [ 0; 1; 100; 16384 ]
    | _ -> [ 0; 1; 100; 16384; 16385; 40000 ]
  in
  let payload n = String.init n (fun i -> Char.chr (i land 0xff)) in
  let server, client =
    List.fold_left
      (fun (server, client) n ->
         let client, server = send client server [ payload n ] in
         let server, client = send server client [ payload n; "tail" ] in
         server, client)
      (server, client)
      sizes
  in
  let server, client =
    match version with
    | `TLS_1_3, _ ->
      (match E.key_update ~request:true client with
      | Error f -> failwith (E.string_of_failure f)
      | Ok (client, wire) ->
        let server, resp = handle server wire in
        let client, _ =
          match resp with Some r -> handle client r | None -> client, None
        in
        let client, server = send client server [ payload 300 ] in
        let server, client = send server client [ payload 300 ] in
        server, client)
    | _ -> server, client
  in
  let _client, wire = E.send_close_notify client in
  let _server, _ = handle server wire in
  Digestif.SHA256.(to_hex (digest_string (Buffer.contents log)))

let cases =
  [ "TLS 1.3 AES-128-GCM", (`TLS_1_3, `TLS_1_3), `AES_128_GCM_SHA256
  ; "TLS 1.3 AES-256-GCM", (`TLS_1_3, `TLS_1_3), `AES_256_GCM_SHA384
  ; "TLS 1.3 CHACHA20-POLY1305", (`TLS_1_3, `TLS_1_3), `CHACHA20_POLY1305_SHA256
  ; "TLS 1.3 AES-128-CCM", (`TLS_1_3, `TLS_1_3), `AES_128_CCM_SHA256
  ; ( "TLS 1.2 ECDHE-AES-128-GCM"
    , (`TLS_1_2, `TLS_1_2)
    , `ECDHE_RSA_WITH_AES_128_GCM_SHA256 )
  ; ( "TLS 1.2 ECDHE-CHACHA20-POLY1305"
    , (`TLS_1_2, `TLS_1_2)
    , `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 )
  ; ( "TLS 1.2 ECDHE-AES-128-CBC-SHA"
    , (`TLS_1_2, `TLS_1_2)
    , `ECDHE_RSA_WITH_AES_128_CBC_SHA )
  ; ( "TLS 1.1 DHE-AES-256-CBC-SHA"
    , (`TLS_1_1, `TLS_1_1)
    , `DHE_RSA_WITH_AES_256_CBC_SHA )
  ]

let () =
  List.iter
    (fun (name, version, cipher) ->
       let a = transcript version cipher in
       let b = transcript version cipher in
       if a <> b then failwith (name ^ ": transcript is not deterministic");
       Printf.printf "%s %s\n" a name)
    cases
