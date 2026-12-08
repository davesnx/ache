module Uncommon = Uncommon

module type AEAD = Aead.AEAD

include Cipher_block
module Chacha20 = Chacha20
module SHA256 = Sha256
