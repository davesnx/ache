module Bigstring = Bigstring
module Headers = Headers
module Iovec = Iovec
module Runtime = Runtime
module Method = Method
module Request_descriptor = Request_descriptor
module Request = Request

module Response = struct
  include Response

  type prepared = Serialize.prepared

  let prepare = Serialize.prepare
end

module Status = Status
module Version = Version
module Body = Body
module Config = Config
module Server_connection = Server_connection
module Client_connection = Client_connection
module Websocket = Websocket
module Testing = Testing

module Ache_private = struct
  module Encoder = Encoder

  module Runtime = struct
    type impl = Runtime.impl

    module Upgradable = Runtime.Upgradable
    module Buffer = Runtime.Buffer
  end

  module Server_connection = struct
    let release = Server_connection.release
    let write_calls_back = Server_connection.write_calls_back
    let expected_body_bytes = Server_connection.expected_body_bytes
  end

  module Buffer_pool = struct
    let pooled = Buffer_pool.pooled
  end

  module Http_date = Http_date
  module Server_timeouts = Server_timeouts
  module Client_reuse = Client_reuse
  module Deadlines = Deadlines
  module Lifecycle = Lifecycle
  module Websocket_mailbox = Websocket_mailbox
  module Clock = Clock

  module Response_descriptor = struct
    type t = Response_descriptor.t

    let awaiting request response_handler =
      let fields_length = Serialize.checked_request_fields_length request in
      let writer = Serialize.Writer.create () in
      let respd =
        Response_descriptor.create
          ~error_handler:ignore
          ~writer
          ~response_handler
          ~fields_length
          request
          (Body.Writer.create_empty ~writer)
      in
      Response_descriptor.write_request respd;
      respd
  end

  module Client_connection = struct
    let release = Client_connection.release
    let is_waiting = Client_connection.is_waiting
    let write_calls_back = Client_connection.write_calls_back
  end

  module Parse = Parse
  module Serialize = Serialize
end
