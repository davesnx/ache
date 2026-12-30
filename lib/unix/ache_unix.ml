external sendmsg :
   Unix.file_descr
  -> Ache.Bigstring.t Ache.Iovec.t list
  -> int
  = "ache_unix_sendmsg"

module Timerfd = struct
  external create : unit -> Unix.file_descr = "ache_timerfd_create"

  external set :
     Unix.file_descr
    -> (float[@unboxed])
    -> unit
    = "ache_timerfd_set_byte" "ache_timerfd_set"

  external clear : Unix.file_descr -> unit = "ache_timerfd_clear" [@@noalloc]

  let create () =
    match create () with fd -> Some fd | exception Unix.Unix_error _ -> None
end
