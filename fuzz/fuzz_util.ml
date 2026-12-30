open Ache

let fail fmt = Printf.ksprintf failwith fmt
let pad = 3

let padded_bigstring s =
  let len = String.length s in
  let buf = String.make pad 'Z' ^ s ^ "ZZZ" in
  Bigstring.of_string buf ~off:0 ~len:(len + pad + 3)

let iovecs_length iovecs =
  List.fold_left (fun acc { Iovec.len; _ } -> acc + len) 0 iovecs

let iovecs_to_string iovecs =
  let buf = Buffer.create (iovecs_length iovecs) in
  List.iter
    (fun { Iovec.buffer; off; len } ->
       Buffer.add_string buf (Bigstring.substring buffer ~off ~len))
    iovecs;
  Buffer.contents buf

let iovecs_prefix iovecs n =
  let buf = Buffer.create n in
  let rec go rem = function
    | [] -> ()
    | _ when rem <= 0 -> ()
    | { Iovec.buffer; off; len } :: rest ->
      let take = Int.min rem len in
      Buffer.add_string buf (Bigstring.substring buffer ~off ~len:take);
      go (rem - take) rest
  in
  go n iovecs;
  Buffer.contents buf

let chunks_of_size size s =
  let len = String.length s in
  if len = 0
  then []
  else
    let rec go off acc =
      if off >= len
      then List.rev acc
      else
        let n = Int.min size (len - off) in
        go (off + n) (String.sub s off n :: acc)
    in
    go 0 []

let chunks_at_crlf s =
  let len = String.length s in
  if len = 0
  then []
  else
    let rec go start i acc =
      if i >= len
      then
        let acc =
          if start < len then String.sub s start (len - start) :: acc else acc
        in
        List.rev acc
      else
        match s.[i] with
        | '\r' | '\n' ->
          let chunk = String.sub s start (i - start + 1) in
          go (i + 1) (i + 1) (chunk :: acc)
        | _ -> go start (i + 1) acc
    in
    go 0 0 []

let chunks_fib s =
  let len = String.length s in
  if len = 0
  then []
  else
    let rec go off a b acc =
      if off >= len
      then List.rev acc
      else
        let n = Int.min a (len - off) in
        go (off + n) b (a + b) (String.sub s off n :: acc)
    in
    go 0 1 2 []

let split_chunks ~mode s =
  if String.length s = 0
  then []
  else
    match mode land 7 with
    | 0 -> [ s ]
    | 1 -> chunks_of_size 1 s
    | 2 -> chunks_of_size 2 s
    | 3 -> chunks_of_size 3 s
    | 4 -> chunks_of_size 5 s
    | 5 -> chunks_at_crlf s
    | 6 -> chunks_of_size 13 s
    | _ -> chunks_fib s
