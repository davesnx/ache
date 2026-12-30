open Ache

type mode =
  | Deferred
  | Sync

type t =
  { conn : Server_connection.t
  ; mode : mode
  ; mutable input : string list
  ; mutable pending : string
  ; mutable eof_after_input : bool
  ; out : Stdlib.Buffer.t
  ; mutable writes : int
  ; mutable read_state : [ `Read | `Yield | `Close | `Idle ]
  ; mutable write_state : [ `Yield | `Close | `Idle ]
  ; queue : (unit -> unit) Queue.t
  ; mutable log : string list
  ; mutable exns : string list
  ; mutable reads_without_progress : int
  }

let log t s = t.log <- s :: t.log

let iovecs_to_string iovecs =
  let b = Stdlib.Buffer.create 64 in
  List.iter
    (fun { IOVec.buffer; off; len } ->
       Stdlib.Buffer.add_string b (Bigstring.substring buffer ~off ~len))
    iovecs;
  Stdlib.Buffer.contents b

let schedule t f =
  match t.mode with Sync -> f () | Deferred -> Queue.push f t.queue

let resume_after_exn = ref false

let read_step_ref = ref (fun (_ : t) -> ())
let write_step_ref = ref (fun (_ : t) -> ())

let rec guard t where f =
  try f () with
  | exn ->
    t.exns <- Printf.sprintf "%s: %s" where (Printexc.to_string exn) :: t.exns;
    (try Server_connection.report_exn t.conn exn with
     | exn ->
       t.exns <-
         Printf.sprintf "report_exn: %s" (Printexc.to_string exn) :: t.exns);
    if !resume_after_exn
    then
      match where with
      | "write" -> schedule t (fun () -> guard t "write" (fun () -> !write_step_ref t))
      | _ -> schedule t (fun () -> guard t "read" (fun () -> !read_step_ref t))

let rec read_step t =
  match Server_connection.next_read_operation t.conn with
  | `Read ->
    t.read_state <- `Read;
    (match t.input with
     | chunk :: rest ->
       t.input <- rest;
       t.pending <- t.pending ^ chunk;
       feed t
     | [] when t.eof_after_input ->
       t.eof_after_input <- false;
       let bs =
         Bigstring.of_string t.pending ~off:0 ~len:(String.length t.pending)
       in
       let n =
         Server_connection.read_eof t.conn bs ~off:0 ~len:(String.length t.pending)
       in
       t.pending <- String.sub t.pending n (String.length t.pending - n);
       schedule t (fun () -> guard t "read" (fun () -> read_step t))
     | [] ->
       if t.pending <> "" then feed t else ())
  | `Yield ->
    t.read_state <- `Yield;
    Server_connection.yield_reader t.conn (fun () ->
      t.read_state <- `Idle;
      schedule t (fun () -> guard t "read" (fun () -> read_step t)))
  | `Close -> t.read_state <- `Close

and feed t =
  let len = String.length t.pending in
  let bs = Bigstring.of_string t.pending ~off:0 ~len in
  let n = Server_connection.read t.conn bs ~off:0 ~len in
  t.pending <- String.sub t.pending n (len - n);
  if n = 0 && t.input = [] then t.reads_without_progress <- t.reads_without_progress + 1;
  if t.reads_without_progress < 5
  then schedule t (fun () -> guard t "read" (fun () -> read_step t))

let stall_writes = ref false
let stalled = ref 0

let rec write_step t =
  match Server_connection.next_write_operation t.conn with
  | `Write iovecs when !stall_writes ->
    stalled := IOVec.lengthv iovecs
  | `Write iovecs ->
    let s = iovecs_to_string iovecs in
    Stdlib.Buffer.add_string t.out s;
    t.writes <- t.writes + 1;
    Server_connection.report_write_result t.conn (`Ok (String.length s));
    schedule t (fun () -> guard t "write" (fun () -> write_step t))
  | `Yield ->
    t.write_state <- `Yield;
    Server_connection.yield_writer t.conn (fun () ->
      t.write_state <- `Idle;
      schedule t (fun () -> guard t "write" (fun () -> write_step t)))
  | `Close _ -> t.write_state <- `Close

let () = ignore ()

let create ?(mode = Deferred) ?config ?error_handler handler =
  let conn = Server_connection.create ?config ?error_handler handler in
  { conn
  ; mode
  ; input = []
  ; pending = ""
  ; eof_after_input = false
  ; out = Stdlib.Buffer.create 256
  ; writes = 0
  ; read_state = `Idle
  ; write_state = `Idle
  ; queue = Queue.create ()
  ; log = []
  ; exns = []
  ; reads_without_progress = 0
  }

let () =
  read_step_ref := read_step;
  write_step_ref := write_step

let run_queue t =
  let steps = ref 0 in
  while (not (Queue.is_empty t.queue)) && !steps < 100_000 do
    incr steps;
    (Queue.pop t.queue) ()
  done

let start t =
  schedule t (fun () -> guard t "read" (fun () -> read_step t));
  schedule t (fun () -> guard t "write" (fun () -> write_step t));
  run_queue t

let push ?(eof = false) t chunks =
  t.input <- t.input @ chunks;
  t.eof_after_input <- eof;
  (match t.read_state with
   | `Read -> schedule t (fun () -> guard t "read" (fun () -> read_step t))
   | _ -> ());
  run_queue t

let st_r = function
  | `Read -> "Read"
  | `Yield -> "Yield"
  | `Close -> "Close"
  | `Idle -> "Idle"

let st_w = function `Yield -> "Yield" | `Close -> "Close" | `Idle -> "Idle"

let report name t =
  Printf.printf
    "== %s\n  output (%d writes): %S\n  reader: %s  writer: %s  closed: %b\n"
    name
    t.writes
    (Stdlib.Buffer.contents t.out)
    (st_r t.read_state)
    (st_w t.write_state)
    (Server_connection.is_closed t.conn);
  List.iter (Printf.printf "  exn: %s\n") (List.rev t.exns);
  List.iter (Printf.printf "  log: %s\n") (List.rev t.log)
