(** TLS for [ache-lwt], with {{:https://github.com/mirleft/ocaml-tls}ocaml-tls}.

    A server:
    {[
      let handler =
        Ache_lwt_tls.Server.create_connection_handler_with_fd
          ~tls:server_config
          ~request_handler
          ~error_handler
      in
      Lwt_io.establish_server_with_client_socket listen_address (fun addr fd ->
        handler fd addr)
    ]}

    A client, on a connected [fd]:
    {[
      Ache_lwt_tls.Client.create_connection_with_fd
        ~tls:client_config
        ~peer:(`Host host)
        fd
    ]}

    This library seeds the random number generator when it is linked, with
    [Mirage_crypto_rng_unix.use_default ()]. OpenSSL ([lwt_ssl]) is not
    supported. *)

type socket
(** A TLS session on a connected [Lwt_unix.file_descr]. *)

exception Truncated
(** A read fails with [Truncated] when the response in progress has no
    [Content-Length] and no chunked framing, so that its body ends at the close
    of the connection, and TCP ends, or is reset, without a TLS [close_notify]
    alert. The [error_handler] of that request gets [`Exn Truncated] and the
    body calls [on_error], not [on_eof]: an attacker who cuts the TCP
    connection cannot make a truncated body look complete (RFC 9110 §9.8).

    In every other case the end of TCP without [close_notify] is the end of the
    input, as without TLS: a complete body with [Content-Length] or chunked
    framing is not an error, an incomplete one is reported as cut, and a
    request that got no byte of its response gets [`Connection_closed]. A
    server never raises [Truncated]: a request body has an explicit length.

    Only {!module-Client.request} sees the framing of a response: a client built with
    [Ache_lwt.Make (Io)] does not detect truncation. *)

exception Tls_failure of Tls.Engine.failure
(** The TLS engine ended the session: [`Alert] is an alert that the peer sent,
    and [`Error (`AuthenticationFailure _)] a certificate that was rejected. It
    is the same exception in [ache-eio-tls], [ache-lwt-tls] and
    [ache-miou-tls]. *)

val server_of_fd : Tls.Config.server -> Lwt_unix.file_descr -> socket Lwt.t
(** [server_of_fd config fd] does the server side of the TLS handshake on [fd].
    When the handshake fails, it closes [fd] and fails with [End_of_file],
    {!Tls_failure} or a [Unix.Unix_error]. It fails with [Invalid_argument] if [config] has
    a non-zero [zero_rtt]. *)

type peer =
  [ `Host of [ `host ] Domain_name.t
  | `Ip of Ipaddr.t
  | `Insecure_no_name_check
  ]
(** The identity that the server certificate must prove. With [`Host name],
    the certificate must be valid for [name]; with [`Ip ip], it must have [ip]
    as an IP address subject alternative name. [`Insecure_no_name_check]
    accepts a certificate for any name or address, as long as the
    authenticator of the [Tls.Config.client] accepts it: any server with a
    certificate from a trusted CA can then impersonate the intended one. Use it
    only with an authenticator that checks the identity itself, for example by
    key fingerprint, or with a [Tls.Config.client] that has [~peer_name] or
    [~ip]. *)

val client_of_fd :
   Tls.Config.client
  -> peer:peer
  -> Lwt_unix.file_descr
  -> socket Lwt.t
(** [client_of_fd config ~peer fd] does the client side of the TLS handshake on
    [fd]. When the handshake fails, for example because the certificate is not
    valid for [peer], the promise fails with the exceptions of
    {!server_of_fd} and [fd] is closed. *)

val epoch : socket -> (Tls.Core.epoch_data, unit) result
(** The parameters of the TLS session, such as the peer certificate and the
    ALPN protocol. *)

(** [close] sends a TLS [close_notify] alert, unless a write is in progress or
    the alert cannot be written at once, and then closes the file descriptor.
*)
module Io : Ache_lwt.IO with type socket = socket and type addr = Unix.sockaddr

module Server : sig
  include
    Ache_lwt.Server with type socket = socket and type addr = Unix.sockaddr

  val create_connection_handler_with_fd :
     ?on_handshake_error:(Unix.sockaddr -> exn -> unit)
    -> ?config:Ache.Config.t
    -> ?clock:Ache_lwt.Clock.t
    -> ?idle_timeout:float option
    -> ?head_timeout:float option
    -> ?body_timeout:float option
    -> ?write_timeout:float option
    -> ?close_timeout:float option
    -> ?date:bool
    -> ?stop:unit Lwt.t
    -> ?grace:float
    -> tls:Tls.Config.server
    -> request_handler:(Unix.sockaddr -> Ache.Request_descriptor.t -> unit)
    -> error_handler:(Unix.sockaddr -> Ache.Server_connection.error_handler)
    -> Lwt_unix.file_descr
    -> Unix.sockaddr
    -> unit Lwt.t
  (** [create_connection_handler_with_fd ~tls ~request_handler ~error_handler]
      takes the accepted file descriptor, then the client address. It does the
      TLS handshake on the accepted file descriptor and then serves HTTP/1.1 as
      {!Ache_lwt.module-Server.create_connection_handler} does, with the same
      [clock], timeouts and defaults, [date], [stop] and [grace]. The write
      timeout applies to TLS records, and also to the records that are not
      response bytes: the answers to the client's key updates, alerts and
      [close_notify]. While such a record waits to be written, the
      connection reads nothing more from the client, and a clock runs; it
      restarts after each 2048 bytes written, and the connection closes when
      it reaches [write_timeout]. A handshake in progress when [stop]
      resolves is closed, as an idle connection. The handshake must be
      complete within the smaller of [idle_timeout] and [head_timeout] (30 s
      by default), on [clock]; when both are [None], it has no time limit.

      When the handshake fails or takes too long, the file descriptor is
      closed, then [on_handshake_error client_addr exn] is called and the
      promise resolves. A handshake that takes too long gives
      [Lwt_unix.Timeout]. A handshake closed by [stop] is not reported. The
      default [on_handshake_error] does nothing. An exception from it fails
      the promise.

      Raises [Invalid_argument]
        when applied to a file descriptor, if a timeout or [grace] is not
        positive, or if [tls] has a non-zero [zero_rtt]: ache does not accept
        TLS 1.3 early data, which an attacker can replay. *)
end

module Client : sig
  include Ache_lwt.Client with type socket = socket

  val create_connection_with_fd :
     ?config:Ache.Config.t
    -> tls:Tls.Config.client
    -> peer:peer
    -> Lwt_unix.file_descr
    -> t Lwt.t
  (** [create_connection_with_fd ~tls ~peer fd] is {!client_of_fd} followed by
      [create_connection]. *)
end
