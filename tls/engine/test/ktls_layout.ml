module K = Tls.Engine.Ktls

external constants : unit -> int * int * int * int * int = "ache_ktls_constants"

external decode :
   string
  -> int * int * string * string * string * string
  = "ache_ktls_decode"

let be64 n =
  let b = Bytes.create 8 in
  Bytes.set_int64_be b 0 n;
  Bytes.unsafe_to_string b

let check_against_kernel_header v cipher () =
  let tls12, tls13, gcm128, gcm256, chacha = constants () in
  let server, client = Pair.handshake ~version:(v, v) ~cipher in
  List.iter
    (fun (dir, st) ->
       match K.offload dir st with
       | Error e -> Alcotest.failf "offload: %a" K.pp_error e
       | Ok (_, (keys : K.keys)) ->
         let version, cipher_type, iv, key, salt, rec_seq =
           decode (K.crypto_info keys)
         in
         Alcotest.(check int)
           "version"
           (match keys.version with TLS_1_2 -> tls12 | TLS_1_3 -> tls13)
           version;
         let expected_type, e_iv, e_key, e_salt =
           match keys.cipher with
           | AES_128_GCM { key; salt; iv } -> gcm128, iv, key, salt
           | AES_256_GCM { key; salt; iv } -> gcm256, iv, key, salt
           | CHACHA20_POLY1305 { key; iv } -> chacha, iv, key, ""
         in
         Alcotest.(check int) "cipher_type" expected_type cipher_type;
         Alcotest.(check string) "iv" e_iv iv;
         Alcotest.(check string) "key" e_key key;
         Alcotest.(check string) "salt" e_salt salt;
         Alcotest.(check string) "rec_seq" (be64 keys.sequence) rec_seq)
    [ K.Tx, client; K.Rx, client; K.Tx, server; K.Rx, server ]

let () =
  Mirage_crypto_rng_unix.use_default ();
  let case name v c =
    Alcotest.test_case
      name
      `Quick
      (check_against_kernel_header v (c :> Tls.Ciphersuite.ciphersuite))
  in
  Alcotest.run
    "ktls layout"
    [ ( "crypto_info against linux/tls.h"
      , [ case "TLS 1.3 AES-128-GCM" `TLS_1_3 `AES_128_GCM_SHA256
        ; case "TLS 1.3 AES-256-GCM" `TLS_1_3 `AES_256_GCM_SHA384
        ; case "TLS 1.3 CHACHA20-POLY1305" `TLS_1_3 `CHACHA20_POLY1305_SHA256
        ; case "TLS 1.2 AES-128-GCM" `TLS_1_2 `ECDHE_RSA_WITH_AES_128_GCM_SHA256
        ; case "TLS 1.2 AES-256-GCM" `TLS_1_2 `ECDHE_RSA_WITH_AES_256_GCM_SHA384
        ; case
            "TLS 1.2 CHACHA20-POLY1305"
            `TLS_1_2
            `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256
        ] )
    ]
