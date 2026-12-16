open Ache
module C = Client_connection
module S = Server_connection

let big s = Bigstring.of_string s ~off:0 ~len:(String.length s)

let compare_cpu label ~rounds ~units a b =
  let sample run =
    Gc.full_major ();
    let start = Sys.time () in
    for _ = 1 to rounds do
      run ()
    done;
    (Sys.time () -. start) *. 1e9 /. float (rounds * units)
  in
  let samples =
    Array.init 7 (fun i ->
      if i mod 2 = 0
      then
        let x = sample a in
        x, sample b
      else
        let y = sample b in
        sample a, y)
  in
  let median f =
    let times = Array.map f samples in
    Array.sort Float.compare times;
    times.(3)
  in
  let x = median fst
  and y = median snd in
  Printf.printf "%-36s %9.1f / %9.1f ns (%5.2fx)\n%!" label x y (x /. y)

let pipeline depth =
  let config = { Config.default with max_pipelined_requests = depth } in
  let request =
    Request.create ~headers:(Headers.of_list [ "host", "a" ]) `GET "/"
  in
  let reply = "HTTP/1.1 204 No Content\r\n\r\n" in
  let size = String.length reply in
  let replies = big (String.concat "" (List.init depth (fun _ -> reply))) in
  let run mode =
    let c = C.create ~config () in
    let seen = ref 0 in
    let replacements =
      match mode with `Batch _ -> 1 | `Fragments _ -> 0 | `Refill _ -> depth
    in
    let handler i (r : Response.t) body =
      if
        i <> !seen
        || r.status <> `No_content
        || not (Body.Reader.is_closed body)
      then failwith "response order";
      incr seen
    in
    let handlers = Array.init depth handler in
    let replacements = Array.init replacements (fun i -> handler (depth + i)) in
    let send response_handler =
      Body.Writer.close
        (C.request c request ~response_handler ~error_handler:(fun _ ->
           failwith "request"))
    in
    let read off len =
      if C.next_read_operation c <> `Read || C.read c replies ~off ~len <> len
      then failwith "short read"
    in
    let read_batch ~split first count =
      let offset i = (i * size) + if i = 0 || i = depth then 0 else split in
      let off = offset first in
      read off (offset (first + count) - off)
    in
    let rec write () =
      match C.next_write_operation c with
      | `Write vs ->
        C.report_write_result c (`Ok (Iovec.lengthv vs));
        write ()
      | `Yield -> ()
      | `Close _ -> failwith "closed client"
    in
    fun () ->
      seen := 0;
      Array.iter send handlers;
      write ();
      (match mode with
      | `Fragments split ->
        for i = 0 to depth - 1 do
          read_batch ~split i 1
        done
      | `Refill batch ->
        for i = 0 to (depth / batch) - 1 do
          let first = i * batch in
          read_batch ~split:1 first batch;
          for j = first to first + batch - 1 do
            send replacements.(j)
          done
        done;
        write ();
        read 0 (Bigstring.length replies)
      | `Batch refill ->
        let off = (2 * size) + 1 in
        read 0 off;
        if refill then send replacements.(0);
        read off (Bigstring.length replies - off);
        if not refill then send replacements.(0);
        write ();
        read 0 size);
      if
        C.next_read_operation c <> `Read
        || !seen <> depth + Array.length replacements
        || not (Ache_private.Client_connection.is_waiting c)
      then failwith "incomplete pipeline"
  in
  compare_cpu
    (Printf.sprintf "split / aligned, depth %d" depth)
    ~rounds:(65536 / depth)
    ~units:depth
    (run (`Fragments 1))
    (run (`Fragments 0));
  compare_cpu
    (Printf.sprintf "refill before / after batch, %d" depth)
    ~rounds:(65536 / depth)
    ~units:(depth + 1)
    (run (`Batch true))
    (run (`Batch false));
  compare_cpu
    (Printf.sprintf "refill every 1 / 2 replies, %d" depth)
    ~rounds:(65536 / depth)
    ~units:(2 * depth)
    (run (`Refill 1))
    (run (`Refill 2))

let server handler target =
  let c = S.create handler in
  let input = big ("GET " ^ target ^ " HTTP/1.1\r\nHost: a\r\n\r\n") in
  let len = Bigstring.length input in
  let rec drain output sent =
    match S.next_write_operation c with
    | `Write vs ->
      Option.iter
        (fun b ->
           List.iter
             (fun { Iovec.buffer; off; len } ->
                Buffer.add_string b (Bigstring.substring buffer ~off ~len))
             vs)
        output;
      let n = Iovec.lengthv vs in
      S.report_write_result c (`Ok n);
      drain output (sent + n)
    | `Yield -> sent
    | `Close _ -> failwith "closed server"
  in
  let once output =
    if S.next_read_operation c <> `Read || S.read c input ~off:0 ~len <> len
    then failwith "request";
    drain output 0
  in
  let b = Buffer.create 256 in
  let expected = once (Some b) in
  ( Buffer.contents b
  , fun () -> if once None <> expected then failwith "short write" )

let responses label rounds (wire, a) (other, b) =
  if wire <> other || not (String.starts_with ~prefix:"HTTP/1.1 200 " wire)
  then failwith "different response bytes";
  compare_cpu label ~rounds ~units:1 a b

let heads len =
  let fields = if len = 0 then [] else [ "X-Static", String.make len 'x' ] in
  let headers = Headers.of_list (("content-length", "0") :: fields) in
  let response = Response.create ~headers `OK in
  let prepared = Response.prepare response in
  let run f = server (fun t -> f t Bigstring.empty) "/" in
  responses
    (Printf.sprintf "ordinary / prepared, %d B field" len)
    16384
    (run (fun t -> Request_descriptor.respond_with_bigstring t response))
    (run (fun t -> Request_descriptor.respond_with_prepared t prepared))

let () =
  List.iter pipeline [ 8; 128; 512; 2048; 4096 ];
  List.iter heads [ 0; 256; 1024; 4096; 8192 ];
  let run = server Vs_ache.Handler.handle in
  responses
    "string / fixed, 256 KiB"
    1024
    (run "/string/262144")
    (run "/fixed/262144");
  responses
    "copy / schedule, 32 x 128 KiB"
    128
    (run "/stream/131072/32")
    (run "/schedule/131072/32")
