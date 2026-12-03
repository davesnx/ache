open State
open Core
open Handshake_common
open Config

let psk_binder ~hash ~binder_key ~prefix ~partial_ch =
  Handshake_crypto13.(
    finished
      hash
      binder_key
      (Transcript.feed (Transcript.of_string hash prefix) partial_ch))

let add_pre_shared_key ~prefix (psk : psk13) cipher obf_age (ch : client_hello) =
  let early_secret = Handshake_crypto13.(derive (empty cipher) psk.secret) in
  let binder_key =
    Handshake_crypto13.(
      derive_secret
        early_secret
        "res binder"
        (Transcript.init early_secret.hash))
  in
  let hash =
    let module H = (val Digestif.module_of_hash' (Ciphersuite.hash13 cipher)) in
    String.make H.digest_size '\x00'
  in
  let incomplete_psks = [ (psk.identifier, obf_age), hash ] in
  let ch' =
    { ch with extensions = ch.extensions @ [ `PreSharedKeys incomplete_psks ] }
  in
  let ch'_raw = Writer.assemble_handshake (ClientHello ch') in
  let binders_len = binders_len incomplete_psks in
  let ch_part = String.(sub ch'_raw 0 (length ch'_raw - binders_len)) in
  let binder =
    psk_binder ~hash:early_secret.hash ~binder_key ~prefix ~partial_ch:ch_part
  in
  let blen = String.length binder in
  let prefix = Bytes.create 3 in
  Bytes.set_uint16_be prefix 0 (blen + 1);
  Bytes.set_uint8 prefix 2 blen;
  let raw =
    String.concat "" [ ch_part; Bytes.unsafe_to_string prefix; binder ]
  in
  let psks = [ (psk.identifier, obf_age), binder ] in
  { ch with extensions = ch.extensions @ [ `PreSharedKeys psks ] }, raw

let answer_server_hello state ch (sh : server_hello) secrets raw log =
  (* assume SH valid, version 1.3, extensions are subset *)
  match Ciphersuite.ciphersuite_to_ciphersuite13 sh.ciphersuite with
  | None -> Error (`Fatal (`Handshake (`Message "not a TLS 1.3 ciphersuite")))
  | Some cipher ->
    let* () =
      guard
        (List.mem cipher (ciphers13 state.config))
        (`Fatal (`Handshake (`Message "not a configured ciphersuite")))
    in
    let* () =
      guard
        (String.length state.hs_fragment = 0)
        (`Fatal (`Handshake `Fragments))
    in

    (* TODO: PSK *)
    (* TODO: early_secret elsewhere *)
    (match
       Utils.map_find
         ~f:(function `KeyShare ks -> Some ks | _ -> None)
         sh.extensions
     with
    | None ->
      Error (`Fatal (`Handshake (`Message "missing key share extension")))
    | Some (g, share) ->
      (match List.find_opt (fun (g', _) -> g = g') secrets with
      | None ->
        Error
          (`Fatal
              (`Handshake
                  (`Message "couldn't find our secret for the key share")))
      | Some (_, secret) ->
        let* shared = Handshake_crypto13.dh_shared secret share in
        let hlen =
          let module H =
            (val Digestif.module_of_hash' (Ciphersuite.hash13 cipher))
          in
          H.digest_size
        in
        let* psk, resumed =
          match
            ( Utils.map_find
                ~f:(function `PreSharedKey idx -> Some idx | _ -> None)
                sh.extensions
            , state.config.Config.cached_ticket )
          with
          | None, _ | _, None -> Ok (String.make hlen '\x00', false)
          | Some idx, Some (psk, _epoch) ->
            let* () =
              guard
                (idx = 0)
                (`Fatal (`Handshake (`Message "resumed pre-shared idx not 0")))
            in
            Ok (psk.secret, true)
        in
        let early_secret = Handshake_crypto13.(derive (empty cipher) psk) in
        let hs_secret = Handshake_crypto13.derive early_secret shared in
        let transcript =
          Handshake_crypto13.Transcript.(
            feed (of_string (Ciphersuite.hash13 cipher) log) raw)
        in
        let server_hs_secret, server_ctx, client_hs_secret, client_ctx =
          Handshake_crypto13.hs_ctx hs_secret transcript
        in
        let master_secret =
          Handshake_crypto13.derive hs_secret (String.make hlen '\x00')
        in
        let session =
          let base = empty_session13 cipher in
          let common_session_data13 =
            { base.common_session_data13 with
              server_random = sh.server_random
            ; client_random = ch.client_random
            ; master_secret = master_secret.secret
            }
          in
          { base with master_secret; common_session_data13; resumed }
        in
        let st =
          AwaitServerEncryptedExtensions13
            (session, server_hs_secret, client_hs_secret, transcript)
        in
        Ok
          ( { state with machina = Client13 st; protocol_version = `TLS_1_3 }
          , [ `Change_enc client_ctx; `Change_dec server_ctx ] )))

(* called from handshake_client.ml *)
let answer_hello_retry_request state (ch : client_hello) hrr secrets raw log =
  let* () =
    guard
      (`TLS_1_3 = hrr.retry_version)
      (`Fatal
          (`Handshake (`Message "hello retry request with a version <> 1.3")))
  in
  let* () =
    guard
      (List.mem hrr.selected_group state.config.groups)
      (`Fatal
          (`Handshake
              (`Message "hello retry request with group we didn't advertise")))
  in
  (* RFC 8446 4.1.4 *)
  let* () =
    guard
      (not (List.exists (fun (g, _) -> g = hrr.selected_group) secrets))
      (`Fatal
          (`Handshake
              (`Message "hello retry request with group we sent a keyshare for")))
  in
  let* () =
    guard
      (List.mem hrr.ciphersuite (ciphers13 state.config))
      (`Fatal
          (`Handshake
              (`Message
                  "hello retry request with ciphersuite we didn't advertise")))
  in
  (* generate a fresh keyshare *)
  let secret, keyshare =
    let g = hrr.selected_group in
    let priv, share = Handshake_crypto13.dh_gen_key g in
    (g, priv), (group_to_named_group g, share)
  in
  (* append server extensions (i.e. cookie!) *)
  let cookie =
    match
      Utils.map_find
        ~f:(function `Cookie c -> Some c | _ -> None)
        hrr.extensions
    with
    | None -> []
    | Some c -> [ `Cookie c ]
  in
  let other_exts =
    List.filter
      (function `KeyShare _ | `PreSharedKeys _ -> false | _ -> true)
      ch.extensions
  in
  let new_ch =
    { ch with extensions = (`KeyShare [ keyshare ] :: other_exts) @ cookie }
  in
  let ch0_data =
    let module H =
      (val Digestif.module_of_hash' (Ciphersuite.hash13 hrr.ciphersuite))
    in
    H.(to_raw_string (digest_string log))
  in
  let ch0_hdr = Writer.assemble_message_hash (String.length ch0_data) in
  (* RFC 8446 4.1.2: the second ClientHello recomputes the obfuscated_ticket_age
     and binder of pre_shared_key; 4.2.11: it stays last, and a PSK whose hash
     differs from the HRR cipher's is dropped *)
  let psk =
    match
      ( List.exists
          (function `PreSharedKeys _ -> true | _ -> false)
          ch.extensions
      , state.config.cached_ticket
      , state.config.ticket_cache )
    with
    | true, Some (psk, epoch), Some cache ->
      (match Ciphersuite.ciphersuite_to_ciphersuite13 epoch.ciphersuite with
      | Some c when Ciphersuite.hash13 c = Ciphersuite.hash13 hrr.ciphersuite ->
        Some (psk, c, obfuscated_ticket_age cache psk)
      | _ -> None)
    | _ -> None
  in
  let new_ch, new_ch_raw =
    match psk with
    | None -> new_ch, Writer.assemble_handshake (ClientHello new_ch)
    | Some (psk, cipher, obf_age) ->
      add_pre_shared_key
        ~prefix:(String.concat "" [ ch0_hdr; ch0_data; raw ])
        psk
        cipher
        obf_age
        new_ch
  in
  let st =
    AwaitServerHello13
      ( new_ch
      , [ secret ]
      , String.concat "" [ ch0_hdr; ch0_data; raw; new_ch_raw ] )
  in

  Tracing.hs ~tag:"handshake-out" (ClientHello new_ch);
  Ok
    ( { state with machina = Client13 st; protocol_version = `TLS_1_3 }
    , [ `Record (Packet.HANDSHAKE, new_ch_raw) ] )

let answer_encrypted_extensions
      state
      (session : session_data13)
      server_hs_secret
      client_hs_secret
      ee
      raw
      transcript
  =
  (* TODO we now know: - hostname - early_data (preserve this in session!!) *)
  (* next message is either CertificateRequest or Certificate (or finished if PSK) *)
  let* alpn_protocol =
    match
      Utils.map_find ~f:(function `ALPN proto -> Some proto | _ -> None) ee
    with
    | None -> Ok None
    | Some x ->
      let* () =
        guard
          (List.mem x state.config.alpn_protocols)
          (`Fatal `Unsupported_extension)
      in
      Ok (Some x)
  in
  let session =
    let common_session_data13 =
      { session.common_session_data13 with alpn_protocol }
    in
    { session with common_session_data13 }
  in
  let st =
    if session.resumed
    then
      AwaitServerFinished13
        ( session
        , server_hs_secret
        , client_hs_secret
        , None
        , Handshake_crypto13.Transcript.feed transcript raw )
    else
      AwaitServerCertificateRequestOrCertificate13
        ( session
        , server_hs_secret
        , client_hs_secret
        , Handshake_crypto13.Transcript.feed transcript raw )
  in
  Ok ({ state with machina = Client13 st }, [])

let answer_certificate
      state
      (session : session_data13)
      server_hs_secret
      client_hs_secret
      sigalgs
      certs
      raw
      transcript
  =
  (* certificates are (cs, ext) list - ext being statusrequest or
     signed_cert_timestamp *)
  let certs = List.map fst certs in
  let* ( peer_certificate
       , received_certificates
       , peer_certificate_chain
       , trust_anchor )
    =
    validate_chain
      state.config.authenticator
      certs
      state.config.ip
      state.config.peer_name
  in
  let* () = validate_server_keyusage peer_certificate `FFDHE in
  let session =
    let common_session_data13 =
      { session.common_session_data13 with
        received_certificates
      ; peer_certificate_chain
      ; peer_certificate
      ; trust_anchor
      }
    in
    { session with common_session_data13 }
  in
  let st =
    AwaitServerCertificateVerify13
      ( session
      , server_hs_secret
      , client_hs_secret
      , sigalgs
      , Handshake_crypto13.Transcript.feed transcript raw )
  in
  Ok ({ state with machina = Client13 st }, [])

let answer_certificate_verify
      (state : handshake_state)
      (session : session_data13)
      server_hs_secret
      client_hs_secret
      sigalgs
      cv
      raw
      transcript
  =
  let tbs = Handshake_crypto13.Transcript.hash transcript in
  let* () =
    verify_digitally_signed
      state.protocol_version
      ~context_string:"TLS 1.3, server CertificateVerify"
      state.config.signature_algorithms
      cv
      tbs
      session.common_session_data13.peer_certificate
  in
  let st =
    AwaitServerFinished13
      ( session
      , server_hs_secret
      , client_hs_secret
      , sigalgs
      , Handshake_crypto13.Transcript.feed transcript raw )
  in
  Ok ({ state with machina = Client13 st }, [])

let answer_certificate_request
      (state : handshake_state)
      (session : session_data13)
      server_hs_secret
      client_hs_secret
      extensions
      raw
      transcript
  =
  (* TODO respect extensions (CA, OIDfilter)! *)
  let session =
    let common_session_data13 =
      { session.common_session_data13 with client_auth = true }
    in
    { session with common_session_data13 }
  in
  let sigalgs =
    Utils.map_find
      ~f:(function `SignatureAlgorithms s -> Some s | _ -> None)
      extensions
  in
  let st =
    AwaitServerCertificate13
      ( session
      , server_hs_secret
      , client_hs_secret
      , sigalgs
      , Handshake_crypto13.Transcript.feed transcript raw )
  in
  Ok ({ state with machina = Client13 st }, [])

let answer_finished
      state
      (session : session_data13)
      server_hs_secret
      client_hs_secret
      sigalgs
      fin
      raw
      transcript
  =
  let hash = Ciphersuite.hash13 session.ciphersuite13 in
  let f_data = Handshake_crypto13.finished hash server_hs_secret transcript in
  let* () =
    guard
      (String.equal fin f_data)
      (`Fatal (`Handshake (`Message "couldn't verify finished")))
  in
  let* () =
    guard (String.length state.hs_fragment = 0) (`Fatal (`Handshake `Fragments))
  in
  let transcript = Handshake_crypto13.Transcript.feed transcript raw in
  let server_app_secret, server_app_ctx, client_app_secret, client_app_ctx =
    Handshake_crypto13.app_ctx session.master_secret transcript
  in
  let exporter_master_secret =
    Handshake_crypto13.exporter session.master_secret transcript
  in

  let* c_cv, transcript =
    if session.common_session_data13.client_auth
    then (
      let own_certificate, own_private_key =
        match state.config.Config.own_certificates with
        | `Single (chain, priv) -> chain, Some priv
        | _ -> [], None
      in
      let certificate =
        let cs = List.map X509.Certificate.encode_der own_certificate in
        Certificate (Writer.assemble_certificates_1_3 "" cs)
      in
      let cert_raw = Writer.assemble_handshake certificate in
      Tracing.hs ~tag:"handshake-out" certificate;
      let transcript = Handshake_crypto13.Transcript.feed transcript cert_raw in
      match own_private_key with
      | None -> Ok ([ cert_raw ], transcript)
      | Some priv ->
        let tbs = Handshake_crypto13.Transcript.hash transcript in
        let* signed =
          signature
            `TLS_1_3
            ~context_string:"TLS 1.3, client CertificateVerify"
            tbs
            sigalgs
            state.config.Config.signature_algorithms
            priv
        in
        let cv = CertificateVerify signed in
        Tracing.hs ~tag:"handshake-out" cv;
        let cv_raw = Writer.assemble_handshake cv in
        Ok
          ( [ cert_raw; cv_raw ]
          , Handshake_crypto13.Transcript.feed transcript cv_raw ))
    else Ok ([], transcript)
  in

  let myfin = Handshake_crypto13.finished hash client_hs_secret transcript in
  let mfin = Writer.assemble_handshake (Finished myfin) in

  let resumption_secret =
    Handshake_crypto13.resumption
      session.master_secret
      (Handshake_crypto13.Transcript.feed transcript mfin)
  in
  let session =
    { session with
      resumption_secret
    ; exporter_master_secret
    ; client_app_secret
    ; server_app_secret
    }
  in
  let machina = Client13 Established13 in

  Tracing.hs ~tag:"handshake-out" (Finished myfin);

  Ok
    ( { state with machina; session = Some (`TLS13 session) }
    , List.map (fun data -> `Record (Packet.HANDSHAKE, data)) c_cv
      @ [ `Record (Packet.HANDSHAKE, mfin)
        ; `Change_dec server_app_ctx
        ; `Change_enc client_app_ctx
        ] )

let answer_session_ticket state st =
  (match state.config.ticket_cache with
  | None -> ()
  | Some cache ->
    (* looks like we'll need the resumption secret in the state (we can compute
       once finished is done)! *)
    (match state.session with
    | Some (`TLS13 session) ->
      let epoch =
        epoch_of_session
          false
          state.config.Config.peer_name
          `TLS_1_3
          (`TLS13 session)
      in
      let secret =
        Handshake_crypto13.res_secret
          (Ciphersuite.hash13 session.ciphersuite13)
          session.resumption_secret
          st.nonce
      in
      let issued_at = cache.timestamp () in
      let early_data =
        match
          Utils.map_find
            ~f:(function `EarlyDataIndication x -> Some x | _ -> None)
            st.extensions
        with
        | None -> 0l
        | Some x -> x
      in
      let psk =
        { identifier = st.ticket
        ; obfuscation = st.age_add
        ; secret
        ; lifetime = st.lifetime
        ; early_data
        ; issued_at
        }
      in
      cache.ticket_granted psk epoch
    | _ -> ()));
  Ok (state, [])

let handle_key_update state req =
  match state.session with
  | Some (`TLS13 session) ->
    let* () =
      guard
        (String.length state.hs_fragment = 0)
        (`Fatal (`Handshake `Fragments))
    in
    let server_app_secret, server_ctx =
      Handshake_crypto13.app_secret_n_1
        session.master_secret
        session.server_app_secret
    in
    let session' = { session with server_app_secret } in
    let session', out =
      match req with
      | Packet.UPDATE_NOT_REQUESTED -> session', []
      | Packet.UPDATE_REQUESTED ->
        let client_app_secret, client_ctx =
          Handshake_crypto13.app_secret_n_1
            session.master_secret
            session.client_app_secret
        in
        let ku = KeyUpdate Packet.UPDATE_NOT_REQUESTED in
        Tracing.hs ~tag:"handshake-out" ku;
        let ku_raw = Writer.assemble_handshake ku in
        ( { session' with client_app_secret }
        , [ `Record (Packet.HANDSHAKE, ku_raw); `Change_enc client_ctx ] )
    in
    let session = Some (`TLS13 session') in
    let state' = { state with machina = Client13 Established13; session } in
    Ok (state', `Change_dec server_ctx :: out)
  | _ ->
    Error (`Fatal (`Handshake (`Message "couldn't find an earlier session")))

let handle_handshake cs hs buf =
  let open Reader in
  let* handshake = map_reader_error (parse_handshake buf) in
  Tracing.hs ~tag:"handshake-in" handshake;
  match cs, handshake with
  | AwaitServerHello13 (ch, secrets, log), ServerHello sh ->
    answer_server_hello hs ch sh secrets buf log
  | AwaitServerEncryptedExtensions13 (sd, es, ss, tr), EncryptedExtensions ee ->
    answer_encrypted_extensions hs sd es ss ee buf tr
  | ( AwaitServerCertificateRequestOrCertificate13 (sd, es, ss, tr)
    , CertificateRequest cr ) ->
    let* ctx, exts = map_reader_error (parse_certificate_request_1_3 cr) in
    (* during handshake, context must be empty! *)
    let* () =
      guard
        (ctx = None)
        (`Fatal
            (`Handshake (`Message "certificate request context must be empty")))
    in
    answer_certificate_request hs sd es ss exts buf tr
  | ( AwaitServerCertificateRequestOrCertificate13 (sd, es, ss, tr)
    , Certificate cs ) ->
    let* con, cs = map_reader_error (parse_certificates_1_3 cs) in
    (* during handshake, context must be empty! and we'll not get any new
       certificate from server *)
    let* () =
      guard
        (String.length con = 0)
        (`Fatal (`Handshake (`Message "certificate context must be empty")))
    in
    answer_certificate hs sd es ss None cs buf tr
  | AwaitServerCertificate13 (sd, es, ss, sigalgs, tr), Certificate cs ->
    let* con, cs = map_reader_error (parse_certificates_1_3 cs) in
    (* during handshake, context must be empty! and we'll not get any new
       certificate from server *)
    let* () =
      guard
        (String.length con = 0)
        (`Fatal (`Handshake (`Message "certificate context must be empty")))
    in
    answer_certificate hs sd es ss sigalgs cs buf tr
  | ( AwaitServerCertificateVerify13 (sd, es, ss, sigalgs, tr)
    , CertificateVerify cv ) ->
    answer_certificate_verify hs sd es ss sigalgs cv buf tr
  | AwaitServerFinished13 (sd, es, ss, sigalgs, tr), Finished fin ->
    answer_finished hs sd es ss sigalgs fin buf tr
  | Established13, SessionTicket se -> answer_session_ticket hs se
  | Established13, CertificateRequest _ ->
    Error (`Fatal (`Unexpected (`Handshake handshake)))
    (* TODO send out C, CV, F *)
  | Established13, KeyUpdate req -> handle_key_update hs req
  | _, hs -> Error (`Fatal (`Unexpected (`Handshake hs)))
