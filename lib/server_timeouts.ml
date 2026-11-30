let default_idle = Some 60.
let default_head = Some 30.
let default_body = Some 60.
let default_write = Some 60.
let default_close = Some 10.

(* A progress clock restarts after this many bytes, not after each read or
   write, so that a peer that trickles bytes cannot keep it alive. *)
let progress_bytes = 2048
let linger_without_idle_timeout = 2.0

let check ~caller name = function
  | Some seconds when not (seconds > 0.) ->
    invalid_arg (Printf.sprintf "%s: %s must be positive" caller name)
  | _ -> ()

let keep_alive = function
  | Some seconds when seconds >= 1. -> Some (int_of_float seconds)
  | Some _ | None -> None

let handshake_limit idle head =
  match idle, head with
  | None, None -> None
  | Some seconds, None | None, Some seconds -> Some seconds
  | Some idle, Some head -> Some (Float.min idle head)
