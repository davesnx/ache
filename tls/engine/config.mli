open Core

val src : Logs.src
(** The log source being used *)

(** Configuration of the TLS stack *)

(** {1 Config type} *)

type certchain = X509.Certificate.t list * X509.Private_key.t
(** certificate chain and private key of the first certificate *)

type own_cert =
  [ `None
  | `Single of certchain
  | `Multiple of certchain list
  | `Multiple_default of certchain * certchain list
  ]
(** polymorphic variant of own certificates *)

type session_cache = SessionID.t -> epoch_data option

type ticket_cache =
  { lookup : string -> (psk13 * epoch_data) option
  ; ticket_granted : psk13 -> epoch_data -> unit
  ; lifetime : int32
  ; timestamp : unit -> Ptime.t
  }

type config = private
  { ciphers : Ciphersuite.ciphersuite list
    (** ordered list (regarding preference) of supported cipher suites *)
  ; protocol_versions : tls_version * tls_version
    (** supported protocol versions (min, max) *)
  ; signature_algorithms : signature_algorithm list
    (** ordered list of supported signature algorithms (regarding preference) *)
  ; authenticator : X509.Authenticator.t option
    (** optional X509 authenticator *)
  ; peer_name : [ `host ] Domain_name.t option
    (** optional name of other endpoint (used for SNI RFC4366) *)
  ; own_certificates : own_cert
    (** optional default certificate chain and other certificate chains *)
  ; acceptable_cas : X509.Distinguished_name.t list
    (** ordered list of acceptable certificate authorities *)
  ; session_cache : session_cache
  ; ticket_cache : ticket_cache option
  ; cached_session : epoch_data option
  ; cached_ticket : (psk13 * epoch_data) option
  ; alpn_protocols : string list
    (** optional ordered list of accepted alpn_protocols *)
  ; groups : group list
    (** ordered list of the ECDHE groups (regarding preference) *)
  ; ip : Ipaddr.t option
  }
(** configuration parameters *)

val ciphers13 : config -> Ciphersuite.ciphersuite13 list
(** [ciphers13 config] are the ciphersuites for TLS 1.3 in the configuration. *)

type client
(** opaque type of a client configuration *)

type server
(** opaque type of a server configuration *)

(** {1 Constructors} *)

val client :
   authenticator:X509.Authenticator.t
  -> ?peer_name:[ `host ] Domain_name.t
  -> ?ciphers:Ciphersuite.ciphersuite list
  -> ?version:tls_version * tls_version
  -> ?signature_algorithms:signature_algorithm list
  -> ?certificates:own_cert
  -> ?cached_session:epoch_data
  -> ?cached_ticket:psk13 * epoch_data
  -> ?ticket_cache:ticket_cache
  -> ?alpn_protocols:string list
  -> ?groups:group list
  -> ?ip:Ipaddr.t
  -> unit
  -> (client, [> `Msg of string ]) result
(** [client authenticator ?peer_name ?ciphers ?version ?hashes ?certificates ?alpn_protocols] is
    [client] configuration with the given parameters. Returns an error if the configuration is invalid. *)

val server :
   ?ciphers:Ciphersuite.ciphersuite list
  -> ?version:tls_version * tls_version
  -> ?signature_algorithms:signature_algorithm list
  -> ?certificates:own_cert
  -> ?acceptable_cas:X509.Distinguished_name.t list
  -> ?authenticator:X509.Authenticator.t
  -> ?session_cache:session_cache
  -> ?ticket_cache:ticket_cache
  -> ?alpn_protocols:string list
  -> ?groups:group list
  -> ?ip:Ipaddr.t
  -> unit
  -> (server, [> `Msg of string ]) result
(** [server ?ciphers ?version ?hashes ?certificates ?acceptable_cas ?authenticator ?alpn_protocols]
    is [server] configuration with the given parameters. Returns an error if the configuration is invalid. *)

val peer : client -> [ `host ] Domain_name.t -> client
(** [peer client name] is [client] with [name] as [peer_name] *)

val ip : client -> Ipaddr.t -> client
(** [ip client ip] is [client] with [ip] as [ip] *)

(** {1 Note on ALPN protocol selection}

    Both {!val:client} and {!val:server} constructors accept an [alpn_protocols] list. The list for server
    should be given in a descending order of preference. In the case of protocol selection, the server will
    iterate its list and select the first element that the client's list also advertises.

    For example, if the client advertises [["foo"; "bar"; "baz"]] and the server has [["bar"; "foo"]],
    ["bar"] will be selected as the protocol of the handshake. *)

(** {1 Utility functions} *)

val min_rsa_key_size : int
(** [min_rsa_key_size] is minimal RSA modulus key size in bits (currently 1024) *)

val default_ciphers : Ciphersuite.ciphersuite list
(** [default_ciphers] are all the ciphersuites of this library, in order of
    preference. AES-GCM comes first when the CPU has AES instructions that this
    library uses. Otherwise ChaCha20-Poly1305 comes first: the portable AES uses
    lookup tables and is not constant-time. The server's order decides the
    cipher, so a client without AES instructions still uses the portable AES-GCM
    with a server that prefers AES. The defaults for signature algorithms and
    groups are {!Core.signature_algorithms} and {!Core.supported_groups}. *)

(** {1 Internal use only} *)

val of_client : client -> config
(** [of_client client] is a client configuration for [client] *)

val of_server : server -> config
(** [of_server server] is a server configuration for [server] *)
