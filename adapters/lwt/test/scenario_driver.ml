open Ache_test_scenarios

type _ Effect.t += Await : 'a Lwt.t -> 'a Effect.t

let await p = Effect.perform (Await p)

let direct f =
  let p, u = Lwt.wait () in
  Effect.Deep.match_with
    f
    ()
    { retc = Lwt.wakeup_later u
    ; exnc = Lwt.wakeup_later_exn u
    ; effc =
        (fun (type a) (e : a Effect.t) ->
          match e with
          | Await p ->
            Some
              (fun (k : (a, _) Effect.Deep.continuation) ->
                match Lwt.state p with
                | Return v -> Effect.Deep.continue k v
                | Fail exn -> Effect.Deep.discontinue k exn
                | Sleep ->
                  Lwt.on_any
                    p
                    (Effect.Deep.continue k)
                    (Effect.Deep.discontinue k))
          | _ -> None)
    };
  p

let sleep seconds = await (Lwt_unix.sleep seconds)
let in_handler f = Lwt.async (fun () -> direct f)
let run f = Lwt_main.run (Lwt_unix.with_timeout 10. (fun () -> direct f))

module Counted_io = struct
  type socket =
    { fd : Lwt_unix.file_descr
    ; fault : fault
    ; closed : string -> unit
    ; wait : float -> unit Lwt.t
    ; mutable reads : int
    ; mutable slow : slow_write list
    }

  type addr = Unix.sockaddr

  let read t buffer ~off ~len =
    match t.fault with
    | Read_fails -> Lwt.fail (Failure "read failed")
    | Endless_input { input; yields } when t.reads > 0 ->
      t.reads <- t.reads + 1;
      if (not yields) && t.reads > endless_reads
      then Lwt.fail End_of_file
      else
        let len = Int.min len (String.length input) in
        Ache.Bigstring.blit_from_string
          input
          ~src_off:0
          buffer
          ~dst_off:off
          ~len;
        Lwt.return len
    | No_fault | Write_fails | Endless_input _ | Slow_writes _ ->
      t.reads <- t.reads + 1;
      Lwt.bind (Lwt_bytes.read t.fd buffer off len) (function
        | 0 -> Lwt.fail End_of_file
        | n -> Lwt.return n)

  let writev t iovecs =
    match t.fault with
    | Write_fails -> Lwt.fail (Failure "write failed")
    | No_fault | Read_fails | Endless_input _ | Slow_writes _ ->
      let write iovecs =
        let vectors = Lwt_unix.IO_vectors.create () in
        List.iter
          (fun { Ache.Iovec.buffer; off; len } ->
             Lwt_unix.IO_vectors.append_bigarray vectors buffer off len)
          iovecs;
        Lwt.map (fun n -> `Ok n) (Lwt_unix.writev t.fd vectors)
      in
      (match t.slow with
      | [] -> write iovecs
      | { wait; most } :: slow ->
        t.slow <- slow;
        let write () = write (Ache_test_helpers.take_iovecs most iovecs) in
        if wait > 0. then Lwt.bind (t.wait wait) write else write ())

  let shutdown command t =
    try Lwt_unix.shutdown t.fd command with Unix.Unix_error _ -> ()

  let shutdown_send = shutdown Unix.SHUTDOWN_SEND
  let shutdown_receive = shutdown Unix.SHUTDOWN_RECEIVE

  let close t =
    t.closed "close";
    Lwt_unix.close t.fd
end

module Counted = Ache_lwt.Make (Counted_io)

let closed_once = [ "close" ]

let manual_clock () =
  let now = ref 0.
  and sleepers = ref [] in
  let sleep seconds =
    let p, u = Lwt.wait () in
    sleepers := (!now +. seconds, u) :: !sleepers;
    p
  in
  let advance seconds =
    now := !now +. seconds;
    let due, later = List.partition (fun (at, _) -> at <= !now) !sleepers in
    sleepers := later;
    List.iter (fun (_, u) -> Lwt.wakeup u ()) due
  in
  { Ache_lwt.Clock.now = (fun () -> !now); sleep }, advance

let with_server
      { timeouts; config; date; io }
      clock
      stop
      (handlers : handlers)
      ~accepted
      ~closed
      ~listening
      f
  =
  run (fun () ->
    let manual, advance = manual_clock ()
    and stopped, resolve_stop = Lwt.wait () in
    let clock = match clock with System -> None | Manual -> Some manual in
    let stop, grace =
      match stop with
      | Never -> None, None
      | Grace seconds -> Some stopped, Some seconds
    in
    let serve
          (type s)
          (module S : Ache_lwt.Server
            with type socket = s
             and type addr = Unix.sockaddr)
          (socket : s)
          addr
      =
      S.create_connection_handler
        ~config
        ~date
        ?clock
        ~idle_timeout:timeouts.idle
        ~head_timeout:timeouts.head
        ~body_timeout:timeouts.body
        ~write_timeout:timeouts.write
        ~close_timeout:timeouts.close
        ?stop
        ?grace
        ~request_handler:handlers.request
        ~error_handler:(fun _ -> handlers.error)
        socket
        addr
    in
    let handle connection fd addr =
      await
        (match io with
        | System_io -> serve (module Ache_lwt.Server) fd addr
        | Counted_io fault ->
          serve
            (module Counted.Server)
            { fd
            ; fault
            ; closed
            ; wait = manual.sleep
            ; reads = 0
            ; slow = (match fault with Slow_writes slow -> slow | _ -> [])
            }
            addr);
      Alcotest.(check bool)
        "server socket closed"
        true
        (Lwt_unix.state fd = Closed);
      connection.returned <- true
    in
    let listening = Lwt_unix.of_unix_file_descr listening in
    let connections = ref [] in
    let acceptor =
      direct (fun () ->
        while true do
          let fd, addr = await (Lwt_unix.accept listening) in
          let unread () =
            Lwt_unix.state fd = Opened && readable (Lwt_unix.unix_file_descr fd)
          in
          let connection = { unread; returned = false } in
          accepted connection;
          connections :=
            direct (fun () -> handle connection fd addr) :: !connections
        done)
    in
    f { advance; stop = Lwt.wakeup_later resolve_stop };
    Lwt.cancel acceptor;
    await (Lwt_unix.close listening);
    await (Lwt.join !connections))

let with_server_run ~tcp_nodelay ~on_error (handlers : handlers) f =
  run (fun () ->
    let listening, listen = Lwt.wait ()
    and stop, resolve_stop = Lwt.wait () in
    let server =
      Ache_lwt.Server.run
        ~date:false
        ?tcp_nodelay
        ~stop
        ~on_listen:(Lwt.wakeup_later listen)
        ~on_error
        ~request_handler:handlers.request
        ~error_handler:(fun _ -> handlers.error)
        (Unix.ADDR_INET (Unix.inet_addr_loopback, 0))
    in
    f (await listening);
    Lwt.wakeup_later resolve_stop ();
    await server)

let client io ~closed fd =
  let fd = Lwt_unix.of_unix_file_descr fd in
  let make
        (type s)
        (module C : Ache_lwt.Client with type socket = s)
        (socket : s)
    =
    let client = await (C.create_connection socket) in
    { request = (fun request -> C.request client request)
    ; upgrade = C.upgrade client
    ; shutdown = (fun () -> await (C.shutdown client))
    ; is_closed = (fun () -> C.is_closed client)
    }
  in
  match io with
  | System_io -> make (module Ache_lwt.Client) fd
  | Counted_io fault ->
    make
      (module Counted.Client)
      { fd; fault; closed; wait = Lwt_unix.sleep; reads = 0; slow = [] }

module Ws = struct
  module W = Ache_lwt.Websocket

  type t = W.t

  exception Closed = W.Closed

  let upgrade reqd session =
    W.upgrade reqd (fun ws -> direct (fun () -> session ws))

  let receive ws = await (W.receive ws)
  let send_text ws s = await (W.send_text ws s)
  let send_binary ws s = await (W.send_binary ws s)
  let ping ws s = await (W.ping ws s)
  let client_close = W.client_close
  let close ?reason ws ~code = await (W.close ?reason ws ~code)
end
