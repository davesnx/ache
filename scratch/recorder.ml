type t =
  { mutable got : string
  ; mutable eof : bool
  }

let next_read_operation t = if t.eof then `Close else `Read

let read t bs ~off ~len =
  t.got <- t.got ^ Ache.Bigstring.substring bs ~off ~len;
  len

let read_eof t bs ~off ~len =
  t.eof <- true;
  read t bs ~off ~len

let yield_reader _ _ = ()
let next_write_operation _ = `Yield
let report_write_result _ _ = ()
let yield_writer _ _ = ()
let report_exn _ _ = ()
let is_closed _ = false
let shutdown _ = ()
