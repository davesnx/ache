type 'connection entry =
  { connection : 'connection
  ; mutable pooled : bool
  ; mutable looked_at : bool
  }

type 'connection t =
  { is_idle : 'connection -> bool
  ; is_closed : 'connection -> bool
  ; close : 'connection -> unit
  ; mutable entries : 'connection entry list (* the last one used first *)
  }

let create ~is_idle ~is_closed ~close =
  { is_idle; is_closed; close; entries = [] }

let add t connection =
  t.entries <- { connection; pooled = true; looked_at = false } :: t.entries

let remove t entry =
  entry.pooled <- false;
  t.entries <- List.filter (fun other -> other != entry) t.entries

let drop_closed t entry =
  if entry.pooled && t.is_closed entry.connection
  then (
    remove t entry;
    t.close entry.connection)

(* [is_idle] and [close] can let another fiber run. The connection that
   [is_idle] looks at stays in [t] for [remove_all], and is not taken twice. *)
let take t =
  List.iter
    (fun entry -> if not entry.looked_at then drop_closed t entry)
    t.entries;
  let rec find = function
    | [] -> None
    | entry :: rest when entry.looked_at || not entry.pooled ->
      (find [@tailcall]) rest
    | entry :: rest ->
      entry.looked_at <- true;
      let idle =
        Fun.protect
          ~finally:(fun () -> entry.looked_at <- false)
          (fun () -> t.is_idle entry.connection)
      in
      if idle && entry.pooled
      then (
        remove t entry;
        Some entry.connection)
      else (
        drop_closed t entry;
        (find [@tailcall]) rest)
  in
  find t.entries

let remove_all t =
  let entries = t.entries in
  t.entries <- [];
  List.map
    (fun entry ->
       entry.pooled <- false;
       entry.connection)
    entries
