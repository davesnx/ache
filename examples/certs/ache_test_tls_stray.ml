(* A TLS server for the tests of the idle-connection check of the TLS clients
   (undici GHSA-35p6-xmwp-9g52). It runs in another domain on blocking sockets,
   so that the client domain can block while the stray records arrive. *)

type stray =
  | Data of string  (** Application data: bytes that look like a response. *)
  | Key_update  (** A TLS 1.3 KeyUpdate that asks for the client's: no data. *)
  | Close_notify  (** A close_notify alert, with the TCP connection open. *)
  | Empty_records of int
  (** That many empty application-data records, in one write. *)
  | Key_updates of int
  (** That many TLS 1.3 KeyUpdates that ask for the client's, in one write. *)

let write socket s =
  try ignore (Unix.write_substring socket s 0 (String.length s) : int) with
  | Unix.Unix_error _ -> ()

let has_head s =
  let rec from i =
    i + 4 <= String.length s && (String.sub s i 4 = "\r\n\r\n" || from (i + 1))
  in
  from 0

(* Reads TLS records, one at a time, until the plaintext holds a request head,
   or the input ends. Also returns the number of records without data or
   close_notify: after the handshake, the client's key updates. *)
let read_head socket state =
  let buf = Bytes.create 0x4000 in
  let rec loop state input acc updates =
    if has_head acc
    then state, acc, updates
    else
      match Unix.read socket buf 0 (Bytes.length buf) with
      | 0 | (exception Unix.Unix_error _) -> state, acc, updates
      | n -> records state (input ^ Bytes.sub_string buf 0 n) acc updates
  and records state input acc updates =
    let length = String.length input in
    if length < 5 || length < 5 + String.get_uint16_be input 3
    then loop state input acc updates
    else
      let size = 5 + String.get_uint16_be input 3 in
      match Tls.Engine.handle_tls state (String.sub input 0 size) with
      | Ok (state, eof, `Response response, `Data data) ->
        Option.iter (write socket) response;
        let acc = acc ^ Option.value data ~default:"" in
        if Option.is_some eof
        then state, acc, updates
        else
          records
            state
            (String.sub input size (length - size))
            acc
            (if Option.is_none data then updates + 1 else updates)
      | Error (_, `Response response) ->
        write socket response;
        state, acc, updates
  in
  loop state "" "" 0

let send socket state s =
  match Tls.Engine.send_application_data state [ s ] with
  | Some (state, data) ->
    write socket data;
    state
  | None -> failwith "Ache_test_tls_stray: the session is not ready"

let send_stray socket state = function
  | Data s -> send socket state s
  | Key_update ->
    (match Tls.Engine.key_update ~request:true state with
    | Ok (state, data) ->
      write socket data;
      state
    | Error _ -> failwith "Ache_test_tls_stray: key update needs TLS 1.3")
  | Close_notify ->
    let state, data = Tls.Engine.send_close_notify state in
    write socket data;
    state
  | Empty_records n ->
    let rec records state acc = function
      | 0 -> state, String.concat "" (List.rev acc)
      | n ->
        (match Tls.Engine.send_application_data state [ "" ] with
        | Some (state, data) -> records state (data :: acc) (n - 1)
        | None -> failwith "Ache_test_tls_stray: the session is not ready")
    in
    let state, data = records state [] n in
    write socket data;
    state
  | Key_updates n ->
    let rec updates state acc = function
      | 0 -> state, String.concat "" (List.rev acc)
      | n ->
        (match Tls.Engine.key_update ~request:true state with
        | Ok (state, data) -> updates state (data :: acc) (n - 1)
        | Error _ -> failwith "Ache_test_tls_stray: key update needs TLS 1.3")
    in
    let state, data = updates state [] n in
    write socket data;
    state

(* For each of [strays] in turn: accepts a connection, answers the first request
   with [200 ok], sends the stray 50 ms later, and answers a second request with
   [200 real] if one comes within 1 s. The domain returns, for each, the head of
   the second request ([""] for none) and the number of key updates the client
   sent after the stray. *)
let start config strays =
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
    Fun.protect
      ~finally:(fun () -> Unix.close socket)
      (fun () ->
         let state, _, _ = read_head socket (Tls.Engine.server config) in
         let state =
           send socket state "HTTP/1.1 200 OK\r\nContent-Length: 2\r\n\r\nok"
         in
         Unix.sleepf 0.05;
         let state = send_stray socket state stray in
         Unix.setsockopt_float socket Unix.SO_RCVTIMEO 1.0;
         let state, second, updates = read_head socket state in
         (* After its close_notify the server sends nothing more. *)
         if has_head second && stray <> Close_notify
         then
           ignore
             (send
                socket
                state
                "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nreal"
              : Tls.Engine.state);
         second, updates)
  in
  let serve stray =
    try serve stray with exn -> "exception " ^ Printexc.to_string exn, 0
  in
  ( port
  , Domain.spawn (fun () ->
      Fun.protect
        ~finally:(fun () -> Unix.close listening)
        (fun () -> List.map serve strays)) )

(* The name of each case, its stray, and the outcome of the second request that
   the client must see. *)
let cases =
  [ ( "a response"
    , Data "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nevil"
    , "Connection_closed" )
  ; "part of a head", Data "HTTP/1.1 200 OK\r\n", "Connection_closed"
  ; ( "a response after 8 KiB of empty lines"
    , Data
        (String.concat "" (List.init 0x1000 (fun _ -> "\r\n"))
        ^ "HTTP/1.1 200 OK\r\nContent-Length: 4\r\n\r\nevil")
    , "Connection_closed" )
  ; "close_notify", Close_notify, "Connection_closed"
  ; "a key update", Key_update, "200 real"
  ; "an empty line", Data "\r\n", "200 real"
  ; ( "15 KiB of empty records: less than the idle check reads"
    , Empty_records 700
    , "200 real" )
  ]

let strays = List.map (fun (_, stray, _) -> stray) cases

(* Whether the server must see a second request in each case. *)
let second_requests_sent =
  List.map (fun (_, _, outcome) -> outcome <> "Connection_closed") cases
