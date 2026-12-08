open State

val handle_change_cipher_spec :
   server_handshake_state
  -> handshake_state
  -> string
  -> (handshake_return, failure) result

val handle_handshake :
   server_handshake_state
  -> handshake_state
  -> string
  -> (handshake_return, failure) result
