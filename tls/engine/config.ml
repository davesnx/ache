open Core

let src = Logs.Src.create "tls.config" ~doc:"TLS config"

module Log = (val Logs.src_log src : Logs.LOG)

type certchain = X509.Certificate.t list * X509.Private_key.t

type own_cert =
  [ `None
  | `Single of certchain
  | `Multiple of certchain list
  | `Multiple_default of certchain * certchain list
  ]

let pp_cert ppf cs =
  let from, until = X509.Certificate.validity cs in
  Fmt.pf
    ppf
    "subject %a@ issuer %a@ valid from %a until %a"
    X509.Distinguished_name.pp
    (X509.Certificate.subject cs)
    X509.Distinguished_name.pp
    (X509.Certificate.issuer cs)
    (Ptime.pp_human ~tz_offset_s:0 ())
    from
    (Ptime.pp_human ~tz_offset_s:0 ())
    until

let pp_certchain ppf (chain, _) = Fmt.(list ~sep:(any "@.") pp_cert) ppf chain

let pp_own_cert ppf = function
  | `None -> Fmt.string ppf "NONE"
  | `Single chain -> pp_certchain ppf chain
  | `Multiple cs ->
    Fmt.pf ppf "multiple: %a" Fmt.(list ~sep:(any "@.@.") pp_certchain) cs
  | `Multiple_default (c, cs) ->
    Fmt.pf
      ppf
      "multiple default:@.%a@.others:@.%a"
      pp_certchain
      c
      Fmt.(list ~sep:(any "@.@.") pp_certchain)
      cs

type session_cache = SessionID.t -> epoch_data option

type ticket_cache =
  { lookup : string -> (psk13 * epoch_data) option
  ; ticket_granted : psk13 -> epoch_data -> unit
  ; lifetime : int32
  ; timestamp : unit -> Ptime.t
  }

type config =
  { ciphers : Ciphersuite.ciphersuite list
  ; protocol_versions : tls_version * tls_version
  ; signature_algorithms : signature_algorithm list
  ; use_reneg : bool
  ; authenticator : X509.Authenticator.t option
  ; peer_name : [ `host ] Domain_name.t option
  ; own_certificates : own_cert
  ; acceptable_cas : X509.Distinguished_name.t list
  ; session_cache : session_cache
  ; ticket_cache : ticket_cache option
  ; cached_session : epoch_data option
  ; cached_ticket : (psk13 * epoch_data) option
  ; alpn_protocols : string list
  ; groups : group list
  ; zero_rtt : int32
  ; ip : Ipaddr.t option
  }

let pp_config ppf cfg =
  Fmt.pf
    ppf
    "ciphers: %a@. minimal protocol version: %a@. maximum protocol version: \
     %a@. signature algorithms: %a@. renegotiation enabled %B@. peer name: \
     %a@. own certificate: %a@. acceptable CAs: %a@. alpn protocols: %a@. \
     groups: %a@. IP: %a@."
    Fmt.(list ~sep:(any ", ") Ciphersuite.pp_ciphersuite)
    cfg.ciphers
    pp_tls_version
    (fst cfg.protocol_versions)
    pp_tls_version
    (snd cfg.protocol_versions)
    Fmt.(list ~sep:(any ", ") pp_signature_algorithm)
    cfg.signature_algorithms
    cfg.use_reneg
    Fmt.(option ~none:(any "none provided") Domain_name.pp)
    cfg.peer_name
    pp_own_cert
    cfg.own_certificates
    Fmt.(list ~sep:(any ", ") X509.Distinguished_name.pp)
    cfg.acceptable_cas
    Fmt.(list ~sep:(any ", ") string)
    cfg.alpn_protocols
    Fmt.(list ~sep:(any ", ") pp_group)
    cfg.groups
    Fmt.(option ~none:(any "none provided") Ipaddr.pp)
    cfg.ip

let ciphers13 cfg =
  List.filter_map Ciphersuite.ciphersuite_to_ciphersuite13 cfg.ciphers

(* The portable AES uses lookup tables, which leak timing; ChaCha20-Poly1305
   does not. *)
let default_ciphers =
  if List.mem `AES Tls_crypto.accelerated
  then Ciphersuite.all
  else
    let chacha, aes =
      List.partition
        (fun c ->
           match (Ciphersuite.suite c).aead with
           | CHACHA20_POLY1305 -> true
           | AES_128_GCM | AES_256_GCM -> false)
        Ciphersuite.all
    in
    chacha @ aes

let min_rsa_key_size = 1024

let default_config =
  { ciphers = default_ciphers
  ; protocol_versions = `TLS_1_2, `TLS_1_3
  ; signature_algorithms = Core.signature_algorithms
  ; use_reneg = false
  ; authenticator = None
  ; peer_name = None
  ; own_certificates = `None
  ; acceptable_cas = []
  ; session_cache = (fun _ -> None)
  ; cached_session = None
  ; cached_ticket = None
  ; alpn_protocols = []
  ; groups = supported_groups
  ; ticket_cache = None
  ; zero_rtt = 0l
  ; ip = None
  }

(* There are inter-configuration option constraints that are checked and
   adjusted here. The overall approach is if the client explicitly provided
   values, these are taken as granted (a conflict will result in an error). If
   the defaults are used, they are adjusted depending on the others.

   The options in question are: - ciphers, which in 1.2 include the key type of
   the certificate (RSA, EC) - signature_algorithms, which specify the key type
   and algorithm used for signatures (RSA-PKCS, RSA-PSS, ECDSA/EdDSA) -
   certificate chains, which influence ciphers (in 1.2) and signature_algorithms

   Using everywhere the default (but a custom certificate / or multiple) result
   in a working configuration (where, depending on the certificate key type,
   some signature_algorithms and ciphersuites are removed). The provided server
   certificate may remove ciphers & signature_algorithms, but will only result
   in failure if these will then be empty.

   An invalid configuration is for example: only EC signature algorithms, but
   only ciphers where the key type is RSA.

   At session initiation time, the server implementation selects cipher,
   certificate, signature_algorithm, and group depending on its configuration
   and client request. *)

let ciphers_with_sig_alg ?ciphers signature_algorithms =
  let signs key_type =
    List.exists (fun sa -> sigalg_key_type sa = key_type) signature_algorithms
  in
  match ciphers with
  | None ->
    if signature_algorithms = []
    then Error (`Msg "empty signature algorithms provided")
    else
      Ok
        (List.filter
           (fun c -> List.exists signs (Ciphersuite.suite c).key_types)
           default_ciphers)
  | Some ciphers ->
    let check key_type name =
      let allows = Ciphersuite.allows_key_type key_type in
      if signs key_type && not (List.exists allows ciphers)
      then
        Error
          (`Msg
              (Printf.sprintf
                 "%s signature algorithm, but no ciphersuites with %s keys"
                 name
                 name))
      else if
        (not (signs key_type))
        && List.exists
             (fun c -> (Ciphersuite.suite c).key_types = [ key_type ])
             ciphers
      then
        Error
          (`Msg
              (Printf.sprintf
                 "%s ciphersuite, but no %s signature algorithm"
                 name
                 name))
      else Ok ()
    in
    let* () = check `RSA "RSA" in
    let* () = check `EC "EC" in
    Ok ciphers

let validate_common config =
  let v_min, v_max = config.protocol_versions in
  if compare_tls_version v_max v_min < 0
  then Error (`Msg "bad version range")
  else
    let* ciphers, signature_algorithms =
      match v_min, v_max with
      | _, `TLS_1_2 ->
        if config.signature_algorithms = []
        then
          Error (`Msg "TLS 1.2 configured but no signature algorithms provided")
        else begin
          Log.warn (fun m ->
            m
              "TLS 1.2 as maximum version configured, removing 1.3 cipher \
               suites");
          Ok
            ( List.filter
                (fun c -> Ciphersuite.ciphersuite_to_ciphersuite12 c <> None)
                config.ciphers
            , config.signature_algorithms )
        end
      | `TLS_1_3, `TLS_1_3 ->
        let sa = List.filter tls13_sigalg config.signature_algorithms in
        if sa = []
        then
          Error
            (`Msg "TLS 1.3 configured but no 1.3 signature algorithms provided")
        else begin
          Log.warn (fun m ->
            m
              "only TLS 1.3 configured, removing pre-1.3 cipher suites and \
               signature algorithms");
          Ok
            ( List.filter
                (fun c -> Ciphersuite.ciphersuite_to_ciphersuite13 c <> None)
                config.ciphers
            , sa )
        end
      | `TLS_1_2, `TLS_1_3 -> Ok (config.ciphers, config.signature_algorithms)
    in
    if not (Utils.List_set.is_proper_set ciphers)
    then Error (`Msg "set of ciphers is not a proper set")
    else if List.length ciphers = 0
    then Error (`Msg "set of ciphers is empty")
    else if config.groups = []
    then Error (`Msg "set of groups is empty")
    else if not (Utils.List_set.is_proper_set config.groups)
    then Error (`Msg "set of groups is not a proper set")
    else if not (Utils.List_set.is_proper_set signature_algorithms)
    then Error (`Msg "set of signature algorithms is not a proper set")
    else if
      List.exists
        (fun proto ->
           let len = String.length proto in
           len = 0 || len > 255)
        config.alpn_protocols
    then Error (`Msg "invalid alpn protocol")
    else if List.length config.alpn_protocols > 0xffff
    then Error (`Msg "alpn protocols list too large")
    else Ok { config with ciphers; signature_algorithms }

let validate_certificate_chain = function
  | s :: chain, priv ->
    let pub = X509.Private_key.public priv in
    let* () =
      match pub with
      | `RSA pub when Mirage_crypto_pk.Rsa.pub_bits pub < min_rsa_key_size ->
        Error (`Msg "RSA key too short!")
      | _ -> Ok ()
    in
    let* () =
      let eq_pub a b =
        String.equal
          (X509.Public_key.fingerprint a)
          (X509.Public_key.fingerprint b)
      in
      if not (eq_pub pub (X509.Certificate.public_key s))
      then Error (`Msg "public / private key combination")
      else Ok ()
    in
    (match Utils.init_and_last chain with
    | Some (ch, trust) ->
      (* TODO: verify that certificates are x509 v3 if TLS_1_2 *)
      (match
         X509.Validation.verify_chain_of_trust
           ~time:(fun () -> None)
           ~host:None
           ~anchors:[ trust ]
           (s :: ch)
       with
      | Ok _ -> Ok ()
      | Error x ->
        let s = Fmt.to_to_string X509.Validation.pp_validation_error x in
        Error (`Msg ("certificate chain does not validate: " ^ s)))
    | None -> Ok ())
  | _ -> Error (`Msg "certificate chain")

let validate_client config =
  let* () =
    match config.cached_ticket with
    | Some (_, epoch)
      when Option.is_none
             (Ciphersuite.ciphersuite_to_ciphersuite13 epoch.ciphersuite) ->
      Error (`Msg "cached ticket is not from a TLS 1.3 session")
    | _ -> Ok ()
  in
  match config.own_certificates with
  | `None -> Ok ()
  | `Single c -> validate_certificate_chain c
  | _ ->
    Error (`Msg "multiple client certificates not supported in client config")

let non_overlapping cs =
  let namessets =
    List.filter_map (function s :: _, _ -> Some s | _ -> None) cs
    |> List.map X509.Certificate.hostnames
  in
  let rec check = function
    | [] -> Ok ()
    | s :: ss ->
      if
        not
          (List.for_all
             (fun ss' -> X509.Host.Set.is_empty (X509.Host.Set.inter s ss'))
             ss)
      then Error (`Msg "overlapping names in certificates")
      else check ss
  in
  check namessets

module PK = Map.Make (struct
    type t =
      [ `RSA
      | `ED25519
      | `P256
      | `P384
      | `P521
      ]

    let compare a b = compare a b
  end)

let validate_server config =
  let* certificate_chains =
    match config.own_certificates with
    | `Single c -> Ok [ c ]
    | `Multiple cs -> Ok cs
    | `Multiple_default (c, cs) -> Ok (c :: cs)
    | `None -> Error (`Msg "no server certificate provided")
  in
  let* server_certs =
    List.fold_left
      (fun acc cc ->
         let* acc = acc in
         match cc with
         | s :: _, _ -> Ok (s :: acc)
         | _ -> Error (`Msg "empty certificate chain"))
      (Ok [])
      certificate_chains
  in
  let* () =
    if
      not
        (List.exists
           (supports_key_usage ~not_present:true `Digital_signature)
           server_certs)
    then Error (`Msg "certificate usage does not match")
    else Ok ()
  in
  let* () =
    List.fold_left
      (fun acc cc ->
         let* () = acc in
         validate_certificate_chain cc)
      (Ok ())
      certificate_chains
  in
  let key_types = List.map certificate_key_type server_certs in
  let ciphers =
    List.filter
      (fun c ->
         List.exists (fun kt -> Ciphersuite.allows_key_type kt c) key_types)
      config.ciphers
  in
  let* () =
    match config.own_certificates with
    | `Multiple cs | `Multiple_default (_, cs) ->
      let add k v acc =
        match PK.find_opt k acc with
        | None -> PK.add k [ v ] acc
        | Some r -> PK.add k (v :: r) acc
      in
      let pk =
        List.fold_left
          (fun acc cs ->
             match snd cs with
             | `RSA _ -> add `RSA cs acc
             | `ED25519 _ -> add `ED25519 cs acc
             | `P256 _ -> add `P256 cs acc
             | `P384 _ -> add `P384 cs acc
             | `P521 _ -> add `P521 cs acc)
          PK.empty
          cs
      in
      PK.fold
        (fun _ chains acc ->
           let* () = acc in
           non_overlapping chains)
        pk
        (Ok ())
    | _ -> Ok ()
  in
  Ok { config with ciphers }

let validate_keys_sig_algs config =
  let* certificate_chains =
    match config.own_certificates with
    | `Single c -> Ok [ c ]
    | `Multiple cs -> Ok cs
    | `Multiple_default (c, cs) -> Ok (c :: cs)
    | `None -> Error (`Msg "no server certificate provided")
  in
  if
    List.for_all
      (fun (_, key) ->
         List.exists
           (sigalg_matches_key (X509.Private_key.key_type key))
           config.signature_algorithms)
      certificate_chains
  then Ok ()
  else
    Error
      (`Msg "certificate provided which does not allow any signature algorithm")

type client = config
type server = config

let of_server conf = conf
and of_client conf = conf

let peer conf name = { conf with peer_name = Some name }
let ip conf ip = { conf with ip = Some ip }
let with_authenticator conf auth = { conf with authenticator = Some auth }
let with_own_certificates conf own_certificates = { conf with own_certificates }
let with_acceptable_cas conf acceptable_cas = { conf with acceptable_cas }
let ( <?> ) ma b = match ma with None -> b | Some a -> a

let client
      ~authenticator
      ?peer_name
      ?ciphers
      ?version
      ?signature_algorithms
      ?reneg
      ?certificates
      ?cached_session
      ?cached_ticket
      ?ticket_cache
      ?alpn_protocols
      ?groups
      ?ip
      ()
  =
  let signature_algorithms =
    signature_algorithms <?> default_config.signature_algorithms
  in
  let* ciphers = ciphers_with_sig_alg ?ciphers signature_algorithms in
  let config =
    { default_config with
      authenticator = Some authenticator
    ; ciphers
    ; protocol_versions = version <?> default_config.protocol_versions
    ; signature_algorithms
    ; use_reneg = reneg <?> default_config.use_reneg
    ; own_certificates = certificates <?> default_config.own_certificates
    ; peer_name
    ; cached_session
    ; alpn_protocols = alpn_protocols <?> default_config.alpn_protocols
    ; ticket_cache
    ; cached_ticket
    ; groups = groups <?> default_config.groups
    ; ip
    }
  in
  let* config = validate_common config in
  let* () = validate_client config in
  Log.debug (fun m -> m "client with %a" pp_config config);
  Ok config

let server
      ?ciphers
      ?version
      ?signature_algorithms
      ?reneg
      ?certificates
      ?acceptable_cas
      ?authenticator
      ?session_cache
      ?ticket_cache
      ?alpn_protocols
      ?groups
      ?zero_rtt
      ?ip
      ()
  =
  let signature_algorithms =
    signature_algorithms <?> default_config.signature_algorithms
  in
  let* ciphers = ciphers_with_sig_alg ?ciphers signature_algorithms in
  let config =
    { default_config with
      ciphers
    ; protocol_versions = version <?> default_config.protocol_versions
    ; signature_algorithms
    ; use_reneg = reneg <?> default_config.use_reneg
    ; own_certificates = certificates <?> default_config.own_certificates
    ; acceptable_cas = acceptable_cas <?> default_config.acceptable_cas
    ; authenticator
    ; session_cache = session_cache <?> default_config.session_cache
    ; alpn_protocols = alpn_protocols <?> default_config.alpn_protocols
    ; ticket_cache
    ; groups = groups <?> default_config.groups
    ; zero_rtt = zero_rtt <?> default_config.zero_rtt
    ; ip
    }
  in
  let* config = validate_server config in
  let* config = validate_common config in
  let* () = validate_keys_sig_algs config in
  Log.debug (fun m -> m "server with %a" pp_config config);
  Ok config
