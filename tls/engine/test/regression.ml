let u24 n = String.init 3 (fun i -> Char.chr ((n lsr ((2 - i) * 8)) land 0xff))

let client_hello_record extensions =
  let ch_payload =
    "\x03\x03"
    ^ String.make 32 '\x00'
    ^ "\x00"
    ^ "\x00\x02\x13\x01"
    ^ "\x01\x00"
    ^ "\x00\x0e"
    ^ String.concat "" extensions
  in
  let hs = "\x01" ^ u24 (String.length ch_payload) ^ ch_payload in
  "\x16\x03\x01"
  ^ String.init 2 (fun i ->
    Char.chr ((String.length hs lsr ((1 - i) * 8)) land 0xff))
  ^ hs

let duplicate_supported_versions =
  let ext = "\x00\x2b\x00\x03\x02\x03\x04" in
  client_hello_record [ ext; ext ]

let handshake_record declared_length =
  let hs = "\x01" ^ u24 declared_length ^ String.make 16380 '\x00' in
  "\x16\x03\x01"
  ^ String.init 2 (fun i ->
    Char.chr ((String.length hs lsr ((1 - i) * 8)) land 0xff))
  ^ hs

let record_of_handshake_fragment fragment =
  "\x16\x03\x03"
  ^ String.init 2 (fun i ->
    Char.chr ((String.length fragment lsr ((1 - i) * 8)) land 0xff))
  ^ fragment

let one_byte_records hs =
  String.concat
    ""
    (List.init (String.length hs) (fun i ->
       record_of_handshake_fragment (String.sub hs i 1)))

let rec handshake_bytes records =
  if String.length records = 0
  then ""
  else
    let len = String.get_uint16_be records 3 in
    String.sub records 5 len
    ^ handshake_bytes
        (String.sub records (5 + len) (String.length records - 5 - len))

let string_of_file file =
  let ic = open_in_bin file in
  Fun.protect
    ~finally:(fun () -> close_in_noerr ic)
    (fun () -> really_input_string ic (in_channel_length ic))

let load_server_certificate () =
  let cert = string_of_file "server.pem"
  and key = string_of_file "server.key" in
  match
    X509.Certificate.decode_pem_multiple cert, X509.Private_key.decode_pem key
  with
  | Ok certs, Ok key -> `Single (certs, key)
  | Error (`Msg m), _ -> invalid_arg ("can't parse certificate " ^ m)
  | _, Error (`Msg m) -> invalid_arg ("can't parse private key " ^ m)

let tests =
  [ Alcotest.test_case
      "client hello with duplicate supported_versions extensions fails, does \
       not raise"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         match Tls.Engine.handle_tls st duplicate_supported_versions with
         | Error (`Fatal (`Handshake (`Message _)), _) -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | Ok _ ->
           Alcotest.fail
             "accepted ClientHello with duplicate supported_versions extensions"
         | exception exn ->
           Alcotest.fail
             ("exception escaped handle_tls: " ^ Printexc.to_string exn))
  ; Alcotest.test_case
      "client hello declaring a 16 MiB length fails on its first record"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         match Tls.Engine.handle_tls st (handshake_record 0xFFFFFF) with
         | Error (`Fatal (`Handshake (`Message _)), _) -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | Ok _ -> Alcotest.fail "buffered a 16 MiB handshake message"
         | exception exn ->
           Alcotest.fail
             ("exception escaped handle_tls: " ^ Printexc.to_string exn))
  ; Alcotest.test_case
      "client hello declaring a 256 KiB length is buffered"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         match Tls.Engine.handle_tls st (handshake_record 0x40000) with
         | Ok _ -> ()
         | Error (f, _) ->
           Alcotest.fail
             ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         | exception exn ->
           Alcotest.fail
             ("exception escaped handle_tls: " ^ Printexc.to_string exn))
  ; Alcotest.test_case
      "client hello split into one-byte records is accepted"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let authenticator ?ip:_ ~host:_ _ = Ok None in
         let _, client_hello =
           Tls.Engine.client
             (Result.get_ok (Tls.Config.client ~authenticator ()))
         in
         let response input =
           match Tls.Engine.handle_tls (Tls.Engine.server cfg) input with
           | Ok (_, None, `Response (Some out), `Data None) -> String.length out
           | Ok _ -> Alcotest.fail "no server response"
           | Error (f, _) ->
             Alcotest.fail
               ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         in
         Alcotest.(check int)
           "response length"
           (response client_hello)
           (response (one_byte_records (handshake_bytes client_hello))))
  ; Alcotest.test_case
      "256 KiB handshake message in one-byte records is buffered in linear time"
      `Quick
      (fun () ->
         let certificates = load_server_certificate () in
         let cfg = Result.get_ok (Tls.Config.server ~certificates ()) in
         let st = Tls.Engine.server cfg in
         let input =
           record_of_handshake_fragment ("\x01" ^ u24 0x40000)
           ^ one_byte_records (String.make (0x40000 - 4) '\x00')
         in
         let start = Sys.time () in
         let st =
           match Tls.Engine.handle_tls st input with
           | Ok (st, _, _, _) -> st
           | Error (f, _) ->
             Alcotest.fail
               ("unexpected failure: " ^ Tls.Engine.string_of_failure f)
         in
         let elapsed = Sys.time () -. start in
         Printf.printf "handle_tls CPU time: %.3f s\n" elapsed;
         if elapsed >= 2.0
         then Alcotest.failf "handle_tls took %.3f s of CPU time" elapsed;
         let words = Obj.reachable_words (Obj.repr st) in
         Printf.printf "state reachable words: %d\n" words;
         if words * (Sys.word_size / 8) >= 1 lsl 20
         then Alcotest.failf "state holds %d words for a 256 KiB message" words)
  ]
