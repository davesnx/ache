(** Transport layer security

    [TLS] is an implementation of
    {{:https://en.wikipedia.org/wiki/Transport_Layer_Security}transport
    layer security} in OCaml.  TLS is a widely used security protocol
    which establishes an end-to-end secure channel (with optional
    (mutual) authentication) between two endpoints.  It uses TCP/IP as
    transport.  This library supports all four versions of TLS:
    {{:https://tools.ietf.org/html/rfc8446}1.3, RFC8446},
    {{:https://tools.ietf.org/html/rfc5246}1.2, RFC5246},
    {{:https://tools.ietf.org/html/rfc4346}1.1, RFC4346}, and
    {{:https://tools.ietf.org/html/rfc2246}1.0, RFC2246}.  SSL, the
    previous protocol definition, is not supported.

    TLS is algorithmically agile: protocol version, key exchange
    algorithm, symmetric cipher, and message authentication code are
    negotiated upon connection.

    This library implements several extensions of TLS,
    {{:https://tools.ietf.org/html/rfc3268}AES ciphers},
    {{:https://tools.ietf.org/html/rfc4366}TLS extensions} (such as
    server name indication, SNI),
    {{:https://tools.ietf.org/html/rfc5746}Renegotiation extension},
    {{:https://tools.ietf.org/html/rfc7627}Session Hash and Extended
    Master Secret Extension}.

    This library does not contain insecure cipher suites (such as
    single DES, export ciphers, ...).  It does not expose the server
    time in the server random, requires secure renegotiation.

    This library consists of a core, implemented in a purely
    functional matter ({!Engine}, this module), and effectful parts: the
    ache-eio-tls, ache-lwt-tls and ache-miou-tls packages.

    {e %%VERSION%%} *)

(** {1 Abstract state type} *)

type state
(** The abstract type of a TLS state. *)

(** {1 Constructors} *)

val client : Config.client -> state * string
(** [client client] is [tls * out] where [tls] is the initial state,
    and [out] the initial client hello *)

val server : Config.server -> state
(** [server server] is [tls] where [tls] is the initial server
    state *)

(** {1 Protocol failures} *)

type error =
  [ `AuthenticationFailure of X509.Validation.validation_error
  | `NoConfiguredCiphersuite of Ciphersuite.ciphersuite list
  | `NoConfiguredVersions of Core.tls_version list
  | `NoConfiguredSignatureAlgorithm of Core.signature_algorithm list
  | `NoMatchingCertificateFound of string
  | `CouldntSelectCertificate
  ]
(** failures which can be mitigated by reconfiguration *)

type fatal =
  [ `Protocol_version of
      [ `None_supported of Core.tls_any_version list
      | `Unknown_record of int * int
      | `Bad_record of Core.tls_any_version
      ]
  | `Unexpected of
      [ `Content_type of int
      | `Message of string
      | `Handshake of Core.tls_handshake
      ]
  | `Decode of string
  | `Handshake of
      [ `Message of string
      | `Fragments
      | `BadDH of string
      | `BadECDH of Mirage_crypto_ec.error
      ]
  | `Bad_certificate of string
  | `Missing_extension of string
  | `Bad_mac
  | `Record_overflow of int
  | `Unsupported_extension
  | `Inappropriate_fallback
  | `No_application_protocol
  ]
(** failures from received garbage or lack of features *)

type failure =
  [ `Error of error
  | `Fatal of fatal
  | `Alert of Packet.alert_type
  ]
(** type of failures *)

val alert_of_failure : failure -> Packet.alert_level * Packet.alert_type
(** [alert_of_failure failure] is [alert], the TLS alert type for this failure. *)

val string_of_failure : failure -> string
(** [string_of_failure failure] is [string], the string representation of the [failure]. *)

val pp_failure : failure Fmt.t
(** [pp_failure failure] pretty-prints failure. *)

(** {1 Protocol handling} *)

type ret =
  ( state
    * [ `Eof ] option
    * [ `Response of string option ]
    * [ `Data of string option ]
    , failure * [ `Response of string ] )
    result
(** result type of {!handle_tls}: either failed to handle the incoming
    buffer ([`Fail]) with {!failure} and potentially a message to send
    to the other endpoint, or sucessful operation ([`Ok]) with a new
    {!state}, an end of file ([`Eof]), or an incoming ([`Alert]).
    Possibly some [`Response] to the other endpoint is needed, and
    potentially some [`Data] for the application was received. *)

val handle_tls : state -> string -> ret
(** [handle_tls state buffer] is [ret], depending on incoming [state]
    and [buffer], the result is the appropriate {!ret}. The returned state may
    keep a reference to [buffer], which must not be mutated afterwards. *)

val handle_record :
   state
  -> string
  -> off:int
  -> len:int
  -> bytes
  -> ( state
       * [ `Eof ] option
       * [ `Response of string option ]
       * [ `Data of int ]
       , failure * [ `Response of string ] )
       result
(** [handle_record state buf ~off ~len plain] handles the one complete record
    at [buf] from [off], [len] bytes with its header, like {!handle_tls}. The
    application data it holds is written to [plain] from offset 0, and
    [`Data n] is its length. The state keeps no reference to [buf] or [plain],
    so both may be reused after the call; any call may write into [plain].
    When the result is [Error], [plain] holds no byte that the record
    decrypted to, and the connection is over: send the [`Response] and give no further
    record to [state].

    @raise Invalid_argument
      if the bytes are not one complete record, if part of a record given to
      {!handle_tls} is still buffered, or if the record is application data
      (content type 23) and [plain] is shorter than its payload ([len - 5]
      bytes). *)

val handshake_in_progress : state -> bool
(** [handshake_in_progrss state] is a predicate which indicates whether there
    is a handshake in progress or scheduled. *)

val send_application_data : state -> string list -> (state * string) option
(** [send_application_data tls outs] is [Some (tls', out)] where
    [tls'] is the new tls state, and [out] the cstruct to send over the
    wire (encrypted [outs]) when the TLS session is ready. When the TLS
    session is not ready it is [None]. *)

val send_application_data_into :
   state
  -> string
  -> off:int
  -> len:int
  -> bytes
  -> int
  -> (state * int) option
(** [send_application_data_into tls buf ~off ~len out pos] is like
    {!send_application_data} for [buf] from [off], [len] bytes, but writes the
    records into [out] at [pos] and is [Some (tls', n)] for the [n] bytes
    written. The state keeps no reference to [buf]. With at most 2^14 bytes of
    data, 2^14 + 261 bytes of [out] are enough for any cipher suite. [buf]
    and [out] must not share memory: the records would be corrupt.

    @raise Invalid_argument
      if the slice is not in [buf], if [buf] is [out], or if [out] from [pos]
      is too small for the records. *)

val send_close_notify : state -> state * string
(** [send_close_notify tls] is [tls' * out] where [tls'] is the new
    tls state, and out the (possible encrypted) close notify alert. *)

val reneg :
   ?authenticator:X509.Authenticator.t
  -> ?acceptable_cas:X509.Distinguished_name.t list
  -> ?cert:Config.own_cert
  -> state
  -> (state * string) option
(** [reneg ~authenticator ~acceptable_cas ~cert tls] initiates a renegotation on
    [tls], using the provided [authenticator]. It is [tls' * out] where [tls']
    is the new tls state, and [out] either a client hello or hello request
    (depending on which communication endpoint [tls] is). *)

val key_update : ?request:bool -> state -> (state * string, failure) result
(** [key_update ~request state] initiates a KeyUpdate (TLS 1.3 only). If
    [request] is provided and [true] (the default), the KeyUpdate message
    contains a request that the peer should update their traffic key as well. *)

(** {1 Session information} *)

val epoch : state -> (Core.epoch_data, unit) result
(** [epoch state] is [epoch], which contains the session
    information. If there's no established session yet, an error is returned. *)

val export_key_material :
   Core.epoch_data
  -> ?context:string
  -> string
  -> int
  -> string
(** [export_key_material epoch_data ?context label length] is the RFC 5705
    exported key material of [length] bytes using [label] and, if provided,
    [context]. *)

val channel_binding :
   Core.epoch_data
  -> [ `Tls_exporter | `Tls_unique | `Tls_server_endpoint ]
  -> (string, [ `Msg of string ]) result
(** [channel_binding epoch_data mode] is the RFC 5929 and RFC 9266 specified
    channel binding. Please note that [`Tls_unique] will error for TLS 1.3
    sessions, and [`Tls_exporter] is not recommended for TLS < 1.3 sessions
    (unless the uniqueness is ensured via another path). *)

(** {1 Kernel TLS}

    Hand the record encryption of one direction to the Linux kernel (kTLS,
    [Documentation/networking/tls.rst]) after the handshake.

    {!Ktls.offload} returns the traffic keys of a direction in the shape of
    the kernel's [struct tls12_crypto_info_*] (see [linux/tls.h]) and marks
    the direction as done by the kernel. From then on the state does not
    encrypt or decrypt that direction; it exchanges TLSPlaintext records
    (a 5-byte header with the real content type, then the plain payload):

    - transmit: every record that {!send_application_data},
      {!send_close_notify}, {!key_update} and {!handle_tls} return is
      plaintext. Write an application data payload to the socket; send any
      other payload with the [TLS_SET_RECORD_TYPE] control message.
    - receive: give {!handle_tls} the records that the kernel decrypted,
      each framed as TLSPlaintext with the type of [TLS_GET_RECORD_TYPE]
      and the record version [0x0303].

    When the state changes the keys of an offloaded direction (a TLS 1.3
    KeyUpdate sent or received), {!Ktls.rekey_needed} becomes true for that
    direction. The records already returned (for transmit, the KeyUpdate
    message itself) still use the old keys. Call {!Ktls.offload} again and
    give the new keys to the kernel before it sends or receives more data in
    that direction. A TLS 1.2 renegotiation also changes the keys; the
    kernel cannot rekey TLS 1.2, so disable renegotiation or close the
    connection when {!Ktls.rekey_needed} is true for TLS 1.2. *)
module Ktls : sig
  type version =
    | TLS_1_2
    | TLS_1_3

  (** The key material of one direction. Field sizes match the kernel
      structure for the cipher and are checked when the value is built. *)
  type cipher = private
    | AES_128_GCM of
        { key : string  (** 16 bytes *)
        ; salt : string  (** 4 bytes *)
        ; iv : string  (** 8 bytes *)
        }
    | AES_256_GCM of
        { key : string  (** 32 bytes *)
        ; salt : string  (** 4 bytes *)
        ; iv : string  (** 8 bytes *)
        }
    | CHACHA20_POLY1305 of
        { key : string  (** 32 bytes *)
        ; iv : string  (** 12 bytes *)
        }
    (** For TLS 1.3 AES-GCM, [salt ^ iv] is the 12-byte write IV of RFC 8446
      section 7.3. For TLS 1.2 AES-GCM, [salt] is the 4-byte implicit nonce
      and [iv] the explicit nonce of the next record, which is the record
      sequence number (big endian). For CHACHA20-POLY1305 (RFC 7905 and RFC
      8446), [iv] is the 12-byte write IV. *)

  type keys = private
    { version : version
    ; cipher : cipher
    ; sequence : int64  (** sequence number of the next record *)
    }

  type direction =
    | Tx
    | Rx

  type error =
    [ `Handshake_in_progress
      (** the handshake is not done, or a renegotiation runs *)
    | `Unsupported_version of Core.tls_version  (** only TLS 1.2 and TLS 1.3 *)
    | `Unsupported_cipher of Ciphersuite.ciphersuite
      (** only AES-128-GCM, AES-256-GCM and CHACHA20-POLY1305 *)
    | `Buffered_input
      (** [Rx] only: part of a record is buffered; the kernel would not see
          these bytes. Read until a record boundary and try again. *)
    | `Closed  (** the direction is closed *)
    | `Already_offloaded
      (** the kernel has the current keys of this direction *)
    ]

  val pp_error : error Fmt.t

  val offload : direction -> state -> (state * keys, error) result
  (** [offload dir state] is [(state', keys)]: [keys] are the current
      traffic keys of [dir] and the sequence number of the next record, and
      [state'] leaves [dir] to the kernel. It fails if the handshake is not
      done, if the version or cipher is not one the kernel supports, if
      [dir] is [Rx] and part of a record is buffered, if [dir] is closed,
      or if the kernel already has the current keys ([`Already_offloaded]
      unless {!rekey_needed}). A failure leaves [state] unchanged.

      After [offload Rx], [state'] authenticates nothing: it takes each
      record as plaintext. Install [keys] with [setsockopt(SOL_TLS, TLS_RX)]
      before the next read, and give [state'] only records that the kernel
      decrypted; otherwise anyone on the network can inject data, alerts and
      key updates. [keys] holds the traffic secret: do not log or keep it
      longer than the [setsockopt] call. *)

  val rekey_needed : direction -> state -> bool
  (** [rekey_needed dir state] is [true] when [dir] is offloaded and the
      state changed its keys since the last {!offload}. *)

  val crypto_info : keys -> string
  (** [crypto_info keys] is the [struct tls12_crypto_info_aes_gcm_128],
      [_aes_gcm_256] or [_chacha20_poly1305] for [setsockopt(SOL_TLS,
      TLS_TX or TLS_RX)]: [version] and [cipher_type] in host byte order,
      then [iv], [key], [salt] and [rec_seq] (big endian). *)
end
