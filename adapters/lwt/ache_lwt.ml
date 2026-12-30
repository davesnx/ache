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
module Client_reuse = Ache.Ache_private.Client_reuse
module Deadlines = Ache.Ache_private.Deadlines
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

    (* [false]: the connection does not linger, and its write loop does not shut
       the send side. *)
    val half_closes : bool
    val failed : t -> exn -> unit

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
        let p =
          Lwt.catch (fun () -> close socket) (fun (_ : exn) -> Lwt.return_unit)
        in
        closing := Some p;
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
    ; (* The last write completed without a wait, and the write loop has not
         yielded since. *)
      mutable wrote_at_once : bool
    ; read_loop : unit -> unit
    ; read_into :
        Ache.Bigstring.t -> off:int -> len:int -> (int -> unit) -> unit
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

  let loop_exited l =
    if l.read_loop_exited && l.write_loop_exited then close_socket l

  let write_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    (try H.report_exn l.t exn with exn -> H.failed l.t exn);
    close_socket l

  let read_loop_done : type t fd. (t, fd) loop -> unit =
   fun l ->
    if not l.read_loop_exited
    then (
      l.read_loop_exited <- true;
      loop_exited l);
    let (module Io) = l.io in
    try Io.shutdown_receive l.socket with _ -> ()

  let read_failed : type t fd. (t, fd) loop -> exn -> unit =
   fun l exn ->
    let (module H) = l.hooks in
    match H.report_exn l.t exn with
    | () -> read_loop_done l
    | exception exn ->
      H.failed l.t exn;
      close_socket l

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
    let (module H) = l.hooks in
    let r = H.reader l.t in
    if len = 0
    then r.fail (Failure "ache-lwt: read buffer full")
    else
      let (module Io) = l.io in
      Lwt.on_any (Io.read l.socket buf ~off ~len) k r.fail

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
        | exception exn when Lwt.Exception_filter.run exn -> write_failed l exn
        | writing ->
          (match Lwt.state writing with
          | Lwt.Return result ->
            l.wrote_at_once <- true;
            written l result
          | Lwt.Fail exn -> write_failed l exn
          | Lwt.Sleep -> Lwt.on_any writing l.on_written l.on_write_failed))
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
      | () ->
        if not l.write_loop_exited
        then (
          l.write_loop_exited <- true;
          loop_exited l)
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
      ; wrote_at_once = false
      ; read_loop = (fun () -> run read_step l)
      ; read_into = (fun buf ~off ~len k -> read_into l buf ~off ~len k)
      ; on_input = (fun n -> input l n)
      ; on_input_failed = (fun exn -> input_failed l exn)
      ; write_loop = (fun () -> run write_step l)
      ; on_written = (fun result -> written l result)
      ; on_write_failed = (fun exn -> write_failed l exn)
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

(* The deadlines that share a clock: one heap, and a sleep that ends at the
   earliest. With Lwt's [select] and [poll] engines, a cancelled
   [Lwt_unix.sleep] stays in memory until no other sleep ends before it, so no
   sleep is cancelled.

   A connection's key in the heap is a time at which to look at it again. A
   deadline that moves later does not change it. *)
module Timers = struct
  type t =
    { clock : Clock.t
    ; deadlines : (float -> unit) Deadlines.t
    ; mutable wake : float (* the earliest end of a sleep *)
    }

  let all : (Clock.t * t) list ref = ref []

  let get clock =
    match List.assq_opt clock !all with
    | Some t -> t
    | None ->
      let t =
        { clock; deadlines = Deadlines.create ignore; wake = Float.infinity }
      in
      all := (clock, t) :: !all;
      t

  let rec wake_at t ~now at =
    if at < t.wake
    then (
      t.wake <- at;
      Lwt.on_success
        (t.clock.sleep (at -. now))
        (fun () ->
           if Float.equal t.wake at then t.wake <- Float.infinity;
           run t))

  and run t =
    let now = Clock.now t.clock in
    Deadlines.expire t.deadlines ~now (fun on_due ->
      try on_due now with exn -> !Lwt.async_exception_hook exn);
    wake_at t ~now (Deadlines.first t.deadlines)

  let schedule t (e : _ Deadlines.entry) at =
    if at < e.d.key
    then (
      Deadlines.schedule t.deadlines e at;
      if at < t.wake then wake_at t ~now:(Clock.now t.clock) at)
end

module Timer = struct
  type t =
    { timers : Timers.t
    ; entry : (float -> unit) Deadlines.entry
    }

  let create clock f =
    { timers = Timers.get clock; entry = Deadlines.entry (fun _ -> f ()) }

  let stop t = Deadlines.remove t.timers.deadlines t.entry

  let set t seconds =
    stop t;
    Timers.schedule t.timers t.entry (Clock.now t.timers.clock +. seconds)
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
  module Mailbox = Ache.Ache_private.Websocket_mailbox

  type t =
    { mailbox : Mailbox.t
    ; waiters : waiters
    }

  (* The oldest first. A waiter is [true] once its promise is resolved or
     cancelled. *)
  and waiters = { mutable waiting : (unit -> bool) list }

  exception Closed = Mailbox.Closed

  (* [Lwt.wakeup_later] can run a callback that adds a waiter. *)
  let rec still_waiting = function
    | [] -> []
    | resolved :: waiting when resolved () -> still_waiting waiting
    | resolved :: waiting -> resolved :: still_waiting waiting

  let changed t () =
    match t.waiting with
    | [] -> ()
    | waiting ->
      t.waiting <- [];
      (match still_waiting waiting with
      | [] -> ()
      | waiting -> t.waiting <- waiting @ t.waiting)

  let await t poll =
    match poll () with
    | Some result -> Lwt.return result
    | exception Closed -> Lwt.fail Closed
    | None ->
      changed t.waiters ();
      let p, u = Lwt.task () in
      let resolved () =
        (not (Lwt.is_sleeping p))
        ||
        match poll () with
        | Some result ->
          Lwt.wakeup_later u result;
          true
        | exception Closed ->
          Lwt.wakeup_later_exn u Closed;
          true
        | None -> false
      in
      t.waiters.waiting <- t.waiters.waiting @ [ resolved ];
      p

  let upgrade ?max_message_size ?headers reqd session =
    let waiters = { waiting = [] } in
    match
      Mailbox.upgrade ?max_message_size ?headers reqd ~changed:(changed waiters)
    with
    | Error _ as error -> error
    | Ok mailbox ->
      let connection = Mailbox.connection mailbox
      and sessions = Lwt.get Sessions.current in
      let running =
        Lwt.catch
          (fun () ->
             session { mailbox; waiters } >|= fun () ->
             (* Nothing reads the messages any more: close, unless the
                connection already ended. *)
             Ache.Websocket.close connection ~code:1000)
          (function
            | Closed ->
              Ache.Websocket.close connection ~code:1000;
              Lwt.return_unit
            | Lwt.Canceled
              when match sessions with
                   | Some sessions -> sessions.aborted
                   | None -> false ->
              Lwt.return_unit
            | exn ->
              Ache.Websocket.close connection ~code:1011;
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

  let send send t message =
    let connection = Mailbox.connection t.mailbox in
    send connection message;
    let p, u = Lwt.wait () in
    Ache.Websocket.flush connection (function
      | `Written -> Lwt.wakeup_later u ()
      | `Closed -> Lwt.wakeup_later_exn u Closed);
    p

  let send_text t message = send Ache.Websocket.send_text t message
  let send_binary t message = send Ache.Websocket.send_binary t message
  let receive t = await t (fun () -> Mailbox.receive t.mailbox)
  let ping t payload = await t (Mailbox.ping t.mailbox payload)
  let client_close t = Mailbox.client_close t.mailbox
  let close ?reason t ~code = await t (Mailbox.close ?reason t.mailbox ~code)
end

let current_date = Ache.Ache_private.Http_date.now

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
      ; timers : Timers.t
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

    type connection =
      { connection : Ache.Server_connection.t
      ; life : Lifecycle.t
      ; socket : socket
      ; settings : settings
      ; reader : IO_loop.reader
      ; entry : (float -> unit) Deadlines.entry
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

    (* Stops the timers and closes the socket, once, then resolves [ended]. What
       waits for the close does not hold the connection and its buffers. *)
    let close c =
      if not c.closing
      then (
        c.closing <- true;
        Deadlines.leave c.settings.timers.deadlines c.entry;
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

    let arm c =
      let next = Lifecycle.next c.life in
      if next < c.entry.d.key
      then Timers.schedule c.settings.timers c.entry next

    (* The socket read stays, to the close. *)
    let stop_reading c exn =
      let (_ : bool) = Lifecycle.shut_receive c.life in
      IO_loop.interrupt c.reader exn

    let act c : Lifecycle.action -> unit = function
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

    let on_due c now =
      (if Lifecycle.next c.life <= now
       then
         match Lifecycle.expired c.life ~now with
         | action -> act c action
         | exception exn -> stop_reading c exn);
      arm c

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
      let half_closes = true
      let failed c exn = Sessions.fail c.sessions exn

      let writev c iovecs =
        let writing = Io.writev c.socket iovecs in
        match c.settings.timeouts.write with
        | Some _ when Lwt.is_sleeping writing ->
          if Lifecycle.write_clock_stopped c.life
          then (
            Lifecycle.start_write_clock c.life ~now:(now c ());
            arm c);
          let aborted, abort = Lwt.task () in
          c.abort_write <- Some abort;
          Lwt.pick [ writing; (aborted >|= fun () -> `Closed) ]
        | Some _ | None -> writing
    end

    let drain c ~grace ~ended =
      act c (Lifecycle.drain c.life ~now:(now c ()));
      match grace with
      | None -> ()
      | Some seconds ->
        let timer =
          Timer.create c.settings.clock (fun () ->
            cancel c;
            Sessions.abort c.sessions)
        in
        Timer.set timer seconds;
        Lwt.on_termination ended (fun () -> Timer.stop timer)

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
          ; entry = Deadlines.entry ignore
          ; read_body = false
          ; abort_write = None
          ; ended
          ; notify_ended
          ; closing = false
          ; sessions
          }
        in
        c.entry.value <- on_due c;
        IO_loop.start
          io
          hooks
          c
          ~read_buffer:(Buffer.create settings.config.read_buffer_size)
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
        ; timers = Timers.get clock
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
      { reuse : Client_reuse.t
      ; close : unit -> unit Lwt.t
      }

    let shutdown t =
      Upgradable.shutdown (Client_reuse.runtime t.reuse);
      t.close ()

    let create_connection ?(config = Ache.Config.default) socket =
      let close = IO_loop.close_once Io.close socket in
      let reuse =
        Client_reuse.create
          ~config
          ~input_waiting:(fun () -> Idle.input_waiting socket)
          ~close:(fun runtime ->
            Upgradable.shutdown runtime;
            let (_ : unit Lwt.t) = close () in
            ())
      in
      let reader = IO_loop.reader ()
      and life = Lifecycle.client reuse in
      let timers = Timers.get Clock.monotonic
      and entry = Deadlines.entry ignore in
      let arm () = Timers.schedule timers entry (Lifecycle.next life) in
      entry.value <-
        (fun now ->
          if Lifecycle.next life <= now
          then ignore (Lifecycle.expired life ~now : Lifecycle.action);
          arm ());
      let module Observed = struct
        include Upgradable

        let reader (_ : t) = reader
        let now (_ : t) = Clock.monotonic.now

        let read_starts (_ : t) =
          Lifecycle.read_starts life ~now:(Ache.Ache_private.Clock.monotonic ())

        let received (_ : t) n =
          Lifecycle.received life ~now:(Ache.Ache_private.Clock.monotonic ()) n

        let arm (_ : t) = arm ()
        let life (_ : t) = life
        let act (_ : t) (_ : Lifecycle.action) = ()
        let pause (_ : t) = IO_loop.pause ()

        let close (_ : t) =
          Deadlines.leave timers.deadlines entry;
          close ()

        let half_closes = false
        let failed (_ : t) (_ : exn) = ()
        let writev (_ : t) iovecs = Io.writev socket iovecs
      end
      in
      IO_loop.start
        (module Io)
        (module Observed)
        (Client_reuse.runtime reuse)
        ~read_buffer:(Client_reuse.read_buffer reuse)
        socket;
      Lwt.return { reuse; close }

    let request
          t
          ?flush_headers_immediately
          request
          ~error_handler
          ~response_handler
      =
      Client_reuse.request
        t.reuse
        ~now:Clock.monotonic.now
        ?flush_headers_immediately
        request
        ~error_handler
        ~response_handler

    let is_closed t = Upgradable.is_closed (Client_reuse.runtime t.reuse)
    let upgrade t impl = Upgradable.upgrade (Client_reuse.runtime t.reuse) impl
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

  let writev socket iovecs =
    let lwt_iovecs = Lwt_unix.IO_vectors.create () in
    append_iovecs lwt_iovecs iovecs;
    match Lwt_unix.writev socket lwt_iovecs with
    | writing ->
      (match Lwt.state writing with
      | Lwt.Return n -> written n
      | Lwt.Fail exn -> write_failed exn
      | Lwt.Sleep -> Lwt.try_bind (fun () -> writing) written write_failed)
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
