open Uncommon

module Block = struct
  module type Core = sig
    type ekey
    type dkey

    val of_secret : string -> ekey * dkey
    val e_of_secret : string -> ekey
    val key : int array
    val block : int

    (* XXX currently unsafe point *)
    val encrypt :
       key:ekey
      -> blocks:int
      -> string
      -> int
      -> bytes
      -> int
      -> unit

    val decrypt :
       key:dkey
      -> blocks:int
      -> string
      -> int
      -> bytes
      -> int
      -> unit
  end

  module type CBC = sig
    type key

    val of_secret : string -> key
    val key_sizes : int array
    val block_size : int
    val encrypt : key:key -> iv:string -> string -> string
    val decrypt : key:key -> iv:string -> string -> string
    val next_iv : ?off:int -> string -> iv:string -> string

    val encrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit

    val decrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit

    val unsafe_encrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit

    val unsafe_decrypt_into :
       key:key
      -> iv:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> unit

    val unsafe_encrypt_into_inplace :
       key:key
      -> iv:string
      -> bytes
      -> dst_off:int
      -> int
      -> unit
  end

  module type GCM = sig
    include Aead.AEAD

    val key_sizes : int array
    val block_size : int
  end

  module type GCM_accel = sig
    type ekey
    type t

    val init : h:string -> t option

    val enc :
       ekey
      -> t
      -> iv:string
      -> adata:string
      -> string
      -> src_off:int
      -> bytes
      -> dst_off:int
      -> tag_off:int
      -> trailer:int
      -> int
      -> unit

    val dec :
       ekey
      -> t
      -> iv:string
      -> adata:string
      -> string
      -> src_off:int
      -> tag_off:int
      -> bytes
      -> dst_off:int
      -> int
      -> bool
  end

  module type CCM16 = sig
    include Aead.AEAD

    val key_sizes : int array
    val block_size : int
  end
end

module Counter = struct
  let of_octets cs = String.get_int64_be cs 0, String.get_int64_be cs 8

  let add (w1, w0) n =
    let hi = 0xffffffff00000000L
    and lo = 0x00000000ffffffffL in
    w1, Int64.(logor (logand hi w0) (add n w0 |> logand lo))

  let check_blocks blocks =
    if Int64.unsigned_compare (Int64.of_int blocks) 0xfffffffeL > 0
    then invalid_arg "CTR: too many blocks"
  [@@inline always]

  let unsafe_count_into (w1, w0) buf ~off ~blocks =
    let ctr = Bytes.create 16 in
    Bytes.set_int64_be ctr 0 w1;
    Bytes.set_int64_be ctr 8 w0;
    Native.count16be4 ~ctr buf ~off ~blocks
end

let check_offset ~tag ~buf ~off ~len actual_len =
  if off < 0 then invalid_arg "%s: %s off %u < 0" tag buf off;
  if len < 0 then invalid_arg "%s: %s len %u < 0" tag buf len;
  if actual_len - off < len
  then
    invalid_arg "%s: %s length %u - off %u < len %u" tag buf actual_len off len
[@@inline always]

module Modes = struct
  module CBC_of (Core : Block.Core) : Block.CBC = struct
    type key = Core.ekey * Core.dkey

    let key_sizes, block_size = Core.(key, block)
    let block = block_size
    let of_secret = Core.of_secret

    let check_block_size ~iv len =
      if String.length iv <> block
      then invalid_arg "CBC: IV length %u not of block size" (String.length iv);
      if len mod block <> 0
      then invalid_arg "CBC: argument length %u not of block size" len
    [@@inline always]

    let next_iv ?(off = 0) cs ~iv =
      check_block_size ~iv (String.length cs - off);
      if String.length cs > off
      then String.sub cs (String.length cs - block_size) block_size
      else iv

    let unsafe_encrypt_into_inplace ~key:(key, _) ~iv dst ~dst_off len =
      let rec loop iv iv_i dst_i = function
        | 0 -> ()
        | b ->
          Native.xor_into_bytes iv iv_i dst dst_i block;
          Core.encrypt
            ~key
            ~blocks:1
            (Bytes.unsafe_to_string dst)
            dst_i
            dst
            dst_i;
          (loop [@tailcall])
            (Bytes.unsafe_to_string dst)
            dst_i
            (dst_i + block)
            (b - 1)
      in
      loop iv 0 dst_off (len / block)

    let unsafe_encrypt_into ~key ~iv src ~src_off dst ~dst_off len =
      Bytes.unsafe_blit_string src src_off dst dst_off len;
      unsafe_encrypt_into_inplace ~key ~iv dst ~dst_off len

    let encrypt_into ~key ~iv src ~src_off dst ~dst_off len =
      check_block_size ~iv len;
      check_offset ~tag:"CBC" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset ~tag:"CBC" ~buf:"dst" ~off:dst_off ~len (Bytes.length dst);
      unsafe_encrypt_into ~key ~iv src ~src_off dst ~dst_off len

    let encrypt ~key ~iv src =
      let dst = Bytes.create (String.length src) in
      encrypt_into ~key ~iv src ~src_off:0 dst ~dst_off:0 (String.length src);
      Bytes.unsafe_to_string dst

    let unsafe_decrypt_into ~key:(_, key) ~iv src ~src_off dst ~dst_off len =
      let b = len / block in
      if b > 0
      then begin
        Core.decrypt ~key ~blocks:b src src_off dst dst_off;
        Native.xor_into_bytes iv 0 dst dst_off block;
        Native.xor_into_bytes src src_off dst (dst_off + block) ((b - 1) * block)
      end

    let decrypt_into ~key ~iv src ~src_off dst ~dst_off len =
      check_block_size ~iv len;
      check_offset ~tag:"CBC" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset ~tag:"CBC" ~buf:"dst" ~off:dst_off ~len (Bytes.length dst);
      unsafe_decrypt_into ~key ~iv src ~src_off dst ~dst_off len

    let decrypt ~key ~iv src =
      let len = String.length src in
      let msg = Bytes.create len in
      decrypt_into ~key ~iv src ~src_off:0 msg ~dst_off:0 len;
      Bytes.unsafe_to_string msg
  end

  module CTR_of (Core : Block.Core) = struct
    (* FIXME: CTR has more room for speedups. Like stitching. *)

    let block_size = Core.block

    let unsafe_stream_into ~key ~ctr buf ~off len =
      let blocks = imax 0 len / block_size in
      let slack = imax 0 len mod block_size in
      Counter.check_blocks (blocks + if slack = 0 then 0 else 1);
      Counter.unsafe_count_into ctr buf ~off ~blocks;
      Core.encrypt ~key ~blocks (Bytes.unsafe_to_string buf) off buf off;
      if slack <> 0
      then begin
        let buf' = Bytes.create block_size in
        let ctr = Counter.add ctr (Int64.of_int blocks) in
        Counter.unsafe_count_into ctr buf' ~off:0 ~blocks:1;
        Core.encrypt ~key ~blocks:1 (Bytes.unsafe_to_string buf') 0 buf' 0;
        Bytes.unsafe_blit buf' 0 buf (off + (blocks * block_size)) slack
      end

    let unsafe_encrypt_into ~key ~ctr src ~src_off dst ~dst_off len =
      unsafe_stream_into ~key ~ctr dst ~off:dst_off len;
      Uncommon.unsafe_xor_into src ~src_off dst ~dst_off len
  end

  module GHASH : sig
    type key

    val derive : string -> key
    val digesti : key:key -> string Uncommon.iter -> string

    val digesti_off_len :
       key:key
      -> (string * int * int) Uncommon.iter
      -> string

    val tagsize : int
  end = struct
    type key = string

    let keysize = Native.GHASH.keysize ()
    let tagsize = 16

    let derive cs =
      assert (String.length cs >= tagsize);
      let k = Bytes.create keysize in
      Native.GHASH.keyinit cs k;
      Bytes.unsafe_to_string k

    let digesti_off_len ~key i =
      let res = Bytes.make tagsize '\x00' in
      i (fun (cs, off, len) -> Native.GHASH.ghash key res cs off len);
      Bytes.unsafe_to_string res

    let digesti ~key i =
      let res = Bytes.make tagsize '\x00' in
      i (fun cs -> Native.GHASH.ghash key res cs 0 (String.length cs));
      Bytes.unsafe_to_string res
  end

  module GCM_of (C : Block.Core) (A : Block.GCM_accel with type ekey = C.ekey) :
    Block.GCM = struct
    assert (C.block = 16);;

    module CTR = CTR_of (C)

    type key =
      { key : C.ekey
      ; hkey : GHASH.key
      ; accel : A.t option
      }

    let tag_size = GHASH.tagsize
    let key_sizes, block_size = C.(key, block)
    let z128 = String.make block_size '\x00'

    let of_secret cs =
      let h = Bytes.create block_size in
      let key = C.e_of_secret cs in
      C.encrypt ~key ~blocks:1 z128 0 h 0;
      let h = Bytes.unsafe_to_string h in
      { key; hkey = GHASH.derive h; accel = A.init ~h }

    let bits64 cs = Int64.of_int (String.length cs * 8)

    let pack64s a b =
      let cs = Bytes.create 16 in
      Bytes.set_int64_be cs 0 a;
      Bytes.set_int64_be cs 8 b;
      Bytes.unsafe_to_string cs

    let counter ~hkey nonce =
      match String.length nonce with
      | 0 -> invalid_arg "GCM: invalid nonce of length 0"
      | 12 ->
        let w1, w2 = String.get_int64_be nonce 0, String.get_int32_be nonce 8 in
        w1, Int64.(shift_left (of_int32 w2) 32 |> add 1L)
      | _ ->
        Counter.of_octets
        @@ GHASH.digesti ~key:hkey
        @@ iter2 nonce (pack64s 0L (bits64 nonce))

    let accel_iv ~hkey nonce =
      if String.length nonce = 12
      then nonce
      else
        let w1, w0 = counter ~hkey nonce in
        pack64s w1 w0

    let unsafe_tag_into
          ~key
          ~hkey
          ~ctr
          ?(adata = "")
          cdata
          ~off
          ~len
          dst
          ~tag_off
      =
      CTR.unsafe_encrypt_into
        ~key
        ~ctr
        (GHASH.digesti_off_len
           ~key:hkey
           (iter3
              (adata, 0, String.length adata)
              (cdata, off, len)
              (pack64s (bits64 adata) (Int64.of_int (len * 8)), 0, 16)))
        ~src_off:0
        dst
        ~dst_off:tag_off
        tag_size

    let check_blocks len =
      if len < 0 then invalid_arg "GCM: negative length %d" len;
      Counter.check_blocks (len // block_size)
    [@@inline always]

    let unsafe_encrypt_into
          ~key:{ key; hkey; accel }
          ~nonce
          ?adata
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          ~trailer
          len
      =
      let clen = if trailer < 0 then len else len + 1 in
      check_blocks clen;
      match accel with
      | Some t ->
        A.enc
          key
          t
          ~iv:(accel_iv ~hkey nonce)
          ~adata:(Option.value adata ~default:"")
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          ~trailer
          len
      | None ->
        let ctr = counter ~hkey nonce in
        let ctr1 = Counter.add ctr 1L in
        if trailer < 0
        then
          CTR.unsafe_encrypt_into ~key ~ctr:ctr1 src ~src_off dst ~dst_off len
        else begin
          let m = len - (len mod block_size) in
          let b = Bytes.create (len - m + 1) in
          CTR.unsafe_encrypt_into ~key ~ctr:ctr1 src ~src_off dst ~dst_off m;
          Bytes.unsafe_blit_string src (src_off + m) b 0 (len - m);
          Bytes.set_uint8 b (len - m) trailer;
          CTR.unsafe_encrypt_into
            ~key
            ~ctr:(Counter.add ctr1 (Int64.of_int (m / block_size)))
            (Bytes.unsafe_to_string b)
            ~src_off:0
            dst
            ~dst_off:(dst_off + m)
            (len - m + 1)
        end;
        unsafe_tag_into
          ~key
          ~hkey
          ~ctr
          ?adata
          (Bytes.unsafe_to_string dst)
          ~off:dst_off
          ~len:clen
          dst
          ~tag_off

    let unsafe_authenticate_encrypt_into
          ~key
          ~nonce
          ?adata
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          len
      =
      unsafe_encrypt_into
        ~key
        ~nonce
        ?adata
        src
        ~src_off
        dst
        ~dst_off
        ~tag_off
        ~trailer:(-1)
        len

    let authenticate_encrypt_into
          ~key
          ~nonce
          ?adata
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          len
      =
      check_offset ~tag:"GCM" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset ~tag:"GCM" ~buf:"dst" ~off:dst_off ~len (Bytes.length dst);
      check_offset
        ~tag:"GCM"
        ~buf:"dst tag"
        ~off:tag_off
        ~len:tag_size
        (Bytes.length dst);
      unsafe_authenticate_encrypt_into
        ~key
        ~nonce
        ?adata
        src
        ~src_off
        dst
        ~dst_off
        ~tag_off
        len

    let authenticate_encrypt_trailer_into
          ~key
          ~nonce
          ?adata
          src
          ~src_off
          ~trailer
          dst
          ~dst_off
          ~tag_off
          len
      =
      check_offset ~tag:"GCM" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset
        ~tag:"GCM"
        ~buf:"dst"
        ~off:dst_off
        ~len:(len + 1)
        (Bytes.length dst);
      check_offset
        ~tag:"GCM"
        ~buf:"dst tag"
        ~off:tag_off
        ~len:tag_size
        (Bytes.length dst);
      if trailer < 0 || trailer > 255
      then invalid_arg "GCM: trailer %d is not a byte" trailer;
      unsafe_encrypt_into
        ~key
        ~nonce
        ?adata
        src
        ~src_off
        dst
        ~dst_off
        ~tag_off
        ~trailer
        len

    let authenticate_encrypt ~key ~nonce ?adata data =
      let l = String.length data in
      let dst = Bytes.create (l + tag_size) in
      unsafe_authenticate_encrypt_into
        ~key
        ~nonce
        ?adata
        data
        ~src_off:0
        dst
        ~dst_off:0
        ~tag_off:l
        l;
      Bytes.unsafe_to_string dst

    let unsafe_authenticate_decrypt_into
          ~key:{ key; hkey; accel }
          ~nonce
          ?adata
          src
          ~src_off
          ~tag_off
          dst
          ~dst_off
          len
      =
      check_blocks len;
      match accel with
      | Some t ->
        A.dec
          key
          t
          ~iv:(accel_iv ~hkey nonce)
          ~adata:(Option.value adata ~default:"")
          src
          ~src_off
          ~tag_off
          dst
          ~dst_off
          len
      | None ->
        let ctr = counter ~hkey nonce in
        let ctag = Bytes.create tag_size in
        unsafe_tag_into
          ~key
          ~hkey
          ~ctr
          ?adata
          src
          ~off:src_off
          ~len
          ctag
          ~tag_off:0;
        let r =
          Eqaf.equal
            (String.sub src tag_off tag_size)
            (Bytes.unsafe_to_string ctag)
        in
        (if r
         then
           CTR.(
             unsafe_encrypt_into
               ~key
               ~ctr:(Counter.add ctr 1L)
               src
               ~src_off
               dst
               ~dst_off
               len));
        r

    let authenticate_decrypt_into
          ~key
          ~nonce
          ?adata
          src
          ~src_off
          ~tag_off
          dst
          ~dst_off
          len
      =
      check_offset ~tag:"GCM" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset
        ~tag:"GCM"
        ~buf:"src tag"
        ~off:tag_off
        ~len:tag_size
        (String.length src);
      check_offset ~tag:"GCM" ~buf:"dst" ~off:dst_off ~len (Bytes.length dst);
      unsafe_authenticate_decrypt_into
        ~key
        ~nonce
        ?adata
        src
        ~src_off
        ~tag_off
        dst
        ~dst_off
        len

    let authenticate_decrypt ~key ~nonce ?adata cdata =
      if String.length cdata < tag_size
      then None
      else
        let l = String.length cdata - tag_size in
        let data = Bytes.create l in
        if
          unsafe_authenticate_decrypt_into
            ~key
            ~nonce
            ?adata
            cdata
            ~src_off:0
            ~tag_off:l
            data
            ~dst_off:0
            l
        then Some (Bytes.unsafe_to_string data)
        else None
  end

  module CCM16_of (C : Block.Core) : Block.CCM16 = struct
    assert (C.block = 16);;

    let tag_size = C.block

    type key = C.ekey

    let of_secret sec = C.e_of_secret sec
    let key_sizes, block_size = C.(key, block)

    let cipher ~key src ~src_off dst ~dst_off =
      C.encrypt ~key ~blocks:1 src src_off dst dst_off

    let unsafe_authenticate_encrypt_into
          ~key
          ~nonce
          ?(adata = "")
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          len
      =
      Ccm.unsafe_generation_encryption_into
        ~cipher
        ~key
        ~nonce
        ~adata
        src
        ~src_off
        dst
        ~dst_off
        ~tag_off
        len

    let authenticate_encrypt_into
          ~key
          ~nonce
          ?adata
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          len
      =
      check_offset ~tag:"CCM" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset ~tag:"CCM" ~buf:"dst" ~off:dst_off ~len (Bytes.length dst);
      check_offset
        ~tag:"CCM"
        ~buf:"dst tag"
        ~off:tag_off
        ~len:tag_size
        (Bytes.length dst);
      unsafe_authenticate_encrypt_into
        ~key
        ~nonce
        ?adata
        src
        ~src_off
        dst
        ~dst_off
        ~tag_off
        len

    let authenticate_encrypt_trailer_into
          ~key
          ~nonce
          ?(adata = "")
          src
          ~src_off
          ~trailer
          dst
          ~dst_off
          ~tag_off
          len
      =
      check_offset ~tag:"CCM" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset
        ~tag:"CCM"
        ~buf:"dst"
        ~off:dst_off
        ~len:(len + 1)
        (Bytes.length dst);
      check_offset
        ~tag:"CCM"
        ~buf:"dst tag"
        ~off:tag_off
        ~len:tag_size
        (Bytes.length dst);
      if trailer < 0 || trailer > 255
      then invalid_arg "CCM: trailer %d is not a byte" trailer;
      Ccm.unsafe_generation_encryption_into
        ~trailer
        ~cipher
        ~key
        ~nonce
        ~adata
        src
        ~src_off
        dst
        ~dst_off
        ~tag_off
        len

    let authenticate_encrypt ~key ~nonce ?adata cs =
      let l = String.length cs in
      let dst = Bytes.create (l + tag_size) in
      unsafe_authenticate_encrypt_into
        ~key
        ~nonce
        ?adata
        cs
        ~src_off:0
        dst
        ~dst_off:0
        ~tag_off:l
        l;
      Bytes.unsafe_to_string dst

    let unsafe_authenticate_decrypt_into
          ~key
          ~nonce
          ?(adata = "")
          src
          ~src_off
          ~tag_off
          dst
          ~dst_off
          len
      =
      Ccm.unsafe_decryption_verification_into
        ~cipher
        ~key
        ~nonce
        ~adata
        src
        ~src_off
        ~tag_off
        dst
        ~dst_off
        len

    let authenticate_decrypt_into
          ~key
          ~nonce
          ?adata
          src
          ~src_off
          ~tag_off
          dst
          ~dst_off
          len
      =
      check_offset ~tag:"CCM" ~buf:"src" ~off:src_off ~len (String.length src);
      check_offset
        ~tag:"CCM"
        ~buf:"src tag"
        ~off:tag_off
        ~len:tag_size
        (String.length src);
      check_offset ~tag:"CCM" ~buf:"dst" ~off:dst_off ~len (Bytes.length dst);
      unsafe_authenticate_decrypt_into
        ~key
        ~nonce
        ?adata
        src
        ~src_off
        ~tag_off
        dst
        ~dst_off
        len

    let authenticate_decrypt ~key ~nonce ?adata data =
      if String.length data < tag_size
      then None
      else
        let dlen = String.length data - tag_size in
        let dst = Bytes.create dlen in
        if
          authenticate_decrypt_into
            ~key
            ~nonce
            ?adata
            data
            ~src_off:0
            ~tag_off:dlen
            dst
            ~dst_off:0
            dlen
        then Some (Bytes.unsafe_to_string dst)
        else None
  end
end

module AES = struct
  module Core :
    Block.Core with type ekey = string * int and type dkey = string * int =
  struct
    let key = [| 16; 24; 32 |]
    let block = 16

    type ekey = string * int
    type dkey = string * int

    let of_secret_with init key =
      let rounds =
        match String.length key with
        | 16 | 24 | 32 -> (String.length key / 4) + 6
        | _ -> invalid_arg "AES.of_secret: key length %u" (String.length key)
      in
      let rk = Bytes.create (Native.AES.rk_s rounds) in
      init key rk rounds;
      Bytes.unsafe_to_string rk, rounds

    let derive_d ~e buf rk rs = Native.AES.derive_d buf rk rs (Some e)
    let e_of_secret = of_secret_with Native.AES.derive_e

    let of_secret secret =
      let ((e, _) as ekey) = e_of_secret secret in
      ekey, of_secret_with (derive_d ~e) secret

    (* XXX arg order ocaml<->c slows down *)
    (* XXX bounds checks *)

    let encrypt ~key:(e, rounds) ~blocks src off1 dst off2 =
      Native.AES.enc src off1 dst off2 e rounds blocks

    let decrypt ~key:(d, rounds) ~blocks src off1 dst off2 =
      Native.AES.dec src off1 dst off2 d rounds blocks
  end

  module CBC = Modes.CBC_of (Core)

  module GCM_accel = struct
    type ekey = string * int
    type t = string

    let impl = Native.GCM.impl ()

    let init ~h =
      if impl = 0
      then None
      else
        let tab = Bytes.create (Native.GCM.tab_size ()) in
        Native.GCM.init h tab;
        Some (Bytes.unsafe_to_string tab)

    let enc
          (rk, rounds)
          tab
          ~iv
          ~adata
          src
          ~src_off
          dst
          ~dst_off
          ~tag_off
          ~trailer
          len
      =
      Native.GCM.enc
        rk
        rounds
        tab
        iv
        adata
        src
        src_off
        dst
        dst_off
        tag_off
        len
        trailer

    let dec (rk, rounds) tab ~iv ~adata src ~src_off ~tag_off dst ~dst_off len =
      Native.GCM.dec rk rounds tab iv adata src src_off tag_off dst dst_off len
  end

  module GCM = Modes.GCM_of (Core) (GCM_accel)
  module CCM16 = Modes.CCM16_of (Core)
end

module DES = struct
  module Core : Block.Core = struct
    let key = [| 24 |]
    let block = 8

    type ekey = string
    type dkey = string

    let k_s = Native.DES.k_s ()

    let gen_of_secret ~direction key =
      if String.length key <> 24
      then invalid_arg "DES.of_secret: key length %u" (String.length key);
      let key = Bytes.of_string key in
      let keybuf = Bytes.create k_s in
      Native.DES.des3key key direction keybuf;
      Bytes.unsafe_to_string keybuf

    let e_of_secret = gen_of_secret ~direction:0
    let d_of_secret = gen_of_secret ~direction:1
    let of_secret secret = e_of_secret secret, d_of_secret secret

    let encrypt ~key ~blocks src off1 dst off2 =
      Native.DES.ddes src off1 dst off2 blocks key

    let decrypt = encrypt
  end

  module CBC = Modes.CBC_of (Core)
end

let accelerated =
  let flags =
    (match Native.misc_mode () with 1 -> [ `XOR ] | _ -> [])
    @ (match Native.AES.mode () with 1 -> [ `AES ] | _ -> [])
    @ match Native.GHASH.mode () with 1 -> [ `GHASH ] | _ -> []
  in
  flags
