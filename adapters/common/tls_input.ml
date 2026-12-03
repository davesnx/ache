(* TCP input of a TLS session, given to the engine one complete record at a
   time. Tls.Engine.handle_tls keeps the string it is given only when it ends
   inside a record (decision 0030); every record it handles is copied out. So
   complete records over 2 KiB share one reused buffer, where a fresh string per
   read would be allocated in the major heap. *)

(* The largest TLS 1.2 record: a 5-byte header and up to 2^14 + 2048 bytes (RFC
   5246 §6.2.3). *)
let size = 5 + 0x4000 + 0x800

(* A TLS 1.3 record: a 5-byte header and up to 2^14 + 256 bytes (RFC 8446 §5.2).
   No read is longer (decision 0030). *)
let read_size = 5 + 0x4000 + 0x100

type t =
  { read : Ache.Bigstring.t
  ; input : Bytes.t
  ; mutable filled : int
  ; mutable spare : Bytes.t
  }

let create () =
  { read = Ache.Bigstring.create read_size
  ; input = Bytes.create size
  ; filled = 0
  ; spare = Bytes.empty
  }

(* A read of the TCP flow goes here, at offset 0, at most [read_size] bytes. *)
let read_buffer t = t.read

(* Room in [input]: at most [read_size] bytes buffered, unless a TLS 1.2 record
   is larger. *)
let room t =
  if t.filled < read_size then read_size - t.filled else size - t.filled

let spare t len =
  if Bytes.length t.spare <> len then t.spare <- Bytes.create len;
  t.spare

let record t off len =
  if len <= 0x800
  then Bytes.sub_string t.input off len
  else
    let spare = spare t len in
    Bytes.blit t.input off spare 0 len;
    Bytes.unsafe_to_string spare

let merge result next =
  match result, next with
  | Ok None, next -> next
  | Ok (Some _), Ok None -> result
  | Ok (Some a), Ok (Some b) -> Ok (Some (a ^ b))
  | Ok (Some a), Error (failure, alert) -> Error (failure, a ^ alert)
  | Error _, _ -> result

let rec records t session off result =
  let left = t.filled - off in
  let length =
    if left < 5 then 0 else 5 + Bytes.get_uint16_be t.input (off + 3)
  in
  if left < 5 || (length <= size && left < length)
  then (
    if left > 0 && off > 0 then Bytes.blit t.input off t.input 0 left;
    t.filled <- left;
    result)
  else
    let raw =
      if length > size
      then Bytes.sub_string t.input off left
      else record t off length
    in
    let off = if length > size then t.filled else off + length in
    let next = Tls_session.feed session raw in
    match match result with Ok None -> next | _ -> merge result next with
    | Ok _ as result -> records t session off result
    | Error _ as result ->
      t.filled <- 0;
      result

(* The bytes of a read are added where [input] ends when the read returns: a
   client's read can wait while [poll] takes the bytes that came before. *)
let rec append t session src_off n result =
  if n = 0
  then result
  else
    let k = Int.min n (room t) in
    Ache.Bigstring.unsafe_blit_to_bytes
      t.read
      ~src_off
      t.input
      ~dst_off:t.filled
      ~len:k;
    t.filled <- t.filled + k;
    match records t session 0 result with
    | Ok _ as result -> append t session (src_off + k) (n - k) result
    | Error _ as result -> result

(* [n] bytes were read into [read_buffer t]. The responses of the records come
   back as one string, as from [Tls_session.feed]. *)
let received t session n =
  if
    t.filled = 0
    && n >= 5
    && 5
       + ((Char.code (Ache.Bigstring.unsafe_get t.read 3) lsl 8)
         lor Char.code (Ache.Bigstring.unsafe_get t.read 4))
       = n
  then
    Tls_session.feed
      session
      (if n <= 0x800
       then Ache.Bigstring.substring t.read ~off:0 ~len:n
       else
         let spare = spare t n in
         Ache.Bigstring.unsafe_blit_to_bytes
           t.read
           ~src_off:0
           spare
           ~dst_off:0
           ~len:n;
         Bytes.unsafe_to_string spare)
  else append t session 0 n (Ok None)

(* An idle client: read the bytes that wait, without blocking, as long as
   [ready] and the session is not [Tls_session.waiting]. *)
let rec poll t session ~ready ~feed fd =
  if (not (Tls_session.waiting session)) && ready ()
  then
    match Unix.read fd t.input t.filled (room t) with
    | 0 -> Tls_session.set_tcp_eof session
    | n ->
      t.filled <- t.filled + n;
      feed (records t session 0 (Ok None));
      poll t session ~ready ~feed fd
