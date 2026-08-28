(** Reject duplicate JSON object keys before permissive Yojson parsing. *)

exception Duplicate_key of string
exception Invalid_json of string

let invalid msg = raise (Invalid_json msg)

let text = ref ""
let len = ref 0

let cur i =
  if i >= !len then invalid "unexpected end of input"
  else !text.[i]

let rec skip_ws i =
  if i >= !len then i
  else
    match cur i with
    | ' ' | '\t' | '\r' | '\n' -> skip_ws (i + 1)
    | _ -> i

let rec skip_digits i =
  if i < !len && cur i >= '0' && cur i <= '9' then skip_digits (i + 1) else i

let rec skip_string_body i =
  if i >= !len then invalid "unterminated string"
  else
    match cur i with
    | '"' -> i + 1
    | '\\' -> skip_string_body (i + 2)
    | _ -> skip_string_body (i + 1)

let parse_string i =
  if cur i <> '"' then invalid "expected string";
  let start = i + 1 in
  let stop = skip_string_body (i + 1) in
  (String.sub !text start (stop - 1 - start), stop)

let skip_number i =
  let i = if i < !len && cur i = '-' then i + 1 else i in
  let i = skip_digits i in
  let i =
    if i < !len && cur i = '.' then skip_digits (i + 1) else i
  in
  if i < !len && (cur i = 'e' || cur i = 'E') then
    let i =
      if i + 1 < !len && (cur (i + 1) = '+' || cur (i + 1) = '-')
      then i + 2
      else i + 1
    in
    skip_digits i
  else i

let rec skip_array i =
  let i = skip_ws i in
  if i >= !len then invalid "unexpected end of input";
  match cur i with
  | ']' -> i + 1
  | _ ->
      let i = skip_value i in
      let i = skip_ws i in
      if i >= !len then invalid "unexpected end of input"
      else
        match cur i with
        | ']' -> i + 1
        | ',' -> skip_array (i + 1)
        | _ -> invalid "expected , or ]"

and skip_object_members i keys =
  let i = skip_ws i in
  if i >= !len then invalid "unexpected end of input";
  let key, i = parse_string i in
  if List.mem key keys then raise (Duplicate_key key);
  let i = skip_ws i in
  if i >= !len || cur i <> ':' then invalid "expected :";
  let i = skip_value (i + 1) in
  let i = skip_ws i in
  if i >= !len then invalid "unexpected end of input"
  else
    match cur i with
    | '}' -> i + 1
    | ',' -> skip_object_members (i + 1) (key :: keys)
    | _ -> invalid "expected , or }"

and skip_object i =
  let i = skip_ws i in
  if i >= !len then invalid "unexpected end of input";
  if cur i = '}' then i + 1 else skip_object_members i []

and skip_value i =
  let i = skip_ws i in
  if i >= !len then invalid "unexpected end of input";
  match cur i with
  | '"' ->
      let _, i = parse_string i in
      i
  | '{' -> skip_object (i + 1)
  | '[' -> skip_array (i + 1)
  | 't' ->
      if i + 4 <= !len && String.sub !text i 4 = "true" then i + 4
      else invalid "invalid literal"
  | 'f' ->
      if i + 5 <= !len && String.sub !text i 5 = "false" then i + 5
      else invalid "invalid literal"
  | 'n' ->
      if i + 4 <= !len && String.sub !text i 4 = "null" then i + 4
      else invalid "invalid literal"
  | '-' | '0' .. '9' -> skip_number i
  | _ -> invalid "invalid value"

let check_no_duplicate_keys input =
  text := input;
  len := String.length input;
  let i = skip_value (skip_ws 0) in
  if skip_ws i <> !len then invalid "trailing garbage"
