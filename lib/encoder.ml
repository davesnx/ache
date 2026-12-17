(*----------------------------------------------------------------------------
  Copyright (c) 2016 Inhabited Type LLC.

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

type bigstring = Bigstring.t

type 'a iovec =
  { buffer : 'a
  ; off : int
  ; len : int
  }

module Deque (T : sig
    type t

    val sentinel : t
  end) : sig
  type elem = T.t
  type t

  val create : int -> t
  val is_empty : t -> bool
  val enqueue : elem -> t -> unit
  val dequeue_nonempty : t -> elem
  val enqueue_front : elem -> t -> unit
  val length : t -> int
  val get : t -> int -> elem
  val to_list : t -> elem list
end = struct
  type elem = T.t

  type t =
    { mutable elements : elem array
    ; mutable front : int
    ; mutable back : int
    }

  let sentinel = T.sentinel
  let create size = { elements = Array.make size sentinel; front = 0; back = 0 }
  let is_empty t = t.front = t.back

  let compact_or_grow t =
    let len = t.back - t.front in
    (* Reclaim at least a quarter of the array so a rolling queue cannot move
       the entire backlog on every refill. *)
    if 4 * t.front < t.back
    then begin
      let new_ = Array.make (2 * t.back) sentinel in
      Array.blit t.elements t.front new_ 0 len;
      t.elements <- new_
    end
    else begin
      Array.blit t.elements t.front t.elements 0 len;
      Array.fill t.elements len t.front sentinel
    end;
    t.front <- 0;
    t.back <- len

  let enqueue e t =
    if is_empty t
    then begin
      t.front <- 0;
      t.back <- 0
    end
    else if t.back = Array.length t.elements
    then compact_or_grow t;
    t.elements.(t.back) <- e;
    t.back <- t.back + 1

  let dequeue_nonempty t =
    assert (not (is_empty t));
    let result = Array.unsafe_get t.elements t.front in
    Array.unsafe_set t.elements t.front sentinel;
    t.front <- t.front + 1;
    result

  let enqueue_front e t =
    (* This is in general not true for Deque data structures, but the usage
     * below ensures that there is always space to push an element back on the
     * front. An [enqueue_front] is always preceded by a [dequeue], with no
     * intervening operations. *)
    assert (t.front > 0);
    t.front <- t.front - 1;
    t.elements.(t.front) <- e

  let length t = t.back - t.front

  let get t i =
    assert (i >= 0 && i < length t);
    t.elements.(t.front + i)

  let to_list t =
    let result = ref [] in
    for i = t.back - 1 downto t.front do
      result := t.elements.(i) :: !result
    done;
    !result
end

module Iovec = struct
  let create buffer ~off ~len = { buffer; off; len }
  let length t = t.len

  let shift { buffer; off; len } n =
    assert (n < len);
    { buffer; off = off + n; len = len - n }

  let lengthv ts =
    let rec loop ts acc =
      match ts with
      | [] -> acc
      | iovec :: ts -> (loop [@tailcall]) ts (length iovec + acc)
    in
    loop ts 0
end

module Flushed_reason = struct
  type t =
    | Shift
    | Drain
    | Nothing_pending
end

module Buffers = Deque (struct
    type t = bigstring iovec

    let sentinel =
      let deadbeef = "\222\173\190\239" in
      let len = String.length deadbeef in
      let buffer = Bigstring.create len in
      String.iteri (Bigstring.unsafe_set buffer) deadbeef;
      { buffer; off = 0; len }
  end)

module Flushes = Deque (struct
    type t = int * (Flushed_reason.t -> unit)

    let sentinel = 0, fun _ -> ()
  end)

module Retired = Deque (struct
    type t = int * bigstring

    let sentinel = 0, Bigstring.empty
  end)

let no_retired = Retired.create 1

type t =
  { mutable buffer : bigstring
  ; mutable owned : bool
  ; mutable retired : Retired.t
  ; mutable scheduled_pos : int
  ; mutable write_pos : int
  ; scheduled : Buffers.t
  ; mutable retry : bigstring iovec list
  ; mutable retry_bytes : int
  ; mutable retry_slices : int
  ; flushed : Flushes.t
  ; mutable bytes_received : int
  ; mutable bytes_written : int
  ; mutable closed : bool
  ; mutable yield : bool
  }

type operation =
  [ `Writev of bigstring iovec list
  | `Yield
  | `Close
  ]

let of_bigstring buffer =
  { buffer
  ; owned = false
  ; retired = no_retired
  ; write_pos = 0
  ; scheduled_pos = 0
  ; scheduled = Buffers.create 4
  ; retry = []
  ; retry_bytes = 0
  ; retry_slices = 0
  ; flushed = Flushes.create 1
  ; bytes_received = 0
  ; bytes_written = 0
  ; closed = false
  ; yield = false
  }

let create size = of_bigstring (Bigstring.create size)

let reuse t =
  let next = of_bigstring t.buffer in
  next.owned <- t.owned;
  t.owned <- false;
  next

let writable_exn t = if t.closed then failwith "cannot write to closed writer"

let enqueue_iovec t iovec =
  t.bytes_received <- t.bytes_received + iovec.len;
  Buffers.enqueue iovec t.scheduled

let flush_buffer t =
  let len = t.write_pos - t.scheduled_pos in
  if len > 0
  then begin
    let off = t.scheduled_pos in
    enqueue_iovec t (Iovec.create t.buffer ~off ~len);
    t.scheduled_pos <- t.write_pos
  end

let flush_with_reason t f =
  t.yield <- false;
  flush_buffer t;
  if Buffers.is_empty t.scheduled
  then f Flushed_reason.Nothing_pending
  else Flushes.enqueue (t.bytes_received, f) t.flushed

let rec inner_flushes flushes start i stop acc =
  if i = 0
  then acc
  else
    let pos = fst (Flushes.get flushes (i - 1)) - start in
    if pos <= 0
    then acc
    else
      let acc = if pos = stop then acc else pos :: acc in
      inner_flushes flushes start (i - 1) pos acc

let rec register_spans dst len f previous = function
  | [] -> flush_with_reason dst (f (len - previous))
  | pos :: rest ->
    Flushes.enqueue
      (dst.bytes_received - len + pos, f (pos - previous))
      dst.flushed;
    register_spans dst len f pos rest

let flush_forwarded ~src ~dst ~len f =
  let start = src.bytes_received - len in
  let count = Flushes.length src.flushed in
  register_spans dst len f 0 (inner_flushes src.flushed start count len [])

let free_bytes_in_buffer t =
  let buf_len = Bigstring.length t.buffer in
  buf_len - t.write_pos

let[@inline never] invalid_range op ~off ~len ~size =
  invalid_arg
    (Printf.sprintf
       "Encoder.%s: range { off = %d; len = %d } outside %d bytes"
       op
       off
       len
       size)

let[@inline] check_range op ~off ~len ~size =
  if off < 0 || len < 0 || size - off < len
  then invalid_range op ~off ~len ~size

let schedule_iovec t ({ buffer; off; len } as iovec) =
  writable_exn t;
  check_range "schedule_bigstring" ~off ~len ~size:(Bigstring.length buffer);
  flush_buffer t;
  if len > 0 then enqueue_iovec t iovec

let schedule_bigstring t ?(off = 0) ?len buffer =
  let len =
    match len with None -> Bigstring.length buffer - off | Some len -> len
  in
  schedule_iovec t (Iovec.create buffer ~off ~len)

(* The size up to which a full buffer is replaced by a larger one. The
   replacement becomes the serializer's buffer for good: once all its output is
   shifted, writes start again at its beginning, so later output of the same
   size reuses it. Above this size a write gets a buffer of its own (see
   [oversized]), so one large write does not stay pinned to the serializer. 64
   KiB is [Config.max_pending_output]'s default, the output a server lets wait
   before it stops reading, and below glibc's default mmap threshold. *)
let max_buffer_size = 0x10000

(* A write of [len] bytes that does not fit the buffer and is larger than both
   the buffer and [max_buffer_size] is copied into a buffer of exactly [len]
   bytes, scheduled on its own; the serializer keeps its buffer. *)
let oversized t len = len > Int.max max_buffer_size (Bigstring.length t.buffer)

(* Replaces a buffer without room for [len] bytes by one at least twice as large
   and with room for its current contents plus [len], up to [max_buffer_size]: a
   response written as a head and then a body fits the new buffer whole, and
   steady streaming writes grow it geometrically. A buffer already larger than
   [max_buffer_size] (given to [of_bigstring]) is replaced by one of the same
   size. Bytes of the old buffer stay scheduled until they are shifted.

   A buffer of [max_buffer_size] bytes comes from [Buffer_pool] and is owned by
   the serializer. A replaced owned buffer is retired: [shift_internal] gives it
   back to the pool once every byte scheduled before the replacement is shifted.
   A drain leaves it, and the current buffer, to the GC, since a write may still
   read them. Buffers given to [of_bigstring] or created at other sizes are
   never pooled. Requires [not (oversized t len)]. *)
let grow t len =
  flush_buffer t;
  if t.owned
  then begin
    if t.retired == no_retired then t.retired <- Retired.create 4;
    Retired.enqueue (t.bytes_received, t.buffer) t.retired
  end;
  let size = Bigstring.length t.buffer in
  let size =
    if size >= max_buffer_size
    then size
    else Int.min max_buffer_size (Int.max (2 * size) (size + len))
  in
  t.owned <- size = max_buffer_size;
  t.buffer <- (if t.owned then Buffer_pool.take size else Bigstring.create size);
  t.write_pos <- 0;
  t.scheduled_pos <- 0

let[@inline] ensure_space t len =
  if free_bytes_in_buffer t < len then grow t len

let reserve t len =
  if t.closed || len < 0 || free_bytes_in_buffer t < len
  then -1
  else t.write_pos

let advance t len = t.write_pos <- t.write_pos + len

let schedule_copy t buffer ~len =
  flush_buffer t;
  enqueue_iovec t (Iovec.create buffer ~off:0 ~len)

let write_string t ?(off = 0) ?len a =
  writable_exn t;
  let size = String.length a in
  let len = match len with None -> size - off | Some len -> len in
  check_range "write_string" ~off ~len ~size;
  if free_bytes_in_buffer t < len && oversized t len
  then begin
    let copy = Bigstring.create len in
    Bigstring.unsafe_blit_from_string a ~src_off:off copy ~dst_off:0 ~len;
    schedule_copy t copy ~len
  end
  else begin
    ensure_space t len;
    Bigstring.unsafe_blit_from_string
      a
      ~src_off:off
      t.buffer
      ~dst_off:t.write_pos
      ~len;
    t.write_pos <- t.write_pos + len
  end

let write_bigstring t ?(off = 0) ?len a =
  writable_exn t;
  let size = Bigstring.length a in
  let len = match len with None -> size - off | Some len -> len in
  check_range "write_bigstring" ~off ~len ~size;
  if free_bytes_in_buffer t < len && oversized t len
  then begin
    let copy = Bigstring.create len in
    Bigstring.unsafe_blit a ~src_off:off copy ~dst_off:0 ~len;
    schedule_copy t copy ~len
  end
  else begin
    ensure_space t len;
    Bigstring.unsafe_blit a ~src_off:off t.buffer ~dst_off:t.write_pos ~len;
    t.write_pos <- t.write_pos + len
  end

let write_char t c =
  writable_exn t;
  ensure_space t 1;
  Bigstring.unsafe_set t.buffer t.write_pos c;
  t.write_pos <- t.write_pos + 1

let rec hex_width n width =
  let rest = n lsr 4 in
  if rest = 0 then width else (hex_width [@tailcall]) rest (width + 1)

let rec put_hex buffer pos n =
  Bigstring.unsafe_set
    buffer
    pos
    (String.unsafe_get "0123456789abcdef" (n land 15));
  let rest = n lsr 4 in
  if rest <> 0 then (put_hex [@tailcall]) buffer (pos - 1) rest

let write_hex t n =
  writable_exn t;
  let width = hex_width n 1 in
  ensure_space t width;
  let stop = t.write_pos + width in
  put_hex t.buffer (stop - 1) n;
  t.write_pos <- stop

module LE = struct
  external bswap16 : int -> int = "%bswap16"
  external bswap_int64 : int64 -> int64 = "%bswap_int64"

  let write_uint16 t i =
    writable_exn t;
    ensure_space t 2;
    if Sys.big_endian
    then Bigstring.unsafe_set_int16_ne t.buffer t.write_pos (bswap16 i)
    else Bigstring.unsafe_set_int16_ne t.buffer t.write_pos i;
    t.write_pos <- t.write_pos + 2

  let write_uint64 t i =
    writable_exn t;
    ensure_space t 8;
    if Sys.big_endian
    then Bigstring.unsafe_set_int64_ne t.buffer t.write_pos (bswap_int64 i)
    else Bigstring.unsafe_set_int64_ne t.buffer t.write_pos i;
    t.write_pos <- t.write_pos + 8
end

let close t =
  t.closed <- true;
  flush_buffer t

let is_closed t = t.closed
let buffer t = t.buffer

let pending_bytes t =
  t.write_pos - t.scheduled_pos + (t.bytes_received - t.bytes_written)

let rec suffix_start buffers i remaining =
  if remaining = 0
  then i
  else
    let v = Buffers.get buffers (i - 1) in
    assert (v.len <= remaining);
    suffix_start buffers (i - 1) (remaining - v.len)

let forward ~src ~dst ~len on_flush =
  writable_exn dst;
  flush_buffer src;
  flush_buffer dst;
  let stop = Buffers.length src.scheduled in
  let start =
    if len = pending_bytes src then 0 else suffix_start src.scheduled stop len
  in
  for i = start to stop - 1 do
    enqueue_iovec dst (Buffers.get src.scheduled i)
  done;
  flush_forwarded ~src ~dst ~len on_flush

let has_pending_output t = pending_bytes t <> 0

let release t =
  if t.owned && t.closed && not (has_pending_output t)
  then begin
    Buffer_pool.give t.buffer;
    t.owned <- false;
    t.buffer <- Bigstring.empty;
    t.write_pos <- 0;
    t.scheduled_pos <- 0
  end

let has_pending_flushes t = not (Flushes.is_empty t.flushed)
let yield t = t.yield <- true
let unyield t = t.yield <- false

let rec shift_buffers t written =
  if Buffers.is_empty t.scheduled
  then begin
    assert (written = 0);
    if t.scheduled_pos = t.write_pos
    then begin
      t.scheduled_pos <- 0;
      t.write_pos <- 0
    end
  end
  else if written > 0
  then
    let iovec = Buffers.dequeue_nonempty t.scheduled in
    let len = iovec.len in
    if len <= written
    then begin
      (shift_buffers [@tailcall]) t (written - len)
    end
    else Buffers.enqueue_front (Iovec.shift iovec written) t.scheduled

let shift_retry t written =
  let before = Buffers.length t.scheduled in
  shift_buffers t written;
  let removed = before - Buffers.length t.scheduled in
  t.retry_bytes <- t.retry_bytes - written;
  t.retry_slices <- t.retry_slices - removed;
  t.retry <-
    (if
       t.retry_bytes <= 0 || t.retry_slices <= 0 || Buffers.is_empty t.scheduled
     then []
     else
       let first = Buffers.get t.scheduled 0 in
       match List.drop removed t.retry with
       | v :: rest when v != first -> first :: rest
       | remaining -> remaining)

let rec shift_flushes t ~reason first_error =
  if Flushes.is_empty t.flushed
  then first_error
  else
    let ((threshold, f) as flush) = Flushes.dequeue_nonempty t.flushed in
    (* Compare the byte counters as unsigned values across signed overflow. *)
    if t.bytes_written - min_int >= threshold - min_int
    then
      (* The bytes are already gone. No future shift may reach the other
         callbacks due at this boundary. *)
      let first_error =
        match f reason with
        | () -> first_error
        | exception exn ->
          (match first_error with
          | Some _ -> first_error
          | None -> Some (exn, Printexc.get_raw_backtrace ()))
      in
      (shift_flushes [@tailcall]) t ~reason first_error
    else (
      Flushes.enqueue_front flush t.flushed;
      first_error)

let rec release_retired t ~give =
  if not (Retired.is_empty t.retired)
  then
    let ((threshold, buffer) as retired) = Retired.dequeue_nonempty t.retired in
    if t.bytes_written - min_int >= threshold - min_int
    then begin
      if give then Buffer_pool.give buffer;
      (release_retired [@tailcall]) t ~give
    end
    else Retired.enqueue_front retired t.retired

let shift_internal t written ~reason =
  if t.retry = [] then shift_buffers t written else shift_retry t written;
  t.bytes_written <- t.bytes_written + written;
  let give = reason = Flushed_reason.Shift in
  if not give then t.owned <- false;
  release_retired t ~give;
  match shift_flushes t ~reason None with
  | None -> ()
  | Some (exn, backtrace) -> Printexc.raise_with_backtrace exn backtrace

let shift t written = shift_internal t written ~reason:Shift

let discard t =
  flush_buffer t;
  shift t (pending_bytes t)

(* Aim for five full TLS records even with small slices, up to the vector limit
   of the socket adapters. *)
let write_window = 5 * 0x4000
let max_iovecs = 1024

let[@tail_mod_cons] rec write_prefix buffers i stop remaining =
  if i = stop || remaining <= 0
  then []
  else
    let v = Buffers.get buffers i in
    v :: write_prefix buffers (i + 1) stop (remaining - v.len)

let next t ~bounded =
  if t.closed
  then begin
    t.yield <- false
  end;
  flush_buffer t;
  let pending = pending_bytes t in
  if t.closed && pending = 0
  then `Close
  else if t.yield || pending = 0
  then begin
    t.yield <- false;
    `Yield
  end
  else if not bounded
  then `Writev (Buffers.to_list t.scheduled)
  else if t.retry <> []
  then `Writev t.retry
  else
    let count = Buffers.length t.scheduled in
    let vs =
      if pending > write_window || count > max_iovecs
      then write_prefix t.scheduled 0 (Int.min max_iovecs count) write_window
      else Buffers.to_list t.scheduled
    in
    (* Keep small replies coalesced with later writes. For long lists, refill
       before either window runs down to a tiny tail. *)
    if count >= 8
    then (
      t.retry <- vs;
      t.retry_bytes <- write_window - 0x4000;
      t.retry_slices <- max_iovecs / 2);
    `Writev vs

let operation t = next t ~bounded:false
let write_operation t = next t ~bounded:true

let serialize_to_string t =
  close t;
  match operation t with
  | `Writev iovecs ->
    let len = Iovec.lengthv iovecs in
    let bytes = Bytes.create len in
    let pos = ref 0 in
    List.iter
      (function
        | { buffer; off; len } ->
          Bigstring.unsafe_blit_to_bytes
            buffer
            ~src_off:off
            bytes
            ~dst_off:!pos
            ~len;
          pos := !pos + len)
      iovecs;
    shift t len;
    assert (operation t = `Close);
    Bytes.unsafe_to_string bytes
  | `Close -> ""
  | `Yield -> assert false

let drain =
  let rec loop t acc =
    match operation t with
    | `Writev iovecs ->
      let len = Iovec.lengthv iovecs in
      shift_internal t len ~reason:Drain;
      (loop [@tailcall]) t (len + acc)
    | `Close -> acc
    | `Yield -> if has_pending_output t then (loop [@tailcall]) t acc else acc
  in
  fun t -> loop t 0
