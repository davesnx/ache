(* TCP output of a TLS session: [Tls_session.send_into] encrypts the data into
   one buffer that the connection reuses (decision 0030). The caller holds the
   connection's writer slot from [encrypt] until the bytes are written. *)

(* A 64 KiB body and its head take 5 records: with 4, the end of the head went
   in a second TCP write, at 30 % more kernel instructions per response. *)
let max_records = 5

(* One record of up to 2^14 bytes of data, of any cipher suite. *)
let room = 0x4000 + 261

type t = { mutable buffer : Ache.Bigstring.t }

let create () = { buffer = Ache.Bigstring.empty }

(* The records that the last [encrypt] made start at offset 0. *)
let buffer t = t.buffer

(* [`Records (length, n)]: [length] bytes of [iovecs] are in [n] bytes of
   records. An empty write makes no record. *)
let encrypt t session iovecs =
  let length = Ache.IOVec.lengthv iovecs in
  let size =
    room * Int.min max_records (Int.max 1 ((length + 0x3fff) / 0x4000))
  in
  if Ache.Bigstring.length t.buffer < size
  then t.buffer <- Ache.Bigstring.create size;
  let rec fill iovecs pos taken =
    match
      Tls_session.send_into
        session
        iovecs
        t.buffer
        ~off:pos
        ~len:(Ache.Bigstring.length t.buffer - pos)
    with
    | (`Closed | `Not_ready) as refused ->
      if taken = 0 then refused else `Records (taken, pos)
    | `Records (n, written) ->
      let pos = pos + written
      and taken = taken + n in
      if taken < length && Ache.Bigstring.length t.buffer - pos >= room
      then fill (Ache.IOVec.shiftv iovecs n) pos taken
      else `Records (taken, pos)
  in
  fill iovecs 0 0
