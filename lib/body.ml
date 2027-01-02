(*----------------------------------------------------------------------------
  Copyright (c) 2018 Inhabited Type LLC.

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

external whole_chunks :
   Bigstring.t
  -> off:(int[@untagged])
  -> stop:(int[@untagged])
  -> Bigstring.t
  -> dst_off:(int[@untagged])
  -> room:(int[@untagged])
  -> (int[@untagged])
  = "ache_whole_chunks_byte" "ache_whole_chunks"
[@@noalloc]

module Reader_base = struct
  type input =
    | Open
    | Discarding
    | Ended
    | Failed
    | Delivered (* [on_eof] or [on_error] has been called. *)

  type t =
    { mutable buffer : Bigstring.t
    ; mutable off : int
    ; mutable len : int
    ; mutable input : input
    ; mutable read_scheduled : bool
    ; mutable on_eof : unit -> unit
    ; mutable on_error : unit -> unit
    ; mutable on_read : Bigstring.t -> off:int -> len:int -> unit
    ; when_ready_to_read : Optional_thunk.t
    ; release : Bigstring.t -> unit
    ; mutable on_first_read : Optional_thunk.t
    ; mutable trailers : Headers.t
    ; mutable on_reads : int (* Calls of [on_read] that run. *)
    }

  let default_on_eof = Sys.opaque_identity (fun () -> ())
  let default_on_error = Sys.opaque_identity (fun () -> ())
  let default_on_read = Sys.opaque_identity (fun _ ~off:_ ~len:_ -> ())

  let make input ~buffer ~release ~when_ready_to_read =
    { buffer
    ; off = 0
    ; len = 0
    ; input
    ; read_scheduled = false
    ; on_eof = default_on_eof
    ; on_error = default_on_error
    ; on_read = default_on_read
    ; when_ready_to_read
    ; release
    ; on_first_read = Optional_thunk.none
    ; trailers = Headers.empty
    ; on_reads = 0
    }

  let create ~buffer ~release ~when_ready_to_read =
    make Open ~buffer ~release ~when_ready_to_read

  let create_empty () =
    make
      Ended
      ~buffer:Bigstring.empty
      ~release:ignore
      ~when_ready_to_read:Optional_thunk.none

  let is_closed t =
    match t.input with
    | Open | Discarding -> false
    | Ended | Failed | Delivered -> true

  let trailers t = if t.input = Delivered then t.trailers else Headers.empty
  let set_trailers t trailers = t.trailers <- trailers
  let set_on_first_read t f = t.on_first_read <- f
  let ready_to_read t = Optional_thunk.call_if_some t.when_ready_to_read

  (* The size of the buffer, from the pool, for more than 4 KiB. *)
  let pooled_size = 0x10000

  (* Bytes passed to [on_read] are valid until it returns (decision 0025): a
     drained buffer is written from its start again, except while an [on_read]
     runs (a write from inside it must not overwrite its bytes). *)
  let reserve t len =
    if t.len = 0 && t.on_reads = 0 then t.off <- 0;
    if Bigstring.length t.buffer - (t.off + t.len) < len
    then (
      let needed = t.len + len in
      let buffer =
        if needed <= 0x1000
        then Bigstring.create 0x1000
        else if needed <= pooled_size
        then Buffer_pool.take pooled_size
        else Bigstring.create (t.len + needed)
      in
      let old = t.buffer in
      Bigstring.blit old ~src_off:t.off buffer ~dst_off:0 ~len:t.len;
      t.buffer <- buffer;
      t.off <- 0;
      (* The next body on the connection starts with it. *)
      if Bigstring.length old = 0x1000 && t.on_reads = 0 then t.release old)

  let write t bs ~off ~len =
    if t.input = Open && len > 0
    then (
      reserve t len;
      Bigstring.blit bs ~src_off:off t.buffer ~dst_off:(t.off + t.len) ~len;
      t.len <- t.len + len)

  (* Writes the data of the complete chunks at [off], as far as the buffer has
     room. The result is that of [ache_whole_chunks]. *)
  let write_whole_chunks t bs ~off ~stop =
    if t.input <> Open
    then whole_chunks bs ~off ~stop t.buffer ~dst_off:(-1) ~room:max_int
    else (
      if t.len + stop - off <= pooled_size then reserve t (stop - off);
      let dst_off = t.off + t.len in
      let room = Bigstring.length t.buffer - dst_off in
      let read = whole_chunks bs ~off ~stop t.buffer ~dst_off ~room in
      t.len <- t.len + ((read lsr 20) land 0xfffff);
      read)

  (* A body that delivered its end gives up its buffer once no [on_read] runs:
     [on_read] bytes are not valid after [on_read] returns (decision 0025). The
     next body on the connection gets a small one (decision 0022). One of
     [pooled_size] bytes goes to the pool: idle connections hold none. *)
  let release_buffer t =
    if t.input = Delivered && t.on_reads = 0
    then (
      let buffer = t.buffer in
      t.buffer <- Bigstring.empty;
      t.off <- 0;
      let length = Bigstring.length buffer in
      if length = pooled_size
      then Buffer_pool.give buffer
      else if length > 0 && length < pooled_size
      then t.release buffer)

  let reset_callbacks t =
    t.read_scheduled <- false;
    if t.on_eof != default_on_eof then t.on_eof <- default_on_eof;
    if t.on_error != default_on_error then t.on_error <- default_on_error;
    if t.on_read != default_on_read then t.on_read <- default_on_read

  (* A subrange needs a fresh bigarray view. For small slices a copy into the
     reusable body buffer is cheaper. *)
  let[@inline] borrowable bs ~off ~len =
    (len >= 0x4000 || (len >= 0x1000 && off = 0 && len = Bigstring.length bs))
    && off >= 0
    && off <= Bigstring.length bs - len

  let can_deliver t =
    t.read_scheduled && t.input = Open && t.len = 0 && t.on_reads = 0

  let deliver_end t callback =
    reset_callbacks t;
    t.input <- Delivered;
    release_buffer t;
    callback ()

  let rec deliver t on_read bs ~off ~len =
    reset_callbacks t;
    t.on_reads <- t.on_reads + 1;
    (match on_read bs ~off ~len with
    | () -> ()
    | exception exn ->
      t.on_reads <- t.on_reads - 1;
      release_buffer t;
      raise exn);
    t.on_reads <- t.on_reads - 1;
    release_buffer t;
    (execute_read [@tailcall]) t

  and do_execute_read t ~on_error on_eof on_read =
    if t.len > 0
    then (
      let off = t.off
      and len = t.len in
      t.off <- off + len;
      t.len <- 0;
      (deliver [@tailcall]) t on_read t.buffer ~off ~len)
    else
      match t.input with
      | Open | Discarding -> ()
      | Ended -> deliver_end t on_eof
      | Failed -> deliver_end t on_error
      | Delivered -> reset_callbacks t

  and execute_read t =
    if t.read_scheduled
    then (do_execute_read [@tailcall]) t ~on_error:t.on_error t.on_eof t.on_read

  let deliver_input t bs ~off ~len =
    (* A read buffer can also contain the next message. *)
    let input =
      if off = 0 && len = Bigstring.length bs
      then bs
      else Bigarray.Array1.sub bs off len
    in
    let lender = Buffer_pool.lender () in
    lender.view <- input;
    lender.input <- bs;
    match deliver t t.on_read input ~off:0 ~len with
    | () ->
      lender.view <- Bigstring.empty;
      lender.input <- Bigstring.empty
    | exception exn ->
      lender.view <- Bigstring.empty;
      lender.input <- Bigstring.empty;
      raise exn

  let schedule_read t ~on_eof ~on_error ~on_read =
    if t.read_scheduled
    then failwith "Body.schedule_read: reader already scheduled";
    if not (is_closed t)
    then (
      t.read_scheduled <- true;
      t.on_eof <- on_eof;
      t.on_error <- on_error;
      t.on_read <- on_read);
    if Optional_thunk.is_some t.on_first_read
    then (
      let f = t.on_first_read in
      t.on_first_read <- Optional_thunk.none;
      Optional_thunk.call_if_some f);
    do_execute_read t ~on_error on_eof on_read;
    ready_to_read t

  let close_as t input =
    if not (is_closed t) then t.input <- input;
    execute_read t;
    ready_to_read t

  let close t = close_as t Ended

  let close_with_input t bs ~off ~len =
    if borrowable bs ~off ~len && can_deliver t
    then (
      t.input <- Ended;
      deliver_input t bs ~off ~len;
      ready_to_read t)
    else (
      write t bs ~off ~len;
      close t)

  let discard t =
    if t.input = Open then t.input <- Discarding;
    t.buffer <- Bigstring.empty;
    t.off <- 0;
    t.len <- 0

  let fail t = if not (is_closed t) then close_as t Failed
  let has_pending_output t = t.len > 0
  let is_read_scheduled t = t.read_scheduled
  let is_discarding t = t.input = Discarding
end

module Writer = struct
  type encoding =
    | Identity
    | Fixed of { mutable remaining : Int64.t }
    | Chunked of
        { mutable written_final_chunk : bool
        ; send_trailers : bool
        ; mutable trailers : Headers.t
        }
    | Discard

  type stream =
    { encoder : Encoder.t
    ; encoding : encoding
    ; writer : Serialize.Writer.t
    ; mutable buffered_bytes : int
    }

  type t =
    | Empty of Serialize.Writer.t
    | Stream of stream

  let of_encoder ~send_trailers encoder ~encoding ~writer =
    let encoding =
      match encoding with
      | `Fixed remaining -> Fixed { remaining }
      | `Close_delimited -> Identity
      | `Chunked ->
        Chunked
          { written_final_chunk = false
          ; send_trailers
          ; trailers = Headers.empty
          }
      | `No_body -> Discard
    in
    Stream { encoder; encoding; writer; buffered_bytes = 0 }

  let create ~send_trailers buffer ~encoding ~writer =
    of_encoder ~send_trailers (Encoder.of_bigstring buffer) ~encoding ~writer

  type buffer =
    { size : int
    ; mutable last : Encoder.t option
    }

  let buffer size = { size; last = None }

  let of_buffer ~send_trailers b ~encoding ~writer =
    let encoder =
      match b.last with
      | Some encoder -> Encoder.reuse encoder
      | None -> Encoder.of_bigstring (Bigstring.create b.size)
    in
    b.last <- Some encoder;
    of_encoder ~send_trailers encoder ~encoding ~writer

  let release_buffer b = Option.iter Encoder.release b.last
  let create_empty ~writer = Empty writer
  let writer = function Empty w -> w | Stream t -> t.writer

  let reserve t len =
    match t.encoding with
    | Fixed fixed ->
      let len = Int64.of_int len in
      if Int64.compare len fixed.remaining > 0
      then
        invalid_arg
          (Printf.sprintf
             "ache.Body.Writer: %Ld bytes written, %Ld left of the \
              content-length"
             len
             fixed.remaining);
      fixed.remaining <- Int64.sub fixed.remaining len
    | Identity | Chunked _ | Discard -> ()

  let length op ?(off = 0) ?len total =
    let len = match len with Some len -> len | None -> total - off in
    if off < 0 || len < 0 || total - off < len
    then
      invalid_arg
        (Printf.sprintf
           "ache.Body.Writer.%s: range { off = %d; len = %d } outside %d bytes"
           op
           off
           len
           total);
    len

  let write_char t c =
    match t with
    | Stream t when not (Encoder.is_closed t.encoder) ->
      reserve t 1;
      Encoder.write_char t.encoder c
    | Empty _ | Stream _ -> ()

  let write_string t ?off ?len s =
    match t with
    | Stream t when not (Encoder.is_closed t.encoder) ->
      reserve t (length "write_string" ?off ?len (String.length s));
      Encoder.write_string ?off ?len t.encoder s
    | Empty _ | Stream _ -> ()

  let write_bigstring t ?off ?len b =
    match t with
    | Stream t when not (Encoder.is_closed t.encoder) ->
      reserve t (length "write_bigstring" ?off ?len (Bigstring.length b));
      Encoder.write_bigstring ?off ?len t.encoder b
    | Empty _ | Stream _ -> ()

  let schedule_bigstring t ?off ?len (b : Bigstring.t) =
    match t with
    | Stream t when not (Encoder.is_closed t.encoder) ->
      reserve t (length "schedule_bigstring" ?off ?len (Bigstring.length b));
      Encoder.schedule_bigstring ?off ?len t.encoder b
    | Empty _ | Stream _ -> ()

  let flush t kontinue =
    let w = writer t in
    if Serialize.Writer.is_closed w
    then kontinue `Closed
    else (
      (match t with
      | Empty _ -> Serialize.Writer.flush w kontinue
      | Stream t ->
        Serialize.Writer.flush_body
          w
          t.encoder
          ~discard:(t.encoding = Discard)
          kontinue);
      Serialize.Writer.wakeup w)

  let is_closed = function
    | Empty _ -> true
    | Stream t -> Encoder.is_closed t.encoder

  let is_incomplete = function
    | Stream { encoding = Fixed { remaining }; encoder; _ } ->
      Encoder.is_closed encoder && Int64.compare remaining 0L > 0
    | Empty _ | Stream _ -> false

  let drain_stream t =
    Encoder.close t.encoder;
    t.buffered_bytes <- 0;
    ignore (Encoder.drain t.encoder : int)

  let close_and_drain = function Empty _ -> () | Stream t -> drain_stream t

  let close_encoder t =
    let w = writer t in
    Serialize.Writer.unyield w;
    (match t with Empty _ -> () | Stream t -> Encoder.close t.encoder);
    Serialize.Writer.wakeup w

  let check_trailers t trailers =
    Serialize.check_headers trailers;
    List.iter
      (fun (name, _) ->
         if Message.is_forbidden_trailer name
         then
           invalid_arg
             (Printf.sprintf
                "ache.Body.Writer.close: %S is not allowed in trailers"
                name))
      (Headers.to_rev_list trailers);
    match t.encoding with
    | Fixed _ ->
      invalid_arg
        "ache.Body.Writer.close: trailers on a body framed by content-length"
    | Identity | Chunked _ | Discard -> ()

  let close ?(trailers = Headers.empty) t =
    (match t with
    | Stream t
      when Headers.to_rev_list trailers <> []
           && not (Encoder.is_closed t.encoder) ->
      check_trailers t trailers;
      (match t.encoding with
      | Chunked chunked when chunked.send_trailers ->
        chunked.trailers <- trailers
      | Identity | Fixed _ | Chunked _ | Discard -> ())
    | Empty _ | Stream _ -> ());
    close_encoder t

  let force_close t =
    (match t with
    | Stream { encoding = Chunked chunked; _ } ->
      chunked.written_final_chunk <- true
    | Empty _ | Stream _ -> ());
    close_encoder t

  let stream_pending t =
    (* Force another write poll to make sure that the final chunk is emitted for
       chunk-encoded bodies. *)
    let encoder_has_output = Encoder.has_pending_output t.encoder in
    let additional_encoding_output =
      match t.encoding with
      | Identity | Fixed _ | Discard -> false
      | Chunked { written_final_chunk; _ } ->
        Encoder.is_closed t.encoder && not written_final_chunk
    in
    encoder_has_output || additional_encoding_output

  let has_pending_output = function
    | Empty _ -> false
    | Stream t -> stream_pending t

  let pending_bytes = function
    | Empty _ -> 0
    | Stream t -> Encoder.pending_bytes t.encoder

  let requires_output = function
    | Empty _ -> false
    | Stream t -> (not (Encoder.is_closed t.encoder)) || stream_pending t

  let has_pending_flushes = function
    | Empty _ -> false
    | Stream t -> Encoder.has_pending_flushes t.encoder

  let write_final_chunk t =
    match t.encoding with
    | Identity | Fixed _ | Discard -> ()
    | Chunked ({ written_final_chunk; trailers; _ } as chunked) ->
      if not written_final_chunk
      then (
        chunked.written_final_chunk <- true;
        Serialize.Writer.write_last_chunk t.writer trailers)

  let acknowledge t length = function
    | Encoder.Flushed_reason.Drain -> drain_stream t
    | Nothing_pending | Shift ->
      if t.buffered_bytes > 0
      then (
        t.buffered_bytes <- t.buffered_bytes - length;
        Encoder.shift t.encoder length)

  let transfer_stream t =
    if Serialize.Writer.is_closed t.writer
    then drain_stream t
    else
      let length = Encoder.pending_bytes t.encoder - t.buffered_bytes in
      (if length > 0
       then
         match t.encoding with
         | Discard -> Encoder.discard t.encoder
         | Identity | Fixed _ | Chunked _ ->
           t.buffered_bytes <- t.buffered_bytes + length;
           Serialize.Writer.schedule_body
             t.writer
             ~chunked:(match t.encoding with Chunked _ -> true | _ -> false)
             ~src:t.encoder
             ~len:length
             (acknowledge t));
      (* A closed encoder takes no more bytes: the final chunk can follow its
         last ones in the same write. *)
      if Encoder.is_closed t.encoder then write_final_chunk t

  let transfer_to_writer = function
    | Empty _ -> ()
    | Stream t -> transfer_stream t
end

module Reader = struct
  include Reader_base

  let max_in_flight = 4
  let max_copied = 0x10000

  let forward t writer k =
    let in_flight = ref 0
    and parked = ref false
    and ended = ref false in
    let finish result =
      if not !ended
      then (
        ended := true;
        k result)
    in
    let writer_closed () =
      if not !ended
      then (
        ended := true;
        close t;
        k `Writer_closed)
    in
    let on_eof () = finish `Ok
    and on_error () = finish `Reader_failed in
    let rec read () = schedule_read t ~on_eof ~on_error ~on_read
    and on_read bs ~off ~len =
      if Writer.is_closed writer
      then writer_closed ()
      else if not !ended
      then (
        let last = is_closed t in
        (match if last then None else Buffer_pool.lend bs with
        | Some loan ->
          (try Writer.schedule_bigstring writer ~off ~len bs with
          | exn ->
            Buffer_pool.return loan;
            raise exn);
          incr in_flight;
          Writer.flush writer (flushed (Some loan))
        | None ->
          Writer.write_bigstring writer ~off ~len bs;
          if (not last) && Writer.pending_bytes writer > max_copied
          then (
            incr in_flight;
            Writer.flush writer (flushed None))
          else Serialize.Writer.wakeup (Writer.writer writer));
        if not !ended
        then if !in_flight < max_in_flight then read () else parked := true)
    and flushed loan result =
      decr in_flight;
      match result with
      | `Written ->
        Option.iter Buffer_pool.return loan;
        if !parked && not !ended
        then (
          parked := false;
          read ())
      | `Closed ->
        Option.iter Buffer_pool.forfeit loan;
        writer_closed ()
    in
    if Writer.is_closed writer then writer_closed () else read ()
end
