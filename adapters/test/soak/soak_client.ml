let port = int_of_string Sys.argv.(1)
let seed = int_of_string Sys.argv.(2)
let seconds = float_of_string Sys.argv.(3)
let conns = int_of_string Sys.argv.(4)

let paths =
  try String.split_on_char ',' Sys.argv.(5) with
  | _ -> [ "echo"; "forward"; "fixed" ]

let tls = Sys.getenv_opt "SOAK_TLS" = Some "1"
let failures = Atomic.make 0
let requests = Atomic.make 0
let bytes = Atomic.make 0
let resets = Atomic.make 0

let fail fmt =
  Printf.ksprintf
    (fun s ->
       Atomic.incr failures;
       prerr_endline ("FAIL " ^ s))
    fmt

let pattern n = String.init n (fun i -> Char.chr (((i * 31) + n) land 255))

let body_size st =
  match Random.State.int st 10 with
  | 0 -> 0
  | 1 -> 1 + Random.State.int st 16
  | 2 | 3 -> Random.State.int st 2000
  | 4 -> 4090 + Random.State.int st 12
  | 5 -> 65530 + Random.State.int st 12
  | 6 -> 16380 + Random.State.int st 10
  | 7 -> Random.State.int st 200_000
  | 8 -> 131072 + Random.State.int st 3
  | _ -> Random.State.int st 1_300_000

type req =
  { wire : string
  ; expect : string
  }

let make_req st =
  let path = List.nth paths (Random.State.int st (List.length paths)) in
  let n = body_size st in
  if path = "fixed"
  then
    let wire = Printf.sprintf "GET /fixed/%d HTTP/1.1\r\nHost: x\r\n\r\n" n in
    { wire; expect = pattern n }
  else
    let body = String.init n (fun _ -> Char.chr (Random.State.int st 256)) in
    if Random.State.bool st
    then
      { wire =
          Printf.sprintf
            "POST /%s HTTP/1.1\r\nHost: x\r\nContent-Length: %d\r\n\r\n%s"
            path
            n
            body
      ; expect = body
      }
    else
      let b = Buffer.create (n + 64) in
      Printf.bprintf
        b
        "POST /%s HTTP/1.1\r\nHost: x\r\nTransfer-Encoding: chunked\r\n\r\n"
        path;
      let i = ref 0 in
      while !i < n do
        let c = Int.min (n - !i) (1 + Random.State.int st 70000) in
        Printf.bprintf b "%x\r\n%s\r\n" c (String.sub body !i c);
        i := !i + c
      done;
      Buffer.add_string b "0\r\n\r\n";
      { wire = Buffer.contents b; expect = body }

exception Eof

let rec raw_write fd s off len =
  if len > 0
  then
    let n = Unix.write_substring fd s off len in
    raw_write fd s (off + n) (len - n)

type conn =
  { send : string -> int -> int -> unit
  ; recv : bytes -> int -> int -> int
  }

let plain fd =
  { send = raw_write fd; recv = (fun b off len -> Unix.read fd b off len) }

let tls_conn st fd =
  let version =
    if Random.State.bool st then `TLS_1_2, `TLS_1_2 else `TLS_1_3, `TLS_1_3
  in
  let config =
    Result.get_ok
      (Tls.Config.client
         ~version
         ~authenticator:(fun ?ip:_ ~host:_ _ -> Ok None)
         ())
  in
  let state, hello = Tls.Engine.client config in
  let state = ref state
  and lock = Mutex.create ()
  and output = Queue.create () in
  let rec drain data =
    raw_write fd data 0 (String.length data);
    match
      Mutex.protect lock (fun () ->
        Queue.drop output;
        Queue.peek_opt output)
    with
    | None -> ()
    | Some next -> drain next
  in
  let with_tls f =
    let result, first =
      Mutex.protect lock (fun () ->
        let result, records = f () in
        let idle = Queue.is_empty output in
        Option.iter (fun data -> Queue.push data output) records;
        result, if idle then records else None)
    in
    Option.iter drain first;
    result
  in
  raw_write fd hello 0 (String.length hello);
  let raw = Bytes.create 65536
  and inbox = Buffer.create 65536 in
  let inpos = ref 0 in
  let pump () =
    let n = Unix.read fd raw 0 (Bytes.length raw) in
    if n = 0 then raise Eof;
    let input = Bytes.sub_string raw 0 n in
    match
      with_tls (fun () ->
        match Tls.Engine.handle_tls !state input with
        | Ok (s, eof, `Response r, `Data d) ->
          state := s;
          Ok (eof, d), r
        | Error (f, `Response r) -> Error f, Some r)
    with
    | Ok (eof, d) ->
      Option.iter (Buffer.add_string inbox) d;
      if eof <> None && d = None then raise Eof
    | Error f -> failwith ("tls: " ^ Tls.Engine.string_of_failure f)
  in
  while Tls.Engine.handshake_in_progress !state do
    pump ()
  done;
  let rec recv b off len =
    let avail = Buffer.length inbox - !inpos in
    if avail = 0
    then (
      Buffer.clear inbox;
      inpos := 0;
      pump ();
      recv b off len)
    else
      let k = Int.min avail len in
      Buffer.blit inbox !inpos b off k;
      inpos := !inpos + k;
      k
  in
  let send s off len =
    let data = String.sub s off len in
    with_tls (fun () ->
      match Tls.Engine.send_application_data !state [ data ] with
      | Some (s', out) ->
        state := s';
        (), Some out
      | None -> failwith "tls: not ready")
  in
  { send; recv }

type rd =
  { c : conn
  ; buf : Bytes.t
  ; mutable pos : int
  ; mutable len : int
  }

let fill r =
  if r.pos > 0 && r.pos = r.len
  then (
    r.pos <- 0;
    r.len <- 0);
  if r.len = Bytes.length r.buf
  then (
    Bytes.blit r.buf r.pos r.buf 0 (r.len - r.pos);
    r.len <- r.len - r.pos;
    r.pos <- 0);
  let n = r.c.recv r.buf r.len (Bytes.length r.buf - r.len) in
  if n = 0 then raise Eof;
  r.len <- r.len + n

let rec line r =
  match Bytes.index_from_opt r.buf r.pos '\n' with
  | Some i when i < r.len ->
    let s = Bytes.sub_string r.buf r.pos (i - r.pos) in
    r.pos <- i + 1;
    if String.ends_with ~suffix:"\r" s
    then String.sub s 0 (String.length s - 1)
    else s
  | _ ->
    if r.pos > 0
    then (
      Bytes.blit r.buf r.pos r.buf 0 (r.len - r.pos);
      r.len <- r.len - r.pos;
      r.pos <- 0);
    fill r;
    line r

let rec take r b n =
  if n > 0
  then (
    if r.pos = r.len then fill r;
    let k = Int.min n (r.len - r.pos) in
    Buffer.add_subbytes b r.buf r.pos k;
    r.pos <- r.pos + k;
    take r b (n - k))

let read_response r =
  let status = line r in
  let rec headers acc =
    match line r with
    | "" -> acc
    | h -> headers (String.lowercase_ascii h :: acc)
  in
  let hs = headers [] in
  let find p =
    List.find_map
      (fun h ->
         if String.starts_with ~prefix:p h
         then
           Some
             (String.trim
                (String.sub
                   h
                   (String.length p)
                   (String.length h - String.length p)))
         else None)
      hs
  in
  let b = Buffer.create 4096 in
  (match find "content-length:" with
  | Some n -> take r b (int_of_string n)
  | None ->
    (match find "transfer-encoding:" with
    | Some "chunked" ->
      let rec chunks () =
        let l = line r in
        let l =
          match String.index_opt l ';' with
          | Some i -> String.sub l 0 i
          | None -> l
        in
        let n = int_of_string ("0x" ^ String.trim l) in
        if n = 0
        then
          let rec trailers () = if line r <> "" then trailers () in
          trailers ()
        else (
          take r b n;
          if line r <> "" then fail "chunk without CRLF";
          chunks ())
      in
      chunks ()
    | _ -> fail "response without framing: %s" status));
  status, Buffer.contents b

let first_diff a b =
  let n = Int.min (String.length a) (String.length b) in
  let rec go i = if i < n && a.[i] = b.[i] then go (i + 1) else i in
  go 0

let conn_loop id deadline =
  let st = Random.State.make [| seed; id |] in
  while Unix.gettimeofday () < deadline do
    let fd = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
    Unix.setsockopt fd Unix.TCP_NODELAY (Random.State.bool st);
    Unix.setsockopt_float fd Unix.SO_RCVTIMEO 20.;
    Unix.setsockopt_float fd Unix.SO_SNDTIMEO 20.;
    (try
       Unix.connect fd (Unix.ADDR_INET (Unix.inet_addr_loopback, port));
       let c = if tls then tls_conn st fd else plain fd in
       let r = { c; buf = Bytes.create 65536; pos = 0; len = 0 } in
       let rounds = 1 + Random.State.int st 6 in
       let round = ref 0 in
       while !round < rounds && Unix.gettimeofday () < deadline do
         incr round;
         let depth = 1 + Random.State.int st 6 in
         let reqs = List.init depth (fun _ -> make_req st) in
         let wire = String.concat "" (List.map (fun q -> q.wire) reqs) in
         let split = Random.State.int st 3 in
         let keep =
           if Random.State.int st 8 = 0
           then Random.State.int st depth
           else depth
         in
         let aborted = Atomic.make false in
         let writer =
           Thread.create
             (fun () ->
                try
                  let i = ref 0
                  and n = String.length wire in
                  let wst = Random.State.make [| seed; id; !round; 7 |] in
                  while !i < n do
                    let k =
                      match split with
                      | 0 -> n - !i
                      | 1 -> Int.min (n - !i) (1 + Random.State.int wst 9000)
                      | _ -> Int.min (n - !i) (1 + Random.State.int wst 300)
                    in
                    c.send wire !i k;
                    i := !i + k;
                    if split = 2 && Random.State.int wst 50 = 0
                    then Thread.yield ()
                  done
                with
                | Unix.Unix_error (e, _, _) ->
                  if not (Atomic.get aborted)
                  then fail "conn %d write: %s" id (Unix.error_message e)
                | Failure _ when Atomic.get aborted -> ())
             ()
         in
         List.iteri
           (fun j q ->
              if j < keep
              then (
                let status, body = read_response r in
                Atomic.incr requests;
                ignore (Atomic.fetch_and_add bytes (String.length body));
                if not (String.starts_with ~prefix:"HTTP/1.1 200" status)
                then fail "conn %d req %d: status %s" id j status
                else if body <> q.expect
                then
                  fail
                    "conn %d round %d req %d: body differs (got %d bytes, want \
                     %d, first diff at %d)"
                    id
                    !round
                    j
                    (String.length body)
                    (String.length q.expect)
                    (first_diff body q.expect)))
           reqs;
         if keep < depth
         then (
           Atomic.incr resets;
           Atomic.set aborted true;
           Unix.setsockopt_optint fd Unix.SO_LINGER (Some 0);
           Unix.shutdown fd Unix.SHUTDOWN_ALL;
           Thread.join writer;
           raise Exit);
         Thread.join writer
       done
     with
    | Exit -> ()
    | Failure m -> fail "conn %d: %s" id m
    | Eof -> fail "conn %d: unexpected EOF" id
    | Unix.Unix_error (e, f, _) ->
      fail "conn %d: %s %s" id f (Unix.error_message e));
    (if Random.State.int st 4 = 0
     then try Unix.shutdown fd Unix.SHUTDOWN_SEND with _ -> ());
    Unix.close fd
  done

let () =
  if not (Float.is_finite seconds && seconds > 0.)
  then invalid_arg "SOAK_SECONDS must be finite and positive";
  if conns <= 0 then invalid_arg "SOAK_CONNS must be positive";
  Sys.set_signal Sys.sigpipe Sys.Signal_ignore;
  Thread.set_uncaught_exception_handler (fun exn ->
    Atomic.incr failures;
    Thread.default_uncaught_exception_handler exn);
  if tls then Mirage_crypto_rng_unix.use_default ();
  let deadline = Unix.gettimeofday () +. seconds in
  let ts =
    List.init conns (fun id ->
      Thread.create (fun () -> conn_loop id deadline) ())
  in
  List.iter Thread.join ts;
  if Atomic.get requests = 0 then fail "no responses received";
  Printf.printf
    "seed=%d requests=%d (%.0f/s) bytes=%d (%.0f MB/s) resets=%d failures=%d\n\
     %!"
    seed
    (Atomic.get requests)
    (float (Atomic.get requests) /. seconds)
    (Atomic.get bytes)
    (float (Atomic.get bytes) /. seconds /. 1e6)
    (Atomic.get resets)
    (Atomic.get failures);
  exit (if Atomic.get failures = 0 then 0 else 1)
