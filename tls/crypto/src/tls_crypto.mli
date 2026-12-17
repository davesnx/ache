(** Simpler crypto

    The symmetric ciphers of mirage-crypto, for the TLS engine of ache-tls.
    This library is internal to ache-tls: its API can change in any release.
    Use the mirage-crypto package of opam in other programs.

    The overarching API principle is simply mapping inputs to outputs, wherever
    feasible.

    Similar algorithms in the same class (like {{!AES}AES} and {{!DES}DES}
    block ciphers) are presented as distinct modules sharing the same
    signature.

    The opam package mirage-crypto-rng provides a cryptographically secure
    pseudo-random number generator, the package mirage-crypto-pk provides
    public key cryptography.
*)

(**/**)

(** A treasure-trove of random utilities.

    This is largely an internal API used in related sub-libraries or tests. As
    such, it is prone to breakage. *)
module Uncommon : sig
  val ( // ) : int -> int -> int
  (** [x // y] is the ceiling division [ceil (x / y)].

      [x // y] is [0] for any non-positive [x].

      @raise Division_by_zero when [y < 1]. *)

  val imax : int -> int -> int
  val iter2 : 'a -> 'a -> ('a -> unit) -> unit
  val iter3 : 'a -> 'a -> 'a -> ('a -> unit) -> unit
  val xor : string -> string -> string

  val unsafe_xor_into :
     string
    -> src_off:int
    -> bytes
    -> dst_off:int
    -> int
    -> unit

  val invalid_arg : ('a, Format.formatter, unit, unit, unit, 'b) format6 -> 'a
end

(**/**)

(** {1 Symmetric-key cryptography} *)

(** Authenticated encryption with associated data.

    This defines a uniform interface of symmetrics cryptographic algorithms
    which encrypt, and also protect the integrity of the data. Additional data,
    only used for integrity protection, not encrypted and not part of the
    ciphertext, can be passed in optionally. This prevents the same ciphertext
    being used at a different location. See
    {{:https://tools.ietf.org/html/rfc5116}RFC 5116} for further description.
*)
module type AEAD = sig
  val tag_size : int
  (** The size of the authentication tag. *)

  type key
  (** The abstract type for the key. *)

  val of_secret : string -> key
  (** [of_secret secret] constructs the encryption key corresponding to
      [secret].

      @raise Invalid_argument if the length of [secret] is not a valid key size.
  *)

  (** {1 Authenticated encryption and decryption with inline tag} *)

  val authenticate_encrypt :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> string
  (** [authenticate_encrypt ~key ~nonce ~adata msg] encrypts [msg] with [key]
      and [nonce], and appends an authentication tag computed over the encrypted
      [msg], using [key], [nonce], and [adata].

      @raise Invalid_argument if [nonce] is not of the right size. *)

  val authenticate_decrypt :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> string option
  (** [authenticate_decrypt ~key ~nonce ~adata msg] splits [msg] into encrypted
      data and authentication tag, computes the authentication tag using [key],
      [nonce], and [adata], and decrypts the encrypted data. If the
      authentication tags match, the decrypted data is returned.

      @raise Invalid_argument if [nonce] is not of the right size. *)

  (** {1 Authenticated encryption and decryption into existing buffers} *)

  val authenticate_encrypt_into :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> src_off:int
    -> bytes
    -> dst_off:int
    -> tag_off:int
    -> int
    -> unit
  (** [authenticate_encrypt_into ~key ~nonce ~adata msg ~src_off dst ~dst_off ~tag_off len]
      encrypts [len] bytes of [msg] starting at [src_off] with [key] and [nonce]. The output
      is put into [dst] at [dst_off], the tag into [dst] at [tag_off].

      @raise Invalid_argument if [nonce] is not of the right size.
      @raise Invalid_argument if [String.length msg - src_off < len].
      @raise Invalid_argument if [Bytes.length dst - dst_off < len].
      @raise Invalid_argument if [Bytes.length dst - tag_off < tag_size].
  *)

  val authenticate_encrypt_trailer_into :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> src_off:int
    -> trailer:int
    -> bytes
    -> dst_off:int
    -> tag_off:int
    -> int
    -> unit
  (** [authenticate_encrypt_trailer_into ~key ~nonce ~adata msg ~src_off ~trailer dst ~dst_off ~tag_off len]
      is {!authenticate_encrypt_into} of the [len] bytes of [msg] at [src_off]
      followed by the byte [trailer], without copying [msg]. The [len + 1]
      encrypted bytes are put into [dst] at [dst_off], the tag into [dst] at
      [tag_off].

      @raise Invalid_argument if [nonce] is not of the right size.
      @raise Invalid_argument if [trailer] is not in [0, 255].
      @raise Invalid_argument if [String.length msg - src_off < len].
      @raise Invalid_argument if [Bytes.length dst - dst_off < len + 1].
      @raise Invalid_argument if [Bytes.length dst - tag_off < tag_size].
  *)

  val authenticate_decrypt_into :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> src_off:int
    -> tag_off:int
    -> bytes
    -> dst_off:int
    -> int
    -> bool
  (** [authenticate_decrypt_into ~key ~nonce ~adata msg ~src_off ~tag_off dst ~dst_off len]
      computes the authentication tag using [key], [nonce], and [adata], and
      decrypts the [len] bytes encrypted data from [msg] starting at [src_off] into [dst]
      starting at [dst_off]. If the authentication tags match, [true] is
      returned, and the decrypted data is in [dst].

      @raise Invalid_argument if [nonce] is not of the right size.
      @raise Invalid_argument if [String.length msg - src_off < len].
      @raise Invalid_argument if [Bytes.length dst - dst_off < len].
      @raise Invalid_argument if [String.length msg - tag_off < tag_size]. *)

  (**/**)

  val unsafe_authenticate_encrypt_into :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> src_off:int
    -> bytes
    -> dst_off:int
    -> tag_off:int
    -> int
    -> unit
  (** [unsafe_authenticate_encrypt_into] is {!authenticate_encrypt_into}, but
      without bounds checks.

      @raise Invalid_argument if [nonce] is not of the right size.

      This may cause memory issues if an invariant is violated:
      {ul
      {- [String.length msg - src_off >= len].}
      {- [Bytes.length dst - dst_off >= len].}
      {- [Bytes.length dst - tag_off >= tag_size].}} *)

  val unsafe_authenticate_decrypt_into :
     key:key
    -> nonce:string
    -> ?adata:string
    -> string
    -> src_off:int
    -> tag_off:int
    -> bytes
    -> dst_off:int
    -> int
    -> bool
  (** [unsafe_authenticate_decrypt_into] is {!authenticate_decrypt_into}, but
      without bounds checks.

      @raise Invalid_argument if [nonce] is not of the right size.

      This may cause memory issues if an invariant is violated:
      {ul
      {- [String.length msg - src_off >= len].}
      {- [Bytes.length dst - dst_off >= len].}
      {- [String.length msg - tag_off >= tag_size].}} *)

  (**/**)
end

(** Block ciphers.

    Each algorithm, and each mode of operation, is contained in its own separate
    module. *)

(** Module types for various block cipher modes of operation. *)
module Block : sig
  (** Modes of operation: *)

  (** {e Cipher-block chaining} mode. *)
  module type CBC = sig
    type key

    val of_secret : string -> key
    (** Construct the encryption key corresponding to [secret].

        @raise Invalid_argument if the length of [secret] is not in
        {{!key_sizes}[key_sizes]}. *)

    val key_sizes : int array
    (** Key sizes allowed with this cipher. *)

    val block_size : int
    (** The size of a single block. *)

    val encrypt : key:key -> iv:string -> string -> string
    (** [encrypt ~key ~iv msg] is [msg] encrypted under [key], using [iv] as the
        CBC initialization vector.

        @raise Invalid_argument if [iv] is not [block_size], or [msg] is not
        [k * block_size] long. *)

    val decrypt : key:key -> iv:string -> string -> string
    (** [decrypt ~key ~iv msg] is the inverse of [encrypt].

        @raise Invalid_argument if [iv] is not [block_size], or [msg] is not
        [k * block_size] long. *)

    val next_iv : ?off:int -> string -> iv:string -> string
    (** [next_iv ~iv ciphertext ~off] is the first [iv] {e following} the
        encryption that used [iv] to produce [ciphertext].

        For protocols which perform inter-message chaining, this is the [iv]
        for the next message.

        It is either [iv], when [String.length ciphertext - off = 0], or the
        last block of [ciphertext]. Note that

{[encrypt ~iv msg1 || encrypt ~iv:(next_iv ~iv (encrypt ~iv msg1)) msg2
  == encrypt ~iv (msg1 || msg2)]}

        @raise Invalid_argument if the length of [iv] is not [block_size].
        @raise Invalid_argument if the length of [ciphertext] is not a multiple
        of [block_size]. *)

    val encrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit
    (** [encrypt_into ~key ~iv src ~src_off dst dst_off len] encrypts [len]
        octets from [src] starting at [src_off] into [dst] starting at [dst_off].

        @raise Invalid_argument if the length of [iv] is not {!block_size}.
        @raise Invalid_argument if [len] is not a multiple of {!block_size}.
        @raise Invalid_argument if [src_off < 0 || String.length src - src_off < len].
        @raise Invalid_argument if [dst_off < 0 || Bytes.length dst - dst_off < len]. *)

    val decrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit
    (** [decrypt_into ~key ~iv src ~src_off dst dst_off len] decrypts [len]
        octets from [src] starting at [src_off] into [dst] starting at [dst_off].

        @raise Invalid_argument if the length of [iv] is not {!block_size}.
        @raise Invalid_argument if [len] is not a multiple of {!block_size}.
        @raise Invalid_argument if [src_off < 0 || String.length src - src_off < len].
        @raise Invalid_argument if [dst_off < 0 || Bytes.length dst - dst_off < len]. *)

    (**/**)

    val unsafe_encrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit
    (** [unsafe_encrypt_into] is {!encrypt_into}, but without bounds checks.

        This may casue memory issues if an invariant is violated:
        {ul
        {- the length of [iv] must be {!block_size},}
        {- [len] must be a multiple of {!block_size},}
        {- [src_off >= 0 && String.length src - src_off >= len],}
        {- [dst_off >= 0 && Bytes.length dst - dst_off >= len].}} *)

    val unsafe_decrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit
    (** [unsafe_decrypt_into] is {!decrypt_into}, but without bounds checks.

        This may casue memory issues if an invariant is violated:
        {ul
        {- the length of [iv] must be {!block_size},}
        {- [len] must be a multiple of {!block_size},}
        {- [src_off >= 0 && String.length src - src_off >= len],}
        {- [dst_off >= 0 && Bytes.length dst - dst_off >= len].}} *)

    val unsafe_encrypt_into_inplace :
       key:key
      -> iv:string
      -> bytes
      -> dst_off:int
      -> int
      -> unit
    (** [unsafe_encrypt_into_inplace] is {!unsafe_encrypt_into}, but assumes
        that [dst] already contains the mesage to be encrypted.

        This may casue memory issues if an invariant is violated:
        {ul
        {- the length of [iv] must be {!block_size},}
        {- [len] must be a multiple of {!block_size},}
        {- [src_off >= 0 && String.length src - src_off >= len],}
        {- [dst_off >= 0 && Bytes.length dst - dst_off >= len].}} *)

    (**/**)
  end

  (** {e Galois/Counter Mode}. Messages may span at most [2^32 - 2] blocks. *)
  module type GCM = sig
    include AEAD

    val key_sizes : int array
    (** Key sizes allowed with this cipher. *)

    val block_size : int
    (** The size of a single block. *)
  end

  (** {e Counter with CBC-MAC} mode. *)
  module type CCM16 = sig
    include AEAD

    val key_sizes : int array
    (** Key sizes allowed with this cipher. *)

    val block_size : int
    (** The size of a single block. *)
  end
end

module AES : sig
  module CBC : Block.CBC
  module GCM : Block.GCM
  module CCM16 : Block.CCM16
end

module DES : sig
  module CBC : Block.CBC
end

val accelerated : [ `XOR | `AES | `GHASH ] list
(** Operations using non-portable, hardware-dependent implementation in
      this build of the library. *)

module Chacha20 : AEAD
(** ChaCha20-Poly1305 (RFC 8439), with a 32-byte key and a 12-byte nonce.
    Messages may span at most [2^32 - 1] blocks because counter 0 is used to
    derive the Poly1305 key. *)

(** SHA-256 (FIPS 180-4), with HMAC (RFC 2104) and HKDF (RFC 5869) on it.
    On x86-64 the block function uses the CPU's SHA extensions when CPUID
    reports them; the environment variable [ACHE_TLS_CRYPTO_SHA256=generic],
    read once at start-up, selects the portable code. *)
module SHA256 : sig
  type ctx
  (** A running hash. [feed] returns a new context and leaves its argument
      unchanged. *)

  val digest_size : int
  val empty : ctx
  val feed : ctx -> string -> ctx

  val get : ctx -> string
  (** [get ctx] is the 32-byte digest of the bytes fed into [ctx]. *)

  val digest : string -> string
  val hmac : key:string -> string -> string
  val hkdf_extract : salt:string -> string -> string

  val hkdf_expand : prk:string -> info:string -> int -> string
  (** @raise Failure if the length is negative or above 8160, with the
      messages of opam's [kdf]. *)

  val impl : unit -> int
  (** The active block function: 1 for the SHA extensions, 0 otherwise. *)
end
