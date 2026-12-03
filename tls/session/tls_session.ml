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

(* Decisions 0030 and 0031: Tls keeps a reference to [raw] for a partial record,
   so callers must not write it again. *)
let feed t raw =
  match Tls.Engine.handle_tls t.state raw with
  | Ok (state, eof, `Response response, `Data data) ->
    t.state <- state;
    if Option.is_some eof then t.close_notify_received <- true;
    (match data with
    | Some data when String.length data > 0 -> Queue.push data t.plain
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
  let n = Int.min len (String.length chunk - t.plain_off) in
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

let poll t ~ready ~feed fd =
  let buf = Bytes.create 0x4000 in
  let rec poll () =
    if (not (waiting t)) && ready ()
    then
      match Unix.read fd buf 0 (Bytes.length buf) with
      | 0 -> set_tcp_eof t
      | n ->
        feed (Bytes.sub_string buf 0 n);
        poll ()
  in
  poll ()

(* ocaml-tls makes one record for each string it is given, so the iovecs are
   joined into strings of up to 16 KiB, the largest record. *)
let record_size = 0x4000

(* [Atomic.exchange] empties the domain's slot, so a systhread that runs [send]
   at the same time makes its own buffers. *)
let pooled = 4
let pool = Domain.DLS.new_key (fun () -> Atomic.make [])

let coalesce free length iovecs =
  let rec fill chunk pos iovecs src_off =
    let size = Bytes.length chunk in
    match iovecs with
    | [] -> [], 0
    | _ when pos = size -> iovecs, src_off
    | { Ache.IOVec.buffer; off; len } :: rest ->
      let n = Int.min (len - src_off) (size - pos) in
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
  let rec chunks acc kept free remaining iovecs src_off =
    if remaining = 0
    then List.rev acc, kept
    else
      let chunk, kept, free =
        match free with
        | _ when remaining < record_size -> Bytes.create remaining, kept, free
        | chunk :: free -> chunk, kept, free
        | [] when List.length kept < pooled ->
          let chunk = Bytes.create record_size in
          chunk, chunk :: kept, []
        | [] -> Bytes.create record_size, kept, []
      in
      let iovecs, src_off = fill chunk 0 iovecs src_off in
      chunks
        (Bytes.unsafe_to_string chunk :: acc)
        kept
        free
        (remaining - Bytes.length chunk)
        iovecs
        src_off
  in
  chunks [] free free length iovecs 0

(* The pooled strings are written again after [send_application_data] returns:
   tls 2.1.5+copies (davesnx/ocaml-tls 5383176, engine.ml [encrypt_records_13],
   [encrypt_records], [encrypt]) copies each string with [Bytes.blit_string] or
   [String.sub] and keeps no reference to it. *)
let send_application_data t length iovecs =
  if length < record_size
  then
    let strings, _ = coalesce [] length iovecs in
    Tls.Engine.send_application_data t.state strings
  else
    let pool = Domain.DLS.get pool in
    let strings, kept = coalesce (Atomic.exchange pool []) length iovecs in
    let sent = Tls.Engine.send_application_data t.state strings in
    Atomic.set pool kept;
    sent

let send t iovecs =
  if t.close_notify_sent
  then `Closed
  else
    let length = Ache.IOVec.lengthv iovecs in
    match send_application_data t length iovecs with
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
