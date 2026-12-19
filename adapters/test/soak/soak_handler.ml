open Ache

let ready port = Printf.printf "ready %d\n%!" port

let ready_unix = function
  | Unix.ADDR_INET (_, port) -> ready port
  | Unix.ADDR_UNIX _ -> assert false

let ready_eio = function
  | `Tcp (_, port) -> ready port
  | `Unix _ -> assert false

let pattern n = String.init n (fun i -> Char.chr (((i * 31) + n) land 255))

type proxy =
  on_response:(Response.t -> Body.Reader.t -> finish:(unit -> unit) -> unit)
  -> (Body.Writer.t -> unit)
  -> unit

let no_proxy : proxy = fun ~on_response:_ _ -> failwith "no proxy"

let upstream_request =
  Request.create
    ~headers:(Headers.of_list [ "host", "x"; "transfer-encoding", "chunked" ])
    `POST
    "/forward"

let request_handler ?(proxy = no_proxy) _ reqd =
  let req = Request_descriptor.request reqd in
  let body = Request_descriptor.request_body reqd in
  let chunked = Headers.of_list [ "transfer-encoding", "chunked" ] in
  match String.split_on_char '/' req.target with
  | [ ""; "fixed"; n ] ->
    let n = int_of_string n in
    let p = pattern n in
    let cl = Headers.of_list [ "content-length", string_of_int n ] in
    (match n mod 3 with
    | 0 ->
      Request_descriptor.respond_with_string
        reqd
        (Response.create ~headers:cl `OK)
        p
    | 1 ->
      let bs = Bigstring.of_string p ~off:0 ~len:n in
      Request_descriptor.respond_with_bigstring
        reqd
        (Response.create ~headers:cl `OK)
        bs
    | _ ->
      let w =
        Request_descriptor.respond_with_streaming
          reqd
          (Response.create ~headers:cl `OK)
      in
      let rec go i =
        if i >= n
        then Body.Writer.close w
        else
          let k = Int.min (n - i) (1 + (i * 7919 mod 40000)) in
          Body.Writer.write_string w ~off:i ~len:k p;
          Body.Writer.flush w (fun _ -> go (i + k))
      in
      go 0)
  | [ ""; "forward" ] ->
    let w =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create ~headers:chunked `OK)
    in
    Body.Reader.forward body w (fun _ -> Body.Writer.close w)
  | [ ""; "proxy" ] ->
    proxy
      ~on_response:(fun _ up_body ~finish ->
        let w =
          Request_descriptor.respond_with_streaming
            reqd
            (Response.create ~headers:chunked `OK)
        in
        Body.Reader.forward up_body w (fun _ ->
          Body.Writer.close w;
          finish ()))
      (fun up_w ->
         Body.Reader.forward body up_w (fun _ -> Body.Writer.close up_w))
  | [ ""; "echo" ] ->
    let w =
      Request_descriptor.respond_with_streaming
        reqd
        (Response.create ~headers:chunked `OK)
    in
    let rec on_read bs ~off ~len =
      Body.Writer.write_bigstring w ~off ~len bs;
      Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
    and on_eof () = Body.Writer.close w
    and on_error () = Body.Writer.close w in
    Body.Reader.schedule_read body ~on_eof ~on_error ~on_read
  | _ ->
    Request_descriptor.respond_with_string reqd (Response.create `Not_found) ""

let error_handler _ ?request:_ _ start =
  let w = start Headers.empty in
  Body.Writer.close w
