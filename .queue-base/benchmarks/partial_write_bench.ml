open Ache
module Server = Server_connection

let bigstring s = Bigstring.of_string s ~off:0 ~len:(String.length s)
let request = bigstring "GET / HTTP/1.1\r\nHost: local\r\n\r\n"
let slice = 4096

let run pieces =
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
      let len = (4 * slice) + if pos = 0 then String.length head else 0 in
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
  let iterations = 131072 / pieces in
  let sample _ =
    Gc.full_major ();
    let bytes = Gc.allocated_bytes () in
    let start = Sys.time () in
    for _ = 1 to iterations do
      once false
    done;
    let elapsed = Sys.time () -. start in
    let allocated = Gc.allocated_bytes () -. bytes in
    elapsed *. 1e6 /. float iterations, allocated /. float iterations
  in
  let samples = Array.init 7 sample in
  Array.sort compare samples;
  let us, bytes = samples.(3) in
  Printf.printf
    "%4d KiB %8.2f us/response %10.0f allocated bytes/response\n%!"
    (size / 1024)
    us
    bytes

let () = List.iter run [ 16; 64; 128; 256; 512; 1024 ]
