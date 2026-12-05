let aes_hardware = List.mem `AES Tls_crypto.accelerated

let negotiated version =
  let server, _ =
    Pair.connect
      (Tls.Config.server
         ~version
         ~certificates:(`Single (Lazy.force Pair.certificate))
         ())
      (Tls.Config.client ~version ~authenticator:Pair.authenticator ())
  in
  match Tls.Engine.epoch server with
  | Ok epoch -> epoch.Tls.Core.ciphersuite
  | Error () -> Alcotest.fail "no epoch after the handshake"

let check version () =
  let cipher = negotiated version in
  Alcotest.(check bool)
    (Fmt.str
       "%a, AES hardware %b"
       Tls.Ciphersuite.pp_ciphersuite
       cipher
       aes_hardware)
    (not aes_hardware)
    (Tls.Ciphersuite.ciphersuite_privprot cipher
    = `AEAD Tls.Ciphersuite.CHACHA20_POLY1305)

let () =
  Mirage_crypto_rng_unix.use_default ();
  Alcotest.run
    "default ciphers"
    [ ( "default configurations"
      , [ Alcotest.test_case
            "TLS 1.3 uses ChaCha20-Poly1305 only without AES hardware"
            `Quick
            (check (`TLS_1_3, `TLS_1_3))
        ; Alcotest.test_case
            "TLS 1.2 uses ChaCha20-Poly1305 only without AES hardware"
            `Quick
            (check (`TLS_1_2, `TLS_1_2))
        ] )
    ]
