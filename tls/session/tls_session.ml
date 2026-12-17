exception Tls_failure of Tls.Engine.failure

let () =
  Printexc.register_printer (function
    | Tls_failure failure ->
      Some ("TLS failure: " ^ Tls.Engine.string_of_failure failure)
    | _ -> None)

type t =
  { mutable state : Tls.Engine.state
  ; plain : string Queue.t
  ; mutable plain_off : int
  ; mutable decrypted : Bytes.t
  ; mutable decrypted_off : int
  ; mutable decrypted_end : int
  ; mutable close_notify_received : bool
  ; mutable tcp_eof : bool
  ; mutable close_notify_sent : bool
  ; mutable failure : Tls.Engine.failure option
  }

let create state =
  { state
  ; plain = Queue.create ()
  ; plain_off = 0
  ; decrypted = Bytes.empty
  ; decrypted_off = 0
  ; decrypted_end = 0
  ; close_notify_received = false
  ; tcp_eof = false
  ; close_notify_sent = false
  ; failure = None
  }

let state t = t.state

let abort t =
  t.close_notify_sent <- true;
  t.tcp_eof <- true

let fail t failure response =
  abort t;
  t.failure <- Some failure;
  Error (failure, response)

(* Decisions 0030 and 0031: Tls keeps a reference to [raw] for a partial record,
   so callers must not write it again. *)
let feed t raw =
  match t.failure with
  | Some failure -> Error (failure, "")
  | None ->
    (match Tls.Engine.handle_tls t.state raw with
    | Ok (state, eof, `Response response, `Data data) ->
      t.state <- state;
      if Option.is_some eof then t.close_notify_received <- true;
      (match data with
      | Some data when String.length data > 0 -> Queue.push data t.plain
      | Some _ | None -> ());
      Ok response
    | Error (failure, `Response response) -> fail t failure response)

let buffered t =
  t.decrypted_off < t.decrypted_end || not (Queue.is_empty t.plain)

(* The largest payload of a TLS 1.2 record (RFC 5246 §6.2.3). *)
let max_payload = 0x4000 + 0x800

(* [Tls.Engine.handle_record] keeps no reference to [buf] or [decrypted]. *)
let feed_record t buf ~off ~len =
  if buffered t
  then invalid_arg "Tls_session.feed_record: decrypted data is not read yet";
  match t.failure with
  | Some failure -> Error (failure, "")
  | None ->
    let payload = len - Tls.Packet.record_header_size in
    if
      len > 0
      && String.get_uint8 buf off = 23
      && Bytes.length t.decrypted < payload
    then
      t.decrypted <-
        Bytes.create (if payload > 0x800 then max_payload else payload);
    (match Tls.Engine.handle_record t.state buf ~off ~len t.decrypted with
    | Ok (state, eof, `Response response, `Data n) ->
      t.state <- state;
      if Option.is_some eof then t.close_notify_received <- true;
      t.decrypted_off <- 0;
      t.decrypted_end <- n;
      Ok response
    | Error (failure, `Response response) -> fail t failure response)

let set_tcp_eof t = t.tcp_eof <- true
let ended t = t.close_notify_received || t.tcp_eof

let status t ~close_delimited =
  if (not (Queue.is_empty t.plain)) || t.decrypted_off < t.decrypted_end
  then `Data
  else if t.close_notify_received
  then `Eof
  else if t.tcp_eof
  then if close_delimited then `Truncated else `Eof
  else `Need_input

let read t buffer ~off ~len =
  if t.decrypted_off < t.decrypted_end
  then (
    let n = Int.min len (t.decrypted_end - t.decrypted_off) in
    Ache.Bigstring.blit_from_string
      (Bytes.unsafe_to_string t.decrypted)
      ~src_off:t.decrypted_off
      buffer
      ~dst_off:off
      ~len:n;
    t.decrypted_off <- t.decrypted_off + n;
    n)
  else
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
        then (scan [@tailcall]) 0 (rest ())
        else
          match chunk.[i] with
          | '\r' | '\n' -> (from [@tailcall]) (i + 1)
          | _ -> true
      in
      (from [@tailcall]) off
  in
  let rec scan_decrypted i =
    if i = t.decrypted_end
    then (scan [@tailcall]) t.plain_off (Queue.to_seq t.plain ())
    else
      match Bytes.get t.decrypted i with
      | '\r' | '\n' -> (scan_decrypted [@tailcall]) (i + 1)
      | _ -> true
  in
  scan_decrypted t.decrypted_off

let waiting t = ended t || has_response_byte t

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
    | { Ache.Iovec.buffer; off; len } :: rest ->
      let n = Int.min (len - src_off) (size - pos) in
      Ache.Bigstring.unsafe_blit_to_bytes
        buffer
        ~src_off:(off + src_off)
        chunk
        ~dst_off:pos
        ~len:n;
      if src_off + n = len
      then (fill [@tailcall]) chunk (pos + n) rest 0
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
      (chunks [@tailcall])
        (Bytes.unsafe_to_string chunk :: acc)
        kept
        free
        (remaining - Bytes.length chunk)
        iovecs
        src_off
  in
  chunks [] free free length iovecs 0

(* The pooled strings are written again after [send_application_data] returns:
   the engine ([encrypt_13_into], [encrypt_records], [encrypt]) reads each
   string before it returns, encrypting it in place of a copy or copying it with
   [Bytes.blit_string] or [String.sub], and keeps no reference to it. *)
let send_application_data t length iovecs =
  let pool = Domain.DLS.get pool in
  let strings, kept = coalesce (Atomic.exchange pool []) length iovecs in
  let sent = Tls.Engine.send_application_data t.state strings in
  Atomic.set pool kept;
  sent

let send t iovecs =
  if t.close_notify_sent
  then `Closed
  else
    let length = Ache.Iovec.lengthv iovecs in
    match send_application_data t length iovecs with
    | None -> `Not_ready
    | Some (state, data) ->
      t.state <- state;
      `Records (length, data)

(* [Atomic.exchange] empties the slot, as for [pool]; [send_into] does not yield
   between taking and giving back. *)
type staging =
  { data : Bytes.t
  ; wire : Bytes.t
  }

let no_staging = { data = Bytes.empty; wire = Bytes.empty }
let staging = Domain.DLS.new_key (fun () -> Atomic.make no_staging)

(* At most one record of data; with this room
   [Tls.Engine.send_application_data_into] fits the records of any cipher suite
   (engine.mli). *)
let record_room = record_size + 261

let send_into t iovecs buffer ~off ~len =
  if t.close_notify_sent
  then `Closed
  else (
    if len < record_room
    then invalid_arg "Tls_session.send_into: less than 2^14 + 261 bytes";
    let length = Int.min record_size (Ache.Iovec.lengthv iovecs) in
    if length = 0
    then `Records (0, 0)
    else
      let slot = Domain.DLS.get staging in
      let staged =
        match Atomic.exchange slot no_staging with
        | staged when staged != no_staging -> staged
        | _ ->
          { data = Bytes.create record_size; wire = Bytes.create record_room }
      in
      let { data; wire } = staged in
      let rec fill pos = function
        | { Ache.Iovec.buffer = src; off = src_off; len = src_len } :: rest
          when pos < length ->
          let n = Int.min src_len (length - pos) in
          Ache.Bigstring.unsafe_blit_to_bytes
            src
            ~src_off
            data
            ~dst_off:pos
            ~len:n;
          (fill [@tailcall]) (pos + n) rest
        | _ -> ()
      in
      fill 0 iovecs;
      let sent =
        Tls.Engine.send_application_data_into
          t.state
          (Bytes.unsafe_to_string data)
          ~off:0
          ~len:length
          wire
          0
      in
      let result =
        match sent with
        | None -> `Not_ready
        | Some (state, n) ->
          t.state <- state;
          Ache.Bigstring.blit_from_string
            (Bytes.unsafe_to_string wire)
            ~src_off:0
            buffer
            ~dst_off:off
            ~len:n;
          `Records (length, n)
      in
      Atomic.set slot staged;
      result)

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

let check_server_config ~caller config =
  if (Tls.Config.of_server config).zero_rtt <> 0l
  then
    invalid_arg
      (caller
      ^ ": zero_rtt must be 0: early data can be replayed and ache does not \
         check it")
