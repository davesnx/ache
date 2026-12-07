let () = Mirage_crypto_rng_unix.use_default ()

let time f =
  let t1 = Sys.time () in
  let r = f () in
  let t2 = Sys.time () in
  Printf.eprintf "[time] %f.04 s\n%!" (t2 -. t1);
  r

let list_to_cstruct xs =
  let buf = Bytes.create (List.length xs) in
  List.iteri (Bytes.set_uint8 buf) xs;
  Bytes.unsafe_to_string buf

let uint16_to_cstruct i =
  let buf = Bytes.create 2 in
  Bytes.set_uint16_be buf 0 i;
  buf

let hexdump_to_str cs = Ohex.encode cs

let poly () =
  Alcotest.testable (fun ppf _ -> Format.pp_print_string ppf "<value>") ( = )

let octets =
  Alcotest.testable
    (fun ppf s -> Format.pp_print_string ppf (hexdump_to_str s))
    String.equal

let assert_cs_eq ?(msg = "") cs1 cs2 = Alcotest.check octets msg cs1 cs2

let rec assert_lists_eq comparison a b =
  match a, b with
  | [], [] -> ()
  | a :: r1, b :: r2 ->
    comparison a b;
    assert_lists_eq comparison r1 r2
  | _ -> Alcotest.fail "lists not equal"

let assert_sessionid_equal a b =
  match a, b with
  | None, None -> ()
  | Some x, Some y -> assert_cs_eq x y
  | _ -> Alcotest.fail "session id not equal"

let assert_client_extension_equal a b =
  match a, b with
  | `Hostname a, `Hostname b -> (Alcotest.check (poly ()) "") a b
  | `MaxFragmentLength a, `MaxFragmentLength b ->
    (Alcotest.check (poly ()) "") a b
  | `SupportedGroups a, `SupportedGroups b ->
    assert_lists_eq (Alcotest.check (poly ()) "") a b
  | `SecureRenegotiation a, `SecureRenegotiation b -> assert_cs_eq a b
  | `Padding a, `Padding b -> (Alcotest.check (poly ()) "") a b
  | `SignatureAlgorithms a, `SignatureAlgorithms b ->
    assert_lists_eq (fun sa sa' -> (Alcotest.check (poly ()) "") sa sa') a b
  | `ALPN a, `ALPN b -> assert_lists_eq (Alcotest.check (poly ()) "") a b
  | `PreSharedKeys a, `PreSharedKeys b -> (Alcotest.check (poly ()) "") a b
  | _ -> Alcotest.fail "extensions did not match"

let assert_server_extension_equal a b =
  match a, b with
  | `Hostname, `Hostname -> ()
  | `MaxFragmentLength a, `MaxFragmentLength b ->
    (Alcotest.check (poly ()) "") a b
  | `SecureRenegotiation a, `SecureRenegotiation b -> assert_cs_eq a b
  | `ALPN a, `ALPN b -> (Alcotest.check (poly ()) "") a b
  | _ -> Alcotest.fail "extensions did not match"

let make_hostname_ext h =
  `Hostname (Domain_name.of_string_exn h |> Domain_name.host_exn)
