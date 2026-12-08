open Core
open State
open Handshake_common
open Config

let hello_request state =
  if state.config.use_reneg
  then (
    let hr = HelloRequest in
    Tracing.hs ~tag:"handshake-out" hr;
    let state = { state with machina = Server AwaitClientHelloRenegotiate } in
    Ok (state, [ `Record (Packet.HANDSHAKE, Writer.assemble_handshake hr) ]))
  else Error (`Fatal (`Handshake (`Message "renegotation is not supported")))

let answer_client_finished state (session : session_data) client_fin raw log =
  let client, server =
    let checksum =
      Handshake_crypto.finished
        session.ciphersuite
        session.common_session_data.master_secret
    in
    checksum "client finished" log, checksum "server finished" (log @ [ raw ])
  in
  let* () =
    guard
      (String.equal client client_fin)
      (`Fatal (`Handshake (`Message "couldn't verify finished")))
  in
  let session = { session with tls_unique = client } in
  let fin = Finished server in
  let fin_raw = Writer.assemble_handshake fin in
  (* we really do not want to have any leftover handshake fragments *)
  let* () =
    guard (String.length state.hs_fragment = 0) (`Fatal (`Handshake `Fragments))
  in
  let session = { session with renegotiation = client, server }
  and machina = Server Established in
  Tracing.hs ~tag:"handshake-out" fin;
  Ok
    ( { state with machina; session = Some (`TLS session) }
    , [ `Record (Packet.HANDSHAKE, fin_raw) ] )

let answer_client_finished_resume
      state
      (session : session_data)
      server_verify
      client_fin
      _raw
      log
  =
  let client_verify =
    Handshake_crypto.finished
      session.ciphersuite
      session.common_session_data.master_secret
      "client finished"
      log
  in
  let* () =
    guard
      (String.equal client_verify client_fin)
      (`Fatal (`Handshake (`Message "couldn't verify finished")))
  in
  (* we really do not want to have any leftover handshake fragments *)
  let* () =
    guard (String.length state.hs_fragment = 0) (`Fatal (`Handshake `Fragments))
  in
  let session = { session with renegotiation = client_verify, server_verify }
  and machina = Server Established in
  Ok ({ state with machina; session = Some (`TLS session) }, [])

let establish_master_secret
      state
      (session : session_data)
      premastersecret
      raw
      log
  =
  let log = log @ [ raw ] in
  let master_secret =
    Handshake_crypto.derive_master_secret session premastersecret log
  in
  let session =
    let common_session_data =
      { session.common_session_data with master_secret }
    in
    { session with common_session_data }
  in
  let client_ctx, server_ctx = Handshake_crypto.initialise_crypto_ctx session in
  let machina =
    match session.common_session_data.peer_certificate with
    | None -> AwaitClientChangeCipherSpec (session, server_ctx, client_ctx, log)
    | Some _ ->
      AwaitClientCertificateVerify (session, server_ctx, client_ctx, log)
  in
  Tracing.cs ~tag:"master-secret" master_secret;
  { state with machina = Server machina }, []

let private_key (session : session_data) =
  match session.common_session_data.own_private_key with
  | Some priv -> Ok priv
  | None -> Error (`Fatal (`Handshake (`Message "couldn't locate private key")))

let validate_certs certs authenticator ip (session : session_data) =
  let* ( peer_certificate
       , received_certificates
       , peer_certificate_chain
       , trust_anchor )
    =
    validate_chain authenticator certs ip None
  in
  let* () = validate_client_keyusage peer_certificate in
  let common_session_data =
    { session.common_session_data with
      received_certificates
    ; peer_certificate
    ; peer_certificate_chain
    ; trust_anchor
    }
  in
  Ok { session with common_session_data }

let answer_client_certificate
      state
      (session : session_data)
      dh_sent
      certs
      raw
      log
  =
  let* session =
    validate_certs certs state.config.authenticator state.config.ip session
  in
  let machina = AwaitClientKeyExchange (session, dh_sent, log @ [ raw ]) in
  Ok ({ state with machina = Server machina }, [])

let answer_client_certificate_verify
      state
      (session : session_data)
      sctx
      cctx
      verify
      raw
      log
  =
  let sigdata = String.concat "" log in
  let* () =
    verify_digitally_signed
      state.protocol_version
      state.config.signature_algorithms
      verify
      sigdata
      session.common_session_data.peer_certificate
  in
  let machina =
    AwaitClientChangeCipherSpec (session, sctx, cctx, log @ [ raw ])
  in
  Ok ({ state with machina = Server machina }, [])

let answer_client_key_exchange state session secret kex raw log =
  let* share = map_reader_error (Reader.parse_client_ec_key_exchange kex) in
  let* pms = Handshake_crypto13.dh_shared secret share in
  Ok (establish_master_secret state session pms raw log)

let sig_algs (client_hello : client_hello) =
  Utils.map_find
    ~f:(function `SignatureAlgorithms xs -> Some xs | _ -> None)
    client_hello.extensions

let server_hello
      config
      (client_hello : client_hello)
      (session : session_data)
      reneg
  =
  (* RFC 4366: server shall reply with an empty hostname extension *)
  let host =
    Option.fold
      ~none:[]
      ~some:(fun _ -> [ `Hostname ])
      session.common_session_data.own_name
  and server_random =
    let suffix =
      match max_protocol_version config.protocol_versions with
      | `TLS_1_3 -> Packet.downgrade12
      | `TLS_1_2 -> ""
    in
    let rst = Mirage_crypto_rng.generate (32 - String.length suffix) in
    rst ^ suffix
  and secren =
    match reneg with
    | None -> `SecureRenegotiation ""
    | Some (cvd, svd) -> `SecureRenegotiation (cvd ^ svd)
  and ems = if session.extended_ms then [ `ExtendedMasterSecret ] else []
  and session_id =
    match String.length session.session_id with
    | 0 -> Mirage_crypto_rng.generate 32
    | _ -> session.session_id
  and alpn =
    match session.common_session_data.alpn_protocol with
    | None -> []
    | Some protocol -> [ `ALPN protocol ]
  and ecpointformat =
    if List.mem `ECPointFormats client_hello.extensions
    then [ `ECPointFormats ]
    else []
  in
  let sh =
    ServerHello
      { server_version = `TLS_1_2
      ; server_random
      ; sessionid = Some session_id
      ; ciphersuite = (session.ciphersuite :> Ciphersuite.ciphersuite)
      ; extensions = (secren :: host) @ ems @ alpn @ ecpointformat
      }
  in
  trace_cipher session.ciphersuite;
  Tracing.debug (fun m -> m "version %a" pp_tls_version `TLS_1_2);
  Tracing.hs ~tag:"handshake-out" sh;
  let common_session_data =
    { session.common_session_data with server_random }
  in
  Writer.assemble_handshake sh, { session with common_session_data; session_id }

let answer_client_hello_common state reneg ch raw =
  let process_client_hello ch config =
    let host = hostname ch
    and groups = groups ch
    and cciphers =
      List.filter_map
        (fun c ->
           Option.bind
             (Ciphersuite.offered_to_ciphersuite c)
             Ciphersuite.ciphersuite_to_ciphersuite12)
        ch.ciphersuites
    in
    let configured =
      List.filter_map Ciphersuite.ciphersuite_to_ciphersuite12 config.ciphers
    in
    let cciphers = List.filter (fun c -> List.mem c configured) cciphers in
    let f s =
      let kt_matches_cipher =
        cciphers = []
        || List.exists
             (Ciphersuite.allows_key_type (certificate_key_type s))
             cciphers
      and kt_matches_group =
        match X509.Public_key.key_type (X509.Certificate.public_key s) with
        | `RSA -> true
        | `ED25519 -> List.mem `X25519 groups
        | (`P256 | `P384 | `P521) as group -> List.mem group groups
      in
      kt_matches_cipher
      && kt_matches_group
      && supports_key_usage ~not_present:true `Digital_signature s
    in
    let signature_algorithms = sig_algs ch in
    let* chain, priv =
      agreed_cert ~f ?signature_algorithms config.own_certificates host
    in
    let* group =
      Option.to_result
        ~none:(`Fatal (`Handshake (`Message "no supported group found")))
        (Utils.first_match groups config.groups)
    in
    let* cipher =
      Option.to_result
        ~none:
          (`Error
              (`NoConfiguredCiphersuite
                  (cciphers :> Ciphersuite.ciphersuite list)))
        (Utils.first_match
           (List.filter
              (Ciphersuite.allows_key_type
                 (key_type_of_x509 (X509.Private_key.key_type priv)))
              cciphers)
           configured)
    in

    let extended_ms = List.mem `ExtendedMasterSecret ch.extensions in

    Log.debug (fun m -> m "cipher %a" Ciphersuite.pp_ciphersuite cipher);

    let* alpn_protocol = alpn_protocol config ch in

    let session =
      let session = empty_session cipher in
      let common_session_data =
        { session.common_session_data with
          client_random = ch.client_random
        ; own_certificate = chain
        ; own_private_key = Some priv
        ; own_name = host
        ; alpn_protocol
        }
      in
      { session with common_session_data; extended_ms }
    in
    Ok (session, group)
  and server_cert (session : session_data) =
    match session.common_session_data.own_certificate with
    | [] -> []
    | certs ->
      let cs = List.map X509.Certificate.encode_der certs in
      let cert = Certificate (Writer.assemble_certificates cs) in
      Tracing.hs ~tag:"handshake-out" cert;
      [ Writer.assemble_handshake cert ]
  and cert_request config (session : session_data) =
    let open Writer in
    match config.authenticator with
    | None -> [], session
    | Some _ ->
      let cas =
        List.map X509.Distinguished_name.encode_der config.acceptable_cas
      and certs = [ Packet.RSA_SIGN; Packet.ECDSA_SIGN ] in
      let data =
        assemble_certificate_request_1_2 certs config.signature_algorithms cas
      in
      let certreq = CertificateRequest data in
      Tracing.hs ~tag:"handshake-out" certreq;
      let common_session_data =
        { session.common_session_data with client_auth = true }
      in
      [ assemble_handshake certreq ], { session with common_session_data }
  and key_exchange config (session : session_data) group sig_algs =
    let secret, share = Handshake_crypto13.dh_gen_key group in
    let written = Writer.assemble_ec_parameters group share in
    let data =
      String.concat
        ""
        [ session.common_session_data.client_random
        ; session.common_session_data.server_random
        ; written
        ]
    in
    let* priv = private_key session in
    let* sgn =
      signature `TLS_1_2 data sig_algs config.signature_algorithms priv
    in
    let kex = ServerKeyExchange (written ^ sgn) in
    let hs = Writer.assemble_handshake kex in
    Tracing.hs ~tag:"handshake-out" kex;
    Ok (hs, secret)
  in

  let* session, group = process_client_hello ch state.config in
  let sh, session = server_hello state.config ch session reneg in
  let certificates = server_cert session
  and hello_done = Writer.assemble_handshake ServerHelloDone in
  let cert_req, session = cert_request state.config session in
  let* kex, dh = key_exchange state.config session group (sig_algs ch) in
  let out_recs = (sh :: certificates) @ [ kex ] @ cert_req @ [ hello_done ] in
  let log = raw :: out_recs in
  let machina =
    if session.common_session_data.client_auth
    then AwaitClientCertificate (session, dh, log)
    else AwaitClientKeyExchange (session, dh, log)
  in
  Tracing.hs ~tag:"handshake-out" ServerHelloDone;

  Ok
    ( { state with machina = Server machina }
    , [ `Record (Packet.HANDSHAKE, String.concat "" out_recs) ] )

let agreed_version supported (client_hello : client_hello) =
  let* raw_client_versions =
    match
      List.filter_map
        (function `SupportedVersions vs -> Some vs | _ -> None)
        client_hello.extensions
    with
    | [] -> Ok [ client_hello.client_version ]
    | [ vs ] -> Ok vs
    | _ ->
      Error
        (`Fatal (`Handshake (`Message "multiple supported version extensions")))
  in
  let client_versions =
    List.filter_map any_version_to_version raw_client_versions
  in
  match
    List.find_opt (fun v -> List.mem v client_versions) (all_versions supported)
  with
  | Some v -> Ok v
  | None ->
    (match client_versions with
    | [] ->
      Error (`Fatal (`Protocol_version (`None_supported raw_client_versions)))
    | _ :: _ -> Error (`Error (`NoConfiguredVersions client_versions)))

let answer_client_hello state (ch : client_hello) raw =
  let ensure_reneg ciphers their_data =
    let reneg_cs = List.mem `EMPTY_RENEGOTIATION_INFO_SCSV ciphers in
    let err = `Fatal (`Handshake (`Message "invalid renegotiation")) in
    match reneg_cs, their_data with
    | _, Some x -> guard (String.length x = 0) err
    | true, _ -> Ok ()
    | _ -> Error err
  and resume (ch : client_hello) state =
    let epoch_matches (epoch : Core.epoch_data) version ciphers extensions =
      List.mem (epoch.ciphersuite :> Ciphersuite.offered) ciphers
      && version = epoch.protocol_version
      && ((not state.config.use_reneg)
         || (List.mem `ExtendedMasterSecret extensions && epoch.extended_ms))
      &&
      match hostname ch, epoch.own_name with
      | None, None -> true
      | Some x, Some y -> Domain_name.equal x y
      | _ -> false
    in

    match Option.bind ch.sessionid state.config.session_cache with
    | Some epoch
      when epoch_matches
             epoch
             state.protocol_version
             ch.ciphersuites
             ch.extensions ->
      Option.map
        (fun cipher ->
           let session = session_of_epoch cipher epoch in
           let common_session_data =
             { session.common_session_data with
               client_random = ch.client_random
             ; client_auth = epoch.peer_certificate <> None
             }
           in
           { session with common_session_data })
        (Ciphersuite.ciphersuite_to_ciphersuite12 epoch.ciphersuite)
    | _ -> None
  and answer_resumption session state =
    let sh, session = server_hello state.config ch session None in
    (* we really do not want to have any leftover handshake fragments *)
    let* () =
      guard
        (String.length state.hs_fragment = 0)
        (`Fatal (`Handshake `Fragments))
    in
    let client_ctx, server_ctx =
      Handshake_crypto.initialise_crypto_ctx session
    in
    let ccs = change_cipher_spec in
    let log = [ raw; sh ] in
    let server =
      Handshake_crypto.finished
        session.ciphersuite
        session.common_session_data.master_secret
        "server finished"
        log
    in
    let session = { session with tls_unique = server } in
    let fin = Finished server in
    let fin_raw = Writer.assemble_handshake fin in
    Tracing.cs ~tag:"change-cipher-spec-out" (snd ccs);
    Tracing.hs ~tag:"handshake-out" fin;
    let machina =
      AwaitClientChangeCipherSpecResume
        (session, client_ctx, server, log @ [ fin_raw ])
    in
    Ok
      ( { state with machina = Server machina }
      , [ `Record (Packet.HANDSHAKE, sh)
        ; `Record ccs
        ; `Change_enc server_ctx
        ; `Record (Packet.HANDSHAKE, fin_raw)
        ] )
  in

  let process_client_hello config ch version =
    let cciphers = ch.ciphersuites in
    let* () = client_hello_valid version ch in
    let* () =
      guard
        ((not (List.mem `FALLBACK_SCSV cciphers))
        || version = max_protocol_version config.protocol_versions)
        (`Fatal `Inappropriate_fallback)
    in
    let theirs = get_secure_renegotiation ch.extensions in
    ensure_reneg cciphers theirs
  in

  let process protocol_version =
    let* () = process_client_hello state.config ch protocol_version in
    let state = { state with protocol_version } in
    match resume ch state with
    | None -> answer_client_hello_common state None ch raw
    | Some session -> answer_resumption session state
  in

  let* v = agreed_version state.config.protocol_versions ch in
  match v with
  | `TLS_1_3 -> Handshake_server13.answer_client_hello ~hrr:false state ch raw
  | `TLS_1_2 -> process `TLS_1_2

let answer_client_hello_reneg state (ch : client_hello) raw =
  (* ensure reneg allowed and supplied *)
  let ensure_reneg our_data their_data =
    let err = `Fatal (`Handshake (`Message "invalid renegotiation")) in
    match our_data, their_data with
    | (cvd, _), Some x -> guard (String.equal cvd x) err
    | _ -> Error err
  in

  let process_client_hello config oldversion ours ch =
    let* () = client_hello_valid oldversion ch in
    let* version = agreed_version config.protocol_versions ch in
    let* () =
      guard
        (version = oldversion)
        (`Fatal (`Handshake (`Message "invalid renegotiation version")))
    in
    let theirs = get_secure_renegotiation ch.extensions in
    let* () = ensure_reneg ours theirs in
    Ok version
  in

  let config = state.config in
  match config.use_reneg, state.session with
  | true, Some (`TLS session) ->
    let reneg = session.renegotiation in
    let* _version =
      process_client_hello config state.protocol_version reneg ch
    in
    answer_client_hello_common state (Some reneg) ch raw
  | false, _ ->
    let no_reneg =
      Writer.assemble_alert ~level:Packet.WARNING Packet.NO_RENEGOTIATION
    in
    Tracing.debug (fun m -> m "alert-out (warning, no_renegotiation)");
    Ok (state, [ `Record (Packet.ALERT, no_reneg) ])
  | true, _ ->
    Error (`Fatal (`Handshake (`Message "couldn't find an earlier session")))

let handle_change_cipher_spec ss state packet =
  let* () = map_reader_error (Reader.parse_change_cipher_spec packet) in
  match ss with
  | AwaitClientChangeCipherSpec (session, server_ctx, client_ctx, log) ->
    let* () =
      guard
        (String.length state.hs_fragment = 0)
        (`Fatal (`Handshake `Fragments))
    in
    let ccs = change_cipher_spec in
    let machina = AwaitClientFinished (session, log) in
    Tracing.cs ~tag:"change-cipher-spec-in" packet;
    Tracing.cs ~tag:"change-cipher-spec-out" packet;

    Ok
      ( { state with machina = Server machina }
      , [ `Record ccs; `Change_enc server_ctx; `Change_dec client_ctx ] )
  | AwaitClientChangeCipherSpecResume (session, client_ctx, server_verify, log)
    ->
    let* () =
      guard
        (String.length state.hs_fragment = 0)
        (`Fatal (`Handshake `Fragments))
    in
    let machina = AwaitClientFinishedResume (session, server_verify, log) in
    Tracing.cs ~tag:"change-cipher-spec-in" packet;

    Ok ({ state with machina = Server machina }, [ `Change_dec client_ctx ])
  | _ -> Error (`Fatal (`Unexpected (`Message "change cipher spec")))

let handle_handshake ss hs buf =
  let* handshake = map_reader_error (Reader.parse_handshake buf) in
  Tracing.hs ~tag:"handshake-in" handshake;
  match ss, handshake with
  | AwaitClientHello, ClientHello ch -> answer_client_hello hs ch buf
  | AwaitClientCertificate (session, dh_sent, log), Certificate cs ->
    let* cs = map_reader_error (Reader.parse_certificates cs) in
    answer_client_certificate hs session dh_sent cs buf log
  | AwaitClientKeyExchange (session, dh_sent, log), ClientKeyExchange kex ->
    answer_client_key_exchange hs session dh_sent kex buf log
  | ( AwaitClientCertificateVerify (session, sctx, cctx, log)
    , CertificateVerify ver ) ->
    answer_client_certificate_verify hs session sctx cctx ver buf log
  | AwaitClientFinished (session, log), Finished fin ->
    answer_client_finished hs session fin buf log
  | AwaitClientFinishedResume (session, server_verify, log), Finished fin ->
    answer_client_finished_resume hs session server_verify fin buf log
  | Established, ClientHello ch ->
    (* client-initiated renegotiation *)
    answer_client_hello_reneg hs ch buf
  | AwaitClientHelloRenegotiate, ClientHello ch ->
    (* hello-request send, renegotiation *)
    answer_client_hello_reneg hs ch buf
  | _, hs -> Error (`Fatal (`Unexpected (`Handshake hs)))
