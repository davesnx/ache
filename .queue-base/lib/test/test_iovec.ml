open Ache
open Iovec

(* The length of the buffer is ignored by iovec operations *)
let buffer = Ache.Bigstring.empty

let test_lengthv () =
  Alcotest.(check int) "lengthv [] = 0" (lengthv []) 0;
  Alcotest.(check int)
    "lengthv [iovec] = length iovec"
    (lengthv [ { buffer; off = 0; len = 0 } ])
    (length { buffer; off = 0; len = 0 });
  Alcotest.(check int)
    "lengthv [iovec] = length iovec"
    (lengthv [ { buffer; off = 0; len = 10 } ])
    (length { buffer; off = 0; len = 10 })

let test_shiftv_raises () =
  Alcotest.check_raises
    "Iovec.shiftv: -1 is a negative number"
    (Invalid_argument "Iovec.shiftv: -1 is a negative number")
    (fun () -> ignore (shiftv [] (-1)));
  let test f =
    Alcotest.check_raises
      "shiftv iovecs n raises when n > lengthv iovecs"
      (Invalid_argument "Iovec.shiftv: n > lengthv iovecs")
      (fun () -> ignore (f ()))
  in
  test (fun () -> shiftv [] 1);
  test (fun () -> shiftv [ { buffer; off = 0; len = 1 } ] 2);
  test (fun () ->
    shiftv [ { buffer; off = 0; len = 1 }; { buffer; off = 0; len = 1 } ] 3)

let test_shift_raises () =
  let test n =
    Alcotest.check_raises
      (Printf.sprintf "shift by %d raises" n)
      (Invalid_argument (Printf.sprintf "Iovec.shift: %d is not in 0..2" n))
      (fun () -> ignore (shift { buffer; off = 0; len = 2 } n))
  in
  test (-1);
  test 3

let test_shiftv () =
  Alcotest.(check (of_pp pp_hum |> list)) "shiftv [] 0 = []" (shiftv [] 0) [];
  Alcotest.(check (of_pp pp_hum |> list))
    "shiftv [{... len ... }] len = []"
    (shiftv [ { buffer; off = 0; len = 1 } ] 1)
    [];
  Alcotest.(check (of_pp pp_hum |> list))
    "shiftv [iovec] n when length iovec < n"
    (shiftv [ { buffer; off = 0; len = 4 } ] 2)
    [ { buffer; off = 2; len = 2 } ]

let tests =
  [ "lengthv", `Quick, test_lengthv
  ; "shiftv", `Quick, test_shiftv
  ; "shiftv raises ", `Quick, test_shiftv_raises
  ; "shift raises", `Quick, test_shift_raises
  ]
