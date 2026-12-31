(* TCP input of a TLS session, given to the engine one complete record at a time
   (decision 0030). [Tls_session.feed_record] keeps no reference to the record
   and decrypts into the session's buffer, so records go to it from [input].
   While that data is not read, a record goes to [Tls_session.feed], which
   copies the data out: one over 2 KiB is copied into a reused buffer, where a
   fresh string would be allocated in the major heap. *)

(* The largest TLS 1.2 record: a 5-byte header and up to 2^14 + 2048 bytes (RFC
   5246 §6.2.3). *)
let size = 5 + 0x4000 + 0x800

(* A TLS 1.3 record: a 5-byte header and up to 2^14 + 256 bytes (RFC 8446 §5.2).
   No read is longer (decision 0030). *)
let read_size = 5 + 0x4000 + 0x100

(* The largest string of the minor heap: a [size] one for each connection is
   allocated in the major heap. *)
let small = 2040

type t =
  { mutable read : Ache.Bigstring.t
  ; mutable input : Bytes.t (* [small] bytes at first, then [size] *)
  ; mutable filled : int
  ; mutable spare : Bytes.t
  ; mutable responses : string list
  }

let create () =
  { read = Ache.Bigstring.empty
  ; input = Bytes.create small
  ; filled = 0
  ; spare = Bytes.empty
  ; responses = []
  }

(* A read of the TCP flow goes here, at offset 0, at most [read_size] bytes. The
   buffer comes from the domain's pool, and [received] gives it back. After a
   read that fails the connection keeps it. *)
let read_buffer t =
  if Ache.Bigstring.length t.read = 0
  then t.read <- Ache.Ache_private.Buffer_pool.take read_size;
  t.read

(* Makes room for [n] bytes after those in [input]; at most [room t]. *)
let reserve t n =
  if t.filled + n > Bytes.length t.input
  then (
    let input = Bytes.create size in
    Bytes.blit t.input 0 input 0 t.filled;
    t.input <- input)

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

let feed_record t session off len =
  if Tls_session.buffered session
  then Tls_session.feed session (record t off len)
  else
    Tls_session.feed_record session (Bytes.unsafe_to_string t.input) ~off ~len

let concat rev = String.concat "" (List.rev rev)

let responses t =
  match t.responses with
  | [] -> Ok None
  | rev ->
    t.responses <- [];
    Ok (Some (concat rev))

let fail t failure alert =
  let rev = alert :: t.responses in
  t.responses <- [];
  t.filled <- 0;
  Error (failure, concat rev)

let record_length t = 5 + Bytes.get_uint16_be t.input 3

(* The engine refuses a length over [size] as soon as it has the 5-byte header;
   it checks the content type and the version only on a complete record
   (tls/engine/reader.ml, [parse_record_off]). *)
let rec records t session off =
  let left = t.filled - off in
  let length =
    if left < 5 then 0 else 5 + Bytes.get_uint16_be t.input (off + 3)
  in
  let refused = length > size in
  if left < 5 || ((not refused) && left < length)
  then (
    if left > 0 && off > 0 then Bytes.blit t.input off t.input 0 left;
    t.filled <- left;
    Ok ())
  else
    let fed =
      if refused
      then Tls_session.feed session (Bytes.sub_string t.input off left)
      else feed_record t session off length
    and next = if refused then t.filled else off + length in
    match fed with
    | Ok None -> (records [@tailcall]) t session next
    | Ok (Some data) ->
      t.responses <- data :: t.responses;
      (records [@tailcall]) t session next
    | Error (failure, alert) -> fail t failure alert

(* The bytes of a read are added where [input] ends when the read returns: a
   client's read can wait while [poll] takes the bytes that came before. *)
let rec append t session src_off n =
  if n = 0
  then Ok ()
  else
    let k = Int.min n (room t) in
    reserve t k;
    Ache.Bigstring.unsafe_blit_to_bytes
      t.read
      ~src_off
      t.input
      ~dst_off:t.filled
      ~len:k;
    t.filled <- t.filled + k;
    match records t session 0 with
    | Ok () -> (append [@tailcall]) t session (src_off + k) (n - k)
    | Error _ as error -> error

let release_read t =
  let read = t.read in
  t.read <- Ache.Bigstring.empty;
  Ache.Ache_private.Buffer_pool.give read

(* [n] bytes were read into [read_buffer t], none at the end of the input. The
   responses of the records come back as one string, as from
   [Tls_session.feed]. *)
let received t session n =
  if
    t.filled = 0
    && n >= 5
    && 5
       + ((Char.code (Ache.Bigstring.unsafe_get t.read 3) lsl 8)
         lor Char.code (Ache.Bigstring.unsafe_get t.read 4))
       = n
  then (
    reserve t n;
    Ache.Bigstring.unsafe_blit_to_bytes
      t.read
      ~src_off:0
      t.input
      ~dst_off:0
      ~len:n;
    release_read t;
    feed_record t session 0 n)
  else
    let appended = append t session 0 n in
    release_read t;
    match appended with Ok () -> responses t | Error error -> Error error

(* Where a TCP read goes in a buffer of [len] bytes that is larger than a
   record, for [decrypt]: after room for the part of a record in [input]. *)
let in_place t ~len = if len - t.filled > read_size then Some t.filled else None

(* [n] bytes were read into [buffer] at [off + skip], where [skip] is what
   [in_place] gave before the read. Their records are decrypted into [buffer]
   from [off], never over bytes that are not decrypted yet. Returns the length
   of the data there. The session keeps the rest: [poll] can take bytes while
   the read waits, and then a record can hold more data than there is room
   for. *)
let decrypt t session buffer ~off ~skip n =
  let src_end = off + skip + n in
  let rec loop src dst =
    if src = src_end
    then dst - off, responses t
    else
      let wanted = if t.filled < 5 then 5 else record_length t in
      let k = Int.min (wanted - t.filled) (src_end - src) in
      reserve t k;
      Ache.Bigstring.unsafe_blit_to_bytes
        buffer
        ~src_off:src
        t.input
        ~dst_off:t.filled
        ~len:k;
      t.filled <- t.filled + k;
      match records t session 0 with
      | Error error -> dst - off, Error error
      | Ok () ->
        let src = src + k in
        let n =
          if Tls_session.buffered session
          then Tls_session.read session buffer ~off:dst ~len:(src - dst)
          else 0
        in
        (loop [@tailcall]) src (dst + n)
  in
  loop (off + skip) off

(* An idle client: read the bytes that wait, without blocking, as long as
   [ready] and the session is not [Tls_session.waiting]. *)
let rec poll t session ~ready ~feed fd =
  if (not (Tls_session.waiting session)) && ready ()
  then (
    reserve t (room t);
    match Unix.read fd t.input t.filled (room t) with
    | 0 -> Tls_session.set_tcp_eof session
    | n ->
      t.filled <- t.filled + n;
      feed
        (match records t session 0 with
        | Ok () -> responses t
        | Error error -> Error error);
      (poll [@tailcall]) t session ~ready ~feed fd)
