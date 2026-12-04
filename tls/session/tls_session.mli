(** One TLS connection over a byte stream, for the ache TLS adapters.

    It feeds received bytes to {!Tls.Engine}, keeps the decrypted bytes until
    the adapter reads them, and joins the buffers of a write into TLS records.
    It does no I/O. *)

type t =
  { mutable state : Tls.Engine.state
  ; plain : string Queue.t
  ; mutable plain_off : int
  ; mutable decrypted : Bytes.t
  ; mutable decrypted_off : int
  ; mutable decrypted_end : int
  ; mutable close_notify_received : bool
  ; mutable tcp_eof : bool
  ; mutable close_notify_sent : bool
  ; mutable failure : Tls.Engine.failure option
  }
(** Use the functions below, not the fields. *)

val create : Tls.Engine.state -> t
(** [create state] is a session that starts at [state]. *)

val state : t -> Tls.Engine.state
(** [state t] is the current state of the TLS engine. *)

val abort : t -> unit
(** [abort t] marks [t] as ended in both directions: {!ended} is [true] and
    {!send} gives [`Closed]. *)

val feed : t -> string -> (string option, Tls.Engine.failure * string) result
(** [feed t raw] gives the received bytes [raw] to the engine. [Ok response] is
    the bytes to send to the peer, if any. [Error (failure, response)] aborts
    [t]: [response] is the alert to send. The engine can keep a reference to
    [raw] for a partial record: do not write [raw] again. *)

val buffered : t -> bool
(** [buffered t] is [true] when decrypted bytes wait for {!read}. *)

val feed_record :
   t
  -> string
  -> off:int
  -> len:int
  -> (string option, Tls.Engine.failure * string) result
(** [feed_record t buf ~off ~len] is {!feed} for one whole TLS record at
    [buf.[off]], decrypted in place into [t]. It keeps no reference to [buf].

    @raise Invalid_argument if {!buffered} [t]. *)

val set_tcp_eof : t -> unit
(** [set_tcp_eof t] records the end of the TCP input. *)

val ended : t -> bool
(** [ended t] is [true] after a [close_notify] or the end of the TCP input. *)

val status :
   t
  -> close_delimited:bool
  -> [> `Data | `Eof | `Need_input | `Truncated ]
(** [status t ~close_delimited] says what a read gets now: decrypted bytes, the
    end of input, or nothing yet. A TCP end without [close_notify] is
    [`Truncated] when the body ends with the connection
    ([close_delimited]), and [`Eof] otherwise. *)

val read : t -> Ache.Bigstring.t -> off:int -> len:int -> int
(** [read t buffer ~off ~len] copies up to [len] decrypted bytes to [buffer] at
    [off] and returns their count. It needs {!buffered} [t]. *)

val has_response_byte : t -> bool
(** [has_response_byte t] is [true] when the decrypted bytes hold a byte other
    than CR or LF. *)

val waiting : t -> bool
(** [waiting t] is [ended t || has_response_byte t]. *)

val send :
   t
  -> Ache.Bigstring.t Ache.IOVec.t list
  -> [> `Closed | `Not_ready | `Records of int * string ]
(** [send t iovecs] encrypts all of [iovecs]. [`Records (n, wire)] is the [n]
    bytes taken and the records to write. [`Not_ready] is a handshake in
    progress; [`Closed] follows {!close_notify} or {!abort}. *)

val send_into :
   t
  -> Ache.Bigstring.t Ache.IOVec.t list
  -> Ache.Bigstring.t
  -> off:int
  -> len:int
  -> [> `Closed | `Not_ready | `Records of int * int ]
(** [send_into t iovecs buffer ~off ~len] encrypts at most one record (16 KiB)
    of [iovecs] into [buffer] at [off]. [`Records (n, m)] is the [n] bytes
    taken and the [m] bytes written.

    @raise Invalid_argument if [len] is less than 2{^ 14} + 261. *)

val close_notify : t -> string option
(** [close_notify t] is the [close_notify] alert to send, the first time only.
    *)

val close_delimited : Ache.Request.t -> Ache.Response.t -> bool
(** [close_delimited request response] is [true] when the body of [response]
    ends with the connection. *)

type peer =
  [ `Host of [ `host ] Domain_name.t
  | `Ip of Ipaddr.t
  | `Insecure_no_name_check
  ]
(** The name that a client checks in the server certificate. *)

val client_config : Tls.Config.client -> peer -> Tls.Config.client
(** [client_config config peer] is [config] that checks [peer]. *)

val check_server_config : caller:string -> Tls.Config.server -> unit
(** @raise Invalid_argument
      if the configuration has [zero_rtt > 0]: ache does not accept TLS 1.3
      early data, which can be replayed. *)
