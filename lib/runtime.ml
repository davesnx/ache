(*----------------------------------------------------------------------------
 *  Copyright (c) 2019-2020 António Nuno Monteiro
 *
 *  All rights reserved.
 *
 *  Redistribution and use in source and binary forms, with or without
 *  modification, are permitted provided that the following conditions are met:
 *
 *  1. Redistributions of source code must retain the above copyright notice,
 *  this list of conditions and the following disclaimer.
 *
 *  2. Redistributions in binary form must reproduce the above copyright
 *  notice, this list of conditions and the following disclaimer in the
 *  documentation and/or other materials provided with the distribution.
 *
 *  3. Neither the name of the copyright holder nor the names of its
 *  contributors may be used to endorse or promote products derived from this
 *  software without specific prior written permission.
 *
 *  THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS"
 *  AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 *  IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE
 *  ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE
 *  LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR
 *  CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF
 *  SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS; OR BUSINESS
 *  INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN
 *  CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE)
 *  ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE
 *  POSSIBILITY OF SUCH DAMAGE.
 *---------------------------------------------------------------------------*)

module type ENGINE = sig
  type t

  val next_read_operation : t -> [ `Read | `Yield | `Close ]
  val read : t -> Bigstring.t -> off:int -> len:int -> int
  val read_eof : t -> Bigstring.t -> off:int -> len:int -> int
  val yield_reader : t -> (unit -> unit) -> unit

  val next_write_operation :
     t
    -> [ `Write of Bigstring.t Iovec.t list | `Yield | `Close of int ]

  val report_write_result : t -> [ `Ok of int | `Closed ] -> unit
  val yield_writer : t -> (unit -> unit) -> unit
  val report_exn : t -> exn -> unit
  val is_closed : t -> bool
  val shutdown : t -> unit
end

type 't hooks =
  { protocol : [ `Websocket | `Other ]
  ; drain : 't -> unit
  ; read_timeout : 't -> ([ `Idle | `Close ] * (unit -> unit)) option
  ; lingers : 't -> bool
  }

type impl = Impl : (module ENGINE with type t = 't) * 't * 't hooks -> impl

(* An unknown protocol may still be sending when it closes: it lingers. *)
let no_hooks =
  { protocol = `Other
  ; drain = (fun _ -> ())
  ; read_timeout = (fun _ -> None)
  ; lingers = (fun _ -> true)
  }

let make runtime t = Impl (runtime, t, no_hooks)
let make_with_hooks runtime t hooks = Impl (runtime, t, hooks)
let drain (Impl (_, t, hooks)) = hooks.drain t
let read_timeout (Impl (_, t, hooks)) = hooks.read_timeout t
let protocol (Impl (_, _, hooks)) = hooks.protocol
let lingers (Impl (_, t, hooks)) = hooks.lingers t

module Upgradable = struct
  type t = { mutable impl : impl }

  let create impl = { impl }

  let upgrade t impl' =
    let (Impl ((module Engine), engine, _)) = t.impl in
    t.impl <- impl';
    Engine.shutdown engine

  let next_read_operation { impl = Impl ((module Engine), engine, _) } =
    Engine.next_read_operation engine

  let read { impl = Impl ((module Engine), engine, _) } = Engine.read engine

  let read_eof { impl = Impl ((module Engine), engine, _) } =
    Engine.read_eof engine

  let yield_reader { impl = Impl ((module Engine), engine, _) } =
    Engine.yield_reader engine

  let next_write_operation { impl = Impl ((module Engine), engine, _) } =
    Engine.next_write_operation engine

  let report_write_result { impl = Impl ((module Engine), engine, _) } =
    Engine.report_write_result engine

  let yield_writer { impl = Impl ((module Engine), engine, _) } =
    Engine.yield_writer engine

  let report_exn { impl = Impl ((module Engine), engine, _) } =
    Engine.report_exn engine

  let is_closed { impl = Impl ((module Engine), engine, _) } =
    Engine.is_closed engine

  let shutdown { impl = Impl ((module Engine), engine, _) } =
    Engine.shutdown engine
end

module Buffer = struct
  type t =
    { mutable buffer : Bigstring.t
    ; mutable off : int
    ; mutable len : int
    ; mutable cap : int
    ; mutable unread : bool
    ; mutable base : Bigstring.t
    ; expected : unit -> int
    ; mutable reading : bool
    ; mutable last : int
    ; mutable first_k : int -> unit
    ; first_k_read : int -> unit
    ; mutable detached : bool
    }

  let no_k (_ : int) = ()

  let read_done t n =
    t.len <- t.len + n;
    t.reading <- false;
    t.last <- n

  let large_size = Buffer_pool.max_size
  let lend = Sys.getenv_opt "X10_LEND" = Some "1"

  let make ~expected buffer size =
    let rec t =
      { buffer
      ; off = 0
      ; len = 0
      ; cap = size
      ; unread = false
      ; base = buffer
      ; expected
      ; reading = false
      ; last = 0
      ; first_k = no_k
      ; first_k_read =
          (fun n ->
            read_done t n;
            t.first_k n)
      ; detached = false
      }
    in
    t

  let create ~expected size = make ~expected (Bigstring.create size) size
  let acquire ~expected size = make ~expected (Buffer_pool.take size) size

  let shrink t =
    if t.buffer != t.base
    then (
      let large = t.buffer in
      t.buffer <- t.base;
      t.cap <- Bigstring.length t.base;
      if t.expected () >= 0 then Buffer_pool.give large)

  let resize t =
    if t.len = 0 && not t.reading
    then
      let base = Bigstring.length t.base in
      let expected = if base = 0 || t.last < base then 0 else t.expected () in
      if expected <= base || base >= large_size
      then shrink t
      else (
        if t.buffer == t.base then t.buffer <- Buffer_pool.take large_size;
        t.cap <- Int.min expected large_size)

  (* [t] keeps no bytes and no room: a read into it after [release] reads
     nothing. *)
  let release t =
    shrink t;
    let buffer = t.buffer in
    t.buffer <- Bigstring.empty;
    t.base <- Bigstring.empty;
    t.last <- 0;
    t.off <- 0;
    t.len <- 0;
    t.cap <- 0;
    t.unread <- false;
    t.first_k <- no_k;
    Buffer_pool.give buffer

  let compress t =
    if t.len = 0
    then (
      t.off <- 0;
      t.len <- 0)
    else if t.off > 0
    then (
      Bigstring.blit t.buffer ~src_off:t.off t.buffer ~dst_off:0 ~len:t.len;
      t.off <- 0)

  let current : t option ref Domain.DLS.key = Domain.DLS.new_key (fun () -> ref None)

  let () =
    if Buffer_pool.lease_mode
    then (
      let take () =
        match !(Domain.DLS.get current) with
        | Some t when (not t.detached) && (not t.reading) && Bigstring.length t.buffer > 0 ->
          t.detached <- true;
          Some t.buffer
        | Some _ | None -> None
      in
      Buffer_pool.(Domain.DLS.get lend_key).take <- take)

  let get t ~f =
    let n =
      if Buffer_pool.lease_mode
      then (
        let cur = Domain.DLS.get current in
        let prev = !cur in
        cur := Some t;
        match f t.buffer ~off:t.off ~len:t.len with
        | n -> cur := prev; n
        | exception e -> cur := prev; raise e)
      else f t.buffer ~off:t.off ~len:t.len
    in
    if t.detached
    then (
      t.detached <- false;
      let old = t.buffer in
      let fresh = Buffer_pool.take (Bigstring.length old) in
      let rest = t.len - n in
      if rest > 0
      then Bigstring.blit old ~src_off:(t.off + n) fresh ~dst_off:0 ~len:rest;
      t.buffer <- fresh;
      if old == t.base then t.base <- fresh;
      t.off <- -n);
    t.off <- t.off + n;
    t.len <- t.len - n;
    if t.len = 0 then t.off <- 0;
    t.unread <- n > 0 && t.len > 0;
    if not lend then resize t;
    n

  let unread t = t.unread

  let put t ~f k =
    if lend then resize t;
    compress t;
    let off = t.off + t.len in
    let len = t.cap - t.len - t.off in
    t.reading <- true;
    if t.first_k == no_k then t.first_k <- k;
    if t.first_k == k
    then f t.buffer ~off ~len t.first_k_read
    else
      f t.buffer ~off ~len (fun n ->
        read_done t n;
        k n)
end
