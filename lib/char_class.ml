(* RFC 3986 §2: unreserved, reserved but '#', and '%' (decision 0007). *)
let is_target_char = function
  | 'a' .. 'z'
  | 'A' .. 'Z'
  | '0' .. '9'
  | '-' | '.' | '_' | '~' | ':' | '/' | '?' | '[' | ']' | '@' | '!' | '$' | '&'
  | '\'' | '(' | ')' | '*' | '+' | ',' | ';' | '=' | '%' ->
    true
  | _ -> false

let is_field_char = function
  | '\t' | ' ' .. '\x7e' | '\x80' .. '\xff' -> true
  | _ -> false
