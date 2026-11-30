(* [current] stays referenced until the next chunk replaces it: dropping it at
   once raised major collections per 64 KiB TLS echo by a third. *)
type t =
  { mutable state : Tls.Engine.state
  ; mutable current : string
  ; mutable current_off : int
  ; pending : string Queue.t
  ; mutable close_notify_received : bool
  ; mutable tcp_eof : bool
  ; mutable close_notify_sent : bool
  }

let create state =
  { state
  ; current = ""
  ; current_off = 0
  ; pending = Queue.create ()
  ; close_notify_received = false
  ; tcp_eof = false
  ; close_notify_sent = false
  }

let state t = t.state

let push t data =
  if t.current_off = String.length t.current && Queue.is_empty t.pending
  then (
    t.current <- data;
    t.current_off <- 0)
  else Queue.push data t.pending

let feed t raw =
  match Tls.Engine.handle_tls t.state raw with
  | Ok (state, eof, `Response response, `Data data) ->
    t.state <- state;
    if Option.is_some eof then t.close_notify_received <- true;
    Option.iter (fun data -> if data <> "" then push t data) data;
    Ok response
  | Error (failure, `Response response) -> Error (failure, response)

let set_tcp_eof t = t.tcp_eof <- true
let ended t = t.close_notify_received || t.tcp_eof

let rec read t buffer ~off ~len ~close_delimited =
  let available = String.length t.current - t.current_off in
  if available > 0
  then (
    let n = min len available in
    Ache.Bigstring.blit_from_string
      t.current
      ~src_off:t.current_off
      buffer
      ~dst_off:off
      ~len:n;
    t.current_off <- t.current_off + n;
    `Data n)
  else
    match Queue.take_opt t.pending with
    | Some chunk ->
      t.current <- chunk;
      t.current_off <- 0;
      read t buffer ~off ~len ~close_delimited
    | None ->
      if t.close_notify_received
      then `Eof
      else if t.tcp_eof
      then if close_delimited then `Truncated else `Eof
      else `Need_input

let has_response_byte t =
  let rec from chunk i =
    i < String.length chunk
    && match chunk.[i] with '\r' | '\n' -> from chunk (i + 1) | _ -> true
  in
  from t.current t.current_off
  || Queue.fold (fun found chunk -> found || from chunk 0) false t.pending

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
