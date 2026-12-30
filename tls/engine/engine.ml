open Core
open State

type state = State.state
type error = State.error
type fatal = State.fatal
type failure = State.failure

let alert_of_authentication_failure = function
  | `LeafCertificateExpired _ -> Packet.CERTIFICATE_EXPIRED
  | _ -> Packet.BAD_CERTIFICATE

let alert_of_error = function
  | `NoConfiguredVersions _ -> Packet.PROTOCOL_VERSION
  | `NoConfiguredCiphersuite _ -> Packet.HANDSHAKE_FAILURE
  | `NoConfiguredSignatureAlgorithm _ -> Packet.HANDSHAKE_FAILURE
  | `AuthenticationFailure err -> alert_of_authentication_failure err
  | `NoMatchingCertificateFound _ -> Packet.UNRECOGNIZED_NAME
  | `CouldntSelectCertificate -> Packet.HANDSHAKE_FAILURE

let alert_of_fatal = function
  | `Protocol_version _ -> Packet.PROTOCOL_VERSION
  | `Unexpected _ -> Packet.UNEXPECTED_MESSAGE
  | `Decode _ -> Packet.DECODE_ERROR
  | `Handshake _ -> Packet.HANDSHAKE_FAILURE
  | `Bad_mac -> Packet.BAD_RECORD_MAC
  | `Record_overflow _ -> Packet.RECORD_OVERFLOW
  | `Unsupported_extension -> Packet.UNSUPPORTED_EXTENSION
  | `Bad_certificate _ -> Packet.BAD_CERTIFICATE
  | `Missing_extension _ -> Packet.MISSING_EXTENSION
  | `Inappropriate_fallback -> Packet.INAPPROPRIATE_FALLBACK
  | `No_application_protocol -> Packet.NO_APPLICATION_PROTOCOL

let alert_of_failure = function
  | `Error x -> Packet.FATAL, alert_of_error x
  | `Fatal x -> Packet.FATAL, alert_of_fatal x
  | `Alert _ -> Packet.WARNING, Packet.CLOSE_NOTIFY

let pp_failure = State.pp_failure
let string_of_failure = Fmt.to_to_string pp_failure

type ret =
  ( state
    * [ `Eof ] option
    * [ `Response of string option ]
    * [ `Data of string option ]
    , failure * [ `Response of string ] )
    result

let new_state config role =
  let handshake_state =
    match role with
    | `Client -> Client ClientInitial
    | `Server -> Server AwaitClientHello
  in
  let version = max_protocol_version Config.(config.protocol_versions) in
  let handshake =
    { session = None
    ; protocol_version = version
    ; early_data_left = 0l
    ; machina = handshake_state
    ; config
    ; hs_fragment = ""
    ; hs_pending = []
    ; hs_pending_length = 0
    ; hs_pending_unjoined = 0
    }
  in
  { handshake
  ; decryptor = None
  ; encryptor = None
  ; fragment = ""
  ; fragment_off = 0
  ; read_closed = false
  ; write_closed = false
  }

type raw_record = tls_hdr * string * int * int

let pp_raw_record ppf (hdr, _, _, len) =
  Fmt.pf ppf "%a (%u bytes data)" pp_tls_hdr hdr len

let pp_frame ppf (ty, data) =
  Fmt.pf ppf "%a (%u bytes data)" Packet.pp_content_type ty (String.length data)

(* well-behaved pure encryptor *)
let encrypt (version : tls_version) (st : crypto_state) ty buf off len =
  match st with
  | None -> st, ty, String.sub buf off len
  | Some ctx ->
    (match version with
    | `TLS_1_3 ->
      (match ctx.cipher_st with
      | AEAD c ->
        let buf =
          let b = Bytes.create (len + 1) in
          Bytes.set_uint8 b len (Packet.content_type_to_int ty);
          Bytes.blit_string buf off b 0 len;
          Bytes.unsafe_to_string b
        in
        let nonce = Crypto.aead_nonce c.nonce ctx.sequence in
        let adata =
          Crypto.adata_1_3 (String.length buf + Crypto.tag_len c.cipher)
        in
        let buf =
          Crypto.encrypt_aead
            ~cipher:c.cipher
            ~adata
            ~key:c.cipher_secret
            ~nonce
            buf
        in
        ( Some { ctx with sequence = Int64.succ ctx.sequence }
        , Packet.APPLICATION_DATA
        , buf )
      | _ -> assert false)
    | _ ->
      let pseudo_hdr =
        let seq = ctx.sequence
        and ver = pair_of_tls_version version in
        Crypto.pseudo_header seq ty ver len
      in
      let c_st, enc =
        match ctx.cipher_st with
        | CBC c ->
          let enc iv =
            (* TODO only until digestif goes beyond 1.2.0 (feedable hmac) *)
            let data = String.sub buf off len in
            let signature = Crypto.mac c.hmac c.hmac_secret pseudo_hdr data in
            let to_encrypt = data ^ signature in
            Crypto.encrypt_cbc
              ~cipher:c.cipher
              ~key:c.cipher_secret
              ~iv
              to_encrypt
          in
          (match c.iv_mode with
          | Random_iv ->
            let iv = Mirage_crypto_rng.generate (Crypto.cbc_block c.cipher) in
            let m, _ = enc iv in
            CBC c, iv ^ m
          | Iv iv ->
            let m, iv' = enc iv in
            CBC { c with iv_mode = Iv iv' }, m)
        | AEAD c ->
          let buf = String.sub buf off len in
          if c.explicit_nonce
          then
            let explicit_nonce = Crypto.sequence_buf ctx.sequence in
            let nonce = c.nonce ^ explicit_nonce in
            let msg =
              Crypto.encrypt_aead
                ~cipher:c.cipher
                ~key:c.cipher_secret
                ~nonce
                ~adata:pseudo_hdr
                buf
            in
            AEAD c, explicit_nonce ^ msg
          else
            (* RFC 7905: no explicit nonce, instead TLS 1.3 construction is
               adapted *)
            let nonce = Crypto.aead_nonce c.nonce ctx.sequence in
            let msg =
              Crypto.encrypt_aead
                ~cipher:c.cipher
                ~key:c.cipher_secret
                ~nonce
                ~adata:pseudo_hdr
                buf
            in
            AEAD c, msg
      in
      Some { sequence = Int64.succ ctx.sequence; cipher_st = c_st }, ty, enc)

(* well-behaved pure decryptor *)
let verify_mac sequence mac mac_k ty ver decrypted =
  let macstart =
    let module H = (val Digestif.module_of_hash' mac) in
    String.length decrypted - H.digest_size
  in
  let* () = guard (macstart >= 0) (`Fatal (`Decode "MAC underflow")) in
  let body, mmac = split_str decrypted macstart in
  let cmac =
    let ver = pair_of_tls_version ver in
    let hdr = Crypto.pseudo_header sequence ty ver (String.length body) in
    Crypto.mac mac mac_k hdr body
  in
  let* () = guard (String.equal cmac mmac) (`Fatal `Bad_mac) in
  Ok body

(* [take] empties the slot, so a concurrent user (another systhread or fiber)
   allocates its own buffer instead of sharing one. *)
module Scratch = struct
  let plain = Domain.DLS.new_key (fun () -> Atomic.make Bytes.empty)
  let cipher = Domain.DLS.new_key (fun () -> Atomic.make Bytes.empty)

  let take ?(slot = plain) len =
    let b = Atomic.exchange (Domain.DLS.get slot) Bytes.empty in
    if Bytes.length b >= len
    then b
    else Bytes.create (max len ((1 lsl 14) + 2048 + Packet.record_header_size))

  let give ?(slot = plain) b = Atomic.set (Domain.DLS.get slot) b
end

type into =
  { plain : Bytes.t
  ; mutable written : int
  }

let no_into = { plain = Bytes.empty; written = -1 }

let decrypt_aead into ty ~cipher ~key ~nonce ~adata src off len =
  if into != no_into && ty = Packet.APPLICATION_DATA
  then
    let plen = len - Crypto.tag_len cipher in
    if plen < 0
    then None
    else if
      Crypto.decrypt_aead_into ~cipher ~key ~nonce ~adata src off len into.plain
    then (
      into.written <- plen;
      Some "")
    else None
  else Crypto.decrypt_aead_off ~cipher ~key ~nonce ~adata src off len

let rec unpad_13 into x = function
  | -1 -> Error (`Fatal (`Unexpected (`Message "missing content type")))
  | idx ->
    (match Bytes.get_uint8 x idx with
    | 0 -> (unpad_13 [@tailcall]) into x (pred idx)
    | n ->
      (match Packet.int_to_content_type n with
      | Some Packet.APPLICATION_DATA when into != no_into ->
        into.written <- idx;
        Ok ("", Packet.APPLICATION_DATA)
      | Some ct -> Ok (Bytes.sub_string x 0 idx, ct)
      | None -> Error (`Fatal (`Unexpected (`Content_type n)))))

let decrypt_12 into (version : tls_version) ctx ty src off len =
  let seq = ctx.sequence in
  match ctx.cipher_st with
  | CBC c ->
    let record = String.sub src off len in
    let compute_mac buf = verify_mac seq c.hmac c.hmac_secret ty version buf in
    (* hmac is computed in this failure branch from the encrypted data, in the
       successful branch it is decrypted - padding (which is smaller equal than
       encrypted data) *)
    (* This comment is borrowed from miTLS, but applies here as well: *)
    (* We implement standard mitigation for padding oracles. Still, we note a
       small timing leak here: The time to verify the mac is linear in the
       plaintext length. *)
    (* defense against http://lasecwww.epfl.ch/memo/memo_ssl.shtml 1) in
       https://www.openssl.org/~bodo/tls-cbc.txt *)
    let mask_decrypt_failure () =
      let* _ = compute_mac record in
      Error (`Fatal `Bad_mac)
    in
    let dec iv buf =
      match
        Crypto.decrypt_cbc ~cipher:c.cipher ~key:c.cipher_secret ~iv buf
      with
      | None -> mask_decrypt_failure ()
      | Some (dec, iv') ->
        let* msg = compute_mac dec in
        Ok (msg, iv')
    in
    (match c.iv_mode with
    | Iv iv ->
      let* msg, iv' = dec iv record in
      Ok (CBC { c with iv_mode = Iv iv' }, msg)
    | Random_iv ->
      if String.length record < Crypto.cbc_block c.cipher
      then Error (`Fatal (`Decode "MAC underflow"))
      else
        let iv, buf = split_str record (Crypto.cbc_block c.cipher) in
        let* msg, _ = dec iv buf in
        Ok (CBC c, msg))
  | AEAD c ->
    if c.explicit_nonce
    then
      let explicit_nonce_len = 8 in
      if len < explicit_nonce_len
      then Error (`Fatal (`Decode "MAC underflow"))
      else
        let explicit_nonce = String.sub src off explicit_nonce_len in
        let off = off + explicit_nonce_len
        and len = len - explicit_nonce_len in
        let adata =
          let ver = pair_of_tls_version version in
          Crypto.pseudo_header seq ty ver (len - Crypto.tag_len c.cipher)
        and nonce = c.nonce ^ explicit_nonce in
        match
          decrypt_aead
            into
            ty
            ~cipher:c.cipher
            ~key:c.cipher_secret
            ~nonce
            ~adata
            src
            off
            len
        with
        | None -> Error (`Fatal `Bad_mac)
        | Some x -> Ok (AEAD c, x)
    else
      (* RFC 7905: no explicit nonce, instead TLS 1.3 construction is adapted *)
      let adata =
        let ver = pair_of_tls_version version in
        Crypto.pseudo_header seq ty ver (len - Crypto.tag_len c.cipher)
      and nonce = Crypto.aead_nonce c.nonce seq in
      (match
         decrypt_aead
           into
           ty
           ~cipher:c.cipher
           ~key:c.cipher_secret
           ~nonce
           ~adata
           src
           off
           len
       with
      | None -> Error (`Fatal `Bad_mac)
      | Some x -> Ok (AEAD c, x))

let decrypt_failed ~trial ctx =
  if trial
  then Ok (Some ctx, "", Packet.APPLICATION_DATA)
  else Error (`Fatal `Bad_mac)

let decrypt
      ?(trial = false)
      ~into
      (version : tls_version)
      (st : crypto_state)
      ty
      src
      off
      len
  =
  match st, version with
  | None, _ when ty = Packet.APPLICATION_DATA ->
    (* the server can end up in the situation: CH [+early_data +key_share] ;
       APP_DATA ----> <--- HRR [+key_share] (does not install a decryptor, early
       data now disallowed) CH [+key_share] -----> the APP_DATA above cannot be
       decrypted or used, so we drop it. *)
    Ok (None, "", Packet.APPLICATION_DATA)
  | None, _ -> Ok (st, String.sub src off len, ty)
  | Some ctx, `TLS_1_3 ->
    (match ty with
    | Packet.CHANGE_CIPHER_SPEC -> Ok (st, String.sub src off len, ty)
    | Packet.APPLICATION_DATA ->
      (match ctx.cipher_st with
      | AEAD c ->
        let nonce = Crypto.aead_nonce c.nonce ctx.sequence in
        let adata = Crypto.adata_1_3 len in
        let plen = len - Crypto.tag_len c.cipher in
        if plen < 0
        then decrypt_failed ~trial ctx
        else begin
          let scratch =
            if into != no_into then into.plain else Scratch.take plen
          in
          let r =
            if
              Crypto.decrypt_aead_into
                ~adata
                ~cipher:c.cipher
                ~key:c.cipher_secret
                ~nonce
                src
                off
                len
                scratch
            then
              match unpad_13 into scratch (plen - 1) with
              | Ok (data, ty) ->
                Ok
                  ( Some { ctx with sequence = Int64.succ ctx.sequence }
                  , data
                  , ty )
              | Error e -> Error e
            else decrypt_failed ~trial ctx
          in
          if into == no_into then Scratch.give scratch;
          r
        end
      | _ ->
        Error
          (`Fatal
              (`Handshake (`Message "unexpected cipher state (must be AEAD)"))))
    | ct ->
      let msg =
        "unexpected content type (TLS 1.3, encrypted) "
        ^ Packet.content_type_to_string ct
      in
      Error (`Fatal (`Handshake (`Message msg))))
  | Some ctx, _ ->
    let* st', msg = decrypt_12 into version ctx ty src off len in
    let ctx' = { cipher_st = st'; sequence = Int64.succ ctx.sequence } in
    Ok (Some ctx', msg, ty)

(* party time *)
let separate_records :
  ?off:int -> string -> (raw_record list * int, failure) result
  =
 fun ?(off = 0) buf ->
  let rec go acc buf off =
    match Reader.parse_record_off buf off with
    | Ok (`Fragment off) -> Ok (List.rev acc, off)
    | Ok (`Record ((hdr, poff, len), off)) ->
      (go [@tailcall]) ((hdr, buf, poff, len) :: acc) buf off
    | Error e ->
      Tracing.cs ~tag:"buf-in" buf;
      Error (`Fatal e)
  in
  go [] buf off

let encrypt_records encryptor version records =
  let rec crypt st acc = function
    | [] -> st, List.rev acc
    | (ty, buf) :: rest ->
      let bufl = String.length buf in
      let rec doit st acc off =
        if bufl - off >= 1 lsl 14
        then
          let len = 1 lsl 14 in
          let st, ty, buf = encrypt version st ty buf off len in
          (doit [@tailcall]) st ((ty, buf) :: acc) (off + len)
        else if bufl - off > 0 || off = 0
        then
          (* '|| off = 0': we like to send empty frames (for TLS 1.0 CBC,
             BEAST) *)
          let st, ty, buf = encrypt version st ty buf off (bufl - off) in
          st, (ty, buf) :: acc
        else st, acc
      in
      let st, acc = doit st acc 0 in
      (crypt [@tailcall]) st acc rest
  in
  crypt encryptor [] records

module Alert = struct
  (* The alert protocol: - receiving a close_notify leads to eof (never read()
     any further data) - any fatal alert leads to sending a close_notify and
     state is closed *)

  open Packet

  let make ?level typ = ALERT, Writer.assemble_alert ?level typ
  let close_notify = make ~level:WARNING CLOSE_NOTIFY

  let handle buf =
    let* alert = map_reader_error (Reader.parse_alert buf) in
    let _, a_type = alert in
    Tracing.debug (fun m -> m "alert-in %a" pp_alert alert);
    match a_type with
    | CLOSE_NOTIFY | USER_CANCELED -> Ok true
    | _ -> Error (`Alert a_type)
end

let hs_can_handle_appdata s =
  (* When is a TLS session up for some application data?
     - initial handshake must be finished!
     - renegotiation must not be in progress
     --> thus only ok for Established
     - but ok if server sent a HelloRequest and can get first some appdata then ClientHello
     --> or converse: client sent ClientHello, waiting for ServerHello *)
  (* turns out, rules in 1.3 are slightly different -- server may send appdata after its first flight!
     this means in any observable state! (apart from when a HRR was sent) *)
  match s.machina with
  | Server13 AwaitClientHelloHRR13 -> false
  | Server Established
  | Server AwaitClientHelloRenegotiate
  | Server13 _
  | Client Established
  | Client (AwaitServerHelloRenegotiate _)
  | Client13 Established13 ->
    true
  | _ -> false

let early_data s =
  match s.machina with
  | Server13 AwaitClientHelloHRR13
  | Server13 (AwaitEndOfEarlyData13 _)
  | Server13 (AwaitClientFinished13 _)
  | Server13 (AwaitClientCertificate13 _)
  | Server13 (AwaitClientCertificateVerify13 _) ->
    true
  | _ -> false

let[@inline] appdata_allowed hs =
  hs_can_handle_appdata hs || (early_data hs && String.length hs.hs_fragment = 0)

let separate_handshakes buf =
  let rec go acc buf off =
    match Reader.parse_handshake_frame buf off with
    | None, rest_off ->
      let rest =
        if rest_off = 0
        then buf
        else String.sub buf rest_off (String.length buf - rest_off)
      in
      List.rev acc, rest
    | Some hs, off -> (go [@tailcall]) (hs :: acc) buf off
  in
  go [] buf 0

let handle_change_cipher_spec = function
  | Client cs -> Handshake_client.handle_change_cipher_spec cs
  | Server ss -> Handshake_server.handle_change_cipher_spec ss
  (* D.4: the client may send a CCS before its second flight (before second
     ClientHello or encrypted handshake flight) the server may send it
     immediately after its first handshake message (ServerHello or
     HelloRetryRequest) *)
  | Client13 (AwaitServerEncryptedExtensions13 _)
  | Client13 (AwaitServerHello13 _)
  | Server13 AwaitClientHelloHRR13
  | Server13 (AwaitClientCertificate13 _)
  | Server13 (AwaitClientFinished13 _) ->
    fun s _ -> Ok (s, [])
  | _ -> fun _ _ -> Error (`Fatal (`Unexpected (`Message "change cipher spec")))

and handle_handshake = function
  | Client cs -> Handshake_client.handle_handshake cs
  | Server ss -> Handshake_server.handle_handshake ss
  | Client13 cs -> Handshake_client13.handle_handshake cs
  | Server13 ss -> Handshake_server13.handle_handshake ss

let rec handle_handshakes hs items = function
  | [] -> Ok (hs, List.rev items)
  | raw :: rest ->
    let* hs, items' = handle_handshake hs.machina hs raw in
    (handle_handshakes [@tailcall]) hs (List.rev_append items' items) rest

let non_empty cs = if String.length cs = 0 then None else Some cs

(* Go crypto/tls maxHandshakeCertificateMsg (src/crypto/tls/common.go). *)
let max_handshake_length = 262144
let pending_join_count = 256

let rec join_newest n acc = function
  | fragment :: rest when n > 0 -> join_newest (n - 1) (fragment :: acc) rest
  | rest -> String.concat "" acc :: rest

let handle_packet hs buf = function
  (* RFC 5246 -- 6.2.1.: Implementations MUST NOT send zero-length fragments of
     Handshake, Alert, or ChangeCipherSpec content types. Zero-length fragments
     of Application data MAY be sent as they are potentially useful as a traffic
     analysis countermeasure. *)
  | Packet.ALERT ->
    let* eof = Alert.handle buf in
    Ok (hs, [], None, eof)
  | Packet.APPLICATION_DATA ->
    if appdata_allowed hs
    then (
      Tracing.cs ~tag:"application-data-in" buf;
      Ok (hs, [], non_empty buf, false))
    else Error (`Fatal (`Unexpected (`Message "application data")))
  | Packet.CHANGE_CIPHER_SPEC ->
    let* hs, items = handle_change_cipher_spec hs.machina hs buf in
    Ok (hs, items, None, false)
  | Packet.HANDSHAKE
    when String.length hs.hs_fragment >= 4
         && String.length hs.hs_fragment
            + hs.hs_pending_length
            + String.length buf
            < 4 + Packet.get_uint24_len ~off:1 hs.hs_fragment ->
    let hs_pending, hs_pending_unjoined =
      if hs.hs_pending_unjoined + 1 < pending_join_count
      then buf :: hs.hs_pending, hs.hs_pending_unjoined + 1
      else join_newest (pending_join_count - 1) [ buf ] hs.hs_pending, 0
    in
    Ok
      ( { hs with
          hs_pending
        ; hs_pending_length = hs.hs_pending_length + String.length buf
        ; hs_pending_unjoined
        }
      , []
      , None
      , false )
  | Packet.HANDSHAKE ->
    let hss, hs_fragment =
      separate_handshakes
        (String.concat "" (hs.hs_fragment :: List.rev (buf :: hs.hs_pending)))
    in
    let* () =
      guard
        (String.length hs_fragment < 4
        || Packet.get_uint24_len ~off:1 hs_fragment <= max_handshake_length)
        (`Fatal (`Handshake (`Message "handshake message too large")))
    in
    let hs =
      { hs with
        hs_fragment
      ; hs_pending = []
      ; hs_pending_length = 0
      ; hs_pending_unjoined = 0
      }
    in
    let* hs, items = handle_handshakes hs [] hss in
    Ok (hs, items, None, false)

let decrement_early_data hs ty len =
  let bytes left cipher =
    let count =
      len
      - (Ciphersuite.tag_length (Ciphersuite.privprot13 cipher)
        + 1 (* content type *))
    in
    let left' = Int32.sub left (Int32.of_int count) in
    if left' < 0l
    then Error (`Fatal (`Unexpected (`Message "too many 0RTT bytes")))
    else Ok left'
  in
  if ty = Packet.APPLICATION_DATA && early_data hs
  then
    let cipher =
      match hs.session with
      | Some (`TLS13 sd) -> sd.ciphersuite13
      | _ -> `AES_128_GCM_SHA256
      (* TODO assert and ensure that all early_data states have a cipher *)
    in
    let* early_data_left = bytes hs.early_data_left cipher in
    Ok { hs with early_data_left }
  else Ok hs

let rec apply_items version enc dec encs = function
  | [] -> enc, dec, List.rev encs
  | `Change_enc enc :: items ->
    (apply_items [@tailcall]) version (Some enc) dec encs items
  | `Change_dec dec :: items ->
    (apply_items [@tailcall]) version enc (Some dec) encs items
  | `Record r :: items ->
    Tracing.debug (fun m -> m "frame-out %a" pp_frame r);
    let enc, encbuf = encrypt_records enc version [ r ] in
    (apply_items [@tailcall])
      version
      enc
      dec
      (List.rev_append encbuf encs)
      items

(* the main thingy *)
let handle_raw_record
      ?(into = no_into)
      state
      ((hdr, src, off, len) as record : raw_record)
  =
  if Tracing.enabled ()
  then Tracing.debug (fun m -> m "record-in %a" pp_raw_record record);
  let hs = state.handshake in
  let version = hs.protocol_version in
  let checked =
    match hs.machina, version with
    | Client (AwaitServerHello _), _ -> Ok ()
    | Server AwaitClientHello, _ -> Ok ()
    | Server13 AwaitClientHelloHRR13, _ -> Ok ()
    | _, `TLS_1_3 ->
      (match hdr.version with
      | `TLS_1_2 -> Ok ()
      | _ -> Error (`Fatal (`Protocol_version (`Bad_record hdr.version))))
    | _, v ->
      guard
        (version_eq hdr.version v)
        (`Fatal (`Protocol_version (`Bad_record hdr.version)))
  in
  match checked with
  | Error e -> Error e
  | Ok () ->
    let trial =
      match hs.machina with
      | Server13 (AwaitEndOfEarlyData13 _) | Server13 Established13 -> false
      | Server13 _ ->
        hs.early_data_left > 0l && String.length hs.hs_fragment = 0
      | _ -> false
    in
    let decrypted =
      decrypt ~trial ~into version state.decryptor hdr.content_type src off len
    in
    (match decrypted with
    | Error e -> Error e
    | Ok (dec_st, dec, ty) ->
      (match decrement_early_data hs ty len with
      | Error e -> Error e
      | Ok handshake ->
        let packet =
          if into.written >= 0
          then (
            if Tracing.enabled ()
            then (
              let dec = Bytes.sub_string into.plain 0 into.written in
              Tracing.debug (fun m -> m "frame-in %a" pp_frame (ty, dec));
              Tracing.cs ~tag:"application-data-in" dec);
            if appdata_allowed handshake
            then Ok (handshake, [], None, false)
            else Error (`Fatal (`Unexpected (`Message "application data"))))
          else (
            if Tracing.enabled ()
            then Tracing.debug (fun m -> m "frame-in %a" pp_frame (ty, dec));
            handle_packet handshake dec ty)
        in
        (match packet with
        | Error e -> Error e
        | Ok (handshake, items, data, read_closed) ->
          let encryptor, decryptor, encs =
            apply_items
              handshake.protocol_version
              state.encryptor
              dec_st
              []
              items
          in
          if Tracing.enabled ()
          then
            List.iter
              (fun f -> Tracing.debug (fun m -> m "record-out %a" pp_frame f))
              encs;
          let read_closed = read_closed || state.read_closed in
          let state' =
            { state with handshake; encryptor; decryptor; read_closed }
          in
          Ok (state', encs, data))))

let rec records_length n = function
  | [] -> n
  | (_, p) :: rs ->
    (records_length [@tailcall])
      (n + Packet.record_header_size + String.length p)
      rs

let rec write_records out version off = function
  | [] -> ()
  | (ct, p) :: rs ->
    let len = String.length p in
    Writer.assemble_hdr_into out off version ct len;
    Bytes.blit_string p 0 out (off + Packet.record_header_size) len;
    (write_records [@tailcall])
      out
      version
      (off + Packet.record_header_size + len)
      rs

let assemble_records (version : tls_version) rs =
  let version = match version with `TLS_1_3 -> `TLS_1_2 | x -> x in
  let out = Bytes.create (records_length 0 rs) in
  write_records out version 0 rs;
  Bytes.unsafe_to_string out

let finish state = function
  | Ok (state, out_records, data) ->
    let resp =
      match out_records with
      | [] -> None
      | _ ->
        let out =
          assemble_records state.handshake.protocol_version out_records
        in
        Tracing.cs ~tag:"wire-out" out;
        Some out
    in
    let res =
      if state.read_closed
      then begin
        Tracing.debug (fun m -> m "eof-out");
        Some `Eof
      end
      else None
    in
    (* Tracing.sexpf ~tag:"state-out" ~f:sexp_of_state state ; *)
    Ok (state, res, `Response resp, `Data data)
  | Error x ->
    let version = state.handshake.protocol_version in
    let level, alert = alert_of_failure x in
    let record = Alert.make ~level alert in
    let _, enc = encrypt_records state.encryptor version [ record ] in
    let resp = assemble_records version enc in
    Tracing.debug (fun m ->
      m "fail-alert-out %a" Packet.pp_alert (Packet.FATAL, alert));
    Tracing.debug (fun m -> m "failure %a" pp_failure x);
    Error (x, `Response resp)

(* main entry point *)
let handle_tls state buf =
  Tracing.cs ~tag:"wire-in" buf;

  let rec handle_records st outs datas = function
    | [] ->
      let data =
        match datas with
        | [] -> None
        | [ d ] -> Some d
        | ds -> Some (String.concat "" (List.rev ds))
      in
      Ok (st, List.rev outs, data)
    | r :: rs ->
      (match handle_raw_record st r with
      | Error e -> Error e
      | Ok (st, raw_rs, data) ->
        let outs = List.rev_append raw_rs outs in
        let datas = match data with None -> datas | Some d -> d :: datas in
        (handle_records [@tailcall]) st outs datas rs)
  in
  match
    let flen = String.length state.fragment - state.fragment_off in
    let concat () =
      let b = Bytes.create (flen + String.length buf) in
      Bytes.blit_string state.fragment state.fragment_off b 0 flen;
      Bytes.blit_string buf 0 b flen (String.length buf);
      let input = Bytes.unsafe_to_string b in
      let* in_records, off = separate_records input in
      Ok (in_records, input, off, None)
    in
    let* in_records, input, fragment_off, held =
      if flen = 0
      then
        let* in_records, off = separate_records buf in
        Ok (in_records, buf, off, None)
      else if flen + String.length buf < Packet.record_header_size
      then concat ()
      else
        let byte i =
          if i < flen
          then String.get_uint8 state.fragment (state.fragment_off + i)
          else String.get_uint8 buf (i - flen)
        in
        let rlen = Packet.record_header_size + ((byte 3 lsl 8) lor byte 4) in
        if
          rlen > Packet.record_header_size + (1 lsl 14) + 2048
          || flen + String.length buf < rlen
        then concat ()
        else
          let s = Scratch.take ~slot:Scratch.cipher rlen in
          Bytes.blit_string state.fragment state.fragment_off s 0 flen;
          Bytes.blit_string buf 0 s flen (rlen - flen);
          let first = Bytes.unsafe_to_string s in
          match Reader.parse_record_off first 0 with
          | Ok (`Record ((hdr, poff, len), _)) ->
            (match separate_records ~off:(rlen - flen) buf with
            | Ok (rest, off) ->
              Ok ((hdr, first, poff, len) :: rest, buf, off, Some s)
            | Error e ->
              Scratch.give ~slot:Scratch.cipher s;
              Error e)
          | Ok (`Fragment _) -> assert false
          | Error e ->
            Scratch.give ~slot:Scratch.cipher s;
            Tracing.cs ~tag:"buf-in" (String.sub first 0 rlen);
            Error (`Fatal e)
    in
    let fragment, fragment_off =
      let left = String.length input - fragment_off in
      if left = 0
      then "", 0
      else if fragment_off > Packet.record_header_size + (1 lsl 14) + 2048
      then String.sub input fragment_off left, 0
      else input, fragment_off
    in
    let handled = handle_records state [] [] in_records in
    Option.iter (Scratch.give ~slot:Scratch.cipher) held;
    let* state', out_records, data = handled in
    let version = state'.handshake.protocol_version in
    let resp =
      match out_records with
      | [] -> None
      | _ ->
        let out = assemble_records version out_records in
        Tracing.cs ~tag:"wire-out" out;
        Some out
    in
    Ok ({ state' with fragment; fragment_off }, resp, data)
  with
  | Ok (state, resp, data) ->
    let res =
      if state.read_closed
      then begin
        Tracing.debug (fun m -> m "eof-out");
        Some `Eof
      end
      else None
    in
    (* Tracing.sexpf ~tag:"state-out" ~f:sexp_of_state state ; *)
    Ok (state, res, `Response resp, `Data data)
  | Error x ->
    let version = state.handshake.protocol_version in
    let level, alert = alert_of_failure x in
    let record = Alert.make ~level alert in
    let _, enc = encrypt_records state.encryptor version [ record ] in
    let resp = assemble_records version enc in
    Tracing.debug (fun m ->
      m "fail-alert-out %a" Packet.pp_alert (Packet.FATAL, alert));
    Tracing.debug (fun m -> m "failure %a" pp_failure x);
    Error (x, `Response resp)

let trace_wire_in buf off len =
  if Tracing.enabled () then Tracing.cs ~tag:"wire-in" (String.sub buf off len)

let not_one_record () =
  invalid_arg "Tls.Engine.handle_record: not one complete record"

let handle_record state buf ~off ~len into =
  if String.length state.fragment > state.fragment_off
  then invalid_arg "Tls.Engine.handle_record: part of a record is buffered";
  let parsed =
    if
      len < Packet.record_header_size
      || off < 0
      || off + len > String.length buf
    then Ok (`Fragment off)
    else Reader.parse_record_off buf off
  in
  match parsed with
  | Error e
    when Packet.record_header_size + String.get_uint16_be buf (off + 3) = len ->
    trace_wire_in buf off len;
    finish state (Error (`Fatal e))
  | Error _ | Ok (`Fragment _) -> not_one_record ()
  | Ok (`Record (_, next)) when next <> off + len -> not_one_record ()
  | Ok (`Record ((hdr, poff, plen), _)) ->
    trace_wire_in buf off len;
    if hdr.content_type = Packet.APPLICATION_DATA && Bytes.length into < plen
    then invalid_arg "Tls.Engine.handle_record: the buffer is too small";
    let into = { plain = into; written = -1 } in
    finish
      state
      (match handle_raw_record ~into state (hdr, buf, poff, plen) with
      | Error e ->
        Bytes.fill into.plain 0 (Int.min plen (Bytes.length into.plain)) '\000';
        Error e
      | Ok (state', out_records, data) ->
        let n =
          match data with
          | Some d ->
            Bytes.blit_string d 0 into.plain 0 (String.length d);
            String.length d
          | None -> Int.max 0 into.written
        in
        Ok (state', out_records, n))

let max_fragment = 1 lsl 14

let[@inline] records_13 len =
  if len = 0 then 1 else (len + max_fragment - 1) / max_fragment

let rec encrypt_13_into (c : _ aead_state) scratch seq ty buf off left out pos =
  let len = Int.min max_fragment left in
  Bytes.blit_string buf off scratch 0 len;
  Bytes.set_uint8 scratch len (Packet.content_type_to_int ty);
  let clen = len + 1 + Crypto.tag_len c.cipher in
  Writer.assemble_hdr_into out pos `TLS_1_2 Packet.APPLICATION_DATA clen;
  let nonce = Crypto.aead_nonce c.nonce seq in
  let adata = Crypto.adata_1_3 clen in
  Crypto.encrypt_aead_into
    ~cipher:c.cipher
    ~key:c.cipher_secret
    ~nonce
    ~adata
    ~src_off:0
    (Bytes.unsafe_to_string scratch)
    (len + 1)
    out
    (pos + Packet.record_header_size);
  let pos = pos + Packet.record_header_size + clen in
  if left > len
  then
    (encrypt_13_into [@tailcall])
      c
      scratch
      (Int64.succ seq)
      ty
      buf
      (off + len)
      (left - len)
      out
      pos
  else pos

let encrypt_records_13 (type k) ctx (c : k aead_state) records =
  let tag = Crypto.tag_len c.cipher in
  let rec length n = function
    | [] -> n
    | (_, buf) :: rest ->
      let len = String.length buf in
      (length [@tailcall])
        (n + len + (records_13 len * (Packet.record_header_size + 1 + tag)))
        rest
  in
  let out = Bytes.create (length 0 records) in
  let scratch = Scratch.take (max_fragment + 1) in
  let rec go seq pos = function
    | [] -> seq
    | (ty, buf) :: rest ->
      let len = String.length buf in
      let pos = encrypt_13_into c scratch seq ty buf 0 len out pos in
      (go [@tailcall]) (Int64.add seq (Int64.of_int (records_13 len))) pos rest
  in
  let sequence = go ctx.sequence 0 records in
  Scratch.give scratch;
  Some { ctx with sequence }, Bytes.unsafe_to_string out

let send_records (st : state) records =
  let version = st.handshake.protocol_version in
  if Tracing.enabled ()
  then
    List.iter
      (fun f -> Tracing.debug (fun m -> m "frame-out %a" pp_frame f))
      records;
  let encryptor, data =
    match version, st.encryptor with
    | `TLS_1_3, Some ({ cipher_st = AEAD c; _ } as ctx) ->
      encrypt_records_13 ctx c records
    | _ ->
      let encryptor, encs = encrypt_records st.encryptor version records in
      if Tracing.enabled ()
      then
        List.iter
          (fun f -> Tracing.debug (fun m -> m "record-out %a" pp_frame f))
          encs;
      encryptor, assemble_records version encs
  in
  Tracing.cs ~tag:"wire-out" data;
  { st with encryptor }, data

let handshake_in_progress s =
  match s.handshake.machina with
  | Client Established | Server Established -> false
  | Client13 Established13 | Server13 Established13 -> false
  | _ -> true

(* entry for user data *)
let send_application_data st css =
  if st.write_closed || not (hs_can_handle_appdata st.handshake)
  then None
  else begin
    if Tracing.enabled ()
    then List.iter (fun cs -> Tracing.cs ~tag:"application-data-out" cs) css;
    let datas =
      match st.encryptor with
      (* Mitigate implicit IV in CBC mode: prepend empty fragment *)
      | Some { cipher_st = CBC { iv_mode = Iv _; _ }; _ } -> "" :: css
      | _ -> css
    in
    let ty = Packet.APPLICATION_DATA in
    let data = List.map (fun cs -> ty, cs) datas in
    Some (send_records st data)
  end

let rec encrypt_12_aead_into (c : _ aead_state) version seq buf off left out pos
  =
  let len = Int.min max_fragment left in
  let explicit = if c.explicit_nonce then 8 else 0 in
  let clen = explicit + len + Crypto.tag_len c.cipher in
  Writer.assemble_hdr_into out pos version Packet.APPLICATION_DATA clen;
  let ver = pair_of_tls_version version in
  let adata = Crypto.pseudo_header seq Packet.APPLICATION_DATA ver len in
  let nonce =
    if c.explicit_nonce
    then (
      Bytes.set_int64_be out (pos + Packet.record_header_size) seq;
      let salt = String.length c.nonce in
      let nonce = Bytes.create (salt + 8) in
      Bytes.blit_string c.nonce 0 nonce 0 salt;
      Bytes.set_int64_be nonce salt seq;
      Bytes.unsafe_to_string nonce)
    else Crypto.aead_nonce c.nonce seq
  in
  Crypto.encrypt_aead_into
    ~cipher:c.cipher
    ~key:c.cipher_secret
    ~nonce
    ~adata
    ~src_off:off
    buf
    len
    out
    (pos + Packet.record_header_size + explicit);
  let pos = pos + Packet.record_header_size + clen in
  if left > len
  then
    (encrypt_12_aead_into [@tailcall])
      c
      version
      (Int64.succ seq)
      buf
      (off + len)
      (left - len)
      out
      pos
  else pos

let send_application_data_into st buf ~off ~len dst dst_off =
  if off < 0 || len < 0 || off > String.length buf - len
  then invalid_arg "Tls.Engine.send_application_data_into: bad slice";
  let room = Bytes.length dst - dst_off in
  if dst_off < 0 || room < 0
  then invalid_arg "Tls.Engine.send_application_data_into: bad offset";
  if Bytes.unsafe_of_string buf == dst
  then invalid_arg "Tls.Engine.send_application_data_into: [buf] is [out]";
  let too_small () =
    invalid_arg "Tls.Engine.send_application_data_into: the buffer is too small"
  in
  if st.write_closed || not (hs_can_handle_appdata st.handshake)
  then None
  else begin
    if Tracing.enabled ()
    then Tracing.cs ~tag:"application-data-out" (String.sub buf off len);
    let version = st.handshake.protocol_version in
    let records = records_13 len in
    let encryptor, n =
      match version, st.encryptor with
      | `TLS_1_3, Some ({ cipher_st = AEAD c; _ } as ctx) ->
        let n =
          len
          + (records * (Packet.record_header_size + 1 + Crypto.tag_len c.cipher))
        in
        if n > room then too_small ();
        let scratch = Scratch.take (max_fragment + 1) in
        let (_ : int) =
          encrypt_13_into
            c
            scratch
            ctx.sequence
            Packet.APPLICATION_DATA
            buf
            off
            len
            dst
            dst_off
        in
        Scratch.give scratch;
        let sequence = Int64.add ctx.sequence (Int64.of_int records) in
        Some { ctx with sequence }, n
      | ( ((`TLS_1_0 | `TLS_1_1 | `TLS_1_2) as v)
        , Some ({ cipher_st = AEAD c; _ } as ctx) ) ->
        let per =
          Packet.record_header_size
          + (if c.explicit_nonce then 8 else 0)
          + Crypto.tag_len c.cipher
        in
        if len + (records * per) > room then too_small ();
        let pos =
          encrypt_12_aead_into c v ctx.sequence buf off len dst dst_off
        in
        let sequence = Int64.add ctx.sequence (Int64.of_int records) in
        Some { ctx with sequence }, pos - dst_off
      | _, enc ->
        let wire_version = match version with `TLS_1_3 -> `TLS_1_2 | v -> v in
        let write pos ty p =
          let plen = String.length p in
          if pos + Packet.record_header_size + plen > dst_off + room
          then too_small ();
          Writer.assemble_hdr_into dst pos wire_version ty plen;
          Bytes.blit_string p 0 dst (pos + Packet.record_header_size) plen;
          pos + Packet.record_header_size + plen
        in
        let enc, pos =
          match enc with
          (* Mitigate implicit IV in CBC mode: prepend empty fragment *)
          | Some { cipher_st = CBC { iv_mode = Iv _; _ }; _ } ->
            let enc, ty, p =
              encrypt version enc Packet.APPLICATION_DATA "" 0 0
            in
            enc, write dst_off ty p
          | _ -> enc, dst_off
        in
        let rec chunk enc pos off left =
          let n = Int.min max_fragment left in
          let enc, ty, p =
            encrypt version enc Packet.APPLICATION_DATA buf off n
          in
          let pos = write pos ty p in
          if left > n
          then (chunk [@tailcall]) enc pos (off + n) (left - n)
          else enc, pos
        in
        let enc, pos = chunk enc pos off len in
        enc, pos - dst_off
    in
    if Tracing.enabled ()
    then Tracing.cs ~tag:"wire-out" (Bytes.sub_string dst dst_off n);
    Some ({ st with encryptor }, n)
  end

let send_close_notify st =
  let st = { st with write_closed = true } in
  send_records st [ Alert.close_notify ]

let reneg ?authenticator ?acceptable_cas ?cert st =
  if st.write_closed || st.read_closed
  then
    (* this is a full handshake (with messages from both sides), thus if either
       direction has closed the flow, the reneg won't succeed *)
    None
  else
    let config = st.handshake.config in
    let config =
      Option.fold
        ~none:config
        ~some:(Config.with_authenticator config)
        authenticator
    in
    let config =
      Option.fold
        ~none:config
        ~some:(Config.with_acceptable_cas config)
        acceptable_cas
    in
    let config =
      Option.fold ~none:config ~some:(Config.with_own_certificates config) cert
    in
    let hs = { st.handshake with config } in
    match hs.machina with
    | Server Established ->
      (match Handshake_server.hello_request hs with
      | Ok (handshake, [ `Record hr ]) ->
        Some (send_records { st with handshake } [ hr ])
      | _ -> None)
    | Client Established ->
      (match Handshake_client.answer_hello_request hs with
      | Ok (handshake, [ `Record ch ]) ->
        Some (send_records { st with handshake } [ ch ])
      | _ -> None)
    | _ -> None

let key_update ?(request = true) state =
  if state.write_closed
  then Error (`Fatal (`Unexpected (`Message "write half already closed")))
  else
    let* state', out = Handshake_common.output_key_update ~request state in
    let _, outbuf = send_records state [ out ] in
    Ok (state', outbuf)

let client config =
  let config = Config.of_client config in
  let state = new_state config `Client in
  let dch, _version, secrets = Handshake_client.default_client_hello config in
  let ciphers, extensions =
    match config.Config.protocol_versions with
    (* from RFC 5746 section 3.3: Both the SSLv3 and TLS 1.0/TLS 1.1
       specifications require implementations to ignore data following the
       ClientHello (i.e., extensions) if they do not understand it. However,
       some SSLv3 and TLS 1.0 implementations incorrectly fail the handshake in
       such a case. This means that clients that offer the "renegotiation_info"
       extension may encounter handshake failures. In order to enhance
       compatibility with such servers, this document defines a second signaling
       mechanism via a special Signaling Cipher Suite Value (SCSV)
       "TLS_EMPTY_RENEGOTIATION_INFO_SCSV", with code point {0x00, 0xFF}. This
       SCSV is not a true cipher suite (it does not correspond to any valid set
       of algorithms) and cannot be negotiated. Instead, it has the same
       semantics as an empty "renegotiation_info" extension, as described in the
       following sections. Because SSLv3 and TLS implementations reliably ignore
       unknown cipher suites, the SCSV may be safely sent to any server. *)
    | _, `TLS_1_0 -> [ Packet.TLS_EMPTY_RENEGOTIATION_INFO_SCSV ], []
    | `TLS_1_3, _ -> [], []
    | _ -> [], [ `SecureRenegotiation "" ]
  in

  let client_hello =
    { dch with
      ciphersuites = dch.ciphersuites @ ciphers
    ; extensions = dch.extensions @ extensions
    }
  in

  let client_hello, ch, raw =
    match config.Config.cached_ticket, config.Config.ticket_cache with
    | None, _ | _, None ->
      let ch = ClientHello client_hello in
      client_hello, ch, Writer.assemble_handshake ch
    | Some (psk, epoch), Some cache ->
      let kex = `PskKeyExchangeModes [ Packet.PSK_KE_DHE ] in
      (* what next!? *)
      (* TODO check lifetime! *)
      let obf_age = Handshake_common.obfuscated_ticket_age cache psk in
      let cipher =
        match Ciphersuite.ciphersuite_to_ciphersuite13 epoch.ciphersuite with
        | None -> assert false
        | Some c -> c
      in
      let client_hello', raw =
        Handshake_client13.add_pre_shared_key
          ~prefix:""
          psk
          cipher
          obf_age
          { client_hello with extensions = client_hello.extensions @ [ kex ] }
      in
      client_hello', ClientHello client_hello', raw
  in

  let machina = AwaitServerHello (client_hello, secrets, [ raw ]) in

  (* from RFC5246, appendix E.1 TLS clients that wish to negotiate with older
     servers MAY send any value {03,XX} as the record layer version number.
     Typical values would be {03,00}, the lowest version number supported by the
     client, and the value of ClientHello.client_version. No single value will
     guarantee interoperability with all old servers, but this is a complex
     topic beyond the scope of this document. *)
  let version = min_protocol_version Config.(config.protocol_versions) in
  let handshake =
    { state.handshake with
      machina = Client machina
    ; protocol_version = version
    }
  in
  let state = { state with handshake } in

  Tracing.hs ~tag:"handshake-out" ch;
  send_records state [ Packet.HANDSHAKE, raw ]

let server config = new_state Config.(of_server config) `Server
let epoch state = Option.to_result ~none:() (epoch_of_hs state.handshake)

let export_key_material (e : epoch_data) ?context label length =
  match e.protocol_version with
  | `TLS_1_3 ->
    let hash =
      let cipher =
        Option.get (Ciphersuite.ciphersuite_to_ciphersuite13 e.ciphersuite)
      in
      Ciphersuite.hash13 cipher
    in
    let module H = (val Digestif.module_of_hash' hash) in
    let ems = e.exporter_master_secret in
    let prk =
      let ctx = H.(to_raw_string (digest_string "")) in
      Handshake_crypto13.derive_secret_no_hash hash ems ~ctx label
    in
    let ctx = Option.value ~default:"" context in
    Handshake_crypto13.derive_secret_no_hash
      hash
      prk
      ~ctx:H.(to_raw_string (digest_string ctx))
      ~length
      "exporter"
  | #tls_before_13 as v ->
    let seed =
      let base =
        match e.side with
        | `Server -> e.peer_random ^ e.own_random
        | `Client -> e.own_random ^ e.peer_random
      in
      match context with
      | None -> base
      | Some data ->
        let len = Bytes.create 2 in
        Bytes.set_uint16_be len 0 (String.length data);
        String.concat "" [ base; Bytes.unsafe_to_string len; data ]
    in
    Handshake_crypto.pseudo_random_function
      v
      e.ciphersuite
      length
      e.master_secret
      label
      seed

let channel_binding e = function
  | `Tls_exporter -> Ok (export_key_material e "EXPORTER-Channel-Binding" 32)
  | `Tls_server_endpoint ->
    let ( let* ) = Result.bind in
    let* cert =
      match e.side, e.peer_certificate, e.own_certificate with
      | `Client, Some cert, _ -> Ok cert
      | `Server, _, cert :: _ -> Ok cert
      | `Client, _, _ -> Error (`Msg "no certificate received from the server")
      | `Server, _, _ -> Error (`Msg "certificate not available")
    in
    let* sigalg =
      Option.to_result
        ~none:(`Msg "unknown signature algorithm in certificate")
        (Option.map snd (X509.Certificate.signature_algorithm cert))
    in
    let hash = match sigalg with `MD5 | `SHA1 -> `SHA256 | x -> x in
    Ok (X509.Certificate.fingerprint hash cert)
  | `Tls_unique ->
    (match e.protocol_version, e.tls_unique with
    | `TLS_1_3, _ -> Error (`Msg "tls-unique not defined for TLS 1.3")
    | _, None -> Error (`Msg "couldn't find a tls-unique in the session data")
    | _, Some data -> Ok data)

let seal_inner_13 st inner =
  match st.handshake.protocol_version, st.encryptor with
  | `TLS_1_3, Some { cipher_st = AEAD c; sequence; _ } ->
    let nonce = Crypto.aead_nonce c.nonce sequence in
    let adata =
      Crypto.adata_1_3 (String.length inner + Crypto.tag_len c.cipher)
    in
    Crypto.encrypt_aead
      ~cipher:c.cipher
      ~adata
      ~key:c.cipher_secret
      ~nonce
      inner
  | _ -> invalid_arg "Tls.Engine.seal_inner_13: no TLS 1.3 AEAD write keys"

let ktls_tx_13 st =
  match st.handshake.protocol_version, st.encryptor, st.handshake.machina with
  | `TLS_1_3, Some { cipher_st = AEAD c; sequence; _ }, Server13 Established13
    when c.explicit_nonce ->
    Some (c.raw_secret, c.nonce, sequence)
  | _ -> None
