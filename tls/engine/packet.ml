(** Magic numbers of the TLS protocol. *)

(* HACK: 24 bits type not in cstruct *)
let get_uint24_len ~off buf =
  (String.get_uint16_be buf off * 0x100) + String.get_uint8 buf (off + 2)

let set_uint24_len ~off buf num =
  Bytes.set_uint16_be buf off (num / 0x100);
  Bytes.set_uint8 buf (off + 2) (num mod 0x100)

let record_header_size = 5

(* TLS record content type *)
type content_type =
  | CHANGE_CIPHER_SPEC
  | ALERT
  | HANDSHAKE
  | APPLICATION_DATA

let content_type_to_int = function
  | CHANGE_CIPHER_SPEC -> 20
  | ALERT -> 21
  | HANDSHAKE -> 22
  | APPLICATION_DATA -> 23

and int_to_content_type = function
  | 20 -> Some CHANGE_CIPHER_SPEC
  | 21 -> Some ALERT
  | 22 -> Some HANDSHAKE
  | 23 -> Some APPLICATION_DATA
  | _ -> None

let content_type_to_string = function
  | CHANGE_CIPHER_SPEC -> "change cipher spec"
  | ALERT -> "alert"
  | HANDSHAKE -> "handshake"
  | APPLICATION_DATA -> "application data"

let pp_content_type ppf ct = Fmt.string ppf (content_type_to_string ct)

(* TLS alert level *)
type alert_level =
  | WARNING
  | FATAL

let pp_alert_level ppf = function
  | WARNING -> Fmt.string ppf "warning"
  | FATAL -> Fmt.string ppf "fatal"

let alert_level_to_int = function WARNING -> 1 | FATAL -> 2

and int_to_alert_level = function
  | 1 -> Some WARNING
  | 2 -> Some FATAL
  | _ -> None

(* TLS alert types *)
type alert_type =
  | CLOSE_NOTIFY [@id 0] (*RFC5246*)
  | UNEXPECTED_MESSAGE [@id 10] (*RFC5246*)
  | BAD_RECORD_MAC [@id 20] (*RFC5246*)
  | RECORD_OVERFLOW [@id 22] (*RFC5246*)
  | HANDSHAKE_FAILURE [@id 40] (*RFC5246*)
  | BAD_CERTIFICATE [@id 42] (*RFC5246*)
  | CERTIFICATE_EXPIRED [@id 45] (*RFC5246*)
  | CERTIFICATE_UNKNOWN [@id 46] (*RFC5246*)
  | ILLEGAL_PARAMETER [@id 47] (*RFC5246*)
  | DECODE_ERROR [@id 50] (*RFC5246*)
  | DECRYPT_ERROR [@id 51] (*RFC5246*)
  | PROTOCOL_VERSION [@id 70] (*RFC5246*)
  | INAPPROPRIATE_FALLBACK [@id 86] (*draft-ietf-tls-downgrade-scsv*)
  | USER_CANCELED [@id 90] (*RFC5246*)
  | NO_RENEGOTIATION [@id 100] (*RFC5246*)
  | MISSING_EXTENSION [@id 109] (*RFC8446*)
  | UNSUPPORTED_EXTENSION [@id 110] (*RFC5246*)
  | UNRECOGNIZED_NAME [@id 112] (*RFC6066*)
  | NO_APPLICATION_PROTOCOL [@id 120] (*RFC7301*)
  | UNKNOWN of int

let alert_type_to_string = function
  | CLOSE_NOTIFY -> "close notify"
  | UNEXPECTED_MESSAGE -> "unexpected message"
  | BAD_RECORD_MAC -> "bad record mac"
  | RECORD_OVERFLOW -> "record overflow"
  | HANDSHAKE_FAILURE -> "handshake failure"
  | BAD_CERTIFICATE -> "bad certificate"
  | CERTIFICATE_EXPIRED -> "certificate expired"
  | CERTIFICATE_UNKNOWN -> "certificate unknown"
  | ILLEGAL_PARAMETER -> "illegal parameter"
  | DECODE_ERROR -> "decode error"
  | DECRYPT_ERROR -> "decrypt error"
  | PROTOCOL_VERSION -> "protocol version"
  | INAPPROPRIATE_FALLBACK -> "inappropriate fallback"
  | USER_CANCELED -> "user canceled"
  | NO_RENEGOTIATION -> "no renegotiation"
  | MISSING_EXTENSION -> "missing extension"
  | UNSUPPORTED_EXTENSION -> "unsupported extension"
  | UNRECOGNIZED_NAME -> "unrecognized name"
  | NO_APPLICATION_PROTOCOL -> "no application protocol"
  | UNKNOWN x -> "unknown " ^ string_of_int x

let alert_type_to_int = function
  | CLOSE_NOTIFY -> 0 (*RFC5246*)
  | UNEXPECTED_MESSAGE -> 10 (*RFC5246*)
  | BAD_RECORD_MAC -> 20 (*RFC5246*)
  | RECORD_OVERFLOW -> 22 (*RFC5246*)
  | HANDSHAKE_FAILURE -> 40 (*RFC5246*)
  | BAD_CERTIFICATE -> 42 (*RFC5246*)
  | CERTIFICATE_EXPIRED -> 45 (*RFC5246*)
  | CERTIFICATE_UNKNOWN -> 46 (*RFC5246*)
  | ILLEGAL_PARAMETER -> 47 (*RFC5246*)
  | DECODE_ERROR -> 50 (*RFC5246*)
  | DECRYPT_ERROR -> 51 (*RFC5246*)
  | PROTOCOL_VERSION -> 70 (*RFC5246*)
  | INAPPROPRIATE_FALLBACK -> 86 (*draft-ietf-tls-downgrade-scsv*)
  | USER_CANCELED -> 90 (*RFC5246*)
  | NO_RENEGOTIATION -> 100 (*RFC5246*)
  | MISSING_EXTENSION -> 109 (*RFC8446*)
  | UNSUPPORTED_EXTENSION -> 110 (*RFC5246*)
  | UNRECOGNIZED_NAME -> 112 (*RFC6066*)
  | NO_APPLICATION_PROTOCOL -> 120 (*RFC7301*)
  | UNKNOWN x -> x

and int_to_alert_type = function
  | 0 -> CLOSE_NOTIFY
  | 10 -> UNEXPECTED_MESSAGE
  | 20 -> BAD_RECORD_MAC
  | 22 -> RECORD_OVERFLOW
  | 40 -> HANDSHAKE_FAILURE
  | 42 -> BAD_CERTIFICATE
  | 45 -> CERTIFICATE_EXPIRED
  | 46 -> CERTIFICATE_UNKNOWN
  | 47 -> ILLEGAL_PARAMETER
  | 50 -> DECODE_ERROR
  | 51 -> DECRYPT_ERROR
  | 70 -> PROTOCOL_VERSION
  | 86 -> INAPPROPRIATE_FALLBACK
  | 90 -> USER_CANCELED
  | 100 -> NO_RENEGOTIATION
  | 109 -> MISSING_EXTENSION
  | 110 -> UNSUPPORTED_EXTENSION
  | 112 -> UNRECOGNIZED_NAME
  | 120 -> NO_APPLICATION_PROTOCOL
  | x -> UNKNOWN x

let pp_alert ppf (lvl, typ) =
  Fmt.pf ppf "ALERT %a %s" pp_alert_level lvl (alert_type_to_string typ)

(* TLS handshake type *)
type handshake_type =
  | HELLO_REQUEST [@id 0]
  | CLIENT_HELLO [@id 1]
  | SERVER_HELLO [@id 2]
  | HELLO_VERIFY_REQUEST [@id 3] (*RFC6347*)
  | SESSION_TICKET [@id 4] (*RFC4507, RFC8446*)
  | END_OF_EARLY_DATA [@id 5] (*RFC8446*)
  | ENCRYPTED_EXTENSIONS [@id 8] (*RFC8446*)
  | CERTIFICATE [@id 11]
  | SERVER_KEY_EXCHANGE [@id 12]
  | CERTIFICATE_REQUEST [@id 13]
  | SERVER_HELLO_DONE [@id 14]
  | CERTIFICATE_VERIFY [@id 15]
  | CLIENT_KEY_EXCHANGE [@id 16]
  | FINISHED [@id 20]
  | CERTIFICATE_URL [@id 21] (*RFC4366*)
  | CERTIFICATE_STATUS [@id 22] (*RFC4366*)
  | SUPPLEMENTAL_DATA [@id 23] (*RFC4680*)
  | KEY_UPDATE [@id 24] (*RFC8446*)
  | MESSAGE_HASH [@id 254]
(*RFC8446*)

let handshake_type_to_int = function
  | HELLO_REQUEST -> 0
  | CLIENT_HELLO -> 1
  | SERVER_HELLO -> 2
  | HELLO_VERIFY_REQUEST -> 3 (*RFC6347*)
  | SESSION_TICKET -> 4 (*RFC4507, RFC8446*)
  | END_OF_EARLY_DATA -> 5 (*RFC8446*)
  | ENCRYPTED_EXTENSIONS -> 8 (*RFC8446*)
  | CERTIFICATE -> 11
  | SERVER_KEY_EXCHANGE -> 12
  | CERTIFICATE_REQUEST -> 13
  | SERVER_HELLO_DONE -> 14
  | CERTIFICATE_VERIFY -> 15
  | CLIENT_KEY_EXCHANGE -> 16
  | FINISHED -> 20
  | CERTIFICATE_URL -> 21 (*RFC4366*)
  | CERTIFICATE_STATUS -> 22 (*RFC4366*)
  | SUPPLEMENTAL_DATA -> 23 (*RFC4680*)
  | KEY_UPDATE -> 24 (*RFC8446*)
  | MESSAGE_HASH -> 254 (*RFC8446*)

and int_to_handshake_type = function
  | 0 -> Some HELLO_REQUEST
  | 1 -> Some CLIENT_HELLO
  | 2 -> Some SERVER_HELLO
  | 3 -> Some HELLO_VERIFY_REQUEST
  | 4 -> Some SESSION_TICKET
  | 5 -> Some END_OF_EARLY_DATA
  | 8 -> Some ENCRYPTED_EXTENSIONS
  | 11 -> Some CERTIFICATE
  | 12 -> Some SERVER_KEY_EXCHANGE
  | 13 -> Some CERTIFICATE_REQUEST
  | 14 -> Some SERVER_HELLO_DONE
  | 15 -> Some CERTIFICATE_VERIFY
  | 16 -> Some CLIENT_KEY_EXCHANGE
  | 20 -> Some FINISHED
  | 21 -> Some CERTIFICATE_URL
  | 22 -> Some CERTIFICATE_STATUS
  | 23 -> Some SUPPLEMENTAL_DATA
  | 24 -> Some KEY_UPDATE
  | 254 -> Some MESSAGE_HASH
  | _ -> None

(* TLS certificate types *)
type client_certificate_type =
  | RSA_SIGN [@id 1] (*RFC5246*)
  | ECDSA_SIGN [@id 64]
(*RFC4492*)

let client_certificate_type_to_int = function
  | RSA_SIGN -> 1 (*RFC5246*)
  | ECDSA_SIGN -> 64 (*RFC4492*)

and int_to_client_certificate_type = function
  | 1 -> Some RSA_SIGN
  | 64 -> Some ECDSA_SIGN
  | _ -> None

(* TLS compression methods, used in hello packets *)
type compression_method = NULL [@id 0]

let compression_method_to_int = function NULL -> 0
and int_to_compression_method = function 0 -> Some NULL | _ -> None

(* TLS extensions in hello packets from RFC 6066, formerly RFC 4366 *)
type extension_type =
  | SERVER_NAME [@id 0]
  | MAX_FRAGMENT_LENGTH [@id 1]
  | SUPPORTED_GROUPS [@id 10] (*RFC4492, RFC8446*)
  | EC_POINT_FORMATS [@id 11] (*RFC4492*)
  | SIGNATURE_ALGORITHMS [@id 13] (*RFC5246*)
  | APPLICATION_LAYER_PROTOCOL_NEGOTIATION [@id 16] (*RFC7301*)
  | PADDING [@id 21] (*RFC7685*)
  | EXTENDED_MASTER_SECRET [@id 23] (*RFC7627*)
  | SESSION_TICKET [@id 35] (*RFC4507*)
  | PRE_SHARED_KEY [@id 41] (*RFC8446*)
  | EARLY_DATA [@id 42] (*RFC8446*)
  | SUPPORTED_VERSIONS [@id 43] (*RFC8446*)
  | COOKIE [@id 44] (*RFC8446*)
  | PSK_KEY_EXCHANGE_MODES [@id 45] (*RFC8446*)
  | CERTIFICATE_AUTHORITIES [@id 47] (*RFC8446*)
  | POST_HANDSHAKE_AUTH [@id 49] (*RFC8446*)
  | KEY_SHARE [@id 51] (*RFC8446*)
  | RENEGOTIATION_INFO [@id 0xFF01]
(*RFC5746*)

let extension_type_to_int = function
  | SERVER_NAME -> 0
  | MAX_FRAGMENT_LENGTH -> 1
  | SUPPORTED_GROUPS -> 10 (*RFC4492, RFC8446*)
  | EC_POINT_FORMATS -> 11 (*RFC4492*)
  | SIGNATURE_ALGORITHMS -> 13 (*RFC5246*)
  | APPLICATION_LAYER_PROTOCOL_NEGOTIATION -> 16 (*RFC7301*)
  | PADDING -> 21 (*RFC7685*)
  | EXTENDED_MASTER_SECRET -> 23 (*RFC7627*)
  | SESSION_TICKET -> 35 (*RFC4507*)
  | PRE_SHARED_KEY -> 41 (*RFC8446*)
  | EARLY_DATA -> 42 (*RFC8446*)
  | SUPPORTED_VERSIONS -> 43 (*RFC8446*)
  | COOKIE -> 44 (*RFC8446*)
  | PSK_KEY_EXCHANGE_MODES -> 45 (*RFC8446*)
  | CERTIFICATE_AUTHORITIES -> 47 (*RFC8446*)
  | POST_HANDSHAKE_AUTH -> 49 (*RFC8446*)
  | KEY_SHARE -> 51 (*RFC8446*)
  | RENEGOTIATION_INFO -> 0xFF01 (*RFC5746*)

and int_to_extension_type = function
  | 0 -> Some SERVER_NAME
  | 1 -> Some MAX_FRAGMENT_LENGTH
  | 10 -> Some SUPPORTED_GROUPS
  | 11 -> Some EC_POINT_FORMATS
  | 13 -> Some SIGNATURE_ALGORITHMS
  | 16 -> Some APPLICATION_LAYER_PROTOCOL_NEGOTIATION
  | 21 -> Some PADDING
  | 23 -> Some EXTENDED_MASTER_SECRET
  | 35 -> Some SESSION_TICKET
  | 41 -> Some PRE_SHARED_KEY
  | 42 -> Some EARLY_DATA
  | 43 -> Some SUPPORTED_VERSIONS
  | 44 -> Some COOKIE
  | 45 -> Some PSK_KEY_EXCHANGE_MODES
  | 47 -> Some CERTIFICATE_AUTHORITIES
  | 49 -> Some POST_HANDSHAKE_AUTH
  | 51 -> Some KEY_SHARE
  | 0xFF01 -> Some RENEGOTIATION_INFO
  | _ -> None

let extension_type_to_string et = string_of_int (extension_type_to_int et)

(* TLS maximum fragment length *)
type max_fragment_length =
  | TWO_9 [@id 1]
  | TWO_10 [@id 2]
  | TWO_11 [@id 3]
  | TWO_12 [@id 4]

let int_to_max_fragment_length = function
  | 1 -> Some TWO_9
  | 2 -> Some TWO_10
  | 3 -> Some TWO_11
  | 4 -> Some TWO_12
  | _ -> None

(* TLS 1.3 pre-shared key mode (4.2.9) *)
type psk_key_exchange_mode =
  | PSK_KE [@id 0]
  | PSK_KE_DHE [@id 1]

let psk_key_exchange_mode_to_int = function PSK_KE -> 0 | PSK_KE_DHE -> 1

and int_to_psk_key_exchange_mode = function
  | 0 -> Some PSK_KE
  | 1 -> Some PSK_KE_DHE
  | _ -> None

let named_curve = 3

type key_update_request_type =
  | UPDATE_NOT_REQUESTED [@id 0]
  | UPDATE_REQUESTED [@id 1]

let key_update_request_type_to_int = function
  | UPDATE_NOT_REQUESTED -> 0
  | UPDATE_REQUESTED -> 1

and int_to_key_update_request_type = function
  | 0 -> Some UPDATE_NOT_REQUESTED
  | 1 -> Some UPDATE_REQUESTED
  | _ -> None

let helloretryrequest =
  Digestif.SHA256.(to_raw_string (digest_string "HelloRetryRequest"))

let downgrade12 = "\x44\x4F\x57\x4E\x47\x52\x44\x01"
let downgrade11 = "\x44\x4F\x57\x4E\x47\x52\x44\x00"
