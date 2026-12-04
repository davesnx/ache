module H = Ache_tls_engine.Handshake_common

let rng =
  Mirage_crypto_rng.create
    ~seed:"ache ec signature"
    (module Mirage_crypto_rng.Fortuna)

let random n = Mirage_crypto_rng.generate ~g:rng n

let x509_sign hash ?scheme key data =
  match X509.Private_key.sign hash ?scheme key (`Message data) with
  | Ok s -> s
  | Error (`Msg m) -> Alcotest.fail m

let x509_key ?(index = 0) key_type =
  X509.Private_key.generate
    ~seed:
      (Printf.sprintf
         "ache ec signature %s %d"
         (X509.Key_type.to_string key_type)
         index)
    key_type

let digest hash byte_length m =
  let module D = (val Digestif.module_of_hash' hash) in
  let d = D.(to_raw_string (digest_string m)) in
  if String.length d > byte_length then String.sub d 0 byte_length else d

let ecdsa_sign hash (key : X509.Private_key.t) =
  match
    match key with
    | `RSA _ -> Error `Invalid_format
    | (`ED25519 _ | `P256 _ | `P384 _ | `P521 _) as key ->
      H.ec_private_key_of_x509 key
  with
  | Ok (`P256 key) ->
    fun m -> Tls_ec.P256.Dsa.(sign ~key (digest hash byte_length m))
  | Ok (`P384 key) ->
    fun m -> Tls_ec.P384.Dsa.(sign ~key (digest hash byte_length m))
  | Ok (`P521 key) ->
    fun m -> Tls_ec.P521.Dsa.(sign ~key (digest hash byte_length m))
  | Ok (`ED25519 _) | Error _ -> Alcotest.fail "not an ECDSA key"

let der key_type hash ~keys ~per_key () =
  let prefixed = ref 0
  and shortened = ref 0
  and long_form = ref 0
  and signatures = ref 0 in
  let one key =
    let m = random 64 in
    let ((r, s) as rs) = ecdsa_sign hash key m in
    List.iter
      (fun x ->
         let l = String.length x in
         let rec first i =
           if i < l - 1 && x.[i] = '\x00' then first (i + 1) else i
         in
         let i = first 0 in
         let prefix = Char.code x.[i] >= 0x80 in
         if prefix then incr prefixed;
         if l - i + Bool.to_int prefix < l then incr shortened)
      [ r; s ];
    let expected = x509_sign hash key m in
    let encoded = H.der_ecdsa_signature rs in
    if encoded.[1] = '\x81' then incr long_form;
    incr signatures;
    Alcotest.(check string)
      (Printf.sprintf "DER %d" !signatures)
      expected
      encoded;
    match H.sign_with_private_key hash key m with
    | Ok signed ->
      Alcotest.(check string)
        (Printf.sprintf "sign_with_private_key %d" !signatures)
        expected
        signed
    | Error (`Msg e) -> Alcotest.fail e
  in
  let keys = List.init keys (fun index -> x509_key ~index key_type) in
  List.iter
    (fun key ->
       for _ = 1 to per_key do
         one key
       done)
    keys;
  let rec search n =
    if n > 0 && (!prefixed = 0 || !shortened = 0)
    then begin
      one (List.nth keys (n mod List.length keys));
      search (n - 1)
    end
  in
  search 20000;
  Printf.printf
    "%s: %d keys, %d signatures, %d integers with a 0x00 prefix, %d shortened, \
     %d long-form lengths\n"
    (X509.Key_type.to_string key_type)
    (List.length keys)
    !signatures
    !prefixed
    !shortened
    !long_form;
  Alcotest.(check bool) "0x00 prefix seen" true (!prefixed > 0);
  Alcotest.(check bool) "leading zeros removed" true (!shortened > 0);
  Alcotest.(check int)
    "long-form lengths"
    (if key_type = `P521 then !signatures else 0)
    !long_form

let sigalgs = function
  | `P256 -> [ `ECDSA_SECP256R1_SHA256; `ECDSA_SECP256R1_SHA1 ]
  | `P384 -> [ `ECDSA_SECP384R1_SHA384 ]
  | `P521 -> [ `ECDSA_SECP521R1_SHA512 ]
  | `ED25519 -> [ `ED25519 ]
  | `RSA -> []

let tls_signature key_type n () =
  let key = x509_key key_type in
  let engine version ?context_string data sa =
    match H.signature version ?context_string data (Some [ sa ]) [ sa ] key with
    | Ok s -> s
    | Error _ -> Alcotest.fail "Handshake_common.signature failed"
  in
  let reference sa data =
    x509_sign
      (Tls.Core.hash_of_signature_algorithm sa)
      ~scheme:(Tls.Core.signature_scheme_of_signature_algorithm sa)
      key
      data
  in
  for i = 1 to n do
    let data = random 100 in
    List.iter
      (fun sa ->
         if Tls.Core.tls13_sigalg sa
         then begin
           let context_string = "TLS 1.3, server CertificateVerify" in
           Alcotest.(check string)
             (Printf.sprintf "TLS 1.3 %d" i)
             (Ache_tls_engine.Writer.assemble_digitally_signed_1_2
                sa
                (reference sa (H.to_sign_1_3 (Some context_string) ^ data)))
             (engine `TLS_1_3 ~context_string data sa)
         end;
         Alcotest.(check string)
           (Printf.sprintf "TLS 1.2 %d" i)
           (Ache_tls_engine.Writer.assemble_digitally_signed_1_2
              sa
              (reference sa data))
           (engine `TLS_1_2 data sa))
      (sigalgs key_type);
    List.iter
      (fun version ->
         Alcotest.(check string)
           (Printf.sprintf "TLS 1.0/1.1 %d" i)
           (Ache_tls_engine.Writer.assemble_digitally_signed
              (x509_sign `SHA1 key data))
           (engine version data (List.hd (sigalgs key_type))))
      [ `TLS_1_0; `TLS_1_1 ]
  done

let () =
  Mirage_crypto_rng.set_default_generator rng;
  Alcotest.run
    "EC signatures against x509"
    [ ( "DER (r, s)"
      , [ Alcotest.test_case
            "P-256"
            `Quick
            (der `P256 `SHA256 ~keys:8 ~per_key:250)
        ; Alcotest.test_case
            "P-384"
            `Quick
            (der `P384 `SHA384 ~keys:8 ~per_key:75)
        ; Alcotest.test_case
            "P-521"
            `Quick
            (der `P521 `SHA512 ~keys:8 ~per_key:25)
        ] )
    ; ( "Handshake_common.signature"
      , List.map
          (fun kt ->
             Alcotest.test_case
               (X509.Key_type.to_string kt)
               `Quick
               (tls_signature kt 20))
          [ `P256; `P384; `P521; `ED25519 ] )
    ]
