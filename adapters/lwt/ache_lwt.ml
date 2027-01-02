(*----------------------------------------------------------------------------
  Copyright (c) 2018 Inhabited Type LLC. Copyright (c) 2018 Anton Bachin
  Copyright (c) 2019-2020 António Nuno Monteiro

  All rights reserved.

  Redistribution and use in source and binary forms, with or without
  modification, are permitted provided that the following conditions are met:

  1. Redistributions of source code must retain the above copyright notice, this
  list of conditions and the following disclaimer.

  2. Redistributions in binary form must reproduce the above copyright notice,
  this list of conditions and the following disclaimer in the documentation
  and/or other materials provided with the distribution.

  3. Neither the name of the author nor the names of his contributors may be
  used to endorse or promote products derived from this software without
  specific prior written permission.

  THIS SOFTWARE IS PROVIDED BY THE CONTRIBUTORS ``AS IS'' AND ANY EXPRESS OR
  IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE IMPLIED WARRANTIES OF
  MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO
  EVENT SHALL THE AUTHORS OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT,
  INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT
  LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
  PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF
  LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING
  NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE,
  EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
  ----------------------------------------------------------------------------*)

open Lwt.Infix
include Ache_lwt_intf
module Buffer = Ache.Ache_private.Runtime.Buffer
module Upgradable = Ache.Ache_private.Runtime.Upgradable
module Lifecycle = Ache.Ache_private.Lifecycle

module IO_loop = struct
  (* Ends a read that waits, without reading the socket: the read loop goes on
     without its bytes. *)
  exception Interrupted

  (* The read of the read loop. A timer or a drain ends a read that waits with
     [interrupt]; the socket read stays, as [left]. The read loop has at most
     one socket read at a time: its result goes to [reading] while that waits,
     else to [left]. *)
  type reader =
    { mutable reading : int Lwt.t
    ; mutable resolver : int Lwt.u
    ; (* The socket read of an interrupted read, until the read loop or the
         linger takes it. It may have ended. *)
      mutable left : (int Lwt.t * int Lwt.u) option
    ; (* The result of the socket read goes where the read loop or the linger
         waits for it: [resume] and [interrupt] move the socket read between
         [reading] and [left]. *)
      finish : int -> unit
    ; fail : exn -> unit
    }

  let auto_pause us =
    let now () = int_of_float (Ache.Ache_private.Clock.monotonic () *. 1e6) in
    let limit = ref (now () + us) in
    fun () ->
      let now = now () in
      if now >= !limit
      then (
        limit := now + us;
        Lwt.pause ())
      else Lwt.return_unit

  let pause = auto_pause 25
  let body_pause = auto_pause 500

  let finish r n =
    if Lwt.is_sleeping r.reading
    then Lwt.wakeup_later r.resolver n
    else
      match r.left with
      | Some (left, u) when Lwt.is_sleeping left -> Lwt.wakeup_later u n
      | Some _ | None -> ()

  let fail r exn =
    if Lwt.is_sleeping r.reading
    then Lwt.wakeup_later_exn r.resolver exn
    else
      match r.left with
      | Some (left, u) when Lwt.is_sleeping left -> Lwt.wakeup_later_exn u exn
      | Some _ | None -> ()

  let no_resolver = snd (Lwt.wait ())
  let read_nothing = Lwt.return 0

  let reader () =
    let rec r =
      { reading = read_nothing
      ; resolver = no_resolver
      ; left = None
      ; finish = (fun n -> finish r n)
      ; fail = (fun exn -> fail r exn)
      }
    in
    r

  (* A runtime and the hooks of its adapter around the loops of a connection. *)
  module type HOOKS = sig
    include Ache.Runtime.ENGINE

    val reader : t -> reader
    val life : t -> Lifecycle.t
    val now : t -> unit -> float

    (* [Lifecycle.read_starts] and [Lifecycle.received], with the time. *)
    val read_starts : t -> bool
    val received : t -> int -> bool

    (* A read waits: sets the timer of its deadline. *)
    val arm : t -> unit
    val act : t -> Lifecycle.action -> unit

    (* The read returned without a wait. *)
    val pause : t -> unit Lwt.t

    (* Closes the socket, the first time. Does not fail. *)
    val close : t -> unit Lwt.t
    val on_write_failure : t -> unit

    (* [false]: the connection does not linger, and its write loop does not shut
       the send side. *)
    val half_closes : bool
    val failed : t -> exn -> unit
    val release : t -> Buffer.t -> unit

    val writev :
       t
      -> Ache.Bigstring.t Ache.Iovec.t list
      -> [ `Closed | `Ok of int ] Lwt.t
  end

  let interrupt r exn =
    if Lwt.is_sleeping r.reading
    then (
      r.left <- Some (Lwt.wait ());
      Lwt.wakeup_later_exn r.resolver exn)

  (* Takes the socket read of an interrupted read as the next read of the read
     loop. One that still waits becomes [reading], which [interrupt] ends and
     the timers watch. One that ended while the loop yielded gives its result
     (its bytes are already in the read buffer). *)
  let resume r =
    match r.left with
    | None -> None
    | Some (left, u) ->
      r.left <- None;
      if Lwt.is_sleeping left
      then (
        r.reading <- left;
        r.resolver <- u);
      Some left

  let close_once close socket =
    let closing = ref None in
    fun () ->
      match !closing with
      | Some closing -> closing
      | None ->
        let p, resolve = Lwt.wait () in
        closing := Some p;
        let finished () = Lwt.wakeup_later resolve () in
        (match close socket with
        | result -> Lwt.on_termination result finished
        | exception _ -> finished ());
        p

  (* The state of the two loops of a connection. They run on callbacks, which
     are made once, with the state. *)
  type ('t, 'fd) loop =
    { io : (module IO with type socket = 'fd)
    ; hooks : (module HOOKS with type t = 't)
    ; t : 't
    ; socket : 'fd
    ; read_buffer : Buffer.t
    ; (* The socket closes when both loops have exited, or at once when one
         fails. *)
      mutable read_loop_exited : bool
    ; mutable write_loop_exited : bool
    ; mutable in_flight : int
    ; mutable released : bool
    ; (* The last write completed without a wait, and the write loop has not
         yielded since. *)
      mutable wrote_at_once : bool
    ; read_loop : unit -> unit
    ; read_into :
        Ache.Bigstring.t -> off:int -> len:int -> (int -> unit) -> unit
    ; mutable read_k : int -> unit
    ; on_read : int -> unit
    ; on_read_failed : exn -> unit
    ; on_input : int -> unit
    ; on_input_failed : exn -> unit
    ; write_loop : unit -> unit
    ; on_written : [ `Closed | `Ok of int ] -> unit
    ; on_write_failed : exn -> unit
    }

  let close_socket : type t fd. (t, fd) loop -> unit =
   fun l ->
    let (module H) = l.hooks in
    let (_ : unit Lwt.t) = H.close l.t in
    ()

  let release : type t fd. (t, fd) loop -> unit =
   fun l ->
    if
      l.read_loop_exited
      && l.write_loop_exited
      && l.in_flight = 0
      && not l.released
    then (
      l.released <- true;
      let (module H) = l.hooks in
      H.release l.t l.read_buffer)

  let read_ended l =
    l.in_flight <- l.in_flight - 1;
    release l

  (* Called once by each loop. *)
  let loop_exited l =
    if l.read_loop_exited && l.write_loop_exited then close_socket l;
    release l

  let read_loop_exits l =
    if not l.read_loop_exited
    then (
      l.read_loop_exited <- true;
      loop_exited l)

  let write_loop_exits l =
    if not l.write_loop_exited
    then (
      l.write_loop_exited <- true;
      loop_exited l)

  let fail_loops : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    H.failed l.t exn;
    close_socket l;
    try H.shutdown l.t with exn -> H.failed l.t exn

  let write_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    (match H.report_exn l.t exn with
    | () -> close_socket l
    | exception exn -> fail_loops l exn);
    write_loop_exits l

  let writev_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    (try H.on_write_failure l.t with
    | error when Lwt.Exception_filter.run error -> H.failed l.t error);
    write_failed l exn

  let read_loop_done : type t fd. (t, fd) loop -> unit =
   fun l ->
    read_loop_exits l;
    let (module Io) = l.io in
    try Io.shutdown_receive l.socket with _ -> ()

  let read_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    match H.report_exn l.t exn with
    | () -> read_loop_done l
    | exception exn ->
      fail_loops l exn;
      read_loop_exits l

  (* A read that [interrupt] can end. *)
  let read_interruptible : type t fd. (t, fd) loop -> reader -> int Lwt.t =
   fun l r ->
    let p, u = Lwt.wait () in
    r.reading <- p;
    r.resolver <- u;
    Buffer.put ~f:l.read_into l.read_buffer r.finish;
    p

  let read_into : type t fd.
    (t, fd) loop
    -> Ache.Bigstring.t
    -> off:int
    -> len:int
    -> (int -> unit)
    -> unit
    =
   fun l buf ~off ~len k ->
    if len = 0
    then
      let (module H) = l.hooks in
      (H.reader l.t).fail (Failure "ache-lwt: read buffer full")
    else
      let (module Io) = l.io in
      let reading = Io.read l.socket buf ~off ~len in
      l.read_k <- k;
      l.in_flight <- l.in_flight + 1;
      Lwt.on_any reading l.on_read l.on_read_failed

  let pause_after : type t fd. (t, fd) loop -> int Lwt.t -> int Lwt.t =
   fun l reading ->
    let (module H) = l.hooks in
    match Lwt.state reading with
    | Lwt.Return (_ : int) ->
      let paused = H.pause l.t in
      if Lwt.is_sleeping paused then paused >>= fun () -> reading else reading
    | Lwt.Fail (_ : exn) | Lwt.Sleep -> reading

  (* An interrupted socket read (its bytes are the next input), or a new socket
     read. The pause lets other connections and the timers run when a client
     always has input ready. *)
  let read_socket : type t fd. (t, fd) loop -> drops:bool -> int Lwt.t =
   fun l ~drops ->
    let (module H) = l.hooks in
    let reader = H.reader l.t in
    let reading =
      match resume reader with
      | Some left -> left
      | None -> read_interruptible l reader
    in
    if Lwt.is_sleeping reading
    then (
      if drops || H.read_starts l.t
      then H.arm l.t
      else interrupt reader Interrupted;
      reading)
    else pause_after l reading

  let drop l =
    let (_ : int) = Buffer.get l.read_buffer ~f:(fun _ ~off:_ ~len -> len) in
    ()

  let rec read_step : type t fd. (t, fd) loop -> unit =
   fun l ->
    let (module H) = l.hooks in
    match H.next_read_operation l.t with
    | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn
    | `Read -> await_input l ~drops:false
    | `Yield ->
      (match H.yield_reader l.t l.read_loop with
      | () -> ()
      | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn)
    | `Close ->
      if H.half_closes && Lifecycle.read_closes (H.life l.t) ~now:(H.now l.t)
      then (
        drop l;
        await_input l ~drops:true)
      else read_loop_done l

  and await_input : type t fd. (t, fd) loop -> drops:bool -> unit =
   fun l ~drops ->
    match
      if (not drops) && Buffer.unread l.read_buffer
      then read_nothing
      else read_socket l ~drops
    with
    | exception exn when Lwt.Exception_filter.run exn -> input_failed l exn
    | reading ->
      (match Lwt.state reading with
      | Lwt.Return n -> input l n
      | Lwt.Fail exn -> input_failed l exn
      | Lwt.Sleep -> Lwt.on_any reading l.on_input l.on_input_failed)

  and input : type t fd. (t, fd) loop -> int -> unit =
   fun l n ->
    let (module H) = l.hooks in
    match
      if H.received l.t n
      then ignore (Buffer.get l.read_buffer ~f:(H.read l.t) : int)
      else drop l
    with
    | () -> read_step l
    | exception exn when Lwt.Exception_filter.run exn -> input_failed l exn

  and input_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    match exn with
    | Interrupted -> read_step l
    | _ when not (Lifecycle.read_failed (H.life l.t)) -> read_loop_done l
    | End_of_file ->
      (match Buffer.get l.read_buffer ~f:(H.read_eof l.t) with
      | (_ : int) -> read_step l
      | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn)
    | exn -> read_failed l exn

  let rec write_step : type t fd. (t, fd) loop -> unit =
   fun l ->
    let (module H) = l.hooks in
    match
      let operation = H.next_write_operation l.t in
      let life = H.life l.t in
      if Lifecycle.phase_changed life
      then H.act l.t (Lifecycle.changed life ~now:(H.now l.t ()));
      operation
    with
    | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn
    | `Write io_vectors ->
      let paused = if l.wrote_at_once then body_pause () else Lwt.return_unit in
      l.wrote_at_once <- false;
      if Lwt.is_sleeping paused
      then Lwt.on_success paused l.write_loop
      else (
        match H.writev l.t io_vectors with
        | exception exn when Lwt.Exception_filter.run exn -> writev_failed l exn
        | writing ->
          (match Lwt.state writing with
          | Lwt.Return result ->
            l.wrote_at_once <- true;
            written l result
          | Lwt.Fail exn -> writev_failed l exn
          | Lwt.Sleep ->
            l.in_flight <- l.in_flight + 1;
            Lwt.on_any writing l.on_written l.on_write_failed))
    | `Yield ->
      l.wrote_at_once <- false;
      (match
         Lifecycle.stop_write_clock (H.life l.t);
         H.yield_writer l.t l.write_loop
       with
      | () -> ()
      | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn)
    | `Close _ ->
      (match
         if H.half_closes && Lifecycle.shut_send (H.life l.t) ~now:(H.now l.t)
         then (
           let (module Io) = l.io in
           (try Io.shutdown_send l.socket with _ -> ());
           H.arm l.t)
       with
      | () -> write_loop_exits l
      | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn)

  and written : type t fd. (t, fd) loop -> [ `Closed | `Ok of int ] -> unit =
   fun l result ->
    let (module H) = l.hooks in
    let life = H.life l.t in
    (match result with
    | `Ok n when Lifecycle.write_clock_runs life ->
      Lifecycle.written life ~now:(H.now l.t ()) n
    | `Ok n -> Lifecycle.written_at_once life n
    | `Closed -> Lifecycle.stop_write_clock life);
    match H.report_write_result l.t result with
    | () -> write_step l
    | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn

  (* A loop that raises, as [Lwt.async] would. *)
  let run step l =
    try step l with
    | exn when Lwt.Exception_filter.run exn -> !Lwt.async_exception_hook exn

  let start : type t fd.
    (module IO with type socket = fd)
    -> (module HOOKS with type t = t)
    -> t
    -> read_buffer:Buffer.t
    -> fd
    -> unit
    =
   fun io hooks t ~read_buffer socket ->
    let rec l =
      { io
      ; hooks
      ; t
      ; socket
      ; read_buffer
      ; read_loop_exited = false
      ; write_loop_exited = false
      ; in_flight = 0
      ; released = false
      ; wrote_at_once = false
      ; read_loop = (fun () -> run read_step l)
      ; read_into = (fun buf ~off ~len k -> read_into l buf ~off ~len k)
      ; read_k = ignore
      ; on_read =
          (fun n ->
            l.read_k n;
            read_ended l)
      ; on_read_failed =
          (fun exn ->
            let (module H) = hooks in
            (H.reader t).fail exn;
            read_ended l)
      ; on_input = (fun n -> input l n)
      ; on_input_failed = (fun exn -> input_failed l exn)
      ; write_loop = (fun () -> run write_step l)
      ; on_written =
          (fun result ->
            l.in_flight <- l.in_flight - 1;
            written l result)
      ; on_write_failed =
          (fun exn ->
            l.in_flight <- l.in_flight - 1;
            writev_failed l exn)
      }
    in
    l.read_loop ();
    l.write_loop ()
end

module Clock = struct
  type t = Ache_lwt_intf.Clock.t =
    { now : unit -> float
    ; sleep : float -> unit Lwt.t
    }

  let monotonic =
    { now = (fun () -> Ache.Ache_private.Clock.monotonic ())
    ; sleep = Lwt_unix.sleep
    }

  let[@inline] now t =
    if t == monotonic then Ache.Ache_private.Clock.monotonic () else t.now ()
end

module Timeout = struct
  (* Deadlines are in microseconds, so that a [set] neither allocates nor calls
     [caml_modify]. They need a 63-bit [int]: ache-lwt is 64-bit only (decision
     0027). A [set] of a queued timeout only moves [at]; the queue keeps it at
     [queued_at] until [run] meets it and puts it back in order. The timeouts of
     a queue have one length, so most deadlines are queued in order. *)
  type t =
    { queue : queue
    ; mutable at : int
    ; mutable queued_at : int
    ; mutable prev : t
    ; mutable next : t
    ; (* The promise of [expired], made by its first call. *)
      mutable expired : (unit Lwt.t * unit Lwt.u) option
    ; (* Called when the deadline passes. *)
      on_expire : t -> unit
    }

  and queue =
    { clock : Clock.t
    ; seconds : float
    ; span : int
    ; root : t
    ; mutable wake : int (* a sleep ends then; [max_int] for none *)
    }

  (* Keyed on the bits of the length, so that a lookup neither calls the
     polymorphic hash nor compares boxed floats. *)
  module Queues = Hashtbl.Make (struct
      type t = float

      let equal = Float.equal

      let hash seconds =
        let bits = Int64.bits_of_float seconds in
        Int64.to_int (Int64.logxor bits (Int64.shift_right_logical bits 32))
        land max_int
    end)

  let queues : (Clock.t * queue Queues.t) list ref = ref []

  let queues_of clock =
    match List.assq_opt clock !queues with
    | Some table -> table
    | None ->
      let table = Queues.create 2 in
      queues := (clock, table) :: !queues;
      table

  (* The queue of the last [create]: a server creates timeouts of a few lengths
     over and over. *)
  let last_queue = ref None
  let no_callback (_ : t) = ()

  (* [expired] of a timeout that expired before anyone asked for it. *)
  let resolved = Some (Lwt.return_unit, snd (Lwt.wait ()))

  let find_queue clock seconds =
    match !last_queue with
    | Some queue when queue.clock == clock && Float.equal queue.seconds seconds
      ->
      queue
    | Some _ | None ->
      let queues = queues_of clock in
      let queue =
        match Queues.find_opt queues seconds with
        | Some queue -> queue
        | None ->
          let rec queue =
            { clock
            ; seconds
            ; span = int_of_float (Float.ceil (seconds *. 1e6))
            ; root
            ; wake = max_int
            }
          and root =
            { queue
            ; at = max_int
            ; queued_at = max_int
            ; prev = root
            ; next = root
            ; expired = None
            ; on_expire = no_callback
            }
          in
          Queues.add queues seconds queue;
          queue
      in
      last_queue := Some queue;
      queue

  let create_with ?(clock = Clock.monotonic) seconds on_expire =
    if not (seconds > 0.)
    then invalid_arg "Ache_lwt.Timeout.create: seconds must be positive";
    let queue = find_queue clock seconds in
    let rec t =
      { queue
      ; at = 0
      ; queued_at = 0
      ; prev = t
      ; next = t
      ; expired = None
      ; on_expire
      }
    in
    t

  let create ?clock seconds = create_with ?clock seconds no_callback

  let stop t =
    t.prev.next <- t.next;
    t.next.prev <- t.prev;
    t.prev <- t;
    t.next <- t

  let[@inline] now queue = int_of_float (Clock.now queue.clock *. 1e6)

  (* Queues [t] in deadline order, from the back: [t] is usually last. *)
  let enqueue queue t =
    t.queued_at <- t.at;
    let rec after p =
      if p != queue.root && p.queued_at > t.at then after p.prev else p
    in
    let p = after queue.root.prev in
    t.prev <- p;
    t.next <- p.next;
    p.next.prev <- t;
    p.next <- t

  let rec run queue () =
    let now = now queue in
    let rec expire () =
      let t = queue.root.next in
      if t != queue.root && t.at <> t.queued_at
      then (
        (* Set again since it was queued. *)
        stop t;
        enqueue queue t;
        expire ())
      else if t != queue.root && t.at <= now
      then (
        stop t;
        (match t.expired with
        | Some (p, u) when Lwt.is_sleeping p -> Lwt.wakeup_later u ()
        | Some _ -> ()
        | None -> t.expired <- resolved);
        (try t.on_expire t with exn -> !Lwt.async_exception_hook exn);
        expire ())
    in
    expire ();
    if queue.wake <= now then queue.wake <- max_int;
    let front = queue.root.next in
    if front != queue.root then wake_at queue now front.at

  and wake_at queue now at =
    if at < queue.wake
    then (
      queue.wake <- at;
      Lwt.on_success (queue.clock.sleep (float (at - now) /. 1e6)) (run queue))

  let set_at t at =
    let queue = t.queue in
    (match t.expired with
    | Some (p, _) when not (Lwt.is_sleeping p) -> t.expired <- None
    | Some _ | None -> ());
    t.at <- at;
    if t.next == t
    then enqueue queue t
    else if at < t.queued_at
    then (
      stop t;
      enqueue queue t);
    if at < queue.wake then wake_at queue (now queue) at

  let set t = set_at t (now t.queue + t.queue.span)

  (* [deadline] is a time of the clock, rounded up. *)
  let[@inline] set_until t deadline =
    let us = deadline *. 1e6 in
    let at = if us < 1e18 then int_of_float us else 1_000_000_000_000_000_000 in
    set_at t (if float at < us then at + 1 else at)

  let expired t =
    match t.expired with
    | Some (p, _) -> Lwt.protected p
    | None ->
      let ((p, _) as expired) = Lwt.wait () in
      t.expired <- Some expired;
      Lwt.protected p
end

module Sessions = struct
  (* The WebSocket sessions of a connection, and the first exception that failed
     the connection. *)
  type t =
    { mutable running : unit Lwt.t list
    ; mutable aborted : bool
    ; mutable changed : unit Lwt_condition.t option
    ; mutable failure : exn option
    }

  let create () =
    { running = []; aborted = false; changed = None; failure = None }

  let current : t Lwt.key = Lwt.new_key ()
  let fail t exn = if Option.is_none t.failure then t.failure <- Some exn

  let broadcast t =
    match t.changed with
    | Some changed -> Lwt_condition.broadcast changed ()
    | None -> ()

  let add t session =
    t.running <- session :: t.running;
    Lwt.on_termination session (fun () ->
      t.running <- List.filter (fun p -> p != session) t.running;
      broadcast t)

  let rec wait t =
    if t.running = [] || t.aborted
    then Lwt.return_unit
    else
      let changed =
        match t.changed with
        | Some changed -> changed
        | None ->
          let changed = Lwt_condition.create () in
          t.changed <- Some changed;
          changed
      in
      Lwt_condition.wait changed >>= fun () -> wait t

  let abort t =
    t.aborted <- true;
    List.iter Lwt.cancel t.running;
    broadcast t
end

module Websocket = struct
  type t =
    { connection : Ache.Websocket.t
    ; messages : Ache.Websocket.message Queue.t
    ; receivers :
        (Ache.Websocket.message option Lwt.t
        * Ache.Websocket.message option Lwt.u)
          Queue.t
    ; pingers : (unit Lwt.t * unit Lwt.u) Queue.t
    ; ended : bool ref
    ; client_close : Ache.Websocket.close option ref
    ; closed : unit Lwt.t
    }

  exception Closed

  let max_queued_messages = 8

  let rec take_waiter waiters =
    match Queue.take_opt waiters with
    | Some (p, u) when Lwt.is_sleeping p -> Some u
    | Some _ -> (take_waiter [@tailcall]) waiters
    | None -> None

  let prune waiters =
    let pending = Queue.of_seq (Queue.to_seq waiters) in
    Queue.clear waiters;
    Queue.iter
      (fun ((p, _) as waiter) ->
         if Lwt.is_sleeping p then Queue.push waiter waiters)
      pending

  let create ?max_message_size ?headers reqd =
    let messages = Queue.create ()
    and receivers = Queue.create ()
    and pingers = Queue.create ()
    and ended = ref false
    and client_close = ref None in
    let closed, notify_closed = Lwt.wait () in
    let connection = ref None in
    match
      Ache.Websocket.upgrade ?max_message_size ?headers reqd (fun ws ->
        connection := Some ws;
        { on_message =
            (fun message ->
              match take_waiter receivers with
              | Some u -> Lwt.wakeup_later u (Some message)
              | None ->
                Queue.push message messages;
                if Queue.length messages >= max_queued_messages
                then Ache.Websocket.pause_reading ws)
        ; on_pong =
            (fun (_ : string) ->
              let rec wake_all () =
                match take_waiter pingers with
                | Some u ->
                  Lwt.wakeup_later u ();
                  (wake_all [@tailcall]) ()
                | None -> ()
              in
              wake_all ())
        ; on_close =
            (fun close ->
              ended := true;
              client_close := close;
              let rec wake_receivers () =
                match take_waiter receivers with
                | Some u ->
                  Lwt.wakeup_later u None;
                  (wake_receivers [@tailcall]) ()
                | None -> ()
              in
              wake_receivers ();
              let rec fail_pingers () =
                match take_waiter pingers with
                | Some u ->
                  Lwt.wakeup_later_exn u Closed;
                  (fail_pingers [@tailcall]) ()
                | None -> ()
              in
              fail_pingers ();
              Lwt.wakeup_later notify_closed ())
        })
    with
    | Error _ as error -> error
    | Ok () ->
      Ok
        { connection = Option.get !connection
        ; messages
        ; receivers
        ; pingers
        ; ended
        ; client_close
        ; closed
        }

  let upgrade ?max_message_size ?headers reqd session =
    match create ?max_message_size ?headers reqd with
    | Error _ as error -> error
    | Ok t ->
      let sessions = Lwt.get Sessions.current in
      let running =
        Lwt.catch
          (fun () ->
             session t >|= fun () ->
             (* Nothing reads the messages any more: close, unless the
                connection already ended. *)
             Ache.Websocket.close t.connection ~code:1000)
          (function
            | Closed ->
              Ache.Websocket.close t.connection ~code:1000;
              Lwt.return_unit
            | Lwt.Canceled
              when match sessions with
                   | Some sessions -> sessions.aborted
                   | None -> false ->
              Lwt.return_unit
            | exn ->
              Ache.Websocket.close t.connection ~code:1011;
              (match sessions with
              | Some sessions ->
                Sessions.fail sessions exn;
                Lwt.return_unit
              | None -> Lwt.reraise exn))
      in
      (match sessions with
      | Some sessions -> Sessions.add sessions running
      | None -> Lwt.async (fun () -> running));
      Ok ()

  let written t =
    let p, u = Lwt.wait () in
    Ache.Websocket.flush t.connection (function
      | `Written -> Lwt.wakeup_later u ()
      | `Closed -> Lwt.wakeup_later_exn u Closed);
    p

  let send_text t message =
    Ache.Websocket.send_text t.connection message;
    written t

  let send_binary t message =
    Ache.Websocket.send_binary t.connection message;
    written t

  let receive t =
    match Queue.take_opt t.messages with
    | Some message ->
      if Queue.length t.messages < max_queued_messages
      then Ache.Websocket.resume_reading t.connection;
      Lwt.return_some message
    | None when !(t.ended) -> Lwt.return_none
    | None ->
      prune t.receivers;
      let p, u = Lwt.task () in
      Queue.push (p, u) t.receivers;
      Ache.Websocket.resume_reading t.connection;
      p

  let ping t payload =
    Ache.Websocket.ping t.connection payload;
    if !(t.ended)
    then Lwt.fail Closed
    else (
      prune t.pingers;
      let p, u = Lwt.task () in
      Queue.push (p, u) t.pingers;
      p)

  let client_close t = !(t.client_close)

  let close ?reason t ~code =
    Ache.Websocket.close ?reason t.connection ~code;
    t.closed
end

let current_date = Ache.Ache_private.Http_date.now

(* A client checks an idle connection for response bytes before it writes a
   request (undici GHSA-35p6-xmwp-9g52). *)
module Idle_input = struct
  let rec has_response_byte buf i stop =
    i < stop
    &&
    match Ache.Bigstring.unsafe_get buf i with
    | '\r' | '\n' -> (has_response_byte [@tailcall]) buf (i + 1) stop
    | _ -> true
end

module Make_with_idle_check
    (Io : IO)
    (Idle : sig
       val input_waiting : Io.socket -> bool
     end) =
struct
  module Server = struct
    type socket = Io.socket
    type addr = Io.addr

    let linger_without_idle_timeout =
      Ache.Ache_private.Server_timeouts.linger_without_idle_timeout

    type settings =
      { config : Ache.Config.t
      ; clock : Clock.t
      ; timeouts : Lifecycle.timeouts
      ; limits : Lifecycle.limits
      ; keep_alive_timeout : int option
      ; date : (unit -> string) option
      ; stop : unit Lwt.t option
      ; grace : float option
      ; request_handler : addr -> Ache.Request_descriptor.t -> unit
      ; error_handler : addr -> Ache.Server_connection.error_handler
      ; (* [ended] fails with the exception that failed the connection. *)
        report : bool
      }

    (* One for each clock: the timeouts of a queue have one length. *)
    type timer_list =
      | No_timer
      | Timer of
          { slot : int
          ; timeout : Timeout.t
          ; next : timer_list
          }

    type connection =
      { connection : Ache.Server_connection.t
      ; life : Lifecycle.t
      ; socket : socket
      ; settings : settings
      ; reader : IO_loop.reader
      ; mutable armed : timer_list
      ; (* The last read that did not wait was of a request body. *)
        mutable read_body : bool
      ; (* Ends the write that waits. *)
        mutable abort_write : unit Lwt.u option
      ; (* Resolves when the socket is closed, the timers are stopped and the
           WebSocket sessions have ended. *)
        ended : unit Lwt.t
      ; notify_ended : unit Lwt.u
      ; mutable closing : bool
      ; sessions : Sessions.t
      }

    let timer_slot : Lifecycle.input -> int = function
      | Waiting_idle -> 0
      | Waiting_head -> 1
      | Waiting_body -> 2
      | Waiting_close -> 3
      | Lingering -> 4
      | Between_reads | Waiting_untimed | Receive_shut -> 5

    let write_slot = 6

    let rec stop_timers = function
      | No_timer -> ()
      | Timer { timeout; next; _ } ->
        Timeout.stop timeout;
        stop_timers next

    (* Stops the timers and closes the socket, once, then resolves [ended]. What
       waits for the close does not hold the connection and its buffers. *)
    let close c =
      if not c.closing
      then (
        c.closing <- true;
        stop_timers c.armed;
        let { sessions; notify_ended; settings = { report; _ }; _ } = c in
        let resolve () =
          match sessions.failure with
          | Some exn when report -> Lwt.wakeup_later_exn notify_ended exn
          | Some _ | None -> Lwt.wakeup_later notify_ended ()
        in
        let closed () =
          if sessions.running = []
          then resolve ()
          else Lwt.on_termination (Sessions.wait sessions) resolve
        in
        match Io.close c.socket with
        | closing -> Lwt.on_termination closing closed
        | exception (_ : exn) -> closed ());
      c.ended

    let cancel c =
      (try Ache.Server_connection.shutdown c.connection with _ -> ());
      let (_ : unit Lwt.t) = close c in
      ()

    let now c = c.settings.clock.now

    let rec act c : Lifecycle.action -> unit = function
      | Keep_waiting -> arm c
      | Drop_input -> IO_loop.interrupt c.reader IO_loop.Interrupted
      | Shut_receive -> stop_reading c IO_loop.Interrupted
      | Abort ->
        cancel c;
        Option.iter
          (fun abort ->
             c.abort_write <- None;
             Lwt.wakeup_later abort ())
          c.abort_write

    (* The socket read stays, to the close. *)
    and stop_reading c exn =
      let (_ : bool) = Lifecycle.shut_receive c.life in
      IO_loop.interrupt c.reader exn

    (* A [Timeout] rounds its deadline up and its clock down, to a
       microsecond. *)
    and fire c =
      match Lifecycle.expired c.life ~now:(now c () +. 1e-6) with
      | action -> act c action
      | exception exn -> stop_reading c exn

    and timer c slot = find_timer c slot c.armed

    and find_timer c slot = function
      | Timer timer when timer.slot = slot -> timer.timeout
      | Timer { next; _ } -> find_timer c slot next
      | No_timer ->
        let seconds =
          if slot = write_slot
          then Option.get c.settings.timeouts.write
          else Lifecycle.span c.settings.limits (Lifecycle.input c.life)
        in
        let timeout =
          Timeout.create_with
            ~clock:c.settings.clock
            seconds
            (fun (_ : Timeout.t) -> if not c.closing then fire c)
        in
        c.armed <- Timer { slot; timeout; next = c.armed };
        timeout

    and arm c =
      let deadline = Lifecycle.read_deadline c.life in
      if deadline < Float.infinity && not c.closing
      then
        Timeout.set_until
          (timer c (timer_slot (Lifecycle.input c.life)))
          deadline

    module Observed = struct
      type t = connection

      let next_read_operation c =
        Ache.Server_connection.next_read_operation c.connection

      let read c bs ~off ~len =
        Ache.Server_connection.read c.connection bs ~off ~len

      let read_eof c bs ~off ~len =
        Ache.Server_connection.read_eof c.connection bs ~off ~len

      let yield_reader c k = Ache.Server_connection.yield_reader c.connection k

      let next_write_operation c =
        Ache.Server_connection.next_write_operation c.connection

      let report_write_result c result =
        Ache.Server_connection.report_write_result c.connection result

      let yield_writer c k = Ache.Server_connection.yield_writer c.connection k
      let report_exn c exn = Ache.Server_connection.report_exn c.connection exn
      let is_closed c = Ache.Server_connection.is_closed c.connection
      let shutdown c = Ache.Server_connection.shutdown c.connection
      let reader c = c.reader
      let life c = c.life
      let now = now

      let read_starts c =
        let clock = c.settings.clock in
        if clock == Clock.monotonic
        then
          Lifecycle.read_starts
            c.life
            ~now:(Ache.Ache_private.Clock.monotonic ())
        else Lifecycle.read_starts c.life ~now:(clock.now ())

      let received_now c n =
        let clock = c.settings.clock in
        if clock == Clock.monotonic
        then
          Lifecycle.received
            c.life
            ~now:(Ache.Ache_private.Clock.monotonic ())
            n
        else Lifecycle.received c.life ~now:(clock.now ()) n

      (* The select and poll engines of Lwt run the timers that are due before
         the reads ([restart_actions] in lwt_engine.ml). *)
      let received c n =
        match Lifecycle.input c.life with
        | Between_reads when Lifecycle.clock_runs c.life ->
          read_starts c && received_now c n
        | Between_reads ->
          Lifecycle.received_at_once c.life ~body:c.read_body n;
          true
        | Waiting_body -> received_now c n
        | Waiting_untimed | Waiting_idle | Waiting_head | Waiting_close
        | Lingering | Receive_shut ->
          Lifecycle.received_in_time c.life n

      let arm = arm
      let act = act

      let pause c =
        match Ache.Server_connection.read_timeout c.connection with
        | Some (`Body, _) ->
          c.read_body <- true;
          IO_loop.body_pause ()
        | Some ((`Idle | `Head | `Close), _) | None ->
          c.read_body <- false;
          IO_loop.pause ()

      let close = close
      let on_write_failure _ = ()
      let half_closes = true
      let failed c exn = Sessions.fail c.sessions exn

      let release c read_buffer =
        (match Ache.Server_connection.upgrade_state c.connection with
        | `None | `Websocket -> Buffer.release read_buffer
        | `Other -> ());
        Ache.Ache_private.Server_connection.release c.connection

      let writev c iovecs =
        let writing = Io.writev c.socket iovecs in
        match c.settings.timeouts.write with
        | Some _ when Lwt.is_sleeping writing ->
          if Lifecycle.write_clock_stopped c.life
          then (
            Lifecycle.start_write_clock c.life ~now:(now c ());
            Timeout.set_until
              (timer c write_slot)
              (Lifecycle.write_deadline c.life));
          let aborted, abort = Lwt.task ()
          and timed_out = ref false in
          c.abort_write <- Some abort;
          Lwt.pick
            [ (writing >|= fun result -> if !timed_out then `Closed else result)
            ; ( aborted >>= fun () ->
                if Lwt.is_sleeping writing
                then (
                  timed_out := true;
                  fst (Lwt.task ()))
                else Lwt.return `Closed )
            ]
        | Some _ | None -> writing
    end

    let drain c ~grace ~ended =
      act c (Lifecycle.drain c.life ~now:(now c ()));
      match grace with
      | None -> ()
      | Some seconds ->
        let timer = Timeout.create ~clock:c.settings.clock seconds in
        Timeout.set timer;
        Lwt.on_termination
          (Lwt.choose [ Timeout.expired timer; ended ])
          (fun () ->
             Timeout.stop timer;
             if Lwt.is_sleeping ended
             then (
               cancel c;
               Sessions.abort c.sessions))

    let io = (module Io : IO with type socket = socket)
    let hooks = (module Observed : IO_loop.HOOKS with type t = connection)

    let connect settings socket client_addr =
      let caller = "Ache_lwt.Server.create_connection_handler" in
      Lifecycle.check ~caller settings.timeouts;
      Ache.Ache_private.Server_timeouts.check ~caller "grace" settings.grace;
      match settings.stop with
      | Some stop when not (Lwt.is_sleeping stop) ->
        IO_loop.close_once Io.close socket ()
      | stop ->
        let ended, notify_ended = Lwt.wait () in
        let sessions = Sessions.create () in
        let error_handler ?request error start_response =
          try
            settings.error_handler client_addr ?request error start_response
          with
          | exn ->
            let bt = Printexc.get_raw_backtrace () in
            Sessions.fail sessions exn;
            Printexc.raise_with_backtrace exn bt
        in
        let current = Some sessions in
        let clocks = Lifecycle.clocks () in
        let connection =
          Ache.Server_connection.create
            ~config:settings.config
            ~error_handler
            ?date:settings.date
            ?keep_alive_timeout:settings.keep_alive_timeout
            (fun reqd ->
               Lifecycle.request_starts clocks;
               Lwt.with_value Sessions.current current (fun () ->
                 settings.request_handler client_addr reqd))
        in
        let life = Lifecycle.server settings.limits clocks connection in
        let c =
          { connection
          ; life
          ; socket
          ; settings
          ; reader = IO_loop.reader ()
          ; armed = No_timer
          ; read_body = false
          ; abort_write = None
          ; ended
          ; notify_ended
          ; closing = false
          ; sessions
          }
        in
        IO_loop.start
          io
          hooks
          c
          ~read_buffer:
            (Buffer.acquire
               ~expected:(fun () ->
                 Ache.Ache_private.Server_connection.expected_body_bytes
                   connection)
               settings.config.read_buffer_size)
          socket;
        (match stop with
        | None -> ()
        | Some stop ->
          (* [Lwt.choose] removes its callback from [stop] when [ended] resolves
             first, so a long-lived [stop] does not keep one callback for each
             connection that ended. *)
          Lwt.on_termination
            (Lwt.choose [ stop; ended ])
            (fun () ->
               if Lwt.is_sleeping ended
               then drain c ~grace:settings.grace ~ended));
        ended

    let handler
          ~report
          ?(config = Ache.Config.default)
          ?(clock = Clock.monotonic)
          ?(idle_timeout = Ache.Ache_private.Server_timeouts.default_idle)
          ?(head_timeout = Ache.Ache_private.Server_timeouts.default_head)
          ?(body_timeout = Ache.Ache_private.Server_timeouts.default_body)
          ?(write_timeout = Ache.Ache_private.Server_timeouts.default_write)
          ?(close_timeout = Ache.Ache_private.Server_timeouts.default_close)
          ?(date = true)
          ?stop
          ?grace
          ~request_handler
          ~error_handler
          ()
      =
      let timeouts =
        { Lifecycle.idle = idle_timeout
        ; head = head_timeout
        ; body = body_timeout
        ; write = write_timeout
        ; close = close_timeout
        }
      in
      let settings =
        { config
        ; clock
        ; timeouts
        ; limits = Lifecycle.limits timeouts
        ; keep_alive_timeout =
            Ache.Ache_private.Server_timeouts.keep_alive idle_timeout
        ; date = (if date then Some current_date else None)
        ; stop
        ; grace
        ; request_handler
        ; error_handler
        ; report
        }
      in
      fun socket client_addr -> connect settings socket client_addr

    let create_reporting_connection_handler
          ?config
          ?clock
          ?idle_timeout
          ?head_timeout
          ?body_timeout
          ?write_timeout
          ?close_timeout
          ?date
          ?stop
          ?grace
          ~request_handler
          ~error_handler
      =
      handler
        ~report:true
        ?config
        ?clock
        ?idle_timeout
        ?head_timeout
        ?body_timeout
        ?write_timeout
        ?close_timeout
        ?date
        ?stop
        ?grace
        ~request_handler
        ~error_handler
        ()

    let create_connection_handler
          ?config
          ?clock
          ?idle_timeout
          ?head_timeout
          ?body_timeout
          ?write_timeout
          ?close_timeout
          ?date
          ?stop
          ?grace
          ~request_handler
          ~error_handler
      =
      handler
        ~report:false
        ?config
        ?clock
        ?idle_timeout
        ?head_timeout
        ?body_timeout
        ?write_timeout
        ?close_timeout
        ?date
        ?stop
        ?grace
        ~request_handler
        ~error_handler
        ()
  end

  module Client = struct
    type socket = Io.socket

    type t =
      { connection : Ache.Client_connection.t
      ; runtime : Upgradable.t
      ; close : unit -> unit Lwt.t
      ; socket : socket
      ; unread : bool ref
      ; reuse : reuse
      }

    (* The deadline after which the connection is not reused, from the
       [Keep-Alive] hint of the last response. *)
    and reuse =
      { mutable deadline : float option
      ; mutable timer : Timeout.t option
      ; mutable upgraded : bool
      }

    let shutdown_runtime runtime close =
      match Upgradable.shutdown runtime with
      | () -> close ()
      | exception exn ->
        let bt = Printexc.get_raw_backtrace () in
        ignore (close () : unit Lwt.t);
        Printexc.raise_with_backtrace exn bt

    let arm reuse connection runtime close =
      if (not reuse.upgraded) && Option.is_none reuse.deadline
      then
        match Ache.Client_connection.reuse_timeout connection with
        | None -> ()
        | Some seconds when not (seconds > 0.) ->
          reuse.deadline <- Some (Ache.Ache_private.Clock.monotonic ());
          Lwt.async (fun () -> shutdown_runtime runtime close)
        | Some seconds ->
          reuse.deadline <-
            Some (Ache.Ache_private.Clock.monotonic () +. seconds);
          (* [seconds] is a whole number of at most 598: at most 598 queues. *)
          let timer = Timeout.create seconds in
          reuse.timer <- Some timer;
          Timeout.set timer;
          Lwt.on_success (Timeout.expired timer) (fun () ->
            match reuse.timer with
            | Some armed when armed == timer ->
              reuse.timer <- None;
              if
                Option.is_some (Ache.Client_connection.reuse_timeout connection)
              then Lwt.async (fun () -> shutdown_runtime runtime close)
            | Some _ | None -> ())

    let create_connection ?(config = Ache.Config.default) socket =
      let connection = Ache.Client_connection.create ~config () in
      let runtime =
        Upgradable.create
          (Ache.Runtime.make (module Ache.Client_connection) connection)
      in
      let close = IO_loop.close_once Io.close socket in
      (* [unread]: a read returned response bytes that the connection has not
         been given yet: the read loop can pause between the two. *)
      let unread = ref false in
      let module Io = struct
        include Io

        let read socket buf ~off ~len =
          Io.read socket buf ~off ~len >|= fun n ->
          if Idle_input.has_response_byte buf off (off + n) then unread := true;
          n
      end
      in
      let reuse = { deadline = None; timer = None; upgraded = false } in
      let module Observed = struct
        include Upgradable

        let next_read_operation t =
          let operation = next_read_operation t in
          arm reuse connection runtime close;
          operation

        let read t bs ~off ~len =
          unread := false;
          let n = read t bs ~off ~len in
          arm reuse connection runtime close;
          n

        let read_eof t bs ~off ~len =
          unread := false;
          let n = read_eof t bs ~off ~len in
          arm reuse connection runtime close;
          n

        let reader =
          let reader = IO_loop.reader () in
          fun (_ : t) -> reader

        let life =
          let life = Lifecycle.client () in
          fun (_ : t) -> life

        let now (_ : t) () = 0.
        let read_starts (_ : t) = true
        let received (_ : t) (_ : int) = true
        let arm (_ : t) = ()
        let act (_ : t) (_ : Lifecycle.action) = ()
        let pause (_ : t) = IO_loop.pause ()

        let close (_ : t) =
          let closing = close () in
          Lwt.on_termination closing (fun () ->
            Option.iter Timeout.stop reuse.timer;
            reuse.timer <- None);
          closing

        let on_write_failure (_ : t) =
          if not reuse.upgraded
          then Ache.Client_connection.report_write_result connection `Closed

        let half_closes = false
        let failed (_ : t) (_ : exn) = ()

        let release (_ : t) read_buffer =
          if not reuse.upgraded then Buffer.release read_buffer;
          Ache.Ache_private.Client_connection.release connection

        let writev (_ : t) iovecs = Io.writev socket iovecs
      end
      in
      IO_loop.start
        (module Io)
        (module Observed)
        runtime
        ~read_buffer:
          (Buffer.acquire
             ~expected:(fun () ->
               if reuse.upgraded
               then -1
               else
                 Ache.Ache_private.Client_connection.expected_body_bytes
                   connection)
             config.read_buffer_size)
        socket;
      Lwt.return { connection; runtime; close; socket; unread; reuse }

    let close_if_stale t =
      (* Past the [Keep-Alive] deadline, the request gets [`Connection_closed]
         and nothing is written. *)
      (match t.reuse.deadline with
      | Some deadline when Ache.Ache_private.Clock.monotonic () >= deadline ->
        Upgradable.shutdown t.runtime;
        Lwt.async t.close
      | Some _ | None -> ());
      (* Response bytes that wait on an idle connection would be taken as the
         response to this request: close the connection instead. *)
      if
        Ache.Ache_private.Client_connection.is_waiting t.connection
        && (!(t.unread) || Idle.input_waiting t.socket)
      then Upgradable.shutdown t.runtime

    let is_idle t =
      close_if_stale t;
      Ache.Ache_private.Client_connection.is_waiting t.connection

    let request
          t
          ?flush_headers_immediately
          request
          ~error_handler
          ~response_handler
      =
      close_if_stale t;
      t.reuse.deadline <- None;
      Option.iter Timeout.stop t.reuse.timer;
      t.reuse.timer <- None;
      Ache.Client_connection.request
        t.connection
        ?flush_headers_immediately
        request
        ~error_handler
        ~response_handler

    let shutdown t = shutdown_runtime t.runtime t.close
    let is_closed t = Upgradable.is_closed t.runtime

    let upgrade t impl =
      t.reuse.upgraded <- true;
      t.reuse.deadline <- None;
      Option.iter Timeout.stop t.reuse.timer;
      t.reuse.timer <- None;
      Upgradable.upgrade t.runtime impl
  end
end

module Io = struct
  type socket = Lwt_unix.file_descr
  type addr = Unix.sockaddr

  let close socket =
    match Lwt_unix.state socket with
    | Closed -> Lwt.return_unit
    | _ ->
      (try Lwt_unix.shutdown socket SHUTDOWN_ALL with Unix.Unix_error _ -> ());
      Lwt.catch (fun () -> Lwt_unix.close socket) (fun _exn -> Lwt.return_unit)

  let read_failed = function
    | Unix.Unix_error ((Unix.EBADF | ECONNRESET | ENOTCONN), _, _) ->
      Lwt.fail End_of_file
    | exn -> Lwt.fail exn

  let read_returned = function 0 -> Lwt.fail End_of_file | n -> Lwt.return n

  let read socket bigstring ~off ~len =
    match Lwt_bytes.read socket bigstring off len with
    | reading ->
      (match Lwt.state reading with
      | Lwt.Return 0 -> Lwt.fail End_of_file
      | Lwt.Return (_ : int) -> reading
      | Lwt.Fail exn -> read_failed exn
      | Lwt.Sleep -> Lwt.try_bind (fun () -> reading) read_returned read_failed)
    | exception exn when Lwt.Exception_filter.run exn -> read_failed exn

  let rec append_iovecs lwt_iovecs = function
    | [] -> ()
    | { Ache.Iovec.buffer; off; len } :: iovecs ->
      Lwt_unix.IO_vectors.append_bigarray lwt_iovecs buffer off len;
      append_iovecs lwt_iovecs iovecs

  let write_failed = function
    | Unix.Unix_error (Unix.EBADF, "check_descriptor", _)
    | Unix.Unix_error ((Unix.EPIPE | ECONNRESET | ENOTCONN), _, _) ->
      Lwt.return `Closed
    | exn -> Lwt.fail exn

  let written n = Lwt.return (`Ok n)

  external send_dontwait :
     Unix.file_descr
    -> Ache.Bigstring.t Ache.Iovec.t list
    -> int
    = "ache_lwt_send_dontwait"

  let write_with_lwt socket iovecs =
    let lwt_iovecs = Lwt_unix.IO_vectors.create () in
    append_iovecs lwt_iovecs iovecs;
    Lwt.try_bind
      (fun () -> Lwt_unix.writev socket lwt_iovecs)
      written
      write_failed

  (* Build Lwt's vector list only for a write that must wait or a non-socket. *)
  let writev socket iovecs =
    match
      Lwt_unix.check_descriptor socket;
      send_dontwait (Lwt_unix.unix_file_descr socket) iovecs
    with
    | -1 -> write_with_lwt socket iovecs
    | n -> written n
    | exception exn when Lwt.Exception_filter.run exn -> write_failed exn

  let shutdown_receive socket =
    if Lwt_unix.state socket <> Lwt_unix.Closed
    then
      try Lwt_unix.shutdown socket Unix.SHUTDOWN_RECEIVE with
      | Unix.Unix_error (Unix.ENOTCONN, _, _) -> ()

  let shutdown_send socket =
    if Lwt_unix.state socket <> Lwt_unix.Closed
    then
      try Lwt_unix.shutdown socket Unix.SHUTDOWN_SEND with
      | Unix.Unix_error _ -> ()
end

module Make (Io : IO) =
  Make_with_idle_check
    (Io)
    (struct
      let input_waiting _ = false
    end)

module Unix_runtime =
  Make_with_idle_check
    (Io)
    (struct
      (* A blocking descriptor may be read by a Lwt thread at the same time. *)
      let input_waiting socket =
        Lwt_unix.state socket = Lwt_unix.Opened
        && (match Lwt.state (Lwt_unix.blocking socket) with
          | Lwt.Return false -> true
          | Lwt.Return true | Lwt.Fail _ | Lwt.Sleep -> false)
        && Common.input_waiting (Lwt_unix.unix_file_descr socket)
    end)

module Client = Unix_runtime.Client

module Server = struct
  include Unix_runtime.Server

  let run
        ?config
        ?clock
        ?idle_timeout
        ?head_timeout
        ?body_timeout
        ?write_timeout
        ?close_timeout
        ?date
        ?(backlog = 128)
        ?(reuse_port = false)
        ?(tcp_nodelay = false)
        ?stop
        ?grace
        ?(on_listen = ignore)
        ~on_error
        ~request_handler
        ~error_handler
        addr
    =
    let positive name = function
      | Some seconds when not (seconds > 0.) ->
        invalid_arg
          (Printf.sprintf "Ache_lwt.Server.run: %s must be positive" name)
      | _ -> ()
    in
    List.iter
      (fun (name, timeout) -> Option.iter (positive name) timeout)
      [ "idle_timeout", idle_timeout
      ; "head_timeout", head_timeout
      ; "body_timeout", body_timeout
      ; "write_timeout", write_timeout
      ; "close_timeout", close_timeout
      ];
    positive "grace" grace;
    let handler =
      create_reporting_connection_handler
        ?config
        ?clock
        ?idle_timeout
        ?head_timeout
        ?body_timeout
        ?write_timeout
        ?close_timeout
        ?date
        ?stop
        ?grace
        ~request_handler
        ~error_handler
    in
    let handler =
      if tcp_nodelay
      then (
        fun client addr ->
          Lwt_unix.setsockopt client TCP_NODELAY true;
          handler client addr)
      else handler
    in
    let stopped =
      match stop with
      | None -> fst (Lwt.wait ())
      | Some stop -> Lwt.catch (fun () -> stop) (fun _ -> Lwt.return_unit)
    in
    let failed, fail = Lwt.wait () in
    let live = ref 0
    and ended = Lwt_condition.create () in
    let serve client client_addr =
      incr live;
      Lwt.async (fun () ->
        Lwt.finalize
          (fun () ->
             Lwt.catch
               (fun () -> handler client client_addr)
               (fun exn ->
                  (try on_error exn with
                  | exn ->
                    if Lwt.is_sleeping failed then Lwt.wakeup_exn fail exn);
                  Io.close client))
          (fun () ->
             decr live;
             Lwt_condition.broadcast ended ();
             Lwt.return_unit))
    in
    let listening =
      Lwt_unix.socket (Unix.domain_of_sockaddr addr) SOCK_STREAM 0
    in
    let rec accept () =
      let next =
        try Lwt_unix.accept listening with
        | Unix.Unix_error _ as exn -> Lwt.fail exn
      in
      Lwt.choose
        [ Lwt.catch (fun () -> Lwt.map ignore next) (fun _ -> Lwt.return_unit)
        ; stopped
        ; failed
        ]
      >>= fun () ->
      if not (Lwt.is_sleeping stopped)
      then (
        Lwt.cancel next;
        match Lwt.state next with
        | Lwt.Return (client, _) -> Io.close client
        | Lwt.Sleep | Lwt.Fail _ -> Lwt.return_unit)
      else
        match Lwt.state next with
        | Lwt.Return (client, client_addr) ->
          serve client client_addr;
          accept ()
        | Lwt.Sleep ->
          Lwt.cancel next;
          Lwt.return_unit
        | Lwt.Fail (Unix.Unix_error (error, _, _) as exn) ->
          (match Common.accept_error error with
          | Lasting -> Lwt.fail exn
          | Of_one_connection ->
            on_error exn;
            accept ()
          | Passing ->
            on_error exn;
            Lwt_unix.sleep Common.accept_pause >>= accept)
        | Lwt.Fail exn -> Lwt.fail exn
    in
    let rec all_ended () =
      if !live = 0
      then Lwt.return_unit
      else Lwt_condition.wait ended >>= all_ended
    in
    Lwt.finalize
      (fun () ->
         Lwt_unix.setsockopt listening SO_REUSEADDR true;
         if reuse_port then Lwt_unix.setsockopt listening SO_REUSEPORT true;
         Lwt_unix.bind listening addr >>= fun () ->
         Lwt_unix.listen listening backlog;
         on_listen (Lwt_unix.getsockname listening);
         accept ())
      (fun () -> Lwt_unix.close listening)
    >>= fun () -> Lwt.choose [ all_ended (); failed ]
end
