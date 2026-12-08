open State

let p_hash (hmac, hmac_n) key seed len =
  let out = Bytes.create len in
  let rec expand a off =
    let res = hmac ~key (a ^ seed) in
    let n = Int.min hmac_n (len - off) in
    Bytes.blit_string res 0 out off n;
    if off + n < len then (expand [@tailcall]) (hmac ~key a) (off + n)
  in
  expand (hmac ~key seed) 0;
  Bytes.unsafe_to_string out

let pseudo_random_function cipher len secret label seed =
  let module D = (val Ciphersuite.(digest (suite cipher).hash)) in
  p_hash
    ((fun ~key s -> D.(to_raw_string (hmac_string ~key s))), D.digest_size)
    secret
    (label ^ seed)
    len

let hash cipher data =
  let module D = (val Ciphersuite.(digest (suite cipher).hash)) in
  D.(to_raw_string (digest_string data))

let finished cipher master_secret label ps =
  let seed = hash cipher (String.concat "" ps) in
  pseudo_random_function cipher 12 master_secret label seed

let derive_master_secret (session : session_data) premaster log =
  let prf = pseudo_random_function session.ciphersuite 48 premaster in
  if session.extended_ms
  then
    let session_hash =
      let data = String.concat "" log in
      hash session.ciphersuite data
    in
    prf "extended master secret" session_hash
  else
    prf
      "master secret"
      (session.common_session_data.client_random
      ^ session.common_session_data.server_random)

let initialise_crypto_ctx (session : session_data) =
  let { client_random; server_random; master_secret; _ } =
    session.common_session_data
  in
  let aead = (Ciphersuite.suite session.ciphersuite).aead in
  let key_len = Ciphersuite.key_length aead
  and iv_len = Ciphersuite.fixed_iv_length_12 aead in
  let key_block =
    pseudo_random_function
      session.ciphersuite
      (2 * (key_len + iv_len))
      master_secret
      "key expansion"
      (server_random ^ client_random)
  in
  let context key_off iv_off =
    { cipher_st =
        Crypto.Ciphers.get_aead_cipher
          ~secret:(String.sub key_block key_off key_len)
          ~nonce:(String.sub key_block iv_off iv_len)
          aead
    ; sequence = 0L
    }
  in
  context 0 (2 * key_len), context key_len ((2 * key_len) + iv_len)
