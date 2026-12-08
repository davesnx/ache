open State

val derive_master_secret :
   session_data
  -> string
  -> string list
  -> Core.master_secret

val initialise_crypto_ctx : session_data -> crypto_context * crypto_context

val finished :
   Ciphersuite.ciphersuite12
  -> string
  -> string
  -> string list
  -> string

val pseudo_random_function :
   Ciphersuite.ciphersuite12
  -> int
  -> string
  -> string
  -> string
  -> string
(** [pseudo_random_function cipher length secret label seed] *)
