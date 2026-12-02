module E = Tls.Engine

let string_of_file path = In_channel.with_open_bin path In_channel.input_all

let certificate =
  lazy
    (match
       ( X509.Certificate.decode_pem_multiple (string_of_file "server.pem")
       , X509.Private_key.decode_pem (string_of_file "server.key") )
     with
    | Ok certs, Ok key -> certs, key
    | _ -> failwith "can't read the test certificate")

let ok = function Ok x -> x | Error (`Msg m) -> Alcotest.fail m

let handle st input =
  match E.handle_tls st input with
  | Ok (st, _, `Response resp, `Data data) -> st, resp, data
  | Error (f, _) -> Alcotest.failf "handle_tls: %s" (E.string_of_failure f)

let signature_algorithms = [ `RSA_PSS_RSAENC_SHA256; `RSA_PKCS1_SHA256 ]

let handshake ~version ~cipher =
  let server =
    E.server
      (ok
         (Tls.Config.server
            ~version
            ~ciphers:[ cipher ]
            ~signature_algorithms
            ~certificates:(`Single (Lazy.force certificate))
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
  let rec go server client to_server n =
    if n = 0 then Alcotest.fail "handshake does not finish";
    let server, to_client =
      match to_server with
      | None -> server, None
      | Some m ->
        let s, r, _ = handle server m in
        s, r
    in
    let client, to_server =
      match to_client with
      | None -> client, None
      | Some m ->
        let c, r, _ = handle client m in
        c, r
    in
    if E.handshake_in_progress client || E.handshake_in_progress server
    then go server client to_server (n - 1)
    else
      match to_server with
      | None -> server, client
      | Some m ->
        let server, r, _ = handle server m in
        assert (r = None);
        server, client
  in
  go server client (Some hello) 10
