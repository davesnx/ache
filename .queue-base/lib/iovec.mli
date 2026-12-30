(*----------------------------------------------------------------------------
  Copyright (c) 2017 Inhabited Type LLC.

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

(** A slice of a buffer: [len] bytes of [buffer] from [off]. A runtime writes
    the slices of a [`Write] operation in order. *)

type 'a t = 'a Encoder.iovec =
  { buffer : 'a
  ; off : int
  ; len : int
  }

val length : _ t -> int
(** [length t] is [t.len]. *)

val lengthv : _ t list -> int
(** [lengthv ts] is the sum of the lengths of [ts]. *)

val shift : 'a t -> int -> 'a t
(** [shift t n] is [t] without its first [n] bytes. It raises
    [Invalid_argument] if [n] is not between 0 and [t.len]. *)

val shiftv : 'a t list -> int -> 'a t list
(** [shiftv ts n] is [ts] without their first [n] bytes: slices that are
    written completely are dropped, and the first one that is not is shifted.
    It raises [Invalid_argument] if [n] is not between 0 and [lengthv ts]. *)

val pp_hum : Format.formatter -> _ t -> unit
[@@ocaml.toplevel_printer]
(** [pp_hum] prints [off] and [len], not the buffer. *)
