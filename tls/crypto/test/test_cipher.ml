open Tls_crypto
open Test_common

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
  let plain = "" in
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
    (fun key_size -> aead "AES GCM" (module AES.GCM) key_size 12)
    AES.GCM.key_sizes;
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
  in
  [ gcm; chacha ]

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
  ; check (module Chacha20) 32
  ]

let suite =
  [ "AES-GCM", numbered gcm_cases
  ; "AES-GCM-REGRESSION", numbered gcm_regressions
  ; "Chacha20", numbered chacha20_cases
  ; "empty", [ Alcotest.test_case "empty" `Quick empty_cases ]
  ; "AEAD-forged-tag", numbered aead_forged_tag
  ; "AEAD trailer", numbered aead_trailer
  ; "unaligned dst", numbered unaligned_dst
  ; "invalid_arg messages", numbered invalid_arg_messages
  ]
