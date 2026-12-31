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
  | `P256 -> [ `ECDSA_SECP256R1_SHA256 ]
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
    let { Tls.Core.hash; scheme; _ } = Tls.Core.signature_scheme sa in
    x509_sign hash ~scheme key data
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
      (sigalgs key_type)
  done

let certificate (key : X509.Private_key.t) =
  let open X509 in
  let name =
    Distinguished_name.
      [ Relative_distinguished_name.singleton
          (CN (Common_name.v (String.make 60 'a')))
      ; Relative_distinguished_name.singleton
          (O (Organization_name.v (String.make 60 'b')))
      ]
  in
  match
    let ( let* ) = Result.bind in
    let* request = Signing_request.create name key in
    Signing_request.sign
      request
      ~valid_from:Ptime.epoch
      ~valid_until:(Option.get (Ptime.of_date (2036, 1, 1)))
      key
      name
  with
  | Ok c -> c
  | Error e -> Alcotest.fail (Fmt.to_to_string Validation.pp_signature_error e)

let verify key_type hash n () =
  let accepted = ref 0
  and rejected = ref 0 in
  let check name key signature data =
    let expected =
      X509.Public_key.verify
        hash
        ~scheme:`ECDSA
        ~signature
        (X509.Certificate.public_key key)
        (`Message data)
    in
    (match expected with Ok () -> incr accepted | Error _ -> incr rejected);
    Alcotest.(check (result unit string))
      name
      (Result.map_error (fun (`Msg m) -> m) expected)
      (Result.map_error
         (fun (`Msg m) -> m)
         (H.verify_with_certificate hash ~scheme:`ECDSA ~signature key data))
  in
  let private_key = x509_key key_type in
  let key = certificate private_key
  and other = certificate (x509_key ~index:1 key_type) in
  for _ = 1 to n do
    let data = random 100 in
    let signature = x509_sign hash private_key data in
    let flipped =
      let b = Bytes.of_string signature in
      let i = Char.code (random 1).[0] mod Bytes.length b in
      Bytes.set_uint8 b i (Bytes.get_uint8 b i lxor 1);
      Bytes.to_string b
    in
    check "valid" key signature data;
    check "other key" other signature data;
    check "other data" key signature (data ^ "x");
    check "one bit" key flipped data;
    check "trailing byte" key (signature ^ "\x00") data;
    check
      "truncated"
      key
      (String.sub
         signature
         0
         (Char.code (random 1).[0] mod String.length signature))
      data
  done;
  List.iter
    (fun signature -> check "malformed" key signature "data")
    [ ""
    ; "\x30"
    ; "\x30\x00"
    ; "\x30\x81"
    ; "\x30\x03\x02\x01\x01"
    ; "\x30\x06\x02\x01\x00\x02\x01\x00"
    ; "\x30\x06\x02\x01\x01\x02\x01\x01"
    ; "\x30\x06\x02\x01\xff\x02\x01\xff"
    ; "\x30\x08\x02\x02\x00\x01\x02\x02\x00\x01"
    ; "\x30\x06\x02\x7f\x01\x02\x01\x01"
    ];
  Alcotest.(check bool) "accepted" true (!accepted >= n);
  Alcotest.(check bool) "rejected" true (!rejected >= 3 * n)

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
    ; ( "verify"
      , [ Alcotest.test_case "P-256" `Quick (verify `P256 `SHA256 200)
        ; Alcotest.test_case "P-384" `Quick (verify `P384 `SHA384 50)
        ; Alcotest.test_case "P-521" `Quick (verify `P521 `SHA512 25)
        ; Alcotest.test_case
            "P-256, long digest"
            `Quick
            (verify `P256 `SHA512 25)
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
