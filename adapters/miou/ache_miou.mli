(** Miou runtime for ache, on [Miou_unix] sockets.

    The application must ignore [SIGPIPE], for example with
    [Sys.set_signal Sys.sigpipe Sys.Signal_ignore], before it serves
    connections or runs a client. Otherwise a write to a peer that closed the
    connection can kill the process (on Linux the writes of {!module-Server}
    and {!module-Client} use [MSG_NOSIGNAL]; other systems and [ache-miou-tls]
    do not). ache does not change signal handlers.

    Each connection runs in the calling task or in tasks that it creates with
    [Miou.async], in the domain of the caller. Callbacks given to ache (request
    and response handlers, body callbacks) run in these tasks: they must not
    leave a child task behind that they do not await, or Miou raises
    [Still_has_children]. A WebSocket session ({!Websocket.upgrade}) runs in
    its own task, which the connection task starts and awaits. *)

module type IO = Ache_miou_intf.IO
(** A socket type that the IO loop can drive. The loop runs one read and one
    write at a time on a socket, in different tasks.

    - [read socket buffer ~off ~len] reads into [buffer] in the region
      [\[off, off + len)] and returns the number of bytes read, at least 1.
      [len] is always positive. At end of input, and when the peer is gone (a
      reset, a socket that is not connected), it raises [End_of_file]. Any
      other exception ends the connection through the error path
      ([error_handler] with [`Exn]). The loop can cancel the task of a
      pending read.
    - [writev socket iovecs] writes the start of [iovecs] and returns
      [`Ok n], where [n] is the number of bytes written. When the peer is gone
      it returns [`Closed] and does not raise. Any other exception ends the
      connection through the error path.
    - [shutdown socket command] is called at most once for each direction.
      It must not raise. *)

(** The time source of the server timeouts. *)
module Clock : sig
  type t = Ache_miou_intf.Clock.t =
    { now : unit -> float  (** seconds from any fixed start *)
    ; sleep : float -> unit
      (** [sleep seconds] returns when [now] has moved by at least
              [seconds]. The calling task may be cancelled while it waits. *)
    }

  val monotonic : t
  (** [CLOCK_MONOTONIC] and [Miou_unix.sleep]: it does not step when the
      wall clock is set. On Linux, timeouts with this clock wait on a timerfd
      in place of [sleep]. It is the default of [create_connection_handler]
      and of [Server.run], and the clock of the clients. *)
end

module type Server = Ache_miou_intf.Server
module type Client = Ache_miou_intf.Client

module Make (Io : IO) : sig
  module Server : Server with type socket = Io.socket
  module Client : Client with type socket = Io.socket
end

(** [Make_with_idle_check (Io) (Idle)] is [Make (Io)], except that
    [Client.request] on a connection where no request waits for a response
    first calls [Idle.input_waiting socket]. When it returns [true], the
    connection closes and the request gets [`Connection_closed] (undici
    GHSA-35p6-xmwp-9g52). [input_waiting] must not block. It returns [true]
    when bytes other than CR and LF, or the end of input, wait to be read;
    bytes it takes from the socket must stay for the next [Io.read].
    {!module-Client} looks at the socket this way; [ache-miou-tls] looks at the
    TLS records that wait. *)
module Make_with_idle_check
    (Io : IO)
    (_ : sig
       val input_waiting : Io.socket -> bool
     end) : sig
  module Server : Server with type socket = Io.socket
  module Client : Client with type socket = Io.socket
end

module Server : sig
  include Server with type socket = Miou_unix.file_descr

  val run :
     ?config:Ache.Config.t
    -> ?clock:Clock.t
    -> ?idle_timeout:float option
    -> ?head_timeout:float option
    -> ?body_timeout:float option
    -> ?write_timeout:float option
    -> ?close_timeout:float option
    -> ?date:bool
    -> ?domains:int
    -> ?minor_heap_words:int
    -> ?backlog:int
    -> ?tcp_nodelay:bool
    -> ?stop:unit Miou.Computation.t
    -> ?grace:float
    -> ?on_listen:(Unix.sockaddr -> unit)
    -> on_error:(exn -> unit)
    -> request_handler:(Unix.sockaddr -> Ache.Request_descriptor.t -> unit)
    -> error_handler:(Unix.sockaddr -> Ache.Server_connection.error_handler)
    -> Unix.sockaddr
    -> unit
  (** [run ~on_error ~request_handler ~error_handler addr] serves HTTP/1.1 on
      [addr] with one accept loop in each of [domains] Miou domains: the
      domain of the caller and [domains - 1] other domains of [Miou_unix.run].
      Each domain opens its own listening socket on [addr] with
      [SO_REUSEADDR] and [SO_REUSEPORT]. On Linux, the kernel spreads new
      connections between these sockets. On macOS and FreeBSD,
      [SO_REUSEPORT] does not spread TCP connections: one socket gets them,
      so [run] works but only one domain accepts. Domains share no socket and
      no state of ache. The calling domain listens first; the other domains
      then listen on the port it got, so with port 0 every domain listens on
      the one port that the system picked. [on_listen] (by default [ignore])
      is called once with that address, after every domain listens and
      before any domain accepts: connections made from then on are accepted
      once it returns. If a domain fails to listen, [run] raises without
      calling [on_listen]. If [on_listen] raises, no domain accepts and [run]
      raises its exception.

      Call it inside [Miou_unix.run]. Each accepted socket is served in its
      own task, in the domain that accepted it, by the handler from
      {!create_connection_handler}, which takes [config], [clock], the five
      timeouts (on by default), [date], [stop], [grace], [request_handler]
      and [error_handler].
      [request_handler] and [error_handler] run in several domains at the
      same time. When the handler of a connection raises (see
      {!create_connection_handler}), [on_error] is called with the exception
      at once, in the task of the connection, and the socket is closed.

      In OCaml 5, each minor collection stops every domain, so the cost of
      a small minor heap grows with the domain count. Without
      [minor_heap_words], [run] with 8 or more [domains] grows the minor
      heap of each domain that it serves on, the calling domain too, to 2M
      words (16 MiB on 64-bit), or to the calling domain's size when that
      is larger, before it accepts. It never shrinks a minor heap. With
      fewer than 8 domains, [run] does not change the GC settings. In ache's keep-alive benchmark at 64
      domains, 2M words cost 66% fewer user instructions and 35% fewer
      user cycles per request than the runtime's 256k words, for about
      13 MiB more resident memory per domain. When [minor_heap_words] is
      given, each domain that [run] serves on, the calling domain too, sets
      its minor heap to that many words before it accepts, smaller or
      larger, at any domain count. Domains keep these sizes after [run]
      returns. 1M words take 8 MiB per domain on 64-bit.
      [minor_heap_words] is at most [2^28] (268435456) words, OCaml 4.14's
      [Minor_heap_max]. A size within that bound can still fail: the
      runtime reserves [minor_heap_words * 8] bytes of address space for
      each of its max domains (128 by default) and aborts the process if it
      cannot.
      [Gc.set] and [OCAMLRUNPARAM=s=4M] are not the same: [Gc.set] changes
      the minor heap of the calling domain only, and [OCAMLRUNPARAM] sets it
      in every domain of the process.
      Each domain keeps the read and write buffers of ended connections for
      its next connections: at most 6 sizes of up to 64 KiB, and at most 512
      buffers and 32 MiB per size. Miou 0.10.2 allocates
      [2 * RLIMIT_NOFILE] bytes for each domain when it starts: lower
      [ulimit -n] (for example to 65536) where it is very large.

      When [accept] fails with an error that can go away, for example
      [EMFILE], [ENFILE], [ENOBUFS] or [ENOMEM], [on_error] is called with the [Unix.Unix_error], in the accept loop of
      that domain, and the loop waits 0.1 s and accepts again. For accept
      errors about one connection ([ECONNABORTED], [EPERM], and network
      errors), [on_error] is called the same way, and the loop accepts again
      at once.

      When [tcp_nodelay] is [true], [run] sets [TCP_NODELAY] on each
      accepted socket before it is served, so that small writes are sent at
      once and are not held back by Nagle's algorithm.

      [domains] defaults to all domains: [Miou_unix.run ~domains:n] gives
      [n + 1]. [backlog] defaults to 128, [tcp_nodelay] to [false].

      Graceful stop: when [stop] is resolved (returned or cancelled, from any
      domain), each domain stops accepting and closes its listening socket.
      A connection that the kernel queued but that was not accepted yet is
      reset when the socket closes; one accepted at the same time as [stop]
      is closed without a response. Each connection is drained as
      {!create_connection_handler} describes for [stop] and [grace]: idle
      connections close at once, requests in progress finish with
      [Connection: close], and [grace] seconds after [stop] what is left is
      cancelled. [run] returns when every connection of every domain has
      ended.

      Without [stop], [run] does not return. Cancelling its task stops all
      domains at once, with their connections. If [on_error] raises, a
      listen fails, or an accept fails because the listening socket is not
      usable ([EBADF], [EINVAL], [ENOTSOCK] or [EFAULT]) in one
      domain, [run] cancels all domains and raises the exception.

      Raises [Invalid_argument]
        if [domains] is less than 1 or more than the domains available, if
        [minor_heap_words] is less than 1 or more than [2^28], if [addr] is
        a Unix domain socket address, or for the reasons that
        {!create_connection_handler} gives. *)

  val run_handler :
     ?domains:int
    -> ?minor_heap_words:int
    -> ?backlog:int
    -> ?tcp_nodelay:bool
    -> ?stop:unit Miou.Computation.t
    -> ?on_listen:(Unix.sockaddr -> unit)
    -> on_error:(exn -> unit)
    -> handler:(Miou_unix.file_descr -> Unix.sockaddr -> unit)
    -> Unix.sockaddr
    -> unit
  (** [run_handler ~on_error ~handler addr] is {!run} with [handler] for each
      accepted socket, in the domain that accepted it: the same accept loops,
      minor heap sizes and errors. It closes the socket when [handler] returns; [handler] must not.
      [handler] runs in several domains at the same time. To serve TLS with
      ache-miou-tls:
      {[
        Ache_miou.Server.run_handler
          ?stop
          ~on_error
          ~handler:
            (Ache_miou_tls.Server.create_connection_handler_with_fd
               ?stop
               ~tls
               ~request_handler
               ~error_handler)
          addr
      ]}

      [stop] ends the accept loops, and [run_handler] returns once every
      [handler] has: give [handler] the same [stop], so that its connections
      end too. *)
end

module Client : Client with type socket = Miou_unix.file_descr

(** WebSocket sessions in direct style.

    {[
      let rec echo ws =
        match Ache_miou.Websocket.receive ws with
        | None -> ()
        | Some (Text message) ->
          Ache_miou.Websocket.send_text ws message;
          echo ws
        | Some (Binary message) ->
          Ache_miou.Websocket.send_binary ws message;
          echo ws

      let request_handler _client_address reqd =
        match Ache_miou.Websocket.upgrade reqd echo with
        | Ok () -> ()
        | Error _ -> (* respond: 426 for `Unsupported_version, else 400 *) ...
    ]}

    The module does not depend on the socket type: it works with the servers
    of {!module-Server}, of {!Make} and of [ache-miou-tls]. *)
module Websocket : sig
  type t

  exception Closed
  (** The connection closed before a message given to {!send_text} or
      {!send_binary} was written, or before a pong answered {!ping}. *)

  val upgrade :
     ?max_message_size:int
    -> ?headers:Ache.Headers.t
    -> Ache.Request_descriptor.t
    -> (t -> unit)
    -> (unit, Ache.Websocket.handshake_error) result
  (** [upgrade ?max_message_size ?headers reqd session] is
      {!Ache.Websocket.upgrade}: it responds with [101], with [headers]
      added, when the request is a valid opening handshake,
      and then runs [session] in its own task. When it returns [Error _], it
      responded nothing: respond, for example with [426] and
      [Sec-WebSocket-Version: 13] for [`Unsupported_version], [400]
      otherwise.

      The session task is a child of the connection task, in the same domain,
      started with [Miou.async]. The server handler of the connection returns
      when the session returns, also after the socket closed: the connection
      does not cancel the session. Once the connection has ended, {!receive}
      returns [None] and the other functions raise {!Closed} or return, so a
      session that uses them ends. The session is cancelled only when the
      connection task is cancelled.

      When [session] returns or raises {!Closed}, the connection closes with
      code [1000], unless it has already ended. Another exception sends a
      close frame with code [1011], and the server handler raises it when the
      connection has ended (see {!val-close}) and it returns: with {!module-Server.run}, it goes to
      [on_error].

      [upgrade] finds its connection through an effect handler around the
      request handler, so call it from the request handler itself, not from
      a task that the handler starts.

      Call the functions of this module from the session task or from tasks
      that it starts with [Miou.async]: the connection has no lock, so they
      must run in the domain of the connection.

      Messages that arrive before {!receive} is called are queued. When 8
      messages are queued, the connection stops reading from the client
      ({!Ache.Websocket.pause_reading}) until {!receive} takes one. Frames
      that a read already holds are still queued, so the queue can pass 8 by
      what one read buffer holds.

      Raises [Invalid_argument]
        for the reasons that {!Ache.Websocket.upgrade} gives, or when
        [upgrade] is not called from the request handler of a server of this
        library, while the handler runs. *)

  val send_text : t -> string -> unit
  (** [send_text t message] sends [message] as one text frame and returns
      when the frame is written. [message] must be valid UTF-8; it is not
      checked.

      @raise Closed
        when the connection closed before, also when it closed before
        [send_text] was called: a loop of [send_text] ends when the client
        is gone. *)

  val send_binary : t -> string -> unit
  (** [send_binary t message] is {!send_text} for one binary frame. *)

  val receive : t -> Ache.Websocket.message option
  (** [receive t] waits for the next whole message. It returns [None] after
      the connection closed, whether the client sent a close frame, the
      connection ended, or the server closed it. {!client_close} then tells
      which.

      The task that waits in [receive] can be cancelled, for example with
      [Miou.cancel] or by losing a [Miou.await_first]. A cancelled [receive]
      loses no message: the next [receive] gets it. A [receive] that returned
      has taken its message: when [Miou.await_first] drops the result of a
      task that finished at the same time as the winner, that message is
      lost. *)

  val ping : t -> string -> unit
  (** [ping t payload] sends a ping and waits for the next pong from the
      client (any pong: RFC 6455 §5.5.3 lets a client answer only the latest
      ping, or send pongs unasked). To find a client that is gone, race
      [ping] with a task that sleeps, with [Miou.await_first], and {!close}
      when the sleep wins. The connection waits at most [close_timeout] (10 s
      by default) for the client's close frame, then closes without it. The
      task that waits in [ping] can be cancelled.

      The pong comes after the messages the client sent before it. While 8
      messages wait for {!receive}, reading is paused, so the pong is not
      seen until {!receive} takes messages: keep receiving while you wait
      for a pong.

      @raise Closed when the connection closes first, or closed before.
      Raises [Invalid_argument]
        at once if [payload] is longer than 125 bytes. *)

  val client_close : t -> Ache.Websocket.close option
  (** [client_close t] is the client's close frame (code and reason), once
      the connection has ended: see the [on_close] of
      {!Ache.Websocket.handler}. It is set when the connection ends, also
      while {!receive} still returns queued messages. [None] before that, or
      when the connection ended without a valid close frame from the client:
      an end of input, a reset, a protocol error, or the server's own close
      that the client did not answer. *)

  val close : ?reason:string -> t -> code:int -> unit
  (** [close ?reason t ~code] sends a close frame with [code] and [reason] (see
      {!Ache.Websocket.val-close}). It returns when the connection has ended: the
      client answered with its close frame (then in {!client_close}), closed
      the connection, or the connection failed. Messages that arrive
      meanwhile are dropped and do not extend the wait. When the client does
      neither for [close_timeout] (10 s by default, see
      {!module-Server.create_connection_handler}), the connection closes without its
      answer: {!client_close} is [None].

      A session whose client sends nothing for [idle_timeout] is closed with
      code 1001: {!receive} returns [None].

      Cancelling the task that waits in [close] stops only the wait: the
      connection still closes, at the client's answer or the close timeout.

      Raises [Invalid_argument]
        at once if [code] is not one an endpoint may send, or [reason] is not
        valid UTF-8 or longer than 123 bytes. *)
end

(**/**)

val run_until :
   ?stop:unit Miou.Computation.t
  -> Clock.t
  -> float
  -> (unit -> 'a)
  -> [ `Ok of 'a | `Stopped | `Timeout ]
(** For [ache-miou-tls] only. *)

(**/**)
