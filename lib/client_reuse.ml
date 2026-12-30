module Upgradable = Runtime.Upgradable
module Buffer = Runtime.Buffer

type t =
  { connection : Client_connection.t
  ; runtime : Upgradable.t
  ; read_buffer : Buffer.t
  ; input_waiting : unit -> bool
  ; close : Upgradable.t -> unit
  ; mutable deadline : float option
  ; upgraded : bool ref
  }

let create ~config ~input_waiting ~close =
  let connection = Client_connection.create ~config () in
  let upgraded = ref false in
  { connection
  ; runtime =
      Upgradable.create (Runtime.make (module Client_connection) connection)
  ; read_buffer =
      Buffer.acquire
        ~expected:(fun () ->
          if !upgraded
          then -1
          else Client_connection.expected_body_bytes connection)
        config.Config.read_buffer_size
  ; input_waiting
  ; close
  ; deadline = None
  ; upgraded
  }

let runtime t = t.runtime
let read_buffer t = t.read_buffer
let close t = t.close t.runtime
let is_waiting t = Client_connection.is_waiting t.connection

let upgrade t impl =
  t.upgraded := true;
  t.deadline <- None;
  Upgradable.upgrade t.runtime impl

let write_failed t =
  if not !(t.upgraded)
  then Client_connection.report_write_result t.connection `Closed

(* The input of an upgraded connection may still hold the read buffer. *)
let release t =
  if not !(t.upgraded) then Buffer.release t.read_buffer;
  Client_connection.release t.connection

(* After an upgrade the writes are those of the application. *)
let write_calls_back t =
  !(t.upgraded)
  || Client_connection.is_closed t.connection
  || Client_connection.write_calls_back t.connection

let[@inline] until t ~now =
  if !(t.upgraded) || not (is_waiting t)
  then Float.infinity
  else
    match Client_connection.reuse_timeout t.connection, t.deadline with
    | None, _ -> Float.infinity
    | Some _, Some deadline -> deadline
    | Some seconds, None ->
      let deadline = now +. seconds in
      t.deadline <- Some deadline;
      deadline

let expired t ~now =
  match t.deadline with Some deadline -> deadline <= now () | None -> false

(* Response bytes that wait on an idle connection would be taken as the response
   to the next request (undici GHSA-35p6-xmwp-9g52). *)
let has_stray_input t =
  let { Buffer.buffer; off; len; consuming; _ } = t.read_buffer in
  is_waiting t
  && (((not consuming)
      && Client_connection.has_response_byte buffer off (off + len))
     || t.input_waiting ())

let request
      t
      ~now
      ?flush_headers_immediately
      request
      ~error_handler
      ~response_handler
  =
  if expired t ~now || has_stray_input t then close t;
  t.deadline <- None;
  Client_connection.request
    t.connection
    ?flush_headers_immediately
    request
    ~error_handler
    ~response_handler
