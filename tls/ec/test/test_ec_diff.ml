let rounds = 100
let random n = Mirage_crypto_rng.generate n
let random_message () = random (Random.int 200)
let hex = Alcotest.testable (Ohex.pp_hexdump ()) String.equal

let ok what = function
  | Ok x -> x
  | Error _ -> Alcotest.failf "%s: unexpected error" what

module Curve
    (Ours : Tls_ec.Dh_dsa)
    (Theirs : Mirage_crypto_ec.Dh_dsa)
    (H : Digestif.S) =
struct
  let digest msg =
    let d = H.(to_raw_string (digest_string msg)) in
    String.sub d 0 (min Ours.Dsa.byte_length (String.length d))

  let keys_and_signatures () =
    for _ = 1 to rounds do
      let priv, pub = Ours.Dsa.generate () in
      let priv_octets = Ours.Dsa.priv_to_octets priv in
      let their_priv =
        ok "their priv" (Theirs.Dsa.priv_of_octets priv_octets)
      in
      let their_pub = Theirs.Dsa.pub_of_priv their_priv in
      List.iter
        (fun compress ->
           Alcotest.check
             hex
             "public key"
             (Theirs.Dsa.pub_to_octets ~compress their_pub)
             (Ours.Dsa.pub_to_octets ~compress pub))
        [ false; true ];
      let d = digest (random_message ()) in
      let ours = Ours.Dsa.sign ~key:priv d in
      let theirs = Theirs.Dsa.sign ~key:their_priv d in
      Alcotest.(check (pair hex hex)) "RFC 6979 signature" theirs ours;
      let k = random Ours.Dsa.byte_length in
      (match Ours.Dsa.sign ~key:priv ~k d with
      | signature ->
        Alcotest.(check bool)
          "theirs verifies ours"
          true
          (Theirs.Dsa.verify ~key:their_pub signature d)
      | exception Invalid_argument _ -> ());
      let their_k = random Ours.Dsa.byte_length in
      (match Theirs.Dsa.sign ~key:their_priv ~k:their_k d with
      | signature ->
        Alcotest.(check bool)
          "ours verifies theirs"
          true
          (Ours.Dsa.verify ~key:pub signature d)
      | exception Invalid_argument _ -> ());
      let other = digest ("x" ^ random_message ()) in
      Alcotest.(check bool)
        "both reject another digest"
        false
        (Theirs.Dsa.verify ~key:their_pub ours other
        || Ours.Dsa.verify ~key:pub ours other);
      let their_priv2, their_pub2 = Theirs.Dsa.generate () in
      let pub2 =
        ok
          "our pub"
          (Ours.Dsa.pub_of_octets (Theirs.Dsa.pub_to_octets their_pub2))
      in
      let theirs2 = Theirs.Dsa.sign ~key:their_priv2 d in
      Alcotest.(check bool)
        "ours verifies theirs (their key)"
        true
        (Ours.Dsa.verify ~key:pub2 theirs2 d)
    done

  let key_exchange () =
    for _ = 1 to rounds do
      let a, a_pub = Ours.Dh.gen_key () in
      let b, b_pub = Theirs.Dh.gen_key () in
      let ab = ok "ours" (Ours.Dh.key_exchange a b_pub) in
      let ba = ok "theirs" (Theirs.Dh.key_exchange b a_pub) in
      Alcotest.check hex "shared secret" ba ab;
      let a', a_pub' =
        ok
          "their secret"
          (Theirs.Dh.secret_of_octets (Ours.Dh.secret_to_octets a))
      in
      Alcotest.check hex "public share" a_pub' a_pub;
      Alcotest.check
        hex
        "shared secret, same key"
        (ok "theirs" (Theirs.Dh.key_exchange a' b_pub))
        ab
    done

  let tests name =
    ( name
    , [ Alcotest.test_case "ECDSA" `Quick keys_and_signatures
      ; Alcotest.test_case "ECDH" `Quick key_exchange
      ] )
end

module P256 = Curve (Tls_ec.P256) (Mirage_crypto_ec.P256) (Digestif.SHA256)
module P384 = Curve (Tls_ec.P384) (Mirage_crypto_ec.P384) (Digestif.SHA384)
module P521 = Curve (Tls_ec.P521) (Mirage_crypto_ec.P521) (Digestif.SHA512)

let x25519 () =
  for _ = 1 to rounds do
    let a, a_pub = Tls_ec.X25519.gen_key () in
    let b, b_pub = Mirage_crypto_ec.X25519.gen_key () in
    let ab = ok "ours" (Tls_ec.X25519.key_exchange a b_pub) in
    let ba = ok "theirs" (Mirage_crypto_ec.X25519.key_exchange b a_pub) in
    Alcotest.check hex "shared secret" ba ab;
    let _, a_pub' =
      ok
        "their secret"
        (Mirage_crypto_ec.X25519.secret_of_octets
           (Tls_ec.X25519.secret_to_octets a))
    in
    Alcotest.check hex "public share" a_pub' a_pub;
    let peer = random 32 in
    Alcotest.(check (result hex reject))
      "random peer share"
      (Result.map_error
         (fun _ -> ())
         (Mirage_crypto_ec.X25519.key_exchange b peer))
      (Result.map_error
         (fun _ -> ())
         (Tls_ec.X25519.key_exchange
            (fst
               (ok
                  "our secret"
                  (Tls_ec.X25519.secret_of_octets
                     (Mirage_crypto_ec.X25519.secret_to_octets b))))
            peer))
  done

let ed25519 () =
  for _ = 1 to rounds do
    let priv, pub = Tls_ec.Ed25519.generate () in
    let their_priv =
      ok
        "their priv"
        (Mirage_crypto_ec.Ed25519.priv_of_octets
           (Tls_ec.Ed25519.priv_to_octets priv))
    in
    let their_pub = Mirage_crypto_ec.Ed25519.pub_of_priv their_priv in
    Alcotest.check
      hex
      "public key"
      (Mirage_crypto_ec.Ed25519.pub_to_octets their_pub)
      (Tls_ec.Ed25519.pub_to_octets pub);
    let msg = random_message () in
    let ours = Tls_ec.Ed25519.sign ~key:priv msg in
    let theirs = Mirage_crypto_ec.Ed25519.sign ~key:their_priv msg in
    Alcotest.check hex "signature" theirs ours;
    Alcotest.(check bool)
      "theirs verifies ours"
      true
      (Mirage_crypto_ec.Ed25519.verify ~key:their_pub ours ~msg);
    Alcotest.(check bool)
      "ours verifies theirs"
      true
      (Tls_ec.Ed25519.verify ~key:pub theirs ~msg)
  done

let () =
  Mirage_crypto_rng_unix.use_default ();
  Random.self_init ();
  Alcotest.run
    "EC against mirage-crypto-ec"
    [ P256.tests "P256"
    ; P384.tests "P384"
    ; P521.tests "P521"
    ; ( "25519"
      , [ Alcotest.test_case "X25519" `Quick x25519
        ; Alcotest.test_case "Ed25519" `Quick ed25519
        ] )
    ]
