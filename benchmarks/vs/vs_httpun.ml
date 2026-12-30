open Httpun

module Http = struct
  type reqd = Reqd.t
  type reader = Body.Reader.t
  type writer = Body.Writer.t
  type response = Response.t

  type flushed =
    [ `Written
    | `Closed
    ]

  let target reqd = (Reqd.request reqd).Request.target
  let header reqd name = Headers.get (Reqd.request reqd).Request.headers name
  let request_body = Reqd.request_body
  let schedule_read = Body.Reader.schedule_read

  let response status headers =
    Response.create ~headers:(Headers.of_list headers) (status :> Status.t)

  let respond_with_string = Reqd.respond_with_string
  let respond_with_bigstring = Reqd.respond_with_bigstring

  let respond_with_streaming reqd response =
    Reqd.respond_with_streaming reqd response

  let write_bigstring = Body.Writer.write_bigstring
  let schedule_bigstring = Body.Writer.schedule_bigstring
  let x10_lease () = None
  let flush = Body.Writer.flush
  let close_writer = Body.Writer.close
  let writer_is_closed = Body.Writer.is_closed
  let websocket_echo = None
end

module Handler = Vs.Make (Http)

let config (s : Vs.settings) =
  { Config.read_buffer_size = s.read_buffer_size
  ; request_body_buffer_size = s.request_body_buffer_size
  ; response_buffer_size = s.response_buffer_size
  ; response_body_buffer_size = s.response_body_buffer_size
  }

let error_handler ?request:_ _ start_response =
  Body.Writer.close (start_response Headers.empty)
