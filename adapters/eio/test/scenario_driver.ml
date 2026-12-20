open Ache_test_scenarios

let env : Eio_unix.Stdenv.base option ref = ref None
let switch : Eio.Switch.t option ref = ref None
let sleep seconds = Eio.Time.sleep (Eio.Stdenv.clock (Option.get !env)) seconds
let in_handler f = f ()

let run f =
  Eio_main.run (fun e ->
    env := Some e;
    Eio.Time.with_timeout_exn (Eio.Stdenv.clock e) 10. (fun () ->
      Eio.Switch.run (fun sw ->
        switch := Some sw;
        f ())))

module Counted_flow = struct
  type t =
    { inner : Eio.Flow.two_way_ty Eio.Resource.t
    ; fault : fault
    ; closed : string -> unit
    ; wait : float -> unit
    ; mutable reads : int
    ; mutable slow : slow_write list
    }

  let read_methods = []

  let single_read t buf =
    match t.fault with
    | Read_fails -> failwith "read failed"
    | Endless_input { input; yields } when t.reads > 0 ->
      (* As a socket read of eio_linux and eio_posix does. *)
      Eio.Fiber.yield ();
      t.reads <- t.reads + 1;
      if (not yields) && t.reads > endless_reads then raise End_of_file;
      let len = Int.min (Cstruct.length buf) (String.length input) in
      Cstruct.blit_from_string input 0 buf 0 len;
      len
    | No_fault | Write_fails | Endless_input _ | Slow_writes _ ->
      t.reads <- t.reads + 1;
      Eio.Flow.single_read t.inner buf

  let single_write t bufs =
    match t.fault with
    | Write_fails -> failwith "write failed"
    | No_fault | Read_fails | Endless_input _ | Slow_writes _ ->
      (match t.slow with
      | [] -> Eio.Flow.single_write t.inner bufs
      | { wait; most } :: slow ->
        t.slow <- slow;
        if wait > 0. then t.wait wait;
        let buf = Cstruct.concat bufs in
        let buf = Cstruct.sub buf 0 (Int.min most (Cstruct.length buf)) in
        Eio.Flow.write t.inner [ buf ];
        Cstruct.length buf)

  let copy t ~src = Eio.Flow.Pi.simple_copy ~single_write t ~src

  let shutdown t command =
    List.iter
      t.closed
      (match command with
      | `Receive -> [ "receive" ]
      | `Send -> [ "send" ]
      | `All -> [ "receive"; "send" ]);
    Eio.Flow.shutdown t.inner command
end

let closed_once = [ "receive"; "send" ]

let with_io io ~closed ~wait socket =
  let inner = (socket :> Eio.Flow.two_way_ty Eio.Resource.t) in
  match io with
  | System_io -> inner
  | Counted_io fault ->
    Eio.Resource.T
      ( { Counted_flow.inner
        ; fault
        ; closed
        ; wait
        ; reads = 0
        ; slow = (match fault with Slow_writes slow -> slow | _ -> [])
        }
      , Eio.Flow.Pi.two_way (module Counted_flow) )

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
    let sw = Option.get !switch in
    let mock = Eio_mock.Clock.make () in
    let clock =
      match clock with
      | System -> None
      | Manual -> Some (mock :> float Eio.Time.clock_ty Eio.Resource.t)
    and stopped, resolve_stop = Eio.Promise.create () in
    let stop, grace =
      match stop with
      | Never -> None, None
      | Grace seconds -> Some stopped, Some seconds
    in
    let listening =
      Eio_unix.Net.import_socket_listening ~sw ~close_unix:true listening
    in
    Eio.Fiber.fork_daemon ~sw (fun () ->
      Eio.Net.run_server listening ~on_error:raise (fun socket addr ->
        let unread () =
          Eio_unix.Fd.use_exn "unread" (Eio_unix.Net.fd socket) readable
        in
        let connection = { unread; returned = false } in
        accepted connection;
        Ache_eio.Server.create_connection_handler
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
          ~request_handler:(fun addr ->
            handlers.request (Eio_unix.Net.sockaddr_to_unix addr))
          ~error_handler:(fun _ -> handlers.error)
          (with_io io ~closed ~wait:(Eio.Time.sleep mock) socket)
          addr;
        connection.returned <- true));
    f
      { advance =
          (fun seconds ->
            Eio_mock.Clock.set_time mock (Eio.Time.now mock +. seconds))
      ; stop = Eio.Promise.resolve resolve_stop
      })

let with_server_run ~tcp_nodelay ~on_error (handlers : handlers) f =
  run (fun () ->
    let env = Option.get !env in
    let listening, listen = Eio.Promise.create ()
    and stop, resolve_stop = Eio.Promise.create () in
    Eio.Fiber.both
      (fun () ->
         Ache_eio.Server.run
           ~date:false
           ~domains:1
           ?tcp_nodelay
           ~stop
           ~on_listen:(Eio.Promise.resolve listen)
           ~on_error
           ~net:(Eio.Stdenv.net env)
           ~domain_mgr:(Eio.Stdenv.domain_mgr env)
           ~request_handler:(fun addr ->
             handlers.request (Eio_unix.Net.sockaddr_to_unix addr))
           ~error_handler:(fun _ -> handlers.error)
           (`Tcp (Eio.Net.Ipaddr.V4.loopback, 0)))
      (fun () ->
         f
           (Eio_unix.Net.sockaddr_to_unix
              (Eio.Promise.await listening :> Eio.Net.Sockaddr.stream));
         Eio.Promise.resolve resolve_stop ()))

let client io ~closed fd =
  let sw = Option.get !switch in
  let client =
    Ache_eio.Client.create_connection
      ~sw
      (with_io
         io
         ~closed
         ~wait:ignore
         (Eio_unix.Net.import_socket_stream ~sw ~close_unix:true fd))
  in
  { request = (fun request -> Ache_eio.Client.request client request)
  ; upgrade = Ache_eio.Client.upgrade client
  ; shutdown = (fun () -> Eio.Promise.await (Ache_eio.Client.shutdown client))
  ; is_closed = (fun () -> Ache_eio.Client.is_closed client)
  }

module Ws = struct
  include Ache_eio.Websocket

  let upgrade reqd session = upgrade reqd session
end
