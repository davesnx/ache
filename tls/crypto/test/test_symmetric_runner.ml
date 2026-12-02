let () =
  Format.printf
    "accel: %a\n%!"
    (fun ppf ->
       List.iter @@ fun x ->
       Format.fprintf ppf "%s "
       @@ match x with `XOR -> "XOR" | `AES -> "AES" | `GHASH -> "GHASH")
    Tls_crypto.accelerated

let () =
  Alcotest.run "tls_crypto symmetric" (Test_base.suite @ Test_cipher.suite)
