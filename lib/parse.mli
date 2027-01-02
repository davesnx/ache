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

  type 'error t
  type request = request_error t
  type response = response_error t

  val may_switch_protocols : Request.t -> bool
  (** [CONNECT], or an [Upgrade] field with the [upgrade] connection option. *)

  val is_paused : request -> bool
  (** While the handler of {!request} runs, [is_paused t] is
      [may_switch_protocols] of its request. *)

  val connection : request -> string list
  (** The values of the [Connection] fields of the last request head read. *)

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

  val client_response :
     max_header_size:int
    -> Response_descriptor.t Queue.t
    -> response
  (** Only for the client's FIFO: descriptors are appended once and removed
      only from the front. *)

  val reset_response_cursor : response -> unit
  (** Release the traversal when the client removes the front descriptor. *)

  val fixed_body_exceeds : _ t -> Body.Reader.t -> int -> bool
  (** Whether [body] has a known unread length above the nonnegative limit.
      A chunk size does not give the length of the whole body. *)

  val take_body_input : _ t -> Body.Reader.t -> len:int -> bool
  (** For a borrowable non-EOF read inside the active body, advance framing if
      the scheduled callback can consume the input directly. On [true] the
      caller must immediately pass the slice to [Body.Reader.deliver_input]. *)

  val read_with_more : _ t -> Bigstring.t -> off:int -> len:int -> more -> int
  (** Returns the number of bytes consumed. A head, chunk-size line or trailer
      section that is still incomplete consumes all the bytes it was given.
      Nothing is consumed after a message that may switch protocols until the
      response decides. A bad byte is rejected in the read that brings it, also
      in a line split across reads. *)

  val expected_body_bytes : _ t -> int
  (** The bytes left of the body or chunk being read: [max_int] when only the
      end of input ends it, [0] outside of one. *)

  val in_body : _ t -> Body.Reader.t -> bool
  (** [in_body t body] is [true] while [t] reads [body], and after [t] failed
      inside [body]. *)

  val between_messages : _ t -> bool
  (** [between_messages t] is [true] when [t] read every message it started
      to the end. It is [false] while a head or body is partly read, after a
      failure, and after a {!force_close} inside a message. *)

  val in_head : _ t -> bool
  (** [in_head t] is [true] when [t] read a part of a message head. Empty
      lines before the head do not count. *)

  val reject_unsolicited : response -> unit
  (** [reject_unsolicited t] fails [t] with [`Unsolicited_response]. *)

  val force_close : _ t -> unit
  (** Closes the reader. After a partial head, chunk-size line or trailer
      section, the reader drops the buffered bytes and the bytes of later
      reads. *)

  val is_closed : _ t -> bool

  val pause : _ t -> unit
  (** Stops parsing at the end of the current message until {!resume}. *)

  val resume : _ t -> unit
  (** Continues parsing after a request that may switch protocols, once its
      response does not switch. *)

  val next : 'error t -> [> `Read | `Start | `Close | `Error of 'error ]

  val has_failed : _ t -> bool
  (** [has_failed t] is [true] when {!next} is [`Error _]. *)

  val on_wakeup : _ t -> (unit -> unit) -> unit
  val wakeup : _ t -> unit
end
