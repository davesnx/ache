open Peers

let record_size = 0x4000

(* Tls.Config.client (tls/engine/config.ml) needs a suite for each key type of
   its signature algorithms, and a TLS 1.3 suite counts as RSA. The server's key
   is EC, so it cannot choose the RSA suite. *)
let key_type_suites =
  [ `ECDHE_ECDSA_WITH_AES_128_CBC_SHA256; `ECDHE_RSA_WITH_AES_128_CBC_SHA256 ]

let suites =
  [ "TLS 1.3 AES-128-GCM", `TLS_1_3, `AES_128_GCM_SHA256
  ; ( "TLS 1.2 ECDHE-ECDSA AES-128-CBC-SHA256"
    , `TLS_1_2
    , `ECDHE_ECDSA_WITH_AES_128_CBC_SHA256 )
  ]

let connect_with version cipher =
  match
    Tls.Config.client
      ~authenticator:(Ache_test_certs.authenticator certs.ca)
      ~ciphers:(cipher :: List.filter (( <> ) cipher) key_type_suites)
      ~version:(version, version)
      ()
  with
  | Error (`Msg message) -> Alcotest.fail message
  | Ok config ->
    let server =
      match
        Tls.Config.server
          ~ciphers:
            (List.filter
               (fun suite ->
                  Tls.Ciphersuite.ciphersuite_tls13 suite
                  || Tls.Ciphersuite.ciphersuite_keytype suite = `EC)
               Tls.Config.Ciphers.supported)
          ~certificates:(`Single ([ certs.certificate ], certs.key))
          ()
      with
      | Ok server -> server
      | Error (`Msg message) -> Alcotest.fail message
    in
    let client, server = connect ~config ~server () in
    (match Tls.Engine.epoch (Tls_session.state server) with
    | Ok epoch when epoch.ciphersuite = cipher -> ()
    | Ok _ | Error () -> Alcotest.fail "the handshake chose another suite");
    client, server

let payload length =
  String.init length (fun i -> Char.chr (((i * 7) + (i / 251)) land 0xff))

let iovecs data =
  let buffer = Ache.Bigstring.of_string ~off:0 ~len:(String.length data) data in
  List.init
    ((String.length data + 9_999) / 10_000)
    (fun i ->
       let off = i * 10_000 in
       { Ache.IOVec.buffer
       ; off
       ; len = Int.min 10_000 (String.length data - off)
       })

let record_count bytes =
  let rec count off n =
    if off = String.length bytes
    then n
    else if off + 5 > String.length bytes
    then Alcotest.fail "a cut record header"
    else count (off + 5 + String.get_uint16_be bytes (off + 3)) (n + 1)
  in
  count 0 0

let write_all output session data =
  let wire = Buffer.create (String.length data + 0x1000) in
  let rec loop iovecs writes =
    if Ache.IOVec.lengthv iovecs = 0
    then writes
    else
      match Tls_output.encrypt output session iovecs with
      | `Closed | `Not_ready -> Alcotest.fail "the session refused the write"
      | `Records (0, _) -> Alcotest.fail "a write took no bytes"
      | `Records (taken, n) ->
        let records =
          Ache.Bigstring.substring (Tls_output.buffer output) ~off:0 ~len:n
        in
        if record_count records > 5
        then Alcotest.failf "%d records in one write" (record_count records);
        Buffer.add_string wire records;
        loop (Ache.IOVec.shiftv iovecs taken) (writes + 1)
  in
  let writes = loop (iovecs data) 0 in
  Buffer.contents wire, writes

let check_write ?writes length (name, version, cipher) =
  let client, server = connect_with version cipher in
  let data = payload length in
  let wire, count = write_all (Tls_output.create ()) server data in
  Option.iter
    (fun writes -> Alcotest.(check int) (name ^ ": writes") writes count)
    writes;
  (match ok (Tls_session.feed client wire) with
  | None -> ()
  | Some _ -> Alcotest.failf "%s: the client answered" name);
  if plaintext client <> data
  then Alcotest.failf "%s: the client decrypted other bytes" name

let test_empty (name, version, cipher) =
  let _, server = connect_with version cipher in
  let output = Tls_output.create () in
  let empty = Ache.Bigstring.create 0 in
  List.iter
    (fun iovecs ->
       match Tls_output.encrypt output server iovecs with
       | `Records (0, 0) -> ()
       | `Records (taken, n) ->
         Alcotest.failf "%s: %d bytes taken, %d bytes of records" name taken n
       | `Closed | `Not_ready -> Alcotest.failf "%s: refused" name)
    [ []; [ { Ache.IOVec.buffer = empty; off = 0; len = 0 } ] ]

let test_five_records = check_write ~writes:1 (5 * record_size)
let test_five_records_and_a_byte = check_write ~writes:2 ((5 * record_size) + 1)
let test_200_kib = check_write (200 * 1024)

let () =
  Alcotest.run
    "tls_output"
    (List.map
       (fun ((name, _, _) as suite) ->
          ( name
          , List.map
              (fun (case, test) ->
                 Alcotest.test_case case `Quick (fun () -> test suite))
              [ "an empty write makes no record", test_empty
              ; "5 full records in one write", test_five_records
              ; ( "5 records and 1 byte in two writes"
                , test_five_records_and_a_byte )
              ; "200 KiB in short writes", test_200_kib
              ] ))
       suites)
