let fail fmt =
  Printf.ksprintf
    (fun s ->
       prerr_endline s;
       exit 2)
    fmt

let registration path =
  let text = In_channel.with_open_bin path In_channel.input_all in
  let key = "\nlet () =" in
  let n = String.length key in
  let rec last i =
    if i < 0
    then None
    else if String.sub text i n = key
    then Some (i + 1)
    else last (i - 1)
  in
  match last (String.length text - n) with
  | None -> fail "%s: no `let () =`" path
  | Some i -> String.sub text i (String.length text - i)

let is_blank c = c = ' ' || c = '\n' || c = '\t' || c = '\r'

let rec skip_blanks s i =
  if i < String.length s && is_blank s.[i] then skip_blanks s (i + 1) else i

let rec back_blanks s i =
  if i >= 0 && is_blank s.[i] then back_blanks s (i - 1) else i

let read_string s start =
  let b = Buffer.create 64 in
  let rec go i =
    match s.[i] with
    | '"' -> Buffer.contents b, i + 1
    | '\\' when s.[i + 1] = '\n' -> go (skip_blanks s (i + 2))
    | '\\' ->
      Buffer.add_char b s.[i + 1];
      go (i + 2)
    | c ->
      Buffer.add_char b c;
      go (i + 1)
  in
  go (start + 1)

let starts_item s i =
  let j = back_blanks s (i - 1) in
  let j = if j >= 0 && s.[j] = '(' then back_blanks s (j - 1) else j in
  j >= 0 && (s.[j] = ';' || s.[j] = '[')

let is_case s after =
  let j = skip_blanks s after in
  j < String.length s
  && s.[j] = ','
  &&
  let k = skip_blanks s (j + 1) in
  k < String.length s && s.[k] = '`'

let names path =
  let s = registration path in
  let rec go i acc =
    match String.index_from_opt s i '"' with
    | None -> acc
    | Some q ->
      let name, after = read_string s q in
      let acc =
        if starts_item s q && is_case s after then name :: acc else acc
      in
      go after acc
  in
  let found = List.sort_uniq String.compare (go 0 []) in
  if List.length found < 50
  then fail "%s: only %d scenario names" path (List.length found);
  found

let () =
  if Array.length Sys.argv <> 4 then fail "usage: %s EIO LWT MIOU" Sys.argv.(0);
  let runtimes = [ "eio"; "lwt"; "miou" ] in
  let sets = List.mapi (fun i rt -> rt, names Sys.argv.(i + 1)) runtimes in
  let all = List.sort_uniq String.compare (List.concat_map snd sets) in
  List.iter
    (fun name ->
       let have = List.filter (fun (_, ns) -> List.mem name ns) sets in
       if List.length have < 3
       then
         Printf.printf "%s\t%s\n" name (String.concat "," (List.map fst have)))
    all
