open Ache
module Array = ArrayLabels
module List = ListLabels

let check msg ~expect actual =
  Alcotest.(check (list (pair string string)))
    msg
    expect
    (Headers.to_list actual)

let test_replace () =
  check
    "replace trailing element"
    ~expect:[ "c", "d"; "a", "d" ]
    (Headers.replace (Headers.of_list [ "c", "d"; "a", "b" ]) "a" "d");

  check
    "replace middle element"
    ~expect:[ "e", "f"; "c", "z"; "a", "b" ]
    (Headers.replace (Headers.of_list [ "e", "f"; "c", "d"; "a", "b" ]) "c" "z");

  check
    "remove multiple trailing elements"
    ~expect:[ "c", "d"; "a", "d" ]
    (Headers.replace (Headers.of_list [ "c", "d"; "a", "b"; "a", "c" ]) "a" "d")

let test_remove () =
  check
    "remove leading element"
    ~expect:[ "c", "d" ]
    (Headers.remove (Headers.of_list [ "a", "b"; "c", "d" ]) "a");
  check
    "remove trailing element"
    ~expect:[ "c", "d" ]
    (Headers.remove (Headers.of_list [ "c", "d"; "a", "b" ]) "a")

let test_replace_remove_matches () =
  let headers =
    Headers.of_list [ "a", "1"; "B", "2"; "c", "3"; "b", "4"; "d", "5" ]
  in
  check
    "replace sets the last match and drops the others"
    ~expect:[ "a", "1"; "c", "3"; "b", "x"; "d", "5" ]
    (Headers.replace headers "b" "x");
  check
    "remove drops every match"
    ~expect:[ "a", "1"; "c", "3"; "d", "5" ]
    (Headers.remove headers "b");
  Alcotest.(check bool)
    "replace of an absent name keeps the headers"
    true
    (Headers.replace headers "z" "x" == headers);
  Alcotest.(check bool)
    "remove of an absent name keeps the headers"
    true
    (Headers.remove headers "z" == headers)

let test_ci_equal () =
  let string_of_char x = String.init 1 (fun _ -> x) in
  let ascii = Array.init (0xff + 1) ~f:Char.chr |> Array.to_list in
  let ascii_pairs =
    List.map ascii ~f:(fun x -> List.map ascii ~f:(fun y -> x, y))
    |> List.concat
  in
  (* Ensure that the branch free case-insensitive equality check is consistent *
     with a naive implementation. *)
  List.iter ascii_pairs ~f:(fun (x, y) ->
    let char_ci_equal =
      Char.compare (Char.lowercase_ascii x) (Char.lowercase_ascii y) = 0
    in
    let headers_equal =
      let headers = Headers.of_list [ string_of_char y, "value" ] in
      Headers.mem headers (string_of_char x)
    in
    Alcotest.(check bool)
      (Printf.sprintf "CI: %C = %C" x y)
      char_ci_equal
      headers_equal)

let test_add_list_keeps_order () =
  let headers =
    Headers.add_list
      (Headers.of_list [ "a", "1" ])
      [ "b", "2"; "c", "3"; "b", "4" ]
  in
  Alcotest.(check (list (pair string string)))
    "fields in the order given"
    [ "a", "1"; "b", "2"; "c", "3"; "b", "4" ]
    (Headers.to_list headers);
  Alcotest.(check (list string))
    "values in the order given"
    [ "2"; "4" ]
    (Headers.get_multi headers "b")

let test_iter_fold_order () =
  let fields = [ "a", "1"; "b", "2"; "a", "3" ] in
  let headers = Headers.of_list fields in
  let seen = ref [] in
  Headers.iter headers ~f:(fun name value -> seen := (name, value) :: !seen);
  Alcotest.(check (list (pair string string)))
    "iter visits the first field first"
    fields
    (List.rev !seen);
  Alcotest.(check (list (pair string string)))
    "fold visits the first field first"
    fields
    (List.rev
       (Headers.fold headers ~init:[] ~f:(fun name value acc ->
          (name, value) :: acc)))

let tests =
  [ "remove", `Quick, test_remove
  ; "add_list keeps the order", `Quick, test_add_list_keeps_order
  ; "replace", `Quick, test_replace
  ; "replace and remove matches", `Quick, test_replace_remove_matches
  ; "CI equal", `Quick, test_ci_equal
  ; "iter and fold order", `Quick, test_iter_fold_order
  ]
