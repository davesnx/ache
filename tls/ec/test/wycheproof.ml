type json =
  | Null
  | Bool of bool
  | Number of string
  | String of string
  | List of json list
  | Object of (string * json) list

let parse_json s =
  let len = String.length s in
  let pos = ref 0 in
  let fail what = Printf.ksprintf failwith "JSON: %s at byte %d" what !pos in
  let rec skip_ws () =
    if !pos < len
    then
      match s.[!pos] with
      | ' ' | '\t' | '\n' | '\r' ->
        incr pos;
        skip_ws ()
      | _ -> ()
  in
  let expect c =
    skip_ws ();
    if !pos < len && s.[!pos] = c
    then incr pos
    else fail (Printf.sprintf "%C" c)
  in
  let literal word v =
    let n = String.length word in
    if !pos + n <= len && String.sub s !pos n = word
    then (
      pos := !pos + n;
      v)
    else fail word
  in
  let string () =
    expect '"';
    let b = Buffer.create 16 in
    let rec go () =
      if !pos >= len then fail "unterminated string";
      let c = s.[!pos] in
      incr pos;
      match c with
      | '"' -> Buffer.contents b
      | '\\' ->
        if !pos >= len then fail "unterminated escape";
        let e = s.[!pos] in
        incr pos;
        (match e with
        | '"' | '\\' | '/' -> Buffer.add_char b e
        | 'b' -> Buffer.add_char b '\b'
        | 'f' -> Buffer.add_char b '\012'
        | 'n' -> Buffer.add_char b '\n'
        | 'r' -> Buffer.add_char b '\r'
        | 't' -> Buffer.add_char b '\t'
        | 'u' when !pos + 4 <= len ->
          let code = int_of_string ("0x" ^ String.sub s !pos 4) in
          if code >= 0x80 then fail "non-ASCII \\u escape";
          pos := !pos + 4;
          Buffer.add_char b (Char.chr code)
        | _ -> fail "escape");
        go ()
      | c ->
        Buffer.add_char b c;
        go ()
    in
    go ()
  in
  let rec value () =
    skip_ws ();
    if !pos >= len then fail "value";
    match s.[!pos] with
    | '{' ->
      incr pos;
      skip_ws ();
      if !pos < len && s.[!pos] = '}'
      then (
        incr pos;
        Object [])
      else
        let rec members acc =
          let k = string () in
          expect ':';
          let v = value () in
          skip_ws ();
          if !pos < len && s.[!pos] = ','
          then (
            incr pos;
            members ((k, v) :: acc))
          else (
            expect '}';
            Object (List.rev ((k, v) :: acc)))
        in
        members []
    | '[' ->
      incr pos;
      skip_ws ();
      if !pos < len && s.[!pos] = ']'
      then (
        incr pos;
        List [])
      else
        let rec elements acc =
          let v = value () in
          skip_ws ();
          if !pos < len && s.[!pos] = ','
          then (
            incr pos;
            elements (v :: acc))
          else (
            expect ']';
            List (List.rev (v :: acc)))
        in
        elements []
    | '"' -> String (string ())
    | 't' -> literal "true" (Bool true)
    | 'f' -> literal "false" (Bool false)
    | 'n' -> literal "null" Null
    | '-' | '0' .. '9' ->
      let start = !pos in
      while
        !pos < len
        &&
        match s.[!pos] with
        | '-' | '+' | '.' | 'e' | 'E' | '0' .. '9' -> true
        | _ -> false
      do
        incr pos
      done;
      Number (String.sub s start (!pos - start))
    | _ -> fail "value"
  in
  let v = value () in
  skip_ws ();
  if !pos <> len then fail "trailing data";
  v

let member k = function
  | Object kvs ->
    (match List.assoc_opt k kvs with
    | Some v -> v
    | None -> Printf.ksprintf failwith "JSON: no member %S" k)
  | _ -> Printf.ksprintf failwith "JSON: %S of a non-object" k

let to_string = function String s -> s | _ -> failwith "JSON: not a string"

let to_int = function
  | Number n -> int_of_string n
  | _ -> failwith "JSON: not a number"

let to_list = function List l -> l | _ -> failwith "JSON: not a list"

type hex = string

let equal_hex = String.equal

let pp_hex fmt buf =
  let n = String.length buf in
  let bbuf = Bytes.unsafe_of_string buf in
  for i = n - 1 downto 0 do
    let byte = Bytes.get_uint8 bbuf i in
    Format.fprintf fmt "%02x" byte
  done

let hex_of_string s =
  let digit c =
    match c with
    | '0' .. '9' -> int_of_char c - 0x30
    | 'A' .. 'F' -> int_of_char c - 0x41 + 10
    | 'a' .. 'f' -> int_of_char c - 0x61 + 10
    | _ -> invalid_arg "bad character"
  in
  if String.length s mod 2 <> 0 then invalid_arg "odd length";
  String.init
    (String.length s / 2)
    (fun i -> Char.chr ((digit s.[2 * i] lsl 4) lor digit s.[(2 * i) + 1]))

let hex json =
  let s = to_string json in
  let padded = if String.length s mod 2 = 0 then s else "0" ^ s in
  hex_of_string padded

type test_result =
  | Valid
  | Acceptable
  | Invalid

let test_result = function
  | String "valid" -> Valid
  | String "acceptable" -> Acceptable
  | String "invalid" -> Invalid
  | _ -> failwith "test_result"

type ecdh_test =
  { tcId : int
  ; comment : string
  ; public : hex
  ; private_ : hex
  ; shared : hex
  ; result : test_result
  ; flags : string list
  }

let has_ignored_flag (test : ecdh_test) ~ignored_flags =
  List.exists
    (fun ignored_flag -> List.mem ignored_flag test.flags)
    ignored_flags

let flags j = List.map to_string (to_list (member "flags" j))

let ecdh_test j =
  { tcId = to_int (member "tcId" j)
  ; comment = to_string (member "comment" j)
  ; public = hex (member "public" j)
  ; private_ = hex (member "private" j)
  ; shared = hex (member "shared" j)
  ; result = test_result (member "result" j)
  ; flags = flags j
  }

type ecdh_test_group =
  { curve : string
  ; tests : ecdh_test list
  }

type ecdsa_key =
  { curve : string
  ; uncompressed : hex
  }

type dsa_test =
  { tcId : int
  ; comment : string
  ; msg : hex
  ; sig_ : hex
  ; result : test_result
  ; flags : string list
  }

let dsa_test j =
  { tcId = to_int (member "tcId" j)
  ; comment = to_string (member "comment" j)
  ; msg = hex (member "msg" j)
  ; sig_ = hex (member "sig" j)
  ; result = test_result (member "result" j)
  ; flags = flags j
  }

type ecdsa_test_group =
  { key : ecdsa_key
  ; sha : string
  ; tests : dsa_test list
  }

type eddsa_key =
  { pk : hex
  ; sk : hex
  }

type eddsa_test_group =
  { key : eddsa_key
  ; tests : dsa_test list
  }

type test_file =
  { numberOfTests : int
  ; testGroups : json list
  }

let load_file_exn path =
  let s = In_channel.with_open_bin path In_channel.input_all in
  let j = parse_json s in
  { numberOfTests = to_int (member "numberOfTests" j)
  ; testGroups = to_list (member "testGroups" j)
  }

let ecdh_test_group_exn j : ecdh_test_group =
  { curve = to_string (member "curve" j)
  ; tests = List.map ecdh_test (to_list (member "tests" j))
  }

let ecdsa_test_group_exn j : ecdsa_test_group =
  let key = member "key" j in
  { key =
      { curve = to_string (member "curve" key)
      ; uncompressed = hex (member "uncompressed" key)
      }
  ; sha = to_string (member "sha" j)
  ; tests = List.map dsa_test (to_list (member "tests" j))
  }

let eddsa_test_group_exn j : eddsa_test_group =
  let key = member "key" j in
  { key = { pk = hex (member "pk" key); sk = hex (member "sk" key) }
  ; tests = List.map dsa_test (to_list (member "tests" j))
  }
