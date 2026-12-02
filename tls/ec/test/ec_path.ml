external ec_impl : unit -> int = "ache_mc_ec_impl" [@@noalloc]

let check () =
  let impl = ec_impl () in
  let p256 = if impl land 1 <> 0 then "mulx" else "generic" in
  let x25519 = if impl land 2 <> 0 then "adx" else "generic" in
  (match Sys.getenv_opt "ACHE_TLS_CRYPTO_EC" with
  | Some "generic" when impl <> 0 ->
    Printf.eprintf
      "ACHE_TLS_CRYPTO_EC=generic, but paths p256=%s x25519=%s are active\n"
      p256
      x25519;
    exit 1
  | _ -> ());
  Printf.printf "EC paths: p256=%s x25519=%s\n%!" p256 x25519
