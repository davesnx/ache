open Ache
module Server = Server_connection

let bigstring s = Bigstring.of_string s ~off:0 ~len:(String.length s)
let request = bigstring "GET / HTTP/1.1\r\nHost: local\r\n\r\n"

let measure ~iterations once =
  let sample _ =
    Gc.full_major ();
    let bytes = Gc.allocated_bytes () in
    let start = Sys.time () in
    for _ = 1 to iterations do
      once ()
    done;
    let elapsed = Sys.time () -. start in
    let allocated = Gc.allocated_bytes () -. bytes in
    elapsed *. 1e6 /. float iterations, allocated /. float iterations
  in
  let samples = Array.init 7 sample in
  Array.sort compare samples;
  samples.(3)

let run ~slice ~write_size pieces =
  let size = pieces * slice in
  let payload =
    String.init size (fun i -> Char.chr ((i + (i / slice)) mod 251))
  in
  let data = bigstring payload in
  let headers = Headers.of_list [ "content-length", string_of_int size ] in
  let response = Response.create ~headers `OK in
  let head =
    Printf.sprintf "HTTP/1.1 200 OK\r\ncontent-length: %d\r\n\r\n" size
  in
  let expected = head ^ payload in
  let conn =
    Server.create (fun reqd ->
      let body = Request_descriptor.respond_with_streaming reqd response in
      for i = 0 to pieces - 1 do
        Body.Writer.schedule_bigstring body data ~off:(i * slice) ~len:slice
      done;
      Body.Writer.close body)
  in
  let rec consume verify pos left = function
    | _ when left = 0 -> ()
    | [] -> failwith "less than one write window available"
    | { Iovec.buffer; off; len } :: rest ->
      let len = min len left in
      if
        verify
        && Bigstring.substring buffer ~off ~len <> String.sub expected pos len
      then failwith "wrong output";
      consume verify (pos + len) (left - len) rest
  in
  let rec drain verify pos =
    match Server.next_write_operation conn with
    | `Write vs ->
      let len = write_size + if pos = 0 then String.length head else 0 in
      consume verify pos len vs;
      Server.report_write_result conn (`Ok len);
      drain verify (pos + len)
    | `Yield when pos = String.length expected -> ()
    | `Yield | `Close _ -> failwith "incomplete response"
  in
  let once verify =
    let len = Bigstring.length request in
    if
      Server.next_read_operation conn <> `Read
      || Server.read conn request ~off:0 ~len <> len
    then failwith "incomplete request";
    drain verify 0
  in
  once true;
  let us, bytes =
    measure ~iterations:(131072 / pieces) (fun () -> once false)
  in
  Printf.printf
    "%4d KiB, %4d B slices, %5d B writes %8.2f us/response %10.0f allocated \
     bytes/response\n\
     %!"
    (size / 1024)
    slice
    write_size
    us
    bytes

let rolling_refill depth =
  let module Encoder = Ache_private.Encoder in
  let len = 80 * 1024 in
  let piece = { Encoder.buffer = Bigstring.create len; off = 0; len } in
  let encoder = Encoder.create 16 in
  for _ = 1 to depth do
    Encoder.schedule_iovec encoder piece
  done;
  let refill () =
    Encoder.shift encoder len;
    Encoder.schedule_iovec encoder piece
  in
  let us, bytes = measure ~iterations:4096 refill in
  if Encoder.drain encoder <> depth * len then failwith "wrong refill depth";
  Printf.printf
    "%4d queued slices %8.2f ns/refill %6.2f allocated bytes/refill\n%!"
    depth
    (us *. 1000.)
    bytes

let () =
  List.iter (run ~slice:4096 ~write_size:16384) [ 16; 64; 128; 256; 512; 1024 ];
  List.iter
    (fun write_size -> run ~slice:64 ~write_size 1024)
    [ 4096; 1024; 64 ];
  List.iter rolling_refill [ 64; 1024; 4096 ]
