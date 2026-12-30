module Deadlines = Ache.Ache_private.Deadlines

(* Random calls on a heap and on a list of (time, value). *)
let test_model () =
  let random = Random.State.make [| 171 |] in
  let heap = Deadlines.create (-1) in
  let entries = Array.init 40 Deadlines.entry in
  let left = Array.make 40 false
  and model = ref [] in
  let first () =
    List.fold_left (fun m (at, _) -> Float.min m at) Float.infinity !model
  in
  let forget i = model := List.filter (fun (_, j) -> j <> i) !model in
  for _ = 1 to 20_000 do
    let i = Random.State.int random 40 in
    let at = float (Random.State.int random 1000) in
    (match Random.State.int random 100 with
    | 0 ->
      Deadlines.leave heap entries.(i);
      forget i;
      left.(i) <- true
    | n when n < 20 ->
      if not left.(i) then Deadlines.remove heap entries.(i);
      forget i
    | n when n < 25 ->
      let now = first () +. 50. in
      let expired = ref [] in
      Deadlines.expire heap ~now (fun i -> expired := i :: !expired);
      let due, rest = List.partition (fun (at, _) -> at <= now) !model in
      let at_of i =
        List.find_map (fun (t, j) -> if i = j then Some t else None)
      in
      Alcotest.(check (list (option (float 0.))))
        "expired, the earliest first"
        (List.map (fun (at, _) -> Some at) (List.sort compare due))
        (List.rev_map (fun i -> at_of i due) !expired);
      model := rest
    | _ ->
      Deadlines.schedule heap entries.(i) at;
      let earlier = List.exists (fun (t, j) -> j = i && t <= at) !model in
      if not (left.(i) || earlier)
      then (
        forget i;
        model := (at, i) :: !model));
    Alcotest.(check (float 0.)) "first" (first ()) (Deadlines.first heap);
    Alcotest.(check bool)
      "last is in the heap"
      true
      (match Deadlines.last heap with
      | None -> !model = []
      | Some e -> List.mem (e.d.key, e.value) !model);
    if Array.for_all Fun.id left
    then
      Array.iteri
        (fun i _ ->
           entries.(i) <- Deadlines.entry i;
           left.(i) <- false)
        left
  done

(* The heap keeps no value that left it. *)
let test_releases () =
  let heap = Deadlines.create (ref 0) in
  let weak = Weak.create 20 in
  let fill () =
    let entries =
      List.init 20 (fun i ->
        let value = ref i in
        Weak.set weak i (Some value);
        let e = Deadlines.entry value in
        Deadlines.schedule heap e (float i);
        e)
    in
    List.iter (Deadlines.leave heap) entries
  in
  (fill [@inlined never]) ();
  Gc.full_major ();
  for i = 0 to 19 do
    Alcotest.(check bool) "released" false (Weak.check weak i)
  done;
  Alcotest.(check (float 0.)) "empty" Float.infinity (Deadlines.first heap)

let tests =
  [ "the same as a list", `Quick, test_model
  ; "keeps no value that left", `Quick, test_releases
  ]
