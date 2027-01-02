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

(* Every entry of the table for multiples of the P-256 generator, with either
   sign: j * 2^(6i) and its opposite, for the 43 windows of 6 bits. *)
let p256_base_table () =
  let zero = String.make 32 '\000' in
  let n =
    Ohex.decode
      "ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551"
  in
  let minus a b =
    let r = Bytes.create 32
    and borrow = ref 0 in
    for i = 31 downto 0 do
      let v = Char.code a.[i] - Char.code b.[i] - !borrow in
      borrow := if v < 0 then 1 else 0;
      Bytes.set_uint8 r i (v land 255)
    done;
    Bytes.to_string r
  in
  for i = 0 to 42 do
    for j = 1 to if i = 42 then 15 else 32 do
      let k = Bytes.of_string zero in
      let v = j lsl (6 * i mod 8)
      and at = 31 - (6 * i / 8) in
      Bytes.set_uint8 k at (v land 255);
      if at > 0 then Bytes.set_uint8 k (at - 1) (v lsr 8);
      let k = Bytes.to_string k in
      List.iter
        (fun k ->
           let _, ours = ok "ours" (Tls_ec.P256.Dh.secret_of_octets k) in
           let _, theirs =
             ok "theirs" (Mirage_crypto_ec.P256.Dh.secret_of_octets k)
           in
           Alcotest.check hex (Ohex.encode k) theirs ours)
        [ k; minus n k ]
    done
  done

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
    Alcotest.(check (result hex unit))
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

external our_p256_inv : bytes -> string -> unit = "ache_mc_p256_inv" [@@noalloc]
external their_p256_inv : bytes -> string -> unit = "mc_p256_inv" [@@noalloc]

external our_np256_inv : bytes -> string -> unit = "ache_mc_np256_inv"
[@@noalloc]

external their_np256_inv : bytes -> string -> unit = "mc_np256_inv" [@@noalloc]

external our_p256_mul : bytes -> string -> string -> unit = "ache_mc_p256_mul"
[@@noalloc]

external their_p256_mul : bytes -> string -> string -> unit = "mc_p256_mul"
[@@noalloc]

external our_p256_sqr : bytes -> string -> unit = "ache_mc_p256_sqr" [@@noalloc]
external their_p256_sqr : bytes -> string -> unit = "mc_p256_sqr" [@@noalloc]

external our_np256_mul : bytes -> string -> string -> unit = "ache_mc_np256_mul"
[@@noalloc]

external their_np256_mul : bytes -> string -> string -> unit = "mc_np256_mul"
[@@noalloc]

let inversions = 1000

let le_of_hex h =
  let be = Ohex.decode h in
  String.init (String.length be) (fun i -> be.[String.length be - 1 - i])

let le_lt a b =
  let rec go i =
    if i < 0 then false else if a.[i] <> b.[i] then a.[i] < b.[i] else go (i - 1)
  in
  go (String.length a - 1)

let le_add_small a k =
  let b = Bytes.of_string a in
  let rec go i c =
    if c <> 0 && i < Bytes.length b
    then (
      let v = Char.code (Bytes.get b i) + c in
      Bytes.set b i (Char.chr (v land 0xff));
      go (i + 1) (v asr 8))
  in
  go 0 k;
  Bytes.to_string b

let p256_p = "ffffffff00000001000000000000000000000000ffffffffffffffffffffffff"
let p256_n = "ffffffff00000000ffffffffffffffffbce6faada7179e84f3b9cac2fc632551"

let inputs_below modulus =
  let m = le_of_hex modulus in
  let below_m x = le_lt x m in
  let m_minus k = le_add_small m (-k) in
  let small k = le_add_small (String.make 32 '\000') k in
  let edges =
    [ small 0
    ; small 1
    ; small 2
    ; m_minus 1
    ; m_minus 2
    ; String.make 31 '\255' ^ "\127"
    ; String.init 32 (fun i -> if i < 16 then '\255' else '\000')
    ; String.init 32 (fun i -> if i >= 16 then '\255' else '\000')
    ]
  in
  let rec random_below () =
    let x = random 32 in
    if below_m x then x else random_below ()
  in
  List.filter below_m edges @ List.init inversions (fun _ -> random_below ())

let unary ~modulus ~ours ~theirs () =
  List.iter
    (fun x ->
       let a = Bytes.create 32
       and b = Bytes.create 32 in
       ours a x;
       theirs b x;
       Alcotest.check
         hex
         (Ohex.encode x)
         (Bytes.to_string b)
         (Bytes.to_string a))
    (inputs_below modulus)

let binary ~modulus ~ours ~theirs () =
  let xs = inputs_below modulus in
  let ys = List.rev (inputs_below modulus) in
  let edges = List.filteri (fun i _ -> i < 6) xs in
  let pairs =
    List.combine xs ys
    @ List.concat_map (fun x -> List.map (fun y -> x, y) edges) edges
  in
  List.iter
    (fun (x, y) ->
       let a = Bytes.create 32
       and b = Bytes.create 32 in
       ours a x y;
       theirs b x y;
       Alcotest.check
         hex
         (Ohex.encode x ^ " " ^ Ohex.encode y)
         (Bytes.to_string b)
         (Bytes.to_string a))
    pairs

let p256_field_inversion =
  unary ~modulus:p256_p ~ours:our_p256_inv ~theirs:their_p256_inv

let p256_scalar_inversion =
  unary ~modulus:p256_n ~ours:our_np256_inv ~theirs:their_np256_inv

let p256_field_mul =
  binary ~modulus:p256_p ~ours:our_p256_mul ~theirs:their_p256_mul

let p256_field_sqr =
  unary ~modulus:p256_p ~ours:our_p256_sqr ~theirs:their_p256_sqr

let p256_scalar_mul =
  binary ~modulus:p256_n ~ours:our_np256_mul ~theirs:their_np256_mul

let x25519_shared () =
  let ours k u =
    Result.map_error
      (fun _ -> ())
      (Tls_ec.X25519.key_exchange
         (fst (ok "ours" (Tls_ec.X25519.secret_of_octets k)))
         u)
  in
  let theirs k u =
    Result.map_error
      (fun _ -> ())
      (Mirage_crypto_ec.X25519.key_exchange
         (fst (ok "theirs" (Mirage_crypto_ec.X25519.secret_of_octets k)))
         u)
  in
  let check name k u =
    Alcotest.(check (result hex unit)) name (theirs k u) (ours k u)
  in
  let rfc7748 =
    [ ( "a546e36bf0527c9d3b16154b82465edd62144c0ac1fc5a18506a2244ba449ac4"
      , "e6db6867583030db3594c1a424b15f7c726624ec26b3353b10a903a6d0ab1c4c"
      , "c3da55379de9c6908e94ea4df28d084f32eccf03491c71f754b4075577a28552" )
    ; ( "4b66e9d4d1b4673c5ad22691957d6af5c11b6421e0ea01d42ca4169e7918ba0d"
      , "e5210f12786811d3f4b7959d0538ae2c31dbe7106fc03c3efc4cd549c715a493"
      , "95cbde9476e8907d7aade45cb4b873f88b595a68799fa152e6f8f7647aac7957" )
    ]
  in
  List.iter
    (fun (k, u, r) ->
       let k = Ohex.decode k
       and u = Ohex.decode u in
       Alcotest.check hex "RFC 7748 5.2" (Ohex.decode r) (ok "ours" (ours k u)))
    rfc7748;
  let nine = String.init 32 (function 0 -> '\009' | _ -> '\000') in
  let rec iterate n k u =
    if n = 0 then k else iterate (n - 1) (ok "ours" (ours k u)) k
  in
  Alcotest.check
    hex
    "RFC 7748 5.2, 1 iteration"
    (Ohex.decode
       "422c8e7a6227d7bca1350b3e2bb7279f7897b87bb6854b783c60e80311ae3079")
    (iterate 1 nine nine);
  Alcotest.check
    hex
    "RFC 7748 5.2, 1000 iterations"
    (Ohex.decode
       "684cf59ba83309552800ef566f2f4d3c1c3887c49360e3875f2eb94d99532c51")
    (iterate 1000 nine nine);
  let le_hex h = le_of_hex h in
  let edge_points =
    [ String.make 32 '\000'
    ; String.init 32 (function 0 -> '\001' | _ -> '\000')
    ; le_hex "7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffec"
    ; le_hex "7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffed"
    ; le_hex "7fffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffee"
    ; String.make 31 '\255' ^ "\127"
    ; String.make 32 '\255'
    ; le_hex "57119fd0dd4e22d8868e1c58c45c44045bef839c55b1d0b1248c50a3bc959c5f"
    ; le_hex "00b8495f16056286fdb1329ceb8d09da6ac49ff1fae35616aeb8413b7c7aebe0"
    ]
  in
  let edge_scalars =
    [ String.make 32 '\000'
    ; String.make 32 '\255'
    ; String.init 32 (function 31 -> '\064' | _ -> '\000')
    ]
  in
  List.iter
    (fun k -> List.iter (fun u -> check "edge" k u) edge_points)
    (edge_scalars @ [ random 32 ]);
  for _ = 1 to inversions do
    let k = random 32 in
    check "random" k (random 32);
    List.iter (fun u -> check "random scalar, edge point" k u) edge_points
  done

let x25519_public () =
  let basepoint = String.init 32 (function 0 -> '\009' | _ -> '\000') in
  let edges =
    [ String.make 32 '\000'
    ; String.make 32 '\255'
    ; String.init 32 (function 0 -> '\001' | _ -> '\000')
    ; String.init 32 (function 0 -> '\008' | _ -> '\000')
    ; String.init 32 (function 31 -> '\064' | _ -> '\000')
    ; String.init 32 (function 31 -> '\127' | _ -> '\255')
    ; String.init 32 (function 0 -> '\248' | 31 -> '\127' | _ -> '\255')
    ]
  in
  List.iter
    (fun secret ->
       let ours = snd (ok "ours" (Tls_ec.X25519.secret_of_octets secret)) in
       let theirs =
         snd (ok "theirs" (Mirage_crypto_ec.X25519.secret_of_octets secret))
       in
       Alcotest.check hex (Ohex.encode secret) theirs ours;
       let ladder =
         ok
           "ladder"
           (Tls_ec.X25519.key_exchange
              (fst (ok "ours" (Tls_ec.X25519.secret_of_octets secret)))
              basepoint)
       in
       Alcotest.check hex "ladder on the base point" ladder ours)
    (edges @ List.init inversions (fun _ -> random 32))

let () =
  Ec_path.check ();
  Mirage_crypto_rng_unix.use_default ();
  Random.self_init ();
  Alcotest.run
    "EC against mirage-crypto-ec"
    [ P256.tests "P256"
    ; P384.tests "P384"
    ; P521.tests "P521"
    ; ( "P256 primitives"
      , [ Alcotest.test_case "field inversion" `Quick p256_field_inversion
        ; Alcotest.test_case "scalar inversion" `Quick p256_scalar_inversion
        ; Alcotest.test_case "field multiplication" `Quick p256_field_mul
        ; Alcotest.test_case "field squaring" `Quick p256_field_sqr
        ; Alcotest.test_case "scalar multiplication" `Quick p256_scalar_mul
        ; Alcotest.test_case "generator table" `Quick p256_base_table
        ] )
    ; ( "25519"
      , [ Alcotest.test_case "X25519" `Quick x25519
        ; Alcotest.test_case "X25519 public key" `Quick x25519_public
        ; Alcotest.test_case "X25519 shared secret" `Quick x25519_shared
        ; Alcotest.test_case "Ed25519" `Quick ed25519
        ] )
    ]
