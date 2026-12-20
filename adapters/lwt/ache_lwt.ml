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
    val starts : t -> unit
    val waits : t -> unit
    val returned : t -> int -> unit

    (* The read returned without a wait. *)
    val pause : t -> unit Lwt.t

    (* Closes the socket. Does not fail. *)
    val close : t -> unit Lwt.t
    val writer_waits : t -> unit
    val on_write_failure : t -> unit

    (* [None]: the connection does not linger, and its write loop does not shut
       the send side. *)
    val linger : (t -> ((unit -> unit) -> unit) option) option
    val failed : t -> exn -> unit
    val release : t -> Buffer.t -> unit

    val writev :
       t
      -> Ache.Bigstring.t Ache.Iovec.t list
      -> [ `Closed | `Ok of int ] Lwt.t
  end

  let waiting r = Lwt.is_sleeping r.reading

  let interrupt r exn =
    if Lwt.is_sleeping r.reading
    then (
      r.left <- Some (Lwt.wait ());
      Lwt.wakeup_later_exn r.resolver exn)

  let pending_left r =
    match r.left with
    | Some (left, _) when Lwt.is_sleeping left -> Some left
    | Some _ | None -> None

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

  let read (type fd) (module Io : IO with type socket = fd) socket read_buffer =
    let p, u = Lwt.wait () in
    Buffer.put
      ~f:(fun buf ~off ~len k ->
        if len = 0
        then Lwt.wakeup_later_exn u (Failure "ache-lwt: read buffer full")
        else
          Lwt.on_any (Io.read socket buf ~off ~len) k (Lwt.wakeup_later_exn u))
      read_buffer
      (fun n -> Lwt.wakeup_later u n);
    p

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
    ; (* A read saw the end of input, so a linger would read nothing. *)
      mutable eof : bool
    ; (* The write loop shut the send side. [on_send_shut]: the linger waits for
         it to arm its deadline. *)
      mutable send_shut : bool
    ; mutable on_send_shut : unit -> unit
    ; (* The socket closes when both loops have exited, or at once when one
         fails. *)
      mutable closing : bool
    ; mutable running : int
    ; mutable read_loop_exited : bool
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
    if not l.closing
    then (
      l.closing <- true;
      let (module H) = l.hooks in
      let (_ : unit Lwt.t) = H.close l.t in
      ())

  let release : type t fd. (t, fd) loop -> unit =
   fun l ->
    if l.running = 0 && l.in_flight = 0 && not l.released
    then (
      l.released <- true;
      let (module H) = l.hooks in
      H.release l.t l.read_buffer)

  let read_ended l =
    l.in_flight <- l.in_flight - 1;
    release l

  (* Called once by each loop. *)
  let loop_exited l =
    l.running <- l.running - 1;
    if l.running = 0 then close_socket l;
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

  (* The bytes of the next read: those left in the read buffer, an interrupted
     socket read (its bytes are the next input), or a new socket read. *)
  let next_input : type t fd. (t, fd) loop -> int Lwt.t =
   fun l ->
    let (module H) = l.hooks in
    if Buffer.unread l.read_buffer
    then read_nothing
    else
      let reader = H.reader l.t in
      match resume reader with
      | Some left ->
        H.starts l.t;
        if Lwt.is_sleeping left then H.waits l.t;
        left
      | None ->
        H.starts l.t;
        let reading = read_interruptible l reader in
        if Lwt.is_sleeping reading
        then (
          H.waits l.t;
          reading)
        else (
          match Lwt.state reading with
          | Lwt.Return (_ : int) ->
            let paused = H.pause l.t in
            if Lwt.is_sleeping paused
            then paused >>= fun () -> reading
            else reading
          | Lwt.Fail (_ : exn) | Lwt.Sleep -> reading)

  (* Lingering close (RFC 9112 9.6): reads and drops input until the end of
     input, or until the send side is shut and the deadline that [arm] sets
     passes, so that the close does not reset the connection under unread input
     and the peer can read the last response. The drain runs on callbacks; at
     the deadline the read loop ends at once, and the socket read in progress is
     left to the close. *)
  let lingering : type t fd. (t, fd) loop -> ((unit -> unit) -> unit) -> unit =
   fun l arm ->
    let (module H) = l.hooks in
    let read_buffer = l.read_buffer in
    let drop () =
      let (_ : int) = Buffer.get read_buffer ~f:(fun _ ~off:_ ~len -> len) in
      ()
    in
    let read () =
      match read l.io l.socket read_buffer with
      | reading ->
        if Lwt.is_sleeping reading
        then (
          l.in_flight <- l.in_flight + 1;
          Lwt.on_termination reading (fun () -> read_ended l));
        reading
      | exception exn -> Lwt.fail exn
    in
    let ended = ref false in
    let finish () =
      if not !ended
      then (
        ended := true;
        drop ();
        read_loop_done l)
    in
    let rec drain reading =
      match Lwt.state reading with
      | Lwt.Sleep ->
        Lwt.on_any
          reading
          (fun (_ : int) ->
             if not !ended
             then (
               drop ();
               drain (read ())))
          (fun (_ : exn) -> finish ())
      | Lwt.Return (_ : int) ->
        (* Input was ready at once: [pause] lets other connections and the
           timers run, or a client that always has input ready would keep the
           drain from returning to [Lwt_main], and its deadline from passing. *)
        drop ();
        let next () = if not !ended then drain (read ()) in
        let paused = pause () in
        if Lwt.is_sleeping paused then Lwt.on_success paused next else next ()
      | Lwt.Fail (_ : exn) -> finish ()
    in
    drop ();
    let reading =
      match pending_left (H.reader l.t) with
      | Some left -> left
      | None -> read ()
    in
    match Lwt.state reading with
    | Lwt.Fail (_ : exn) ->
      (* The end of input, or an error: no deadline. *)
      finish ()
    | Lwt.Sleep | Lwt.Return (_ : int) ->
      let arm () = if not !ended then arm finish in
      if l.send_shut then arm () else l.on_send_shut <- arm;
      drain reading

  let rec read_step : type t fd. (t, fd) loop -> unit =
   fun l ->
    let (module H) = l.hooks in
    match H.next_read_operation l.t with
    | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn
    | `Read ->
      (match next_input l with
      | exception exn when Lwt.Exception_filter.run exn -> input_failed l exn
      | reading ->
        (match Lwt.state reading with
        | Lwt.Return n -> input l n
        | Lwt.Fail exn -> input_failed l exn
        | Lwt.Sleep -> Lwt.on_any reading l.on_input l.on_input_failed))
    | `Yield ->
      (match H.yield_reader l.t l.read_loop with
      | () -> ()
      | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn)
    | `Close ->
      (match
         match H.linger with
         | Some lingers when not l.eof -> lingers l.t
         | Some _ | None -> None
       with
      | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn
      | Some arm ->
        (match lingering l arm with
        | () -> ()
        | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn)
      | None -> read_loop_done l)

  and input : type t fd. (t, fd) loop -> int -> unit =
   fun l n ->
    let (module H) = l.hooks in
    match
      H.returned l.t n;
      Buffer.get l.read_buffer ~f:(H.read l.t)
    with
    | (_ : int) -> read_step l
    | exception exn when Lwt.Exception_filter.run exn -> input_failed l exn

  and input_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    match exn with
    | Interrupted -> read_step l
    | End_of_file ->
      let (module H) = l.hooks in
      l.eof <- true;
      (match Buffer.get l.read_buffer ~f:(H.read_eof l.t) with
      | (_ : int) -> read_step l
      | exception exn when Lwt.Exception_filter.run exn -> read_failed l exn)
    | exn -> read_failed l exn

  let rec write_step : type t fd. (t, fd) loop -> unit =
   fun l ->
    let (module H) = l.hooks in
    match H.next_write_operation l.t with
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
         H.writer_waits l.t;
         H.yield_writer l.t l.write_loop
       with
      | () -> ()
      | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn)
    | `Close _ ->
      (match
         H.writer_waits l.t;
         if Option.is_some H.linger
         then (
           let (module Io) = l.io in
           (try Io.shutdown_send l.socket with _ -> ());
           l.send_shut <- true;
           let on_send_shut = l.on_send_shut in
           l.on_send_shut <- ignore;
           on_send_shut ())
       with
      | () -> write_loop_exits l
      | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn)

  and written : type t fd. (t, fd) loop -> [ `Closed | `Ok of int ] -> unit =
   fun l result ->
    let (module H) = l.hooks in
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
      ; eof = false
      ; send_shut = false
      ; on_send_shut = ignore
      ; closing = false
      ; running = 2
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
end

module Timeout = struct
  (* Deadlines are in microseconds, so that a [set] neither allocates nor calls
     [caml_modify]. They need a 63-bit [int]: ache-lwt is 64-bit only (decision
     0027). A [set] of a queued timeout only moves [at]; the queue keeps it at
     [queued_at] until [run] meets it and puts it back in order. All timeouts of
     a queue have one length, so a [set] never moves a deadline earlier. *)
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
    ; mutable sleeping : bool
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
            ; sleeping = false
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

  (* The deadline of [t] is set and has not passed. *)
  let pending t = t.next != t

  let stop t =
    t.prev.next <- t.next;
    t.next.prev <- t.prev;
    t.prev <- t;
    t.next <- t

  let[@inline] now queue =
    if queue.clock == Clock.monotonic
    then int_of_float (Ache.Ache_private.Clock.monotonic () *. 1e6)
    else int_of_float (queue.clock.now () *. 1e6)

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
    let front = queue.root.next in
    if front == queue.root
    then queue.sleeping <- false
    else
      Lwt.on_success
        (queue.clock.sleep (float (front.at - now) /. 1e6))
        (run queue)

  let set_at t at =
    let queue = t.queue in
    (match t.expired with
    | Some (p, _) when not (Lwt.is_sleeping p) -> t.expired <- None
    | Some _ | None -> ());
    t.at <- at;
    if t.next == t then enqueue queue t;
    if not queue.sleeping
    then (
      queue.sleeping <- true;
      Lwt.on_success (queue.clock.sleep queue.seconds) (run queue))

  let set t = set_at t (now t.queue + t.queue.span)
  let set_next t = set_at t (t.at + t.queue.span)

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

    let check_timeout =
      Ache.Ache_private.Server_timeouts.check
        ~caller:"Ache_lwt.Server.create_connection_handler"

    let progress_bytes = Ache.Ache_private.Server_timeouts.progress_bytes

    (* The body clock counts in ticks of a tenth of [body_timeout], so that all
       connections share one [Timeout] queue for each [body_timeout]. *)
    let body_ticks = 10

    let linger_without_idle_timeout =
      Ache.Ache_private.Server_timeouts.linger_without_idle_timeout

    (* WebSocket state of a connection, made when a WebSocket needs it. *)
    type websocket =
      { (* Close timer of a WebSocket: a fixed deadline from the moment the
           server's close frame is queued. The messages that still arrive do not
           restart it, and it is not stopped: a connection closes only once.
           Made, and set, when the close frame is queued. *)
        mutable close_timer : Timeout.t option
      }

    (* The phase of the read in progress, from
       [Ache.Server_connection.read_timeout] when it started. *)
    type phase =
      [ `Idle
      | `Head
      | `Body
      | `Close
      | `None
      ]

    type settings =
      { config : Ache.Config.t
      ; clock : Clock.t
      ; idle_timeout : float option
      ; head_timeout : float option
      ; body_timeout : float option
      ; (* The length of a body clock tick. *)
        tick_timeout : float option
      ; close_timeout : float option
      ; write_timeout : float option
      ; keep_alive_timeout : int option
      ; date : (unit -> string) option
      ; stop : unit Lwt.t option
      ; grace : float option
      ; request_handler : addr -> Ache.Request_descriptor.t -> unit
      ; error_handler : addr -> Ache.Server_connection.error_handler
      ; (* [ended] fails with the exception that failed the connection. *)
        report : bool
      }

    (* The timeouts of a connection and their state. Each timer is made on its
       first [set], so that a connection pays only for the timers it uses.

       A read that waits has at most one deadline: the timer in [armed]. The
       timer's callback runs the action that [read_timeout] gives at that
       moment, then ends the read with [IO_loop.interrupt]. The socket read
       stays: the next read, or the linger, takes its bytes. *)
    type timers =
      { socket : socket
      ; settings : settings
      ; reader : IO_loop.reader
      ; mutable phase : phase
      ; mutable armed : Timeout.t option
      ; mutable head_timer : Timeout.t option
      ; mutable head_armed : bool
      ; mutable idle_timer : Timeout.t option
      ; (* Between requests the idle timer runs 1 s longer than the [Keep-Alive]
           hint, so that a client that trusts the hint does not write into a
           connection that is closing. Without a hint, it is the idle timer. *)
        mutable between_requests_timer : Timeout.t option
      ; (* Body clock: ticks counted while a read waits in the [`Body] phase,
           and bytes read in that phase since the last restart. *)
        mutable tick_timer : Timeout.t option
      ; mutable ticks : int
      ; mutable body_progress : int
      ; mutable ticking : bool
      ; (* Write clock: runs while output waits to be written; restarts when all
           of it is written or after [progress_bytes]. *)
        mutable write_timer : Timeout.t option
      ; mutable written : int
      ; mutable write_clock : bool
      ; (* Made when the connection lingers, so that a keep-alive connection
           does not pay for it. *)
        mutable linger_timer : Timeout.t option
      ; mutable websocket : websocket option
      ; (* Resolves when the socket is closed, the timers are stopped and the
           WebSocket sessions have ended. *)
        ended : unit Lwt.t
      ; notify_ended : unit Lwt.u
      ; mutable closing : bool
      ; sessions : Sessions.t
      }

    type connection =
      { connection : Ache.Server_connection.t
      ; timers : timers
      }

    let upgraded c =
      match Ache.Server_connection.upgrade_state c.connection with
      | `Websocket | `Other -> true
      | `None -> false

    let is_websocket c =
      match Ache.Server_connection.upgrade_state c.connection with
      | `Websocket -> true
      | `None | `Other -> false

    let websocket t =
      match t.websocket with
      | Some websocket -> websocket
      | None ->
        let websocket = { close_timer = None } in
        t.websocket <- Some websocket;
        websocket

    let close_timer t =
      match t.websocket with
      | Some { close_timer; _ } -> close_timer
      | None -> None

    let stop_timers t =
      Option.iter Timeout.stop t.head_timer;
      Option.iter Timeout.stop (close_timer t);
      Option.iter Timeout.stop t.idle_timer;
      Option.iter Timeout.stop t.between_requests_timer;
      Option.iter Timeout.stop t.tick_timer;
      Option.iter Timeout.stop t.write_timer;
      Option.iter Timeout.stop t.linger_timer

    (* Closes the socket once, then stops the timers and resolves [ended]. *)
    let close t () =
      if not t.closing
      then (
        t.closing <- true;
        let resolve () =
          match t.sessions.failure with
          | Some exn when t.settings.report ->
            Lwt.wakeup_later_exn t.notify_ended exn
          | Some _ | None -> Lwt.wakeup_later t.notify_ended ()
        in
        let closed () =
          stop_timers t;
          if t.sessions.running = []
          then resolve ()
          else Lwt.on_termination (Sessions.wait t.sessions) resolve
        in
        match Io.close t.socket with
        | closing -> Lwt.on_termination closing closed
        | exception (_ : exn) -> closed ());
      t.ended

    let restart_body_clock t =
      t.ticks <- 0;
      t.body_progress <- 0

    (* The head timer runs only while it is armed. *)
    let stop_head_timer t =
      if t.head_armed
      then (
        t.head_armed <- false;
        Option.iter Timeout.stop t.head_timer)

    let phase_of = function
      | Some (((`Idle | `Head | `Body | `Close) as phase), _) ->
        (phase :> phase)
      | None -> `None

    let same_phase (a : phase) (b : phase) =
      match a, b with
      | `Idle, `Idle | `Head, `Head | `Body, `Body | `Close, `Close -> true
      | (`Idle | `Head | `Body | `Close | `None), _ -> false

    (* [armed] is the deadline of the last read that waited; it counts only
       while the read loop waits ([IO_loop.waiting]). Writing it only when it
       changes saves a [caml_modify] for each read. *)
    let arm t armed = if t.armed != armed then t.armed <- armed

    let is_armed t timer =
      match t.armed with
      | Some armed -> armed == timer && IO_loop.waiting t.reader
      | None -> false

    (* The deadline of the waiting read passed: run the action of [phase], if
       the connection is still in it, and end the read. The action stops the
       reads of the connection, so the read loop goes on to close. *)
    let rec expire c (phase : phase) =
      let t = c.timers in
      t.armed <- None;
      let timeout = Ache.Server_connection.read_timeout c.connection in
      match timeout with
      | Some (now, action) when same_phase (now :> phase) phase ->
        (match action () with
        | () -> IO_loop.interrupt t.reader IO_loop.Interrupted
        | exception exn -> IO_loop.interrupt t.reader exn)
      | Some _ | None ->
        (match Ache.Server_connection.next_read_operation c.connection with
        | `Read ->
          (* The read waits in another phase: it takes that phase's deadline. *)
          start c timeout;
          wait c
        | `Yield | `Close -> IO_loop.interrupt t.reader IO_loop.Interrupted)

    and on_expire c phase timer = if is_armed c.timers timer then expire c phase

    (* One tick of the body clock. A tick that ends while no read waits in the
       [`Body] phase is not counted, and the clock stops until the next such
       read. *)
    and tick c timer =
      let t = c.timers in
      if is_armed t timer
      then (
        t.ticks <- t.ticks + 1;
        if t.ticks >= body_ticks
        then (
          t.ticking <- false;
          expire c `Body)
        else Timeout.set_next timer)
      else t.ticking <- false

    and head_timer c seconds =
      let t = c.timers in
      match t.head_timer with
      | Some timer -> timer
      | None ->
        let timer =
          Timeout.create_with
            ~clock:t.settings.clock
            seconds
            (on_expire c `Head)
        in
        t.head_timer <- Some timer;
        timer

    and idle_timer c =
      let t = c.timers in
      match t.idle_timer, t.settings.idle_timeout with
      | (Some _ as timer), _ -> timer
      | None, None -> None
      | None, Some seconds ->
        let timer =
          Some
            (Timeout.create_with
               ~clock:t.settings.clock
               seconds
               (on_expire c `Idle))
        in
        t.idle_timer <- timer;
        timer

    and between_requests_timer c =
      let t = c.timers in
      match t.between_requests_timer, t.settings.idle_timeout with
      | (Some _ as timer), _ -> timer
      | None, Some seconds when Option.is_some t.settings.keep_alive_timeout ->
        let timer =
          Some
            (Timeout.create_with
               ~clock:t.settings.clock
               (seconds +. 1.)
               (on_expire c `Idle))
        in
        t.between_requests_timer <- timer;
        timer
      | None, (Some _ | None) -> idle_timer c

    and tick_timer c seconds =
      let t = c.timers in
      match t.tick_timer with
      | Some _ as timer -> timer
      | None ->
        let timer =
          Some (Timeout.create_with ~clock:t.settings.clock seconds (tick c))
        in
        t.tick_timer <- timer;
        timer

    (* Arms the close timer when the server's close frame is queued. The frame
       wakes the writer, whoever queued it: [Ache_lwt.Websocket] or the callback
       API. A read that waits in the [`Idle] phase takes it as its deadline. *)
    and observe_close c timeout =
      let t = c.timers in
      match timeout, t.settings.close_timeout with
      | Some (`Close, _), Some seconds
        when Option.is_none (close_timer t) && is_websocket c ->
        let websocket = websocket t in
        let timer =
          Timeout.create_with
            ~clock:t.settings.clock
            seconds
            (on_expire c `Close)
        in
        websocket.close_timer <- Some timer;
        Timeout.set timer;
        (match t.phase with
        | `Idle when IO_loop.waiting t.reader ->
          Option.iter Timeout.stop t.idle_timer;
          t.armed <- websocket.close_timer
        | `Idle | `Head | `Body | `Close | `None -> ())
      | Some ((`Idle | `Head | `Body | `Close), _), _ | None, _ -> ()

    (* A read starts in the phase of [timeout]: the head clock starts with the
       first read of the [`Head] phase and stops outside it. *)
    and start c timeout =
      let t = c.timers in
      (match t.settings.head_timeout with
      | None -> ()
      | Some seconds ->
        (match timeout with
        | Some (`Head, _) ->
          if not t.head_armed
          then (
            t.head_armed <- true;
            Timeout.set (head_timer c seconds))
        | Some ((`Idle | `Body | `Close), _) | None -> stop_head_timer t));
      observe_close c timeout;
      t.phase <- phase_of timeout

    (* The read waits: arm the deadline of its phase. The head and close timers
       are not set again; when they already expired, so does the read. *)
    and wait c =
      let t = c.timers in
      match t.phase with
      | `Idle ->
        let armed =
          if upgraded c then idle_timer c else between_requests_timer c
        in
        Option.iter Timeout.set armed;
        arm t armed
      | `Head ->
        (match t.head_timer with
        | Some timer as armed when t.head_armed ->
          if Timeout.pending timer then arm t armed else expire c `Head
        | Some _ | None -> arm t None)
      | `Body ->
        (match t.settings.tick_timeout with
        | Some seconds ->
          let armed = tick_timer c seconds in
          arm t armed;
          if not t.ticking
          then (
            t.ticking <- true;
            Option.iter Timeout.set armed)
        | None -> arm t None)
      | `Close ->
        (match close_timer t with
        | Some timer as armed ->
          if Timeout.pending timer then arm t armed else expire c `Close
        | None -> arm t None)
      | `None -> arm t None

    let write_timer t seconds =
      match t.write_timer with
      | Some timer -> timer
      | None ->
        let timer = Timeout.create ~clock:t.settings.clock seconds in
        t.write_timer <- Some timer;
        timer

    let observe_close_on_write c =
      match c.timers.settings.close_timeout with
      | Some _ when Option.is_none (close_timer c.timers) && is_websocket c ->
        observe_close c (Ache.Server_connection.read_timeout c.connection)
      | Some _ | None -> ()

    (* Lingering close: after the send side is shut, input is read and dropped
       for at most [idle_timeout] (or [linger_without_idle_timeout]) more, when
       the client may still be sending ({!Ache.Server_connection.lingers}). *)
    let linger c =
      let t = c.timers in
      if not (Ache.Server_connection.lingers c.connection)
      then None
      else
        Some
          (fun on_expire ->
            let timer =
              Timeout.create_with
                ~clock:t.settings.clock
                (Option.value
                   t.settings.idle_timeout
                   ~default:linger_without_idle_timeout)
                (fun (_ : Timeout.t) -> on_expire ())
            in
            t.linger_timer <- Some timer;
            Timeout.set timer)

    let cancel c =
      (try Ache.Server_connection.shutdown c.connection with _ -> ());
      let (_ : unit Lwt.t) = close c.timers () in
      ()

    let stop_write_clock t =
      if t.write_clock
      then (
        t.write_clock <- false;
        Option.iter Timeout.stop t.write_timer)

    (* The write clock starts when a write waits: a write that completes at once
       leaves it as it is. *)
    let writev c seconds iovecs =
      let t = c.timers in
      let writing = Io.writev t.socket iovecs in
      if not (Lwt.is_sleeping writing)
      then (
        (if t.write_clock
         then
           match Lwt.state writing with
           | Lwt.Return (`Ok n) ->
             t.written <- t.written + n;
             if t.written >= progress_bytes
             then (
               t.written <- 0;
               Option.iter Timeout.set t.write_timer)
           | Lwt.Return `Closed | Lwt.Fail _ | Lwt.Sleep -> ());
        writing)
      else
        let timer = write_timer t seconds in
        if not t.write_clock
        then (
          t.write_clock <- true;
          t.written <- 0;
          Timeout.set timer);
        let timed_out = ref false in
        Lwt.pick
          [ ( writing >|= fun result ->
              if !timed_out
              then `Closed
              else (
                (match result with
                | `Ok n ->
                  t.written <- t.written + n;
                  if t.written >= progress_bytes
                  then (
                    t.written <- 0;
                    Timeout.set timer)
                | `Closed -> ());
                result) )
          ; ( Timeout.expired timer >>= fun () ->
              t.write_clock <- false;
              cancel c;
              if Lwt.is_sleeping writing
              then (
                timed_out := true;
                fst (Lwt.task ()))
              else Lwt.return `Closed )
          ]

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
        let operation =
          Ache.Server_connection.next_write_operation c.connection
        in
        observe_close_on_write c;
        operation

      let report_write_result c result =
        Ache.Server_connection.report_write_result c.connection result

      let yield_writer c k = Ache.Server_connection.yield_writer c.connection k
      let report_exn c exn = Ache.Server_connection.report_exn c.connection exn
      let is_closed c = Ache.Server_connection.is_closed c.connection
      let shutdown c = Ache.Server_connection.shutdown c.connection
      let reader c = c.timers.reader
      let starts c = start c (Ache.Server_connection.read_timeout c.connection)
      let waits c = wait c

      let returned c n =
        let t = c.timers in
        match t.phase, t.settings.tick_timeout with
        | `Body, Some _ ->
          t.body_progress <- t.body_progress + n;
          if t.body_progress >= progress_bytes then restart_body_clock t
        | (`Idle | `Head | `Body | `Close | `None), _ -> ()

      let pause c =
        match c.timers.phase with
        | `Body -> IO_loop.body_pause ()
        | `Idle | `Head | `Close | `None -> IO_loop.pause ()

      let close c = close c.timers ()
      let writer_waits c = stop_write_clock c.timers
      let on_write_failure _ = ()
      let linger = Some linger
      let failed c exn = Sessions.fail c.timers.sessions exn

      let release c read_buffer =
        (match Ache.Server_connection.upgrade_state c.connection with
        | `None | `Websocket -> Buffer.release read_buffer
        | `Other -> ());
        Ache.Ache_private.Server_connection.release c.connection

      let writev c iovecs =
        match c.timers.settings.write_timeout with
        | Some seconds -> writev c seconds iovecs
        | None -> Io.writev c.timers.socket iovecs
    end

    let drain c ~grace ~ended =
      Ache.Server_connection.drain c.connection;
      (* A drained idle connection reads nothing more. A drain ends the reads of
         a WebSocket at once (it sends 1001 and stops reading): only an idle
         read needs waking. *)
      (match c.timers.phase with
      | `Idle -> IO_loop.interrupt c.timers.reader IO_loop.Interrupted
      | `Head | `Body | `Close | `None -> ());
      match grace with
      | None -> ()
      | Some seconds ->
        let timer = Timeout.create ~clock:c.timers.settings.clock seconds in
        Timeout.set timer;
        Lwt.on_termination
          (Lwt.choose [ Timeout.expired timer; ended ])
          (fun () ->
             Timeout.stop timer;
             if Lwt.is_sleeping ended
             then (
               cancel c;
               Sessions.abort c.timers.sessions))

    let io = (module Io : IO with type socket = socket)
    let hooks = (module Observed : IO_loop.HOOKS with type t = connection)

    let connect settings socket client_addr =
      check_timeout "idle_timeout" settings.idle_timeout;
      check_timeout "head_timeout" settings.head_timeout;
      check_timeout "body_timeout" settings.body_timeout;
      check_timeout "write_timeout" settings.write_timeout;
      check_timeout "close_timeout" settings.close_timeout;
      check_timeout "grace" settings.grace;
      match settings.stop with
      | Some stop when not (Lwt.is_sleeping stop) ->
        IO_loop.close_once Io.close socket ()
      | stop ->
        let ended, notify_ended = Lwt.wait () in
        let timers =
          { socket
          ; settings
          ; reader = IO_loop.reader ()
          ; phase = `None
          ; armed = None
          ; head_timer = None
          ; head_armed = false
          ; idle_timer = None
          ; between_requests_timer = None
          ; tick_timer = None
          ; ticks = 0
          ; body_progress = 0
          ; ticking = false
          ; write_timer = None
          ; written = 0
          ; write_clock = false
          ; linger_timer = None
          ; websocket = None
          ; ended
          ; notify_ended
          ; closing = false
          ; sessions = Sessions.create ()
          }
        in
        let error_handler ?request error start_response =
          try
            settings.error_handler client_addr ?request error start_response
          with
          | exn ->
            let bt = Printexc.get_raw_backtrace () in
            Sessions.fail timers.sessions exn;
            Printexc.raise_with_backtrace exn bt
        in
        let current = Some timers.sessions in
        let connection =
          Ache.Server_connection.create
            ~config:settings.config
            ~error_handler
            ?date:settings.date
            ?keep_alive_timeout:settings.keep_alive_timeout
            (fun reqd ->
               stop_head_timer timers;
               restart_body_clock timers;
               Lwt.with_value Sessions.current current (fun () ->
                 settings.request_handler client_addr reqd))
        in
        let c = { connection; timers } in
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
      let settings =
        { config
        ; clock
        ; idle_timeout
        ; head_timeout
        ; body_timeout
        ; tick_timeout =
            Option.map (fun seconds -> seconds /. float body_ticks) body_timeout
        ; close_timeout
        ; write_timeout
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

        let starts (_ : t) = ()
        let waits (_ : t) = ()
        let returned (_ : t) (_ : int) = ()
        let pause (_ : t) = IO_loop.pause ()

        let close (_ : t) =
          let closing = close () in
          Lwt.on_termination closing (fun () ->
            Option.iter Timeout.stop reuse.timer;
            reuse.timer <- None);
          closing

        let writer_waits (_ : t) = ()

        let on_write_failure (_ : t) =
          if not reuse.upgraded
          then Ache.Client_connection.report_write_result connection `Closed

        let linger = None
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

    let request
          t
          ?flush_headers_immediately
          request
          ~error_handler
          ~response_handler
      =
      (* Past the [Keep-Alive] deadline, the request gets [`Connection_closed]
         and nothing is written. *)
      (match t.reuse.deadline with
      | Some deadline when Ache.Ache_private.Clock.monotonic () >= deadline ->
        Upgradable.shutdown t.runtime;
        Lwt.async t.close
      | Some _ | None -> ());
      t.reuse.deadline <- None;
      Option.iter Timeout.stop t.reuse.timer;
      t.reuse.timer <- None;
      (* Response bytes that wait on an idle connection would be taken as the
         response to this request: close the connection instead. *)
      if
        Ache.Ache_private.Client_connection.is_waiting t.connection
        && (!(t.unread) || Idle.input_waiting t.socket)
      then Upgradable.shutdown t.runtime;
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

  let accept_pause = 0.1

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
      let next = Lwt_unix.accept listening in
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
        | Lwt.Fail exn when Common.accept_pauses exn ->
          on_error exn;
          Lwt_unix.sleep accept_pause >>= accept
        | Lwt.Fail exn when Common.accept_retries exn ->
          on_error exn;
          accept ()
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
