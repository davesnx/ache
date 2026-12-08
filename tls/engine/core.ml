(** Core type definitions *)

open Packet
open Ciphersuite

let ( let* ) = Result.bind
let guard p e = if p then Ok () else Error e

let split_str ?(start = 0) str off =
  ( String.sub str start off
  , String.sub str (start + off) (String.length str - off - start) )

let map_reader_error r = Result.map_error (fun e -> `Fatal e) r

type tls_version =
  [ `TLS_1_2
  | `TLS_1_3
  ]

type tls_any_version =
  [ tls_version
  | `Unsupported of int
    (** the minor byte of a version 3.x that this library does not support *)
  ]

let minor_version : [< tls_any_version ] -> int = function
  | `TLS_1_2 -> 3
  | `TLS_1_3 -> 4
  | `Unsupported minor -> minor

let pp_tls_any_version ppf = function
  | `TLS_1_2 -> Fmt.string ppf "TLS 1.2"
  | `TLS_1_3 -> Fmt.string ppf "TLS 1.3"
  | `Unsupported 0 -> Fmt.string ppf "SSL 3.0"
  | `Unsupported minor -> Fmt.pf ppf "TLS 1.%u" (minor - 1)

let pp_tls_version ppf (v : tls_version) =
  pp_tls_any_version ppf (v :> tls_any_version)

let compare_tls_version (a : tls_version) (b : tls_version) =
  Int.compare (minor_version a) (minor_version b)

let supported_protocol_version (min, max) v =
  compare_tls_version min v <= 0 && compare_tls_version v max <= 0

let all_versions range =
  List.filter (supported_protocol_version range) [ `TLS_1_3; `TLS_1_2 ]

let any_version_to_version : tls_any_version -> tls_version option = function
  | #tls_version as v -> Some v
  | `Unsupported _ -> None

let tls_any_version_of_pair : int * int -> tls_any_version option = function
  | 3, 3 -> Some `TLS_1_2
  | 3, 4 -> Some `TLS_1_3
  | 3, minor -> Some (`Unsupported minor)
  | _ -> None

let max_protocol_version (_, hi) = hi
let min_protocol_version (lo, _) = lo

type tls_hdr =
  { content_type : content_type
  ; version : tls_any_version
  }

let pp_tls_hdr ppf { content_type; version } =
  Fmt.pf
    ppf
    "content type: %a version: %a"
    pp_content_type
    content_type
    pp_tls_any_version
    version

module SessionID = struct
  type t = string

  let compare = String.compare
  let hash t = Hashtbl.hash t
  let equal = String.equal
end

module PreSharedKeyID = struct
  type t = string

  let compare = String.compare
  let hash t = Hashtbl.hash t
  let equal = String.equal
end

type psk_identity = (string * int32) * string

let binders_len psks =
  let binder_len (_, binder) =
    String.length binder + 1
    (* binder len *)
  in
  2 (* binder len *) + List.fold_left ( + ) 0 (List.map binder_len psks)

type group =
  [ `X25519
  | `P256
  | `P384
  | `P521
  ]

let group_to_id : group -> int = function
  | `P256 -> 23
  | `P384 -> 24
  | `P521 -> 25
  | `X25519 -> 29

let supported_groups : group list = [ `X25519; `P384; `P256; `P521 ]

let group_of_id id =
  List.find_opt (fun g -> group_to_id g = id) supported_groups

let pp_group ppf (g : group) =
  Fmt.string
    ppf
    (match g with
    | `X25519 -> "X25519"
    | `P256 -> "P256"
    | `P384 -> "P384"
    | `P521 -> "P521")

type signature_algorithm =
  [ `ECDSA_SECP256R1_SHA256
  | `ECDSA_SECP384R1_SHA384
  | `ECDSA_SECP521R1_SHA512
  | `ED25519
  | `RSA_PSS_RSAENC_SHA256
  | `RSA_PSS_RSAENC_SHA384
  | `RSA_PSS_RSAENC_SHA512
  | `RSA_PKCS1_SHA256
  | `RSA_PKCS1_SHA384
  | `RSA_PKCS1_SHA512
  ]

type signature_scheme =
  { id : int
  ; name : string
  ; key : X509.Key_type.t
  ; scheme : X509.Key_type.signature_scheme
  ; hash : Digestif.hash'
  ; tls13 : bool  (** TLS 1.3 allows it in CertificateVerify *)
  }

let signature_scheme : signature_algorithm -> signature_scheme =
  let v id name key scheme hash ~tls13 =
    { id; name; key; scheme; hash; tls13 }
  in
  function
  | `ECDSA_SECP256R1_SHA256 ->
    v 0x0403 "ecdsa_secp256r1_sha256" `P256 `ECDSA `SHA256 ~tls13:true
  | `ECDSA_SECP384R1_SHA384 ->
    v 0x0503 "ecdsa_secp384r1_sha384" `P384 `ECDSA `SHA384 ~tls13:true
  | `ECDSA_SECP521R1_SHA512 ->
    v 0x0603 "ecdsa_secp521r1_sha512" `P521 `ECDSA `SHA512 ~tls13:true
  | `ED25519 -> v 0x0807 "ed25519" `ED25519 `ED25519 `SHA512 ~tls13:true
  | `RSA_PSS_RSAENC_SHA256 ->
    v 0x0804 "rsa_pss_rsae_sha256" `RSA `RSA_PSS `SHA256 ~tls13:true
  | `RSA_PSS_RSAENC_SHA384 ->
    v 0x0805 "rsa_pss_rsae_sha384" `RSA `RSA_PSS `SHA384 ~tls13:true
  | `RSA_PSS_RSAENC_SHA512 ->
    v 0x0806 "rsa_pss_rsae_sha512" `RSA `RSA_PSS `SHA512 ~tls13:true
  | `RSA_PKCS1_SHA256 ->
    v 0x0401 "rsa_pkcs1_sha256" `RSA `RSA_PKCS1 `SHA256 ~tls13:false
  | `RSA_PKCS1_SHA384 ->
    v 0x0501 "rsa_pkcs1_sha384" `RSA `RSA_PKCS1 `SHA384 ~tls13:false
  | `RSA_PKCS1_SHA512 ->
    v 0x0601 "rsa_pkcs1_sha512" `RSA `RSA_PKCS1 `SHA512 ~tls13:false

let signature_algorithms : signature_algorithm list =
  [ `ECDSA_SECP256R1_SHA256
  ; `ECDSA_SECP384R1_SHA384
  ; `ECDSA_SECP521R1_SHA512
  ; `ED25519
  ; `RSA_PSS_RSAENC_SHA256
  ; `RSA_PSS_RSAENC_SHA384
  ; `RSA_PSS_RSAENC_SHA512
  ; `RSA_PKCS1_SHA256
  ; `RSA_PKCS1_SHA384
  ; `RSA_PKCS1_SHA512
  ]

let signature_algorithm_of_id id =
  List.find_opt (fun sa -> (signature_scheme sa).id = id) signature_algorithms

let pp_signature_algorithm ppf sa = Fmt.string ppf (signature_scheme sa).name
let tls13_sigalg sa = (signature_scheme sa).tls13

let key_type_of_x509 : X509.Key_type.t -> key_type = function
  | `RSA -> `RSA
  | `ED25519 | `P256 | `P384 | `P521 -> `EC

let certificate_key_type cert =
  key_type_of_x509 (X509.Public_key.key_type (X509.Certificate.public_key cert))

let sigalg_key_type sa = key_type_of_x509 (signature_scheme sa).key

let sigalg_matches_key (key : X509.Key_type.t) sa =
  (signature_scheme sa).key = key

type client_extension =
  [ `Hostname of [ `host ] Domain_name.t
  | `MaxFragmentLength of max_fragment_length
  | `SupportedGroups of group list
  | `SecureRenegotiation of string
  | `Padding of int
  | `SignatureAlgorithms of signature_algorithm list
  | `ExtendedMasterSecret
  | `ALPN of string list
  | `KeyShare of (group * string) list
  | `EarlyDataIndication
  | `PreSharedKeys of psk_identity list
  | `SupportedVersions of tls_any_version list
  | `PostHandshakeAuthentication
  | `Cookie of string
  | `PskKeyExchangeModes of psk_key_exchange_mode list
  | `ECPointFormats
  | `UnknownExtension of int * string
  ]

type server13_extension =
  [ `KeyShare of group * string
  | `PreSharedKey of int
  | `SelectedVersion of tls_version (* only used internally in writer!! *)
  ]

type server_extension =
  [ server13_extension
  | `Hostname
  | `MaxFragmentLength of max_fragment_length
  | `SecureRenegotiation of string
  | `ExtendedMasterSecret
  | `ALPN of string
  | `ECPointFormats
  | `UnknownExtension of int * string
  ]

type encrypted_extension =
  [ `Hostname
  | `MaxFragmentLength of max_fragment_length
  | `SupportedGroups of group list
  | `ALPN of string
  | `EarlyDataIndication
  | `UnknownExtension of int * string
  ]

type hello_retry_extension =
  [ `SelectedGroup of group (* only used internally in writer!! *)
  | `Cookie of string
  | `SelectedVersion of tls_version (* only used internally in writer!! *)
  | `UnknownExtension of int * string
  ]

type client_hello =
  { client_version : tls_any_version
  ; client_random : string
  ; sessionid : SessionID.t option
  ; ciphersuites : offered list
  ; extensions : client_extension list
  }

type server_hello =
  { server_version : tls_version
  ; server_random : string
  ; sessionid : SessionID.t option
  ; ciphersuite : ciphersuite
  ; extensions : server_extension list
  }

type hello_retry =
  { retry_version : tls_version
  ; ciphersuite : ciphersuite13
  ; sessionid : SessionID.t option
  ; selected_group : group
  ; extensions : hello_retry_extension list
  }

type session_ticket_extension =
  [ `EarlyDataIndication of int32
  | `UnknownExtension of int * string
  ]

type session_ticket =
  { lifetime : int32
  ; age_add : int32
  ; nonce : string
  ; ticket : string
  ; extensions : session_ticket_extension list
  }

type certificate_request_extension =
  [ (* | `StatusRequest *)
    `SignatureAlgorithms of signature_algorithm list
  | (* | `SignedCertificateTimestamp *)
    `CertificateAuthorities of X509.Distinguished_name.t list
  | (* | `OidFilters *)
    (* | `SignatureAlgorithmsCert *)
    `UnknownExtension of int * string
  ]

type tls_handshake =
  | HelloRequest
  | HelloRetryRequest of hello_retry
  | EncryptedExtensions of encrypted_extension list
  | ServerHelloDone
  | ClientHello of client_hello
  | ServerHello of server_hello
  | Certificate of string
  | ServerKeyExchange of string
  | CertificateRequest of string
  | ClientKeyExchange of string
  | CertificateVerify of string
  | Finished of string
  | SessionTicket of session_ticket
  | KeyUpdate of key_update_request_type
  | EndOfEarlyData

let pp_handshake ppf = function
  | HelloRequest -> Fmt.string ppf "HelloRequest"
  | HelloRetryRequest _ -> Fmt.string ppf "HelloRetryRequest"
  | EncryptedExtensions _ -> Fmt.string ppf "EncryptedExtensions"
  | ServerHelloDone -> Fmt.string ppf "ServerHelloDone"
  | ClientHello _ -> Fmt.string ppf "ClientHello"
  | ServerHello _ -> Fmt.string ppf "ServerHello"
  | Certificate _ -> Fmt.string ppf "Certificate"
  | ServerKeyExchange _ -> Fmt.string ppf "ServerKeyExchange"
  | CertificateRequest _ -> Fmt.string ppf "CertificateRequest"
  | ClientKeyExchange _ -> Fmt.string ppf "ClientKeyExchange"
  | CertificateVerify _ -> Fmt.string ppf "CertificateVerify"
  | Finished _ -> Fmt.string ppf "Finished"
  | SessionTicket _ -> Fmt.string ppf "SessionTicket"
  | KeyUpdate _ -> Fmt.string ppf "KeyUpdate"
  | EndOfEarlyData -> Fmt.string ppf "EndOfEarlyData"

let src = Logs.Src.create "tls.tracing" ~doc:"TLS tracing"

module Tracing = struct
  include (val Logs.src_log src : Logs.LOG)

  let enabled () =
    match Logs.Src.level src with Some Logs.Debug -> true | _ -> false

  let cs ~tag buf =
    if enabled () then debug (fun m -> m "%s@.%a" tag (Ohex.pp_hexdump ()) buf)

  let hs ~tag hs =
    if enabled () then debug (fun m -> m "%s %a" tag pp_handshake hs)
end

type tls_alert = alert_level * alert_type

type master_secret = string
(** the master secret of a TLS connection *)

type psk13 =
  { identifier : string
  ; obfuscation : int32
  ; secret : string
  ; lifetime : int32
  ; early_data : int32
  ; issued_at : Ptime.t
    (* origin : [ `Resumption | `External ] (* using different labels for
       binder_key *) *)
  }

type epoch_state =
  [ `ZeroRTT
  | `Established
  ]

type epoch_data =
  { side : [ `Client | `Server ]
  ; state : epoch_state
  ; protocol_version : tls_version
  ; ciphersuite : Ciphersuite.ciphersuite
  ; peer_random : string
  ; peer_certificate_chain : X509.Certificate.t list
  ; peer_certificate : X509.Certificate.t option
  ; peer_name : [ `host ] Domain_name.t option
  ; trust_anchor : X509.Certificate.t option
  ; received_certificates : X509.Certificate.t list
  ; own_random : string
  ; own_certificate : X509.Certificate.t list
  ; own_private_key : X509.Private_key.t option
  ; own_name : [ `host ] Domain_name.t option
  ; master_secret : master_secret
  ; exporter_master_secret : master_secret
  ; session_id : SessionID.t
  ; extended_ms : bool
  ; alpn_protocol : string option
  ; tls_unique : string option
  }
(** information about an open session *)

let supports_key_usage ?(not_present = false) usage cert =
  match X509.Extension.(find Key_usage (X509.Certificate.extensions cert)) with
  | None -> not_present
  | Some (_, kus) -> List.mem usage kus

let supports_extended_key_usage ?(not_present = false) usage cert =
  match
    X509.Extension.(find Ext_key_usage (X509.Certificate.extensions cert))
  with
  | None -> not_present
  | Some (_, kus) -> List.mem usage kus
