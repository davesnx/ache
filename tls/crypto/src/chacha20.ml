(* Based on https://github.com/abeaumont/ocaml-chacha.git *)

open Uncommon

let block = 64

type key = string

let of_secret key =
  if String.length key <> 32
  then
    invalid_arg
      "Chacha20.of_secret: key length %u (must be 32 bytes)"
      (String.length key);
  key

let tag_size = 16

let check_nonce_and_blocks nonce len =
  if len < 0 then invalid_arg "Chacha20: negative length %d" len;
  if String.length nonce <> 12
  then
    invalid_arg
      "Chacha20: nonce length %u (must be 12 bytes)"
      (String.length nonce);
  if Int64.of_int (len // block) > 0xffffffffL
  then invalid_arg "Chacha20: too many blocks"
[@@inline always]

let unsafe_authenticate_encrypt_into
      ~key
      ~nonce
      ?(adata = "")
      src
      ~src_off
      dst
      ~dst_off
      ~tag_off
      len
  =
  check_nonce_and_blocks nonce len;
  Native.Chacha.aead_enc
    key
    nonce
    adata
    src
    src_off
    dst
    dst_off
    tag_off
    len
    (-1)

let authenticate_encrypt_into
      ~key
      ~nonce
      ?adata
      src
      ~src_off
      dst
      ~dst_off
      ~tag_off
      len
  =
  if src_off < 0 || dst_off < 0 || tag_off < 0 || len < 0
  then invalid_arg "Chacha20: negative offset or length";
  if String.length src - src_off < len
  then
    invalid_arg
      "Chacha20: src length %u - src_off %u < len %u"
      (String.length src)
      src_off
      len;
  if Bytes.length dst - dst_off < len
  then
    invalid_arg
      "Chacha20: dst length %u - dst_off %u < len %u"
      (Bytes.length dst)
      dst_off
      len;
  if Bytes.length dst - tag_off < tag_size
  then
    invalid_arg
      "Chacha20: dst length %u - tag_off %u < tag_size %u"
      (Bytes.length dst)
      tag_off
      tag_size;
  unsafe_authenticate_encrypt_into
    ~key
    ~nonce
    ?adata
    src
    ~src_off
    dst
    ~dst_off
    ~tag_off
    len

let authenticate_encrypt_trailer_into
      ~key
      ~nonce
      ?(adata = "")
      src
      ~src_off
      ~trailer
      dst
      ~dst_off
      ~tag_off
      len
  =
  if src_off < 0 || dst_off < 0 || tag_off < 0 || len < 0
  then invalid_arg "Chacha20: negative offset or length";
  if String.length src - src_off < len
  then
    invalid_arg
      "Chacha20: src length %u - src_off %u < len %u"
      (String.length src)
      src_off
      len;
  if Bytes.length dst - dst_off < len + 1
  then
    invalid_arg
      "Chacha20: dst length %u - dst_off %u < len + 1 %u"
      (Bytes.length dst)
      dst_off
      (len + 1);
  if Bytes.length dst - tag_off < tag_size
  then
    invalid_arg
      "Chacha20: dst length %u - tag_off %u < tag_size %u"
      (Bytes.length dst)
      tag_off
      tag_size;
  if trailer < 0 || trailer > 255
  then invalid_arg "Chacha20: trailer %d is not a byte" trailer;
  check_nonce_and_blocks nonce (len + 1);
  Native.Chacha.aead_enc
    key
    nonce
    adata
    src
    src_off
    dst
    dst_off
    tag_off
    len
    trailer

let authenticate_encrypt ~key ~nonce ?adata data =
  let l = String.length data in
  let dst = Bytes.create (l + tag_size) in
  unsafe_authenticate_encrypt_into
    ~key
    ~nonce
    ?adata
    data
    ~src_off:0
    dst
    ~dst_off:0
    ~tag_off:l
    l;
  Bytes.unsafe_to_string dst

let unsafe_authenticate_decrypt_into
      ~key
      ~nonce
      ?(adata = "")
      src
      ~src_off
      ~tag_off
      dst
      ~dst_off
      len
  =
  check_nonce_and_blocks nonce len;
  Native.Chacha.aead_dec key nonce adata src src_off tag_off dst dst_off len

let authenticate_decrypt_into
      ~key
      ~nonce
      ?adata
      src
      ~src_off
      ~tag_off
      dst
      ~dst_off
      len
  =
  if src_off < 0 || dst_off < 0 || tag_off < 0 || len < 0
  then invalid_arg "Chacha20: negative offset or length";
  if String.length src - src_off < len
  then
    invalid_arg
      "Chacha20: src length %u - src_off %u < len %u"
      (String.length src)
      src_off
      len;
  if Bytes.length dst - dst_off < len
  then
    invalid_arg
      "Chacha20: dst length %u - dst_off %u < len %u"
      (Bytes.length dst)
      dst_off
      len;
  if String.length src - tag_off < tag_size
  then
    invalid_arg
      "Chacha20: src length %u - tag_off %u < tag_size %u"
      (String.length src)
      tag_off
      tag_size;
  unsafe_authenticate_decrypt_into
    ~key
    ~nonce
    ?adata
    src
    ~src_off
    ~tag_off
    dst
    ~dst_off
    len

let authenticate_decrypt ~key ~nonce ?adata data =
  if String.length data < tag_size
  then None
  else
    let l = String.length data - tag_size in
    let r = Bytes.create l in
    if
      unsafe_authenticate_decrypt_into
        ~key
        ~nonce
        ?adata
        data
        ~src_off:0
        ~tag_off:l
        r
        ~dst_off:0
        l
    then Some (Bytes.unsafe_to_string r)
    else None
