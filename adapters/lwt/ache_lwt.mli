(*----------------------------------------------------------------------------
  Copyright (c) 2018 Inhabited Type LLC. Copyright (c) 2018 Anton Bachin
  Copyright (c) 2019-2020 António Nuno Monteiro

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

module type IO = Ache_lwt_intf.IO
(** A socket type that the IO loop can drive. The loop runs one read and one
    write at a time on a socket.

    - [read socket buffer ~off ~len] reads into [buffer] in the region
      [\[off, off + len)] and returns the number of bytes read, at least 1.
      [len] is always positive. At end of input, and when the peer is gone (a
      reset, a socket that is not connected), it fails with [End_of_file].
      Any other failure ends the connection through the error path
      ([error_handler] with [`Exn]).
    - [writev socket iovecs] writes the start of [iovecs] and returns
      [`Ok n], where [n] is the number of bytes written. [n] can be smaller
      than the total: the loop gives the remaining bytes again in the next
      call. When the peer is gone ([EPIPE], [ECONNRESET], [ENOTCONN], or the
      socket was closed) it returns [`Closed] and does not fail; pending
      [Body.Writer.flush] callbacks then get [`Closed]. Any other failure ends
      the connection through the error path.
    - [shutdown_receive socket] is called once, when the connection stops
      reading. An exception from it is ignored.
    - [close socket] is called once per socket, when both directions are
      done, also when [Client.shutdown] closes it first. A failure of the
      returned promise is ignored. *)

module type Server = Ache_lwt_intf.Server

module type Client = Ache_lwt_intf.Client
(** [Client.upgrade t impl] shuts down the HTTP state of [t] and hands reading
    and writing on its socket to [impl]. *)

(** Timeouts that share one Lwt timer for each length.

    With Lwt's [select] and [poll] engines, a cancelled [Lwt_unix.sleep] stays
    in memory until no other sleep in the engine ends before it. A server that
    starts a sleep for each connection and cancels it when the connection ends
    keeps about (connections per second × timeout) cancelled sleeps. [Timeout]
    puts all timeouts of one length in one queue, in deadline order, with one
    sleep for the front of the queue that is never cancelled. [set] and [stop]
    do not start or cancel a sleep.

    The servers of [ache-lwt] and [ache-lwt-tls] use [Timeout] for
    [idle_timeout], [head_timeout], [body_timeout] and the TLS handshake. Use
    it only from the thread that runs Lwt. *)
module Timeout : sig
  type t

  val create : float -> t
  (** [create seconds] is a timeout of [seconds] that is not set. Timeouts with
      equal [seconds] share one queue, which stays allocated for the life of
      the program.

      @raise Invalid_argument if [seconds] is not positive. *)

  val set : t -> unit
  (** [set t] sets the deadline of [t] to now + [seconds], also when [t] is
      already set. *)

  val stop : t -> unit
  (** [stop t] removes the deadline of [t]. It does nothing when [t] is not
      set. *)

  val expired : t -> unit Lwt.t
  (** [expired t] resolves when the deadline of [t] passes. A [set] before the
      deadline moves it. After [stop], the promise stays pending until a later
      [set] and its deadline. After the promise resolved, [set t] starts a new
      deadline: call [expired t] again to wait for it. Cancelling the promise
      does not change [t]. *)
end

(** {!Ache.Body} with promise wrappers, for any socket type. [Reader] and
    [Writer] are those of {!Ache.Body}, so that [open Ache_lwt] after
    [open Ache] keeps them. *)
module Body : sig
  module Reader = Ache.Body.Reader
  module Writer = Ache.Body.Writer

  val read_all :
     ?max:int
    -> Ache.Body.Reader.t
    -> (string, [ `Too_large | `Incomplete ]) result Lwt.t
  (** [read_all ?max body] is {!Ache.Body.Reader.read_all} as a promise. It
      resolves with [Ok s] when [body] is complete, with [Error `Incomplete]
      when it ends before its framing does, and with [Error `Too_large] as
      soon as it is longer than [max] bytes. On a server, the unread rest of
      a body that is too large is dropped once the response is complete.

      Cancelling the promise does not stop the read.

      @raise Failure at once if a read is already scheduled on [body].
      @raise Invalid_argument
        at once if [body] has already ended, for example after an earlier
        read got [on_eof]. *)
end

(** A promise API for {!Ache.Websocket}, for any socket type: it does not
    depend on [IO], so the servers of [Make] and [ache-lwt-tls] use it too. *)
module Websocket : sig
  type t

  exception Closed
  (** The connection closed before a message given to {!send} was written. *)

  val upgrade :
     ?max_message_size:int
    -> Ache.Request_descriptor.t
    -> (t, Ache.Websocket.handshake_error) result
  (** [upgrade ?max_message_size reqd] is {!Ache.Websocket.upgrade}: it
      responds with [101] when the request is a valid opening handshake. When
      it returns [Error _], it responded nothing: respond, for example with
      [400]. Messages that arrive before {!receive} is called are queued.
      When 8 messages are queued, the connection stops reading from the
      client ({!Ache.Websocket.pause_reading}) until {!receive} takes one.
      Frames that a read already holds are still queued, so the queue can
      pass 8 by what one read buffer holds. *)

  val send : t -> string -> unit Lwt.t
  (** [send t message] sends [message] as one text frame. The promise
      resolves when the frame is written. It fails with {!Closed} when the
      connection closed before, also when it closed before [send] was called:
      a loop of [send] ends when the client is gone. *)

  val receive : t -> string option Lwt.t
  (** [receive t] is the next whole text message, or [None] after the
      connection closed, whether the client sent a close frame, the
      connection ended, or the server closed it.

      The promise can be cancelled, for example by [Lwt.pick] or
      [Lwt_unix.with_timeout]. No message is lost: the next [receive] gets
      it. *)

  val close : t -> int -> unit Lwt.t
  (** [close t code] sends a close frame with [code] (see
      {!Ache.Websocket.close}). The promise resolves when the connection is
      closed: the frame is written, or the connection ended. The socket
      closes when the read in progress also ends: when the client answers
      with its close frame or closes the connection.

      There is no timeout: when the client neither answers nor closes, the
      socket stays open until the caller closes the socket it gave to
      [create_connection_handler], for example with its own timer.

      @raise Invalid_argument
        at once, before it returns a promise, if [code] is not one an endpoint
        may send. *)
end

module Make (Io : IO) : sig
  module Server : Server with type socket = Io.socket and type addr = Io.addr
  module Client : Client with type socket = Io.socket
end

(** The function that results from [create_connection_handler] can be passed to
    [Lwt_io.establish_server_with_client_socket].

    [request_handler] returns a promise for the work it does for the request.
    When it raises, or when its promise is rejected, the exception goes to
    {!Ache.Request_descriptor.report_exn}: [error_handler] responds [500]
    with [`Exn exn] if no response has started, and a started response is cut
    and the connection closed. The connection does not wait for the promise:
    it reads and answers the next pipelined request as soon as the response
    is complete, as when the handler returns [Lwt.return_unit] at once. A
    rejection after the response is complete is reported to the same
    request descriptor: it does not change the response, and the connection
    may close after it. When that report raises (for example from the
    [on_error] callback of a request body read), the connection closes at
    once and the exception goes to [!Lwt.async_exception_hook], whose default
    prints it and exits the process.

    {!Ache.Request_descriptor.drop}, or [error_handler] raising
    {!Ache.Server_connection.Drop} or another exception, closes the socket at
    once: output not written yet is discarded and input is not read first.

    Timeouts of [create_connection_handler] are in seconds and are off by
    default:
    - [idle_timeout]: when no request is in progress and no byte arrives for
      [idle_timeout], the connection closes without a response.
    - [head_timeout]: when a request head is not complete [head_timeout] after
      its first bytes were read, [error_handler] is called with
      [`Request_timeout] (408) and the connection closes after the error
      response.
    - [body_timeout]: when the application waits for request body bytes
      ({!Ache.Body.Reader.schedule_read}) before its response is complete,
      and no byte arrives for [body_timeout], [error_handler] is called with
      [`Request_timeout] (408) and the connection closes after the error
      response. If the response has started, it is cut and the connection
      closes. Each read that gets bytes starts the limit again. The limit
      does not run while no read waits or after the response is complete.

    Without [body_timeout], a request body or a response in progress is never
    timed out. Each request head, pipelined or not, has its own limit.

    Closing: when the connection stops reading it calls [shutdown_receive]
    and does not wait for the peer to close; it closes the socket once the
    response is written. Input that the peer sent and the connection did not
    read can make the kernel reset the connection. [Ache_eio] with a clock
    instead reads and discards input for a bounded time first.

    [create_connection_handler] raises [Invalid_argument] when applied to a
    socket if a timeout is not positive.

    Each timeout uses one {!Timeout} for the connection: a read moves its
    deadline and starts no sleep.

    The application must ignore [SIGPIPE], for example with
    [Sys.set_signal Sys.sigpipe Sys.Signal_ignore], before it serves
    connections. Otherwise a write to a peer that closed the connection kills
    the process. With [SIGPIPE] ignored, that write ends the connection and
    pending [Body.Writer.flush] callbacks get [`Closed]. ache does not install
    signal handlers. *)
module Server :
  Server with type socket = Lwt_unix.file_descr and type addr = Unix.sockaddr

module Client : Client with type socket = Lwt_unix.file_descr
