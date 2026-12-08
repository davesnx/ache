type timeouts =
  { idle : float option
  ; head : float option
  ; body : float option
  ; write : float option
  ; close : float option
  }

type reuse =
  { until : float -> float
  ; close : unit -> unit
  }

type peer =
  | Server of Server_connection.t
  | Client of reuse option

(* Constant constructors only: setting one is a plain store. *)
type input =
  | Between_reads
  | Waiting_untimed
  | Waiting_idle
  | Waiting_head
  | Waiting_body
  | Waiting_close
  | Lingering
  | Receive_shut

type output =
  | Quiet
  | Write_clock
  | Send_shut

(* Floats only, so that setting one does not allocate. [Float.infinity] is no
   limit, or no deadline. *)
type limits =
  { idle : float
  ; between_requests : float
  ; head : float
  ; body : float
  ; write : float
  ; close : float
  ; linger : float
  ; shortest_read : float
  }

type clocks =
  { mutable now : float
  ; mutable read : float
  ; mutable write : float
  ; mutable head : float
  ; mutable close : float
  ; mutable body_spent : float
  ; mutable body_bytes : float
  ; mutable write_spent : float
  }

type t =
  { peer : peer
  ; limits : limits
  ; clocks : clocks
  ; mutable input : input
  ; mutable output : output
  ; mutable written : int
  }

type action =
  | Keep_waiting
  | Drop_input
  | Shut_receive
  | Abort

(* A phase that applies again while a read waits without a deadline starts to
   count at most this much later. *)
let recheck = 1.0
let progress_bytes = Server_timeouts.progress_bytes

let check ~caller ({ idle; head; body; write; close } : timeouts) =
  let check = Server_timeouts.check ~caller in
  check "idle_timeout" idle;
  check "head_timeout" head;
  check "body_timeout" body;
  check "write_timeout" write;
  check "close_timeout" close

let clocks () =
  { now = 0.
  ; read = Float.infinity
  ; write = Float.infinity
  ; head = Float.infinity
  ; close = Float.infinity
  ; body_spent = 0.
  ; body_bytes = 0.
  ; write_spent = 0.
  }

let restart_body c =
  c.body_spent <- 0.;
  c.body_bytes <- 0.

let limits ({ idle; head; body; write; close } : timeouts) =
  let limit = Option.value ~default:Float.infinity in
  { idle = limit idle
  ; between_requests =
      (* A client that trusts the [Keep-Alive] hint must not write into a
         connection that is closing. *)
      (if Option.is_some (Server_timeouts.keep_alive idle)
       then limit idle +. 1.
       else limit idle)
  ; head = limit head
  ; body = limit body
  ; write = limit write
  ; close = limit close
  ; linger =
      Option.value idle ~default:Server_timeouts.linger_without_idle_timeout
  ; shortest_read =
      Float.min
        (Float.min (limit idle) (limit head))
        (Float.min (limit body) (limit close))
  }

let make peer limits clocks =
  { peer; limits; clocks; input = Between_reads; output = Quiet; written = 0 }

let request_starts c =
  c.head <- Float.infinity;
  restart_body c

let server limits clocks connection = make (Server connection) limits clocks

let no_limits =
  { idle = Float.infinity
  ; between_requests = Float.infinity
  ; head = Float.infinity
  ; body = Float.infinity
  ; write = Float.infinity
  ; close = Float.infinity
  ; linger = Float.infinity
  ; shortest_read = Float.infinity
  }

let reuse_limits = { no_limits with shortest_read = 0. }

let client ?reuse () =
  make
    (Client reuse)
    (if Option.is_some reuse then reuse_limits else no_limits)
    (clocks ())

let[@inline] timed t = t.limits.shortest_read < Float.infinity
let[@inline] input t = t.input
let[@inline] read_deadline t = t.clocks.read
let[@inline] write_deadline t = t.clocks.write

let[@inline] next t =
  if t.clocks.read < t.clocks.write then t.clocks.read else t.clocks.write

let waiting t =
  match t.input with
  | Waiting_untimed | Waiting_idle | Waiting_head | Waiting_body | Waiting_close
    ->
    true
  | Between_reads | Lingering | Receive_shut -> false

let span (limits : limits) = function
  | Waiting_idle -> limits.between_requests
  | Waiting_head -> limits.head
  | Waiting_body -> limits.body
  | Waiting_close -> limits.close
  | Lingering -> limits.linger
  | Between_reads | Waiting_untimed | Receive_shut -> recheck

let start_close t =
  let c = t.clocks in
  if c.close = Float.infinity then c.close <- c.now +. t.limits.close

(* A read waits from [now] on: the deadline of the phase that the core is in. *)
let wait t =
  let c = t.clocks in
  match t.peer with
  | Client None ->
    c.read <- Float.infinity;
    t.input <- Waiting_untimed
  | Client (Some reuse) ->
    c.read <- reuse.until c.now;
    t.input <- Waiting_idle
  | Server connection ->
    (match Server_connection.read_timeout connection with
    | Some (`Head, _) ->
      if c.head = Float.infinity then c.head <- c.now +. t.limits.head;
      c.read <- c.head;
      t.input <- Waiting_head
    | Some (`Idle, _) ->
      c.head <- Float.infinity;
      c.read <-
        (c.now
        +.
        match Server_connection.upgrade_state connection with
        | `None -> t.limits.between_requests
        | `Websocket | `Other -> t.limits.idle);
      t.input <- Waiting_idle
    | Some (`Body, _) ->
      c.head <- Float.infinity;
      c.read <- c.now +. t.limits.body -. c.body_spent;
      t.input <- Waiting_body
    | Some (`Close, _) ->
      c.head <- Float.infinity;
      start_close t;
      c.read <- c.close;
      t.input <- Waiting_close
    | None ->
      c.head <- Float.infinity;
      c.read <- Float.infinity;
      t.input <- Waiting_untimed)

(* The body clock counts only the time that a read waits for body bytes. *)
let stop_waiting t =
  let c = t.clocks in
  if t.input = Waiting_body && c.read < Float.infinity
  then c.body_spent <- t.limits.body -. (c.read -. c.now);
  t.input <- Between_reads;
  c.read <- Float.infinity

(* The action of the phase that the deadline was for, if the core is still in
   it. *)
let due t =
  match t.peer, t.input with
  | Client (Some reuse), Waiting_idle ->
    if reuse.until t.clocks.now <= t.clocks.now then Some reuse.close else None
  | Server connection, input ->
    (match Server_connection.read_timeout connection, input with
    | Some (`Idle, action), Waiting_idle
    | Some (`Head, action), Waiting_head
    | Some (`Body, action), Waiting_body
    | Some (`Close, action), Waiting_close ->
      Some action
    | (Some ((`Idle | `Head | `Body | `Close), _) | None), _ -> None)
  | Client _, _ -> None

let lingers t =
  match t.peer with
  | Server connection -> Server_connection.lingers connection
  | Client _ -> true

(* The time limit of a linger counts from the end of the output. *)
let start_linger t =
  if t.output = Send_shut then t.clocks.read <- t.clocks.now +. t.limits.linger

let stop_reading t =
  if t.input <> Receive_shut && lingers t
  then (
    t.input <- Lingering;
    start_linger t;
    Drop_input)
  else Shut_receive

(* No read waits any more, and its deadline passed: whether the action ran. *)
let expire_read t =
  let action = due t in
  stop_waiting t;
  match action with
  | Some action ->
    action ();
    true
  | None -> false

let read_starts t =
  if t.input = Receive_shut || t.input = Lingering
  then true
  else if not (timed t)
  then (
    t.input <- Waiting_untimed;
    true)
  else (
    wait t;
    t.clocks.read > t.clocks.now || not (expire_read t))

let[@inline] read_starts t ~now =
  t.clocks.now <- now;
  read_starts t

let count_body t n =
  let c = t.clocks in
  c.body_bytes <- c.body_bytes +. float n;
  if c.body_bytes >= float progress_bytes then restart_body c

let received t n =
  let c = t.clocks in
  if t.input = Lingering || t.input = Receive_shut
  then false
  else
    let body = t.input = Waiting_body in
    let late = c.read <= c.now && expire_read t in
    if not late then stop_waiting t;
    if body && not late then count_body t n;
    not late

let received_in_time = received

let[@inline] received t ~now n =
  t.clocks.now <- now;
  received t n

let clock_runs t =
  t.clocks.head < Float.infinity || t.clocks.close < Float.infinity

let received_at_once t ~body n = if body then count_body t n

let read_failed t =
  if waiting t then stop_waiting t;
  t.input <> Lingering

let read_closes t ~now =
  match t.input with
  | Receive_shut -> false
  | Lingering ->
    t.clocks.now <- now ();
    t.clocks.read > t.clocks.now
  | Between_reads | Waiting_untimed | Waiting_idle | Waiting_head | Waiting_body
  | Waiting_close ->
    lingers t
    &&
    (t.clocks.now <- now ();
     t.input <- Lingering;
     start_linger t;
     true)

let shut_receive t =
  t.input <> Receive_shut
  &&
  (t.input <- Receive_shut;
   t.clocks.read <- Float.infinity;
   true)

let restart_write t =
  t.written <- 0;
  t.clocks.write_spent <- 0.

let stop_write_clock t =
  if t.output = Write_clock
  then (
    t.output <- Quiet;
    t.clocks.write <- Float.infinity;
    restart_write t)
  else if t.clocks.write_spent > 0.
  then restart_write t

let[@inline] write_clock_stopped t =
  t.output = Quiet && t.limits.write < Float.infinity

let[@inline] start_write_clock t ~now =
  t.output <- Write_clock;
  t.clocks.write <- now +. t.limits.write -. t.clocks.write_spent

let[@inline] write_clock_runs t = t.output = Write_clock

let count_written t n =
  t.written <- t.written + n;
  if t.written >= progress_bytes then restart_write t

let[@inline] written_at_once t n =
  if t.clocks.write_spent > 0. then count_written t n

let written t n =
  let c = t.clocks in
  c.write_spent <- t.limits.write -. (c.write -. c.now);
  t.output <- Quiet;
  c.write <- Float.infinity;
  if c.write_spent > 0. then count_written t n else restart_write t

let[@inline] written t ~now n =
  t.clocks.now <- now;
  written t n

let shut_send t ~now =
  t.output <> Send_shut
  &&
  (t.output <- Send_shut;
   t.clocks.write <- Float.infinity;
   if t.input = Lingering
   then (
     t.clocks.now <- now ();
     start_linger t);
   true)

let expired t ~now =
  let c = t.clocks in
  c.now <- now;
  if c.write <= now
  then (
    c.write <- Float.infinity;
    Abort)
  else if c.read > now
  then Keep_waiting
  else if t.input = Lingering
  then Shut_receive
  else
    match due t with
    | Some action ->
      stop_waiting t;
      (* The action may wait: what a read returns meanwhile is late. *)
      t.input <- Lingering;
      action ();
      stop_reading t
    | None ->
      stop_waiting t;
      wait t;
      (* Not the deadline of the phase, which may have no limit. *)
      if c.read = Float.infinity
      then (
        t.input <- Waiting_untimed;
        c.read <- now +. recheck);
      Keep_waiting

let close_phase t =
  match t.peer with
  | Client _ -> false
  | Server connection ->
    (match Server_connection.read_timeout connection with
    | Some (`Close, _) -> true
    | Some ((`Idle | `Head | `Body), _) | None -> false)

let phase_changed t =
  match t.peer with
  | Client _ -> false
  | Server connection ->
    (t.input = Waiting_untimed
    && timed t
    && Option.is_some (Server_connection.read_timeout connection))
    || (t.limits.close < Float.infinity
       && t.clocks.close = Float.infinity
       &&
         (match Server_connection.upgrade_state connection with
         | `None | `Other -> false
         | `Websocket -> close_phase t))

let changed t ~now =
  t.clocks.now <- now;
  if close_phase t then start_close t;
  match t.peer with
  | Server connection when waiting t ->
    (match Server_connection.next_read_operation connection with
    | `Close ->
      stop_waiting t;
      stop_reading t
    | `Read | `Yield ->
      if timed t
      then (
        stop_waiting t;
        wait t);
      Keep_waiting)
  | Server _ | Client _ -> Keep_waiting

let drain t ~now =
  match t.peer with
  | Server connection ->
    Server_connection.drain connection;
    changed t ~now
  | Client _ -> Keep_waiting
