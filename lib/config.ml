type t =
  { read_buffer_size : int
  ; request_body_buffer_size : int
  ; response_buffer_size : int
  ; response_body_buffer_size : int
  ; max_header_size : int
  ; max_header_fields : int
  ; proxy : bool
  ; max_pending_output : int
  ; max_discard_body : int
  ; max_pipelined_requests : int
  ; max_requests_per_connection : int option
  ; auto_continue : bool
  }

let default =
  { read_buffer_size = 0x1000
  ; request_body_buffer_size = 0x1000
  ; response_buffer_size = 0x400
  ; response_body_buffer_size = 0x1000
  ; max_header_size = 0x4000
  ; max_header_fields = 100
  ; proxy = false
  ; max_pending_output = 0x10000
  ; max_discard_body = 0x40000
  ; max_pipelined_requests = 1
  ; max_requests_per_connection = None
  ; auto_continue = false
  }

let check caller field ~min value =
  if value < min
  then
    invalid_arg
      (Printf.sprintf
         "ache.%s.create: %s must be %s"
         caller
         field
         (match min with
         | 0 -> "non-negative"
         | 1 -> "positive"
         | min -> "at least " ^ string_of_int min))

let validate ~caller t =
  check caller "read_buffer_size" ~min:1 t.read_buffer_size;
  check caller "request_body_buffer_size" ~min:0 t.request_body_buffer_size;
  check caller "response_buffer_size" ~min:0 t.response_buffer_size;
  check caller "response_body_buffer_size" ~min:0 t.response_body_buffer_size;
  check caller "max_header_size" ~min:18 t.max_header_size;
  check caller "max_header_fields" ~min:1 t.max_header_fields;
  check caller "max_pending_output" ~min:0 t.max_pending_output;
  check caller "max_discard_body" ~min:0 t.max_discard_body;
  check caller "max_pipelined_requests" ~min:1 t.max_pipelined_requests;
  match t.max_requests_per_connection with
  | Some n -> check caller "max_requests_per_connection" ~min:1 n
  | None -> ()
