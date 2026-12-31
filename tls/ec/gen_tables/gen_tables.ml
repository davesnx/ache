open Format

let pp_array elem_fmt fmt arr =
  let len = Array.length arr in
  fprintf fmt "@[<2>{@\n";
  for i = 0 to len - 1 do
    elem_fmt fmt arr.(i);
    if i < len - 1 then fprintf fmt ",@ "
  done;
  fprintf fmt "@]@,}"

let pp_words fmt str =
  let word i = String.get_int64_ne str (i * 8) in
  pp_array
    (fun fmt -> fprintf fmt "%#016Lx")
    fmt
    (Array.init (String.length str / 8) word)

let check_shape tables =
  let fe_len = String.length tables.(0).(0).(0) in
  let table_len = fe_len * 2 in
  assert (fe_len mod 8 = 0);
  assert (Array.length tables = table_len);
  Array.iter
    (fun x ->
       assert (Array.length x = 15);
       Array.iter
         (fun x ->
            assert (Array.length x = 3);
            Array.iter (fun x -> assert (String.length x = fe_len)) x)
         x)
    tables

let pp_tables fmt tables =
  fprintf
    fmt
    "@[<v>#ifndef ARCH_64BIT@,\
     #error \"Cannot use 64-bit tables on a 32-bit architecture\"@,\
     #endif@,\
     @]@[<2>static WORD generator_table[%d][15][3][LIMBS] = @,\
     %a@];@,"
    (Array.length tables)
    (pp_array (pp_array (pp_array pp_words)))
    tables

(* The tables hold mirage-crypto-ec's internal representation of points, which a
   later release can change without changing its API. *)
let check_digest expected text =
  let actual = Digest.BLAKE256.(to_hex (string text)) in
  if not (String.equal actual expected)
  then failwith ("gen_tables: unexpected tables, digest " ^ actual)

let modulus = function
  | "p256" -> "ffffffff00000001000000000000000000000000ffffffffffffffffffffffff"
  | "p384" -> String.make 63 'f' ^ "effffffff0000000000000000ffffffff"
  | "p521" -> "01" ^ String.make 130 'f'
  | _ -> assert false

(* [be * 2^(8 * fe_len) mod p], the Montgomery form that the field code uses, as
   little-endian bytes: 8 * fe_len modular doublings. *)
let to_montgomery ~p ~fe_len be =
  let len = String.length be in
  let limb s i = Char.code s.[len - 1 - i] in
  let p = Array.init fe_len (fun i -> if i < len then limb p i else 0) in
  let x = Array.init (fe_len + 1) (fun i -> if i < len then limb be i else 0) in
  for _ = 1 to 8 * fe_len do
    let carry = ref 0 in
    for i = 0 to fe_len do
      let v = (2 * x.(i)) + !carry in
      x.(i) <- v land 255;
      carry := v lsr 8
    done;
    let borrow = ref 0 in
    let reduced =
      Array.mapi
        (fun i v ->
           let v = v - (if i < fe_len then p.(i) else 0) - !borrow in
           borrow := if v < 0 then 1 else 0;
           v land 255)
        x
    in
    if !borrow = 0 then Array.blit reduced 0 x 0 (fe_len + 1)
  done;
  String.init fe_len (fun i -> Char.chr x.(i))

(* [multiple k] is the affine point kG, for a big-endian scalar k. *)
let multiple name ~fe_len (module P : Mirage_crypto_ec.Dh_dsa) =
  let p =
    String.init
      (String.length (modulus name) / 2)
      (fun i ->
         Char.chr (int_of_string ("0x" ^ String.sub (modulus name) (2 * i) 2)))
  in
  let len = String.length p in
  fun k ->
    let point =
      P.Dsa.pub_to_octets
        (P.Dsa.pub_of_priv (Result.get_ok (P.Dsa.priv_of_octets k)))
    in
    assert (String.length point = 1 + (2 * len));
    Array.init 2 (fun c ->
      to_montgomery ~p ~fe_len (String.sub point (1 + (c * len)) len))

(* The big-endian scalar j * 2^i, for j < 2^8. *)
let shifted ~len j i =
  let k = Bytes.make len '\000' in
  let v = j lsl (i mod 8)
  and at = len - 1 - (i / 8) in
  Bytes.set_uint8 k at (v land 255);
  if at > 0 then Bytes.set_uint8 k (at - 1) (v lsr 8);
  Bytes.to_string k

(* The affine points G, 3G, ..., 127G. *)
let odd_multiples ~len multiple =
  Array.init 64 (fun i -> multiple (shifted ~len ((2 * i) + 1) 0))

(* The affine points j * 2^(6i) * G of P-256 for j from 1 to 32. The last row
   has the top 4 bits and a carry: j is up to 16, where 2^256 is reduced by the
   order, and the other points are not used. *)
let signed_windows ~len multiple =
  let two_256 =
    "\x00\x00\x00\x00\xff\xff\xff\xff\x00\x00\x00\x00\x00\x00\x00\x00\x43\x19\x05\x52\x58\xe8\x61\x7b\x0c\x46\x35\x3d\x03\x9c\xda\xaf"
  in
  Array.init 43 (fun i ->
    Array.init 32 (fun j ->
      multiple
        (if i = 42 && j >= 15 then two_256 else shifted ~len (j + 1) (6 * i))))

let pp_odd_multiples fmt points =
  fprintf
    fmt
    "@[<2>static const WORD generator_odd_multiples[64][2][LIMBS] = @,%a@];@,"
    (pp_array (pp_array pp_words))
    points

let pp_signed_windows fmt rows =
  fprintf
    fmt
    "@[<2>static const WORD generator_signed_windows[43][32][2][LIMBS] = @,\
     %a@];@,"
    (pp_array (pp_array (pp_array pp_words)))
    rows

let print ?(signed = false) name digest (module P : Mirage_crypto_ec.Dh_dsa) =
  let tables = P.Dsa.Precompute.generator_tables () in
  check_shape tables;
  let fe_len = String.length tables.(0).(0).(0) in
  let len = String.length (modulus name) / 2 in
  let multiple = multiple name ~fe_len (module P) in
  let odd = odd_multiples ~len multiple in
  let text =
    if signed
    then
      asprintf
        "%a%a"
        pp_odd_multiples
        odd
        pp_signed_windows
        (signed_windows ~len multiple)
    else asprintf "%a%a" pp_tables tables pp_odd_multiples odd
  in
  check_digest digest text;
  Printf.printf
    {|
/*
      Pre-computed 64-bit multiples of the generator point G for the curve %s,
      used for speeding up its scalar multiplication in point_operations.h.

      Generated by tls/ec/gen_tables/gen_tables.ml
*/
%s|}
    name
    text

let () =
  let open Mirage_crypto_ec in
  match Sys.argv with
  | [| _; "p256" |] ->
    print
      ~signed:true
      "p256"
      "b46c0cbf087b20712e2855fc42154cfa83e9190d61cc2ccf3edb285be34250a1"
      (module P256)
  | [| _; "p384" |] ->
    print
      "p384"
      "f23c7befb5fd9dd7c046a767a5773058c20b85b549567b81fede1abb837ba757"
      (module P384)
  | [| _; "p521" |] ->
    print
      "p521"
      "7d7d005309d4c0b7de05b43b94be2a9c9e8156945c3a4ee37d49889e84658edb"
      (module P521)
  | _ ->
    prerr_endline "Usage: gen_tables (p256 | p384 | p521)";
    exit 1
