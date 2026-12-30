open Ache_test_scenarios

let sleep = Miou_unix.sleep
let in_handler f = f ()

let both f g =
  let first = Miou.async f in
  let second = Miou.async g in
  List.iter
    (function Ok () -> () | Error exn -> raise exn)
    (Miou.await_all [ first; second ])

let run f =
  Miou_unix.run ~domains:0 (fun () ->
    let timer () =
      sleep 10.;
      Alcotest.fail "test timed out"
    in
    match Miou.await_first [ Miou.async f; Miou.async timer ] with
    | Ok () -> ()
    | Error exn -> raise exn)

module Counted_io = struct
  type socket =
    { fd : Miou_unix.file_descr
    ; fault : fault
    ; closed : string -> unit
    ; wait : float -> unit
    ; mutable reads : int
    ; mutable slow : slow_write list
    }

  let read t buffer ~off ~len =
    match t.fault with
    | Read_fails -> failwith "read failed"
    | Endless_input input when t.reads > 0 ->
      t.reads <- t.reads + 1;
      check_endless t.reads;
      let len = Int.min len (String.length input) in
      Ache.Bigstring.blit_from_string input ~src_off:0 buffer ~dst_off:off ~len;
      len
    | No_fault | Write_fails | Endless_input _ | Slow_writes _ ->
      t.reads <- t.reads + 1;
      (match Miou_unix.read_bigstring t.fd buffer ~off ~len with
      | 0 -> raise End_of_file
      | n -> n
      | exception Unix.Unix_error ((ECONNRESET | ENOTCONN), _, _) ->
        raise End_of_file)

  let writev t iovecs =
    match t.fault with
    | Write_fails -> failwith "write failed"
    | No_fault | Read_fails | Endless_input _ | Slow_writes _ ->
      let write iovecs =
        match
          List.iter
            (fun { Ache.Iovec.buffer; off; len } ->
               Miou_unix.write_bigstring t.fd buffer ~off ~len)
            iovecs
        with
        | () -> `Ok (Ache.Iovec.lengthv iovecs)
        | exception Unix.Unix_error ((EPIPE | ECONNRESET | ENOTCONN), _, _) ->
          `Closed
      in
      (match t.slow with
      | [] -> write iovecs
      | { wait; most } :: slow ->
        t.slow <- slow;
        if wait > 0. then t.wait wait;
        write (Ache_test_helpers.take_iovecs most iovecs))

  let shutdown t command =
    List.iter
      t.closed
      (match command with
      | Unix.SHUTDOWN_RECEIVE -> [ "receive" ]
      | SHUTDOWN_SEND -> [ "send" ]
      | SHUTDOWN_ALL -> [ "receive"; "send" ]);
    try Unix.shutdown (Miou_unix.to_file_descr t.fd) command with
    | Unix.Unix_error _ -> ()
end

module Counted = Ache_miou.Make (Counted_io)

let closed_once = [ "receive"; "send" ]

let manual_clock () =
  let now = ref 0.
  and sleepers = ref [] in
  let sleep seconds =
    if seconds <= 0.
    then Miou.yield ()
    else
      let wake = Miou.Computation.create () in
      sleepers := (!now +. seconds, wake) :: !sleepers;
      Miou.Computation.await_exn wake
  in
  let advance seconds =
    now := !now +. seconds;
    let due, later = List.partition (fun (at, _) -> at <= !now) !sleepers in
    sleepers := later;
    List.iter
      (fun (_, wake) -> ignore (Miou.Computation.try_return wake () : bool))
      due
  in
  { Ache_miou.Clock.now = (fun () -> !now); sleep }, advance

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
    and stopped = Miou.Computation.create () in
    let clock = match clock with System -> None | Manual -> Some manual in
    let stop, grace =
      match stop with
      | Never -> None, None
      | Grace seconds -> Some stopped, Some seconds
    in
    let serve
          (type s)
          (module S : Ache_miou.Server with type socket = s)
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
      Fun.protect
        ~finally:(fun () -> Miou_unix.close fd)
        (fun () ->
           match io with
           | System_io -> serve (module Ache_miou.Server) fd addr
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
      connection.returned <- true
    in
    let listening = Miou_unix.of_file_descr listening in
    let server =
      Miou.async (fun () ->
        let orphans = Miou.orphans () in
        while true do
          let fd, addr = Miou_unix.accept listening in
          let unread () = readable (Miou_unix.to_file_descr fd) in
          let connection = { unread; returned = false } in
          accepted connection;
          ignore
            (Miou.async ~orphans (fun () -> handle connection fd addr)
             : unit Miou.t)
        done)
    in
    Fun.protect
      ~finally:(fun () ->
        Miou.cancel server;
        Miou_unix.close listening)
      (fun () ->
         f
           { advance
           ; stop =
               (fun () ->
                 ignore (Miou.Computation.try_return stopped () : bool))
           }))

let with_server_run ~tcp_nodelay ~on_error (handlers : handlers) f =
  run (fun () ->
    let listening = Miou.Computation.create ()
    and stop = Miou.Computation.create () in
    let resolve c v = ignore (Miou.Computation.try_return c v : bool) in
    let server =
      Miou.async (fun () ->
        Ache_miou.Server.run
          ~date:false
          ~domains:1
          ?tcp_nodelay
          ~stop
          ~on_listen:(resolve listening)
          ~on_error
          ~request_handler:handlers.request
          ~error_handler:(fun _ -> handlers.error)
          (Unix.ADDR_INET (Unix.inet_addr_loopback, 0)))
    in
    match f (Miou.Computation.await_exn listening) with
    | () ->
      resolve stop ();
      Miou.await_exn server
    | exception exn ->
      Miou.cancel server;
      raise exn)

let client io ~closed fd =
  let fd = Miou_unix.of_file_descr fd in
  let make
        (type s)
        (module C : Ache_miou.Client with type socket = s)
        (socket : s)
    =
    let client = C.create_connection socket in
    { request = (fun request -> C.request client request)
    ; upgrade = C.upgrade client
    ; shutdown =
        (fun () ->
          C.shutdown client;
          Miou_unix.close fd)
    ; is_closed = (fun () -> C.is_closed client)
    }
  in
  match io with
  | System_io -> make (module Ache_miou.Client) fd
  | Counted_io fault ->
    make
      (module Counted.Client)
      { fd; fault; closed; wait = sleep; reads = 0; slow = [] }

module Ws = struct
  include Ache_miou.Websocket

  let upgrade reqd session = upgrade reqd session
end
