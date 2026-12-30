open Ache
open Ache_test_helpers

type timeouts =
  { idle : float option
  ; head : float option
  ; body : float option
  ; write : float option
  ; close : float option
  }

type slow_write =
  { wait : float
  ; most : int
  }

type fault =
  | No_fault
  | Read_fails
  | Write_fails
  | Endless_input of string
  | Slow_writes of slow_write list

(* [Endless_input]: after the first read, each read finds that input at once,
   [Slow_writes]: the first writes wait that long on the clock of the server, or
   not at all for 0, and take at most that many bytes. *)

(* The input ends, and the test fails, after more reads than a server does that
   lets the test run. *)
let starved = ref false

let check_endless reads =
  if reads > 5_000_000
  then (
    starved := true;
    raise End_of_file)

type io =
  | System_io
  | Counted_io of fault

type server =
  { timeouts : timeouts
  ; config : Config.t
  ; date : bool
  ; io : io
  }

type accepted =
  { unread : unit -> bool
  ; mutable returned : bool
  }

type clock =
  | System
  | Manual

type stop =
  | Never
  | Grace of float

type control =
  { advance : float -> unit
  ; stop : unit -> unit
  }

type handlers =
  { request : Unix.sockaddr -> Request_descriptor.t -> unit
  ; error : Server_connection.error_handler
  }

type client =
  { request :
      Request.t
      -> error_handler:Client_connection.error_handler
      -> response_handler:Client_connection.response_handler
      -> Body.Writer.t
  ; upgrade : Runtime.impl -> unit
  ; shutdown : unit -> unit
  ; is_closed : unit -> bool
  }

module type DRIVER = sig
  val run : (unit -> unit) -> unit
  (** Runs a function in the runtime, for at most 10 s. *)

  val with_server :
     server
    -> clock
    -> stop
    -> handlers
    -> accepted:(accepted -> unit)
    -> closed:(string -> unit)
    -> listening:Unix.file_descr
    -> (control -> unit)
    -> unit

  val with_server_run :
     tcp_nodelay:bool option
    -> on_error:(exn -> unit)
    -> handlers
    -> (Unix.sockaddr -> unit)
    -> unit

  val closed_once : string list
  (** What [closed] gets from a connection that ends as it must. *)

  val sleep : float -> unit

  val in_handler : (unit -> unit) -> unit
  (** Runs a function that waits, from a request handler. *)

  val both : (unit -> unit) -> (unit -> unit) -> unit
  val client : io -> closed:(string -> unit) -> Unix.file_descr -> client

  module Ws : sig
    type t

    exception Closed

    val upgrade :
       Request_descriptor.t
      -> (t -> unit)
      -> (unit, Websocket.handshake_error) result

    val receive : t -> Websocket.message option
    val send_text : t -> string -> unit
    val send_binary : t -> string -> unit
    val ping : t -> string -> unit
    val client_close : t -> Websocket.close option
    val close : ?reason:string -> t -> code:int -> unit
  end
end

type real = |
type manual = |

type _ step =
  | Send : string -> _ step
  | Send_refused : string -> _ step
  | Half_close : _ step
  | Expect : string -> _ step
  | Expect_within : float * string -> _ step
  | End_of_input : _ step
  | Settle : _ step
  | Resume : _ step
  | Stop : manual step
  | Quiet : float -> manual step
  | Advance : float -> manual step
  | Send_late : float * string -> manual step
  | Unserved : string -> manual step
  | Readable_after : float -> real step

type _ ending =
  | Server_closes : _ ending
  | Server_cuts : float -> manual ending
  | Server_fails : _ ending
  | Server_lingers : float -> manual ending
  | Server_aborts : float -> manual ending
  | Client_closes : _ ending
  | Client_resets : _ ending

type script =
  | System_clock of real step list * real ending
  | Manual_clock of manual step list * manual ending

type receive_buffer =
  | Default_buffer
  | Small_buffer

type reply =
  | Body of string
  | Dated
  | Not_dated

type client_step =
  | Fetch of Request.t * string * reply
  | Upgrade_to_echo of string
  | Upgrade_to_raising

type peer =
  | Raw of receive_buffer * script
  | Client of client_step list

type session =
  | Receive_none of Websocket.close option
  | Close_returned of Websocket.close option
  | Send_raised_closed
  | On_close of Websocket.close option
  | Unexpected_message
  | Received of string list

type event =
  | Request of string
  | Failed of Status.t
  | Body_cut of string
  | Flush_closed
  | Session of session

type error_cause =
  | Handler_raises
  | Bad_head

type case =
  { name : string
  ; server : server
  ; peer : peer
  ; events : event list
  ; checks_pool : bool
  }

let event_to_string =
  let close = function
    | None -> "no client close"
    | Some { Websocket.code; reason } -> Printf.sprintf "%d %S" code reason
  in
  function
  | Request target -> "request " ^ target
  | Failed status -> Printf.sprintf "failed %d" (Status.to_code status)
  | Body_cut s -> Printf.sprintf "body cut after %S" s
  | Flush_closed -> "flush closed"
  | Session (Receive_none c) -> "receive None, " ^ close c
  | Session (Close_returned c) -> "close returned, " ^ close c
  | Session Send_raised_closed -> "send raised Closed, receive None"
  | Session (On_close c) -> "on_close, " ^ close c
  | Session Unexpected_message -> "a message after the end"
  | Session (Received messages) -> "received " ^ String.concat " " messages

let readable socket =
  match Unix.select [ socket ] [] [] 0. with [], _, _ -> false | _ -> true

let linger = 2.

let get target =
  Printf.sprintf "GET %s HTTP/1.1\r\nhost: localhost\r\n\r\n" target

let ok body =
  Printf.sprintf
    "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n%s"
    (String.length body)
    body

let ok_close body =
  Printf.sprintf
    "HTTP/1.1 200 OK\r\ncontent-length: %d\r\nconnection: close\r\n\r\n%s"
    (String.length body)
    body

let off = { idle = None; head = None; body = None; write = None; close = None }

let server =
  { timeouts = off; config = Config.default; date = false; io = System_io }

let timeouts timeouts = { server with timeouts }

let raw ?(server = server) ?(checks_pool = true) name steps ending events =
  { name
  ; server
  ; peer = Raw (Default_buffer, Manual_clock (steps, ending))
  ; events
  ; checks_pool
  }

let ws_out opcode payload =
  Printf.sprintf
    "%c%c%s"
    (Char.chr (0x80 lor opcode))
    (Char.chr (String.length payload))
    payload

let after_101 steps target =
  Send (ws_handshake target) :: Expect ws_101 :: steps

let quiets n seconds = List.init n (fun _ -> Quiet seconds)
let timeout_408 = "HTTP/1.1 408 Request Timeout\r\nconnection: close\r\n\r\n"

let error_500 =
  "HTTP/1.1 500 Internal Server Error\r\nconnection: close\r\n\r\n"

let hello = Request "/hello"

(* More than the socket buffers of both sides hold. *)
let big_message_size = 16 * 1024 * 1024

let big_message =
  let head = Bytes.make 10 '\x7f' in
  Bytes.set head 0 '\x81';
  Bytes.set_int64_be head 2 (Int64.of_int big_message_size);
  Bytes.to_string head ^ String.make big_message_size 'x'

let slow_reader name ?(server = server) steps ending events =
  { name
  ; server
  ; peer = Raw (Small_buffer, Manual_clock (steps, ending))
  ; events
  ; checks_pool = true
  }

(* These run a second time on IO that counts the calls that end the
   connection. *)
let counted_cases =
  [ raw
      "idle connection is closed"
      ~server:(timeouts { off with idle = Some 0.25 })
      [ Quiet (0.25 -. step); Advance step ]
      Server_closes
      []
  ; raw
      "incomplete head gets 408 Request Timeout"
      ~server:(timeouts { off with head = Some 0.25 })
      [ Send "GET /hello HTTP/1.1\r\nHo"
      ; Quiet (0.25 -. step)
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Failed `Request_timeout ]
  ; raw
      "request handler exception"
      [ Send (get "/raise"); Expect error_500 ]
      Server_closes
      [ Request "/raise"; Failed `Internal_server_error ]
  ; raw
      "flush calls back with `Closed after the peer closes"
      [ Send (get "/stream"); Expect "HTTP/1.1 200 OK\r\n" ]
      Client_resets
      [ Request "/stream"; Flush_closed ]
  ]

let http_cases =
  [ raw
      "two pipelined requests"
      [ Send
          "GET /a HTTP/1.1\r\n\
           host: localhost\r\n\
           \r\n\
           GET /b HTTP/1.1\r\n\
           host: localhost\r\n\
           connection: close\r\n\
           \r\n"
      ; Expect (ok "/a" ^ ok_close "/b")
      ]
      Server_closes
      [ Request "/a"; Request "/b" ]
  ; raw
      "Expect: 100-continue upload with auto_continue"
      ~server:{ server with config = auto_continue }
      [ Send continue_request
      ; Expect_within (0.5, continue_100)
      ; Send (String.make continue_size 'x')
      ; Expect continue_final
      ; Half_close
      ]
      Server_closes
      [ Request "/upload" ]
  ; raw
      "peer closes mid-body"
      [ Send
          "POST /partial HTTP/1.1\r\n\
           host: localhost\r\n\
           content-length: 100\r\n\
           \r\n\
           only ten b"
      ; Half_close
      ; Expect "HTTP/1.1 400 Bad Request\r\nconnection: close\r\n\r\n"
      ]
      Server_closes
      [ Request "/partial"; Failed `Bad_request; Body_cut "only ten b" ]
  ; raw
      "late error response"
      [ Send (get "/raise-later"); Settle; Resume; Expect error_500 ]
      Server_closes
      [ Request "/raise-later"; Failed `Internal_server_error ]
  ; raw
      "a Connection: close request read whole closes at once"
      ~server:(timeouts { off with idle = Some 30. })
      [ Send
          "GET /hello HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"
      ; Expect hello_response_close
      ]
      Server_closes
      [ hello ]
  ; slow_reader
      "a server close with a pipelined request unread lingers"
      [ Send (get "/big-close")
      ; Settle
      ; Send get_hello
      ; Expect (ok_close (String.make big_close_size 'x'))
      ; End_of_input
      ]
      Client_closes
      [ Request "/big-close" ]
  ; raw
      "a peer that always has input ready does not hold the linger"
      ~server:{ server with io = Counted_io (Endless_input "x") }
      [ Send "BAD\r\n\r\n"
      ; Expect "HTTP/1.1 400 Bad Request\r\nconnection: close\r\n\r\n"
      ]
      (Server_lingers linger)
      [ Failed `Bad_request ]
  ; slow_reader
      "the linger counts from the end of the output"
      [ Send (get "/big-close")
      ; Advance 1.
      ; Expect (ok_close (String.make big_close_size 'x'))
      ]
      (Server_lingers linger)
      [ Request "/big-close" ]
  ; raw
      "stop: an idle connection closes at once"
      [ Send get_hello; Expect hello_response; Stop ]
      Server_closes
      [ hello ]
  ; raw
      "stop: an idle connection closes at once, with the timeouts on"
      ~server:
        (timeouts
           { idle = Some 30.
           ; head = Some 30.
           ; body = Some 30.
           ; write = Some 30.
           ; close = Some 30.
           })
      [ Send get_hello
      ; Expect
          "HTTP/1.1 200 OK\r\n\
           content-length: 11\r\n\
           Keep-Alive: timeout=30\r\n\
           \r\n\
           hello world"
      ; Stop
      ]
      Server_closes
      [ hello ]
  ; raw
      "stop: a connection handled after it is not served"
      [ Send (get "/later")
      ; Stop
      ; Unserved get_hello
      ; Resume
      ; Expect (ok_close "late")
      ; End_of_input
      ]
      Client_closes
      [ Request "/later" ]
  ; raw
      "a request in flight finishes with connection: close"
      [ Send (get "/later")
      ; Stop
      ; Resume
      ; Expect (ok_close "late")
      ; End_of_input
      ]
      Client_closes
      [ Request "/later" ]
  ; raw
      "stop: a request pipelined after the one in flight is not served"
      [ Send (get "/later" ^ get_hello)
      ; Stop
      ; Resume
      ; Expect (ok_close "late")
      ; End_of_input
      ]
      Client_closes
      [ Request "/later" ]
  ]
  @ List.map
      (fun (name, fault, events) ->
         raw
           name
           ~server:{ server with io = Counted_io fault }
           [ Send get_hello ]
           Server_fails
           (events @ [ Failed `Internal_server_error ]))
      [ "read failure ends the connection", Read_fails, []
      ; "write failure ends the connection", Write_fails, [ hello ]
      ]

let upgrade_cases =
  [ raw
      ~checks_pool:false
      "CONNECT tunnel gets the bytes sent with the head"
      [ Send "CONNECT localhost:443 HTTP/1.1\r\nhost: localhost:443\r\n\r\nping"
      ; Expect "HTTP/1.1 200 OK\r\n\r\nping"
      ; Send "pong"
      ; Expect "pong"
      ]
      Client_closes
      [ Request "localhost:443" ]
  ; raw
      ~checks_pool:false
      "an incomplete token sent with the upgrade request reaches the new \
       protocol"
      [ Send
          "GET /upgrade HTTP/1.1\r\n\
           host: localhost\r\n\
           connection: upgrade\r\n\
           upgrade: echo\r\n\
           \r\n\
           ping"
      ; Expect
          "HTTP/1.1 101 Switching Protocols\r\n\
           connection: upgrade\r\n\
           upgrade: echo\r\n\
           \r\n\
           ping"
      ]
      Client_closes
      [ Request "/upgrade" ]
  ; raw
      "WebSocket echo"
      (after_101
         [ Send (ws_frame 0x1 "hello")
         ; Expect (ws_out 0x1 "hello")
         ; Send
             (ws_frame ~fin:false 0x1 "w\xc3"
             ^ ws_frame 0x9 "ping"
             ^ ws_frame 0x0 "\xb6rld")
         ; Expect (ws_out 0xA "ping" ^ ws_out 0x1 "w\xc3\xb6rld")
         ; Send (ws_frame 0x2 "\x00\xff")
         ; Expect (ws_out 0x2 "\x00\xff")
         ; Send (ws_frame 0x8 "\x03\xe8bye")
         ; Expect (ws_out 0x8 "\x03\xe8")
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"
      ; Session (Receive_none (Some { code = 1000; reason = "bye" }))
      ]
  ; raw
      "WebSocket ping, and close with a reason"
      (after_101
         [ Send (ws_frame 0x1 "ping-me")
         ; Expect (ws_out 0x9 "are you there")
         ; Send (ws_frame 0xA "are you there")
         ; Expect (ws_out 0x1 "pong seen")
         ; Send (ws_frame 0x1 "bye-reason")
         ; Expect (ws_out 0x8 "\x0f\xa0done here")
         ; Send (ws_frame 0x8 "\x0f\xa0")
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"
      ; Session (Close_returned (Some { code = 4000; reason = "" }))
      ]
  ; raw
      "WebSocket: two receives at once get the messages in order"
      (after_101
         [ Send (ws_frame 0x1 "receive-two")
         ; Settle
         ; Send (ws_frame 0x1 "a")
         ; Settle
         ; Send (ws_frame 0x1 "b")
         ; Expect (ws_out 0x1 "1a 2b")
         ; Send (ws_frame 0x1 "receive-two")
         ; Settle
         ; Send (ws_frame 0x1 "a" ^ ws_frame 0x1 "b")
         ; Expect (ws_out 0x1 "1a 2b")
         ]
         "/ws-echo")
      Client_closes
      [ Request "/ws-echo"; Session (Receive_none None) ]
  ; raw
      "WebSocket: messages before the client's close are received after it"
      (after_101
         [ Send (ws_frame 0x1 "receive-late")
         ; Settle
         ; Send (ws_frame 0x1 "a" ^ ws_frame 0x2 "b" ^ ws_frame 0x8 "\x03\xe8")
         ; Expect (ws_out 0x8 "\x03\xe8")
         ; Resume
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"; Session (Received [ "a"; "b" ]) ]
  ; raw
      "WebSocket server close drops a message before the client's close"
      (after_101
         [ Send (ws_frame 0x1 "close-me")
         ; Expect (ws_out 0x8 "\x03\xe9")
         ; Send (ws_frame 0x1 "dropped" ^ ws_frame 0x8 "\x0f\xa0done")
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"
      ; Session (Close_returned (Some { code = 4000; reason = "done" }))
      ]
  ; raw
      "WebSocket close timeout: the client never answers"
      ~server:(timeouts { off with close = Some 0.25 })
      (after_101
         [ Send (ws_frame 0x1 "close-me")
         ; Expect (ws_out 0x8 "\x03\xe9")
         ; Quiet 0.125
         ; Send (ws_frame 0x1 "dropped" ^ ws_frame 0x9 "p")
         ; Expect (ws_out 0xA "p")
         ; Quiet (0.125 -. step)
         ; Advance step
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"; Session (Close_returned None) ]
  ; raw
      "WebSocket close timeout: it ends a read that waits with a longer one"
      ~server:(timeouts { off with idle = Some 30.; close = Some 0.25 })
      (after_101
         [ Send (ws_frame 0x1 "close-me")
         ; Expect (ws_out 0x8 "\x03\xe9")
         ; Quiet (0.25 -. step)
         ; Advance step
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"; Session (Close_returned None) ]
  ; raw
      "WebSocket close timeout: the client always has input ready"
      ~server:
        { (timeouts { off with close = Some 0.25 }) with
          io = Counted_io (Endless_input (ws_frame 0xA ""))
        }
      [ Send (ws_handshake "/ws-echo" ^ ws_frame 0x1 "close-me")
      ; Expect (ws_101 ^ ws_out 0x8 "\x03\xe9")
      ; Quiet (0.25 -. step)
      ; Advance step
      ]
      Server_closes
      [ Request "/ws-echo"; Session (Close_returned None) ]
  ; raw
      "WebSocket close without a close timeout waits for the client"
      ~server:(timeouts { off with idle = Some 0.5 })
      (after_101
         [ Send (ws_frame 0x1 "close-me")
         ; Expect (ws_out 0x8 "\x03\xe9")
         ; Quiet 0.5
         ; Quiet 1.
         ; Quiet 1.
         ; Send (ws_frame 0x8 "\x0f\xa0done")
         ]
         "/ws-echo")
      Server_closes
      [ Request "/ws-echo"
      ; Session (Close_returned (Some { code = 4000; reason = "done" }))
      ]
  ; raw
      "WebSocket session that returns closes 1000"
      (after_101
         [ Expect (ws_out 0x1 "hi" ^ ws_out 0x8 "\x03\xe8")
         ; Send (ws_frame 0x1 "unread" ^ ws_frame 0x8 "\x03\xe8")
         ]
         "/ws-return")
      Server_closes
      [ Request "/ws-return" ]
  ; raw
      "stop: a WebSocket gets close 1001"
      (after_101 [ Stop; Expect (ws_out 0x8 "\x03\xe9") ] "/ws-echo")
      (Server_lingers linger)
      [ Request "/ws-echo"; Session (Receive_none None) ]
  ; raw
      "a WebSocket that its output held up gets idle_timeout again"
      ~server:(timeouts { off with idle = Some 0.5 })
      (after_101
         [ Send (ws_frame 0x1 "big")
         ; Advance 0.5
         ; Expect big_message
         ; Quiet (0.5 -. step)
         ; Advance step
         ; Expect (ws_out 0x8 "\x03\xe9")
         ]
         "/ws-echo")
      (Server_lingers 0.5)
      [ Request "/ws-echo"; Session (Receive_none None) ]
  ; raw
      "an idle WebSocket closes with 1001"
      ~server:(timeouts { off with idle = Some 0.25 })
      (after_101
         [ Quiet (0.25 -. step); Advance step; Expect (ws_out 0x8 "\x03\xe9") ]
         "/ws-echo")
      (Server_lingers 0.25)
      [ Request "/ws-echo"; Session (Receive_none None) ]
  ]
  @ List.map
      (fun (target, session) ->
         raw
           ("WebSocket server sending to a reset peer: " ^ target)
           (after_101 [ Expect "\x81\x7e\x10\x00" ] target)
           Client_resets
           [ Request target; Session session ])
      [ "/ws-flood", Send_raised_closed; "/ws-flood-callbacks", On_close None ]

let body_request target length body =
  Printf.sprintf
    "POST %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: %d\r\n\r\n%s"
    target
    length
    body

let all_timeouts =
  timeouts
    { idle = Some 0.25
    ; head = Some 0.25
    ; body = Some 0.25
    ; write = Some 0.25
    ; close = None
    }

let timeout_cases =
  [ raw
      "connection idle between requests is closed"
      ~server:(timeouts { off with idle = Some 0.5 })
      [ Send get_hello
      ; Expect hello_response
      ; Quiet 0.25
      ; Send get_hello
      ; Expect hello_response
      ; Quiet (0.5 -. step)
      ; Advance step
      ]
      Server_closes
      [ hello; hello ]
  ; raw
      "the idle timer runs 1 s longer than the hint"
      ~server:(timeouts { off with idle = Some 1. })
      [ Send get_hello
      ; Expect
          "HTTP/1.1 200 OK\r\n\
           content-length: 11\r\n\
           Keep-Alive: timeout=1\r\n\
           \r\n\
           hello world"
      ; Quiet (2. -. step)
      ; Advance step
      ]
      Server_closes
      [ hello ]
  ; raw
      "head timeout counts from the first byte of the head"
      ~server:(timeouts { off with head = Some 0.5 })
      [ Send "GET /hello HTTP/1.1\r\n"
      ; Quiet 0.25
      ; Send "a: b\r\n"
      ; Quiet (0.25 -. step)
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Failed `Request_timeout ]
  ; raw
      "a pipelined head gets its own deadline"
      ~server:(timeouts { off with head = Some 0.5 })
      [ Send "GET /a HTTP/1.1\r\n"
      ; Quiet 0.375
      ; Send "host: x\r\n\r\nGET /b HTTP/1.1\r\n"
      ; Expect (ok "/a")
      ; Quiet 0.125
      ; Quiet (0.375 -. step)
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/a"; Failed `Request_timeout ]
  ; raw
      "a pipelined head complete within its own deadline is served"
      ~server:(timeouts { off with head = Some 0.5 })
      [ Send "GET /a HTTP/1.1\r\n"
      ; Quiet 0.375
      ; Send "host: x\r\n\r\nGET /b HTTP/1.1\r\n"
      ; Expect (ok "/a")
      ; Quiet 0.375
      ; Send "host: x\r\nconnection: close\r\n\r\n"
      ; Expect (ok_close "/b")
      ]
      Server_closes
      [ Request "/a"; Request "/b" ]
  ; raw
      "slow request body is not cut"
      ~server:(timeouts { off with idle = Some 0.125; head = Some 0.125 })
      [ Send (body_request "/echo" 10 "hello")
      ; Expect "HTTP/1.1 200 OK\r\ncontent-length: 10\r\n\r\nhello"
      ; Quiet 0.125
      ; Quiet 100.
      ; Send "world"
      ; Expect "world"
      ]
      Client_closes
      [ Request "/echo" ]
  ; raw
      "a request that comes with the idle deadline is not handled"
      ~server:(timeouts { off with idle = Some 0.25 })
      [ Quiet (0.25 -. step); Send_late (step, get_hello) ]
      (Server_cuts 0.)
      []
  ; raw
      "a head completed at its deadline gets 408"
      ~server:(timeouts { off with head = Some 0.25 })
      [ Send "GET /hello HTTP/1.1\r\n"
      ; Quiet (0.25 -. step)
      ; Send_late (step, "host: localhost\r\n\r\n")
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Failed `Request_timeout ]
  ; raw
      "body bytes that come with the body deadline are not delivered"
      ~server:(timeouts { off with body = Some 0.25 })
      [ Send (body_request "/partial" 100 "in time")
      ; Quiet (0.25 -. step)
      ; Send_late (step, String.make 93 'x')
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/partial"; Failed `Request_timeout; Body_cut "in time" ]
  ; raw
      "the body clock adds up the waits, without the time between them"
      ~server:(timeouts { off with body = Some 0.25 })
      [ Send (body_request "/read-on-resume" 100 "a")
      ; Quiet 1.
      ; Resume
      ; Quiet 0.1875
      ; Send "b"
      ; Quiet 1.
      ; Resume
      ; Quiet (0.0625 -. step)
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/read-on-resume"
      ; Failed `Request_timeout
      ; Body_cut "/read-on-resume"
      ]
  ; raw
      "a body that trickles in gets 408"
      ~server:(timeouts { off with body = Some 0.25 })
      [ Send (body_request "/partial" 100 "a")
      ; Quiet 0.125
      ; Send "b"
      ; Quiet (0.125 -. step)
      ; Send "c"
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/partial"; Failed `Request_timeout; Body_cut "abc" ]
  ; raw
      "2048 bytes of a body start its clock again"
      ~server:(timeouts { off with body = Some 0.25 })
      [ Send (body_request "/partial" 5000 "")
      ; Quiet (0.25 -. step)
      ; Send (String.make 2048 'x')
      ; Quiet (0.25 -. step)
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/partial"
      ; Failed `Request_timeout
      ; Body_cut (String.make 2048 'x')
      ]
  ; raw
      "a body timeout is handled once, and more body is dropped meanwhile"
      ~server:(timeouts { off with body = Some 0.25 })
      [ Send (body_request "/partial-then-wait" 100_000 "abc")
      ; Advance 0.25
      ; Send "late"
      ; Advance 0.25
      ; Send (String.make 4096 'x')
      ; Advance 0.25
      ; Resume
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/partial-then-wait"; Failed `Request_timeout; Body_cut "abc" ]
  ; raw
      "write_timeout does not count a flush callback and a pipelined handler"
      ~server:
        { (timeouts { off with write = Some 0.25 }) with
          io = Counted_io No_fault
        }
      [ Send (get "/flush-then-wait" ^ get "/block")
      ; Expect "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nla"
      ; Quiet 0.5
      ; Resume
      ; Expect "te"
      ; Quiet 0.5
      ; Resume
      ; Expect (ok "late")
      ; Half_close
      ]
      Server_closes
      [ Request "/flush-then-wait"; Request "/block" ]
  ; raw
      ~checks_pool:false
      "body bytes that need no wait count as progress"
      ~server:
        { (timeouts { off with body = Some 0.25 }) with
          config = { Config.default with read_buffer_size = 1024 }
        }
      [ Send (body_request "/partial" 5000 "")
      ; Quiet 0.1875
      ; Send (String.make 3000 'x')
      ; Quiet (0.25 -. step)
      ; Advance step
      ; Expect timeout_408
      ]
      (Server_lingers linger)
      [ Request "/partial"
      ; Failed `Request_timeout
      ; Body_cut (String.make 3000 'x')
      ]
  ; raw
      "bytes written without a wait count as progress"
      ~server:
        { (timeouts { off with write = Some 0.25 }) with
          io =
            Counted_io
              (Slow_writes
                 [ { wait = 0.1875; most = 1000 }
                 ; { wait = 0.; most = 100_000 }
                 ; { wait = 0.1875; most = max_int }
                 ])
        }
      [ Send (get "/big-close")
      ; Advance 0.125
      ; Advance 0.0625
      ; Advance 0.125
      ; Advance 0.0625
      ; Expect (ok_close (String.make big_close_size 'x'))
      ]
      (Server_lingers linger)
      [ Request "/big-close" ]
  ; raw
      "write_timeout starts from zero when all output is written"
      ~server:
        { (timeouts { off with write = Some 0.25 }) with
          io =
            Counted_io
              (Slow_writes
                 [ { wait = 0.1875; most = max_int }
                 ; { wait = 0.1875; most = max_int }
                 ])
        }
      [ Send get_hello
      ; Advance 0.1875
      ; Expect hello_response
      ; Send get_hello
      ; Advance 0.125
      ; Advance 0.0625
      ; Expect hello_response
      ]
      Client_closes
      [ hello; hello ]
  ; slow_reader
      "a client that stops reading is cut at write_timeout, with no linger"
      ~server:(timeouts { off with write = Some 0.25 })
      [ Send (get "/stream") ]
      (Server_aborts 0.25)
      [ Request "/stream"; Flush_closed ]
  ; raw
      "no timeout configured"
      [ Send get_hello
      ; Expect hello_response
      ; Quiet 1000.
      ; Send get_hello
      ; Expect hello_response
      ]
      Client_closes
      [ hello; hello ]
  ; raw
      "unread body after the response: body_timeout"
      ~server:(timeouts { off with body = Some 1.25 })
      ([ Send (unread_body_request "/early-413"); Expect early_413_response ]
      @ quiets 9 0.125
      @ [ Advance 0.125 ])
      (Server_lingers linger)
      [ Request "/early-413" ]
  ; raw
      "unread body after a closing response: the output ends at once"
      ~server:(timeouts { off with body = Some 1.25 })
      [ Send (unread_body_request "/early-close")
      ; Expect early_close_response
      ; End_of_input
      ]
      Client_closes
      [ Request "/early-close" ]
  ; raw
      "413 to a 10 MB body: connection: close, then closed"
      ~server:(timeouts { off with idle = Some 5. })
      [ Send large_413_head
      ; Expect large_413_response
      ; Send_refused (String.make 0x50000 'x')
      ]
      (Server_cuts 5.)
      [ Request "/early-413" ]
  ; raw
      "a streamed response while a body read waits: body_timeout"
      ~server:(timeouts { off with body = Some 1.25 })
      ([ Send (body_request "/respond-in-parts" 100 (String.make 10 'x'))
       ; Resume
       ; Expect "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nla"
       ; Resume
       ; Expect "te"
       ]
      @ quiets 9 0.125
      @ [ Advance 0.125 ])
      (Server_lingers linger)
      [ Request "/respond-in-parts"; Body_cut (String.make 10 'x') ]
  ; raw
      "a slow handler that reads no body is not timed out"
      ~server:all_timeouts
      ([ Send (body_request "/later" 5 "hello") ]
      @ quiets 8 0.125
      @ [ Resume; Expect (ok "late") ])
      Client_closes
      [ Request "/later" ]
  ; raw
      "a slow handler that blocks is not timed out, then the connection idles"
      ~server:all_timeouts
      ([ Send (get "/block") ]
      @ quiets 8 0.125
      @ [ Resume; Expect (ok "late"); Quiet (0.25 -. step); Advance step ])
      Server_closes
      [ Request "/block" ]
  ; { name = "idle connection is closed, system clock"
    ; server = timeouts { off with idle = Some 0.25 }
    ; peer =
        Raw
          (Default_buffer, System_clock ([ Readable_after 0.2 ], Server_closes))
    ; events = []
    ; checks_pool = true
    }
  ; { name = "incomplete head gets 408 Request Timeout, system clock"
    ; server = timeouts { off with head = Some 0.25 }
    ; peer =
        Raw
          ( Default_buffer
          , System_clock
              ( [ Send "GET /hello HTTP/1.1\r\nHo"
                ; Readable_after 0.2
                ; Expect timeout_408
                ]
              , Server_closes ) )
    ; events = [ Failed `Request_timeout ]
    ; checks_pool = true
    }
  ]
  @ List.map
      (fun (label, head, body, served) ->
         let steps =
           [ Send head
           ; Expect early_413_response
           ; Send_refused (body ^ get_hello)
           ]
         in
         let name = "unread body, drain limit: " ^ label
         and first = Request "/early-413" in
         if served
         then
           raw
             name
             (steps @ [ Expect hello_response ])
             Client_closes
             [ first; hello ]
         else raw name steps (Server_cuts linger) [ first ])
      drain_limit_cases

let client_case ?(server = server) name steps events =
  { name; server; peer = Client steps; events; checks_pool = true }

let fetch ?(fields = []) ?(body = "") meth target reply =
  Fetch
    ( Request.create
        ~headers:(Headers.of_list (("host", "localhost") :: fields))
        meth
        target
    , body
    , reply )

let client_cases =
  let payload =
    String.init
      ((10 * Config.default.read_buffer_size) + 7)
      (fun i -> Char.chr (97 + (i mod 26)))
  in
  [ client_case "GET" [ fetch `GET "/hello" (Body "hello world") ] [ hello ]
  ; client_case
      "Date header from the runtime"
      ~server:{ server with date = true }
      [ fetch `GET "/hello" Dated ]
      [ hello ]
  ; client_case "date:false" [ fetch `GET "/hello" Not_dated ] [ hello ]
  ; client_case
      "POST echo larger than the read buffer"
      [ fetch
          ~fields:[ "content-length", string_of_int (String.length payload) ]
          ~body:payload
          `POST
          "/echo"
          (Body payload)
      ]
      [ Request "/echo" ]
  ; client_case
      "101 upgrade to an echo protocol"
      [ Upgrade_to_echo "hello over echo" ]
      [ Request "/upgrade" ]
  ; client_case
      "an exception from report_exn ends the connection"
      ~server:{ server with io = Counted_io No_fault }
      [ Upgrade_to_raising ]
      [ Request "/upgrade" ]
  ]

let many_requests =
  let requests = 2_000 in
  raw
    "many keep-alive requests on one connection keep the stack bounded"
    (List.concat
       (List.init requests (fun _ -> [ Send (get "/a"); Expect (ok "/a") ])))
    Client_closes
    (List.init requests (fun _ -> Request "/a"))

module Make (D : DRIVER) = struct
  type state =
    { mutable accepted : accepted list
    ; mutable events : event list
    ; mutable closes : string list
    ; held : (unit -> unit) Queue.t
    }

  let create () =
    { accepted = []; events = []; closes = []; held = Queue.create () }

  let log t e = t.events <- e :: t.events

  let rec until f =
    if not (f ())
    then (
      D.sleep 0.001;
      until f)

  let await r =
    until (fun () -> Option.is_some !r);
    Option.get !r

  (* Rounds, not a wall-clock limit: a stall of the whole process must not use
     up the wait for the server's read. *)
  let settle t =
    let rec wait_read rounds =
      if
        rounds > 0
        && List.exists (fun a -> (not a.returned) && a.unread ()) t.accepted
      then (
        D.sleep 0.001;
        wait_read (rounds - 1))
    in
    until (fun () -> t.accepted <> []);
    wait_read 1000;
    D.sleep 0.05

  let echo_session t ws =
    let closed () =
      let close = D.Ws.client_close ws in
      log
        t
        (Session
           (match D.Ws.receive ws with
           | None -> Close_returned close
           | Some _ -> Unexpected_message))
    in
    let rec loop () =
      match D.Ws.receive ws with
      | Some (Text "ping-me") ->
        D.Ws.ping ws "are you there";
        D.Ws.send_text ws "pong seen";
        loop ()
      | Some (Text "close-me") ->
        D.Ws.close ws ~code:1001;
        closed ()
      | Some (Text "bye-reason") ->
        D.Ws.close ~reason:"done here" ws ~code:4000;
        closed ()
      | Some (Text "receive-two") ->
        let received = Queue.create () in
        let receive name () =
          match D.Ws.receive ws with
          | Some (Text s) -> Queue.push (name ^ s) received
          | Some (Binary _) | None -> Queue.push name received
        in
        D.both (receive "1") (receive "2");
        D.Ws.send_text
          ws
          (String.concat " " (List.of_seq (Queue.to_seq received)));
        loop ()
      | Some (Text "receive-late") ->
        let released = ref false in
        Queue.add (fun () -> released := true) t.held;
        until (fun () -> !released);
        let rec receive messages =
          match D.Ws.receive ws with
          | Some (Text s | Binary s) -> receive (s :: messages)
          | None -> log t (Session (Received (List.rev messages)))
        in
        receive []
      | Some (Text "big") ->
        D.Ws.send_text ws (String.make big_message_size 'x');
        loop ()
      | Some (Text s) ->
        D.Ws.send_text ws s;
        loop ()
      | Some (Binary s) ->
        D.Ws.send_binary ws s;
        loop ()
      | None -> log t (Session (Receive_none (D.Ws.client_close ws)))
    in
    loop ()

  let flood = String.make 4096 'x'

  let flood_session t ws =
    let rec loop () =
      D.Ws.send_text ws flood;
      loop ()
    in
    try loop () with
    | D.Ws.Closed ->
      log
        t
        (Session
           (match D.Ws.receive ws with
           | None -> Send_raised_closed
           | Some _ -> Unexpected_message))

  let flood_callbacks t ws =
    let rec loop () =
      Websocket.send_text ws flood;
      Websocket.flush ws (function `Written -> loop () | `Closed -> ())
    in
    loop ();
    { Websocket.on_message = ignore
    ; on_pong = ignore
    ; on_close = (fun close -> log t (Session (On_close close)))
    }

  let read_body body ~on_bytes ~on_eof ~on_error =
    let rec read () =
      Body.Reader.schedule_read
        body
        ~on_eof
        ~on_error
        ~on_read:(fun bs ~off ~len ->
          on_bytes (Bigstring.substring bs ~off ~len) read)
    in
    read ()

  let request_handler t (_ : Unix.sockaddr) reqd =
    let { Request.meth; target; headers; _ } =
      Request_descriptor.request reqd
    in
    let body = Request_descriptor.request_body reqd in
    let hold f = Queue.add f t.held in
    let stream headers =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create ~headers:(Headers.of_list headers) `OK)
    in
    let respond ?(headers = []) s =
      Body.Reader.close body;
      Request_descriptor.respond_with_string
        reqd
        (Response.create
           ~headers:
             (Headers.of_list
                (("content-length", string_of_int (String.length s)) :: headers))
           `OK)
        s
    in
    let keep_unread status headers =
      Request_descriptor.respond_with_string
        reqd
        (Response.create ~headers:(Headers.of_list headers) status)
        "no"
    in
    let upgraded = function
      | Ok () -> ()
      | Error _ -> Alcotest.fail "handshake rejected"
    in
    let block f =
      let released = ref false in
      hold (fun () -> released := true);
      D.in_handler (fun () ->
        until (fun () -> !released);
        f ())
    in
    log t (Request target);
    match meth, target with
    | `CONNECT, _ ->
      Request_descriptor.respond_with_upgrade
        reqd
        Headers.empty
        (echo_server ())
    | `GET, "/hello" -> respond "hello world"
    | `GET, "/raise" -> failwith "handler failed"
    | `GET, "/raise-later" -> raise Respond_later
    | _, "/later" -> hold (fun () -> respond "late")
    | `GET, "/block" -> block (fun () -> respond "late")
    | `GET, "/flush-then-wait" ->
      let out = stream [ "content-length", "4" ] in
      Body.Writer.write_string out "la";
      Body.Writer.flush out (fun _ ->
        block (fun () ->
          Body.Writer.write_string out "te";
          Body.Writer.close out))
    | `GET, "/big-close" ->
      respond
        ~headers:[ "connection", "close" ]
        (String.make big_close_size 'x')
    | `GET, "/upgrade" ->
      Body.Reader.close body;
      Request_descriptor.respond_with_upgrade
        reqd
        (Headers.of_list [ "connection", "upgrade"; "upgrade", "echo" ])
        (echo_server ())
    | `GET, "/ws-echo" -> upgraded (D.Ws.upgrade reqd (echo_session t))
    | `GET, "/ws-flood" -> upgraded (D.Ws.upgrade reqd (flood_session t))
    | `GET, "/ws-return" ->
      upgraded (D.Ws.upgrade reqd (fun ws -> D.Ws.send_text ws "hi"))
    | `GET, "/ws-flood-callbacks" ->
      upgraded (Websocket.upgrade reqd (flood_callbacks t))
    | `GET, "/stream" ->
      Body.Reader.close body;
      let out = stream [] in
      let chunk = String.make 65536 'x' in
      let rec loop () =
        Body.Writer.write_string out chunk;
        Body.Writer.flush out (function
          | `Written -> loop ()
          | `Closed -> log t Flush_closed)
      in
      loop ()
    | `POST, "/early-close" -> keep_unread `OK [ "connection", "close" ]
    | `POST, "/early-413" -> keep_unread `Content_too_large []
    | `POST, "/upload" -> continue_handler () reqd
    | `POST, "/echo" ->
      let out =
        stream
          [ "content-length", Option.get (Headers.get headers "content-length")
          ]
      in
      read_body
        body
        ~on_eof:(fun () -> Body.Writer.close out)
        ~on_error:(fun () -> failwith "request body cut short")
        ~on_bytes:(fun s next ->
          Body.Writer.write_string out s;
          Body.Writer.flush out (fun _ -> next ()))
    | `POST, "/read-on-resume" ->
      read_body
        body
        ~on_eof:(fun () -> respond "done")
        ~on_error:(fun () -> log t (Body_cut target))
        ~on_bytes:(fun (_ : string) next -> hold next)
    | `POST, ("/partial" | "/partial-then-wait" | "/respond-in-parts") ->
      let received = Buffer.create 16 in
      read_body
        body
        ~on_eof:(fun () -> Alcotest.fail "a cut body completed")
        ~on_error:(fun () -> log t (Body_cut (Buffer.contents received)))
        ~on_bytes:(fun s next ->
          Buffer.add_string received s;
          next ());
      if target = "/respond-in-parts"
      then
        hold (fun () ->
          let out = stream [ "content-length", "4" ] in
          Body.Writer.write_string out "la";
          Body.Writer.flush out ignore;
          hold (fun () ->
            Body.Writer.write_string out "te";
            Body.Writer.close out))
    | _ -> respond target

  let error_handler t ?request error start_response =
    let respond () = Body.Writer.close (start_response Headers.empty) in
    log t (Failed (Server_connection.error_status error));
    match error, request with
    | `Exn Respond_later, _ -> Queue.add respond t.held
    | _, Some { Request.target = "/partial-then-wait"; _ } ->
      let released = ref false in
      Queue.add (fun () -> released := true) t.held;
      D.in_handler (fun () ->
        until (fun () -> !released);
        respond ())
    | _ -> respond ()

  let listen () =
    let socket = Unix.socket ~cloexec:true PF_INET SOCK_STREAM 0 in
    Unix.setsockopt socket SO_REUSEADDR true;
    Unix.bind socket (ADDR_INET (Unix.inet_addr_loopback, 0));
    Unix.listen socket 16;
    socket

  let connect ?(buffer = Default_buffer) addr =
    let socket = Unix.socket ~cloexec:true PF_INET SOCK_STREAM 0 in
    (* Set after connecting, a small receive buffer stalls the transfer. *)
    (match buffer with
    | Default_buffer -> ()
    | Small_buffer -> Unix.setsockopt_int socket SO_RCVBUF 4096);
    Unix.connect socket addr;
    Unix.set_nonblock socket;
    socket

  let rec retry f =
    match f () with
    | n -> n
    | exception Unix.Unix_error ((EAGAIN | EWOULDBLOCK | EINTR), _, _) ->
      D.sleep 0.0005;
      retry f

  let write socket s =
    let rec go off =
      let len = String.length s - off in
      if len > 0
      then go (off + retry (fun () -> Unix.write_substring socket s off len))
    in
    go 0

  let take socket n =
    let buf = Bytes.create (min n 65536)
    and out = Buffer.create n in
    let rec go () =
      let left = n - Buffer.length out in
      if left > 0
      then
        match
          retry (fun () -> Unix.read socket buf 0 (min left (Bytes.length buf)))
        with
        | 0 -> ()
        | k ->
          Buffer.add_subbytes out buf 0 k;
          go ()
    in
    go ();
    Buffer.contents out

  let take_or_reset socket n =
    try take socket n with Unix.Unix_error (ECONNRESET, _, _) -> ""

  let check_within label seconds since =
    let elapsed = Unix.gettimeofday () -. since in
    if elapsed > seconds
    then Alcotest.failf "%s: %.3f s, more than %.3f s" label elapsed seconds

  let expect label socket s =
    let got = take socket (String.length s) in
    if String.length s < 4096
    then Alcotest.(check string) label s got
    else if not (String.equal s got)
    then Alcotest.failf "%s: %d other bytes" label (String.length got)

  let check_end label socket = Alcotest.(check string) label "" (take socket 1)

  let advance t control seconds =
    settle t;
    control.advance seconds;
    settle t

  let with_socket addr f =
    let socket = connect addr in
    f socket;
    Unix.close socket

  let run_step (type c) t control socket index (step : c step) =
    let label what = Printf.sprintf "step %d: %s" index what in
    match step with
    | Send s -> write socket s
    | Send_refused s -> (try write socket s with Unix.Unix_error _ -> ())
    | Half_close -> Unix.shutdown socket SHUTDOWN_SEND
    | Expect s -> expect (label "output") socket s
    | Expect_within (seconds, s) ->
      let since = Unix.gettimeofday () in
      expect (label "output") socket s;
      check_within (label "output") seconds since
    | End_of_input -> check_end (label "end of input") socket
    | Settle -> settle t
    | Resume ->
      until (fun () -> not (Queue.is_empty t.held));
      (Queue.take t.held) ()
    | Stop ->
      settle t;
      control.stop ();
      settle t
    | Quiet seconds ->
      advance t control seconds;
      Alcotest.(check bool) (label "nothing to read") false (readable socket)
    | Advance seconds -> advance t control seconds
    | Send_late (seconds, s) ->
      (* The server runs neither its read nor its timer between the two. *)
      settle t;
      write socket s;
      control.advance seconds;
      settle t
    | Unserved s ->
      with_socket (Unix.getpeername socket) (fun socket ->
        (try write socket s with Unix.Unix_error _ -> ());
        Alcotest.(check string)
          (label "no response")
          ""
          (take_or_reset socket 1))
    | Readable_after seconds ->
      let since = Unix.gettimeofday () in
      until (fun () -> readable socket);
      if Unix.gettimeofday () -. since < seconds
      then Alcotest.fail (label "readable too early")

  let returned t = List.for_all (fun a -> a.returned) t.accepted
  let until_returned t = until (fun () -> returned t)

  let run_ending (type c) t control socket (ending : c ending) =
    let ends_after label seconds =
      advance t control (seconds -. step);
      Alcotest.(check bool) label false (returned t);
      control.advance step;
      until_returned t
    in
    match ending with
    | Server_closes ->
      check_end "end of input" socket;
      until_returned t;
      Unix.close socket
    | Server_cuts seconds ->
      Alcotest.(check string) "cut" "" (take_or_reset socket 1);
      settle t;
      control.advance seconds;
      until_returned t;
      Unix.close socket
    | Server_fails ->
      ignore (take_or_reset socket 65536 : string);
      Unix.close socket
    | Server_lingers seconds ->
      check_end "end of input" socket;
      ends_after "the server lingers" seconds;
      Unix.close socket
    | Server_aborts seconds ->
      ends_after "the write waits" seconds;
      Unix.close socket
    | Client_closes -> Unix.close socket
    | Client_resets ->
      Unix.setsockopt_optint socket SO_LINGER (Some 0);
      let since = Unix.gettimeofday () in
      Unix.close socket;
      until_returned t;
      check_within "the connection ends after the reset" 1. since

  let run_script t control socket steps ending =
    List.iteri (run_step t control socket) steps;
    run_ending t control socket ending

  let start client request body =
    let result = ref None in
    let finish r = if Option.is_none !result then result := Some r in
    let out =
      client.request
        request
        ~error_handler:(fun e -> finish (Error e))
        ~response_handler:(fun response reader ->
          let received = Buffer.create 16 in
          read_body
            reader
            ~on_eof:(fun () -> finish (Ok (response, Buffer.contents received)))
            ~on_error:(fun () -> Alcotest.fail "response body cut short")
            ~on_bytes:(fun s next ->
              Buffer.add_string received s;
              next ()))
    in
    Body.Writer.write_string out body;
    Body.Writer.close out;
    result

  let fetch client request body = await (start client request body)

  let request_upgrade client =
    let response = ref None in
    Body.Writer.close
      (client.request
         (Request.create
            ~headers:
              (Headers.of_list
                 [ "host", "localhost"
                 ; "connection", "upgrade"
                 ; "upgrade", "echo"
                 ; "content-length", "0"
                 ])
            `GET
            "/upgrade")
         ~error_handler:client_error_handler
         ~response_handler:(fun r _ -> response := Some r));
    Alcotest.(check int) "101" 101 (Status.to_code (await response).status)

  let run_client_step t client = function
    | Fetch (request, body, reply) ->
      (match fetch client request body with
      | Error e -> client_error_handler e
      | Ok (response, received) ->
        Alcotest.(check int) "status" 200 (Status.to_code response.status);
        (match reply, Headers.get_multi response.headers "date" with
        | Body s, [] ->
          if not (String.equal s received)
          then Alcotest.failf "other body, %d bytes" (String.length received)
        | Dated, [ value ] -> check_date_value value
        | Not_dated, [] -> ()
        | _, dates -> Alcotest.failf "Date fields %s" (String.concat ", " dates)))
    | Upgrade_to_echo message ->
      request_upgrade client;
      let received = Buffer.create 16
      and echoed = ref None in
      client.upgrade
        (Runtime.make
           (module Echo)
           (Echo.create ~pending:message (fun t s ->
              Buffer.add_string received s;
              if Buffer.length received >= String.length message
              then (
                Echo.shutdown t;
                echoed := Some (Buffer.contents received)))));
      Alcotest.(check string) "echoed" message (await echoed)
    | Upgrade_to_raising ->
      request_upgrade client;
      client.upgrade (Runtime.make (module Raising) { Raising.sent = false });
      until (fun () -> t.closes <> [])

  let run { name = _; server; peer; events; checks_pool } () =
    let t = create () in
    starved := false;
    let closed what = t.closes <- what :: t.closes in
    let clock, stop, server_closed =
      match peer with
      | Raw (_, System_clock _) -> System, Never, closed
      | Raw (_, Manual_clock (steps, _)) ->
        ( Manual
        , (if List.exists (function Stop -> true | _ -> false) steps
           then Grace 5.
           else Never)
        , closed )
      | Client _ -> System, Never, ignore
    in
    let listening = listen () in
    let addr = Unix.getsockname listening in
    let pooled () =
      ( Ache_private.Buffer_pool.pooled server.config.read_buffer_size
      , Ache_private.Buffer_pool.pooled server.config.response_buffer_size )
    in
    let before = pooled () in
    D.with_server
      server
      clock
      stop
      { request = request_handler t; error = error_handler t }
      ~accepted:(fun a -> t.accepted <- a :: t.accepted)
      ~closed:server_closed
      ~listening
      (fun control ->
         (match peer with
         | Raw (buffer, script) ->
           let socket = connect ~buffer addr in
           (match script with
           | System_clock (steps, ending) ->
             run_script t control socket steps ending
           | Manual_clock (steps, ending) ->
             run_script t control socket steps ending)
         | Client steps ->
           let client = D.client server.io ~closed (connect addr) in
           List.iter (run_client_step t client) steps;
           client.shutdown ();
           (match steps with
           | [ Upgrade_to_raising ] -> ()
           | _ ->
             Alcotest.(check bool) "client closed" true (client.is_closed ())));
         until (fun () -> t.accepted <> [] && returned t));
    Alcotest.(check bool) "the reads left time for others" false !starved;
    Alcotest.(check (list string))
      "events"
      (List.map event_to_string events)
      (List.rev_map event_to_string t.events);
    (match peer, server.io with
    | Raw _, System_io when checks_pool ->
      let read, write = before in
      Alcotest.(check (pair int int))
        "read and write buffers given back"
        (Int.max read 1, Int.max write 1)
        (pooled ())
    | Raw _, (System_io | Counted_io _) | Client _, _ -> ());
    match server.io with
    | System_io -> ()
    | Counted_io _ ->
      Alcotest.(check (list string))
        "closed once"
        D.closed_once
        (List.sort compare t.closes)

  let with_stack_limit f () =
    let old = Gc.get () in
    Fun.protect
      ~finally:(fun () -> Gc.set old)
      (fun () ->
         Gc.set { old with stack_limit = 2_048 };
         f ())

  let stray_bytes () =
    let port, server = stray_server (List.map snd stray_cases) in
    List.iter
      (fun (name, _) ->
         D.run (fun () ->
           let socket = connect (ADDR_INET (Unix.inet_addr_loopback, port)) in
           let client = D.client System_io ~closed:ignore socket in
           let get () =
             fetch
               client
               (Request.create
                  ~headers:(Headers.of_list [ "host", "localhost" ])
                  `GET
                  "/")
               ""
           in
           (match get () with
           | Ok ({ status = `OK; _ }, "ok") -> ()
           | _ -> Alcotest.failf "%s: first request" name);
           (* The stray bytes arrive while this domain does not run the read
              loop. *)
           Unix.sleepf 0.2;
           (match get () with
           | Error `Connection_closed -> ()
           | _ -> Alcotest.failf "%s: second request" name);
           client.shutdown ()))
      stray_cases;
    Alcotest.(check (list string))
      "second requests not sent"
      (List.map (fun _ -> "") stray_cases)
      (Domain.join server)

  (* A client and the socket of its server, which the test plays. *)
  let with_peer f () =
    D.run (fun () ->
      let listening = listen () in
      let client =
        D.client System_io ~closed:ignore (connect (Unix.getsockname listening))
      in
      let peer, _ = Unix.accept ~cloexec:true listening in
      Unix.close listening;
      Unix.set_nonblock peer;
      f client peer;
      client.shutdown ();
      Unix.close peer)

  let client_request =
    Request.create ~headers:(Headers.of_list [ "host", "x" ]) `GET "/"

  let client_head = "GET / HTTP/1.1\r\nhost: x\r\n\r\n"

  let exchange ?hint ?(server_takes = 0.) client peer =
    let response =
      match hint with
      | None -> ok "ok"
      | Some seconds ->
        Printf.sprintf
          "HTTP/1.1 200 OK\r\n\
           content-length: 2\r\n\
           keep-alive: timeout=%d\r\n\
           \r\n\
           ok"
          seconds
    in
    D.both
      (fun () ->
         match fetch client client_request "" with
         | Ok ({ status = `OK; _ }, "ok") -> ()
         | Ok _ | Error _ -> Alcotest.fail "no response")
      (fun () ->
         expect "request" peer client_head;
         D.sleep server_takes;
         write peer response)

  let check_refused client peer =
    (match fetch client client_request "" with
    | Error `Connection_closed -> ()
    | Ok _ | Error _ -> Alcotest.fail "the connection was reused");
    Alcotest.(check bool) "closed" true (client.is_closed ());
    check_end "nothing is written" peer

  let reuse_within_hint client peer =
    exchange ~hint:3 client peer;
    D.sleep 0.6;
    (* The response comes after the first deadline. *)
    exchange ~hint:3 ~server_takes:0.6 client peer;
    D.sleep 0.6;
    Alcotest.(check bool) "open after 0.6 s" false (client.is_closed ());
    let since = Unix.gettimeofday () in
    check_end "the client closes" peer;
    check_within "the client closes" 0.7 since;
    Alcotest.(check bool) "closed after 1 s" true (client.is_closed ());
    check_refused client peer

  let no_reuse_with_hint_2 client peer =
    exchange ~hint:2 client peer;
    check_refused client peer

  let no_reuse_before_timer client peer =
    exchange ~hint:3 client peer;
    D.sleep 0.05;
    (* No timer of this domain runs. *)
    Unix.sleepf 1.1;
    check_refused client peer

  let reuse_without_hint client peer =
    exchange ~hint:3 client peer;
    exchange client peer;
    D.sleep 1.2;
    exchange client peer

  let upgrade_after_hint client peer =
    exchange ~hint:3 client peer;
    let received = ref None in
    client.upgrade
      (Runtime.make
         (module Echo)
         (Echo.create ~pending:"" (fun _ s -> received := Some s)));
    D.sleep 1.2;
    write peer "late";
    Alcotest.(check string) "received" "late" (await received)

  let request_before_response_is_read client peer =
    let check name result =
      match await result with
      | Ok (_, body) -> Alcotest.(check string) name name body
      | Error e -> client_error_handler e
    in
    let first = start client client_request "" in
    expect "first request" peer client_head;
    write peer (ok "first");
    (* The response arrives while this domain does not read it. *)
    Unix.sleepf 0.05;
    let second = start client client_request "" in
    check "first" first;
    expect "second request" peer client_head;
    write peer (ok "second");
    check "second" second

  (* The callback of the first response waits while the write side ends the
     exchange: the bytes of that response are not stray. *)
  let reuse_in_callback client peer =
    let eof = ref false
    and released = ref false in
    let out =
      client.request
        (Request.create
           ~headers:
             (Headers.of_list [ "host", "x"; "transfer-encoding", "chunked" ])
           `POST
           "/")
        ~error_handler:client_error_handler
        ~response_handler:(fun _ reader ->
          read_body
            reader
            ~on_eof:(fun () ->
              eof := true;
              D.in_handler (fun () -> until (fun () -> !released)))
            ~on_error:(fun () -> Alcotest.fail "response body cut short")
            ~on_bytes:(fun _ next -> next ()))
    in
    let head =
      "POST / HTTP/1.1\r\nhost: x\r\ntransfer-encoding: chunked\r\n\r\n"
    in
    Body.Writer.flush out ignore;
    expect "first request" peer head;
    write peer (ok "ok");
    until (fun () -> !eof);
    Body.Writer.close out;
    expect "end of the first request" peer "0\r\n\r\n";
    D.sleep 0.05;
    D.both
      (fun () ->
         match fetch client client_request "" with
         | Ok (_, "second") -> ()
         | Ok _ | Error _ -> Alcotest.fail "second request")
      (fun () ->
         expect "second request" peer client_head;
         released := true;
         write peer (ok "second"))

  let with_reset addr =
    with_socket addr (fun socket ->
      write socket "GET / HTTP/1.1\r\nhost: x\r\n";
      Unix.setsockopt_optint socket SO_LINGER (Some 0))

  let run_error_handler_exception cause () =
    let errors = ref [] in
    D.with_server_run
      ~tcp_nodelay:None
      ~on_error:(fun exn -> errors := exn :: !errors)
      { request = (fun _ _ -> failwith "handler failed")
      ; error =
          (fun ?request:_ error start_response ->
            match error with
            | `Exn _ -> raise Error_handler_failed
            | _ when cause = Bad_head -> raise Error_handler_failed
            | _ -> Body.Writer.close (start_response Headers.empty))
      }
      (fun addr ->
         let request =
           match cause with
           | Bad_head -> "BAD\r\n\r\n"
           | Handler_raises ->
             with_reset addr;
             get "/"
         in
         with_socket addr (fun socket ->
           write socket request;
           check_end "no response" socket);
         until (fun () -> !errors <> []);
         D.sleep 0.1);
    Alcotest.(check (list string))
      "on_error gets the error_handler exception, nothing for the reset"
      [ Printexc.to_string Error_handler_failed ]
      (List.map Printexc.to_string !errors)

  let run_tcp_nodelay tcp_nodelay expected () =
    let port = function
      | Unix.ADDR_INET (_, port) -> port
      | ADDR_UNIX _ -> assert false
    in
    let server_port = ref 0 in
    D.with_server_run
      ~tcp_nodelay
      ~on_error:raise
      { request =
          (fun client reqd ->
            Request_descriptor.respond_with_string
              reqd
              (Response.create `OK)
              (string_of_bool
                 (accepted_socket_nodelay
                    ~server_port:!server_port
                    ~client_port:(port client))))
      ; error =
          (fun ?request:_ _ start -> Body.Writer.close (start Headers.empty))
      }
      (fun addr ->
         server_port := port addr;
         with_socket addr (fun socket ->
           write socket get_close;
           expect "response" socket (nodelay_response expected);
           check_end "end of input" socket))

  let tests =
    let test c = c.name, `Quick, run c in
    let counted c =
      test
        { c with
          name = c.name ^ ", closed once"
        ; server = { c.server with io = Counted_io No_fault }
        }
    in
    List.map
      test
      (counted_cases @ http_cases @ upgrade_cases @ timeout_cases @ client_cases)
    @ List.map counted counted_cases
    @ [ many_requests.name, `Quick, with_stack_limit (run many_requests)
      ; ( "client: response bytes on an idle connection are not a response"
        , `Quick
        , stray_bytes )
      ; ( "client: reused until the Keep-Alive deadline, then closed"
        , `Quick
        , with_peer reuse_within_hint )
      ; ( "client: a hint of 2 s is not reused"
        , `Quick
        , with_peer no_reuse_with_hint_2 )
      ; ( "client: not reused after the deadline, before its timer"
        , `Quick
        , with_peer no_reuse_before_timer )
      ; ( "client: no deadline without a hint"
        , `Quick
        , with_peer reuse_without_hint )
      ; ( "client: an upgrade ends the deadline"
        , `Quick
        , with_peer upgrade_after_hint )
      ; ( "client: a request before the last response is read"
        , `Quick
        , with_peer request_before_response_is_read )
      ; ( "client: reused while a response callback waits"
        , `Quick
        , with_peer reuse_in_callback )
      ; ( "Server.run gives an error_handler exception to on_error"
        , `Quick
        , run_error_handler_exception Handler_raises )
      ; ( "Server.run gives the exception for a bad request to on_error"
        , `Quick
        , run_error_handler_exception Bad_head )
      ; ( "Server.run: TCP_NODELAY off by default"
        , `Quick
        , run_tcp_nodelay None false )
      ; "Server.run ~tcp_nodelay:true", `Quick, run_tcp_nodelay (Some true) true
      ]
end

let tests (module D : DRIVER) =
  let module M = Make (D) in
  M.tests
