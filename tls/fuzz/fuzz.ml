let read path = In_channel.with_open_bin path In_channel.input_all

let mutate st s =
  let b = Buffer.create (String.length s + 16) in
  let n = String.length s in
  let rand_byte () = Char.chr (Random.State.int st 256) in
  (match Random.State.int st 6 with
  | 0 when n > 0 ->
    let i = Random.State.int st n in
    let c = Char.code s.[i] lxor (1 lsl Random.State.int st 8) in
    Buffer.add_string b (String.sub s 0 i);
    Buffer.add_char b (Char.chr c);
    Buffer.add_string b (String.sub s (i + 1) (n - i - 1))
  | 1 when n > 0 ->
    let i = Random.State.int st n in
    Buffer.add_string b (String.sub s 0 i);
    Buffer.add_char b (rand_byte ());
    Buffer.add_string b (String.sub s (i + 1) (n - i - 1))
  | 2 -> Buffer.add_string b (String.sub s 0 (Random.State.int st (n + 1)))
  | 3 ->
    let i = Random.State.int st (n + 1) in
    Buffer.add_string b (String.sub s 0 i);
    for _ = 1 to 1 + Random.State.int st 8 do
      Buffer.add_char b (rand_byte ())
    done;
    Buffer.add_string b (String.sub s i (n - i))
  | 4 when n > 1 ->
    let i = Random.State.int st n in
    let len = 1 + Random.State.int st (n - i) in
    Buffer.add_string b (String.sub s 0 i);
    Buffer.add_string b (String.sub s (i + len) (n - i - len))
  | _ when n > 0 ->
    let i = Random.State.int st n in
    Buffer.add_string b (String.sub s 0 i);
    Buffer.add_char
      b
      [| '\x00'; '\xff'; '\x40'; '\x3f' |].(Random.State.int st 4);
    Buffer.add_string b (String.sub s (i + 1) (n - i - 1))
  | _ -> Buffer.add_string b s);
  Buffer.contents b

let check what input =
  try Fuzz_tls.run input with
  | exn ->
    let bt = Printexc.get_backtrace () in
    Printf.printf
      "FAIL %s: %s\n%sinput (hex): %s\n"
      what
      (Printexc.to_string exn)
      bt
      (String.concat
         ""
         (List.map
            (fun c -> Printf.sprintf "%02x" (Char.code c))
            (List.of_seq (String.to_seq input))));
    exit 1

let () =
  Printexc.record_backtrace true;
  let dir = Sys.argv.(1) in
  let corpus =
    Sys.readdir dir
    |> Array.to_list
    |> List.sort compare
    |> List.map (fun f -> f, read (Filename.concat dir f))
    |> Array.of_list
  in
  Fuzz_tls.warmup ();
  Array.iter (fun (f, input) -> check f input) corpus;
  let seed =
    match Sys.getenv_opt "ACHE_FUZZ_SEED" with
    | Some s -> int_of_string s
    | None ->
      Random.self_init ();
      Random.bits ()
  and scale =
    Option.fold ~none:1 ~some:int_of_string (Sys.getenv_opt "ACHE_FUZZ_SCALE")
  in
  let st = Random.State.make [| seed |] in
  let cases = 2000 * scale in
  for i = 1 to cases do
    let f, input = corpus.(Random.State.int st (Array.length corpus)) in
    let rec go k input =
      if k = 0 then input else go (k - 1) (mutate st input)
    in
    check
      (Printf.sprintf "seed %d case %d (from %s)" seed i f)
      (go (1 + Random.State.int st 4) input)
  done;
  Printf.printf
    "tls fuzz: seed %d, %d corpus files, %d cases\n"
    seed
    (Array.length corpus)
    cases
