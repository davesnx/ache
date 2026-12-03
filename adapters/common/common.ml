(* OCaml 5's Gc.set checks no upper bound. The runtime aborts when the
   reservation for all minor heaps, size * 8 * max_domains bytes, does not fit
   in the address space, and wraps sizes from 2^61 words (runtime/domain.c:
   caml_norm_minor_heap_size, reserve_minor_heaps_reservation_from_stw_single).
   OCaml 4.14's Minor_heap_max, 2^28, fits even at OCAMLRUNPARAM's 4096
   domains. *)
let max_minor_heap_words = 1 lsl 28

let check_minor_heap_words ~caller = function
  | Some n when n < 1 || n > max_minor_heap_words ->
    invalid_arg
      (Printf.sprintf
         "%s: minor_heap_words must be between 1 and %d"
         caller
         max_minor_heap_words)
  | Some _ | None -> ()

(* Decision 0033: 1M words costs within 3 % of 4M up to 4 domains, 2M within 1.3
   % up to 64 domains. *)
let default_minor_heap_words ~domains =
  Int.min (1 lsl 21) (Int.max (1 lsl 20) (domains lsl 18))

let minor_heap_setter ~domains = function
  | Some n -> fun () -> Gc.set { (Gc.get ()) with minor_heap_size = n }
  | None when domains > 1 ->
    let n =
      Int.max (default_minor_heap_words ~domains) (Gc.get ()).minor_heap_size
    in
    fun () ->
      if (Gc.get ()).minor_heap_size < n
      then Gc.set { (Gc.get ()) with minor_heap_size = n }
  | None -> ignore

(* Bytes other than empty lines, or the end of input, that wait on [fd]. On a
   blocking [fd] without input, [recv] waits. [fd] must not be read by another
   thread. *)
let input_waiting fd =
  let buf = Bytes.create 64 in
  match Unix.recv fd buf 0 (Bytes.length buf) [ Unix.MSG_PEEK ] with
  | n ->
    n = 0
    || Bytes.exists
         (function '\r' | '\n' -> false | _ -> true)
         (Bytes.sub buf 0 n)
  | exception Unix.Unix_error ((ECONNRESET | ECONNABORTED | EPIPE), _, _) ->
    true
  | exception Unix.Unix_error _ -> false

let accept_pauses = function
  | Unix.Unix_error ((EMFILE | ENFILE | ENOBUFS | ENOMEM), _, _) -> true
  | _ -> false

let accept_retries = function
  | Unix.Unix_error
      ( ( ECONNABORTED | EPERM | ENETDOWN | ENETUNREACH | EHOSTDOWN
        | EHOSTUNREACH | ENOPROTOOPT )
      , _
      , _ ) ->
    true
  | _ -> false
