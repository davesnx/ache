module AES = struct
  external enc :
     string
    -> int
    -> bytes
    -> int
    -> string
    -> int
    -> int
    -> unit
    = "ache_mc_aes_enc_bc" "ache_mc_aes_enc"
  [@@noalloc]

  external dec :
     string
    -> int
    -> bytes
    -> int
    -> string
    -> int
    -> int
    -> unit
    = "ache_mc_aes_dec_bc" "ache_mc_aes_dec"
  [@@noalloc]

  external derive_e :
     string
    -> bytes
    -> int
    -> unit
    = "ache_mc_aes_derive_e_key"
  [@@noalloc]

  external derive_d :
     string
    -> bytes
    -> int
    -> string option
    -> unit
    = "ache_mc_aes_derive_d_key"
  [@@noalloc]

  external rk_s : int -> int = "ache_mc_aes_rk_size" [@@noalloc]
  external mode : unit -> int = "ache_mc_aes_mode" [@@noalloc]
end

module DES = struct
  external ddes :
     string
    -> int
    -> bytes
    -> int
    -> int
    -> string
    -> unit
    = "ache_mc_des_ddes_bc" "ache_mc_des_ddes"
  [@@noalloc]

  external des3key : bytes -> int -> bytes -> unit = "ache_mc_des_des3key"
  [@@noalloc]

  external k_s : unit -> int = "ache_mc_des_key_size" [@@noalloc]
end

module Chacha = struct
  external round : int -> bytes -> bytes -> int -> unit = "ache_mc_chacha_round"
  [@@noalloc]

  external aead_enc :
     string
    -> string
    -> string
    -> string
    -> int
    -> bytes
    -> int
    -> int
    -> int
    -> unit
    = "ache_mc_chacha20_poly1305_enc_bc" "ache_mc_chacha20_poly1305_enc"
  [@@noalloc]

  external aead_dec :
     string
    -> string
    -> string
    -> string
    -> int
    -> int
    -> bytes
    -> int
    -> int
    -> bool
    = "ache_mc_chacha20_poly1305_dec_bc" "ache_mc_chacha20_poly1305_dec"
  [@@noalloc]
end

module Poly1305 = struct
  external init : bytes -> string -> unit = "ache_mc_poly1305_init" [@@noalloc]

  external update :
     bytes
    -> string
    -> int
    -> int
    -> unit
    = "ache_mc_poly1305_update"
  [@@noalloc]

  external finalize :
     bytes
    -> bytes
    -> int
    -> unit
    = "ache_mc_poly1305_finalize"
  [@@noalloc]

  external ctx_size : unit -> int = "ache_mc_poly1305_ctx_size" [@@noalloc]
  external mac_size : unit -> int = "ache_mc_poly1305_mac_size" [@@noalloc]
end

module GHASH = struct
  external keysize : unit -> int = "ache_mc_ghash_key_size" [@@noalloc]

  external keyinit : string -> bytes -> unit = "ache_mc_ghash_init_key"
  [@@noalloc]

  external ghash :
     string
    -> bytes
    -> string
    -> int
    -> int
    -> unit
    = "ache_mc_ghash"
  [@@noalloc]

  external mode : unit -> int = "ache_mc_ghash_mode" [@@noalloc]
end

module GCM = struct
  external impl : unit -> int = "ache_mc_gcm_impl" [@@noalloc]
  external tab_size : unit -> int = "ache_mc_gcm_tab_size" [@@noalloc]
  external init : string -> bytes -> unit = "ache_mc_gcm_init" [@@noalloc]

  external enc :
     string
    -> int
    -> string
    -> string
    -> string
    -> string
    -> int
    -> bytes
    -> int
    -> int
    -> int
    -> unit
    = "ache_mc_gcm_enc_bc" "ache_mc_gcm_enc"
  [@@noalloc]

  external dec :
     string
    -> int
    -> string
    -> string
    -> string
    -> string
    -> int
    -> int
    -> bytes
    -> int
    -> int
    -> bool
    = "ache_mc_gcm_dec_bc" "ache_mc_gcm_dec"
  [@@noalloc]
end

(* XXX TODO
 * Unsolved: bounds-checked XORs are slowing things down considerably... *)
external xor_into_bytes :
   string
  -> int
  -> bytes
  -> int
  -> int
  -> unit
  = "ache_mc_xor_into_bytes"
[@@noalloc]

external count8be :
   ctr:bytes
  -> bytes
  -> off:int
  -> blocks:int
  -> unit
  = "ache_mc_count_8_be"
[@@noalloc]

external count16be :
   ctr:bytes
  -> bytes
  -> off:int
  -> blocks:int
  -> unit
  = "ache_mc_count_16_be"
[@@noalloc]

external count16be4 :
   ctr:bytes
  -> bytes
  -> off:int
  -> blocks:int
  -> unit
  = "ache_mc_count_16_be_4"
[@@noalloc]

external misc_mode : unit -> int = "ache_mc_misc_mode" [@@noalloc]

external _detect_cpu_features : unit -> unit = "ache_mc_detect_cpu_features"
[@@noalloc]

let () = _detect_cpu_features ()
