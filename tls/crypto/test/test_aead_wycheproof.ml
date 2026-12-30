open Wycheproof

let failures = ref 0
let checked = ref 0

let fail fmt =
  Printf.ksprintf
    (fun s ->
       incr failures;
       prerr_endline s)
    fmt

let run (module A : Tls_crypto.AEAD) ~file ~key_ok =
  let { testGroups; _ } = load_file_exn file in
  List.iter
    (fun group ->
       List.iter
         (fun t ->
            let id = to_int (member "tcId" t) in
            let key = hex (member "key" t)
            and nonce = hex (member "iv" t)
            and adata = hex (member "aad" t)
            and msg = hex (member "msg" t)
            and ct = hex (member "ct" t) ^ hex (member "tag" t) in
            let result = test_result (member "result" t) in
            if key_ok (String.length key)
            then (
              incr checked;
              let key = A.of_secret key in
              match
                ( (match result with
                  | Invalid -> None
                  | Valid | Acceptable ->
                    Some (A.authenticate_encrypt ~key ~nonce ~adata msg))
                , A.authenticate_decrypt ~key ~nonce ~adata ct )
              with
              | exception Invalid_argument _ when String.length nonce <> 12 ->
                ()
              | exception e ->
                fail "%s %d: raised %s" file id (Printexc.to_string e)
              | encrypted, decrypted ->
                (match result, encrypted, decrypted with
                | Invalid, _, None -> ()
                | Invalid, _, Some _ -> fail "%s %d: invalid accepted" file id
                | (Valid | Acceptable), Some e, Some d
                  when String.equal e ct && String.equal d msg ->
                  ()
                | (Valid | Acceptable), _, _ ->
                  fail "%s %d: valid case does not round-trip" file id)))
         (to_list (member "tests" group)))
    testGroups

let () =
  run
    (module Tls_crypto.AES.GCM)
    ~file:"aes_gcm_test.json"
    ~key_ok:(fun n -> Array.mem n Tls_crypto.AES.GCM.key_sizes);
  run
    (module Tls_crypto.Chacha20)
    ~file:"chacha20_poly1305_test.json"
    ~key_ok:(fun n -> n = 32);
  Printf.printf "%d vectors checked, %d failures\n" !checked !failures;
  if !failures > 0 then exit 1
