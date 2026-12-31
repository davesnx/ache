(** The cipher suites of TLS 1.3, and those of TLS 1.2 with ECDHE and an AEAD. *)

type aead_cipher =
  | AES_128_GCM
  | AES_256_GCM
  | CHACHA20_POLY1305

type hash =
  [ `SHA256
  | `SHA384
  ]

type key_type =
  [ `RSA
  | `EC
  ]

type ciphersuite13 =
  [ `AES_128_GCM_SHA256
  | `AES_256_GCM_SHA384
  | `CHACHA20_POLY1305_SHA256
  ]

type ciphersuite12 =
  [ `ECDHE_RSA_WITH_AES_128_GCM_SHA256
  | `ECDHE_RSA_WITH_AES_256_GCM_SHA384
  | `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256
  | `ECDHE_ECDSA_WITH_AES_128_GCM_SHA256
  | `ECDHE_ECDSA_WITH_AES_256_GCM_SHA384
  | `ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256
  ]

type ciphersuite =
  [ ciphersuite13
  | ciphersuite12
  ]

type suite =
  { id : int
  ; name : string
  ; aead : aead_cipher
  ; hash : hash
  ; key_types : key_type list  (** the certificate keys that the suite allows *)
  }

let suite : [< ciphersuite ] -> suite = function
  | `AES_128_GCM_SHA256 ->
    { id = 0x1301
    ; name = "TLS_AES_128_GCM_SHA256"
    ; aead = AES_128_GCM
    ; hash = `SHA256
    ; key_types = [ `RSA; `EC ]
    }
  | `AES_256_GCM_SHA384 ->
    { id = 0x1302
    ; name = "TLS_AES_256_GCM_SHA384"
    ; aead = AES_256_GCM
    ; hash = `SHA384
    ; key_types = [ `RSA; `EC ]
    }
  | `CHACHA20_POLY1305_SHA256 ->
    { id = 0x1303
    ; name = "TLS_CHACHA20_POLY1305_SHA256"
    ; aead = CHACHA20_POLY1305
    ; hash = `SHA256
    ; key_types = [ `RSA; `EC ]
    }
  | `ECDHE_RSA_WITH_AES_128_GCM_SHA256 ->
    { id = 0xC02F
    ; name = "TLS_ECDHE_RSA_WITH_AES_128_GCM_SHA256"
    ; aead = AES_128_GCM
    ; hash = `SHA256
    ; key_types = [ `RSA ]
    }
  | `ECDHE_RSA_WITH_AES_256_GCM_SHA384 ->
    { id = 0xC030
    ; name = "TLS_ECDHE_RSA_WITH_AES_256_GCM_SHA384"
    ; aead = AES_256_GCM
    ; hash = `SHA384
    ; key_types = [ `RSA ]
    }
  | `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 ->
    { id = 0xCCA8
    ; name = "TLS_ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256"
    ; aead = CHACHA20_POLY1305
    ; hash = `SHA256
    ; key_types = [ `RSA ]
    }
  | `ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 ->
    { id = 0xC02B
    ; name = "TLS_ECDHE_ECDSA_WITH_AES_128_GCM_SHA256"
    ; aead = AES_128_GCM
    ; hash = `SHA256
    ; key_types = [ `EC ]
    }
  | `ECDHE_ECDSA_WITH_AES_256_GCM_SHA384 ->
    { id = 0xC02C
    ; name = "TLS_ECDHE_ECDSA_WITH_AES_256_GCM_SHA384"
    ; aead = AES_256_GCM
    ; hash = `SHA384
    ; key_types = [ `EC ]
    }
  | `ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256 ->
    { id = 0xCCA9
    ; name = "TLS_ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256"
    ; aead = CHACHA20_POLY1305
    ; hash = `SHA256
    ; key_types = [ `EC ]
    }

let all : ciphersuite list =
  [ `AES_128_GCM_SHA256
  ; `AES_256_GCM_SHA384
  ; `CHACHA20_POLY1305_SHA256
  ; `ECDHE_RSA_WITH_AES_128_GCM_SHA256
  ; `ECDHE_RSA_WITH_AES_256_GCM_SHA384
  ; `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256
  ; `ECDHE_ECDSA_WITH_AES_128_GCM_SHA256
  ; `ECDHE_ECDSA_WITH_AES_256_GCM_SHA384
  ; `ECDHE_ECDSA_WITH_CHACHA20_POLY1305_SHA256
  ]

let rec find_id (id : int) = function
  | [] -> None
  | (id', x) :: _ when Int.equal id id' -> Some x
  | _ :: rest -> find_id id rest

let by_id = List.map (fun c -> (suite c).id, c) all
let of_id id = find_id id by_id
let pp_ciphersuite ppf c = Fmt.string ppf (suite c).name
let allows_key_type key_type c = List.mem key_type (suite c).key_types

let ciphersuite_to_ciphersuite13 : ciphersuite -> ciphersuite13 option =
  function
  | #ciphersuite13 as c -> Some c
  | #ciphersuite12 -> None

let ciphersuite_to_ciphersuite12 : ciphersuite -> ciphersuite12 option =
  function
  | #ciphersuite12 as c -> Some c
  | #ciphersuite13 -> None

type offered =
  [ ciphersuite
  | `EMPTY_RENEGOTIATION_INFO_SCSV
  | `FALLBACK_SCSV
  ]
(** The values of the cipher suite list in a ClientHello: the suites and the
    signalling values of RFC 5746 and RFC 7507. *)

let offered_to_id : offered -> int = function
  | #ciphersuite as c -> (suite c).id
  | `EMPTY_RENEGOTIATION_INFO_SCSV -> 0x00FF
  | `FALLBACK_SCSV -> 0x5600

let offered_of_id id : offered option =
  match id with
  | 0x00FF -> Some `EMPTY_RENEGOTIATION_INFO_SCSV
  | 0x5600 -> Some `FALLBACK_SCSV
  | id -> (of_id id :> offered option)

let offered_to_ciphersuite : offered -> ciphersuite option = function
  | #ciphersuite as c -> Some c
  | `EMPTY_RENEGOTIATION_INFO_SCSV | `FALLBACK_SCSV -> None

let digest : hash -> (module Digestif.S) = function
  | `SHA256 -> (module Digestif.SHA256)
  | `SHA384 -> (module Digestif.SHA384)

let key_length = function
  | AES_128_GCM -> 16
  | AES_256_GCM | CHACHA20_POLY1305 -> 32

(** The part of the nonce that comes from the TLS 1.2 key block: RFC 5288
    section 3 and RFC 7905 section 2. *)
let fixed_iv_length_12 = function
  | AES_128_GCM | AES_256_GCM -> 4
  | CHACHA20_POLY1305 -> 12

let nonce_length = 12
let tag_length = 16
