(*----------------------------------------------------------------------------
  Copyright (c) 2017 Inhabited Type LLC. Copyright (c) 2019 Antonio Nuno
  Monteiro.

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

(** ache is a high-performance, memory-efficient, and scalable HTTP/1.x
    library for OCaml. It implements the HTTP 1.1 specification with respect to
    parsing, serialization, and pipelining. *)

(** {2 Basic HTTP Types} *)

module Bigstring : module type of Bigstring
module Iovec : module type of Iovec
module Version : module type of Version
module Method : module type of Method
module Status : module type of Status
module Headers : module type of Headers

(** {2 Runtime Interface} *)

module Runtime : sig
  (** The interface that a runtime (such as [ache-eio], [ache-lwt] or
      [ache-miou]) drives. {!Server_connection} and {!Client_connection}
      implement it. A protocol that takes over a connection after an HTTP
      upgrade implements it too. *)
  module type ENGINE = sig
    type t

    val next_read_operation : t -> [ `Read | `Yield | `Close ]
    (** What the runtime does next on the read side: read input and give
        it to {!read}, wait for {!yield_reader}, or close the read side. *)

    val read : t -> Bigstring.t -> off:int -> len:int -> int
    (** [read t bs ~off ~len] gives [t] the [len] input bytes of [bs] from
        [off], and is the number of bytes that [t] consumed. The runtime
        gives the bytes that were not consumed again, with more input. *)

    val read_eof : t -> Bigstring.t -> off:int -> len:int -> int
    (** [read_eof] is {!read} for the last input bytes, before the end of
        input. *)

    val yield_reader : t -> (unit -> unit) -> unit
    (** [yield_reader t k] makes [t] call [k] when the read side can
        progress after a [`Yield]. *)

    val next_write_operation :
       t
      -> [ `Write of Bigstring.t Iovec.t list | `Yield | `Close of int ]
    (** What the runtime does next on the write side: write the slices and
        call {!report_write_result}, wait for {!yield_writer}, or close the
        write side. *)

    val report_write_result : t -> [ `Ok of int | `Closed ] -> unit
    (** [report_write_result t r] tells [t] how many bytes of the last
        [`Write] were written, or that the output is closed. *)

    val yield_writer : t -> (unit -> unit) -> unit
    (** [yield_writer t k] makes [t] call [k] when the write side can
        progress after a [`Yield]. *)

    val report_exn : t -> exn -> unit
    (** [report_exn t exn] tells [t] that handling it raised [exn]. *)

    val is_closed : t -> bool
    (** [is_closed t] is [true] when [t] reads and writes nothing more. *)

    val shutdown : t -> unit
    (** [shutdown t] closes both sides of [t] at once. *)
  end

  type impl
  (** A value of some type together with its {!ENGINE} implementation. *)

  val make : (module ENGINE with type t = 't) -> 't -> impl
  (** [make (module E) t] is [t] with its implementation [E], for example
      to give to {!Request_descriptor.respond_with_upgrade}. *)
end

(** {2 Message Body} *)

module Body : sig
  module Writer : sig
    type t

    val write_char : t -> char -> unit
    (** [write_char w char] copies [char] into an internal buffer. If possible,
        this write will be combined with previous and/or subsequent writes
        before transmission. *)

    val write_string : t -> ?off:int -> ?len:int -> string -> unit
    (** [write_string w ?off ?len str] copies [str] into an internal buffer. If
        possible, this write will be combined with previous and/or subsequent
        writes before transmission.
        While [w] is open, raises [Invalid_argument] when [off] and [len] do not
        name a range inside [str]. *)

    val write_bigstring : t -> ?off:int -> ?len:int -> Bigstring.t -> unit
    (** [write_bigstring w ?off ?len bs] copies [bs] into an internal buffer. If
        possible, this write will be combined with previous and/or subsequent
        writes before transmission.
        While [w] is open, raises [Invalid_argument] when [off] and [len] do not
        name a range inside [bs]. *)

    val schedule_bigstring : t -> ?off:int -> ?len:int -> Bigstring.t -> unit
    (** [schedule_bigstring w ?off ?len bs] schedules [bs] to be transmitted at
        the next opportunity without performing a copy. [bs] should not be
        modified until a subsequent call to {!flush} has successfully completed.
        While [w] is open, raises [Invalid_argument] when [off] and [len] do not
        name a range inside [bs]. *)

    val flush : t -> ([ `Written | `Closed ] -> unit) -> unit
    (** [flush t f] makes all bytes in [t] available for writing to the awaiting
        output channel. Once those bytes have reached that output channel,
        [f `Written] will be called. If instead, the output channel is closed
        before all of those bytes are successfully written, [f `Closed] will be
        called.

        The type of the output channel is runtime-dependent, as are guarantees
        about whether those packets have been queued for delivery or have
        actually been received by the intended recipient. *)

    val close : ?trailers:Headers.t -> t -> unit
    (** [close ?trailers t] closes [t]. Later writes to [t] are ignored, and a
        later [close] does nothing. If [t] is writable, this will cause any
        pending output to become available to the output channel.

        [trailers] (default {!Headers.empty}) are sent in the trailer section
        after the last chunk of a chunked body (RFC 9112 §7.1.2). A server
        sends them only when the request had [TE: trailers], and drops them
        otherwise; a client always sends them. They are dropped on a body that
        is close-delimited or has no content (a response to [HEAD], [204],
        [304]).

        Raises [Invalid_argument], and leaves [t] open, when [trailers] holds an
        invalid field, a field that {!Reader.trailers} drops, or when [t] is
        framed by [Content-Length]. *)

    val is_closed : t -> bool
    (** [is_closed t] is [true] if {!close} has been called on [t], or if the
        attached output channel is closed (e.g. because
        [report_write_result `Closed] has been called). A closed [t] may still
        have pending output. *)
  end

  module Reader : sig
    type t

    val schedule_read :
       t
      -> on_eof:(unit -> unit)
      -> on_error:(unit -> unit)
      -> on_read:(Bigstring.t -> off:int -> len:int -> unit)
      -> unit
    (** [schedule_read t ~on_eof ~on_error ~on_read] schedules one read of
        [t]. Exactly one of the three callbacks is called, once:
        - [on_read] when bytes are available. It receives every byte
          available at that time; schedule the next read to get more.
        - [on_eof] when the body is complete and every byte has been given to
          [on_read]. A close-delimited response body is complete at end of
          input.
        - [on_error] when the body ends before its framing ends: end of input
          or a shutdown of the connection in the middle of the body, an
          invalid framing, or an exception reported for the request. Such a
          body is incomplete (RFC 9112 §8). The cause goes to the connection's
          error handler, and to {!Request_descriptor.error_code} on a server.

        Exactly one of [on_eof] and [on_error] ends a body. After it, no
        callback of [t] is called again, also for later [schedule_read]
        calls. Bytes received before the end are given to [on_read] first.

        [on_read] receives every byte available at the time of the call.
        The slice may refer directly to the runtime's input buffer. Treat
        it as read-only and valid only until [on_read] returns. Copy the
        bytes to keep them ({!Bigstring.substring}, {!Bigstring.blit}).

        With {!Config.auto_continue}, the first call on a server request body
        may send [100 Continue]. *)

    val close : t -> unit
    (** [close t] closes [t]: input received after it is discarded. Bytes
        already received are still given to [on_read], then [on_eof] is
        called; a later failure of the connection does not call [on_error]. *)

    val is_closed : t -> bool
    (** [is_closed t] is [true] if {!close} has been called on [t] and [false]
        otherwise. A closed [t] may still have bytes available for reading. *)

    val trailers : t -> Headers.t
    (** [trailers t] is the trailer section of a chunked body (RFC 9112
        §7.1.2), to read in [on_eof]: it is {!Headers.empty} until [on_eof] is
        called, and always on a body that is not chunked or ends with
        [on_error]. A [Trailer] header field is ignored. Fields that must
        not be trailers are dropped: [authorization], [cache-control], [connection], [content-encoding],
        [content-length], [content-range], [content-type], [expect], [host],
        [keep-alive], [max-forwards], [pragma], [proxy-authenticate],
        [proxy-authorization], [proxy-connection], [range], [realm], [te],
        [trailer], [transfer-encoding] and [www-authenticate]. The trailer
        section counts against {!Config.max_header_size}; a larger one ends
        the body with [on_error]. *)

    val forward :
       t
      -> Writer.t
      -> ([ `Ok | `Reader_failed | `Writer_closed ] -> unit)
      -> unit
    (** [forward t w k] writes the bytes of [t] to [w] as they arrive, then
        calls [k] once:
        - [k `Ok] when [t] is complete ([on_eof] of {!schedule_read}): [w]
          has every byte of [t]. [w] stays open; close it, with {!trailers}
          if [w] sends them.
        - [k `Reader_failed] when [t] ends with [on_error]. [w] stays open.
        - [k `Writer_closed] when [w] is closed before [t] ends: it was
          closed already, or a flush of [w] reported [`Closed]. [t] is then
          closed ({!close}): its other bytes are dropped.

        Large reads are not copied: when [t] gets the runtime's input buffer
        itself (see {!schedule_read}), [w] sends that buffer and the
        connection of [t] reads on into another one. The last bytes of a body
        whose length is known, and other bytes, are copied into [w]. What
        waits in [w] is bounded: at most 4 input buffers, and about 64 KiB of
        copied bytes. Past that, the connection of [t] reads no more until
        [w] has written some, so a slow [w] slows the peer that sends [t].

        Call [forward] instead of {!schedule_read}, not while a read of [t]
        is scheduled (it raises [Failure] like a second {!schedule_read}),
        and do not write to [w] before [k] is called. [t] and [w] can belong
        to different connections of the same domain, as in a proxy.

        When [w] is framed by [Content-Length] and [t] has more bytes than
        are left of it, the write raises [Invalid_argument] as
        {!Writer.write_bigstring} does. The connection that delivered the
        bytes handles it as an exception of [on_read], and [k] is not
        called. *)
  end
end

(** {2 Message Types} *)

(** Request

    A client-initiated HTTP message. *)
module Request : sig
  type t =
    { meth : Method.t
    ; target : string
    ; version : Version.t
    ; headers : Headers.t
    }

  val create :
     ?version:Version.t (** default is HTTP 1.1 *)
    -> ?headers:Headers.t (** default is {!Headers.empty} *)
    -> Method.t
    -> string
    -> t
  (** [create ?version ?headers meth target] is a request for [target], such
      as ["/index.html"]. It does not check the request; the functions that
      write it do. *)

  module Body_length : sig
    type t =
      [ `Fixed of Int64.t
      | `Chunked
      | `Error of [ `Bad_request ]
      ]

    val pp_hum : Format.formatter -> t -> unit
    (** [pp_hum] prints a body length for debugging. *)
  end

  val body_length : t -> Body_length.t
  (** [body_length t] is the length of the message body accompanying [t]. It is
      an error to generate a request with a close-delimited message body.
      [`Error `Bad_request] when [t] has both Content-Length and
      Transfer-Encoding, when chunked is not the final transfer coding, or when
      the Content-Length field lines do not all hold the same [1*DIGIT] value
      (RFC 9110 §8.6). {!Client_connection.request} raises [Failure] for such a
      request.

      See {{:https://tools.ietf.org/html/rfc7230#section-3.3.3} RFC7230§3.3.3}
      for more details. *)

  val persistent_connection : t -> bool
  (** [persistent_connection t] indicates whether the connection for [t] can
      be reused for multiple requests and responses. Connection options are
      read case-insensitively from every member of every Connection field
      line.

      See {{:https://tools.ietf.org/html/rfc7230#section-6.3} RFC7230§6.3} for
      more details. *)

  val pp_hum : Format.formatter -> t -> unit
  [@@ocaml.toplevel_printer]
  (** [pp_hum] prints a request for debugging. *)
end

(** Response

    A server-generated message to a {!Request}. *)
module Response : sig
  type t =
    { version : Version.t
    ; status : Status.t
    ; reason : string
    ; headers : Headers.t
    }

  val create :
     ?reason:string
       (** default is determined by {!Status.default_reason_phrase} *)
    -> ?version:Version.t (** default is HTTP 1.1 *)
    -> ?headers:Headers.t (** default is {!Headers.empty} *)
    -> Status.t
    -> t
  (** [create ?reason ?version ?headers status] creates an HTTP response with
      the given parameters. For typical use cases, it's sufficient to provide
      values for [headers] and [status]. *)

  type prepared

  val prepare : t -> prepared
  (** [prepare response] checks and serializes its status line and fields once
      for reuse with {!Request_descriptor.respond_with_prepared}. Raises
      [Invalid_argument] for an invalid status code, reason or field. Framing
      is checked when sending, with the request and body length available. *)

  module Body_length : sig
    type t =
      [ `No_body
      | `Fixed of Int64.t
      | `Chunked
      | `Close_delimited
      | `Error of [ `Bad_gateway | `Internal_server_error ]
      ]

    val pp_hum : Format.formatter -> t -> unit
    (** [pp_hum] prints a body length for debugging. *)
  end

  val body_length :
     ?proxy:bool
    -> request_method:Method.standard
    -> t
    -> Body_length.t
  (** [body_length ?proxy ~request_method t] is the length of the message body
      accompanying [t] assuming it is a response to a request whose method was
      [request_method]. If the calling code is acting as a proxy, it should pass
      [~proxy:true]. This optional parameter only affects error reporting.

      [`No_body] is a response to [HEAD] or with status 1xx, 204 or 304: the
      message ends after the header section, whatever its [Content-Length] or
      [Transfer-Encoding]. A 2xx response to [CONNECT] is [`Close_delimited]:
      the connection becomes a tunnel.

      See {{:https://www.rfc-editor.org/rfc/rfc9112#section-6.3} RFC 9112§6.3}
      for more details. *)

  val persistent_connection : t -> bool
  (** [persistent_connection t] indicates whether the connection for [t] can
      be reused for multiple requests and responses. Connection options are
      read case-insensitively from every member of every Connection field
      line.

      See {{:https://tools.ietf.org/html/rfc7230#section-6.3} RFC7230§6.3} for
      more details. *)

  val pp_hum : Format.formatter -> t -> unit
  [@@ocaml.toplevel_printer]
  (** [pp_hum] prints a response for debugging. *)
end

(** {2 Request Descriptor} *)
module Request_descriptor : sig
  type t

  type error =
    [ `Bad_request of string
    | `Not_implemented
    | `Http_version_not_supported
    | `Uri_too_long
    | `Internal_server_error
    | `Request_header_fields_too_large
    | `Request_timeout
    | `Exn of exn
    ]

  val request : t -> Request.t
  (** [request t] is the request that [t] answers. *)

  val request_body : t -> Body.Reader.t
  (** [request_body t] is the body of [request t]. *)

  val response : t -> Response.t option
  (** [response t] is the final response that was started for [t], as
      framed by ache, or [None] before one starts. *)

  val response_exn : t -> Response.t
  (** [response_exn t] is [response t] without the option. It raises
      [Invalid_argument] if no response has started. *)

  (** {3 Responding}

      The [respond_with_*] functions start the response to the request in [t].
      ache owns the framing of the response: the [Content-Length] and
      [Transfer-Encoding] fields that the application sets are checked, and ache
      adds the fields it needs.

      No body is sent in a response to [HEAD] or with status 1xx, 204 or 304
      (RFC 9112 §6.3). A [HEAD] or 304 response can carry the [Content-Length]
      of the matching [GET] response. To start a tunnel for a [CONNECT]
      request, use {!respond_with_upgrade}. Any other response to [CONNECT]
      closes the connection, and the bytes after the [CONNECT] request are
      not read: a 2xx is sent as it is, another status gets
      [connection: close].

      ache adds:
      - [Content-Length] to a string or bigstring response that has neither
        field;
      - [Transfer-Encoding: chunked] to a streaming response that has neither
        field, for an HTTP/1.1 request on a persistent connection. Otherwise
        the body ends when the connection closes;
      - [Connection: close] to a final response after which the connection
        closes (the request has [Connection: close], an HTTP/1.0 request has
        no [keep-alive], the body ends with the connection, or the response is
        an error response), unless the response's [Connection] field already
        has the [close] option (RFC 9112 §9.6). A 2xx response to [CONNECT]
        does not get it;
      - [Connection: keep-alive] to a response to an HTTP/1.0 request when the
        connection stays open and the response has no [Connection] field.

      A streaming response with [Transfer-Encoding] whose final coding is
      [chunked] (for example [gzip, chunked]) is chunked by ache; with another
      final coding, the body ends when the connection closes. To an HTTP/1.0
      request, the [Transfer-Encoding] field is removed and the body ends when
      the connection closes (RFC 9112 §6.1).

      The body writer of a streaming response with [Content-Length] counts
      bytes: a write past the declared length raises [Invalid_argument] and
      writes nothing. A body closed short of the declared length is sent as
      it is, and the connection closes after it; the client sees an
      incomplete message (RFC 9112 §8). The error handler is not called: the
      response has already started.

      These raise [Invalid_argument], before anything is written, so that the
      application can still respond:
      - a 1xx status (use {!respond_with_informational} or
        {!respond_with_upgrade});
      - both [Content-Length] and [Transfer-Encoding] (RFC 9112 §6.2);
      - [Content-Length] or [Transfer-Encoding] in a 1xx, a 204 or a 2xx
        response to [CONNECT] (RFC 9110 §8.6);
      - [Transfer-Encoding] in a string or bigstring response with a body;
      - a [Content-Length] that differs from the length of the string or
        bigstring body;
      - a [Content-Length] that is not one repeated [1*DIGIT] value
        (RFC 9110 §8.6);
      - an invalid head, naming the offending field: a field name that is
        not a token (RFC 9110 §5.1), a field value with CR, LF or NUL (§5.5),
        a reason phrase with CR, LF or NUL, or a status code outside
        100..999 (§15).

      When the connection can no longer write, for example because the peer
      closed it, the [respond_with_*] functions do not raise: the response is
      recorded and its bytes are dropped. The body writer of a streaming
      response is then closed, and {!Body.Writer.flush} answers [`Closed].
      When the connection closes during a streaming response, or
      {!report_exn} is called for it, the bytes of its body that are not
      written yet are dropped and every pending flush gets [`Closed]. *)

  val respond_with_string : t -> Response.t -> string -> unit
  (** [respond_with_string t response body] sends [response] with [body]. *)

  val respond_with_bigstring : t -> Response.t -> Bigstring.t -> unit
  (** [respond_with_bigstring t response body] sends [response] with [body]
      without a copy: do not change [body] until the connection has written
      it. *)

  val respond_with_prepared : t -> Response.prepared -> Bigstring.t -> unit
  (** Like {!respond_with_bigstring}, including the lifetime of the body,
      with a reusable head from {!Response.prepare}. Framing, Date and
      Keep-Alive are still determined separately for each request. *)

  val respond_with_streaming :
     ?flush_headers_immediately:bool
    -> t
    -> Response.t
    -> Body.Writer.t
  (** [respond_with_streaming t response] sends [response] and returns the
      writer for its body. In a response without a body, the writer drops the
      bytes written to it and answers [flush] with [`Written]. *)

  val respond_with_informational : t -> Response.t -> unit
  (** [respond_with_informational t response] sends the interim [response],
      for example [100 Continue] to a request with [Expect: 100-continue]
      (RFC 9110 §10.1.1), or [103 Early Hints]. Only the head is sent. A final
      response must follow with one of the other [respond_with_*] functions.
      It can be called more than once. ache sends [100 Continue] on its own
      only with {!Config.auto_continue}; then an explicit [100 Continue] sent
      first is not sent again.

      Nothing is sent to an HTTP/1.0 request (RFC 9110 §15.2).

      Raises [Invalid_argument]
        if the status is not 1xx, is 101, or the response has
        [Content-Length] or [Transfer-Encoding]. *)

  val respond_with_upgrade :
     ?status:Status.successful
    -> t
    -> Headers.t
    -> Runtime.impl
    -> unit
  (** [respond_with_upgrade ?status t headers impl] responds with
      [101 Switching Protocols] and [headers]. To a [CONNECT] request it
      responds with [status] instead (default [`OK]), which starts a tunnel
      (RFC 9110 §9.3.6). When the response has been written, the connection
      shuts down its HTTP state and hands reading and writing to [impl].
      Input that the connection has not consumed goes to [impl]. When the
      response cannot be written, [impl] is shut down and never reads or
      writes.

      Raises [Invalid_argument]
        if [status] is given for a request that is not [CONNECT]; for a
        request that is not [CONNECT], if it is HTTP/1.0 (RFC 9110 §15.2) or
        lacks an [Upgrade] field or the [upgrade] option of [Connection]
        (§7.8); or, for a [CONNECT] request, if [headers] has
        [Content-Length] or [Transfer-Encoding] or an invalid field. *)

  (** {3 Exception Handling} *)

  val error_code : t -> error option
  (** [error_code t] is the error that made the connection call its error
      handler for [t], or [None]. Only an error reported before the response
      started calls the error handler. *)

  val report_exn : t -> exn -> unit
  (** [report_exn t exn] reports that handling [t] raised [exn]. The
      connection closes after [t]. Before a response started, the error
      handler is called with [`Exn exn] ([500] by default). After the
      application started a streaming response, its body is closed and the
      bytes not written yet are dropped. *)
end

(** {2 Configuration} *)

(** Buffer sizes and limits of a connection, given to
    {!Server_connection.create} and {!Client_connection.create}, or to a
    runtime. *)
module Config : sig
  type t =
    { read_buffer_size : int
      (** The size of the buffer that a runtime reads into, one per
          connection. While a connection reads a body, a runtime may use a
          buffer of up to 64 KiB instead. Default is [4096]. *)
    ; request_body_buffer_size : int
      (** Client: the size of the buffer of each request body writer.
          Default is [4096]. *)
    ; response_buffer_size : int
      (** Server: the first size of a connection's write buffer, which grows
          when a response head does not fit. Default is [1024]. *)
    ; response_body_buffer_size : int
      (** Server: the size of the buffer of a response body writer, which the
          responses of one connection share. Default is [4096]. *)
    ; max_header_size : int
      (** Largest request or response head, chunk-size line or trailer
              section, in bytes, each counted on its own. Default is
              [16384]. A larger request head gets a [501], [414] or [431]
              response, see {!Server_connection.create}. A larger trailer
              section ends the body with [on_error]. *)
    ; max_header_fields : int
      (** Server: the most field lines in a request head. A request with more
          gets a [431] response. Folded lines, response heads and trailer
          sections are not counted. Default is [100]. *)
    ; max_pending_output : int
      (** Server: while more response bytes than this wait to be written, the
          connection reads and dispatches no new request. A client that
          pipelines requests and does not read the responses then stops
          being read. Default is [65536]. *)
    ; max_discard_body : int
      (** Server: the most bytes of a request body that is unread or closed
          by {!Body.Reader.close} the connection reads and discards after the
          response, to serve the next request.
          A response given whole, or a streaming response to a body the
          application closed or before a [100 Continue] the client waits
          for, has [connection: close] when more than this remains of a body
          framed by Content-Length. Another streaming response does not: the
          connection is kept if the application reads the body to its end,
          and drained otherwise. The connection closes once it has read this
          many bytes of a body it discards and the body is not complete.
          Default is [262144]. *)
    ; max_pipelined_requests : int
      (** Client: the most requests that wait for a response on one
          connection. A request with a non-idempotent method, or one that may
          switch protocols, is never written while another response is
          pending. Default is [1]: a request is written after the previous
          response is complete. *)
    ; max_requests_per_connection : int option
      (** Server: with [Some n], the [n]-th request on a connection is the
          last one. Its response gets [Connection: close], and the connection
          closes after it (as after {!Server_connection.drain}). Default is
          [None]: no limit. *)
    ; auto_continue : bool
      (** Server: when [true], the first {!Body.Reader.schedule_read} on the
          body of an HTTP/1.1 request with [Expect: 100-continue] sends
          [100 Continue] (RFC 9110 §10.1.1), unless a response has started or
          a [100 Continue] was sent with
          {!Request_descriptor.respond_with_informational}. It is sent even
          when body bytes already arrived. A request without a body, an
          HTTP/1.0 request, or one that the handler answers without reading
          its body gets no [100 Continue]. Default is [false]. *)
    }
  (** {!Server_connection.create} and {!Client_connection.create} raise
      [Invalid_argument], with the name of the field, when [max_header_size]
      is less than 18 (the length of [GET / HTTP/1.0\r\n\r\n]), when
      [read_buffer_size], [max_header_fields], [max_pipelined_requests] or the
      [n] of [max_requests_per_connection] is less than 1, or when another
      [int] field is negative. *)

  val default : t
  (** [default] is a configuration record with all parameters set to their
      default values. *)
end

(** {2 Server Connection} *)

module Server_connection : sig
  type t
  type error = Request_descriptor.error

  val error_status : error -> Status.t
  (** [error_status error] is the status of the error response that the
      connection starts for [error]: [`Bad_request _] is [`Bad_request] (400),
      [`Exn _] is [`Internal_server_error] (500), and every other case is the
      status of the same name. An error handler that only needs the status
      can write [Status.to_code (error_status error)] instead of matching
      every case. *)

  type request_handler = Request_descriptor.t -> unit

  type error_handler =
    ?request:Request.t -> error -> (Headers.t -> Body.Writer.t) -> unit

  val create :
     ?config:Config.t
    -> ?error_handler:error_handler
    -> ?date:(unit -> string)
    -> ?keep_alive_timeout:int
    -> request_handler
    -> t
  (** [create ?config ?error_handler ?date ?keep_alive_timeout
       request_handler] creates a connection handler that will service
      individual requests with [request_handler].

      With [keep_alive_timeout], every response after which the connection
      stays open (not 1xx, not a tunnel, no [Connection: close]) and that
      has no [Keep-Alive] field gets [Keep-Alive: timeout=n], with
      [, max=m] when [Config.max_requests_per_connection] is set ([m] is
      the number of requests the connection still serves after this one).
      [n] is the idle timeout that the runtime announces; the runtime keeps
      its own idle timer 1 s longer, so that a client that trusts the hint
      never writes into a connection that is closing. Raises
      [Invalid_argument] when [n] is less than 1.

      With [date], every response that is not 1xx and has no [Date] field
      (in any case) gets [Date: (date ())] after its other fields (RFC 9110
      §6.6.1: an origin server with a clock sends [Date]). [date] returns an
      IMF-fixdate such as [Sun, 06 Nov 1994 08:49:37 GMT]; the runtimes pass
      a function that formats the time once per second. Without [date] the
      connection adds no [Date] field.

      The connection rejects a request before [request_handler] runs, calls
      [error_handler] and closes after the error response:
      - [`Bad_request reason] (400): the request line or a field line does not match
        RFC 9112 §3 and §5 (lines end with CRLF; a bare LF is an error;
        obs-fold is an error); an HTTP/1.1 request has no Host field; a request
        has more than one Host field or a Host value that is not
        [uri-host [":" port]] (RFC 3986 §3.2) or has an empty host, as in
        [:80] (RFC 9110 §4.2.1); a target byte is not allowed by RFC 3986
        ([#], a byte above 0x7F, a CTL, a double quote, an angle bracket, a
        brace, a bar, a caret, a backquote or a backslash); an
        absolute-form target has userinfo or an empty host (RFC 9110 §4.2.1,
        §4.2.4); a CONNECT target is not
        [host:port] with a port of 0 to 65535; the target is [*] and the
        method is not OPTIONS; the method is not CONNECT and the target is
        not [*] for OPTIONS, nor origin-form ([/...]), nor absolute-form
        ([scheme:...]) (an authority such as [example.com:80] reads as
        absolute-form with scheme [example.com] and is accepted with any
        method; one such as [127.0.0.1:80] or [[::1]:80] is not); Content-Length is not a list of one
        repeated [1*DIGIT] value; the request has both Content-Length and
        Transfer-Encoding; an HTTP/1.0 request has Transfer-Encoding; chunked
        is not the final transfer coding or is applied twice. The string is
        a short reason for logs, such as [unexpected ' ' in field line] or
        [invalid Content-Length]; it shows a received byte or value only
        escaped as an OCaml character or string literal. The default error
        handler does not send it.
      - [`Not_implemented] (501): a transfer coding other than chunked, or a
        method that reaches [Config.max_header_size] before its end.
      - [`Uri_too_long] (414): a request-target that reaches
        [Config.max_header_size] before the end of the request line.
      - [`Request_header_fields_too_large] (431): a head that reaches
        [Config.max_header_size] after the request line, or that has more
        than [Config.max_header_fields] field lines.
      - [`Http_version_not_supported] (505): a major version other than 1.
      - [`Request_timeout] (408): a head that is not complete when the
        runtime's head timeout expires (see {!read_timeout}).

      A request with version HTTP/1.x, x > 1, is processed as HTTP/1.1. Its
      [version] field keeps the received minor version.

      A request that is rejected after earlier pipelined requests gets its
      error response after the responses to those requests. A request that
      follows a request with [Connection: close] is not read.

      The error response follows the framing rules of {!Request_descriptor}: it has no body
      in a response to [HEAD], and a body without [Content-Length] ends when
      the connection closes. When [error_handler] raises, for example because
      the head it gives is invalid, the connection drops its pending output
      and closes. Its response function raises [Failure] when called a second
      time.

      After a request that may switch protocols ([CONNECT], or an [Upgrade]
      field with the [upgrade] connection option), the connection reads
      nothing past the end of that request until its response is decided
      (RFC 9110 §7.8, §9.3.6). After {!Request_descriptor.respond_with_upgrade}
      (a 101, or a 2xx to [CONNECT]), those bytes go to the new protocol.
      After any other response to [CONNECT], they are not read, and the
      connection closes when the response is written. After any other
      response to an [Upgrade] request, they are read as the next request. When the input ends
      before the upgrade response is written, the new protocol gets end of
      input after the switch.

      Once the write side has closed (a failed write or a closing
      response), no new request is read or dispatched: the request in
      progress still receives its body, within the limit that
      {!read_timeout} gives, then the reader closes.

      While more than [Config.max_pending_output] bytes of responses are not
      written, the connection reads no new request, and does not call
      [request_handler] for a pipelined request that it has read. When
      [request_handler] raises for a pipelined request, that request gets
      the error response, as if {!Request_descriptor.report_exn} was called.

      When the response is complete and no read is scheduled on the request
      body, the connection reads the rest of the body to find the next
      request and drops its bytes, also the bytes that the body holds. *)

  val next_read_operation : t -> [ `Read | `Yield | `Close ]
  (** [next_read_operation t] returns a value describing the next operation that
      the caller should conduct on behalf of the connection. *)

  val read : t -> Bigstring.t -> off:int -> len:int -> int
  (** [read t bigstring ~off ~len] reads bytes of input from the provided range
      of [bigstring] and returns the number of bytes consumed by the connection.
      {!read} should be called after {!next_read_operation} returns a [`Read]
      value and additional input is available for the connection to consume. *)

  val read_eof : t -> Bigstring.t -> off:int -> len:int -> int
  (** [read_eof t bigstring ~off ~len] reads bytes of input from the provided
      range of [bigstring] and returns the number of bytes consumed by the
      connection. {!read_eof} should be called after {!next_read_operation}
      returns a [`Read] and an EOF has been received from the communication
      channel. The connection will attempt to consume any buffered input and
      then shutdown the HTTP parser for the connection. *)

  val yield_reader : t -> (unit -> unit) -> unit
  (** [yield_reader t continue] registers with the connection to call
      [continue] when reading should resume. {!yield_reader} should be called
      after {!next_read_operation} returns a [`Yield] value. *)

  val next_write_operation :
     t
    -> [ `Write of Bigstring.t Iovec.t list | `Yield | `Close of int ]
  (** [next_write_operation t] returns a value describing the next operation
      that the caller should conduct on behalf of the connection. *)

  val report_write_result : t -> [ `Ok of int | `Closed ] -> unit
  (** [report_write_result t result] reports the result of the latest write
      attempt to the connection. {!report_write_result} should be called after a
      call to {!next_write_operation} that returns a [`Write buffer] value.

        {ul
        {- [`Ok n] indicates that the caller successfully wrote [n] bytes of
        output from the buffer that the caller was provided by
        {!next_write_operation}. }
        {- [`Closed] indicates that the output destination will no longer
        accept bytes from the write processor. }} *)

  val yield_writer : t -> (unit -> unit) -> unit
  (** [yield_writer t continue] registers with the connection to call
      [continue] when writing should resume. {!yield_writer} should be called
      after {!next_write_operation} returns a [`Yield] value. *)

  val report_exn : t -> exn -> unit
  (** [report_exn t exn] reports that an error [exn] has been caught and that it
      has been attributed to [t]. Calling this function will switch [t] into an
      error state. Depending on the state [t] is transitioning from, it may call
      its error handler before terminating the connection. *)

  val is_closed : t -> bool
  (** [is_closed t] is [true] if both the read and write processors have been
      shutdown. When this is the case {!next_read_operation} will return
      [`Close] and {!next_write_operation} will return [`Write _] until all
      buffered output has been flushed. *)

  val drain : t -> unit
  (** [drain t] makes the request in progress the last one on [t], for a
      graceful stop of a server:
      - When no request is in progress and no byte of a next request has
        been read, the connection closes at once: {!next_read_operation}
        returns [`Close], and output that is not written yet is still
        written. A runtime that waits for input stops waiting, as when its
        idle timeout fires.
      - When a request is in progress, or its head is partly read, the
        connection serves it and reads no other request. Its response gets
        [Connection: close] if its head is not written yet; otherwise the
        response is sent as it was framed and the connection closes after
        it. Requests that were pipelined after it are not served.
      - On a connection upgraded with {!Websocket.upgrade}, the WebSocket
        connection sends a close frame with code [1001] (going away) and
        closes as {!val:Websocket.close} does. Another upgraded protocol is not
        told; the runtime stops it when its grace period ends.

      A runtime calls [drain] on each of its connections when it stops, and
      closes the ones that are still open after a grace period. Calling
      [drain] again does nothing. *)

  (**/**)

  val shutdown : t -> unit

  (**/**)

  val read_timeout :
     t
    -> ([ `Idle | `Head | `Body | `Close ] * (unit -> unit)) option
  (** [read_timeout t] tells a runtime which read timeout applies while it
      waits for input on [t], and the action to run when that timeout expires.
      - [Some (`Idle, close)]: no request is in progress. [close] closes the
        connection and writes nothing.
      - [Some (`Head, reject)]: a request head is partly read. [reject] calls
        [error_handler] with [`Request_timeout] (408) and closes the connection
        after the error response. The request handler is not called.
      - [Some (`Body, expire)]: the connection waits for request body bytes:
        the application has scheduled a read on the request body, or the
        response is complete and the rest of the body has not arrived (the
        connection drops it to find the next request). The peer must make
        progress; the runtimes give it their body timeout and restart it
        only after enough bytes. When no response has started, [expire] calls
        [error_handler] with [`Request_timeout] (408) and closes the connection
        after the error response; otherwise it closes the connection after its
        pending output. It then calls the body's [on_error].
      - [Some (`Idle, close)] or [Some (`Close, abort)] on a connection
        upgraded with {!Websocket.upgrade}: see {!Websocket.read_timeout}.
      - [None]: no read is waiting for the peer (the application runs, a
        response is being written, the connection is closing), or the
        connection was upgraded to another protocol. No timeout applies.
        A runtime asks again before each read. *)

  val lingers : t -> bool
  (** [lingers t] tells a runtime whose read side reached [`Close] whether
      the client may still be sending. When [true], the runtime shuts down its
      send side and reads until end of input (with a time limit) before it
      closes the socket, so that unread input does not reset the connection
      under the response (RFC 9112 §9.6). When [false], it closes at once. It
      is [true] when:
      - a request is partly read: its body was not read to its end (the
        connection drops it, or the application closed it), its head is
        incomplete, or it could not be parsed;
      - input is left after the last request, or requests were pipelined
        after the one that closes the connection;
      - the server closes a connection that the client kept open (a
        response with [Connection: close], the last request of
        [max_requests_per_connection], an error response): the client may
        have sent a request that is not read yet;
      - after an upgrade, the protocol says so: on a WebSocket, [false] once
        the client's close frame was read (the close handshake is complete)
        and after the close timeout (the client did not answer the server's
        close frame in time), [true] after another close without it (a
        protocol error, an idle timeout or a drain); [true] for other
        protocols.

      It is [false] after the end of input, and when every request was read
      whole and the last one closed the connection itself ([Connection:
      close], or HTTP/1.0 without [keep-alive]). *)

  val upgrade_state : t -> [ `None | `Websocket | `Other ]
  (** [upgrade_state t] tells a runtime which protocol runs on [t].
      - [`None]: HTTP/1.1. This includes a request whose
        {!Websocket.upgrade} failed the handshake, and an upgrade response
        that is not written yet or that the connection could not write.
      - [`Websocket]: the [101] response of {!Websocket.upgrade} is written,
        and {!Websocket} runs on the connection.
      - [`Other]: the response of {!Request_descriptor.respond_with_upgrade}
        is written (a [101], or the [2xx] that opens a [CONNECT] tunnel), and
        the protocol given to it runs on the connection.

      It changes once at most, from [`None], and never back. *)
end

(** {2 WebSocket Server} *)

(** A WebSocket server connection (RFC 6455), for text and binary messages,
    that runs
    after a [101] response sent with {!Request_descriptor.respond_with_upgrade}. It needs no
    runtime code: every runtime drives it like {!Server_connection}.

    It has no extensions. The application chooses a subprotocol: it reads the
    offered ones with {!Websocket.requested_protocols} and answers
    [Sec-WebSocket-Protocol] with the [headers] of {!Websocket.upgrade}. It
    does not check [Origin] or authentication: the request handler does that
    before {!Websocket.upgrade}.

    What the connection does on its own:
    - it answers a ping with a pong that has the same payload;
    - it reassembles a fragmented message and gives it whole to
      [on_message];
    - when the client sends a close frame, it sends a close frame with the
      same code (without the reason), then closes the connection;
    - it fails the connection, that is, it sends a close frame with a code
      and closes the connection, with code [1002] for a protocol error (an
      unmasked frame, an unknown opcode, a reserved bit set, a control frame
      that is fragmented or longer than 125 bytes, a continuation frame
      without a message to continue, a new data frame inside a fragmented
      message, a payload length with the high bit set or not in its shortest
      form, a close frame with a 1-byte payload or an invalid code), [1007]
      for a text message or close reason that is not valid UTF-8, and [1009]
      for a message longer than [max_message_size] (before it reads the
      payload) (RFC 6455 §7.4.1). Text is checked as it arrives: the first
      byte that cannot start or continue valid UTF-8 fails the connection,
      without reading the rest of the message.

    After it sends a close frame, the connection drops the messages that
    still arrive and closes the TCP connection at the client's close frame or
    the end of input (RFC 6455 §7.1.1). After a protocol error it reads
    nothing more.

    The runtimes close a connection that receives nothing for their idle
    timeout, with close code [1001] (see {!Websocket.read_timeout}), and one whose
    writes make no progress for their write timeout. A client that never
    answers the server's close frame is cut off after their close timeout
    (10 s by default), counted from the moment the close frame is queued.

    Reading stops while more than 64 KiB of frames (messages, pongs and close
    frames) are queued and not yet written, and starts again when the writes
    bring it down to 64 KiB. A client that sends pings and does not read the
    pongs therefore cannot make the queue grow without limit: no pong is
    dropped. One read can add the pongs for the frames it holds, so the queue
    can pass 64 KiB by at most that. *)
module Websocket : sig
  type t

  type handshake_error =
    [ `Not_get  (** Not a [GET] request of HTTP/1.1 or later. *)
    | `Not_websocket
      (** No [websocket] token in [Upgrade], or no [upgrade] token in
          [Connection]. Tokens are compared without case. *)
    | `Unsupported_version
      (** [Sec-WebSocket-Version] is not one field with value [13]. Respond
          with [426 Upgrade Required] and [Sec-WebSocket-Version: 13]
          (RFC 6455 §4.4). *)
    | `Invalid_key
      (** [Sec-WebSocket-Key] is not one field with the canonical base64
          encoding of 16 bytes (RFC 4648 §3.5: the padding bits are zero). *)
    ]

  val accept_key : string -> string
  (** [accept_key key] is the [Sec-WebSocket-Accept] value for the
      [Sec-WebSocket-Key] value [key]: the base64 encoding of the SHA-1 of
      [key] and the GUID of RFC 6455 §1.3. *)

  val check_handshake : Request.t -> (string, handshake_error) result
  (** [check_handshake request] checks that [request] is a WebSocket opening
      handshake (RFC 6455 §4.2.1) and returns the [Sec-WebSocket-Accept]
      value. *)

  type message =
    | Text of string  (** A text message: valid UTF-8. *)
    | Binary of string  (** A binary message: any bytes. *)

  type close =
    { code : int
    ; reason : string  (** Valid UTF-8, at most 123 bytes. *)
    }
  (** The client's close frame. *)

  type handler =
    { on_message : message -> unit
      (** Called with each whole message, in order. *)
    ; on_pong : string -> unit
      (** Called with the payload of each pong from the client, for example
          the answer to {!ping}. *)
    ; on_close : close option -> unit
      (** Called once, when the connection is closed and no more messages
          come. The argument is the client's close frame: its code and
          reason, [{ code = 1005; reason = "" }] for a close frame without a
          code, or [None] when the client sent no valid close frame (end of
          input, a reset, a protocol error, or a close that the server
          started). *)
    }

  val default_max_message_size : int
  (** [1048576] bytes (1 MiB). *)

  val requested_protocols : Request.t -> string list
  (** [requested_protocols request] is the subprotocols that the client
      offers: the members of all [Sec-WebSocket-Protocol] fields of
      [request], in order, without surrounding whitespace and without empty
      members. *)

  val upgrade :
     ?max_message_size:int
    -> ?headers:Headers.t
    -> Request_descriptor.t
    -> (t -> handler)
    -> (unit, handshake_error) result
  (** [upgrade ?max_message_size ?headers reqd make_handler] checks the
      request of [reqd] with {!check_handshake}. When it is valid, [upgrade]
      calls [make_handler] with the new connection, then responds with [101]
      and the headers [Upgrade: websocket], [Connection: Upgrade],
      [Sec-WebSocket-Accept] and then [headers], and returns [Ok ()]. The
      connection starts to read and write when the [101] is written.
      Messages sent before that are written after the [101].

      When the request is not valid, [upgrade] responds with nothing and
      returns the error: the caller responds, for example with [400].

      [max_message_size] limits the length of a message, all fragments
      together. Default {!default_max_message_size}.

      [headers] adds fields to the [101], for example
      [Sec-WebSocket-Protocol] with a subprotocol chosen from
      {!requested_protocols}. Default empty.

      Raises [Invalid_argument]
        if [max_message_size] is not positive, or if [headers] has a field
        named [Upgrade], [Connection] or [Sec-WebSocket-Accept] (in any case)
        or an invalid field (a name that is not a token, a value with CR, LF
        or NUL). It raises before it checks the handshake, and writes
        nothing. *)

  val send_text : t -> string -> unit
  (** [send_text t message] queues [message] as one text frame without a
      mask. After the connection started to close, it does nothing. [message]
      must be valid UTF-8: [send_text] does not check it. *)

  val send_binary : t -> string -> unit
  (** [send_binary t message] queues [message] as one binary frame without a
      mask. After the connection started to close, it does nothing. *)

  val ping : t -> string -> unit
  (** [ping t payload] queues a ping frame. The client answers with a pong,
      reported to [on_pong]. A server that wants to find a client that is
      gone can ping it and close the connection when no pong comes in time.
      After the connection started to close, it does nothing.

      Raises [Invalid_argument] if [payload] is longer than 125 bytes. *)

  val flush : t -> ([ `Written | `Closed ] -> unit) -> unit
  (** [flush t k] calls [k `Written] when all frames queued before it are
      written, and [k `Closed] when the connection closed first. After the
      connection started to close, it calls [k `Closed] at once. *)

  val close : ?reason:string -> t -> code:int -> unit
  (** [close ?reason t ~code] sends a close frame with [code] and [reason]
      (default [""]) and completes the closing handshake: it keeps reading
      until the client's close frame or the end of input, then closes the
      connection (RFC 6455 §7.1.1). Messages that arrive meanwhile are
      dropped, and reading is no longer paused. [on_close] gets the client's
      close frame. The runtimes wait at most their close timeout for it (see
      {!read_timeout}); then the connection closes and [on_close] gets
      [None]. [close] does nothing when the connection already started to
      close.

      Raises [Invalid_argument]
        if [code] is not one that an endpoint may send: [1000] to [1003],
        [1007] to [1014], or [3000] to [4999]; or if [reason] is not valid
        UTF-8 or longer than 123 bytes. *)

  val pause_reading : t -> unit
  (** [pause_reading t] stops reading from the client, so that no
      [on_message] call comes until {!resume_reading}. Frames that the current
      read already holds are still processed, so a few more messages can come
      after the call. While reading is paused, a ping gets no pong and the end
      of input is not seen. *)

  val resume_reading : t -> unit
  (** [resume_reading t] starts reading again after {!pause_reading}. Reading
      can still wait for the writes, as above. *)

  val is_closed : t -> bool
  (** [is_closed t] is [true] once the connection is closed: [on_close] was
      called and nothing more is written. *)

  val read_timeout : t -> ([ `Idle | `Close ] * (unit -> unit)) option
  (** [read_timeout t] tells a runtime which read timeout applies while it
      waits for input on [t], as {!Server_connection.read_timeout} does (and
      that function answers with it once the connection is upgraded).
      - [Some (`Idle, close)]: the connection reads frames. When nothing
        arrives for the runtime's idle timeout, [close] sends a close frame
        with code [1001] (going away) and closes the connection.
      - [Some (`Close, abort)]: the server sent its close frame ({!val:close})
        and waits for the client's. The runtimes give the client their close
        timeout, counted from the moment the close frame is queued and not
        restarted by the messages that still arrive. A close after a
        protocol error, an idle timeout or a drain stops reading at once and
        never enters this phase. [abort] closes the
        connection without the client's close frame: [on_close] gets
        [None].
      - [None]: reading is paused or waits for the writes, or the
        connection has closed. No timeout applies. *)
end

(** {2 Client Connection} *)

module Client_connection : sig
  type t

  type error =
    [ `Malformed_response of string
    | `Invalid_response_body_length of Response.t
    | `Connection_closed
    | `Exn of exn
    ]
  (** The error given to a request's [error_handler]. Each request gets at most
      one error, and no error after its response is complete.

      - [`Malformed_response]: the response to this request is not valid
        HTTP/1.1, or it ended early: the connection closed inside its head, or
        before the end of a body framed by [Content-Length] or chunked coding
        (RFC 9112 §8). A body without framing ends normally when the connection
        closes.
      - [`Invalid_response_body_length]: the response has an invalid
        [Content-Length].
      - [`Connection_closed]: the connection stopped reading responses before
        any byte of the response to this request arrived: end of input, a
        previous response that closes the connection, {!shutdown}, or an error
        on an earlier response. The request may still have reached the
        server: RFC 9112 §9.3.1 lets the application send it again on a new
        connection only when its method is idempotent.
      - [`Exn]: an exception from the application or reported with
        {!report_exn}. *)

  type response_handler = Response.t -> Body.Reader.t -> unit
  type error_handler = error -> unit

  val create : ?config:Config.t -> unit -> t
  (** [create ?config ()] is a client connection with no request yet; send
      requests with {!request}. Raises [Invalid_argument] for an invalid
      [config] (see {!Config.t}). *)

  val reuse_timeout : t -> float option
  (** [reuse_timeout t] is [Some s] when no request is in progress on [t]
      and the last response kept the connection open with a [Keep-Alive]
      field that has [timeout=n] ([n] is digits; other parameters and
      invalid values are ignored). The server may close the connection [n]
      seconds after that response, so a runtime does not reuse it once [s]
      seconds have passed since the response ended: [s] is [min n 600]
      minus 2, and at least 0. [None] when there is no such hint or a
      request is in progress. *)

  val request :
     t
    -> ?flush_headers_immediately:bool
    -> Request.t
    -> error_handler:error_handler
    -> response_handler:response_handler
    -> Body.Writer.t
  (** [request t req ~error_handler ~response_handler] sends [req] on [t] and
      returns the writer for its body. [response_handler] is called once, with
      the final response.

      Interim 1xx responses other than [101 Switching Protocols] (for example
      [100 Continue] or [103 Early Hints]) are parsed and dropped; they are
      not given to [response_handler] (RFC 9110 §15.2). A [101] is final: it is
      given to [response_handler]. After a [101] response, and after a 2xx
      response to [CONNECT], the connection stops reading HTTP: the bytes that
      follow the head are left unconsumed for the protocol that takes over
      (the body given with a 2xx response to [CONNECT] receives none of them).
      An obs-fold in a response field value is replaced with one space
      (RFC 9112 §5.2).

      A request is written right away when no response is pending, or after
      the requests before it. With {!Config.max_pipelined_requests} above 1, it
      is pipelined while fewer responses than that limit are pending, when it
      and the requests before it have an idempotent method (RFC 9110 §9.2.2)
      and none may switch protocols ([CONNECT], or [Upgrade] with the
      [upgrade] connection option). Otherwise it waits until the response
      before it is complete (RFC 9112 §9.3.2). When a response ends the
      connection ([Connection: close], an HTTP/1.0 response without
      keep-alive or with [Transfer-Encoding], both [Content-Length] and
      [Transfer-Encoding], or a 204 or 304 to a method other than [HEAD] with
      [Transfer-Encoding] or a [Content-Length] other than 0), the connection
      stops writing, also in the middle of
      a request body, and the later requests get [`Connection_closed]. A
      request made after the connection stopped writing gets
      [`Connection_closed] once: from inside [request], before it returns,
      when no earlier request is pending or the connection also stopped
      reading; otherwise once the earlier responses are complete.

      Response bytes that arrive when no request waits for a response close the
      connection, also before their head is complete. Empty lines before a
      response are discarded. A [101] response to a request without an
      [Upgrade] field and the [upgrade] option of [Connection] (RFC 9110
      §7.8) gets [`Malformed_response] and closes the connection.

      Raises [Invalid_argument], naming the offending field, when the head of
      [req] is invalid, before the request is queued: a method or field name that is not a token (RFC 9110
      §9.1, §5.1), a field value with CR, LF or NUL (§5.5), a request target
      with CR, LF, NUL or space, a request target that does not fit the
      method (RFC 9112 §3.2: origin or absolute form, [authority] for
      [CONNECT], [*] for [OPTIONS]), no [Host] field in an HTTP/1.1 request
      or more than one [Host] field (RFC 9110 §7.2), [Transfer-Encoding] in
      an HTTP/1.0 request, both [Content-Length] and [Transfer-Encoding], a
      [Content-Length] that is not one repeated [1*DIGIT] value, or a
      [Transfer-Encoding] whose last coding is not [chunked] (RFC 9112 §6). *)

  val next_read_operation : t -> [ `Read | `Yield | `Close ]
  (** [next_read_operation t] returns a value describing the next operation that
      the caller should conduct on behalf of the connection. *)

  val read : t -> Bigstring.t -> off:int -> len:int -> int
  (** [read t bigstring ~off ~len] reads bytes of input from the provided range
      of [bigstring] and returns the number of bytes consumed by the connection.
      {!read} should be called after {!next_read_operation} returns a [`Read]
      value and additional input is available for the connection to consume. *)

  val read_eof : t -> Bigstring.t -> off:int -> len:int -> int
  (** [read_eof t bigstring ~off ~len] reads bytes of input from the provided
      range of [bigstring] and returns the number of bytes consumed by the
      connection. {!read_eof} should be called after {!next_read_operation}
      returns a [`Read] and an EOF has been received from the communication
      channel. The connection will attempt to consume any buffered input and
      then shutdown the HTTP parser for the connection. *)

  val next_write_operation :
     t
    -> [ `Write of Bigstring.t Iovec.t list | `Yield | `Close of int ]
  (** [next_write_operation t] returns a value describing the next operation
      that the caller should conduct on behalf of the connection. *)

  val report_write_result : t -> [ `Ok of int | `Closed ] -> unit
  (** [report_write_result t result] reports the result of the latest write
      attempt to the connection. {!report_write_result} should be called after a
      call to {!next_write_operation} that returns a [`Write buffer] value.

        {ul
        {- [`Ok n] indicates that the caller successfully wrote [n] bytes of
        output from the buffer that the caller was provided by
        {!next_write_operation}. }
        {- [`Closed] indicates that the output destination will no longer
        accept bytes from the write processor. }} *)

  val yield_reader : t -> (unit -> unit) -> unit
  (** [yield_reader t continue] registers with the connection to call
      [continue] when reading should resume. {!yield_reader} should be called
      after {!next_read_operation} returns a [`Yield] value. *)

  val yield_writer : t -> (unit -> unit) -> unit
  (** [yield_writer t continue] registers with the connection to call
      [continue] when writing should resume. {!yield_writer} should be called
      after {!next_write_operation} returns a [`Yield] value. *)

  val report_exn : t -> exn -> unit
  (** [report_exn t exn] reports that an error [exn] has been caught and that it
      has been attributed to [t]. Calling this function will switch [t] into an
      error state. Depending on the state [t] is transitioning from, it may call
      its error handler before terminating the connection. *)

  val is_closed : t -> bool
  (** [is_closed t] is [true] if both the read and write processors have been
      shutdown. When this is the case {!next_read_operation} will return
      [`Close] and {!next_write_operation} will return [`Write _] until all
      buffered output has been flushed, at which point it will also return
      `Close. *)

  val shutdown : t -> unit
  (** [shutdown connection] closes the underlying input and output channels of
      the connection, rendering it unusable for any further communication. *)
end

(** Keep-alive connections for reuse. A new TLS connection costs about 20 times
    the CPU of a request on an open one. *)
module Client_pool : sig
  type 'connection t
  (** Open connections to one server, all with the same TLS configuration and
      peer. Keep one pool for each origin and identity: any request can get any
      connection of the pool. Use a pool on one domain.

      With Miou, a connection is a task of the task that created it. One task
      that outlives the pool must make every call to [create_connection],
      {!take} and [shutdown]; a task that serves one request must not. *)

  val create :
     is_idle:('connection -> bool)
    -> is_closed:('connection -> bool)
    -> close:('connection -> unit)
    -> 'connection t
  (** [create ~is_idle ~is_closed ~close] is an empty pool. [is_idle] and
      [is_closed] are those of the runtime's [Client]. {!take} calls [close]
      once with each closed connection that it drops, to close its socket: a
      client of ache-eio or ache-miou leaves that to its caller. With Miou,
      [close] must call [Client.shutdown] before it closes the descriptor: the
      tasks of the connection can still use it, and must be awaited.
      {[
        ~close:(fun (client, fd) ->
          Ache_miou.Client.shutdown client;
          Miou_unix.close fd)
      ]}
      A connection of the pool can be the client with its socket:
      {[
        let pool =
          Client_pool.create
            ~is_idle:(fun (client, _) -> Ache_eio.Client.is_idle client)
            ~is_closed:(fun (client, _) -> Ache_eio.Client.is_closed client)
            ~close:(fun (_, socket) -> Eio.Net.close socket)

        let send request ~error_handler ~response_handler =
          let ((client, _) as connection) =
            match Client_pool.take pool with
            | Some connection -> connection
            | None -> connect ()
          in
          let body =
            Ache_eio.Client.request
              client
              request
              ~error_handler
              ~response_handler
          in
          Client_pool.add pool connection;
          body
      ]} *)

  val take : 'connection t -> 'connection option
  (** [take t] removes an idle connection from [t] and returns it, the one added
      last first. It drops the closed connections, and leaves the busy ones. The
      server can still close the connection before it reads the request: see
      [`Connection_closed] in {!Client_connection.error} for when the request
      can be sent again. *)

  val add : 'connection t -> 'connection -> unit
  (** [add t connection] puts [connection] in [t]. Add a connection right after
      its request is made: [take] returns it once the response is complete. A
      connection must be in [t] at most once.

      A pool has no size limit: after a burst it holds as many connections as
      requests ran at once, until the server or a [Keep-Alive] hint closes
      them. *)

  val remove_all : 'connection t -> 'connection list
  (** [remove_all t] empties [t] and returns its connections, idle, busy or
      closed, to shut them down and close their sockets. It does not call
      [close]. *)
end

(** {2 Testing} *)

(** Run a request handler on bytes, without sockets and without a runtime.

    The functions drive a {!Server_connection} the way a runtime does, but
    in the calling thread: they give it the input, write its output to a
    buffer, and stop when neither side can make progress. An exception that
    the request handler raises while the connection reads goes to
    {!Server_connection.report_exn}, as in the runtimes, so the error
    handler answers ([500] by default).

    {!Testing.serve} and {!Testing.serve_request} give the connection all of the input and
    the end of input, then return. They see only what the handler does
    before they return: a response that the handler gives later, for
    example when a promise resolves, is not in their result. For such a
    handler, use {!Testing.create}, {!Testing.feed} and {!Testing.output}: run
    your scheduler until the handler has responded, then call
    {!Testing.output}. The request handler
    must return without blocking, as with every runtime.

    After a protocol upgrade, the functions drive the new protocol with the
    rest of the input. *)
module Testing : sig
  val serve :
     ?config:Config.t
    -> ?error_handler:Server_connection.error_handler
    -> Server_connection.request_handler
    -> string
    -> string
  (** [serve ?config ?error_handler handler input] creates a connection that
      serves [handler], gives it [input] then the end of input, and returns
      every byte that the connection writes. [input] may hold several
      pipelined requests. *)

  val serve_request :
     ?config:Config.t
    -> ?error_handler:Server_connection.error_handler
    -> ?body:string
    -> Server_connection.request_handler
    -> Request.t
    -> Response.t * string
  (** [serve_request ?config ?error_handler ?body handler request] writes
      [request] and [body] (default: no body) as a client does, runs them
      through {!serve}, and returns the final response with its decoded body.
      When [body] is given and [request] has neither [Content-Length] nor
      [Transfer-Encoding], it adds [Content-Length]. A chunked request body
      is chunked. Interim [1xx] responses are dropped, and a chunked or
      close-delimited response body is decoded, as by
      {!Client_connection}.

      Raises [Invalid_argument] when the head of [request] is invalid (see
      {!Client_connection.request}), and [Failure] when no complete response
      comes. *)

  type t
  (** A server connection driven step by step. *)

  val create :
     ?config:Config.t
    -> ?error_handler:Server_connection.error_handler
    -> Server_connection.request_handler
    -> t
  (** [create ?config ?error_handler handler] is a connection that serves
      [handler] and has no input yet. *)

  val feed : t -> string -> unit
  (** [feed t input] gives [input] to the connection and runs it until it
      cannot progress. Raises [Invalid_argument] after {!feed_eof}. *)

  val feed_eof : t -> unit
  (** [feed_eof t] gives the end of input to the connection and runs it
      until it cannot progress. *)

  val output : t -> string
  (** [output t] runs the connection until it cannot progress, and returns
      the bytes that it wrote since the last call to [output]. *)

  val is_closed : t -> bool
  (** [is_closed t] is [true] once both the read and the write sides of the
      connection are closed. *)
end

(**/**)

(** Modules for ache's runtimes and tests. They are not part of the public
    API: semantic versioning does not cover them, and any release can change
    them. *)
module Ache_private : sig
  module Encoder = Encoder

  module Runtime : sig
    module Upgradable : sig
      include Runtime.ENGINE

      val create : Runtime.impl -> t
      val upgrade : t -> Runtime.impl -> unit
    end

    module Buffer : sig
      type t

      val create : expected:(unit -> int) -> int -> t
      (** [create ~expected size] is an empty buffer of [size] bytes.
          [expected ()] is the number of body bytes that the connection still
          reads, [max_int] when it is not known, such as [Server_connection.expected_body_bytes]. While
          it is more than [size] and reads bring [size] bytes or more, {!put}
          gets a buffer of up to 64 KiB from the domain's pool, with no room
          past the expected bytes. That buffer goes back to the pool unless
          [expected ()] is negative: a protocol that took over the connection
          may hold its bytes. *)

      val acquire : expected:(unit -> int) -> int -> t
      (** [acquire size] is [create size], with a buffer of the domain's pool
          when it has one. The buffer may hold bytes of an earlier
          connection: {!get} passes on only the bytes that {!put} read. *)

      val release : t -> unit
      (** [release t] gives the buffer of [t] to the domain's pool and leaves
          [t] empty, with no room. Call it once nothing reads into [t] any
          more and no code holds the bytes that {!get} passed: not after an
          upgrade to a protocol of the application ([`Other]), which
          receives them. *)

      val get : t -> f:(Bigstring.t -> off:int -> len:int -> int) -> int

      val unread : t -> bool
      (** [unread t] is [true] when the last {!get} consumed some bytes and
          left others. The runtime offers the rest again before it reads more
          input, so that a protocol that took over the connection receives
          them. *)

      val put :
         t
        -> f:(Bigstring.t -> off:int -> len:int -> (int -> unit) -> unit)
        -> (int -> unit)
        -> unit
    end
  end

  (** When the reads and writes of a connection end: its deadlines, its linger
      and its drain. It reads no clock and does no I/O: the runtime passes
      [now], keeps a timer for {!next}, and does what an {!action} says. *)
  module Lifecycle : sig
    type timeouts =
      { idle : float option
      ; head : float option
      ; body : float option
      ; write : float option
      ; close : float option
      }

    val check : caller:string -> timeouts -> unit

    type limits

    val limits : timeouts -> limits

    type t
    type clocks

    val clocks : unit -> clocks

    val request_starts : clocks -> unit
    (** The request handler of the connection calls it first. *)

    val server : limits -> clocks -> Server_connection.t -> t
    (** [clocks] are those of this connection only. *)

    type reuse =
      { until : float -> float
      ; close : unit -> unit
      }
    (** [until now] is the deadline of a client's idle connection,
        [Float.infinity] for none, and [close] closes it. *)

    val client : ?reuse:reuse -> unit -> t

    (** What the read side does. [Waiting_*] is a read that waits, named after
        the clock that bounds it. [Lingering]: reads only drop their input. *)
    type input =
      | Between_reads
      | Waiting_untimed
      | Waiting_idle
      | Waiting_head
      | Waiting_body
      | Waiting_close
      | Lingering
      | Receive_shut

    val input : t -> input

    val span : limits -> input -> float
    (** The most that the read deadline of that state is ahead of [now] when it
        is set. *)

    val read_deadline : t -> float
    (** [Float.infinity] for none. *)

    val write_deadline : t -> float

    val next : t -> float
    (** The earlier of both. *)

    type action =
      | Keep_waiting  (** the read goes on; {!next} may have changed *)
      | Drop_input
      (** the read that waits goes on, and it and the next ones drop their
          input until the end of input or [Shut_receive] *)
      | Shut_receive  (** reading ends now *)
      | Abort  (** the write in progress is lost, and both sides end now *)

    val expired : t -> now:float -> action
    (** The timer of {!next} passed. It may call the application and raise
        what that raises; the runtime then shuts the receive side. *)

    val drain : t -> now:float -> action
    (** {!Server_connection.drain}, and what the read that waits does then. *)

    val phase_changed : t -> bool
    (** The runtime asks after each [next_write_operation], and calls
        {!changed} when [true]: the server's close frame was queued, or the
        output that held up the reads was written. *)

    val changed : t -> now:float -> action

    val timed : t -> bool
    (** When [false], [now] is not used by {!read_starts} and {!received}. *)

    val read_starts : t -> now:float -> bool
    (** The runtime is about to read. [false]: the deadline has passed and its
        action ran, so there is nothing to read. *)

    val received : t -> now:float -> int -> bool
    (** A read returned that many bytes. [false]: drop them. *)

    val received_in_time : t -> int -> bool
    (** {!received} without the time, for a runtime that runs the timers that
        are due before the reads. Not for [Waiting_body]. *)

    val clock_runs : t -> bool
    (** A head, or the answer to a close, has a deadline. *)

    val received_at_once : t -> body:bool -> int -> unit
    (** {!read_starts} and {!received} for a read that did not wait, while no
        {!clock_runs}. [body]: the core was in the [`Body] phase. *)

    val read_failed : t -> bool
    (** A read saw the end of input or failed. [false]: the connection was
        lingering, so its core is not told, and {!shut_receive} is next. *)

    val read_closes : t -> now:(unit -> float) -> bool
    (** The core reads no more. [true]: read once and drop the input, then ask
        again. [false]: {!shut_receive}, also when the time of the linger is
        over. Only a linger calls [now]. *)

    val shut_receive : t -> bool
    (** [true] the first time: the runtime shuts down that side. No linger
        starts after it. *)

    val shut_send : t -> now:(unit -> float) -> bool
    (** As {!shut_receive}. The time limit of a linger counts from here, and
        only a linger calls [now]. *)

    val write_clock_stopped : t -> bool
    (** A write that may wait needs {!start_write_clock} first. *)

    val start_write_clock : t -> now:float -> unit
    val write_clock_runs : t -> bool

    val written : t -> now:float -> int -> unit
    (** A write that {!write_clock_runs} for wrote that many bytes. The clock
        stops, and the next write that may wait goes on from its time, or from
        zero after enough bytes. *)

    val written_at_once : t -> int -> unit
    (** A write that did not wait wrote that many bytes: they count too. *)

    val stop_write_clock : t -> unit
    (** No output waits, or a write failed: the clock starts from zero. *)
  end

  module Server_connection : sig
    val release : Server_connection.t -> unit
    (** [release t] gives the write buffer of [t] to the domain's pool when
        its writer is closed (every later write raises). Call it after the
        runtime stopped reading and writing [t]; it does nothing after the
        first time, or when the writer is open. *)

    val expected_body_bytes : Server_connection.t -> int
    (** The bytes left of the body that the connection is reading: [max_int]
        when they are not known (a chunked body, or one that the end of input
        ends), [0] when it reads no body, and [-1] once a protocol took over the connection. *)

    val write_calls_back : Server_connection.t -> bool
    (** [write_calls_back t] is [false] when the next
        [Server_connection.next_write_operation] and the
        [Server_connection.report_write_result] after it call no code of the
        application: no flush callback, request body callback, request or
        error handler, or protocol that took over the connection. *)
  end

  module Buffer_pool : sig
    val pooled : int -> int
    (** [pooled size] is the number of free buffers of [size] bytes in the
        pool of the current domain. *)

    val take : int -> Bigstring.t
    (** [take size] is a buffer of [size] bytes with any contents, from the pool
        of the current domain if it has one. *)

    val give : Bigstring.t -> unit
    (** [give buffer] puts [buffer] in the pool of the current domain. Nothing
        may read or write [buffer] after that. *)
  end

  module Server_timeouts : sig
    val default_idle : float option
    val default_head : float option
    val default_body : float option
    val default_write : float option
    val default_close : float option
    val progress_bytes : int
    val linger_without_idle_timeout : float
    val check : caller:string -> string -> float option -> unit
    val keep_alive : float option -> int option
    val handshake_limit : float option -> float option -> float option
  end

  module Clock : sig
    external monotonic :
       unit
      -> (float[@unboxed])
      = "ache_clock_monotonic_byte" "ache_clock_monotonic"
    [@@noalloc]
    (** [monotonic ()] is the time in seconds of [CLOCK_MONOTONIC]: it
        counts from an unspecified start and never steps back. *)
  end

  module Http_date : sig
    val imf_fixdate : int -> string
    (** [imf_fixdate seconds] is the IMF-fixdate (RFC 9110 §5.6.7) of
        [seconds] since the Unix epoch, such as
        [Sun, 06 Nov 1994 08:49:37 GMT]. *)

    val cached : int -> string
    (** [cached seconds] is [imf_fixdate seconds], kept per domain: it
        allocates only when [seconds] differs from the previous call in the
        same domain. *)

    val now : unit -> string
    (** [now ()] is [cached] of the current second ([time(2)]): the [Date]
        function that the runtimes give to {!Server_connection.create}. *)
  end

  module Response_descriptor : sig
    type t

    val awaiting : Request.t -> (Response.t -> Body.Reader.t -> unit) -> t
  end

  module Client_connection : sig
    val release : Client_connection.t -> unit
    (** [release t] gives the write buffer of [t], and the 64 KiB buffers of
        its encoders, to the domain's pool when its writer is closed (every
        later write raises). Call it after the runtime stopped reading and
        writing [t]; it does nothing after the first time, or when the writer
        is open. *)

    val is_waiting : Client_connection.t -> bool
    (** [is_waiting t] is [true] when [t] is open and no request waits for a
        response. *)

    val expected_body_bytes : Client_connection.t -> int
    (** The bytes left of the body that the connection is reading: [max_int]
        when they are not known (a chunked body, or one that the end of input
        ends), [0] when it reads no body. *)

    val write_calls_back : Client_connection.t -> bool
    (** [write_calls_back t] is [false] when the next
        [Client_connection.next_write_operation] and the
        [Client_connection.report_write_result] after it call no code of the
        application: no flush callback or error handler. *)
  end

  module Parse : sig
    type more =
      | Complete
      | Incomplete

    module Grammar : sig
      val request : string -> (Request.t, string) result
      val response : string -> (Response.t, string) result
      val chunk_size : string -> (int64, string) result
      val trailers : string -> (Headers.t, string) result
    end

    module Reader : sig
      type request_error =
        [ `Invalid_request of
            Request.t
            * [ `Bad_request of string
              | `Not_implemented
              | `Http_version_not_supported
              ]
        | `Parse of string
        | `Method_too_long
        | `Target_too_long
        | `Header_too_large
        ]

      type response_error =
        [ `Invalid_response_body_length of Response.t
        | `Parse of string
        | `Header_too_large
        | `Unsolicited_response
        ]

      type 'error t
      type request = request_error t
      type response = response_error t

      val request :
         max_header_size:int
        -> max_header_fields:int
        -> (Request.t -> Body.Reader.t -> unit)
        -> request

      val response :
         max_header_size:int
        -> Response_descriptor.t Queue.t
        -> response

      val read_with_more :
         _ t
        -> Bigstring.t
        -> off:int
        -> len:int
        -> more
        -> int

      val force_close : _ t -> unit
      val resume : _ t -> unit
      val next : 'error t -> [> `Read | `Start | `Close | `Error of 'error ]
    end
  end

  module Serialize : sig
    val write_request : Encoder.t -> Request.t -> unit
    val write_response : Encoder.t -> Response.t -> unit
  end
end
