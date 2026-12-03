module S = Tls_crypto.SHA256

let failures = ref 0
let cases = ref 0

let fail fmt =
  Printf.ksprintf
    (fun s ->
       incr failures;
       if !failures <= 20 then prerr_endline s)
    fmt

let check name expected got =
  incr cases;
  if not (String.equal expected got)
  then
    fail "%s: expected %s, got %s" name (Ohex.encode expected) (Ohex.encode got)

let hex = Ohex.decode

(* FIPS 180-4 examples (NIST CSRC SHA256.pdf, SHA2_Additional.pdf). *)
let nist =
  [ "", "e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
  ; "abc", "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad"
  ; ( "abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq"
    , "248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1" )
  ; ( "abcdefghbcdefghicdefghijdefghijkefghijklfghijklmghijklmnhijklmnoijklmnopjklmnopqklmnopqrlmnopqrsmnopqrstnopqrstu"
    , "cf5b16a778af8380036ce59e7b0492370b249b11e8f07a51afac45037afee9d1" )
  ; ( String.make 1_000_000 'a'
    , "cdc76e5c9914fb9281a1c7e284d73e67f1809a48a497200e046d39ccc7112cd0" )
  ; "\xbd", "68325720aabd7c82f30f554b313d0570c95accbb7dc4b5aae11204c08ffe732b"
  ; ( String.make 55 '\x00'
    , "02779466cdec163811d078815c633f21901413081449002f24aa3e80f0b88ef7" )
  ; ( String.make 56 '\x00'
    , "d4817aa5497628e7c77e6b606107042bbba3130888c5f47a375e6179be789fbb" )
  ; ( String.make 57 '\x00'
    , "65a16cb7861335d5ace3c60718b5052e44660726da4cd13bb745381b235a1785" )
  ; ( String.make 64 '\x00'
    , "f5a5fd42d16a20302798ef6ed309979b43003d2320d9f0e8ea9831a92759fb4b" )
  ; ( String.make 1000 '\x00'
    , "541b3e9daa09b20bf85fa273e5cbd3e80185aa4ec298e765db87742b70138a53" )
  ; ( String.make 1000 'A'
    , "c2e686823489ced2017f6059b8b239318b6364f6dcd835d0a519105a1eadd6e4" )
  ; ( String.make 1005 'U'
    , "f4d62ddec0f3dd90ea1380fa16a5ff8dc4c54b21740650f24afc4120903552b0" )
  ]

(* RFC 4231 section 4, HMAC-SHA-256 outputs. *)
let rfc4231 =
  [ ( String.make 20 '\x0b'
    , "Hi There"
    , "b0344c61d8db38535ca8afceaf0bf12b881dc200c9833da726e9376c2e32cff7" )
  ; ( "Jefe"
    , "what do ya want for nothing?"
    , "5bdcc146bf60754e6a042426089575c75a003f089d2739839dec58b964ec3843" )
  ; ( String.make 20 '\xaa'
    , String.make 50 '\xdd'
    , "773ea91e36800e46854db8ebd09181a72959098b3ef8c122d9635514ced565fe" )
  ; ( hex "0102030405060708090a0b0c0d0e0f10111213141516171819"
    , String.make 50 '\xcd'
    , "82558a389a443c0ea4cc819899f2083a85f0faa3e578f8077a2e3ff46729665b" )
  ; ( String.make 131 '\xaa'
    , "Test Using Larger Than Block-Size Key - Hash Key First"
    , "60e431591ee0b67f0d8a26aacbf5b77f8e0bc6213728c5140546040f0ee37f54" )
  ; ( String.make 131 '\xaa'
    , "This is a test using a larger than block-size key and a larger than \
       block-size data. The key needs to be hashed before being used by the \
       HMAC algorithm."
    , "9b09ffa71b942fcb27635fbcd5b0e944bfdc63644f0713938a7f51535c3a35e2" )
  ]

(* RFC 4231 test case 5: the output truncated to 128 bits. *)
let rfc4231_truncated =
  ( String.make 20 '\x0c'
  , "Test With Truncation"
  , "a3b6167473100ee06e0c796c2955552b" )

(* RFC 5869 appendix A.1 to A.3. *)
let rfc5869 =
  [ ( String.make 22 '\x0b'
    , hex "000102030405060708090a0b0c"
    , hex "f0f1f2f3f4f5f6f7f8f9"
    , 42
    , "077709362c2e32df0ddc3f0dc47bba6390b6c73bb50f9c3122ec844ad7c2b3e5"
    , "3cb25f25faacd57a90434f64d0362f2a2d2d0a90cf1a5a4c5db02d56ecc4c5bf34007208d5b887185865"
    )
  ; ( hex
        "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f202122232425262728292a2b2c2d2e2f303132333435363738393a3b3c3d3e3f404142434445464748494a4b4c4d4e4f"
    , hex
        "606162636465666768696a6b6c6d6e6f707172737475767778797a7b7c7d7e7f808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9fa0a1a2a3a4a5a6a7a8a9aaabacadaeaf"
    , hex
        "b0b1b2b3b4b5b6b7b8b9babbbcbdbebfc0c1c2c3c4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeff"
    , 82
    , "06a6b88c5853361a06104c9ceb35b45cef760014904671014a193f40c15fc244"
    , "b11e398dc80327a1c8e7f78c596a49344f012eda2d4efad8a050cc4c19afa97c59045a99cac7827271cb41c65e590e09da3275600c2f09b8367793a9aca3db71cc30c58179ec3e87c14c01d5c1f3434f1d87"
    )
  ; ( String.make 22 '\x0b'
    , ""
    , ""
    , 42
    , "19ef24a32c717b167f33a91d6f648bdf96596776afdb6377ac434c1c293ccb04"
    , "8da4e775a563c18f715f802a063c5a31b8a11f5c5ee1879ec3454e5f3c738d2d9d201395faa4b61a96c8"
    )
  ]

let random_string st n =
  String.init n (fun _ -> Char.chr (Random.State.int st 256))

let rec chunks st s =
  let len = String.length s in
  if len = 0
  then []
  else
    let n =
      match Random.State.int st 4 with
      | 0 -> 1 + Random.State.int st (min len 3)
      | 1 -> min len 64
      | _ -> 1 + Random.State.int st len
    in
    String.sub s 0 n :: chunks st (String.sub s n (len - n))

let differential () =
  let st = Random.State.make [| 134 |] in
  for len = 0 to 10_000 do
    let msg = random_string st len in
    let name = Printf.sprintf "random length %d" len in
    let expected = Digestif.SHA256.(to_raw_string (digest_string msg)) in
    check (name ^ " digest") expected (S.digest msg);
    let parts = chunks st msg in
    let ctx = List.fold_left S.feed S.empty parts in
    check (name ^ " in pieces") expected (S.get ctx);
    let half =
      List.fold_left
        S.feed
        S.empty
        (List.filteri (fun i _ -> i mod 2 = 0) parts)
    in
    let _ = S.get half in
    check (name ^ " context reused") expected (S.get ctx);
    if len mod 7 = 0
    then begin
      let key = random_string st (Random.State.int st 200) in
      check
        (Printf.sprintf "hmac key %d %s" (String.length key) name)
        Digestif.SHA256.(to_raw_string (hmac_string ~key msg))
        (S.hmac ~key msg)
    end
  done

let cpu_has_sha () =
  match In_channel.with_open_text "/proc/cpuinfo" In_channel.input_all with
  | exception Sys_error _ -> None
  | s ->
    let has w =
      List.exists
        (fun l -> List.mem w (String.split_on_char ' ' l))
        (String.split_on_char '\n' s)
    in
    if has "sse4_1" || has "sse4.1" then Some (has "sha_ni") else None

let () =
  let impl = S.impl () in
  (match Sys.getenv_opt "ACHE_TLS_CRYPTO_SHA256", cpu_has_sha () with
  | Some "generic", _ ->
    if impl <> 0 then fail "generic forced, but path %d" impl
  | _, Some true when Sys.word_size = 64 ->
    if impl <> 1 then fail "the CPU has SHA extensions, but path %d" impl
  | _, Some false ->
    if impl <> 0 then fail "no SHA extensions, but path %d" impl
  | _ -> ());
  List.iter
    (fun (msg, d) ->
       check
         (Printf.sprintf "NIST %d bytes" (String.length msg))
         (hex d)
         (S.digest msg))
    nist;
  List.iter
    (fun (key, msg, d) -> check ("RFC 4231 " ^ msg) (hex d) (S.hmac ~key msg))
    rfc4231;
  (let key, msg, d = rfc4231_truncated in
   check "RFC 4231 truncated" (hex d) (String.sub (S.hmac ~key msg) 0 16));
  List.iteri
    (fun i (ikm, salt, info, l, prk, okm) ->
       let name = Printf.sprintf "RFC 5869 A.%d" (i + 1) in
       let prk' = S.hkdf_extract ~salt ikm in
       check (name ^ " PRK") (hex prk) prk';
       check (name ^ " OKM") (hex okm) (S.hkdf_expand ~prk:prk' ~info l))
    rfc5869;
  (match S.hkdf_expand ~prk:"" ~info:"" ((255 * 32) + 1) with
  | exception Failure m when m = "len must be at most 255 * digest_size" -> ()
  | _ -> fail "hkdf_expand accepted a length above 255 blocks");
  (match S.hkdf_expand ~prk:"" ~info:"" (-1) with
  | exception Failure m when m = "len must be non-negative" -> ()
  | _ -> fail "hkdf_expand accepted a negative length");
  if String.length (S.hkdf_expand ~prk:"k" ~info:"" (255 * 32)) <> 255 * 32
  then fail "hkdf_expand of 8160 bytes has the wrong length";
  differential ();
  if !failures > 0
  then begin
    Printf.eprintf
      "sha256 path %d: %d of %d checks failed\n"
      impl
      !failures
      !cases;
    exit 1
  end
  else Printf.printf "sha256 path %d: %d checks passed\n" impl !cases
