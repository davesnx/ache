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

module Reader = struct
  type state =
    | Open
    | Closed
    | Failed
    | Delivered

  type stream =
    { mutable buffer : Bigstring.t
    ; mutable off : int
    ; mutable len : int
    ; mutable state : state
    ; mutable read_scheduled : bool
    ; mutable on_eof : unit -> unit
    ; mutable on_error : unit -> unit
    ; mutable discarding : bool
    ; mutable on_read : Bigstring.t -> off:int -> len:int -> unit
    ; when_ready_to_read : Optional_thunk.t
    ; release : Bigstring.t -> unit
    ; mutable on_first_read : Optional_thunk.t
    ; mutable trailers : Headers.t
    ; mutable in_on_read : bool
    }

  type t =
    | Empty of { mutable delivered : bool }
    | Stream of stream

  let default_on_eof = Sys.opaque_identity (fun () -> ())
  let default_on_error = Sys.opaque_identity (fun () -> ())
  let default_on_read = Sys.opaque_identity (fun _ ~off:_ ~len:_ -> ())

  let create ~buffer ~release ~when_ready_to_read =
    Stream
      { buffer
      ; off = 0
      ; len = 0
      ; state = Open
      ; read_scheduled = false
      ; on_eof = default_on_eof
      ; on_error = default_on_error
      ; discarding = false
      ; on_read = default_on_read
      ; when_ready_to_read
      ; release
      ; on_first_read = Optional_thunk.none
      ; trailers = Headers.empty
      ; in_on_read = false
      }

  let create_empty () = Empty { delivered = false }
  let is_closed = function Empty _ -> true | Stream t -> t.state <> Open

  let trailers = function
    | Stream t when t.state = Delivered -> t.trailers
    | Empty _ | Stream _ -> Headers.empty

  let set_trailers t trailers =
    match t with Empty _ -> assert false | Stream t -> t.trailers <- trailers

  let set_on_first_read t f =
    match t with Empty _ -> () | Stream t -> t.on_first_read <- f

  let ready_to_read t = Optional_thunk.call_if_some t.when_ready_to_read

  let grow t len =
    let buffer = Bigstring.create (Int.max 0x1000 ((2 * t.len) + len)) in
    Bigstring.blit t.buffer ~src_off:t.off buffer ~dst_off:0 ~len:t.len;
    t.buffer <- buffer;
    t.off <- 0

  (* Bytes passed to [on_read] are valid until it returns (decision 0025): a
     drained buffer is written from its start again, except while an [on_read]
     runs (a write from inside it must not overwrite its bytes). *)
  let write t bs ~off ~len =
    match t with
    | Stream t when t.state = Open && (not t.discarding) && len > 0 ->
      if t.len = 0 && not t.in_on_read then t.off <- 0;
      if Bigstring.length t.buffer - (t.off + t.len) < len then grow t len;
      if len = 1
      then t.buffer.{t.off + t.len} <- bs.{off}
      else Bigstring.blit bs ~src_off:off t.buffer ~dst_off:(t.off + t.len) ~len;
      t.len <- t.len + len
    | Empty _ | Stream _ -> ()

  (* A body that delivered its end gives up its buffer once no [on_read] runs:
     [on_read] bytes are not valid after [on_read] returns (decision 0025). Up
     to 64 KiB, as for the encoder (decision 0022). *)
  let release_buffer t =
    if t.state = Delivered && not t.in_on_read
    then (
      let buffer = t.buffer in
      t.buffer <- Bigstring.empty;
      t.off <- 0;
      let length = Bigstring.length buffer in
      if length > 0 && length <= 0x10000 then t.release buffer)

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

  let can_deliver = function
    | Empty _ -> false
    | Stream t ->
      t.read_scheduled
      && t.state = Open
      && (not t.discarding)
      && t.len = 0
      && not t.in_on_read

  let has_input t = t.len > 0 || t.state <> Open

  let rec deliver t on_read bs ~off ~len =
    reset_callbacks t;
    let in_on_read = t.in_on_read in
    t.in_on_read <- true;
    (match on_read bs ~off ~len with
    | () -> ()
    | exception exn ->
      t.in_on_read <- in_on_read;
      release_buffer t;
      raise exn);
    t.in_on_read <- in_on_read;
    if has_input t
    then (
      release_buffer t;
      (execute_stream [@tailcall]) t)

  and do_execute_read t ~on_error on_eof on_read =
    if t.len > 0
    then (
      let off = t.off
      and len = t.len in
      t.off <- off + len;
      t.len <- 0;
      (deliver [@tailcall]) t on_read t.buffer ~off ~len)
    else
      match t.state with
      | Open | Delivered -> ()
      | (Closed | Failed) as state ->
        reset_callbacks t;
        t.state <- Delivered;
        release_buffer t;
        if state = Failed then on_error () else on_eof ()

  and execute_stream t =
    if t.read_scheduled
    then (do_execute_read [@tailcall]) t ~on_error:t.on_error t.on_eof t.on_read

  let execute_read = function Empty _ -> () | Stream t -> execute_stream t

  let deliver_input body bs ~off ~len =
    match body with
    | Empty _ -> assert false
    | Stream t ->
      (* A read buffer can also contain the next message. *)
      let input =
        if off = 0 && len = Bigstring.length bs
        then bs
        else Bigarray.Array1.sub bs off len
      in
      deliver t t.on_read input ~off:0 ~len

  let schedule_read body ~on_eof ~on_error ~on_read =
    match body with
    | Empty t ->
      if not t.delivered
      then (
        t.delivered <- true;
        on_eof ())
    | Stream t ->
      if t.read_scheduled
      then failwith "Body.schedule_read: reader already scheduled";
      if t.state = Open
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
      if has_input t then do_execute_read t ~on_error on_eof on_read;
      ready_to_read t

  let finish t state =
    if t.state = Open then t.state <- state;
    execute_stream t;
    ready_to_read t

  let close = function Empty _ -> () | Stream t -> finish t Closed

  let close_with_input body bs ~off ~len =
    match body with
    | Stream t when borrowable bs ~off ~len && can_deliver body ->
      t.state <- Closed;
      deliver_input body bs ~off ~len;
      ready_to_read t
    | Stream t ->
      write body bs ~off ~len;
      finish t Closed
    | Empty _ -> ()

  let discard = function
    | Empty _ -> ()
    | Stream t ->
      t.discarding <- true;
      t.buffer <- Bigstring.empty;
      t.off <- 0;
      t.len <- 0

  let fail = function
    | Stream t when t.state = Open -> finish t Failed
    | Empty _ | Stream _ -> ()

  let has_pending_output = function Empty _ -> false | Stream t -> t.len > 0

  let is_read_scheduled = function
    | Empty _ -> false
    | Stream t -> t.read_scheduled

  let is_discarding = function Empty _ -> false | Stream t -> t.discarding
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
    let bigstring =
      match b.last with
      | Some encoder -> Encoder.buffer encoder
      | None -> Bigstring.create b.size
    in
    let encoder = Encoder.of_bigstring bigstring in
    b.last <- Some encoder;
    of_encoder ~send_trailers encoder ~encoding ~writer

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
