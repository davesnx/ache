open Ache

let max_steps = 50_000

let handshake =
  "GET /chat HTTP/1.1\r\n\
   Host: example.com\r\n\
   Upgrade: websocket\r\n\
   Connection: Upgrade\r\n\
   Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\n\
   Sec-WebSocket-Version: 13\r\n\
   \r\n"

type ws_trace =
  { events : string list
  ; output : string
  }

let run_ws
      ~raw_handshake
      ~action_mode
      ~max_message_size
      ~eof
      ~partial_write
      ~trigger_timeout
      ~do_drain
      chunks
  =
  let events = ref [] in
  let event fmt = Printf.ksprintf (fun s -> events := s :: !events) fmt in
  let output = Buffer.create 128 in
  let closed = ref false in
  let ws_ref = ref None in
  let msg_count = ref 0 in
  let request_handler reqd =
    let req = Request_descriptor.request reqd in
    ignore (Websocket.requested_protocols req : string list);
    match
      Websocket.upgrade ?max_message_size reqd (fun ws ->
        ws_ref := Some ws;
        { on_message =
            (fun msg ->
              if !closed
              then Fuzz_util.fail "ws: on_message delivered after on_close";
              incr msg_count;
              match msg with
              | Websocket.Text s ->
                if not (String.is_valid_utf_8 s)
                then Fuzz_util.fail "ws: invalid UTF-8 in Text message: %S" s;
                event "text %S" s;
                (match action_mode with
                | 1 ->
                  Websocket.send_text ws s;
                  if String.length s <= 125 then Websocket.ping ws s
                | 2 ->
                  Websocket.pause_reading ws;
                  Websocket.send_text ws s;
                  Websocket.resume_reading ws
                | 3 ->
                  if !msg_count >= 2
                  then Websocket.close ws ~code:1000 ~reason:"bye"
                | _ -> ())
              | Websocket.Binary s ->
                event "binary %S" s;
                (match action_mode with
                | 1 -> Websocket.send_binary ws s
                | 2 ->
                  Websocket.flush ws ignore;
                  Websocket.send_binary ws s
                | 3 -> if !msg_count >= 2 then Websocket.close ws ~code:1000
                | _ -> ()))
        ; on_pong =
            (fun s ->
              if !closed
              then Fuzz_util.fail "ws: on_pong delivered after on_close";
              event "pong %S" s)
        ; on_close =
            (fun close ->
              if !closed
              then Fuzz_util.fail "ws: on_close called more than once";
              closed := true;
              if not (Websocket.is_closed ws)
              then Fuzz_util.fail "ws: is_closed false inside on_close";
              (match close with
              | None -> event "close none"
              | Some { Websocket.code; reason } ->
                if not (String.is_valid_utf_8 reason)
                then
                  Fuzz_util.fail "ws: invalid UTF-8 in close reason: %S" reason;
                if String.length reason > 123
                then
                  Fuzz_util.fail
                    "ws: close reason longer than 123 bytes (%d)"
                    (String.length reason);
                event "close %d %S" code reason);
              Websocket.send_text ws "ignored";
              let flush_state = ref None in
              Websocket.flush ws (fun r -> flush_state := Some r);
              if !flush_state <> Some `Closed
              then Fuzz_util.fail "ws: flush after close did not answer `Closed")
        })
    with
    | Ok () -> ()
    | Error err ->
      let status =
        match err with
        | `Unsupported_version -> `Upgrade_required
        | `Not_get | `Not_websocket | `Invalid_key -> `Bad_request
      in
      let headers =
        match err with
        | `Unsupported_version ->
          Headers.singleton ("sec-websocket-version", "13")
        | _ -> Headers.empty
      in
      Request_descriptor.respond_with_string
        reqd
        (Response.create ~headers status)
        ""
  in
  let conn = Server_connection.create request_handler in
  let writes = ref 0 in
  let rec drain () =
    incr writes;
    if !writes > max_steps
    then Fuzz_util.fail "ws: write loop exceeded %d steps" max_steps;
    match Server_connection.next_write_operation conn with
    | `Write iovecs ->
      let total = Fuzz_util.iovecs_length iovecs in
      if total <= 0 then Fuzz_util.fail "ws: empty `Write iovecs";
      let n =
        if partial_write then Int.min total (1 + (!writes mod 7)) else total
      in
      Buffer.add_string output (Fuzz_util.iovecs_prefix iovecs n);
      Server_connection.report_write_result conn (`Ok n);
      drain ()
    | `Yield | `Close _ -> ()
  in
  let pending = ref "" in
  let steps = ref 0 in
  let tick () =
    incr steps;
    if !steps > max_steps
    then Fuzz_util.fail "ws: read loop exceeded %d steps" max_steps
  in
  let offer where f =
    tick ();
    let len = String.length !pending in
    let bs = Fuzz_util.padded_bigstring !pending in
    let n = f bs ~off:Fuzz_util.pad ~len in
    if n < 0 || n > len
    then Fuzz_util.fail "ws: %s returned %d for len %d" where n len;
    pending := String.sub !pending n (len - n);
    n
  in
  let rec pump () =
    tick ();
    match Server_connection.next_read_operation conn with
    | `Read when !pending <> "" ->
      if offer "read" (Server_connection.read conn) > 0
      then pump ()
      else (
        drain ();
        match Server_connection.next_read_operation conn with
        | `Read -> drain ()
        | `Yield | `Close -> pump ())
    | `Yield ->
      drain ();
      if Server_connection.next_read_operation conn = `Read && !pending <> ""
      then pump ()
    | `Read | `Close -> drain ()
  in
  let feed chunk =
    pending := !pending ^ chunk;
    pump ()
  in
  if not raw_handshake then feed handshake;
  List.iter feed chunks;
  if do_drain
  then (
    Server_connection.drain conn;
    drain ());
  if trigger_timeout
  then (
    (match Server_connection.read_timeout conn with
    | Some (_, fire) -> fire ()
    | None -> ());
    drain ());
  (if eof
   then
     let rec finish_eof () =
       pump ();
       match Server_connection.next_read_operation conn with
       | `Read ->
         let n = offer "read_eof" (Server_connection.read_eof conn) in
         if n > 0 then finish_eof () else pump ()
       | `Yield | `Close -> ()
     in
     finish_eof ());
  (match !ws_ref with
  | Some ws -> ignore (Websocket.read_timeout ws)
  | None -> ());
  ignore (Server_connection.lingers conn : bool);
  ignore (Server_connection.upgrade_state conn);
  { events = List.rev !events; output = Buffer.contents output }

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
    let partial_write = b1 land 16 <> 0 in
    let trigger_timeout = b1 land 32 <> 0 in
    let do_drain = b1 land 64 <> 0 in
    let chunks = Fuzz_util.split_chunks ~mode:split_mode payload in
    let action_mode = (b0 lsr 2) land 3 in
    match b0 land 3 with
    | 0 ->
      ignore
        (run_ws
           ~raw_handshake:true
           ~action_mode
           ~max_message_size:None
           ~eof
           ~partial_write
           ~trigger_timeout
           ~do_drain
           chunks
         : ws_trace)
    | 1 ->
      ignore
        (run_ws
           ~raw_handshake:false
           ~action_mode
           ~max_message_size:None
           ~eof
           ~partial_write
           ~trigger_timeout
           ~do_drain
           chunks
         : ws_trace)
    | 2 ->
      let full = handshake ^ payload in
      let single =
        run_ws
          ~raw_handshake:true
          ~action_mode:0
          ~max_message_size:None
          ~eof
          ~partial_write:false
          ~trigger_timeout:false
          ~do_drain:false
          [ full ]
      in
      let split =
        run_ws
          ~raw_handshake:true
          ~action_mode:0
          ~max_message_size:None
          ~eof
          ~partial_write:false
          ~trigger_timeout:false
          ~do_drain:false
          (Fuzz_util.split_chunks ~mode:split_mode full)
      in
      if single <> split
      then
        Fuzz_util.fail
          "ws split mismatch:\n\
           single: events=[%s] out=%S\n\
           split:  events=[%s] out=%S"
          (String.concat "; " single.events)
          single.output
          (String.concat "; " split.events)
          split.output
    | _ ->
      let max_msg = if (b0 lsr 4) land 1 = 0 then Some 16 else Some 64 in
      ignore
        (run_ws
           ~raw_handshake:false
           ~action_mode
           ~max_message_size:max_msg
           ~eof
           ~partial_write
           ~trigger_timeout
           ~do_drain
           chunks
         : ws_trace)
