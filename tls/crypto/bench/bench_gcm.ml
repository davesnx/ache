let aead enc_into dec_into msg dst out size =
  ( (fun () -> enc_into msg ~src_off:0 dst ~dst_off:0 ~tag_off:size size)
  , fun ct -> dec_into ct ~src_off:0 ~tag_off:size out ~dst_off:0 size )

let () =
  match Sys.argv with
  | [| _; impl; op; size; iters; ksize |] ->
    let size = int_of_string size
    and iters = int_of_string iters
    and ksize = int_of_string ksize in
    let secret = String.init ksize Char.chr
    and nonce = String.init 12 (fun i -> Char.chr (i + 100))
    and adata = String.init 5 Char.chr
    and msg = String.init size (fun i -> Char.chr (i land 255)) in
    let dst = Bytes.create (size + 16) in
    let out = Bytes.create size in
    let enc, dec =
      match impl with
      | "ours" ->
        let module G = Tls_crypto.AES.GCM in
        let key = G.of_secret secret in
        aead
          (G.authenticate_encrypt_into ~key ~nonce ~adata)
          (G.authenticate_decrypt_into ~key ~nonce ~adata)
          msg
          dst
          out
          size
      | "ref" ->
        let module G = Mirage_crypto.AES.GCM in
        let key = G.of_secret secret in
        aead
          (G.authenticate_encrypt_into ~key ~nonce ~adata)
          (G.authenticate_decrypt_into ~key ~nonce ~adata)
          msg
          dst
          out
          size
      | "chacha" ->
        let module G = Tls_crypto.Chacha20 in
        let key = G.of_secret secret in
        aead
          (G.authenticate_encrypt_into ~key ~nonce ~adata)
          (G.authenticate_decrypt_into ~key ~nonce ~adata)
          msg
          dst
          out
          size
      | "chacha-ref" ->
        let module G = Mirage_crypto.Chacha20 in
        let key = G.of_secret secret in
        aead
          (G.authenticate_encrypt_into ~key ~nonce ~adata)
          (G.authenticate_decrypt_into ~key ~nonce ~adata)
          msg
          dst
          out
          size
      | _ -> invalid_arg "impl: ours, ref, chacha or chacha-ref"
    in
    enc ();
    let ct = Bytes.to_string dst in
    (match op with
    | "enc" ->
      for _ = 1 to iters do
        enc ()
      done
    | "dec" ->
      for _ = 1 to iters do
        if not (dec ct) then failwith "tag"
      done
    | _ -> invalid_arg "op: enc or dec")
  | _ ->
    prerr_endline
      "bench_gcm ours|ref|chacha|chacha-ref enc|dec SIZE ITERS KEYSIZE";
    exit 2
