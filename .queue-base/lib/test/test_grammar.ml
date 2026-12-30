open Grammar_corpus

type outcome =
  | Accept of string
  | Reject

let outcome =
  Alcotest.of_pp (fun fmt -> function
    | Accept s -> Format.fprintf fmt "Accept %S" s
    | Reject -> Format.pp_print_string fmt "Reject")

(* Results of the head parsers of httpun 37fdcd8 on [Grammar_corpus.all], except
   four status codes that made httpun raise [Failure] and the rows where httpun
   accepted a method, field-name or field value outside RFC 9110 §9.1, §5.1 and
   §5.5, the response with an obs-fold, which RFC 9112 §5.2 makes a client
   accept, the target with a raw byte above 0x7F, which decision 0007 rejects,
   and the status-line with CRLF right after the code, which a client accepts as
   an empty reason. *)
let expected =
  [ Accept "\"GET\" \"/\" HTTP/1.1 []"
  ; Accept "\"some-other-verb\" \"/\" HTTP/1.1 []"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"Link\":\"/path/to/some/website\"]"
  ; Accept "md5:5d59b2a9cb68f68156c4e602d3d3618b"
  ; Accept
      "\"POST\" \"/upload\" HTTP/1.1 [\"Host\":\"a\";\"Content-Length\":\"5\"]"
  ; Accept "\"GET\" \"/\" HTTP/1.0 []"
  ; Accept
      "\"GET\" \"http://example.com/x?y=1\" HTTP/1.1 [\"Host\":\"example.com\"]"
  ; Accept
      "\"CONNECT\" \"example.com:443\" HTTP/1.1 [\"Host\":\"example.com:443\"]"
  ; Accept "\"OPTIONS\" \"*\" HTTP/1.1 []"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"a\"]"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"\"]"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"\"]"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"val\"]"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"1\";\"X\":\"2\";\"Y\":\"3\"]"
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"a:b\"]"
  ; Reject
  ; Accept "\"get\" \"/\" HTTP/1.1 []"
  ; Accept "\"GET\" \"/\" HTTP/2.0 []"
  ; Accept "\"GET\" \"/\" HTTP/1.1 []"
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Accept "md5:b0d616918c3d1717ca32413df5a16752"
  ; Accept "md5:ecf8c5041016e0906cc3d2aac94a3c82"
  ; Accept "md5:555caf2783ecc303d87090628a1fb389"
  ; Accept "md5:6d36e436a7519fc9b1d1d86508dbe3ff"
  ; Reject
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"caf\\195\\169\"]"
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Accept "\"GET\" \"/\" HTTP/1.2 []"
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Accept "\"GET\" \"/\" HTTP/1.1 [\"X\":\"a b\"]"
  ; Accept "HTTP/1.1 200 \"OK\" []"
  ; Accept "HTTP/1.1 404 \"Not Found\" [\"Content-Length\":\"0\"]"
  ; Accept "HTTP/1.0 200 \"OK\" []"
  ; Accept "HTTP/1.1 200 \"\" []"
  ; Accept "HTTP/1.1 999 \"Custom\" []"
  ; Accept "HTTP/1.1 600 \"x\" []"
  ; Accept "HTTP/1.1 100 \"Continue\" []"
  ; Accept "HTTP/1.1 200 \"OK\" [\"Transfer-Encoding\":\"chunked\"]"
  ; Accept
      "HTTP/1.1 101 \"Switching Protocols\" \
       [\"Upgrade\":\"websocket\";\"Connection\":\"Upgrade\"]"
  ; Accept "HTTP/1.1 200 \"OK\" [\"Set-Cookie\":\"a=1\";\"Set-Cookie\":\"b=2\"]"
  ; Accept "HTTP/1.1 304 \"Not Modified\" [\"ETag\":\"\\\"x\\\"\"]"
  ; Accept "HTTP/1.1 200 \"\\226\\156\\147\" []"
  ; Accept "HTTP/1.1 200 \"OK\\tfoo\" []"
  ; Accept "md5:3af961f8ea3aa8bb66d161d080ff6d97"
  ; Accept "HTTP/1.1 200 \"\" []"
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Accept "HTTP/1.1 200 \"OK\" [\"X\":\"y z\"]"
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ; Accept "HTTP/1.2 200 \"OK\" []"
  ; Reject
  ; Reject
  ; Reject
  ; Reject
  ]

let parse kind input =
  let module Grammar = Ache.Ache_private.Parse.Grammar in
  match kind with
  | Request ->
    (match Grammar.request input with
    | Ok r -> Accept (summary (request_to_string r))
    | Error _ -> Reject)
  | Response ->
    (match Grammar.response input with
    | Ok r -> Accept (summary (response_to_string r))
    | Error _ -> Reject)

let test_corpus () =
  Alcotest.(check int) "corpus size" (List.length all) (List.length expected);
  List.iter2
    (fun (kind, input) expected ->
       Alcotest.check outcome (summary input) expected (parse kind input))
    all
    expected

let test_chunk_size () =
  List.iter
    (fun (line, expected) ->
       Alcotest.(check (result int64 string))
         line
         expected
         (Ache.Ache_private.Parse.Grammar.chunk_size line))
    [ "0000000000000005\r\n", Ok 5L
    ; String.make 20 '0' ^ "\r\n", Ok 0L
    ; "0000000000000000010\r\n", Ok 16L
    ; "fffffffffffffff\r\n", Ok 0xfffffffffffffffL
    ; ( "10000000000000000\r\n"
      , Error {|chunk-size too long: "10000000000000000"|} )
    ; "7fffffffffffffff\r\n", Error {|chunk-size too long: "7fffffffffffffff"|}
    ; "ffffffffffffffff\r\n", Error {|chunk-size too long: "ffffffffffffffff"|}
    ; "\r\n", Error "unexpected '\\r' in chunk-size line"
    ]

(* Field values and reasons are scanned 8 bytes at a time: put each byte at each
   offset of the first three words, alone and after an HTAB. *)
let test_byte_at_each_offset () =
  let field_char c = c = '\t' || (c >= ' ' && c <> '\x7f') in
  let ok = function Ok _ -> true | Error _ -> false in
  let module G = Ache.Ache_private.Parse.Grammar in
  for k = 0 to 23 do
    for b = 0 to 255 do
      let c = Char.chr b in
      let around s = String.make k 'a' ^ s ^ String.make (23 - k) 'a' in
      let check name accepts result =
        Alcotest.(check bool)
          (Printf.sprintf "%s, byte %02x at %d" name b k)
          accepts
          (ok result)
      in
      let value = around (String.make 1 c) in
      let after_tab = around ("\t" ^ String.make 1 c) in
      check
        "field value"
        (field_char c)
        (G.request ("GET / HTTP/1.1\r\nX: " ^ value ^ "\r\n\r\n"));
      check
        "field value after HTAB"
        (field_char c)
        (G.request ("GET / HTTP/1.1\r\nX: " ^ after_tab ^ "\r\n\r\n"));
      check
        "reason"
        (field_char c)
        (G.response ("HTTP/1.1 200 " ^ value ^ "\r\n\r\n"))
    done
  done

let tchar = function
  | '0' .. '9'
  | 'a' .. 'z'
  | 'A' .. 'Z'
  | '!' | '#' | '$' | '%' | '&' | '\'' | '*' | '+' | '-' | '.' | '^' | '_' | '`'
  | '|' | '~' ->
    true
  | _ -> false

let fill n = String.init n (fun i -> "bcdefghijklmnopqrstuvwxyz".[i mod 25])
let with_byte s i b = String.mapi (fun j c -> if j = i then Char.chr b else c) s

let request_result line =
  match Ache.Ache_private.Parse.Grammar.request line with
  | Ok r ->
    Some (Ache.Method.to_string r.meth, r.target, Ache.Headers.to_list r.headers)
  | Error _ -> None

let parsed =
  Alcotest.(option (triple string string (list (pair string string))))

let test_token_byte_at_each_position () =
  for len = 1 to 40 do
    let token = String.uppercase_ascii (fill len) in
    for i = 0 to len - 1 do
      for b = 0 to 255 do
        let t = with_byte token i b in
        let c = Char.chr b in
        Alcotest.check
          parsed
          (Printf.sprintf "method %S" t)
          (if tchar c then Some (t, "/", []) else None)
          (request_result (t ^ " / HTTP/1.1\r\n\r\n"));
        Alcotest.check
          parsed
          (Printf.sprintf "field name %S" t)
          (if tchar c
           then Some ("GET", "/", [ t, "v" ])
           else if c = ':' && i > 0
           then
             Some
               ( "GET"
               , "/"
               , [ String.sub t 0 i, String.sub t (i + 1) (len - i - 1) ^ ": v"
                 ] )
           else None)
          (request_result ("GET / HTTP/1.1\r\n" ^ t ^ ": v\r\n\r\n"))
      done
    done
  done

let test_known_methods () =
  List.iter
    (fun m ->
       Alcotest.check
         parsed
         m
         (Some (m, "/", []))
         (request_result (m ^ " / HTTP/1.1\r\n\r\n")))
    [ "GET"
    ; "POST"
    ; "HEAD"
    ; "PUT"
    ; "DELETE"
    ; "CONNECT"
    ; "OPTIONS"
    ; "TRACE"
    ; "get"
    ; "Get"
    ; "GEt"
    ; "GE"
    ; "GETS"
    ; "G"
    ; "POS"
    ; "POSTS"
    ; "PoST"
    ; "HEA"
    ; "HEADS"
    ; "PUTS"
    ; "PU"
    ; "DELET"
    ; "DELETES"
    ; "CONNEC"
    ; "CONNECTS"
    ; "OPTION"
    ; "OPTIONSS"
    ; "TRAC"
    ; "TRACES"
    ; "PATCH"
    ; "TGE"
    ; "TEG"
    ; "PUG"
    ; "HEAP"
    ; "POTS"
    ; "TRACF"
    ; "DELETF"
    ; "CONNECU"
    ; "OPTIONR"
    ]

let value_bytes n = String.init n (fun i -> Char.chr (33 + (i * 37 mod 223)))

let test_each_length () =
  for len = 1 to 80 do
    let target = "/" ^ String.sub (fill 80) 0 (len - 1) in
    let name = "X-" ^ fill len in
    let value = value_bytes len in
    let value = String.mapi (fun i c -> if i = len - 1 then 'z' else c) value in
    List.iter
      (fun (before, after) ->
         Alcotest.check
           parsed
           (Printf.sprintf "length %d, OWS %S %S" len before after)
           (Some ("GET", target, [ name, value; "Y", value ]))
           (request_result
              (Printf.sprintf
                 "GET %s HTTP/1.1\r\n%s:%s%s%s\r\nY:%s%s%s\r\n\r\n"
                 target
                 name
                 before
                 value
                 after
                 before
                 value
                 after)))
      [ "", ""; " ", " "; "\t ", " \t"; "   ", "\t\t\t\t\t\t\t\t\t" ];
    Alcotest.(check (result string string))
      (Printf.sprintf "reason of length %d" len)
      (Ok value)
      (Result.map
         (fun (r : Ache.Response.t) -> r.reason)
         (Ache.Ache_private.Parse.Grammar.response
            ("HTTP/1.1 200 " ^ value ^ "\r\n\r\n")))
  done

let test_version_byte_at_each_position () =
  let module G = Ache.Ache_private.Parse.Grammar in
  let digit c = c >= '0' && c <= '9' in
  for i = 0 to 7 do
    for b = 0 to 255 do
      let v = with_byte "HTTP/1.1" i b in
      let well_formed =
        String.sub v 0 5 = "HTTP/" && digit v.[5] && v.[6] = '.' && digit v.[7]
      in
      let version (x : Ache.Version.t) =
        Printf.sprintf "%d.%d" x.major x.minor
      in
      let expected = String.sub v 5 3 in
      Alcotest.(check (option string))
        (Printf.sprintf "request %S" v)
        (if well_formed then Some expected else None)
        (match G.request ("GET / " ^ v ^ "\r\n\r\n") with
        | Ok r -> Some (version r.version)
        | Error _ -> None);
      Alcotest.(check (option string))
        (Printf.sprintf "response %S" v)
        (if well_formed && v.[5] = '1' then Some expected else None)
        (match G.response (v ^ " 200 OK\r\n\r\n") with
        | Ok r -> Some (version r.version)
        | Error _ -> None)
    done
  done

let tests =
  [ "head corpus", `Quick, test_corpus
  ; "chunk-size", `Quick, test_chunk_size
  ; "byte at each offset", `Quick, test_byte_at_each_offset
  ; "token byte at each position", `Quick, test_token_byte_at_each_position
  ; "known methods", `Quick, test_known_methods
  ; "each length", `Quick, test_each_length
  ; "version byte at each position", `Quick, test_version_byte_at_each_position
  ]
