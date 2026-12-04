type more =
  | Complete
  | Incomplete

module Grammar : sig
  (** Each function parses a complete input and never raises. *)

  val request : string -> (Request.t, string) result
  (** Request line and header section, with the final CRLF. *)

  val response : string -> (Response.t, string) result
  (** Status line and header section, with the final CRLF. *)

  val chunk_size : string -> (int64, string) result
  (** Chunk-size line with its CRLF. Chunk extensions are parsed and
      discarded. *)

  val trailers : string -> (Headers.t, string) result
  (** Trailer section after the last chunk, with the final CRLF. *)
end

module Reader : sig
  type request_error =
    [ `Invalid_request of Request.t * Request.error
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

  type ('head, 'error) t
  type request = (Request.t, request_error) t
  type response = (Response.t, response_error) t

  val may_switch_protocols : Request.t -> bool
  (** [CONNECT], or an [Upgrade] field with the [upgrade] connection option. *)

  val seen_may_switch_protocols : int -> Request.t -> bool
  (** [seen_may_switch_protocols (seen t) request] is
      [may_switch_protocols request] for the last request head [t] read. *)

  val seen : request -> int
  (** The {!Message.Seen} bits of the fields of the last request head read,
      set before its handler runs. *)

  val request :
     max_header_size:int
    -> max_header_fields:int
    -> (Request.t -> Body.Reader.t -> unit)
    -> request
  (** After a request that may switch protocols (CONNECT, or an [Upgrade]
      field with the [upgrade] connection option), the reader consumes nothing
      past the end of that message until {!resume}. *)

  val response :
     max_header_size:int
    -> Response_descriptor.t Queue.t
    -> response

  val body_remaining : (_, _) t -> Body.Reader.t -> int64 option
  (** The bytes of [body] the reader has yet to read: [Some n] for a body
      framed by Content-Length, [None] while a chunked body is unfinished,
      [Some 0L] once the reader is past [body]. *)

  val read_with_more :
     (_, _) t
    -> Bigstring.t
    -> off:int
    -> len:int
    -> more
    -> int
  (** Returns the number of bytes consumed. A head, chunk-size line or trailer
      section that is still incomplete consumes all the bytes it was given.
      Nothing is consumed after a message that may switch protocols until the
      response decides. A bad byte is rejected in the read that brings it, also
      in a line split across reads. *)

  val in_body : (_, _) t -> Body.Reader.t -> bool
  (** [in_body t body] is [true] while [t] reads [body], and after [t] failed
      inside [body]. *)

  val between_messages : (_, _) t -> bool
  (** [between_messages t] is [true] when [t] read every message it started
      to the end. It is [false] while a head or body is partly read, after a
      failure, and after a {!force_close} inside a message. *)

  val force_close : (_, _) t -> unit
  (** Closes the reader. After a partial head, chunk-size line or trailer
      section, the reader drops the buffered bytes and the bytes of later
      reads. *)

  val is_closed : (_, _) t -> bool

  val pause : (_, _) t -> unit
  (** Stops parsing at the end of the current message until {!resume}. *)

  val resume : (_, _) t -> unit
  (** Continues parsing after a request that may switch protocols, once its
      response does not switch. *)

  val next : (_, 'error) t -> [> `Read | `Start | `Close | `Error of 'error ]

  val has_failed : (_, _) t -> bool
  (** [has_failed t] is [true] when {!next} is [`Error _]. *)

  val on_wakeup : (_, _) t -> (unit -> unit) -> unit
  val wakeup : (_, _) t -> unit
end
