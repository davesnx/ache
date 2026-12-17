open Tls_crypto
open Test_common

let des_cbc_cases =
  let case ~data ~key ~iv ~out =
    vx data, DES.CBC.of_secret (vx key), vx iv, vx out
  and check (data, key, iv, out) () =
    let enc = DES.CBC.encrypt ~key ~iv data in
    let dec = DES.CBC.decrypt ~key ~iv enc in
    assert_oct_equal ~msg:"ciphertext" out enc;
    assert_oct_equal ~msg:"plaintext" data dec
  in

  cases_of
    check
    [ case
        ~data:
          "8f8c 1e0a c8fb 1614  3cec ed1c 28ac fd6f\n\
           ae6d 3686 5365 511d  6707 68d9 7928 0479\n\
           cacd 6808 1540 d5fc  2971 2a8a c2b1 17c2\n\
           f0e6 a329 e190 44ff  54e7 5eec 8296 6a58"
        ~iv:"b219 ef93 4c37 aadf"
        ~key:"7ecd 2240 a2ac a10a  e713 f467 7ea5 d327  e04c cfe0 5cb4 bb09"
        ~out:
          "3110 3904 faa1 4ef4  e404 d3d0 f2ee ae58\n\
           5fe9 e6b7 9552 b4f4  3608 03ca 395a f6e9\n\
           2330 69d6 2c6f a52a  d083 faab 3306 b794\n\
           89f6 6671 e3dd 3368  0b13 f8d9 7136 9674"
    ]

let nist_sp_800_38a =
  vx
    "6b c1 be e2 2e 40 9f 96 e9 3d 7e 11 73 93 17 2a\n\
    \   ae 2d 8a 57 1e 03 ac 9c 9e b7 6f ac 45 af 8e 51\n\
    \   30 c8 1c 46 a3 5c e4 11 e5 fb c1 19 1a 0a 52 ef\n\
    \   f6 9f 24 45 df 4f 9b 17 ad 2b 41 7b e6 6c 37 10"

let aes_cbc_cases =
  let case ~key ~iv ~out = AES.CBC.of_secret (vx key), vx iv, vx out
  and check (key, iv, out) () =
    let enc = AES.CBC.encrypt ~key ~iv nist_sp_800_38a in
    let dec = AES.CBC.decrypt ~key ~iv enc in
    assert_oct_equal ~msg:"ciphertext" out enc;
    assert_oct_equal ~msg:"plaintext" nist_sp_800_38a dec
  in

  cases_of
    check
    [ case
        ~key:"2b 7e 15 16 28 ae d2 a6 ab f7 15 88 09 cf 4f 3c"
        ~iv:"00 01 02 03 04 05 06 07 08 09 0a 0b 0c 0d 0e 0f"
        ~out:
          "76 49 ab ac 81 19 b2 46 ce e9 8e 9b 12 e9 19 7d\n\
          \                50 86 cb 9b 50 72 19 ee 95 db 11 3a 91 76 78 b2\n\
          \                73 be d6 b8 e3 c1 74 3b 71 16 e6 9e 22 22 95 16\n\
          \                3f f1 ca a1 68 1f ac 09 12 0e ca 30 75 86 e1 a7"
    ; case
        ~key:
          "8e 73 b0 f7 da 0e 64 52 c8 10 f3 2b 80 90 79 e5\n\
          \                62 f8 ea d2 52 2c 6b 7b"
        ~iv:"00 01 02 03 04 05 06 07 08 09 0a 0b 0c 0d 0e 0f"
        ~out:
          "4f 02 1d b2 43 bc 63 3d 71 78 18 3a 9f a0 71 e8\n\
          \                b4 d9 ad a9 ad 7d ed f4 e5 e7 38 76 3f 69 14 5a\n\
          \                57 1b 24 20 12 fb 7a e0 7f a9 ba ac 3d f1 02 e0\n\
          \                08 b0 e2 79 88 59 88 81 d9 20 a9 e6 4f 56 15 cd"
    ; case
        ~key:
          "60 3d eb 10 15 ca 71 be 2b 73 ae f0 85 7d 77 81\n\
          \                1f 35 2c 07 3b 61 08 d7 2d 98 10 a3 09 14 df f4"
        ~iv:"00 01 02 03 04 05 06 07 08 09 0a 0b 0c 0d 0e 0f"
        ~out:
          "f5 8c 4c 04 d6 e5 f1 ba 77 9e ab fb 5f 7b fb d6\n\
          \                9c fc 4e 96 7e db 80 8d 67 9f 77 7b c6 70 2c 7d\n\
          \                39 f2 33 69 a9 d9 ba cf a5 30 e2 63 04 23 14 61\n\
          \                b2 eb 05 e2 c3 9b e9 fc da 6c 19 07 8c 6a 9d 1b"
    ]

(* aes gcm *)

let gcm_cases =
  let case ~key ~p ~a ~nonce ~c ~t =
    AES.GCM.of_secret (vx key), vx p, vx a, vx nonce, vx c, vx t
  in

  let check (key, p, adata, nonce, c, t) () =
    let cipher = AES.GCM.authenticate_encrypt ~key ~nonce ~adata p in
    let pdata =
      match AES.GCM.authenticate_decrypt ~key ~nonce ~adata cipher with
      | None -> Alcotest.fail "GCM decryption broken"
      | Some data -> data
    in
    assert_oct_equal ~msg:"ciphertext" (c ^ t) cipher;
    assert_oct_equal ~msg:"decrypted plaintext" p pdata
  in

  cases_of
    check
    [ case
        ~key:"00000000000000000000000000000000"
        ~p:""
        ~a:""
        ~nonce:"000000000000000000000000"
        ~c:""
        ~t:"58e2fccefa7e3061367f1d57a4e7455a"
    ; case
        ~key:"00000000000000000000000000000000"
        ~p:"00000000000000000000000000000000"
        ~a:""
        ~nonce:"000000000000000000000000"
        ~c:"0388dace60b6a392f328c2b971b2fe78"
        ~t:"ab6e47d42cec13bdf53a67b21257bddf"
    ; case
        ~key:"feffe9928665731c6d6a8f9467308308"
        ~p:
          "d9313225f88406e5a55909c5aff5269a\n\
          \                86a7a9531534f7da2e4c303d8a318a72\n\
          \                1c3c0c95956809532fcf0e2449a6b525\n\
          \                b16aedf5aa0de657ba637b391aafd255"
        ~a:""
        ~nonce:"cafebabefacedbaddecaf888"
        ~c:
          "42831ec2217774244b7221b784d0d49c\n\
          \                e3aa212f2c02a4e035c17e2329aca12e\n\
          \                21d514b25466931c7d8f6a5aac84aa05\n\
          \                1ba30b396a0aac973d58e091473f5985"
        ~t:"4d5c2af327cd64a62cf35abd2ba6fab4"
    ; case
        ~key:"feffe9928665731c6d6a8f9467308308"
        ~p:
          "d9313225f88406e5a55909c5aff5269a\n\
          \                86a7a9531534f7da2e4c303d8a318a72\n\
          \                1c3c0c95956809532fcf0e2449a6b525\n\
          \                b16aedf5aa0de657ba637b39"
        ~a:"feedfacedeadbeeffeedfacedeadbeef\n                abaddad2"
        ~nonce:"cafebabefacedbaddecaf888"
        ~c:
          "42831ec2217774244b7221b784d0d49c\n\
          \                e3aa212f2c02a4e035c17e2329aca12e\n\
          \                21d514b25466931c7d8f6a5aac84aa05\n\
          \                1ba30b396a0aac973d58e091"
        ~t:"5bc94fbc3221a5db94fae95ae7121a47"
    ; case
        ~key:"feffe9928665731c6d6a8f9467308308"
        ~p:
          "d9313225f88406e5a55909c5aff5269a\n\
          \                86a7a9531534f7da2e4c303d8a318a72\n\
          \                1c3c0c95956809532fcf0e2449a6b525\n\
          \                b16aedf5aa0de657ba637b39"
        ~a:"feedfacedeadbeeffeedfacedeadbeef\n                abaddad2"
        ~nonce:"cafebabefacedbad"
        ~c:
          "61353b4c2806934a777ff51fa22a4755\n\
          \                699b2a714fcdc6f83766e5f97b6c7423\n\
          \                73806900e49f24b22b097544d4896b42\n\
          \                4989b5e1ebac0f07c23f4598"
        ~t:"3612d2e79e3b0785561be14aaca2fccb"
    ; case
        ~key:"feffe9928665731c6d6a8f9467308308"
        ~p:
          "d9313225f88406e5a55909c5aff5269a\n\
          \                86a7a9531534f7da2e4c303d8a318a72\n\
          \                1c3c0c95956809532fcf0e2449a6b525\n\
          \                b16aedf5aa0de657ba637b39"
        ~a:"feedfacedeadbeeffeedfacedeadbeef\n                abaddad2"
        ~nonce:
          "9313225df88406e555909c5aff5269aa\n\
          \                6a7a9538534f7da1e4c303d2a318a728\n\
          \                c3c0c95156809539fcf0e2429a6b5254\n\
          \                16aedbf5a0de6a57a637b39b"
        ~c:
          "8ce24998625615b603a033aca13fb894\n\
          \                be9112a5c3a211a8ba262a3cca7e2ca7\n\
          \                01e4a9a4fba43c90ccdcb281d48c7c6f\n\
          \                d62875d2aca417034c34aee5"
        ~t:"619cc5aefffe0bfa462af43c1699d050"
    ; case
        ~key:
          "feffe9928665731c6d6a8f9467308308\n                feffe9928665731c"
        ~p:
          "d9313225f88406e5a55909c5aff5269a\n\
          \                86a7a9531534f7da2e4c303d8a318a72\n\
          \                1c3c0c95956809532fcf0e2449a6b525\n\
          \                b16aedf5aa0de657ba637b39"
        ~a:"feedfacedeadbeeffeedfacedeadbeef\n                abaddad2"
        ~nonce:"cafebabefacedbaddecaf888"
        ~c:
          "3980ca0b3c00e841eb06fac4872a2757\n\
          \                859e1ceaa6efd984628593b40ca1e19c\n\
          \                7d773d00c144c525ac619d18c84a3f47\n\
          \                18e2448b2fe324d9ccda2710"
        ~t:"2519498e80f1478f37ba55bd6d27618c"
    ; case
        ~key:
          "feffe9928665731c6d6a8f9467308308\n\
          \                feffe9928665731c6d6a8f9467308308"
        ~p:
          "d9313225f88406e5a55909c5aff5269a\n\
          \                86a7a9531534f7da2e4c303d8a318a72\n\
          \                1c3c0c95956809532fcf0e2449a6b525\n\
          \                b16aedf5aa0de657ba637b39"
        ~a:"feedfacedeadbeeffeedfacedeadbeef\n                abaddad2"
        ~nonce:
          "9313225df88406e555909c5aff5269aa\n\
          \                6a7a9538534f7da1e4c303d2a318a728\n\
          \                c3c0c95156809539fcf0e2429a6b5254\n\
          \                16aedbf5a0de6a57a637b39b"
        ~c:
          "5a8def2f0c9e53f1f75d7853659e2a20\n\
          \                eeb2b22aafde6419a058ab4f6f746bf4\n\
          \                0fc0c3b780f244452da3ebf1c5d82cde\n\
          \                a2418997200ef82e44ae7e3f"
        ~t:"a44a8266ee1c8eb0c8b5d4cf5ae9f19a"
    ; case
        ~key:"00000000000000000000000000000000" (* large GHASH batch *)
        ~p:""
        ~a:
          "f0f0f0f0f0f0f0f00f0f0f0f0f0f0f0f\n\
          \                e0e0e0e0e0e0e0e00e0e0e0e0e0e0e0e\n\
          \                d0d0d0d0d0d0d0d00d0d0d0d0d0d0d0d\n\
          \                c0c0c0c0c0c0c0c00c0c0c0c0c0c0c0c\n\
          \                b0b0b0b0b0b0b0b00b0b0b0b0b0b0b0b\n\
          \                a0a0a0a0a0a0a0a00a0a0a0a0a0a0a0a\n\
          \                90909090909090900909090909090909\n\
          \                80808080808080800808080808080808\n\
          \                70707070707070700707070707070707\n\
          \                60606060606060600606060606060606\n\
          \                50505050505050500505050505050505\n\
          \                40404040404040400404040404040404\n\
          \                30303030303030300303030303030303\n\
          \                20202020202020200202020202020202\n\
          \                10101010101010100101010101010101\n\
          \                00000000000000000000000000000000\n\
          \                ff"
        ~nonce:"000000000000000000000000"
        ~c:""
        ~t:"9bfdb8fdac1be65739780c41703c0fb6"
    ; case
        ~key:"00000000000000000000000000000002" (* ctr rollover *)
        ~nonce:"3222415d"
        ~p:
          "deadbeefdeadbeefdeadbeefdeadbeef\n\
          \                deadbeefdeadbeefdeadbeefdeadbeef\n\
          \                deadbeef"
        ~a:""
        ~c:
          "42627ce3de61b5c105c7f01629c031c1\n\
          \                b890bb273b6b6bc26b56c801f87fa95c\n\
          \                a8b37503"
        ~t:"3631cbe44782713b93b1c7d93c3c8638"
    ]

(* (* from SP800-38C_updated-July20_2007.pdf appendix C *) let ccm_cases = let
   open Cipher_block.AES.CCM in let case ~key ~p ~a ~nonce ~c ~maclen =
   (of_secret ~maclen (vx key), vx p, vx a, vx nonce, vx c) in

   let check (key, p, adata, nonce, c) () = let cip = authenticate_encrypt ~key
   ~nonce ~adata p in assert_oct_equal ~msg:"encrypt" c cip ; match
   authenticate_decrypt ~key ~nonce ~adata c with | Some x -> assert_oct_equal
   ~msg:"decrypt" p x | None -> Alcotest.fail "CCM decryption broken" in

   cases_of check [

   case ~key: "404142434445464748494a4b4c4d4e4f" ~p: "20212223" ~a:
   "0001020304050607" ~nonce: "10111213141516" ~c: "7162015b4dac255d" ~maclen: 4
   ; case ~key: "40414243 44454647 48494a4b 4c4d4e4f" ~p: "20212223 24252627
   28292a2b 2c2d2e2f" ~a: "00010203 04050607 08090a0b 0c0d0e0f" ~nonce:
   "10111213 14151617" ~c: "d2a1f0e0 51ea5f62 081a7792 073d593d 1fc64fbf accd"
   ~maclen: 6 ; case ~key: "404142434445464748494a4b4c4d4e4f" ~p:
   "202122232425262728292a2b2c2d2e2f3031323334353637" ~a:
   "000102030405060708090a0b0c0d0e0f10111213" ~nonce: "101112131415161718191a1b"
   ~c: "e3b201a9f5b71a7a9b1ceaeccd97e70b6176aad9a4428aa5484392fbc1b09951"
   ~maclen: 8 ] *)

let ccm_regressions =
  let open AES.CCM16 in
  let no_vs_empty_ad () =
    (* as reported in https://github.com/mirleft/ocaml-nocrypto/issues/166 *)
    (* see RFC 3610 Section 2.1, AD of length 0 should be same as no AD *)
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "0001020304050607"
    and plaintext = "hello" in
    assert_oct_equal
      ~msg:"CCM no vs empty ad"
      (authenticate_encrypt ~key ~nonce plaintext)
      (authenticate_encrypt ~adata:"" ~key ~nonce plaintext)
  and short_nonce_enc () =
    (* as reported in https://github.com/mirleft/ocaml-nocrypto/issues/167 *)
    (* valid nonce sizes for CCM are 7..13 (L can be 2..8, nonce is 15 - L)*)
    (* see RFC3610 Section 2.1 *)
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = ""
    and plaintext = "hello" in
    Alcotest.check_raises
      "CCM with short nonce raises"
      (Invalid_argument "Tls_crypto: CCM: nonce length not between 7 and 13: 0")
      (fun () -> ignore @@ authenticate_encrypt ~key ~nonce plaintext)
  and short_nonce_enc2 () =
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "00"
    and plaintext = "hello" in
    Alcotest.check_raises
      "CCM with short nonce raises"
      (Invalid_argument "Tls_crypto: CCM: nonce length not between 7 and 13: 1")
      (fun () -> ignore @@ authenticate_encrypt ~key ~nonce plaintext)
  and short_nonce_enc3 () =
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "000102030405"
    and plaintext = "hello" in
    Alcotest.check_raises
      "CCM with short nonce raises"
      (Invalid_argument "Tls_crypto: CCM: nonce length not between 7 and 13: 6")
      (fun () -> ignore @@ authenticate_encrypt ~key ~nonce plaintext)
  and long_nonce_enc () =
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "000102030405060708090a0b0c0d"
    and plaintext = "hello" in
    Alcotest.check_raises
      "CCM with short nonce raises"
      (Invalid_argument "Tls_crypto: CCM: nonce length not between 7 and 13: 14")
      (fun () -> ignore @@ authenticate_encrypt ~key ~nonce plaintext)
  and long_message () =
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = String.make 13 '\x00'
    and plaintext = String.make (1 lsl 16) '\x00' in
    let exn =
      Invalid_argument
        "Tls_crypto: CCM: message length 65536 does not fit in 2 bytes"
    in
    Alcotest.check_raises
      "CCM encrypt of too long message raises"
      exn
      (fun () -> ignore @@ authenticate_encrypt ~key ~nonce plaintext);
    let dst = Bytes.create (String.length plaintext + tag_size) in
    Alcotest.check_raises
      "CCM encrypt_into of too long message raises"
      exn
      (fun () ->
         ignore
         @@ authenticate_encrypt_into
              ~key
              ~nonce
              plaintext
              ~src_off:0
              dst
              ~dst_off:0
              ~tag_off:(String.length plaintext)
              (String.length plaintext));
    let ciphertext = plaintext ^ String.make tag_size '\x00' in
    Alcotest.check_raises
      "CCM decrypt of too long message raises"
      exn
      (fun () -> ignore @@ authenticate_decrypt ~key ~nonce ciphertext);
    Alcotest.check_raises
      "CCM decrypt_into of too long message raises"
      exn
      (fun () ->
         ignore
         @@ authenticate_decrypt_into
              ~key
              ~nonce
              ciphertext
              ~src_off:0
              ~tag_off:(String.length plaintext)
              dst
              ~dst_off:0
              (String.length plaintext));
    Alcotest.check_raises
      "CCM unsafe_encrypt_into of too long message raises"
      exn
      (fun () ->
         ignore
         @@ unsafe_authenticate_encrypt_into
              ~key
              ~nonce
              plaintext
              ~src_off:0
              dst
              ~dst_off:0
              ~tag_off:(String.length plaintext)
              (String.length plaintext));
    Alcotest.check_raises
      "CCM unsafe_decrypt_into of too long message raises"
      exn
      (fun () ->
         ignore
         @@ unsafe_authenticate_decrypt_into
              ~key
              ~nonce
              ciphertext
              ~src_off:0
              ~tag_off:(String.length plaintext)
              dst
              ~dst_off:0
              (String.length plaintext))
  and enc_dec_empty_message () =
    (* as reported in https://github.com/mirleft/ocaml-nocrypto/issues/168 *)
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "0001020304050607"
    and adata = "hello"
    and p = "" in
    let cipher = authenticate_encrypt ~adata ~key ~nonce p in
    match authenticate_decrypt ~key ~nonce ~adata cipher with
    | Some x -> assert_oct_equal ~msg:"CCM decrypt of empty message" p x
    | None -> Alcotest.fail "decryption broken"
  and aligned_adata () =
    (* The two-byte length and 14-byte adata fill one block. *)
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "000102030405060708090a0b0c"
    and plaintext = ""
    and adata = vx "000102030405060708090a0b0c0d"
    and expected = vx "4c8deb839f1db3856356fe0c0956db30" in
    let cipher = authenticate_encrypt ~adata ~key ~nonce plaintext in
    assert_oct_equal ~msg:"CCM encrypt with aligned adata" expected cipher
  and long_adata () =
    let key = of_secret (vx "000102030405060708090a0b0c0d0e0f")
    and nonce = vx "0001020304050607"
    and plaintext = "hello"
    (* [adata] is greater than [1 lsl 16 - 1 lsl 8] *)
    and adata = String.make 65280 '\x00'
    and expected = vx "6592169e946f98973bc06d080f7c9dbb493a536f8a" in
    let cipher = authenticate_encrypt ~adata ~key ~nonce plaintext in
    assert_oct_equal ~msg:"CCM encrypt of >=65280 adata" expected cipher
  in
  let regr_tls =
    let key = of_secret (vx "063a 96fd 15f9 82d5  5aad 5bf9 d098 7546") in
    (* discovered while moving ocaml-tls to string *)
    let nonce = vx "81cd 4758 1880 9de0  c655 7c31"
    and adata = vx "1703 0300 17"
    and data = vx "0800 0002 0000 16"
    and expected =
      vx "94ca 065a c948 c5d6  92fd 5fab c850 0611  a07c 4f6e 0710 90"
    in
    let a () =
      let cipher = authenticate_encrypt ~adata ~key ~nonce data in
      assert_oct_equal ~msg:"TLS regression 0" expected cipher
    and b () =
      match authenticate_decrypt ~key ~nonce ~adata expected with
      | None -> Alcotest.fail "TLS regression 0, decrypt broken"
      | Some x -> assert_oct_equal ~msg:"TLS regression 0 decrypt" x data
    in
    let nonce = vx "81cd 4758 1880 9de0  c655 7c30"
    and adata = vx "1703 0302 85"
    and data =
      vx
        {|
0b00 0270 0000 026c  0002 6730 8202 6330
8201 cc02 0900 cb6c  4e84 4b58 a1d4 300d
|}
    and expected =
      vx
        {|
1e59 904e e6d5 c2ac  e538 78d7 e24f 6e46
6169 f8e2 d3dd 8b5d  788c 78ff ea9f e1d0
9885 ac1a c6d9 fb88  b66a 3a11 5ba5 6e7c
        |}
    in
    let c () =
      let cipher = authenticate_encrypt ~adata ~key ~nonce data in
      assert_oct_equal ~msg:"TLS regression 1" expected cipher
    and d () =
      match authenticate_decrypt ~key ~nonce ~adata expected with
      | None -> Alcotest.fail "TLS regression 1, decrypt broken"
      | Some x -> assert_oct_equal ~msg:"TLS regression 1 decrypt" x data
    in
    let data =
      vx
        {|
0b00 0270 0000 026c  0002 6730 8202 6330
8201 cc02 0900 cb6c  4e84 4b58 a1d4 300d
8201 cc02 0900
|}
    and expected =
      vx
        {|
1e59 904e e6d5 c2ac  e538 78d7 e24f 6e46
6169 f8e2 d3dd 8b5d  788c 78ff ea9f e1d0
7c8d 9993 6bfd cf76  9799 473b 58f4 ed69
d7a4 df7a 2d6b
      |}
    in
    let e () =
      let cipher = authenticate_encrypt ~adata ~key ~nonce data in
      assert_oct_equal ~msg:"TLS regression 2" expected cipher
    and f () =
      match authenticate_decrypt ~key ~nonce ~adata expected with
      | None -> Alcotest.fail "TLS regression 2, decrypt broken"
      | Some x -> assert_oct_equal ~msg:"TLS regression 2 decrypt" x data
    in
    let data =
      vx
        {|
0b00 0270 0000 026c  0002 6730 8202 6330
8201 cc02 0900 cb6c  4e84 4b58 a1d4 300d
0609 2a86 4886 f70d  0101 0505 0030 7631
0b30 0906 0355 0406  1302 4155 3113 3011
0603 5504 080c 0a53  6f6d 652d 5374 6174
6531 2130 1f06 0355  040a 0c18 496e 7465
726e 6574 2057 6964  6769 7473 2050 7479
204c 7464 3115 3013  0603 5504 030c 0c59
4f55 5220 4e41 4d45  2121 2131 1830 1606
092a 8648 86f7 0d01  0901 1609 6d65 4062
6172 2e64 6530 1e17  0d31 3430 3231 3732
3230 3834 355a 170d  3135 3032 3137 3232
3038 3435 5a30 7631  0b30 0906 0355 0406
1302 4155 3113 3011  0603 5504 080c 0a53
6f6d 652d 5374 6174  6531 2130 1f06 0355
040a 0c18 496e 7465  726e 6574 2057 6964
6769 7473 2050 7479  204c 7464 3115 3013
0603 5504 030c 0c59  4f55 5220 4e41 4d45
2121 2131 1830 1606  092a 8648 86f7 0d01
0901 1609 6d65 4062  6172 2e64 6530 819f
300d 0609 2a86 4886  f70d 0101 0105 0003
818d 0030 8189 0281  8100 b640 48de e6bc
2194 3da2 ab5e b6f8  d837 007f 417c 0fe3
3492 c3aa 2f55 3e4d  5e31 4346 89c2 6f2b
e68e 00d2 88b0 e3ab  f6fe 1188 45d9 4989
8512 f192 cbe4 9fd5  b083 1f01 cb2d 274d
b3a6 38f5 befb 3ce8  1ab6 b559 3934 4404
4fed d6ca 154f 76bf  bd52 5608 bb55 0a39
bbd2 ed12 e6d7 1f9f  84ba 21aa 5e21 8015
0267 1aab 049a f864  0da1 0203 0100 0130
0d06 092a 8648 86f7  0d01 0105 0500 0381
8100 8a38 669a 4896  9dc9 4729 6d44 2d7f
0320 82d2 db21 e537  4cdd 6ef6 e7cc 1da0
fde5 11ed 3c52 52f0  a673 dc68 9fdc 5fca
cc1b 85df e22b 7bef  2adb 56b5 3732 e981
1063 794d 6e23 9f8f  a267 215b a7a4 d3dc
e505 e799 ec5c 38cd  1c16 ee75 e0d5 a46b
8f4c 8e82 6505 6153  9a84 305d f19a 5a24
1be5 55f8 7083 4e09  4d41 cf9f 74b3 342e
8345 0000 16
        |}
    and expected =
      vx
        {|
1e59 904e e6d5 c2ac  e538 78d7 e24f 6e46
6169 f8e2 d3dd 8b5d  788c 78ff ea9f e1d0
f885 7f17 2a7b f163  d29e 0a8e 8636 418f
a9da 651b f2ba 36aa  a1a4 14d0 6a9a f991
0836 eb93 80b9 bbe2  1f20 98d9 be0b c16f
d58c c98d 4082 dadd  f575 57a4 43f7 af31
c1b7 1eeb 2590 a887  e31c 590a 7e56 798c
69aa 4576 fde6 63d2  1b62 d00d 98f6 4015
dae7 8454 b96a f7f9  774f f539 24bf efe6
4629 ee35 4c81 32d4  43df ffa9 17a2 6306
fd07 f9ab b462 2bcd  bb0a 3750 af1a 3525
66ad 6c67 b647 2ca7  d6b5 b13e ea34 d90d
5731 a599 e608 d037  bc77 40aa b305 84ad
8d78 43fc 7f55 70a2  fbbb 1b30 a14a 2f5f
b3c3 2584 1f9e 7f3f  3dfa 19e2 9539 a1be
ead8 e051 d847 915b  ed23 87ab 7082 7df4
71a0 e0a6 46db a780  1e7b fb98 dac4 0af1
c3eb 42d4 3a6c 3c71  f55a b377 e4de ff20
14d7 b47c 8743 f291  56f3 6d8c 45d1 7cb3
0321 e2cf 8ffd babf  a129 ea0d cc1b 7a0d
b1ec 448d 0e3b 4386  9cc2 2b5a 5569 2930
ea33 080e 9168 3696  b224 6238 34fc 3e25
7895 6af3 cd60 f3c8  6643 3d6f 5736 4e78
6aca 8b2d 1575 2d34  4533 79bd e27e 9c46
f9f4 be4a 2fe3 f377  3acf 7b6e e4f0 3eb0
ec85 95a6 ed04 2316  fe4e 2a54 25aa c40a
c464 4128 0e35 1003  9f5d abfa e8e9 dc73
f709 f29b f930 0bdc  d941 981b c5b3 8295
97a5 c7e9 481d ce99  c6b6 5dfb 672d 3fdb
38bb a6be d7f8 9863  345d c3a8 77f3 6b77
f309 5c3b b9df fa40  8d42 ff79 6724 23da
8f24 c9b0 e02d 4794  581f e185 32e6 94bb
5b6a 6d5c 3b80 4c83  a0d8 0b42 d575 4fc3
4353 a78d fdb5 003c  4f0b 437d 75fb 5886
a76a 35f5 892d a10b  ce33 3ce6 ffd9 f09c
7264 5b09 c50a 7013  344c 11a1 ab92 5728
43e1 bc8c 8c1b 3fad  4a02 25a9 cb96 5fd2
1962 4b0c b46b 9f8f  1225 b18c 2572 6297
c890 238f 22d6 2bb0  7678 568a 3c9b 75e5
b8fc 10f3 13c7 aa16  8165 a29c 67f1 46f4
6e44 8e84 f5
|}
    in
    let g () =
      let cipher = authenticate_encrypt ~adata ~key ~nonce data in
      assert_oct_equal ~msg:"TLS regression 3" expected cipher
    and h () =
      match authenticate_decrypt ~key ~nonce ~adata expected with
      | None -> Alcotest.fail "TLS regression 3, decrypt broken"
      | Some x -> assert_oct_equal ~msg:"TLS regression 3 decrypt" x data
    in
    [ a; b; c; d; e; f; g; h ]
  in
  [ no_vs_empty_ad
  ; short_nonce_enc
  ; short_nonce_enc2
  ; short_nonce_enc3
  ; long_nonce_enc
  ; long_message
  ; enc_dec_empty_message
  ; aligned_adata
  ; long_adata
  ]
  @ regr_tls

let gcm_regressions =
  let open AES.GCM in
  let msg = vx "000102030405060708090a0b0c0d0e0f" in
  let key = of_secret msg
  and nonce = "" in
  let nonce_zero_length_enc () =
    (* reported in https://github.com/mirleft/ocaml-nocrypto/issues/169 *)
    Alcotest.check_raises
      "GCM with nonce of length 0"
      (Invalid_argument "Tls_crypto: GCM: invalid nonce of length 0")
      (fun () -> ignore @@ authenticate_encrypt ~key ~nonce msg)
  and nonce_zero_length_dec () =
    Alcotest.check_raises
      "GCM with nonce of 0"
      (Invalid_argument "Tls_crypto: GCM: invalid nonce of length 0")
      (fun () -> ignore @@ authenticate_decrypt ~key ~nonce msg)
  in
  [ nonce_zero_length_enc; nonce_zero_length_dec ]

let chacha20_cases =
  let rfc8439_input =
    "Ladies and Gentlemen of the class of '99: If I could offer you only one \
     tip for the future, sunscreen would be it."
  in
  let rfc8439_test_2_8_2 () =
    let key =
      Chacha20.of_secret
        (vx "808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
    and adata = vx "50515253c0c1c2c3c4c5c6c7"
    and nonce = vx "0700000040 41424344454647"
    and output =
      vx
        {|
  d3 1a 8d 34 64 8e 60 db 7b 86 af bc 53 ef 7e c2
  a4 ad ed 51 29 6e 08 fe a9 e2 b5 a7 36 ee 62 d6
  3d be a4 5e 8c a9 67 12 82 fa fb 69 da 92 72 8b
  1a 71 de 0a 9e 06 0b 29 05 d6 a5 b6 7e cd 3b 36
  92 dd bd 7f 2d 77 8b 8c 98 03 ae e3 28 09 1b 58
  fa b3 24 e4 fa d6 75 94 55 85 80 8b 48 31 d7 bc
  3f f4 de f0 8e 4b 7a 9d e5 76 d2 65 86 ce c6 4b
  61 16
  1a e1 0b 59 4f 09 e2 6a 7e 90 2e cb d0 60 06 91|}
    in
    assert_oct_equal
      ~msg:"Chacha20/Poly1305 RFC 8439 2.8.2 encrypt"
      (Chacha20.authenticate_encrypt ~key ~nonce ~adata rfc8439_input)
      output;
    assert_oct_equal
      ~msg:"Chacha20/Poly1305 RFC 8439 2.8.2 decrypt"
      (match Chacha20.authenticate_decrypt ~key ~nonce ~adata output with
      | Some cs -> cs
      | None -> Alcotest.fail "Chacha20/poly1305 decryption broken")
      rfc8439_input
  in
  [ rfc8439_test_2_8_2 ]

let empty_cases () =
  let plain = ""
  and cipher = "" in
  Array.iter
    (fun key_size ->
       let key = DES.CBC.of_secret (String.make key_size '\x00')
       and iv = String.make DES.CBC.block_size '\x00' in
       assert_oct_equal
         ~msg:"DES CBC encrypt"
         cipher
         (DES.CBC.encrypt ~key ~iv plain);
       assert_oct_equal
         ~msg:"DES CBC decrypt"
         plain
         (DES.CBC.decrypt ~key ~iv cipher))
    DES.CBC.key_sizes;
  Array.iter
    (fun key_size ->
       let key = AES.CBC.of_secret (String.make key_size '\x00')
       and iv = String.make AES.CBC.block_size '\x00' in
       assert_oct_equal
         ~msg:"AES CBC encrypt"
         cipher
         (AES.CBC.encrypt ~key ~iv plain);
       assert_oct_equal
         ~msg:"AES CBC decrypt"
         plain
         (AES.CBC.decrypt ~key ~iv cipher))
    AES.CBC.key_sizes;
  let aead name (module A : AEAD) key_size nonce_size =
    let key = A.of_secret (String.make key_size '\x00')
    and nonce = String.make nonce_size '\x00' in
    let sealed = A.authenticate_encrypt ~key ~nonce plain in
    Alcotest.(check int) (name ^ " encrypt") A.tag_size (String.length sealed);
    Alcotest.(check (option string))
      (name ^ " decrypt")
      (Some plain)
      (A.authenticate_decrypt ~key ~nonce sealed)
  in
  Array.iter
    (fun key_size ->
       List.iter (aead "AES CCM16" (module AES.CCM16) key_size) [ 7; 8; 13 ])
    AES.CCM16.key_sizes;
  aead "Chacha20" (module Chacha20) 32 12

let aead_forged_tag =
  let nonce = String.make 12 '\x00'
  and secret = "let password = 42" in
  let len = String.length secret in
  let sentinel = String.make len '\x2a' in
  let forge blob =
    let b = Bytes.of_string blob in
    Bytes.set b len (Char.chr (Char.code (Bytes.get b len) lxor 1));
    Bytes.unsafe_to_string b
  in
  let gcm () =
    let key = AES.GCM.of_secret (String.make 32 '\x00') in
    let forged = forge (AES.GCM.authenticate_encrypt ~key ~nonce secret) in
    let dst = Bytes.of_string sentinel in
    let ok =
      AES.GCM.authenticate_decrypt_into
        ~key
        ~nonce
        forged
        ~src_off:0
        ~tag_off:len
        dst
        ~dst_off:0
        len
    in
    Alcotest.(check bool) "GCM forged tag rejected" false ok;
    Alcotest.(check string)
      "GCM dst untouched on forgery"
      sentinel
      (Bytes.to_string dst)
  and chacha () =
    let key = Chacha20.of_secret (String.make 32 '\x00') in
    let forged = forge (Chacha20.authenticate_encrypt ~key ~nonce secret) in
    let dst = Bytes.of_string sentinel in
    let ok =
      Chacha20.authenticate_decrypt_into
        ~key
        ~nonce
        forged
        ~src_off:0
        ~tag_off:len
        dst
        ~dst_off:0
        len
    in
    Alcotest.(check bool) "Chacha20 forged tag rejected" false ok;
    Alcotest.(check string)
      "Chacha20 dst untouched on forgery"
      sentinel
      (Bytes.to_string dst)
  and ccm () =
    let key = AES.CCM16.of_secret (vx "000102030405060708090a0b0c0d0e0f") in
    let forged = forge (AES.CCM16.authenticate_encrypt ~key ~nonce secret) in
    let dst = Bytes.of_string sentinel in
    let ok =
      AES.CCM16.authenticate_decrypt_into
        ~key
        ~nonce
        forged
        ~src_off:0
        ~tag_off:len
        dst
        ~dst_off:0
        len
    in
    Alcotest.(check bool) "AES CCM forged tag rejected" false ok;
    Alcotest.(check string)
      "AES CCM dst zeroed on forgery"
      (String.make len '\000')
      (Bytes.to_string dst)
  in
  [ gcm; chacha; ccm ]

let unaligned_dst =
  let len = 203 in
  let msg = String.init len (fun i -> Char.chr (i land 0xff)) in
  let chacha off () =
    let key = Chacha20.of_secret (String.make 32 '\x01')
    and nonce = String.make 12 '\x02' in
    let dst = Bytes.make (off + len + Chacha20.tag_size) '\x00' in
    Chacha20.authenticate_encrypt_into
      ~key
      ~nonce
      msg
      ~src_off:0
      dst
      ~dst_off:off
      ~tag_off:(off + len)
      len;
    assert_oct_equal
      ~msg:"Chacha20 unaligned dst"
      (Chacha20.authenticate_encrypt ~key ~nonce msg)
      (Bytes.sub_string dst off (len + Chacha20.tag_size))
  and xor off () =
    let other = String.make len '\xa5' in
    let dst = Bytes.make (off + len) '\x00' in
    Bytes.blit_string other 0 dst off len;
    Uncommon.unsafe_xor_into msg ~src_off:0 dst ~dst_off:off len;
    assert_oct_equal
      ~msg:"xor unaligned dst"
      (Uncommon.xor msg other)
      (Bytes.sub_string dst off len)
  and gcm off () =
    let key = AES.GCM.of_secret (String.make 16 '\x01')
    and nonce = String.make 12 '\x02' in
    let dst = Bytes.make (off + len + AES.GCM.tag_size) '\x00' in
    AES.GCM.authenticate_encrypt_into
      ~key
      ~nonce
      msg
      ~src_off:0
      dst
      ~dst_off:off
      ~tag_off:(off + len)
      len;
    assert_oct_equal
      ~msg:"AES-GCM unaligned dst"
      (AES.GCM.authenticate_encrypt ~key ~nonce msg)
      (Bytes.sub_string dst off (len + AES.GCM.tag_size))
  in
  List.concat_map (fun off -> [ chacha off; xor off; gcm off ]) [ 1; 3; 5 ]

let invalid_arg_messages =
  let raises msg f () =
    Alcotest.check_raises msg (Invalid_argument msg) (fun () -> ignore (f ()))
  in
  let aes_key_length () = AES.GCM.of_secret "short" in
  let aes = "Tls_crypto: AES.of_secret: key length 5" in
  let other_domain () =
    Domain.join (Domain.spawn (raises aes aes_key_length));
    raises aes aes_key_length ()
  and chacha_key =
    raises
      "Tls_crypto: Chacha20.of_secret: key length 16 (must be 32 bytes)"
      (fun () -> Chacha20.of_secret (String.make 16 '\x00'))
  and chacha_nonce seal_or_open =
    raises "Tls_crypto: Chacha20: nonce length 8 (must be 12 bytes)" (fun () ->
      let key = Chacha20.of_secret (String.make 32 '\x00') in
      seal_or_open ~key ~nonce:(String.make 8 '\x00') (String.make 16 '\x00'))
  in
  [ other_domain
  ; chacha_key
  ; chacha_nonce (fun ~key ~nonce s ->
      ignore (Chacha20.authenticate_encrypt ~key ~nonce s))
  ; chacha_nonce (fun ~key ~nonce s ->
      ignore (Chacha20.authenticate_decrypt ~key ~nonce s))
  ]

let aead_trailer =
  let check (type k) (module C : AEAD with type key = k) ksize () =
    let st = Random.State.make [| ksize |] in
    let rnd n = String.init n (fun _ -> Char.chr (Random.State.int st 256)) in
    List.iter
      (fun len ->
         let key = C.of_secret (rnd ksize) in
         let nonce = rnd 12
         and adata = rnd 5
         and msg = rnd len
         and trailer = Random.State.int st 256
         and src_off = Random.State.int st 17
         and dst_off = Random.State.int st 17 in
         let src = rnd src_off ^ msg ^ rnd 3 in
         let dst = Bytes.of_string (rnd (dst_off + len + 1 + C.tag_size + 3)) in
         let tail = Bytes.sub_string dst (dst_off + len + 1 + C.tag_size) 3 in
         C.authenticate_encrypt_trailer_into
           ~key
           ~nonce
           ~adata
           src
           ~src_off
           ~trailer
           dst
           ~dst_off
           ~tag_off:(dst_off + len + 1)
           len;
         let inner = msg ^ String.make 1 (Char.chr trailer) in
         let msg = Printf.sprintf "len %d" len in
         assert_oct_equal
           ~msg
           (C.authenticate_encrypt ~key ~nonce ~adata inner)
           (Bytes.sub_string dst dst_off (len + 1 + C.tag_size));
         assert_oct_equal
           ~msg:(msg ^ " untouched")
           tail
           (Bytes.sub_string dst (dst_off + len + 1 + C.tag_size) 3))
      [ 0; 1; 15; 16; 17; 63; 64; 65; 255; 256; 257; 1023; 16383; 16384 ]
  in
  [ check (module AES.GCM) 16
  ; check (module AES.GCM) 32
  ; check (module AES.CCM16) 16
  ; check (module Chacha20) 32
  ]

let suite =
  [ "3DES-CBC", numbered des_cbc_cases
  ; "AES-CBC SP 300-38A", numbered aes_cbc_cases
  ; "AES-GCM", numbered gcm_cases
  ; (* "AES-CCM", numbered ccm_cases ; *)
    "AES-CCM-REGRESSION", numbered ccm_regressions
  ; "AES-GCM-REGRESSION", numbered gcm_regressions
  ; "Chacha20", numbered chacha20_cases
  ; "empty", [ Alcotest.test_case "empty" `Quick empty_cases ]
  ; "AEAD-forged-tag", numbered aead_forged_tag
  ; "AEAD trailer", numbered aead_trailer
  ; "unaligned dst", numbered unaligned_dst
  ; "invalid_arg messages", numbered invalid_arg_messages
  ]
