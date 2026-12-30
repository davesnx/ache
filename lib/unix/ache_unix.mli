(** System calls for the runtimes of ache. Not for applications. *)

external sendmsg :
   Unix.file_descr
  -> Ache.Bigstring.t Ache.Iovec.t list
  -> int
  = "ache_unix_sendmsg"
(** [sendmsg fd iovecs] sends without waiting and without [SIGPIPE], and returns
    how many bytes it sent, or [-1] when it would wait. Raises
    [Unix.Unix_error]. *)

(** A timer of [CLOCK_MONOTONIC] that is readable once its time has passed. *)
module Timerfd : sig
  val create : unit -> Unix.file_descr option
  (** [None] outside Linux, or without a free descriptor. *)

  external set :
     Unix.file_descr
    -> (float[@unboxed])
    -> unit
    = "ache_timerfd_set_byte" "ache_timerfd_set"
  (** The time in seconds; [Float.infinity] for none. *)

  external clear : Unix.file_descr -> unit = "ache_timerfd_clear"
  [@@noalloc]
  (** Makes it not readable until its next time. *)
end
