external compress :
   bytes
  -> string
  -> int
  -> int
  -> unit
  = "ache_mc_sha256_compress"
[@@noalloc]

external impl : unit -> int = "ache_mc_sha256_impl" [@@noalloc]

let digest_size = 32
let block_size = 64

type ctx =
  { state : string
  ; pending : string
  ; length : int
  }

let iv =
  let b = Bytes.create 32 in
  List.iteri
    (fun i w -> Bytes.set_int32_ne b (4 * i) w)
    [ 0x6a09e667l
    ; 0xbb67ae85l
    ; 0x3c6ef372l
    ; 0xa54ff53al
    ; 0x510e527fl
    ; 0x9b05688cl
    ; 0x1f83d9abl
    ; 0x5be0cd19l
    ];
  Bytes.unsafe_to_string b

let empty = { state = iv; pending = ""; length = 0 }

let feed ctx msg =
  let len = String.length msg in
  if len = 0
  then ctx
  else
    let have = String.length ctx.pending in
    if have + len < block_size
    then { ctx with pending = ctx.pending ^ msg; length = ctx.length + len }
    else
      let st = Bytes.of_string ctx.state in
      let off =
        if have = 0
        then 0
        else begin
          let fill = block_size - have in
          compress st (ctx.pending ^ String.sub msg 0 fill) 0 1;
          fill
        end
      in
      let blocks = (len - off) / block_size in
      if blocks > 0 then compress st msg off blocks;
      let rest = off + (blocks * block_size) in
      { state = Bytes.unsafe_to_string st
      ; pending = String.sub msg rest (len - rest)
      ; length = ctx.length + len
      }

let finish state prior msg =
  let len = String.length msg in
  let st = Bytes.of_string state in
  let blocks = len / block_size in
  if blocks > 0 then compress st msg 0 blocks;
  let rest = len - (blocks * block_size) in
  let padded = if rest < 56 then block_size else 2 * block_size in
  let last = Bytes.make padded '\x00' in
  Bytes.blit_string msg (blocks * block_size) last 0 rest;
  Bytes.unsafe_set last rest '\x80';
  Bytes.set_int64_be last (padded - 8) (Int64.of_int ((prior + len) * 8));
  compress st (Bytes.unsafe_to_string last) 0 (padded / block_size);
  for i = 0 to 7 do
    Bytes.set_int32_be st (4 * i) (Bytes.get_int32_ne st (4 * i))
  done;
  Bytes.unsafe_to_string st

let get ctx =
  finish ctx.state (ctx.length - String.length ctx.pending) ctx.pending

let digest msg = finish iv 0 msg

let keyed key byte =
  let key = if String.length key > block_size then digest key else key in
  let b = Bytes.make block_size '\x00' in
  Bytes.blit_string key 0 b 0 (String.length key);
  let pad = Int64.mul (Int64.of_int byte) 0x0101010101010101L in
  for i = 0 to (block_size / 8) - 1 do
    Bytes.set_int64_ne
      b
      (8 * i)
      (Int64.logxor (Bytes.get_int64_ne b (8 * i)) pad)
  done;
  let st = Bytes.of_string iv in
  compress st (Bytes.unsafe_to_string b) 0 1;
  Bytes.unsafe_to_string st

let hmac_keyed inner outer msg =
  finish outer block_size (finish inner block_size msg)

let hmac ~key msg = hmac_keyed (keyed key 0x36) (keyed key 0x5c) msg
let hkdf_extract ~salt ikm = hmac ~key:salt ikm

let hkdf_expand ~prk ~info length =
  if length < 0
  then failwith "len must be non-negative"
  else if length > 255 * digest_size
  then failwith "len must be at most 255 * digest_size";
  let inner = keyed prk 0x36
  and outer = keyed prk 0x5c in
  let n = (length + digest_size - 1) / digest_size in
  let out = Bytes.create (n * digest_size) in
  let prev = ref "" in
  for i = 1 to n do
    let t =
      hmac_keyed
        inner
        outer
        (String.concat "" [ !prev; info; String.make 1 (Char.chr i) ])
    in
    Bytes.blit_string t 0 out ((i - 1) * digest_size) digest_size;
    prev := t
  done;
  Bytes.sub_string out 0 length
