(* Target 5, client: [Ache_private.Client_connection.write_calls_back] is [true]
   before every write step (one [next_write_operation] and its
   [report_write_result]) in which the client connection calls the application:
   a flush callback, the error handler, the response handler or a response body
   callback. *)

open Ache

type request =
  | Get
  | Get_close
  | Post of Write_path.action list

type response =
  | Ok_body
  | Close
  | Malformed

type case =
  { requests : request list
  ; responses : response list
  ; flush_headers : bool
  ; closed_at : int option
  ; report_exn_at : int option
  ; shutdown_at : int option
  ; seed : int
  }

let gen_request st =
  match Gen.int st 3 with
  | 0 -> Get
  | 1 -> Get_close
  | _ -> Post (List.init (Gen.int st 8) (fun _ -> Write_path.gen_action st))

let gen st =
  let at () = if Gen.chance st 5 then Some (Gen.int st 20) else None in
  { requests = List.init (Gen.range st 1 3) (fun _ -> gen_request st)
  ; responses =
      List.init (Gen.int st 4) (fun _ ->
        Gen.pick st [ Ok_body; Ok_body; Close; Malformed ])
  ; flush_headers = Gen.bool st
  ; closed_at = at ()
  ; report_exn_at = at ()
  ; shutdown_at = at ()
  ; seed = Gen.int st 1_000_000
  }

let print c =
  let request = function
    | Get -> "GET"
    | Get_close -> "GET, Connection: close"
    | Post actions ->
      "POST chunked: "
      ^ String.concat "; " (List.map Write_path.action_to_string actions)
  and response = function
    | Ok_body -> "200 with a body"
    | Close -> "200, Connection: close"
    | Malformed -> "malformed"
  and at = function None -> "never" | Some n -> Printf.sprintf "step %d" n in
  Printf.sprintf
    "requests: %s\n\
     responses: %s\n\
     flush headers %b, `Closed %s, report_exn %s, shutdown %s, seed %d"
    (String.concat ", " (List.map request c.requests))
    (String.concat ", " (List.map response c.responses))
    c.flush_headers
    (at c.closed_at)
    (at c.report_exn_at)
    (at c.shutdown_at)
    c.seed

let response_bytes = function
  | Ok_body -> "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok"
  | Close ->
    "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: 2\r\n\r\nok"
  | Malformed -> "HTTP/9.9 200 OK\r\n\r\n"

let prop c =
  let st = Random.State.make [| c.seed |] in
  let in_step = ref false in
  let called = ref None in
  let mark name =
    if !in_step && Option.is_none !called then called := Some name
  in
  let conn = Client_connection.create () in
  let error_handler _ = mark "the error handler" in
  let response_handler _ body =
    mark "the response handler";
    let rec read () =
      Body.Reader.schedule_read
        body
        ~on_eof:(fun () -> mark "on_eof")
        ~on_error:(fun () -> mark "on_error")
        ~on_read:(fun _ ~off:_ ~len:_ ->
          mark "on_read";
          read ())
    in
    read ()
  in
  let requests = ref c.requests in
  let bodies = Queue.create () in
  let send () =
    match !requests with
    | [] -> false
    | r :: rest ->
      requests := rest;
      let headers, meth, actions =
        match r with
        | Get -> [ "host", "a" ], `GET, None
        | Get_close -> [ "host", "a"; "connection", "close" ], `GET, None
        | Post actions ->
          [ "host", "a"; "transfer-encoding", "chunked" ], `POST, Some actions
      in
      let body =
        Harness.guard "request" (fun () ->
          Client_connection.request
            conn
            ~flush_headers_immediately:c.flush_headers
            (Request.create ~headers:(Headers.of_list headers) meth "/")
            ~error_handler
            ~response_handler)
      in
      (match actions with
      | None -> Body.Writer.close body
      | Some actions -> Queue.push (body, ref actions) bodies);
      true
  in
  let act_once () =
    match Queue.peek_opt bodies with
    | None -> ()
    | Some (writer, actions) ->
      Harness.guard "the application" (fun () ->
        match !actions with
        | [] ->
          Body.Writer.close writer;
          ignore (Queue.pop bodies)
        | Write_path.Flush :: rest ->
          actions := rest;
          Body.Writer.flush writer (fun _ -> mark "a flush callback")
        | a :: rest ->
          actions := rest;
          Write_path.apply writer (ref []) a)
  in
  let act () =
    let sent = Gen.chance st 3 && send () in
    for _ = 1 to Gen.int st 4 do
      act_once ()
    done;
    sent || not (Queue.is_empty bodies)
  in
  let pending = ref (List.map response_bytes c.responses) in
  let feed () =
    match !pending with
    | [] -> false
    | s :: rest ->
      (match Client_connection.next_read_operation conn with
      | `Close -> pending := []
      | `Yield -> ()
      | `Read ->
        if Gen.bool st
        then
          let len = Gen.range st 1 (String.length s) in
          let n =
            Harness.guard "read" (fun () ->
              Client_connection.read
                conn
                (Bigstring.of_string s ~off:0 ~len)
                ~off:0
                ~len)
          in
          pending :=
            if n = String.length s
            then rest
            else String.sub s n (String.length s - n) :: rest);
      true
  in
  let wire = Buffer.create 256 in
  let step n =
    match
      Harness.guard "next_write_operation" (fun () ->
        Client_connection.next_write_operation conn)
    with
    | `Write iovecs ->
      let result =
        if c.closed_at = Some n
        then `Closed
        else
          let total = IOVec.lengthv iovecs in
          let k = if total = 0 then 0 else Gen.range st 1 total in
          Buffer.add_string wire (Harness.iovecs_prefix iovecs k);
          `Ok k
      in
      Harness.guard "report_write_result" (fun () ->
        Client_connection.report_write_result conn result);
      true
    | `Yield | `Close _ -> false
  in
  let rec loop n =
    if n > 100_000
    then raise (Harness.Escaped ("the write loop", Failure "no progress"));
    if c.report_exn_at = Some n
    then
      Harness.guard "report_exn" (fun () ->
        Client_connection.report_exn conn (Failure "report_exn"));
    if c.shutdown_at = Some n
    then Harness.guard "shutdown" (fun () -> Client_connection.shutdown conn);
    let fed = feed () in
    let acted = act () in
    let predicted = Ache_private.Client_connection.write_calls_back conn in
    called := None;
    in_step := true;
    let wrote =
      Fun.protect ~finally:(fun () -> in_step := false) (fun () -> step n)
    in
    match !called with
    | Some name when not predicted ->
      Prop.fail
        "write step %d called %s, but write_calls_back was false before it\n\
         wire so far: %S"
        n
        name
        (Buffer.contents wire)
    | _ -> if wrote || fed || acted || !requests <> [] then loop (n + 1)
  in
  match loop 0 with
  | () -> true
  | exception Harness.Escaped (where, e) ->
    Prop.fail "%s escaped from %s" (Printexc.to_string e) where

let tests =
  [ Prop.test
      ~name:"client_calls_back: predicate covers every callback"
      ~count:5000
      ~print
      gen
      prop
  ]
