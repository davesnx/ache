(*----------------------------------------------------------------------------
  Copyright (c) 2018 Inhabited Type LLC. Copyright (c) 2018 Anton Bachin
  Copyright (c) 2019 António Nuno Monteiro. Copyright (c) 2022 António Nuno
  Monteiro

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

open Eio.Std
module Buffer = Ache.Ache_private.Runtime.Buffer
module Upgradable = Ache.Ache_private.Runtime.Upgradable
module Client_reuse = Ache.Ache_private.Client_reuse
module Deadlines = Ache.Ache_private.Deadlines
module Timerfd = Ache_unix.Timerfd
module Lifecycle = Ache.Ache_private.Lifecycle

module Time = struct
  type t =
    { now : unit -> float
    ; sleep : float -> unit
    ; system : bool
    ; clock : float Eio.Time.clock_ty Eio.Resource.t option
    }

  let system =
    { now = (fun () -> Ache.Ache_private.Clock.monotonic ())
    ; sleep = Eio_unix.sleep
    ; system = true
    ; clock = None
    }

  let of_clock clock =
    { now = (fun () -> Eio.Time.now clock)
    ; sleep = Eio.Time.sleep clock
    ; system = false
    ; clock = Some (clock :> float Eio.Time.clock_ty Eio.Resource.t)
    }

  (* [t.now ()], without allocating for the system clock. *)
  (* The addition makes both branches unboxed floats: without it, each call
     allocates one. *)
  let[@inline] current t =
    if t.system then Ache.Ache_private.Clock.monotonic () else t.now () +. 0.
end

type connection_context =
  { sw : Switch.t
  ; session_failed : exn -> Printexc.raw_backtrace -> unit
  }

let connection_context : connection_context Fiber.key = Fiber.create_key ()

(* The timers of a domain: one heap of connection deadlines, and one fiber, the
   ticker, that sleeps until the earliest. So a connection forks no fiber and
   adds no sleeper for its deadlines, unless one passes: then the ticker forks a
   fiber in the connection's switch to run its action.

   The ticker belongs to no switch, so that it outlives the connection that
   starts it. It runs while a connection of the domain has a deadline, and ends
   with the last, so that it never holds up the end of the event loop.

   A connection's key in the heap is a time at which to look at it again. A
   deadline that moves later does not change it: at the key, the connection is
   scheduled again at the earliest of its deadlines. *)
module Timers = struct
  type ticker =
    { mutable sleeping : Eio.Cancel.t option
    ; mutable target : float
    }

  type t =
    { time : Time.t
    ; deadlines : (float -> unit) Deadlines.t
    ; (* With the system clock on Linux, the ticker waits for a timerfd: a
         sleeper in Eio's timer queue costs each round of the event loop a
         polymorphic comparison of two [Mtime.t] (eio 1.3). It is open while the
         ticker runs. *)
      mutable timerfd : Unix.file_descr option
    ; mutable ticker : ticker option
    }

  (* An earlier key, or the end of the last connection, cancels the ticker's
     sleep with it. *)
  exception Rearm

  let domain : t list ref Domain.DLS.key = Domain.DLS.new_key (fun () -> ref [])

  (* One [t] per clock in a domain, whichever [Time.t] stands for it. *)
  let get (time : Time.t) =
    let timers = Domain.DLS.get domain in
    let same t =
      match t.time.clock, time.clock with
      | None, None -> true
      | Some a, Some b -> a == b
      | Some _, None | None, Some _ -> false
    in
    match List.find_opt same !timers with
    | Some t -> t
    | None ->
      let t =
        { time
        ; deadlines = Deadlines.create ignore
        ; timerfd = None
        ; ticker = None
        }
      in
      timers := t :: !timers;
      t

  let rearm t k at =
    if at < k.target
    then (
      k.target <- at;
      match t.timerfd with
      | Some fd -> Timerfd.set fd at
      | None ->
        (match k.sleeping with
        | Some cc ->
          k.sleeping <- None;
          Eio.Cancel.cancel cc Rearm
        | None -> ()))

  (* A fiber without a switch must not raise. *)
  let tick t k =
    let close () =
      t.ticker <- None;
      match t.timerfd with
      | Some fd ->
        t.timerfd <- None;
        Unix.close fd
      | None -> ()
    in
    let rec loop () =
      let now = Time.current t.time in
      Deadlines.expire t.deadlines ~now (fun on_due -> on_due now);
      let target = Deadlines.first t.deadlines in
      if target = Float.infinity
      then close ()
      else (
        (match t.timerfd with
        | Some fd ->
          if not (Float.equal target k.target)
          then (
            k.target <- target;
            Timerfd.set fd target);
          Eio_unix.await_readable fd;
          Timerfd.clear fd
        | None ->
          (match
             Eio.Cancel.sub (fun cc ->
               k.sleeping <- Some cc;
               k.target <- target;
               t.time.sleep (target -. now))
           with
          | () -> k.sleeping <- None
          | exception Eio.Cancel.Cancelled Rearm -> ());
          k.target <- Float.neg_infinity);
        loop ())
    in
    match loop () with
    | () -> ()
    | exception exn ->
      k.sleeping <- None;
      (match t.ticker with
      | Some current when current == k -> close ()
      | Some _ | None -> ());
      Printexc.(print_raw_backtrace stderr (get_raw_backtrace ()));
      prerr_endline ("ache-eio: the timers failed: " ^ Printexc.to_string exn)

  let start t =
    let k = { sleeping = None; target = Float.neg_infinity } in
    t.ticker <- Some k;
    if t.time.system then t.timerfd <- Timerfd.create ();
    Effect.perform
      (Eio.Private.Effects.Fork
         (Eio.Private.Fiber_context.make_root (), fun () -> tick t k))

  (* [schedule t e at] makes sure that the ticker looks at [e] at [at] at the
     latest. *)
  let schedule t (e : _ Deadlines.entry) at =
    if at < e.d.key
    then (
      Deadlines.schedule t.deadlines e at;
      match t.ticker with None -> start t | Some k -> rearm t k at)

  (* [e] has no deadline any more. The ticker ends with the last deadline. *)
  let leave t e =
    Deadlines.leave t.deadlines e;
    match t.ticker with
    | Some k when Deadlines.first t.deadlines = Float.infinity ->
      rearm t k Float.neg_infinity
    | Some _ | None -> ()
end

module IO_loop = struct
  (* The most that one timed write hands to a flow without a socket, so that a
     flow that writes all it is given (tls-eio) shows progress. A socket's
     [single_write] returns after a partial write, so it gets everything. *)
  let max_timed_write = 65536

  let[@tail_mod_cons] rec take n = function
    | [] -> []
    | buf :: rest ->
      let len = Cstruct.length buf in
      if len >= n then [ Cstruct.sub buf 0 n ] else buf :: take (n - len) rest

  exception Write_timeout

  (* A loop failed: the other one stops. *)
  exception Failed

  let[@tail_mod_cons] rec iovecs_to_cstructs = function
    | [] -> []
    | { Ache.Iovec.buffer; off; len } :: iovecs ->
      Cstruct.of_bigarray buffer ~off ~len :: iovecs_to_cstructs iovecs

  let read read_into read_bytes buffer =
    match
      Buffer.put buffer ~f:read_into ignore;
      !read_bytes
    with
    | r -> r
    | exception Eio.Cancel.Cancelled _ ->
      (* tls-eio raises the exception of a cancelled write (a write timeout)
         again in each later read: it is the end of the input, unless this fiber
         is cancelled. *)
      Fiber.check ();
      raise End_of_file
    | exception
        ( Unix.Unix_error (ENOTCONN, _, _)
        | Eio.Io (Eio.Exn.X (Eio_unix.Unix_error (ENOTCONN, _, _)), _)
        | Eio.Io (Eio.Net.E (Connection_reset _), _) ) ->
      raise End_of_file

  let[@inline] now = function Some time -> Time.current time | None -> 0.

  (* A socket shuts down with the system call: eio_linux hands a shutdown to an
     io_uring worker thread, which costs more than the shutdown itself. *)
  let shutdown flow fd cmd =
    match fd with
    | Some fd ->
      Eio_unix.Fd.use fd ~if_closed:ignore (fun fd ->
        try
          Unix.shutdown
            fd
            (match cmd with
            | `Receive -> Unix.SHUTDOWN_RECEIVE
            | `Send -> Unix.SHUTDOWN_SEND
            | `All -> Unix.SHUTDOWN_ALL)
        with
        | Unix.Unix_error _ -> ())
    | None ->
      (try Eio.Flow.shutdown flow cmd with
      | Eio.Cancel.Cancelled _ as exn -> raise exn
      | _ -> ())

  type flow =
    | Flow :
        'f
        * (module Eio.Flow.Pi.SOURCE with type t = 'f)
        * (module Eio.Flow.Pi.SINK with type t = 'f)
        -> flow

  let single_read (Flow (flow, (module Source), _)) buf =
    let got = Source.single_read flow buf in
    assert (got > 0 && got <= Cstruct.length buf);
    got

  (* [Ache_unix.sendmsg]: a [Cstruct.t] has the fields of an [Iovec.t]. *)
  external send_cstructs :
     Unix.file_descr
    -> Cstruct.t list
    -> int
    = "ache_unix_sendmsg"

  (* [-1] also for an error, which the write that follows reports. *)
  let try_send send fd bufs =
    Eio_unix.Fd.use
      fd
      ~if_closed:(fun () -> -1)
      (fun fd -> try send fd bufs with Unix.Unix_error _ -> -1)

  (* A socket write of eio_linux runs again only after its io_uring completion,
     and one of eio_posix yields first: a client that gets a closing response
     before its FIN closes first and keeps its port in TIME_WAIT. MSG_DONTWAIT,
     as eio_linux sockets block. A full buffer or an error goes through the
     flow, which waits or raises: [may_wait] runs before it. *)
  let single_write fd (Flow (flow, _, (module Sink))) ~may_wait bufs =
    let n =
      match fd with None -> -1 | Some fd -> try_send send_cstructs fd bufs
    in
    if n >= 0
    then n
    else (
      may_wait ();
      Sink.single_write flow bufs)

  (* The most that a connection writes between two waits, in bytes. A write
     counts as [min_turn_write] at least, for the work around it. *)
  let max_turn = 262144
  let min_turn_write = 4096

  let start : type t.
    (module Ache.Runtime.ENGINE with type t = t)
    -> read_buffer:Buffer.t
    -> sw:Switch.t
    -> ?read_closed:unit Promise.t * unit Promise.u
    -> ?time:Time.t
    -> ?context:connection_context
    -> life:Lifecycle.t
    -> ?on_action:(Lifecycle.action -> unit) ref
    -> ?write_calls_back:(t -> bool)
    -> ?on_write_failure:(unit -> unit)
    -> t
    -> _ Eio.Flow.two_way
    -> unit
    =
   fun (module Runtime)
     ~read_buffer
     ~sw
     ?read_closed
     ?time
     ?context
     ~life
     ?on_action
     ?write_calls_back
     ?(on_write_failure = ignore)
     t
     socket ->
    let read_ended = ref false in
    let is_read_closed () =
      match read_closed with
      | Some (p, _) -> Promise.is_resolved p
      | None -> !read_ended
    and close_read () =
      match read_closed with
      | Some (_, u) -> ignore (Promise.try_resolve u () : bool)
      | None -> read_ended := true
    and failed = ref false
    and read_cancel = ref None
    and loop_cancel = ref None
    and write_cancel = ref None
    and unreported = ref None
    and fd = Eio_unix.Resource.fd_opt socket
    and flow =
      match socket with
      | Eio.Resource.T (flow, ops) ->
        Flow
          ( flow
          , Eio.Resource.get ops Eio.Flow.Pi.Source
          , Eio.Resource.get ops Eio.Flow.Pi.Sink )
    in
    let read_bytes = ref 0
    and read_cstruct = ref Cstruct.empty in
    let read_into buf ~off ~len k =
      let cstruct =
        let last = !read_cstruct in
        if last.Cstruct.buffer == buf && last.off = off && last.len = len
        then last
        else
          let cstruct = Cstruct.of_bigarray buf ~off ~len in
          read_cstruct := cstruct;
          cstruct
      in
      let n = single_read flow cstruct in
      read_bytes := n;
      k n
    in
    (* The deadlines live in [life]. One later than the key of [entry] in the
       timers of the domain costs nothing. *)
    let timers = Option.map Timers.get time
    and entry = Deadlines.entry ignore in
    let[@inline] arm () =
      let next = Lifecycle.next life in
      if next < entry.d.key
      then
        match timers with Some t -> Timers.schedule t entry next | None -> ()
    in
    let linger_now () = now time in
    let shut_receive () =
      if Lifecycle.shut_receive life then shutdown socket fd `Receive
    and shut_send () =
      if Lifecycle.shut_send life ~now:linger_now
      then (
        arm ();
        shutdown socket fd `Send)
    in
    let shut_all () =
      let receive = Lifecycle.shut_receive life in
      let send = Lifecycle.shut_send life ~now:linger_now in
      match receive, send with
      | true, true -> shutdown socket fd `All
      | true, false -> shutdown socket fd `Receive
      | false, true -> shutdown socket fd `Send
      | false, false -> ()
    in
    let cancel cc =
      match !cc with
      | Some c ->
        cc := None;
        Eio.Cancel.cancel c Failed
      | None -> ()
    in
    (* Neither loop goes on: the socket shuts down and the loops that still run
       are cancelled. *)
    let fail_loops () =
      if not !failed
      then (
        failed := true;
        shut_all ();
        cancel read_cancel;
        cancel write_cancel;
        cancel loop_cancel)
    in
    let remember_unreported exn =
      if Option.is_none !unreported
      then unreported := Some (exn, Printexc.get_raw_backtrace ())
    in
    let report_exn exn =
      match Runtime.report_exn t exn with
      | () -> true
      | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
      | exception exn ->
        remember_unreported exn;
        fail_loops ();
        false
    in
    let fail = function
      | Eio.Cancel.Cancelled _ as exn -> raise exn
      | exn ->
        Lifecycle.stop_write_clock life;
        let (_ : bool) = report_exn exn in
        fail_loops ()
    in
    let cancellable cc f =
      if !failed then raise (Eio.Cancel.Cancelled Failed);
      match
        Eio.Cancel.sub (fun c ->
          cc := Some c;
          f ())
      with
      | v ->
        cc := None;
        v
      | exception exn ->
        cc := None;
        raise exn
    in
    let expire_failed = ref None
    and write_expired = ref false
    and stopped = ref false in
    (* A read that waits is not cancelled, which tls-eio would keep as an error:
       it ends by itself, or with the receive side. *)
    let act : Lifecycle.action -> unit = function
      | Keep_waiting | Drop_input -> arm ()
      | Shut_receive -> shut_receive ()
      | Abort ->
        (match !write_cancel with
        | Some cc ->
          write_expired := true;
          Eio.Cancel.cancel cc Write_timeout
        | None -> ())
    in
    Option.iter (fun on_action -> on_action := act) on_action;
    (* Runs in a fiber of the connection that the ticker forks. *)
    let fire now =
      match Lifecycle.expired life ~now with
      | action ->
        act action;
        arm ()
      | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
      | exception exn ->
        (* The read loop raises it when its read ends. *)
        expire_failed := Some (exn, Printexc.get_raw_backtrace ());
        shut_receive ()
    in
    (match time with
    | Some time ->
      let fire () = if not !stopped then fire (Time.current time) in
      let fire =
        match context with
        | Some context ->
          fun () -> Fiber.with_binding connection_context context fire
        | None -> fire
      in
      entry.value <-
        (fun now ->
          if Lifecycle.next life > now
          then arm ()
          else
            Fiber.fork_daemon ~sw (fun () ->
              fire ();
              `Stop_daemon))
    | None -> ());
    let max_write =
      if Option.is_some fd || not (Lifecycle.write_clock_stopped life)
      then max_int
      else max_timed_write
    in
    let may_wait () =
      if Lifecycle.write_clock_stopped life
      then (
        Lifecycle.start_write_clock life ~now:(now time);
        arm ())
    in
    let turn = ref 0 in
    let single_write bufs =
      (* A write that does not wait leaves no other fiber of the domain a chance
         to run. The yield comes before a write, never between the last one and
         the FIN. *)
      if !turn >= max_turn
      then (
        turn := 0;
        Fiber.yield ());
      let n = single_write fd flow ~may_wait bufs in
      if Lifecycle.write_clock_runs life
      then Lifecycle.written life ~now:(now time) n
      else Lifecycle.written_at_once life n;
      turn := !turn + Int.max n min_turn_write;
      n
    in
    let rec write bufs len =
      if len > 0
      then
        let n =
          single_write (if len <= max_write then bufs else take max_write bufs)
        in
        if n < len then (write [@tailcall]) (Cstruct.shiftv bufs n) (len - n)
    in
    let writev iovecs =
      let lenv = Ache.Iovec.lengthv iovecs
      and cstructs = iovecs_to_cstructs iovecs in
      match write cstructs lenv with
      | () -> `Ok lenv
      | exception
          ( End_of_file
          | Unix.Unix_error (ENOTCONN, _, _)
          | Eio.Io (Eio.Exn.X (Eio_unix.Unix_error (ENOTCONN, _, _)), _)
          | Eio.Io (Eio.Net.E (Connection_reset _), _) ) ->
        Lifecycle.stop_write_clock life;
        `Closed
    in
    (* A client's read runs in a reader fiber, so that [read_closed] can end the
       wait for it: tls-eio keeps a cancelled read as a permanent error. *)
    let pending_read = ref false
    and read_requested = ref false
    and read_result = ref None in
    let reader =
      match read_closed with
      | None -> None
      | Some (read_closed, _) ->
        let request_read = Eio.Condition.create ()
        and read_ready = Eio.Condition.create () in
        Fiber.fork_daemon ~sw (fun () ->
          let requested () = if !read_requested then Some () else None in
          let rec reader () =
            if not !read_requested
            then Eio.Condition.loop_no_mutex request_read requested;
            read_requested := false;
            (read_result :=
               match read read_into read_bytes read_buffer with
               | n -> Some (Ok n)
               | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
               | exception exn -> Some (Error exn));
            Eio.Condition.broadcast read_ready;
            (reader [@tailcall]) ()
          in
          reader ());
        Fiber.fork_daemon ~sw (fun () ->
          Promise.await read_closed;
          Eio.Condition.broadcast read_ready;
          `Stop_daemon);
        Some (request_read, read_ready)
    in
    (* The core holds the HTTP writer until the end of a read. Only take over a
       wake from that read, never an asynchronous or upgraded write. *)
    let waiter = Eio.Private.Single_waiter.create ()
    and woken = ref false
    and pending = ref None in
    let wake_writer () =
      woken := true;
      Eio.Private.Single_waiter.wake_if_sleeping waiter
    in
    let consume, wake =
      match fd, write_calls_back with
      | Some fd, Some calls_back ->
        let in_read = ref false
        and ready = ref false in
        let wake () =
          if !in_read && !turn < max_turn && not (calls_back t)
          then ready := true
          else wake_writer ()
        in
        let hand_off operation =
          pending := Some operation;
          wake_writer ()
        in
        let finish = function
          | `Yield -> Runtime.yield_writer t wake
          | `Close _ as operation ->
            shut_send ();
            hand_off operation
          | `Write _ as operation -> hand_off operation
        in
        (* One nonblocking send. Pass any outstanding offer to the writer
           without polling the core for it again. *)
        let write_ready () =
          ready := false;
          match Runtime.next_write_operation t with
          | `Write vs as operation ->
            let n = try_send Ache_unix.sendmsg fd vs in
            if n <= 0
            then hand_off operation
            else (
              turn := !turn + Int.max n min_turn_write;
              Lifecycle.written_at_once life n;
              Runtime.report_write_result t (`Ok n);
              if calls_back t
              then wake_writer ()
              else finish (Runtime.next_write_operation t))
          | operation -> finish operation
        in
        let consume buf ~off ~len =
          in_read := true;
          match Runtime.read t buf ~off ~len with
          | n ->
            in_read := false;
            (if !ready then try write_ready () with exn -> fail exn);
            n
          | exception exn ->
            in_read := false;
            if !ready then wake_writer ();
            raise exn
        in
        consume, wake
      | _ -> Runtime.read t, wake_writer
    in
    let read_loop =
      (* Waits for the reader fiber's result. *)
      let await_read (request_read, read_ready) =
        if Option.is_none !read_result
        then (
          if is_read_closed () then raise End_of_file;
          if not !pending_read
          then (
            pending_read := true;
            read_requested := true;
            Eio.Condition.broadcast request_read);
          Eio.Condition.loop_no_mutex read_ready (fun () ->
            if Option.is_some !read_result || is_read_closed ()
            then Some ()
            else None));
        match !read_result with
        | None -> raise End_of_file
        | Some result ->
          read_result := None;
          pending_read := false;
          (match result with Ok n -> n | Error exn -> raise exn)
      in
      let read_input () =
        match reader with
        | Some reader -> await_read reader
        | None -> read read_into read_bytes read_buffer
      in
      let drop () =
        let (_ : int) = Buffer.get read_buffer ~f:(fun _ ~off:_ ~len -> len) in
        ()
      in
      let raise_expire_failed () =
        match !expire_failed with
        | Some (exn, bt) ->
          expire_failed := None;
          Printexc.raise_with_backtrace exn bt
        | None -> ()
      in
      let timed = Lifecycle.timed life in
      let[@inline] read_time () = if timed then now time else 0. in
      (* [false]: the read gave the core neither input nor its end. *)
      let timed_read () =
        Lifecycle.read_starts life ~now:(read_time ())
        &&
        (arm ();
         match read_input () with
         | n ->
           Lifecycle.received life ~now:(read_time ()) n
           ||
           (raise_expire_failed ();
            drop ();
            false)
         | exception exn ->
           let reported = Lifecycle.read_failed life in
           raise_expire_failed ();
           (match exn with
           | End_of_file when not reported ->
             shut_receive ();
             false
           | exn -> raise exn))
      in
      fun () ->
        let rec read_loop_step () =
          match Runtime.next_read_operation t with
          | `Read ->
            (match Buffer.unread read_buffer || timed_read () with
            | true ->
              let (_ : int) = Buffer.get read_buffer ~f:consume in
              ()
            | false -> ()
            | exception End_of_file ->
              let (_ : int) =
                Buffer.get read_buffer ~f:(fun buf ~off ~len ->
                  let n = Runtime.read_eof t buf ~off ~len in
                  if !pending_read then 0 else n)
              in
              ());
            (read_loop_step [@tailcall]) ()
          | `Yield ->
            let p, u = Promise.create () in
            Runtime.yield_reader t (fun () -> Promise.resolve u ());
            Promise.await p;
            (read_loop_step [@tailcall]) ()
          | `Close ->
            if not (is_read_closed ())
            then
              if
                Lifecycle.read_closes life ~now:linger_now
                &&
                (arm ();
                 drop ();
                 match read_input () with
                 | (_ : int) -> true
                 | exception End_of_file -> false)
              then (read_loop_step [@tailcall]) ()
              else (
                shut_receive ();
                close_read ())
        in
        match cancellable read_cancel read_loop_step with
        | () -> ()
        | exception Eio.Cancel.Cancelled _ when !failed -> ()
        | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
        | exception exn ->
          if report_exn exn
          then (
            shut_receive ();
            close_read ())
    in
    let write_loop () =
      (* One waiter for all the yields of the connection: a promise each time
         costs a broadcast, a trace id and their write barriers. The core wakes
         the writer from this domain. *)
      let trace_id = Eio.Private.Trace.mint_id () in
      let next () =
        match !pending with
        | None -> Runtime.next_write_operation t
        | Some operation ->
          pending := None;
          operation
      in
      let rec write_loop_step () =
        let operation = next () in
        if Lifecycle.phase_changed life
        then act (Lifecycle.changed life ~now:(now time));
        match operation with
        | `Write io_vectors ->
          let result =
            match writev io_vectors with
            | result -> result
            | exception exn ->
              let bt = Printexc.get_raw_backtrace () in
              (try on_write_failure () with
              | hook_exn -> remember_unreported hook_exn);
              Printexc.raise_with_backtrace exn bt
          in
          if !write_expired then raise (Eio.Cancel.Cancelled Write_timeout);
          Runtime.report_write_result t result;
          (write_loop_step [@tailcall]) ()
        | `Yield ->
          (* [yield_writer] calls [wake] at once when the writer is closed. *)
          Lifecycle.stop_write_clock life;
          woken := false;
          Runtime.yield_writer t wake;
          if not !woken
          then (
            Eio.Private.Single_waiter.await waiter "ache.write" trace_id;
            turn := 0);
          (write_loop_step [@tailcall]) ()
        | `Close _ -> shut_send ()
      in
      (* One cancel context for all the writes, so that a write costs none. *)
      let timed_writes () =
        match cancellable write_cancel write_loop_step with
        | () -> ()
        | exception (Eio.Cancel.Cancelled _ as exn) ->
          Fiber.check ();
          if !failed || not !write_expired then raise exn;
          (* The write was cancelled, so nothing more is written: end the reads
             too. A TLS flow does not send close_notify after a cancelled
             write. *)
          Runtime.report_write_result t `Closed;
          shut_receive ();
          shut_send ();
          cancellable loop_cancel write_loop_step
      in
      (* Without a write timeout, [write_cancel] is for [fail_loops] only. *)
      match timed_writes () with
      | () -> ()
      | exception Eio.Cancel.Cancelled _ when !failed -> ()
      | exception exn -> fail exn
    in
    let leave () =
      stopped := true;
      Option.iter (fun t -> Timers.leave t entry) timers
    in
    (match
       let read_done, resolve_read_done = Promise.create () in
       Fiber.fork ~sw (fun () ->
         match read_loop () with
         | () -> Promise.resolve resolve_read_done ()
         | exception exn ->
           Promise.resolve resolve_read_done ();
           raise exn);
       write_loop ();
       Promise.await read_done
     with
    | () -> leave ()
    | exception exn ->
      let bt = Printexc.get_raw_backtrace () in
      leave ();
      Printexc.raise_with_backtrace exn bt);
    Option.iter
      (fun (exn, bt) -> Printexc.raise_with_backtrace exn bt)
      !unreported
end

module Websocket = struct
  module Mailbox = Ache.Ache_private.Websocket_mailbox

  type t =
    { mailbox : Mailbox.t
    ; changed : Eio.Condition.t
    }

  exception Closed = Mailbox.Closed

  let upgrade ?max_message_size ?headers reqd session =
    let context =
      match Fiber.get connection_context with
      | Some context -> context
      | None ->
        invalid_arg
          "Ache_eio.Websocket.upgrade: not called in a request handler of \
           Ache_eio.Server"
    in
    let changed = Eio.Condition.create () in
    match
      Mailbox.upgrade ?max_message_size ?headers reqd ~changed:(fun () ->
        Eio.Condition.broadcast changed)
    with
    | Error _ as error -> error
    | Ok mailbox ->
      Fiber.fork ~sw:context.sw (fun () ->
        (* The fork runs at once: wait until [upgrade] has returned. *)
        Fiber.yield ();
        let connection = Mailbox.connection mailbox in
        match session { mailbox; changed } with
        | () | (exception Closed) ->
          (* Nothing reads the messages any more: close, unless the connection
             already ended. *)
          Ache.Websocket.close connection ~code:1000
        | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
        | exception exn ->
          context.session_failed exn (Printexc.get_raw_backtrace ());
          Ache.Websocket.close connection ~code:1011);
      Ok ()

  let send send t message =
    let connection = Mailbox.connection t.mailbox in
    send connection message;
    let p, u = Promise.create () in
    Ache.Websocket.flush connection (Promise.resolve u);
    match Promise.await p with `Written -> () | `Closed -> raise Closed

  let send_text t message = send Ache.Websocket.send_text t message
  let send_binary t message = send Ache.Websocket.send_binary t message

  let receive t =
    Eio.Condition.loop_no_mutex t.changed (fun () ->
      Fiber.check ();
      Mailbox.receive t.mailbox)

  let ping t payload =
    Eio.Condition.loop_no_mutex t.changed (Mailbox.ping t.mailbox payload)

  let client_close t = Mailbox.client_close t.mailbox

  let close ?reason t ~code =
    Eio.Condition.loop_no_mutex
      t.changed
      (Mailbox.close ?reason t.mailbox ~code)
end

module Server = struct
  let linger_without_idle_timeout =
    Ache.Ache_private.Server_timeouts.linger_without_idle_timeout

  (* [grace] passed after [stop]: the connection's switch stops. *)
  exception Grace_over

  let current_date = Ache.Ache_private.Http_date.now

  let create_connection_handler
        ?(config = Ache.Config.default)
        ?clock
        ?(idle_timeout = Ache.Ache_private.Server_timeouts.default_idle)
        ?(head_timeout = Ache.Ache_private.Server_timeouts.default_head)
        ?(close_timeout = Ache.Ache_private.Server_timeouts.default_close)
        ?(body_timeout = Ache.Ache_private.Server_timeouts.default_body)
        ?(write_timeout = Ache.Ache_private.Server_timeouts.default_write)
        ?(date = true)
        ?stop
        ?grace
        ~request_handler
        ~error_handler
    =
    let caller = "Ache_eio.Server.create_connection_handler" in
    let timeouts =
      { Lifecycle.idle = idle_timeout
      ; head = head_timeout
      ; body = body_timeout
      ; write = write_timeout
      ; close = close_timeout
      }
    in
    Lifecycle.check ~caller timeouts;
    Ache.Ache_private.Server_timeouts.check ~caller "grace" grace;
    let limits = Lifecycle.limits timeouts in
    let time =
      match clock with Some clock -> Time.of_clock clock | None -> Time.system
    in
    let keep_alive_timeout =
      Ache.Ache_private.Server_timeouts.keep_alive idle_timeout
    in
    let serve socket client_addr =
      let failure = ref None in
      let record_failure exn bt =
        if Option.is_none !failure then failure := Some (exn, bt)
      in
      let error_handler ?request error start_response =
        try error_handler client_addr ?request error start_response with
        | Eio.Cancel.Cancelled _ as exn -> raise exn
        | exn ->
          let bt = Printexc.get_raw_backtrace () in
          record_failure exn bt;
          Printexc.raise_with_backtrace exn bt
      in
      let clocks = Lifecycle.clocks () in
      let connection =
        Ache.Server_connection.create
          ~config
          ~error_handler
          ?date:(if date then Some current_date else None)
          ?keep_alive_timeout
          (fun reqd ->
             Lifecycle.request_starts clocks;
             request_handler client_addr reqd)
      in
      let life = Lifecycle.server limits clocks connection in
      let on_action = ref ignore in
      let serve read_buffer =
        Switch.run (fun sw ->
          let context = { sw; session_failed = record_failure } in
          Fiber.with_binding connection_context context (fun () ->
            Option.iter
              (fun stop ->
                 Fiber.fork_daemon ~sw (fun () ->
                   Promise.await stop;
                   !on_action (Lifecycle.drain life ~now:(Time.current time));
                   (match grace with
                   | Some seconds ->
                     time.sleep seconds;
                     Switch.fail sw Grace_over
                   | None -> Fiber.await_cancel ());
                   `Stop_daemon))
              stop;
            IO_loop.start
              (module Ache.Server_connection)
              ~read_buffer
              ~sw
              ~time
              ~context
              ~life
              ~on_action
              ~write_calls_back:
                Ache.Ache_private.Server_connection.write_calls_back
              connection
              socket))
      in
      (* [Switch.run] returns once every fiber of the connection ended: no read
         or write runs, and none starts. The application keeps no bytes of the
         read buffer (the parser and [Ache.Websocket] copy them), unless it took
         over the connection with a protocol of its own. *)
      let release read_buffer =
        (match Ache.Server_connection.upgrade_state connection with
        | `None | `Websocket -> Buffer.release read_buffer
        | `Other -> ());
        Ache.Ache_private.Server_connection.release connection
      in
      let read_buffer =
        Buffer.acquire
          ~expected:(fun () ->
            Ache.Ache_private.Server_connection.expected_body_bytes connection)
          config.read_buffer_size
      in
      (match serve read_buffer with
      | () | (exception Grace_over) -> release read_buffer
      | exception exn ->
        let bt = Printexc.get_raw_backtrace () in
        release read_buffer;
        Printexc.raise_with_backtrace exn bt);
      Option.iter
        (fun (exn, bt) -> Printexc.raise_with_backtrace exn bt)
        !failure
    in
    fun socket client_addr ->
      match stop with
      | Some stop when Promise.is_resolved stop ->
        IO_loop.shutdown socket (Eio_unix.Resource.fd_opt socket) `All
      | Some _ | None -> serve socket client_addr

  let accept_error : exn -> Common.accept_error = function
    | Eio.Io (Eio.Exn.X (Eio_unix.Unix_error (error, _, _)), _) ->
      Common.accept_error error
    | Eio.Io (Eio.Exn.Not_available _, _) -> Lasting
    | Eio.Io _ -> Passing
    | _ -> Lasting

  let run
        ?config
        ?clock
        ?idle_timeout
        ?head_timeout
        ?close_timeout
        ?body_timeout
        ?write_timeout
        ?date
        ?stop
        ?grace
        ?(domains = Domain.recommended_domain_count ())
        ?minor_heap_words
        ?(backlog = 128)
        ?(tcp_nodelay = false)
        ?(on_listen = ignore)
        ~on_error
        ~net
        ~domain_mgr
        ~request_handler
        ~error_handler
        (addr : [ `Tcp of Eio.Net.Ipaddr.v4v6 * int ])
    =
    if domains < 1
    then invalid_arg "Ache_eio.Server.run: domains must be at least 1";
    Common.check_minor_heap_words ~caller:"Ache_eio.Server.run" minor_heap_words;
    let set_minor_heap = Common.minor_heap_setter ~domains minor_heap_words in
    let handler =
      create_connection_handler
        ?config
        ?clock
        ?idle_timeout
        ?head_timeout
        ?close_timeout
        ?body_timeout
        ?write_timeout
        ?date
        ?stop
        ?grace
        ~request_handler
        ~error_handler
    in
    let handler =
      if tcp_nodelay
      then (
        fun flow addr ->
          Option.iter
            (fun fd ->
               Eio_unix.Fd.use_exn "setsockopt" fd (fun fd ->
                 Unix.setsockopt fd TCP_NODELAY true))
            (Eio_unix.Resource.fd_opt flow);
          handler flow addr)
      else handler
    in
    let listen ~sw addr =
      Eio.Net.listen
        ~sw
        ~reuse_addr:true
        ~reuse_port:true
        ~backlog
        net
        (addr :> Eio.Net.Sockaddr.stream)
    in
    let serve ~sw socket =
      set_minor_heap ();
      let rec accept () =
        (match Eio.Net.accept_fork ~sw socket ~on_error handler with
        | () -> ()
        | exception exn ->
          (match accept_error exn with
          | Lasting -> raise exn
          | Of_one_connection -> on_error exn
          | Passing ->
            on_error exn;
            Eio_unix.sleep Common.accept_pause));
        (accept [@tailcall]) ()
      in
      match stop with
      | None -> accept ()
      | Some stop ->
        Fiber.first accept (fun () -> Promise.await stop);
        Eio.Resource.close socket
    in
    Switch.run @@ fun sw ->
    let socket = listen ~sw addr in
    let addr =
      match Eio.Net.listening_addr socket with
      | `Tcp (ip, port) -> `Tcp (ip, port)
      | `Unix _ -> assert false
    in
    let listening = List.init (domains - 1) (fun _ -> Promise.create ())
    and started, start = Promise.create () in
    Fiber.all
      ((fun () ->
         List.iter (fun (p, _) -> Promise.await p) listening;
         on_listen addr;
         Promise.resolve start ();
         serve ~sw socket)
      :: List.map
           (fun (_, resolver) () ->
              Eio.Domain_manager.run domain_mgr (fun () ->
                Switch.run @@ fun sw ->
                let socket = listen ~sw addr in
                Promise.resolve resolver ();
                Promise.await started;
                serve ~sw socket))
           listening)
end

module Client = struct
  type t =
    { reuse : Client_reuse.t
    ; shutdown_complete : unit Promise.t
    }

  let socket_input_waiting fd =
    Eio_unix.Fd.use fd ~if_closed:(fun () -> false) Common.input_waiting

  let non_blocking fd =
    match Eio_unix.Fd.is_blocking fd with
    | blocking -> not blocking
    | exception _ -> false

  let create_connection
        ?(config = Ache.Config.default)
        ?input_waiting
        ~sw
        socket
    =
    let shutdown_complete, shutdown_u = Promise.create ()
    and ((_, close_read) as read_closed) = Promise.create () in
    let reuse =
      Client_reuse.create
        ~config
        ~input_waiting:
          (match input_waiting, Eio_unix.Resource.fd_opt socket with
          | Some input_waiting, _ -> input_waiting
          | None, Some fd when non_blocking fd ->
            fun () -> socket_input_waiting fd
          | None, (Some _ | None) -> fun () -> false)
        ~close:(fun runtime ->
          ignore (Promise.try_resolve close_read () : bool);
          Upgradable.shutdown runtime)
    in
    Fiber.fork ~sw (fun () ->
      let release () =
        Client_reuse.release reuse;
        Promise.resolve shutdown_u ()
      in
      Fun.protect ~finally:release (fun () ->
        match
          Switch.run (fun sw ->
            IO_loop.start
              (module Upgradable)
              ~read_buffer:(Client_reuse.read_buffer reuse)
              ~sw
              ~read_closed
              ~time:Time.system
              ~life:(Lifecycle.client reuse)
              ~on_write_failure:(fun () -> Client_reuse.write_failed reuse)
              (Client_reuse.runtime reuse)
              socket)
        with
        | () -> ()
        | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
        | exception _ -> ()));
    { reuse; shutdown_complete }

  let request
        t
        ?flush_headers_immediately
        request
        ~error_handler
        ~response_handler
    =
    (* io_uring completes a read before its fiber runs: yield so that a complete
       read returns. *)
    if Client_reuse.is_waiting t.reuse
    then (
      Fiber.yield ();
      Fiber.yield ());
    Client_reuse.request
      t.reuse
      ~now:Time.system.now
      ?flush_headers_immediately
      request
      ~error_handler
      ~response_handler

  let shutdown t =
    Client_reuse.close t.reuse;
    t.shutdown_complete

  let is_closed t = Upgradable.is_closed (Client_reuse.runtime t.reuse)
  let upgrade t impl = Client_reuse.upgrade t.reuse impl
end
