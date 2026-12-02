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

module Read_timeouts = struct
  type t =
    { (* The phase whose deadline the read in progress has. Its action depends
         on the state when the deadline passes. *)
      mutable armed : [ `None | `Idle | `Head | `Body | `Close ]
    ; mutable head_deadline : float option
    ; mutable close_deadline : float option
    ; mutable body_start : float
    ; mutable body_spent : float
    ; mutable body_progress : int
    }

  let create () =
    { armed = `None
    ; head_deadline = None
    ; close_deadline = None
    ; body_start = 0.
    ; body_spent = 0.
    ; body_progress = 0
    }

  let[@inline] start_request t =
    if Option.is_some t.head_deadline then t.head_deadline <- None;
    if t.body_spent <> 0. then t.body_spent <- 0.;
    t.body_progress <- 0

  let[@inline] make
                 t
                 ~current
                 ~reset_body_on_expire
                 ~idle_timeout
                 ~head_timeout
                 ~body_timeout
                 ~close_timeout
                 ~keep_alive_timeout
                 ~interrupt
                 connection
    =
    let upgraded () =
      match Ache.Server_connection.upgrade_state connection with
      | `Websocket | `Other -> true
      | `None -> false
    (* Only a WebSocket ([Ache.Websocket.upgrade]) reaches [`Close]: plain HTTP
       and other protocols skip the close timeout. *)
    and is_websocket () =
      match Ache.Server_connection.upgrade_state connection with
      | `Websocket -> true
      | `None | `Other -> false
    in
    (* The head clock starts when a read starts in the [`Head] phase, right
       after the read that brought the first bytes of a head. *)
    let observe now phase =
      match head_timeout with
      | Some seconds ->
        (match phase with
        | Some (`Head, _) ->
          if Option.is_none t.head_deadline
          then t.head_deadline <- Some (now +. seconds)
        | Some ((`Idle | `Body | `Close), _) | None ->
          if Option.is_some t.head_deadline then t.head_deadline <- None)
      | None -> ()
    in
    let expire () =
      match Ache.Server_connection.read_timeout connection with
      | Some (phase, action)
        when (phase :> [ `None | `Idle | `Head | `Body | `Close ]) = t.armed ->
        (match phase with
        | `Body when reset_body_on_expire ->
          t.body_spent <- 0.;
          t.body_progress <- 0
        | `Idle | `Head | `Body | `Close -> ());
        action ();
        true
      | Some _ | None -> false
    in
    (* The body clock counts only while a read waits for body bytes, and
       restarts after [progress_bytes] and with each request. *)
    let ended n =
      match t.armed with
      | `Body ->
        t.body_spent <- t.body_spent +. (current () -. t.body_start);
        t.body_progress <- t.body_progress + n;
        if t.body_progress >= Ache.Ache_private.Server_timeouts.progress_bytes
        then (
          t.body_spent <- 0.;
          t.body_progress <- 0)
      | `Idle | `Head | `Close | `None -> ()
    in
    (* A fixed deadline from the moment the close frame is queued: the messages
       that the client still sends do not extend it. A read that waits takes it
       at once. *)
    let start_close now =
      match close_timeout, t.close_deadline with
      | Some seconds, None ->
        t.close_deadline <- Some (now +. seconds);
        !interrupt ()
      | Some _, Some _ | None, _ -> ()
    in
    (* The server's close frame is queued from any fiber (a session, a callback)
       while a read may wait: the writer sees it first. *)
    let observe_write () =
      if
        Option.is_some close_timeout
        && Option.is_none t.close_deadline
        && is_websocket ()
      then
        match Ache.Server_connection.read_timeout connection with
        | Some (`Close, _) -> start_close (current ())
        | Some ((`Idle | `Head | `Body), _) | None -> ()
    in
    let deadline now = function
      | `Linger ->
        now
        +. Option.value
             idle_timeout
             ~default:
               Ache.Ache_private.Server_timeouts.linger_without_idle_timeout
      | `Read ->
        let phase = Ache.Server_connection.read_timeout connection in
        observe now phase;
        t.armed <- `None;
        (match phase with
        | Some (`Idle, _) ->
          (match idle_timeout with
          | Some seconds ->
            t.armed <- `Idle;
            (* The hint promises [keep_alive_timeout]: wait 1 s longer, so that
               a client that trusts it does not write into a closing connection.
               Not after an upgrade (WebSocket). *)
            let seconds =
              if Option.is_some keep_alive_timeout && not (upgraded ())
              then seconds +. 1.
              else seconds
            in
            now +. seconds
          | None -> Float.infinity)
        | Some (`Head, _) ->
          (match t.head_deadline with
          | Some deadline ->
            t.armed <- `Head;
            deadline
          | None -> Float.infinity)
        | Some (`Body, _) ->
          (match body_timeout with
          | Some seconds ->
            t.armed <- `Body;
            t.body_start <- now;
            now +. seconds -. t.body_spent
          | None -> Float.infinity)
        | Some (`Close, _) ->
          start_close now;
          (match t.close_deadline with
          | Some deadline ->
            t.armed <- `Close;
            deadline
          | None -> Float.infinity)
        | None -> Float.infinity)
    in
    deadline, ended, expire, observe_write
end
