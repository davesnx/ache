external chacha_impl : unit -> int = "ache_mc_chacha20_poly1305_impl"
external cpu_level : unit -> int = "ache_test_chacha_cpu"

module Ours = Tls_crypto.Chacha20
module Ref = Mirage_crypto.Chacha20

let failures = ref 0
let cases = ref 0

let fail fmt =
  Printf.ksprintf
    (fun s ->
       incr failures;
       if !failures <= 20 then prerr_endline s)
    fmt

let random_string st n =
  String.init n (fun _ -> Char.chr (Random.State.int st 256))

let flip st s =
  let b = Bytes.of_string s in
  let i = Random.State.int st (Bytes.length b) in
  let bit = 1 lsl Random.State.int st 8 in
  Bytes.set b i (Char.chr (Char.code (Bytes.get b i) lxor bit));
  Bytes.unsafe_to_string b

let lengths =
  let around =
    List.concat_map
      (fun m ->
         List.concat_map
           (fun k -> List.init 35 (fun d -> (k * m) + d - 17))
           [ 1; 2; 3; 4; 5; 7; 8; 9 ])
      [ 16; 64; 128; 256; 512; 1024; 4096; 16384 ]
  in
  List.init 600 Fun.id
  @ around
  @ [ 16384 + 256; 16384 + 17; 65536; 65536 + 15; 65536 + 16; 69999; 70000 ]
  |> List.filter (fun n -> n >= 0 && n <= 70000)
  |> List.sort_uniq compare

let check_trailer st ~ours ~theirs ~nonce ~adata msg ctx =
  let len = String.length msg in
  let trailer = Random.State.int st 256 in
  let src_off = Random.State.int st 40 in
  let src = random_string st src_off ^ msg ^ random_string st 7 in
  let dst_off = Random.State.int st 40 in
  let tag_off =
    if Random.State.bool st
    then dst_off + len + 1
    else dst_off + len + 1 + Random.State.int st 20
  in
  let fill = random_string st (tag_off + 16 + Random.State.int st 9) in
  let d_ref = Bytes.of_string fill
  and d_ours = Bytes.of_string fill in
  let inner = msg ^ String.make 1 (Char.chr trailer) in
  Ref.authenticate_encrypt_into
    ~key:theirs
    ~nonce
    ~adata
    inner
    ~src_off:0
    d_ref
    ~dst_off
    ~tag_off
    (len + 1);
  Ours.authenticate_encrypt_trailer_into
    ~key:ours
    ~nonce
    ~adata
    src
    ~src_off
    ~trailer
    d_ours
    ~dst_off
    ~tag_off
    len;
  if not (Bytes.equal d_ref d_ours)
  then fail "encrypt_trailer_into differs: %s trailer %d" ctx trailer;
  let sealed =
    Bytes.sub_string d_ours dst_off (len + 1)
    ^ Bytes.sub_string d_ours tag_off 16
  in
  match Ours.authenticate_decrypt ~key:ours ~nonce ~adata sealed with
  | Some m when m = inner -> ()
  | Some _ -> fail "encrypt_trailer_into round trip wrong plaintext: %s" ctx
  | None -> fail "encrypt_trailer_into round trip rejected: %s" ctx

let check_case st len =
  incr cases;
  let secret = random_string st 32 in
  let nonce = random_string st 12 in
  let alen = if Random.State.bool st then Random.State.int st 65 else 13 in
  let adata = random_string st alen in
  let msg = random_string st len in
  let ours = Ours.of_secret secret
  and theirs = Ref.of_secret secret in
  let ctx = Printf.sprintf "aad %d len %d" alen len in
  let c_ref = Ref.authenticate_encrypt ~key:theirs ~nonce ~adata msg in
  let c_ours = Ours.authenticate_encrypt ~key:ours ~nonce ~adata msg in
  if c_ref <> c_ours then fail "encrypt differs: %s" ctx;
  check_trailer st ~ours ~theirs ~nonce ~adata msg ctx;
  let c_ref_noad = Ref.authenticate_encrypt ~key:theirs ~nonce msg in
  if c_ref_noad <> Ours.authenticate_encrypt ~key:ours ~nonce msg
  then fail "encrypt without adata differs: %s" ctx;
  let src_off = Random.State.int st 40 in
  let src = random_string st src_off ^ msg ^ random_string st 7 in
  let dst_off = Random.State.int st 40 in
  let tag_off =
    if Random.State.bool st
    then dst_off + len
    else dst_off + len + Random.State.int st 20
  in
  let size = tag_off + 16 + Random.State.int st 9 in
  let fill = random_string st size in
  let d_ref = Bytes.of_string fill
  and d_ours = Bytes.of_string fill in
  Ref.authenticate_encrypt_into
    ~key:theirs
    ~nonce
    ~adata
    src
    ~src_off
    d_ref
    ~dst_off
    ~tag_off
    len;
  Ours.authenticate_encrypt_into
    ~key:ours
    ~nonce
    ~adata
    src
    ~src_off
    d_ours
    ~dst_off
    ~tag_off
    len;
  if not (Bytes.equal d_ref d_ours) then fail "encrypt_into differs: %s" ctx;
  let d_ours2 = Bytes.of_string fill in
  Ours.unsafe_authenticate_encrypt_into
    ~key:ours
    ~nonce
    ~adata
    src
    ~src_off
    d_ours2
    ~dst_off
    ~tag_off
    len;
  if not (Bytes.equal d_ref d_ours2)
  then fail "unsafe_encrypt_into differs: %s" ctx;
  (match Ours.authenticate_decrypt ~key:ours ~nonce ~adata c_ref with
  | Some m when m = msg -> ()
  | Some _ -> fail "decrypt wrong plaintext: %s" ctx
  | None -> fail "decrypt rejected: %s" ctx);
  let enc = Bytes.unsafe_to_string d_ref in
  let out_off = Random.State.int st 40 in
  let out_fill = random_string st (out_off + len + Random.State.int st 9) in
  let run f =
    let out = Bytes.of_string out_fill in
    let ok = f out in
    ok, out
  in
  let dec_ref enc adata out =
    Ref.authenticate_decrypt_into
      ~key:theirs
      ~nonce
      ~adata
      enc
      ~src_off:dst_off
      ~tag_off
      out
      ~dst_off:out_off
      len
  and dec_ours enc adata out =
    Ours.authenticate_decrypt_into
      ~key:ours
      ~nonce
      ~adata
      enc
      ~src_off:dst_off
      ~tag_off
      out
      ~dst_off:out_off
      len
  and dec_unsafe enc adata out =
    Ours.unsafe_authenticate_decrypt_into
      ~key:ours
      ~nonce
      ~adata
      enc
      ~src_off:dst_off
      ~tag_off
      out
      ~dst_off:out_off
      len
  in
  let ok_ref, out_ref = run @@ dec_ref enc adata in
  let ok_ours, out_ours = run @@ dec_ours enc adata in
  if not ok_ref then fail "reference rejected its own output: %s" ctx;
  if ok_ref <> ok_ours || not (Bytes.equal out_ref out_ours)
  then fail "decrypt_into differs: %s" ctx;
  if Bytes.sub_string out_ours out_off len <> msg
  then fail "decrypt_into wrong plaintext: %s" ctx;
  let ok_u, out_u = run @@ dec_unsafe enc adata in
  if (not ok_u) || not (Bytes.equal out_ref out_u)
  then fail "unsafe_decrypt_into differs: %s" ctx;
  let tamper =
    match Random.State.int st (if alen > 0 then 3 else 2) with
    | 0 when len > 0 ->
      `Body
        (Bytes.unsafe_to_string
           (let b = Bytes.of_string enc in
            let i = dst_off + Random.State.int st len in
            Bytes.set
              b
              i
              (Char.chr
                 (Char.code (Bytes.get b i) lxor (1 lsl Random.State.int st 8)));
            b))
    | 2 -> `Adata (flip st adata)
    | _ ->
      `Body
        (Bytes.unsafe_to_string
           (let b = Bytes.of_string enc in
            let i = tag_off + Random.State.int st 16 in
            Bytes.set
              b
              i
              (Char.chr
                 (Char.code (Bytes.get b i) lxor (1 lsl Random.State.int st 8)));
            b))
  in
  let enc', adata' =
    match tamper with `Body e -> e, adata | `Adata a -> enc, a
  in
  let ok_ref, out_ref = run @@ dec_ref enc' adata' in
  let ok_ours, out_ours = run @@ dec_ours enc' adata' in
  if ok_ref || ok_ours then fail "forgery accepted: %s" ctx;
  if not (Bytes.equal out_ref out_ours && Bytes.to_string out_ours = out_fill)
  then fail "dst written on forgery: %s" ctx;
  let ok_u, out_u = run @@ dec_unsafe enc' adata' in
  if ok_u || Bytes.to_string out_u <> out_fill
  then fail "unsafe forgery accepted or dst written: %s" ctx;
  let full = String.sub enc dst_off len ^ String.sub enc tag_off 16 in
  match
    ( Ours.authenticate_decrypt ~key:ours ~nonce ~adata (flip st full)
    , Ref.authenticate_decrypt ~key:theirs ~nonce ~adata (flip st full) )
  with
  | None, None -> ()
  | _ -> fail "authenticate_decrypt accepted a flipped input: %s" ctx

let check_negative_length () =
  let key = Ours.of_secret (String.make 32 'k') in
  let nonce = String.make 12 'n' in
  let src = String.make 64 's' in
  let dst = Bytes.make 64 'd' in
  let rejected f =
    match f () with exception Invalid_argument _ -> true | (_ : bool) -> false
  in
  if
    not
      (rejected (fun () ->
         Ours.unsafe_authenticate_encrypt_into
           ~key
           ~nonce
           src
           ~src_off:0
           dst
           ~dst_off:0
           ~tag_off:48
           (-1);
         true))
  then fail "unsafe_authenticate_encrypt_into accepted a negative length";
  if
    not
      (rejected (fun () ->
         Ours.unsafe_authenticate_decrypt_into
           ~key
           ~nonce
           src
           ~src_off:0
           ~tag_off:48
           dst
           ~dst_off:0
           (-1)))
  then fail "unsafe_authenticate_decrypt_into accepted a negative length"

let vx s =
  let s = String.concat "" (String.split_on_char ' ' s) in
  let s = String.concat "" (String.split_on_char '\n' s) in
  String.init
    (String.length s / 2)
    (fun i -> Char.chr (int_of_string ("0x" ^ String.sub s (2 * i) 2)))

let check_rfc8439_2_8_2 () =
  let key =
    Ours.of_secret
      (vx "808182838485868788898a8b8c8d8e8f909192939495969798999a9b9c9d9e9f")
  and adata = vx "50515253c0c1c2c3c4c5c6c7"
  and nonce = vx "070000004041424344454647"
  and msg =
    "Ladies and Gentlemen of the class of '99: If I could offer you only one \
     tip for the future, sunscreen would be it."
  and sealed =
    vx
      {|d3 1a 8d 34 64 8e 60 db 7b 86 af bc 53 ef 7e c2
        a4 ad ed 51 29 6e 08 fe a9 e2 b5 a7 36 ee 62 d6
        3d be a4 5e 8c a9 67 12 82 fa fb 69 da 92 72 8b
        1a 71 de 0a 9e 06 0b 29 05 d6 a5 b6 7e cd 3b 36
        92 dd bd 7f 2d 77 8b 8c 98 03 ae e3 28 09 1b 58
        fa b3 24 e4 fa d6 75 94 55 85 80 8b 48 31 d7 bc
        3f f4 de f0 8e 4b 7a 9d e5 76 d2 65 86 ce c6 4b
        61 16 1a e1 0b 59 4f 09 e2 6a 7e 90 2e cb d0 60 06 91|}
  in
  incr cases;
  if Ours.authenticate_encrypt ~key ~nonce ~adata msg <> sealed
  then fail "RFC 8439 2.8.2: seal differs";
  if Ours.authenticate_decrypt ~key ~nonce ~adata sealed <> Some msg
  then fail "RFC 8439 2.8.2: open differs"

let chosen_lengths =
  [ 0
  ; 1
  ; 15
  ; 16
  ; 17
  ; 63
  ; 64
  ; 65
  ; 127
  ; 128
  ; 129
  ; 255
  ; 256
  ; 257
  ; 511
  ; 512
  ; 513
  ; 1023
  ; 1024
  ; 1025
  ; 2048
  ; 4095
  ; 4096
  ; 4097
  ; 16384
  ; 16385
  ]

let patterns =
  [ ("0xff", fun _ -> '\xff')
  ; ("0x00", fun _ -> '\x00')
  ; ("0xff/0x00 bytes", fun i -> if i land 1 = 0 then '\xff' else '\x00')
  ; ("0xff/0x00 blocks", fun i -> if i land 16 = 0 then '\xff' else '\x00')
  ; ( "0xff blocks ending 0x03"
    , fun i -> if i land 15 = 15 then '\x03' else '\xff' )
  ]

let check_in_place ~key ~ref_key ~nonce ~adata msg ctx =
  let len = String.length msg
  and off = 3 in
  let expect = Ref.authenticate_encrypt ~key:ref_key ~nonce ~adata msg in
  let b = Bytes.make (off + len + 16 + 5) '\x5a' in
  Bytes.blit_string msg 0 b off len;
  Ours.authenticate_encrypt_into
    ~key
    ~nonce
    ~adata
    (Bytes.unsafe_to_string b)
    ~src_off:off
    b
    ~dst_off:off
    ~tag_off:(off + len)
    len;
  if Bytes.sub_string b off (len + 16) <> expect
  then fail "in-place seal differs: %s" ctx;
  let ok =
    Ours.authenticate_decrypt_into
      ~key
      ~nonce
      ~adata
      (Bytes.unsafe_to_string b)
      ~src_off:off
      ~tag_off:(off + len)
      b
      ~dst_off:off
      len
  in
  if (not ok) || Bytes.sub_string b off len <> msg
  then fail "in-place open failed: %s" ctx

let check_chosen st =
  let secret = random_string st 32
  and nonce = random_string st 12 in
  let key = Ours.of_secret secret
  and ref_key = Ref.of_secret secret in
  let adatas =
    [ ""; String.make 13 '\xff'; String.make 64 '\xff'; random_string st 13 ]
  in
  List.iter
    (fun (pname, f) ->
       List.iter
         (fun len ->
            let ct = String.init len f in
            let msg = Ref.crypt ~key:ref_key ~nonce ~ctr:1L ct in
            List.iter
              (fun adata ->
                 incr cases;
                 let ctx =
                   Printf.sprintf
                     "%s ciphertext len %d aad %d"
                     pname
                     len
                     (String.length adata)
                 in
                 let sealed =
                   Ref.authenticate_encrypt ~key:ref_key ~nonce ~adata msg
                 in
                 if String.sub sealed 0 len <> ct
                 then fail "chosen ciphertext not reproduced: %s" ctx;
                 if
                   Ours.authenticate_decrypt ~key ~nonce ~adata sealed
                   <> Some msg
                 then fail "open of chosen ciphertext: %s" ctx;
                 if Ours.authenticate_encrypt ~key ~nonce ~adata msg <> sealed
                 then fail "seal to chosen ciphertext: %s" ctx;
                 if
                   Ours.authenticate_decrypt ~key ~nonce ~adata (flip st sealed)
                   <> None
                 then fail "forgery of chosen ciphertext accepted: %s" ctx;
                 check_in_place ~key ~ref_key ~nonce ~adata msg ctx)
              adatas)
         chosen_lengths)
    patterns

let () =
  let name = function 2 -> "avx512" | 1 -> "avx2" | _ -> "generic" in
  let rank = function
    | "generic" -> Some 0
    | "avx2" -> Some 1
    | "avx512" -> Some 2
    | _ -> None
  in
  let path = name (chacha_impl ()) in
  (match Option.bind (Sys.getenv_opt "ACHE_TLS_CRYPTO_CHACHA") rank with
  | Some want when want > cpu_level () ->
    Printf.printf
      "chacha20-poly1305 differential: skipped, path %s needs CPU support this \
       host lacks (best path: %s)\n"
      (name want)
      (name (cpu_level ()));
    exit 0
  | Some want when name want <> path ->
    Printf.printf
      "chacha20-poly1305 differential: path %s required, but path %s is active\n"
      (name want)
      path;
    exit 1
  | _ -> ());
  check_negative_length ();
  let seed =
    match Sys.getenv_opt "CHACHA_DIFF_SEED" with
    | Some s -> int_of_string s
    | None -> 0x5eed
  in
  let rounds =
    match Sys.getenv_opt "CHACHA_DIFF_ROUNDS" with
    | Some s -> int_of_string s
    | None -> 2
  in
  let st = Random.State.make [| seed |] in
  for _ = 1 to rounds do
    List.iter (check_case st) lengths
  done;
  for _ = 1 to 300 do
    check_case st (Random.State.int st 70001)
  done;
  check_rfc8439_2_8_2 ();
  check_chosen st;
  Printf.printf
    "chacha20-poly1305 differential (%s): %d cases, %d failures\n"
    path
    !cases
    !failures;
  if !failures > 0 then exit 1
