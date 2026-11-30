let monotonic = Ache.Ache_private.Clock.monotonic

let test_not_decreasing () =
  let first = monotonic () in
  let spin = ref 0 in
  for i = 1 to 100_000 do
    spin := !spin + i
  done;
  let second = monotonic () in
  Alcotest.(check bool) "spin ran" true (!spin > 0);
  Alcotest.(check bool)
    (Printf.sprintf "%f <= %f" first second)
    true
    (first <= second)

let tests = [ "monotonic does not decrease", `Quick, test_not_decreasing ]
