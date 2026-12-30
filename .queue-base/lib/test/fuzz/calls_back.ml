(* Target 5: [Ache_private.Server_connection.write_calls_back] is [true] before
   every write step (one [next_write_operation] and its [report_write_result])
   in which the connection calls the application: the request handler, a body
   callback, a flush callback or the error handler. *)

open Ache

type input =
  | One
  | Pipelined
  | Post of string list
  | Malformed

type handler =
  | Respond_string
  | Stream of Write_path.action list
  | Read_body
  | Raise

type case =
  { input : input
  ; handlers : handler list
  ; error_flush : bool
  ; report_exn_at : int option
  ; seed : int
  }

let get = "GET / HTTP/1.1\r\nHost: a\r\n\r\n"

let gen_handler st =
  match Gen.int st 4 with
  | 0 -> Respond_string
  | 1 -> Stream (List.init (Gen.int st 10) (fun _ -> Write_path.gen_action st))
  | 2 -> Read_body
  | _ -> Raise

let gen_chunks st body =
  let rec go s =
    if String.length s <= 1 || Gen.bool st
    then [ s ]
    else
      let n = Gen.range st 1 (String.length s - 1) in
      String.sub s 0 n :: go (String.sub s n (String.length s - n))
  in
  go body

let gen st =
  { input =
      (match Gen.int st 4 with
      | 0 -> One
      | 1 -> Pipelined
      | 2 -> Post (gen_chunks st (Gen.body st ^ "x"))
      | _ -> Malformed)
  ; handlers = [ gen_handler st; gen_handler st ]
  ; error_flush = Gen.bool st
  ; report_exn_at = (if Gen.chance st 5 then Some (Gen.int st 20) else None)
  ; seed = Gen.int st 1_000_000
  }

let print c =
  let handler = function
    | Respond_string -> "respond with a string"
    | Stream actions ->
      "stream: "
      ^ String.concat "; " (List.map Write_path.action_to_string actions)
    | Read_body -> "read the body, respond at its end"
    | Raise -> "raise"
  in
  Printf.sprintf
    "input %s\nhandlers:\n  %s\nerror body flush %b, report_exn %s, seed %d"
    (match c.input with
    | One -> "one GET"
    | Pipelined -> "two pipelined GETs"
    | Post chunks ->
      Printf.sprintf "POST, body reads [%s]" (String.concat "; " chunks)
    | Malformed -> "malformed")
    (String.concat "\n  " (List.map handler c.handlers))
    c.error_flush
    (match c.report_exn_at with
    | None -> "never"
    | Some n -> Printf.sprintf "before step %d" n)
    c.seed

let reads c =
  match c.input with
  | One -> [ get ]
  | Pipelined -> [ get ^ get ]
  | Post chunks ->
    let len = String.length (String.concat "" chunks) in
    Printf.sprintf
      "POST / HTTP/1.1\r\nHost: a\r\nContent-Length: %d\r\n\r\n"
      len
    :: chunks
  | Malformed -> [ "GET / HTTP/9.9\r\n\r\n" ]

let prop c =
  let st = Random.State.make [| c.seed |] in
  let in_step = ref false in
  let called = ref None in
  let mark name =
    if !in_step && Option.is_none !called then called := Some name
  in
  let handlers = ref c.handlers in
  let streams = Queue.create () in
  let request_handler reqd =
    mark "the request handler";
    let h =
      match !handlers with
      | [] -> Respond_string
      | h :: rest ->
        handlers := rest;
        h
    in
    match h with
    | Respond_string ->
      Request_descriptor.respond_with_string reqd (Response.create `OK) "ok"
    | Stream actions ->
      let writer =
        Request_descriptor.respond_with_streaming reqd (Response.create `OK)
      in
      Queue.push (writer, ref actions) streams
    | Read_body ->
      let body = Request_descriptor.request_body reqd in
      let rec read () =
        Body.Reader.schedule_read
          body
          ~on_eof:(fun () ->
            mark "on_eof";
            Request_descriptor.respond_with_string
              reqd
              (Response.create `OK)
              "done")
          ~on_error:(fun () -> mark "on_error")
          ~on_read:(fun _ ~off:_ ~len:_ ->
            mark "on_read";
            read ())
      in
      read ()
    | Raise -> failwith "the handler raised"
  in
  let error_handler ?request:_ _ start =
    mark "the error handler";
    let writer = start Headers.empty in
    Body.Writer.write_string writer "error";
    if c.error_flush
    then Body.Writer.flush writer (fun _ -> mark "an error body flush");
    Body.Writer.close writer
  in
  let conn = Server_connection.create ~error_handler request_handler in
  let pending = ref (reads c) in
  let feed () =
    match !pending with
    | [] -> false
    | s :: rest ->
      (match Server_connection.next_read_operation conn with
      | `Close -> pending := []
      | `Yield -> ()
      | `Read ->
        if Gen.bool st
        then
          let len = String.length s in
          (match
             Server_connection.read
               conn
               (Bigstring.of_string s ~off:0 ~len)
               ~off:0
               ~len
           with
          | n ->
            pending :=
              if n = len then rest else String.sub s n (len - n) :: rest
          | exception exn ->
            pending := [];
            Harness.guard "report_exn" (fun () ->
              Server_connection.report_exn conn exn)));
      true
  in
  let act_once () =
    match Queue.peek_opt streams with
    | None -> ()
    | Some (writer, actions) ->
      Harness.guard "the application" (fun () ->
        match !actions with
        | [] ->
          Body.Writer.close writer;
          ignore (Queue.pop streams)
        | Write_path.Flush :: rest ->
          actions := rest;
          Body.Writer.flush writer (fun _ -> mark "a flush callback")
        | a :: rest ->
          actions := rest;
          Write_path.apply writer (ref []) a)
  in
  let act () =
    for _ = 1 to Gen.int st 4 do
      act_once ()
    done;
    not (Queue.is_empty streams)
  in
  let wire = Buffer.create 256 in
  let rec loop n =
    if n > 100_000
    then raise (Harness.Escaped ("the write loop", Failure "no progress"));
    if c.report_exn_at = Some n
    then
      Harness.guard "report_exn" (fun () ->
        Server_connection.report_exn conn (Failure "report_exn"));
    let fed = feed () in
    let acted = act () in
    let predicted = Ache_private.Server_connection.write_calls_back conn in
    called := None;
    in_step := true;
    let wrote =
      Fun.protect
        ~finally:(fun () -> in_step := false)
        (fun () ->
           Write_path.step
             st
             ~next:(fun () -> Server_connection.next_write_operation conn)
             ~report:(Server_connection.report_write_result conn)
             wire)
    in
    match !called with
    | Some name when not predicted ->
      Prop.fail
        "write step %d called %s, but write_calls_back was false before it\n\
         wire so far: %S"
        n
        name
        (Buffer.contents wire)
    | _ -> if wrote || fed || acted then loop (n + 1)
  in
  match loop 0 with
  | () -> true
  | exception Harness.Escaped (where, e) ->
    Prop.fail "%s escaped from %s" (Printexc.to_string e) where

let tests =
  [ Prop.test
      ~name:"calls_back: predicate covers every callback"
      ~count:5000
      ~print
      gen
      prop
  ]
