exception Closed

type state =
  | Open
  | Ended of Websocket.close option

type t =
  { connection : Websocket.t
  ; messages : Websocket.message Queue.t
  ; mutable pongs : int
  ; mutable state : state
  }

let max_queued = 8

let upgrade ?max_message_size ?headers reqd ~changed =
  let mailbox = ref None in
  Websocket.upgrade ?max_message_size ?headers reqd (fun connection ->
    let t =
      { connection; messages = Queue.create (); pongs = 0; state = Open }
    in
    mailbox := Some t;
    { on_message =
        (fun message ->
          Queue.push message t.messages;
          if Queue.length t.messages >= max_queued
          then Websocket.pause_reading connection;
          changed ())
    ; on_pong =
        (fun (_ : string) ->
          t.pongs <- t.pongs + 1;
          changed ())
    ; on_close =
        (fun close ->
          t.state <- Ended close;
          changed ())
    })
  |> Result.map (fun () -> Option.get !mailbox)

let connection t = t.connection

let receive t =
  match Queue.take_opt t.messages, t.state with
  | (Some _ as message), (Open | Ended _) ->
    if Queue.length t.messages < max_queued
    then Websocket.resume_reading t.connection;
    Some message
  | None, Ended _ -> Some None
  | None, Open -> None

let ping t payload =
  Websocket.ping t.connection payload;
  let pongs = t.pongs in
  fun () ->
    if t.pongs > pongs
    then Some ()
    else match t.state with Open -> None | Ended _ -> raise Closed

let close ?reason t ~code =
  Websocket.close ?reason t.connection ~code;
  fun () -> match t.state with Open -> None | Ended _ -> Some ()

let client_close t = match t.state with Open -> None | Ended close -> close
