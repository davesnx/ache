(* A float alone in its record, so that setting it does not allocate. *)
type key = { mutable key : float }

type 'a entry =
  { d : key
  ; mutable index : int
  ; mutable value : 'a
  }

type 'a t =
  { empty : 'a entry
  ; mutable heap : 'a entry array
  ; mutable size : int
  }

let entry value = { d = { key = Float.infinity }; index = -1; value }
let create value = { empty = entry value; heap = [||]; size = 0 }
let first t = if t.size = 0 then Float.infinity else t.heap.(0).d.key
let last t = if t.size = 0 then None else Some t.heap.(t.size - 1)

let[@inline] place t i e =
  t.heap.(i) <- e;
  e.index <- i

let rec sift_up t i e =
  if i = 0
  then place t 0 e
  else
    let parent = (i - 1) / 2 in
    let p = t.heap.(parent) in
    if e.d.key < p.d.key
    then (
      place t i p;
      sift_up t parent e)
    else place t i e

let rec sift_down t i e =
  let left = (2 * i) + 1 in
  if left >= t.size
  then place t i e
  else
    let right = left + 1 in
    let child =
      if right < t.size && t.heap.(right).d.key < t.heap.(left).d.key
      then right
      else left
    in
    let c = t.heap.(child) in
    if c.d.key < e.d.key
    then (
      place t i c;
      sift_down t child e)
    else place t i e

let remove t e =
  let i = e.index in
  if i >= 0
  then (
    e.index <- -1;
    e.d.key <- Float.infinity;
    t.size <- t.size - 1;
    let last = t.heap.(t.size) in
    t.heap.(t.size) <- t.empty;
    if i < t.size
    then
      if i > 0 && last.d.key < t.heap.((i - 1) / 2).d.key
      then sift_up t i last
      else sift_down t i last)

let leave t e =
  remove t e;
  e.d.key <- Float.neg_infinity

let schedule t e at =
  if at < e.d.key
  then (
    e.d.key <- at;
    if e.index < 0
    then (
      if t.size = Array.length t.heap
      then (
        let heap = Array.make (Int.max 16 (2 * t.size)) t.empty in
        Array.blit t.heap 0 heap 0 t.size;
        t.heap <- heap);
      e.index <- t.size;
      t.size <- t.size + 1);
    sift_up t e.index e)

let rec expire t ~now f =
  if t.size > 0 && first t <= now
  then (
    let e = t.heap.(0) in
    remove t e;
    f e.value;
    expire t ~now f)
