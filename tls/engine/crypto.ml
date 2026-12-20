open Tls_crypto
open Ciphersuite

module Ciphers = struct
  type aead_keyed =
    | K_AEAD : 'k State.aead_cipher * (string -> 'k) * bool -> aead_keyed

  let get_aead = function
    | AES_128_GCM | AES_256_GCM ->
      K_AEAD
        ( (module AES.GCM : AEAD with type key = AES.GCM.key)
        , AES.GCM.of_secret
        , true )
    | CHACHA20_POLY1305 ->
      K_AEAD
        ( (module Chacha20 : AEAD with type key = Chacha20.key)
        , Chacha20.of_secret
        , false )

  let get_aead_cipher ~secret ~nonce aead_cipher =
    match get_aead aead_cipher with
    | K_AEAD (cipher, sec, explicit_nonce) ->
      let cipher_secret = sec secret in
      State.(AEAD { cipher; cipher_secret; nonce; explicit_nonce })
end

let sequence_buf seq =
  let buf = Bytes.create 8 in
  Bytes.set_int64_be buf 0 seq;
  Bytes.unsafe_to_string buf

let aead_nonce nonce seq =
  let buf = Bytes.of_string nonce in
  let off = Bytes.length buf - 8 in
  Bytes.set_int64_be buf off (Int64.logxor (Bytes.get_int64_be buf off) seq);
  Bytes.unsafe_to_string buf

let adata_1_3 len =
  (* additional data in TLS 1.3 is using the header (RFC 8446 Section 5.2): -
     APPLICATION_TYPE - 0x03 0x03 (for TLS version 1.2 -- binary representation
     is 0x03 0x03) - <length in 16 bit> *)
  let buf = Bytes.create Packet.record_header_size in
  Bytes.set_uint8 buf 0 (Packet.content_type_to_int Packet.APPLICATION_DATA);
  Bytes.set_uint8 buf 1 3;
  Bytes.set_uint8 buf 2 3;
  Bytes.set_uint16_be buf 3 len;
  Bytes.unsafe_to_string buf

let pseudo_header seq ty v_length =
  let buf = Bytes.create 13 in
  Bytes.set_int64_be buf 0 seq;
  Bytes.set_uint8 buf 8 (Packet.content_type_to_int ty);
  Bytes.set_uint8 buf 9 3;
  Bytes.set_uint8 buf 10 3;
  Bytes.set_uint16_be buf 11 v_length;
  Bytes.unsafe_to_string buf

let tag_len (type a) cipher =
  let module C = (val cipher : AEAD with type key = a) in
  C.tag_size

let encrypt_aead (type a) ~cipher ~key ~nonce ?adata data =
  let module C = (val cipher : AEAD with type key = a) in
  C.authenticate_encrypt ~key ~nonce ?adata data

let encrypt_aead_into
      (type a)
      ~cipher
      ~key
      ~nonce
      ?adata
      ~src_off
      src
      len
      dst
      dst_off
  =
  let module C = (val cipher : AEAD with type key = a) in
  C.authenticate_encrypt_into
    ~key
    ~nonce
    ?adata
    src
    ~src_off
    dst
    ~dst_off
    ~tag_off:(dst_off + len)
    len

let encrypt_aead_trailer_into
      (type a)
      ~cipher
      ~key
      ~nonce
      ?adata
      ~src_off
      ~trailer
      src
      len
      dst
      dst_off
  =
  let module C = (val cipher : AEAD with type key = a) in
  C.authenticate_encrypt_trailer_into
    ~key
    ~nonce
    ?adata
    src
    ~src_off
    ~trailer
    dst
    ~dst_off
    ~tag_off:(dst_off + len + 1)
    len

let decrypt_aead_into (type a) ~cipher ~key ~nonce ?adata src off len dst =
  let module C = (val cipher : AEAD with type key = a) in
  let plen = len - C.tag_size in
  C.authenticate_decrypt_into
    ~key
    ~nonce
    ?adata
    src
    ~src_off:off
    ~tag_off:(off + plen)
    dst
    ~dst_off:0
    plen

let decrypt_aead_off ~cipher ~key ~nonce ?adata src off len =
  let plen = len - tag_len cipher in
  if plen < 0
  then None
  else
    let dst = Bytes.create plen in
    if decrypt_aead_into ~cipher ~key ~nonce ?adata src off len dst
    then Some (Bytes.unsafe_to_string dst)
    else None
