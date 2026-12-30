open Ache

let echo reqd =
  let body = Reqd.request_body reqd in
  let req = Reqd.request reqd in
  let acc = Stdlib.Buffer.create 16 in
  let rec go () =
    Body.Reader.schedule_read
      body
      ~on_eof:(fun () ->
        Reqd.respond_with_string
          reqd
          (Response.create `OK)
          (Printf.sprintf "%s %s [%s]" (Method.to_string req.meth) req.target
             (Stdlib.Buffer.contents acc)))
      ~on_error:(fun () ->
        Reqd.respond_with_string reqd (Response.create `OK) "body-error")
      ~on_read:(fun bs ~off ~len ->
        Stdlib.Buffer.add_string acc (Bigstring.substring bs ~off ~len);
        go ())
  in
  go ()

let split_all s sizes =
  let rec go i sizes acc =
    if i >= String.length s
    then List.rev acc
    else
      let n, sizes =
        match sizes with n :: rest -> n, rest @ [ n ] | [] -> String.length s, []
      in
      let n = Int.min n (String.length s - i) in
      go (i + n) sizes (String.sub s i n :: acc)
  in
  go 0 sizes []

let run ?config ~eof chunks =
  let t = Sim.create ?config echo in
  Sim.start t;
  List.iter (fun c -> Sim.push t [ c ]) chunks;
  if eof then Sim.push ~eof:true t [];
  Stdlib.Buffer.contents t.Sim.out, t.Sim.exns

let cases =
  [ "simple", "GET / HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "two", "GET /1 HTTP/1.1\r\nHost: a\r\n\r\nGET /2 HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "leading crlf", "\r\nGET / HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "cl body then get",
    "POST /p HTTP/1.1\r\nHost: a\r\nContent-Length: 5\r\n\r\nhelloGET /g HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "chunked",
    "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhello\r\n6;a=b;c=\"d\\\"e\"\r\n world\r\n0\r\nX-T: 1\r\n\r\nGET /after HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "chunked crlf between",
    "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n3\r\nabc\r\n0\r\n\r\n\r\nGET /after HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "bad chunk", "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n5\r\nhelloXX0\r\n\r\n"
  ; "bad chunk size", "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\nzz\r\n"
  ; "obs-fold", "GET / HTTP/1.1\r\nHost: a\r\nX: a\r\n b\r\n\r\n"
  ; "bare lf", "GET / HTTP/1.1\nHost: a\n\n"
  ; "get then garbage", "GET /1 HTTP/1.1\r\nHost: a\r\n\r\nGARBAGE\r\n\r\n"
  ; "cl and te", "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: 3\r\nTransfer-Encoding: chunked\r\n\r\n0\r\n\r\n"
  ; "close then get", "GET /1 HTTP/1.1\r\nHost: a\r\nConnection: close\r\n\r\nGET /2 HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "big chunk size", "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\nfffffffffffffff\r\nab"
  ; "too big chunk size", "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n1000000000000000\r\nab"
  ; "http10 ka", "GET /1 HTTP/1.0\r\nConnection: keep-alive\r\n\r\nGET /2 HTTP/1.0\r\n\r\nGET /3 HTTP/1.0\r\n\r\n"
  ; "upgrade no 101", "GET /u HTTP/1.1\r\nHost: a\r\nConnection: upgrade\r\nUpgrade: x\r\n\r\nGET /next HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "connect 200", "CONNECT a:443 HTTP/1.1\r\nHost: a:443\r\n\r\nGET /x HTTP/1.1\r\n"
  ; "head", "HEAD / HTTP/1.1\r\nHost: a\r\n\r\nGET /2 HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "trailer too long",
    "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n0\r\nX: " ^ String.make 300 'a' ^ "\r\n\r\n"
  ; "head too long", "GET / HTTP/1.1\r\nHost: a\r\nX: " ^ String.make 300 'a' ^ "\r\n\r\n"
  ; "head at limit",
    (let base = "GET / HTTP/1.1\r\nHost: a\r\nX: \r\n\r\n" in
     "GET / HTTP/1.1\r\nHost: a\r\nX: " ^ String.make (256 - String.length base) 'a' ^ "\r\n\r\n")
  ; "head at limit+1",
    (let base = "GET / HTTP/1.1\r\nHost: a\r\nX: \r\n\r\n" in
     "GET / HTTP/1.1\r\nHost: a\r\nX: " ^ String.make (257 - String.length base) 'a' ^ "\r\n\r\n")
  ; "long target", "GET /" ^ String.make 300 'a' ^ " HTTP/1.1\r\nHost: a\r\n\r\n"
  ; "long chunk ext",
    "POST /c HTTP/1.1\r\nHost: a\r\nTransfer-Encoding: chunked\r\n\r\n1;x=" ^ String.make 300 'a' ^ "\r\na\r\n0\r\n\r\n"
  ]

let config = { Config.default with max_header_size = 256 }

let () =
  let splits = [ [ 1 ]; [ 2 ]; [ 3 ]; [ 7 ]; [ 13; 1 ]; [ 5; 17; 2 ]; [ 64 ]; [ 100000 ] ] in
  List.iter
    (fun eof ->
       List.iter
         (fun (name, input) ->
            let reference, rexn = run ~config ~eof [ input ] in
            List.iter
              (fun sizes ->
                 let out, exn = run ~config ~eof (split_all input sizes) in
                 if out <> reference || exn <> rexn
                 then
                   Printf.printf
                     "MISMATCH %s eof=%b split=%s\n  whole: %S %s\n  split: %S %s\n"
                     name
                     eof
                     (String.concat "," (List.map string_of_int sizes))
                     reference
                     (String.concat ";" rexn)
                     out
                     (String.concat ";" exn))
              splits;
            Printf.printf "%-22s eof=%b -> %S %s\n" name eof reference (String.concat ";" rexn))
         cases)
    [ false; true ]
