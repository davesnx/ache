open Pair

let send st data =
  match Tls.Engine.send_application_data st [ data ] with
  | Some x -> x
  | None -> Alcotest.fail "send_application_data refused"

let expect_data st wire expected =
  let st, _, data = handle st wire in
  Alcotest.(check (option string)) "data" (Some expected) data;
  st

let cbc_large_write v cipher n () =
  let server, client = handshake ~version:(v, v) ~cipher in
  let data = String.init n (fun i -> Char.chr (i land 0xff)) in
  let client, wire = send client data in
  let server, wire' = send server data in
  ignore (expect_data server wire data);
  ignore (expect_data client wire' data)

let () =
  Mirage_crypto_rng_unix.use_default ();
  Alcotest.run
    "cbc_large_write"
    [ ( "CBC writes over 16384 bytes"
      , List.concat_map
          (fun (label, v, cipher) ->
             List.map
               (fun n ->
                  Alcotest.test_case
                    (Printf.sprintf "%s, %d bytes" label n)
                    `Quick
                    (cbc_large_write v cipher n))
               [ 16385; 40000 ])
          [ ( "TLS 1.2 ECDHE-AES-128-CBC"
            , `TLS_1_2
            , `ECDHE_RSA_WITH_AES_128_CBC_SHA )
          ; "TLS 1.1 DHE-AES-256-CBC", `TLS_1_1, `DHE_RSA_WITH_AES_256_CBC_SHA
          ] )
    ]
