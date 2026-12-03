let certs = Ache_test_certs.generate ()
let localhost = Domain_name.(host_exn (of_string_exn "localhost"))

let ok = function
  | Ok reply -> reply
  | Error ((_ : Tls.Engine.failure), (_ : string)) ->
    Alcotest.fail "TLS failure"

let rec deliver ~into ~back data =
  match ok (Tls_session.feed into data) with
  | Some reply -> deliver ~into:back ~back:into reply
  | None -> ()

(* A TLS 1.3 client and the server's state after the handshake. Engine states
   are values, so each case starts a new server session from the same one. *)
let client, server =
  let state, hello =
    Tls.Engine.client
      (Tls.Config.peer (Ache_test_certs.client_config certs) localhost)
  in
  let client = Tls_session.create state
  and server =
    Tls_session.create (Tls.Engine.server (Ache_test_certs.server_config certs))
  in
  deliver ~into:server ~back:client hello;
  client, Tls_session.state server

let record message =
  let buffer =
    Ache.Bigstring.of_string ~off:0 ~len:(String.length message) message
  in
  match
    Tls_session.send
      client
      [ { Ache.IOVec.buffer; off = 0; len = String.length message } ]
  with
  | `Records (_, data) -> data
  | `Closed | `Not_ready -> Alcotest.fail "client not ready"

(* Two records over 2 KiB, which go through the reused buffer, then a small
   one. *)
let messages = [ String.make 3000 'a'; String.make 5000 'b'; "c" ]
let records = List.map record messages
let wire = String.concat "" records
let expected = String.concat "" messages

let read input session chunk =
  let n = String.length chunk in
  Ache.Bigstring.blit_from_string
    chunk
    ~src_off:0
    (Tls_input.read_buffer input)
    ~dst_off:0
    ~len:n;
  Tls_input.received input session n

let plaintext session =
  let buffer = Ache.Bigstring.create 0x10000 in
  let out = Buffer.create 0x2000 in
  while Tls_session.status session ~close_delimited:false = `Data do
    let n = Tls_session.read session buffer ~off:0 ~len:0x10000 in
    Buffer.add_string out (Ache.Bigstring.substring buffer ~off:0 ~len:n)
  done;
  Buffer.contents out

let check_reads name chunks =
  let session = Tls_session.create server
  and input = Tls_input.create () in
  List.iter
    (fun chunk ->
       match read input session chunk with
       | Ok None -> ()
       | Ok (Some _) -> Alcotest.failf "%s: a response" name
       | Error (failure, _) ->
         Alcotest.failf "%s: %s" name (Tls.Engine.string_of_failure failure))
    (List.filter (fun chunk -> chunk <> "") chunks);
  if plaintext session <> expected then Alcotest.failf "%s: plaintext" name

let test_every_split () =
  let n = String.length wire in
  check_reads "one read" [ wire ];
  check_reads "one read per record" records;
  for p = 1 to n - 1 do
    check_reads
      (Printf.sprintf "split at %d" p)
      [ String.sub wire 0 p; String.sub wire p (n - p) ]
  done;
  for p = 1 to 12 do
    for q = p + 1 to n - 1 do
      check_reads
        (Printf.sprintf "split at %d and %d" p q)
        [ String.sub wire 0 p
        ; String.sub wire p (q - p)
        ; String.sub wire q (n - q)
        ]
    done
  done

let header ?(content_type = '\023') length =
  let b = Bytes.create 5 in
  Bytes.set b 0 content_type;
  Bytes.set b 1 '\003';
  Bytes.set b 2 '\003';
  Bytes.set_uint16_be b 3 length;
  Bytes.to_string b

let failed name = function
  | Error _ -> ()
  | Ok _ -> Alcotest.failf "%s: no error" name

(* A record over [read_size], as TLS 1.2 allows, needs a second read into the
   rest of the input buffer. *)
let test_record_over_read_size () =
  let session = Tls_session.create server
  and input = Tls_input.create () in
  let length = Tls_input.read_size + 100 - 5 in
  let record = header length ^ String.make length '\000' in
  (match read input session (String.sub record 0 Tls_input.read_size) with
  | Ok None -> ()
  | Ok (Some _) | Error _ -> Alcotest.fail "the record is not complete");
  Alcotest.(check int)
    "room for the rest of the record"
    (Tls_input.size - Tls_input.read_size)
    (Tls_input.room input);
  failed
    "complete record"
    (read input session (String.sub record Tls_input.read_size 100))

let test_length_over_size () =
  let session = Tls_session.create server
  and input = Tls_input.create () in
  failed
    "length 0xffff"
    (read input session (header 0xffff ^ String.make 20 'x'));
  Alcotest.(check int)
    "input buffer empty"
    Tls_input.read_size
    (Tls_input.room input)

let kind = function
  | Ok None -> "nothing"
  | Ok (Some _) -> "a response"
  | Error _ -> "an error"

(* Each read gets the outcome that the engine gives for the same bytes, and the
   header's length decides when the error comes. *)
let test_not_tls () =
  List.iter
    (fun (name, reads) ->
       let input = Tls_input.create ()
       and session = Tls_session.create server
       and direct = Tls_session.create server in
       let outcomes =
         List.map
           (fun chunk ->
              let framed = kind (read input session chunk)
              and engine = kind (Tls_session.feed direct chunk) in
              Alcotest.(check string) name engine framed;
              framed)
           reads
       in
       Alcotest.(check string)
         (name ^ ": last read")
         "an error"
         (List.nth outcomes (List.length outcomes - 1)))
    [ ( "SSLv2 ClientHello, length 0x0301"
      , [ "\x80\x2e\x01\x03\x01" ^ String.make 43 '\000'
        ; String.make (5 + 0x301 - 48) '\000'
        ] )
    ; ( "HTTP, length 0x202f"
      , [ "GET / HTTP/1.1\r\n"; String.make (5 + 0x202f - 16) 'x' ] )
    ; ( "unknown content type"
      , [ header ~content_type:'\099' 100 ^ "x"; String.make 99 'x' ] )
    ]

let () =
  Alcotest.run
    "tls_input"
    [ ( "tls_input"
      , [ Alcotest.test_case
            "records split at every position"
            `Quick
            test_every_split
        ; Alcotest.test_case
            "a record over read_size"
            `Quick
            test_record_over_read_size
        ; Alcotest.test_case
            "a length over 2^14 + 2048"
            `Quick
            test_length_over_size
        ; Alcotest.test_case "bytes that are not TLS" `Quick test_not_tls
        ] )
    ]
