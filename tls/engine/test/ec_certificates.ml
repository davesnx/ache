module E = Tls.Engine

let string_of_file path = In_channel.with_open_bin path In_channel.input_all

let rsa () =
  match
    ( X509.Certificate.decode_pem_multiple (string_of_file "server.pem")
    , X509.Private_key.decode_pem (string_of_file "server.key") )
  with
  | Ok certs, Ok key -> certs, key
  | _ -> failwith "can't read the test certificate"

let ok = function Ok x -> x | Error (`Msg m) -> failwith m

let self_signed key_type =
  let key =
    X509.Private_key.generate
      ~seed:("ache ec " ^ X509.Key_type.to_string key_type)
      key_type
  in
  let dn =
    X509.Distinguished_name.
      [ Relative_distinguished_name.singleton (CN (Common_name.v "ache test")) ]
  in
  let csr = ok (X509.Signing_request.create dn key) in
  let valid_from = Option.get (Ptime.of_date (2026, 1, 1))
  and valid_until = Option.get (Ptime.of_date (2036, 1, 1)) in
  match
    X509.Signing_request.sign csr ~valid_from ~valid_until ~serial:"\x01" key dn
  with
  | Ok cert -> [ cert ], key
  | Error e -> failwith (Fmt.to_to_string X509.Validation.pp_signature_error e)

let authenticator ?ip:_ ~host:_ _ = Ok None

(* The order of Tls.Config.Ciphers.supported on a CPU with AES instructions,
   which the expected wire bytes were recorded with (985e751): without AES
   instructions, supported puts ChaCha20-Poly1305 first. *)
let supported =
  [ `AES_128_GCM_SHA256
  ; `AES_256_GCM_SHA384
  ; `CHACHA20_POLY1305_SHA256
  ; `AES_128_CCM_SHA256
  ; `DHE_RSA_WITH_AES_256_GCM_SHA384
  ; `DHE_RSA_WITH_AES_128_GCM_SHA256
  ; `DHE_RSA_WITH_AES_256_CCM
  ; `DHE_RSA_WITH_AES_128_CCM
  ; `DHE_RSA_WITH_CHACHA20_POLY1305_SHA256
  ; `ECDHE_RSA_WITH_AES_128_GCM_SHA256
  ; `ECDHE_RSA_WITH_AES_256_GCM_SHA384
  ; `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256
  ; `ECDHE_ECDSA_WITH_AES_128_GCM_SHA256
  ; `ECDHE_ECDSA_WITH_AES_256_GCM_SHA384
  ; `ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256
  ; `DHE_RSA_WITH_AES_256_CBC_SHA256
  ; `DHE_RSA_WITH_AES_128_CBC_SHA256
  ; `DHE_RSA_WITH_AES_256_CBC_SHA
  ; `DHE_RSA_WITH_AES_128_CBC_SHA
  ; `ECDHE_RSA_WITH_AES_256_CBC_SHA384
  ; `ECDHE_RSA_WITH_AES_128_CBC_SHA256
  ; `ECDHE_RSA_WITH_AES_256_CBC_SHA
  ; `ECDHE_RSA_WITH_AES_128_CBC_SHA
  ; `ECDHE_ECDSA_WITH_AES_128_CBC_SHA
  ; `ECDHE_ECDSA_WITH_AES_256_CBC_SHA
  ; `ECDHE_ECDSA_WITH_AES_128_CBC_SHA256
  ; `ECDHE_ECDSA_WITH_AES_256_CBC_SHA384
  ; `RSA_WITH_AES_256_CBC_SHA256
  ; `RSA_WITH_AES_128_CBC_SHA256
  ; `RSA_WITH_AES_256_CBC_SHA
  ; `RSA_WITH_AES_128_CBC_SHA
  ; `RSA_WITH_AES_256_GCM_SHA384
  ; `RSA_WITH_AES_128_GCM_SHA256
  ; `RSA_WITH_AES_256_CCM
  ; `RSA_WITH_AES_128_CCM
  ; `DHE_RSA_WITH_3DES_EDE_CBC_SHA
  ; `RSA_WITH_3DES_EDE_CBC_SHA
  ; `ECDHE_ECDSA_WITH_3DES_EDE_CBC_SHA
  ]

let run ?(ciphers = supported) ?groups chain version client_auth rounds =
  Mirage_crypto_rng.set_default_generator
    (Mirage_crypto_rng.create
       ~seed:"ache ec certificates"
       (module Mirage_crypto_rng.Fortuna));
  let wire = Buffer.create 65536 in
  let handle st input =
    Buffer.add_string wire input;
    match E.handle_tls st input with
    | Ok (st, _, `Response resp, _) -> Ok (st, resp)
    | Error (f, _) -> Error (E.string_of_failure f)
  in
  let ( let* ) = Result.bind in
  let handshake () =
    let* server =
      Result.map_error
        (fun (`Msg m) -> m)
        (Tls.Config.server
           ~version
           ~ciphers
           ~certificates:(`Single chain)
           ?groups
           ?authenticator:(if client_auth then Some authenticator else None)
           ())
    in
    let* client =
      Result.map_error
        (fun (`Msg m) -> m)
        (Tls.Config.client
           ~version
           ~ciphers
           ~authenticator
           ?groups
           ?certificates:(if client_auth then Some (`Single chain) else None)
           ())
    in
    let client, hello = E.client client in
    let server = E.server server in
    let rec go server client to_server =
      let* server, to_client =
        match to_server with
        | None -> Ok (server, None)
        | Some m -> handle server m
      in
      let* client, to_server =
        match to_client with
        | None -> Ok (client, None)
        | Some m -> handle client m
      in
      if to_server = None && to_client = None
      then Ok (server, client)
      else go server client to_server
    in
    let* server, client = go server client (Some hello) in
    if E.handshake_in_progress server || E.handshake_in_progress client
    then Error "handshake did not finish"
    else Ok ()
  in
  let rec loop n =
    if n = 0
    then Ok ()
    else
      let* () = handshake () in
      loop (n - 1)
  in
  let result = loop rounds in
  ( (match result with Ok () -> "ok" | Error m -> "error " ^ m)
  , Digestif.SHA256.(to_hex (digest_string (Buffer.contents wire))) )

let versions =
  [ "TLS 1.3", (`TLS_1_3, `TLS_1_3)
  ; "TLS 1.2", (`TLS_1_2, `TLS_1_2)
  ; "TLS 1.1", (`TLS_1_1, `TLS_1_1)
  ]

let () =
  Mirage_crypto_rng.set_default_generator
    (Mirage_crypto_rng.create
       ~seed:"ache ec keys"
       (module Mirage_crypto_rng.Fortuna));
  let rounds = 64 in
  let chains =
    ("RSA", rsa ())
    :: List.map
         (fun kt -> X509.Key_type.to_string kt, self_signed kt)
         [ `P256; `P384; `P521; `ED25519 ]
  in
  List.iter
    (fun (kname, chain) ->
       List.iter
         (fun (vname, version) ->
            List.iter
              (fun client_auth ->
                 let result, wire = run chain version client_auth rounds in
                 Printf.printf
                   "%s %s%s x%d: %s wire %s\n"
                   kname
                   vname
                   (if client_auth then " client auth" else "")
                   rounds
                   result
                   wire)
              [ false; true ])
         versions)
    chains;
  let rounds = 16 in
  List.iter
    (fun (gname, group) ->
       List.iter
         (fun (vname, version) ->
            let result, wire =
              run
                ~ciphers:(List.filter Tls.Ciphersuite.ecdhe supported)
                ~groups:[ group ]
                (rsa ())
                version
                false
                rounds
            in
            Printf.printf
              "RSA %s %s x%d: %s wire %s\n"
              vname
              gname
              rounds
              result
              wire)
         versions)
    [ "X25519", `X25519; "P256", `P256; "P384", `P384; "P521", `P521 ]
