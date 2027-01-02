external gcm_impl : unit -> int = "ache_mc_gcm_impl"

module Ours = Tls_crypto.AES.GCM
module Ref = Mirage_crypto.AES.GCM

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

let nonce_length st =
  match Random.State.int st 8 with
  | 0 -> List.nth [ 1; 8; 11; 13; 16; 17; 32; 64 ] (Random.State.int st 8)
  | _ -> 12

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
  let ksize = List.nth [ 16; 24; 32 ] (Random.State.int st 3) in
  let secret = random_string st ksize in
  let nonce = random_string st (nonce_length st) in
  let alen = if Random.State.bool st then Random.State.int st 65 else 13 in
  let adata = random_string st alen in
  let msg = random_string st len in
  let ours = Ours.of_secret secret
  and theirs = Ref.of_secret secret in
  let ctx =
    Printf.sprintf
      "key %d nonce %d aad %d len %d"
      ksize
      (String.length nonce)
      alen
      len
  in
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
  let key = Ours.of_secret (String.make 16 'k') in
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

let check_key_setup_cost () =
  let n = 1000 in
  let t0 = Sys.time () in
  for i = 1 to n do
    ignore
      (Sys.opaque_identity
         (Ours.of_secret (String.make 16 (Char.chr (i land 255)))))
  done;
  let us = (Sys.time () -. t0) *. 1e6 /. float_of_int n in
  if us > 100. then fail "GCM key setup costs %.1f us per key" us

(* The reference uses its own acceleration, which it has only on x86-64. *)
let report_speed () =
  let key = String.make 16 'k'
  and nonce = String.make 12 'n'
  and msg = String.make 16384 'm' in
  let speed f =
    let n = 400 in
    let t0 = Sys.time () in
    for _ = 1 to n do
      ignore (Sys.opaque_identity (f msg))
    done;
    float_of_int (n * 16384) /. 1e6 /. (Sys.time () -. t0)
  in
  let ours = Ours.of_secret key
  and theirs = Ref.of_secret key in
  Printf.printf
    "AES-128-GCM, 16 KiB: %.0f MB/s, mirage-crypto %.0f MB/s\n"
    (speed (Ours.authenticate_encrypt ~key:ours ~nonce))
    (speed (Ref.authenticate_encrypt ~key:theirs ~nonce))

let () =
  check_negative_length ();
  check_key_setup_cost ();
  let seed =
    match Sys.getenv_opt "GCM_DIFF_SEED" with
    | Some s -> int_of_string s
    | None -> 0x5eed
  in
  let rounds =
    match Sys.getenv_opt "GCM_DIFF_ROUNDS" with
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
  let rank = function "generic" -> 0 | "aesni" -> 1 | "clmul" -> 2 | _ -> 3 in
  let path =
    match gcm_impl (), Tls_crypto.accelerated with
    | 2, _ -> "avx512"
    | 1, _ -> "clmul"
    | _, [] -> "generic"
    | _ -> "aesni"
  in
  (match Sys.getenv_opt "ACHE_TLS_CRYPTO_GCM" with
  | Some forced when rank path > rank forced ->
    fail "ACHE_TLS_CRYPTO_GCM=%s, but path %s is active" forced path
  | _ -> ());
  Printf.printf
    "gcm differential (%s): %d cases, %d failures\n"
    path
    !cases
    !failures;
  report_speed ();
  if !failures > 0 then exit 1
