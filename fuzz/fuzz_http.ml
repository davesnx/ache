open Ache

let max_steps = 50_000

let headers_to_string headers =
  String.concat
    ";"
    (List.map
       (fun (k, v) -> Printf.sprintf "%S:%S" k v)
       (Headers.to_list headers))

let request_summary { Request.meth; target; version; headers } =
  Printf.sprintf
    "%S %S %s [%s]"
    (Method.to_string meth)
    target
    (Version.to_string version)
    (headers_to_string headers)

let response_summary { Response.version; status; reason; headers } =
  Printf.sprintf
    "%s %d %S [%s]"
    (Version.to_string version)
    (Status.to_code status)
    reason
    (headers_to_string headers)

let server_error_tag = function
  | `Bad_request _ -> "Bad_request"
  | `Not_implemented -> "Not_implemented"
  | `Http_version_not_supported -> "Http_version_not_supported"
  | `Uri_too_long -> "Uri_too_long"
  | `Internal_server_error -> "Internal_server_error"
  | `Request_header_fields_too_large -> "Request_header_fields_too_large"
  | `Request_timeout -> "Request_timeout"
  | `Exn exn -> Printexc.to_string exn

let client_error_tag = function
  | `Malformed_response msg -> "Malformed_response " ^ msg
  | `Invalid_response_body_length r ->
    "Invalid_response_body_length " ^ response_summary r
  | `Connection_closed -> "Connection_closed"
  | `Exn exn -> Printexc.to_string exn

let read_op_to_string = function
  | `Read -> "read"
  | `Yield -> "yield"
  | `Close -> "close"

let write_op_to_string = function
  | `Write _ -> "write"
  | `Yield -> "yield"
  | `Close n -> Printf.sprintf "close %d" n

module Dummy_upgrade = struct
  type t =
    { mutable closed : bool
    ; mutable received : int
    }

  let create () = { closed = false; received = 0 }
  let next_read_operation t = if t.closed then `Close else `Read

  let read t _bs ~off:_ ~len =
    t.received <- t.received + len;
    len

  let read_eof t _bs ~off:_ ~len =
    t.received <- t.received + len;
    t.closed <- true;
    len

  let yield_reader _ _ = ()
  let next_write_operation t = if t.closed then `Close 0 else `Yield
  let report_write_result _ _ = ()
  let yield_writer _ _ = ()
  let report_exn t _ = t.closed <- true
  let is_closed t = t.closed
  let shutdown t = t.closed <- true
end

let trim_ows s =
  let len = String.length s in
  let rec left i =
    if i < len && (s.[i] = ' ' || s.[i] = '\t') then left (i + 1) else i
  in
  let rec right i =
    if i > 0 && (s.[i - 1] = ' ' || s.[i - 1] = '\t') then right (i - 1) else i
  in
  let l = left 0 in
  let r = right len in
  if l >= r then "" else String.sub s l (r - l)

let can_upgrade (req : Request.t) =
  match req.meth with
  | `CONNECT -> true
  | _ ->
    req.version.major = 1
    && req.version.minor >= 1
    && Headers.mem req.headers "upgrade"
    && List.exists
         (fun v ->
            List.exists
              (fun tok -> Headers.ci_equal (trim_ows tok) "upgrade")
              (String.split_on_char ',' v))
         (Headers.get_multi req.headers "connection")

type server_mode =
  | After_body
  | Immediately
  | Without_reading
  | Informational_100
  | Streaming
  | Upgrade
  | Tight_limits
  | Roundtrip_output

let server_mode_of_int n =
  match n land 7 with
  | 0 -> After_body
  | 1 -> Immediately
  | 2 -> Without_reading
  | 3 -> Informational_100
  | 4 -> Streaming
  | 5 -> Upgrade
  | 6 -> Tight_limits
  | _ -> Roundtrip_output

type trace =
  { events : string list
  ; output : string
  ; consumed : int
  ; read_op : string
  ; write_op : string
  }

let read_body_checked ~label body ~on_done =
  let buf = Buffer.create 64 in
  let finished = ref false in
  let finish kind =
    if !finished
    then Fuzz_util.fail "%s: body terminated more than once (%s)" label kind;
    finished := true;
    on_done (Buffer.contents buf) kind
  in
  let rec on_read bs ~off ~len =
    if !finished
    then Fuzz_util.fail "%s: on_read called after body completion" label;
    Buffer.add_string buf (Bigstring.substring bs ~off ~len);
    Body.Reader.schedule_read body ~on_error ~on_read ~on_eof
  and on_eof () = finish "eof"
  and on_error () = finish "error" in
  Body.Reader.schedule_read body ~on_error ~on_read ~on_eof

let make_drainer ~next_write ~report_write ~partial_write ~write_closed output =
  let writes = ref 0 in
  let rec drain () =
    incr writes;
    if !writes > max_steps
    then Fuzz_util.fail "write loop exceeded %d steps" max_steps;
    match next_write () with
    | `Write iovecs ->
      let total = Fuzz_util.iovecs_length iovecs in
      if total <= 0
      then Fuzz_util.fail "next_write_operation returned empty `Write";
      if write_closed && !writes >= 3
      then (
        report_write `Closed;
        drain ())
      else
        let n =
          if partial_write then Int.min total (1 + (!writes mod 7)) else total
        in
        Buffer.add_string output (Fuzz_util.iovecs_prefix iovecs n);
        report_write (`Ok n);
        drain ()
    | `Yield | `Close _ -> ()
  in
  drain

let drive_reader ~next_read ~read ~read_eof ~drain ~on_step ~eof chunks =
  let pending = ref "" in
  let consumed = ref 0 in
  let steps = ref 0 in
  let tick () =
    incr steps;
    if !steps > max_steps
    then Fuzz_util.fail "read loop exceeded %d steps" max_steps
  in
  let offer where f =
    tick ();
    let len = String.length !pending in
    let bs = Fuzz_util.padded_bigstring !pending in
    let n = f bs ~off:Fuzz_util.pad ~len in
    if n < 0 || n > len
    then
      Fuzz_util.fail "%s returned out-of-range count %d for len %d" where n len;
    consumed := !consumed + n;
    pending := String.sub !pending n (len - n);
    n
  in
  let rec pump () =
    tick ();
    on_step !steps;
    match next_read () with
    | `Read when !pending <> "" ->
      if offer "read" read > 0
      then pump ()
      else (
        drain ();
        match next_read () with `Read -> drain () | `Yield | `Close -> pump ())
    | `Yield ->
      drain ();
      if next_read () = `Read && !pending <> "" then pump ()
    | `Read | `Close -> drain ()
  in
  List.iter
    (fun chunk ->
       pending := !pending ^ chunk;
       pump ())
    chunks;
  (if eof
   then
     let rec finish_eof () =
       pump ();
       match next_read () with
       | `Read ->
         let n = offer "read_eof" read_eof in
         if n > 0 then finish_eof () else pump ()
       | `Yield | `Close -> ()
     in
     finish_eof ());
  !consumed

let run_server
      ~mode
      ~max_header_size
      ~eof
      ~partial_write
      ~do_drain
      ~write_closed
      chunks
  =
  let config =
    match mode with
    | Tight_limits ->
      { Config.default with
        max_header_size = Int.min max_header_size 256
      ; max_header_fields = 8
      ; max_discard_body = 64
      ; max_requests_per_connection = Some 2
      ; auto_continue = true
      }
    | Informational_100 ->
      { Config.default with max_header_size; auto_continue = false }
    | _ -> { Config.default with max_header_size }
  in
  let events = ref [] in
  let event fmt = Printf.ksprintf (fun s -> events := s :: !events) fmt in
  let output = Buffer.create 256 in
  let req_count = ref 0 in
  let errored = ref false in
  let upgraded = ref false in
  let request_handler reqd =
    if !errored
    then Fuzz_util.fail "server: request_handler called after error_handler";
    incr req_count;
    let i = !req_count in
    let req = Request_descriptor.request reqd in
    event "request %d %s" i (request_summary req);
    let reply_ok body_str =
      match
        Request_descriptor.error_code reqd, Request_descriptor.response reqd
      with
      | None, None ->
        Request_descriptor.respond_with_string
          reqd
          (Response.create `OK)
          body_str
      | _ -> ()
    in
    let body = Request_descriptor.request_body reqd in
    let label = Printf.sprintf "server body %d" i in
    match mode with
    | After_body | Tight_limits | Roundtrip_output ->
      read_body_checked ~label body ~on_done:(fun data kind ->
        event "body %d %S %s" i data kind;
        reply_ok "ok")
    | Immediately ->
      reply_ok "ok";
      read_body_checked ~label body ~on_done:(fun data kind ->
        event "body %d %S %s" i data kind)
    | Without_reading -> reply_ok "ok"
    | Informational_100 ->
      Request_descriptor.respond_with_informational
        reqd
        (Response.create `Continue);
      read_body_checked ~label body ~on_done:(fun data kind ->
        event "body %d %S %s" i data kind;
        reply_ok "ok")
    | Streaming ->
      read_body_checked ~label body ~on_done:(fun data kind ->
        event "body %d %S %s" i data kind;
        match
          Request_descriptor.error_code reqd, Request_descriptor.response reqd
        with
        | None, None ->
          let writer =
            Request_descriptor.respond_with_streaming reqd (Response.create `OK)
          in
          if String.length data > 0 then Body.Writer.write_string writer data;
          Body.Writer.write_string writer "ok";
          Body.Writer.close writer
        | _ -> ())
    | Upgrade ->
      if can_upgrade req
      then (
        upgraded := true;
        let impl =
          Runtime.make (module Dummy_upgrade) (Dummy_upgrade.create ())
        in
        let headers =
          match req.meth with
          | `CONNECT -> Headers.empty
          | _ -> Headers.of_list [ "upgrade", "proto"; "connection", "Upgrade" ]
        in
        Request_descriptor.respond_with_upgrade reqd headers impl)
      else
        read_body_checked ~label body ~on_done:(fun data kind ->
          event "body %d %S %s" i data kind;
          reply_ok "ok")
  in
  let error_handler ?request err start_response =
    if !errored
    then Fuzz_util.fail "server: error_handler called more than once";
    errored := true;
    event
      "error %s%s"
      (server_error_tag err)
      (match request with None -> "" | Some r -> " " ^ request_summary r);
    let writer = start_response Headers.empty in
    Body.Writer.close writer
  in
  let conn =
    match mode with
    | Tight_limits ->
      Server_connection.create
        ~config
        ~error_handler
        ~date:(fun () -> "Sun, 06 Nov 1994 08:49:37 GMT")
        ~keep_alive_timeout:5
        request_handler
    | _ -> Server_connection.create ~config ~error_handler request_handler
  in
  let drain =
    make_drainer
      ~next_write:(fun () -> Server_connection.next_write_operation conn)
      ~report_write:(Server_connection.report_write_result conn)
      ~partial_write
      ~write_closed
      output
  in
  let drained = ref false in
  let on_step step =
    if do_drain && (not !drained) && step = 3
    then (
      drained := true;
      Server_connection.drain conn)
  in
  let consumed =
    drive_reader
      ~next_read:(fun () -> Server_connection.next_read_operation conn)
      ~read:(Server_connection.read conn)
      ~read_eof:(Server_connection.read_eof conn)
      ~drain
      ~on_step
      ~eof
      chunks
  in
  ignore (Server_connection.read_timeout conn);
  ignore (Server_connection.lingers conn : bool);
  ignore (Server_connection.upgrade_state conn);
  ignore (Server_connection.is_closed conn : bool);
  let events = List.rev !events in
  let read_op = Server_connection.next_read_operation conn in
  let write_op = Server_connection.next_write_operation conn in
  let consumed = if !errored || read_op = `Close then -1 else consumed in
  if do_drain then Server_connection.shutdown conn;
  let out_str = Buffer.contents output in
  { events
  ; output = out_str
  ; consumed
  ; read_op = read_op_to_string read_op
  ; write_op = write_op_to_string write_op
  }

let make_client_request meth target extra_headers =
  Request.create
    meth
    target
    ~headers:(Headers.of_list (("host", "example.com") :: extra_headers))

let client_requests_of_int n =
  match n land 7 with
  | 0 -> [ make_client_request `GET "/" [], false ]
  | 1 -> [ make_client_request `HEAD "/" [], false ]
  | 2 -> [ make_client_request `CONNECT "example.com:443" [], false ]
  | 3 -> [ make_client_request `POST "/" [], true ]
  | 4 ->
    [ ( make_client_request
          `GET
          "/"
          [ "upgrade", "websocket"; "connection", "Upgrade" ]
      , false )
    ]
  | 5 ->
    [ make_client_request `GET "/1" [], false
    ; make_client_request `GET "/2" [], false
    ; make_client_request `HEAD "/3" [], false
    ]
  | 6 ->
    [ make_client_request `OPTIONS "*" [], false
    ; make_client_request `GET "/" [], false
    ]
  | _ -> [ make_client_request `PUT "/item" [], true ]

let run_client
      ~req_sel
      ~max_header_size
      ~eof
      ~partial_write
      ~do_shutdown
      ~write_closed
      chunks
  =
  let config =
    { Config.default with max_pipelined_requests = 4; max_header_size }
  in
  let events = ref [] in
  let event fmt = Printf.ksprintf (fun s -> events := s :: !events) fmt in
  let output = Buffer.create 256 in
  let conn = Client_connection.create ~config () in
  let drain =
    make_drainer
      ~next_write:(fun () -> Client_connection.next_write_operation conn)
      ~report_write:(Client_connection.report_write_result conn)
      ~partial_write
      ~write_closed
      output
  in
  let reqs = client_requests_of_int req_sel in
  let seen_response = Hashtbl.create 4 in
  let complete = Hashtbl.create 4 in
  let errored = Hashtbl.create 4 in
  let tunnel = ref false in
  List.iteri
    (fun i (req, with_body) ->
       let writer =
         Client_connection.request
           conn
           req
           ~error_handler:(fun err ->
             if Hashtbl.mem complete i
             then
               Fuzz_util.fail
                 "client: request %d got error %s after response completed"
                 i
                 (client_error_tag err);
             if Hashtbl.mem errored i
             then
               Fuzz_util.fail
                 "client: request %d got second error %s"
                 i
                 (client_error_tag err);
             Hashtbl.replace errored i ();
             event "error %d %s" i (client_error_tag err))
           ~response_handler:(fun resp body ->
             if Hashtbl.mem seen_response i
             then
               Fuzz_util.fail
                 "client: request %d got second response_handler call"
                 i;
             Hashtbl.replace seen_response i ();
             event "response %d %s" i (response_summary resp);
             if
               resp.status = `Switching_protocols
               || (req.meth = `CONNECT && Status.is_successful resp.status)
             then tunnel := true;
             let label = Printf.sprintf "client body %d" i in
             read_body_checked ~label body ~on_done:(fun data kind ->
               if kind = "eof" then Hashtbl.replace complete i ();
               event "body %d %S %s" i data kind))
       in
       if with_body then Body.Writer.write_string writer "payload";
       Body.Writer.close writer)
    reqs;
  drain ();
  let shut = ref false in
  let on_step step =
    if do_shutdown && (not !shut) && step = 3
    then (
      shut := true;
      Client_connection.shutdown conn)
  in
  let consumed =
    drive_reader
      ~next_read:(fun () -> Client_connection.next_read_operation conn)
      ~read:(Client_connection.read conn)
      ~read_eof:(Client_connection.read_eof conn)
      ~drain
      ~on_step
      ~eof
      chunks
  in
  (match Client_connection.reuse_timeout conn with
  | None -> ()
  | Some s when s >= 0.0 -> ()
  | Some s -> Fuzz_util.fail "client: negative reuse_timeout %f" s);
  ignore (Client_connection.is_closed conn : bool);
  let events = List.rev !events in
  let read_op = Client_connection.next_read_operation conn in
  let write_op = Client_connection.next_write_operation conn in
  let consumed =
    if Hashtbl.length errored > 0
    then -1
    else if !tunnel
    then consumed
    else if read_op = `Close
    then -1
    else consumed
  in
  { events
  ; output = ""
  ; consumed
  ; read_op = read_op_to_string read_op
  ; write_op = write_op_to_string write_op
  }

let check_roundtrip_output out =
  if String.length out > 0
  then
    ignore
      (run_client
         ~req_sel:0
         ~max_header_size:16384
         ~eof:true
         ~partial_write:false
         ~do_shutdown:false
         ~write_closed:false
         [ out ]
       : trace)

let assert_same_trace label a b =
  if a <> b
  then
    Fuzz_util.fail
      "%s split mismatch:\n\
       single: events=[%s] out=%S consumed=%d read=%s write=%s\n\
       split:  events=[%s] out=%S consumed=%d read=%s write=%s"
      label
      (String.concat "; " a.events)
      a.output
      a.consumed
      a.read_op
      a.write_op
      (String.concat "; " b.events)
      b.output
      b.consumed
      b.read_op
      b.write_op

let run input =
  let len = String.length input in
  if len < 2
  then ()
  else
    let b0 = Char.code input.[0] in
    let b1 = Char.code input.[1] in
    let payload = String.sub input 2 (len - 2) in
    let split_mode = b1 land 7 in
    let eof = b1 land 8 <> 0 in
    let max_header_size = if b1 land 16 <> 0 then 64 else 16384 in
    let partial_write = b1 land 32 <> 0 in
    let do_drain = b1 land 64 <> 0 in
    let write_closed = b1 land 128 <> 0 in
    let chunks = Fuzz_util.split_chunks ~mode:split_mode payload in
    match b0 land 3 with
    | 0 ->
      let mode = server_mode_of_int (b0 lsr 2) in
      let t =
        run_server
          ~mode
          ~max_header_size
          ~eof
          ~partial_write
          ~do_drain
          ~write_closed
          chunks
      in
      if mode = Roundtrip_output then check_roundtrip_output t.output
    | 1 ->
      ignore
        (run_client
           ~req_sel:(b0 lsr 2)
           ~max_header_size
           ~eof
           ~partial_write
           ~do_shutdown:do_drain
           ~write_closed
           chunks
         : trace)
    | 2 ->
      let req_sel =
        match (b0 lsr 2) land 3 with 0 -> 0 | 1 -> 1 | 2 -> 5 | _ -> 6
      in
      let single =
        run_client
          ~req_sel
          ~max_header_size
          ~eof:true
          ~partial_write:false
          ~do_shutdown:false
          ~write_closed:false
          [ payload ]
      in
      let split =
        run_client
          ~req_sel
          ~max_header_size
          ~eof:true
          ~partial_write:false
          ~do_shutdown:false
          ~write_closed:false
          chunks
      in
      assert_same_trace "client" single split
    | _ ->
      let mode =
        match (b0 lsr 2) land 3 with
        | 0 -> After_body
        | 1 -> Immediately
        | 2 -> Without_reading
        | _ -> Informational_100
      in
      let single =
        run_server
          ~mode
          ~max_header_size
          ~eof
          ~partial_write:false
          ~do_drain:false
          ~write_closed:false
          [ payload ]
      in
      let split =
        run_server
          ~mode
          ~max_header_size
          ~eof
          ~partial_write:false
          ~do_drain:false
          ~write_closed:false
          chunks
      in
      assert_same_trace "server" single split
