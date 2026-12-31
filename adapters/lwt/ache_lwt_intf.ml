(*---------------------------------------------------------------------------- *
  Copyright (c) 2019-2020 António Nuno Monteiro * * All rights reserved. * *
  Redistribution and use in source and binary forms, with or without *
  modification, are permitted provided that the following conditions are met: *
  * 1. Redistributions of source code must retain the above copyright notice, *
  this list of conditions and the following disclaimer. * * 2. Redistributions
  in binary form must reproduce the above copyright * notice, this list of
  conditions and the following disclaimer in the * documentation and/or other
  materials provided with the distribution. * * 3. Neither the name of the
  copyright holder nor the names of its * contributors may be used to endorse or
  promote products derived from this * software without specific prior written
  permission. * * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND
  CONTRIBUTORS "AS IS" * AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT
  NOT LIMITED TO, THE * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A
  PARTICULAR PURPOSE * ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR
  CONTRIBUTORS BE * LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
  EXEMPLARY, OR * CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
  PROCUREMENT OF * SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
  OR BUSINESS * INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY,
  WHETHER IN * CONTRACT, STRICT LIABILITY, OR TORT (INCLUDING NEGLIGENCE OR
  OTHERWISE) * ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF
  ADVISED OF THE * POSSIBILITY OF SUCH DAMAGE.
  *---------------------------------------------------------------------------*)

module Clock = struct
  type t =
    { now : unit -> float
    ; sleep : float -> unit Lwt.t
    }
end

module type IO = sig
  type socket
  type addr

  val read : socket -> Ache.Bigstring.t -> off:int -> len:int -> int Lwt.t

  val writev :
     socket
    -> Ache.Bigstring.t Ache.Iovec.t list
    -> [ `Closed | `Ok of int ] Lwt.t

  val shutdown_receive : socket -> unit
  val shutdown_send : socket -> unit
  val close : socket -> unit Lwt.t
end

module type Server = sig
  type socket
  type addr

  val create_connection_handler :
     ?config:Ache.Config.t
    -> ?clock:Clock.t
    -> ?idle_timeout:float option
    -> ?head_timeout:float option
    -> ?body_timeout:float option
    -> ?write_timeout:float option
    -> ?close_timeout:float option
    -> ?date:bool
    -> ?stop:unit Lwt.t
    -> ?grace:float
    -> request_handler:(addr -> Ache.Request_descriptor.t -> unit)
    -> error_handler:(addr -> Ache.Server_connection.error_handler)
    -> socket
    -> addr
    -> unit Lwt.t

  val linger_without_idle_timeout : float
  (** Seconds a connection without [idle_timeout] waits for the peer to
      close after its last write: 2.0. *)
end

module type Client = sig
  type socket
  type t

  val create_connection : ?config:Ache.Config.t -> socket -> t Lwt.t

  val request :
     t
    -> ?flush_headers_immediately:bool
    -> Ache.Request.t
    -> error_handler:Ache.Client_connection.error_handler
    -> response_handler:Ache.Client_connection.response_handler
    -> Ache.Body.Writer.t
  (** [request] is {!Ache.Client_connection.request}. When no request waits
      for a response and response bytes already arrived (a read returned them
      or, for {!Ache_lwt.module-Client}, they wait on the socket), or the end of
      input did, it first closes the connection: the request then gets
      [`Connection_closed]. *)

  val shutdown : t -> unit Lwt.t
  val is_closed : t -> bool

  val is_idle : t -> bool
  (** [is_idle t] is [true] when [t] is open, no request waits for a response
      and [t] can be reused. It first looks at [t] as {!request} does, and
      closes it for the same reasons. For {!Ache.Client_pool}. *)

  val upgrade : t -> Ache.Runtime.impl -> unit
end
