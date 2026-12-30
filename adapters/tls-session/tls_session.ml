type t =
  { mutable state : Tls.Engine.state
  ; plain : string Queue.t
  ; mutable plain_off : int
  ; mutable close_notify_received : bool
  ; mutable tcp_eof : bool
  ; mutable close_notify_sent : bool
  }

let create state =
  { state
  ; plain = Queue.create ()
  ; plain_off = 0
  ; close_notify_received = false
  ; tcp_eof = false
  ; close_notify_sent = false
  }

let state t = t.state

let abort t =
  t.close_notify_sent <- true;
  t.tcp_eof <- true

(* Decision 0030: the pinned tls keeps a reference to [raw] for a partial
   record, so callers must not write it again. *)
let feed t raw =
  match Tls.Engine.handle_tls t.state raw with
  | Ok (state, eof, `Response response, `Data data) ->
    t.state <- state;
    if Option.is_some eof then t.close_notify_received <- true;
    (match data with
    | Some data when data <> "" -> Queue.push data t.plain
    | Some _ | None -> ());
    Ok response
  | Error (failure, `Response response) ->
    abort t;
    Error (failure, response)

let set_tcp_eof t = t.tcp_eof <- true
let ended t = t.close_notify_received || t.tcp_eof

let status t ~close_delimited =
  if not (Queue.is_empty t.plain)
  then `Data
  else if t.close_notify_received
  then `Eof
  else if t.tcp_eof
  then if close_delimited then `Truncated else `Eof
  else `Need_input

let read t buffer ~off ~len =
  let chunk = Queue.peek t.plain in
  let n = min len (String.length chunk - t.plain_off) in
  Ache.Bigstring.blit_from_string
    chunk
    ~src_off:t.plain_off
    buffer
    ~dst_off:off
    ~len:n;
  t.plain_off <- t.plain_off + n;
  if t.plain_off = String.length chunk
  then (
    ignore (Queue.pop t.plain : string);
    t.plain_off <- 0);
  n

let has_response_byte t =
  let rec scan off = function
    | Seq.Nil -> false
    | Seq.Cons (chunk, rest) ->
      let rec from i =
        if i = String.length chunk
        then scan 0 (rest ())
        else match chunk.[i] with '\r' | '\n' -> from (i + 1) | _ -> true
      in
      from off
  in
  scan t.plain_off (Queue.to_seq t.plain ())

let waiting t = ended t || has_response_byte t

(* TLS 1.3 sets no limit on key updates, and one record can hold thousands, each
   a key derivation for the client. A read that fills [buf] may leave more input
   waiting: the connection is then not reused, and nothing is decrypted, so that
   the check costs at most one read and the decryption of less than 16 KiB. *)
let poll t ~ready ~feed fd =
  if waiting t || not (ready ())
  then waiting t
  else
    let buf = Bytes.create 0x4000 in
    match Unix.read fd buf 0 (Bytes.length buf) with
    | n when n > 0 && n < Bytes.length buf ->
      feed (Bytes.sub_string buf 0 n);
      waiting t
    | _ ->
      set_tcp_eof t;
      true

(* ocaml-tls makes one record for each string it is given, so the iovecs are
   joined into strings of up to 16 KiB, the largest record. *)
let record_size = 0x4000

let coalesce iovecs =
  let rec fill chunk pos iovecs src_off =
    let size = Bytes.length chunk in
    match iovecs with
    | [] -> [], 0
    | _ when pos = size -> iovecs, src_off
    | { Ache.IOVec.buffer; off; len } :: rest ->
      let n = min (len - src_off) (size - pos) in
      Ache.Bigstring.unsafe_blit_to_bytes
        buffer
        ~src_off:(off + src_off)
        chunk
        ~dst_off:pos
        ~len:n;
      if src_off + n = len
      then fill chunk (pos + n) rest 0
      else iovecs, src_off + n
  in
  let rec chunks acc remaining iovecs src_off =
    if remaining = 0
    then List.rev acc
    else
      let chunk = Bytes.create (min record_size remaining) in
      let iovecs, src_off = fill chunk 0 iovecs src_off in
      chunks
        (Bytes.unsafe_to_string chunk :: acc)
        (remaining - Bytes.length chunk)
        iovecs
        src_off
  in
  let length = Ache.IOVec.lengthv iovecs in
  length, chunks [] length iovecs 0

let send t iovecs =
  if t.close_notify_sent
  then `Closed
  else
    let length, strings = coalesce iovecs in
    match Tls.Engine.send_application_data t.state strings with
    | None -> `Not_ready
    | Some (state, data) ->
      t.state <- state;
      `Records (length, data)

let close_notify t =
  if t.close_notify_sent
  then None
  else (
    t.close_notify_sent <- true;
    let state, data = Tls.Engine.send_close_notify t.state in
    t.state <- state;
    Some data)

let close_delimited (request : Ache.Request.t) (response : Ache.Response.t) =
  let request_method =
    match request.meth with
    | #Ache.Method.standard as meth -> meth
    | `Other _ -> `GET
  in
  match response.status, request_method with
  | `Switching_protocols, _ -> false
  | status, `CONNECT when Ache.Status.is_successful status -> false
  | _ -> Ache.Response.body_length ~request_method response = `Close_delimited

type peer =
  [ `Host of [ `host ] Domain_name.t
  | `Ip of Ipaddr.t
  | `Insecure_no_name_check
  ]

let client_config config = function
  | `Host host -> Tls.Config.peer config host
  | `Ip ip -> Tls.Config.ip config ip
  | `Insecure_no_name_check -> config
