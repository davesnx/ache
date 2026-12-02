let usage () =
  prerr_endline
    "usage: bench_ec.exe ours|opam \
     p256-sign|p256-verify|p256-keygen|p256-ecdh|x25519-keygen|x25519-shared|ed25519-sign \
     N";
  exit 2

let ok = function Ok x -> x | Error _ -> failwith "unexpected error"

module Run (C : sig
    val p256_sign : unit -> int -> unit
    val p256_verify : unit -> int -> unit
    val p256_keygen : unit -> int -> unit
    val p256_ecdh : unit -> int -> unit
    val x25519_keygen : unit -> int -> unit
    val x25519_shared : unit -> int -> unit
    val ed25519_sign : unit -> int -> unit
  end) =
struct
  let run op n =
    let f =
      match op with
      | "p256-sign" -> C.p256_sign
      | "p256-verify" -> C.p256_verify
      | "p256-keygen" -> C.p256_keygen
      | "p256-ecdh" -> C.p256_ecdh
      | "x25519-keygen" -> C.x25519_keygen
      | "x25519-shared" -> C.x25519_shared
      | "ed25519-sign" -> C.ed25519_sign
      | _ -> usage ()
    in
    f () n
end

let digest = Digestif.SHA256.(to_raw_string (digest_string "ache bench"))
let secret32 = String.init 32 (fun i -> Char.chr ((i * 7) + 1))

module Ours = struct
  open Tls_ec

  let p256_sign () =
    let key, _ = P256.Dsa.generate () in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (P256.Dsa.sign ~key digest))
      done

  let p256_verify () =
    let key, pub = P256.Dsa.generate () in
    let s = P256.Dsa.sign ~key digest in
    fun n ->
      for _ = 1 to n do
        assert (P256.Dsa.verify ~key:pub s digest)
      done

  let p256_keygen () n =
    for _ = 1 to n do
      ignore (Sys.opaque_identity (P256.Dh.gen_key ()))
    done

  let p256_ecdh () =
    let a, _ = P256.Dh.gen_key () in
    let _, b_pub = P256.Dh.gen_key () in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (ok (P256.Dh.key_exchange a b_pub)))
      done

  let x25519_keygen () n =
    for _ = 1 to n do
      ignore (Sys.opaque_identity (ok (X25519.secret_of_octets secret32)))
    done

  let x25519_shared () =
    let a, _ = X25519.gen_key () in
    let _, b_pub = X25519.gen_key () in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (ok (X25519.key_exchange a b_pub)))
      done

  let ed25519_sign () =
    let key = ok (Ed25519.priv_of_octets secret32) in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (Ed25519.sign ~key digest))
      done
end

module Opam = struct
  open Mirage_crypto_ec

  let p256_sign () =
    let key, _ = P256.Dsa.generate () in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (P256.Dsa.sign ~key digest))
      done

  let p256_verify () =
    let key, pub = P256.Dsa.generate () in
    let s = P256.Dsa.sign ~key digest in
    fun n ->
      for _ = 1 to n do
        assert (P256.Dsa.verify ~key:pub s digest)
      done

  let p256_keygen () n =
    for _ = 1 to n do
      ignore (Sys.opaque_identity (P256.Dh.gen_key ()))
    done

  let p256_ecdh () =
    let a, _ = P256.Dh.gen_key () in
    let _, b_pub = P256.Dh.gen_key () in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (ok (P256.Dh.key_exchange a b_pub)))
      done

  let x25519_keygen () n =
    for _ = 1 to n do
      ignore (Sys.opaque_identity (ok (X25519.secret_of_octets secret32)))
    done

  let x25519_shared () =
    let a, _ = X25519.gen_key () in
    let _, b_pub = X25519.gen_key () in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (ok (X25519.key_exchange a b_pub)))
      done

  let ed25519_sign () =
    let key = ok (Ed25519.priv_of_octets secret32) in
    fun n ->
      for _ = 1 to n do
        ignore (Sys.opaque_identity (Ed25519.sign ~key digest))
      done
end

module R_ours = Run (Ours)
module R_opam = Run (Opam)

let () =
  Mirage_crypto_rng_unix.use_default ();
  match Sys.argv with
  | [| _; "ours"; op; n |] -> R_ours.run op (int_of_string n)
  | [| _; "opam"; op; n |] -> R_opam.run op (int_of_string n)
  | _ -> usage ()
