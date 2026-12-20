open Ache

module Echo = struct
  type t =
    { mutable pending : string
    ; on_read : t -> string -> unit
    ; mutable closed : bool
    ; mutable reader_k : (unit -> unit) option
    ; mutable writer_k : (unit -> unit) option
    }

  let create ?(pending = "") on_read =
    { pending; on_read; closed = false; reader_k = None; writer_k = None }

  let wake k = match k with None -> () | Some k -> k ()

  let wakeup_writer t =
    let k = t.writer_k in
    t.writer_k <- None;
    wake k

  let send t s =
    t.pending <- t.pending ^ s;
    wakeup_writer t

  let shutdown t =
    t.closed <- true;
    let k = t.reader_k in
    t.reader_k <- None;
    wake k;
    wakeup_writer t

  let next_read_operation t = if t.closed then `Close else `Read

  let read t bs ~off ~len =
    if len > 0 then t.on_read t (Ache.Bigstring.substring bs ~off ~len);
    len

  let read_eof t bs ~off ~len =
    let n = read t bs ~off ~len in
    shutdown t;
    n

  let yield_reader t k = t.reader_k <- Some k

  let next_write_operation t =
    let len = String.length t.pending in
    if len > 0
    then
      `Write
        [ { Iovec.buffer = Ache.Bigstring.of_string t.pending ~off:0 ~len
          ; off = 0
          ; len
          }
        ]
    else if t.closed
    then `Close 0
    else `Yield

  let report_write_result t = function
    | `Ok n -> t.pending <- String.sub t.pending n (String.length t.pending - n)
    | `Closed ->
      t.pending <- "";
      shutdown t

  let yield_writer t k = t.writer_k <- Some k
  let report_exn t _ = shutdown t
  let is_closed t = t.closed && t.pending = ""
end

let echo_server () =
  Runtime.make (module Echo) (Echo.create (fun t s -> Echo.send t s))

exception Respond_later

let big_size = 16 * 1024 * 1024
let big_close_size = 8 * 1024 * 1024

let client_error_handler error =
  match error with
  | `Malformed_response msg -> Alcotest.failf "malformed response: %s" msg
  | `Invalid_response_body_length _ -> Alcotest.fail "invalid body length"
  | `Connection_closed -> Alcotest.fail "connection closed"
  | `Exn exn -> raise exn

(* [value] is an IMF-fixdate (RFC 9110 §5.6.7) within a few seconds of now. *)
let check_date_value value =
  let digits from len =
    String.for_all
      (function '0' .. '9' -> true | _ -> false)
      (String.sub value from len)
  in
  let one_of from names = List.mem (String.sub value from 3) names in
  let format_ok =
    String.length value = 29
    && one_of 0 [ "Mon"; "Tue"; "Wed"; "Thu"; "Fri"; "Sat"; "Sun" ]
    && String.sub value 3 2 = ", "
    && digits 5 2
    && value.[7] = ' '
    && one_of
         8
         [ "Jan"
         ; "Feb"
         ; "Mar"
         ; "Apr"
         ; "May"
         ; "Jun"
         ; "Jul"
         ; "Aug"
         ; "Sep"
         ; "Oct"
         ; "Nov"
         ; "Dec"
         ]
    && value.[11] = ' '
    && digits 12 4
    && value.[16] = ' '
    && digits 17 2
    && value.[19] = ':'
    && digits 20 2
    && value.[22] = ':'
    && digits 23 2
    && String.sub value 25 4 = " GMT"
  in
  if not format_ok then Alcotest.failf "Date %S is not an IMF-fixdate" value;
  let now = int_of_float (Unix.gettimeofday ()) in
  let near =
    List.init 11 (fun i ->
      Ache.Ache_private.Http_date.imf_fixdate (now - 5 + i))
  in
  if not (List.mem value near)
  then Alcotest.failf "Date %S is not within 5 s of now" value

let ws_flood_request =
  "GET /ws-flood HTTP/1.1\r\n\
   host: localhost\r\n\
   upgrade: websocket\r\n\
   connection: Upgrade\r\n\
   sec-websocket-key: dGhlIHNhbXBsZSBub25jZQ==\r\n\
   sec-websocket-version: 13\r\n\
   \r\n"

let ws_101 =
  "HTTP/1.1 101 Switching Protocols\r\n\
   upgrade: websocket\r\n\
   connection: Upgrade\r\n\
   sec-websocket-accept: s3pPLMBiTxaQ9kYGzzhZRbK+xOo=\r\n\
   \r\n"

let get_hello = "GET /hello HTTP/1.1\r\nhost: localhost\r\n\r\n"
let hello_response = "HTTP/1.1 200 OK\r\ncontent-length: 11\r\n\r\nhello world"

let hello_response_close =
  "HTTP/1.1 200 OK\r\n\
   content-length: 11\r\n\
   connection: close\r\n\
   \r\n\
   hello world"

module Short_write = struct
  let length = 512 * 1024
  let body = lazy (String.init length (fun i -> Char.chr (i mod 251)))
  let request = "GET /short-write HTTP/1.1\r\nhost: localhost\r\n\r\n"

  let head =
    Printf.sprintf "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n" length

  let respond reqd =
    Body.Reader.close (Request_descriptor.request_body reqd);
    Request_descriptor.respond_with_bigstring
      reqd
      (Response.create `OK)
      (Bigstring.of_string (Lazy.force body) ~off:0 ~len:length)

  let check response =
    Alcotest.(check bool)
      "complete response without repeated or skipped bytes"
      true
      (String.equal (head ^ Lazy.force body) response)
end

let status_line output =
  match String.index_opt output '\r' with
  | Some i -> String.sub output 0 i
  | None -> output

let unread_body_request target =
  Printf.sprintf
    "POST %s HTTP/1.1\r\nhost: localhost\r\ncontent-length: 100000\r\n\r\nabc"
    target

let early_close_response =
  "HTTP/1.1 200 OK\r\nconnection: close\r\ncontent-length: 2\r\n\r\nno"

let early_413_response =
  "HTTP/1.1 413 Content Too Large\r\ncontent-length: 2\r\n\r\nno"

let large_413_head =
  "POST /early-413 HTTP/1.1\r\n\
   host: localhost\r\n\
   content-length: 10000000\r\n\
   \r\n"

let large_413_response =
  "HTTP/1.1 413 Content Too Large\r\n\
   content-length: 2\r\n\
   connection: close\r\n\
   \r\n\
   no"

let partial_413 =
  String.sub large_413_response 0 (String.length large_413_response - 1)

let upload_request =
  let headers =
    Headers.of_list [ "host", "localhost"; "content-length", "6" ]
  in
  Request.create ~headers `POST "/"

(* Decision 0010: after a response that keeps the connection, the server drains
   at most 256 KiB of an unread body. No timeout is set, so only that limit can
   close the connection. 63 chunks of 4 KiB end within it, 64 pass it. *)
let chunked_413_head =
  "POST /early-413 HTTP/1.1\r\n\
   host: localhost\r\n\
   transfer-encoding: chunked\r\n\
   \r\n"

let chunks n =
  String.concat
    ""
    (List.init n (fun _ -> "1000\r\n" ^ String.make 0x1000 'x' ^ "\r\n"))
  ^ "0\r\n\r\n"

let drain_limit_cases =
  [ ( "content-length 100 KiB"
    , "POST /early-413 HTTP/1.1\r\n\
       host: localhost\r\n\
       content-length: 102400\r\n\
       \r\n"
    , String.make 102400 'x'
    , true )
  ; "63 chunks", chunked_413_head, chunks 63, true
  ; "64 chunks", chunked_413_head, chunks 64, false
  ]

let late_response = "HTTP/1.1 200 OK\r\ncontent-length: 4\r\n\r\nlate"

let live_words () =
  Gc.full_major ();
  (Gc.stat ()).live_words

(* Tests check that a connection is open this long before a deadline. *)
let step = 1. /. 64.

module Raising = struct
  type t = { mutable sent : bool }

  let next_read_operation _ = `Read
  let read _ _ ~off:_ ~len:_ = failwith "read"
  let read_eof _ _ ~off:_ ~len:_ = failwith "read_eof"
  let yield_reader _ _ = ()

  let next_write_operation t =
    if t.sent
    then `Yield
    else
      `Write
        [ { Iovec.buffer = Ache.Bigstring.of_string "ping" ~off:0 ~len:4
          ; off = 0
          ; len = 4
          }
        ]

  let report_write_result t _ = t.sent <- true
  let yield_writer _ _ = ()
  let report_exn _ _ = failwith "report_exn"
  let is_closed _ = false
  let shutdown _ = ()
end

let kernel_spreads_connections =
  match
    In_channel.with_open_text "/proc/sys/kernel/ostype" In_channel.input_all
  with
  | ostype -> String.trim ostype = "Linux"
  | exception Sys_error _ -> false

let default_minor_heap_size = (Gc.get ()).minor_heap_size

let check_domain_response ~minor_heap_size seen response =
  let body =
    match String.split_on_char '\n' response |> List.rev with
    | body :: _ -> body
    | [] -> ""
  in
  Alcotest.(check string)
    "response"
    (Printf.sprintf
       "HTTP/1.1 200 OK\r\ncontent-length: %d\r\nconnection: close\r\n\r\n%s"
       (String.length body)
       body)
    response;
  Scanf.sscanf body "%d %d" (fun domain size ->
    Alcotest.(check int) "minor heap size" minor_heap_size size;
    Hashtbl.replace seen domain ())

let get_close = "GET / HTTP/1.1\r\nhost: localhost\r\nconnection: close\r\n\r\n"

let accepted_socket_nodelay ~server_port ~client_port =
  (* Unix.file_descr is int on Unix: otherlibs/unix/unix.ml. *)
  let fd_of_int : int -> Unix.file_descr = Obj.magic in
  let port = function
    | Unix.ADDR_INET (_, port) -> Some port
    | ADDR_UNIX _ -> None
  in
  let rec find n =
    if n = 1024
    then Alcotest.fail "no accepted socket"
    else
      let fd = fd_of_int n in
      match port (Unix.getsockname fd), port (Unix.getpeername fd) with
      | Some local, Some peer when local = server_port && peer = client_port ->
        Unix.getsockopt fd TCP_NODELAY
      | _ | (exception Unix.Unix_error _) -> find (n + 1)
  in
  find 0

let nodelay_response nodelay =
  let body = string_of_bool nodelay in
  Printf.sprintf
    "HTTP/1.1 200 OK\r\ncontent-length: %d\r\nconnection: close\r\n\r\n%s"
    (String.length body)
    body

exception On_listen_failed
exception Error_handler_failed

let ws_handshake target =
  Printf.sprintf
    "GET %s HTTP/1.1\r\n\
     host: localhost\r\n\
     upgrade: websocket\r\n\
     connection: Upgrade\r\n\
     sec-websocket-key: dGhlIHNhbXBsZSBub25jZQ==\r\n\
     sec-websocket-version: 13\r\n\
     \r\n"
    target

let ws_frame ?(fin = true) opcode payload =
  let mask = "\x01\x02\x03\x04" in
  let len = String.length payload in
  assert (len < 126);
  String.make 1 (Char.chr ((if fin then 0x80 else 0) lor opcode))
  ^ String.make 1 (Char.chr (0x80 lor len))
  ^ mask
  ^ String.mapi
      (fun i c -> Char.chr (Char.code c lxor Char.code mask.[i land 3]))
      payload

let ws_backlog_size = 0x1000000

(* Client: response bytes on an idle connection (undici GHSA-35p6-xmwp-9g52).
   The server runs in another domain with blocking sockets, so that the client
   domain can block while the stray bytes arrive. For each of [strays], it
   accepts a connection, answers the first request, sends the stray bytes 50 ms
   later, and answers a second request if one comes within 1 s. The domain
   returns the second requests. *)
let stray_server strays =
  let listening = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  Unix.setsockopt listening Unix.SO_REUSEADDR true;
  Unix.bind listening (Unix.ADDR_INET (Unix.inet_addr_loopback, 0));
  Unix.listen listening 1;
  let port =
    match Unix.getsockname listening with
    | Unix.ADDR_INET (_, port) -> port
    | Unix.ADDR_UNIX _ -> assert false
  in
  let serve stray =
    let socket, _ = Unix.accept listening in
    let write s =
      try ignore (Unix.write_substring socket s 0 (String.length s) : int) with
      | Unix.Unix_error _ -> ()
    in
    let buf = Bytes.create 4096 in
    let rec read_head acc =
      let rec has_end i =
        i + 4 <= String.length acc
        && (String.sub acc i 4 = "\r\n\r\n" || has_end (i + 1))
      in
      if has_end 0
      then acc
      else
        match Unix.read socket buf 0 (Bytes.length buf) with
        | 0 -> acc
        | n -> read_head (acc ^ Bytes.sub_string buf 0 n)
        | exception Unix.Unix_error _ -> acc
    in
    ignore (read_head "" : string);
    write "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok";
    Unix.sleepf 0.05;
    write stray;
    Unix.setsockopt_float socket Unix.SO_RCVTIMEO 1.0;
    let second = read_head "" in
    if second <> ""
    then write "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nreal";
    Unix.close socket;
    second
  in
  ( port
  , Domain.spawn (fun () ->
      Fun.protect
        ~finally:(fun () -> Unix.close listening)
        (fun () -> List.map serve strays)) )

let stray_cases =
  [ "a response", "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nevil"
  ; "part of a head", "HTTP/1.1 200 OK\r\n"
  ]

let continue_size = 2 * 1024 * 1024

let continue_request =
  Printf.sprintf
    "POST /upload HTTP/1.1\r\n\
     host: localhost\r\n\
     expect: 100-continue\r\n\
     content-length: %d\r\n\
     \r\n"
    continue_size

let continue_100 = "HTTP/1.1 100 Continue\r\n\r\n"

let continue_final =
  Printf.sprintf "HTTP/1.1 200 OK\r\ncontent-length: 7\r\n\r\n%d" continue_size

let continue_handler _ reqd =
  let body = Request_descriptor.request_body reqd in
  let received = ref 0 in
  let rec on_read _ ~off:_ ~len =
    received := !received + len;
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  and on_eof () =
    let s = string_of_int !received in
    Request_descriptor.respond_with_string
      reqd
      (Response.create
         ~headers:
           (Headers.of_list
              [ "content-length", string_of_int (String.length s) ])
         `OK)
      s
  and on_error () = () in
  Body.Reader.schedule_read body ~on_eof ~on_error ~on_read

let auto_continue = { Config.default with auto_continue = true }

module Forward = struct
  let result : [ `Ok | `Reader_failed | `Writer_closed ] option ref = ref None

  let name = function
    | None -> "none"
    | Some `Ok -> "Ok"
    | Some `Reader_failed -> "Reader_failed"
    | Some `Writer_closed -> "Writer_closed"

  let check expected =
    Alcotest.(check string)
      "forward result"
      (name (Some expected))
      (name !result)

  let respond reqd =
    let request = Request_descriptor.request reqd in
    let headers =
      match request.target with
      | "/forward-chunked" -> [ "transfer-encoding", "chunked" ]
      | _ ->
        [ ( "content-length"
          , Option.get (Headers.get request.headers "content-length") )
        ]
    in
    let writer =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create ~headers:(Headers.of_list headers) `OK)
    in
    result := None;
    Body.Reader.forward (Request_descriptor.request_body reqd) writer (fun r ->
      result := Some r;
      Body.Writer.close writer)

  let payload n = String.init n (fun i -> Char.chr (i mod 251))
  let sizes = [ 0; 1; 0x10000; 0x100000 ]
  let large = 3_000_000

  let headers n =
    Headers.of_list [ "host", "localhost"; "content-length", string_of_int n ]

  let post ?(close = false) n =
    Printf.sprintf
      "POST /forward HTTP/1.1\r\n\
       host: localhost\r\n\
       %scontent-length: %d\r\n\
       \r\n\
       %s"
      (if close then "connection: close\r\n" else "")
      n
      (payload n)

  let response ?(close = false) n =
    Printf.sprintf
      "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n%s\r\n%s"
      n
      (if close then "connection: close\r\n" else "")
      (payload n)

  let pipelined = post 0x10000 ^ post 0x4001 ^ post ~close:true 1

  let pipelined_response =
    response 0x10000 ^ response 0x4001 ^ response ~close:true 1

  let cut = String.sub (post 0x10000) 0 0x8000
end
