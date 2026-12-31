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
   starts it. It runs while the domain has a connection with timers, and ends
   with the last, so that it never holds up the end of the event loop.

   A connection's key in the heap is a time at which to look at it again. A
   deadline that moves later does not change it: at the key, the connection is
   scheduled again at the earliest of its deadlines. *)
module Timers = struct
  (* A float alone in its record, so that setting it does not allocate.
     [Float.infinity] when not in the heap. *)
  type key = { mutable key : float }

  type entry =
    { d : key
    ; life : Lifecycle.t
    ; mutable index : int
    ; mutable joined : bool (* counted in [live] *)
    ; mutable removed : bool
    ; mutable on_due : unit -> unit
    }

  type ticker =
    { mutable sleeping : Eio.Cancel.t option
    ; mutable target : float
    ; mutable retiring : bool
    }

  type t =
    { time : Time.t
    ; (* With the system clock on Linux, the ticker waits for a timerfd: a
         sleeper in Eio's timer queue costs each round of the event loop a
         polymorphic comparison of two [Mtime.t] (eio 1.3). It is open while the
         ticker runs. *)
      mutable use_timerfd : bool
    ; mutable timerfd : Unix.file_descr option
    ; mutable heap : entry array
    ; mutable size : int
    ; mutable live : int (* entries scheduled once that did not leave *)
    ; mutable ticker : ticker option
    }

  (* An earlier key, or the end of the last connection, cancels the ticker's
     sleep with it. *)
  exception Rearm

  external timerfd_create : unit -> Unix.file_descr = "ache_eio_timerfd_create"

  external timerfd_set :
     Unix.file_descr
    -> (float[@unboxed])
    -> unit
    = "ache_eio_timerfd_set_byte" "ache_eio_timerfd_set"

  external timerfd_clear : Unix.file_descr -> unit = "ache_eio_timerfd_clear"
  [@@noalloc]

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
        ; use_timerfd = time.Time.system
        ; timerfd = None
        ; heap = [||]
        ; size = 0
        ; live = 0
        ; ticker = None
        }
      in
      timers := t :: !timers;
      t

  let entry life =
    { d = { key = Float.infinity }
    ; life
    ; index = -1
    ; joined = false
    ; removed = false
    ; on_due = ignore
    }

  let empty = entry (Lifecycle.client ())

  let[@inline] place t i e =
    t.heap.(i) <- e;
    e.index <- i

  let rec sift_up t i e =
    if i = 0
    then place t 0 e
    else
      let parent = (i - 1) / 2 in
      let p = t.heap.(parent) in
      if e.d.key < p.d.key
      then (
        place t i p;
        sift_up t parent e)
      else place t i e

  let rec sift_down t i e =
    let left = (2 * i) + 1 in
    if left >= t.size
    then place t i e
    else
      let right = left + 1 in
      let child =
        if right < t.size && t.heap.(right).d.key < t.heap.(left).d.key
        then right
        else left
      in
      let c = t.heap.(child) in
      if c.d.key < e.d.key
      then (
        place t i c;
        sift_down t child e)
      else place t i e

  let remove t e =
    let i = e.index in
    if i >= 0
    then (
      e.index <- -1;
      e.d.key <- Float.infinity;
      t.size <- t.size - 1;
      let last = t.heap.(t.size) in
      t.heap.(t.size) <- empty;
      if i < t.size
      then
        if i > 0 && last.d.key < t.heap.((i - 1) / 2).d.key
        then sift_up t i last
        else sift_down t i last)

  let rearm t k at =
    k.target <- at;
    match t.timerfd with
    | Some fd -> timerfd_set fd at
    | None ->
      (match k.sleeping with
      | Some cc ->
        k.sleeping <- None;
        Eio.Cancel.cancel cc Rearm
      | None -> ())

  (* [schedule t e at] makes sure that the ticker looks at [e] at [at] at the
     latest. *)
  let rec schedule t e at =
    if at < e.d.key && not e.removed
    then (
      if not e.joined
      then (
        e.joined <- true;
        t.live <- t.live + 1);
      e.d.key <- at;
      if e.index < 0
      then (
        if t.size = Array.length t.heap
        then (
          let heap = Array.make (Int.max 16 (2 * t.size)) empty in
          Array.blit t.heap 0 heap 0 t.size;
          t.heap <- heap);
        t.size <- t.size + 1;
        sift_up t (t.size - 1) e)
      else sift_up t e.index e;
      match t.ticker with
      | None -> start t
      | Some k ->
        if k.retiring
        then (
          k.retiring <- false;
          rearm t k at)
        else if at < k.target
        then rearm t k at)

  and start t =
    let k =
      { sleeping = None; target = Float.neg_infinity; retiring = false }
    in
    t.ticker <- Some k;
    (if t.use_timerfd && Option.is_none t.timerfd
     then
       match timerfd_create () with
       | fd -> t.timerfd <- Some fd
       | exception Unix.Unix_error _ -> t.use_timerfd <- false);
    Effect.perform
      (Eio.Private.Effects.Fork
         (Eio.Private.Fiber_context.make_root (), fun () -> tick t k))

  and expire t now =
    while t.size > 0 && t.heap.(0).d.key <= now do
      let e = t.heap.(0) in
      remove t e;
      let next = Lifecycle.next e.life in
      if next <= now then e.on_due () else schedule t e next
    done

  (* A fiber without a switch must not raise. *)
  and tick t k =
    let close () =
      t.ticker <- None;
      match t.timerfd with
      | Some fd ->
        t.timerfd <- None;
        Unix.close fd
      | None -> ()
    in
    let rec loop () =
      if k.retiring
      then close ()
      else
        let now = Time.current t.time in
        expire t now;
        let target = if t.size = 0 then Float.infinity else t.heap.(0).d.key in
        (match t.timerfd with
        | Some fd ->
          if not (Float.equal target k.target)
          then (
            k.target <- target;
            timerfd_set fd target);
          Eio_unix.await_readable fd;
          timerfd_clear fd
        | None ->
          (match
             Eio.Cancel.sub (fun cc ->
               k.sleeping <- Some cc;
               k.target <- target;
               if target = Float.infinity
               then Fiber.await_cancel ()
               else t.time.sleep (target -. now))
           with
          | () -> k.sleeping <- None
          | exception Eio.Cancel.Cancelled Rearm -> ());
          k.target <- Float.neg_infinity);
        loop ()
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

  (* [e] has no deadline any more. The ticker ends with the last connection. *)
  let leave t e =
    e.removed <- true;
    remove t e;
    if e.joined
    then (
      e.joined <- false;
      t.live <- t.live - 1);
    if t.live = 0
    then
      match t.ticker with
      | Some k when not k.retiring ->
        k.retiring <- true;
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

  external send_dontwait :
     Unix.file_descr
    -> Cstruct.t list
    -> int
    = "ache_eio_send_dontwait"

  external send_iovecs :
     Unix.file_descr
    -> Ache.Bigstring.t Ache.Iovec.t list
    -> int
    = "ache_eio_send_dontwait"

  let try_send send fd bufs =
    Eio_unix.Fd.use fd ~if_closed:(fun () -> -1) (fun fd -> send fd bufs)

  (* A socket write of eio_linux runs again only after its io_uring completion,
     and one of eio_posix yields first: a client that gets a closing response
     before its FIN closes first and keeps its port in TIME_WAIT. MSG_DONTWAIT,
     as eio_linux sockets block. A full buffer or an error goes through the
     flow, which waits or raises: [may_wait] runs before it. *)
  let single_write fd (Flow (flow, _, (module Sink))) ~may_wait bufs =
    let n =
      match fd with None -> -1 | Some fd -> try_send send_dontwait fd bufs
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
    -> ?on_read:(Ache.Bigstring.t -> off:int -> len:int -> unit)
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
     ?(on_read = fun _ ~off:_ ~len:_ -> ())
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
      on_read buf ~off ~len:n;
      read_bytes := n;
      k n
    in
    (* The deadlines live in [life]. One later than the key of [entry] in the
       timers of the domain costs nothing. *)
    let timers = Option.map Timers.get time
    and entry = Timers.entry life in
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
      entry.on_due <-
        (fun () ->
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
            let n = try_send send_iovecs fd vs in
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
  type t =
    { connection : Ache.Websocket.t
    ; messages : Ache.Websocket.message Queue.t
    ; changed : Eio.Condition.t
    ; mutable pongs : int
    ; mutable ended : bool
    ; mutable client_close : Ache.Websocket.close option
    }

  exception Closed

  let max_queued_messages = 8

  let upgrade ?max_message_size ?headers reqd session =
    let context =
      match Fiber.get connection_context with
      | Some context -> context
      | None ->
        invalid_arg
          "Ache_eio.Websocket.upgrade: not called in a request handler of \
           Ache_eio.Server"
    in
    let state = ref None in
    match
      Ache.Websocket.upgrade ?max_message_size ?headers reqd (fun connection ->
        let t =
          { connection
          ; messages = Queue.create ()
          ; changed = Eio.Condition.create ()
          ; pongs = 0
          ; ended = false
          ; client_close = None
          }
        in
        state := Some t;
        { on_message =
            (fun message ->
              Queue.push message t.messages;
              if Queue.length t.messages >= max_queued_messages
              then Ache.Websocket.pause_reading connection;
              Eio.Condition.broadcast t.changed)
        ; on_pong =
            (fun (_ : string) ->
              t.pongs <- t.pongs + 1;
              Eio.Condition.broadcast t.changed)
        ; on_close =
            (fun close ->
              t.ended <- true;
              t.client_close <- close;
              Eio.Condition.broadcast t.changed)
        })
    with
    | Error _ as error -> error
    | Ok () ->
      let t = Option.get !state in
      Fiber.fork ~sw:context.sw (fun () ->
        (* The fork runs at once: wait until [upgrade] has returned. *)
        Fiber.yield ();
        match session t with
        | () | (exception Closed) ->
          (* Nothing reads the messages any more: close, unless the connection
             already ended. *)
          Ache.Websocket.close t.connection ~code:1000
        | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
        | exception exn ->
          context.session_failed exn (Printexc.get_raw_backtrace ());
          Ache.Websocket.close t.connection ~code:1011);
      Ok ()

  let written t =
    let p, u = Promise.create () in
    Ache.Websocket.flush t.connection (Promise.resolve u);
    match Promise.await p with `Written -> () | `Closed -> raise Closed

  let send_text t message =
    Ache.Websocket.send_text t.connection message;
    written t

  let send_binary t message =
    Ache.Websocket.send_binary t.connection message;
    written t

  let receive t =
    Eio.Condition.loop_no_mutex t.changed (fun () ->
      Fiber.check ();
      match Queue.take_opt t.messages with
      | Some message ->
        if Queue.length t.messages < max_queued_messages
        then Ache.Websocket.resume_reading t.connection;
        Some (Some message)
      | None when t.ended -> Some None
      | None ->
        Ache.Websocket.resume_reading t.connection;
        None)

  let ping t payload =
    Ache.Websocket.ping t.connection payload;
    let pongs = t.pongs in
    Eio.Condition.loop_no_mutex t.changed (fun () ->
      if t.pongs > pongs
      then Some ()
      else if t.ended
      then raise Closed
      else None)

  let client_close t = t.client_close

  let close ?reason t ~code =
    Ache.Websocket.close ?reason t.connection ~code;
    Eio.Condition.loop_no_mutex t.changed (fun () ->
      if t.ended then Some () else None)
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
    { connection : Ache.Client_connection.t
    ; runtime : Upgradable.t
    ; shutdown_reader : unit -> unit
    ; shutdown_complete : unit Promise.t
    ; input_waiting : unit -> bool
    ; unread : bool ref
    ; reuse_deadline : float ref
    ; upgraded : bool ref
    }

  let rec has_response_byte buf i stop =
    i < stop
    &&
    match Ache.Bigstring.unsafe_get buf i with
    | '\r' | '\n' -> (has_response_byte [@tailcall]) buf (i + 1) stop
    | _ -> true

  let socket_input_waiting fd =
    Eio_unix.Fd.use fd ~if_closed:(fun () -> false) Common.input_waiting

  let non_blocking fd =
    match Eio_unix.Fd.is_blocking fd with
    | blocking -> not blocking
    | exception _ -> false

  let close_now t =
    t.shutdown_reader ();
    Upgradable.shutdown t.runtime

  let create_connection
        ?(config = Ache.Config.default)
        ?input_waiting
        ~sw
        socket
    =
    let connection = Ache.Client_connection.create ~config () in
    let runtime =
      Upgradable.create
        (Ache.Runtime.make (module Ache.Client_connection) connection)
    in
    let shutdown_p, shutdown_u = Promise.create () in
    let read_closed = Promise.create () in
    (* [unread]: a read returned response bytes that the connection has not been
       given yet. The read runs in its own fiber, so the read loop gets them
       later. *)
    let unread = ref false in
    let upgraded = ref false in
    let reuse_deadline = ref Float.infinity
    and watchdog_target = ref Float.infinity
    and rearm = Eio.Condition.create () in
    let t =
      { connection
      ; runtime
      ; shutdown_reader =
          (fun () ->
            let cancel_reader, resolve_cancel_reader = read_closed in
            if not (Promise.is_resolved cancel_reader)
            then Promise.resolve resolve_cancel_reader ())
      ; shutdown_complete = shutdown_p
      ; input_waiting =
          (match input_waiting, Eio_unix.Resource.fd_opt socket with
          | Some input_waiting, _ -> input_waiting
          | None, Some fd when non_blocking fd ->
            fun () -> socket_input_waiting fd
          | None, (Some _ | None) -> fun () -> false)
      ; unread
      ; reuse_deadline
      ; upgraded
      }
    in
    (* The server's [Keep-Alive: timeout] hint: the connection is not reused
       once [reuse_timeout] seconds have passed since the response ended. One
       watchdog fiber closes it then. *)
    let observe () =
      match
        if Ache.Client_connection.is_closed connection
        then None (* closed, or upgraded *)
        else Ache.Client_connection.reuse_timeout connection
      with
      | Some seconds when Float.equal !reuse_deadline Float.infinity ->
        reuse_deadline := Time.current Time.system +. seconds;
        if !reuse_deadline < !watchdog_target then Eio.Condition.broadcast rearm
      | Some _ -> ()
      | None -> reuse_deadline := Float.infinity
    in
    let module Observed = struct
      include Upgradable

      let next_read_operation t =
        let operation = next_read_operation t in
        observe ();
        operation

      let read t bs ~off ~len =
        unread := false;
        let n = read t bs ~off ~len in
        observe ();
        n

      let read_eof t bs ~off ~len =
        unread := false;
        let n = read_eof t bs ~off ~len in
        observe ();
        n
    end
    in
    Fiber.fork_daemon ~sw (fun () ->
      let rec watch () =
        let deadline = !reuse_deadline in
        watchdog_target := deadline;
        (if Float.equal deadline Float.infinity
         then Eio.Condition.await_no_mutex rearm
         else
           let seconds = deadline -. Time.current Time.system in
           if seconds > 0.
           then
             Fiber.first
               (fun () -> Eio_unix.sleep seconds)
               (fun () -> Eio.Condition.await_no_mutex rearm));
        watchdog_target := Float.infinity;
        if !reuse_deadline <= Time.current Time.system
        then close_now t
        else watch ()
      in
      Fiber.first watch (fun () -> Promise.await shutdown_p);
      `Stop_daemon);
    Fiber.fork ~sw (fun () ->
      let read_buffer =
        Buffer.acquire
          ~expected:(fun () ->
            if !upgraded
            then -1
            else
              Ache.Ache_private.Client_connection.expected_body_bytes connection)
          config.read_buffer_size
      in
      let release () =
        if not !upgraded then Buffer.release read_buffer;
        Ache.Ache_private.Client_connection.release connection;
        Promise.resolve shutdown_u ()
      in
      Fun.protect ~finally:release (fun () ->
        match
          Switch.run (fun sw ->
            IO_loop.start
              (module Observed)
              ~read_buffer
              ~sw
              ~read_closed
              ~life:(Lifecycle.client ())
              ~on_write_failure:(fun () ->
                if not !upgraded
                then
                  Ache.Client_connection.report_write_result connection `Closed)
              ~on_read:(fun buf ~off ~len ->
                if has_response_byte buf off (off + len) then unread := true)
              runtime
              socket)
        with
        | () -> ()
        | exception (Eio.Cancel.Cancelled _ as exn) -> raise exn
        | exception _ -> ()));
    t

  let close_if_stale t =
    (* Past the [Keep-Alive] deadline, the request gets [`Connection_closed] and
       nothing is written. *)
    if !(t.reuse_deadline) <= Time.current Time.system then close_now t;
    (* Response bytes that wait on an idle connection would be taken as the
       response to this request (undici GHSA-35p6-xmwp-9g52): close the
       connection instead. io_uring completes a read before its fiber runs:
       yield so that a complete read returns, then look at what reads returned
       and at the socket. *)
    let waiting () =
      Ache.Ache_private.Client_connection.is_waiting t.connection
    in
    if waiting ()
    then (
      Fiber.yield ();
      Fiber.yield ();
      if waiting () && (!(t.unread) || t.input_waiting ()) then close_now t)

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
    t.reuse_deadline := Float.infinity;
    Ache.Client_connection.request
      t.connection
      ?flush_headers_immediately
      request
      ~error_handler
      ~response_handler

  let shutdown t =
    close_now t;
    t.shutdown_complete

  let is_closed t = Upgradable.is_closed t.runtime

  let upgrade t impl =
    t.upgraded := true;
    Upgradable.upgrade t.runtime impl
end
