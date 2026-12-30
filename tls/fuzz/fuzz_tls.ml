module E = Tls.Engine

let fail fmt = Printf.ksprintf failwith fmt

let chunks_of_size size s =
  let len = String.length s in
  let rec go off acc =
    if off >= len
    then List.rev acc
    else
      let n = Int.min size (len - off) in
      go (off + n) (String.sub s off n :: acc)
  in
  go 0 []

let chunks_fib s =
  let len = String.length s in
  let rec go off a b acc =
    if off >= len
    then List.rev acc
    else
      let n = Int.min a (len - off) in
      go (off + n) b (a + b) (String.sub s off n :: acc)
  in
  go 0 1 2 []

let split_chunks ~mode s =
  if String.length s = 0
  then []
  else
    match mode land 7 with
    | 0 -> [ s ]
    | 1 -> chunks_of_size 1 s
    | 2 -> chunks_of_size 2 s
    | 3 -> chunks_of_size 3 s
    | 4 -> chunks_of_size 5 s
    | 5 -> chunks_of_size 7 s
    | 6 -> chunks_of_size 13 s
    | _ -> chunks_fib s

let record_room = 0x4000 + 261

let reset_rng seed =
  Mirage_crypto_rng.set_default_generator
    (Mirage_crypto_rng.create ~seed (module Mirage_crypto_rng.Fortuna))

let ok_msg where = function
  | Ok x -> x
  | Error (`Msg m) -> fail "%s: %s" where m

let ok_result where = function Ok x -> x | Error _ -> fail "%s failed" where

let rsa_cert_pem =
  "-----BEGIN CERTIFICATE-----\n\
   MIICYzCCAcwCCQDLbE6ES1ih1DANBgkqhkiG9w0BAQUFADB2MQswCQYDVQQGEwJB\n\
   VTETMBEGA1UECAwKU29tZS1TdGF0ZTEhMB8GA1UECgwYSW50ZXJuZXQgV2lkZ2l0\n\
   cyBQdHkgTHRkMRUwEwYDVQQDDAxZT1VSIE5BTUUhISExGDAWBgkqhkiG9w0BCQEW\n\
   CW1lQGJhci5kZTAeFw0xNDAyMTcyMjA4NDVaFw0xNTAyMTcyMjA4NDVaMHYxCzAJ\n\
   BgNVBAYTAkFVMRMwEQYDVQQIDApTb21lLVN0YXRlMSEwHwYDVQQKDBhJbnRlcm5l\n\
   dCBXaWRnaXRzIFB0eSBMdGQxFTATBgNVBAMMDFlPVVIgTkFNRSEhITEYMBYGCSqG\n\
   SIb3DQEJARYJbWVAYmFyLmRlMIGfMA0GCSqGSIb3DQEBAQUAA4GNADCBiQKBgQC2\n\
   QEje5rwhlD2iq162+Ng3AH9BfA/jNJLDqi9VPk1eMUNGicJvK+aOANKIsOOr9v4R\n\
   iEXZSYmFEvGSy+Sf1bCDHwHLLSdNs6Y49b77POgatrVZOTREBE/t1soVT3a/vVJW\n\
   CLtVCjm70u0S5tcfn4S6IapeIYAVAmcaqwSa+GQNoQIDAQABMA0GCSqGSIb3DQEB\n\
   BQUAA4GBAIo4ZppIlp3JRyltRC1/AyCC0tsh5TdM3W7258wdoP3lEe08UlLwpnPc\n\
   aJ/cX8rMG4Xf4it77yrbVrU3MumBEGN5TW4jn4+iZyFbp6TT3OUF55nsXDjNHBbu\n\
   deDVpGuPTI6CZQVhU5qEMF3xmlokG+VV+HCDTglNQc+fdLM0LoNF\n\
   -----END CERTIFICATE-----\n"

let rsa_key_pem =
  "-----BEGIN RSA PRIVATE KEY-----\n\
   MIICXQIBAAKBgQC2QEje5rwhlD2iq162+Ng3AH9BfA/jNJLDqi9VPk1eMUNGicJv\n\
   K+aOANKIsOOr9v4RiEXZSYmFEvGSy+Sf1bCDHwHLLSdNs6Y49b77POgatrVZOTRE\n\
   BE/t1soVT3a/vVJWCLtVCjm70u0S5tcfn4S6IapeIYAVAmcaqwSa+GQNoQIDAQAB\n\
   AoGAd/CShG8g/JBMh9Nz/8KAuKHRHc2BvysIM1C62cSosgaFmdRrazJfBrEv3Nlc\n\
   2/0uc2dVYIxuvm8bIFqi2TWOdX9jWJf6oXwEPXCD0SaDbJTaoh0b+wjyHuaGlttY\n\
   Ztvmf8mK1BOhyl3vNMxh/8Re0dGvGgPZHpn8zanaqfGVz+ECQQDngieUpwzxA0QZ\n\
   GZKRYhHoLEaPiQzBaXphqWcCLLN7oAKxZlUCUckxRRe0tKINf0cB3Kr9gGQjPpm0\n\
   YoqXo8mNAkEAyYgdd+JDi9FH3Cz6ijvPU0hYkriwTii0V09+Ar5DvYQNzNEIEJu8\n\
   Q3Yte/TPRuK8zhnp97Bsy9v/Ji/LSWbtZQJBAJe9y8u3otfmWCBLjrIUIcCYJLe4\n\
   ENBFHp4ctxPJ0Ora+mjkthuLF+BfdSZQr1dBcX1a8giuuvQO+Bgv7r9t75ECQC7F\n\
   omEyaA7JEW5uGe9/Fgz0G2ph5rkdBU3GKy6jzcDsJu/EC6UfH8Bgawn7tSd0c/E5\n\
   Xm2Xyog9lKfeK8XrV2kCQQCTico5lQPjfIwjhvn45ALc/0OrkaK0hQNpXgUNFJFQ\n\
   tuX2WMD5flMyA5PCx5XBU8gEMHYa8Kr5d6uoixnbS0cZ\n\
   -----END RSA PRIVATE KEY-----\n"

let permissive_auth ?ip:_ ~host:_ _ = Ok None
let ecdsa_sig_algs = [ `ECDSA_SECP256R1_SHA256 ]
let rsa_sig_algs = [ `RSA_PSS_RSAENC_SHA256; `RSA_PKCS1_SHA256 ]
let localhost = Domain_name.(host_exn (of_string_exn "localhost"))

type fixtures =
  { server_p256 : E.state
  ; server_rsa : E.state
  ; server_12 : E.state
  ; client_p256 : E.state
  ; client_strict : E.state
  ; client_12 : E.state
  ; server_cfg_p256 : Tls.Config.server
  ; client_cfg_p256 : Tls.Config.client
  ; server_cfg_12 : Tls.Config.server
  ; client_cfg_12 : Tls.Config.client
  ; post_13_gcm : E.state * E.state
  ; post_13_chacha : E.state * E.state
  ; post_12_gcm : E.state * E.state
  ; post_12_chacha : E.state * E.state
  }

let handshake_pair server_cfg client_cfg =
  let server = E.server server_cfg in
  let client, hello = E.client client_cfg in
  let step who st data =
    match E.handle_tls st data with
    | Ok (st, _, `Response resp, _) -> st, resp
    | Error (f, _) ->
      fail "fixture handshake (%s): %s" who (E.string_of_failure f)
  in
  let rec go server client to_server fuel =
    if fuel = 0 then fail "fixture handshake did not finish";
    let server, to_client =
      match to_server with
      | None -> server, None
      | Some m -> step "server" server m
    in
    let client, to_server =
      match to_client with
      | None -> client, None
      | Some m -> step "client" client m
    in
    if E.handshake_in_progress client || E.handshake_in_progress server
    then go server client to_server (fuel - 1)
    else
      match to_server with
      | None -> server, client
      | Some m ->
        let server, _ = step "server-final" server m in
        server, client
  in
  go server client (Some hello) 12

let fixtures =
  lazy
    (reset_rng "ache-fuzz-tls-fixtures-v1";
     let fixed_now = Option.get (Ptime.of_date (2025, 1, 1)) in
     let valid_from = Option.get (Ptime.of_date (2024, 1, 1)) in
     let valid_until = Option.get (Ptime.of_date (2035, 1, 1)) in
     let cn s =
       [ X509.Distinguished_name.(
           Relative_distinguished_name.singleton (CN (Common_name.v s)))
       ]
     in
     let ca_name = cn "ache fuzz CA" in
     let ca_key = X509.Private_key.generate `P256 in
     let ca =
       let extensions =
         X509.Extension.(
           singleton Basic_constraints (true, (true, None))
           |> add Key_usage (true, [ `Key_cert_sign; `CRL_sign ]))
       in
       X509.Signing_request.sign
         (ok_result "ca csr" (X509.Signing_request.create ca_name ca_key))
         ~valid_from
         ~valid_until
         ~extensions
         ca_key
         ca_name
       |> ok_result "ca cert"
     in
     let p256_key = X509.Private_key.generate `P256 in
     let p256_cert =
       let alt_names =
         X509.General_name.(
           singleton DNS [ "localhost" ] |> add IP [ "\127\000\000\001" ])
       in
       let extensions =
         X509.Extension.(
           singleton Basic_constraints (true, (false, None))
           |> add Key_usage (true, [ `Digital_signature ])
           |> add Ext_key_usage (false, [ `Server_auth ])
           |> add Subject_alt_name (false, alt_names))
       in
       X509.Signing_request.sign
         (ok_result
            "srv csr"
            (X509.Signing_request.create (cn "localhost") p256_key))
         ~valid_from
         ~valid_until
         ~extensions
         ca_key
         ca_name
       |> ok_result "srv cert"
     in
     let p256_chain = [ p256_cert ], p256_key in
     let rsa_certs =
       ok_result "rsa cert" (X509.Certificate.decode_pem_multiple rsa_cert_pem)
     in
     let rsa_key =
       ok_result "rsa key" (X509.Private_key.decode_pem rsa_key_pem)
     in
     let rsa_chain = rsa_certs, rsa_key in
     let strict_auth =
       X509.Authenticator.chain_of_trust ~time:(fun () -> Some fixed_now) [ ca ]
     in
     let server_cfg_p256 =
       ok_result
         "server_cfg_p256"
         (Tls.Config.server
            ~certificates:(`Single p256_chain)
            ~alpn_protocols:[ "http/1.1"; "h2" ]
            ())
     in
     let server_cfg_rsa =
       ok_result
         "server_cfg_rsa"
         (Tls.Config.server
            ~certificates:(`Single rsa_chain)
            ~signature_algorithms:rsa_sig_algs
            ())
     in
     let server_cfg_12 =
       ok_result
         "server_cfg_12"
         (Tls.Config.server
            ~version:(`TLS_1_2, `TLS_1_2)
            ~certificates:(`Single p256_chain)
            ())
     in
     let client_cfg_p256 =
       ok_result
         "client_cfg_p256"
         (Tls.Config.client
            ~authenticator:permissive_auth
            ~alpn_protocols:[ "http/1.1"; "h2" ]
            ())
     in
     let client_cfg_strict =
       ok_result
         "client_cfg_strict"
         (Tls.Config.client ~authenticator:strict_auth ())
       |> fun c -> Tls.Config.peer c localhost
     in
     let client_cfg_12 =
       ok_result
         "client_cfg_12"
         (Tls.Config.client
            ~version:(`TLS_1_2, `TLS_1_2)
            ~authenticator:permissive_auth
            ())
     in
     let make_post ~version ~ciphers ~cert ~sig_algs =
       let scfg =
         ok_msg
           "post server cfg"
           (Tls.Config.server
              ~version:(version, version)
              ~ciphers
              ?signature_algorithms:sig_algs
              ~certificates:(`Single cert)
              ())
       in
       let ccfg =
         ok_msg
           "post client cfg"
           (Tls.Config.client
              ~version:(version, version)
              ~ciphers
              ?signature_algorithms:sig_algs
              ~authenticator:permissive_auth
              ())
       in
       handshake_pair scfg ccfg
     in
     let post_13_gcm =
       make_post
         ~version:`TLS_1_3
         ~ciphers:[ `AES_128_GCM_SHA256 ]
         ~cert:rsa_chain
         ~sig_algs:(Some rsa_sig_algs)
     in
     let post_13_chacha =
       make_post
         ~version:`TLS_1_3
         ~ciphers:[ `CHACHA20_POLY1305_SHA256 ]
         ~cert:rsa_chain
         ~sig_algs:(Some rsa_sig_algs)
     in
     let post_12_gcm =
       make_post
         ~version:`TLS_1_2
         ~ciphers:[ `ECDHE_ECDSA_WITH_AES_128_GCM_SHA256 ]
         ~cert:p256_chain
         ~sig_algs:(Some ecdsa_sig_algs)
     in
     let post_12_chacha =
       make_post
         ~version:`TLS_1_2
         ~ciphers:[ `ECDHE_RSA_WITH_CHACHA20_POLY1305_SHA256 ]
         ~cert:rsa_chain
         ~sig_algs:(Some rsa_sig_algs)
     in
     { server_p256 = E.server server_cfg_p256
     ; server_rsa = E.server server_cfg_rsa
     ; server_12 = E.server server_cfg_12
     ; client_p256 = fst (E.client client_cfg_p256)
     ; client_strict = fst (E.client client_cfg_strict)
     ; client_12 = fst (E.client client_cfg_12)
     ; server_cfg_p256
     ; client_cfg_p256
     ; server_cfg_12
     ; client_cfg_12
     ; post_13_gcm
     ; post_13_chacha
     ; post_12_gcm
     ; post_12_chacha
     })

let frame_record ty payload =
  let len = String.length payload in
  let b = Bytes.create (5 + len) in
  Bytes.set_uint8 b 0 ty;
  Bytes.set_uint16_be b 1 0x0303;
  Bytes.set_uint16_be b 3 len;
  Bytes.blit_string payload 0 b 5 len;
  Bytes.unsafe_to_string b

let slice_records wire =
  let total = String.length wire in
  let rec go off acc =
    if off + 5 > total
    then List.rev acc
    else
      let plen = String.get_uint16_be wire (off + 3) in
      let rlen = 5 + plen in
      if off + rlen > total
      then List.rev acc
      else go (off + rlen) ((off, rlen) :: acc)
  in
  go 0 []

let check_failure failure =
  ignore (E.string_of_failure failure : string);
  ignore (E.alert_of_failure failure)

let drive_handle_tls init_state chunks =
  let rec go st = function
    | [] -> ()
    | chunk :: rest ->
      (match E.handle_tls st chunk with
      | Ok (st', eof, `Response _, `Data _) ->
        ignore (E.handshake_in_progress st' : bool);
        ignore (E.epoch st');
        if Option.is_some eof then () else go st' rest
      | Error (failure, `Response _) -> check_failure failure)
  in
  go init_state chunks

let drive_handle_record init_state wire =
  let recs = slice_records wire in
  let rec go st = function
    | [] -> ()
    | (off, len) :: rest ->
      let plain_len = Int.max 0x4800 (len - 5) in
      let plain = Bytes.make plain_len 'Z' in
      (match E.handle_record st wire ~off ~len plain with
      | Ok (st', eof, `Response _, `Data n) ->
        if n < 0 || n > plain_len
        then fail "handle_record returned out-of-range Data %d" n;
        if Option.is_some eof then () else go st' rest
      | Error (failure, `Response _) -> check_failure failure)
  in
  go init_state recs

let iovec_of_string s =
  { Ache.Iovec.buffer = Ache.Bigstring.of_string ~off:0 ~len:(String.length s) s
  ; off = 0
  ; len = String.length s
  }

let drain_session_reads ~close_delimited ~read_chunk session =
  let buf = Ache.Bigstring.create read_chunk in
  let rec go steps =
    if steps > 10_000 then fail "Tls_session read loop did not finish";
    match Tls_session.status session ~close_delimited with
    | `Data ->
      if not (Tls_session.buffered session)
      then fail "Tls_session: status=`Data but buffered=false";
      let n = Tls_session.read session buf ~off:0 ~len:read_chunk in
      if n <= 0 || n > read_chunk
      then fail "Tls_session.read returned %d for len %d" n read_chunk;
      go (steps + 1)
    | `Eof | `Truncated | `Need_input ->
      if Tls_session.buffered session
      then fail "Tls_session: buffered=true when status<>`Data";
      if Tls_session.has_response_byte session
      then fail "Tls_session: has_response_byte=true when empty"
  in
  go 0

let assert_session_failed session expected_failure =
  if not (Tls_session.ended session)
  then fail "Tls_session: ended=false after failure";
  (match Tls_session.send session [ iovec_of_string "after-fail" ] with
  | `Closed -> ()
  | `Not_ready | `Records _ ->
    fail "Tls_session: send did not return `Closed after failure");
  let out = Ache.Bigstring.create record_room in
  (match
     Tls_session.send_into
       session
       [ iovec_of_string "after-fail" ]
       out
       ~off:0
       ~len:record_room
   with
  | `Closed -> ()
  | `Not_ready | `Records _ ->
    fail "Tls_session: send_into did not return `Closed after failure");
  (match Tls_session.close_notify session with
  | None -> ()
  | Some _ -> fail "Tls_session: close_notify emitted record after failure");
  (match Tls_session.feed session "trailing" with
  | Error (f, "") ->
    if f <> expected_failure
    then fail "Tls_session: feed after failure changed failure value"
  | Error (_, resp) ->
    fail
      "Tls_session: feed after failure emitted %d-byte alert"
      (String.length resp)
  | Ok _ -> fail "Tls_session: feed succeeded after failure");
  if not (Tls_session.buffered session)
  then
    let dummy = "\x17\x03\x03\x00\x01x" in
    match Tls_session.feed_record session dummy ~off:0 ~len:6 with
    | Error (f, "") ->
      if f <> expected_failure
      then fail "Tls_session: feed_record after failure changed failure value"
    | Error (_, resp) ->
      fail
        "Tls_session: feed_record after failure emitted %d-byte alert"
        (String.length resp)
    | Ok _ -> fail "Tls_session: feed_record succeeded after failure"

let drive_session_feed
      init_state
      ~close_delimited
      ~call_close_notify
      ~call_tcp_eof
      ~call_send
      chunks
  =
  let session = Tls_session.create init_state in
  let out = Ache.Bigstring.create record_room in
  let failed = ref false in
  List.iter
    (fun chunk ->
       if not !failed
       then
         match Tls_session.feed session chunk with
         | Ok _ ->
           ignore (Tls_session.waiting session : bool);
           drain_session_reads ~close_delimited ~read_chunk:17 session;
           if call_send
           then (
             ignore (Tls_session.send session [ iovec_of_string "ping" ]);
             ignore
               (Tls_session.send_into
                  session
                  [ iovec_of_string "pong" ]
                  out
                  ~off:0
                  ~len:record_room))
         | Error (failure, _alert) ->
           failed := true;
           check_failure failure;
           drain_session_reads ~close_delimited ~read_chunk:17 session;
           assert_session_failed session failure)
    chunks;
  if not !failed
  then (
    if call_close_notify
    then (
      ignore (Tls_session.close_notify session : string option);
      match Tls_session.close_notify session with
      | None -> ()
      | Some _ -> fail "Tls_session: second close_notify emitted a record");
    if call_tcp_eof
    then (
      Tls_session.set_tcp_eof session;
      if not (Tls_session.ended session)
      then fail "Tls_session: ended=false after set_tcp_eof";
      ignore (Tls_session.status session ~close_delimited));
    Tls_session.abort session;
    if not (Tls_session.ended session)
    then fail "Tls_session: ended=false after abort";
    match Tls_session.send session [ iovec_of_string "x" ] with
    | `Closed -> ()
    | _ -> fail "Tls_session: send did not return `Closed after abort")

let drive_session_feed_record
      init_state
      ~close_delimited
      ~call_close_notify
      ~call_tcp_eof
      ~call_send
      wire
  =
  let session = Tls_session.create init_state in
  let out = Ache.Bigstring.create record_room in
  let recs = slice_records wire in
  let failed = ref false in
  List.iter
    (fun (off, len) ->
       if not !failed
       then (
         drain_session_reads ~close_delimited ~read_chunk:13 session;
         match Tls_session.feed_record session wire ~off ~len with
         | Ok _ ->
           ignore (Tls_session.waiting session : bool);
           drain_session_reads ~close_delimited ~read_chunk:13 session;
           if call_send
           then
             ignore
               (Tls_session.send_into
                  session
                  [ iovec_of_string "hello" ]
                  out
                  ~off:0
                  ~len:record_room)
         | Error (failure, _alert) ->
           failed := true;
           check_failure failure;
           assert_session_failed session failure))
    recs;
  if not !failed
  then (
    if call_close_notify then ignore (Tls_session.close_notify session);
    if call_tcp_eof then Tls_session.set_tcp_eof session;
    ignore (Tls_session.status session ~close_delimited))

let drive_post_handshake fx ~sel ~split_mode payload =
  let server, client =
    match sel with
    | 0 -> fx.post_13_gcm
    | 1 -> fx.post_13_chacha
    | 2 -> fx.post_12_gcm
    | _ -> fx.post_12_chacha
  in
  let to_server = split_mode land 1 = 0 in
  let receiver, sender = if to_server then server, client else client, server in
  if sel <= 1 && String.length payload > 0
  then (
    let inner =
      if String.length payload > 0x4000
      then String.sub payload 0 0x4000
      else payload
    in
    let sealed = frame_record 23 (E.seal_inner_13 sender inner) in
    drive_handle_record receiver sealed;
    drive_handle_tls receiver (split_chunks ~mode:split_mode sealed));
  drive_handle_tls receiver (split_chunks ~mode:split_mode payload);
  drive_handle_record receiver payload;
  let data_len = Int.min (String.length payload) 0x4000 in
  (if data_len > 0
   then
     let out = Bytes.create record_room in
     match
       E.send_application_data_into sender payload ~off:0 ~len:data_len out 0
     with
     | None -> fail "post-handshake send_application_data_into returned None"
     | Some (_sender', n) ->
       let wire = Bytes.sub_string out 0 n in
       let plain = Bytes.create 0x4800 in
       let rec recv st = function
         | [] -> ()
         | (off, len) :: rest ->
           (match E.handle_record st wire ~off ~len plain with
           | Ok (st', _, _, `Data k) ->
             if k < 0 || k > 0x4800
             then fail "roundtrip handle_record bad Data len %d" k;
             recv st' rest
           | Error (f, _) ->
             fail "roundtrip handle_record failed: %s" (E.string_of_failure f))
       in
       recv receiver (slice_records wire));
  (if sel <= 1
   then
     match E.key_update ~request:true sender with
     | Ok (_, wire) -> drive_handle_record receiver wire
     | Error f -> check_failure f);
  let _, cn = E.send_close_notify sender in
  drive_handle_record receiver cn

let tamper_bytes payload msg =
  let mlen = String.length msg in
  let plen = String.length payload in
  if mlen = 0 || plen = 0
  then msg
  else
    let op = Char.code payload.[0] land 3 in
    let pos = Char.code payload.[0] lsr 2 in
    let idx = pos mod mlen in
    match op with
    | 0 ->
      let b = Bytes.of_string msg in
      let xor_byte = if plen > 1 then Char.code payload.[1] else 0xff in
      Bytes.set_uint8 b idx (Bytes.get_uint8 b idx lxor xor_byte);
      Bytes.unsafe_to_string b
    | 1 -> String.sub msg 0 idx
    | 2 ->
      let extra = String.sub payload 0 (Int.min plen 32) in
      String.sub msg 0 idx ^ extra ^ String.sub msg idx (mlen - idx)
    | _ -> msg

let drive_tampered_handshake fx ~use_12 payload =
  let server_cfg, client_cfg =
    if use_12
    then fx.server_cfg_12, fx.client_cfg_12
    else fx.server_cfg_p256, fx.client_cfg_p256
  in
  let server = E.server server_cfg in
  let client, hello = E.client client_cfg in
  let rec go server client to_server off fuel =
    if fuel = 0
    then ()
    else
      let slice =
        if off < String.length payload
        then String.sub payload off (String.length payload - off)
        else ""
      in
      let server_res =
        match to_server with
        | None -> Some (server, None)
        | Some msg ->
          let msg = tamper_bytes slice msg in
          (match E.handle_tls server msg with
          | Ok (s', eof, `Response resp, _) ->
            if Option.is_some eof then None else Some (s', resp)
          | Error (f, _) ->
            check_failure f;
            None)
      in
      match server_res with
      | None -> ()
      | Some (server, to_client) ->
        let off = off + 2 in
        let slice =
          if off < String.length payload
          then String.sub payload off (String.length payload - off)
          else ""
        in
        let client_res =
          match to_client with
          | None -> Some (client, None)
          | Some msg ->
            let msg = tamper_bytes slice msg in
            (match E.handle_tls client msg with
            | Ok (c', eof, `Response resp, _) ->
              if Option.is_some eof then None else Some (c', resp)
            | Error (f, _) ->
              check_failure f;
              None)
        in
        (match client_res with
        | None -> ()
        | Some (client, to_server) ->
          if E.handshake_in_progress client || E.handshake_in_progress server
          then go server client to_server (off + 2) (fuel - 1))
  in
  go server client (Some hello) 0 12

let pick_server_state fx sel =
  match sel land 3 with
  | 0 -> fx.server_p256
  | 1 -> fx.server_rsa
  | 2 -> fx.server_12
  | _ -> fst fx.post_13_gcm

let pick_client_state fx sel =
  match sel land 3 with
  | 0 -> fx.client_p256
  | 1 -> fx.client_strict
  | 2 -> fx.client_12
  | _ -> snd fx.post_13_gcm

let warmup () = ignore (Lazy.force fixtures : fixtures)

let run input =
  let len = String.length input in
  if len < 2
  then ()
  else
    let fx = Lazy.force fixtures in
    reset_rng "ache-fuzz-tls-run-v1";
    let b0 = Char.code input.[0] in
    let b1 = Char.code input.[1] in
    let payload = String.sub input 2 (len - 2) in
    let split_mode = b1 land 7 in
    let close_delimited = b1 land 8 <> 0 in
    let call_close_notify = b1 land 16 <> 0 in
    let call_tcp_eof = b1 land 32 <> 0 in
    let call_send = b1 land 64 <> 0 in
    let sel = (b0 lsr 3) land 3 in
    let chunks = split_chunks ~mode:split_mode payload in
    match b0 land 7 with
    | 0 -> drive_handle_tls (pick_server_state fx sel) chunks
    | 1 -> drive_handle_tls (pick_client_state fx sel) chunks
    | 2 -> drive_handle_record (pick_server_state fx sel) payload
    | 3 -> drive_handle_record (pick_client_state fx sel) payload
    | 4 -> drive_post_handshake fx ~sel ~split_mode payload
    | 5 ->
      let st =
        if (b0 lsr 5) land 1 = 0
        then pick_server_state fx sel
        else pick_client_state fx sel
      in
      drive_session_feed
        st
        ~close_delimited
        ~call_close_notify
        ~call_tcp_eof
        ~call_send
        chunks
    | 6 ->
      let st =
        if (b0 lsr 5) land 1 = 0
        then pick_server_state fx sel
        else pick_client_state fx sel
      in
      drive_session_feed_record
        st
        ~close_delimited
        ~call_close_notify
        ~call_tcp_eof
        ~call_send
        payload
    | _ -> drive_tampered_handshake fx ~use_12:(sel land 1 = 1) payload
