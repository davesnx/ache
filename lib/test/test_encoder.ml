module Encoder = Ache.Ache_private.Encoder

let bigstring_of_string s =
  let b = Ache.Bigstring.create (String.length s) in
  Ache.Bigstring.blit_from_string
    s
    ~src_off:0
    b
    ~dst_off:0
    ~len:(String.length s);
  b

let string_of_iovecs iovecs =
  String.concat
    ""
    (List.map
       (fun { Encoder.buffer; off; len } ->
          Ache.Bigstring.substring buffer ~off ~len)
       iovecs)

let pending t =
  match Encoder.operation t with
  | `Writev iovecs -> iovecs
  | `Yield | `Close -> Alcotest.fail "expected a Writev"

(* Writes everything pending; returns the iovecs and their bytes. *)
let write_all t =
  let iovecs = pending t in
  let s = string_of_iovecs iovecs in
  Encoder.shift t (String.length s);
  Alcotest.(check bool) "nothing pending" false (Encoder.has_pending_output t);
  iovecs, s

let head = String.make 100 'h'
let body = String.init 12288 (fun i -> Char.chr (Char.code 'a' + (i mod 26)))

let test_reuse () =
  let t = Encoder.create 0x400 in
  Encoder.write_string t head;
  Encoder.write_string t body;
  let iovecs, s = write_all t in
  Alcotest.(check string) "first response" (head ^ body) s;
  let kept =
    match iovecs with
    | [ _; { buffer; _ } ] -> buffer
    | _ -> Alcotest.fail "expected the head and the body in two buffers"
  in
  Alcotest.(check int)
    "grown to hold the old buffer and the body"
    (0x400 + String.length body)
    (Ache.Bigstring.length kept);
  for i = 2 to 5 do
    Encoder.write_string t head;
    Encoder.write_string t body;
    let iovecs, s = write_all t in
    let name = Printf.sprintf "response %d" i in
    Alcotest.(check string) name (head ^ body) s;
    match iovecs with
    | [ { buffer; off = 0; _ } ] ->
      Alcotest.(check bool) (name ^ ": same buffer") true (buffer == kept)
    | _ -> Alcotest.fail (name ^ ": expected one iovec")
  done

let test_oversized ~write () =
  let t = Encoder.create 0x400 in
  Encoder.write_string t head;
  Encoder.write_string t body;
  let iovecs, _ = write_all t in
  let kept = (List.nth iovecs 1).buffer in
  let size = Ache.Bigstring.length kept in
  let large = String.init 100_000 (fun i -> Char.chr (i land 0xff)) in
  for i = 1 to 2 do
    let name = Printf.sprintf "large response %d" i in
    Encoder.write_string t head;
    write t large;
    Encoder.write_string t "tail";
    let iovecs, s = write_all t in
    Alcotest.(check string) name (head ^ large ^ "tail") s;
    (match iovecs with
    | [ a; copy; b ] ->
      Alcotest.(check bool) (name ^ ": head in kept") true (a.buffer == kept);
      Alcotest.(check bool) (name ^ ": tail in kept") true (b.buffer == kept);
      Alcotest.(check int)
        (name ^ ": own buffer")
        (String.length large)
        (Ache.Bigstring.length copy.buffer)
    | _ -> Alcotest.fail (name ^ ": expected three iovecs"));
    Alcotest.(check int)
      (name ^ ": kept buffer size")
      size
      (Ache.Bigstring.length kept)
  done;
  Encoder.write_string t head;
  Encoder.write_string t body;
  match write_all t with
  | [ { buffer; _ } ], s ->
    Alcotest.(check string) "after" (head ^ body) s;
    Alcotest.(check bool) "after: same buffer" true (buffer == kept)
  | _ -> Alcotest.fail "after: expected one iovec"

let test_cap () =
  (* Growth stops at 64 KiB; writes up to it still fit a replacement. *)
  let t = Encoder.create 0x400 in
  let chunk = String.make 40_000 'c' in
  Encoder.write_string t chunk;
  Encoder.write_string t chunk;
  let iovecs, s = write_all t in
  Alcotest.(check string) "output" (chunk ^ chunk) s;
  Alcotest.(check (list int))
    "buffer sizes"
    [ 40_000 + 0x400; 0x10000 ]
    (List.map
       (fun { Encoder.buffer; _ } -> Ache.Bigstring.length buffer)
       iovecs)

(* Random writes of every kind and partial shifts give the same bytes as writing
   them to a Buffer. *)
let test_bytes () =
  let rng = Random.State.make [| 40 |] in
  let t = Encoder.create 0x40 in
  let expected = Buffer.create 0x10000 in
  let written = Buffer.create 0x10000 in
  let random_string () =
    let len =
      match Random.State.int rng 4 with
      | 0 -> Random.State.int rng 16
      | 1 -> Random.State.int rng 0x400
      | 2 -> Random.State.int rng 0x4000
      | _ -> 0x10000 + Random.State.int rng 0x8000
    in
    String.init len (fun _ -> Char.chr (Random.State.int rng 256))
  in
  for _ = 1 to 2000 do
    match Random.State.int rng 6 with
    | 0 ->
      let c = Char.chr (Random.State.int rng 256) in
      Buffer.add_char expected c;
      Encoder.write_char t c
    | 1 ->
      let s = random_string () in
      let off = if s = "" then 0 else Random.State.int rng (String.length s) in
      let len = String.length s - off in
      Buffer.add_substring expected s off len;
      Encoder.write_string t ~off ~len s
    | 2 ->
      let s = random_string () in
      Buffer.add_string expected s;
      Encoder.write_bigstring t (bigstring_of_string s)
    | 3 ->
      let s = random_string () in
      Buffer.add_string expected s;
      Encoder.schedule_bigstring t (bigstring_of_string s)
    | _ ->
      (match Encoder.operation t with
      | `Writev iovecs ->
        let s = string_of_iovecs iovecs in
        let n = Random.State.int rng (String.length s + 1) in
        Buffer.add_substring written s 0 n;
        Encoder.shift t n
      | `Yield | `Close -> ())
  done;
  Encoder.close t;
  (match Encoder.operation t with
  | `Writev iovecs ->
    let s = string_of_iovecs iovecs in
    Buffer.add_string written s;
    Encoder.shift t (String.length s)
  | `Yield | `Close -> ());
  Alcotest.(check bool) "closed" true (Encoder.operation t = `Close);
  Alcotest.(check int) "length" (Buffer.length expected) (Buffer.length written);
  Alcotest.(check bool)
    "bytes"
    true
    (String.equal (Buffer.contents expected) (Buffer.contents written))

let test_write_hex () =
  List.iter
    (fun n ->
       let expected = Printf.sprintf "[%x]" n in
       List.iter
         (fun size ->
            let t = Encoder.create size in
            Encoder.write_char t '[';
            Encoder.write_hex t n;
            Encoder.write_char t ']';
            Alcotest.(check string)
              "hex digits"
              expected
              (Encoder.serialize_to_string t))
         [ 1; String.length expected - 1; 32 ])
    [ 0; 1; 15; 16; 255; 256; 4095; 4096; 65535; 65536; max_int; min_int; -1 ]

let test_partial_flushes () =
  let t = Encoder.create 16 in
  let flushed = Buffer.create 10 in
  let enqueue c =
    Encoder.write_char t c;
    Encoder.flush_with_reason t (function
      | Shift -> Buffer.add_char flushed c
      | _ -> Alcotest.fail "unexpected flush reason")
  in
  String.iter enqueue "abcd";
  Encoder.shift t 2;
  Alcotest.(check string) "first two" "ab" (Buffer.contents flushed);
  String.iter enqueue "efghi";
  let _, rest = write_all t in
  Alcotest.(check string) "remaining bytes" "cdefghi" rest;
  enqueue 'j';
  Encoder.shift t 1;
  Alcotest.(check string)
    "callback order"
    "abcdefghij"
    (Buffer.contents flushed)

let test_rolling_refill () =
  let t = Encoder.create 16 in
  let depth = 8 in
  let turns = 24 in
  let bytes = String.init (2 * (depth + turns)) (fun i -> Char.chr (33 + i)) in
  let payload = bigstring_of_string bytes in
  let flushed = ref [] in
  let enqueue i =
    Encoder.schedule_bigstring t payload ~off:(2 * i) ~len:2;
    Encoder.flush_with_reason t (fun reason ->
      let expected =
        if i < turns then Encoder.Flushed_reason.Shift else Drain
      in
      if reason <> expected then Alcotest.failf "wrong flush reason for %d" i;
      flushed := i :: !flushed)
  in
  for i = 0 to depth - 1 do
    enqueue i
  done;
  Encoder.shift t 1;
  for i = 0 to turns - 1 do
    Encoder.shift t 2;
    enqueue (depth + i);
    Alcotest.(check string)
      "partially shifted head and appended slices"
      (String.sub bytes ((2 * i) + 3) ((2 * depth) - 1))
      (string_of_iovecs (pending t))
  done;
  Alcotest.(check int) "drained bytes" ((2 * depth) - 1) (Encoder.drain t);
  Alcotest.(check (list int))
    "flush order"
    (List.init (depth + turns) Fun.id)
    (List.rev !flushed);
  Alcotest.(check bool)
    "no pending flushes"
    false
    (Encoder.has_pending_flushes t)

let test_retry_prefix () =
  let t = Encoder.create 16 in
  let offer () =
    match Encoder.write_operation t with
    | `Writev vs -> string_of_iovecs vs
    | _ -> Alcotest.fail "missing write"
  in
  let s = String.init 2052 (fun i -> Char.chr (i mod 251)) in
  let payload = bigstring_of_string s in
  let enqueue i = Encoder.schedule_bigstring t payload ~off:(2 * i) ~len:2 in
  for i = 0 to 1024 do
    enqueue i
  done;
  Alcotest.(check string) "first window" (String.sub s 0 2048) (offer ());
  Encoder.shift t 0;
  Alcotest.(check string) "zero shift" (String.sub s 0 2048) (offer ());
  Encoder.shift t 3;
  enqueue 1025;
  Encoder.yield t;
  Alcotest.(check bool) "yield" true (Encoder.write_operation t = `Yield);
  let retry = offer () in
  Alcotest.(check string)
    "partially consumed slice"
    (String.sub s 3 (String.length retry))
    retry;
  Alcotest.(check string)
    "full operation includes appended bytes"
    (String.sub s 3 2049)
    (string_of_iovecs (pending t));
  Alcotest.(check int) "drain past window" 2049 (Encoder.drain t);
  Encoder.write_string t "new";
  Alcotest.(check string) "no stale retry" "new" (offer ())

let test_drain_open () =
  let t = Encoder.create 16 in
  Alcotest.(check int) "empty" 0 (Encoder.drain t);
  Encoder.write_string t "abc";
  Encoder.yield t;
  Alcotest.(check int) "yielded" 3 (Encoder.drain t);
  Alcotest.(check bool) "open" false (Encoder.is_closed t);
  Alcotest.(check bool) "nothing pending" false (Encoder.has_pending_output t)

let pool_size = 0x10000
let pooled () = Ache.Ache_private.Buffer_pool.pooled pool_size
let chunk c = String.make pool_size c

let test_pooled_refill () =
  let t = Encoder.create pool_size in
  Encoder.write_string t (chunk 'a');
  let buffers = ref [] in
  for i = 1 to 16 do
    let c = Char.chr (Char.code 'a' + (i mod 26)) in
    Encoder.write_string t (chunk c);
    let buffer = Encoder.buffer t in
    if not (List.memq buffer !buffers) then buffers := buffer :: !buffers;
    match pending t with
    | { len; _ } :: _ as iovecs ->
      Alcotest.(check string)
        (Printf.sprintf "refill %d: oldest chunk" i)
        (chunk (Char.chr (Char.code 'a' + ((i - 1) mod 26))))
        (string_of_iovecs iovecs |> fun s -> String.sub s 0 pool_size);
      Encoder.shift t len
    | [] -> Alcotest.fail "nothing pending"
  done;
  Alcotest.(check int)
    "refills alternate between two pooled buffers"
    2
    (List.length !buffers)

(* [t] streams three chunks of 64 KiB: the second is in a pooled buffer that the
   third replaced, and is still scheduled. *)
let streaming () =
  let t = Encoder.create pool_size in
  Encoder.write_string t (chunk 'a');
  Encoder.write_string t (chunk 'b');
  Encoder.write_string t (chunk 'c');
  t

(* Another writer takes whatever the pool holds and overwrites it. *)
let take_from_pool () =
  let other = Encoder.create pool_size in
  Encoder.write_string other (chunk 'z');
  Encoder.write_string other (chunk 'z');
  Encoder.write_string other (chunk 'z')

let test_retired_until_shifted () =
  let t = streaming () in
  let before = pooled () in
  Encoder.shift t (pool_size + 100);
  Alcotest.(check int) "partly shifted: kept" before (pooled ());
  take_from_pool ();
  Alcotest.(check string)
    "scheduled bytes intact"
    (String.make (pool_size - 100) 'b' ^ chunk 'c')
    (string_of_iovecs (pending t));
  let before = pooled () in
  Encoder.shift t (pool_size - 100);
  Alcotest.(check int) "fully shifted: given back" (before + 1) (pooled ());
  Encoder.shift t pool_size;
  Alcotest.(check int) "current buffer kept" (before + 1) (pooled ())

let test_drain_in_flight () =
  let t = streaming () in
  let in_flight = pending t in
  let before = pooled () in
  Encoder.close t;
  Alcotest.(check int) "drained" (3 * pool_size) (Encoder.drain t);
  Alcotest.(check int) "drain gives nothing back" before (pooled ());
  take_from_pool ();
  Alcotest.(check string)
    "bytes of the interrupted write intact"
    (chunk 'a' ^ chunk 'b' ^ chunk 'c')
    (string_of_iovecs in_flight);
  let before = pooled () in
  let next = Encoder.reuse t in
  Encoder.write_string next (chunk 'd');
  Encoder.write_string next "e";
  ignore (write_all next : _ * string);
  Alcotest.(check int) "nor does a reuse after the drain" before (pooled ())

let test_reuse_hands_over () =
  let t = Encoder.create 0x400 in
  Encoder.write_string t (chunk 'a');
  let pooled_buffer = Encoder.buffer t in
  ignore (write_all t : _ * string);
  let next = Encoder.reuse t in
  Alcotest.(check bool) "same buffer" true (Encoder.buffer next == pooled_buffer);
  Encoder.write_string next (chunk 'b');
  Encoder.write_string next "c";
  let before = pooled () in
  let _, s = write_all next in
  Alcotest.(check string) "output" (chunk 'b' ^ "c") s;
  Alcotest.(check int) "given back by the new owner" (before + 1) (pooled ())

let test_range () =
  let raises name f =
    match f () with
    | () -> Alcotest.failf "%s: expected Invalid_argument" name
    | exception Invalid_argument _ -> ()
  in
  let b = bigstring_of_string "abc" in
  List.iter
    (fun (name, off, len) ->
       let t = Encoder.create 16 in
       raises ("write_string " ^ name) (fun () ->
         Encoder.write_string t ?off ?len "abc");
       raises ("write_bigstring " ^ name) (fun () ->
         Encoder.write_bigstring t ?off ?len b);
       raises ("schedule_bigstring " ^ name) (fun () ->
         Encoder.schedule_bigstring t ?off ?len b);
       Alcotest.(check bool)
         (name ^ ": nothing written")
         false
         (Encoder.has_pending_output t))
    [ "negative off", Some (-1), None
    ; "off past the end", Some 4, None
    ; "negative len", None, Some (-1)
    ; "len past the end", Some 2, Some 2
    ; "len overflows off + len", Some 1, Some max_int
    ]

let tests =
  [ "repeated large writes reuse one buffer", `Quick, test_reuse
  ; ( "a string over the cap gets its own buffer"
    , `Quick
    , test_oversized ~write:(fun t s -> Encoder.write_string t s) )
  ; ( "a bigstring over the cap gets its own buffer"
    , `Quick
    , test_oversized ~write:(fun t s ->
        Encoder.write_bigstring t (bigstring_of_string s)) )
  ; "growth stops at the cap", `Quick, test_cap
  ; "output bytes are the written bytes", `Quick, test_bytes
  ; "hexadecimal widths and growth", `Quick, test_write_hex
  ; "flushes across partial writes and growth", `Quick, test_partial_flushes
  ; "rolling refill with partial shifts and drain", `Quick, test_rolling_refill
  ; "bounded retries, append and drain", `Quick, test_retry_prefix
  ; "drain returns on an open encoder", `Quick, test_drain_open
  ; "a range outside the source raises", `Quick, test_range
  ; "steady refills reuse pooled buffers", `Quick, test_pooled_refill
  ; ( "a replaced buffer stays out of the pool until shifted"
    , `Quick
    , test_retired_until_shifted )
  ; "a drain gives no buffer to the pool", `Quick, test_drain_in_flight
  ; "reuse hands the pooled buffer over", `Quick, test_reuse_hands_over
  ]
