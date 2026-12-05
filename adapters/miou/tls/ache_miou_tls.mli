(** TLS for [ache-miou], with {{:https://github.com/mirleft/ocaml-tls}ocaml-tls}.

    A server, in the task of an accepted [fd]:
    {[
      Ache_miou_tls.Server.create_connection_handler_with_fd
        ~tls:server_config
        ~request_handler
        ~error_handler
        fd
        client_address
    ]}

    A client, on a connected [fd]:
    {[
      Ache_miou_tls.Client.create_connection_with_fd
        ~tls:client_config
        ~peer:(`Host host)
        fd
    ]}

    The TLS session runs the protocol engine of ocaml-tls ([Tls.Engine]) on
    the file descriptor, and fails with the exceptions of [tls-miou-unix]. It
    does not use [Tls_miou_unix.t]: that session does not tell the end of TCP
    from a [close_notify] alert (see {!Truncated}), and it closes the file
    descriptor itself. Here the caller owns the file descriptor, as with
    {!Ache_miou}: it closes it after the server handler returns or after
    {!module-Client.shutdown}, and also when a handshake fails.

    ocaml-tls needs a random number generator, for example
    [Mirage_crypto_rng_unix.use_default ()] at the start of the program. The
    application must ignore [SIGPIPE], as with {!Ache_miou}. OpenSSL is not
    supported. *)

type socket
(** A TLS session on a connected [Miou_unix.file_descr]. *)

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
    server never raises [Truncated]: a request body has an explicit length. *)

val server_of_fd : Tls.Config.server -> Miou_unix.file_descr -> socket
(** [server_of_fd config fd] does the server side of the TLS handshake on [fd].
    When the handshake fails, it raises [End_of_file] (the peer closed),
    [Tls_miou_unix.Tls_alert], [Tls_miou_unix.Tls_failure], or a
    [Unix.Unix_error]. It has no time limit.

    Raises [Invalid_argument] if [config] has a non-zero [zero_rtt]. *)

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
  -> Miou_unix.file_descr
  -> socket
(** [client_of_fd config ~peer fd] does the client side of the TLS handshake on
    [fd]. When the handshake fails, for example because the certificate is not
    valid for [peer], it raises the exceptions of {!server_of_fd}
    ([Tls_miou_unix.Tls_failure (`Error (`AuthenticationFailure _))] for a
    rejected certificate). *)

val epoch : socket -> (Tls.Core.epoch_data, unit) result
(** The parameters of the TLS session, such as the peer certificate and the
    ALPN protocol. *)

module Server : sig
  include Ache_miou.Server with type socket = socket

  val create_connection_handler_with_fd :
     ?on_handshake_error:(Unix.sockaddr -> exn -> unit)
    -> ?config:Ache.Config.t
    -> ?idle_timeout:float option
    -> ?head_timeout:float option
    -> ?body_timeout:float option
    -> ?write_timeout:float option
    -> ?close_timeout:float option
    -> ?date:bool
    -> ?stop:unit Miou.Computation.t
    -> ?grace:float
    -> tls:Tls.Config.server
    -> request_handler:(Unix.sockaddr -> Ache.Request_descriptor.t -> unit)
    -> error_handler:(Unix.sockaddr -> Ache.Server_connection.error_handler)
    -> Miou_unix.file_descr
    -> Unix.sockaddr
    -> unit
  (** [create_connection_handler_with_fd ~tls ~request_handler ~error_handler
       fd addr] does the TLS handshake on the accepted [fd] and then serves
      HTTP/1.1 as {!create_connection_handler} does, with the same timeouts,
      [date], [stop] and [grace]. A handshake in progress when [stop] is
      resolved is treated as an idle connection: it stops, and the handler
      returns.
      The handshake must be complete within the smaller of [idle_timeout]
      and [head_timeout] (30 s with the defaults); when both are [None], it
      has no time limit. [write_timeout] applies to the TLS records: a peer
      that stops reading is closed after it, without [close_notify]. It
      applies also to the records that are not response bytes: the answers
      to the client's key updates, alerts and [close_notify]. While such a
      record waits to be written, the connection reads nothing more from
      the client, unless a response write is in progress: the record then
      goes out after it, within the limit of that write. This limit does not
      restart on progress, as it does for responses: these records must be
      written in full within [write_timeout].

      When the handshake fails or takes too long,
      [on_handshake_error addr exn] is called and the handler returns. A
      handshake that takes too long gives [Failure "TLS handshake timeout"].
      A handshake stopped by [stop] is not reported. The default
      [on_handshake_error] does nothing. An exception from it goes out of
      the handler. In every case the caller closes [fd] after the handler
      returns.

      Raises [Invalid_argument]
        in the cases of {!create_connection_handler}, before the handshake,
        and if [tls] has a non-zero [zero_rtt]: ache does not accept TLS 1.3
        early data, which an attacker can replay. *)
end

module Client : sig
  include Ache_miou.Client with type socket = socket

  val create_connection_with_fd :
     ?config:Ache.Config.t
    -> tls:Tls.Config.client
    -> peer:peer
    -> Miou_unix.file_descr
    -> t
  (** [create_connection_with_fd ~tls ~peer fd] is {!client_of_fd} followed by
      [create_connection]. *)
end
